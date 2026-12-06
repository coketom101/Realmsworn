#!/usr/bin/env python3
"""Foes batch 1 (Thomas, 2026-12-06: "Enemies will require powers and more encounters with different deck styles and
archetypes; it is currently too easy to go through a Nightmare with any champion").

Writes
  content/base/foes/foes_batch1.json        90 archetype foes: 15 archetypes x (3 encounter tiers, 2 elites, 1 Nightmare elite)
  content/base/powers/foe_powers1.json      their 90 powers (6 per archetype), weight 0 (never offered to players)
  content/base/powers/node_effects3.json    20 more enemy effects for battle stops, 10 of them Nightmare-only

Every foe deck is built here from the base general cards that fit its archetype (filters in ARCHETYPES), with a mana
curve per tier, and kept at or under card_curve.ENEMY_DECK_MAX (enemy cards stay a little weaker than the player's:
the strength comes from the archetype's plan and its powers). Names and texts are original.

Tune here and re-run (the script rewrites its own three files): python tools/foes_batch1.py
Then: python tools/card_wording.py --check, python tools/validate_content.py, and the sims in tools/foe_sim.gd.
"""
import json
import os
import random
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import card_curve as cc  # noqa: E402

FOES_OUT = os.path.join(ROOT, "content/base/foes/foes_batch1.json")
POWERS_OUT = os.path.join(ROOT, "content/base/powers/foe_powers1.json")
EFFECTS_OUT = os.path.join(ROOT, "content/base/powers/node_effects3.json")

DECK_SIZE = 24
DECK_LIMIT = cc.ENEMY_DECK_MAX - 0.005
# Adventure difficulty ranges per tier (a Nightmare counts as its difficulty + 3, see src/adventure/foes.gd).
TIERS = {"I": [1, 4], "II": [3, 7], "III": [6, 13], "eII": [2, 7], "eIII": [6, 13], "N": [10, 13]}
STOPS = {"I": ["encounter"], "II": ["encounter"], "III": ["encounter"], "eII": ["elite"], "eIII": ["elite"], "N": ["elite"]}
# Highest card cost per tier and how many of the 24 cards cost 5 or more.
MAX_COST = {"I": 4, "II": 6, "III": 8, "eII": 6, "eIII": 8, "N": 9}
TOP_END = {"I": 0, "II": 4, "III": 6, "eII": 5, "eIII": 7, "N": 8}


# ---------- effect helpers ----------
def rs(*effects, **kw):
    return dict(trigger="round_start", effects=list(effects), **kw)


def on(trigger, *effects, **kw):
    return dict(trigger=trigger, effects=list(effects), **kw)


def summon(card, count=1):
    e = {"op": "summon", "card": "base:" + card}
    if count != 1:
        e["count"] = count
    return e


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def dmg(target, amount):
    return {"op": "damage", "target": target, "amount": amount}


def heal(target, amount):
    return {"op": "heal", "target": target, "amount": amount}


def gems(n):
    return {"op": "gain_gem", "amount": n}


GAME_START = "game_start"

# ---------- archetypes ----------
# Each archetype: card filter, regions it belongs to (adventures of that region meet it more), AI personality,
# spells in a 24-card deck, foe names per tier and its six powers.
# Power tuple: (tier, id suffix, name, rarity, text, abilities)


def has(c, *keys):
    o = OPS[c["id"]] | set(c.get("keywords", []))
    return any(k in o for k in keys)


