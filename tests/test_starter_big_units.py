"""A big unit in every starting deck (tools/starter_big_units.py, 2026-12-10, Thomas)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import kit_audit  # noqa: E402
import starter_big_units  # noqa: E402


def test_every_deck_holds_a_fitting_big_unit():
    plan, _ = starter_big_units.plan()
    assert not plan, "decks without a fitting big unit (run python tools/starter_big_units.py):\n" + "\n".join(
        "%s + %s" % (ch, p["add"]) for ch, p in sorted(plan.items()))


def test_big_units_fit_their_champion():
    db = kit_audit.Db()
    missing = []
    for ch in db.champions.values():
        deck = kit_audit.deck_cards(db, ch)
        if not deck:
            continue
        p = kit_audit.Plan(db, ch)
        if not any(cid in db.cards and starter_big_units.is_big(db.cards[cid])
                   and p.fit(kit_audit.hooks_of(db, db.cards[cid]))[0] != "MISFIT" for cid in deck):
            missing.append(ch["id"])
    assert not missing, missing
