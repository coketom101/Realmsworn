"""Rule seasons (assets/seasons/seasons.json, src/adventure/seasons.gd): every season names loaded base powers."""
import glob
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUN_KEYS = {"price_percent", "heal_percent", "reward_options", "gold_percent"}


def _powers():
    out = {}
    for f in [os.path.join(ROOT, "content/base/powers.json")] + sorted(glob.glob(os.path.join(ROOT, "content/base/powers/*.json"))):
        for p in json.load(open(f, encoding="utf-8")).get("powers", []):
            out[p["id"]] = p
    return out


def test_seasons_name_real_powers():
    data = json.load(open(os.path.join(ROOT, "assets/seasons/seasons.json"), encoding="utf-8"))
    powers = _powers()
    assert isinstance(data["anchor"], int) and 1 <= data["days"] <= 60
    ids = set()
    for s in data["seasons"]:
        assert s["id"] not in ids, s["id"]
        ids.add(s["id"])
        assert s["name"].startswith("Season of") and 20 <= len(s["text"]) <= 170, s["id"]
        assert s["player_powers"] and s["enemy_powers"], s["id"]
        for pw in s["player_powers"]:
            assert pw in powers and not powers[pw].get("oath"), pw
        for pw in s["enemy_powers"]:
            assert pw in powers, pw
        for k, v in s.get("run", {}).items():
            assert k in RUN_KEYS and isinstance(v, int) and -50 <= v <= 50, (s["id"], k)
