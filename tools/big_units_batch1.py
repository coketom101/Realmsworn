"""Big units batch 1 (2026-12-10, Riot curve check follow-up): about 100 new reward units costing 6-8.

The Riot curve check (tools/riot_curve_check.py) found that cards costing 6+ are about 6% of our player units against
19% of the original game's followers. Thomas chose to lift every region to about 12% first: the count per region is
the "to reach 12%" column of that report. A few in each group are plain big bodies (keywords only, no text) that read
at a glance. Original designs; every card is a reward_pool card (it joins every adventure's card pool).

    python tools/big_units_batch1.py         writes content/<pack>/cards/big_units1.json + picture subjects

The JSON is the source of truth after tuning; to rebuild, delete the fragments and re-run.
"""
import sys

import overhaul_cards
from overhaul_cards import Batch, ab, cmp, cond, count_sub, dmg, draw, drain, grant, heal, op, perm, temp, wording_problems

# The two own packs keep their card pictures in their themed looks files too.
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

FILE = "big_units1"
BASE = Batch("base", FILE)
BEY = Batch("beyond", FILE)
HELL = Batch("hellbreak", FILE)
FORG = Batch("forgotten", FILE)
LIGHT = Batch("astra_elight", FILE).at("Order of the Eternal Light", motif="sun")
TORM = Batch("astra_torment", FILE).at("Reign of Torment", motif="maw")
ALL = [BASE, BEY, HELL, FORG, LIGHT, TORM]


def plain(b, key, name, cost, p, h, kw, rarity, subs, look):
    return b.unit(key, name, cost, p, h, kw, "", [], rarity, subs, look)


S = "on_summon"

# =============================================================================================== Iron Dominion (8)
B = BASE.at("Iron Dominion", motif="banner")
plain(B, "dominion_siege_tower", "Dominion Siege Tower", 7, 7, 10, ["tough"], "common", ["construct"],
      "a rolling iron siege tower crowded with soldiers grinding toward a fortress wall under grey banners")
B.unit("grey_legion_marshal", "Grey Legion Marshal", 7, 6, 7, [], "When summoned: Summon two Legion Soldiers.",
       [ab(S, [op("summon", card="base:legion_soldier", count=2)])], "epic", ["soldier"],
       "a stern marshal in a grey greatcloak pointing a baton as two legionnaires march out beside him")
B.unit("warhorse_paladin", "Warhorse Paladin", 6, 6, 5, ["overwhelm"],
       "When summoned: Grant your other Knights +2|+0 and Overwhelm.",
       [ab(S, [perm("other_allies", 2, 0, with_subtype="knight"), grant("other_allies", "overwhelm", with_subtype="knight")])],
       "rare", ["knight"], "a paladin on a huge armoured warhorse rearing before a line of mounted knights")
B.unit("bombard_crew", "Bombard Crew", 8, 7, 9, [], "When summoned: Deal 4 to the enemy Nexus.",
       [ab(S, [dmg("enemy_nexus", 4)])], "rare", ["soldier", "construct"],
       "soldiers lighting the fuse of a massive iron bombard cannon, smoke and sparks around them")
B.unit("shieldline_commander", "Shieldline Commander", 6, 4, 8, ["tough"],
       "When an ally blocks, grant it +2|+2.",
       [ab("ally_blocks", [perm("event_unit", 2, 2)])], "rare", ["soldier"],
       "a broad commander bellowing orders behind a wall of locked tower shields")
B.unit("ninth_legion_colossus", "Ninth Legion Colossus", 8, 8, 9, ["overwhelm"],
       "When summoned: Grant your other Soldiers +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="soldier")])], "epic", ["construct", "soldier"],
       "a towering iron war-golem stamped with a legion numeral, soldiers marching in its shadow")
B.unit("iron_lancer_captain", "Iron Lancer Captain", 6, 6, 6, ["challenger"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)])], "common", ["knight"],
       "a captain in blackened plate levelling a heavy iron lance across a muddy battlefield")
B.unit("war_council_strategist", "War Council Strategist", 7, 5, 7, [],
       "When summoned: Draw 2. Your Soldiers and Knights in hand get +1|+1.",
       [ab(S, [draw(2), op("buff_hand", cards="hand_units", power=1, health=1)])], "rare", ["soldier", "mage"],
       "an old strategist moving iron figures across a war-table map lit by a single lamp")

# =============================================================================================== Crimson Reach (7)
B = BASE.at("Crimson Reach", motif="blade")
plain(B, "pit_colossus", "Pit Colossus", 8, 10, 9, ["overwhelm", "fearsome"], "common", ["gladiator"],
      "a gigantic scarred gladiator in a crimson loincloth roaring in a sand pit, chains wrapped round both fists")
