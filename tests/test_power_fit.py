"""assets/power_fit.json (champion plan powers for the first power offer slot) must match the content."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_power_fit_is_up_to_date():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "power_fit.py"), "--check"],
                       capture_output=True, text=True, cwd=ROOT)
    assert r.returncode == 0, r.stdout + r.stderr
