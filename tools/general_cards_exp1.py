"""General cards for Expansion 1 (gameplay overhaul Phase 2): 50 new reward cards across the nine base regions, built
around Expansion 1's playstyles (rivalry, muster, oaths, legacy, broods, theft, forging, clockwork swarms).
Original designs.

    python tools/general_cards_exp1.py     writes content/packs/expansion1/cards/general_overhaul1.json

"reward_pool" cards: they join every adventure's card pool while Expansion 1 is on. The JSON is the source of
truth after tuning; delete the fragment and re-run to rebuild.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon, temp,
                            when, wording_problems)

B = Batch("expansion1", "general_overhaul1")
OTHER = cond("event_is_other")

# Crimson Reach
B.at("Crimson Reach", motif="blade")
B.unit("rival_spearwife", "Rival Spearwife", 2, 3, 2, ["rivalry"], "", [], "common", ["gladiator"],
       "a fierce spearwoman in a red sash pointing her spear at one marked rival across a battlefield")
B.unit("pit_drum_caller", "Pit Drum Caller", 3, 3, 4, [],
       "When an ally attacks, grant it +1|+0 this round.",
       [ab("ally_attacks", [temp("event_unit", 1, 0)])], "common", ["gladiator"],
       "a bare-chested drummer pounding a huge war drum at the edge of a fighting pit")
B.unit("dicebone_gambler", "Dice-Bone Gambler", 1, 1, 2, [],
       "When summoned: At random, deal 2 to a random enemy or grant me +2|+2.",
       [ab("on_summon", [op("choose_random", options=[[dmg("random_enemy", 2)], [perm("self", 2, 2)]])])], "common",
       ["bloodsworn"], "a grinning gambler rolling carved knucklebones on a drumhead, red smoke rising from the dice")
B.unit("steppe_reaver", "Steppe Reaver", 3, 3, 3, ["scout", "momentum"], "", [], "common", ["gladiator"],
       "a lean horse-raider galloping across a red steppe at dawn with a curved blade raised")
B.unit("sanguine_duelmaster", "Sanguine Duelmaster", 5, 5, 5, ["challenger"],
       "When I kill a unit, grant your other allies +1|+0.",
       [ab("on_kill", [perm("other_allies", 1, 0)])], "rare", ["gladiator"],
       "a duelmaster in blood-red silks saluting with a rapier over a fallen opponent")
B.spell("vendetta_call", "Called Vendetta", 2, "fast", "Grant your strongest ally +2|+1, then it duels an enemy.",
        [perm("strongest_ally", 2, 1), op("duel", target="chosen", fighter="strongest_ally")], "rare",
        "two sworn enemies clashing blades in a ring of torches, sparks flying", target="enemy_unit")

# Iron Dominion
B.at("Iron Dominion", motif="banner")
B.unit("muster_clerk", "Muster Clerk", 2, 2, 2, ["muster"], "", [], "common", ["soldier"],
       "a bespectacled clerk reading names off a muster roll as recruits step forward")
B.unit("oathsworn_pikeman", "Oathsworn Pikeman", 3, 3, 3, ["oathbound", "inspire"], "", [], "common", ["soldier", "knight"],
       "a pikeman kneeling to swear an oath on a banner before a great hall")
B.unit("kit_bearer", "Kit Bearer", 2, 2, 3, [],
       "When summoned: Grant your strongest ally Tough.",
       [ab("on_summon", [grant("strongest_ally", "tough")])], "common", ["soldier"],
       "a soldier hauling a heavy pack of shields and armour plates up to the front line")
B.unit("legacy_banneret", "Legacy Banneret", 4, 3, 5, ["legacy"],
       "When summoned: Grant your other Knights +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_subtype="knight")])], "rare", ["knight"],
       "an old knight carrying an heirloom banner stitched with the names of past heroes")
B.unit("twin_shield_sentry", "Twin-Shield Sentry", 3, 3, 5, [],
       "When I block: Grant me +2|+0 this round.",
       [ab("on_block", [temp("self", 2, 0)])], "common", ["knight"],
       "a sentry knight bracing two round shields against a charging foe")
B.spell("drill_to_perfection", "Drill to Perfection", 3, "slow", "Grant your Soldiers +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="soldier"), draw(1)], "common",
        "rows of soldiers drilling in perfect formation under a sergeant's barked orders")

# Frostmere
B.at("Frostmere", motif="snowflake")
B.unit("hushfoot_thief", "Hushfoot Thief", 2, 2, 1, ["elusive", "pickpocket", "hushed"], "", [], "common", ["rimeborn"],
       "a soft-footed thief creeping over a sleeping ice wyrm's hoard without a sound")
B.unit("icewall_matron", "Icewall Matron", 4, 3, 6, [],
       "When summoned: Grant your other allies +0|+2.",
       [ab("on_summon", [perm("other_allies", 0, 2)])], "common", ["giant"],
       "a stern giantess raising a wall of ice in front of a column of soldiers")
B.unit("snowblind_scout", "Snowblind Scout", 1, 2, 1, ["scout"],
       "When I attack: Frostbite the weakest enemy.",
       [ab("on_attack", [op("frostbite", target="weakest_enemy")])], "common", ["rimeborn", "hunter"],
       "a scout in white furs with snow goggles throwing a frost-rune dart through a blizzard")
B.unit("wyrmscale_guardian", "Wyrmscale Guardian", 6, 5, 8, [],
       "When summoned: Frostbite the strongest enemy and grant me Tough.",
       [ab("on_summon", [op("frostbite", target="strongest_enemy"), grant("self", "tough")])], "rare", ["drake"],
       "a pale frost drake with armoured scales coiled around a glacier cave entrance")
B.spell("bitter_winds", "Bitter Winds", 5, "slow", "Deal 1 to all enemies and Frostbite them.",
        [dmg("all_enemies", 1), op("frostbite", target="all_enemies")], "rare",
        "a howling wall of freezing wind sweeping over an enemy army, turning it white")

# Gearhaven
B.at("Gearhaven", motif="gear")
B.unit("spring_coil_mouse", "Spring-Coil Mouse", 1, 1, 2, [],
       "When summoned: Grant your other Constructs +1|+0.",
       [ab("on_summon", [perm("other_allies", 1, 0, with_subtype="construct")])], "common", ["construct"],
       "a tiny clockwork mouse with a spring tail scurrying between gears")
B.unit("wind_up_soldier", "Wind-Up Soldier", 2, 3, 3, ["augment"], "", [], "common", ["construct", "soldier"],
       "a toy-like clockwork soldier with a big wind-up key marching with a tin musket")
B.unit("clockwork_matriarch", "Clockwork Matriarch", 5, 4, 5, [],
       "When summoned: Summon two Sprocket Hatchlings.",
       [ab("on_summon", [summon("base:sprocket_hatchling", 2)])], "epic", ["construct"],
       "a large brass spider automaton laying ticking clockwork eggs that crack open with sparks")
B.unit("gearwright_prodigy", "Gearwright Prodigy", 3, 3, 3, ["augment"],
       "When summoned: Create a Fleeting Arc Discharge in hand.",
       [ab("on_summon", [create("base:arc_discharge", fleeting=True)])], "rare", ["inventor"],
       "a young prodigy with crackling copper gloves holding up a coil of lightning")
B.spell("tinkers_gambit", "Tinker's Gambit", 3, "burst", "Summon a Lab Drone. Grant your Constructs +1|+0 this round.",
        [summon("base:lab_drone"), temp("all_allies", 1, 0, with_subtype="construct")], "common",
        "a tinker flipping a switch as a drone whirs to life on her workbench")
B.equipment("clockwork_gauntlet", "Clockwork Gauntlet", 2, 1, 2, [], "When equipped: Grant the wearer Augment.",
            [ab("on_equip", [grant("self", "augment")])], "common",
            "an articulated brass gauntlet with ticking gears on the knuckles, lying on a workbench")

# Cinderholt
B.at("Cinderholt", motif="anvil")
B.unit("clay_mimic", "Clay Mimic", 2, 2, 3, [],
       "When summoned: Grant me Tough, Quick Attack or Overwhelm at random.",
       [ab("on_summon", [op("choose_random", options=[[grant("self", "tough")], [grant("self", "quick_attack")], [grant("self", "overwhelm")]])])],
       "common", ["construct"],
       "a faceless clay figure whose surface ripples into the shape of whatever it faces")
B.unit("bellows_keeper", "Bellows Keeper", 3, 3, 4, [],
       "When you equip an ally, Forge it 1.",
       [ab("ally_equipped", [op("forge", target="event_unit", amount=1)])], "common", ["smith"],
       "a smith pumping great leather bellows so the forge fire roars white")
B.unit("furnace_hearthguard", "Furnace Hearthguard", 4, 4, 5, ["tough"],
       "When I survive damage, deal 1 to the enemy Nexus.",
       [ab("on_survive_damage", [dmg("enemy_nexus", 1)])], "rare", ["elemental"],
       "an armoured guard whose cracked breastplate glows like a furnace door")
B.equipment("slagcleaver", "Slagcleaver", 3, 3, 1, ["overwhelm"], "When equipped: Deal 1 to all enemies.",
            [ab("on_equip", [dmg("all_enemies", 1)])], "rare",
            "a heavy cleaver of black slag-iron with molten cracks, leaning on an anvil")
B.spell("hammer_and_tongs", "Hammer and Tongs", 1, "burst", "Forge an ally 1 and grant it Tough this round.",
        [op("forge", target="chosen", amount=1), grant("chosen", "tough", "round")], "common",
        "a smith's hammer and tongs gripping a glowing horseshoe over an anvil", target="ally_unit")

# Hollowfen
B.at("Hollowfen", motif="skull")
B.unit("bargain_shade", "Bargain Shade", 2, 3, 2, [],
       "When summoned: Deal 2 to your Nexus. Grant me +1|+1.",
       [ab("on_summon", [dmg("own_nexus", 2), perm("self", 1, 1)])], "common", ["wraith"],
       "a shadowy figure holding out a contract written in glowing ink, its smile too wide")
B.unit("charmwife_apprentice", "Charmwife's Apprentice", 1, 1, 2, [],
       "When summoned: Create a Fleeting Withering Hex in hand.",
       [ab("on_summon", [create("base:withering_hex", fleeting=True)])], "common", ["witch"],
       "a young witch's apprentice stitching a charm into a cloth pouch by candlelight")
B.unit("marsh_lure", "Bogfire Lure", 3, 3, 4, [],
       "When summoned: Give the weakest enemy Vulnerable.",
       [ab("on_summon", [grant("weakest_enemy", "vulnerable")])], "common", ["wraith"],
       "a ghostly lantern bobbing over the marsh, luring a lost soldier toward the water")
B.unit("marsh_revenant", "Marsh Revenant", 4, 4, 4, ["last_breath"],
       "Last Breath: Give the strongest enemy Wither 2.",
       [ab("on_death", [stacks("strongest_enemy", "wither", 2)])], "common", ["wraith"],
       "a drowned revenant draped in weeds rising from black marsh water")
B.unit("bog_sovereign", "Bog Sovereign", 6, 6, 6, [],
       "When summoned: Kill the weakest enemy.",
       [ab("on_summon", [op("kill", target="weakest_enemy")])], "epic", ["witch"],
       "a towering bog witch crowned with antlers and reeds, pointing a withered finger at her prey")
B.spell("grave_bargain", "Grave Bargain", 2, "burst", "Kill an ally. Draw 2.",
        [op("kill", target="chosen"), draw(2)], "common",
        "a cloaked figure handing a coin to a skeletal ferryman at a misty gravestone", target="ally_unit")

# Saltspire
B.at("Saltspire", motif="wave")
B.unit("dockside_haggler", "Dockside Haggler", 2, 2, 3, [],
       "When you steal a card, grant me +1|+1.",
       [ab("you_steal", [perm("self", 1, 1)])], "common", ["pirate"],
       "a sly haggler at a dockside stall weighing stolen jewels on brass scales")
B.unit("glass_eyed_lookout", "Glass-Eyed Lookout", 2, 2, 3, [],
       "When summoned: Steal the top card of the enemy deck.",
       [ab("on_summon", [op("steal_card", **{"from": "deck", "amount": 1})])], "common", ["pirate"],
       "a pirate lookout with a glass eye peering through a spyglass from a crow's nest")
B.unit("knotwork_sailor", "Knotwork Sailor", 3, 3, 4, [],
       "When summoned: Create a Fleeting Cannon Volley in hand.",
       [ab("on_summon", [create("base:cannon_volley", fleeting=True)])], "common", ["pirate"],
       "a tattooed sailor tying an intricate glowing knot in a rope on deck")
B.unit("bounty_shark", "Bounty Shark", 4, 4, 5, [],
       "When I kill a unit, steal the top card of the enemy deck.",
       [ab("on_kill", [op("steal_card", **{"from": "deck", "amount": 1})])], "rare", ["deepkin", "beast"],
       "a huge scarred shark with a bounty poster nailed to its fin, circling a shipwreck")
B.unit("tidebreaker_hulk", "Tidebreaker Hulk", 6, 6, 6, ["deep"],
       "When summoned: Return the strongest enemy follower to its owner's hand.",
       [ab("on_summon", [op("recall", target="strongest_enemy_follower")])], "epic", ["deepkin"],
       "a hulking barnacle-armoured sea brute smashing a wave onto a ship's deck")
B.spell("plunder_the_hold", "Plunder the Hold", 3, "slow", "Steal the top 2 cards of the enemy deck. Draw 1.",
        [op("steal_card", **{"from": "deck", "amount": 2}), draw(1)], "rare",
        "pirates hauling glowing treasure chests out of an enemy ship's hold by lamplight")

# Starweald
B.at("Starweald", motif="mirror")
B.unit("mirrorblade_initiate", "Mirrorblade Initiate", 2, 2, 2, ["quick_attack"],
       "When summoned: Grant your other Blades +1|+0.",
       [ab("on_summon", [perm("other_allies", 1, 0, with_subtype="blade")])], "common", ["blade", "monk"],
       "a young sword-dancer whose blade throws mirrored reflections of floating swords")
B.unit("star_court_dancer", "Star-Court Dancer", 3, 3, 2, ["elusive", "omen"], "", [], "common", ["celestial"],
       "a masked dancer twirling in a ballroom of stars, her gown trailing light")
B.unit("sigil_scribe", "Sigil Scribe", 2, 2, 3, [],
       "When you cast a spell, deal 1 to the enemy Nexus.",
       [ab("spell_cast", [dmg("enemy_nexus", 1)])], "rare", ["mage"],
       "a scribe painting a glowing sigil in the air with a long brush")
B.unit("halo_duelist", "Halo Duelist", 4, 3, 5, ["double_attack"], "", [], "rare", ["blade", "celestial"],
       "a duelist with a ring of starlight above her head striking twice in a blur")
B.spell("constellation_map", "Constellation Map", 3, "slow", "Foresee 3. Draw 2.",
        [op("foresee", amount=3), draw(2)], "common", "an unrolled star map glowing with connected constellations")

# Thornwild
B.at("Thornwild", motif="claw")
B.unit("brood_beetle", "Brood Beetle", 1, 2, 1, ["brood"], "", [], "common", ["broodling"],
       "a fat green beetle carrying a cluster of glowing eggs on its back", stacks_={"brood": 1})
B.unit("graft_gardener", "Graft Gardener", 3, 2, 4, [],
       "When summoned: Grant your weakest ally Bloom 2.",
       [ab("on_summon", [stacks("weakest_ally", "bloom", 2)])], "common", ["treant"],
       "a knight-gardener grafting a glowing branch onto a young tree with a silver knife")
B.unit("hive_keeper", "Hive Keeper", 4, 3, 5, ["brood", "grudge"], "", [], "rare", ["broodling"],
       "a hulking beetle-armoured keeper with a buzzing hive in its chest", stacks_={"brood": 2})
B.unit("orchard_ram", "Orchard Ram", 3, 3, 4, [],
       "When I attack: Grant attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "common", ["beast"],
       "a big-horned ram charging through an orchard, apples flying")
B.spell("seasonal_bloom", "Seasonal Bloom", 2, "slow", "Grant your allies Bloom 1.",
        [stacks("all_allies", "bloom", 1)], "rare", "a meadow bursting into flower around a warband in a single breath")


if __name__ == "__main__":
    print(B.write())
    B.report()
    probs = wording_problems({c["id"] for c in B.cards})
    for p in probs:
        print("wording:", p)
