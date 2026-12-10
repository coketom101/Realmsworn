"""Big units batch 2 (2026-12-10, Thomas: "Add more big units"): about 125 more reward units costing 6-8.

Batch 1 (tools/big_units_batch1.py) lifted every region and set to about 12% units costing 6+. This batch takes the
regions to about 19%, the share of 6+ cost followers in the original game's card data (tools/riot_curve_check.py),
and adds more to the sets that sat lowest when counted by pack: The Hollow Carnival, the Drake Clans and the three
Astralab packs. About one in five is a plain big body. Original designs; every card is a reward_pool card.

    python tools/big_units_batch2.py         writes content/<pack>/cards/big_units2.json + picture subjects

The JSON is the source of truth after tuning; to rebuild, delete the fragments and re-run (then re-run
tools/everywhere_pass.py, tools/uncap_pass.py and tools/card_sheet.py, which edit the fragments in place).
"""
import sys

import overhaul_cards
from overhaul_cards import Batch, ab, cond, count_sub, dmg, draw, drain, grant, heal, op, perm, temp, wording_problems

overhaul_cards.THEMED_FILE.update({"The Hellbreak": "hellbreak", "The Forgotten One": "forgotten",
                                    "The Drake Clans": "drakes", "The Hollow Carnival": "carnival"})
_orig_write_looks = Batch._write_looks


def _write_looks(self):
    if self.pack in ("hellbreak", "forgotten"):
        saved, self.pack = self.pack, "beyond"   # same themed-file path as the Worlds Beyond sets
        try:
            return _orig_write_looks(self)
        finally:
            self.pack = saved
    return _orig_write_looks(self)


Batch._write_looks = _write_looks

FILE = "big_units2"
BASE = Batch("base", FILE)
BEY = Batch("beyond", FILE)
HELL = Batch("hellbreak", FILE)
FORG = Batch("forgotten", FILE)
LIGHT = Batch("astra_elight", FILE).at("Order of the Eternal Light", motif="sun")
TORM = Batch("astra_torment", FILE).at("Reign of Torment", motif="maw")
REV = Batch("astra_rev", FILE).at("The Final Revelation", motif="spiral")
ALL = [BASE, BEY, HELL, FORG, LIGHT, TORM, REV]


def plain(b, key, name, cost, p, h, kw, rarity, subs, look):
    return b.unit(key, name, cost, p, h, kw, "", [], rarity, subs, look)


S = "on_summon"

# =============================================================================================== Iron Dominion (10)
B = BASE.at("Iron Dominion", motif="banner")
plain(B, "iron_bastion_walker", "Iron Bastion Walker", 8, 8, 11, ["tough"], "common", ["construct"],
      "a four-legged iron fortress walker with archers on its battlements striding over a trench line")
plain(B, "legion_standard_bearer", "Legion Standard-Bearer", 6, 6, 7, ["challenger"], "common", ["soldier"],
      "a huge soldier planting a tall grey legion standard into churned mud as arrows fly past")
B.unit("dominion_war_engineer", "Dominion War Engineer", 6, 5, 7, [],
       "When summoned: Summon a Legion Soldier. Grant your Constructs +1|+1.",
       [ab(S, [op("summon", card="base:legion_soldier"), perm("all_allies", 1, 1, with_subtype="construct")])],
       "rare", ["soldier", "inventor"],
       "an engineer in a riveted apron directing a crane that lowers an iron ram onto its carriage")
B.unit("high_tribune", "High Tribune", 7, 5, 8, [],
       "When summoned: Draw 1. Grant your other allies +1|+1.",
       [ab(S, [draw(1), perm("other_allies", 1, 1)])], "epic", ["soldier"],
       "a tribune in a grey mantle reading a decree from marble steps to ranks of armoured troops")
B.unit("ram_of_the_ninth", "Ram of the Ninth", 7, 8, 7, ["overwhelm"],
       "When I strike the enemy Nexus: Deal 2 to all enemies.",
       [ab("on_nexus_strike", [dmg("all_enemies", 2)])], "rare", ["construct"],
       "a giant iron battering ram shaped like a ram's head smashing through a city gate")
B.unit("legion_armourer", "Legion Armourer", 6, 5, 7, [],
       "Round Start: Grant your Soldiers +1|+0.",
       [ab("round_start", [perm("all_allies", 1, 0, with_subtype="soldier")])], "common", ["soldier"],
       "a burly quartermaster handing out new swords from a wagon to a queue of soldiers")
B.unit("iron_cavalry_charge", "Iron Cavalry Wedge", 8, 8, 8, ["overwhelm"],
       "When I attack: Grant your other attacking allies +2|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 2, 0)])], "rare", ["knight"],
       "a wedge of heavy iron cavalry thundering downhill with lances lowered")
B.unit("bulwark_general", "Bulwark General", 8, 6, 10, ["tough"],
       "When summoned: Grant your other allies Tough.",
       [ab(S, [grant("other_allies", "tough")])], "epic", ["soldier", "knight"],
       "an old general in layered iron plate raising a tower shield as the whole line raises theirs")
B.unit("siege_mortar_team", "Siege Mortar Team", 7, 7, 8, [],
       "Round End: Deal 2 to the enemy Nexus.",
       [ab("round_end", [dmg("enemy_nexus", 2)])], "rare", ["soldier", "construct"],
       "a mortar crew lobbing a glowing shell over a fortress wall at dusk")
B.unit("grey_lancer_veteran", "Grey Lancer Veteran", 6, 7, 5, ["quick_attack"],
       "When I kill a unit, grant me +1|+2.",
       [ab("on_kill", [perm("self", 1, 2)])], "common", ["knight"],
       "a grey-bearded lancer on a scarred warhorse, his lance snapped and still fighting")

# =============================================================================================== Frostmere (10)
B = BASE.at("Frostmere", motif="snowflake")
plain(B, "glacier_mammoth_herd", "Glacier Bull", 8, 9, 11, ["overwhelm"], "common", ["beast"],
      "a gigantic bull mammoth leading its herd through a whiteout, frost caked on its fur")
plain(B, "rimeborn_shieldwall", "Rimeborn Shieldwall", 6, 5, 9, ["tough"], "common", ["rimeborn"],
      "a line of rimeborn warriors with shields of solid ice braced against a howling wind")
B.unit("frost_giant_chieftain", "Frost Giant Chieftain", 8, 8, 9, [],
       "When summoned: Frostbite all enemies.",
       [ab(S, [op("frostbite", target="all_enemies")])], "epic", ["giant"],
       "a frost giant chieftain slamming a glacier club into the ground, ice racing outward")
B.unit("winter_hunt_leader", "Winter Hunt Leader", 6, 6, 6, ["challenger"],
       "When summoned: Grant your other Beasts +2|+1.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="beast")])], "rare", ["rimeborn", "hunter"],
       "a hunter in white wolf furs with a spear, a pack of snow wolves at her heels")
B.unit("avalanche_caller", "Avalanche Caller", 7, 5, 8, [],
       "When summoned: Deal 2 to all enemies. Frostbite the strongest enemy.",
       [ab(S, [dmg("all_enemies", 2), op("frostbite", target="strongest_enemy")])], "epic", ["witch"],
       "a witch on a mountain ridge raising her arms as an avalanche thunders down on an army")
B.unit("tundra_yeti_brute", "Tundra Yeti", 6, 7, 7, [],
       "When I survive damage, grant me +2|+0.",
       [ab("on_survive_damage", [perm("self", 2, 0)])], "common", ["beast"],
       "a hulking white-furred yeti roaring with icicles hanging from its arms")
B.unit("hoarfrost_jarl", "Hoarfrost Jarl", 7, 6, 8, [],
       "Round Start: Grant your Rimeborn +1|+1.",
       [ab("round_start", [perm("all_allies", 1, 1, with_subtype="rimeborn")])], "rare", ["rimeborn"],
       "a jarl in a crown of frozen antlers on an ice throne inside a great longhouse")
B.unit("icebound_leviathan", "Icebound Leviathan", 8, 8, 11, [],
       "When I block: Frostbite the attacker.",
       [ab("on_block", [op("frostbite", target="event_unit")])], "rare", ["beast"],
       "a whale-sized leviathan breaking up through sea ice, frost pouring from its jaws")
B.unit("rime_saga_singer", "Saga Singer of the Rime", 6, 4, 7, [],
       "When summoned: Draw 2. Your units in hand get +1|+1.",
       [ab(S, [draw(2), op("buff_hand", cards="hand_units", power=1, health=1)])], "rare", ["rimeborn"],
       "a skald with a carved horn harp singing by a fire as warriors listen in the snow")
B.unit("glacial_warlord", "Glacial Warlord", 7, 7, 7, ["overwhelm"],
       "When I attack: Frostbite the weakest enemy.",
       [ab("on_attack", [op("frostbite", target="weakest_enemy")])], "common", ["giant"],
       "a towering warlord in plate of blue glacial ice swinging a great frozen axe")

# =============================================================================================== Gearhaven (8)
B = BASE.at("Gearhaven", motif="gear")
plain(B, "brass_siege_golem", "Brass Siege Golem", 7, 8, 9, ["overwhelm"], "common", ["construct"],
      "a riveted brass golem with a boiler for a chest, steam pouring from its shoulders as it marches")
plain(B, "armoured_aerostat", "Armoured Aerostat", 6, 6, 7, ["elusive"], "common", ["construct"],
      "an armoured airship gondola under a patched balloon, cannons poking from its sides above rooftops")
B.unit("chief_artificer", "Chief Artificer", 7, 5, 8, [],
       "When summoned: Summon two Lab Drones.",
       [ab(S, [op("summon", card="base:lab_drone", count=2)])], "epic", ["inventor"],
       "an artificer with a mechanical arm assembling two small drones on a cluttered bench")
B.unit("piston_breaker", "Piston Breaker", 6, 7, 6, [],
       "When I attack: Grant me +2|+0 this round.",
       [ab("on_attack", [temp("self", 2, 0)])], "common", ["construct"],
       "a squat construct with two huge piston fists pounding a stone wall to rubble")
B.unit("tinkerers_guildmaster", "Guildmaster of Tinkerers", 7, 6, 7, [],
       "When summoned: Your units in hand get +2|+1.",
       [ab(S, [op("buff_hand", cards="hand_units", power=2, health=1)])], "rare", ["inventor"],
       "a portly guildmaster unrolling blueprints in a great hall of hanging machines")
B.unit("arc_furnace_engine", "Arc Furnace Engine", 8, 7, 9, [],
       "When summoned: Deal 3 to the strongest enemy and 1 to all other enemies.",
       [ab(S, [dmg("strongest_enemy", 3), dmg("all_enemies", 1)])], "epic", ["construct"],
       "a huge furnace engine on tracks throwing arcs of lightning from twin coils")
B.unit("clockwork_regulator", "Clockwork Regulator", 6, 6, 8, [],
       "When an ally survives damage, grant it +1|+0.",
       [ab("ally_survives_damage", [perm("event_unit", 1, 0)])], "rare", ["construct"],
       "a tall clockwork figure with a pendulum chest calmly repairing dented machines")
B.unit("dirigible_bomber", "Dirigible Bomber", 8, 7, 8, ["elusive"],
       "When I strike the enemy Nexus: Deal 1 to all enemies.",
       [ab("on_nexus_strike", [dmg("all_enemies", 1)])], "rare", ["construct"],
       "a long brass dirigible dropping crates of sparks onto an enemy camp below")

# =============================================================================================== Starweald (8)
B = BASE.at("Starweald", motif="moon")
plain(B, "comet_stag", "Comet Stag", 6, 7, 6, ["elusive"], "common", ["celestial", "beast"],
      "a giant stag with antlers of starlight leaping across a night sky, a comet tail behind it")
plain(B, "moonstone_colossus", "Moonstone Colossus", 8, 8, 11, ["barrier"], "common", ["construct", "celestial"],
      "a colossus carved from glowing moonstone kneeling in a silver forest clearing")
B.unit("grand_astrologer", "Grand Astrologer", 7, 5, 7, [],
       "When summoned: Draw 2. Refill 2 mana.",
       [ab(S, [draw(2), op("refill_mana", amount=2)])], "rare", ["mage"],
       "an astrologer at a giant brass orrery reading a ring of turning planets")
B.unit("starfall_abbot", "Abbot of Falling Stars", 6, 5, 7, [],
       "When you cast a spell, grant your other Monks +1|+0.",
       [ab("spell_cast", [perm("other_allies", 1, 0, with_subtype="monk")])], "rare", ["monk"],
       "a calm abbot meditating as tiny falling stars drift down around his kneeling monks")
B.unit("eclipse_guardian", "Eclipse Guardian", 8, 7, 9, ["spellshield"],
       "Round Start: Heal all allies 2.",
       [ab("round_start", [heal("all_allies", 2)])], "rare", ["celestial"],
       "a winged guardian holding a dark eclipse disc ringed with silver fire")
B.unit("nebula_dragon", "Nebula Dragon", 8, 8, 8, ["elusive"],
       "When summoned: Deal 2 to all enemies.",
       [ab(S, [dmg("all_enemies", 2)])], "epic", ["celestial", "drake"],
       "a vast dragon made of swirling purple nebula and stars coiling across the sky")
B.unit("orbit_keeper", "Keeper of Orbits", 7, 6, 7, [],
       "When summoned: Stun the two strongest enemies.",
       [ab(S, [op("stun", target="strongest_enemy"), op("stun", target="strongest_enemy")])], "epic", ["mage"],
       "a mage keeping three small moons orbiting her hands, enemies frozen mid-step")
B.unit("silverleaf_monk", "Silverleaf Grandmaster", 6, 6, 6, ["quick_attack"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)])], "common", ["monk"],
       "an old martial monk in silver leaf robes striking with an open palm that glows like the moon")

# =============================================================================================== Crimson Reach (8)
B = BASE.at("Crimson Reach", motif="blade")
plain(B, "blood_arena_titan", "Blood Arena Titan", 8, 10, 9, ["overwhelm"], "common", ["gladiator"],
      "a giant gladiator in a crimson helm standing over a fallen beast in a roaring arena")
plain(B, "crimson_war_rhino", "Crimson War Rhino", 6, 7, 7, ["challenger"], "common", ["beast"],
      "a war rhino in red-lacquered barding charging across sand, a rider whooping on its back")
B.unit("sanguine_high_priest", "Sanguine High Priest", 7, 5, 8, ["lifesteal"],
       "When summoned: Drain 3 from the strongest enemy.",
       [ab(S, [drain("strongest_enemy", 3)])], "rare", ["bloodsworn", "mage"],
       "a high priest in red robes drawing a ribbon of blood out of a distant enemy")
B.unit("champion_of_a_hundred_bouts", "Veteran of a Hundred Bouts", 7, 7, 7, ["challenger"],
       "When I kill a unit, grant me +2|+0 and Quick Attack.",
       [ab("on_kill", [perm("self", 2, 0), grant("self", "quick_attack")])], "epic", ["gladiator"],
       "a battle-scarred gladiator with a hundred tally marks carved into his shield")
B.unit("crimson_sentinel", "Crimson Sentinel", 6, 5, 8, ["regeneration"],
       "When an ally dies, grant me +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)])], "common", ["bloodsworn"],
       "a towering sentinel in blood-red armour guarding a temple stair littered with fallen")
B.unit("arena_beastmaster", "Arena Beastmaster", 7, 6, 7, [],
       "When summoned: Grant your other Beasts and Gladiators +1|+1.",
       [ab(S, [perm("other_allies", 1, 1, with_subtype="beast"), perm("other_allies", 1, 1, with_subtype="gladiator")])],
       "rare", ["gladiator"], "a beastmaster cracking a whip as lions and a bear prowl out of arena gates")
B.unit("bloodrite_berserker", "Bloodrite Berserker", 6, 8, 5, ["lifesteal"],
       "When summoned: Deal 2 to me.",
       [ab(S, [dmg("self", 2)])], "common", ["bloodsworn"],
       "a wild berserker roaring with twin axes raised, red mist rising off his skin")
B.unit("crimson_empress", "Crimson Empress", 8, 7, 9, [],
       "When summoned: Heal all allies 3. Grant them +2|+0.",
       [ab(S, [heal("all_allies", 3), perm("all_allies", 2, 0)])], "epic", ["bloodsworn"],
       "an empress in a gown of red silk and gold raising a goblet as her guard kneels")

# =============================================================================================== Thornwild (8)
B = BASE.at("Thornwild", motif="claw")
plain(B, "thornback_behemoth", "Thornback Behemoth", 8, 9, 10, ["overwhelm"], "common", ["beast"],
      "a gigantic armoured beast with thorny vines growing down its spine crashing through a forest")
plain(B, "old_growth_sentinel", "Old Growth Sentinel", 7, 6, 10, ["regeneration"], "common", ["treant"],
      "a tall mossy treant standing guard at the edge of a primeval forest at dawn")
B.unit("thistling_grandmother", "Thistling Grandmother", 6, 5, 7, [],
       "When summoned: Summon three Thistlings.",
       [ab(S, [op("summon", card="base:thistling", count=3)])], "epic", ["thistling"],
       "a wizened thistle-headed matriarch with three tiny thistlings tumbling out of her cloak")
B.unit("great_bear_of_the_wild", "Great Bear of the Wild", 7, 8, 7, ["challenger"],
       "When I attack: Grant me +0|+3 this round.",
       [ab("on_attack", [temp("self", 0, 3)])], "common", ["beast"],
       "a massive brown bear with flowers in its fur rearing up to roar in a forest glade")
B.unit("rootking", "Rootking", 8, 6, 9, ["tough"],
       "Round Start: Grant your Treants +1|+1.",
       [ab("round_start", [perm("all_allies", 1, 1, with_subtype="treant")])], "rare", ["treant"],
       "a crowned king of tangled roots seated in a throne of living wood")
B.unit("wildwood_huntmaster", "Wildwood Huntmaster", 6, 6, 6, [],
       "When summoned: Deal 3 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 3)])], "rare", ["hunter"],
       "a huntmaster with a great bow of living wood drawing an arrow wrapped in vines")
B.unit("primal_stag_lord", "Primal Stag Lord", 7, 7, 7, ["overwhelm"],
       "When summoned: Grant your other Beasts +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="beast")])], "epic", ["beast"],
       "a towering stag lord with mossy antlers leading wolves and boars out of the trees")
B.unit("bramble_warden", "Bramble Warden", 6, 4, 9, ["tough"],
       "When an ally blocks, deal 1 to all enemies.",
       [ab("ally_blocks", [dmg("all_enemies", 1)], per_round=1)], "rare", ["treant"],
       "a hunched treant of black thorny brambles shielding smaller creatures behind it")

# =============================================================================================== Saltspire (8)
B = BASE.at("Saltspire", motif="wave")
plain(B, "reef_titan", "Reef Titan", 8, 8, 11, ["tough"], "common", ["deepkin"],
      "a giant deepkin armoured in living coral wading out of a bright reef")
plain(B, "storm_galleon", "Storm Galleon", 7, 8, 8, ["overwhelm"], "common", ["pirate", "construct"],
      "a black galleon with torn red sails ramming through towering storm waves")
B.unit("tidecaller_matriarch", "Tidecaller Matriarch", 7, 5, 8, [],
       "When summoned: Recall the weakest enemy. Draw 1.",
       [ab(S, [op("recall", target="weakest_enemy"), draw(1)])], "rare", ["deepkin"],
       "a deepkin matriarch with a coral staff pulling a wave back across a beach")
B.unit("powder_keg_captain", "Powder Keg Captain", 6, 6, 7, [],
       "When I attack: Deal 2 to the enemy Nexus.",
       [ab("on_attack", [dmg("enemy_nexus", 2)])], "rare", ["pirate"],
       "a grinning captain with lit fuses in her beard leaping aboard an enemy ship")
B.unit("abyssal_maw", "Trench Maw", 8, 9, 8, ["fearsome"],
       "When I kill a unit, heal me 3.",
       [ab("on_kill", [heal("self", 3)])], "epic", ["deepkin", "beast"],
       "a huge deep-sea fish with lantern lures and a gaping maw rising from the black")
B.unit("smugglers_admiral", "Smugglers' Admiral", 7, 6, 7, [],
       "When summoned: Grant your other Pirates +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="pirate")])], "epic", ["pirate"],
       "an admiral in a coat lined with stolen medals counting chests on a moonlit dock")
B.unit("harpoon_whaler", "Harpoon Whaler", 6, 6, 7, [],
       "When summoned: Deal 4 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 4)])], "common", ["pirate"],
       "a whaler on a pitching boat hurling a huge iron harpoon at a shape in the waves")
B.unit("maelstrom_serpent", "Maelstrom Serpent", 8, 7, 9, ["elusive"],
       "Round End: Deal 1 to all enemies.",
       [ab("round_end", [dmg("all_enemies", 1)])], "rare", ["deepkin", "beast"],
       "a sea serpent circling at the centre of a giant whirlpool, ships tilting at its edge")

# =============================================================================================== Hollowfen (8)
B = BASE.at("Hollowfen", motif="skull")
plain(B, "fen_drowned_giant", "Drowned Giant", 8, 9, 10, ["fearsome"], "common", ["wraith", "giant"],
      "a bloated drowned giant rising out of black water with reeds and chains hanging from it")
plain(B, "mire_hulk", "Mire Hulk", 6, 6, 8, ["regeneration"], "common", ["elemental"],
      "a slouching hulk of green bog mud dripping with roots, eyes glowing yellow")
B.unit("coven_mother", "Coven Mother", 7, 5, 7, [],
       "When summoned: Deal 2 to all enemies. Heal your Nexus 2.",
       [ab(S, [dmg("all_enemies", 2), heal("own_nexus", 2)])], "epic", ["witch"],
       "a coven mother in a ring of black candles chanting as green fire rises from the bog")
B.unit("grave_tide_reaper", "Grave-Tide Reaper", 6, 6, 6, ["challenger"],
       "When I kill a unit, revive your most recently dead ally.",
       [ab("on_kill", [op("revive", count=1)])], "rare", ["wraith"],
       "a hooded reaper wading through misty marsh water with a long rusted scythe")
B.unit("swamp_hydra", "Swamp Hydra", 8, 8, 9, ["regeneration"],
       "When I attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "rare", ["beast"],
       "a five-headed swamp hydra hissing out of a fog-covered bog")
B.unit("hollow_choir", "Fen Choir", 7, 5, 8, ["elusive"],
       "Round End: Drain 1 from all enemies.",
       [ab("round_end", [drain("all_enemies", 1)])], "rare", ["wraith"],
       "a choir of hollow-eyed ghosts singing in a ruined chapel sunk in the swamp")
B.unit("bogwitch_crone", "Bog Crone", 6, 5, 7, [],
       "When summoned: Silence the strongest enemy. Draw 1.",
       [ab(S, [op("silence", target="strongest_enemy"), draw(1)])], "common", ["witch"],
       "a crooked old crone hushing a warrior with one finger as his runes go dark")
B.unit("broodheart_matron", "Broodheart Matron", 7, 6, 8, [],
       "When summoned: Summon two Broodlings.",
       [ab(S, [op("summon", card="base:broodling", count=2)])], "rare", ["broodling", "beast"],
       "a huge spider-like swamp matron as two hatchlings crawl from glowing eggs")

# =============================================================================================== Cinderholt (7)
B = BASE.at("Cinderholt", motif="anvil")
plain(B, "anvilback_tortoise", "Anvilback Tortoise", 7, 6, 12, ["tough"], "common", ["beast"],
      "a giant tortoise with a great iron anvil fused to its shell, embers in its cracks")
plain(B, "magma_brute", "Slagfist Brute", 6, 8, 6, ["overwhelm"], "common", ["elemental"],
      "a hunched brute of cooling magma with glowing fists, steam rising off it")
B.unit("forge_lord", "Forge Lord", 8, 7, 9, [],
       "When summoned: Grant your other allies +2|+2.",
       [ab(S, [perm("other_allies", 2, 2)])], "epic", ["smith", "giant"],
       "a giant forge lord with a beard of flame lifting a white-hot blade from an anvil")
B.unit("ember_drake_matriarch", "Ember Drake Matriarch", 7, 7, 7, [],
       "When I attack: Deal 2 to the strongest enemy.",
       [ab("on_attack", [dmg("strongest_enemy", 2)])], "rare", ["drake"],
       "a big red drake matriarch spreading burning wings over a nest of embers")
B.unit("cinder_golem_foreman", "Cinder Golem Foreman", 6, 5, 8, [],
       "When you summon a Construct, grant it +2|+0.",
       [ab("ally_summoned", [perm("event_unit", 2, 0)], conditions=[cond("event_card_subtype", subtype="construct")])],
       "rare", ["construct", "smith"], "a stone golem foreman with a soot-black apron pointing smaller golems to their work")
B.unit("volcano_heart", "Heart of the Volcano", 8, 6, 9, [],
       "Round Start: Deal 1 to all enemies and the enemy Nexus.",
       [ab("round_start", [dmg("all_enemies", 1), dmg("enemy_nexus", 1)])], "epic", ["elemental"],
       "a burning elemental heart floating above a lava lake, pulsing with heat")
B.unit("runesmith_master", "Master Runesmith", 7, 6, 7, [],
       "When summoned: Grant your other Smiths +2|+1. Draw 1.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="smith"), draw(1)])], "rare", ["smith"],
       "a dwarf-like runesmith carving glowing runes into a hammer head by firelight")

# =============================================================================================== The Worldspine (8)
B = BEY.at("The Worldspine", motif="claw")
plain(B, "mountain_back_titan", "Mountain-Back Titan", 8, 9, 11, ["tough"], "common", ["titan"],
      "a titan so large a pine forest grows on its back, walking slowly through low clouds")
plain(B, "spine_ridge_ox", "Ridge Ox", 6, 7, 7, ["overwhelm"], "common", ["beast"],
      "a giant shaggy ox with stone horns climbing a cliff path in the mountains")
B.unit("titan_caller", "Titan Caller", 7, 5, 8, [],
       "When summoned: Draw 2 Titans.",
       [ab(S, [draw(2, subtype="titan")])], "epic", ["acolyte"],
       "an acolyte blowing a great stone horn as distant titans turn their heads")
B.unit("rockslide_giant", "Rockslide Giant", 7, 8, 7, [],
       "When summoned: Deal 2 to all enemies.",
       [ab(S, [dmg("all_enemies", 2)])], "rare", ["giant"],
       "a giant pushing a whole cliff face down onto an army in the pass below")
B.unit("deepstone_smith", "Deepstone Smith", 6, 5, 7, [],
       "When summoned: Grant your other Titans and Giants +1|+1.",
       [ab(S, [perm("other_allies", 1, 1, with_subtype="titan"), perm("other_allies", 1, 1, with_subtype="giant")])],
       "rare", ["smith"], "a smith working at an anvil carved into a titan's knuckle")
B.unit("storm_crown_elemental", "Storm-Crown Elemental", 8, 7, 9, [],
       "Round Start: Deal 2 to the strongest enemy.",
       [ab("round_start", [dmg("strongest_enemy", 2)])], "rare", ["elemental"],
       "an elemental of thunderclouds wrapped around a mountain peak, lightning in its crown")
B.unit("titan_herdmother", "Titan Herdmother", 8, 7, 10, [],
       "When summoned: Grant your other allies +1|+2.",
       [ab(S, [perm("other_allies", 1, 2)])], "epic", ["titan", "beast"],
       "a great mother titan with small titans walking in her shadow across a valley")
B.unit("avalanche_ram", "Scree Ram", 6, 7, 6, ["challenger"],
       "When I attack: Grant me +2|+0 this round.",
       [ab("on_attack", [temp("self", 2, 0)])], "common", ["beast"],
       "a mountain ram the size of a house charging down a slope in a cloud of snow")

# =============================================================================================== Neon Verge (7)
B = BEY.at("Neon Verge", motif="helix")
plain(B, "suppression_mech", "Suppression Mech", 7, 8, 9, ["tough"], "common", ["mecha"],
      "a heavy armoured enforcer mech with a glowing shield wall advancing down a neon-lit street")
B.unit("street_samurai_boss", "Street Boss", 6, 6, 6, ["quick_attack"],
       "When I strike a unit, draw 1.",
       [ab("on_strike_unit", [draw(1)], per_round=1)], "rare", ["cyborg"],
       "a cyborg crime boss with a glowing blade arm under a rain-soaked neon sign")
B.unit("hive_server", "Hive Server", 7, 5, 8, [],
       "Round Start: Grant your Drones +1|+1.",
       [ab("round_start", [perm("all_allies", 1, 1, with_subtype="drone")])], "rare", ["construct", "drone"],
       "a towering server stack with drones docking in glowing ports along its sides")
B.unit("orbital_strike_relay", "Orbital Strike Relay", 8, 6, 9, [],
       "When summoned: Deal 4 to the strongest enemy and 2 to the enemy Nexus.",
       [ab(S, [dmg("strongest_enemy", 4), dmg("enemy_nexus", 2)])], "epic", ["construct"],
       "a rooftop relay dish calling down a white beam from orbit onto the street")
B.unit("synth_choir", "Synth Choir", 6, 4, 8, [],
       "When summoned: Your units in hand get +1|+1. Draw 1.",
       [ab(S, [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)])], "common", ["synth"],
       "a row of glowing synthetic singers harmonising on a holographic stage")
B.unit("blacksite_juggernaut", "Blacksite Juggernaut", 8, 9, 9, ["overwhelm"],
       "When I survive damage, grant me +1|+1.",
       [ab("on_survive_damage", [perm("self", 1, 1)])], "rare", ["cyborg"],
       "a hulking cyborg juggernaut tearing through a lab door, cables trailing from its spine")
B.unit("ghost_in_the_grid", "Ghost in the Grid", 7, 6, 6, ["elusive"],
       "When summoned: Silence the strongest enemy and Stun the weakest enemy.",
       [ab(S, [op("silence", target="strongest_enemy"), op("stun", target="weakest_enemy")])], "epic", ["netrunner"],
       "a translucent netrunner made of light code stepping out of a wall of screens")

# =============================================================================================== The Hellbreak (8)
B = HELL.at("The Hellbreak", motif="horns")
plain(B, "cinder_ogre", "Cinder Ogre", 7, 9, 8, ["overwhelm"], "common", ["fiend"],
      "a horned cinder ogre dragging a burning lamppost down a rain-slick alley")
plain(B, "abyssal_gatehound", "Abyssal Gatehound", 6, 7, 6, ["challenger"], "common", ["fiend"],
      "a three-eyed hellhound with smoking jaws straining at a broken chain")
B.unit("archfiend_of_the_pit", "Archfiend of the Pit", 8, 8, 9, ["fearsome"],
       "When summoned: Deal 3 to the strongest enemy and 2 to your Nexus.",
       [ab(S, [dmg("strongest_enemy", 3), dmg("own_nexus", 2)])], "epic", ["fiend"],
       "a winged archfiend rising out of a burning manhole, shadows stretching across the street")
B.unit("relic_hunter_matron", "Relic-Hunter Matron", 7, 6, 7, [],
       "When summoned: Draw 2 Hunters.",
       [ab(S, [draw(2, subtype="hunter")])], "rare", ["hunter"],
       "a stern older hunter opening a long case of blessed weapons in a church basement")
B.unit("hellfire_gunslinger", "Hellfire Gunslinger", 6, 6, 6, ["quick_attack"],
       "When I attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "rare", ["hunter"],
       "a hunter in a red coat firing two pistols that trail hellfire across a rooftop")
B.unit("chain_warden_demon", "Hellchain Warden", 7, 6, 8, [],
       "When summoned: Stun the two strongest enemies.",
       [ab(S, [op("stun", target="strongest_enemy"), op("stun", target="strongest_enemy")])], "rare", ["fiend"],
       "a demon warden whipping glowing chains around two struggling figures")
B.unit("familiar_swarmlord", "Familiar Broodlord", 6, 5, 7, [],
       "When you summon a Familiar, grant it +2|+2.",
       [ab("ally_summoned", [perm("event_unit", 2, 2)], conditions=[cond("event_card_subtype", subtype="familiar")])],
       "rare", ["familiar"], "a large winged familiar with smaller imps nesting in its horns")
B.unit("grand_exorcist", "Grand Exorcist", 8, 7, 8, ["lifesteal"],
       "When summoned: Deal 2 to all enemies. Heal your Nexus 3.",
       [ab(S, [dmg("all_enemies", 2), heal("own_nexus", 3)])], "epic", ["hunter"],
       "an exorcist in a white collar raising a burning book as demons scatter")

# =============================================================================================== The Forgotten One (4)
B = FORG.at("The Forgotten One", motif="lantern")
plain(B, "farm_shire_horse", "Shire Horse", 7, 7, 9, ["tough"], "common", ["kin"],
      "a huge gentle shire horse with feathered hooves standing by a farm gate in morning mist")
B.unit("family_reunion", "The Whole Family", 8, 7, 9, [],
       "When summoned: Grant your other allies +1|+1. Draw 1.",
       [ab(S, [perm("other_allies", 1, 1), draw(1)])], "epic", ["kin", "household"],
       "a big family crowded round a long table in a warm kitchen, laughing over dinner")
B.unit("old_lighthouse_keeper", "Lighthouse Keeper", 6, 5, 8, [],
       "Round End: Heal all allies 2.",
       [ab("round_end", [heal("all_allies", 2)])], "rare", ["kin"],
       "an old keeper climbing the spiral stair of a lighthouse with a lantern on a stormy night")
B.unit("allotment_giant", "Allotment Gardener", 6, 6, 8, [],
       "When an ally survives damage, heal it 2.",
       [ab("ally_survives_damage", [heal("event_unit", 2)])], "common", ["kin"],
       "a tall gardener in wellies leaning on a spade among giant vegetables at dusk")

# =============================================================================================== The Hollow Carnival (8)
B = BEY.at("The Hollow Carnival", motif="mirror")
plain(B, "funhouse_golem", "Funhouse Golem", 8, 9, 10, ["tough"], "common", ["toy"],
      "a towering golem made of a crooked funhouse with mirror eyes and a slide for a tongue")
plain(B, "fire_eater_giant", "Fire-Eater Giant", 6, 7, 7, ["overwhelm"], "common", ["performer"],
      "a giant fire-eater breathing a huge plume of flame over a dark fairground crowd")
B.unit("lion_tamers_pride", "Lion Tamer's Pride", 7, 6, 8, [],
       "When summoned: Grant your other Beasts +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="beast")])], "rare", ["performer", "beast"],
       "a lion tamer in a tattered red coat with three great maned lions circling her")
B.unit("hall_of_mirrors_keeper", "Keeper of the Mirror Hall", 7, 5, 8, [],
       "When summoned: Create a copy of your strongest other ally in hand.",
       [ab(S, [op("create_copy", target="strongest_other_ally")])], "epic", ["performer"],
       "a pale keeper in a hall of warped mirrors, many reflections stepping out of the glass")
B.unit("cannonball_daredevil", "Cannonball Daredevil", 6, 6, 5, ["quick_attack"],
       "When summoned: Deal 3 to the enemy Nexus.",
       [ab(S, [dmg("enemy_nexus", 3)])], "common", ["performer"],
       "a daredevil in a striped helmet blasting out of a huge painted circus cannon")
B.unit("calliope_colossus", "Calliope Colossus", 8, 7, 9, [],
       "Round Start: Grant your Performers +1|+1.",
       [ab("round_start", [perm("all_allies", 1, 1, with_subtype="performer")])], "epic", ["toy"],
       "a giant walking steam calliope with brass pipes blasting a wheezing tune")
B.unit("ghost_trapeze_troupe", "Ghost Trapeze Troupe", 7, 6, 7, ["elusive"],
       "When I strike the enemy Nexus: Grant your other allies +1|+0.",
       [ab("on_nexus_strike", [perm("other_allies", 1, 0)])], "rare", ["performer"],
       "a troupe of ghostly trapeze artists swinging high under a torn big-top canvas")
B.unit("ticket_booth_mimic", "Ticket Booth Mimic", 6, 7, 8, [],
       "When I block: Deal 2 to the attacker.",
       [ab("on_block", [dmg("event_unit", 2)])], "rare", ["toy"],
       "a painted ticket booth with a toothy grin snapping open its shutter at a passer-by")

# =============================================================================================== The Drake Clans (4)
B = BEY.at("The Drake Clans", motif="flame")
plain(B, "greatwing_broodsire", "Greatwing Broodsire", 7, 8, 8, ["elusive"], "common", ["drake"],
      "a vast grey drake broodsire with tattered wings perched on a mountain eyrie")
B.unit("whelp_nursery_keeper", "Eyrie Nurse", 6, 5, 7, [],
       "When summoned: Summon two Ember Whelps.",
       [ab(S, [op("summon", card="beyond:ember_whelp", count=2)])], "rare", ["rider"],
       "a clan rider in a fur cloak carrying two baby drakes out of a warm nest cave")
B.unit("skyclan_warlord", "Skyclan Warlord", 8, 7, 9, [],
       "When I attack: Grant your other attacking allies +2|+1 this round.",
       [ab("on_attack", [temp("attacking_allies", 2, 1)])], "epic", ["rider"],
       "a warlord on a huge black drake leading a wing of riders through storm clouds")
B.unit("emberhide_drake", "Emberhide Drake", 6, 6, 6, [],
       "When summoned: Deal 2 to the strongest enemy and 1 to all other enemies.",
       [ab(S, [dmg("strongest_enemy", 2), dmg("all_enemies", 1)])], "common", ["drake"],
       "a red-scaled drake with smouldering hide breathing a wide sheet of embers")

# =============================================================================================== Astralab packs (5 + 5 + 3)
B = LIGHT
plain(B, "lightforged_warhost", "Lightforged Warhost", 8, 8, 10, ["barrier"], "common", ["templar"],
      "a host of golden templars marching shoulder to shoulder, shields blazing with light")
B.unit("cathedral_guardian", "Cathedral Guardian", 7, 6, 9, ["tough"],
       "When an ally blocks, heal it 3.",
       [ab("ally_blocks", [heal("event_unit", 3)])], "rare", ["templar"],
       "a towering stone-and-gold guardian stepping down from a cathedral facade")
B.unit("grand_pilgrimage", "Grand Pilgrimage", 6, 5, 7, [],
       "When summoned: Grant your other Pilgrims and Templars +1|+1.",
       [ab(S, [perm("other_allies", 1, 1, with_subtype="pilgrim"), perm("other_allies", 1, 1, with_subtype="templar")])],
       "common", ["pilgrim"], "a long line of pilgrims with banners crossing a golden plain at dawn")
B.unit("sunlance_paladin", "Sunlance Paladin", 7, 7, 7, ["challenger"],
       "When I kill a unit, heal your Nexus 3.",
       [ab("on_kill", [heal("own_nexus", 3)])], "rare", ["templar", "knight"],
       "a paladin on a white horse driving a lance of sunlight through a dark foe")
B.unit("eternal_archon", "Eternal Archon", 8, 7, 9, [],
       "Round Start: Heal all allies 2 and grant them +1|+0.",
       [ab("round_start", [heal("all_allies", 2), perm("all_allies", 1, 0)])], "epic", ["celestial"],
       "a radiant archon with a halo of turning rings hovering above a kneeling army")
B = TORM
plain(B, "spiked_executioner", "Spiked Executioner", 7, 8, 8, ["fearsome"], "common", ["tormentor"],
      "a hooded executioner in barbed armour leaning on a huge jagged axe")
B.unit("pain_choir_conductor", "Conductor of the Pain Choir", 7, 5, 8, [],
       "Round End: Deal 1 to all enemies and your Nexus.",
       [ab("round_end", [dmg("all_enemies", 1), dmg("own_nexus", 1)])], "rare", ["tormentor"],
       "a gaunt conductor waving a bone baton before a choir of chained screaming figures")
B.unit("rack_master", "Rack Master", 6, 6, 7, [],
       "When summoned: Stun the strongest enemy. Grant me +2|+0.",
       [ab(S, [op("stun", target="strongest_enemy"), perm("self", 2, 0)])], "common", ["tormentor"],
       "a brutish tormentor cranking a great wheel in a dungeon lit by braziers")
B.unit("scourge_hound_pack", "Scourge Hound Pack", 7, 7, 7, ["overwhelm"],
       "When I attack: Deal 1 to all enemies and 1 to me.",
       [ab("on_attack", [dmg("all_enemies", 1), dmg("self", 1)])], "rare", ["beast", "tormentor"],
       "a pack of flayed hounds in spiked collars bounding through a burning field")
B.unit("tyrant_of_thorns", "Tyrant of Thorns", 8, 7, 8, ["lifesteal"],
       "When summoned: Deal 3 to all other units.",
       [ab(S, [dmg("all_enemies", 3), dmg("other_allies", 3)])], "epic", ["tormentor"],
       "a tyrant on a throne of black thorns as barbs burst from the ground around him")
B = REV
plain(B, "void_leviathan", "Void Leviathan", 8, 9, 10, ["elusive"], "common", ["voidborn"],
      "a colossal eyeless leviathan swimming through a starless void, small worlds in its wake")
B.unit("herald_of_the_last_hour", "Herald of the Last Hour", 7, 5, 8, [],
       "When summoned: Draw 2. Deal 2 to all enemies.",
       [ab(S, [draw(2), dmg("all_enemies", 2)])], "epic", ["herald"],
       "a herald with a trumpet of black glass announcing a crack splitting the sky")
B.unit("riftborn_sentinel", "Riftborn Sentinel", 6, 6, 7, ["spellshield"],
       "When you cast a spell, grant me +1|+1.",
       [ab("spell_cast", [perm("self", 1, 1)])], "rare", ["voidborn"],
       "a sentinel of violet crystal standing in a glowing rift, spells bending toward it")


def main():
    for b in ALL:
        b.write()
    bad = []
    for b in ALL:
        bad += b.report(low=1.0, high=1.45)
    ids = {c["id"] for b in ALL for c in b.cards}
    wp = wording_problems(ids)
    for w in wp:
        print("wording:", w)
    print("total cards:", len(ids))
    return 1 if (bad or wp) and "--check" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
