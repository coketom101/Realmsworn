"""Everywhere buffs (tools/everywhere_pass.py): every player effect that fits is converted, its text names the keyword,
and enemy powers are never converted (buffs for the player only)."""
import json
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))


def test_everywhere_pass_is_applied():
    r = subprocess.run([sys.executable, "tools/everywhere_pass.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def _entries():
    import everywhere_pass as ep
    for path in ep.content_files():
        data = json.load(open(path, encoding="utf-8"))
        for kind in ep.KINDS:
            for e in data.get(kind, []) if isinstance(data.get(kind), list) else []:
                if isinstance(e, dict):
                    yield kind, e


def test_converted_texts_name_the_keyword_and_enemies_are_left_alone():
    import everywhere_pass as ep
    enemy = ep.enemy_power_ids() | ep.enemy_card_ids()
    converted = 0
    for kind, e in _entries():
        if '"everywhere": true' not in json.dumps(e):
            continue
        converted += 1
        assert "Everywhere" in e.get("text", ""), "%s has an Everywhere effect but its text does not say so" % e["id"]
        assert not ep.is_enemy(e, kind, enemy), "%s is enemy content" % e["id"]
    assert converted >= 250, "the Everywhere pass converts a good part of the game (%d)" % converted


def test_everywhere_only_on_permanent_group_effects():
    import everywhere_pass as ep
    for kind, e in _entries():
        for trig, effects in ep._abilities(e, kind):
            for eff in ep._walk_effects(effects, []):
                if eff.get("everywhere"):
                    assert eff["op"] in ep.OPS, e["id"]
                    assert eff.get("duration", "permanent" if eff["op"] != "buff" else "round") == "permanent", e["id"]
