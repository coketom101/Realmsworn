#!/usr/bin/env python3
"""Day and night, batch 1 (2026-12-22, Thomas picked "Day and night: the road moves from day to night. Nights are
harder, pay better and bring out different foes"). Rules: src/adventure/day_night.gd.

Writes
  content/base/foes/night_foes.json          20 night foes: 4 gangs x (3 encounter tiers, 2 elites), "night": true
  content/base/powers/foe_powers_night.json  their 12 powers (3 per gang; elites carry two), weight 0
  content/base/powers/node_effects_night.json  9 night effects ("only": "night"), one on top of every night battle
  tools/art/night_looks.json                 the icon looks of all 21

Night foes are never rolled by day (Foes.pool), only by DayNight.settle on night stops. Decks are built by
foes_batch1.build_deck from the base general cards, under the same enemy card line. Names and texts are original.
Tune here and re-run (`--check` compares all but the card lists, which change when base cards do; in tests), then card_wording.py --check, validate_content.py and
tools/art/make_art_list.py.
"""
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import foes_batch1 as fb  # noqa: E402
from foes_batch1 import buff, has, heal, kw, on, rs, summon  # noqa: E402

FOES_OUT = "content/base/foes/night_foes.json"
POWERS_OUT = "content/base/powers/foe_powers_night.json"
EFFECTS_OUT = "content/base/powers/node_effects_night.json"
LOOKS_OUT = "tools/art/night_looks.json"
ELITE_POWERS = {"eII": ("II", "I"), "eIII": ("III", "II")}

# Each gang: the card filter and regions its decks are cut from, how it plays, the line players read about it, the
# foe of each tier (name, description) and its three powers (tier, key, name, rarity, text, abilities, icon look).
GANGS = {
    "moon": {
        "archetype": "wild", "personality": "midrange", "spells": 5, "regions": ["Thornwild"],
        "fit": lambda c: "beast" in c.get("subtypes", []) or (c["type"] == "spell" and has(c, "bloom", "buff")),
        "style": "Night pack: beasts that grow stronger under the moon",
        "names": {"I": ("Moonstruck Pack", "Tame by day. Not tonight."),
                  "II": ("The Howling Ridge", "One howl starts it, and the whole ridge answers."),
                  "III": ("The Silver Hunt", "Silver backs, running low and silent through the dark."),
                  "eII": ("Packmother", "Elite. She counts her young, then she counts you."),
                  "eIII": ("The White Alpha", "Elite. It only comes down when the moon is high.")},
        "powers": [
            ("I", "moonrise_howl", "Moonrise Howl", "common",
             "Round End: Grant your strongest ally +1|+0 and your weakest ally +0|+1.",
             [on("round_end", buff("strongest_ally", 1, 0), buff("weakest_ally", 0, 1))],
             "a lone wolf howling on a crag before a huge pale moon"),
            ("II", "silver_coats", "Silver Coats", "rare", "When an ally survives damage, grant it +1|+2.",
             [on("ally_survives_damage", buff("event_unit", 1, 2))],
             "the thick silver fur of a great wolf's shoulder glinting in moonlight, a broken arrow falling off it"),
            ("III", "high_moon", "High Moon", "epic", "When an ally attacks, grant it +1|+1.",
             [on("ally_attacks", buff("event_unit", 1, 1))],
             "a running pack of wolves as black shapes across a blazing white full moon"),
        ],
    },
    "thieves": {
        "archetype": "raiders", "personality": "aggressive", "spells": 5, "regions": ["Saltspire"],
        "fit": lambda c: has(c, "quick_attack", "scout", "pickpocket", "T:on_nexus_strike", "T:ally_strikes_nexus"),
        "style": "Night thieves: quick hands that profit from every hit on your Nexus",
        "names": {"I": ("Lantern Thieves", "They blow out your light first."),
                  "II": ("The Rooftop Gang", "Watch the roofs, not the road."),
                  "III": ("The Midnight Guild", "A guild with rules, dues and very sharp knives."),
                  "eII": ("The Turncoat Watchman", "Elite. He kept the night watch, until it paid better not to."),
                  "eIII": ("The Candle Snuffer", "Elite. The last thing you hear is a small breath.")},
        "powers": [
            ("I", "soft_shoes", "Soft Shoes", "common", "When an ally strikes the enemy Nexus, heal your Nexus 2.",
             [on("ally_strikes_nexus", heal("own_nexus", 2))],
             "a pair of soft leather boots tiptoeing over moonlit roof tiles"),
            ("II", "lights_out", "Lights Out", "rare", "Round Start: Grant the strongest enemy -2|+0 this round.",
             [rs(buff("strongest_enemy", -2, 0, "round"))],
             "a gloved hand pinching out a candle, a last curl of blue smoke"),
            ("III", "midnight_share", "The Midnight Share", "epic",
             "When an ally strikes the enemy Nexus, grant all allies +1|+0.",
             [on("ally_strikes_nexus", buff("all_allies", 1, 0))],
             "gold coins split into heaps by daggers on a dark table under a crescent moon window"),
        ],
    },
    "graves": {
        "archetype": "grave", "personality": "midrange", "spells": 5, "regions": ["Hollowfen"],
        "fit": lambda c: has(c, "last_breath", "revive", "ephemeral", "spirit", "deathless", "T:on_death", "T:ally_dies")
                         or c.get("region") == "Hollowfen",
        "style": "Night dead: wisps and risen things that feed on every fall",
        "names": {"I": ("The Open Graves", "The earth is loose, and something is already up."),
                  "II": ("Lychgate Procession", "A funeral that forgot to stop walking."),
                  "III": ("The Sleepless Host", "An army that was never told it lost."),
                  "eII": ("The Night Digger", "Elite. He digs them up faster than you can put them down."),
                  "eIII": ("Bell of the Dead Hour", "Elite. It rings once for each of them. They all get up.")},
        "powers": [
            ("I", "corpse_candles", "Corpse Candles", "common", "Round Start: Summon a Wisp.",
             [rs(summon("wisp"))],
             "small floating blue flames above old leaning gravestones at night"),
            ("II", "cold_hands", "Cold Hands", "rare", "When an ally dies, heal your Nexus 2.",
             [on("ally_dies", heal("own_nexus", 2))],
             "a pale bony hand rising out of dark grave soil, cupping a cold blue light"),
            ("III", "the_dead_hour", "The Dead Hour", "epic",
             "Round Start: Summon two Wisps. When an ally dies, heal your Nexus 1.",
             [rs(summon("wisp", 2)), on("ally_dies", heal("own_nexus", 1))],
             "an old iron tower bell ringing at midnight, ghosts pouring out of its mouth"),
        ],
    },
    "dreams": {
        "archetype": "hunters", "personality": "aggressive", "spells": 6, "regions": ["Starweald", "Hollowfen"],
        "fit": lambda c: has(c, "fearsome", "stun", "K:fearsome", "K:wither", "wither"),
        "style": "Night terrors: Fearsome wings and bad dreams that sap your units",
        "names": {"I": ("Hushwing Roost", "Forty round eyes, and not one sound."),
                  "II": ("The Sleepwalkers", "Do not wake them. Do not let them reach you either."),
                  "III": ("The Nightmare Stable", "Black horses that only run through sleeping heads."),
                  "eII": ("The Sandman's Clerk", "Elite. Every dream is written down, and every debt."),
                  "eIII": ("Mother of Moths", "Elite. Where her wings brush, courage goes out.")},
        "powers": [
            ("I", "silent_wings", "Silent Wings", "common", "When an ally attacks, grant it Fearsome this round.",
             [on("ally_attacks", kw("event_unit", "fearsome", "round"))],
             "a great owl gliding straight at the viewer out of the dark, wings spread, eyes glowing amber"),
            ("II", "moth_dust", "Moth Dust", "rare", "Round Start: Stun the weakest enemy.",
             [rs({"op": "stun", "target": "weakest_enemy"})],
             "a pale luminous moth shedding glittering sleep dust over a sleeping sword hand"),
            ("III", "bad_dreams", "Bad Dreams", "epic", "Round Start: Grant all enemies -1|+0 this round.",
             [rs(buff("all_enemies", -1, 0, "round"))],
             "a black horse made of smoke bursting out of a dreamer's pillow"),
        ],
    },
}

# Night effects: every night battle gets one on top of the stop's own enemy effect. "tiers" is the road's difficulty
# (a Nightmare counts 3 more), as for foes. (key, name, rarity, text, tiers, abilities, icon look)
EFFECTS = [
    ("starlight", "Cold Starlight", "common", "Round Start: Grant your weakest ally +1|+1.", [0, 5],
     [rs(buff("weakest_ally", 1, 1))], "cold white stars shining down on a small lonely spearman"),
    ("shadows", "Long Shadows", "common", "Round Start: Grant your strongest ally Fearsome this round.", [0, 5],
     [rs(kw("strongest_ally", "fearsome", "round"))],
     "a small warrior throwing an enormous horned shadow on a moonlit wall"),
    ("asleep", "Caught Asleep", "common", "Game Start: Summon a Spectral Hound.", [0, 5],
     [on("game_start", summon("spectral_hound"))],
     "a ghostly hound stepping into a sleeping camp beside a dying fire"),
    ("moonlit_blades", "Moonlit Blades", "rare", "When an ally strikes the enemy Nexus, grant it +1|+1.", [3, 8],
     [on("ally_strikes_nexus", buff("event_unit", 1, 1))],
     "a fan of curved blades shining with captured moonlight"),
    ("grave_mist", "Grave Mist", "rare", "When an ally dies, grant your strongest ally +1|+1.", [3, 8],
     [on("ally_dies", buff("strongest_ally", 1, 1))],
     "pale blue mist crawling between tombstones and up a knight's armour"),
    ("star_milk", "Milk of Stars", "rare", "Round Start: Heal your Nexus 2.", [3, 8],
     [rs(heal("own_nexus", 2))], "a silver bowl catching a thin stream of glowing starlight from the sky"),
    ("black_sky", "Black Sky", "epic", "When you summon an ally, grant it Fearsome and +1|+0.", [6, 13],
     [on("ally_summoned", kw("event_unit", "fearsome"), buff("event_unit", 1, 0))],
     "a starless black sky with one enormous dark eye barely opening in the clouds"),
    ("witching_hour", "The Witching Hour", "epic", "Round Start: Grant all allies +1|+0 this round.", [6, 13],
     [rs(buff("all_allies", 1, 0, "round"))],
     "a tall clock face at midnight wreathed in violet flame, its hands made of bone"),
    ("moon_tide", "Moon Tide", "epic", "Round End: Grant your strongest ally +1|+1.", [6, 13],
     [on("round_end", buff("strongest_ally", 1, 1))],
     "a huge moon pulling a glowing silver wave up over black rocks"),
]


def build():
    """The three content files and the looks: {path: data}."""
    powers, foes, looks = [], [], {}
    for gang, spec in GANGS.items():
        by_tier = {}
        for (tier, key, name, rarity, text, abilities, look) in spec["powers"]:
            pid = "base:foe_night_" + key
            powers.append({"id": pid, "name": name, "rarity": rarity, "text": "Enemy power. " + text,
                           "abilities": abilities, "weight": 0, "archetype": "foe_" + spec["archetype"]})
            by_tier[tier] = pid
            looks[pid] = look
        rnd = random.Random("night:" + gang)
        for tier, (name, desc) in spec["names"].items():
            slug = name.lower().replace("the ", "").replace("'", "").replace(" ", "_")
            foes.append({"id": "base:foe_night_" + slug, "name": name, "archetype": spec["archetype"], "night": True,
                         "description": desc, "style": spec["style"], "tiers": fb.TIERS[tier], "stops": fb.STOPS[tier],
                         "personality": spec["personality"], "regions": spec["regions"],
                         "powers": [by_tier[t] for t in ELITE_POWERS.get(tier, (tier,))],
                         "cards": fb.build_deck(gang, spec, tier, rnd)})
    effects = []
    for (key, name, rarity, text, tiers, abilities, look) in EFFECTS:
        pid = "base:fx_night_" + key
        effects.append({"id": pid, "name": name, "rarity": rarity, "text": "Enemy effect. " + text,
                        "abilities": abilities, "weight": 0,
                        "node_effect": {"nodes": ["encounter", "elite", "boss"], "weight": 2, "only": "night", "tiers": tiers}})
        looks[pid] = look
    return {FOES_OUT: {"schema_version": 1, "foes": foes}, POWERS_OUT: {"schema_version": 1, "powers": powers},
            EFFECTS_OUT: {"schema_version": 1, "powers": effects}, LOOKS_OUT: looks}


def without_cards(data):
    if "foes" not in data:
        return data
    return [{k: v for k, v in foe.items() if k != "cards"} for foe in data["foes"]]


def main():
    built = build()
    if "--check" in sys.argv:
        old = []
        for path, data in built.items():
            with open(os.path.join(fb.ROOT, path), encoding="utf-8") as f:
                if without_cards(json.load(f)) != without_cards(data):
                    old.append(path)
        if old:
            print("out of date, run python tools/night_batch1.py: " + ", ".join(old))
            sys.exit(1)
    else:
        for path, data in built.items():
            with open(os.path.join(fb.ROOT, path), "w", encoding="utf-8") as f:
                json.dump(data, f, indent=1, ensure_ascii=False)
                f.write("\n")
    foes = built[FOES_OUT]["foes"]
    print("night foes: %d, powers: %d, effects: %d; highest deck ratio %.3f (line %.3f)" % (
        len(foes), len(built[POWERS_OUT]["powers"]), len(built[EFFECTS_OUT]["powers"]),
        max(fb.cc.deck_ratio(fb.DB, fb.SC, f["cards"]) for f in foes), fb.cc.ENEMY_DECK_MAX))


if __name__ == "__main__":
    main()
