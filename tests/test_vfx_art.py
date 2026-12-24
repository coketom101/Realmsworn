"""Painted battle effects: every painted element in assets/vfx/vfx.json has a prompt in tools/art/vfx_art.py,
and the painted pictures stay small (they ship in the phone APK)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_every_element_has_a_prompt():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "art", "vfx_art.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_prompts_name_no_other_work():
    sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
    import vfx_art
    banned = ["runeterra", "riot", "league of legends", "diablo", "devil may cry", "warcraft", "final fantasy", "pokemon"]
    for el, (size, text) in vfx_art.all_prompts().items():
        low = text.lower()
        assert not any(b in low for b in banned), el
        assert size in ("1024x1024", "1536x1024", "1024x1536"), el


def test_painted_pictures_stay_small():
    d = os.path.join(ROOT, "assets", "vfx", "elements")
    files = [f for f in os.listdir(d) if f.endswith(".webp")]
    sets = [f for f in files if f.startswith("set_")]   # one per spare star set (tools/art/star_set_art.py), 594
    size = lambda names: sum(os.path.getsize(os.path.join(d, f)) for f in names)
    assert size(f for f in files if f not in set(sets)) < 16 * 1024 * 1024
    assert size(sets) < 8 * 1024 * 1024, size(sets)


def test_every_champion_keyword_and_effect_has_its_painting():
    """Batch 3 (2026-12-08): every bundled champion (lvl_), keyword (kwp_) and card-effect kind (fxp_) has its own
    painting; a new champion or keyword needs one (vfx_art.py --csv, openai_batch.py, vfx_art.py --shrink)."""
    sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
    import vfx_art
    d = os.path.join(ROOT, "assets", "vfx", "elements")
    missing = [el for el in vfx_art.generated() if not os.path.exists(os.path.join(d, el + ".webp"))]
    assert not missing, missing[:20]
    assert len([el for el in vfx_art.generated() if el.startswith("lvl_")]) >= 240


def test_elements_import_lossy():
    d = os.path.join(ROOT, "assets", "vfx", "elements")
    for f in os.listdir(d):
        if f.endswith(".webp"):
            with open(os.path.join(d, f + ".import"), encoding="utf-8") as fh:
                assert "compress/mode=1" in fh.read(), f


def test_battle_drama_pictures():
    """The marks a fight leaves on the table and the treasure chest (tools/art/drama_art.py, 2026-12-22)."""
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "art", "drama_art.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr
    d = os.path.join(ROOT, "assets", "vfx", "drama")
    for f in os.listdir(d):
        if f.endswith(".webp"):
            assert os.path.getsize(os.path.join(d, f)) < 200 * 1024, f
            with open(os.path.join(d, f + ".import"), encoding="utf-8") as fh:
                assert "compress/mode=1" in fh.read(), f
