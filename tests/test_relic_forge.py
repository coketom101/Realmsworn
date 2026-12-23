"""The Relic Forge's painted pieces (tools/art/forge_art.py): every part has its picture and every vessel a socket."""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def test_every_piece_is_there():
    done = subprocess.run([sys.executable, "tools/art/forge_art.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert done.returncode == 0, done.stdout + done.stderr
