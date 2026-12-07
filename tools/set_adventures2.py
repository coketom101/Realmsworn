#!/usr/bin/env python3
"""More adventures and bosses for the four newest Worlds Beyond sets (Thomas, 2026-12-07): The Drake Clans,
The Hollow Carnival, Neon Verge and The Worldspine each had one 6-star adventure. Each set now also gets

  * a 3-star adventure (a gentler first look at the set, with its own mid-bosses and final boss) and
  * a Nightmare (difficulty 8, four mid-bosses, a final boss with a third phase at a quarter of its health),
  * a power of its own for every mid-boss champion ("Miniboss power."; the set adventures from
    tools/pack_adventures.py use the shared base miniboss powers), a boss power for each final boss,
  * three set elite powers that the new adventures' elite stops carry (rolled foes keep them: Foes.enemy_with), and
  * two new set foes of another archetype (an encounter and a Nightmare-tier elite) that roll into every adventure
    of the set, the old 6-star one too.

Built with the stop builder of tools/pack_adventures.py (same opening, columns, rest stops, hidden trail and secret
boss; enemy lists from the set champions' starter decks under the enemy deck line). All names and text are our own.

Writes only its own files (re-runnable):
  content/packs/beyond/adventures/set_adventures2.json   the eight adventures
  content/packs/beyond/powers/set_adventures2.json       boss, mid-boss, elite and foe powers (weight 0)
  content/packs/beyond/foes/set_adventures2.json         the eight new foes
  tools/art/art_list/set_adventures2.csv                 tile/background prompts for the adventures
and adds "powers" looks to the sets' tools/art/themed_looks/<set>.json (icons via make_art_list + openai_batch).

    python tools/set_adventures2.py            # content + looks + prompt list
    python tools/set_adventures2.py --art      # place painted pictures (pack_adventures.place_art)
Tune enemies here (powers, Nexus via the spec) and re-run; balance rule (Thomas): never nerf the player, tune enemies.
"""
import csv
import json
import os
import pathlib
import random
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import pack_adventures as PA  # noqa: E402

X = "beyond:"
DC, HC, NV, WS = "The Drake Clans", "The Hollow Carnival", "Neon Verge", "The Worldspine"
OUT = ROOT / "content/packs/beyond"
LOOKS = {DC: "drakes", HC: "carnival", NV: "neon", WS: "spine"}


# ---------------------------------------------------------------- effect helpers
def ab(trigger, effects, conditions=None, restriction=None):
    a = {"trigger": trigger, "effects": effects}
    if conditions:
        a["conditions"] = conditions
    if restriction:
        a["restriction"] = restriction
    return a


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def summon(card, count=1):
    e = {"op": "summon", "card": X + card}
    if count != 1:
        e["count"] = count
    return e


def dmg(target, amount):
    return {"op": "damage", "target": target, "amount": amount}


def heal(n):
    return {"op": "heal", "target": "own_nexus", "amount": n}


def create(card):
    return {"op": "create", "card": X + card}


def sleep(target):
    return [kw(target, X + "asleep"), {"op": "stun", "target": target}]


SPELL = {"type": "event_card_type", "card_type": "spell"}
# The third phase of a Nightmare final boss: the first time its Nexus is hit down to a quarter of its maximum.
QUARTER = [{"type": "compare", "left": {"nexus": "own"}, "op": "<=", "right": {"div": [{"nexus_max": "own"}, 4]}}]
ONCE = {"per_game": 1}


def quarter(effects):
    return ab("nexus_damaged", effects, QUARTER, ONCE)


def pw(key, name, kind, text, abilities, rarity):
    prefix = {"boss": "Boss power. ", "mid": "Miniboss power. ", "elite": "Elite power. ", "foe": "Enemy power. ",
              "foe_elite": "Elite power. "}[kind]
    pid = X + {"boss": "boss_", "mid": "miniboss_", "elite": "elite_", "foe": "foe_", "foe_elite": "foe_"}[kind] + key
    return {"id": pid, "name": name, "rarity": rarity, "text": prefix + text, "abilities": abilities, "weight": 0}


