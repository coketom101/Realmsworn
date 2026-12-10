"""Smaller starting decks (gameplay overhaul Phase 2, Thomas 2026-12-06: "smaller starting decks + more general
reward cards"): every champion's starter deck is cut to TARGET cards, and the cards it lost come back as that
champion's rewards (champion field "reward_cards": they join the card pool of its runs, AdventureRun._pool).

    python tools/smaller_decks.py           edit the deck and champion files in place (each file keeps its layout)
    python tools/smaller_decks.py --check   list decks that can still be cut, exit 1 if any (a deck whose kept
                                            cards alone pass TARGET stays over it)

What stays: every champion card copy and every champion spell copy, and any card the champion's own cards or
entry name (level-up and ability references), and one big unit (cost 6-8, tools/starter_big_units.py). What goes first: copies of the cards with the most copies; among
those, cards many starting decks share (generic cards) before the champion's own, then the weaker card (card
curve ratio). Every card keeps one copy while that is enough; only then are whole cards cut, generic first.
Re-run it after anything that rewrites starting decks (roster/expansion/beyond batches, tools/import_astralab.gd,
tools/balance_astralab.py, tools/astralab_court.py, tools/champion_spells_batch2.py).
"""
import collections
import glob
import json
import os
import re
import sys

import card_curve

TARGET = 20
BIG = (6, 8)   # one unit of this cost stays in every deck (tools/starter_big_units.py)
HERE = os.path.dirname(os.path.abspath(__file__))
CONTENT = os.path.join(os.path.dirname(HERE), "content")


def roots():
    return [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*")))


def kind_files(kind):
    out = []
    for r in roots():
        out += glob.glob(os.path.join(r, kind + ".json")) + sorted(glob.glob(os.path.join(r, kind, "*.json")))
    return out


def load(path):
    raw = open(path, encoding="utf-8").read()
    return raw, json.loads(raw)


def dump(path, raw, doc):
    m = re.search(r"\n( +)\"", raw)
    indent = len(m.group(1)) if m else None
    sort = raw.rstrip("\n") == json.dumps(json.loads(raw), indent=indent, ensure_ascii=False, sort_keys=True)
    ascii_only = raw.isascii() and "\\u" in raw
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(json.dumps(doc, indent=indent, ensure_ascii=ascii_only, sort_keys=sort) + ("\n" if raw.endswith("\n") else ""))


def ids_in(x, out):
    if isinstance(x, str):
        if ":" in x:
            out.add(x)
    elif isinstance(x, dict):
        for v in x.values():
            ids_in(v, out)
    elif isinstance(x, list):
        for v in x:
            ids_in(v, out)
    return out


def plan():
    """{champion id: (deck id, new card counts, cut ids)} for every champion whose deck is over TARGET."""
    db = card_curve.Db()
    sc = card_curve.Scorer(db)
    decks = {}
    for f in kind_files("decks"):
        for d in json.load(open(f, encoding="utf-8")).get("decks", []):
            decks[d["id"]] = d
    champs = []
    for f in kind_files("champions"):
        champs += json.load(open(f, encoding="utf-8")).get("champions", [])
    shared = collections.Counter()
    for ch in champs:
        for cid in decks[ch["starter_deck"]]["cards"]:
            shared[cid] += 1
    out = {}
    for ch in champs:
        deck = dict(decks[ch["starter_deck"]]["cards"])
        if sum(deck.values()) <= TARGET:
            continue
        keep = set()
        forms = [ch["card"]] + [cid for cid, c in db.cards.items() if cid.startswith(ch["card"] + "_")
                                and (c.get("champion") or c.get("type") == "unit")]
        for form in forms:
            ids_in(db.cards.get(form, {}), keep)
        ids_in({k: v for k, v in ch.items() if k not in ("starter_deck", "support_cards", "reward_cards")}, keep)
        fixed = {cid for cid in deck if db.cards.get(cid, {}).get("champion") or db.cards.get(cid, {}).get("champion_spell_of")
                 or cid in keep}
        # the deck's big unit stays too (tools/starter_big_units.py, 2026-12-10, Thomas: one big unit per deck)
        big = [cid for cid in deck if db.cards.get(cid, {}).get("type") == "unit" and not db.cards[cid].get("champion")
               and BIG[0] <= db.cards[cid].get("cost", 0) <= BIG[1]]
        if big:
            fixed.add(max(big, key=lambda cid: (db.cards[cid].get("cost", 0), cid)))

        def weight(cid):
            # higher = cut first: generic (shared by many decks) before own, weaker before stronger
            ratio = card_curve.card_ratio(db, sc, cid) if cid in db.cards else 1.0
            return (shared[cid] > 1, -ratio, cid)

        cut = collections.Counter()
        while sum(deck.values()) > TARGET:
            many = [cid for cid in deck if cid not in fixed and deck[cid] > 1]
            if many:
                top = max(deck[c] for c in many)
                cid = max([c for c in many if deck[c] == top], key=weight)
            else:
                single = [cid for cid in deck if cid not in fixed]
                if not single:
                    break
                cid = max(single, key=weight)
            deck[cid] -= 1
            cut[cid] += 1
            if deck[cid] == 0:
                del deck[cid]
        if cut:   # a deck whose kept cards alone pass TARGET stays as it is
            out[ch["id"]] = (ch["starter_deck"], deck, sorted(cut))
    return out


def run(write):
    p = plan()
    by_deck = {deck: (cid, cards) for cid, (deck, cards, _) in p.items()}
    if write:
        for f in kind_files("decks"):
            raw, doc = load(f)
            dirty = False
            for d in doc.get("decks", []):
                if d["id"] in by_deck:
                    old = d["cards"]
                    new = by_deck[d["id"]][1]
                    d["cards"] = {k: new[k] for k in old if k in new}   # keep the file's card order
                    dirty = True
            if dirty:
                dump(f, raw, doc)
        for f in kind_files("champions"):
            raw, doc = load(f)
            dirty = False
            for ch in doc.get("champions", []):
                if ch["id"] in p:
                    cut = p[ch["id"]][2]
                    merged = list(ch.get("reward_cards", [])) + [c for c in cut if c not in ch.get("reward_cards", [])]
                    ch["reward_cards"] = merged
                    dirty = True
            if dirty:
                dump(f, raw, doc)
    return p


if __name__ == "__main__":
    check = "--check" in sys.argv
    p = run(not check)
    if check:
        for cid, (deck, cards, cut) in sorted(p.items()):
            print("%s: %s over %d" % (cid, deck, TARGET))
        print("%d decks over %d cards" % (len(p), TARGET))
        sys.exit(1 if p else 0)
    print("%d starting decks cut to %d cards; %d cards moved to champion rewards" % (
        len(p), TARGET, sum(len(c) for _, _, c in p.values())))
