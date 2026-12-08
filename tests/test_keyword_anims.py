"""Every keyword (base and every bundled pack) has its own animation look in assets/keyword_anims.json
(Thomas, 2026-12-08: unique animations for all the keywords). A new keyword: run python tools/keyword_anims.py."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_keyword_anims_up_to_date_and_unique():
    r = subprocess.run([sys.executable, str(ROOT / "tools/keyword_anims.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_look_is_drawable():
    data = json.loads((ROOT / "assets/keyword_anims.json").read_text())
    motions, shapes = set(data["motions"]), set(data["shapes"])
    drawn = (ROOT / "src/ui/keyword_sigils.gd").read_text()
    for m in motions:
        assert '"%s"' % m in drawn, "keyword_sigils.gd has no motion " + m
    for s in shapes:
        assert '"%s"' % s in drawn, "keyword_sigils.gd has no shape " + s
    for part in ["keywords", "effects"]:
        for k, r in data[part].items():
            assert r["motion"] in motions and r["shape"] in shapes, k
    for op, kind in data["effect_of"].items():
        assert kind in data["effects"], op
