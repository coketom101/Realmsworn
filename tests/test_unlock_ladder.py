"""Every bundled pack champion that unlocks by wins belongs to a step of the unlock ladder (engagement round 12)."""
import glob
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _ladder():
    with open(os.path.join(ROOT, "assets", "unlocks", "unlock_ladder.json")) as f:
        return json.load(f)["ladder"]


def _champions():
    for path in glob.glob(os.path.join(ROOT, "content", "packs", "*", "champions*.json")) + glob.glob(
            os.path.join(ROOT, "content", "packs", "*", "champions", "*.json")):
        with open(path) as f:
            for c in json.load(f).get("champions", []):
                yield c


def test_every_pack_champion_has_a_ladder_step():
    ladder = _ladder()
    missing = set()
    for c in _champions():
        if list(c.get("unlock", {}).keys()) != ["adventures_won"]:
            continue
        pack = c["id"].split(":")[0]
        if "%s|%s" % (pack, c.get("region", "")) not in ladder and pack + "|*" not in ladder:
            missing.add((pack, c.get("region", "")))
    assert not missing, "add these to assets/unlocks/unlock_ladder.json: %s" % sorted(missing)


def test_ladder_steps_are_one_group_a_win():
    steps = sorted(set(_ladder().values()))
    assert steps[0] >= 3 and steps[-1] <= 16
    assert steps == list(range(steps[0], steps[-1] + 1)), "no gaps: every win opens something"