ARCHETYPES = {
    "horde": {
        "fit": lambda c: (c["type"] == "unit" and c["cost"] <= 3 and has(c, "muster", "warcry", "brood", "scout", "summon", "rally", "T:ally_summoned"))
                          or (c["type"] == "spell" and has(c, "summon", "rally")) or (c["type"] == "unit" and c["cost"] <= 2),
        "regions": ["Thornwild", "Iron Dominion"], "personality": "aggressive", "spells": 5,
        "names": {"I": ("Hedge Rabble", "A ragged crowd that never stops coming."),
                  "II": ("Warren Swarm", "Burrows empty into the field, a dozen at a time."),
                  "III": ("The Endless Muster", "Drums call another rank forward every round."),
                  "eII": ("Broodmother's Guard", "Elite. A brooding mother and all her young."),
                  "eIII": ("Swarm Tyrant", "Elite. Each new body arrives stronger than the last."),
                  "N": ("The Teeming Dark", "Nightmare elite. The field fills faster than you can clear it.")},
        "powers": [
            ("I", "rabble_call", "Rabble Call", "common", "Round Start: Summon a Bramble Shrew.",
             [rs(summon("bramble_shrew"))]),
            ("II", "warren_horns", "Warren Horns", "rare", "Round Start: Summon a Raw Levy and a Bramble Shrew.",
             [rs(summon("raw_levy"), summon("bramble_shrew"))]),
            ("III", "endless_muster", "Endless Muster", "epic",
             "Round Start: Summon two Raw Levies, then grant all allies +1|+0 this round.",
             [rs(summon("raw_levy", 2), buff("all_allies", 1, 0, "round"))]),
            ("eII", "brood_blessing", "Brood Blessing", "rare", "When you summon an ally, grant it +1|+0.",
             [on("ally_summoned", buff("event_unit", 1, 0))]),
            ("eIII", "swarm_tyrant", "Tyrant of Swarms", "epic", "When you summon an ally, grant it +1|+1.",
             [on("ally_summoned", buff("event_unit", 1, 1))]),
            ("N", "teeming_dark", "The Teeming Dark", "legendary",
             "Round Start: Summon three Broodlings. When an ally dies, grant all allies +1|+0.",
             [rs(summon("broodling", 3)), on("ally_dies", buff("all_allies", 1, 0))]),
        ],
    },
    "frost": {
        "fit": lambda c: has(c, "frostbite", "stun", "K:frostbite", "T:enemy_frostbitten") or c.get("region") == "Frostmere",
        "regions": ["Frostmere"], "personality": "control", "spells": 8,
        "names": {"I": ("Rime Prowlers", "Wolves of the white waste, slow to tire."),
                  "II": ("Hoarfrost Coven", "Witches who breathe winter onto your front line."),
                  "III": ("Glacier Court", "The cold here is old, patient and cruel."),
                  "eII": ("Thrall Keeper", "Elite. Whatever freezes, it breaks."),
                  "eIII": ("Shatterfrost Matron", "Elite. Frozen things shatter at her touch."),
                  "N": ("The Long Night", "Nightmare elite. Nothing of yours moves freely here.")},
        "powers": [
            ("I", "biting_wind", "Biting Wind", "common", "Round Start: Frostbite a random enemy.",
             [rs({"op": "frostbite", "target": "random_enemy"})]),
            ("II", "hoarfrost_grip", "Hoarfrost Grip", "rare",
             "Round Start: Frostbite the strongest enemy and grant your weakest ally +0|+2.",
             [rs({"op": "frostbite", "target": "strongest_enemy"}, buff("weakest_ally", 0, 2))]),
            ("III", "deep_winter", "Deep Winter", "epic",
             "Round Start: Frostbite the strongest enemy and Stun a random enemy.",
             [rs({"op": "frostbite", "target": "strongest_enemy"}, {"op": "stun", "target": "random_enemy"})]),
            ("eII", "thrall_keeper", "Thrall Keeper", "rare", "When you Frostbite an enemy, deal 1 to it.",
             [on("enemy_frostbitten", dmg("event_unit", 1))]),
            ("eIII", "shatterfrost", "Shatterfrost", "epic",
             "When you Frostbite an enemy, deal 2 to it. Round Start: Frostbite the weakest enemy.",
             [on("enemy_frostbitten", dmg("event_unit", 2)), rs({"op": "frostbite", "target": "weakest_enemy"})]),
            ("N", "long_night", "The Long Night", "legendary",
             "Round Start: Frostbite all enemies. When you Frostbite an enemy, deal 1 to the enemy Nexus.",
             [rs({"op": "frostbite", "target": "all_enemies"}), on("enemy_frostbitten", dmg("enemy_nexus", 1))]),
        ],
    },
    "pyre": {
        "fit": lambda c: (c["type"] == "spell" and has(c, "damage")) or has(c, "ember") or c.get("region") == "Cinderholt",
        "regions": ["Cinderholt"], "personality": "aggressive", "spells": 10,
        "names": {"I": ("Ember Tossers", "Kiln hands who throw what they cannot sell."),
                  "II": ("Cinder Choir", "They sing, and the air catches fire."),
                  "III": ("Furnace Wardens", "Keepers of a fire that never goes out."),
                  "eII": ("Pyre Keeper", "Elite. Every spell it casts throws sparks."),
                  "eIII": ("Living Furnace", "Elite. A walking forge with a temper."),
                  "N": ("The World Kiln", "Nightmare elite. The whole field is the fire.")},
        "powers": [
            ("I", "ember_toss", "Ember Toss", "common", "Round Start: Deal 1 to a random enemy.",
             [rs(dmg("random_enemy", 1))]),
            ("II", "cinder_rain", "Cinder Rain", "rare", "Round Start: Deal 1 to the enemy Nexus and 1 to a random enemy.",
             [rs(dmg("enemy_nexus", 1), dmg("random_enemy", 1))]),
            ("III", "kiln_heart", "Kiln Heart", "epic",
             "Round Start: Deal 1 to all enemies. When you cast a spell, deal 1 to the enemy Nexus.",
             [rs(dmg("all_enemies", 1)), on("spell_cast", dmg("enemy_nexus", 1))]),
            ("eII", "pyre_keeper", "Pyre Keeper", "rare", "When you cast a spell, deal 1 to a random enemy.",
             [on("spell_cast", dmg("random_enemy", 1))]),
            ("eIII", "living_furnace", "Living Furnace", "epic",
             "When you cast a spell, deal 2 to a random enemy. Round Start: Gain 1 spell mana.",
             [on("spell_cast", dmg("random_enemy", 2)), rs({"op": "gain_spell_mana", "amount": 1})]),
            ("N", "world_kiln", "The World Kiln", "legendary",
             "Round Start: Deal 2 to all enemies and 2 to the enemy Nexus.",
             [rs(dmg("all_enemies", 2), dmg("enemy_nexus", 2))]),
        ],
    },
    "giants": {
        "fit": lambda c: (c["type"] == "unit" and (has(c, "overwhelm", "titanic", "formidable") or (c["cost"] >= 5 and c.get("power", 0) >= 5)))
                          or (c["type"] == "spell" and has(c, "buff", "gain_gem")),
        "regions": ["Thornwild", "Frostmere"], "personality": "midrange", "spells": 5,
        "names": {"I": ("Tall Folk", "Slow, heavy and very hard to stop."),
                  "II": ("Stonehide Herd", "A herd whose hides turn blades."),
                  "III": ("Titans of the Pass", "Giants who walk through the walls they meet."),
                  "eII": ("Earthshaker", "Elite. Its footsteps knock blockers aside."),
                  "eIII": ("Mountain Born", "Elite. It arrives early and keeps growing."),
                  "N": ("The Colossus Wakes", "Nightmare elite. Everything it summons is enormous.")},
        "powers": [
            ("I", "tall_stock", "Tall Stock", "common", "Round Start: Grant your strongest ally +1|+1.",
             [rs(buff("strongest_ally", 1, 1))]),
            ("II", "stone_hide", "Stone Hide", "rare", "When you summon an ally, grant it +0|+2.",
             [on("ally_summoned", buff("event_unit", 0, 2))]),
            ("III", "titans_stride", "Titan's Stride", "epic", "When you summon an ally, grant it +1|+2 and Overwhelm.",
             [on("ally_summoned", buff("event_unit", 1, 2), kw("event_unit", "overwhelm"))]),
            ("eII", "earthshaker", "Earthshaker", "rare", "When an ally attacks, grant it Overwhelm and +1|+0 this round.",
             [on("ally_attacks", kw("event_unit", "overwhelm", "round"), buff("event_unit", 1, 0, "round"))]),
            ("eIII", "mountain_born", "Mountain Born", "epic",
             "Game Start: Gain 2 mana gems. Round Start: Grant your strongest ally +2|+2.",
             [on(GAME_START, gems(2)), rs(buff("strongest_ally", 2, 2))]),
            ("N", "colossus_wakes", "The Colossus Wakes", "legendary",
             "Game Start: Gain 2 mana gems. When you summon an ally, grant it +2|+2 and Overwhelm.",
             [on(GAME_START, gems(2)), on("ally_summoned", buff("event_unit", 2, 2), kw("event_unit", "overwhelm"))]),
        ],
    },
    "raiders": {
        "fit": lambda c: has(c, "quick_attack", "scout", "pickpocket", "T:on_nexus_strike", "T:ally_strikes_nexus", "undertow")
                          or (c.get("region") == "Saltspire" and not has(c, "elusive")),
        "regions": ["Saltspire"], "personality": "aggressive", "spells": 5,
        "names": {"I": ("Reef Cutthroats", "They hit fast and laugh about it."),
                  "II": ("Plunder Crew", "Every hit on your Nexus fills their pockets."),
                  "III": ("Black Sail Raiders", "The fastest blades on the salt."),
                  "eII": ("Quartermaster", "Elite. Never short of fresh deckhands."),
                  "eIII": ("Dread Captain", "Elite. Her crew always strikes first."),
                  "N": ("Tide of Knives", "Nightmare elite. Each blow that lands calls the next.")},
        "powers": [
            ("I", "hit_and_run", "Hit and Run", "common", "Round Start: Grant your weakest ally Quick Attack this round.",
             [rs(kw("weakest_ally", "quick_attack", "round"))]),
            ("II", "plunder_fever", "Plunder Fever", "rare", "When an ally strikes the enemy Nexus, draw 1.",
             [on("ally_strikes_nexus", {"op": "draw", "amount": 1})]),
            ("III", "black_sails", "Black Sails", "epic",
             "When an ally attacks, grant it +1|+0 this round. When an ally strikes the enemy Nexus, draw 1.",
             [on("ally_attacks", buff("event_unit", 1, 0, "round")), on("ally_strikes_nexus", {"op": "draw", "amount": 1})]),
            ("eII", "quartermaster", "Quartermaster", "rare", "Round Start: Summon a Pit Cur.",
             [rs(summon("pit_cur"))]),
            ("eIII", "dread_captain", "Dread Captain", "epic",
             "When an ally attacks, grant it Quick Attack and +1|+0 this round.",
             [on("ally_attacks", kw("event_unit", "quick_attack", "round"), buff("event_unit", 1, 0, "round"))]),
            ("N", "tide_of_knives", "Tide of Knives", "legendary",
             "When an ally strikes the enemy Nexus, deal 1 to it again and grant all allies +1|+0.",
             [on("ally_strikes_nexus", dmg("enemy_nexus", 1), buff("all_allies", 1, 0))]),
        ],
    },
    "arcane": {
        "fit": lambda c: has(c, "T:spell_cast", "foresee", "spellbound", "attune", "gain_spell_mana", "copy_spell", "draw")
                          or c.get("region") == "Starweald" or (c["type"] == "spell" and has(c, "buff", "frostbite", "stun", "recall")),
        "regions": ["Starweald"], "personality": "control", "spells": 10,
        "names": {"I": ("Star Novices", "Apprentices with more spells than sense."),
                  "II": ("Echoing Cloister", "Every verse they read rings twice."),
                  "III": ("Starwoven Circle", "Mages who weave the sky into armour."),
                  "eII": ("Mirror Adept", "Elite. Its spells sting your Nexus."),
                  "eIII": ("Archmage of Seven Skies", "Elite. Each spell lifts its champion higher."),
                  "N": ("The Second Sky", "Nightmare elite. Every spell happens twice.")},
        "powers": [
            ("I", "spark_of_study", "Spark of Study", "common", "Round Start: Gain 1 spell mana.",
             [rs({"op": "gain_spell_mana", "amount": 1})]),
            ("II", "echoing_verse", "Echoing Verse", "rare", "When you cast a spell, grant your strongest ally +1|+1.",
             [on("spell_cast", buff("strongest_ally", 1, 1))]),
            ("III", "starwoven", "Starwoven", "epic",
             "Round Start: Gain 2 spell mana. When you cast a spell, grant all allies +1|+0 this round.",
             [rs({"op": "gain_spell_mana", "amount": 2}), on("spell_cast", buff("all_allies", 1, 0, "round"))]),
            ("eII", "mirror_adept", "Mirror Adept", "rare",
             "Round Start: Gain 1 spell mana. When you cast a spell, deal 1 to the enemy Nexus.",
             [rs({"op": "gain_spell_mana", "amount": 1}), on("spell_cast", dmg("enemy_nexus", 1))]),
            ("eIII", "archmage_will", "Archmage's Will", "epic", "When you cast a spell, grant your strongest ally +2|+2.",
             [on("spell_cast", buff("strongest_ally", 2, 2))]),
            ("N", "second_sky", "The Second Sky", "legendary",
             "When you cast a spell, cast a copy of it. Round Start: Gain 1 spell mana.",
             [on("spell_cast", {"op": "copy_spell"}), rs({"op": "gain_spell_mana", "amount": 1})]),
        ],
    },
    "grave": {
        "fit": lambda c: has(c, "last_breath", "revive", "ephemeral", "spirit", "deathless", "T:on_death", "T:ally_dies")
                          or c.get("region") == "Hollowfen",
        "regions": ["Hollowfen"], "personality": "midrange", "spells": 5,
        "names": {"I": ("Restless Bones", "They fall apart and stand back up."),
                  "II": ("Shallow Graves", "The fen gives back what you bury."),
                  "III": ("Cairn of Echoes", "The dead here do not stay down."),
                  "eII": ("Lantern of Souls", "Elite. Every death lights another wisp."),
                  "eIII": ("Gravecaller", "Elite. Each fallen ally bites your Nexus."),
                  "N": ("Night Without End", "Nightmare elite. Its army rises every dawn.")},
        "powers": [
            ("I", "restless_bones", "Restless Bones", "common", "When an ally dies, grant your strongest ally +1|+0.",
             [on("ally_dies", buff("strongest_ally", 1, 0))]),
            ("II", "shallow_graves", "Shallow Graves", "rare", "Round Start: Revive your most recently dead ally as Ephemeral.",
             [rs({"op": "revive", "count": 1, "ephemeral": True})]),
            ("III", "cairn_of_echoes", "Cairn of Echoes", "epic", "Round Start: Revive your most recently dead ally.",
             [rs({"op": "revive", "count": 1})]),
            ("eII", "lantern_of_souls", "Lantern of Souls", "rare", "When an ally dies, summon a Wisp.",
             [on("ally_dies", summon("wisp"))]),
            ("eIII", "gravecaller", "Gravecaller", "epic", "When an ally dies, deal 1 to the enemy Nexus and summon a Wisp.",
             [on("ally_dies", dmg("enemy_nexus", 1), summon("wisp"))]),
            ("N", "night_without_end", "Night Without End", "legendary",
             "Round Start: Revive your two most recently dead allies. When an ally dies, deal 1 to the enemy Nexus.",
             [rs({"op": "revive", "count": 2}), on("ally_dies", dmg("enemy_nexus", 1))]),
        ],
    },
    "blood": {
        "fit": lambda c: has(c, "lifesteal", "drain", "T:on_survive_damage", "T:ally_survives_damage", "fury", "brash")
                          or c.get("region") == "Crimson Reach",
        "regions": ["Crimson Reach"], "personality": "aggressive", "spells": 6,
        "names": {"I": ("Red Thirsters", "They drink from every wound they open."),
                  "II": ("Crimson Tithe", "They cut themselves to grow stronger."),
                  "III": ("Sanguine Court", "A court that feasts on pain, its own first."),
                  "eII": ("Hemomancer", "Elite. All of its servants feed it."),
                  "eIII": ("Blood Moon Duke", "Elite. Each attack drinks from your Nexus."),
                  "N": ("The Red Tide", "Nightmare elite. It drains you from the first round.")},
        "powers": [
            ("I", "red_thirst", "Red Thirst", "common", "Round Start: Grant your strongest ally Lifesteal.",
             [rs(kw("strongest_ally", "lifesteal"))]),
            ("II", "crimson_tithe", "Crimson Tithe", "rare", "When an ally survives damage, grant it +1|+0.",
             [on("ally_survives_damage", buff("event_unit", 1, 0))]),
            ("III", "sanguine_court", "Sanguine Court", "epic",
             "Round Start: Deal 1 to all allies. When an ally survives damage, grant it +1|+1.",
             [rs(dmg("all_allies", 1)), on("ally_survives_damage", buff("event_unit", 1, 1))]),
            ("eII", "hemomancer", "Hemomancer", "rare", "When you summon an ally, grant it Lifesteal.",
             [on("ally_summoned", kw("event_unit", "lifesteal"))]),
            ("eIII", "blood_moon", "Blood Moon", "epic", "When an ally attacks, drain 1 from the enemy Nexus.",
             [on("ally_attacks", {"op": "drain", "target": "enemy_nexus", "amount": 1})]),
            ("N", "red_tide", "The Red Tide", "legendary",
             "Round Start: Drain 2 from the enemy Nexus. When you summon an ally, grant it Lifesteal and +1|+0.",
             [rs({"op": "drain", "target": "enemy_nexus", "amount": 2}),
              on("ally_summoned", kw("event_unit", "lifesteal"), buff("event_unit", 1, 0))]),
        ],
    },
    "bastion": {
        "fit": lambda c: c["type"] in ("unit", "spell") and has(c, "tough", "barrier", "regeneration", "spellshield", "T:on_block",
                                                               "T:ally_blocks", "heal"),
        "regions": ["Iron Dominion"], "personality": "defensive", "spells": 6,
        "names": {"I": ("Shield Wall", "A line of shields that does not bend."),
                  "II": ("Iron Ranks", "Drilled soldiers who shrug off blows."),
                  "III": ("Unbroken Line", "They have never once given ground."),
                  "eII": ("Aegis Warden", "Elite. Its champion stands behind a shining ward."),
                  "eIII": ("Bulwark Saint", "Elite. Its whole line shines with wards."),
                  "N": ("The Citadel", "Nightmare elite. A fortress that heals its own walls.")},
        "powers": [
            ("I", "shield_wall", "Shield Wall", "common", "Round Start: Grant your weakest ally +0|+2.",
             [rs(buff("weakest_ally", 0, 2))]),
            ("II", "iron_ranks", "Iron Ranks", "rare", "When you summon an ally, grant it Tough.",
             [on("ally_summoned", kw("event_unit", "tough"))]),
            ("III", "unbroken_line", "Unbroken Line", "epic",
             "When you summon an ally, grant it Tough and +0|+2. Round Start: Heal your Nexus 1.",
             [on("ally_summoned", kw("event_unit", "tough"), buff("event_unit", 0, 2)), rs(heal("own_nexus", 1))]),
            ("eII", "aegis_warden", "Aegis Warden", "rare", "Round Start: Grant your strongest ally Barrier this round.",
             [rs(kw("strongest_ally", "barrier", "round"))]),
            ("eIII", "bulwark_saint", "Bulwark Saint", "epic",
             "Round Start: Grant all allies +0|+1 and your strongest ally Barrier this round.",
             [rs(buff("all_allies", 0, 1), kw("strongest_ally", "barrier", "round"))]),
            ("N", "citadel", "The Citadel", "legendary",
             "Round Start: Heal your Nexus 2 and grant all allies +0|+2 and Barrier this round.",
             [rs(heal("own_nexus", 2), buff("all_allies", 0, 2), kw("all_allies", "barrier", "round"))]),
        ],
    },
    "clockwork": {
        "fit": lambda c: c["type"] == "landmark" or has(c, "T:on_countdown", "advance_countdown", "augment", "evolve")
                          or c.get("region") == "Gearhaven",
        "regions": ["Gearhaven"], "personality": "landmark", "spells": 5,
        "names": {"I": ("Tinker's Yard", "Springs, cogs and things that go off later."),
                  "II": ("Gear Train", "Its machines finish their work early."),
                  "III": ("Grand Mechanism", "A city-sized clock that bites."),
                  "eII": ("Turret Line", "Elite. A new gun on the wall every round."),
                  "eIII": ("Clockmaster", "Elite. Everything it builds runs fast."),
                  "N": ("The Hour of Gears", "Nightmare elite. The clock strikes every round.")},
        "powers": [
            ("I", "wound_springs", "Wound Springs", "common", "Round Start: Advance your landmarks 1.",
             [rs({"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1})]),
            ("II", "gear_train", "Gear Train", "rare",
             "Round Start: Advance your landmarks 1. When an allied countdown ends, draw 1.",
             [rs({"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}),
              on("ally_countdown_completes", {"op": "draw", "amount": 1})]),
            ("III", "grand_mechanism", "Grand Mechanism", "epic",
             "Round Start: Advance your landmarks 1. When an allied countdown ends, deal 2 to the enemy Nexus.",
             [rs({"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}),
              on("ally_countdown_completes", dmg("enemy_nexus", 2))]),
            ("eII", "turret_line", "Turret Line", "rare", "Round Start: Summon a Brass Turret.",
             [rs(summon("brass_turret"))]),
            ("eIII", "clockmaster", "Clockmaster", "epic", "Round Start: Summon a Brass Turret and advance your landmarks 1.",
             [rs(summon("brass_turret"), {"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1})]),
            ("N", "hour_of_gears", "The Hour of Gears", "legendary",
             "Round Start: Summon a Pressure Cannon and advance your landmarks 2.",
             [rs(summon("pressure_cannon"), {"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 2})]),
        ],
    },
    "forge": {
        "fit": lambda c: c["type"] == "equipment" or has(c, "T:on_equip", "forge", "T:ally_equipped", "augment", "T:ally_forged"),
        "regions": ["Cinderholt", "Gearhaven"], "personality": "equipment", "spells": 4,
        "names": {"I": ("Smithy Hands", "Every blade they carry is fresh from the anvil."),
                  "II": ("Tempered Company", "Soldiers in the best steel money can buy."),
                  "III": ("Master Forge", "An army that forges as it marches."),
                  "eII": ("Armorer", "Elite. It plates every soldier before battle."),
                  "eIII": ("Forgelord", "Elite. Its weapons grow with every swing."),
                  "N": ("The Anvil of Ages", "Nightmare elite. It arms its whole hand every round.")},
        "powers": [
            ("I", "whetstones", "Whetstones", "common", "Round Start: Give the costliest unit in your hand a Whetstone.",
             [rs({"op": "give_item", "cards": "costliest_hand_unit", "item": "base:item_whetstone"})]),
            ("II", "tempered_arms", "Tempered Arms", "rare", "When you equip an ally, grant it +1|+1.",
             [on("ally_equipped", buff("event_unit", 1, 1))]),
            ("III", "master_forge", "Master Forge", "epic",
             "Round Start: Give the costliest unit in your hand a Masterwork. When you equip an ally, grant it +1|+1.",
             [rs({"op": "give_item", "cards": "costliest_hand_unit", "item": "base:item_masterwork"}),
              on("ally_equipped", buff("event_unit", 1, 1))]),
            ("eII", "armorer", "Armorer", "rare", "Round Start: Give the costliest unit in your hand a Padded Vest.",
             [rs({"op": "give_item", "cards": "costliest_hand_unit", "item": "base:item_padded_vest"})]),
            ("eIII", "forgelord", "Forgelord", "epic", "Round Start: Forge your strongest ally 1 and grant it +1|+1.",
             [rs({"op": "forge", "target": "strongest_ally", "amount": 1}, buff("strongest_ally", 1, 1))]),
            ("N", "anvil_of_ages", "The Anvil of Ages", "legendary",
             "Round Start: Give the units in your hand a Masterwork.",
             [rs({"op": "give_item", "cards": "hand_units", "item": "base:item_masterwork"})]),
        ],
    },
    "wild": {
        "fit": lambda c: has(c, "evolve", "bloom", "regeneration", "brood", "T:round_end") or c.get("region") == "Thornwild",
        "regions": ["Thornwild"], "personality": "midrange", "spells": 5,
        "names": {"I": ("Bramble Beasts", "Thorny things that grow back."),
                  "II": ("Thornwild Pack", "A pack that gets bigger every season."),
                  "III": ("Elder Grove", "The forest itself rises against you."),
                  "eII": ("Mossback Matriarch", "Elite. Her young heal every wound."),
                  "eIII": ("Heart of the Thicket", "Elite. All of its beasts grow every round."),
                  "N": ("The Green Hunger", "Nightmare elite. The wild grows without end.")},
        "powers": [
            ("I", "bramble_growth", "Bramble Growth", "common", "Round End: Grant your weakest ally +1|+1.",
             [on("round_end", buff("weakest_ally", 1, 1))]),
            ("II", "pack_season", "Pack Season", "rare", "Round End: Grant all allies +0|+1 and your strongest ally +1|+0.",
             [on("round_end", buff("all_allies", 0, 1), buff("strongest_ally", 1, 0))]),
            ("III", "elder_grove", "Elder Grove", "epic", "Round End: Grant all allies +1|+1.",
             [on("round_end", buff("all_allies", 1, 1))]),
            ("eII", "mossback_matriarch", "Mossback Matriarch", "rare", "When you summon an ally, grant it Regeneration.",
             [on("ally_summoned", kw("event_unit", "regeneration"))]),
            ("eIII", "heart_of_thicket", "Heart of the Thicket", "epic",
             "When you summon an ally, grant it Regeneration. Round End: Grant all allies +1|+0.",
             [on("ally_summoned", kw("event_unit", "regeneration")), on("round_end", buff("all_allies", 1, 0))]),
            ("N", "green_hunger", "The Green Hunger", "legendary",
             "Round End: Grant all allies +2|+2. When you summon an ally, grant it Regeneration.",
             [on("round_end", buff("all_allies", 2, 2)), on("ally_summoned", kw("event_unit", "regeneration"))]),
        ],
    },
    "legion": {
        "fit": lambda c: has(c, "challenger", "oathbound", "formidable", "rally", "brash", "muster", "support")
                          or c.get("region") == "Iron Dominion",
        "regions": ["Iron Dominion"], "personality": "aggressive", "spells": 5,
        "names": {"I": ("Drill Squad", "Fresh recruits with sharp sergeants."),
                  "II": ("Duelist Cohort", "They pull your best units into single combat."),
                  "III": ("The Iron Legion", "A legion that rallies again and again."),
                  "eII": ("Drill Sergeant", "Elite. Every attack comes with fresh orders."),
                  "eIII": ("Legate of Iron", "Elite. Its army fights twice each round."),
                  "N": ("The Unending March", "Nightmare elite. The legion never stops attacking.")},
        "powers": [
            ("I", "drill_orders", "Drill Orders", "common", "When an ally attacks, grant it +1|+0 this round.",
             [on("ally_attacks", buff("event_unit", 1, 0, "round"))]),
            ("II", "duelist_code", "Duelist Code", "rare", "When you summon an ally, grant it Challenger.",
             [on("ally_summoned", kw("event_unit", "challenger"))]),
            ("III", "iron_legion", "The Iron Legion", "epic",
             "When you summon an ally, grant it Challenger and +1|+0. Round Start: Summon a Shieldwall Recruit.",
             [on("ally_summoned", kw("event_unit", "challenger"), buff("event_unit", 1, 0)), rs(summon("shieldwall_recruit"))]),
            ("eII", "drill_sergeant", "Drill Sergeant", "rare", "Round Start: Summon a Shieldwall Recruit.",
             [rs(summon("shieldwall_recruit"))]),
            ("eIII", "legate_of_iron", "Legate of Iron", "epic",
             "Round Start: Rally and grant all allies +1|+0 this round.",
             [rs({"op": "rally"}, buff("all_allies", 1, 0, "round"))]),
            ("N", "unending_march", "The Unending March", "legendary",
             "Round Start: Rally, summon two Shieldwall Recruits and grant all allies +1|+1.",
             [rs({"op": "rally"}, summon("shieldwall_recruit", 2), buff("all_allies", 1, 1))]),
        ],
    },
    "hex": {
        "fit": lambda c: has(c, "mill", "toss", "discard", "T:card_discarded", "gloom", "silence", "deep", "stun", "kill"),
        "regions": ["Hollowfen", "Saltspire"], "personality": "control", "spells": 9,
        "names": {"I": ("Hedge Witches", "Small curses, cast often."),
                  "II": ("Ink-Stained Coven", "They tear pages out of your plans."),
                  "III": ("The Hollow Archive", "Whatever you planned, they have already burned."),
                  "eII": ("Silence Keeper", "Elite. Your strongest unit forgets what it does."),
                  "eIII": ("Grand Hexer", "Elite. Your hand shrinks every round."),
                  "N": ("The Blank Page", "Nightmare elite. Your deck and hand wither away.")},
        "powers": [
            ("I", "small_curses", "Small Curses", "common", "Round Start: Discard the top card of the enemy deck.",
             [rs({"op": "mill", "amount": 1, "side": "enemy"})]),
            # Balance pass (2026-12-06): with 20-card starting decks, milling 2 a round ran draw-heavy champions out of
            # cards by round 4 (210 of 305 lost battles in max-star Nightmare Hollowfen were deck-outs), so the hex
            # foes mill 1 a round and hurt the Nexus instead.
            ("II", "torn_pages", "Torn Pages", "rare", "Round Start: Discard the top card of the enemy deck and deal 1 to the enemy Nexus.",
             [rs({"op": "mill", "amount": 1, "side": "enemy"}, dmg("enemy_nexus", 1))]),
            ("III", "hollow_archive", "Hollow Archive", "epic",
             "Round Start: Discard the top card of the enemy deck, deal 2 to the enemy Nexus and draw 1.",
             [rs({"op": "mill", "amount": 1, "side": "enemy"}, dmg("enemy_nexus", 2), {"op": "draw", "amount": 1})]),
            ("eII", "silence_keeper", "Silence Keeper", "rare", "Round Start: Silence the strongest enemy.",
             [rs({"op": "silence", "target": "strongest_enemy"})]),
            ("eIII", "grand_hexer", "Grand Hexer", "epic",
             "Round Start: The enemy discards their cheapest card. Silence the strongest enemy.",
             [rs({"op": "discard", "amount": 1, "side": "enemy", "pick": "cheapest"}, {"op": "silence", "target": "strongest_enemy"})]),
            ("N", "blank_page", "The Blank Page", "legendary",
             "Round Start: The enemy discards their costliest card. Discard the top 2 cards of the enemy deck.",
             [rs({"op": "discard", "amount": 1, "side": "enemy", "pick": "costliest"}, {"op": "mill", "amount": 2, "side": "enemy"})]),
        ],
    },
    "hunters": {
        "fit": lambda c: has(c, "fearsome", "challenger", "T:on_kill", "T:ally_kills", "sunder", "rivalry", "kill", "quick_attack"),
        "regions": ["Crimson Reach", "Hollowfen"], "personality": "aggressive", "spells": 6,
        "names": {"I": ("Moor Hounds", "Hunting dogs that frighten small things away."),
                  "II": ("Trophy Hunters", "They grow with every kill they claim."),
                  "III": ("The Wild Hunt", "Riders who never lose a scent."),
                  "eII": ("Huntmaster", "Elite. It sends the pack after your weakest."),
                  "eIII": ("Apex Stalker", "Elite. Every kill makes it bolder."),
                  "N": ("The Endless Hunt", "Nightmare elite. Nothing escapes the pack.")},
        "powers": [
            ("I", "pack_scent", "Pack Scent", "common", "When an ally kills a unit, grant it +1|+0.",
             [on("ally_kills", buff("event_unit", 1, 0))]),
            ("II", "trophy_wall", "Trophy Wall", "rare", "When an ally kills a unit, grant it +1|+1.",
             [on("ally_kills", buff("event_unit", 1, 1))]),
            ("III", "wild_hunt", "The Wild Hunt", "epic",
             "When an ally kills a unit, grant all allies +1|+0. Round Start: Deal 1 to the weakest enemy.",
             [on("ally_kills", buff("all_allies", 1, 0)), rs(dmg("weakest_enemy", 1))]),
            ("eII", "huntmaster", "Huntmaster", "rare", "Round Start: Deal 1 to the weakest enemy. When you summon an ally, grant it Fearsome.",
             [rs(dmg("weakest_enemy", 1)), on("ally_summoned", kw("event_unit", "fearsome"))]),
            ("eIII", "apex_stalker", "Apex Stalker", "epic",
             "When an ally kills a unit, grant it +2|+2. When you summon an ally, grant it Fearsome.",
             [on("ally_kills", buff("event_unit", 2, 2)), on("ally_summoned", kw("event_unit", "fearsome"))]),
            ("N", "endless_hunt", "The Endless Hunt", "legendary",
             "Round Start: Deal 2 to the weakest enemy. When an ally kills a unit, grant all allies +1|+1.",
             [rs(dmg("weakest_enemy", 2)), on("ally_kills", buff("all_allies", 1, 1))]),
        ],
    },
}

# ---------- enemy effects on battle stops (node_effects3.json) ----------
# "only": "nightmare" effects are rolled only in Nightmare adventures (AdventureRun.node_effect_pool).
NODE_EFFECTS = [
    ("fx_quick_draw", "Quick Draw", "common", "Enemy effect. Game Start: Draw 1.", [on(GAME_START, {"op": "draw", "amount": 1})], None, 2),
    ("fx_head_start", "Head Start", "common", "Enemy effect. Game Start: Gain 1 mana gem.", [on(GAME_START, gems(1))], None, 2),
    ("fx_thorn_skin", "Thorn Skin", "common", "Enemy effect. Round Start: Grant your strongest ally +0|+2.",
     [rs(buff("strongest_ally", 0, 2))], None, 2),
    ("fx_ambushers", "Ambushers", "common", "Enemy effect. Game Start: Summon a Hedgerow Archer.",
     [on(GAME_START, summon("hedgerow_archer"))], None, 2),
    ("fx_sapping_mist", "Sapping Mist", "common", "Enemy effect. Round Start: Grant the strongest enemy -1|+0 this round.",
     [rs(buff("strongest_enemy", -1, 0, "round"))], None, 2),
    ("fx_bandages", "Bandages", "common", "Enemy effect. Round End: Heal your Nexus 1.",
     [on("round_end", heal("own_nexus", 1))], None, 2),
    ("fx_sharp_steel", "Sharp Steel", "common", "Enemy effect. When an ally attacks, grant it +1|+0 this round.",
     [on("ally_attacks", buff("event_unit", 1, 0, "round"))], None, 2),
    ("fx_iron_rations", "Iron Rations", "common", "Enemy effect. When you summon an ally, grant it +0|+1.",
     [on("ally_summoned", buff("event_unit", 0, 1))], None, 2),
    ("fx_watch_fires", "Watch Fires", "rare", "Enemy effect. Round Start: Deal 1 to the enemy Nexus.",
     [rs(dmg("enemy_nexus", 1))], None, 1),
    ("fx_last_stand", "Last Stand", "rare", "Enemy effect. When your Nexus falls to half: Summon two Shieldwall Recruits.",
     [on("nexus_half", summon("shieldwall_recruit", 2))], None, 1),
    # Nightmare only
    ("fx_nm_dread_vigil", "Dread Vigil", "epic", "Enemy effect. Round Start: Grant all allies +1|+1.",
     [rs(buff("all_allies", 1, 1))], "nightmare", 2),
    ("fx_nm_cold_dawn", "Cold Dawn", "epic", "Enemy effect. Round Start: Frostbite the strongest enemy.",
     [rs({"op": "frostbite", "target": "strongest_enemy"})], "nightmare", 2),
    ("fx_nm_war_chest", "War Chest", "epic", "Enemy effect. Game Start: Gain 2 mana gems and draw 1.",
     [on(GAME_START, gems(2), {"op": "draw", "amount": 1})], "nightmare", 2),
    ("fx_nm_bleeding_sky", "Bleeding Sky", "epic", "Enemy effect. Round Start: Deal 2 to the enemy Nexus.",
     [rs(dmg("enemy_nexus", 2))], "nightmare", 2),
    ("fx_nm_iron_skin", "Iron Skin", "epic", "Enemy effect. When you summon an ally, grant it Tough and +0|+2.",
     [on("ally_summoned", kw("event_unit", "tough"), buff("event_unit", 0, 2))], "nightmare", 2),
    ("fx_nm_sharpened", "Sharpened", "epic", "Enemy effect. When you summon an ally, grant it +2|+0.",
     [on("ally_summoned", buff("event_unit", 2, 0))], "nightmare", 2),
    ("fx_nm_undertow", "Undertow", "epic", "Enemy effect. Round Start: Stun the strongest enemy.",
     [rs({"op": "stun", "target": "strongest_enemy"})], "nightmare", 1),
    ("fx_nm_gravebound", "Gravebound", "epic", "Enemy effect. Round Start: Revive your most recently dead ally.",
     [rs({"op": "revive", "count": 1})], "nightmare", 1),
    ("fx_nm_kingsguard", "Kingsguard", "legendary",
     "Enemy effect. Game Start: Summon two Hush Wardens. Round Start: Heal your Nexus 2.",
     [on(GAME_START, summon("hush_warden", 2)), rs(heal("own_nexus", 2))], "nightmare", 1),
    ("fx_nm_storm_front", "Storm Front", "legendary", "Enemy effect. Round Start: Deal 1 to all enemies and gain 1 spell mana.",
     [rs(dmg("all_enemies", 1), {"op": "gain_spell_mana", "amount": 1})], "nightmare", 1),
]


# ---------- card data ----------
DB = cc.Db()
SC = cc.Scorer(DB)
RAW = {}
WHERE = {}
for path in cc.files(os.path.join(ROOT, "content/base"), "cards"):
    with open(path, encoding="utf-8") as f:
        for c in json.load(f)["cards"]:
            RAW[c["id"]] = c
            WHERE[c["id"]] = path


def _ops(c):
    out = set()

    def walk(x):
        if isinstance(x, dict):
            if "op" in x:
                out.add(x["op"])
            if "trigger" in x:
                out.add("T:" + x["trigger"])
            if isinstance(x.get("keyword"), str):
                out.add("K:" + x["keyword"])
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    walk(c.get("abilities", []))
    walk(c.get("effects", []))
    return out


OPS = {cid: _ops(c) for cid, c in RAW.items()}


def usable(c):
    """General cards a foe may play: no tokens, champions, champion spells, boss loot or derived ids."""
    return (not c.get("token") and not c.get("champion") and not c.get("loot") and c["id"] not in DB.champion_cards
            and "boss_loot" not in WHERE[c["id"]] and c.get("collectible", True) and c["type"] in ("unit", "spell", "landmark", "equipment")
            and not has(c, "win_game", "elusive"))   # Elusive-heavy enemy decks crushed players (adventures batch 3 notes)


GENERAL = [c for c in RAW.values() if usable(c)]


def ratio(cid):
    return cc.card_ratio(DB, SC, cid)


# MILL_NOTE (balance pass, 2026-12-06): with 20-card starting decks, the Hollow Archive's deck of eight milling cards
# (about 20 of your cards discarded) plus its power ran players out of cards by round 3-5; 210 of 305 battles lost in
# max-star Nightmare Hollowfen were deck-outs, and still 107 with one milling card a deck. Foe decks now hold no milling
# cards; the hex foes mill through their power only (1 a round, The Blank Page 2).
def _mills(c):
    return "mill" in OPS.get(c["id"], set())


def build_deck(arch, spec, tier, rnd):
    """24 cards: a curve for the tier, the archetype's cards first, then its regions', copies 3/3/3/2..."""
    top = MAX_COST[tier]
    pool = [c for c in GENERAL if spec["fit"](c) and c["cost"] <= top]
    region_pool = [c for c in GENERAL if c.get("region") in spec["regions"] and c["cost"] <= top and c not in pool]
    rnd.shuffle(pool)
    rnd.shuffle(region_pool)
    want_spells = spec["spells"]
    want_top = TOP_END[tier]
    picks = []   # (card, copies)

    def take(cands, n_cards, test):
        got = 0
        for c in cands:
            if got >= n_cards:
                break
            if any(p[0]["id"] == c["id"] for p in picks) or not test(c):
                continue
            if _mills(c):
                continue   # no milling cards in foe decks (see MILL_NOTE)
            picks.append([c, 0])
            got += 1
        return got

    n_spell_cards = max(1, round(want_spells / 2.5))
    n_top_cards = (want_top + 1) // 2
    take(pool + region_pool, n_spell_cards, lambda c: c["type"] == "spell")
    take(pool + region_pool, n_top_cards, lambda c: c["type"] != "spell" and c["cost"] >= 5)
    take(pool + region_pool, 10 - len(picks), lambda c: c["type"] != "spell" and c["cost"] <= 4)
    take(pool + region_pool + GENERAL, 10 - len(picks), lambda c: c["type"] != "spell" and c["cost"] <= top)
    # copies: cheap cards 3, dear ones 2 (a 24-card list)
    for p in sorted(picks, key=lambda p: p[0]["cost"]):
        p[1] = 3 if p[0]["cost"] <= 3 else 2
    total = sum(p[1] for p in picks)
    while total > DECK_SIZE:
        p = max((p for p in picks if p[1] > 1), key=lambda p: (p[0]["cost"], p[0]["id"]))
        p[1] -= 1
        total -= 1
    i = 0
    cheap = sorted(picks, key=lambda p: (p[0]["cost"], p[0]["id"]))
    while total < DECK_SIZE:
        p = cheap[i % len(cheap)]
        if p[1] < 3:
            p[1] += 1
            total += 1
        i += 1
    cards = [p[0]["id"] for p in picks for _ in range(p[1])]
    # Hold the list at or under the enemy deck line: swap the strongest card for a weaker fitting one.
    tries = 0
    while cc.deck_ratio(DB, SC, cards) > DECK_LIMIT and tries < 60:
        tries += 1
        used = set(cards)
        worst = max(used, key=lambda cid: (ratio(cid), cid))
        wc = RAW[worst]
        cands = [c for c in pool + region_pool + GENERAL if c["id"] not in used and c["type"] == wc["type"]
                 and abs(c["cost"] - wc["cost"]) <= 1 and ratio(c["id"]) < ratio(worst) - 0.05 and not _mills(c)]
        if not cands:
            cands = [c for c in GENERAL if c["id"] not in used and c["type"] == wc["type"] and c["cost"] <= top
                     and ratio(c["id"]) < ratio(worst) - 0.05 and not _mills(c)]
        if not cands:
            break
        best = max(cands, key=lambda c: (c in pool, c in region_pool, -abs(c["cost"] - wc["cost"]), c["id"]))
        cards = [best["id"] if x == worst else x for x in cards]
    return sorted(cards, key=lambda cid: (RAW[cid]["cost"], cid))


def power_entry(arch, tier, key, name, rarity, text, abilities):
    caption = {"eII": "Elite power. ", "eIII": "Elite power. ", "N": "Nightmare elite. "}.get(tier, "Enemy power. ")
    return {"id": "base:foe_" + key, "name": name, "rarity": rarity, "text": caption + text, "abilities": abilities,
            "weight": 0, "archetype": "foe_" + arch}


def main():
    powers, foes = [], []
    for arch, spec in ARCHETYPES.items():
        by_tier = {}
        for (tier, key, name, rarity, text, abilities) in spec["powers"]:
            p = power_entry(arch, tier, key, name, rarity, text, abilities)
            powers.append(p)
            by_tier[tier] = p["id"]
        rnd = random.Random("foes:" + arch)
        for tier in ("I", "II", "III", "eII", "eIII", "N"):
            name, desc = spec["names"][tier]
            pw = [by_tier[tier]]
            # Elites also carry the archetype's encounter power of their tier; the Nightmare elite carries tier III's.
            if tier == "eII":
                pw.append(by_tier["II"])
            elif tier in ("eIII", "N"):
                pw.append(by_tier["III"])
            slug = name.lower().replace("'", "").replace(" ", "_").replace("-", "_")
            foe = {"id": "base:foe_%s_%s" % (arch, slug.replace("the_", "")), "name": name, "archetype": arch,
                   "description": desc, "tiers": TIERS[tier], "stops": STOPS[tier],
                   "personality": spec["personality"], "regions": spec["regions"], "powers": pw,
                   "cards": build_deck(arch, spec, tier, rnd)}
            foes.append(foe)
    effects = []
    for (key, name, rarity, text, abilities, only, weight) in NODE_EFFECTS:
        ne = {"nodes": ["encounter", "elite", "boss"], "weight": weight, "since": 2}
        if only:
            ne["only"] = only
        effects.append({"id": "base:" + key, "name": name, "rarity": rarity, "text": text, "abilities": abilities,
                        "weight": 0, "node_effect": ne})
    for path, kind, data in ((FOES_OUT, "foes", foes), (POWERS_OUT, "powers", powers), (EFFECTS_OUT, "powers", effects)):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"schema_version": 1, kind: data}, f, indent=1, ensure_ascii=False)
            f.write("\n")
    worst = max(cc.deck_ratio(DB, SC, f["cards"]) for f in foes)
    print("foes: %d, foe powers: %d, enemy effects: %d; highest foe deck ratio %.3f (line %.3f)"
          % (len(foes), len(powers), len(effects), worst, cc.ENEMY_DECK_MAX))


if __name__ == "__main__":
    main()
