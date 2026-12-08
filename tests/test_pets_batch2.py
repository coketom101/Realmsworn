"""The 100 pets (tools/pets_batch2.py): the written files match the table, tiers hold 38/30/20/12 (Pebble and Harry moved up to Legendary), every look word
is one src/ui/pet_maker.gd draws, every pet has a call and a perk icon."""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
WORDS = ("plan", "ears", "face", "mouth", "tail", "wings", "horn", "hat", "collar", "eye", "head", "body", "flair", "trick")


def _pets():
    with open(os.path.join(ROOT, "assets", "pets", "pets.json"), encoding="utf-8") as f:
        return json.load(f)["pets"]


def test_pets_batch2_is_applied():
    r = subprocess.run([sys.executable, "tools/pets_batch2.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_hundred_pets_in_four_tiers():
    pets = _pets()
    assert len(pets) == 100
    tiers = {}
    for p in pets:
        tiers[p["tier"]] = tiers.get(p["tier"], 0) + 1
    assert tiers == {"common": 38, "rare": 30, "epic": 20, "legendary": 12}
    assert {"pebble", "ripple", "harry"} <= {p["kind"] for p in pets}


def test_every_look_word_is_drawn():
    with open(os.path.join(ROOT, "src", "ui", "pet_maker.gd"), encoding="utf-8") as f:
        src = f.read()
    known = set(re.findall(r'"([a-z_0-9]+)"', src))
    bad = []
    for p in _pets():
        look = p["look"]
        for key in WORDS:
            v = look.get(key)
            if isinstance(v, str) and not v.startswith("#") and v not in ("", "none") and v not in known:
                bad.append("%s: %s %s" % (p["kind"], key, v))
        for key in ("extras", "marks"):
            for v in look.get(key, []):
                if v not in known:
                    bad.append("%s: %s %s" % (p["kind"], key, v))
    assert not bad, bad


def test_every_pet_has_a_call_and_an_icon():
    with open(os.path.join(ROOT, "src", "ui", "sound_synth.gd"), encoding="utf-8") as f:
        synth = f.read()
    voices = set(re.findall(r'"([a-z]+)"', synth[synth.index("const VOICES"):synth.index("]", synth.index("const VOICES"))]))
    for p in _pets():
        assert p["call"].get("v") in voices, p["kind"]
        assert os.path.exists(os.path.join(ROOT, "art", "powers", "base--pet_%s.jpg" % p["kind"])), p["kind"]
