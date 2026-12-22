"""Giant bosses (tools/giants_batch1.py, tools/art/giant_art.py): files match the scripts, every picture is there."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def _giants():
    return json.loads((ROOT / "assets/giants/giants.json").read_text(encoding="utf-8"))["giants"]


def _powers():
    return json.loads((ROOT / "content/base/powers/giants.json").read_text(encoding="utf-8"))["powers"]


def test_giants_up_to_date():
    for script in ("tools/giants_batch1.py", "tools/art/giant_art.py"):
        r = subprocess.run([sys.executable, str(ROOT / script), "--check"], capture_output=True, text=True)
        assert r.returncode == 0, r.stdout + r.stderr


def test_every_giant_and_part_has_a_picture():
    for g in _giants():
        assert (ROOT / "art/giants" / (g["id"] + ".jpg")).exists(), g["id"]
        for part in g["parts"]:
            assert (ROOT / "art/powers" / (part["power"].replace(":", "--") + ".jpg")).exists(), part["power"]
            assert 0.0 < part["spot"][0] < 1.0 and 0.0 < part["spot"][1] <= 0.5, (g["id"], part["id"])


def test_part_powers_are_never_offered():
    """A part's power belongs to its giant: no weight, not universal, and used by exactly one part."""
    used = [part["power"] for g in _giants() for part in g["parts"]]
    assert sorted(used) == sorted(p["id"] for p in _powers())
    for p in _powers():
        assert p["weight"] == 0 and not p.get("universal"), p["id"]


def test_names_are_their_own():
    names = {}
    for f in (ROOT / "content").rglob("*.json"):
        data = json.loads(f.read_text(encoding="utf-8"))
        for kind in ("powers", "cards", "relics", "items", "keywords", "champions"):
            for e in (data.get(kind) or []) if isinstance(data, dict) else []:
                if isinstance(e, dict) and "name" in e:
                    names.setdefault(e["name"].lower(), set()).add(e["id"])
    for p in _powers():
        assert names[p["name"].lower()] == {p["id"]}, p["name"]
    for g in _giants():
        assert g["name"].lower() not in names and g["name"].split(",")[0].lower() not in names, g["name"]
