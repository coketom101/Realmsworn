"""Portents batch 1 (2026-12-22, Thomas picked "Omens" from the spice proposal; named Portents in the game because
"Omen" is already a keyword).

A Portent is a battle-wide rule that BOTH sides play under: the same power is given to you and to the enemy (an
ally of each side is its own ally), so it never favours the enemy. About one battle stop in three rolls one from the
run seed (src/adventure/portents.gd); the stop preview shows it, so it is also a route choice. Regional portents
(field portent.regions) are rolled on roads of that region, the rest everywhere.

Writes content/base/powers/portents.json and the icon looks in tools/art/portent_looks.json. Portent powers carry
"portent": {"regions": [...]} and weight 0: they are never offered, held or counted as powers held.
Re-run after changing this script, then tools/card_wording.py and tools/art/make_art_list.py.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import ab, dmg, draw, heal, kw, op, per_game, once_round, perm, summon, temp, ROOT, write_json  # noqa: E402

OUT = "content/base/powers/portents.json"
LOOKS = "tools/art/portent_looks.json"


def from_round(n):
    return [{"type": "round_at_least", "value": n}]


# key, name, regions ([] = any road), text (without the "Portent." prefix), abilities, icon look
PORTENTS = [
    # Crimson Reach
    ("crimson_moon", "Crimson Moon", ["Crimson Reach"], "Round Start from Round 4: Grant all allies +1|+0 this round.",
     [ab("round_start", [temp("all_allies", 1, 0)], from_round(4))],
     "a huge blood-red moon rising over a battlefield of broken banners"),
    ("drums_at_dawn", "Drums at Dawn", ["Crimson Reach"], "When an ally attacks, grant it +1|+0 this round.",
     [ab("ally_attacks", [temp("event_unit", 1, 0)])],
     "great war drums of red hide beaten under a stormy crimson sky"),
    # Iron Dominion
    ("locked_shields", "Locked Shields", ["Iron Dominion"], "Round Start: Grant your weakest ally +0|+2 this round.",
     [ab("round_start", [temp("weakest_ally", 0, 2)])],
     "a row of locked iron tower shields glinting in grey dawn light"),
    ("levy_horn", "Levy Horn", ["Iron Dominion"], "Round Start on Round 3: Summon a Shieldwall Recruit.",
     [ab("round_start", [summon("base:shieldwall_recruit")], from_round(3), per_game())],
     "a brass muster horn on a parade ground with banners in neat rows"),
    # Frostmere
    ("black_hail", "Black Hail", ["Frostmere"], "Round End: Deal 1 to every enemy with 1 or less Power.",
     [ab("round_end", [dmg("all_enemies", 1, max_power=1)])],
     "a howling hailstorm of ice shards sweeping over a frozen field"),
    ("long_night", "Long Night", ["Frostmere"], "Round Start on Round 5: Draw 1.",
     [ab("round_start", [draw(1)], from_round(5), per_game())],
     "a pale aurora over endless snow under a starless polar night"),
    # Gearhaven
    ("runaway_gears", "Runaway Gears", ["Gearhaven"], "Round Start: Reduce the cost of your costliest card in hand by 1.",
     [ab("round_start", [op("reduce_cost", cards="costliest_hand_card", amount=1)])],
     "a glowing brass clockwork engine spinning past its red line, sparks flying"),
    ("clockwork_rush", "Clockwork Rush", ["Gearhaven"], "Round Start on Round 4: Gain 1 mana gem.",
     [ab("round_start", [op("gain_gem", amount=1)], from_round(4), per_game())],
     "a crystal mana gem held in brass clockwork claws, gears whirring"),
    # Cinderholt
    ("ember_rain", "Ember Rain", ["Cinderholt"], "Round End: Deal 1 to the enemy Nexus.",
     [ab("round_end", [dmg("enemy_nexus", 1)])],
     "glowing embers raining from a volcanic sky onto black stone"),
    ("forgefire", "Forgefire", ["Cinderholt"], "When you equip an ally, grant it +1|+1.",
     [ab("ally_equipped", [perm("event_unit", 1, 1)])],
     "a white-hot anvil with a freshly forged blade, sparks bursting"),
    # Hollowfen
    ("bog_mist", "Bog Mist", ["Hollowfen"], "When you summon an ally with 1 or less Power, grant it Elusive.",
     [ab("ally_summoned", [kw("event_unit", "elusive", max_power=1)])],
     "thick green mist curling over a still bog with dead reeds"),
    ("grave_chill", "Grave Chill", ["Hollowfen"], "When an ally dies, draw 1. Once a round.",
     [ab("ally_dies", [draw(1)], None, once_round())],
     "a cold blue breath rising from an open grave among willow roots"),
    # Saltspire
    ("ebbing_sea", "Ebbing Sea", ["Saltspire"], "Round Start: Gain 1 spell mana.",
     [ab("round_start", [op("gain_spell_mana", amount=1)])],
     "a low tide revealing glowing blue shells on wet sand at dusk"),
    ("flood_moon", "Flood Moon", ["Saltspire"], "Round Start on Round 6: Heal your Nexus 4.",
     [ab("round_start", [heal("own_nexus", 4)], from_round(6), per_game())],
     "a great silver wave rolling in under a full moon over a sea cliff"),
    # Starweald
    ("shooting_star", "Shooting Star", ["Starweald"], "When your champion levels up, draw 1.",
     [ab("champion_levels_up", [draw(1)])],
     "a bright shooting star streaking over an ancient silver forest"),
    ("starlit_ward", "Starlit Ward", ["Starweald"], "Round Start: Grant your strongest ally Barrier this round.",
     [ab("round_start", [kw("strongest_ally", "barrier", "round")])],
     "a shimmering dome of starlight over a lone knight in a glade"),
    # Thornwild
    ("green_surge", "Green Surge", ["Thornwild"], "When you summon an ally, grant it +0|+1.",
     [ab("ally_summoned", [perm("event_unit", 0, 1)])],
     "thick green vines bursting from the ground around a mossy stone"),
    ("regrowth", "Regrowth", ["Thornwild"], "Round End: Heal all allies 2.",
     [ab("round_end", [heal("all_allies", 2)])],
     "soft green light rising from blossoming thorn bushes at dusk"),
    # Any road
    ("turning_wind", "Turning Wind", [], "When your Nexus first falls to half, heal it 5.",
     [ab("nexus_half", [heal("own_nexus", 5)])],
     "a gust of bright wind lifting a fallen banner back upright"),
    ("brimming_chalice", "Brimming Chalice", [], "Round Start from Round 6: Grant all allies Lifesteal this round.",
     [ab("round_start", [kw("all_allies", "lifesteal", "round")], from_round(6))],
     "a dark red chalice overflowing with glowing crimson light"),
    ("heroes_hour", "Heroes' Hour", [], "Round Start: Grant your champions +1|+1 this round.",
     [ab("round_start", [temp("ally_champions", 1, 1)])],
     "a golden sunrise behind a lone hero's silhouette on a hilltop"),
    ("spellwind", "Spellwind", [], "When you cast a spell, draw 1. Once a round.",
     [ab("spell_cast", [draw(1)], None, once_round())],
     "swirling pages of glowing runes caught in a violet whirlwind"),
    ("swift_winds", "Swift Winds", [], "Round Start: Grant your strongest ally Quick Attack this round.",
     [ab("round_start", [kw("strongest_ally", "quick_attack", "round")])],
     "a feathered spear carried on a fast white wind over grassland"),
    ("duelists_moon", "Duelist's Moon", [], "Round Start: Grant your strongest ally Challenger this round.",
     [ab("round_start", [kw("strongest_ally", "challenger", "round")])],
     "two crossed rapiers under a pale half moon in a stone courtyard"),
    ("swelling_sea", "Swelling Sea", [], "Round Start from Round 5: Grant all allies Overwhelm this round.",
     [ab("round_start", [kw("all_allies", "overwhelm", "round")], from_round(5))],
     "a towering dark wave about to crash over a ruined sea wall"),
    ("gentle_rain", "Gentle Rain", [], "Round End: Heal your Nexus 1.",
     [ab("round_end", [heal("own_nexus", 1)])],
     "soft rain falling on a glowing crystal Nexus in a quiet valley"),
    ("lifted_banners", "Lifted Banners", [], "Round Start on Round 6: Rally.",
     [ab("round_start", [op("rally")], from_round(6), per_game())],
     "a raised battle standard with a horn sounding at golden hour"),
    ("thin_veil", "Thin Veil", [], "Round Start on Round 3: Reduce the cost of spells in hand by 1.",
     [ab("round_start", [op("reduce_cost", cards="hand_spells", amount=1)], from_round(3), per_game())],
     "a translucent violet veil parting to show a starry spell circle"),
    ("choir_of_the_fallen", "Choir of the Fallen", [], "When an ally kills a unit, grant it +1|+1.",
     [ab("ally_kills", [perm("event_unit", 1, 1)])],
     "a choir of glowing spirits singing above a victorious knight"),
    ("hardened", "Hardened", [], "When an ally survives damage, grant it +1|+0 this round.",
     [ab("ally_survives_damage", [temp("event_unit", 1, 0)])],
     "a scarred steel breastplate glowing with heat after a blow"),
]


def entry(key, name, regions, text, abilities):
    return {"id": "base:portent_" + key, "name": name, "rarity": "rare", "text": "Portent. " + text,
            "abilities": abilities, "weight": 0, "portent": {"regions": regions}}


def build():
    return [entry(k, n, r, t, a) for k, n, r, t, a, _look in PORTENTS]


def main():
    keys = [p[0] for p in PORTENTS]
    assert len(set(keys)) == len(keys), "duplicate portent keys"
    if "--check" in sys.argv:
        with open(os.path.join(ROOT, OUT), encoding="utf-8") as f:
            have = json.load(f)["powers"]
        if have != build():
            print("content/base/powers/portents.json is out of date: run python tools/portents_batch1.py")
            sys.exit(1)
        print("portents ok: %d" % len(have))
        return
    write_json(OUT, {"schema_version": 1, "powers": build()})
    looks = {"base:portent_" + k: look for k, _n, _r, _t, _a, look in PORTENTS}
    write_json(LOOKS, looks)
    print("wrote %d portents" % len(PORTENTS))


if __name__ == "__main__":
    main()
