"""The Encroaching Dark's content comes from tools/encroaching_dark.py and its pictures from tools/art/dark_art.py."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_content_is_up_to_date():
    r = subprocess.run([sys.executable, "tools/encroaching_dark.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_place_has_its_dark_painting():
    r = subprocess.run([sys.executable, "tools/art/dark_art.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr
