"""Story events batch 2 (tools/events_batch2.py): the files on disk match the script."""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def test_events_batch2_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/events_batch2.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr
