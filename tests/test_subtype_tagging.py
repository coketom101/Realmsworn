"""Unit subtypes (tools/subtype_tagging.py): the tagging is applied, every champion has a main subtype, every
subtype a card names exists, and base cards never name a pack's subtype."""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import subtype_tagging as st  # noqa: E402


def test_tagging_is_applied():
    cards, added = st.run(write=False)
    assert added == 0, "run python tools/subtype_tagging.py (a batch script rewrote card files)"


def test_every_champion_has_a_main_subtype():
    missing = sorted(set(st._load_champions()) - set(st.CHAMPION_SUBTYPE))
    assert missing == [], "add new champions to CHAMPION_SUBTYPE in tools/subtype_tagging.py: %s" % missing


def test_subtypes_exist_and_stay_in_their_pack():
    base_ids = {s["id"] for s in json.load(open(os.path.join(ROOT, "content", "base", "subtypes.json")))["subtypes"]}
    pack_ids = {}
    for path in glob.glob(os.path.join(ROOT, "content", "packs", "*", "subtypes.json")):
        pack = os.path.basename(os.path.dirname(path))
        pack_ids[pack] = {s["id"] for s in json.load(open(path))["subtypes"]}
    bad = []
    for path in st._files():
        for c in json.load(open(path))["cards"]:
            pack = c["id"].split(":", 1)[0]
            allowed = base_ids | pack_ids.get(pack, set())
            for s in c.get("subtypes", []):
                if s not in allowed:
                    bad.append("%s: %s" % (c["id"], s))
    assert bad == []


def test_most_units_have_a_subtype():
    cards, _ = st.run(write=False)
    units = [c for c in cards.values() if c["type"] == "unit" and not c.get("champion") and not c.get("token")]
    tagged = [c for c in units if c.get("subtypes")]
    assert len(tagged) >= 0.7 * len(units)
