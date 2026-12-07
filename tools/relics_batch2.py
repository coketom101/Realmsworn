"""Relics batch 2 (gameplay overhaul Phase 2, Thomas 2026-12-06): about 300 new relics across every bundled pack,
about 30 game-breaking legendaries, and the 24 dull universal relics upgraded in place.

Designs live in tools/relic_designs/ (dsl.py helpers; base.py, exp1.py, beyond.py, astra.py, upgrades.py). This
script writes each pack's fragment file relics/relics_batch2.json, rewrites the upgraded relics by id, and writes
the art looks (base/Expansion 1: tools/art/relic_looks.json; Worlds Beyond and Astralab: the set's
tools/art/themed_looks/<set>.json "relics"). Every new relic is "universal" (it joins every adventure's relic pool,
packs included); legendary relics never show up in ordinary offers (AdventureRun: only Nightmare final bosses,
secret bosses and the Weekly Cache's legendary tier). Relics that push a pack keyword or a mechanic are only offered
once the deck holds cards with it ("requires"); most others carry a "synergy" deck tag that makes them come up more
often for decks that fit.

Re-run after changing a design (idempotent; it rewrites its own files and edits the upgraded relics by id), then
`python tools/uncap_pass.py --check` and `python tools/card_wording.py`.

    python tools/relics_batch2.py            # write
    python tools/relics_batch2.py --check    # report problems only (exit 1 if any)
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))

from relic_designs import astra, base, beyond, exp1, upgrades  # noqa: E402
import uniqueness_pass  # noqa: E402
UNIQUE_TEXT = {k: w["text"] for k, w in uniqueness_pass.REWRITES.items()}

FRAGMENT = "relics_batch2.json"
MAX_TEXT = 120
LOOKS_FILE = os.path.join(ROOT, "tools", "art", "relic_looks.json")
THEMED = os.path.join(ROOT, "tools", "art", "themed_looks")
ASTRA = ("astra_torment", "astra_elight", "astra_rev")


def pack_dir(pack):
    return os.path.join(ROOT, "content", "base") if pack == "base" else os.path.join(ROOT, "content", "packs", pack)


def batches():
    """pack -> [(relic, look file key or None)]"""
    out = {"base": [(r, None) for r in base.RELICS], "expansion1": [(r, None) for r in exp1.RELICS]}
    out["beyond"] = [(r, s) for s, lst in beyond.SETS.items() for r in lst] + [(r, "starfall") for r in beyond.EXTRA]   # pack-wide relics share the Starfall look (tests/test_themed_art.py)
    for p in ASTRA:
        out[p] = [(r, p) for r in astra.relics_of(p)]
    return out


BONUSES = {}
for m in (base, exp1, beyond, astra):
    BONUSES.update(m.BONUSES)


def load_relics(pack_path, skip=None):
    out = []
    paths = [os.path.join(pack_path, "relics.json")] + sorted(glob.glob(os.path.join(pack_path, "relics", "*.json")))
    for p in paths:
        if os.path.exists(p) and os.path.basename(p) != skip:
            out += [(p, r) for r in json.load(open(p, encoding="utf-8")).get("relics", [])]
    return out


def all_other_relics():
    out = []
    for d in [os.path.join(ROOT, "content", "base")] + sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*"))):
        out += load_relics(d, skip=FRAGMENT)
    return out


def check(groups):
    problems = []
    others = all_other_relics()
    ids = {r["id"] for _, r in others}
    names = {r["name"].lower(): r["id"] for _, r in others}
    texts = {r.get("text", ""): r["id"] for _, r in others}
    for pack, lst in groups.items():
        for r, _ in lst:
            rid = r["id"]
            if not rid.startswith(("base:" if pack == "base" else pack + ":")):
                problems.append(f"{rid}: id must start with the pack id")
            if rid in ids:
                problems.append(f"{rid}: duplicate id")
            ids.add(rid)
            if r["name"].lower() in names:
                problems.append(f"{rid}: name {r['name']} already used by {names[r['name'].lower()]}")
            names[r["name"].lower()] = rid
            if r["text"] in texts:
                problems.append(f"{rid}: same text as {texts[r['text']]}")
            texts[r["text"]] = rid
            if len(r["text"]) > MAX_TEXT:
                problems.append(f"{rid}: text is {len(r['text'])} characters (max {MAX_TEXT})")
            if not r.get("_look"):
                problems.append(f"{rid}: needs a look for its picture")
            if re.search(r"\bWhenever\b|  ", r["text"]):
                problems.append(f"{rid}: plain words (no 'Whenever', no double spaces)")
            caps = [a for a in r["abilities"] if a.get("restriction", {}).get("per_round")]
            for a in caps:
                if "Once a round" not in r["text"] and "first" not in r["text"].lower() and "first two" not in r["text"].lower():
                    problems.append(f"{rid}: a per-round cap must be named in the text")
            if any(c.get("type") == "round_at_least" for a in r["abilities"] for c in a.get("conditions", [])):
                problems.append(f"{rid}: no round gates (overhaul rule)")
    return problems


def strip(r):
    r = dict(r)
    r.pop("_look", None)
    r.update(BONUSES.get(r["id"], {}))
    return r


def write_json(path, data):
    """Writes JSON in the file's own indent (2 for new files)."""
    indent = 2
    if os.path.exists(path):
        m = re.match(r"\{\n( +)\"", open(path, encoding="utf-8").read(200))
        indent = len(m.group(1)) if m else 2
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=indent, ensure_ascii=False)
        f.write("\n")


