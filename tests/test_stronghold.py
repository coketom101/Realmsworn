"""The stronghold: the data file and the paintings match their scripts."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(script):
    r = subprocess.run([sys.executable, str(ROOT / script), "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_the_data_file_is_what_the_script_writes():
    run("tools/stronghold.py")


def test_every_painting_is_there():
    run("tools/art/stronghold_art.py")
