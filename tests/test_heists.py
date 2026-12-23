"""Heist runs (assets/heists/heists.json, tools/art/heist_art.py): the pictures are there and the numbers make sense."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / "assets/heists/heists.json").read_text(encoding="utf-8"))
MODES = json.loads((ROOT / "content/base/modes/heists.json").read_text(encoding="utf-8"))["modes"]


def test_pictures_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/art/heist_art.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_louder_loot_and_later_stages_go_up():
    stages = [s["from"] for s in DATA["stages"]]
    assert stages[0] == 0 and stages == sorted(set(stages)) and stages[-1] < DATA["alarm"]["max"]
    assert {p["noise"] for p in DATA["loot"]} == {0, 1, 2}
    assert len({p["name"] for p in DATA["loot"] + DATA["vault"]}) == len(DATA["loot"] + DATA["vault"])


def test_modes():
    assert [m["kind"] for m in MODES] == ["heist", "heist"]
    assert MODES[0]["difficulty"] < MODES[1]["difficulty"]