# ---------------------------------------------------------------- the sets
# Per set: mid-boss powers by champion, three elite powers, the two final boss powers (3-star, Nightmare) and two foes
# (tier, key, name, description, archetype, personality, power).
SETS = {
    DC: {
        "style": "Drake Clans: riders and drakes of the fire mountains, quick in the air and proud on the ground",
        "spells": 6,
        "mid": {
            "tavi": pw("snatch_and_run", "Snatch and Run", "mid",
                       "When an ally strikes the enemy Nexus, create a Hoard Coin in hand.",
                       [ab("ally_strikes_nexus", [create("hoard_coin")])], "rare"),
            "pip_and_cinder": pw("cinders_spark", "Cinder's Spark", "mid",
                                 "Round Start: Deal 1 to the weakest enemy.",
                                 [ab("round_start", [dmg("weakest_enemy", 1)])], "rare"),
            "durga": pw("scale_forged", "Scale-Forged", "mid",
                        "Round Start: Your strongest ally gets +1|+1 and Tough.",
                        [ab("round_start", [buff("strongest_ally", 1, 1), kw("strongest_ally", "tough")])], "rare"),
            "kestrel": pw("high_winds", "High Winds", "mid",
                          "When an ally attacks, it gets +2|+0 this round.",
                          [ab("ally_attacks", [buff("event_unit", 2, 0, "round")])], "rare"),
            "glimmerscale": pw("hoard_court", "Hoard Court", "mid",
                               "Round Start: Create a Hoard Coin in hand. Your weakest ally gets +0|+2.",
                               [ab("round_start", [create("hoard_coin"), buff("weakest_ally", 0, 2)])], "rare"),
            "vyrrith": pw("seventh_skin", "Seventh Skin", "mid",
                          "When an ally dies, your strongest ally gets +1|+1.",
                          [ab("ally_dies", [buff("strongest_ally", 1, 1)])], "rare"),
        },
        "elite": [
            pw("clan_banner", "Clan Banner", "elite", "Round Start: Summon a Clan Whelp.",
               [ab("round_start", [summon("clan_whelp")])], "rare"),
            pw("lance_drill", "Lance Drill", "elite", "When you summon an ally, grant it Challenger.",
               [ab("ally_summoned", [kw("event_unit", "challenger")])], "rare"),
            pw("brood_warmth", "Brood Warmth", "elite", "When an ally dies, summon a Drake Egg.",
               [ab("ally_dies", [summon("drake_egg")])], "rare"),
        ],
        "elite_low": [
            pw("nest_guard", "Nest Guard", "elite", "When an ally blocks, it gets +0|+2 this round.",
               [ab("ally_blocks", [buff("event_unit", 0, 2, "round")])], "common"),
            pw("riders_whistle", "Rider's Whistle", "elite", "Round Start: Your strongest ally gets +1|+0 this round.",
               [ab("round_start", [buff("strongest_ally", 1, 0, "round")])], "common"),
        ],
        "foes": [
            ("II", "smoke_riders", "Smoke Riders", "Riders who dive out of the ash clouds and are gone again.",
             "raiders", "aggressive",
             pw("smoke_riders", "Out of the Smoke", "foe", "When an ally strikes the enemy Nexus, deal 1 to the weakest enemy.",
                [ab("ally_strikes_nexus", [dmg("weakest_enemy", 1)])], "rare")),
            ("eIII", "moot_champions", "The Moot Champions", "Elite. Every clan sends its best to the Moot, and they fight as one.",
             "legion", "midrange",
             pw("moot_champions", "Clan Pride", "foe_elite", "When you summon an ally, grant it +1|+0.",
                [ab("ally_summoned", [buff("event_unit", 1, 0)])], "epic")),
        ],
    },
    HC: {
        "style": "Hollow Carnival: performers, beasts and wind-up toys under the striped tents",
        "spells": 6,
        "mid": {
            "tilda": pw("bounce_back", "Bounce Back", "mid", "Round Start: Grant your weakest ally Leap.",
                        [ab("round_start", [kw("weakest_ally", X + "leap")])], "rare"),
            "moxie": pw("balloon_bouquet", "Balloon Bouquet", "mid", "Round Start: Summon a Balloon of your weakest ally.",
                        [ab("round_start", [{"op": "balloon", "target": "weakest_ally"}])], "rare"),
            "gutterlamp": pw("fire_swallow", "Fire Swallow", "mid",
                             "When your opponent casts a spell, deal 1 to the strongest enemy.",
                             [ab("enemy_plays", [dmg("strongest_enemy", 1)], [SPELL])], "rare"),
            "zell": pw("bad_fortune", "Bad Fortune", "mid",
                       "Round Start: Your strongest ally gets +1|+1. The strongest enemy gets -1|-0 this round.",
                       [ab("round_start", [buff("strongest_ally", 1, 1), buff("strongest_enemy", -1, 0, "round")])], "rare"),
            "vesper": pw("knife_wheel", "Knife Wheel", "mid", "Round Start: Deal 1 to a random enemy twice.",
                         [ab("round_start", [{"op": "repeat", "times": 2, "effects": [dmg("random_enemy", 1)]}])], "rare"),
            "barnaby": pw("feeding_time", "Feeding Time", "mid", "Round Start: Your strongest ally gets +1|+0 and Overwhelm.",
                          [ab("round_start", [buff("strongest_ally", 1, 0), kw("strongest_ally", "overwhelm")])], "rare"),
        },
        "elite": [
            pw("house_lights", "House Lights", "elite", "Round Start: Your ally in the middle gets +2|+2 this round.",
               [ab("round_start", [buff("centre_ally", 2, 2, "round")])], "rare"),
            pw("curtain_call", "Curtain Call", "elite", "When an ally dies, deal 1 to the enemy Nexus.",
               [ab("ally_dies", [dmg("enemy_nexus", 1)])], "rare"),
            pw("roar_of_the_crowd", "Roar of the Crowd", "elite", "When an ally kills a unit, it gets +1|+1.",
               [ab("ally_kills", [buff("event_unit", 1, 1)])], "rare"),
        ],
        "elite_low": [
            pw("warm_up_act", "Warm-Up Act", "elite", "Round Start: Your weakest ally gets +1|+1 this round.",
               [ab("round_start", [buff("weakest_ally", 1, 1, "round")])], "common"),
            pw("free_popcorn", "Free Popcorn", "elite", "Round End: Heal your Nexus 1.",
               [ab("round_end", [heal(1)])], "common"),
        ],
        "foes": [
            ("II", "fire_eaters", "The Fire-Eaters", "They drink lamp oil and breathe it back out at you.",
             "pyre", "aggressive",
             pw("fire_eaters", "Breathe Fire", "foe", "When you cast a spell, deal 1 to the weakest enemy.",
                [ab("spell_cast", [dmg("weakest_enemy", 1)])], "rare")),
            ("eIII", "clockwork_band", "The Clockwork Band", "Elite. Tin soldiers who play the same march forever, and march to it.",
             "clockwork", "midrange",
             pw("clockwork_band", "Wind Them Up", "foe_elite", "Round Start: Summon a Wind-up Toy. Your allies get +1|+0.",
                [ab("round_start", [summon("windup_toy"), buff("all_allies", 1, 0)])], "epic")),
        ],
    },
    NV: {
        "style": "Neon Verge: street crews, drones and hacks that switch your units off",
        "spells": 7,
        "mid": {
            "ozzie": pw("nitro_boost", "Nitro Boost", "mid", "Round Start: Grant your strongest ally Overclock.",
                        [ab("round_start", [kw("strongest_ally", X + "overclock")])], "rare"),
            "juno": pw("fan_club", "Fan Club", "mid", "When you summon an ally, it gets +0|+1.",
                       [ab("ally_summoned", [buff("event_unit", 0, 1)])], "rare"),
            "sev": pw("patient_zero", "Patient Zero", "mid", "Round Start: Give the strongest enemy Virus.",
                      [ab("round_start", [kw("strongest_enemy", X + "virus")])], "rare"),
            "halden": pw("product_launch", "Product Launch", "mid", "Round Start: Summon a Courier Bot Mk I.",
                         [ab("round_start", [summon("courier_bot_1")])], "rare"),
            "lumen": pw("going_viral", "Going Viral", "mid", "When you play a card, your weakest ally gets +1|+0.",
                        [ab("card_played", [buff("weakest_ally", 1, 0)])], "rare"),
            "kaz": pw("no_brakes", "No Brakes", "mid", "Round Start: Hack the strongest enemy. It can't block this round.",
                      [ab("round_start", [kw("strongest_enemy", X + "hacked", "round")])], "rare"),
        },
        "elite": [
            pw("sentry_grid", "Sentry Grid", "elite", "Round Start: Grant your weakest ally Sentry.",
               [ab("round_start", [kw("weakest_ally", X + "sentry")])], "rare"),
            pw("chrome_rush", "Chrome Rush", "elite", "When you summon an ally, grant it Overclock.",
               [ab("ally_summoned", [kw("event_unit", X + "overclock")])], "rare"),
            pw("firewall", "Firewall", "elite", "When your opponent casts a spell, your weakest ally gets +1|+1.",
               [ab("enemy_plays", [buff("weakest_ally", 1, 1)], [SPELL])], "rare"),
        ],
        "elite_low": [
            pw("lookout", "Lookout", "elite", "Round Start: Your weakest ally gets +1|+0 this round.",
               [ab("round_start", [buff("weakest_ally", 1, 0, "round")])], "common"),
            pw("quick_fix", "Quick Fix", "elite", "Round End: Heal your allies 1.",
               [ab("round_end", [{"op": "heal", "target": "all_allies", "amount": 1}])], "common"),
        ],
        "foes": [
            ("II", "rooftop_snipers", "Rooftop Snipers", "Red dots on every wall, and the shots come from nowhere.",
             "hunters", "midrange",
             pw("rooftop_snipers", "Red Dot", "foe", "When an ally kills a unit, deal 1 to the strongest enemy.",
                [ab("ally_kills", [dmg("strongest_enemy", 1)])], "rare")),
            ("eIII", "rogue_mainframe", "The Rogue Mainframe", "Elite. It runs the lights, the doors and now the fight.",
             "arcane", "control",
             pw("rogue_mainframe", "Hostile Takeover", "foe_elite", "Round Start: Gain 1 spell mana. Give the weakest enemy Virus.",
                [ab("round_start", [{"op": "gain_spell_mana", "amount": 1}, kw("weakest_enemy", X + "virus")])], "epic")),
        ],
    },
    WS: {
        "style": "Worldspine: giants, storm herds and titans that shake the ground when they walk",
        "spells": 5,
        "mid": {
            "hrafa": pw("storm_stride", "Storm Stride", "mid", "When an ally attacks, deal 1 to the weakest enemy.",
                        [ab("ally_attacks", [dmg("weakest_enemy", 1)])], "rare"),
            "tiko": pw("growing_up", "Growing Up", "mid", "Round Start: Your weakest ally gets +0|+1.",
                       [ab("round_start", [buff("weakest_ally", 0, 1)])], "rare"),
            "grenna": pw("split_the_stone", "Split the Stone", "mid", "When an ally dies, summon a Stone Shard.",
                         [ab("ally_dies", [summon("stone_shard")])], "rare"),
            "vellka": pw("unfinished_colossus", "Unfinished Colossus", "mid", "Round Start: Your strongest ally gets +1|+2.",
                         [ab("round_start", [buff("strongest_ally", 1, 2)])], "rare"),
            "ragna": pw("hurl_the_mountain", "Hurl the Mountain", "mid", "Round Start: Deal 2 to the weakest enemy.",
                        [ab("round_start", [dmg("weakest_enemy", 2)])], "rare"),
            "gaurok": pw("volcanic_roar", "Volcanic Roar", "mid", "When you summon an ally, your allies get +1|+0 this round.",
                         [ab("ally_summoned", [buff("all_allies", 1, 0, "round")])], "rare"),
        },
        "elite": [
            pw("footfall_drums", "Footfall Drums", "elite", "Round Start: Grant your strongest ally Footfall.",
               [ab("round_start", [kw("strongest_ally", X + "footfall")])], "rare"),
            pw("sleeping_hills", "Sleeping Hills", "elite", "Round Start: Summon a Stone Shard. Your allies get +0|+1.",
               [ab("round_start", [summon("stone_shard"), buff("all_allies", 0, 1)])], "rare"),
            pw("herd_charge", "Herd Charge", "elite", "When an ally attacks, it gets +1|+1 this round.",
               [ab("ally_attacks", [buff("event_unit", 1, 1, "round")])], "rare"),
        ],
        "elite_low": [
            pw("hill_shepherd", "Hill Shepherd", "elite", "Round Start: Your weakest ally gets +0|+2 this round.",
               [ab("round_start", [buff("weakest_ally", 0, 2, "round")])], "common"),
            pw("rolling_stones", "Rolling Stones", "elite", "When an ally dies, deal 1 to the weakest enemy.",
               [ab("ally_dies", [dmg("weakest_enemy", 1)])], "common"),
        ],
        "foes": [
            ("II", "thunder_herders", "Thunder Herders", "They drive storm-goats down the mountain, and you are in the way.",
             "raiders", "aggressive",
             pw("thunder_herders", "Storm Goats", "foe", "Round Start: Your strongest ally gets Quick Attack this round.",
                [ab("round_start", [kw("strongest_ally", "quick_attack", "round")])], "rare")),
            ("eIII", "quarry_giants", "The Quarry Giants", "Elite. Giants who break the mountain into weapons.",
             "bastion", "defensive",
             pw("quarry_giants", "Stone Skin", "foe_elite", "Round Start: Your allies get +0|+2. Your strongest ally gets Tough.",
                [ab("round_start", [buff("all_allies", 0, 2), kw("strongest_ally", "tough")])], "epic")),
        ],
    },
}