B.unit("bloodbound_warlord", "Bloodbound Warlord", 6, 6, 6, ["lifesteal"],
       "When summoned: Deal 2 to me and 3 to the strongest enemy.",
       [ab(S, [dmg("self", 2), dmg("strongest_enemy", 3)])], "rare", ["bloodsworn"],
       "a warlord in crimson plate raising a glowing red greatsword, red mist swirling toward a distant foe")
B.unit("sandpit_matriarch", "Sandpit Matriarch", 7, 7, 7, ["challenger"],
       "When I kill a unit, grant your other Gladiators +2|+1.",
       [ab("on_kill", [perm("other_allies", 2, 1, with_subtype="gladiator")])], "rare", ["gladiator"],
       "a grey-haired arena queen raising a curved blade as younger pit fighters cheer behind her")
B.unit("crimson_tidecaller", "Crimson Tidecaller", 6, 5, 7, ["regeneration"],
       "When summoned: Deal 1 to your other allies, then grant them +2|+1.",
       [ab(S, [dmg("other_allies", 1), perm("other_allies", 2, 1)])], "epic", ["bloodsworn"],
       "a robed blood-priest raising both arms as a red tide rises around the warriors at his feet")
B.unit("arena_behemoth", "Arena Behemoth", 8, 8, 8, ["challenger", "overwhelm"],
       "When I attack: Grant me +3|+0 this round.",
       [ab("on_attack", [temp("self", 3, 0)])], "rare", ["beast", "gladiator"],
       "a horned arena beast in spiked armour charging across red sand, crowd roaring above")
B.unit("hemomancer_exalt", "Hemomancer Exalt", 7, 6, 8, [],
       "Round End: Heal all allies 2 and grant them +1|+0.",
       [ab("round_end", [heal("all_allies", 2), perm("all_allies", 1, 0)])], "epic", ["bloodsworn", "mage"],
       "a regal blood mage floating above a battlefield, crimson threads linking her to every ally")
B.unit("champion_of_the_sands", "Champion of the Sands", 6, 7, 5, ["quick_attack"],
       "When I strike the enemy Nexus: Draw 1.",
       [ab("on_nexus_strike", [draw(1)])], "common", ["gladiator"],
       "a lithe sand-pit champion with twin short swords leaping over a fallen rival")

# =============================================================================================== Gearhaven (7)
B = BASE.at("Gearhaven", motif="gear")
plain(B, "clockwork_juggernaut", "Clockwork Juggernaut", 8, 9, 11, ["tough"], "common", ["construct"],
      "a vast brass clockwork juggernaut with turning gears in its chest stomping through a workshop district")
B.unit("grand_inventor_hall", "Master of the Grand Hall", 7, 6, 7, [],
       "When summoned: Draw 2 Constructs.",
       [ab(S, [draw(2, subtype="construct")])], "epic", ["inventor"],
       "an inventor in goggles flinging open the doors of a great workshop full of half-built machines")
B.unit("steam_titan_prototype", "Steam Titan Prototype", 6, 7, 6, ["overwhelm"],
       "When summoned: Deal 2 to me. Grant me +2|+2.",
       [ab(S, [dmg("self", 2), perm("self", 2, 2)])], "common", ["construct"],
       "a hissing prototype steam titan venting scalding clouds from cracked brass pipes")
B.unit("foundry_overseer", "Foundry Overseer", 6, 6, 7, [],
       "When you summon a Construct, grant it +1|+1.",
       [ab("ally_summoned", [perm("event_unit", 1, 1)], conditions=[cond("event_card_subtype", subtype="construct")])],
       "rare", ["inventor"], "a soot-stained overseer at a gantry above a glowing foundry floor full of machines")
B.unit("tesla_colossus", "Tesla Colossus", 8, 6, 8, [],
       "Round Start: Deal 2 to all enemies.",
       [ab("round_start", [dmg("all_enemies", 2)])], "epic", ["construct"],
       "a towering lightning-coil colossus crackling with arcs of blue electricity in a storm")
B.unit("vermin_swarm_engine", "Swarm Engine", 7, 6, 7, [],
       "When summoned: Create a copy of your weakest other ally in hand.",
       [ab(S, [op("create_copy", target="weakest_other_ally")])], "rare", ["construct", "vermin"],
       "a rattling copper machine stamping out tiny mechanical rats from a conveyor")
B.unit("gyro_dreadnought", "Gyro Dreadnought", 7, 7, 8, ["elusive"],
       "When I attack: Deal 2 to the weakest enemy.",
       [ab("on_attack", [dmg("weakest_enemy", 2)])], "rare", ["construct"],
       "a heavy flying gyrocopter warship with spinning brass rotors raining bolts on a battlefield")

