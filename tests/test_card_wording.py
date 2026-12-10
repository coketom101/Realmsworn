"""Card wording rules (Thomas, 2026-12-06: card wording as simple as possible). See tools/card_wording.py."""
import json
import os
import re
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
    limits = {e["id"]: cw.limit_of(e, k) for f, k, e in cw.entries()}
    texts = {e["id"]: e["text"] for f, k, e in cw.entries()}
    for i, r in rw.items():
        assert i in limits, "rewrite for an unknown id " + i
        if texts[i] != r["new"]:
            continue   # the card was redesigned since: the rewrite waits, harmless (--fix only uses it on its old text)
        olds = cw._olds(r)
        if not r.get("why"):   # "why": a rewrite for another reason (a look-alike in tools/uniqueness_check.py)
            assert all(len(r["new"]) < len(o) for o in olds), i
        assert len(r["new"]) <= limits[i] or r.get("long") or i in cw.LONG_OK, "%s is over its limit: shorten it or give a \"long\" reason" % i
        assert len(r["new"]) <= cw.LONG_CAP, i


def test_long_texts_are_still_long():
    # an allowance that is no longer needed goes, so the list only names texts that really are long
    rw = cw._rewrites()
    texts = {e["id"]: (len(e["text"]), cw.limit_of(e, k)) for f, k, e in cw.entries()}
    stale = [i for i in cw.LONG_OK if i not in texts or texts[i][0] <= texts[i][1]]
    stale += [i for i, r in rw.items() if r.get("long") and len(r["new"]) <= texts.get(i, (0, 0))[1]]
    assert stale == [], "drop these from LONG_OK or their \"long\" reason: %s" % stale


def test_rewrites_keep_the_level_up():
    # a shorter champion text still says what levels it up, with the same number
    for i, r in cw._rewrites().items():
        o = cw._olds(r)[-1]   # the newest text it replaces (older ones may predate a buff)
        if "Level up:" not in o:
            continue
        assert "Level up:" in r["new"], i
        num = lambda t: (re.search(r"Level up:[^.]*?(\d+)", t) or [None, None])[1]
        assert num(o) == num(r["new"]), i
        assert not re.search(r"Level up: \d+\+?\.", r["new"]), "%s: a bare number does not say what to count" % i


def test_action_keywords_keep_their_sentence():
    # Unweave on Cyrene's spell is what the spell does: the pass must not drop it as a keyword repeat (2026-12-10)
    names = cw.keyword_names()
    spell = {"id": "t:unweave", "type": "spell", "text": "Unweave. Draw 1.", "keywords": ["expansion1:unweave"],
             "effects": [{"op": "unweave"}, {"op": "draw", "amount": 1}]}
    assert cw.fixed_text(spell, names, "cards") == "Unweave. Draw 1."
    texts = {e["id"]: e["text"] for f, k, e in cw.entries()}
    assert texts["expansion1:unweave_spell"].startswith("Unweave.")
    assert texts["expansion1:autumn_harvest"].startswith("Ripen.")


def test_short_forms():
    names = cw.keyword_names()
    card = {"id": "t:c", "type": "unit", "cost": 2, "text": "When I attack: Grant me +1|+0 for each ally. Create a Spark in hand."}
    assert cw.fixed_text(card, names, "cards") == "Attack: I get +1|+0 per ally. Create a Spark."
    # a card's place in hand is not "in hand" to cut
    card = {"id": "t:d", "type": "unit", "cost": 2, "text": "When summoned: The costliest card in your hand costs 1 less."}
    assert cw.fixed_text(card, names, "cards") == card["text"]


def test_tools_write_the_short_words():
    # tools that write entries themselves put the --fix words in (else their --check and this pass would fight)
    item = {"id": "t:i", "text": "When I block: Grant me +1|+1 this round."}
    assert cw.reword(dict(item), "items")["text"] == "Block: I get +1|+1 this round."
    star = {"id": "t:s", "kind": "star_power", "text": "When I block: Grant me +1|+1."}
    assert cw.reword(dict(star), "powers")["text"] == star["text"]
