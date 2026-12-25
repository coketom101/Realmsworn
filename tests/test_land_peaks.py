import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_every_region_accent_has_its_loudest_moment():
    run = subprocess.run([sys.executable, str(ROOT / "tools/sfx/land_peaks.py"), "--check"], capture_output=True, text=True)
    assert run.returncode == 0, run.stdout + run.stderr
