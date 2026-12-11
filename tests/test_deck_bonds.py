"""Deck Bonds (tools/deck_bonds.py -> content/base/deck_bonds.json, src/content/deck_bonds.gd)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import validate_content as V  # noqa: E402


def test_file_matches_the_script():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "deck_bonds.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_bonds_validate_and_bad_ones_are_refused():
    base = V.ROOT / "content/base"
    bonds = V.load(base, "deck_bonds")["deck_bonds"]
    assert V.validate_deck_bonds(bonds, base) == []
    bad = [{"id": "base:bond_x", "keyword": "no_such_keyword", "tiers": [{"count": 3, "text": "t", "abilities": [{"trigger": "round_start", "effects": []}]},
                                                                      {"count": 2, "text": "", "abilities": []}]}]
    errs = V.validate_deck_bonds(bad, base)
    assert any("unknown keyword" in e for e in errs)
    assert any("count must be" in e for e in errs)
    assert any("needs a text" in e for e in errs)
    assert any("needs abilities" in e for e in errs)
