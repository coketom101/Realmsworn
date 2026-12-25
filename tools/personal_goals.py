#!/usr/bin/env python3
"""Personal goals: a challenge every champion sets at the start of a run, and the gift it gives for it.

    python tools/personal_goals.py            writes assets/personal_goals/goals.json and <pack>/powers/personal_gifts.json
    python tools/personal_goals.py --check    the same without writing: exit 1 when something differs or is wrong (tests)
    python tools/personal_goals.py --log <file>...   works the numbers out again from simulated runs (see NUMBERS)

The words are in tools/personal_goals/*.txt, one line per champion (see base.txt):

    <champion> | <what it counts, {n} = how often> [=counter] | <gift's name>: <gift's rules> | "<what the champion says>"

A champion has up to six goals, all made from that line, its card and its deck:
    deed        the count its level-up hangs on (or =counter), over the road's won battles
    clan        summoning units of its deck's main tribe, over the road's won battles
    feat_deed   the same count within one won battle
    feat_clan   that many of the tribe on the board at the same moment
    feat_power  the champion itself grown to that much Power
    feat_swift  a battle won by that round (playstyles that like it short)
The run (src/adventure/personal_goals.gd) offers one of the first two and one of the feats. The gift is a power read from
its own rules text by star_text.py, so words and rule cannot drift apart; a feat pays its stronger "II" version.

NUMBERS: tools/personal_goals/numbers.json holds what the bots reach, {champion: {star set: [...]}}; made from
"GOALS" lines of tools/simulate_adventure.gd (argument `goallog`), see log().
"""
import collections
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import star_rewrite as sr  # noqa: E402
import star_sets  # noqa: E402
import star_text  # noqa: E402

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "personal_goals")
NUMBERS = os.path.join(HERE, "numbers.json")
OUT = os.path.join(sr.ROOT, "assets", "personal_goals", "goals.json")
PREFIX = "gift_"
ANYONE = "any"        # src/adventure/personal_goals.gd ANYONE
MAX_GIFT, MAX_QUOTE, MAX_DEED = 100, 95, 52
ANYONE_N = {"lo": [3.0, 0, 5, 0, 12, 5], "hi": [5.0, 0, 8, 0, 30, 4]}   # enemies beaten, the champion grown, a quick win
FEAT = 0.85          # a feat asks for what the bots reach in the best 15 of 100 battles
SWIFTLY = 0.3        # and a quick win for the round by which they had won 30 of 100 against elites and bosses
SWIFT = ("aggro", "tempo", "midrange")
MIN_CLAN = 5          # copies in the starting deck for a tribe to be worth a goal
PLURAL = {"drake": "Drakes", "witch": "Witches", "wraith": "Wraiths", "mecha": "Mecha", "vermin": "Vermin", "rimeborn": "Rimeborn", "deepkin": "Deepkin",
          "bloodsworn": "Bloodsworn", "brood": "Brood", "covenant": "Covenant units", "yokai": "Yokai", "samurai": "Samurai", "synth": "Synths",
          "mummy": "Mummies", "kin": "Kin", "voidborn": "Voidborn", "toy": "Toys", "lawman": "Lawmen"}


def full_id(pack, short):
    return "%s:champ_%s" % (pack, short)


def read_lines():
    """[(champion id, deed, counter or "", gift name, gift rules, quote, where)], problems"""
    out, problems = [], []
    for path in sorted(glob.glob(os.path.join(HERE, "*.txt"))):
        name = os.path.basename(path)
        pack = {"base.txt": "base"}.get(name, "expansion1")
        for i, line in enumerate(open(path, encoding="utf-8"), 1):
            line = line.strip()
            where = "%s:%d" % (name, i)
            if not line or line.startswith("#"):
                continue
            if line.startswith("@"):
                pack = line[1:].strip()
                continue
            parts = [p.strip() for p in line.split(" | ")]
            if len(parts) != 4 or ": " not in parts[2] or not re.fullmatch(r'".+"', parts[3]):
                problems.append("%s: not a line of four parts" % where)
                continue
            deed, _, counter = parts[1].partition(" =")
            gift, _, rules = parts[2].partition(": ")
            out.append((full_id(pack, parts[0]), deed.strip(), counter.strip(), gift.strip(), rules.strip(), parts[3].strip('"'), where))
    return out, problems


def level_counter(card):
    lv = card.get("level_up") or {}
    return lv.get("counter", "") if isinstance(lv, dict) else ""


def plural(book, sid):
    short = sid.split(":")[-1]
    if short in PLURAL:
        return PLURAL[short]
    name = book.words.subtypes[sid].get("name", short.title())
    return name[:-1] + "ies" if name.endswith("y") else name + "s"


def clan_of(book, champ):
    """The tribe most of the starting deck's units belong to, or "": (subtype id, copies)."""
    n = collections.Counter()
    for c in book.decks[champ["starter_deck"]]["cards"]:
        card = book.cards.get(c.split("@")[0], {})
        if card.get("type") == "unit":
            n.update(card.get("subtypes", []))
    top = sorted(n.items(), key=lambda kv: (-kv[1], kv[0]))
    return top[0] if top and top[0][1] >= MIN_CLAN else ("", 0)


def grows(abilities, book):
    """A gift needs a number its II version can raise."""
    for e in book._ops([a["effects"] for a in abilities]):
        if e.get("op") in ("buff", "buff_hand", "damage", "heal", "add_stacks", "forge", "drain", "arm_nexus", "swell"):
            return True
    return False


def build(book):
    """({champion: entry of goals.json}, {gift id: power}, problems)"""
    lines, problems = read_lines()
    _, own_labels, verbs, _ = star_sets.read_designs()
    entries, gifts = {}, {}
    names = {p["name"]: i for i, p in book.powers.items() if not p.get("gift")}
    for kind in ("relics", "items", "cards"):
        for i, e in (sr._load(kind)).items():
            names.setdefault(e["name"], i)
    quotes = {}
    anyone = [l for l in lines if l[0].endswith("champ_*")]
    if len(anyone) != 1:
        problems.append("one line for * (every champion without its own) belongs in base.txt")
    for cid, deed, counter, name, rules, quote, where in lines:
        if cid.endswith("champ_*"):
            cid, champ, gid = ANYONE, {"id": "base:" + ANYONE, "card": "", "starter_deck": ""}, "base:" + PREFIX + ANYONE
        else:
            champ, gid = book.champs.get(cid), cid.replace(":champ_", ":" + PREFIX)
        if champ is None:
            problems.append("%s: unknown champion %s" % (where, cid))
            continue
        if cid in entries:
            problems.append("%s: %s has two lines" % (where, cid))
        card = book.cards.get(champ["card"], {})
        counter = counter or level_counter(card)
        if not counter:
            problems.append("%s: %s has no level-up count: name one with =counter" % (where, cid))
        if deed.count("{n}") != 1:
            problems.append("%s: the goal needs one {n}" % where)
        labels = book.labels(cid, own_labels.get(cid, {})) if cid != ANYONE else {}
        try:
            st, abilities = star_text.compile_star(book.words, champ, name, rules, labels, verbs.get(cid, ()))
            if not grows(abilities, book):
                problems.append("%s: %s has no number that can grow for a feat" % (where, name))
            for p in star_sets.check_star(book, cid, None, 0, abilities, st, set(st.used)) if cid != ANYONE else []:
                problems.append("%s: %s: %s" % (where, name, p))
            gifts[gid] = star_sets.settle({"id": gid, "name": name, "rarity": "epic", "kind": "personal_gift", "gift": True, "weight": 0,
                                           **({"champion": cid} if cid != ANYONE else {}), "text": star_text.shown(rules), "abilities": abilities}, "powers")
            if len(gifts[gid]["text"]) > MAX_GIFT:
                problems.append("%s: %s: %d characters" % (where, name, len(gifts[gid]["text"])))
        except star_text.Unknown as x:
            problems.append("%s: %s: %s" % (where, name, x))
        if name in names:
            problems.append("%s: the name %s is taken by %s" % (where, name, names[name]))
        names[name] = gid
        if quote in quotes:
            problems.append("%s: %s says the same" % (where, quotes[quote]))
        quotes[quote] = cid
        if len(quote) > MAX_QUOTE:
            problems.append("%s: the quote has %d characters" % (where, len(quote)))
        if len(deed) > MAX_DEED:
            problems.append("%s: the goal has %d characters" % (where, len(deed)))
        clan, _ = clan_of(book, champ) if cid != ANYONE else ("", 0)
        entries[cid] = {"deed": deed, "counter": counter, "quote": quote, "gift": gid}
        if clan:
            entries[cid]["clan"], entries[cid]["clans"] = clan, plural(book, clan)
        if champ.get("playstyle") in SWIFT:
            entries[cid]["swift"] = True
    for cid in book.champs:
        if cid not in entries:
            problems.append("no line for " + cid)
    return entries, gifts, problems


