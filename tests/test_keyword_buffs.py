"""Keyword buffs (overhaul Phase 3): tools/keyword_buffs.py is applied to every pack's keyword files."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def test_keyword_buffs_applied():
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "keyword_buffs.py"), "--check"], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_buffed_ability_keyword_keeps_its_old_abilities():
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import json
    import keyword_buffs
    for f in keyword_buffs.keyword_files():
        for k in json.load(open(f, encoding="utf-8"))["keywords"]:
            want = keyword_buffs.BUFFS.get(k["id"])
            if want and "abilities" in want:
                old = k.get("abilities_before")
                assert old and old["rules"] == keyword_buffs.RULES and isinstance(old["abilities"], list), k["id"]
                assert old["abilities"] != k["abilities"], k["id"]