# =============================================================================================== Starweald (6)
B = BASE.at("Starweald", motif="moon")
plain(B, "starlit_guardian", "Starlit Guardian", 7, 7, 9, ["spellshield", "regeneration"], "common", ["celestial"],
      "a tall celestial guardian of silver light and starry robes standing watch in an ancient grove")
B.unit("comet_monk", "Comet Monk", 6, 6, 5, ["quick_attack"],
       "When you cast a spell, grant me +1|+1.",
       [ab("spell_cast", [perm("self", 1, 1)])], "rare", ["monk"],
       "a monk with a trailing comet of light behind her fist, mid-strike under a starry sky")
B.unit("astral_archmage", "Astral Archmage", 7, 5, 7, [],
       "When summoned: Draw 2. Refill 3 mana.",
       [ab(S, [draw(2), op("refill_mana", amount=3)])], "epic", ["mage"],
       "an archmage drawing constellations in the air with a staff, the night sky bending toward her")
B.unit("moonwell_leviathan", "Moonwell Leviathan", 8, 8, 10, ["elusive"],
       "When I strike the enemy Nexus: Heal your Nexus 4.",
       [ab("on_nexus_strike", [heal("own_nexus", 4)])], "epic", ["celestial", "beast"],
       "a vast pale whale of moonlight swimming through a starry sky above a sleeping forest")
B.unit("starweaver_sentinel", "Starweaver Sentinel", 6, 4, 8, ["barrier"],
       "Round Start: Grant your other allies +1|+1.",
       [ab("round_start", [perm("other_allies", 1, 1)])], "rare", ["construct", "celestial"],
       "a silver construct sentinel weaving threads of starlight into a shield over its allies")
B.unit("eclipse_seer", "Eclipse Seer", 6, 5, 6, [],
       "When summoned: Stun the strongest enemy. Draw 1.",
       [ab(S, [op("stun", target="strongest_enemy"), draw(1)])], "common", ["mage"],
       "a seer in midnight robes holding up a dark disc that blots out a burning sun")

# =============================================================================================== Hollowfen (6)
B = BASE.at("Hollowfen", motif="skull")
plain(B, "bog_hulk", "Bog Hulk", 7, 8, 9, ["regeneration"], "common", ["beast"],
      "a hulking mound of moss, roots and black mud rising from a misty swamp, eyes glowing green")
B.unit("hag_of_the_drowned_wood", "Hag of the Drowned Wood", 6, 4, 5, [],
       "When summoned: Kill the weakest enemy. Revive your most recently dead ally.",
       [ab(S, [op("kill", target="weakest_enemy"), op("revive", count=1)])], "epic", ["witch"],
       "a crooked swamp hag stirring a black cauldron as drowned shapes crawl from the water")
B.unit("wraith_lord", "Wraith Lord", 8, 7, 7, ["fearsome", "elusive"],
       "When an enemy dies, grant me +1|+1.",
       [ab("enemy_dies", [perm("self", 1, 1)])], "rare", ["wraith"],
       "a crowned wraith lord of tattered shadow drifting over a fog-choked graveyard")
B.unit("broodmother_of_the_fen", "Broodmother of the Fen", 7, 7, 8, [],
       "When an ally dies, summon a Broodling.",
       [ab("ally_dies", [op("summon", card="base:broodling")], per_round=2)], "rare", ["broodling", "beast"],
       "a monstrous swamp broodmother guarding a nest of glowing eggs in dark reeds")
B.unit("plague_toll_ringer", "Plague Toll Ringer", 6, 5, 7, [],
       "Round End: Deal 1 to all enemies and the enemy Nexus.",
       [ab("round_end", [dmg("all_enemies", 1), dmg("enemy_nexus", 1)])], "rare", ["wraith"],
       "a gaunt bell-ringer in a sackcloth hood tolling a cracked bell over a fog-bound village")
B.unit("mire_lich", "Mire Lich", 8, 6, 9, [],
       "When summoned: Revive your 2 most recently dead allies.",
       [ab(S, [op("revive", count=2)])], "epic", ["wraith", "mage"],
       "a lich robed in rotting moss raising skeletal hands as dead warriors lift out of the mire")

# =============================================================================================== Cinderholt (6)
B = BASE.at("Cinderholt", motif="anvil")
plain(B, "magma_colossus", "Magma Colossus", 8, 10, 10, ["overwhelm"], "common", ["elemental"],
      "a colossus of cracked black rock with molten lava glowing in its seams, striding out of a volcano")
B.unit("forgemaster_titan", "Forgemaster Titan", 7, 6, 8, [],
       "When summoned: Grant your other allies +2|+0 and Tough.",
       [ab(S, [perm("other_allies", 2, 0), grant("other_allies", "tough")])], "epic", ["smith", "giant"],
       "a giant blacksmith hammering glowing armour onto warriors lined up before a great forge")
B.unit("ashwing_drake", "Ashwing Drake", 6, 6, 5, ["elusive"],
       "When summoned: Deal 3 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 3)])], "rare", ["drake"],
       "a soot-black drake with ember-lit wings breathing a jet of fire across a ruined forge town")
B.unit("cinder_elemental_storm", "Cinderstorm Elemental", 7, 6, 7, [],
       "When I attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "rare", ["elemental"],
       "a whirling elemental of hot ash and sparks tearing across a field of embers")
B.unit("anvil_of_the_deep", "Deep Anvil Warden", 6, 4, 9, ["tough"],
       "When you Forge, grant me +2|+2.",
       [ab("ally_forged", [perm("self", 2, 2)])], "common", ["smith"],
       "a stocky warden guarding a huge rune-carved anvil deep inside a mountain forge")
B.unit("emberheart_wyrm", "Emberheart Wyrm", 8, 8, 8, ["overwhelm"],
       "When summoned: Deal 2 to all enemies.",
       [ab(S, [dmg("all_enemies", 2)])], "epic", ["drake"],
       "a great wyrm with a glowing molten heart showing through its chest, breathing fire over an army")

# =============================================================================================== Frostmere (4)
B = BASE.at("Frostmere", motif="snowflake")
plain(B, "glacierback_mammoth", "Glacierback Mammoth", 8, 9, 10, ["overwhelm", "tough"], "common", ["beast"],
      "a woolly mammoth with a glacier growing on its back, tusks hung with icicles, in a blizzard")
B.unit("rimewitch_matron", "Rimewitch Matron", 6, 4, 6, [],
       "When summoned: Frostbite the strongest enemy and Stun the weakest enemy.",
       [ab(S, [op("frostbite", target="strongest_enemy"), op("stun", target="weakest_enemy")])], "rare", ["witch"],
       "an old frost witch in white furs freezing one warrior solid while another reels back")
B.unit("avalanche_giant", "Avalanche Giant", 7, 7, 8, ["overwhelm"],
       "When I attack: Frostbite the strongest enemy.",
       [ab("on_attack", [op("frostbite", target="strongest_enemy")])], "rare", ["giant"],
       "a frost giant hurling a boulder of snow that bursts into an avalanche down a mountainside")
B.unit("hoarfrost_wyrm", "Hoarfrost Wyrm", 8, 7, 8, ["elusive"],
       "When I strike the enemy Nexus: Frostbite all enemies.",
       [ab("on_nexus_strike", [op("frostbite", target="all_enemies")])], "epic", ["beast"],
       "a long pale ice wyrm coiling through a frozen sky, breath leaving a trail of frost")

# =============================================================================================== Saltspire (4)
B = BASE.at("Saltspire", motif="wave")
plain(B, "reefback_kraken", "Reefback Kraken", 8, 9, 10, ["fearsome", "overwhelm"], "common", ["beast", "deepkin"],
      "a gigantic kraken with coral growing on its back rising out of a storm-tossed sea")
B.unit("dread_admiral", "Dread Admiral", 7, 5, 6, [],
       "When summoned: Grant your other Pirates +2|+1 and Quick Attack this round.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="pirate"), grant("other_allies", "quick_attack", "round", with_subtype="pirate")])],
       "rare", ["pirate"], "a dread admiral in a salt-stained greatcoat pointing a cutlass from a ship's wheel in a storm")
B.unit("tidewall_leviathan", "Tidewall Leviathan", 7, 6, 9, ["tough"],
       "When summoned: Recall the strongest enemy.",
       [ab(S, [op("recall", target="strongest_enemy")])], "epic", ["deepkin"],
       "a sea leviathan raising a wall of water that sweeps soldiers off a beach")
B.unit("broadside_galleon_crew", "Broadside Gunners", 6, 5, 6, [],
       "When summoned: Deal 2 to two random enemies.",
       [ab(S, [dmg("random_enemy", 2), dmg("random_enemy", 2)])], "common", ["pirate"],
       "pirate gunners firing a broadside of cannons from a galleon deck in thick smoke")

# =============================================================================================== Thornwild (1)
B = BASE.at("Thornwild", motif="claw")
B.unit("elder_thornroot", "Elder Thornroot", 7, 5, 8, ["regeneration"],
       "Round Start: Grant your other allies +1|+1.",
       [ab("round_start", [perm("other_allies", 1, 1)])], "epic", ["treant"],
       "an ancient treant with thorny bark and glowing sap, its roots spreading under a forest of allies")

# =============================================================================================== The Hellbreak (10)
B = HELL.at("The Hellbreak", motif="horns")
plain(B, "brimstone_juggernaut", "Brimstone Juggernaut", 8, 10, 10, ["overwhelm"], "common", ["fiend"],
      "a towering horned fiend of cracked brimstone stomping down a rain-soaked neon street, fire in its cracks")
plain(B, "gatewarden_hulk", "Gatewarden Hulk", 7, 7, 10, ["tough"], "common", ["fiend"],
      "a hulking demon in chains guarding a burning gate in an alley, arms crossed")
B.unit("hellmouth_tyrant", "Hellmouth Tyrant", 8, 8, 8, ["fearsome"],
       "When summoned: Deal 2 to all other units.",
       [ab(S, [dmg("all_enemies", 2), dmg("other_allies", 2)])], "epic", ["fiend"],
       "a crowned demon tyrant rising out of a fiery crack in a city street, shockwave of flame")
B.unit("veteran_demon_hunter", "Veteran Demon Hunter", 6, 6, 6, ["challenger"],
       "When I kill a unit, grant me +2|+2.",
       [ab("on_kill", [perm("self", 2, 2)])], "rare", ["hunter"],
       "a scarred veteran hunter in a long coat reloading twin pistols over a smoking demon")
B.unit("hunters_lodge_elder", "Lodge Elder", 7, 5, 7, [],
       "When summoned: Draw 2. Grant your other Hunters +1|+1.",
       [ab(S, [draw(2), perm("other_allies", 1, 1, with_subtype="hunter")])], "rare", ["hunter"],
       "a grizzled elder hunter handing out blessed blades in a candle-lit backroom bar")
B.unit("infernal_familiar_queen", "Familiar Queen", 6, 4, 5, [],
       "When summoned: Grant your other Familiars +1|+1 and Elusive.",
       [ab(S, [perm("other_allies", 1, 1, with_subtype="familiar"), grant("other_allies", "elusive", with_subtype="familiar")])], "rare", ["familiar"],
       "a winged demon familiar queen splitting into a glowing twin above a rooftop")
B.unit("pit_gaoler", "Pit Gaoler", 7, 6, 8, [],
       "When summoned: Stun the strongest enemy. Deal 2 to it.",
       [ab(S, [op("stun", target="strongest_enemy"), dmg("strongest_enemy", 2)])], "rare", ["fiend"],
       "a demon jailer swinging a chain hook that snares a fleeing figure in hellfire")
B.unit("silver_cross_paladin", "Silver Cross Paladin", 8, 7, 9, ["lifesteal"],
       "When I strike a unit, deal 2 to the enemy Nexus.",
       [ab("on_strike_unit", [dmg("enemy_nexus", 2)])], "epic", ["hunter"],
       "a holy demon hunter with a silver greatsword glowing white, cutting through a horde")
B.unit("sinbound_colossus", "Sinbound Colossus", 7, 8, 7, ["overwhelm"],
       "When an enemy dies, grant me +1|+0.",
       [ab("enemy_dies", [perm("self", 1, 0)])], "common", ["fiend"],
       "a colossal demon bound in glowing runic chains, pulling them taut")
B.unit("night_market_broker", "Night Market Broker", 6, 5, 7, [],
       "When summoned: Deal 2 to your Nexus. Draw 2.",
       [ab(S, [dmg("own_nexus", 2), draw(2)])], "common", ["fiend"],
       "a sharp-suited demon broker in a neon night market, offering a glowing contract")

# =============================================================================================== The Forgotten One (6)
B = FORG.at("The Forgotten One", motif="lantern")
plain(B, "great_wolfhound", "Great Wolfhound", 6, 7, 7, ["challenger"], "common", ["kin", "dog"],
      "a huge shaggy grey wolfhound standing guard on a porch under a warm lamp in drizzle")
B.unit("old_family_oak", "The Family Oak", 8, 6, 11, ["tough"],
       "Round Start: Grant your other allies +1|+1.",
       [ab("round_start", [perm("other_allies", 1, 1)])], "epic", ["kin", "household"],
       "an enormous old oak in a back garden with a treehouse and swing, glowing softly at night")
B.unit("grandmother_of_the_street", "Matriarch of the Street", 7, 5, 8, [],
       "When summoned: Heal all allies 3. Draw 1.",
       [ab(S, [heal("all_allies", 3), draw(1)])], "rare", ["kin"],
       "a kind elderly woman with a shawl and lantern stepping out onto a rainy street to call everyone in")
B.unit("workshop_contraption", "Garage Contraption", 7, 7, 7, [],
       "When summoned: Grant your other allies Barrier this round.",
       [ab(S, [grant("other_allies", "barrier", "round")])], "rare", ["kin", "gizmo"],
       "a huge homemade contraption of bicycle wheels and lamps whirring in a lit garage")
B.unit("hearth_keeper", "Hearth Keeper", 6, 5, 7, ["regeneration"],
       "Round End: Heal your Nexus 2.",
       [ab("round_end", [heal("own_nexus", 2)])], "common", ["kin", "household"],
       "a broad cheerful figure stoking a big fireplace in a cosy living room on a stormy night")
B.unit("neighbourhood_watch", "Neighbourhood Watch", 8, 8, 10, [],
       "When an ally survives damage, grant it +1|+1.",
       [ab("ally_survives_damage", [perm("event_unit", 1, 1)])], "rare", ["kin"],
       "a crowd of neighbours with torches and umbrellas gathered under a streetlamp, ready to help")

# =============================================================================================== Neon Verge (6)
B = BEY.at("Neon Verge", motif="helix")
plain(B, "arcology_warframe", "Arcology Warframe", 8, 9, 10, ["overwhelm", "tough"], "common", ["mecha"],
      "a giant armoured warframe mech stomping between neon megatowers in the rain")
B.unit("netrunner_overlord", "Netrunner Overlord", 7, 5, 7, [],
       "When summoned: Silence the strongest enemy. Draw 2.",
       [ab(S, [op("silence", target="strongest_enemy"), draw(2)])], "epic", ["netrunner"],
       "a netrunner in a throne of cables jacking into a glowing city grid, eyes full of code")
B.unit("chrome_enforcer", "Chrome Enforcer", 6, 6, 6, ["quick_attack"],
       "When I kill a unit, grant me Barrier.",
       [ab("on_kill", [grant("self", "barrier")])], "rare", ["cyborg"],
       "a chrome-plated cyborg enforcer cracking his neck under a flickering neon sign")
B.unit("drone_carrier", "Drone Carrier", 7, 6, 8, [],
       "Round Start: Deal 1 to all enemies.",
       [ab("round_start", [dmg("all_enemies", 1)])], "rare", ["drone"],
       "a hovering drone carrier launching a swarm of small attack drones over a neon street")
B.unit("synth_diva", "Synth Diva", 6, 4, 7, [],
       "When summoned: Grant your other allies +2|+1.",
       [ab(S, [perm("other_allies", 2, 1)])], "rare", ["synth"],
       "a synthetic pop idol singing on a holographic stage as the crowd's lights rise")
B.unit("megacorp_titan", "Megacorp Titan", 8, 8, 9, ["spellshield"],
       "When summoned: Deal 3 to the enemy Nexus.",
       [ab(S, [dmg("enemy_nexus", 3)])], "epic", ["mecha"],
       "a corporate titan mech bearing a glowing logo-less sigil, firing a beam over the skyline")

# =============================================================================================== Moonward Isles (5)
B = BEY.at("The Moonward Isles", motif="moon")
plain(B, "temple_guardian_oni", "Temple Gate Oni", 7, 8, 9, ["fearsome"], "common", ["yokai"],
      "a giant horned oni guardian with an iron club standing at a moonlit shrine gate")
B.unit("shogun_of_the_tides", "Tide Shogun", 7, 6, 7, ["challenger"],
       "When summoned: Grant your other Samurai +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="samurai")])], "epic", ["samurai"],
       "a shogun in lacquered blue armour on a cliff above crashing waves, samurai kneeling below")
B.unit("great_tengu", "Great Tengu", 6, 6, 5, ["elusive"],
       "When I attack: Deal 2 to the weakest enemy.",
       [ab("on_attack", [dmg("weakest_enemy", 2)])], "rare", ["yokai"],
       "a great winged tengu swooping down from moonlit pines with a feathered fan")
B.unit("sword_saint", "Sword Saint", 8, 8, 7, ["quick_attack", "challenger"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)])], "epic", ["samurai"],
       "an elderly sword saint sheathing a katana as cherry petals fall around a fallen foe")
B.unit("dragon_of_the_bay", "Bay Dragon", 8, 7, 9, [],
       "Round Start: Grant your other allies +1|+1.",
       [ab("round_start", [perm("other_allies", 1, 1)])], "rare", ["yokai"],
       "a long serpentine sea dragon rising from a moonlit bay beside a floating torii gate")

# =============================================================================================== Ashfall Frontier (4)
B = BEY.at("The Ashfall Frontier", motif="sun")
plain(B, "stampede_bull", "Stampede Bull", 7, 9, 8, ["overwhelm"], "common", ["beast"],
      "a monstrous longhorn bull charging through a dusty frontier town, dust everywhere")
B.unit("iron_horse_marshal", "Iron Horse Marshal", 7, 6, 7, [],
       "When summoned: Stun the strongest enemy and grant your Lawmen +1|+1.",
       [ab(S, [op("stun", target="strongest_enemy"), perm("all_allies", 1, 1, with_subtype="lawman")])], "rare",
       ["lawman"], "a marshal on a steam locomotive's cowcatcher aiming a long rifle across the desert")
