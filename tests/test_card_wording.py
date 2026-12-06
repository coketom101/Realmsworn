"""Card wording rules (Thomas, 2026-12-06: card wording as simple as possible). See tools/card_wording.py."""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import card_wording as cw  # noqa: E402


def test_no_rule_broken():
    p = cw.problems()
    assert p["R1"] == [], "sentences that only repeat the card's keywords: %s (run tools/card_wording.py --fix)" % p["R1"][:10]
    assert p["R2"] == [], "trigger wordings: %s (run tools/card_wording.py --fix)" % p["R2"][:10]
    assert p["R4"] == [], "plain words: %s (run tools/card_wording.py --fix)" % p["R4"][:10]
    assert p["R3"] == [], "too long, shorten by hand (tools/card_wording_rewrites.json) or add to LONG_OK: %s" % [x[1] for x in p["R3"][:10]]


def test_fix_changes_nothing_more():
    names = cw.keyword_names()
    rewrites = cw._rewrites()
    left = [e["id"] for f, k, e in cw.entries() if cw.fixed_text(e, names, k, rewrites) != e["text"]]
    assert left == [], "tools/card_wording.py --fix would still change: %s" % left[:10]


def test_star_powers_are_left_to_the_overhaul():
    # the gameplay overhaul rewrites star powers; the pass must not touch them
    ids = {e["id"] for f, k, e in cw.entries()}
    stars = {e["id"] for f, k, e in cw.entries(star=True)}
    assert stars and not (ids & stars)


def test_relics_keep_the_keywords_they_give():
    names = cw.keyword_names()
    relic = {"id": "t:relic", "text": "Tough.", "keywords": ["tough"]}
    assert cw.fixed_text(relic, names, "relics") == "Tough."
    card = {"id": "t:card", "text": "Tough. When summoned, draw 1.", "keywords": ["tough"]}
    assert cw.fixed_text(card, names, "cards") == "When summoned: Draw 1."


def test_rewrites_are_short_and_match_ids():
    rw = json.load(open(cw.REWRITES, encoding="utf-8"))
    limits = {e["id"]: cw.limit_of(e) for f, k, e in cw.entries()}
    for i, r in rw.items():
        assert i in limits, "rewrite for an unknown id " + i
        assert len(r["new"]) < len(r["old"]), i
        assert len(r["new"]) <= limits[i] or i in cw.LONG_OK, i
