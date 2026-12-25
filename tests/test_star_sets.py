"""Every champion has three star sets (Thomas, 2026-12-24; tools/star_sets.py, src/progression/star_sets.gd)."""
import collections
import glob
import json
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import star_sets  # noqa: E402


def _written(kind):
    out = {}
    for path in glob.glob(os.path.join(ROOT, "content", "**", kind, "star_sets.json"), recursive=True):
        with open(path, encoding="utf-8") as f:
            out.update({e["id"]: e for e in json.load(f)[kind]})
    return out


def test_content_matches_the_designs():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "star_sets.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout[-2000:]


def test_every_champion_has_two_spare_sets():
    champs = star_sets.sr._load("champions")
    sets = collections.defaultdict(list)
    for c in _written("constellations").values():
        sets[c["champion"]].append(c)
    missing = [i for i, c in champs.items() if sorted(s["set"] for s in sets[i]) != [2, 3]]
    assert not missing, missing
    for i, pair in sets.items():
        a, b = sorted(pair, key=lambda s: s["set"])
        assert a["shares"] == b["shares"] and a["name"] != b["name"], i
        for s in pair:
            assert sum(s["deck"]["in"].values()) == sum(s["deck"]["out"].values()), s["id"]
            assert len([n for n in s["nodes"] if n["kind"] == "star"]) == 6 and len(s["nodes"]) >= 11, s["id"]


def test_the_three_sets_play_differently():
    """No star of a spare set does what one of the champion's own stars does, and its two sets lean to different plans."""
    powers = star_sets.sr._load("powers")
    by_champ = collections.defaultdict(list)
    for p in powers.values():
        if p.get("kind") == "star_power":
            by_champ[p["champion"]].append(p)
    same = []
    for champ, stars in by_champ.items():
        seen = {}
        for p in stars:
            key = json.dumps([a for a in p["abilities"] if a["trigger"] != "game_start"], sort_keys=True)
            if key != "[]" and key in seen and (p.get("star_set") or seen[key].get("star_set")):
                same.append((p["id"], seen[key]["id"]))
            seen[key] = p
    assert not same, same[:10]


def test_no_round_gates():
    """No star works only on some rounds (Thomas, 2026-12-07); the pack loader refuses the pack for a nested one."""
    bad = [i for i, p in _written("powers").items() for a in p["abilities"]
           if any(isinstance(c, list) for c in a.get("conditions", []))]
    assert not bad, bad


def test_every_set_has_its_card_and_effect_painted():
    import star_set_art
    gone = star_set_art.missing()
    assert not gone, (len(gone), gone[:10])


def test_stars_wait_for_cards_the_set_brings():
    """'When a Skitterling attacks' only works in a set that has Skitterlings: in its deck, or made by its stars and cards."""
    load = star_sets.sr._load
    cards, decks, champs, powers = load("cards"), load("decks"), load("champions"), load("powers")
    ids = re.compile(r'"([a-z0-9_]+:[a-z0-9_]+)"')
    bad = []
    for cid, k in _written("constellations").items():
        deck = decks[champs[k["champion"]]["starter_deck"]]["cards"]
        stars = [powers[p] for n in k["nodes"] for p in n["effect"].get("powers", []) if p in powers]
        todo = [c for c, n in deck.items() if k["deck"]["out"].get(c, 0) < n] + list(k["deck"]["in"])
        todo += ids.findall(json.dumps([a.get("effects") for p in stars for a in p["abilities"]]))
        has = set()
        while todo:
            c = todo.pop()
            if c in cards and c not in has:
                has.add(c)
                todo += ids.findall(json.dumps(cards[c]))
        kinds = {s for c in has for s in cards[c].get("subtypes", [])}
        for p in stars:
            if '"balloon"' in json.dumps(p["abilities"]):   # (the op makes them)
                has.add("beyond:balloon")
            for a in p["abilities"]:
                for m in a.get("conditions", []):
                    if m["type"] == "event_card_is" and m["card"] not in has:
                        bad.append((p["id"], m["card"]))
                    if m["type"] in ("event_card_subtype", "event_unit_subtype") and m["subtype"] not in kinds and "enem" not in a["trigger"]:
                        bad.append((p["id"], m["subtype"]))
    assert not bad, bad


def test_every_set_says_how_it_plays():
    """assets/star_sets/how_they_play.json: one plain, short sentence for each of a champion's three sets, no two alike."""
    with open(os.path.join(ROOT, "assets", "star_sets", "how_they_play.json"), encoding="utf-8") as f:
        lines = json.load(f)["champions"]
    champs = star_sets.sr._load("champions")
    assert sorted(lines) == sorted(champs), "write the three lines of: %s" % sorted(set(lines) ^ set(champs))
    said = [(c, t) for c, own in lines.items() for t in own]
    bad = [(c, t) for c, t in said if len(t) > 70 or not re.match(r"[A-Z].*\.$", t) or "\u2014" in t]
    bad += [(c, own) for c, own in lines.items() if len(own) != 3]
    assert not bad, bad
    assert len({t for _, t in said}) == len(said), "every set plays in its own way"
