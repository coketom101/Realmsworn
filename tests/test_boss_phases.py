"""Boss phases (tools/boss_phases.py): the phase powers in content match the script, and every final boss of every
bundled adventure has a second phase of its own (secret bosses take one from the shared pool)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_boss_phases_are_up_to_date():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "boss_phases.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr
