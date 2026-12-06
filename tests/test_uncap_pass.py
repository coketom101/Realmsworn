"""Overhaul Phase 1: no round gates or per-round caps on player cards, relics and powers (tools/uncap_pass.py)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import uncap_pass  # noqa: E402


def test_nothing_left_to_uncap():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "uncap_pass.py"), "--check"],
                         capture_output=True, text=True)
    assert out.returncode == 0, "run python tools/uncap_pass.py:\n" + out.stdout[-2000:]


def test_loop_caps_stay():
    spell_copy = {"trigger": "spell_cast", "effects": [{"op": "copy_spell"}], "restriction": {"per_round": 1}}
    rally = {"trigger": "on_attack", "effects": [{"op": "rally"}], "restriction": {"per_round": 1}}
    self_hit = {"trigger": "ally_survives_damage", "effects": [{"op": "damage", "target": "all_allies", "amount": 1}]}
    draw = {"trigger": "ally_dies", "effects": [{"op": "draw", "amount": 1}]}
    round_draw = {"trigger": "round_start", "effects": [{"op": "draw", "amount": 1}]}
    buff = {"trigger": "ally_dies", "effects": [{"op": "buff", "target": "strongest_ally", "power": 1}]}
    assert uncap_pass.loops(spell_copy) and uncap_pass.loops(rally) and uncap_pass.loops(self_hit)
    # triggered draws keep their cap (uncapped they decked champions out in the sims)
    assert uncap_pass.loops(draw) and not uncap_pass.loops(round_draw) and not uncap_pass.loops(buff)


def test_text_words():
    assert uncap_pass.fix_text("When an ally dies, draw 1. Once per round.", 1, 0) == "When an ally dies, draw 1."
    assert uncap_pass.fix_text("Round Start from round 4: Stun the strongest enemy.", 0, 1) == "Round Start: Stun the strongest enemy."
    assert uncap_pass.fix_text("The first time each round you equip an ally, grant it +2|+2.", 1, 0) == "When you equip an ally, grant it +2|+2."
    assert uncap_pass.fix_text("When I kill a unit, heal me fully. The first time each round, also draw 1.", 1, 0) == \
        "When I kill a unit, heal me fully and draw 1."


def test_enemy_and_star_powers_keep_theirs():
    assert not uncap_pass.in_scope("powers", {"id": "base:boss_x", "text": "Boss power. Round Start from round 3: ..."})
    assert not uncap_pass.in_scope("powers", {"id": "base:fx_y", "text": "Enemy effect."})
    assert not uncap_pass.in_scope("powers", {"id": "base:star_z_1", "kind": "star_power"})
    assert uncap_pass.in_scope("powers", {"id": "base:power_q", "text": "Round Start: Draw 1."})
