"""Builds assets/dialogue/boss_lines.json: what each boss says in its speech bubble (written lines, no audio).

Lines live in tools/boss_lines_data.py (BOSSES by stop name, SETS by region or set, DEFAULT) and, since 2026-12-24, in
tools/boss_taunts_data.py (OWN: more bosses with lines of their own; what bosses say in the middle of a fight and when
you meet again). This script walks every
boss stop of every bundled adventure, finds its region (the adventure's own region, else the region most of the
enemy's cards print) and writes the resolved lines per stop name, so the game only has to look a name up. Stops the
game meets that are not in the file (studio adventures, custom packs) fall back on the region pools and DEFAULT, which
are written too. src/content/boss_lines.gd reads the file.

    python tools/boss_lines.py           # write the file
    python tools/boss_lines.py --check   # fail if the file is stale a boss lacks a line or an entry names no boss stop
"""
import collections
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import boss_lines_data as data  # noqa: E402
import boss_taunts_data as taunts  # noqa: E402

OUT = os.path.join(ROOT, "assets", "dialogue", "boss_lines.json")
MOMENTS = ["intro", "phase", "defeat", "win"]
TAUNTS = ["hit", "fell"]                       # in the middle of a fight
SHARED = TAUNTS + ["guard", "back", "beaten"]  # what a region's pool holds on top of MOMENTS
MAX = 90


def bosses():
    """Every boss with lines of its own: {name: {moment: [lines]}}."""
    out = {name: dict(lines) for name, lines in data.BOSSES.items()}
    for name, (intro, intro2, phase, defeat, win, hit, fell) in taunts.rows(taunts.OWN, 7).items():
        out[name] = {"intro": [intro, intro2], "phase": [phase], "defeat": [defeat], "win": [win], "hit": [hit], "fell": [fell]}
    for name, (hit, fell) in taunts.rows(taunts.TAUNTS, 2).items():
        out.setdefault(name, {}).update({"hit": [hit], "fell": [fell]})
    return out


def pools():
    """The pool of every region or set, "DEFAULT" included."""
    out = {name: {m: list(lines.get(m, data.DEFAULT[m])) for m in MOMENTS}
           for name, lines in list(data.SETS.items()) + [("DEFAULT", data.DEFAULT)]}
    for name, cells in taunts.rows(taunts.SETS, 5).items():
        out.setdefault(name, {}).update({m: [line] for m, line in zip(SHARED, cells)})
    return out


BOSSES = bosses()
POOLS = pools()


def _files(kind):
    out = []
    for root in [os.path.join(ROOT, "content", "base")] + sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*"))):
        main = os.path.join(root, kind + ".json")
        if os.path.exists(main):
            out.append(main)
        out += sorted(glob.glob(os.path.join(root, kind, "*.json")))
    return out


def _load(kind):
    rows = []
    for f in _files(kind):
        with open(f, encoding="utf-8") as fh:
            rows += json.load(fh).get(kind, [])
    return rows


def short_name(name):
    """The boss's name without a title after a comma ("The Cinder Pretender, Crowned" -> "The Cinder Pretender")."""
    return name.split(",")[0].strip()


def _enemy_region(enemy, cards, decks):
    ids = list(enemy.get("cards", []))
    if not ids and enemy.get("deck"):
        ids = decks.get(enemy["deck"], [])
    count = collections.Counter()
    for cid in ids:
        region = cards.get(str(cid).split("@")[0], {}).get("region", "")
        if region:
            count[region] += 1
    return count.most_common(1)[0][0] if count else ""


def lines_for(name, region):
    """The lines for one boss stop: its own (by full name, then short name), else its region's pool, else DEFAULT."""
    pool = POOLS.get(region, POOLS["DEFAULT"])
    own = BOSSES.get(name) or BOSSES.get(short_name(name)) or {}
    return {m: [line.replace("{name}", short_name(name)) for line in own.get(m, pool[m])] for m in MOMENTS + TAUNTS}


def build():
    cards = {c["id"]: c for c in _load("cards")}
    decks = {}
    for d in _load("decks"):
        decks[d["id"]] = [e["card"] if isinstance(e, dict) else e for e in d.get("cards", [])]
    stops = {}
    regions = {}
    for adv in _load("adventures"):
        for node in adv.get("nodes", []):
            if node.get("type") != "boss" or not node.get("name"):
                continue
            name = node["name"]
            if name in stops:
                continue
            region = adv.get("region") or _enemy_region(node.get("enemy", {}), cards, decks)
            regions[name] = region
            stops[name] = lines_for(name, region)
    out = {"schema_version": 1, "stops": dict(sorted(stops.items())),
           "sets": {k: v for k, v in sorted(POOLS.items()) if k != "DEFAULT"},
           "default": POOLS["DEFAULT"]}
    return out, regions


def problems(out):
    found = []
    names = set(out["stops"]) | {short_name(n) for n in out["stops"]}
    for key in BOSSES:
        if key not in names:
            found.append("lines for a boss that is no boss stop: %s" % key)
        for m in MOMENTS + TAUNTS:
            if not BOSSES[key].get(m):
                found.append("%s has no %s line" % (key, m))
    for key, pool in POOLS.items():
        for m in MOMENTS + SHARED:
            if not pool.get(m):
                found.append("the pool %s has no %s line" % (key, m))
    for key, entry in list(BOSSES.items()) + list(POOLS.items()):
        for m, lines in entry.items():
            for line in lines:
                if len(line) > MAX:
                    found.append("%s %s line over %d characters: %s" % (key, m, MAX, line))
    return found


def text(out):
    return json.dumps(out, indent=1, ensure_ascii=False) + "\n"


def main():
    out, regions = build()
    found = problems(out)
    if "--check" in sys.argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text(out):
            found.append("assets/dialogue/boss_lines.json is stale: run python tools/boss_lines.py")
        for f in found:
            print(f)
        sys.exit(1 if found else 0)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(text(out))
    own = sum(1 for n in out["stops"] if n in BOSSES or short_name(n) in BOSSES)
    pooled = collections.Counter(regions[n] or "(default)" for n in out["stops"]
                                 if not (n in BOSSES or short_name(n) in BOSSES))
    print("%d boss stops: %d with their own lines, the rest from pools %s" % (len(out["stops"]), own, dict(pooled)))
    for f in found:
        print("PROBLEM", f)


if __name__ == "__main__":
    main()
