"""General cards batch 1 (gameplay overhaul Phase 2): 85 new base reward cards, nine for each base region and four
for the thin Thievery and Landmarks buckets. Original designs. About half the units do something when summoned,
several pay off the region's unit subtypes, and some damage spells have Siege (they may hit the enemy Nexus).

    python tools/general_cards_base.py        writes content/base/cards/general_overhaul1.json + picture subjects

They are "reward_pool" cards: they join every adventure's card pool (AdventureRun._pool) without editing pools.
The JSON is the source of truth after tuning; to rebuild, delete the fragment and re-run.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, count_sub, create, dmg, draw, drain, grant, heal, op, perm, stacks,
                            summon, temp, when, wording_problems)

B = Batch("base", "general_overhaul1")
OTHER = cond("event_is_other")

# ---------------------------------------------------------------------------------------------- Crimson Reach
B.at("Crimson Reach", motif="blade")
B.unit("vein_oath_squire", "Vein-Oath Squire", 1, 2, 3, [],
       "When summoned: Deal 1 to me and grant me +2|+0.",
       [ab("on_summon", [dmg("self", 1), perm("self", 2, 0)])], "common", ["bloodsworn"],
       "a young squire in red-lacquered armour kneeling to swear an oath on her sword, red runes glowing along the steel")
B.unit("pitside_bookmaker", "Pitside Bookmaker", 2, 2, 3, [],
       "When an ally kills a unit, grant it +1|+1.",
       [ab("ally_kills", [perm("event_unit", 1, 1)])], "common", ["gladiator"],
       "a grinning bookmaker in a stained waistcoat chalking odds on a slate beside a sand fighting pit")
B.unit("crimson_cantor", "Crimson Cantor", 3, 3, 3, [],
       "When summoned: Grant your other Bloodsworn +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="bloodsworn")])], "rare", ["bloodsworn"],
       "a hooded war-singer with ritual scars down her arms, chanting as red mist rises from warriors around her")
B.unit("arena_tyro", "Arena Tyro", 2, 3, 2, ["challenger"],
       "When I kill a unit, heal your Nexus 2.",
       [ab("on_kill", [heal("own_nexus", 2)])], "common", ["gladiator"],
       "an eager young pit fighter with a net and trident pointing at a rival across the sand")
B.unit("scarred_pitlord", "Scarred Pitlord", 5, 5, 6, ["challenger"],
       "When summoned: Grant your other Gladiators Challenger.",
       [ab("on_summon", [grant("other_allies", "challenger", with_subtype="gladiator")])], "epic", ["gladiator"],
       "a massive scarred arena champion raising a chained axe as the crowd above the pit roars")
B.unit("bleedtide_berserker", "Bleedtide Berserker", 4, 5, 4, ["gloom"],
       "When summoned: Deal 2 to your Nexus. Draw 1.",
       [ab("on_summon", [dmg("own_nexus", 2), draw(1)])], "rare", ["bloodsworn"],
       "a wild-eyed berserker with blood-red war paint howling, red tide water churning at his feet")
B.spell("red_wager", "Red Wager", 2, "fast", "Deal 1 to an ally, then grant it +3|+1.",
        [dmg("chosen", 1), perm("chosen", 3, 1)], "common",
        "a fighter clenching a fist around a blade so blood runs down, red power flaring up her arm", target="ally_unit")
B.spell("gutting_lunge", "Gutting Lunge", 3, "slow", "Deal 4 to an enemy or the enemy Nexus.",
        [dmg("chosen", 4)], "common", "a duelist lunging through a foe with a long crimson-glowing blade",
        target="enemy_unit", kw=["siege"])
B.landmark("bloodsand_ring", "The Bloodsand Ring", 3,
           "Round Start: Grant your weakest ally +1|+0 and Challenger this round.",
           [ab("round_start", [temp("weakest_ally", 1, 0), grant("weakest_ally", "challenger", "round")])], "rare",
           "a sunken circular fighting arena of red sand ringed by tiers of torchlit stone seats")

# ---------------------------------------------------------------------------------------------- Iron Dominion
B.at("Iron Dominion", motif="banner")
B.unit("pike_drill_recruit", "Pike-Drill Recruit", 1, 1, 2, [],
       "When summoned: If you have another Soldier, grant me +1|+2.",
       [ab("on_summon", [when(perm("self", 1, 2), cmp(count_sub("soldier"), ">=", 2))])], "common", ["soldier"],
       "a nervous recruit in an oversized helmet bracing a long pike in a drilled line of spears")
B.unit("shieldwall_veteran", "Shieldwall Veteran", 3, 2, 5, ["tough"],
       "When an ally blocks, grant it +0|+2 this round.",
       [ab("ally_blocks", [temp("event_unit", 0, 2)])], "common", ["soldier"],
       "a grizzled soldier locking a heavy tower shield with the shields of the line beside him")
B.unit("standard_drummer", "Standard Drummer", 2, 2, 3, [],
       "When summoned: Grant your other Soldiers +1|+0.",
       [ab("on_summon", [perm("other_allies", 1, 0, with_subtype="soldier")])], "common", ["soldier"],
       "a drummer boy beating a marching drum under a grey-blue legion banner")
B.unit("oath_lancer", "Oath Lancer", 4, 4, 4, ["oathbound"],
       "When I attack: I get +1|+0 this round for each Knight you have.",
       [ab("on_attack", [temp("self", count_sub("knight"), 0)])], "rare", ["knight"],
       "an armoured knight on a barded warhorse lowering a pennoned lance for the charge")
B.unit("supply_sergeant", "Supply Sergeant", 3, 3, 3, [],
       "When summoned: Summon the first Soldier costing 2 or less from your deck.",
       [ab("on_summon", [op("recruit", count=1, max_cost=2, subtype="soldier")])], "rare", ["soldier"],
       "a stout sergeant with a ledger and supply crates waving recruits forward through a camp gate")
B.unit("banneret_of_the_ninth", "Banneret of the Ninth", 6, 5, 6, [],
       "When summoned: Grant your other Knights and Soldiers +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="knight"), perm("other_allies", 1, 1, with_subtype="soldier")])],
       "epic", ["knight"],
       "a commanding knight-banneret raising a great numbered standard as rank after rank of soldiers cheer")
B.spell("close_the_ranks", "Close the Ranks", 2, "burst", "Grant your allies +0|+2 this round. Your Soldiers also get +1|+0.",
        [temp("all_allies", 0, 2), temp("all_allies", 1, 0, with_subtype="soldier")], "common",
        "a wall of interlocked shields closing as arrows rain down on it")
B.spell("lance_charge", "Lance Charge", 2, "fast", "Grant an ally +3|+2 and Overwhelm this round.",
        [temp("chosen", 3, 2), grant("chosen", "overwhelm", "round")], "common",
        "a knight's lance shattering a shield wall in a burst of splinters", target="ally_unit")
B.landmark("barracks_yard", "Barracks Yard", 3, "Round Start: Summon a Legion Soldier.",
           [ab("round_start", [summon("base:legion_soldier")])], "rare",
           "a walled barracks courtyard where soldiers drill in neat rows under fluttering banners")

# ---------------------------------------------------------------------------------------------- Frostmere
B.at("Frostmere", motif="snowflake")
B.unit("sleetcaller", "Sleetcaller", 2, 2, 3, [],
       "When summoned: Frostbite the strongest enemy.",
       [ab("on_summon", [op("frostbite", target="strongest_enemy")])], "common", ["rimeborn"],
       "a pale shaman in white furs calling a stinging sleet storm down with an antler staff")
B.unit("glacier_hauler", "Glacier Hauler", 3, 2, 6, ["tough"],
       "When an enemy is Frostbitten, grant me +1|+0.",
       [ab("enemy_frostbitten", [perm("self", 1, 0)])], "common", ["giant"],
       "a hulking blue-skinned giant dragging a sledge of ice blocks across a frozen pass")
B.unit("drift_giant", "Drift Giant", 5, 6, 6, ["overwhelm"],
       "When summoned: Grant your other Giants +2|+2.",
       [ab("on_summon", [perm("other_allies", 2, 2, with_subtype="giant")])], "rare", ["giant"],
       "a towering snow-covered giant striding through a blizzard, snowdrifts pouring off its shoulders")
B.unit("rimeborn_elder", "Rimeborn Elder", 4, 3, 5, [],
       "Round End: Frostbite the strongest enemy.",
       [ab("round_end", [op("frostbite", target="strongest_enemy")])], "rare", ["rimeborn"],
       "an ancient frost-bearded elder seated on an ice throne, breath freezing in the air before him")
B.unit("whiteout_stalker", "Whiteout Stalker", 3, 3, 2, ["elusive"],
       "When I strike the enemy Nexus: Frostbite the strongest enemy.",
       [ab("on_nexus_strike", [op("frostbite", target="strongest_enemy")])], "common", ["rimeborn", "hunter"],
       "a white-cloaked hunter vanishing into a whiteout, only her pale eyes visible")
B.unit("cragborn_titan", "Cragborn Titan", 8, 8, 9, ["titanic", "overwhelm"],
       "When summoned: Frostbite all enemies.",
       [ab("on_summon", [op("frostbite", target="all_enemies")])], "epic", ["giant"],
       "a mountain-sized titan of ice and black rock rising from a glacier, frost blasting outward")
B.spell("rime_lash", "Rime Lash", 1, "fast", "Frostbite an enemy. Draw 1.",
        [op("frostbite", target="chosen"), draw(1)], "common",
        "a whip of freezing wind lashing a warrior and coating him in frost", target="enemy_unit")
B.spell("glacial_shatter", "Glacial Shatter", 3, "slow", "Deal 4 to all Frostbitten enemies.",
        [dmg("frostbitten_enemies", 4)], "rare",
        "frozen warriors cracking apart into ice shards under a blow of blue light")
B.landmark("the_long_cairn", "The Long Cairn", 4, "Round Start: Grant your Giants +1|+1.",
           [ab("round_start", [perm("all_allies", 1, 1, with_subtype="giant")])], "rare",
           "a long line of enormous standing stones half-buried in snow, giants' handprints carved into them")

# ---------------------------------------------------------------------------------------------- Gearhaven
B.at("Gearhaven", motif="gear")
B.unit("sprocket_hatchling", "Sprocket Hatchling", 1, 1, 2, [],
       "When summoned: Create a Fleeting Spark in hand.",
       [ab("on_summon", [create("base:spark", fleeting=True)])], "common", ["construct"],
       "a tiny clockwork beetle hatching from a brass egg, sparks crackling from its antennae")
B.unit("assembly_foreman", "Assembly Foreman", 3, 2, 5, [],
       "When you summon another Construct, grant it +1|+1.",
       [ab("ally_summoned", [perm("event_unit", 1, 1)], [OTHER, cond("event_card_subtype", subtype="construct")])],
       "rare", ["inventor"],
       "a goggled foreman with a megaphone directing clanking automatons off an assembly line")
B.unit("riveted_sentinel", "Riveted Sentinel", 2, 2, 3, ["barrier"],
       "When I survive damage, grant me +1|+1.",
       [ab("on_survive_damage", [perm("self", 1, 1)])], "common", ["construct"],
       "a squat riveted iron guard automaton with a glowing furnace chest standing in a doorway")
B.unit("calibrator_savant", "Calibrator Savant", 3, 3, 4, [],
       "When you cast a spell, grant your Constructs +1|+0 this round.",
       [ab("spell_cast", [temp("all_allies", 1, 0, with_subtype="construct")])], "common", ["inventor"],
       "a young inventor adjusting dials on a humming crystal device while automatons hum to life")
B.unit("patchwork_golem", "Patchwork Golem", 4, 4, 5, ["last_breath"],
       "Last Breath: Summon a Lab Drone.",
       [ab("on_death", [summon("base:lab_drone")])], "rare", ["construct"],
       "a lumbering golem of mismatched plates and pipes, small drones clinging to its back")
B.unit("steamforged_juggernaut", "Steamforged Juggernaut", 6, 6, 7, ["overwhelm"],
       "When summoned: Grant your other Constructs +1|+1 and Tough.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="construct"), grant("other_allies", "tough", with_subtype="construct")])],
       "epic", ["construct"],
       "a colossal steam-powered war machine venting white steam as it crushes through a barricade")
B.spell("gear_overdrive", "Gear Overdrive", 1, "burst", "Grant an allied Construct +2|+2.",
        [perm("chosen", 2, 2)], "common",
        "a brass automaton surging with crackling blue power as its gears spin red-hot",
        target="ally_unit", target_subtype="construct")
B.spell("arc_discharge", "Arc Discharge", 3, "fast", "Deal 3 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 3), draw(1)], "common", "a forked arc of lightning leaping from a copper coil to a foe",
        target="enemy_unit", kw=["siege"])
B.landmark("tinkers_workshop", "Tinker's Workshop", 2, "Round End: Grant your Constructs +1|+0.",
           [ab("round_end", [perm("all_allies", 1, 0, with_subtype="construct")])], "common",
           "a cluttered inventor's workshop full of half-built automatons, workbenches and hanging lamps")

# ---------------------------------------------------------------------------------------------- Cinderholt
B.at("Cinderholt", motif="anvil")
B.unit("hearth_drakeling", "Hearth Drakeling", 2, 2, 2, ["impact"],
       "When summoned: Grant your other Drakes +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="drake")])], "common", ["drake", "elemental"],
       "a small ember-scaled drake curled on a warm hearthstone, smoke curling from its nostrils")
B.unit("forgehand_journeyman", "Forgehand Journeyman", 2, 2, 3, [],
       "When summoned: Forge your strongest ally 1.",
       [ab("on_summon", [op("forge", target="strongest_ally", amount=1)])], "common", ["smith"],
       "a soot-covered journeyman smith hammering a glowing blade on an anvil")
B.unit("magma_hound", "Magma Hound", 3, 3, 3, ["quick_attack"],
       "When I attack: Grant me Ember 1.",
       [ab("on_attack", [stacks("self", "ember", 1)])], "common", ["elemental", "beast"],
       "a hound of cracked black rock with molten veins, embers trailing from its jaws as it runs")
B.unit("anvil_warden", "Anvil Warden", 4, 3, 6, ["tough"],
       "When you equip an ally, grant it +1|+1.",
       [ab("ally_equipped", [perm("event_unit", 1, 1)])], "rare", ["smith"],
       "a broad-shouldered warden smith guarding a great black anvil with a hammer across her chest")
B.unit("slagborn_elemental", "Slagborn Elemental", 5, 5, 5, [],
       "When summoned: Deal 2 to all enemies.",
       [ab("on_summon", [dmg("all_enemies", 2)])], "epic", ["elemental"],
       "a towering elemental of flowing slag rising from a smelter, heat waves warping the air")
B.unit("crucible_drake", "Crucible Drake", 6, 6, 5, ["overwhelm"],
       "When summoned: Deal 3 to the strongest enemy. Grant your other Drakes +2|+0.",
       [ab("on_summon", [dmg("strongest_enemy", 3), perm("other_allies", 2, 0, with_subtype="drake")])], "epic", ["drake"],
       "a great drake with scales like cooling iron breathing a jet of liquid fire over a forge city")
B.spell("quench_and_temper", "Quench and Temper", 2, "fast", "Forge an ally 2. Draw 1.",
        [op("forge", target="chosen", amount=2), draw(1)], "common",
        "a red-hot blade hissing in a quenching trough, steam billowing around the smith's gloves",
        target="ally_unit")
B.spell("cinder_storm", "Cinder Storm", 4, "slow", "Deal 3 to an enemy or the enemy Nexus and 1 to all other enemies.",
        [dmg("chosen", 3), dmg("all_enemies", 1)], "rare",
        "a whirlwind of burning cinders sweeping over a battlefield", target="enemy_unit", kw=["siege"])
B.equipment("ashforged_glaive", "Ashforged Glaive", 3, 3, 1, ["quick_attack"], "When equipped: Forge the wearer 1.",
            [ab("on_equip", [op("forge", target="self", amount=1)])], "rare",
            "a long glaive with an ash-black blade and glowing orange runes resting on a smith's rack")

# ---------------------------------------------------------------------------------------------- Hollowfen
B.at("Hollowfen", motif="skull")
B.unit("gravelight_wisp", "Gravelight Wisp", 1, 1, 2, ["spirit", "last_breath"],
       "Last Breath: Draw 1.",
       [ab("on_death", [draw(1)])], "common", ["wraith"],
       "a pale green will-o'-wisp drifting over a sunken grave in the marsh mist")
B.unit("hexbound_crone", "Hexbound Crone", 3, 3, 4, [],
       "When summoned: Give the strongest enemy Wither 1.",
       [ab("on_summon", [stacks("strongest_enemy", "wither", 1)])], "common", ["witch"],
       "a hunched crone binding a knotted hex doll with black thread, eyes glowing violet")
B.unit("lament_bearer", "Lament Bearer", 2, 2, 3, [],
       "When another ally dies, grant me +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)], [OTHER])], "common", ["wraith"],
       "a veiled ghostly mourner carrying a lantern through a funeral procession in the fog")
B.unit("fen_matriarch", "Fen Matriarch", 5, 4, 5, [],
       "When summoned: Revive a dead ally. It is Ephemeral.",
       [ab("on_summon", [op("revive", count=1, ephemeral=True)])], "rare", ["witch"],
       "a tall bog witch raising her arms as a drowned warrior claws up out of black water")
B.unit("shroud_reaper", "Shroud Reaper", 4, 4, 3, ["fearsome"],
       "When summoned: Kill your weakest other ally, then grant me +3|+3.",
       [ab("on_summon", [op("kill", target="weakest_other_ally"), perm("self", 3, 3)])], "rare", ["wraith"],
       "a tattered spectral reaper with a rusted scythe drinking the soul of a fallen ally")
B.unit("lantern_revenant", "Lantern Revenant", 6, 5, 5, [],
       "When summoned: Revive 2 dead allies. They are Ephemeral.",
       [ab("on_summon", [op("revive", count=2, ephemeral=True)])], "epic", ["wraith"],
       "a skeletal knight holding up a lantern whose ghost-light pulls fallen soldiers from their graves")
B.spell("soul_toll", "Soul Toll", 2, "fast", "Drain 2 from an enemy. Draw 1.",
        [drain("chosen", 2), draw(1)], "common",
        "ghostly fingers pulling a glowing thread of life out of a struggling warrior", target="enemy_unit")
B.spell("withering_hex", "Withering Hex", 3, "slow", "Give an enemy Wither 2 and Vulnerable.",
        [stacks("chosen", "wither", 2), grant("chosen", "vulnerable")], "common",
        "a purple hex sigil burning into a soldier's armour as it rusts and crumbles", target="enemy_unit")
B.landmark("the_mourning_bell", "The Mourning Bell", 2, "When an ally dies, grant your Wraiths +1|+1.",
           [ab("ally_dies", [perm("all_allies", 1, 1, with_subtype="wraith")])], "rare",
           "a cracked iron bell hanging from a dead tree over a misty graveyard, ghosts gathering at its toll")

# ---------------------------------------------------------------------------------------------- Saltspire
B.at("Saltspire", motif="wave")
B.unit("harbour_pickpocket", "Harbour Pickpocket", 1, 1, 2, ["pickpocket", "elusive"], "",
       [], "common", ["pirate"],
       "a barefoot harbour urchin slipping a purse off a sailor's belt on a crowded dock")
B.unit("plank_runner", "Plank Runner", 2, 3, 2, [],
       "When I strike the enemy Nexus: Draw 1.",
       [ab("on_nexus_strike", [draw(1)], per_round=1)], "common", ["pirate"],
       "a pirate sprinting down a gangplank with a cutlass in her teeth during a boarding raid")
B.unit("reefborn_lurker", "Reefborn Lurker", 3, 3, 4, ["deep"],
       "When summoned: Toss 2.",
       [ab("on_summon", [when(op("toss", amount=2), cmp({"count": "deck"}, ">", 8))])], "common", ["deepkin"],
       "a coral-crusted deep creature with lantern eyes rising from a sunken reef")
B.unit("tide_siren", "Tide Siren", 4, 4, 4, [],
       "When summoned: Return the weakest enemy follower to its owner's hand.",
       [ab("on_summon", [op("recall", target="weakest_enemy_follower")])], "rare", ["deepkin"],
       "a sea siren on a wave-washed rock singing a sailor overboard into a pulling tide")
B.unit("corsair_quartermaster", "Corsair Quartermaster", 3, 3, 4, [],
       "When summoned: Steal the top card of the enemy deck.",
       [ab("on_summon", [op("steal_card", **{"from": "deck", "amount": 1})])], "rare", ["pirate"],
       "a one-eyed quartermaster counting stolen cargo crates by lantern light in a ship's hold")
B.unit("trench_behemoth", "Trench Behemoth", 7, 7, 7, ["deep", "overwhelm"],
       "When summoned: Toss 3.",
       [ab("on_summon", [when(op("toss", amount=3), cmp({"count": "deck"}, ">", 8))])], "epic", ["deepkin", "giant"],
       "a vast barnacled sea behemoth breaching from a dark ocean trench beside a tiny ship")
B.spell("cannon_volley", "Cannon Volley", 1, "fast", "Deal 2 to an enemy or the enemy Nexus.",
        [dmg("chosen", 2)], "common", "a broadside of ship cannons firing through powder smoke at night",
        target="enemy_unit", kw=["siege"])
B.spell("sticky_fingers", "Sticky Fingers", 2, "burst", "Steal the top 2 cards of the enemy deck.",
        [op("steal_card", **{"from": "deck", "amount": 2})], "rare",
        "a pirate's quick hands lifting two glowing cards off a rival captain's table")
B.landmark("contraband_grotto", "Contraband Grotto", 1, "When an ally strikes the enemy Nexus, steal the top card of the enemy deck.",
           [ab("ally_strikes_nexus", [op("steal_card", **{"from": "deck", "amount": 1})])], "rare",
           "a hidden sea cave with a lantern-lit jetty, rowboats loaded with stolen crates")

# ---------------------------------------------------------------------------------------------- Starweald
B.at("Starweald", motif="moon")
B.unit("novice_stargazer", "Novice Stargazer", 1, 1, 3, ["omen"], "",
       [], "common", ["celestial"],
       "a young stargazer with a brass spyglass on a rooftop, constellations shining above")
B.unit("lotus_adept", "Lotus Adept", 2, 2, 3, [],
       "When you cast a spell, grant me +1|+1.",
       [ab("spell_cast", [perm("self", 1, 1)])], "common", ["monk"],
       "a serene monk balancing on one foot on a lotus leaf, glowing petals circling her")
B.unit("comet_acolyte", "Comet Acolyte", 3, 3, 3, [],
       "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", [dmg("strongest_enemy", 2)])], "common", ["celestial"],
       "a star-robed acolyte calling down a small blazing comet onto a distant foe")
B.unit("mountain_abbot", "Mountain Abbot", 4, 3, 5, [],
       "When summoned: Grant your other Monks +1|+2.",
       [ab("on_summon", [perm("other_allies", 1, 2, with_subtype="monk")])], "rare", ["monk"],
       "an old abbot with a long white beard ringing a temple bell on a misty mountain peak")
B.unit("starborn_warden", "Starborn Warden", 5, 4, 6, ["spellshield"],
       "When summoned: Foresee 2. Draw 1.",
       [ab("on_summon", [op("foresee", amount=2), draw(1)])], "rare", ["celestial"],
       "a tall warden in silver armour patterned with constellations, a star-map shield on her arm")
B.unit("orbit_wyrm", "Orbit Wyrm", 7, 6, 7, ["elusive"],
       "When summoned: Deal 2 to all enemies.",
       [ab("on_summon", [dmg("all_enemies", 2)])], "epic", ["drake", "celestial"],
       "a serpentine star dragon coiling through the night sky, its scales full of galaxies")
B.spell("moonlit_insight", "Moonlit Insight", 1, "burst", "Foresee 2. Draw 1.",
        [op("foresee", amount=2), draw(1)], "common", "an open book of star charts glowing under the full moon")
B.spell("starfall_lance", "Starfall Lance", 4, "slow", "Deal 5 to an enemy or the enemy Nexus.",
        [dmg("chosen", 5)], "rare", "a lance of white starlight falling from the heavens onto a battlefield",
        target="enemy_unit", kw=["siege"])
B.landmark("starwatch_orrery", "Starwatch Orrery", 3, "Countdown 3: Draw 3. Grant your Celestials +2|+2.",
           [ab("on_countdown", [draw(3), perm("all_allies", 2, 2, with_subtype="celestial")])], "rare",
           "a giant brass orrery of rotating planets in an open-roofed observatory tower", countdown=3)

# ---------------------------------------------------------------------------------------------- Thornwild
B.at("Thornwild", motif="claw")
B.unit("bramble_kit", "Bramble Kit", 1, 1, 2, [],
       "When summoned: Summon a Thistling.",
       [ab("on_summon", [summon("base:thistling")])], "common", ["thistling"],
       "two tiny thistle-haired hedge folk tumbling out of a bramble bush together")
B.unit("hedge_piper", "Hedge Piper", 2, 2, 3, [],
       "When you summon another Thistling, grant it +1|+1.",
       [ab("ally_summoned", [perm("event_unit", 1, 1)], [OTHER, cond("event_card_subtype", subtype="thistling")])],
       "common", ["thistling"],
       "a little thistle-haired piper playing a reed pipe on a mushroom while tiny folk gather")
B.unit("mossbark_treant", "Mossbark Treant", 4, 3, 6, ["regeneration", "bloom"], "",
       [], "common", ["treant"],
       "a moss-covered treant with flowers blooming along its bark arms in a misty glade", stacks_={"bloom": 1})
B.unit("sapling_warden", "Sapling Warden", 2, 1, 4, [],
       "When summoned: Grant your strongest ally Bloom 1.",
       [ab("on_summon", [stacks("strongest_ally", "bloom", 1)])], "common", ["treant"],
       "a young slender treant guarding a ring of saplings, green light in its knotholes")
B.unit("briar_stag", "Briar Stag", 3, 3, 3, ["challenger"],
       "When summoned: Grant your other Beasts +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="beast")])], "rare", ["beast"],
       "a great stag with antlers of thorny briar leading a herd through a dark forest")
B.unit("elder_grovekeeper", "Elder Grovekeeper", 6, 5, 7, [],
       "When summoned: Summon three Thistlings and grant them +1|+1.",
       [ab("on_summon", [summon("base:thistling", 3), perm("summoned", 1, 1)])], "epic", ["treant"],
       "an ancient towering tree spirit lifting its roots as tiny thistle folk pour out from beneath")
B.spell("call_the_burrows", "Call the Burrows", 4, "slow", "Summon three Thistlings. Grant your Thistlings +1|+0.",
        [summon("base:thistling", 3), perm("all_allies", 1, 0, with_subtype="thistling")], "common",
        "dozens of thistle-haired hedge folk swarming out of burrows under a hill")
B.spell("wild_growth", "Wild Growth", 2, "fast", "Grant an ally +2|+2 and Bloom 1.",
        [perm("chosen", 2, 2), stacks("chosen", "bloom", 1)], "common",
        "vines and blossoms bursting from a warrior's armour as she grows stronger", target="ally_unit")
B.landmark("hollow_oak_den", "Hollow Oak Den", 3, "Round Start: Summon a Thistling.",
           [ab("round_start", [summon("base:thistling")])], "rare",
           "a huge hollow oak with tiny round doors and lantern-lit windows in its roots")

# ---------------------------------------------------------------------------------------------- neutral: thieves and landmarks
B.at(None, motif="lantern")
B.unit("alley_magpie", "Alley Magpie", 1, 1, 2, ["pickpocket", "elusive"], "", [], "common", ["beast"],
       "a sleek black-and-white magpie flying off a rooftop with a stolen glowing card in its beak")
B.spell("grand_larceny", "Grand Larceny", 3, "slow", "Steal the top 3 cards of the enemy deck.",
        [op("steal_card", **{"from": "deck", "amount": 3})], "rare",
        "a masked thief lifting three glowing cards out of a locked vault in moonlight")
B.landmark("wayshrine_of_hours", "Wayshrine of Hours", 1, "Round Start: Advance your other landmarks' Countdowns by 1.",
           [ab("round_start", [op("advance_countdown", target="all_ally_landmarks", amount=1)])], "common",
           "a small roadside shrine with an hourglass carved in stone, candles burning before it")
B.landmark("old_watchtower", "Old Watchtower", 3, "Countdown 2: Deal 3 to all enemies.",
           [ab("on_countdown", [dmg("all_enemies", 3)])], "rare",
           "a ruined stone watchtower on a hill with a great signal fire blazing at its top", countdown=2)


if __name__ == "__main__":
    print(B.write())
    B.report()
    probs = wording_problems({c["id"] for c in B.cards})
    for p in probs:
        print("wording:", p)
    sys.exit(1 if "--strict" in sys.argv and probs else 0)