def write_fragments(groups):
    for pack, lst in groups.items():
        path = os.path.join(pack_dir(pack), "relics", FRAGMENT)
        write_json(path, {"schema_version": 1, "relics": [strip(r) for r, _ in lst]})


def apply_upgrades():
    """Rewrites the upgraded relics in their own files (only while their text is still the old one)."""
    left = dict(upgrades.UPGRADES)
    report = []
    for path in [os.path.join(ROOT, "content", "base", "relics.json")] + sorted(glob.glob(os.path.join(ROOT, "content", "base", "relics", "*.json"))):
        data = json.load(open(path, encoding="utf-8"))
        changed = False
        for r in data.get("relics", []):
            if r["id"] not in left:
                continue
            old, new, abilities = left.pop(r["id"])
            if r.get("text") == new and r.get("abilities") == abilities:
                continue
            if r.get("text") != old and r.get("text") == UNIQUE_TEXT.get(r["id"]):
                continue  # rewritten again by tools/uniqueness_pass.py
            if r.get("text") != old:
                report.append(f"{r['id']}: text changed since the design ({r.get('text')!r}); left alone")
                continue
            r["text"] = new
            r["abilities"] = abilities
            changed = True
        if changed:
            write_json(path, data)
    report += [f"{rid}: not found" for rid in left]
    return report


def write_looks(groups):
    plain = {}
    themed = {}
    for pack, lst in groups.items():
        for r, key in lst:
            if key is None:
                plain[r["id"]] = r["_look"]
            else:
                themed.setdefault(key, {})[r["id"].split(":", 1)[1]] = r["_look"]
    write_json(LOOKS_FILE, dict(sorted(plain.items())))
    for key, looks in themed.items():
        path = os.path.join(THEMED, key + ".json")
        data = json.load(open(path, encoding="utf-8"))
        rel = data.setdefault("relics", {})
        rel.update(looks)
        write_json(path, data)


def summary(groups):
    from collections import Counter
    total = Counter()
    for pack, lst in groups.items():
        c = Counter(r["rarity"] for r, _ in lst)
        total.update(c)
        print(f"{pack:14s} {len(lst):4d}  " + "  ".join(f"{k} {c[k]}" for k in ("common", "rare", "epic", "legendary")))
    print(f"{'total':14s} {sum(total.values()):4d}  " + "  ".join(f"{k} {total[k]}" for k in ("common", "rare", "epic", "legendary")))


def main():
    groups = batches()
    problems = check(groups)
    summary(groups)
    if "--check" in sys.argv:
        for p in problems:
            print("PROBLEM", p)
        sys.exit(1 if problems else 0)
    if problems:
        for p in problems:
            print("PROBLEM", p)
        sys.exit(1)
    write_fragments(groups)
    for line in apply_upgrades():
        print("UPGRADE", line)
    # near-copies of other relics, items, Marks or stars get their rewrite (tools/uniqueness_pass.py)
    uniqueness_pass.apply_all(quiet=True)
    write_looks(groups)
    print("written")


if __name__ == "__main__":
    main()
