"""Bosses you play as (Thomas, 2026-12-25): writes assets/lairs/lairs.json from the plain designs in tools/lair_designs.

One file per boss:

    @iron_warden | The Iron Warden | Iron Dominion | he
    unlock: <adventure ids; beating the last boss of any of them unlocks this one>
    face: / true:   the cards whose pictures it wears (its second phase wears `true`)
    emblem:         the power whose picture stands for it
    about:          one or two lines
    health:         its Nexus (left out: what every boss has, LairRun.TUNE)
    signature: Name | rules | text      `rules`: "text" (read the text), "double", or keyword rules "reign.hit_cap 1"
    phase: Name | rules | text          sentences in {braces} are what the rules do and are not read by star_text
    body: Name | 8|8 | keywords | text  the unit that steps on the board when the second phase begins
    scheme: Name | move | answers | power whose picture it wears           (four; moves: src/engine/enemy_plans.gd)
    set: Name | brute/army/tricks | synergy buckets | one line on how it plays
    1 Star name: ... 6                  six lines "<n> Name | rules text", read by tools/star_text.py

siege.txt holds what every boss shares: the heroes' answers, their second phases and the lair upgrades.
Nothing here is content: the game puts these cards and powers into its database when a lair is opened
(src/adventure/lairs.gd), so they are never offered, listed or rolled anywhere else.

    python tools/lair_bosses.py            write
    python tools/lair_bosses.py --check    exit 1 when something differs or breaks a rule (tests/test_lair_bosses.py)
    python tools/lair_bosses.py --decks    also print the decks
"""
import collections
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import card_curve  # noqa: E402
import star_sets  # noqa: E402
import star_text  # noqa: E402
import synergy_buckets  # noqa: E402
import uncap_pass  # noqa: E402

ROOT = os.path.dirname(HERE)
DESIGNS = os.path.join(HERE, "lair_designs")
OUT = os.path.join(ROOT, "assets", "lairs", "lairs.json")
ORDER = ["iron_warden", "bramble_warden", "rime_matron", "drowned_bell", "moor_shepherd", "crimson_champion", "brass_foreman", "star_reader",
         "hollow_king", "ash_tyrant"]                         # easiest to unlock first
PLANS = {"brute": "Brute force", "army": "An army", "tricks": "Dirty tricks"}
MOVES = ("storm", "strike", "quake", "giant", "swarm", "charge", "mend", "bind", "frost", "leak")
ANSWERS = ("nexus", "kill", "board", "cards", "shield", "mark")
REASONS = ("big", "swarm", "spells", "fast", "slow", "schemes", "ruthless", "plain")
STYLES = ("aggro", "midrange", "control", "combo", "tempo", "ramp")
MAX_TEXT = 175
# How many cards of each cost (two copies each), by plan: 1, 2, 3, 4, 5, 6 and more.
CURVES = {"brute": (1, 3, 3, 2, 2, 2), "army": (3, 4, 3, 2, 1, 0), "tricks": (2, 4, 3, 2, 1, 1)}
SPELLS = {"brute": 2, "army": 1, "tricks": 5}
COPIES = 2
VERBS = [
    (r"frostbite the 2 strongest enemies", "frostbite the strongest enemy twice"),
    (r"kill the 2 weakest enemies", "kill the weakest enemy twice"),
    (r"it rises on your side", "summon a copy of it"),
    (r"summon another copy of it", "summon a copy of it"),
]
NOT_IN_DECKS = ("token", "champion", "support_of", "champion_spell_of", "own_big_unit", "loot", "set", "mask_of", "gestates", "plant_when_drawn",
                "fleeting", "star_set", "shares", "hex", "chime", "talisman", "snare")


def nth(text):
    text = re.sub(r"\bEvery (\d)(st|nd|rd|th) round,", r"Every \1\2 time a round starts,", text)
    return re.sub(r"\bEvery (\d)(st|nd|rd|th) spell,", r"Every \1\2 time you cast a spell,", text)


# What a corrupted hero wears (src/adventure/lair_run.gd).
ITEMS = [{"id": "lair:item_corrupted", "name": "Corrupted", "rarity": "legendary", "applies_to": ["champion", "unit"], "weight": 0, "token": True,
          "archetype": "corrupted", "power": 2, "health": 2, "cost": -2, "text": "Costs 2 less and has +2|+2. Fights for you now."}]

class Tool:
    def __init__(self):
        self.words = star_text.Words()
        self.cards = self.words.cards
        self.synergies = star_sets.sr._load("synergies")
        self.adventures = star_sets.sr._load("adventures")
        self.powers_known = star_sets.sr._load("powers")
        self.level = set(re.findall(r'"([a-z_]+)"', open(os.path.join(ROOT, "src", "content", "vocabulary.gd"), encoding="utf-8").read()
                                    .split("const LEVEL_COUNTERS", 1)[1].split("]", 1)[0]))
        self.level |= {"spells_cast_round", "cards_played_round", "attacks_round", "nexus_strikes_round"}
        db = card_curve.Db() if hasattr(card_curve, "Db") else None
        self.ratio = {r["id"]: r["ratio"] for r in card_curve.rows(db) if r.get("ratio")}
        self.problems = []
        self.powers, self.new_cards = {}, {}

    def problem(self, where, what):
        self.problems.append("%s: %s" % (where, what))

    # ---------- rules text ----------
    def compile(self, who, region, name, text, where):
        """abilities of one line of rules text ("" = none)"""
        text = re.sub(r"\{[^}]*\}\s*", "", text).strip()
        if not text:
            return []
        boss = {"id": "base:lair_" + who, "region": region, "card": "base:lair_" + who}
        labels = {star_text.norm(k): v for k, v in star_sets.ENGINE_LABELS.items()}
        try:
            st, abilities = star_text.compile_star(self.words, boss, name, nth(text), labels, VERBS)
        except star_text.Unknown as e:
            self.problem(where, "%s: %s" % (name, e))
            return []
        for a in abilities:
            ops = [e.get("op") for e in self._ops(a["effects"])]
            if not a.get("restriction") and set(ops) & uncap_pass.LOOP.get(a["trigger"], set()):
                self.problem(where, "%s: %s can set itself off again" % (name, a["trigger"]))
        for c in st.used:
            if c not in self.level and c not in st.raised:
                self.problem(where, "%s: nothing raises the counter %s" % (name, c))
        return abilities

    def _ops(self, o):
        if isinstance(o, dict):
            if "op" in o:
                yield o
            for v in o.values():
                yield from self._ops(v)
        elif isinstance(o, list):
            for v in o:
                yield from self._ops(v)

    def power(self, pid, name, text, abilities, art, where, **more):
        shown = re.sub(r"[{}]", "", star_text.shown(text))
        if len(shown) > MAX_TEXT:
            self.problem(where, "%s: %d characters" % (name, len(shown)))
        if art not in self.powers_known and art not in self.cards:
            self.problem(where, "no picture: " + art)
        if not abilities:
            self.problem(where, name + " does nothing")
        self.powers[pid] = dict({"id": pid, "name": name, "rarity": "legendary", "weight": 0, "token": True, "text": shown, "abilities": abilities}, **more)
        self.art["powers"][pid] = art

    def rules(self, how, trigger):
        """"reign.hit_cap 1", "frostbite.shatter 1 enemies", "double" -> abilities that begin with `trigger`"""
        out = []
        for bit in [b.strip() for b in how.split("+")]:
            if bit == "text":
                continue
            if bit == "double":
                out.append({"trigger": "ally_summoned", "effects": [
                    {"op": "grant_keyword", "target": "event_unit", "keyword": "double_attack", "duration": "permanent"}]})
                out.append({"trigger": "ally_joins", "effects": [
                    {"op": "grant_keyword", "target": "event_unit", "keyword": "double_attack", "duration": "permanent"}]})
                continue
            m = re.fullmatch(r"(\w+)\.(\w+) (\d+)( enemies)?", bit)
            e = {"op": "keyword_rule", "keyword": m.group(1), "rule": m.group(2), "amount": int(m.group(3))}
            if m.group(4):
                e["on"] = "enemies"
            out.append({"trigger": trigger, "effects": [e]})
        return out

    # ---------- decks ----------
    def deck(self, region, plan, focuses):
        """The boss's cards: its region's and some of no region, the ones that suit the set's plan first."""
        def buckets(c):
            return synergy_buckets.card_buckets(c, self.synergies)

        def score(c):
            b = buckets(c)
            s = min(1.5, self.ratio.get(c["id"], 0.9))
            for k, f in enumerate(focuses):
                s += (0.9, 0.5)[min(k, 1)] * ("base:syn_" + f in b)
            if not c.get("region"):
                s -= 0.35
            return s

        pool = [c for i, c in self.cards.items() if i.startswith("base:") and c.get("rarity") and not any(c.get(k) for k in NOT_IN_DECKS)
                and c["type"] in ("unit", "spell", "landmark") and c.get("region") in (region, None) and (c.get("region") or c.get("reward_pool"))
                and "base:foe_" not in i and c.get("cost", 0) >= 1 and not c.get("level_up")]
        pool.sort(key=lambda c: (-score(c), c["id"]))
        out, spells = [], 0
        for k, want in enumerate(CURVES[plan]):
            n = 0
            for c in pool:
                if n >= want:
                    break
                cost = min(6, c["cost"])
                if cost != k + 1 or c in out:
                    continue
                if c["type"] == "spell":
                    if spells >= SPELLS[plan]:
                        continue
                    spells += 1
                elif c["type"] == "landmark" and sum(x["type"] == "landmark" for x in out) >= 1:
                    continue
                out.append(c)
                n += 1
        return collections.OrderedDict((c["id"], COPIES) for c in out)

    # ---------- one boss ----------
    def boss(self, path):
        who = os.path.basename(path)[:-4]
        b = {"id": who, "schemes": [], "sets": []}
        lines = open(path, encoding="utf-8").read().splitlines()
        cur = None
        for i, line in enumerate(lines, 1):
            line, where = line.strip(), "%s:%d" % (os.path.basename(path), i)
            if not line or line.startswith("#"):
                continue
            if line.startswith("@"):
                at, b["name"], b["region"], b["they"] = [x.strip() for x in line[1:].split("|")]
                if at != who:
                    self.problem(where, "named " + at)
                continue
            m = re.match(r"([1-6]) (.+?) \| (.+)$", line)
            if m:
                cur["stars"].append((int(m.group(1)), m.group(2), m.group(3), where))
                continue
            key, value = line.split(":", 1)
            value = value.strip()
            if key == "unlock":
                b["unlock"] = value.split()
                for a in b["unlock"]:
                    if a not in self.adventures:
                        self.problem(where, "no adventure " + a)
            elif key == "health":
                b["health"] = int(value)
            elif key in ("face", "true", "emblem", "about"):
                b[key] = value
            elif key in ("signature", "phase"):
                b[key] = [x.strip() for x in value.split("|", 2)] + [where]
            elif key == "body":
                m = re.match(r"(.+?) \| (\d+)\|(\d+) \| (.*?) \| (.+)$", value)
                b["body"] = (m.group(1), int(m.group(2)), int(m.group(3)), [k.strip() for k in m.group(4).split(",") if k.strip()], m.group(5), where)
            elif key == "scheme":
                name, move, answers, art = [x.strip() for x in value.split("|")]
                answers = answers.split()
                if move not in MOVES or not set(answers) <= set(ANSWERS):
                    self.problem(where, "scheme " + name)
                b["schemes"].append({"id": star_text.slug(name), "name": name, "move": move, "answers": answers, "art": art})
            elif key == "set":
                name, plan, focus, text = [x.strip() for x in value.split("|", 3)]
                cur = {"name": name, "plan": plan, "focus": focus.split(), "text": text, "stars": []}
                b["sets"].append(cur)
        self.dress(b, os.path.basename(path))
        return b

    def dress(self, b, where):
        who, region = b["id"], b["region"]
        face, true = "lair:%s" % who, "lair:%s_true" % who
        for k, cid in (("face", face), ("true", true)):
            if b[k] not in self.cards:
                self.problem(where, "no card " + b[k])
            self.art["cards"][cid] = b.pop(k)
        name, power, health, kws, text, at = b.pop("body")
        abilities = []
        try:
            boss = {"id": "base:lair_" + who, "region": region, "card": "base:lair_" + who}
            abilities = star_text.compile_card(self.words, boss, name, text, {}, False, VERBS)[1]
        except star_text.Unknown as e:
            self.problem(at, "%s: %s" % (name, e))
        for k in kws:
            if k not in self.words.keywords:
                self.problem(at, "no keyword " + k)
        look = self.cards[self.art["cards"][true]].get("art", {"motif": "crown", "hue": 0})
        base = {"type": "unit", "rarity": "legendary", "region": region, "token": True, "subtypes": [], "art": {k: look[k] for k in ("motif", "hue") if k in look}}
        self.new_cards[face] = dict({"id": face, "name": b["name"], "cost": 8, "power": power, "health": health, "text": "", "keywords": []}, **base)
        self.new_cards[true] = dict({"id": true, "name": name, "cost": 8, "power": power, "health": health, "text": text, "keywords": kws, "abilities": abilities}, **base)
        emblem = b["emblem"]
        name, how, text, at = b["signature"]
        pid = "lair:%s_signature" % who
        self.power(pid, name, text, self.rules(how, "game_start") + self.compile(who, region, name, text, at), emblem, at)
        b["signature"] = pid
        name, how, text, at = b["phase"]
        pid = "lair:%s_phase" % who
        steps = [{"trigger": "nexus_half", "effects": [{"op": "summon", "card": true}]}]
        self.power(pid, name, text, steps + self.rules(how, "nexus_half") + self.compile(who, region, name, text, at), self.art["cards"][true], at, phase=2)
        b["phase"] = pid
        b["card"], b["true_card"] = face, true
        if len(b["schemes"]) != 4 or len({s["id"] for s in b["schemes"]}) != 4:
            self.problem(where, "four schemes, please")
        if [s["plan"] for s in b["sets"]] != ["brute", "army", "tricks"]:
            self.problem(where, "three sets: brute, army, tricks")
        for n, s in enumerate(b["sets"], 1):
            if [x[0] for x in s["stars"]] != [1, 2, 3, 4, 5, 6]:
                self.problem(where, "%s has not six stars" % s["name"])
            ids = []
            worn = b.setdefault("worn", {emblem})
            for star, name, text, at in s["stars"]:
                pid = "lair:%s_%d_%d" % (who, n, star)
                self.power(pid, name, text, self.compile(who, region, name, text, at), self.picture(text, region, worn), at, kind="star_power")
                ids.append(pid)
            s["stars"] = ids
            s["deck"] = self.deck(region, s["plan"], s["focus"])
            size = sum(s["deck"].values())
            if not 22 <= size <= 30:
                self.problem(where, "%s: a deck of %d cards" % (s["name"], size))

    def picture(self, text, region, worn):
        """The power picture that suits a star: of the power whose words are closest to its own, each worn once a boss."""
        def words(t):
            return set(re.findall(r"[a-z]{3,}|[+]\d[|][+]\d", t.lower())) - {"the", "your", "you", "and", "when", "for", "each", "this"}

        mine = words(text)
        best = None
        for pid, p in sorted(self.powers_known.items()):
            if not re.match(r"base:(foe|power|boss|phase|giant)_(?!mark_|night_)", pid) or pid in worn or not os.path.exists(
                    os.path.join(ROOT, "art", "powers", pid.replace(":", "--") + ".jpg")):
                continue
            theirs = words(p.get("text", ""))
            s = len(mine & theirs) / float(len(mine | theirs) or 1) + 0.05 * (region in str(p.get("regions", "")))
            if best is None or s > best[0]:
                best = (s, pid)
        worn.add(best[1])
        return best[1]

    # ---------- what every boss shares ----------
    def siege(self, path):
        """siege.txt: '! reason | Name | hero's words | picture | rules', '* style | Name | picture | rules',
        '+ kind | Name | picture | what it does | rules or settings'"""
        out = {"answers": {}, "last": {}, "upgrades": []}
        for i, line in enumerate(open(path, encoding="utf-8"), 1):
            line, where = line.strip(), "siege.txt:%d" % i
            if not line or line.startswith("#"):
                continue
            sign, bits = line[0], [x.strip() for x in line[1:].split("|")]
            if sign == "!":
                reason, name, words, art, text = bits[:4] + ["|".join(bits[4:]).strip()]
                pid = "lair:answer_" + reason
                self.power(pid, name, text, self.compile("answer", "", name, text, where), art, where)
                out["answers"][reason] = {"power": pid, "why": words}
            elif sign == "*":
                style, name, art, text = bits[:3] + ["|".join(bits[3:]).strip()]
                pid = "lair:last_" + style
                now = self.compile("last", "", name, text, where)
                self.power(pid, name, text, now, art, where, phase=2)
                out["last"][style] = pid
            elif sign == "+":
                kind, name, art, text = bits[:3] + ["|".join(bits[3:]).strip()]
                uid = star_text.slug(name)
                e = {"id": uid, "kind": kind, "name": name, "art": art, "text": re.sub(r"\s*\[.*\]$", "", re.sub(r"[{}]", "", text))}
                m = re.search(r"\[(.*)\]$", text)
                if m:
                    for pair in m.group(1).split():
                        k, v = pair.split("=")
                        if k not in ("nexus", "bluff", "slack", "every", "vulnerable", "heal"):
                            self.problem(where, "unknown setting " + k)
                        e[k] = int(v)
                    text = text[:m.start()].strip()
                abilities = self.compile("upgrade", "", name, text, where)
                if abilities:
                    pid = "lair:up_" + uid
                    self.power(pid, name, text, abilities, art, where)
                    e["power"] = pid
                elif not m:
                    self.problem(where, name + " does nothing")
                if art not in self.powers_known:
                    self.problem(where, "no picture " + art)
                out["upgrades"].append(e)
        for r in REASONS:
            if r not in out["answers"]:
                self.problem("siege.txt", "no answer to " + r)
        for s in STYLES:
            if s not in out["last"]:
                self.problem("siege.txt", "no second phase for " + s)
        return out

    def build(self):
        self.art = {"powers": {}, "cards": {}}
        names = [os.path.basename(p)[:-4] for p in glob.glob(os.path.join(DESIGNS, "*.txt")) if not p.endswith("siege.txt")]
        for n in names:
            if n not in ORDER:
                self.problem(n, "not in ORDER")
        bosses = [self.boss(os.path.join(DESIGNS, n + ".txt")) for n in ORDER if n in names]
        for b in bosses:
            b.pop("worn", None)
        siege = self.siege(os.path.join(DESIGNS, "siege.txt"))
        seen = {}
        for p in self.powers.values():
            if p["name"] in seen:
                self.problem(p["id"], "%s is also the name of %s" % (p["name"], seen[p["name"]]))
            seen[p["name"]] = p["id"]
        texts = collections.defaultdict(list)
        for p in self.powers.values():
            texts[p["text"]].append(p["id"])
        for t, ids in texts.items():
            if len(ids) > 1 and not t.startswith("Round Start: Grant all allies +1|+1 for each 3"):
                self.problem(", ".join(ids), "the same text: " + t)
        return {"schema_version": 1, "about": "Written by tools/lair_bosses.py. Never edit by hand.", "bosses": bosses, "answers": siege["answers"],
                "last": siege["last"], "upgrades": siege["upgrades"], "powers": list(self.powers.values()), "cards": list(self.new_cards.values()), "items": ITEMS, "art": self.art}


def main(argv):
    tool = Tool()
    data = tool.build()
    text = json.dumps(data, ensure_ascii=False, indent=1) + "\n"
    if "--decks" in argv:
        for b in data["bosses"]:
            for s in b["sets"]:
                print("%s, %s: %s" % (b["name"], s["name"], ", ".join("%s (%d)" % (tool.cards[i]["name"], tool.cards[i]["cost"]) for i in s["deck"])))
    if tool.problems:
        print("\n".join(tool.problems))
        print("%d problems" % len(tool.problems))
        return 1
    if "--check" in argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text:
            print("assets/lairs/lairs.json differs: run python tools/lair_bosses.py")
            return 1
        print("lair bosses: in step")
        return 0
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("%d bosses, %d powers, %d cards" % (len(data["bosses"]), len(data["powers"]), len(data["cards"])))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