def outputs(entries, gifts):
    numbers = json.load(open(NUMBERS, encoding="utf-8")) if os.path.exists(NUMBERS) else {}
    out = {}
    rows = []
    for cid in sorted(entries):
        e = dict(entries[cid])
        if cid in numbers:
            e["n"] = numbers[cid]
        rows.append(" %s: %s" % (json.dumps(cid), json.dumps(e, ensure_ascii=False)))
    out[OUT] = '{"schema_version": 1, "champions": {\n%s\n}}\n' % ",\n".join(rows)
    packs = collections.defaultdict(list)
    for i, e in gifts.items():
        packs[i.split(":", 1)[0]].append(e)
    for pack, list_ in packs.items():
        root = os.path.join(sr.ROOT, "content", "base") if pack == "base" else os.path.join(sr.ROOT, "content", "packs", pack)
        rows = ",\n".join(" " + json.dumps(e, ensure_ascii=False) for e in sorted(list_, key=lambda e: e["id"]))
        out[os.path.join(root, "powers", "personal_gifts.json")] = '{"schema_version": 1, "powers": [\n%s\n]}\n' % rows
    return out


def main(argv):
    if "--log" in argv:
        log(argv[argv.index("--log") + 1:])
    book = star_sets.Book()
    entries, gifts, problems = build(book)
    for p in problems:
        print(p)
    print("%d champions, %d problems" % (len(entries), len(problems)))
    differ = 0
    for path, text in sorted(outputs(entries, gifts).items()):
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
        if old == text:
            continue
        differ += 1
        if "--check" in argv:
            print("differs from the lines: " + os.path.relpath(path, sr.ROOT))
        elif not problems:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            print("wrote " + os.path.relpath(path, sr.ROOT))
    return 1 if problems or "--check" in argv and differ else 0


# ---------- how many ----------

def share(values, part):
    """The value `part` of the way up the sorted list."""
    v = sorted(values)
    return v[min(len(v) - 1, int(part * len(v)))]


def row_of(battles, entry):
    """[deed, clan, feat_deed, feat_clan, feat_power, feat_swift] from won battles [elite or boss, rounds, deed, clan,
    board, power]; 0 = this goal is not for this champion."""
    if len(battles) < 5:
        return None
    col = list(zip(*battles))

    def usual(v):   # the mean without the battles that ran away
        top = share(v, 0.85)
        return sum(min(x, top) for x in v) / len(v)
    seen = [x for x in col[5] if x > 0]
    big = [b[1] for b in battles if b[0]] or list(col[1])
    clan = bool(entry.get("clan"))
    return [round(usual(col[2]), 1), round(usual(col[3]), 1) if clan else 0, share(col[2], FEAT), min(6, share(col[4], FEAT)) if clan else 0,
            share(seen, FEAT) if len(seen) >= 0.4 * len(battles) else 0, max(3, share(big, SWIFTLY))]


def log(files):
    """Works numbers.json out from what `champion_ratings.py fetch` collected for a plan with "goals": true."""
    entries = json.load(open(OUT, encoding="utf-8"))["champions"]
    runs = {}
    for path in files:
        for test, champs in json.load(open(path, encoding="utf-8")).items():
            for cid, rows in champs.items():
                runs.setdefault(test, {}).setdefault(cid, []).extend(rows)
    numbers = json.load(open(NUMBERS, encoding="utf-8")) if os.path.exists(NUMBERS) else {}
    for cid, e in entries.items():
        for s in "123":
            rows = [row_of(runs.get("goals_%s/%s" % (end, s), {}).get(cid, []), e) for end in ("lo", "hi")]
            if cid == ANYONE or not any(rows):
                continue
            # A quick win is for the playstyles that like it, and for a star set that wins before anything can add up.
            if not e.get("swift") and min(r[5] for r in rows if r) > 3:
                rows = [r and r[:5] + [0] for r in rows]
            numbers.setdefault(cid, {})[s] = {"lo": rows[0] or rows[1], "hi": rows[1] or rows[0]}
    numbers[ANYONE] = {"1": ANYONE_N}
    with open(NUMBERS, "w", encoding="utf-8") as fh:
        fh.write("{\n%s\n}\n" % ",\n".join(" %s: %s" % (json.dumps(c), json.dumps(numbers[c])) for c in sorted(numbers)))
    print("numbers for %d champions" % len(numbers))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