# ---------------------------------------------------------------- final boss powers
FINALS = {
    X + "adv_drake_hatching": pw(
        "mother_of_broods", "Mother of Broods", "boss",
        "Round Start: Your strongest ally gets +1|+0. At half health: Summon a Drake Egg and two Ember Whelps.",
        [ab("round_start", [buff("strongest_ally", 1, 0)]),
         ab("nexus_half", [summon("drake_egg"), summon("ember_whelp", 2)])], "legendary"),
    X + "adv_nightmare_wyrm_moot": pw(
        "voice_of_the_moot", "Voice of the Moot", "boss",
        "Round Start: Your strongest ally gets +1|+1 and Breath. At half health: Summon two Clan Drakes. "
        "At a quarter health: Deal 2 to all enemies.",
        [ab("round_start", [buff("strongest_ally", 1, 1), kw("strongest_ally", X + "breath")]),
         ab("nexus_half", [summon("clan_drake", 2)]),
         quarter([dmg("all_enemies", 2)])], "legendary"),
    X + "adv_carnival_matinee": pw(
        "open_the_cages", "Open the Cages", "boss",
        "Round Start: Your strongest ally gets +1|+1. At half health: Summon a Laughing Hyena. Heal 3 Nexus.",
        [ab("round_start", [buff("strongest_ally", 1, 1)]),
         ab("nexus_half", [summon("laughing_hyena"), heal(3)])], "legendary"),
    X + "adv_nightmare_last_show": pw(
        "endless_lullaby", "The Endless Lullaby", "boss",
        "Round Start: Your allies get +0|+1. At half health: Put the strongest enemy to Sleep. "
        "At a quarter health: Put every enemy to Sleep.",
        [ab("round_start", [buff("all_allies", 0, 1)]),
         ab("nexus_half", sleep("strongest_enemy")),
         quarter(sleep("all_enemies"))], "legendary"),
    X + "adv_neon_night_market": pw(
        "fixers_cut", "The Fixer's Cut", "boss",
        "Round Start: Your weakest ally gets +1|+1. At half health: Summon a Guard Unit Mk I and a Scout Drone.",
        [ab("round_start", [buff("weakest_ally", 1, 1)]),
         ab("nexus_half", [summon("guard_unit_1"), summon("scout_drone")])], "legendary"),
    X + "adv_nightmare_system_crash": pw(
        "every_copy_at_once", "Every Copy at Once", "boss",
        "Round Start: Summon a Sync Node. At half health: Allies get +1|+1 and SpellShield. "
        "At a quarter health: Summon a Mega Mech.",
        [ab("round_start", [summon("sync_node")]),
         ab("nexus_half", [buff("all_allies", 1, 1), kw("all_allies", "spellshield")]),
         quarter([summon("mega_mech")])], "legendary"),
    X + "adv_spine_foothills": pw(
        "herd_lords_charge", "Herd-Lord's Charge", "boss",
        "Round Start: Your strongest ally gets +1|+0 and Overwhelm. At half health: Summon two Titan Foals.",
        [ab("round_start", [buff("strongest_ally", 1, 0), kw("strongest_ally", "overwhelm")]),
         ab("nexus_half", [summon("titan_foal", 2)])], "legendary"),
    X + "adv_nightmare_titan_wake": pw(
        "spine_awakens", "The Spine Awakens", "boss",
        "Round Start: Summon a Titan Foal. Your strongest ally gets +1|+1. At half health: Summon a Spine Titan. "
        "At a quarter health: Deal 2 to all enemies. Allies get +2|+2.",
        [ab("round_start", [summon("titan_foal"), buff("strongest_ally", 1, 1)]),
         ab("nexus_half", [summon("spine_titan")]),
         quarter([dmg("all_enemies", 2), buff("all_allies", 2, 2)])], "legendary"),
}


# A Nightmare omen per Nightmare (every battle of that adventure; adventure mutators, like base:nightmare_vigor).
OMENS = {
    X + "adv_nightmare_wyrm_moot": {"id": X + "nightmare_moot_fires", "name": "Nightmare: Moot Fires", "rarity": "legendary",
        "text": "Nightmare. Round Start from round 5: Deal 1 to the weakest enemy.", "weight": 0,
        "abilities": [ab("round_start", [dmg("weakest_enemy", 1)], [{"type": "round_at_least", "value": 5}])]},
    X + "adv_nightmare_last_show": {"id": X + "nightmare_show_goes_on", "name": "Nightmare: The Show Goes On", "rarity": "legendary",
        "text": "Nightmare. When an ally dies, your weakest ally gets +1|+1.", "weight": 0,
        "abilities": [ab("ally_dies", [buff("weakest_ally", 1, 1)])]},
    X + "adv_nightmare_system_crash": {"id": X + "nightmare_total_control", "name": "Nightmare: Total Control", "rarity": "legendary",
        "text": "Nightmare. Round Start: Your allies get +1|+0 this round.", "weight": 0,
        "abilities": [ab("round_start", [buff("all_allies", 1, 0, "round")])]},
    X + "adv_nightmare_titan_wake": {"id": X + "nightmare_ground_shakes", "name": "Nightmare: The Ground Shakes", "rarity": "legendary",
        "text": "Nightmare. When you summon an ally, it gets +0|+2.", "weight": 0,
        "abilities": [ab("ally_summoned", [buff("event_unit", 0, 2)])]},
}


def champ(key):
    return X + "champ_" + key


# ---------------------------------------------------------------- the adventures
# Like tools/pack_adventures.py ADVENTURES; "mids" names the mid-boss champions' keys (their powers in SETS[..]["mid"]).
ADVENTURES = [
    # ----- The Drake Clans -----
    {"id": X + "adv_drake_hatching", "pack": "beyond", "region": DC, "difficulty": 3, "walk": 17, "deck_line": 0.9, "fixed_enemies": True,
     "foe_champions": ["glimmerscale", "durga", "vyrrith", "ysra"],
     "name": "The Hatching Season",
     "description": "Spring on the fire mountains, and every nest is hatching. Lead the clans' newest riders past thieves, "
                    "pranksters and the Broodmother who guards the great clutch.",
     "art": {"motif": "flame", "hue": 30}, "unlock": {"adventures_won": 2},
     "bosses": [(champ("tavi"), "Tavi the Egg Thief", "Mid-boss: the clans' quickest thief has her eye on the great clutch."),
                (champ("pip_and_cinder"), "Pip and Cinder", "Mid-boss: a boy and his little dragon, and neither will let you pass."),
                (champ("vashka"), "Broodmother Vashka", "Boss: the mother of a hundred broods guards the great clutch.")],
     "secret": ({"wins": 5}, champ("kestrel"), "Kestrel on the Wind",
                "Secret boss: the clans' best flier waits above the clouds, and she never lands.", "base:secret_ember_court"),
     "names": {
         "enc": [("Nursery Ledge", "The whelps bite, and so do their minders."), ("Egg Market", "Every egg is guaranteed. None are."),
                 ("Whelp Pens", "Someone left the gate open."), ("Training Cliffs", "Riders learning to fall, and to fight."),
                 ("Smoky Hollow", "Warm, dark and full of teeth."), ("Shell Midden", "Old shells, new hatchlings."),
                 ("Rope Bridge", "Two clans, one bridge."), ("Feeding Grounds", "It is feeding time.")],
         "elite": [("The Clutch Guard", "Elite: drakes who never leave the nest."), ("The Junior Wing", "Elite: young riders out to prove themselves."),
                   ("The Egg Thieves", "Elite: they want the same clutch you are guarding.")],
         "healer": ["Warm Spring", "Nest Fire", "Herb Ledge"], "shop": ["Clan Fair", "Egg Trader", "Saddle Stall"],
         "item": ["Saddle Maker", "Scale Smith"], "power": ["Hatching Stone", "Ember Shrine"],
         "treasure": ["Lost Egg Cache", "Thief's Nest"], "relic": ["Clan Nursery", "Old Roost"], "upgrade": ["Riding School"],
         "removal": ["Lava Vent"], "gold": ["Shell Trader"]}},
    {"id": X + "adv_nightmare_wyrm_moot", "pack": "beyond", "region": DC, "difficulty": 8, "walk": 26, "nightmare": True,
     "name": "Nightmare: The Wyrm Moot",
     "description": "Once a century every clan flies to the Moot to choose a queen, and outsiders are fed to the wyrms. "
                    "Fight every clan's champion at full strength, all the way to the throne of fire.",
     "art": {"motif": "flame", "hue": 8}, "unlock": {"adventures_won": 6},
     "bosses": [(champ("durga"), "Durga at the Scale-Forge", "Mid-boss: the clans' smith armours her drakes as you watch."),
                (champ("kestrel"), "Kestrel of the High Winds", "Mid-boss: she strikes from above and is gone before you look up."),
                (champ("glimmerscale"), "Glimmerscale's Hoard Court", "Mid-boss: the hoard dragon buys every sword at the Moot."),
                (champ("vyrrith"), "Vyrrith, Seventh Skin", "Mid-boss: she has shed six skins. The seventh is the worst."),
                (champ("ysra"), "Ysra, Voice of the Moot", "Boss: the flame-caller speaks for every clan, and every clan answers.")],
     "secret": ({"powers": 10}, champ("thorvaxis"), "Thorvaxis Unbound",
                "Secret boss: the mountain wyrm has woken for the Moot, and he is hungry.", "base:secret_ember_court"),
     "names": {
         "enc": [("Moot Gate", "Outsiders are not welcome."), ("Clan Camps", "Every camp is spoiling for a fight."),
                 ("Feast Pits", "The feast is roasting. So are you."), ("Challenge Ring", "Win, or be eaten."),
                 ("Hoard Tents", "The clans brought their gold, and their guards."), ("Banner Field", "A hundred banners, a hundred grudges."),
                 ("Ash Arena", "The crowd is made of dragons."), ("Wyrm Stables", "The wyrms are restless."),
                 ("Ember Road", "The road glows red."), ("Skull Pillars", "Old queens, watching.")],
         "elite": [("The Queen's Wing", "Elite: the queen's own riders."), ("The Moot Judges", "Elite: they judge with fire."),
                   ("The Wyrm Handlers", "Elite: they hold the leashes, for now."), ("The Ashborn Riders", "Elite: born in the ash, raised in the air.")],
         "healer": ["Ember Spring", "Sky Shelter", "Clan Hospice", "Cooling Pool"], "shop": ["Moot Bazaar", "Hoard Broker", "Rider's Market"],
         "item": ["Master Scale-Smith", "Moot Armoury"], "power": ["Wyrm Altar", "Fire of Choosing"],
         "treasure": ["Fallen Hoard", "Queen's Tribute"], "relic": ["Moot Treasury", "Hall of Queens"], "upgrade": ["Champion's Ring"],
         "removal": ["The Pyre"], "gold": ["Tribute Pile"]}},
    # ----- The Hollow Carnival -----
    {"id": X + "adv_carnival_matinee", "pack": "beyond", "region": HC, "difficulty": 3, "walk": 17, "deck_line": 0.9, "fixed_enemies": True,
     "name": "The Afternoon Matinee",
     "description": "Before the midnight show comes the matinee, and by daylight the carnival is almost friendly. Almost. "
                    "Win the games, dodge the acrobats and see the menagerie.",
     "art": {"motif": "lantern", "hue": 40}, "unlock": {"adventures_won": 2},
     "bosses": [(champ("tilda"), "Tilda the Tumbler", "Mid-boss: the smallest acrobat bounces off everything, you included."),
                (champ("moxie"), "Moxie and the Balloons", "Mid-boss: every balloon she twists comes back for more."),
                (champ("barnaby"), "Barnaby and the Menagerie", "Boss: the beast keeper opens every cage at once.")],
     "secret": ({"wins": 5}, champ("zell"), "Madame Zell's Last Reading",
                "Secret boss: the fortune teller has already read how this ends.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Popcorn Cart", "The popcorn is fighting back."), ("Coconut Shy", "They throw the coconuts at you."),
                 ("Petting Pen", "The goats are not friendly."), ("Kite Field", "Kites with hooks on the tails."),
                 ("Bumper Carts", "Nobody here drives carefully."), ("Lemonade Stand", "Sour, and sharp."),
                 ("Duck Pond", "Hook a duck, win a fight."), ("Bandstand", "The band plays faster when you lose.")],
         "elite": [("The Junior Acrobats", "Elite: tomorrow's stars, today's trouble."), ("The Balloon Brigade", "Elite: pop one and two more appear."),
                   ("The Clown Car", "Elite: how many fit in there?")],
         "healer": ["Shade Tent", "Ice Cream Stand", "Picnic Blanket"], "shop": ["Toy Stall", "Prize Counter", "Sweet Shop"],
         "item": ["Costume Rack", "Prop Wagon"], "power": ["Wishing Well", "Fortune Machine"],
         "treasure": ["Dropped Purse", "Prize Bin"], "relic": ["Curio Cabinet", "Strongman's Trophy"], "upgrade": ["Practice Tent"],
         "removal": ["Bonfire"], "gold": ["Ticket Stub Jar"]}},
    {"id": X + "adv_nightmare_last_show", "pack": "beyond", "deck_line": 1.04, "region": HC, "difficulty": 8, "walk": 26, "nightmare": True,
     "name": "Nightmare: The Show That Never Ends",
     "description": "Nobody who stays past midnight leaves the Hollow Carnival. The gates are locked, the lights are red, "
                    "and the whole troupe is performing one last act, just for you.",
     "art": {"motif": "spiral", "hue": 340}, "unlock": {"adventures_won": 6},
     "bosses": [(champ("gutterlamp"), "Gutterlamp the Fire-Eater", "Mid-boss: he swallows your spells and spits them back as fire."),
                (champ("zell"), "Madame Zell", "Mid-boss: the cards say you lose. She makes sure of it."),
                (champ("vesper"), "Vesper at the Knife Wheel", "Mid-boss: this time the wheel spins for you."),
                (champ("barnaby"), "Barnaby's Night Menagerie", "Mid-boss: after dark the beasts are hungrier."),
                (champ("calliope"), "Calliope, the Last Verse", "Boss: when the steam organ plays her lullaby, nobody wakes again.")],
     "secret": ({"powers": 10}, champ("corvo"), "The Ringmaster's Encore",
                "Secret boss: Corvo Lurch takes one more bow, and the ring closes behind you.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Locked Gate", "The way out is shut."), ("Red-Lit Midway", "Every bulb is the colour of blood."),
                 ("Tunnel of Love", "Something rows behind you."), ("Funhouse", "The floor tilts the wrong way."),
                 ("Ghost Train", "The ghosts are staff."), ("Knife Alley", "Mind the blades on the walls."),
                 ("Mirror Maze", "Your reflections disagree with you."), ("Lion Cage Row", "The cages are empty."),
                 ("Cotton-Candy Fog", "Sweet, thick, and full of hands."), ("Big Top Stands", "The audience gets involved.")],
         "elite": [("The Sleepwalking Troupe", "Elite: they perform with their eyes shut."), ("The Knife Throwers' Guild", "Elite: they never miss twice."),
                   ("The Tin Army", "Elite: wound up and marching."), ("The Night Menagerie", "Elite: the beasts are loose.")],
         "healer": ["Medicine Wagon", "Caravan Stove", "Quiet Hayloft", "Lantern Tent"],
         "shop": ["Midnight Peddler", "Prize Booth of Bones", "Pawn Wagon"],
         "item": ["Prop Maker", "Clockmaker's Wagon"], "power": ["Wheel of Fate", "Crystal Ball"],
         "treasure": ["Ringmaster's Safe", "Lost Prizes"], "relic": ["Wagon of Wonders", "Curiosity Tent"], "upgrade": ["Rehearsal Ring"],
         "removal": ["Fire Pit"], "gold": ["Coin Pusher"]}},
    # ----- Neon Verge -----
    {"id": X + "adv_neon_night_market", "pack": "beyond", "region": NV, "difficulty": 3, "walk": 17, "deck_line": 0.9, "fixed_enemies": True,
     "name": "Night Market Run",
     "description": "A courier job through the night market: one parcel, no questions, across three gang territories. "
                    "Somebody wants that parcel more than you do.",
     "art": {"motif": "eye", "hue": 190}, "unlock": {"adventures_won": 2},
     "bosses": [(champ("ozzie"), "Ozzie Pell", "Mid-boss: a street racer who never lets anyone pass."),
                (champ("juno"), "Juno Kessler", "Mid-boss: the market's favourite idol, and her fans are everywhere."),
                (champ("ines"), "Ines Tamura", "Boss: the fixer who hired you, and who never meant to pay.")],
     "secret": ({"wins": 5}, champ("lumen"), "Lumen Rae, Live",
                "Secret boss: the city's brightest streamer wants your fight on her channel.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Ramen Stalls", "The cook throws knives."), ("Holo-Arcade", "The high score is yours to beat."),
                 ("Scooter Lane", "Watch the lane."), ("Parcel Lockers", "Somebody is waiting at yours."),
                 ("Karaoke Box", "Loud, and looking for trouble."), ("Rooftop Antennae", "The roof is wired."),
                 ("Flood Tunnel", "Ankle-deep and full of rats."), ("Pachinko Hall", "Ten thousand silver balls, all falling.")],
         "elite": [("The Delivery Drones", "Elite: they deliver pain."), ("The Night Shift", "Elite: security on overtime."),
                   ("The Street Idols", "Elite: their fans fight for them.")],
         "healer": ["Clinic Booth", "Tea Vending Machine", "Laundromat"], "shop": ["Night Stalls", "Repair Kiosk", "Junk Dealer"],
         "item": ["Mod Shop", "Chrome Kiosk"], "power": ["Shrine Terminal", "Lucky Cat Statue"],
         "treasure": ["Lost Parcel", "Dead Drop"], "relic": ["Collector's Locker", "Pawn Vault"], "upgrade": ["Training Sim"],
         "removal": ["Shredder Bin"], "gold": ["Cred Stick"]}},
    {"id": X + "adv_nightmare_system_crash", "pack": "beyond", "deck_line": 1.04, "region": NV, "difficulty": 8, "walk": 26, "nightmare": True,
     "name": "Nightmare: System Crash",
     "description": "The city's mainframe has woken up, and it does not like people. Every screen, drone and door answers to it now. "
                    "Cut your way to the core before it locks the city for good.",
     "art": {"motif": "spiral", "hue": 310}, "unlock": {"adventures_won": 6},
     "bosses": [(champ("sev"), "Sev Arkady, Patient Zero", "Mid-boss: the hacker whose virus started all this."),
                (champ("halden"), "Halden Crane's Product Line", "Mid-boss: every robot he sells is now the mainframe's."),
                (champ("lumen"), "Lumen Rae, Trending", "Mid-boss: the whole city is watching her stream your defeat."),
                (champ("kaz"), "Kaz Moreno, No Brakes", "Mid-boss: the getaway driver has nowhere left to run, so he runs you down."),
                (champ("nyx"), "Nyx-7, Every Copy at Once", "Boss: the mainframe's favourite program, and all her copies.")],
     "secret": ({"powers": 10}, champ("warden"), "Warden-77, Override",
                "Secret boss: the security mech has been given new orders: you.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Blackout Block", "The lights went out, the drones did not."), ("Rogue Traffic", "The cars drive themselves now."),
                 ("Drone Nest", "The sky is buzzing."), ("Firewall Gate", "Access denied."), ("Dead Mall", "The mannequins moved."),
                 ("Server Farm", "Rows of humming towers."), ("Elevator Shaft", "Going up, with company."),
                 ("Billboard Tower", "The adverts are watching."), ("Data Sewer", "Cables like roots."), ("Coolant Lake", "Cold, blue and guarded.")],
         "elite": [("The Rogue Mechs", "Elite: factory robots off their leash."), ("The Possessed Crowd", "Elite: their implants obey the mainframe."),
                   ("The Daemon Pack", "Elite: hunting programs with teeth."), ("The Clean-Up Crew", "Elite: they erase witnesses.")],
         "healer": ["Backup Generator", "Hidden Clinic", "Offline Bunker", "Rooftop Rain"],
         "shop": ["Analog Trader", "Ration Market", "Smuggler's Van"],
         "item": ["Ripperdoc", "Hardware Den"], "power": ["Air-Gapped Shrine", "Old Server"],
         "treasure": ["Corporate Safe", "Abandoned Van"], "relic": ["Archive Vault", "Founder's Office"], "upgrade": ["Sim Pod"],
         "removal": ["Data Shredder"], "gold": ["Crypto Cache"]}},
    # ----- The Worldspine -----
    {"id": X + "adv_spine_foothills", "pack": "beyond", "region": WS, "difficulty": 3, "walk": 17, "deck_line": 0.9, "fixed_enemies": True,
     "name": "The Foothill Trek",
     "description": "The trail up the Worldspine starts gently, through hill villages built on sleeping titans. "
                    "Mind your step: the hills have a habit of standing up.",
     "art": {"motif": "horns", "hue": 110}, "unlock": {"adventures_won": 2},
     "bosses": [(champ("hrafa"), "Hrafa Stormstride", "Mid-boss: a storm giant who outruns the weather."),
                (champ("tiko"), "Tiko", "Mid-boss: the smallest titan wants to prove it is the biggest."),
                (champ("brunhar"), "Brunhar Ironhoof", "Boss: the herd lord of the foothills charges anything that moves.")],
     "secret": ({"wins": 5}, champ("grenna"), "Grenna Splitstone's Quarry",
                "Secret boss: the stone-splitter has carved a colossus out of the hill.", "base:secret_thorn_regent"),
     "names": {
         "enc": [("Goat Path", "The goats are bigger up here."), ("Terrace Farms", "The farmers throw rocks."),
                 ("Mossy Bridge", "The bridge is breathing."), ("Boulder Field", "Some of the boulders have eyes."),
                 ("Herders' Camp", "They do not like strangers near the herd."), ("Cave Mouth", "Warm air from inside."),
                 ("Pine Gully", "The pines step aside."), ("Hot Springs Road", "Steam, and something in it.")],
         "elite": [("The Herd Guard", "Elite: the herd's oldest bulls."), ("The Stone Throwers", "Elite: they never run out of mountain."),
                   ("The Young Titans", "Elite: small for titans. Huge for you.")],
         "healer": ["Shepherd's Hut", "Warm Pool", "Mountain Inn"], "shop": ["Hill Market", "Herder's Trade", "Tinker's Cart"],
         "item": ["Bone Carver", "Stone Smith"], "power": ["Cairn of Wishes", "Old Totem"],
         "treasure": ["Rockfall Cache", "Bird's Hoard"], "relic": ["Hill Shrine", "Giant's Footprint"], "upgrade": ["Climbing School"],
         "removal": ["Chasm"], "gold": ["Ore Seam"]}},
    {"id": X + "adv_nightmare_titan_wake", "pack": "beyond", "deck_line": 1.04, "extra_nexus": 4, "region": WS, "difficulty": 8, "walk": 26, "nightmare": True,
     "name": "Nightmare: When the Mountains Walk",
     "description": "The Worldspine is waking all at once. Titans walk, peaks fall and the sky cracks with thunder. "
                    "Climb the moving mountain to its heart before it shakes the world apart.",
     "art": {"motif": "horns", "hue": 20}, "unlock": {"adventures_won": 6},
     "bosses": [(champ("grenna"), "Grenna Splitstone", "Mid-boss: she splits the mountain, and the pieces fight for her."),
                (champ("vellka"), "Vellka Stonewright", "Mid-boss: her colossus is nearly finished. Nearly."),
                (champ("ragna"), "Ragna Hornbreaker", "Mid-boss: the giant throws whole peaks now."),
                (champ("gaurok"), "Gaurok the Roaring Peak", "Mid-boss: the volcano titan roars, and the whole range answers."),
                (champ("kethra"), "Kethra, Caller of the Spine", "Boss: she called the titans awake, and she means to ride the biggest.")],
     "secret": ({"powers": 10}, champ("ommu"), "Ommu Awake",
                "Secret boss: the mountain itself, fully awake and very angry.", "base:secret_old_tide"),
     "names": {
         "enc": [("Falling Scree", "The slope is coming down."), ("Thunder Ridge", "Lightning strikes twice here."),
                 ("Titan Path", "Footprints the size of lakes."), ("Broken Village", "The hill it stood on walked away."),
                 ("Cracked Glacier", "Ice and giants."), ("Storm Plateau", "The wind throws you."),
                 ("Ribcage Pass", "The road runs through a titan's bones."), ("Lava Steps", "Hot, and climbing."),
                 ("Shaking Forest", "The trees are falling up."), ("Heart Cave", "You can hear it beating.")],
         "elite": [("The Woken Herd", "Elite: titans that woke angry."), ("The Peak Breakers", "Elite: giants with hammers the size of houses."),
                   ("The Storm Callers", "Elite: they ride the thunder down."), ("The Titan Guard", "Elite: they guard the mountain's heart.")],
         "healer": ["Cliff Shelter", "Hot Pool", "Giant's Hearth", "Quiet Cave"],
         "shop": ["Refugee Market", "Herder's Caravan", "Stone Trader"],
         "item": ["Bone Carver", "Titan Smith"], "power": ["Thunder Stone", "Old Totem"],
         "treasure": ["Titan's Tooth", "Avalanche Cache"], "relic": ["Shrine of the Spine", "Giant's Barrow"], "upgrade": ["Climbing School"],
         "removal": ["Bottomless Chasm"], "gold": ["Ore Seam"]}},
]

# Painted picture for each adventure (tile + map background), in the set's style.
ART_PROMPTS = {
    X + "adv_drake_hatching": "a sunlit volcanic cliffside nursery of dragon nests carved into the rock, glowing eggs in warm nests, "
                              "young drakes on ledges, rope ladders and clan banners, a gentle orange sky",
    X + "adv_nightmare_wyrm_moot": "a vast volcanic arena on a mountain top at night, a throne of black rock and fire, hundreds of "
                                   "clan banners, great wyrms coiled around the rim, lava light from below, menacing red sky",
    X + "adv_carnival_matinee": "a carnival in bright afternoon light, striped tents and game booths, bunting, a small menagerie of "
                                "cages, a carousel and balloons, slightly eerie long shadows on the grass",
    X + "adv_nightmare_last_show": "a carnival at midnight lit in blood-red bulbs, a locked iron gate in front, a big top glowing red, "
                                   "a steam organ with pipes, fog over an empty midway, sinister and dreamlike",
    X + "adv_neon_night_market": "a crowded night market under elevated train tracks in a rainy cyberpunk city, food stalls with "
                                 "steam, paper lanterns mixed with cyan neon signs, puddles reflecting light",
    X + "adv_nightmare_system_crash": "a cyberpunk megacity in a blackout, only red warning lights and screens glowing with the same "
                                      "glitching eye symbol, drones swarming between towers, a giant server core tower in the middle",
    X + "adv_spine_foothills": "green foothills and terraced farms on the back of an enormous sleeping titan, villages of stone huts, "
                               "goat paths, a huge mountain range shaped like a spine on the horizon, soft morning light",
    X + "adv_nightmare_titan_wake": "colossal stone titans rising from a mountain range during a thunderstorm, peaks crumbling, "
                                    "lightning, rivers of lava, a tiny path climbing towards a glowing heart inside the mountain",
}


