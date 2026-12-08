"""Roster-wide champion buffs (tools/champion_buffs.py, 2026-12-07) are applied and only ever buff."""
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))


def test_champion_buffs_are_applied():
    r = subprocess.run([sys.executable, "tools/champion_buffs.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_buffs_never_weaken():
    from champion_buffs_list import PATCHES
    for p in PATCHES:
        path, before, after = p[1], p[2], p[3]
        if isinstance(before, (int, float)) and isinstance(after, (int, float)) and not isinstance(before, bool):
            if path in ("level_up.at_least", "level_text", "cost") or path.endswith(".level") or path.endswith(".at_least"):
                assert after <= before, p
            elif path in ("power", "health") or path.endswith(".power") or path.endswith(".health") or path.endswith(".amount"):
                assert after >= before, p
