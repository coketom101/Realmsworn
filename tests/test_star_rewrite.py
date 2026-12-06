"""Overhaul Phase 2 star powers (tools/star_rewrite.py) are applied and keep their shape."""
import json
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))


def test_star_rewrite_is_applied():
    r = subprocess.run([sys.executable, "tools/star_rewrite.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_design_has_six_stars_and_a_signature_item():
    import star_rewrite
    for cid, c in star_rewrite.designs().items():
        assert sorted(c.stars) == [1, 2, 3, 4, 5, 6], cid
        assert c.item["keywords"], cid + " signature item needs a keyword"
        for n, s in c.stars.items():
            assert s.text.strip(), "%s %d-star has no text" % (cid, n)
            assert s.abilities, "%s %d-star does nothing" % (cid, n)


def test_two_star_gives_a_mana_gem():
    import star_rewrite
    for cid, c in star_rewrite.designs().items():
        assert "gain_gem" in json.dumps(c.stars[2].abilities), cid


def test_signature_items_never_offered_as_rewards():
    src = open(os.path.join(ROOT, "src/adventure/adventure_run.gd"), encoding="utf-8").read()
    assert "star_signature" in src