def set_of(adv_id):
    return [s for s in ADVENTURES if s["id"] == adv_id][0]["region"]


def all_powers():
    out = []
    for region, s in SETS.items():
        out += list(s["mid"].values()) + list(s["elite"]) + list(s["elite_low"]) + [f[6] for f in s["foes"]]
    out += list(FINALS.values()) + list(OMENS.values())
    return out


def finish(adv, spec):
    """Swaps the shared base miniboss/elite powers for the set's own: each mid-boss gets its champion's power, each
    elite stop (and the hidden trail's guard) one of the set's three elite powers."""
    s = SETS[spec["region"]]
    by_name = {b[1]: b[0] for b in spec["bosses"][:-1]}
    elites = s["elite"] if spec.get("nightmare") else s["elite_low"]
    i = 0
    for n in adv["nodes"]:
        e = n.get("enemy")
        if not isinstance(e, dict):
            continue
        if n["type"] == "boss" and n["next"] and n["name"] in by_name:
            key = by_name[n["name"]][len(X + "champ_"):]
            e["powers"] = [s["mid"][key]["id"]]
        elif n["type"] == "elite":
            keep = [p for p in e.get("powers", []) if not p.startswith("base:elite_")]
            e["powers"] = [elites[i % len(elites)]["id"]] + keep
            i += 1
    if spec.get("extra_nexus"):
        adv["mutators"]["enemy_nexus"] = int(adv["mutators"].get("enemy_nexus", 0)) + spec["extra_nexus"]
    if spec["id"] in OMENS:
        adv["mutators"]["enemy_powers"] = adv["mutators"]["enemy_powers"] + [OMENS[spec["id"]]["id"]]
    if spec.get("fixed_enemies"):
        # The sets' rolled foes are built at the enemy deck line; a first look at the set meets its gentler lists.
        for n in adv["nodes"]:
            if n["type"] in ("encounter", "elite") and isinstance(n.get("enemy"), dict):
                n["enemy"]["fixed"] = True
    return adv


def build_foes():
    """The new set foes, decks built from each set's cards like tools/foes_packs.py."""
    import foes_packs as FP
    foes = []
    worst = 0.0
    for region, s in SETS.items():
        g = {"pack": "beyond", "region": region}
        pool = FP.group_pool(g)
        rnd = random.Random("set_adventures2:" + region)
        for (tier, key, name, desc, arche, personality, power) in s["foes"]:
            cards = FP.build_deck(pool, s["spells"], tier, rnd)
            worst = max(worst, FP.cc.deck_ratio(FP.DB, FP.SC, cards))
            foes.append({"id": X + "foe_" + key, "name": name, "archetype": arche, "style": s["style"], "description": desc,
                         "tiers": FP.TIERS[tier], "stops": FP.STOPS[tier], "personality": personality,
                         "powers": [power["id"]], "cards": cards, "regions": [region]})
    print("new set foes: %d, highest deck ratio %.3f (line %.3f)" % (len(foes), worst, FP.cc.ENEMY_DECK_MAX))
    return foes


def write(path, kind, entries):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"schema_version": 1, kind: entries}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


