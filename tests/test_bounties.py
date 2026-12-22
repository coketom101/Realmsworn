"""Monster bounties (tools/bounties_batch1.py, tools/art/bounty_art.py): files match the scripts, every picture is there."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / "assets/bounties/bounties.json").read_text(encoding="utf-8"))


def _content(kind, file):
    return json.loads((ROOT / "content/base" / kind / file).read_text(encoding="utf-8"))[kind]


def test_bounties_up_to_date():
    for script in ("tools/bounties_batch1.py", "tools/art/bounty_art.py"):
        r = subprocess.run([sys.executable, str(ROOT / script), "--check"], capture_output=True, text=True)
        assert r.returncode == 0, r.stdout + r.stderr


def test_every_wrong_tool_can_be_ruled_out():
    """The clues leave exactly one tool: what they rule out adds up to every tool but one."""
    assert sum(DATA["numbers"]["rules_out"]) == len(DATA["tools"]) - 1
    assert len(DATA["numbers"]["rules_out"]) == 4   # one power shown per clue: two powers, the hide and the rage


def test_nothing_of_a_hunt_is_offered_elsewhere():
    for p in _content("powers", "bounties.json"):
        assert p["weight"] == 0 and not p.get("universal"), p["id"]
    for r in _content("relics", "bounty_trophies.json"):
        assert r["trophy"] and r["bounty"] in {m["id"] for m in DATA["monsters"]}, r["id"]
    for c in _content("cards", "bounty_tools.json"):
        assert c["token"], c["id"]


def test_names_are_their_own():
    names = {}
    for f in (ROOT / "content").rglob("*.json"):
        data = json.loads(f.read_text(encoding="utf-8"))
        for kind in ("powers", "cards", "relics", "items", "keywords", "champions"):
            for e in (data.get(kind) or []) if isinstance(data, dict) else []:
                if isinstance(e, dict) and "name" in e:
                    names.setdefault(e["name"].lower(), set()).add(e["id"])
    for m in DATA["monsters"]:
        assert m["name"].lower() not in names, m["name"]
    for kind, file in (("powers", "bounties.json"), ("relics", "bounty_trophies.json")):
        for e in _content(kind, file):
            if "bounty_kit_" not in e["id"]:
                assert names[e["name"].lower()] == {e["id"]}, e["name"]
