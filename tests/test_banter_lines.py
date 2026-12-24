"""Champions who talk to each other: assets/dialogue/banter.json is built from tools/banter_lines_data.py and
tools/banter_bonds_data.py, covers every bundled champion and stays current."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_banter_lines_current():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "banter_lines.py"), "--check"],
                         capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr
