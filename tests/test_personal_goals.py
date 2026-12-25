"""Personal goals (tools/personal_goals.py): every champion's two goals, their numbers and the gift."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOALS = json.loads((ROOT / "assets/personal_goals/goals.json").read_text(encoding="utf-8"))["champions"]


def test_files_are_up_to_date_and_every_champion_has_a_line():
    r = subprocess.run([sys.executable, "tools/personal_goals.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_champion_has_numbers():
    for champ, e in GOALS.items():
        assert e.get("n"), f"{champ} has no numbers: play its runs (tools/personal_goals.py header)"
        steady = 0
        for row in e["n"].values():
            assert len(row["lo"]) == len(row["hi"]) == 6, champ
            both = [lo > 0 and hi > 0 for lo, hi in zip(row["lo"], row["hi"])]
            steady += any(both[:2])
            assert any(both[2:]), f"{champ} has no feat"
        # A spare star set may win before its count adds up (then only the feat is offered), never the champion's own.
        assert steady >= min(2, len(e["n"])), f"{champ} has no steady goal"