B.unit("outlaw_king", "Outlaw King", 8, 7, 8, ["fearsome"],
       "When I strike the enemy Nexus: Grant your other Outlaws +2|+0.",
       [ab("on_nexus_strike", [perm("other_allies", 2, 0, with_subtype="outlaw")])], "epic", ["outlaw"],
       "a grinning outlaw king on a throne of stolen gold crates in a canyon hideout")
B.unit("crank_gun_wagon", "Crank-Gun Wagon", 6, 5, 6, [],
       "When I attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "rare", ["outlaw"],
       "a covered wagon with a crank gun mounted on the back, racing across the badlands")

# =============================================================================================== Hikari Academy (4)
B = BEY.at("Hikari Academy", motif="spiral")
plain(B, "student_council_mecha", "Council Mecha", 8, 9, 10, ["barrier"], "common", ["mecha"],
      "a towering white-and-gold school mecha with a student council crest, standing over the school roof")
B.unit("transfer_student_legend", "Legendary Transfer Student", 6, 6, 6, [],
       "When summoned: Draw 1. Grant me +1|+1 for each other Student you have.",
       [ab(S, [draw(1), perm("self", count_sub("student"), count_sub("student"))])], "rare", ["student"],
       "a confident new student striding through the school gate as blossoms swirl around her")
B.unit("school_festival_colossus", "Festival Colossus", 7, 7, 8, [],
       "When summoned: Grant your other allies +1|+1.",
       [ab(S, [perm("other_allies", 1, 1)])], "rare", ["mecha"],
       "a giant festival float mecha decorated with lanterns and paper streamers at a night festival")
B.unit("headmistress_of_hikari", "Headmistress Emerita", 7, 4, 7, [],
       "When summoned: Draw 2. Your Students in hand get +2|+2.",
       [ab(S, [draw(2), op("buff_hand", cards="hand_units", power=2, health=2)])], "epic", ["student"],
       "a stern elegant headmistress in a long coat on the school balcony at sunset")

# =============================================================================================== The Starfall (3)
B = BEY.at("The Starfall", motif="eye")
plain(B, "hive_titan", "Hive Titan", 8, 10, 10, ["overwhelm"], "common", ["alien"],
      "a gigantic chitinous alien titan bursting through a crashed starship hull")
B.unit("mothership_keeper", "Mothership Keeper", 7, 6, 8, [],
       "When summoned: Create a copy of your strongest other ally in hand.",
       [ab(S, [op("create_copy", target="strongest_other_ally")])], "epic", ["alien"],
       "an alien warden in a beam of green light beneath a vast mothership")
B.unit("void_drone_swarmlord", "Drone Swarmlord", 6, 5, 7, [],
       "When you summon a Drone, grant it +2|+1.",
       [ab("ally_summoned", [perm("event_unit", 2, 1)], conditions=[cond("event_card_subtype", subtype="drone")])],
       "rare", ["drone", "alien"], "an alien swarmlord with drones orbiting its head like a crown")

# =============================================================================================== Gilded Necropolis (3)
B = BEY.at("The Gilded Necropolis", motif="sun")
plain(B, "colossus_of_the_sands", "Colossus of the Dunes", 8, 9, 11, ["tough"], "common", ["sentinel"],
      "a gigantic sandstone colossus with a gold headdress waking beside a buried tomb")
B.unit("tomb_king_reborn", "Tomb King Reborn", 7, 6, 7, [],
       "When summoned: Revive your 2 most recently dead allies.",
       [ab(S, [op("revive", count=2)])], "epic", ["mummy"],
       "a mummified king in gold rising from a sarcophagus as wrapped servants stir")
B.unit("sun_barge_guardian", "Sun Barge Guardian", 6, 5, 7, ["barrier"],
       "Round End: Heal all allies 2.",
       [ab("round_end", [heal("all_allies", 2)])], "rare", ["sentinel"],
       "a falcon-headed guardian on a golden barge sailing a river of light")

# =============================================================================================== Gaslit Veil (3)
B = BEY.at("The Gaslit Veil", motif="lantern")
plain(B, "abomination_of_the_morgue", "Morgue Abomination", 7, 8, 9, ["regeneration"], "common", ["construct"],
      "a stitched giant abomination breaking free of a gaslit morgue table")
B.unit("banshee_matriarch", "Banshee Matriarch", 7, 5, 7, ["elusive"],
       "When summoned: Deal 2 to all enemies.",
       [ab(S, [dmg("all_enemies", 2)])], "epic", ["phantom"],
       "a spectral banshee in tattered lace wailing above foggy cobblestones")
B.unit("gaslight_inquisitor", "Gaslight Inquisitor", 6, 6, 6, ["challenger"],
       "When I kill a unit, heal your Nexus 3.",
       [ab("on_kill", [heal("own_nexus", 3)])], "rare", ["lawman", "hunter"],
       "an inquisitor in a top hat with a silver-tipped cane under a hissing gas lamp")

# =============================================================================================== Hollow Carnival (6)
B = BEY.at("The Hollow Carnival", motif="mirror")
plain(B, "big_top_strongman", "Big Top Strongman", 7, 9, 9, ["tough"], "common", ["performer"],
      "an enormous moustached strongman in a striped leotard lifting a wagon over his head under a tattered big top")
B.unit("ringmaster_of_ruin", "Ringmaster of Ruin", 7, 5, 7, [],
       "When summoned: Grant your other Performers +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="performer")])], "epic", ["performer"],
       "a gaunt ringmaster in a moth-eaten tailcoat cracking a whip as the spotlights swing toward him")
B.unit("carousel_colossus", "Carousel Colossus", 8, 8, 9, [],
       "Round Start: Grant your other allies Quick Attack this round.",
       [ab("round_start", [grant("other_allies", "quick_attack", "round")])], "rare",
       ["toy"], "a giant carousel walking on its painted horses' legs across a moonlit fairground")
B.unit("tightrope_titan", "Tightrope Titan", 6, 6, 6, ["elusive"],
       "When I strike the enemy Nexus: Draw 1.",
       [ab("on_nexus_strike", [draw(1)])], "rare", ["performer"],
       "a towering stilt-walker balancing on a high wire between two crooked circus poles")
B.unit("jack_in_the_box_giant", "Giant Jack-in-the-Box", 6, 5, 6, [],
       "When summoned: Stun the strongest enemy. Deal 1 to all enemies.",
       [ab(S, [op("stun", target="strongest_enemy"), dmg("all_enemies", 1)])], "rare", ["toy"],
       "a huge grinning jack-in-the-box springing out of a cracked crate in a burst of confetti")
B.unit("elephant_of_the_grand_parade", "Parade Elephant", 8, 8, 10, ["overwhelm"],
       "When I attack: Grant your other attacking allies +1|+1.",
       [ab("on_attack", [perm("attacking_allies", 1, 1)])], "rare", ["beast", "performer"],
       "a great painted circus elephant in a jewelled headdress leading a ghostly night parade")

# =============================================================================================== Drake Clans (2)
B = BEY.at("The Drake Clans", motif="flame")
plain(B, "elder_stormdrake", "Elder Stormdrake", 8, 9, 9, ["elusive"], "common", ["drake"],
      "an ancient storm drake with lightning running along its wings, circling a mountain peak")
B.unit("clanmother_of_wings", "Clanmother of Wings", 7, 5, 6, [],
       "When summoned: Grant your other Drakes and Riders +2|+1.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="drake"), perm("other_allies", 2, 1, with_subtype="rider")])],
       "epic", ["rider"], "a grey-braided clan matriarch astride a huge drake, rallying riders on a cliff at dawn")

# =============================================================================================== Astralab packs (3 + 3)
B = LIGHT
plain(B, "radiant_bastion", "Radiant Bastion", 8, 8, 11, ["tough", "barrier"], "common", ["templar"],
      "a towering radiant templar in gold plate holding a great shield of light")
B.unit("pilgrim_host", "Host of Pilgrims", 7, 5, 7, [],
       "When summoned: Heal all allies 3 and grant them +1|+1.",
       [ab(S, [heal("all_allies", 3), perm("all_allies", 1, 1)])], "rare", ["pilgrim"],
       "a great procession of pilgrims with lanterns climbing toward a shining cathedral")
B.unit("dawnbringer_seraph", "Dawnbringer Seraph", 8, 7, 8, ["elusive"],
       "When I strike the enemy Nexus: Heal your Nexus 3 and draw 1.",
       [ab("on_nexus_strike", [heal("own_nexus", 3), draw(1)])], "epic", ["templar"],
       "a six-winged seraph descending at dawn, light spilling over an army below")
B = TORM
plain(B, "agony_engine", "Agony Engine", 8, 10, 9, ["fearsome", "overwhelm"], "common", ["tormentor"],
      "a monstrous spiked torture engine of iron and bone rolling through a burning wasteland")
B.unit("torment_warlord", "Torment Warlord", 7, 6, 7, [],
       "When summoned: Deal 2 to all enemies and 2 to your Nexus.",
       [ab(S, [dmg("all_enemies", 2), dmg("own_nexus", 2)])], "rare", ["tormentor"],
       "a warlord in barbed armour raising a flail as screams rise around him")
B.unit("flayed_titan", "Flayed Titan", 6, 7, 6, ["lifesteal"],
       "When I survive damage, grant me +2|+0.",
       [ab("on_survive_damage", [perm("self", 2, 0)])], "epic", ["tormentor"],
       "a raw-muscled titan wrapped in chains, roaring as wounds close with red light")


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
