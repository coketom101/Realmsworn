"""Portents (tools/portents_batch1.py): the files on disk match the script and every one has its picture."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def _portents():
    return json.loads((ROOT / "content/base/powers/portents.json").read_text(encoding="utf-8"))["powers"]


def test_portents_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/portents_batch1.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_portents_are_never_offered():
    rows = _portents()
    assert len(rows) >= 30
    for p in rows:
        assert p["weight"] == 0 and not p.get("universal") and "regions" in p["portent"], p["id"]


def test_every_portent_has_a_picture():
    for p in _portents():
        assert (ROOT / "art/powers" / (p["id"].replace(":", "--") + ".jpg")).exists(), p["id"]


def test_portent_names_are_their_own():
    """A stop effect or card called the same as the battle's Portent would read as the same thing."""
    names = {}
    for f in (ROOT / "content").rglob("*.json"):
        data = json.loads(f.read_text(encoding="utf-8"))
        for kind in ("powers", "cards", "relics", "items", "keywords"):
            for e in (data.get(kind) or []) if isinstance(data, dict) else []:
                if isinstance(e, dict) and "name" in e:
                    names.setdefault(e["name"].lower(), set()).add(e["id"])
    for p in _portents():
        assert names[p["name"].lower()] == {p["id"]}, p["name"]
