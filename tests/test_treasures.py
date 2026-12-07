"""Treasures batch 2 (tools/treasures_batch2.py): the content files are what the script writes, every region and set
has six treasures with different playstyles, and every new treasure has a picture."""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_treasure_files_are_up_to_date():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "treasures_batch2.py"), "--check"],
                       capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_new_treasure_has_a_picture():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    try:
        import treasures_batch2 as T
    finally:
        sys.path.pop(0)
    missing = []
    for pack, path in T.OUT.items():
        for c in json.load(open(os.path.join(ROOT, path), encoding="utf-8"))["cards"]:
            name = c["id"].replace(":", "--") + ".jpg"
            if not os.path.exists(os.path.join(ROOT, "art", "cards", name)):
                missing.append(name)
    assert not missing, missing[:10]
