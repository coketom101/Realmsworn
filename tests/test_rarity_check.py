"""The Balanced power rarity sheet (tools/rarity_check.py) names only general universal powers, moves each one step
and never moves a legendary."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_rarity_sheet_check():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rarity_check.py"), "--check"],
                       capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr
