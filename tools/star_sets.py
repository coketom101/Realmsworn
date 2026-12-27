"""Spare star sets: every champion has three sets of six star powers and five bonus stars (Thomas, 2026-12-24).

Set 1 is the constellation the champion always had. Sets 2 and 3 are this tool's: another way to play the same
champion, with its own six stars, its own bonus stars and a few other cards in the starting deck, all from the
champion's own theme and cards and with the pictures it already has. The player picks a set outside an adventure;
stars are shared (a star lit once is lit in all three).

The designs are plain rules text in tools/star_set_designs/<pack>*.txt, read by tools/star_text.py:

    @base:champ_veyra
    ! mutate (.+) => one at random: [give $1 Tough], [give $1 Lifesteal]; add 1 mutation    (a verb of its own, see star_text)
    = survivals: allies_survived_damage        (a word for a counter, only when the counter's own name reads badly)
    >2 Set name | bucket | one line about how it plays
    Star name: rules text                      (six lines: 1-star to 6-star)
    >3 ...

The tool adds what every champion's stars share: the 1-star's head start toward the level-up, the 2-star's mana gem and
the 5-star's signature item. It writes <pack>/powers/star_sets.json and <pack>/constellations/star_sets.json; never
edit those by hand.

    python tools/star_sets.py              write
    python tools/star_sets.py --check      exit 1 when something differs or breaks a rule (tests/test_star_sets.py)
    python tools/star_sets.py --lint       only read the designs and list what is wrong with them
"""
import collections
import copy
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bonus_stars_pass  # noqa: E402
import kit_audit  # noqa: E402
import smaller_decks  # noqa: E402
import star_rewrite as sr  # noqa: E402
import star_text  # noqa: E402
import synergy_buckets  # noqa: E402
import uncap_pass  # noqa: E402
from star_dynamic.core import flat  # noqa: E402

DESIGNS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "star_set_designs")
SETS = (2, 3)
MAX_TEXT = 230
MAX_RAISED = 250            # with a clause of tools/star_dynamic/raise_sets_*.py behind it
FOCUS = ("swarm", "empower", "giants", "spells", "equipment", "healing", "bulwark", "assault", "evasion", "removal", "lockdown", "death", "engine", "discard",
         "landmarks", "thievery")
HEAD = re.compile(r"^Game Start: (Add \d+ [^.]*? toward my level-up)\b")

# Words for the engine's own counts, on top of the names of the champion's own counters.
ENGINE_LABELS = {
    "survivals": "allies_survived_damage", "equips": "allies_equipped", "countdowns": "countdowns_completed", "spells": "spells_cast",
    "kills": "ally_kills", "ally deaths": "allies_died", "enemy deaths": "enemies_died", "nexus strikes": "nexus_strikes",
    "forges": "forges", "foresees": "foresees", "blocks": "blocks", "cards played": "cards_played", "cards drawn": "cards_drawn",
    "discards": "cards_discarded", "cards created": "cards_created", "attacks": "attacks", "steals": "cards_stolen",
    "level-ups": "champion_levelups", "captures": "units_captured", "duels won": "duels_won", "chimes": "chimes_rung",
    "hexes": "hexes_burst", "beats": "beats", "knots": "knots_played",
}


def is_ours(entry):
    return "star_set" in entry or "shares" in entry


class Set:
    def __init__(self, cid, number, name, focus, text):
        self.cid, self.number, self.name, self.focus, self.text = cid, number, name, focus, text
        self.stars = []          # (name, text) x 6
        self.card = None         # the set's signature card: (name, stats, rules, look)
        self.effect = ""         # what its battle effect shows (tools/art/star_set_art.py)
        self.where = ""


def read_designs():
    """{champion id: {2: Set, 3: Set}}, {champion id: {word: counter}}, {champion id: verbs}, problems"""
    out, labels, verbs, problems = {}, {}, {}, []
    for path in sorted(glob.glob(os.path.join(DESIGNS, "*.txt"))):
        cid, cur = None, None
        for i, line in enumerate(open(path, encoding="utf-8"), 1):
            line = line.strip()
            where = "%s:%d" % (os.path.basename(path), i)
            if not line or line.startswith("#"):
                continue
            if line.startswith("@"):
                cid, cur = line[1:].strip(), None
                if cid in out:
                    problems.append("%s: %s is designed twice" % (where, cid))
                out.setdefault(cid, {})
            elif line.startswith("="):
                word, counter = line[1:].rsplit(":", 1) if line.count(":") == 1 else line[1:].split(":", 1)
                labels.setdefault(cid, {})[star_text.norm(word)] = counter.strip()
            elif line.startswith("!"):
                verbs.setdefault(cid, []).append([x.strip() for x in line[1:].split("=>")])
            elif line.startswith(">"):
                head = [x.strip() for x in line[1:].split("|")]
                m = re.match(r"(\d) (.+)", head[0])
                cur = Set(cid, int(m.group(1)), m.group(2), head[1], head[2])
                cur.where = where
                out[cid][cur.number] = cur
            elif line.startswith("+"):
                cur.card = [x.strip() for x in line[1:].split("|")] + [where]
            elif line.startswith("~"):
                cur.effect = line[1:].strip()
            elif ": " not in line:
                problems.append("%s: no name: %s" % (where, line))
            else:
                name, text = line.split(": ", 1)
                cur.stars.append((name.strip(), text.strip(), where))
    return out, labels, verbs, problems


def counters_in(o, out):
    if isinstance(o, dict):
        for k in ("counter", "count_as", "counter_steps"):
            if isinstance(o.get(k), str):
                out.add(o[k])
        for v in o.values():
            counters_in(v, out)
    elif isinstance(o, list):
        for v in o:
            counters_in(v, out)


def raised_in(o, out):
    if isinstance(o, dict):
        if o.get("op") == "add_counter":
            out.add(o["counter"])
        if isinstance(o.get("count_as"), str):
            out.add(o["count_as"])
        for v in o.values():
            raised_in(v, out)
    elif isinstance(o, list):
        for v in o:
            raised_in(v, out)


class Book:
    """Everything the tool needs to know about the champions, read once."""

    def __init__(self):
        self.words = star_text.Words()
        self.champs, self.cards = self.words.champs, self.words.cards
        self.decks, self.consts, self.powers = sr._load("decks"), sr._load("constellations"), sr._load("powers")
        self.signature = sr.designs()
        self.names = sr.keyword_names()
        self.synergies = {k: v for k, v in sr._load("synergies").items()}
        self.items = sr._load("items")
        for it in bonus_stars_pass.build_items():
            self.items[it["id"]] = it
        for kind in (self.cards, self.powers, self.consts):   # what this tool wrote before is not part of the champions
            for i in [i for i, e in kind.items() if is_ours(e)]:
                del kind[i]
        self.audit = kit_audit.Db()

    def default_const(self, cid):
        mine = [c for c in self.consts.values() if c.get("champion") == cid and "set" not in c]
        return ([c for c in mine if c.get("default")] or [c for c in mine if c.get("default") is not False])[0]

    def star_ids(self, cid):
        return sr.star_powers(sr.Champ(cid, ("", 0, 0, []), {}), {"x": self.default_const(cid)})

    def own_cards(self, cid):
        """The champion's cards and forms, its deck, and what those make."""
        base = self.champs[cid]["card"]
        ids = [i for i in self.cards if i == base or i.startswith(base + "_")]
        ids += list(self.decks[self.champs[cid]["starter_deck"]]["cards"])
        ids += [i for i, c in self.cards.items() if c.get("support_of") == cid]
        for i in list(ids):
            for e in self._ops(self.cards.get(i, {})):
                if isinstance(e.get("card"), str) and e["card"] in self.cards:
                    ids.append(e["card"])
        return [self.cards[i] for i in dict.fromkeys(ids) if i in self.cards]

    def _ops(self, o):
        if isinstance(o, dict):
            if "op" in o:
                yield o
            for v in o.values():
                yield from self._ops(v)
        elif isinstance(o, list):
            for v in o:
                yield from self._ops(v)

    def labels(self, cid, own):
        found = set()
        cards = self.own_cards(cid)
        counters_in(cards, found)
        stars = [self.powers[p] for p in sr.star_powers(sr.Champ(cid, ("", 0, 0, []), {}), {"x": self.default_const(cid)}).values()]
        kws = {k for c in cards for k in c.get("keywords", [])}
        counters_in([self.words.keywords.get(k, {}) for k in kws], found)
        out = {star_text.norm(k): v for k, v in ENGINE_LABELS.items()}
        short = cid.split(":", 1)[1].replace("champ_", "")
        for c in sorted(found):
            t = c.replace("_", " ")
            out[star_text.norm(t)] = c
            if t.startswith(short + " "):
                out[star_text.norm(t[len(short) + 1:])] = c
        # the word the 1-star uses for the level-up counter
        first = stars[0] if stars else {}
        m = re.match(r"^Game Start: Add \d+ ([^.]*?) toward my level-up", first.get("text", ""))
        if m:
            for a in first.get("abilities", []):
                if a["trigger"] == "game_start":
                    for e in a["effects"]:
                        if e.get("op") == "add_counter":
                            out[star_text.norm(m.group(1))] = e["counter"]
                            out[star_text.norm(star_text.singular(m.group(1)))] = e["counter"]
                            break
        out.update(own)
        return out

    def head_start(self, cid):
        """('Game Start: Add 2 Pride toward my level-up.', the effect) of the champion's own 1-star, or None"""
        const = self.default_const(cid)
        first = self.powers[sr.star_powers(sr.Champ(cid, ("", 0, 0, []), {}), {"x": const})[1]]
        m = HEAD.match(first["text"])
        if not m:
            return None
        for a in first["abilities"]:
            if a["trigger"] == "game_start":
                for e in a["effects"]:
                    if e.get("op") == "add_counter":
                        return "Game Start: %s." % m.group(1), {"trigger": "game_start", "effects": [copy.deepcopy(e)]}
        return None


def power_id(book, cid, number, star):
    """The default star's own id with "_set2" put in: its picture is found by taking that out again (ArtFolder.first_of)."""
    base = book.star_ids(cid)[star]
    return "%s_set%d_%d" % (base.rsplit("_", 1)[0], number, star)


def check_star(book, cid, s, n, abilities, st, raised):
    out = []
    for a in abilities:
        trig = a["trigger"]
        ops = [e.get("op") for e in book._ops(a["effects"])]
        if not a.get("restriction"):
            bad = set(ops) & uncap_pass.LOOP.get(trig, set())
            if bad:
                out.append("%s can set itself off again with %s: give it a limit" % (trig, ", ".join(sorted(bad))))
            if "draw" in ops and trig not in ("game_start", "round_start", "round_end", "counter_added", "count_raised", "champion_levels_up", "ultimate_used", "on_summon", "on_play", "on_death"):
                out.append("a draw on %s needs (once a round)" % trig)
            if trig in uncap_pass.SELF_DAMAGE and any(e.get("op") == "damage" and uncap_pass.OWN_SIDE.search(str(e.get("target"))) for e in book._ops(a["effects"])):
                out.append("%s hurts your own side again" % trig)
    for c in st.used:
        if c not in raised and c not in st.raised:
            out.append("nothing raises the counter " + c)
    return out


CARD_HEAD = re.compile(r"^(unit|spell) (\d+) ?(?:(\d+)\|(\d+)|(burst|fast|slow|focus))?\s*(?:\[([^\]]*)\])?\s*(?:<([^>]*)>)?$")


def card_id(book, cid, number):
    """"pack:set_<champion card>_<set>": until it has a picture of its own it shows the champion's (ArtFolder.first_of)."""
    pack, short = book.champs[cid]["card"].split(":", 1)
    return "%s:set_%s_%d" % (pack, short, number)


def build_card(book, cid, s, labels, verbs=()):
    """The set's signature card. The line is '+ Name | unit 4 4|5 [Tough] | rules | look' (the stats' own bar included)."""
    parts = s.card[:-1]
    where = s.card[-1]
    # '4 4|5 [Tough]' was split at its bar
    if re.match(r"unit \d+ \d+$", parts[1]):
        parts = [parts[0], parts[1] + "|" + parts[2]] + parts[3:]
    # so was every +1|+1 of the rules
    look = parts[-1]
    name, head, rules = parts[0], parts[1], "|".join(parts[2:-1])
    m = CARD_HEAD.match(head)
    if not m or not look:
        raise star_text.Unknown("card: " + " | ".join(parts))
    kind, cost, power, health, speed, kws, subs = m.groups()
    champ = book.champs[cid]
    st, rules_done = star_text.compile_card(book.words, champ, name, rules, labels, kind == "spell", verbs)
    e = {"id": card_id(book, cid, s.number), "name": name, "type": kind, "cost": int(cost)}
    if kind == "unit":
        e.update(power=int(power), health=int(health))
        e["keywords"] = []
        for k in [x.strip() for x in (kws or "").split(",") if x.strip()]:
            n = re.match(r"(.+?) (\d+)$", k)
            kid = st.keyword(n.group(1) if n else k)
            if not kid:
                raise star_text.Unknown("keyword: " + k)
            e["keywords"].append(kid)
            if n:
                e.setdefault("stacks", {})[kid] = int(n.group(2))
        if rules_done:
            e["abilities"] = rules_done
    else:
        e["speed"] = speed
        e["effects"] = rules_done
        if st.chosen:
            e["target"] = st.chosen
    champ_card = book.cards[champ["card"]]
    e["text"] = rules
    e["rarity"] = "epic"
    e["region"] = champ_card.get("region", champ.get("region", ""))
    e["subtypes"] = [st.subtype(x) for x in subs.split(",")] if subs else list(champ_card.get("subtypes", [])) if kind == "unit" else []
    e["star_set"] = "%s/%d" % (cid, s.number)
    return e, st, where, look


DECK_SWAPS = 4      # copies of other cards a set changes, on top of the two copies of its own card
OWN_COPIES = 2


def deck_change(book, cid, s, card):
    """{"out": {card: copies}, "in": {card: copies}}: the set's own card twice, and up to DECK_SWAPS copies of the
    champion's support and reward cards and its region's general cards that suit the set's plan, for cards of the starting
    deck that suit it least. Never touched: the champion, its spell and its own big unit; a card that a level reward or
    the champion's own text names keeps a copy."""
    champ = book.champs[cid]
    focus = "base:syn_" + s.focus
    deck = book.decks[champ["starter_deck"]]["cards"]
    plan = kit_audit.Plan(book.audit, champ)

    def fits(c):
        return focus in synergy_buckets.card_buckets(c, book.synergies)

    def tied(c):
        return plan.fit(kit_audit.hooks_of(book.audit, c))[0]

    named = set()
    smaller_decks.ids_in(champ.get("level_rewards", []), named)
    for i in plan.forms:   # what the champion's own card makes or names stays with it
        smaller_decks.ids_in({k: v for k, v in book.cards[i].items() if k != "id"}, named)
    free = []
    for i, n in deck.items():
        c = book.cards[i]
        if c.get("champion") or c.get("champion_spell_of") or c.get("own_big_unit") or i in plan.own_cards:
            continue
        n -= i in named or c.get("type") == "unit" and c["cost"] >= 6
        free.append([2 * fits(c) + {"tied": 1.5, "bucket": 0.5, "MISFIT": 0}[tied(c)], c["cost"], i, n])
    own = kit_audit.supports(book.audit, champ) + list(champ.get("reward_cards", []) or [])
    region = champ.get("region") or book.cards[champ["card"]].get("region")
    pool = own + [i for i, c in book.cards.items() if c.get("reward_pool") and c.get("region") == region and i.split(":")[0] in ("base", cid.split(":")[0])]
    new = []
    for i in dict.fromkeys(pool):
        c = book.cards.get(i)
        if c is None or i in deck or c.get("champion") or c.get("own_big_unit") or not fits(c) or c.get("cost", 0) > 6:
            continue
        new.append((i not in own, ("tied", "bucket", "MISFIT").index(tied(c)), abs(c["cost"] - 2.5), i))
    new.sort()
    out, into = collections.Counter(), collections.Counter()

    def cut(cost, below):
        """One copy of the card that suits the set least (then the closest in cost, then the one with most copies)."""
        left = [f for f in free if f[3] > 0 and f[0] <= below]
        if not left:
            return False
        f = min(left, key=lambda f: (f[0] + 0.6 * abs(f[1] - cost), -f[3], f[2]))
        f[3] -= 1
        out[f[2]] += 1
        return True

    for _ in range(OWN_COPIES):
        if cut(card["cost"], 99):
            into[card["id"]] += 1
    swapped = 0
    for _, _, _, i in new:
        for _ in range(2):
            if swapped < DECK_SWAPS and cut(book.cards[i]["cost"], 1.9):   # never a card that suits the set already
                into[i] += 1
                swapped += 1
    return {"out": dict(sorted(out.items())), "in": dict(sorted(into.items()))}


def build_const(book, cid, s, stars, card):
    base = book.default_const(cid)
    champ = book.champs[cid]
    pack = cid.split(":", 1)[0]
    change = deck_change(book, cid, s, card)
    deck = collections.Counter(book.decks[champ["starter_deck"]]["cards"])
    deck.subtract(change["out"])
    deck.update(change["in"])
    cards = dict(book.cards)
    cards[card["id"]] = card
    focus = "base:syn_" + s.focus
    as_set = dict(champ, synergies=[focus] + [b for b in champ.get("synergies", []) if b != focus], starter_deck="set")
    bonus = bonus_stars_pass.design(as_set, {"set": {"cards": {i: n for i, n in deck.items() if n > 0}}}, cards, book.synergies, book.items)
    nodes = []
    for n in base["nodes"]:
        n = copy.deepcopy(n)
        n.pop("replaces", None)   # every star of a set stands on its own
        if n["kind"] == "star":
            name, pid = stars[n["star"]]
            n["name"] = "%d Star%s: %s" % (n["star"], "" if n["star"] == 1 else "s", name)
            n["effect"]["powers"] = [pid]
        elif n["id"] in bonus:
            n["effect"] = bonus[n["id"]]
        nodes.append(n)
    return {"id": "%s_set%d" % (base["id"], s.number), "name": s.name, "champion": cid, "default": False, "set": s.number, "shares": base["id"],
            "focus": focus, "text": s.text, "deck": change, "nodes": nodes}


def raised_clauses():
    """{(champion id, set): {star: P}}: the clauses that brought the weak sets above 7, then above 8 (tools/star_dynamic/raise_sets_*.py, raise_eight)."""
    from star_dynamic import raise_sets_1, raise_sets_2, raise_sets_3, raise_sets_4, raise_eight  # noqa: F401  (they fill SPARE)
    from star_dynamic.raise_core import SPARE
    return SPARE


def settle(entry, kind):
    """The game's own passes over a new entry: no once-a-round caps except on draws and loops (tools/uncap_pass.py),
    lasting buffs that reach Everywhere, plain wording."""
    for note in uncap_pass.process(entry, kind)[1]:
        if note.startswith("TEXT?"):
            raise star_text.Unknown("take the cap out of the words by hand: " + note)
    sr.everywhere_pass.convert(entry, kind)
    return entry


