"""The newer features' introductions and goals (assets/intro/features.json, tools/feature_goals.py)."""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FEATURES = json.loads((ROOT / "assets/intro/features.json").read_text())["features"]


def test_goals_are_up_to_date():
    r = subprocess.run([sys.executable, "tools/feature_goals.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_feature_has_an_achievement():
    quests = json.loads((ROOT / "content/base/quests/new_features.json").read_text())["quests"]
    have = {q.get("feature") for q in quests if q["period"] == "achievement"}
    assert {f["id"] for f in FEATURES} <= have


def test_features_name_real_settings_and_read_plainly():
    model = (ROOT / "src/ui/settings_model.gd").read_text()
    ids = [f["id"] for f in FEATURES]
    assert len(ids) == len(set(ids))
    for f in FEATURES:
        assert not f["setting"] or re.search(r'"%s":' % f["setting"], model), f"{f['id']}: no setting {f['setting']}"
        assert f["group"] in ("battle", "road", "home"), f["id"]
        assert len(f["how"]) == 2 and all(20 <= len(t) <= 190 for t in f["how"]), f["id"]
        assert "Path of Champions" not in json.dumps(f)


def test_looks_come_from_real_achievements():
    quests = {q["id"] for q in json.loads((ROOT / "content/base/quests/new_features.json").read_text())["quests"]}
    looks = [c for c in json.loads((ROOT / "assets/cosmetics/cosmetics.json").read_text())["cosmetics"]
             if str(c.get("unlock", {}).get("achievement", "")).startswith("base:q_f_")]
    assert looks and all(c["unlock"]["achievement"] in quests for c in looks)
