"""Wild monsters (tools/monsters_batch1.py): files match the script, every picture and card is there."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MOVES = {"maul", "sweep", "slam", "chill", "daze", "gulp"}


def _monsters():
    return json.loads((ROOT / "assets/monsters/monsters.json").read_text(encoding="utf-8"))["monsters"]


def _powers():
    return json.loads((ROOT / "content/base/powers/monsters.json").read_text(encoding="utf-8"))["powers"]


def _names_and_cards():
    names, cards = {}, set()
    for f in (ROOT / "content").rglob("*.json"):
        data = json.loads(f.read_text(encoding="utf-8"))
        for kind in ("powers", "cards", "relics", "items", "keywords", "champions"):
            for e in (data.get(kind) or []) if isinstance(data, dict) else []:
                if isinstance(e, dict) and "name" in e:
                    names.setdefault(e["name"].lower(), set()).add(e["id"])
                    if kind == "cards":
                        cards.add(e["id"])
    return names, cards


def test_monsters_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/monsters_batch1.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_monster_has_a_card_and_pictures():
    _, cards = _names_and_cards()
    for m in _monsters():
        assert m["card"] in cards, m["id"]
        assert (ROOT / "art/cards" / (m["card"].replace(":", "--") + ".jpg")).exists(), m["card"]
        assert (ROOT / "art/powers" / (m["power"].replace(":", "--") + ".jpg")).exists(), m["power"]
        assert all(0.0 < x < 1.0 for x in m["face"]), m["id"]
        assert m["moves"] and set(m["moves"]) <= MOVES, m["id"]


def test_monster_powers_are_never_offered():
    """A monster's power goes to whoever slays it: no weight, not universal, and one monster each."""
    assert sorted(m["power"] for m in _monsters()) == sorted(p["id"] for p in _powers())
    for p in _powers():
        assert p["weight"] == 0 and not p.get("universal"), p["id"]


def test_names_are_their_own():
    names, _ = _names_and_cards()
    for p in _powers():
        assert names[p["name"].lower()] == {p["id"]}, p["name"]
    for m in _monsters():
        assert m["name"].lower() not in names, m["name"]
