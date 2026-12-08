"""Bosses that talk: assets/dialogue/boss_lines.json is built from tools/boss_lines_data.py and stays current."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_boss_lines_current():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "boss_lines.py"), "--check"],
                         capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr
