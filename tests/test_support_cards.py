"""Champion support cards (tools/support_cards_*.py, tools/support_cards_pick.py): every bundled champion has four
cards of its own (support_of) and its support_cards are the two the pick tool chooses."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import support_cards_pick as sp  # noqa: E402
import card_curve  # noqa: E402


def test_every_champion_has_four_support_cards():
    """The 145 champions of the overhaul have four each; the new champions (tools/champions63, Thomas 2026-12-07)
    have eight."""
    import champions63
    new = {c.cid for c in champions63.champions()}
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
    from worlds2 import build as worlds2
    new |= {c["cid"] for c in worlds2.all_champs()}
    db = card_curve.Db()
    count = {}
    big = sp.big_units()
    for c in db.cards.values():
        if c.get("support_of") and c["id"] not in big:
            count[c["support_of"]] = count.get(c["support_of"], 0) + 1
    wrong = {cid: count.get(cid, 0) for cid in sp.all_champions()
             if count.get(cid, 0) != (8 if cid in new else 4)}
    assert not wrong, "champions with the wrong number of support cards (4, or 8 for new champions): %s" % wrong


def test_support_card_picks_are_current():
    stale, missing = sp.run(write=False)
    assert not stale, "run python tools/support_cards_pick.py: %s" % stale[:10]
    assert not missing, missing
