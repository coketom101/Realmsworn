"""Every champion strengthens allies with an effect of its own (Thomas, 2026-12-22): assets/champion_fx.json.
A new champion: paint its emblem (tools/art/vfx_art.py), then run python tools/champion_fx.py."""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = json.loads((ROOT / "assets/champion_fx.json").read_text(encoding="utf-8"))


def test_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/champion_fx.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_no_two_alike():
    seen = {}
    for card, look in DATA.items():
        key = (look["motion"], look["aura"], look["bit"])
        assert key not in seen, "%s moves like %s" % (card, seen.get(key))
        seen[key] = card


def test_every_look_is_drawable():
    drawn = (ROOT / "src/ui/champion_mark.gd").read_text(encoding="utf-8")
    motions = set(re.findall(r'"(\w+)"', re.search(r"const MOTIONS = \[(.*?)\]", drawn).group(1)))
    listed = json.loads((ROOT / "assets/vfx/vfx.json").read_text(encoding="utf-8"))["elements"]
    simple = re.search(r"const BUILTINS = \[(.*?)\]", (ROOT / "src/ui/vfx/painted_fx.gd").read_text(encoding="utf-8")).group(1)
    for card, look in DATA.items():
        assert look["motion"] in motions, card
        for el in [look["aura"], look["bit"]]:
            assert el in listed or '"%s"' % el in simple or (ROOT / "assets/vfx/elements" / (el + ".webp")).exists(), "%s: no painting %s" % (card, el)
        assert (ROOT / "assets/vfx/elements" / ("lvl_%s.webp" % card.replace(":", "--"))).exists(), card + " has no emblem"
        assert max(look["col"]) <= 1.0 and max(look["col"]) > 0.6, card + ": its colour is too dark to see"
