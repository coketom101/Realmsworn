"""Sets every champion's "support_cards" (what it brings as a support champion or the second champion of a duo) to the
best two of its own overhaul support cards (cards that print "support_of": <champion id>): one unit and one other
card where it has both, rare before common, then the higher card-curve ratio.

    python tools/support_cards_pick.py           edit the champion files in place (each file keeps its layout)
    python tools/support_cards_pick.py --check   report champions whose pick is out of date, exit 1 if any

Re-run it after the support card scripts (tools/support_cards_*.py) or anything that rewrites champion files
(roster/expansion/beyond batches, tools/import_astralab.gd + balance_astralab.py, astralab_court.py).
"""
import glob
import json
import os
import sys

import card_curve

HERE = os.path.dirname(os.path.abspath(__file__))
CONTENT = os.path.join(os.path.dirname(HERE), "content")
RARITY = {"epic": 3, "rare": 2, "common": 1}


def champion_files():
    out = []
    for root in [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*"))):
        out += glob.glob(os.path.join(root, "champions.json")) + sorted(glob.glob(os.path.join(root, "champions", "*.json")))
    return out


def big_units():
    """A champion's own big units (tools/big_units_signature.py) are its cards, not support cards it brings along."""
    import big_units_signature
    own = {d.card for d in big_units_signature.designs()}
    return own | {cid for cid, c in card_curve.Db().cards.items() if c.get("own_big_unit")}


def picks():
    db = card_curve.Db()
    sc = card_curve.Scorer(db)
    mine = {}
    big = big_units()
    for cid, c in db.cards.items():
        if c.get("support_of") and cid not in big:
            mine.setdefault(c["support_of"], []).append(cid)

    def rank(cid):
        c = db.cards[cid]
        return (RARITY.get(c.get("rarity"), 0), round(card_curve.card_ratio(db, sc, cid), 3), cid)

    out = {}
    for champ, ids in mine.items():
        units = sorted([i for i in ids if db.cards[i]["type"] == "unit"], key=rank, reverse=True)
        other = sorted([i for i in ids if db.cards[i]["type"] != "unit"], key=rank, reverse=True)
        pick = units[:1] + other[:1]
        rest = sorted([i for i in ids if i not in pick], key=rank, reverse=True)
        out[champ] = (pick + rest)[:2]
    return out


def run(write):
    want = picks()
    stale = []
    for f in champion_files():
        raw = open(f, encoding="utf-8").read()
        doc = json.loads(raw)
        dirty = False
        for ch in doc.get("champions", []):
            new = want.get(ch["id"])
            if new and ch.get("support_cards") != new:
                stale.append(ch["id"])
                ch["support_cards"] = new
                dirty = True
        if dirty and write:
            indent = card_curve_indent(raw)
            sort = raw.rstrip("\n") == json.dumps(json.loads(raw), indent=indent, ensure_ascii=False, sort_keys=True)
            ascii_only = raw.isascii() and "\\u" in raw
            with open(f, "w", encoding="utf-8") as fh:
                fh.write(json.dumps(doc, indent=indent, ensure_ascii=ascii_only, sort_keys=sort)
                         + ("\n" if raw.endswith("\n") else ""))
    missing = [c for c in all_champions() if c not in want]
    return stale, missing


def card_curve_indent(raw):
    import re
    m = re.search(r"\n( +)\"", raw)
    return len(m.group(1)) if m else None


def all_champions():
    ids = []
    for f in champion_files():
        ids += [ch["id"] for ch in json.load(open(f, encoding="utf-8")).get("champions", [])]
    return ids


if __name__ == "__main__":
    check = "--check" in sys.argv
    stale, missing = run(not check)
    print("%d champions %s; %d champions without their own support cards%s" % (
        len(stale), "out of date" if check else "updated", len(missing), (": " + ", ".join(missing)) if missing else ""))
    sys.exit(1 if check and stale else 0)
