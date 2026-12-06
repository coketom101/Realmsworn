"""Bonus stars stay as tools/bonus_stars_pass.py designs them (Thomas, 2026-12-06: bonus stars must change how a
champion plays). A batch script that rewrites a constellation file brings the old +Nexus/gold stars back: re-run
`python tools/bonus_stars_pass.py` after it."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_bonus_stars_match_the_design():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "bonus_stars_pass.py"), "--check"],
                         capture_output=True, text=True, cwd=ROOT)
    assert out.returncode == 0, out.stdout + out.stderr


def test_every_bonus_star_item_and_power_has_a_picture():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import bonus_stars_pass as bsp
    missing = [f"{kind}/{id_}" for (kind, id_) in bsp.looks()
               if not os.path.exists(os.path.join(ROOT, "art", kind, id_.replace(":", "--") + ".jpg"))]
    assert not missing, missing
