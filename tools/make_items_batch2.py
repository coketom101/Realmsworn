#!/usr/bin/env python3
"""Items batch 2 (overhaul Phase 2, 2026-12-06: Thomas asked for many more card items with playstyle variety, effects
tied to champions and subtypes, keyword givers and twists, Siege spell items and legendaries, in every pack).

The designs live in tools/items_batch2/<pack>.py; this writes each pack's fragment content/<pack>/items/items_batch2.json
(the whole file, so re-running is safe) and the picture looks to tools/art/item_looks.json (read by make_art_list.py).
Offer rules on items (AdventureRun.why_no_item_offer / item_weight): champions, requires, synergy, weight; fit rules
(CardDB._item_fit): subtypes, fits.

    python tools/make_items_batch2.py           # write
    python tools/make_items_batch2.py --check   # exit 1 if the files are not what the designs make
"""
import importlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import uniqueness_pass  # noqa: E402
import everywhere_pass  # noqa: E402  (Everywhere buffs stay converted: tools/everywhere_pass.py)
# pack module -> content folder
PACKS = {"base": "content/base"}
for mod, folder in (("expansion1", "content/packs/expansion1"), ("astra", None), ("beyond", "content/packs/beyond"),
                    ("subtypes", None), ("new63", None)):
    if os.path.exists(os.path.join(ROOT, "tools", "items_batch2", mod + ".py")):
        PACKS[mod] = folder
LOOKS = os.path.join(ROOT, "tools", "art", "item_looks.json")
FILE = "items_batch2.json"


def build():
    """{content folder: [items]} and {item id: look}."""
    by_folder, looks = {}, {}
    for mod in PACKS:
        m = importlib.import_module("items_batch2." + mod)
        groups = m.items() if isinstance(m.items(), dict) else {PACKS[mod]: m.items()}
        for folder, its in groups.items():
            for it in its:
                looks[it["id"]] = it.pop("_look")
                by_folder.setdefault(folder, []).append(it)
    # near-copies of other items, relics, Marks or stars get their rewrite (tools/uniqueness_pass.py)
    for its in by_folder.values():
        uniqueness_pass.fix_entries(its)
        for it in its:
            everywhere_pass.convert(it, "items")
    return by_folder, looks


def dumps(obj):
    return json.dumps(obj, indent=2, ensure_ascii=False) + "\n"


def main():
    check = "--check" in sys.argv
    by_folder, looks = build()
    ids = [it["id"] for its in by_folder.values() for it in its]
    dup = sorted({i for i in ids if ids.count(i) > 1})
    if dup:
        sys.exit("duplicate ids: %s" % dup)
    bad = []
    for folder, its in sorted(by_folder.items()):
        path = os.path.join(ROOT, folder, "items", FILE)
        text = dumps({"schema_version": 1, "items": its})
        if check:
            if not os.path.exists(path) or open(path, encoding="utf-8").read() != text:
                bad.append(path)
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, "w", encoding="utf-8").write(text)
        print("%-32s %3d items" % (folder, len(its)))
    old = json.load(open(LOOKS, encoding="utf-8")) if os.path.exists(LOOKS) else {}
    if check:
        if old != looks:
            bad.append(LOOKS)
    else:
        open(LOOKS, "w", encoding="utf-8").write(dumps(dict(sorted(looks.items()))))
    print("total %d items" % len(ids))
    if bad:
        print("out of date: " + ", ".join(bad))
        sys.exit(1)


if __name__ == "__main__":
    main()
