"""Big units made champion-specific (tools/big_units_signature.py, 2026-12-11, Thomas)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import big_units_signature  # noqa: E402
import kit_audit  # noqa: E402
import starter_big_units  # noqa: E402


def test_every_design_is_applied():
    todo, missing = big_units_signature.run(write=False)
    assert not missing, "designs for unknown cards: %s" % missing
    assert not todo, "not applied (run python tools/big_units_signature.py): %s" % todo


def test_own_big_units_fit_their_champion():
    db = kit_audit.Db()
    bad = []
    for d in big_units_signature.designs():
        if not d.champ:
            continue
        ch = db.champions.get(d.champ)
        assert ch, "%s: unknown champion %s" % (d.card, d.champ)
        assert d.card.split(":")[0] == d.champ.split(":")[0], "%s names another pack's champion" % d.card
        verdict, why = kit_audit.Plan(db, ch).fit(kit_audit.hooks_of(db, db.cards[d.card]))
        if verdict != "tied":
            bad.append("%s -> %s: %s %s" % (d.card, d.champ, verdict, why))
    assert not bad, "a champion's own big unit must name its plan:\n" + "\n".join(bad)


def test_no_deck_holds_another_champions_big_unit():
    db = kit_audit.Db()
    bad = []
    for ch in db.champions.values():
        mine = {ch["id"], ch["card"]} | set(kit_audit.forms(db, ch["card"]))
        for cid in kit_audit.deck_cards(db, ch):
            c = db.cards.get(cid, {})
            if starter_big_units.is_big(c) and c.get("support_of") and c["support_of"] not in mine:
                bad.append("%s holds %s (belongs to %s)" % (ch["id"], cid, c["support_of"]))
    assert not bad, "\n".join(bad)
