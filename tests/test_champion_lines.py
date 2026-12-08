"""Champions that talk: assets/dialogue/champion_lines.json is built from tools/champion_lines_data.py, covers every
bundled champion and stays current."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_champion_lines_current():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "champion_lines.py"), "--check"],
                         capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr
