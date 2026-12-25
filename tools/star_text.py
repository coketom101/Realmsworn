"""Reads star powers written in plain rules text and turns them into abilities (the spare star sets, tools/star_sets.py).

A star is one line of rules text; the text the player reads and what the engine does come from the same words, so they
cannot drift apart. Anything this file does not understand is an error, never a guess.

    Round Start: Deal 1 to all enemies and grant your champions +1|+1.
    When you summon a Drake, grant it +2|+1 and Overwhelm this round. If you have 5 or more allies, Rally (once a round).
    Every 4th time an ally dies, summon a Bone Guard.            (a meter, shown under the deck: named after the star)
    Every 5 Pride, grant all allies +2|+2.                       (a counter of the champion's own)
    Round Start: Choose Sword [grant all allies +1|+1] or River [heal your Nexus 4].
    Round End: Heal your Nexus 1 for each ally (up to 4).

Sentences: "<header>: effects." or "When ..., effects." or "Every Nth time ..., effects."; a sentence without a header
goes on with the last one. "If ..., effects" puts a condition on the effects of its own sentence. Effects are joined
with "and" or ";". See HEADERS, _measure, _target, _condition and _effect for the words.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import star_rewrite as sr  # noqa: E402

VERBS = ("grant|give|deal|heal|draw|summon|create|kill|discard|revive|advance|refill|gain|add|shuffle|your|the|I get|drain|"
         "choose|steal|seize|transform|cast|duel|swell|copy|it|one at random|if|cleanse|raise|invert|remove|reduce|take|they|set|"
         "put|ring|sing|you|swap|execute|shatter|destroy|conjure|mark|plant|write|charge|turn|spend|play|enter|batter|change|bide|"
         "recruit|rally|foresee|frostbite|shatter|toss|swell|stun|silence|recall|obliterate|capture|forge|a random|"
         "Awakening|claim|build|study|lay|bide|graft|hone|outfit|use|make|knot|amalgam|rewrite|reprise|ripen|spill|call|melt|guard|overclock|feed|batter|iterate|unweave|ring|Harmonize|Rally|Frostbite|Foresee|Stun|Recall|Silence|Obliterate|Forge|Conjure|Recruit|Toss|Capture|Cleanse|Execute|Invert|"
         "install|Graft|Harmonize|Amalgam|Ripen|Iterate|Rewrite|Unweave|Unveil|Reprise|Tumble|Volley|Hone|Outfit|Reflect|Study|Discord|"
         "Distort|Coalesce|Install|Overcharge|Spill|Bide|Ring|Gambit|Batter|Climb|Herd|Knot|Seize|Filch|Steal|Draw|Deal|Grant|Choose")

SINGULAR = {"allies": "ally", "enemies": "enemy", "wolves": "wolf", "thieves": "thief", "elves": "elf", "witches": "witch",
            "corpses": "corpse", "larvae": "larva", "sheep": "sheep"}
NUM = {"a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6}


def low_echo(t):
    return t.lower().startswith('your "')


class Unknown(Exception):
    pass


def slug(name):
    return re.sub(r"[^a-z0-9]+", "_", name.lower().replace("'", "")).strip("_")


def norm(name):
    return re.sub(r"[^a-z0-9 ]", "", name.lower().replace("-", " ").replace("'", "")).strip()


def singular(word):
    w = word.strip()
    low = w.lower()
    if low in SINGULAR:
        return SINGULAR[low]
    if " " in w and low.rsplit(" ", 1)[1] in SINGULAR:
        return w.rsplit(" ", 1)[0] + " " + SINGULAR[low.rsplit(" ", 1)[1]].capitalize()
    if low.endswith("ies"):
        return w[:-3] + "y"
    if low.endswith("ves"):
        return w[:-3] + "f"
    if low.endswith("ses") or low.endswith("xes") or low.endswith("ches") or low.endswith("shes"):
        return w[:-2]
    if low.endswith("s") and not low.endswith("ss"):
        return w[:-1]
    return w


class Words:
    """Names of every card, subtype and keyword, looked up for one champion (its own pack and tokens first)."""

    def __init__(self):
        self.cards = sr._load("cards")
        self.champs = sr._load("champions")
        self.subtypes = sr._load("subtypes")
        self.keywords = sr._load("keywords")
        self.by_card, self.by_sub, self.by_kw = {}, {}, {}
        for cid, c in self.cards.items():
            self.by_card.setdefault(norm(c["name"]), []).append(cid)
        for sid, s in self.subtypes.items():
            self.by_sub.setdefault(norm(s.get("name", sid)), []).append(sid)
            self.by_sub.setdefault(norm(sid.split(":")[-1].replace("_", " ")), []).append(sid)
        for kid, k in self.keywords.items():
            self.by_kw.setdefault(norm(k["name"]), []).append(kid)

    def _pick(self, table, name, pack, land=""):
        of = re.sub(r"^(.+?) (of|from|to|with) ", lambda m: "%s %s " % (singular(m.group(1)), m.group(2)), name)    # "Lambs of the Altar"
        for n in (norm(name), norm(singular(name)), norm(of)):
            ids = table.get(n, [])
            if ids:
                def rank(i):
                    c = self.cards.get(i, {}) if table is self.by_card else {}
                    return (0 if i.startswith(pack + ":") else 1 if i.startswith("base:") or ":" not in i else 2,
                            0 if not land or c.get("region") == land else 1, 1 if c.get("champion") else 0, len(i), i)
                return sorted(ids, key=rank)[0]
        return None


class Star:
    """One star being read: collects abilities."""

    def __init__(self, words, champ, name, labels, verbs=()):
        self.w, self.champ, self.name, self.labels = words, champ, name, labels
        self.verbs = list(verbs)     # the champion's own verbs: (pattern, what it means in plain words)
        self.pack = champ["id"].split(":")[0]
        self.land = champ.get("region", "")
        self.short = champ["id"].split(":", 1)[1].replace("champ_", "")
        self.meters = 0
        self.last = None
        self.it = None               # who "it" is: None = the unit of the event, "ally"/"enemy" = the unit just reached, "lost"
        self.card_mode = False       # a signature card: "me", "I get", "Attack:"
        self.chosen = None           # what a spell's player picks (ally_unit, enemy_unit, any_unit)
        self.extra, self.round_counts = [], {}
        self.used, self.raised = set(), set()

    # ---------------------------------------------------------------------------------------------- names
    def card(self, name):
        return self.w._pick(self.w.by_card, name, self.pack, self.land)

    def subtype(self, name):
        name = re.sub(r"\s+(ally|allies|unit|units|follower|followers)$", "", name.strip())
        s = self.w._pick(self.w.by_sub, name, self.pack)
        return s

    def keyword(self, name):
        k = self.w._pick(self.w.by_kw, name, self.pack)
        # a keyword of another pack would not load without it
        if k and ":" in k and k.split(":")[0] not in (self.pack, "base"):
            return None
        return k

    def label(self, text):
        t = norm(text)
        for cand in (t, norm(singular(text))):
            if cand in self.labels:
                return self.labels[cand]
        return None

    def meter_name(self):
        self.meters += 1
        words = slug(self.name).split("_")
        if words[0] in ("a", "an", "the") and len(words) > 1:
            words = words[1:]
        while len(" ".join(words)) > 22 or words[-1] in ("a", "an", "the", "of", "that", "and", "in", "is", "to", "before", "for"):
            words.pop()   # it stands under the deck pile, with its numbers: 26 letters are the most that fit
        return "%s_%s%s" % (self.short.split("_")[0], "_".join(words), "" if self.meters == 1 else "_%d" % self.meters)

    # ------------------------------------------------------------------------------------------- triggers
    def header(self, t):
        """'you summon an ally' -> (trigger, conditions)"""
        t = t.strip().rstrip(",:")
        low = t.lower()
        m = re.fullmatch(r"you play the (\d)(?:nd|rd|th) card of a round", low)
        if m:
            return "card_played", [{"type": "compare", "left": {"counter": "cards_played_round"}, "op": "==", "right": int(m.group(1))}]
        m = re.fullmatch(r"you cast a spell that costs (\d+) or (more|less)", low)
        if m:
            return "spell_cast", [{"type": "compare", "left": {"event_cost": True}, "op": ">=" if m.group(2) == "more" else "<=", "right": int(m.group(1))}]
        if low == "you pay a bribe":
            return "card_played", [{"type": "bribed"}]
        if low == "you hit a jackpot":
            return "count_raised", [{"type": "compare", "left": {"counter_steps": "jackpots", "every": 1}, "op": ">=", "right": 1}]
        if low == "you play a surged card":
            return "card_played", [{"type": "surged"}]
        if low == "you play a card from an edge of your hand":
            return "card_played", [{"type": "played_from_edge"}]
        for pat, trig in HEADERS:
            m = re.fullmatch(pat, low)
            if m:
                conds = []
                if m.groups() and m.group(1):
                    what = t[m.start(1):m.end(1)]
                    conds = self.what(what, trig)
                    if trig == "ally_dies" and what.lower().endswith("enemy"):
                        trig = "enemy_dies"
                    if trig in ("ally_dies", "enemy_dies") and any(isinstance(c.get("left"), dict) and c["left"].get("stat") == "power" for c in conds):
                        raise Unknown("the Power of a unit that is gone: ask for its cost")
                return trig, conds
        raise Unknown("header: " + t)

    def what(self, w, trig):
        """The filter of a header: 'a Drake', 'an ally with Elusive', 'a champion', 'a spell'..."""
        another = w.strip().lower().startswith("another ")
        w = re.sub(r"^(a|an|another|the)\s+", "", w.strip(), flags=re.I)
        low = w.lower()
        if trig == "spell_cast":
            if low != "ally":
                raise Unknown("cast on: " + w)
            return [{"type": "event_unit_is_ally"}]
        if self.card_mode and another and low in ("ally", "unit"):
            return [{"type": "event_is_other"}]
        if low in ("ally", "allies", "unit", "card", "enemy", "ally unit") and trig != "card_played":
            return []
        if low == "card":
            return []
        if low in ("champion", "one of your champions"):
            return [{"type": "event_card_is_champion"}] if trig in ("card_played", "card_drawn", "card_discarded", "card_created", "ally_dies", "enemy_dies") \
                else [{"type": "event_unit_is_champion"}]
        if low in ("unit", "spell", "equipment", "landmark"):
            return [{"type": "event_card_type", "card_type": low}]
        if low == "follower":
            return [{"type": "event_card_type", "card_type": "unit"}, {"type": "not", "condition": {"type": "event_card_is_champion"}}]
        m = re.fullmatch(r"(?:ally|enemy|unit|card) that costs (\d+) or (more|less)", low)
        if m:
            return [{"type": "compare", "left": {"event_cost": True}, "op": ">=" if m.group(2) == "more" else "<=", "right": int(m.group(1))}]
        m = re.fullmatch(r"(?:ally|enemy|unit) with (\d+) or more power", low)
        if m:
            return [{"type": "compare", "left": {"stat": "power", "of": "event_unit"}, "op": ">=", "right": int(m.group(1))}]
        m = re.fullmatch(r"(?:ally|enemy|unit) with (\d+) or less power", low)
        if m:
            return [{"type": "compare", "left": {"stat": "power", "of": "event_unit"}, "op": "<=", "right": int(m.group(1))}]
        m = re.fullmatch(r"(?:ally|enemy|unit) with (.+)", w, flags=re.I)
        if m:
            k = self.keyword(m.group(1))
            if not k:
                raise Unknown("keyword: " + m.group(1))
            return [{"type": "event_unit_has_keyword", "keyword": k}]
        m = re.fullmatch(r"(.+) (?:ally|unit|enemy)", w, flags=re.I)
        if m and norm(m.group(1)) == "equipped":
            return [{"type": "compare", "left": {"stat": "equipped", "of": "event_unit"}, "op": ">=", "right": 1}]
        if m and not self.subtype(m.group(1)):
            k = self.keyword(m.group(1))
            if k:
                return [{"type": "event_unit_has_keyword", "keyword": k}]
        c = self.card(w)
        if c and not self.w.cards[c].get("champion"):
            return [{"type": "event_card_is", "card": c}]
        s = self.subtype(w)
        if s:
            # a kill's card is the one that was killed: ask the killer itself
            return [{"type": "event_unit_subtype" if trig == "ally_kills" else "event_card_subtype", "subtype": s}]
        raise Unknown("filter: " + w)

    # -------------------------------------------------------------------------------------------- targets
    def target(self, t):
        """The last group named is what 'they' and 'them' stand for."""
        low = t.strip().lower()
        if low in ("they", "them") and self.last:
            return dict(self.last)
        if low == "it" and self.it and not self.chosen:
            if self.it == "lost":
                raise Unknown("'it' after a limit: another ability cannot know which unit that was")
            if self.it == "nobody":
                raise Unknown("'it': nobody has been named yet")
            return {"target": "reached"}
        out = self.target_of(t)
        if out["target"] in ("all_allies", "ally_champions", "all_equipped_allies", "attacking_allies", "all_enemies"):
            self.last = dict(out)
        return out

    def target_of(self, t):
        """'your Drakes' -> {"target": ..., filters}"""
        t = t.strip()
        low = t.lower()
        if self.card_mode and low == "me":
            return {"target": "self"}
        if self.card_mode == "spell" and low in ("an ally", "an enemy", "a unit"):
            self.chosen = {"an ally": "ally_unit", "an enemy": "enemy_unit", "a unit": "any_unit"}[low]
            return {"target": "chosen"}
        if self.card_mode == "spell" and low == "it" and self.chosen:
            return {"target": "chosen"}
        if self.card_mode and low in ("other allies", "all other allies", "your other allies"):
            return {"target": "other_allies"}
        if low in TARGETS:
            return dict({"target": TARGETS[low]})
        m = re.fullmatch(r"(?:your|all) allies with (\d+) or less power", low)
        if m:
            return {"target": "all_allies", "max_power": int(m.group(1))}
        m = re.fullmatch(r"(?:your|all) allies with (\d+) or more power", low)
        if m:
            return {"target": "all_allies", "min_power": int(m.group(1))}
        m = re.fullmatch(r"(?:all )?enemies with (\d+) or less power", low)
        if m:
            return {"target": "all_enemies", "max_power": int(m.group(1))}
        m = re.fullmatch(r"(?:your|all) (?:allies|units) with (.+)", t, flags=re.I)
        if m and self.keyword(m.group(1)):
            return {"target": "all_allies", "with_keyword": self.keyword(m.group(1))}
        m = re.fullmatch(r"(?:all )?enemies with (.+)", t, flags=re.I)
        if m and self.keyword(m.group(1)):
            return {"target": "all_enemies", "with_keyword": self.keyword(m.group(1))}
        m = re.fullmatch(r"your (.+?)(?: allies| units)?", t, flags=re.I)
        if m:
            s = self.subtype(m.group(1))
            if s:
                return {"target": "all_allies", "with_subtype": s}
            k = self.keyword(m.group(1))
            if k:
                return {"target": "all_allies", "with_keyword": k}
        raise Unknown("target: " + t)

    # ------------------------------------------------------------------------------------------- measures
    def measure(self, t):
        """'ally', 'card in your hand', 'Pride', 'ally that died this round' -> value"""
        t = t.strip()
        low = t.lower()
        if low in MEASURES:
            return MEASURES[low]
        m = re.fullmatch(r"(.+) this round", low)
        if m and m.group(1) in ROUND_COUNTS:
            trig = ROUND_COUNTS[m.group(1)]
            name = "%s_%s_round" % (self.short, trig)
            if name not in self.round_counts:
                self.round_counts[name] = trig
            return {"counter": name}
        l = self.label(t)
        if l:
            self.used.add(l)
            return {"counter": l}
        m = re.fullmatch(r"(.+?) in your (hand|deck)", t, flags=re.I)
        if m and self.subtype(m.group(1)):
            return {"subtype_count": self.subtype(m.group(1)), "in": m.group(2).lower()}
        m = re.fullmatch(r"dead (.+)", t, flags=re.I)
        if m and self.subtype(m.group(1)):
            return {"subtype_count": self.subtype(m.group(1)), "in": "dead"}
        m = re.fullmatch(r"(.+?) (?:it has|on it)", t, flags=re.I)
        if m:
            if m.group(1).lower() in ("power", "health"):
                return {"stat": m.group(1).lower(), "of": "event_unit"}
            if self.keyword(m.group(1)):
                return {"stacks": self.keyword(m.group(1)), "of": "event_unit"}
        s = self.subtype(t)
        if s:
            return {"subtype_count": s, "in": "board"}
        raise Unknown("measure: " + t)

    # ----------------------------------------------------------------------------------------- conditions
    def condition(self, t):
        t = t.strip()
        low = t.lower()
        if low in CONDITIONS:
            return CONDITIONS[low]
        m = re.fullmatch(r"(?:you have |with )?(\d+) or (more|fewer|less) (.+)", t, flags=re.I)
        if m:
            what = m.group(3)
            if what.lower() in ("health", "nexus health"):
                left = {"nexus": "own"}
            else:
                left = self.plural_measure(what)
                if "subtype_count" in left and left.get("in") == "board":
                    self.last = {"target": "all_allies", "with_subtype": left["subtype_count"]}
                elif left == {"count": "equipped_allies"}:
                    self.last = {"target": "all_equipped_allies"}
                elif left == {"count": "allies"}:
                    self.last = {"target": "all_allies"}
            return {"type": "compare", "left": left, "op": ">=" if m.group(2).lower() == "more" else "<=", "right": int(m.group(1))}
        m = re.fullmatch(r"you have no (.+)", t, flags=re.I)
        if m:
            return {"type": "compare", "left": self.plural_measure(m.group(1)), "op": "<=", "right": 0}
        m = re.fullmatch(r"you have an? (.+)", t, flags=re.I)
        if m:
            return {"type": "compare", "left": self.measure(m.group(1)), "op": ">=", "right": 1}
        m = re.fullmatch(r"the enemy has (\d+) or (more|fewer) (units|cards in hand)", low)
        if m:
            return {"type": "compare", "left": {"count": "enemies" if m.group(3) == "units" else "enemy_hand"},
                    "op": ">=" if m.group(2) == "more" else "<=", "right": int(m.group(1))}
        m = re.fullmatch(r"you (?:cast|played|have cast|have played) (\d+) or more (spells|cards) this round", low)
        if m:
            return {"type": "compare", "left": {"counter": "spells_cast_round" if m.group(2) == "spells" else "cards_played_round"},
                    "op": ">=", "right": int(m.group(1))}
        m = re.fullmatch(r"it cost(?:s|ed)? (\d+) or (more|less)", low)
        if m:
            return {"type": "compare", "left": {"event_cost": True}, "op": ">=" if m.group(2) == "more" else "<=", "right": int(m.group(1))}
        m = re.fullmatch(r"it is round (\d+) or later", low)
        if m:
            return [{"type": "compare", "left": {"round": True}, "op": ">=", "right": int(m.group(1))}]
        m = re.fullmatch(r"it has (\d+) or more (power|health)", low)
        if m:
            return {"type": "compare", "left": {"stat": m.group(2), "of": "event_unit"}, "op": ">=", "right": int(m.group(1))}
        m = re.fullmatch(r"it (?:has|had) (.+)", t, flags=re.I)
        if m and self.keyword(m.group(1)):
            return {"type": "event_unit_has_keyword", "keyword": self.keyword(m.group(1))}
        m = re.fullmatch(r"it (?:is|was) (not )?(an? .+)", t, flags=re.I)
        if m:
            cs = self.what(m.group(2), "x")
            c = cs[0] if len(cs) == 1 else None
            if c is None:
                raise Unknown("condition: " + t)
            return {"type": "not", "condition": c} if m.group(1) else c
        m = re.fullmatch(r"(?:one of your champions|(.+)) is on board", t, flags=re.I)
        if m:
            return {"type": "champion_on_board"}
        raise Unknown("condition: " + t)

    def plural_measure(self, t):
        low = t.lower()
        if low in PLURALS:
            return PLURALS[low]
        l = self.label(t)
        if l:
            self.used.add(l)
            return {"counter": l}
        m = re.fullmatch(r"(.+?)( in your (?:hand|deck))", t, flags=re.I)
        if m:
            return self.measure(singular(m.group(1)) + m.group(2))
        try:
            return self.measure(singular(t))
        except Unknown:
            return self.measure(t)

    # -------------------------------------------------------------------------------------------- effects
    def effects(self, t):
        """'deal 1 to all enemies and draw 1' -> [effects]"""
        t = t.strip().rstrip(".").strip()
        m = re.match(r"(?:if|with) (.+?),? (?:then )?(?:otherwise)?$", t, flags=re.I)
        m = re.match(r"(if|with) ((?:(?!, ).)+), (.+)$", t, flags=re.I)
        if m:
            conds = [self.condition(c) for c in re.split(r" and (?=you |your |it |the enemy )", m.group(2))]
            out = []
            for e in self.effects(m.group(3)):
                e = dict(e)
                e["conditions"] = conds + e.get("conditions", [])
                out.append(e)
            return out
        out = []
        verb, last, count = "", "", 0
        for part in self.split(t):
            m = re.match(r"(grant|give|heal)\b", part, flags=re.I)
            verb = m.group(1) if m else verb
            try:
                new = self.effect(part)
            except Unknown:
                if m:
                    raise
                try:
                    if not verb:
                        raise Unknown("effect: " + part)
                    new = self.effect(verb + " " + part)      # "grant your Knights Tough and your champions +1|+1"
                except Unknown:
                    if not last:
                        raise
                    new = self.effect(last + " and " + part)  # "deal 1 to all enemies and the enemy Nexus"
                    out = out[:-count]
            out += new
            self.follow(new)
            last, count = part, len(new)
        return out

    def follow(self, effects):
        """Whom 'it' (and 'them' after a summon) means from here on."""
        for e in effects:
            if e["op"] in ("summon", "summon_copy", "recruit", "revive"):
                self.it, self.last = "ally", {"target": "reached"}
            elif e["op"] == "repeat" and e["effects"][0]["op"] == "summon":
                self.it, self.last = "ally", {"target": "reached"}
            elif e["op"] in ("kill", "obliterate", "capture", "recall"):
                continue
            elif e.get("target") in ONE_ALLY:
                self.it = "ally"
            elif e.get("target") in ONE_ENEMY:
                self.it = "ally" if e["op"] == "steal_unit" else "enemy"

    def split(self, t):
        hidden = []

        def hide(m):
            hidden.append(m.group(0))
            return "\x00%d\x00" % (len(hidden) - 1)

        t = re.sub(r"\[[^\]]*\]", hide, t)
        parts = re.split(r"; (?:then |and )?|,? and then |, then |(?:,? and |, )(?=(?:%s)\b)" % "|".join([VERBS] + [re.match(r"[\w' -]+", v[0]).group(0).strip() for v in self.verbs]), t)
        out = []
        for p in parts:
            p = re.sub("\x00(\\d+)\x00", lambda m: hidden[int(m.group(1))], p).strip()
            if p:
                out.append(p)
        return out

    def scaled(self, n, scale):
        if scale is None:
            return n
        return scale if n == 1 else {"mul": [scale, n]}

    def effect(self, t):
        t = t.strip().rstrip(".").strip()
        for pat, means in self.verbs:
            m = re.fullmatch(pat, t, flags=re.I)
            if m:
                return self.effects(re.sub(r"\$(\d)", lambda g: m.group(int(g.group(1))), means))
        # twice / three times
        m = re.fullmatch(r"(.+?),? (twice|3 times|three times)", t, flags=re.I)
        if m and not low_echo(t):
            return [{"op": "repeat", "times": 2 if m.group(2).lower() == "twice" else 3, "effects": self.effect(m.group(1))}]
        if self.card_mode:
            t = re.sub(r"^I get ", "Grant me ", t)
        # '+1|+1 for every 3 allies (up to 4) and Overwhelm': the keyword goes to the same units
        m = re.fullmatch(r"((?:grant|give|they get|your|all) .+? for (?:each|every) .+?(?: \(up to \d+\))?) and ((?-i:[A-Z]).+)", t, flags=re.I)
        if m:
            first = self.effect(m.group(1))
            who = {k: first[0][k] for k in ("target", "with_subtype", "with_keyword", "max_power") if k in first[0]}
            self.last = who
            return first + self.grant("them", m.group(2), None)
        scale = None
        m = re.fullmatch(r"(.+?),? (?:for each|for every (\d+)) (.+?)(?: \(up to (\d+)\))?", t, flags=re.I)
        if m:
            scale = self.plural_measure(m.group(3)) if m.group(2) else self.measure(m.group(3))
            if m.group(2):
                scale = {"div": [scale, int(m.group(2))]}
            if m.group(4):
                scale = {"min": [scale, int(m.group(4))]}
            t = m.group(1)
        low = t.lower()
        # 'the costliest card in your hand costs 2 less and gets +3|+3' (the cheaper card keeps being the costliest: buff first)
        m = re.fullmatch(r"(.+? in your hand) costs? (\d+) less and gets? (\+\d+\|\+\d+)", t, flags=re.I)
        if m:
            return self.effect("%s gets %s" % (m.group(1), m.group(3))) + self.effect("%s costs %s less" % (m.group(1), m.group(2)))
        # choices
        m = re.match(r"(choose|one at random:?)\b(.*)$", t, flags=re.I | re.S)
        if m and "[" in t:
            opts = re.findall(r"([^\[\],]*?)\s*\[([^\]]*)\]", m.group(2))
            lists, labels = [], []
            for name, body in opts:
                name = re.sub(r"^\s*(?:,|or|and)\s+", "", name.strip() + " ").strip()
                name = re.sub(r"^or ", "", name)
                lists.append(self.effects(body))
                labels.append("%s: %s." % (name[:1].upper() + name[1:], body[:1].upper() + body[1:]))
            if low.startswith("choose"):
                return [{"op": "choose_one", "options": lists, "labels": "\n".join(labels)}]
            return [{"op": "choose_random", "options": lists}]
        for pat, fn in PHRASES:
            m = re.fullmatch(pat, t, flags=re.I)
            if m:
                r = fn(self, m, scale)
                if r is not None:
                    return r if isinstance(r, list) else [r]
        raise Unknown("effect: " + t)

    def grant_any(self, t, scale):
        """'your Drakes +1|+1 and Tough': the first place where a target ends and what it gets begins"""
        why = None
        for m in re.finditer(r" (?=[+-]\d|\d+ [A-Z]|[A-Z])", t):
            try:
                return self.grant(t[:m.start()], t[m.end():], scale)
            except Unknown as e:
                why = e
        raise why or Unknown("grant: " + t)

    def grant(self, who, what, scale):
        """'your Drakes', '+1|+1, Tough and Fury this round'"""
        rnd = False
        m = re.fullmatch(r"(.+?) this round and (.+)", what, flags=re.I)
        if m:                                        # "Barrier this round and +1|+1"
            return self.grant(who, m.group(1) + " this round", scale) + self.grant(who, m.group(2), scale)
        m = re.fullmatch(r"(.+?) this round", what, flags=re.I)
        if m:
            rnd, what = True, m.group(1)
        else:
            m = re.fullmatch(r"(.+?) for good", what, flags=re.I)
            if m:
                what = m.group(1)
        times = 1
        m = re.fullmatch(r"(\d) random (allies|enemies)", who.strip(), flags=re.I)
        if m:
            times, who = int(m.group(1)), "a random " + ("ally" if m.group(2).lower() == "allies" else "enemy")
        dur = "round" if rnd else "permanent"
        tgt = self.target(who)
        foe = self.it == "enemy" if tgt["target"] == "reached" else tgt["target"] in ONE_ENEMY + ("all_enemies", "frostbitten_enemies", "stunned_enemies") \
            or tgt["target"] == "chosen" and self.chosen == "enemy_unit"
        out = []
        for bit in re.split(r", (?:and )?| and ", what):
            bit = bit.strip()
            m = re.fullmatch(r"([+-]\d+)\|([+-]\d+)", bit)
            if m:
                a, b = int(m.group(1)), int(m.group(2))
                if foe == (a + b > 0) and tgt["target"] != "event_unit":
                    raise Unknown("%s for the wrong side: %s %s" % (bit, who, what))
                out.append(dict({"op": "buff"}, **tgt, power=self.scaled(a, scale) if a else 0, health=self.scaled(b, scale) if b else 0,
                                duration=dur))
                continue
            m = re.fullmatch(r"(?:(\d+) )?(.+?)(?: (\d+))?", bit)
            k = self.keyword(m.group(2))
            if not k:
                raise Unknown("keyword: " + bit)
            if tgt["target"] != "event_unit" and foe != bool(self.w.keywords[k].get("harmful")):
                raise Unknown("%s for the wrong side: %s %s" % (bit, who, what))
            n = m.group(1) or m.group(3)
            if n or self.w.keywords[k].get("stacking"):
                out.append(dict({"op": "add_stacks"}, **tgt, keyword=k, amount=self.scaled(int(n or 1), scale)))
                if rnd:
                    raise Unknown("stacks do not last a round: " + bit)
            else:
                out.append(dict({"op": "grant_keyword"}, **tgt, keyword=k, duration=dur))
        if times > 1:
            if len(out) > 1:   # both on the same random unit cannot be promised
                raise Unknown("random units take one thing at a time")
            return [{"op": "repeat", "times": times, "effects": out}]
        return out

    def add(self, n, what, scale):
        l = self.label(what)
        if not l:
            l = "%s_%s" % (self.short, slug(singular(what)))
            self.labels[norm(what)] = l
            self.labels[norm(singular(what))] = l
        self.raised.add(l)
        return {"op": "add_counter", "counter": l, "amount": self.scaled(n, scale)}

    # ------------------------------------------------------------------------------------------- the star
    def read(self, text):
        text = text.strip()
        abilities = []
        cur = None
        for sentence in re.split(r"(?<=[.\)])\s+(?=[A-Z])", text):
            s = sentence.strip()
            if not s:
                continue
            heads, body = self.head(s)
            if heads is None and cur is None and re.match(r"Your \"when ", s):
                heads = [("game_start", [])]      # a rule of the battle: "Your 'when you equip an ally' effects go off twice"
            if heads is None and cur is None:
                raise Unknown("no header: " + s)
            fresh = heads is not None
            if fresh:
                trig = heads[0][1][0]["trigger"] if heads[0][0] == "_meter" else heads[0][0]
                conds = heads[0][1] if heads[0][0] != "_meter" else ()
                self.it = "nobody" if trig in NO_UNIT or trig == "spell_cast" and not conds else None
                cur = [[trig, conds, None] for trig, conds in heads]
            for effs, limit in self.limited(body, cur[0][2]):
                for h in cur:
                    if limit:                     # a limit covers its own effect, which is then an ability of its own
                        abilities.append(self.ability(h[0], h[1], effs, limit))
                    elif h[2] is None:
                        h[2] = self.ability(h[0], h[1], effs, {})
                        abilities.append(h[2])
                    else:
                        h[2]["effects"] += effs
        for name, trig in self.round_counts.items():
            abilities.insert(0, {"trigger": trig, "effects": [{"op": "add_counter", "counter": name, "amount": 1}]})
            abilities.append({"trigger": "round_start", "effects": [
                {"op": "add_counter", "counter": name, "amount": {"mul": [{"counter": name}, -1]}}]})
        return abilities

    def limited(self, body, going_on=None):
        """'heal it 2 and draw 1 (once a round)' -> [(the heal, {}), (the draw, {"per_round": 1})]. A limit covers what
        stands right before it: the last thing done, or everything when that belongs together ('summon a Wisp and
        grant it +1|+1 (twice a round)', a sentence with 'If')."""
        out = []
        at = 0

        def cut():
            self.it = "lost" if self.it in ("ally", "enemy") else self.it

        for m in re.finditer(r"\s*\((once|twice|(\d) times) a (round|battle)\)", body):
            piece = re.sub(r"^(,? and |; |, )", "", body[at:m.end()].strip() and body[at:m.start()])
            at = m.end()
            n = 1 if m.group(1) == "once" else 2 if m.group(1) == "twice" else int(m.group(2))
            limit = {"per_round" if m.group(3) == "round" else "per_game": n}
            parts = self.split(piece)
            alone = len(parts) > 1 and not re.search(r"\b(it|them)$", parts[-1]) and not re.match(r"(if|with) ", piece, flags=re.I) \
                and re.match(r"(draw|refill|steal|filch|create|rally|recruit|foresee|discard|summon|revive|conjure|your strongest ally|the cost|take|gain|stun|silence|frostbite|shackle) ?", parts[-1], flags=re.I)
            if alone:
                k = piece.rindex(parts[-1])
                out.append((self.effects(re.sub(r"(,? and|;|,)( then)?\s*$", "", piece[:k])), {}))
                was = self.it
                cut()
                out.append((self.effects(parts[-1]), limit))
                self.it = was if self.it == "lost" else self.it
            else:
                if going_on is not None or out:
                    cut()
                out.append((self.effects(piece), limit))
                cut()
        rest = re.sub(r"^(,? and |; |, )", "", body[at:]).strip().rstrip(".").strip()
        if rest:
            out.append((self.effects(rest), {}))
        return out

    def ability(self, trig, conds, effs, limit):
        a = {"trigger": trig}
        if conds:
            a["conditions"] = list(conds)
        a["effects"] = list(effs)
        if limit:
            a["restriction"] = dict(limit)
        return a

    def head(self, s):
        """(list of (trigger, conditions), rest) or (None, s)"""
        if self.card_mode:
            m = re.match(r"(%s)[,:] (.+)$" % "|".join(sorted(SELF, key=len, reverse=True)), s, flags=re.S)
            if m:
                return [(SELF[m.group(1)], [])], m.group(2)
        m = re.match(r"(Game Start and Round Start|Game Start|Round Start and Round End|Round Start|Round End|Guard broken|Tumble): (.+)$", s, flags=re.S)
        if m:
            return [(PLAIN[h], []) for h in m.group(1).split(" and ")], m.group(2)
        s = re.sub(r"^Every (\d+(?:st|nd|rd|th)) ((?:%s)) that dies," % r"[\w' -]+?",
                   lambda m: "Every %s time %s %s dies," % (m.group(1), "an" if m.group(2)[0].lower() in "aeiou" else "a", m.group(2)), s)
        m = re.match(r"Every (\d+)(?:st|nd|rd|th) time (.+?)[,:] (.+)$", s, flags=re.S)
        if m:
            trig, conds = self.header(m.group(2))
            name = self.meter_name()
            self.extra.append(name)
            a = {"trigger": trig, "effects": [{"op": "add_counter", "counter": name, "amount": 1}]}
            if conds:
                a["conditions"] = conds
            self.pending = a
            return [("_meter", (a, name, int(m.group(1))))], m.group(3)
        m = re.match(r"Every (?:(\d+) )?([^,]+), (.+)$", s, flags=re.S)
        if m:
            l = self.label(m.group(2))
            if not l:
                raise Unknown("counter: " + m.group(2))
            self.used.add(l)
            return [("count_raised", [{"type": "compare", "left": {"counter_steps": l, "every": int(m.group(1) or 1)}, "op": ">=", "right": 1}])], m.group(3)
        m = re.match(r"When (.+?)[,:] (.+)$", s, flags=re.S)
        if m:
            heads = []
            for h in re.split(r" or (?=you |your |an? |another |one of |I )", m.group(1)):
                heads.append(self.header(h))
            return heads, m.group(2)
        return None, s


def _fix_meters(abilities):
    out = []
    for a in abilities:
        if a["trigger"] == "_meter":
            raise AssertionError
        out.append(a)
    return out


# Star.ability is told about meters here: the counting ability first, then the effects on every nth step.
_plain_ability = Star.ability


def _ability(self, trig, conds, effs, limit):
    if trig == "_meter":
        first, name, every = conds
        self.meter_abilities = getattr(self, "meter_abilities", [])
        if first not in self.meter_abilities:
            self.meter_abilities.append(first)
        a = {"trigger": "counter_added", "conditions": [{"type": "compare", "left": {"counter_steps": name, "every": every}, "op": ">=", "right": 1}],
             "effects": list(effs)}
        if limit:
            a["restriction"] = dict(limit)
        return a
    return _plain_ability(self, trig, conds, effs, limit)


Star.ability = _ability

# A signature card's own moments ("Attack: ..."), only for cards (Star.card_mode).
# Events with no unit in them: "it" means nothing there until an effect has reached somebody.
NO_UNIT = {"game_start", "round_start", "round_end", "foreseen", "nexus_damaged", "nexus_overheals", "nexus_half", "card_drawn", "card_discarded",
           "card_created", "enemy_draws", "enemy_discards", "ally_countdown_completes", "landmark_destroyed", "hex_bursts", "chime_rung", "ultimate_used",
           "guard_broken", "season_turns", "drumroll", "throne_changed", "throne_falls", "card_tumbles", "card_rewritten", "card_shuffled_in",
           "wyrm_wakes_on_enemy", "regalia_claimed", "gambit_pays", "enemy_plays", "you_steal", "count_raised",
           "scheme_announced", "scheme_bluffed", "scheme_landed", "scheme_stopped", "enemy_schemes"}

SELF = {"When summoned": "on_summon", "Play": "on_play", "Attack": "on_attack", "Block": "on_block", "Strike": "on_strike",
        "Nexus Strike": "on_nexus_strike", "Last Breath": "on_death", "Support": "on_support", "When I survive damage": "on_survive_damage",
        "When I kill a unit": "on_kill"}

PLAIN = {"Game Start": "game_start", "Round Start": "round_start", "Round End": "round_end", "Guard broken": "guard_broken"}

W = r"((?:an? |another |one of ).+?)"
HEADERS = [
    (r"you play a knot", "knot_played"), (r"you play a card on the beat", "on_beat"),
    (r"your champion uses its signature move", "signature_move"), (r"a beast bursts out", "beast_bursts"),
    (r"kindred wake", "ally_coalesces"), (r"an ally unveils", "ally_unveils"),
    (r"you summon " + W, "ally_summoned"),
    (r"you play " + W, "card_played"),
    (r"you cast a spell", "spell_cast"), (r"you cast a spell on " + W, "spell_cast"),
    (r"you draw a card()", "card_drawn"), (r"you draw " + W, "card_drawn"),
    (r"you discard a card()", "card_discarded"), (r"you discard " + W, "card_discarded"),
    (r"you create a card()", "card_created"), (r"you create " + W, "card_created"),
    (r"you foresee", "foreseen"),
    (r"you frostbite an enemy", "enemy_frostbitten"),
    (r"you equip an ally()", "ally_equipped"), (r"you equip " + W, "ally_equipped"),
    (r"you forge an ally()", "ally_forged"), (r"you forge", "ally_forged"), (r"you forge " + W, "ally_forged"),
    (r"you heal", "you_heal"), (r"you heal an ally", "you_heal"),
    (r"you heal your nexus past full", "nexus_overheals"), (r"your nexus is healed past full", "nexus_overheals"),
    (r"your nexus takes damage", "nexus_damaged"),
    (r"your nexus first falls to half", "nexus_half"),
    (r"(?:your champion levels up|i level up|one of your champions levels up)", "champion_levels_up"),
    (r"(?:an allied|a) countdown ends", "ally_countdown_completes"), (r"one of your landmarks goes off", "ally_countdown_completes"),
    (r"one of your landmarks is destroyed", "landmark_destroyed"),
    (r"you steal a card", "you_steal"), (r"you steal", "you_steal"), (r"you steal a card or unit", "you_steal"),
    (r"an ally captures a unit", "you_capture"), (r"you capture an enemy", "you_capture"), (r"you capture a unit", "you_capture"),
    (r"an ally wins a duel", "ally_wins_duel"),
    (r"an ally refuses to die", "ally_refuses_death"),
    (r"your rival dies", "on_rival_defeated"),
    (r"you graft", "ally_grafted"), (r"an ally throws its (?:equipment|weapon)", "ally_throws"),
    (r"an item on an ally is honed", "ally_honed"), (r"you hone an item", "ally_honed"),
    (r"a unit crosses to your side", "ally_joins"),
    (r"(?:one of your reflections shatters|a reflection shatters)", "reflection_shatters"),
    (r"a talisman lands on an ally", "talisman_rolled"),
    (r"you play a card on the beat", "on_beat"), (r"a drumroll sounds", "drumroll"),
    (r"the season turns", "season_turns"), (r"one of your masks shatters", "mask_shatters"),
    (r"you play a knot", "knot_played"), (r"the wyrm wakes on your opponent", "wyrm_wakes_on_enemy"),
    (r"one of your gambits comes true", "gambit_pays"),
    (r"your opponent plays a card()", "enemy_plays"), (r"your opponent plays " + W, "enemy_plays"),
    (r"your opponent draws a card", "enemy_draws"),
    (r"your opponent discards a card", "enemy_discards"),
    (r"a hex goes off", "hex_bursts"), (r"a fortune (?:goes off|comes true)", "hex_bursts"), (r"one of your hexes goes off", "hex_bursts"),
    (r"one of your chimes rings", "chime_rung"), (r"a chime rings", "chime_rung"),
    (r"a balloon pops", "balloon_pops"), (r"one of your balloons pops", "balloon_pops"),
    (r"a spot springs", "spot_springs"), (r"one of your spots springs", "spot_springs"),
    (r"an ally's barrier breaks", "ally_barrier_breaks"),
    (r"you invert a unit", "you_invert"), (r"an ally recurs", "ally_recurs"),
    (r"you claim the regalia", "regalia_claimed"),
    (r"(?:three allies|your allies) coalesce", "ally_coalesces"), (r"allies coalesce", "ally_coalesces"),
    (r"your partners join", "partners_join"), (r"you use a signature move", "signature_move"), (r"i use my signature move", "signature_move"),
    (r"one of your snares springs", "snare_sprung"), (r"a snare springs", "snare_sprung"),
    (r"an ally is unveiled", "ally_unveils"), (r"you unveil an ally", "ally_unveils"),
    (r"a card tumbles", "card_tumbles"), (r"you use your ultimate", "ultimate_used"),
    (r"you break the enemy's guard", "guard_broken"), (r"you change thrones", "throne_changed"), (r"a throne falls", "throne_falls"),
    (r"you rewrite a card", "card_rewritten"), (r"a beast bursts out", "beast_bursts"), (r"a beast bursts out of your deck", "beast_bursts"),
    (r"you shuffle a card into your deck", "card_shuffled_in"), (r"your nexus strikes a unit", "nexus_strikes_unit"),
    (r"an ally survives damage()", "ally_survives_damage"), (W + r" survives damage", "ally_survives_damage"),
    (r"an ally strikes the enemy nexus()", "ally_strikes_nexus"), (W + r" strikes the enemy nexus", "ally_strikes_nexus"),
    (r"an ally kills a unit()", "ally_kills"), (r"an ally kills an enemy()", "ally_kills"), (W + r" kills (?:a unit|an enemy)", "ally_kills"),
    (r"an enemy attacks", "enemy_attacks"), (r"an ally attacks()", "ally_attacks"), (W + r" attacks", "ally_attacks"),
    (r"an ally blocks()", "ally_blocks"), (W + r" blocks", "ally_blocks"),
    (r"an enemy dies()", "enemy_dies"), (r"(an enemy with .+) dies", "enemy_dies"),
    (r"an ally dies()", "ally_dies"), (W + r" dies", "ally_dies"),
    (r"an ally gains (.+)", "ally_gains_stacks"),
    (r"a round starts", "round_start"),
    # playing as a boss (tools/lair_bosses.py)
    (r"you announce a scheme", "scheme_announced"), (r"you bluff", "scheme_bluffed"),
    (r"one of your schemes lands", "scheme_landed"), (r"one of your schemes is stopped", "scheme_stopped"),
    (r"your opponent announces a scheme", "enemy_schemes"),
]

ONE_ALLY = ("strongest_ally", "weakest_ally", "random_ally", "strongest_other_ally", "weakest_other_ally", "leftmost_ally", "rightmost_ally",
            "centre_ally", "weakest_ally_follower", "strongest_ally_follower")
ONE_ENEMY = ("strongest_enemy", "weakest_enemy", "random_enemy", "strongest_enemy_follower", "weakest_enemy_follower", "random_enemy_follower")
TARGETS = {
    "all allies": "all_allies", "your allies": "all_allies", "each ally": "all_allies", "them": "event_unit",
    "all enemies": "all_enemies", "each enemy": "all_enemies", "it": "event_unit", "that ally": "event_unit", "the supported ally": "event_unit",
    "your champions": "ally_champions", "your champion": "ally_champions", "the champion": "ally_champions",
    "your strongest ally": "strongest_ally", "your weakest ally": "weakest_ally", "your strongest other ally": "strongest_other_ally",
    "the strongest enemy": "strongest_enemy", "the weakest enemy": "weakest_enemy", "a random enemy": "random_enemy",
    "a random ally": "random_ally", "your nexus": "own_nexus", "the enemy nexus": "enemy_nexus", "your landmarks": "all_ally_landmarks",
    "your equipped allies": "all_equipped_allies", "all your equipped allies": "all_equipped_allies", "me": "ally_champions", "your attacking allies": "attacking_allies", "attacking allies": "attacking_allies",
    "each frostbitten enemy": "frostbitten_enemies", "each stunned enemy": "stunned_enemies", "all frostbitten enemies": "frostbitten_enemies",
    "all stunned enemies": "stunned_enemies", "the strongest enemy follower": "strongest_enemy_follower",
    "the weakest enemy follower": "weakest_enemy_follower", "a random enemy follower": "random_enemy_follower",
    "your weakest follower": "weakest_ally_follower", "your strongest follower": "strongest_ally_follower",
    "your leftmost ally": "leftmost_ally", "your rightmost ally": "rightmost_ally", "your middle ally": "centre_ally",
    "its neighbours": "event_neighbours", "your masks": "all_ally_masks", "all enemy landmarks": "all_enemy_landmarks",
    "all units": "all_units", "your frostbitten allies": "frostbitten_allies", "your stunned allies": "stunned_allies",
    "your landmark closest to going off": "soonest_ally_landmark", "your nearest landmark": "soonest_ally_landmark",
    "your reflections": "enemy_reflections",
}

MEASURES = {
    "ally": {"count": "allies"}, "ally you have": {"count": "allies"}, "enemy": {"count": "enemies"}, "card in your hand": {"count": "hand"},
    "card in the enemy hand": {"count": "enemy_hand"}, "landmark": {"count": "landmarks"}, "landmark you have": {"count": "landmarks"},
    "equipped ally": {"count": "equipped_allies"}, "dead ally": {"count": "dead_allies"}, "mana gem": {"count": "gems"},
    "attacking ally": {"count": "attackers"}, "attacker": {"count": "attackers"}, "ally with 5 or more power": {"count": "strong_allies"},
    "spot on the enemy board": {"count": "spots"}, "keyword in your notebook": {"count": "notebook"}, "mask": {"count": "masks"},
    "spell mana": {"count": "spell_mana"}, "unspent mana": {"count": "mana"}, "round": {"round": True},
    "mana it cost": {"event_cost": True}, "mana it costs": {"event_cost": True}, "point of extra healing": {"event_amount": True},
    "point of damage": {"event_amount": True}, "health healed": {"event_amount": True}, "din": {"count": "din"},
    "spell you cast this round": {"counter": "spells_cast_round"}, "card you played this round": {"counter": "cards_played_round"},
    "ally that died this battle": {"counter": "allies_died"}, "enemy that died this battle": {"counter": "enemies_died"},
    "spell you cast this battle": {"counter": "spells_cast"}, "ally that has died": {"counter": "allies_died"},
    "enemy that has died": {"counter": "enemies_died"}, "nexus strike this round": {"counter": "nexus_strikes_round"},
    "ally that attacked this round": {"counter": "attacks_round"}, "attack this round": {"counter": "attacks_round"},
    "countdown that ended this round": {"counter": "countdowns_round"}, "champion level-up": {"counter": "champion_levelups"},
    "missing nexus health": {"sub": [{"nexus_max": "own"}, {"nexus": "own"}]}, "coin in your purse": {"purse": True},
    "point of nexus power": {"nexus_power": True}, "card you discarded this battle": {"counter": "cards_discarded"},
    "chime rung this round": {"counter": "chimes_rung_round"},
}
PLURALS = {
    "allies": {"count": "allies"}, "enemies": {"count": "enemies"}, "cards in hand": {"count": "hand"}, "cards in your hand": {"count": "hand"},
    "mana gems": {"count": "gems"}, "landmarks": {"count": "landmarks"}, "equipped allies": {"count": "equipped_allies"},
    "dead allies": {"count": "dead_allies"}, "cards in your deck": {"count": "deck"}, "cards left in the enemy deck": {"count": "enemy_deck"},
    "attacking allies": {"count": "attackers"}, "unspent mana": {"count": "mana"}, "spell mana": {"count": "spell_mana"},
    "allies with 5 or more power": {"count": "strong_allies"}, "spots on the enemy board": {"count": "spots"},
    "keywords in your notebook": {"count": "notebook"}, "masks": {"count": "masks"}, "missing nexus health": MEASURES["missing nexus health"],
    "spells cast": {"counter": "spells_cast"}, "spells you cast this battle": {"counter": "spells_cast"},
    "allies that died this battle": {"counter": "allies_died"}, "enemies that died this battle": {"counter": "enemies_died"},
    "gold in your purse": {"purse": True}, "power it has": {"stat": "power", "of": "event_unit"}, "health it has": {"stat": "health", "of": "event_unit"},
    "cards you played this round": {"counter": "cards_played_round"}, "spells you cast this round": {"counter": "spells_cast_round"},
    "cards you drew this battle": {"counter": "cards_drawn"}, "cards you discarded this battle": {"counter": "cards_discarded"},
    "din": {"count": "din"},
}
ROUND_COUNTS = {
    "ally that died": "ally_dies", "enemy that died": "enemy_dies", "ally you summoned": "ally_summoned", "ally that survived damage": "ally_survives_damage",
    "time an ally survived damage": "ally_survives_damage", "card you discarded": "card_discarded", "card you drew": "card_drawn",
    "card you created": "card_created", "ally you equipped": "ally_equipped", "ally that blocked": "ally_blocks", "enemy you frostbit": "enemy_frostbitten",
    "enemy you killed": "ally_kills", "card your opponent played": "enemy_plays", "time you healed": "you_heal", "time you foresaw": "foreseen",
    "unit an ally killed": "ally_kills", "time you were hit": "nexus_damaged",
}


def _cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


CONDITIONS = {
    "your nexus is at half health or less": _cmp({"nexus": "own"}, "<=", {"div": [{"nexus_max": "own"}, 2]}),
    "your nexus is above half health": _cmp({"nexus": "own"}, ">", {"div": [{"nexus_max": "own"}, 2]}),
    "your nexus is at full health": _cmp({"nexus": "own"}, ">=", {"nexus_max": "own"}),
    "your nexus has less health than the enemy nexus": _cmp({"nexus": "own"}, "<", {"nexus": "enemy"}),
    "you cast no spell this round": _cmp({"counter": "spells_cast_round"}, "<=", 0),
    "you cast a spell this round": _cmp({"counter": "spells_cast_round"}, ">=", 1),
    "you attacked this round": _cmp({"counter": "attacks_round"}, ">=", 1),
    "you didn't attack this round": _cmp({"counter": "attacks_round"}, "<=", 0),
    "you did not attack this round": _cmp({"counter": "attacks_round"}, "<=", 0),
    "you have the attack token": _cmp({"count": "attack_token"}, ">=", 1),
    "you do not have the attack token": _cmp({"count": "attack_token"}, "<=", 0),
    "you have unspent mana": _cmp({"count": "mana"}, ">=", 1),
    "your hand is empty": _cmp({"count": "hand"}, "<=", 0),
    "the enemy has no units": _cmp({"count": "enemies"}, "<=", 0),
    "the enemy has more units than you": _cmp({"count": "enemies"}, ">", {"count": "allies"}),
    "you have more units than the enemy": _cmp({"count": "allies"}, ">", {"count": "enemies"}),
    "you have exactly 1 ally": _cmp({"count": "allies"}, "==", 1),
    "it was the first card you played this round": _cmp({"counter": "cards_played_round"}, "==", 1),
    "it was the first spell you cast this round": _cmp({"counter": "spells_cast_round"}, "==", 1),
    "it was your first spell this round": _cmp({"counter": "spells_cast_round"}, "==", 1),
    "it was your second spell this round": _cmp({"counter": "spells_cast_round"}, "==", 2),
    "it was your third spell this round": _cmp({"counter": "spells_cast_round"}, "==", 3),
    "it was your second card this round": _cmp({"counter": "cards_played_round"}, "==", 2),
    "it was your third card this round": _cmp({"counter": "cards_played_round"}, "==", 3),
    "it is equipped": _cmp({"stat": "equipped", "of": "event_unit"}, ">=", 1),
    "it was equipped": _cmp({"stat": "equipped", "of": "event_unit"}, ">=", 1),
    "i am equipped": _cmp({"stat": "equipped", "of": "self"}, ">=", 1),
    "it is an ally": {"type": "event_unit_is_ally"},
    "the top card of your deck is a spell": {"type": "top_card_type", "card_type": "spell"},
    "the top card of your deck is a unit": {"type": "top_card_type", "card_type": "unit"},
    "you hold the regalia": {"type": "holds_regalia"},
    "the enemy holds the regalia": {"type": "holds_regalia", "side": "enemy"},
    "it was surged": {"type": "surged"}, "it was bribed": {"type": "bribed"}, "it came from an edge of your hand": {"type": "played_from_edge"},
    "you sit on the stone throne": {"type": "on_throne", "seat": 1}, "you sit on the glass throne": {"type": "on_throne", "seat": 2},
}

HAND = {
    "the cards in your hand": "hand", "your hand": "hand", "the units in your hand": "hand_units", "units in your hand": "hand_units",
    "the spells in your hand": "hand_spells", "spells in your hand": "hand_spells", "the champions in your hand": "hand_champions",
    "champions in your hand": "hand_champions", "a random card in your hand": "random_hand_card", "the newest card in your hand": "newest_hand_card",
    "the costliest card in your hand": "costliest_hand_card", "the costliest unit in your hand": "costliest_hand_unit",
    "cards in your hand": "hand", "the leftmost and rightmost cards in your hand": "hand_edges",
}


def _hand(star, t):
    low = t.lower().strip()
    if low in HAND:
        return HAND[low]
    m = re.fullmatch(r"(?:the )?(.+) in your hand", t.strip(), flags=re.I)
    if m and star.subtype(m.group(1)):
        return "hand_subtype:" + star.subtype(m.group(1))
    raise Unknown("hand: " + t)


def _n(x, d=1):
    if x is None or x == "":
        return d
    x = x.strip().lower()
    return NUM[x] if x in NUM else int(x)


def _card(star, name):
    c = star.card(name)
    if not c:
        raise Unknown("card: " + name)
    if ":" in c and c.split(":")[0] not in (star.pack, "base"):
        raise Unknown("card of another pack: " + c)
    return c


def _op(name, **params):
    return dict({"op": name}, **params)


def _t(op_name, m, star, group=1, **more):
    """an op on one target, '2 random enemies' too"""
    who = m.group(group).strip()
    r = re.fullmatch(r"(\d) random (enemies|allies)", who, flags=re.I)
    if r:
        one = _op(op_name, target="random_enemy" if r.group(2).lower() == "enemies" else "random_ally", **more)
        return [_op("repeat", times=int(r.group(1)), effects=[one])]
    parts = re.split(r" and (?=the |a |your |\d random )", who)
    if len(parts) > 1:
        return [e for p in parts for e in _t(op_name, re.match(r"(.+)", p), star, 1, **more)]
    return [dict(_op(op_name, **more), **star.target(who))]


def _damage(star, m, scale):
    more = re.fullmatch(r"(.+?) and (\d+) to (.+)", m.group(2))
    if more:
        first = _t("damage", re.match(r"()(.+)", more.group(1)), star, 2, amount=star.scaled(int(m.group(1)), scale))
        second = _t("damage", re.match(r"()(.+)", more.group(3)), star, 2, amount=star.scaled(int(more.group(2)), scale))
        return (first if isinstance(first, list) else [first]) + (second if isinstance(second, list) else [second])
    return _t("damage", m, star, 2, amount=star.scaled(int(m.group(1)), scale))


def _power_of(star, who):
    low = who.strip().lower()
    of = {"its": "event_unit", "your strongest ally's": "strongest_ally", "your champion's": "ally_champions", "the strongest enemy's": "strongest_enemy",
          "your weakest ally's": "weakest_ally"}
    if low not in of:
        raise Unknown("whose: " + who)
    return of[low]


def _strike(star, m, scale):
    who = star.target(m.group(1))
    if len(who) > 1 or who["target"].startswith("all_"):
        raise Unknown("strikes: " + m.group(1))
    return dict(_op("damage", amount={"stat": "power", "of": who["target"]}), **star.target(m.group(2)))


def _summon(star, m, scale):
    n = _n(m.group(1))
    out = _op("summon", card=_card(star, m.group(2)))
    if n != 1 or scale is not None:
        out["count"] = star.scaled(n, scale)
    if star.w.cards[out["card"]]["type"] not in ("unit", "landmark"):
        raise Unknown("summon a card that is no unit: " + out["card"])
    if scale is not None:      # none to count: none are made (count 0 still makes one)
        return _op("repeat", times=star.scaled(n, scale), effects=[_op("summon", card=out["card"])])
    return out


def _landmark(star, m, scale):
    if star.w.cards[_card(star, m.group(2))]["type"] != "landmark":
        raise Unknown("play a card that is no landmark: " + m.group(2))
    return _summon(star, m, scale)


def _summon_with(star, m, scale):
    """'summon a Drake and grant it Tough' is two effects; 'summon a Drake with +1|+1' is this one"""
    s = _summon(star, m, None)
    star.it = "ally"
    return [s] + [dict(e, target="summoned") for e in star.grant("it", m.group(3), scale)]


def _create(star, m, scale):
    n = _n(m.group(1))
    e = _op("create", card=_card(star, m.group(3)))
    if m.group(2):
        e["fleeting"] = True
    if scale is not None:
        return _op("repeat", times=star.scaled(n, scale), effects=[e])
    if n != 1:
        e["count"] = n
    return e


def _shuffle(star, m, scale):
    return _op("shuffle_into_deck", card=_card(star, m.group(2)), count=star.scaled(_n(m.group(1)), scale),
               side="own" if m.group(3).lower() == "your" else "enemy")


CNT = r"(a|an|one|two|three|four|\d+)"
def _random_card(cards):
    return lambda s, m, k: _op("choose_random", options=[[_op("create", card="expansion1:" + c)] for c in cards])


PHRASES = [
    (r"build a random Gizmo", lambda s, m, k: [
        _op("choose_random", options=[[_op("summon", card="forgotten:" + c)] for c in ("bottle_rocket", "cardboard_tank", "windup_bot")]),
        _op("add_counter", counter="gizmos", amount=1)]),
    (r"mark an? (Wet Floor|Bleach|Polish|Dust Sheet|Tidy Away)", lambda s, m, k: _op(
        "mark_spot", side="enemy", at="next_empty", keyword="forgotten:" + m.group(1).lower().replace(" ", "_"))),
    (r"lay an? (Doormat|Hearth Rug|Thick Pile|Underlay) under (.+)", lambda s, m, k: dict(
        _op("mark_spot", keyword="forgotten:" + m.group(1).lower().replace(" ", "_")), **s.target(m.group(2)))),
    (r"study all enemies", lambda s, m, k: _op("study", target="all_enemies")),
    (r"conjure a Hellforged Arm", lambda s, m, k: _op("conjure", card_type="equipment", subtype="arm")),
    (r"bide an? (.+) for (\d+) rounds?", lambda s, m, k: _op("bide", card=_card(s, m.group(1)), rounds=int(m.group(2)))),
    (r"graft your weakest follower into your strongest ally", lambda s, m, k: _op("graft", target="weakest_ally_follower", into="strongest_other_ally")),
    (r"hone every ally's items (\d+)", lambda s, m, k: _op("hone", target="all_allies", amount=int(m.group(1)), each=True)),
    (r"outfit (.+) with an? (common|rare|epic) item", lambda s, m, k: dict(_op("outfit", rarity=m.group(2).lower()), **s.target(m.group(1)))),
    (r"use a Talisman", lambda s, m, k: _op("talisman", count=1)),
    (r"(your weakest ally|your strongest ally) casts its Reflection", lambda s, m, k: dict(_op("reflect"), **s.target(m.group(1)))),
    (r"(your weakest ally|your strongest ally) summons (a|two) Masks? of itself", lambda s, m, k: dict(_op("masquerade", count=2 if m.group(2) == "two" else 1), **s.target(m.group(1)))),
    (r"the Din rises by (\d+)", lambda s, m, k: _op("din", amount=int(m.group(1)))),
    (r"make a Gambit that draws 1", lambda s, m, k: _op("gambit", pay=[_op("draw", amount=1)])),
    (r"knot your two cheapest cards(?: in hand)?", lambda s, m, k: _op("knot", pick="cheapest")),
    (r"create a random (Fleeting )?Pact", lambda s, m, k: _op("choose_random", options=[
        [_op("create", card="expansion1:pact_of_" + c, **({"fleeting": True} if m.group(1) else {}))] for c in ("blades", "plenty", "stone")])),
    (r"create an? (Fleeting )?Imre", lambda s, m, k: _op("create", card="expansion1:imre", **({"fleeting": True} if m.group(1) else {}))),
    (r"amalgam (\d+)", lambda s, m, k: _op("amalgam", count=int(m.group(1)), card="expansion1:vat_amalgam")),
    (r"rewrite a card(?: in your hand)?", lambda s, m, k: _op("rewrite", rewrite="any", ask=True)),
    (r"reprise your last (?:(\d+) )?spells?", lambda s, m, k: _op("reprise", pick="last", **({"count": int(m.group(1))} if m.group(1) else {}))),
    (r"ripen", lambda s, m, k: _op("ripen", amount=1)),
    (r"take (\d+) Crew off your allies", lambda s, m, k: _op("add_stacks", target="all_allies", keyword="expansion1:crew", amount=-int(m.group(1)))),
    (r"spill over (\d+)", lambda s, m, k: _op("spillover", below=int(m.group(1)))),
    (r"your beasts climb (\d+)", lambda s, m, k: _op("climb", amount=int(m.group(1)))),
    (r"call a Spirit", lambda s, m, k: _op("conjure", subtype="spirit_call", tokens=True)),
    (r"draw a Key Shard", lambda s, m, k: _op("draw", amount=1, subtype="keyshard")),
    (r"shuffle (\d+|a) Dollops? into your deck", lambda s, m, k: [
        _op("shuffle_into_deck", card="expansion1:dollop", side="own", count=_n(m.group(1))), _op("add_counter", counter="dollops", amount=_n(m.group(1)))]),
    (r"create a random Terrain", _random_card(["frozen_tundra", "glacier_field", "blizzard_pass", "hot_springs"])),
    (r"create a random Chronicle", _random_card(["tale_of_the_wandering_star", "ballad_of_twin_moons", "chronicle_of_the_falling_sky"])),
    (r"create a random Veiled card", _random_card(["hooded_smuggler", "cloaked_cutthroat", "fogbound_duelist"])),
    (r"create a random Key Shard", _random_card(["shard_of_embers", "shard_of_gales", "shard_of_night", "shard_of_rime", "shard_of_stone"])),
    (r"set an? (.+)", lambda s, m, k: _op("set_snare", card=_card(s, m.group(1)))),
    (r"put (\d+) gold in your purse", lambda s, m, k: _op("fill_purse", amount=int(m.group(1)))),
    (r"your Nexus gets \+(\d+) Power", lambda s, m, k: _op("arm_nexus", power=s.scaled(int(m.group(1)), k))),
    (r"your Nexus strikes (.+)", lambda s, m, k: _t("nexus_strike", m, s)),
    (r"ring " + CNT + r" Chimes?", lambda s, m, k: _op("ring", count=_n(m.group(1)))),
    (r"change thrones", lambda s, m, k: _op("change_throne")),
    (r"batter (\d+)", lambda s, m, k: _op("batter", amount=int(m.group(1)))),
    (r"guard the enemy Nexus with (\d+)", lambda s, m, k: _op("raise_guard", amount=int(m.group(1)))),
    (r"iterate", lambda s, m, k: _op("iterate", keyword="expansion1:prototype", power=1, health=1)),
    (r"feed Bramble", lambda s, m, k: [
        _op("buff", target="all_allies", power=1, health=1, duration="permanent", with_keyword="expansion1:companion"),
        _op("add_counter", counter="bramble_growth", amount=1, scope="adventure"), _op("add_counter", counter="bramble_fed", amount=1)]),
    (r"melt (\d+)", lambda s, m, k: [
        _op("add_stacks", target="all_allies", keyword="expansion1:thaw", amount=-int(m.group(1)), with_keyword="expansion1:thaw"),
        _op("advance_countdown", target="all_ally_landmarks", amount=int(m.group(1)))]),
    (r"the last (\d+) Dominoes fall again", lambda s, m, k: _op("tumble", count=int(m.group(1)))),
    (r"overclock (.+)", lambda s, m, k: [
        dict(_op("buff", power={"stat": "power", "of": s.target(m.group(1))["target"]}, health=0, duration="round"), **s.target(m.group(1))),
        dict(_op("grant_keyword", keyword="expansion1:redline", duration="permanent"), **s.target(m.group(1))),
        _op("add_counter", counter="overclocks", amount=1)]),
    (r"unweave", lambda s, m, k: _op("unweave")),
    (r"conjure a Celestial", lambda s, m, k: _op("conjure", card_type="unit", subtype="celestial")),
    (r"the cards at the edges of your hand get \+(\d+)\|\+(\d+)", lambda s, m, k: _op("buff_hand", cards="hand_edges", power=int(m.group(1)), health=int(m.group(2)))),
    (r"the cards at the edges of your hand cost (\d+) less", lambda s, m, k: _op("reduce_cost", cards="hand_edges", amount=int(m.group(1)))),
    (r"summon a Distorted copy of (the strongest enemy|it)", lambda s, m, k: _op("distort", item="expansion1:item_distorted", onto="board", ephemeral=True,
        of="strongest_enemy_follower" if m.group(1) != "it" else "event_unit")),
    (r"create a random (Fleeting )?Rune", lambda s, m, k: _op("choose_random", options=[
        [_op("create", card="expansion1:rune_of_" + r, **({"fleeting": True} if m.group(1) else {}))] for r in ("ice", "iron", "ash", "wolf", "star")])),
    (r"(?:grant|give) (.+)", lambda s, m, k: s.grant_any(m.group(1), k)),
    (r"(?!grant )(.+?) (?:gets?|has|have) (.+)", lambda s, m, k: None if " in your hand" in m.group(1).lower() or m.group(1).lower() == "your hand" else s.grant(m.group(1), m.group(2), k)),
    (r"deal (\d+) to (.+)", _damage),
    (r"deal damage equal to (.+?) Power to (.+)", lambda s, m, k: _t("damage", m, s, 2, amount={"stat": "power", "of": _power_of(s, m.group(1))})),
    (r"deal damage equal to its cost to (.+)", lambda s, m, k: _t("damage", m, s, 1, amount={"max": [1, {"event_cost": True}]})),
    (r"(.+?) strikes? (the .+?|a random enemy|all enemies|it)", _strike),
    (r"heal (\D+?) (\d+) and (all allies|your Nexus|your champions|your weakest ally) (\d+)", lambda s, m, k: [
        dict(_op("heal", amount=int(m.group(2))), **s.target(m.group(1))), dict(_op("heal", amount=int(m.group(4))), **s.target(m.group(3)))]),
    (r"heal (.+?) fully", lambda s, m, k: dict(_op("heal", amount=99), **s.target(m.group(1)))),
    (r"heal (\D+?) (\d+)", lambda s, m, k: dict(_op("heal", amount=s.scaled(int(m.group(2)), k)), **s.target(m.group(1)))),
    (r"drain (\d+)(?: from the enemy Nexus)?", lambda s, m, k: _op("drain", target="enemy_nexus", amount=s.scaled(int(m.group(1)), k))),
    (r"drain (\d+) from (.+)", lambda s, m, k: dict(_op("drain", amount=s.scaled(int(m.group(1)), k)), **s.target(m.group(2)))),
    (r"draw (\d+)", lambda s, m, k: _op("draw", amount=s.scaled(int(m.group(1)), k))),
    (r"draw a champion", lambda s, m, k: _op("draw", amount=1, champion=True)),
    (r"draw " + CNT + r" (.+)", lambda s, m, k: _op("draw", amount=_n(m.group(1)), subtype=s.subtype(m.group(2))) if s.subtype(m.group(2)) else
        _op("draw", amount=_n(m.group(1)), card=_card(s, m.group(2)))),
    (r"summon a copy of it", lambda s, m, k: _op("summon_copy")),
    (r"summon an Ephemeral copy of it", lambda s, m, k: _op("summon_copy", ephemeral=True)),
    (r"play " + CNT + r" (.+)", lambda s, m, k: _landmark(s, m, k)),
    (r"summon " + CNT + r" Balloons?", lambda s, m, k: _op("balloon", count=s.scaled(_n(m.group(1)), k))),
    (r"summon a Balloon of (.+)", lambda s, m, k: dict(_op("balloon"), **s.target(m.group(1)))),
    (r"raise " + CNT + r" ghosts?", lambda s, m, k: _op("revive", count=_n(m.group(1)), ephemeral=True, keep=True)),
    (r"summon " + CNT + r" (.+?) with ([+(?-i:A-Z)].+)", _summon_with),
    (r"summon " + CNT + r" (.+)", _summon),
    (r"create a copy of it(?: in hand)?", lambda s, m, k: _op("create_copy", target="event_unit")),
    (r"create a copy of that card(?: in hand)?", lambda s, m, k: _op("copy_to_hand", count=1, amount=0)),
    (r"create a copy of (.+?) in hand", lambda s, m, k: dict(_op("create_copy"), **s.target(m.group(1)))),
    (r"create " + CNT + r" (Fleeting )?(.+?)(?: in hand)?", _create),
    (r"stun (.+)", lambda s, m, k: _t("stun", m, s)),
    (r"frostbite (.+)", lambda s, m, k: _t("frostbite", m, s)),
    (r"silence (.+)", lambda s, m, k: _t("silence", m, s)),
    (r"kill (.+)", lambda s, m, k: _t("kill", m, s)),
    (r"obliterate (.+)", lambda s, m, k: _t("obliterate", m, s)),
    (r"recall (.+)", lambda s, m, k: _t("recall", m, s)),
    (r"cleanse (.+)", lambda s, m, k: _t("cleanse", m, s)),
    (r"(?:invert|swap the Power and Health of) (.+)", lambda s, m, k: _t("swap_stats", m, s)),
    (r"rally", lambda s, m, k: _op("rally")),
    (r"foresee(?: (\d+))?", lambda s, m, k: _op("foresee", amount=_n(m.group(1), 3))),
    (r"discard (\d+)(?: at random)?", lambda s, m, k: _op("discard", amount=int(m.group(1)), pick="cheapest" if "random" not in m.group(0) else "random")),
    (r"your opponent discards (\d+)(?: at random)?", lambda s, m, k: _op("discard", amount=int(m.group(1)), pick="random", side="enemy")),
    (r"your opponent discards their top (?:(\d+) )?cards?", lambda s, m, k: _op("mill", amount=s.scaled(_n(m.group(1)), k), side="enemy")),
    (r"discard the top enemy card", lambda s, m, k: _op("mill", amount=1, side="enemy")),
    (r"toss (\d+)", lambda s, m, k: _op("toss", amount=int(m.group(1)))),
    (r"revive (\d+)(?: allies| ally| dead allies| dead ally)?", lambda s, m, k: _op("revive", count=s.scaled(int(m.group(1)), k))),
    (r"revive (?:an ally|your most recently dead ally|the last ally that died)", lambda s, m, k: _op("revive", count=1)),
    (r"advance (your landmarks|your nearest landmark) (\d+)", lambda s, m, k: dict(_op("advance_countdown", amount=s.scaled(int(m.group(2)), k)), **s.target(m.group(1)))),
    (r"refill (\d+) mana", lambda s, m, k: _op("refill_mana", amount=s.scaled(int(m.group(1)), k))),
    (r"refill all your mana", lambda s, m, k: _op("refill_mana", amount=99)),
    (r"gain " + CNT + r" mana gems?", lambda s, m, k: _op("gain_gem", amount=_n(m.group(1)))),
    (r"gain (\d+) spell mana", lambda s, m, k: _op("gain_spell_mana", amount=s.scaled(int(m.group(1)), k))),
    (r"gain (\d+) (?:adventure )?gold", lambda s, m, k: _op("gain_gold", amount=s.scaled(int(m.group(1)), k))),
    (r"add (\d+) (.+?)(?: toward my level-up)?", lambda s, m, k: s.add(int(m.group(1)), m.group(2), k)),
    (r"shuffle " + CNT + r" (.+?) into (your|the enemy) deck", _shuffle),
    (r"claim the Regalia", lambda s, m, k: _op("regalia")),
    (r"Harmonize (\d+) into an? (.+)", lambda s, m, k: _op("harmonize", total=int(m.group(1)), card=_card(s, m.group(2)))),
    (r"summon a Distorted copy of (the strongest enemy|it)", lambda s, m, k: _op("distort", item="expansion1:item_distorted", onto="board", ephemeral=True,
        of="strongest_enemy_follower" if m.group(1) != "it" else "event_unit")),
    (r"create a random (Fleeting )?Rune", lambda s, m, k: _op("choose_random", options=[
        [_op("create", card="expansion1:rune_of_" + r, **({"fleeting": True} if m.group(1) else {}))] for r in ("ice", "iron", "ash", "wolf", "star")])),
    (r"install", lambda s, m, k: json.loads(json.dumps(s.w.keywords["beyond:install"]["abilities"][0]["effects"]))),
    (r"plant a random Fortune(?: in the enemy deck)?", lambda s, m, k: _op("choose_random", options=[
        [_op("shuffle_into_deck", side="enemy", card="beyond:fortune_" + f, within=4)] for f in ("falling_tent", "empty_chair", "cracked_mirror")])),
    (r"plant " + CNT + r" (.+?) in (your|the enemy) deck", lambda s, m, k: dict(_shuffle(s, m, k), within=6)),
    (r"forge (.+?)(?: (\d+))?", lambda s, m, k: dict(_op("forge", amount=s.scaled(_n(m.group(2)), k)), **s.target(m.group(1)))),
    (r"capture (.+)", lambda s, m, k: dict(_op("capture", holder="strongest_ally"), **s.target(m.group(1)))),
    (r"your strongest ally captures (.+)", lambda s, m, k: dict(_op("capture", holder="strongest_ally"), **s.target(m.group(1)))),
    (r"your strongest ally duels (.+)", lambda s, m, k: dict(_op("duel", fighter="strongest_ally"), **s.target(m.group(1)))),
    (r"(?:seize|take) (.+?) until Round End", lambda s, m, k: dict(_op("steal_unit", until="round_end"), **dict(s.target(m.group(1)),
        **({"mark": "astra_torment:puppet"} if s.pack == "astra_torment" else {})))),
    (r"(?:seize|take) (.+?) for good", lambda s, m, k: dict(_op("steal_unit"), **s.target(m.group(1)))),
    (r"(?:steal|filch) (?:(\d+)|a) (?:cards? )?from the enemy (hand|deck)", lambda s, m, k: _op("steal_card", amount=_n(m.group(1)), **{"from": m.group(2).lower()})),
    (r"steal the top card of the enemy deck", lambda s, m, k: _op("steal_card", amount=1, **{"from": "deck"})),
    (r"recruit(?: (\d+))?(?: costing (\d+) or less)?", lambda s, m, k: dict(_op("recruit", count=_n(m.group(1))), **({"max_cost": int(m.group(2))} if m.group(2) else {}))),
    (r"recruit " + CNT + r" (.+?)(?: costing (\d+) or less)?", lambda s, m, k: dict(_op("recruit", count=_n(m.group(1)), subtype=_must(s.subtype(m.group(2)), m.group(2))),
        **({"max_cost": int(m.group(3))} if m.group(3) else {}))),
    (r"transform (.+?) into (?:an? )?(.+)", lambda s, m, k: dict(_op("transform", card=_card(s, m.group(2))), **s.target(m.group(1)))),
    (r"cast it again", lambda s, m, k: _op("copy_spell")),
    (r"(?:raise your Nexus and its maximum by|swell your Nexus) (\d+)", lambda s, m, k: _op("swell", amount=s.scaled(int(m.group(1)), k))),
    (r"execute (?:every enemy|enemies) with (\d+) Health or less", lambda s, m, k: dict(_op("execute", amount=int(m.group(1))),
        **({"per_kill": [_op("add_counter", counter="executions", amount=1)]} if "executions" in s.labels else {}))),
    (r"(.+? in your hand|your hand) costs? (\d+) less", lambda s, m, k: _op("reduce_cost", cards=_hand(s, m.group(1)), amount=s.scaled(int(m.group(2)), k))),
    (r"awakening (\d+)", lambda s, m, k: _op("reduce_cost", cards="hand", card=s.champ["card"], deck=True, amount=s.scaled(int(m.group(1)), k))),
    (r"it costs (\d+) less", lambda s, m, k: _op("reduce_cost", cards="newest_hand_card", amount=int(m.group(1)))),
    (r"(.+? in your hand) gets? \+(\d+)\|\+(\d+)", lambda s, m, k: _op("buff_hand", cards=_hand(s, m.group(1)), power=s.scaled(int(m.group(2)), k), health=s.scaled(int(m.group(3)), k))),
    (r"conjure a (unit|spell)(?: (?:that costs|costing) (\d+) or less)?", lambda s, m, k: dict(_op("conjure", card_type=m.group(1).lower()), **({"max_cost": int(m.group(2))} if m.group(2) else {}))),
    (r"the cards in the enemy hand cost (\d+) more", lambda s, m, k: _op("tax", cards="hand", amount=s.scaled(int(m.group(1)), k))),
    (r"shatter an enemy mana gem", lambda s, m, k: _op("shatter_gem", amount=1)),
    (r"you win(?: the battle)?", lambda s, m, k: _op("win_game", reason=s.name)),
    (r"your \"(.+?)\" effects go off twice", lambda s, m, k: _op("echo", trigger=s.header(re.sub(r"^when ", "", m.group(1), flags=re.I))[0], amount=1)),
    (r"(.+?) shares? their keywords", lambda s, m, k: dict(_op("share_keywords"), **s.target(m.group(1)))),
    (r"your champions take its keywords", lambda s, m, k: _op("inherit", target="ally_champions")),
    (r"your strongest ally takes its keywords", lambda s, m, k: _op("inherit", target="strongest_ally")),
    (r"set (.+?) to (\d+)\|(\d+)", lambda s, m, k: dict(_op("set_stats", power=int(m.group(2)), health=int(m.group(3))), **s.target(m.group(1)))),
    (r"charge your Ultimate (\d+)%", lambda s, m, k: _op("charge_ultimate", amount=int(m.group(1)))),
    (r"destroy all enemy landmarks", lambda s, m, k: _op("destroy_landmark", target="all_enemy_landmarks")),
    (r"remove (.+?) from (.+)", lambda s, m, k: dict(_op("remove_keyword", keyword=_must(s.keyword(m.group(1)), m.group(1))), **s.target(m.group(2)))),
]


def _must(x, name):
    if not x:
        raise Unknown("name: " + name)
    return x


def compile_card(words, champ, name, text, labels, spell=False, verbs=()):
    """The rules of a signature card: (Star, abilities or spell effects)."""
    st = Star(words, champ, name, labels, verbs)
    st.card_mode = "spell" if spell else "unit"
    if not text:
        return st, []
    if spell:
        out = []
        for sentence in re.split(r"(?<=[.\)])\s+(?=[A-Z])", text):
            out += st.effects(sentence)
        return st, out
    abilities = st.read(text)
    return st, getattr(st, "meter_abilities", []) + abilities


def shown(text):
    """The words the player reads."""
    return text.replace("[", "(").replace("]", ")")


def compile_star(words, champ, name, text, labels, verbs=()):
    st = Star(words, champ, name, labels, verbs)
    abilities = st.read(text)
    abilities = getattr(st, "meter_abilities", []) + abilities
    return st, abilities


if __name__ == "__main__":
    w = Words()
    ch = w.champs[sys.argv[1]]
    print(json.dumps(compile_star(w, ch, "Test", sys.argv[2], {})[1], indent=1))
