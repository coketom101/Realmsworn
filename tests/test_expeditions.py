"""Expeditions: the data file, the keepsake pictures and the words match their scripts."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(script):
    r = subprocess.run([sys.executable, str(ROOT / script), "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_the_data_file_is_what_the_script_writes():
    run("tools/expeditions.py")


def test_every_keepsake_has_its_picture():
    run("tools/art/keepsake_art.py")


def test_every_place_of_the_dark_can_be_visited():
    dark = json.loads((ROOT / "assets/dark/dark.json").read_text(encoding="utf-8"))["places"]
    trips = json.loads((ROOT / "assets/expeditions/expeditions.json").read_text(encoding="utf-8"))["keepsakes"]
    assert set(trips) == set(dark)
    for place, things in trips.items():
        assert len({t["key"] for t in things}) == 3, place
