"""Day and night: the night foes, their powers and the night effects are built from tools/night_batch1.py."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_night_batch_current():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "night_batch1.py"), "--check"],
                         capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr
