"""The Worldspine set extras: general reward cards, set adventure powers, set relics, subtype items, foes, the set's
adventure, its Journey pictures, its music and its codex lore. Everything lands on spine.SET; the shared tools read it
through tools/worlds2/build.py (set_field, table) so no shared file holds Worldspine rows of its own."""
from worlds2.build import k, ab
from worlds2.spine import (SET as W, DORMANT, FOOTFALL, SPLINTER, TITANBORN, ENGULF, HURL, TRAMPLE, ROAR, GROWTH,
                           ASSEMBLE, SHARD, BOULDER, COLOSSUS, ENEMY_UP, SPELL, TITANS)
from star_rewrite import (dmg, heal, buff, temp, kw, tkw, draw, summon, create, stun, op, N, cmp, card_sub, has_kw, ctr)


def kw_syn(keyword, n=2):
    return {"deck": keyword, "at_least": n, "times": 3}


def sub_syn(sub, n=3):
    return {"deck": sub, "at_least": n, "times": 3}


# ============================================================================================ general reward cards
W.g_unit("wandering_hillfolk", "Wandering Hillfolk", 1, 2, 1, [TRAMPLE], "", [], "common", ["giant"],
         "a young hill giant with a walking staff and a bundle on his back striding over a stone wall")
W.g_unit("moss_sleeper", "Moss Sleeper", 2, 1, 5, [DORMANT], "", [], "common", ["giant"],
         "a giant asleep sitting up against a cliff, moss grown thick over its shoulders and a bird nest in its hair")
W.g_unit("boulder_lobber", "Boulder Lobber", 3, 3, 4, [HURL], "", [], "common", ["giant"],
         "a one-eyed giant winding up to throw a boulder from a hilltop, a sack of more rocks at its feet")
W.g_unit("stoneborn_calf", "Stoneborn Calf", 2, 2, 3, [TITANBORN], "", [], "common", ["titan"],
         "a small titan calf with stone plates on its back nuzzling a huge grey leg")
W.g_unit("living_rockpile", "Living Rockpile", 2, 2, 2, [SPLINTER], "", [], "common", ["elemental"],
         "a pile of mossy rocks that has stood up on stubby legs, two glowing pebbles for eyes")
W.g_unit("thunder_yak", "Thunder Yak", 3, 3, 3, [FOOTFALL], "", [], "common", ["beast"],
         "a shaggy yak the size of a house stamping on a mountain path, lightning sparking in its fur")
W.g_unit("magma_whelp", "Magma Whelp", 1, 1, 2, [ROAR], "When summoned: Deal 1 to the weakest enemy.",
         [ab("on_summon", [dmg("weakest_enemy", 1)], cond=ENEMY_UP)], "common", ["elemental"],
         "a little lava creature like a dog of glowing rock barking smoke at a much bigger enemy")
W.g_unit("young_sprout_giant", "Sapling Giant", 2, 2, 2, [GROWTH], "When summoned: Grant your other allies with "
         "Growth Spurt +1|+0.", [ab("on_summon", [buff("other_allies", 1, 0, with_keyword=GROWTH)])], "common", ["giant"],
         "a young giant with saplings growing from its shoulders reaching up toward the sun")
W.g_unit("cave_mouth", "Cave Mouth", 4, 3, 5, [ENGULF], "", [], "rare", ["beast"],
         "a whole cave entrance that turns out to be the open mouth of a huge stone creature")
W.g_unit("titan_mason", "Titan Mason", 3, 3, 3, [ASSEMBLE], "When summoned: Draw 1.",
         [ab("on_summon", [draw(1)])], "rare", ["smith"],
         "a stonemason in a leather apron chiselling the knuckles of a giant stone hand, scaffolding all around")
W.g_unit("ridgeback_titan", "Ridgeback Titan", 5, 5, 6, [TITANBORN, "tough"], "", [], "rare", ["titan"],
         "a broad titan with a ridge of granite plates down its back walking through a pine forest")
W.g_unit("worldspine_behemoth", "Worldspine Behemoth", 8, 9, 9, [FOOTFALL, "overwhelm", "tough"],
         "When summoned: Grant your other Titans +2|+2.",
         [ab("on_summon", [buff("other_allies", 2, 2, with_subtype="titan")])], "epic", ["titan"],
         "a titan so huge that a mountain range runs down its back, clouds swirling around its knees")
W.g_landmark("titan_bones", "Titan Bones", 2, "Round Start: Grant your Titans +1|+0 this round.",
             [ab("round_start", [temp("all_allies", 1, 0, with_subtype="titan")])], "rare",
             "the giant white ribcage of a fallen titan in a valley, a village built inside it")
W.g_spell("rock_skin", "Rock Skin", 1, "burst", "Grant an ally +1|+2 and Tough this round.",
          [buff("chosen", 1, 2), tkw("chosen", "tough")], "common",
          "a warrior's arm turning to grey stone just as a sword strikes it, sparks flying", target="ally_unit")
W.g_spell("mountain_toss", "Mountain Toss", 2, "fast", "Deal 3 to an enemy. Count a Hurl.",
          [dmg("chosen", 3), ctr("hurls")], "common",
          "a boulder the size of a cottage flying over a valley toward a tower", target="enemy_unit")
W.g_spell("ground_quake", "Ground Quake", 4, "slow", "Deal 2 to all enemies. Stun the strongest enemy.",
          [dmg("all_enemies", 2), stun("strongest_enemy")], "rare",
          "the ground of a plain splitting open in a jagged glowing line, soldiers tumbling")
W.g_spell("the_titans_rise", "The Titans Rise", 7, "slow", "Summon a Spine Titan and a Stone Colossus.",
          [summon(k("spine_titan")), summon(COLOSSUS)], "epic",
          "two titans climbing out of the earth at sunrise, mountains splitting open around them")
W.g_unit("pass_warden", "Pass Warden", 2, 2, 3, [], "When summoned: Heal your Nexus 2 and grant your Titans +0|+1.",
         [ab("on_summon", [heal("own_nexus", 2), buff("all_allies", 0, 1, with_subtype="titan")])], "common", ["acolyte"],
         "a hooded keeper standing at a narrow mountain pass, a huge titan resting behind her like a wall")

# ============================================================================================ adventure powers
W.power("long_slumber", "Long Slumber", "rare", "dormant", ["giants", "bulwark"],
        "When you summon an ally that costs 4 or more, grant it Dormant.",
        [ab("ally_summoned", [kw("event_unit", DORMANT)], cond=cmp({"stat": "cost", "of": "event_unit"}, ">=", 4))],
        "a sleeping titan's stone face half buried in moss and flowers", synergy=kw_syn(DORMANT))
W.power("thunder_steps", "Thunder Steps", "rare", "footfall", ["assault", "removal"],
        "When you summon a Titan, grant it Footfall.",
        [ab("ally_summoned", [kw("event_unit", FOOTFALL)], cond=card_sub("titan"))],
        "a giant footprint in stone with lightning crackling out of it", synergy=sub_syn("titan"))
W.power("cracked_earth", "Cracked Earth", "rare", "splinter", ["swarm", "death"],
        "When you summon a Giant, grant it Splinter.",
        [ab("ally_summoned", [kw("event_unit", SPLINTER)], cond=card_sub("giant"))],
        "a cracked boulder with glowing amber light pouring out of the cracks", synergy=sub_syn("giant"))
W.power("herd_instinct", "Herd Instinct", "rare", "titanborn", ["giants", "empower"],
        "Round Start: If you have 2 or more Titans, grant them +1|+1.",
        [ab("round_start", [buff("all_allies", 1, 1, with_subtype="titan")], cond=cmp(TITANS, ">=", 2))],
        "two titans walking side by side, their shadows stretching over a valley", synergy=sub_syn("titan"))
W.power("bottomless_maw", "Bottomless Maw", "epic", "engulf", ["removal"],
        "When you summon an ally with Engulf, grant it +2|+2.",
        [ab("ally_summoned", [buff("event_unit", 2, 2)], cond=has_kw(ENGULF))],
        "a round stone mouth opening in the ground, darkness swirling inside", synergy=kw_syn(ENGULF))
W.power("rock_pile", "Rock Pile", "common", "hurl", ["removal"],
        "Game Start: Create two Boulders in hand.", [ab("game_start", [create(BOULDER), create(BOULDER)])],
        "a heap of round boulders stacked beside a giant's cave")
W.power("stampede_season", "Stampede Season", "rare", "trample", ["assault"],
        "When you summon a Beast, grant it Trample and +1|+0.",
        [ab("ally_summoned", [kw("event_unit", TRAMPLE), buff("event_unit", 1, 0)], cond=card_sub("beast"))],
        "a cloud of dust over a plain, horns visible through it", synergy=sub_syn("beast"))
W.power("war_drums", "War Drums of the Peaks", "rare", "roar", ["assault", "swarm"],
        "When you summon an ally with Roar, grant your allies +0|+1.",
        [ab("ally_summoned", [buff("all_allies", 0, 1)], cond=has_kw(ROAR))],
        "a huge drum of stretched hide on a mountain top, ashes rising around it", synergy=kw_syn(ROAR))
W.power("good_soil", "Good Soil", "common", "growth", ["empower"],
        "When you summon an ally that costs 2 or less, grant it Growth Spurt.",
        [ab("ally_summoned", [kw("event_unit", GROWTH)], cond=cmp({"stat": "cost", "of": "event_unit"}, "<=", 2))],
        "a seedling pushing up through dark rich soil, a tiny titan footprint beside it", synergy=kw_syn(GROWTH))
W.power("guild_of_masons", "Guild of Masons", "rare", "assemble", ["engine", "giants"],
        "When you summon a Smith, grant your strongest Titan +1|+1.",
        [ab("ally_summoned", [buff("strongest_ally", 1, 1, with_subtype="titan")], cond=card_sub("smith"))],
        "a stone guild crest of a hammer crossed with a chisel above a giant's eye", synergy=sub_syn("smith"))
W.power("shard_storm", "Shard Storm", "rare", "splinter", ["swarm", "removal"],
        "When an Elemental ally dies, deal 1 to the weakest enemy.",
        [ab("ally_dies", [dmg("weakest_enemy", 1)], cond=[card_sub("elemental"), ENEMY_UP])],
        "a whirlwind of glowing stone shards spinning over a battlefield", synergy=sub_syn("elemental"))
W.power("deep_roots", "Deep Roots", "common", "spine", ["bulwark"],
        "When you summon an ally that costs 5 or more, grant it +0|+3.",
        [ab("ally_summoned", [buff("event_unit", 0, 3)], cond=cmp({"stat": "cost", "of": "event_unit"}, ">=", 5))],
        "the roots of an ancient tree wrapped around a titan's stone foot")
W.power("calf_from_the_hills", "Calf from the Hills", "common", "titanborn", ["giants"],
        "Game Start: Summon a Titan Foal.", [ab("game_start", [summon(k("titan_foal"))])],
        "a small horned titan calf trotting down a grassy hill toward a camp")
W.power("giants_appetite", "Giant's Appetite", "rare", "spine", ["giants", "engine"],
        "Round Start: Your costliest unit in hand costs 1 less.",
        [ab("round_start", [op("reduce_cost", cards="costliest_hand_unit", amount=1)])],
        "a giant sitting at a feast table eating a whole roast ox in one bite")
W.power("mountain_heart", "Mountain Heart", "epic", "spine", ["giants", "bulwark"],
        "When you summon a Titan, grant it +2|+2.",
        [ab("ally_summoned", [buff("event_unit", 2, 2)], cond=card_sub("titan"))],
        "a glowing amber heart of stone beating inside a mountain", synergy=sub_syn("titan"))
W.power("shaking_ground", "Shaking Ground", "rare", "footfall", ["removal"],
        "Round Start: Deal 1 to the strongest enemy.", [ab("round_start", [dmg("strongest_enemy", 1)], cond=ENEMY_UP)],
        "loose pebbles dancing on a stone floor as something huge walks close by")
W.power("the_world_awakes", "The World Awakes", "legendary", "spine", ["giants", "empower"],
        "Round Start: Grant all allies +1|+1. When you summon a Titan, grant it Overwhelm.",
        [ab("round_start", [buff("all_allies", 1, 1)]),
         ab("ally_summoned", [kw("event_unit", "overwhelm")], cond=card_sub("titan"))],
        "a whole mountain range opening its eyes at dawn, light pouring from them")
W.power("age_of_titans", "Age of Titans", "legendary", "spine", ["giants", "engine"],
        "Round Start: Summon a Titan Foal. Your Titans in hand cost 1 less.",
        [ab("round_start", [summon(k("titan_foal")), op("reduce_cost", cards="hand_subtype:titan", amount=1)])],
        "a herd of titans walking under a red sky past a crumbling ancient city")

# ============================================================================================ relics
W.relic("titan_tooth", "Titan's Tooth", "common", "Round Start: Grant your strongest ally +1|+1.",
        [ab("round_start", [buff("strongest_ally", 1, 1)])],
        "a single huge yellowed tooth on a leather cord, carved with tiny figures", arch="giants")
W.relic("pocket_boulder", "Pocket Boulder", "common", "Game Start: Create a Boulder in hand.",
        [ab("game_start", [create(BOULDER)])], "a round grey stone that fits in a giant's pocket, painted with a smile",
        arch="removal")
W.relic("moss_blanket", "Moss Blanket", "common", "When you summon a champion, grant it +0|+3.",
        [ab("ally_summoned", [buff("event_unit", 0, 3)], cond={"type": "event_card_is_champion"})],
        "a thick folded blanket of living green moss with tiny flowers", arch="bulwark")
W.relic("stone_pillow", "Stone Pillow", "rare", "Round Start: Grant your Dormant allies +1|+0.",
        [ab("round_start", [buff("all_allies", 1, 0, with_keyword=DORMANT)])],
        "a carved stone pillow worn smooth by a giant's head, moss in its cracks", arch="bulwark", req=(DORMANT, 2))
W.relic("thunder_anklet", "Thunder Anklet", "rare", "When an ally with Footfall attacks, grant it +1|+1.",
        [ab("ally_attacks", [buff("event_unit", 1, 1)], cond=has_kw(FOOTFALL))],
        "a bronze anklet sized for a giant, crackling with blue lightning", arch="assault", req=(FOOTFALL, 2))
W.relic("shard_pouch", "Shard Pouch", "rare", "When an ally with Splinter dies, grant your Elementals +1|+0.",
        [ab("ally_dies", [buff("all_allies", 1, 0, with_subtype="elemental")], cond=has_kw(SPLINTER))],
        "a leather pouch spilling glowing amber shards of stone", arch="swarm", req=(SPLINTER, 2))
W.relic("herd_bell", "Herd Bell", "rare", "When you summon a Titan, grant your other Titans +1|+0.",
        [ab("ally_summoned", [buff("other_allies", 1, 0, with_subtype="titan")], cond=card_sub("titan"))],
        "a huge bronze bell meant to hang from a titan's neck, green with age", arch="giants", syn=("titan", 3))
W.relic("stomach_stone", "Stomach Stone", "rare", "When you summon an ally with Engulf, heal your Nexus 2.",
        [ab("ally_summoned", [heal("own_nexus", 2)], cond=has_kw(ENGULF))],
        "a smooth round stone polished by a creature's stomach, glowing faintly blue", arch="removal", req=(ENGULF, 2))
W.relic("sling_of_the_peaks", "Sling of the Peaks", "rare", "Round End: Deal 1 to the weakest enemy. Count a Hurl.",
        [ab("round_end", [dmg("weakest_enemy", 1), ctr("hurls")], cond=ENEMY_UP)],
        "a giant leather sling with a boulder still resting in its pouch", arch="removal", req=(HURL, 2))
W.relic("giant_horseshoe", "Giant's Horseshoe", "rare", "When you summon an ally with Trample, grant it +1|+1.",
        [ab("ally_summoned", [buff("event_unit", 1, 1)], cond=has_kw(TRAMPLE))],
        "a black iron horseshoe the size of a cartwheel, still hot from the forge", arch="assault", req=(TRAMPLE, 2))
W.relic("lava_horn", "Lava Horn", "rare", "When you summon an ally with Roar, grant it +1|+0.",
        [ab("ally_summoned", [buff("event_unit", 1, 0)], cond=has_kw(ROAR))],
        "a curved horn of black volcanic glass with glowing orange veins", arch="assault", req=(ROAR, 2))
W.relic("chalk_height_marks", "Chalk Height Marks", "rare", "Round End: Grant your allies with Growth Spurt +0|+1.",
        [ab("round_end", [buff("all_allies", 0, 1, with_keyword=GROWTH)])],
        "a wooden post with chalk height marks climbing ever higher", arch="empower", req=(GROWTH, 2))
W.relic("masons_plumb", "Mason's Plumb", "rare", "When you summon an ally with Assemble, draw 1 (once a round).",
        [ab("ally_summoned", [draw(1)], cond=has_kw(ASSEMBLE), per_round=1)],
        "a heavy bronze plumb bob on a cord, swinging beside a stone wall", arch="engine", req=(ASSEMBLE, 2))
W.relic("crown_of_peaks", "Crown of Peaks", "epic", "When you summon a Titan, grant it +2|+2 and Tough.",
        [ab("ally_summoned", [buff("event_unit", 2, 2), kw("event_unit", "tough")], cond=card_sub("titan"))],
        "a crown shaped like a ring of snowy mountain peaks, small enough for a human, heavy as a hill",
        arch="giants", syn=("titan", 3))
W.relic("giant_kin_ring", "Giant-Kin Ring", "epic", "When you summon a Giant, grant it +1|+1 and Overwhelm.",
        [ab("ally_summoned", [buff("event_unit", 1, 1), kw("event_unit", "overwhelm")], cond=card_sub("giant"))],
        "a stone ring big enough to wear as a bracelet, carved with giants holding hands", arch="giants",
        syn=("giant", 3))
W.relic("stone_compass", "Stone Compass", "common", "Game Start: Summon a Stone Shard.",
        [ab("game_start", [summon(SHARD)])], "a compass carved from one piece of granite, its needle a sliver of amber",
        arch="swarm")
W.relic("heart_of_the_worldspine", "Heart of the Worldspine", "legendary",
        "Round Start: Grant all allies +1|+1. When you summon a Titan or Giant, grant it +2|+2.",
        [ab("round_start", [buff("all_allies", 1, 1)]),
         ab("ally_summoned", [buff("event_unit", 2, 2)], cond={"type": "any", "conditions": [card_sub("titan"),
                                                                                          card_sub("giant")]})],
        "a huge glowing amber gem set in a cracked boulder, pulsing like a heartbeat", arch="giants")

# ============================================================================================ subtype items
W.item("titan_harness", "Titan Harness", "rare", ["unit"], "When I attack: Grant your other Titans +1|+0 this round.",
       "a huge leather and bronze harness built for a titan, hung with bells", "subtype", subtypes=["titan"],
       requires=[{"deck": "titan", "at_least": 4}],
       abilities=[ab("on_attack", [temp("other_allies", 1, 0, with_subtype="titan")])])
W.item("giants_club", "Giant's Club", "rare", ["unit"], "+2|+0 and Overwhelm.",
       "a whole pine trunk with its roots still on, used as a club", "subtype", subtypes=["giant"],
       requires=[{"deck": "giant", "at_least": 4}], power=2, keywords=["overwhelm"])
W.item("amber_core", "Amber Core", "rare", ["unit"], "+1|+1 and Splinter.",
       "a glowing amber stone the size of a fist, warm to the touch", "subtype", subtypes=["elemental"],
       requires=[{"deck": "elemental", "at_least": 4}], power=1, health=1, keywords=[SPLINTER])
W.item("beast_collar", "Beast Collar", "rare", ["unit"], "+1|+2 and Trample.",
       "a thick spiked leather collar sized for a huge beast", "subtype", subtypes=["beast"],
       requires=[{"deck": "beast", "at_least": 4}], power=1, health=2, keywords=[TRAMPLE])

# ============================================================================================ foes (tools/foes_packs.py)
W.foes = {
    "pack": "beyond", "region": "The Worldspine", "archetype": "giants", "personality": "midrange", "spells": 5,
    "style": "The Worldspine: giants, titans and the beasts that walk beside them",
    "foes": [
        ("I", "hill_clan", "Hill Clan", "Young giants looking for a fight.",
         "Big Kids", "common", "When you summon an ally, grant it +0|+1.",
         [{"trigger": "ally_summoned", "effects": [buff("event_unit", 0, 1)]}]),
        ("II", "boulder_throwers", "Boulder Throwers", "Duck.",
         "Rain of Rocks", "rare", "Round Start: Deal 1 to the weakest enemy.",
         [{"trigger": "round_start", "effects": [dmg("weakest_enemy", 1)]}]),
        ("III", "titan_herd", "Titan Herd", "The ground is shaking and it is not stopping.",
         "Stampede", "epic", "Round Start: Grant your allies +1|+1.",
         [{"trigger": "round_start", "effects": [buff("all_allies", 1, 1)]}]),
        ("eII", "sleeping_colossus_foe", "The Sleeping Colossus", "Elite. Do not wake it. You will wake it.",
         "Deep Sleep", "rare", "Round Start: Your strongest ally gets +1|+2.",
         [{"trigger": "round_start", "effects": [buff("strongest_ally", 1, 2)]}]),
        ("eIII", "maw_of_the_deep", "The Maw of the Deep", "Elite. Something enormous is breathing under the floor.",
         "Swallow", "epic", "Round Start: Your allies get +1|+0. Deal 1 to the strongest enemy.",
         [{"trigger": "round_start", "effects": [buff("all_allies", 1, 0), dmg("strongest_enemy", 1)]}]),
    ]}

# ============================================================================================ adventure (tools/pack_adventures.py)
W.adventure = {
    "id": "beyond:adv_spine_climb", "pack": "beyond", "region": "The Worldspine", "difficulty": 6, "walk": 22,
    "name": "Walk the Worldspine",
    "description": "The Worldspine is a mountain range that is also a titan, asleep for a thousand years. Cross its back "
                   "from the foothills to the peak, past the giants who live on it, before it wakes.",
    "art": {"motif": "horns", "hue": 95}, "unlock": {"adventures_won": 4},
    "boss_power": {"id": "beyond:boss_spine_quake", "name": "The Spine Stirs", "rarity": "legendary",
                   "text": "Boss power. Round Start: Your strongest ally gets +1|+1. At half health: Summon a Stone "
                           "Colossus.",
                   "abilities": [{"trigger": "round_start", "effects": [buff("strongest_ally", 1, 1)]},
                                 {"trigger": "nexus_half", "effects": [summon(COLOSSUS)]}]},
    "bosses": [("beyond:champ_ragna", "Ragna Hornbreaker", "Mid-boss: the giant who throws the mountain at you."),
               ("beyond:champ_uvvu", "Uvvu", "Mid-boss: the maw under the mountain."),
               ("beyond:champ_gaurok", "Gaurok", "Mid-boss: the volcano that roars."),
               ("beyond:champ_ommu", "Ommu", "Boss: the mountain itself, waking at last.")],
    "secret": ({"flawless": 2}, "beyond:champ_vellka", "The Unfinished Colossus",
               "Secret boss: Vellka and the colossus she has been building for forty years.",
               "base:secret_glass_choir"),
    "names": {
        "enc": [("Foothill Village", "Everyone here lives on a giant's toe."), ("Pine Ridge", "The trees are moving."),
                ("Rockslide Pass", "Something up there is throwing."), ("Herd Road", "Stay out of the footprints."),
                ("Moss Valley", "Quiet. It is sleeping."), ("Thunder Plain", "The storm walks on four legs."),
                ("Quarry Town", "They are building something big."), ("Deep Cave", "The cave is breathing."),
                ("Lava Steps", "Hot underfoot.")],
        "elite": [("The Hill Chief", "Elite: the biggest giant in the valley."),
                  ("The Black Quarry Golems", "Elite: stone that will not stay broken."),
                  ("The Thunder Herd", "Elite: a stampede in a storm."),
                  ("The Ash Choir", "Elite: fire spirits that roar in tune.")],
        "healer": ["Hot Spring", "Shepherd's Hut", "Moss Hollow"], "shop": ["Giant's Market", "Hill Trader", "Bone Bazaar"],
        "item": ["Mason's Yard", "Titan Smithy"], "power": ["Old Shrine", "Standing Stones"],
        "treasure": ["Giant's Hoard", "Buried Chest"], "relic": ["Titan Grave", "Sleeping Temple"],
        "upgrade": ["Stone Forge"], "removal": ["Rock Crusher"], "gold": ["Gold Seam"]}}

# Grenna's and Vellka's engines run away in an enemy's hands.
W.enemy_skip = {k("splitstone"), k("raise_the_colossus"), k("crater_playground"), k("sunless_lake"),
                k("standing_stones"), k("pebble_sprite"), k("cradle_of_moss"), k("awakening_tremor")}

# ============================================================================================ pictures, music, lore
W.region_art = ("an invented land of colossal mountain-sized titans, a mountain range that is the back of a sleeping "
                "giant, forests and villages on its shoulders, misty valleys, waterfalls, and huge stone figures walking "
                "across plains at sunrise")
W.lore = {"lore": "A land of mountains that are not quite mountains. The Worldspine is a titan asleep for a thousand "
                  "years, and on its back live the giants, the herds and the little people who farm its moss.",
          "unit": ["Big things grow slowly. Then very fast.", "Every hill here has a heartbeat, if you listen long enough.",
                   "They do not fight. They just keep walking."],
          "spell": ["The mountain moved, and the map was wrong forever.",
                    "Somewhere a titan rolled over in its sleep. Somewhere a valley was gone."]}
# CC0 music from OpenGameArt (licence checked on each page, 2026-12-07): (key, region, kind, title, author, page, file, inner)
W.music = [
    ("spine_map", "The Worldspine", "map", "Ancient Mysteries", "sperrylion", "ancient-mysteries", "ancient_mysteries.ogg",
     None),
    ("spine_battle", "The Worldspine", "battle", "Epic Combat", "Chester01", "epic-combat", "epic_combat.ogg", None),
]
