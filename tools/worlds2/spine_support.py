"""The Worldspine support cards, eight per champion (Thomas, 2026-12-07: eight support cards for every new champion).
Each card names something of its champion's plan (keyword, subtype, token or counter) so tools/kit_audit.py sees it fit."""
from worlds2.build import k, ab
from worlds2.spine import (support, DORMANT, FOOTFALL, SPLINTER, TITANBORN, ENGULF, HURL, TRAMPLE, ROAR, GROWTH,
                           ASSEMBLE, SHARD, BOULDER, ENEMY_UP)
from star_rewrite import dmg, heal, buff, temp, kw, tkw, draw, summon, create, stun, op, ctr, has_kw, card_sub, N, cmp

# ---------------------------------------------------------------------------------------------------- Ommu (Dormant)
B = support("ommu")
B.unit("hollow_log_bear", "Hollow Log Bear", 1, 1, 3, [DORMANT], "", [], "common", ["beast"],
       "a big brown bear asleep inside a hollow mossy log, snow settling on its nose")
B.spell("lullaby_of_stone", "Lullaby of Stone", 1, "burst", "Grant an ally +1|+2 and Dormant.",
        [buff("chosen", 1, 2), kw("chosen", DORMANT)], "common",
        "a shepherd singing softly to a hill-sized sleeping giant, the notes glowing amber in the dusk",
        target="ally_unit")
B.unit("dream_keeper", "Dream Keeper", 2, 2, 3, [], "When summoned: Grant your Dormant allies +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_keyword=DORMANT)])], "common", ["acolyte"],
       "an old woman with a lantern walking along a sleeping titan's arm, checking its breathing")
B.unit("barrow_sleeper", "Barrow Sleeper", 3, 2, 6, [DORMANT, "tough"], "", [], "common", ["giant"],
       "a stone giant asleep inside a grassy burial mound, one huge foot sticking out of the turf")
B.spell("rude_awakening", "Rude Awakening", 3, "fast", "Grant your Dormant allies +2|+0 this round. They lose Dormant.",
        [temp("all_allies", 2, 0, with_keyword=DORMANT), op("remove_keyword", target="all_allies", keyword=DORMANT),
         ctr("wakes", 2)], "rare",
        "a ring of giants jolting awake at once, boulders and turf flying off their backs")
B.landmark("standing_stones", "Standing Stones", 2, "Round Start: Grant your Dormant allies +0|+2.",
           [ab("round_start", [buff("all_allies", 0, 2, with_keyword=DORMANT)])], "rare",
           "a circle of tall standing stones that are really the fingers of a buried titan's hand")
B.unit("deep_root_titan", "Deep Root Titan", 4, 3, 7, [DORMANT], "When summoned: Grant your other Titans +0|+2.",
       [ab("on_summon", [buff("other_allies", 0, 2, with_subtype="titan")])], "rare", ["titan"],
       "a titan half-sunk in the earth with tree roots growing through its stone chest")
B.unit("ancient_sleeper", "The Ancient Sleeper", 7, 6, 12, [DORMANT, "tough"],
       "When I wake, grant all allies +2|+2.",
       [ab("on_attack", [buff("all_allies", 2, 2)])], "epic", ["titan"],
       "a titan the size of a mountain range opening one enormous eye, the sky reflected in it")

# ---------------------------------------------------------------------------------------------------- Hrafa (Footfall)
B = support("hrafa")
B.unit("stormhoof_colt", "Stormhoof Colt", 1, 2, 1, [FOOTFALL], "", [], "common", ["beast"],
       "a young storm-grey horse giant galloping over a ridge, small sparks under its hooves")
B.spell("earthshake", "Earthshake", 1, "fast", "Deal 1 to all enemies. Count a Footfall.",
        [dmg("all_enemies", 1), ctr("footfalls")], "common",
        "a giant foot stamping on a plain, a ring of cracks and dust racing out across the grass")
B.unit("thunder_herald", "Thunder Herald", 2, 2, 3, [], "When summoned: Grant an ally Footfall.",
       [ab("on_summon", [kw("strongest_ally", FOOTFALL)])], "common", ["acolyte"],
       "a herald blowing a horn of storm-cloud bone, lightning answering from the mountains")
B.unit("cliff_strider", "Cliff Strider", 3, 3, 4, [FOOTFALL], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 1)], cond=ENEMY_UP)], "common", ["giant"],
       "a long-legged giant stepping from cliff to cliff across a gorge, rocks falling below")
B.spell("stampede_of_storms", "Stampede of Storms", 3, "slow", "Grant your allies Footfall and +1|+0.",
        [kw("all_allies", FOOTFALL), buff("all_allies", 1, 0)], "rare",
        "a herd of storm titans charging over a plain, lightning dancing between their horns")
B.landmark("stormfront_ridge", "Stormfront Ridge", 2, "Round Start: Deal 2 to the strongest enemy.",
           [ab("round_start", [dmg("strongest_enemy", 2), ctr("footfalls")], cond=ENEMY_UP)], "rare",
           "a high ridge always under a thundercloud, lightning striking the same peak again and again")
B.unit("rumble_giant", "Rumble Giant", 4, 4, 5, [FOOTFALL, "tough"], "", [], "rare", ["titan"],
       "a broad-shouldered titan walking through a valley, every step shaking pebbles off the cliffs")
B.unit("skyquake_titan", "Skyquake Titan", 6, 6, 7, [FOOTFALL, "overwhelm"],
       "When summoned: Stun the strongest enemy.",
       [ab("on_summon", [stun("strongest_enemy")], cond=ENEMY_UP)], "epic", ["titan"],
       "a titan wrapped in a living thunderstorm, its footsteps cracking the earth into glowing lines")

# ---------------------------------------------------------------------------------------------------- Grenna (Splinter)
B = support("grenna")
B.unit("gravel_imp", "Gravel Imp", 1, 1, 2, [SPLINTER], "", [], "common", ["elemental"],
       "a grinning little creature of loose gravel juggling three pebbles")
B.spell("quarry_blast", "Quarry Blast", 2, "fast", "Kill an ally. Deal 4 to the strongest enemy.",
        [op("kill", target="chosen"), dmg("strongest_enemy", 4)], "common",
        "a blast of rock and dust in a quarry, shards of stone flying toward a distant enemy",
        target="ally_unit")
B.unit("shard_mother", "Shard Mother", 2, 2, 3, [], "When an ally dies, grant your Elementals +1|+0.",
       [ab("ally_dies", [buff("all_allies", 1, 0, with_subtype="elemental")])], "common", ["elemental"],
       "a stone woman with a cloak of glittering shards, small rock creatures clinging to her skirts")
B.unit("crumbling_sentinel", "Crumbling Sentinel", 3, 3, 3, [SPLINTER, "tough"], "", [], "common", ["giant"],
       "a cracked stone guardian standing in a pass, flakes of rock falling with every breath")
B.spell("rockfall", "Rockfall", 3, "slow", "Summon three Stone Shards.",
        [summon(SHARD, 3)], "rare",
        "a hillside giving way and the falling boulders landing on their feet as little stone creatures")
B.landmark("shard_quarry_pit", "Shardstone Pit", 2, "Round Start: Summon a Stone Shard. When an ally with Splinter dies, draw 1 (once a round).",
           [ab("round_start", [summon(SHARD)]), ab("ally_dies", [draw(1)], cond=has_kw(SPLINTER), per_round=1)], "rare",
           "a deep open pit of broken shards that glow amber, as if every stone in it were alive")
B.unit("avalanche_titan", "Avalanche Titan", 5, 5, 5, [SPLINTER, "overwhelm"],
       "When summoned: Grant your Elementals +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_subtype="elemental")])], "rare", ["titan"],
       "a titan made of a moving avalanche, snow and boulders pouring off it as it walks")
B.unit("broken_mountain", "The Broken Mountain", 7, 7, 7, [SPLINTER, "tough"],
       "When summoned: Summon two Stone Shards.",
       [ab("on_summon", [summon(SHARD, 2)])], "epic", ["titan"],
       "a titan that is half a shattered mountain, its broken side spilling a crowd of little stone creatures")

# ---------------------------------------------------------------------------------------------------- Kethra (Titanborn)
TITANS = {"subtype_count": "titan"}
B = support("kethra")
B.unit("herd_runner", "Herd Runner", 1, 2, 1, [], "When summoned: Draw a Titan.",
       [ab("on_summon", [draw(1, subtype="titan")])], "common", ["acolyte"],
       "a young girl in red leathers running ahead of a herd of huge horned titans, waving a bone flute")
B.unit("titan_foal", "Titan Foal", 2, 2, 3, [TITANBORN], "", [], "common", ["titan"],
       "a horned titan foal the size of a barn trotting beside its mother through tall grass")
B.spell("herd_song", "Herd Song", 2, "burst", "Grant your Titans +1|+1.",
        [buff("all_allies", 1, 1, with_subtype="titan")], "common",
        "a ring of singers in bone masks chanting under the stars as titans gather in the dark")
B.unit("bone_flute_elder", "Bone-Flute Elder", 3, 3, 4, [], "When you summon a Titan, grant it +1|+0.",
       [ab("ally_summoned", [buff("event_unit", 1, 0)], cond=card_sub("titan"))], "common", ["acolyte"],
       "an old herder playing a long flute carved from a titan's rib, a huge horned head bowed beside him")
B.unit("wandering_titan", "Wandering Titan", 4, 4, 5, [TITANBORN], "", [], "common", ["titan"],
       "a lone horned titan walking a stone road at sunset, a caravan of carts riding on its back")
B.landmark("herd_camp", "Herd Camp", 1, "Round Start: Your Titans in hand cost 1 less.",
           [ab("round_start", [op("reduce_cost", cards="hand_subtype:titan", amount=1)])], "rare",
           "a ring of hide tents between the legs of resting titans, cooking fires glowing at dusk")
B.spell("calling_of_the_herd", "Calling of the Herd", 4, "slow", "Summon a Titan Foal. Grant your Titans +1|+1.",
        [summon(k("titan_foal")), buff("all_allies", 1, 1, with_subtype="titan")], "rare",
        "a herd of titans answering a horn call, cresting a hill one after another against the dawn")
B.unit("herd_matriarch", "Herd Matriarch", 6, 6, 7, [TITANBORN, "tough"],
       "When summoned: Draw a Titan.",
       [ab("on_summon", [draw(1, subtype="titan")])], "epic", ["titan"],
       "an enormous old horned titan leading the herd, her horns hung with the charms of a hundred tribes")

# ---------------------------------------------------------------------------------------------------- Uvvu (Engulf)
B = support("uvvu")
B.unit("cave_eel", "Cave Eel", 1, 2, 2, [], "When summoned: The strongest enemy gets -1|-0 this round.",
       [ab("on_summon", [temp("strongest_enemy", -1, 0)], cond=ENEMY_UP)], "common", ["beast"],
       "a pale glowing eel slipping through black water in a cave, its jaws full of needle teeth")
B.spell("swallowed_whole", "Swallowed Whole", 3, "slow", "Kill the weakest enemy. Count an Engulf.",
        [op("kill", target="weakest_enemy"), ctr("engulfs")], "common",
        "a huge maw rising out of a dark lake and closing around a lone warrior on the shore")
B.unit("pit_maw", "Pit Maw", 2, 2, 3, [ENGULF], "", [], "common", ["beast"],
       "a round fleshy mouth opening in a cave floor, ringed with stone teeth")
B.spell("dark_water", "Dark Water", 2, "fast", "Deal 3 to an enemy. Count an Engulf.",
        [dmg("chosen", 3), ctr("engulfs")], "common",
        "black water rising in a cave and pulling a torch-bearer down, the torch hissing out",
        target="enemy_unit")
B.unit("blind_hunter", "Blind Hunter", 3, 3, 4, [], "When summoned: Deal 2 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 2)], cond=ENEMY_UP)], "rare", ["beast"],
       "a white eyeless cave beast sniffing the air, its long claws scraping the rock")
B.landmark("echoing_gullet", "Echoing Gullet", 3, "Round Start: Deal 1 to all enemies with 2 or less Power.",
           [ab("round_start", [dmg("all_enemies", 1, max_power=2)], cond=ENEMY_UP)], "rare",
           "a vast cave shaped like a throat, dripping, with faint screams echoing from deep below")
B.unit("lake_leviathan", "Lake Leviathan", 5, 5, 6, [ENGULF, "tough"], "", [], "rare", ["beast"],
       "a huge pale leviathan surfacing in an underground lake, a boat in its open jaws")
B.spell("the_deep_feeds", "The Deep Feeds", 6, "slow", "Kill the two weakest enemies. Count 2 Engulfs.",
        [op("kill", target="weakest_enemy"), op("kill", target="weakest_enemy"), ctr("engulfs", 2)], "epic",
        "two great maws rising from a black cave lake at once, the water boiling around them")

# ---------------------------------------------------------------------------------------------------- Ragna (Hurl)
B = support("ragna")
B.unit("pebble_slinger", "Pebble Slinger", 1, 1, 2, [], "When summoned: Create a Boulder in hand.",
       [ab("on_summon", [create(BOULDER)])], "common", ["giant"],
       "a small young giant with a sling of rope practising on tree stumps")
B.spell("double_throw", "Double Throw", 2, "fast", "Deal 3 to an enemy and 1 to the enemy Nexus. Count a Hurl.",
        [dmg("chosen", 3), dmg("enemy_nexus", 1), ctr("hurls")], "common",
        "two boulders flying side by side over a battlefield, one at a soldier and one at a gate",
        target="enemy_unit")
B.unit("rock_hauler", "Rock Hauler", 2, 2, 4, [HURL], "", [], "common", ["giant"],
       "a stooped giant carrying a basket of boulders on his back, a long pipe in his teeth")
B.unit("peak_thrower", "Peak Thrower", 4, 4, 4, [HURL], "When summoned: Create a Boulder in hand.",
       [ab("on_summon", [create(BOULDER)])], "common", ["giant"],
       "a giant on a summit tearing the top off the mountain to throw it")
B.landmark("rubble_slope", "Rubble Slope", 2, "Round End: Deal 2 to the weakest enemy. Count a Hurl.",
           [ab("round_end", [dmg("weakest_enemy", 2), ctr("hurls")], cond=ENEMY_UP)], "rare",
           "a steep slope of broken boulders that roll down at intruders with a rumble")
B.spell("landslide_volley", "Landslide Volley", 4, "slow", "Deal 2 to every enemy. Count a Hurl.",
        [dmg("all_enemies", 2), ctr("hurls")], "rare",
        "a whole hillside of boulders hurled at once, raining over a marching army")
B.unit("crag_champion", "Crag Champion", 5, 5, 5, [HURL, "challenger"], "When I attack, create a Boulder in hand.",
       [ab("on_attack", [create(BOULDER)])], "rare", ["giant"],
       "a scarred giant warrior with a horned helm hefting a boulder over her head")
B.unit("titan_of_the_quarries", "Titan of the Quarries", 7, 7, 8, [HURL, "overwhelm"],
       "When summoned: Create two Boulders in hand.",
       [ab("on_summon", [create(BOULDER), create(BOULDER)])], "epic", ["titan"],
       "a titan wading through a quarry, scooping up a fistful of boulders like pebbles")

# ---------------------------------------------------------------------------------------------------- Brunhar (Trample)
B = support("brunhar")
B.unit("dust_runner", "Dust Runner", 1, 2, 1, [TRAMPLE], "", [], "common", ["beast"],
       "a lean horned plains beast kicking up a long trail of dust at full gallop")
B.spell("lowered_horns", "Lowered Horns", 1, "burst", "Grant an ally +2|+0 and Overwhelm this round.",
        [temp("chosen", 2, 0), tkw("chosen", "overwhelm")], "common",
        "a giant beast lowering its huge iron-tipped horns toward a shield wall", target="ally_unit")
B.unit("plains_bison", "Plains Bison", 2, 3, 2, [TRAMPLE], "", [], "common", ["beast"],
       "a shaggy bison as big as a house charging through tall grass")
B.unit("horn_breaker", "Horn Breaker", 3, 3, 3, [TRAMPLE, "overwhelm"], "", [], "common", ["titan"],
       "a horned titan crashing straight through a wooden fort wall")
B.spell("open_plains", "Open Plains", 2, "fast", "Grant your allies with Trample +2|+1 this round.",
        [temp("all_allies", 2, 1, with_keyword=TRAMPLE)], "rare",
        "an endless golden plain under a huge sky, a stampede on the horizon")
B.landmark("war_trail", "War Trail", 2, "Round Start: Grant your strongest ally Trample and +1|+0.",
           [ab("round_start", [kw("strongest_ally", TRAMPLE), buff("strongest_ally", 1, 0)])], "rare",
           "a wide road churned into mud by giant hooves, broken banners trampled along it")
B.unit("thunder_ox", "Thunder Ox", 4, 5, 4, [TRAMPLE, "overwhelm"], "When I strike the enemy Nexus, draw 1.",
       [ab("on_nexus_strike", [draw(1)], per_round=1)], "rare", ["beast"],
       "a huge black ox with lightning crackling between its horns, smoke rising from its hooves")
B.unit("great_stampede", "Leader of the Stampede", 6, 7, 6, [TRAMPLE, "overwhelm"],
       "When summoned: Grant your allies Trample.",
       [ab("on_summon", [kw("all_allies", TRAMPLE)])], "epic", ["titan"],
       "a titan bull at the head of a stampede of giant beasts, the ground shaking under them")

# ---------------------------------------------------------------------------------------------------- Gaurok (Roar)
B = support("gaurok")
B.unit("cinder_pup", "Cinder Pup", 1, 2, 1, [ROAR], "", [], "common", ["elemental"],
       "a small dog made of glowing coals howling at a volcano, sparks flying from its mouth")
B.spell("volcanic_howl", "Volcanic Howl", 2, "fast", "Grant your allies +2|+1 this round. Count a Roar.",
        [temp("all_allies", 2, 1), ctr("roars")], "common",
        "a volcano roaring into the night, a ring of glowing ash rushing out over the slopes")
B.unit("magma_drummer", "Magma Drummer", 2, 2, 3, [ROAR], "", [], "common", ["giant"],
       "a giant beating a drum of hardened lava with two stone clubs, sparks flying")
B.unit("lava_brute", "Lava Brute", 3, 4, 3, [ROAR], "", [], "common", ["elemental"],
       "a hulking brute of cooling lava, its cracks glowing orange as it bellows")
B.landmark("smoking_vent", "Smoking Vent", 1, "When you summon an ally with Roar, grant it +2|+1.",
           [ab("ally_summoned", [buff("event_unit", 2, 1)], cond=has_kw(ROAR))], "rare",
           "a hissing volcanic vent in black rock, smoke shaped like a roaring face")
B.spell("eruption", "Eruption", 4, "slow", "Deal 2 to all enemies. Grant your allies +1|+0 this round.",
        [dmg("all_enemies", 2), temp("all_allies", 1, 0), ctr("roars")], "rare",
        "a mountain blowing its top, lava bombs raining on an army below")
B.unit("ember_chorus", "Ember Chorus", 4, 4, 5, [ROAR], "When summoned: Grant your allies +0|+1.",
       [ab("on_summon", [buff("all_allies", 0, 1)])], "rare", ["elemental"],
       "a choir of fire spirits singing in a glowing lava cave, their voices shaking the rock")
B.unit("caldera_titan", "Caldera Titan", 6, 6, 6, [ROAR, "overwhelm"], "When summoned: Grant your allies +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1)])], "epic", ["titan"],
       "a titan with a volcano crater for a back, roaring as lava pours over its shoulders")

# ---------------------------------------------------------------------------------------------------- Tiko (Growth Spurt)
B = support("tiko")
B.unit("seedling_giant", "Seedling Giant", 1, 1, 3, [GROWTH], "", [], "common", ["giant"],
       "a little giant child with a seedling growing from its head, holding a watering can")
B.spell("growing_pains", "Growing Pains", 1, "burst", "Grant an ally +1|+1 and Growth Spurt.",
        [buff("chosen", 1, 1), kw("chosen", GROWTH)], "common",
        "a giant child measuring itself against a cliff, chalk marks going higher and higher",
        target="ally_unit")
B.unit("playground_friend", "Playground Friend", 2, 2, 3, [], "When summoned: Grant your allies with Growth Spurt +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_keyword=GROWTH)])], "common", ["beast"],
       "a giant friendly beetle letting giant children ride on its back")
B.unit("cartwheel_titan", "Cartwheel Titan", 3, 3, 3, [GROWTH], "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "common", ["titan"],
       "a huge round boulder-shaped titan rolling down a grassy valley like a wheel, flattening a row of trees")
B.landmark("tiko_meadow", "Sunny Meadow", 2, "Round Start: Grant your weakest ally Growth Spurt.",
           [ab("round_start", [kw("weakest_ally", GROWTH)])], "rare",
           "a sunny meadow full of giant flowers taller than houses, butterflies the size of birds")
B.spell("snack_time", "Snack Time", 3, "slow", "Grant your allies with Growth Spurt +2|+2.",
        [buff("all_allies", 2, 2, with_keyword=GROWTH)], "rare",
        "a picnic blanket as big as a field spread with giant apples and loaves, huge stone hands reaching in from the edges")
B.unit("teen_titan", "Gangly Titan", 4, 4, 4, [GROWTH, "tough"], "", [], "rare", ["titan"],
       "a lanky teenage titan with arms too long for its body, bumping its head on a cloud")
B.unit("grown_up_titan", "All Grown Up", 6, 6, 6, [GROWTH, "overwhelm"],
       "When summoned: Grant your allies Growth Spurt.",
       [ab("on_summon", [kw("all_allies", GROWTH)])], "epic", ["titan"],
       "a fully grown titan looking down kindly at a group of tiny titan children at its feet")

# ---------------------------------------------------------------------------------------------------- Vellka (Assemble)
B = support("vellka")
B.unit("apprentice_mason", "Apprentice Mason", 1, 1, 2, [ASSEMBLE], "", [], "common", ["smith"],
       "a young apprentice with a chisel and mallet carving a giant stone eye")
B.spell("blueprints", "Blueprints", 1, "burst", "Draw 1. Count 2 Parts.",
        [draw(1), ctr("parts", 2)], "common",
        "huge blueprints of a stone colossus spread over a table, weighed down with tools")
B.unit("rope_crew", "Rope Crew", 2, 2, 3, [ASSEMBLE], "When summoned: Draw 1 if you have a Titan.",
       [ab("on_summon", [draw(1)], cond=cmp(TITANS, ">=", 1))], "common", ["smith"],
       "a crew of workers hauling a stone arm up a scaffold with ropes and pulleys")
B.unit("forge_golem", "Forge Golem", 3, 3, 4, [ASSEMBLE], "When summoned: Create a Blueprints in hand.",
       [ab("on_summon", [create(k("blueprints"))])], "common", ["construct"],
       "a squat golem of brick and bronze working a bellows in a stone forge")
B.landmark("great_workshop", "Great Workshop", 3, "Round Start: Grant your strongest Titan +1|+1. Count a Part.",
           [ab("round_start", [buff("strongest_ally", 1, 1, with_subtype="titan"), ctr("parts")])], "rare",
           "a vast workshop built into a cliff, a half-built colossus standing in its scaffolds")
B.spell("final_rivet", "Final Rivet", 3, "fast", "Grant an ally +3|+3. Count 2 Parts.",
        [buff("chosen", 3, 3), ctr("parts", 2)], "rare",
        "a giant glowing rivet being hammered into the chest of a stone colossus", target="ally_unit")
B.unit("chief_engineer", "Chief Engineer", 4, 4, 4, [ASSEMBLE], "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "rare", ["smith"],
       "a grey-bearded engineer with a measuring rod pointing up at a colossus head being lowered by cranes")
B.unit("walking_fortress", "Walking Fortress", 7, 7, 9, [ASSEMBLE, "tough"],
       "When summoned: Create a Blueprints in hand.",
       [ab("on_summon", [create(k("blueprints"))])], "epic", ["construct"],
       "a colossus built as a walking stone fortress, towers on its shoulders and a gate in its chest")
