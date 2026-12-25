"""Enemy plans (tools/enemy_plans.py): the file matches the script and every plan has its picture."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def _plans():
    return json.loads((ROOT / "assets/plans/plans.json").read_text(encoding="utf-8"))["plans"]


def test_plans_up_to_date():
    r = subprocess.run([sys.executable, str(ROOT / "tools/enemy_plans.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_plan_has_a_name_and_a_picture_of_its_own():
    plans = _plans()
    assert len({p["name"] for p in plans}) == len(plans) == len({p["art"] for p in plans})
    for p in plans:
        assert (ROOT / "art/powers" / (p["art"].replace(":", "--") + ".jpg")).exists(), p["art"]