# What each power's icon shows (a set's own look in its themed_looks file, like the drakes' power looks).
ICON = {
    # The Drake Clans
    "nightmare_moot_fires": "a ring of bonfires around a dragon skull at night",
    "nightmare_show_goes_on": "a tattered circus poster peeling under a red bulb",
    "nightmare_total_control": "a red glitching eye on every screen of a monitor wall",
    "nightmare_ground_shakes": "a cracked mountain trembling with falling rocks",
    "miniboss_snatch_and_run": "a clawed thief's hand snatching a gold coin from a dragon hoard, wings blurring away",
    "miniboss_cinders_spark": "a tiny red dragon spitting a single fierce spark",
    "miniboss_scale_forged": "a glowing dragon scale on an anvil under a hammer",
    "miniboss_high_winds": "a rider diving from a storm of wind on a swift drake",
    "miniboss_hoard_court": "a dragon coiled on a mountain of gold coins wearing a crown",
    "miniboss_seventh_skin": "a dragon crawling out of a shed husk of old scales",
    "elite_clan_banner": "a ragged clan war banner with a dragon crest planted in rock",
    "elite_lance_drill": "a row of dragon-rider lances lowered for a charge",
    "elite_brood_warmth": "a cracked glowing dragon egg cradled in embers",
    "foe_smoke_riders": "dragon riders bursting out of a black smoke cloud",
    "foe_moot_champions": "crossed clan banners above a ring of fire",
    "boss_mother_of_broods": "a huge mother dragon wrapped around a clutch of glowing eggs",
    "boss_voice_of_the_moot": "a dragon queen's horned crown of fire above a roaring flame",
    # The Hollow Carnival
    "miniboss_bounce_back": "a tiny acrobat bouncing high off a drum",
    "miniboss_balloon_bouquet": "a bunch of grinning paper balloons on strings",
    "miniboss_fire_swallow": "a sword of fire sliding into a fire-eater's open mouth",
    "miniboss_bad_fortune": "a tarot card of a falling tower held in gloved fingers",
    "miniboss_knife_wheel": "a spinning target wheel with knives stuck in it",
    "miniboss_feeding_time": "a meat bone tossed into an open cage with glowing eyes",
    "elite_house_lights": "a spotlight beam on an empty circus ring",
    "elite_curtain_call": "red velvet curtains closing over a dark stage",
    "elite_roar_of_the_crowd": "a sea of shadowy hands cheering from circus stands",
    "foe_fire_eaters": "a burning torch and a bottle of lamp oil",
    "foe_clockwork_band": "a tin soldier drummer with a wind-up key",
    "boss_open_the_cages": "a ring of keys hanging from an open menagerie cage",
    "boss_endless_lullaby": "a steam organ's pipes breathing pale sleeping smoke under a crescent moon",
    "elite_nest_guard": "a drake curled protectively around a nest of eggs on a cliff",
    "elite_riders_whistle": "a carved bone whistle on a leather cord with a drake silhouette",
    "elite_warm_up_act": "a juggler's clubs spinning in a warm spotlight",
    "elite_free_popcorn": "a striped paper bag overflowing with popcorn",
    "elite_lookout": "a neon-lit periscope camera on a rainy rooftop",
    "elite_quick_fix": "a roll of glowing repair tape and a soldering iron",
    "elite_hill_shepherd": "a shepherd's crook planted on a grassy titan's shoulder",
    "elite_rolling_stones": "boulders rolling down a steep slope",
    # Neon Verge
    "miniboss_nitro_boost": "a glowing blue nitro canister strapped to a street bike exhaust",
    "miniboss_fan_club": "glow sticks waving in a crowd under a hologram idol",
    "miniboss_patient_zero": "a glitching green virus symbol on a cracked screen",
    "miniboss_product_launch": "a small delivery robot rolling out of a shipping crate",
    "miniboss_going_viral": "a phone screen exploding with heart icons and view counters",
    "miniboss_no_brakes": "a getaway car's headlights tearing through rain",
    "elite_sentry_grid": "a grid of glowing red security camera eyes on a dark wall",
    "elite_chrome_rush": "a chrome cybernetic arm crackling with overcharge",
    "elite_firewall": "a wall of burning hexagon code",
    "foe_rooftop_snipers": "a red laser dot on a rain-soaked wall",
    "foe_rogue_mainframe": "a red mechanical eye in a server tower",
    "boss_fixers_cut": "a stack of credit chips and a silenced pistol on a table",
    "boss_every_copy_at_once": "a row of identical android faces fading into one",
    # The Worldspine
    "miniboss_storm_stride": "a giant's footprint full of lightning",
    "miniboss_growing_up": "a small stone titan stretching taller beside its own shadow",
    "miniboss_split_the_stone": "a boulder splitting into sharp shards",
    "miniboss_unfinished_colossus": "a half-carved stone colossus in scaffolding",
    "miniboss_hurl_the_mountain": "a mountain peak hurled through the sky",
    "miniboss_volcanic_roar": "a volcano-headed titan roaring fire",
    "elite_footfall_drums": "a huge stone foot cracking the ground with shockwaves",
    "elite_sleeping_hills": "a hill with a sleeping titan's face in the rock",
    "elite_herd_charge": "a stampede of horned mountain beasts",
    "foe_thunder_herders": "horned storm goats leaping over a lightning bolt",
    "foe_quarry_giants": "a giant's stone hammer resting on cut rock",
    "boss_herd_lords_charge": "a massive iron-horned bull lowering its head to charge",
    "boss_spine_awakens": "a glowing heart of stone beating inside a mountain",
}


def write_looks():
    """Power icon looks in each set's themed_looks file (make_art_list.py turns them into prompts)."""
    for region, name in LOOKS.items():
        path = ROOT / "tools/art/themed_looks" / (name + ".json")
        text = path.read_text(encoding="utf-8")
        indent = len(text.split("\n")[1]) - len(text.split("\n")[1].lstrip(" "))
        d = json.loads(text)
        s = SETS[region]
        mine = list(s["mid"].values()) + list(s["elite"]) + list(s["elite_low"]) + [f[6] for f in s["foes"]]
        mine += [p for aid, p in FINALS.items() if set_of(aid) == region]
        mine += [p for aid, p in OMENS.items() if set_of(aid) == region]
        for p in mine:
            d.setdefault("powers", {})[p["id"][len(X):]] = ICON[p["id"][len(X):]] + ", an enemy emblem, sinister and menacing"
        path.write_text(json.dumps(d, indent=indent, ensure_ascii=False) + ("\n" if text.endswith("\n") else ""), encoding="utf-8")


def write_art_list():
    path = ROOT / "tools/art/art_list/set_adventures2.csv"
    neg = "text, letters, words, numbers, watermark, signature, logo, frame, border, people in the foreground, user interface"
    tail = (", wide environment background for a card game screen, no characters in the foreground, quiet darker open area "
            "in the centre with the detail towards the edges and horizon, rich painted dark fantasy illustration, digital oil "
            "painting, dramatic atmospheric light, deep shadows, visible brushwork, cinematic, high detail, no text")
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["category", "what", "id", "name", "file", "size", "shown_as", "prompt", "negative", "pack"])
        for spec in ADVENTURES:
            fid = spec["id"].replace(":", "--")
            w.writerow(["backgrounds", "background", fid, spec["name"], "backgrounds/%s.jpg" % fid, "1536x1024",
                        "adventure tile and map background", ART_PROMPTS[spec["id"]] + tail, neg, "beyond"])


class Builder(PA.PackBuilder):
    """pack_adventures' builder; a spec's "foe_champions" picks whose lists its battles play (gentler decks first)."""

    def __init__(self, spec, events, lists):
        super().__init__(spec, events, lists)
        if spec.get("foe_champions"):
            self.foes = [champ(k) for k in spec["foe_champions"]]


def main():
    PA.PackBuilder = Builder
    for aid, p in FINALS.items():
        PA.BOSS_POWERS[aid] = p
    lists = PA.Lists()
    template = PA.template_adventure()
    events = PA.AL.library_events()
    trs = PA.traders()
    advs = []
    for i, spec in enumerate(ADVENTURES):
        adv = finish(PA.make(spec, lists, template, events, trs[(i * 5 + 2) % len(trs)]), spec)
        worst = max(lists.check(n["enemy"]["cards"]) for n in adv["nodes"] if "cards" in n.get("enemy", {}))
        print("%-38s %2d stars, %2d stops on a walk, %2d on the map, worst enemy list %.3f" % (
            spec["id"], spec["difficulty"], PA.AL.walk_length(adv), len(adv["nodes"]), worst))
        advs.append(adv)
    ids = [p["id"] for p in all_powers()]
    assert len(ids) == len(set(ids)), "duplicate power ids"
    write(OUT / "adventures" / "set_adventures2.json", "adventures", advs)
    write(OUT / "powers" / "set_adventures2.json", "powers", all_powers())
    write(OUT / "foes" / "set_adventures2.json", "foes", build_foes())
    write_looks()
    write_art_list()
    print("powers: %d" % len(ids))


if __name__ == "__main__":
    if "--art" in sys.argv:
        PA.ADVENTURES = ADVENTURES
        PA.place_art()
    else:
        main()