def build(book):
    """{constellation id: entry}, {power id: entry}, problems"""
    designs, own_labels, verbs, problems = read_designs()
    powers, consts, cards_out = {}, {}, {}
    for cid in designs:
        if cid not in book.champs:
            problems.append("unknown champion " + cid)
    level_counters = set(re.findall(r'"([a-z_]+)"', open(os.path.join(sr.ROOT, "src", "content", "vocabulary.gd"), encoding="utf-8").read().split("const LEVEL_COUNTERS", 1)[1].split("]", 1)[0]))
    more = raised_clauses()
    for who, number in more:
        if number not in designs.get(who, {}):
            problems.append("clauses for %s set %s, which has no design" % (who, number))
    for cid, sets in designs.items():
        if cid not in book.champs:
            continue
        champ = book.champs[cid]
        labels = book.labels(cid, own_labels.get(cid, {}))
        raised = set(level_counters) | {"spells_cast_round", "cards_played_round", "attacks_round", "nexus_strikes_round", "chimes_rung_round"}
        cards = book.own_cards(cid)
        raised_in(cards, raised)
        raised_in([book.words.keywords.get(k, {}) for c in cards for k in c.get("keywords", [])], raised)
        raised.update(own_labels.get(cid, {}).values())
        for number in SETS:
            s = sets.get(number)
            if s is None or len(s.stars) != 6:
                problems.append("%s set %d has %d stars" % (cid, number, len(s.stars) if s else 0))
                continue
            if s.card is None or not s.effect:
                problems.append("%s set %d has no card or no effect" % (cid, number))
            else:
                try:
                    e, st, where, look = build_card(book, cid, s, labels, verbs.get(cid, ()))
                    s.look = look
                    settle(e, "cards")
                    cards_out[e["id"]] = e
                    raised |= st.raised
                    if e["type"] == "unit":
                        for p in check_star(book, cid, s, 0, e.get("abilities", []), st, raised):
                            problems.append("%s %s, %s: %s" % (where, cid, e["name"], p))
                    if len(e["text"]) > 110:
                        problems.append("%s %s: %d characters" % (where, e["name"], len(e["text"])))
                except star_text.Unknown as x:
                    problems.append("%s %s, %s: %s" % (s.card[-1], cid, s.card[0], x))
            stars = {}
            for n, (name, text, where) in enumerate(s.stars, 1):
                pid = power_id(book, cid, number, n)
                try:
                    st, abilities = star_text.compile_star(book.words, champ, name, text, labels, verbs.get(cid, ()))
                except star_text.Unknown as e:
                    problems.append("%s %s, %s: %s" % (where, cid, name, e))
                    continue
                raised |= st.raised
                for p in check_star(book, cid, s, n, abilities, st, raised):
                    problems.append("%s %s, %s: %s" % (where, cid, name, p))
                shown = star_text.shown(text)
                if n == 1 and book.head_start(cid):
                    words, ability = book.head_start(cid)
                    shown, abilities = words + " " + shown, [ability] + abilities
                if n == 2:
                    shown, abilities = "Game Start: Gain 1 mana gem. " + shown, [{"trigger": "game_start", "effects": [{"op": "gain_gem", "amount": 1}]}] + abilities
                if len(shown) > MAX_TEXT:
                    problems.append("%s %s, %s: %d characters" % (where, cid, name, len(shown)))
                if n == 5:
                    shown = sr.item_phrase(book.signature[cid], book.champs, book.names) + " " + shown
                clause = more.get((cid, number), {}).get(n)
                if clause:
                    shown, abilities = shown + " " + clause.text, abilities + copy.deepcopy(flat(*clause.abilities))
                    if len(shown) > MAX_RAISED:
                        problems.append("%s, %s: %d characters with its extra clause" % (cid, name, len(shown)))
                stars[n] = (name, pid)
                powers[pid] = settle({"id": pid, "name": name, "rarity": "legendary", "kind": "star_power", "champion": cid,
                                                          "text": shown, "abilities": abilities, "star_set": number}, "powers")
            if s.focus not in FOCUS:
                problems.append("%s: no such plan: %s" % (s.where, s.focus))
            elif len(stars) == 6 and card_id(book, cid, number) in cards_out:
                con = build_const(book, cid, s, stars, cards_out[card_id(book, cid, number)])
                consts[con["id"]] = con
    return designs, consts, powers, cards_out, problems


FILES = ("powers", "constellations", "cards")


def outputs(powers, consts, cards):
    """{path: the file's text}: <pack>/<kind>/star_sets.json, one entry a line."""
    out = {}
    for kind, table in zip(FILES, (powers, consts, cards)):
        packs = collections.defaultdict(list)
        for i, e in table.items():
            packs[i.split(":", 1)[0]].append(e)
        for pack, entries in packs.items():
            root = os.path.join(sr.ROOT, "content", "base") if pack == "base" else os.path.join(sr.ROOT, "content", "packs", pack)
            lines = ",\n".join(" " + json.dumps(e, ensure_ascii=False) for e in sorted(entries, key=lambda e: e["id"]))
            out[os.path.join(root, kind, "star_sets.json")] = '{"schema_version": 1, "%s": [\n%s\n]}\n' % (kind, lines)
    return out


def main(argv):
    book = Book()
    designs, consts, powers, cards, problems = build(book)
    names = collections.Counter(p["name"] for p in powers.values())
    old = {p["name"] for i, p in book.powers.items() if i not in powers}
    for p in powers.values():
        if names[p["name"]] > 1 or p["name"] in old:
            problems.append("%s: the name %s is taken" % (p["id"], p["name"]))
    taken = {c["name"] for i, c in book.cards.items() if i not in cards}
    names = collections.Counter(c["name"] for c in cards.values())
    for c in cards.values():
        if names[c["name"]] > 1 or c["name"] in taken:
            problems.append("%s: the name %s is taken" % (c["id"], c["name"]))
    for p in problems:
        print(p)
    print("%d champions, %d stars, %d problems" % (len(designs), len(powers), len(problems)))
    if "--lint" in argv:
        return 1 if problems else 0
    differ = 0
    for path, text in sorted(outputs(powers, consts, cards).items()):
        old_text = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
        if old_text == text:
            continue
        differ += 1
        if "--check" in argv:
            print("differs from the designs: " + os.path.relpath(path, sr.ROOT))
        elif not problems:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            print("wrote " + os.path.relpath(path, sr.ROOT))
    return 1 if problems or "--check" in argv and differ else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
