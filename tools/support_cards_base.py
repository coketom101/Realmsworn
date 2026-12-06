"""Champion support cards for the 40 base champions (gameplay overhaul Phase 2): four new cards per champion, built
around that champion's own plan (its level-up counter, tokens, keywords and region). Original designs.

    python tools/support_cards_base.py     writes content/base/cards/support_overhaul1.json

Each card prints "support_of": <champion id>, so it only shows up in that champion's runs (AdventureRun._pool), its
champion's region and its main subtype. Picture subjects go to tools/art/overhaul_card_looks.json (low quality art).
The JSON is the source of truth after tuning; delete the fragment and re-run to rebuild.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon, temp,
                            when, wording_problems)

B = Batch("base", "support_overhaul1", general=False)
OTHER = cond("event_is_other")


def ctr(name, n=1):
    return op("add_counter", counter=name, amount=n)


def toll(n):
    """Pay n from your own Nexus (never below 1) and count it as Toll for Aldous."""
    amt = {"min": [n, {"sub": [{"nexus": "own"}, 1]}]}
    return [op("add_counter", counter="toll", amount=amt), op("damage", target="own_nexus", amount=amt)]


def champ(key, region, motif):
    B.at(region, support_of="base:champ_" + key, motif=motif)


# ---------------------------------------------------------------------------------------- Veyra (survive damage)
champ("veyra", "Crimson Reach", "blade")
B.unit("vow_scarred_guard", "Vow-Scarred Guard", 2, 2, 4, [],
       "When summoned: Deal 1 to me and grant me +2|+0.",
       [ab("on_summon", [dmg("self", 1), perm("self", 2, 0)])], "common", ["bloodsworn"],
       "a guard in red-lacquered plate with a fresh scar across her cheek, raising a notched blade")
B.unit("red_vow_penitent", "Red Vow Penitent", 3, 3, 5, [],
       "Round Start: Deal 1 to me and grant me +1|+1.",
       [ab("round_start", [dmg("self", 1), perm("self", 1, 1)])], "rare", ["bloodsworn"],
       "a kneeling penitent warrior wrapped in red cloth, wounds glowing with crimson light")
B.spell("trial_by_scars", "Trial by Scars", 3, "slow", "Deal 1 to all allies, then grant them +1|+1.",
        [dmg("all_allies", 1), perm("all_allies", 1, 1)], "rare",
        "a line of red-cloaked warriors standing firm as a wave of crimson fire washes over them")
B.landmark("hall_of_scars", "Hall of Scars", 3, "Round Start: Deal 1 to your strongest ally and grant it +2|+1.",
           [ab("round_start", [dmg("strongest_ally", 1), perm("strongest_ally", 2, 1)])], "rare",
           "a stone hall hung with torn red banners and the scarred shields of old champions")

# ---------------------------------------------------------------------------------------- Orla (equipment)
champ("orla", "Cinderholt", "anvil")
B.unit("forgebound_page", "Forgebound Page", 2, 2, 3, [],
       "When summoned: Create an Iron Edge in hand.",
       [ab("on_summon", [create("base:iron_edge")])], "common", ["smith"],
       "a young page carrying a freshly forged sword wrapped in cloth from a glowing smithy")
B.unit("anvil_sentinel", "Anvil Sentinel", 4, 4, 5, [],
       "When you equip an ally, grant me +1|+1.",
       [ab("ally_equipped", [perm("self", 1, 1)])], "rare", ["smith"],
       "a broad armoured guard standing beside a huge anvil, hammer resting on his shoulder")
B.equipment("wardensteel_buckler", "Wardensteel Buckler", 2, 1, 3, ["tough"], "", [], "common",
            "a round buckler of dark steel with a glowing ember set in its boss")
B.spell("arm_the_line", "Arm the Line", 3, "slow", "Create two Iron Edges in hand. Draw 1.",
        [create("base:iron_edge", 2), draw(1)], "common",
        "a smith handing out glowing new blades to a line of waiting soldiers")

# ---------------------------------------------------------------------------------------- Kael (kills, Challenger)
champ("kael", "Crimson Reach", "claw")
B.unit("pit_spotter", "Pit Spotter", 1, 2, 2, [],
       "When summoned: Give the weakest enemy Vulnerable.",
       [ab("on_summon", [grant("weakest_enemy", "vulnerable")])], "common", ["gladiator"],
       "a wiry spotter on the rim of a fighting pit pointing out a weak foe below")
B.unit("hunt_master", "Hunt Master", 3, 3, 4, ["challenger"],
       "When I kill a unit, grant me +1|+1.",
       [ab("on_kill", [perm("self", 1, 1)])], "rare", ["gladiator"],
       "a grizzled hunt master with a chain of trophy teeth dragging a beast's horn")
B.spell("blood_in_the_sand", "Blood in the Sand", 2, "fast", "Grant an ally Challenger and +2|+1.",
        [grant("chosen", "challenger"), perm("chosen", 2, 1)], "common",
        "a gladiator raising a bloodied spear in a sand arena as the crowd roars", target="ally_unit")
B.spell("mark_the_prey", "Mark the Prey", 1, "burst", "Give an enemy Vulnerable. Deal 1 to it.",
        [grant("chosen", "vulnerable"), dmg("chosen", 1)], "common",
        "a red hunter's mark glowing on the back of a fleeing warrior", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Ysolde (frost, countdowns)
champ("ysolde", "Frostmere", "snowflake")
B.landmark("rime_hourglass", "Rime Hourglass", 2, "Countdown 2: Frostbite all enemies. Draw 1.",
           [ab("on_countdown", [op("frostbite", target="all_enemies"), draw(1)])], "common",
           "a giant hourglass of ice on a snowy plinth, frozen sand falling upward", countdown=2)
B.unit("frost_diviner", "Frost Diviner", 3, 2, 5, [],
       "When summoned: Advance your landmarks' Countdowns by 1.",
       [ab("on_summon", [op("advance_countdown", target="all_ally_landmarks", amount=1)])], "rare", ["rimeborn"],
       "a pale diviner reading the future in cracks of a frozen lake")
B.unit("icebound_warder", "Icebound Warder", 4, 4, 5, [],
       "When you Frostbite an enemy, deal 1 to it.",
       [ab("enemy_frostbitten", [dmg("event_unit", 1)])], "rare", ["rimeborn"],
       "a warden in ice-crusted armour driving a frozen spear into a frostbitten foe")
B.spell("deep_freeze", "Deep Freeze", 3, "slow", "Frostbite and Stun an enemy. Draw 1.",
        [op("frostbite", target="chosen"), op("stun", target="chosen"), draw(1)], "common",
        "a warrior locked in a block of blue ice mid-charge", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Tamsin (spells, pings)
champ("tamsin", "Gearhaven", "gear")
B.unit("cog_familiar", "Cog Familiar", 1, 1, 3, [],
       "When you cast a spell, grant me +1|+0.",
       [ab("spell_cast", [perm("self", 1, 0)])], "common", ["construct"],
       "a little clockwork owl with spinning cog wings perched on a workbench")
B.spell("overcharge", "Overcharge", 1, "burst", "Deal 1 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 1), draw(1)], "common",
        "a crackling arc of electricity jumping from a copper coil", target="enemy_unit", kw=["siege"])
B.unit("clockwork_sharpshooter", "Clockwork Sharpshooter", 3, 3, 3, [],
       "When summoned: Create a Spark in hand.",
       [ab("on_summon", [create("base:spark")])], "common", ["construct"],
       "a brass automaton rifleman with a telescopic eye taking careful aim")
B.spell("arc_relay", "Arc Relay", 2, "fast", "Deal 2 to an enemy and 2 to the enemy Nexus.",
        [dmg("chosen", 2), dmg("enemy_nexus", 2)], "rare",
        "a bolt of lightning leaping from one target to the next in a bright chain", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Corvin (deaths)
champ("corvin", "Hollowfen", "skull")
B.unit("fen_mourner", "Fen Mourner", 1, 2, 1, [],
       "Last Breath: Summon a Bone Wisp.",
       [ab("on_death", [summon("base:bone_wisp")])], "common", ["wraith"],
       "a veiled mourner holding a lantern at the edge of a misty fen, bones at her feet")
B.unit("corpse_lantern_bearer", "Corpse-Lantern Bearer", 3, 3, 4, [],
       "When an ally dies, grant your strongest ally +1|+0.",
       [ab("ally_dies", [perm("strongest_ally", 1, 0)])], "rare", ["wraith"],
       "a hooded figure carrying a lantern made from a skull, green light spilling out")
B.spell("shallow_graves", "Shallow Graves", 3, "slow", "Summon two Bone Wisps.",
        [summon("base:bone_wisp", 2)], "common",
        "skeletal hands pushing up through the mud of a marsh graveyard")
B.spell("fen_bargain", "Fen Bargain", 3, "fast", "Kill your weakest ally. Deal 4 to the strongest enemy.",
        [op("kill", target="weakest_ally"), dmg("strongest_enemy", 4)], "rare",
        "a ghostly ferryman pointing a long oar at a doomed warrior, a soul drifting onto his boat")

# ---------------------------------------------------------------------------------------- Nerra (Nexus strikes)
champ("nerra", "Saltspire", "wave")
B.unit("reef_cutthroat", "Reef Cutthroat", 2, 3, 2, ["elusive"], "", [], "common", ["pirate"],
       "a barefoot pirate darting across a coral reef with a curved knife in her teeth")
B.unit("spray_runner", "Spray Runner", 3, 2, 3, ["elusive"],
       "When I strike the enemy Nexus, draw 1.",
       [ab("on_nexus_strike", [draw(1)], per_round=1)], "rare", ["pirate"],
       "a pirate riding a wave on a small skiff, spray flying, spyglass in hand")
B.spell("high_tide_raid", "High Tide Raid", 2, "burst", "Grant an ally Elusive and +1|+0 this round.",
        [grant("chosen", "elusive", "round"), temp("chosen", 1, 0)], "common",
        "a rushing tide carrying a raiding party over a harbour wall", target="ally_unit")
B.landmark("smugglers_beacon", "Smuggler's Beacon", 2,
           "Round Start: Grant your weakest ally +1|+0. When an ally strikes the enemy Nexus, grant it +1|+1.",
           [ab("round_start", [perm("weakest_ally", 1, 0)]), ab("ally_strikes_nexus", [perm("event_unit", 1, 1)])], "rare",
           "a hidden lantern on a sea cliff signalling to a black-sailed ship below")

# ---------------------------------------------------------------------------------------- Kaito (Ascension)
champ("kaito", "Starweald", "spiral")
B.unit("summit_pupil", "Summit Pupil", 1, 2, 2, [],
       "When summoned: Add 1 Ascension.",
       [ab("on_summon", [ctr("ascension")])], "common", ["monk"],
       "a young monk practising strikes on a mountain ledge at dawn")
B.unit("cloud_stepper", "Cloud Stepper", 3, 3, 4, [],
       "When I strike: Add 1 Ascension.",
       [ab("on_strike", [ctr("ascension")])], "rare", ["monk"],
       "a monk leaping between floating stones above the clouds, fist glowing")
B.spell("inner_focus", "Inner Focus", 2, "burst", "Grant an ally +2|+2. Add 1 Ascension.",
        [perm("chosen", 2, 2), ctr("ascension")], "common",
        "a meditating fighter surrounded by a calm ring of starlight", target="ally_unit")
B.spell("hundred_palms", "Hundred Palms", 4, "fast", "Grant an ally Double Attack and +2|+0 this round.",
        [grant("chosen", "double_attack", "round"), temp("chosen", 2, 0)], "rare",
        "a blur of glowing palms striking a foe a hundred times in a heartbeat", target="ally_unit")

# ---------------------------------------------------------------------------------------- Varek (Pride, duels)
champ("varek", "Iron Dominion", "banner")
B.unit("ashen_second", "Ashen Second", 2, 2, 3, ["challenger"],
       "When summoned: Add 1 Pride.",
       [ab("on_summon", [ctr("pride")])], "common", ["knight"],
       "a duelist's second in grey armour holding his master's spare blade")
B.unit("proud_lancer", "Proud Lancer", 4, 4, 4, ["challenger"],
       "When I attack: Add 1 Pride.",
       [ab("on_attack", [ctr("pride")])], "rare", ["knight"],
       "a knight with a tall plume and a long lance riding out to accept a challenge")
B.spell("challenge_accepted", "Challenge Accepted", 2, "fast", "Grant an ally +2|+2 and Challenger this round. Add 1 Pride.",
        [temp("chosen", 2, 2), grant("chosen", "challenger", "round"), ctr("pride")], "common",
        "a gauntlet thrown onto a stone floor between two armoured knights", target="ally_unit")
B.equipment("dueling_sabre", "Ashen Duelling Sabre", 2, 2, 1, ["challenger"], "", [], "common",
            "a slender grey-steel sabre with an ornate guard resting across a duelling cloak")

# ---------------------------------------------------------------------------------------- Gorm (Morsels)
champ("gorm", "Hollowfen", "maw")
B.unit("morsel_herder", "Morsel Herder", 2, 2, 3, [],
       "When summoned: Summon a Morsel.",
       [ab("on_summon", [summon("base:morsel")])], "common", ["morsel"],
       "a hunched swamp goblin herding plump little creatures with a stick")
B.spell("fattening_feast", "Fattening Feast", 3, "slow", "Summon two Morsels. Grant your champions +1|+1.",
        [summon("base:morsel", 2), perm("ally_champions", 1, 1)], "common",
        "a long table of rotting food in a swamp hut, grubs crawling over it")
B.unit("bog_glutton", "Bog Glutton", 4, 4, 5, [],
       "When an ally dies, grant me +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)])], "rare", ["morsel"],
       "a fat swamp beast with three mouths gulping down anything that falls nearby")
B.landmark("larder_pit", "The Larder Pit", 4, "Round Start: Summon a Morsel.",
           [ab("round_start", [summon("base:morsel")])], "rare",
           "a deep muddy pit full of squirming morsels under a rotting wooden lid")

# ---------------------------------------------------------------------------------------- Sorvane (legion, deaths)
champ("sorvane", "Iron Dominion", "crown")
B.unit("legion_provisioner", "Legion Provisioner", 2, 2, 3, [],
       "When summoned: Summon a Legion Soldier.",
       [ab("on_summon", [summon("base:legion_soldier")])], "common", ["soldier"],
       "a stout quartermaster handing out shields from a supply wagon")
B.spell("for_the_empress", "For the Empress", 3, "slow", "Summon three Legion Soldiers.",
        [summon("base:legion_soldier", 3)], "rare",
        "rows of identical soldiers saluting an empress on a balcony above them")
B.unit("iron_standard", "Iron Standard-Bearer", 3, 3, 4, [],
       "When an ally dies, grant your Soldiers +1|+0.",
       [ab("ally_dies", [perm("all_allies", 1, 0, with_subtype="soldier")])], "rare", ["soldier"],
       "a soldier holding up an iron eagle standard over a battlefield of fallen comrades")
B.spell("spend_the_reserves", "Spend the Reserves", 1, "burst", "Kill your weakest ally. Draw 2.",
        [op("kill", target="weakest_ally"), draw(2)], "common",
        "an officer coldly pointing a reserve unit into the front line")

# ---------------------------------------------------------------------------------------- Specimen V (Constructs)
champ("specimen_v", "Gearhaven", "helix")
B.unit("vat_spawn", "Vat Spawn", 1, 2, 1, [],
       "Last Breath: Summon a Lab Drone.",
       [ab("on_death", [summon("base:lab_drone")])], "common", ["construct"],
       "a half-formed creature sloshing out of a green glass vat in a laboratory")
B.unit("assimilator_arm", "Assimilator Arm", 3, 3, 3, [],
       "When an ally dies, grant your champions +1|+1.",
       [ab("ally_dies", [perm("ally_champions", 1, 1)], [cond("event_card_subtype", subtype="construct")])],
       "rare", ["construct"],
       "a mechanical claw on rails pulling scrap from a fallen robot toward a hulking specimen")
B.spell("recycle_protocol", "Recycle Protocol", 3, "fast", "Kill an ally. Summon two Lab Drones.",
        [op("kill", target="chosen"), summon("base:lab_drone", 2)], "common",
        "a broken robot fed into a grinder as two fresh drones roll out the other side", target="ally_unit")
B.landmark("growth_tank", "Growth Tank Array", 3, "Round Start: Grant your Constructs +1|+0.",
           [ab("round_start", [perm("all_allies", 1, 0, with_subtype="construct")])], "rare",
           "a row of bubbling glass tanks holding half-built creatures in a dark lab")

# ---------------------------------------------------------------------------------------- Grask (Rage)
champ("grask", "Crimson Reach", "horns")
B.unit("rage_drummer", "Rage Drummer", 2, 2, 3, [],
       "When summoned: Add 1 Rage.",
       [ab("on_summon", [ctr("rage")])], "common", ["bloodsworn"],
       "a wild drummer pounding a skin drum, red war paint streaking his face")
B.unit("scarhide_brute", "Scarhide Brute", 4, 5, 5, [],
       "When I survive damage, grant me +1|+0 and add 1 Rage.",
       [ab("on_survive_damage", [perm("self", 1, 0), ctr("rage")])], "rare", ["bloodsworn"],
       "a scarred brute laughing as arrows bounce off his hide")
B.spell("frenzy", "Frenzy", 2, "fast", "Grant an ally +3|+0 and Overwhelm this round.",
        [temp("chosen", 3, 0), grant("chosen", "overwhelm", "round")], "common",
        "a berserker roaring with red mist pouring from his eyes", target="ally_unit")
B.spell("blood_for_blood", "Blood for Blood", 3, "slow", "Deal 2 to an ally and 2 to all enemies.",
        [dmg("chosen", 2), dmg("all_enemies", 2)], "rare",
        "a horned warrior in a crimson cloak roaring defiantly as a ring of red magical light flares outward around him", target="ally_unit")

# ---------------------------------------------------------------------------------------- Vel'Zhar (Corrupted)
champ("velzhar", "Hollowfen", "eye")
B.unit("rift_whisperer", "Rift Whisperer", 2, 2, 3, [],
       "When summoned: Give the strongest enemy Corrupted.",
       [ab("on_summon", [grant("strongest_enemy", "corrupted")])], "common", ["witch"],
       "a witch whispering into a crack in the air from which purple light leaks")
B.unit("void_tendril", "Void Tendril", 3, 3, 4, [],
       "Round Start: Give a random enemy Corrupted.",
       [ab("round_start", [grant("random_enemy", "corrupted")])], "rare", ["witch"],
       "a long purple tentacle reaching out of a floating rift")
B.spell("spread_the_rot", "Spread the Rot", 3, "slow", "Give all enemies Corrupted.",
        [grant("all_enemies", "corrupted")], "rare",
        "purple rot spreading across the armour of a whole line of soldiers")
B.spell("unravel", "Unravel", 2, "fast", "Deal 2 to an enemy. Give it Corrupted.",
        [dmg("chosen", 2), grant("chosen", "corrupted")], "common",
        "a warrior's form fraying into purple threads", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Hessa (Forge)
champ("hessa", "Cinderholt", "anvil")
B.unit("bellows_boy", "Bellows Boy", 1, 1, 3, [],
       "When summoned: Forge your strongest ally 1.",
       [ab("on_summon", [op("forge", target="strongest_ally", amount=1)])], "common", ["smith"],
       "a sooty boy pumping a forge bellows so hard the sparks fly")
B.unit("master_temperer", "Master Temperer", 4, 4, 5, [],
       "When you Forge, grant me +1|+1.",
       [ab("ally_forged", [perm("self", 1, 1)])], "rare", ["smith"],
       "a master smith quenching a glowing blade in a barrel, steam billowing")
B.spell("white_heat", "White Heat", 1, "burst", "Forge an ally 2.",
        [op("forge", target="chosen", amount=2)], "common",
        "a sword glowing white-hot on an anvil under a falling hammer", target="ally_unit")
B.equipment("rune_hammer", "Rune-Etched Hammer", 3, 3, 2, [],
            "When equipped: Forge the wearer 1.", [ab("on_equip", [op("forge", target="self", amount=1)])], "rare",
            "a heavy smith's hammer etched with glowing runes on a soot-black workbench")

# ---------------------------------------------------------------------------------------- Mirela (Foresee)
champ("mirela", "Starweald", "moon")
B.unit("star_reader", "Star Reader", 1, 1, 3, [],
       "When summoned: Foresee 2.",
       [ab("on_summon", [op("foresee", amount=2)])], "common", ["celestial"],
       "a young astronomer peering through a brass telescope at a sky full of signs")
B.unit("fate_weaver", "Fate Weaver", 3, 3, 4, [],
       "When you Foresee, grant me +1|+0.",
       [ab("foreseen", [perm("self", 1, 0)])], "rare", ["celestial"],
       "a woman weaving silver threads of starlight into a glowing tapestry of the future")
B.spell("ninth_sight", "Ninth Sight", 2, "burst", "Foresee 3. Draw 1.",
        [op("foresee", amount=3), draw(1)], "common",
        "a third eye of starlight opening on a seer's brow")
B.landmark("star_well", "The Star Well", 2, "Round Start: Foresee 1. Grant your weakest ally +1|+0.",
           [ab("round_start", [op("foresee", amount=1), perm("weakest_ally", 1, 0)])], "common",
           "a stone well reflecting a sky full of moving constellations")

# ---------------------------------------------------------------------------------------- Lio (spells)
champ("lio", "Starweald", "spiral")
B.unit("echo_adept", "Echo Adept", 2, 2, 3, [],
       "When you cast a spell, grant me +1|+1 this round.",
       [ab("spell_cast", [temp("self", 1, 1)])], "common", ["mage"],
       "a young mage whose voice echoes as glowing runes around her")
B.spell("twofold_word", "Twofold Word", 1, "burst", "Create a Spark in hand. Draw 1.",
        [create("base:spark"), draw(1)], "common",
        "two identical glowing words floating out of an open spellbook")
B.unit("chorus_mage", "Chorus Mage", 4, 4, 4, [],
       "When summoned: Create two Sparks in hand.",
       [ab("on_summon", [create("base:spark", 2)])], "rare", ["mage"],
       "a mage singing a spell as a choir of ghostly voices repeats it")
B.spell("resounding_blast", "Resounding Blast", 3, "fast", "Deal 2 to an enemy or the enemy Nexus. Deal 2 to it again.",
        [dmg("chosen", 2), dmg("chosen", 2)], "rare",
        "a blast of sound magic hitting a foe twice in rippling rings", target="enemy_unit", kw=["siege"])

# ---------------------------------------------------------------------------------------- Rhoswen (blocks, Deathless)
champ("rhoswen", "Frostmere", "banner")
B.unit("night_sentinel", "Night Sentinel", 2, 1, 4, [],
       "When I block: Grant me +1|+1.",
       [ab("on_block", [perm("self", 1, 1)])], "common", ["rimeborn"],
       "a sentinel with a tower shield standing guard on a frozen wall at night")
B.unit("undying_watchman", "Undying Watchman", 3, 2, 5, ["deathless"], "", [], "rare", ["rimeborn"],
       "a pale watchman with frost in his beard refusing to fall at his post")
B.spell("last_watch_oath", "Last Watch Oath", 3, "burst", "Grant an ally +0|+3 and Deathless.",
        [perm("chosen", 0, 3), grant("chosen", "deathless")], "common",
        "a battered shield wall holding firm against a storm of blades", target="ally_unit")
B.landmark("watch_bell_tower", "Watch-Bell Tower", 2, "Round Start: Grant your weakest ally +0|+2. When an ally blocks, grant it +1|+0.",
           [ab("round_start", [perm("weakest_ally", 0, 2)]), ab("ally_blocks", [perm("event_unit", 1, 0)])], "rare",
           "an old stone bell tower on a frozen wall, the bell ringing in the night")

# ---------------------------------------------------------------------------------------- Tova (Support, Command)
champ("tova", "Iron Dominion", "banner")
B.unit("standard_runner", "Standard Runner", 1, 2, 2, ["support"],
       "Support: Grant the supported ally +1|+1 and add 1 Command.",
       [ab("on_support", [perm("event_unit", 1, 1), ctr("command")])], "common", ["soldier"],
       "a young soldier running forward with a company flag")
B.unit("field_lieutenant", "Field Lieutenant", 3, 3, 4, ["support"],
       "Support: Grant the supported ally +2|+0 and Quick Attack this round.",
       [ab("on_support", [temp("event_unit", 2, 0), grant("event_unit", "quick_attack", "round")])], "rare",
       ["soldier"], "a lieutenant pointing her sword forward as soldiers charge past")
B.spell("orders_from_above", "Orders from Above", 1, "burst", "Grant an ally +2|+2 this round. Add 1 Command.",
        [temp("chosen", 2, 2), ctr("command")], "common",
        "a captain shouting orders from horseback over a marching column", target="ally_unit")
B.unit("veteran_sergeant", "Veteran Sergeant", 4, 4, 5, ["support"],
       "Support: Grant the supported ally +2|+2.",
       [ab("on_support", [perm("event_unit", 2, 2)])], "epic", ["soldier"],
       "a grey-haired sergeant clapping a young soldier on the shoulder before battle")

# ---------------------------------------------------------------------------------------- Skarn (discard)
champ("skarn", "Gearhaven", "gear")
B.unit("scrap_diver", "Scrap Diver", 1, 2, 2, [],
       "When summoned: Discard your cheapest card, then draw 1.",
       [ab("on_summon", [op("discard", amount=1, side="own", pick="cheapest"), draw(1)])], "common", ["inventor"],
       "a goggled scavenger diving headfirst into a heap of scrap")
B.unit("junk_golem", "Junk Golem", 3, 3, 4, [],
       "When you discard a card, grant me +1|+1.",
       [ab("card_discarded", [perm("self", 1, 1)])], "rare", ["construct"],
       "a lumbering golem made of pots, gears and broken carts")
B.spell("sort_the_heap", "Sort the Heap", 1, "burst", "Discard 1 at random, then draw 2.",
        [op("discard", amount=1, side="own", pick="random"), draw(2)], "common",
        "a tinker sorting a pile of junk into useful and useless")
B.spell("scrap_cannon", "Scrap Cannon", 3, "slow", "Discard your cheapest card. Deal 4 to an enemy or the enemy Nexus.",
        [op("discard", amount=1, side="own", pick="cheapest"), dmg("chosen", 4)], "rare",
        "a patched-together brass cannon on a workshop cart, puffing smoke and sparks among scattered gears", target="enemy_unit", kw=["siege"])

# ---------------------------------------------------------------------------------------- Oren (masks)
champ("oren", "Thornwild", "horns")
B.unit("mask_whittler", "Mask Whittler", 1, 2, 2, [],
       "When summoned: Add 1 mask worn.",
       [ab("on_summon", [ctr("masks_worn")])], "common", ["beast"],
       "an old woodcarver whittling an animal mask by a campfire in the forest")
B.unit("serpent_dancer", "Serpent Dancer", 3, 3, 3, ["quick_attack"],
       "When summoned: Add 1 mask worn.",
       [ab("on_summon", [ctr("masks_worn")])], "common", ["beast"],
       "a dancer in a carved serpent mask weaving between trees")
B.unit("bear_mask_guardian", "Bear-Mask Guardian", 5, 5, 6, ["tough"],
       "When summoned: Add 2 masks worn.",
       [ab("on_summon", [ctr("masks_worn", 2)])], "rare", ["beast"],
       "a huge warrior in a bear mask with claws of carved wood")
B.spell("spirit_of_the_wild", "Spirit of the Wild", 1, "fast", "Grant an ally +2|+2 this round. Add 1 mask worn.",
        [temp("chosen", 2, 2), ctr("masks_worn")], "common",
        "a ghostly stag spirit charging through a warrior in a mask", target="ally_unit")

# ---------------------------------------------------------------------------------------- Brisa (spells on allies, Bond)
champ("brisa", "Thornwild", "sun")
B.spell("kindly_word", "Kindly Word", 1, "burst", "Grant an ally +1|+2. Heal your Nexus 1.",
        [perm("chosen", 1, 2), heal("own_nexus", 1)], "common",
        "a villager resting a hand on a tired soldier's shoulder in a sunlit field", target="ally_unit")
B.unit("hedge_warden", "Hedge Warden", 2, 2, 4, [],
       "When summoned: Heal your Nexus 2.",
       [ab("on_summon", [heal("own_nexus", 2)])], "common", ["treant"],
       "a small treant tending a hedge around a cosy village")
B.spell("hold_together", "Hold Together", 3, "fast", "Grant your allies +1|+2 this round. Add 1 Bond.",
        [temp("all_allies", 1, 2), ctr("bond")], "rare",
        "villagers linking arms in a ring of golden light against a storm")
B.unit("oak_mother", "Oak Mother", 5, 4, 7, [],
       "Round End: Heal all allies 2.",
       [ab("round_end", [heal("all_allies", 2)])], "rare", ["treant"],
       "an ancient motherly treant shading a village with her branches")

# ---------------------------------------------------------------------------------------- Idris (mill)
champ("idris", "Gearhaven", "eye")
B.unit("page_eater", "Page Eater", 1, 1, 3, [],
       "When summoned: The enemy discards the top card of their deck.",
       [ab("on_summon", [op("mill", side="enemy", amount=1), ctr("pages_unwritten")])], "common", ["mage"],
       "a little paper-moth creature munching through the pages of a book")
B.unit("erasure_scholar", "Erasure Scholar", 3, 2, 5, [],
       "Round Start: The enemy discards the top card of their deck.",
       [ab("round_start", [op("mill", side="enemy", amount=1), ctr("pages_unwritten")])], "rare", ["mage"],
       "a scholar with an ink-stained quill erasing lines of glowing script from a book")
B.spell("ink_flood", "Ink Flood", 2, "slow", "The enemy discards the top 3 cards of their deck.",
        [op("mill", side="enemy", amount=3), ctr("pages_unwritten", 3)], "common",
        "a great blot of ink spreading across the page of an ancient book")
B.spell("burn_the_library", "Burn the Library", 5, "slow", "The enemy discards the top 6 cards of their deck. Draw 1.",
        [op("mill", side="enemy", amount=6), ctr("pages_unwritten", 6), draw(1)], "epic",
        "a towering library going up in flames, pages swirling into the sky")

# ---------------------------------------------------------------------------------------- Sefa (revive)
champ("sefa", "Cinderholt", "flame")
B.unit("ember_returner", "Ember Returner", 2, 3, 2, [],
       "Last Breath: Shuffle an Ember Returner into your deck.",
       [ab("on_death", [op("shuffle_into_deck", card="base:ember_returner", side="own")])], "common", ["elemental"],
       "a little flame spirit fading into embers that already glow with new life")
B.unit("pyre_keeper", "Pyre Keeper", 3, 3, 4, [],
       "When summoned: Revive the last ally that died.",
       [ab("on_summon", [op("revive", count=1), ctr("rekindled")])], "rare", ["elemental"],
       "a keeper of the funeral pyre raising a figure of fire from the ashes")
B.spell("rekindle", "Rekindle", 3, "slow", "Revive the last ally that died. Grant it +1|+1.",
        [op("revive", count=1), perm("summoned", 1, 1), ctr("rekindled")], "common",
        "a warrior rising out of glowing embers, fire running through their veins")
B.landmark("everflame_shrine", "Everflame Shrine", 2, "Round Start: Grant your weakest ally +1|+0. When an ally dies, grant your strongest ally +1|+0.",
           [ab("round_start", [perm("weakest_ally", 1, 0)]), ab("ally_dies", [perm("strongest_ally", 1, 0)])], "common",
           "a shrine with an eternal flame burning in a stone bowl, names carved around it")

# ---------------------------------------------------------------------------------------- Hollis (landmarks)
champ("hollis", "Thornwild", "crown")
B.unit("stonecutter", "Stonecutter", 2, 2, 3, [],
       "When summoned: Create a Waymarker Stone in hand.",
       [ab("on_summon", [create("base:waymarker_stone")])], "common", ["treant"],
       "a mossy stonecutter carving a marker stone at a forest crossroads")
B.landmark("cairn_of_roots", "Cairn of Roots", 2, "Round Start: Grant your weakest ally +1|+1.",
           [ab("round_start", [perm("weakest_ally", 1, 1)])], "common",
           "a cairn of stones held together by thick living roots in a glade")
B.unit("master_builder", "Master Builder", 4, 4, 5, [],
       "When summoned: Advance your landmarks' Countdowns by 1. Draw 1.",
       [ab("on_summon", [op("advance_countdown", target="all_ally_landmarks", amount=1), draw(1)])], "rare",
       ["treant"], "a treant builder with a hammer and plumb line raising a stone arch")
B.landmark("grove_gate", "The Grove Gate", 4, "Countdown 2: Summon three Thistlings. Grant your allies +1|+1.",
           [ab("on_countdown", [summon("base:thistling", 3), perm("all_allies", 1, 1)])], "rare",
           "a great archway of living wood opening onto a glowing grove", countdown=2)

# ---------------------------------------------------------------------------------------- Vesna (discard burn)
champ("vesna", "Cinderholt", "flame")
B.unit("cinder_scribe", "Cinder Scribe", 2, 2, 3, [],
       "When summoned: Discard your cheapest card, then draw 1.",
       [ab("on_summon", [op("discard", amount=1, side="own", pick="cheapest"), draw(1)])], "common", ["elemental"],
       "a scribe whose notes catch fire as she writes them")
B.spell("burning_letter", "Burning Letter", 1, "fast", "Discard 1 at random. Deal 2 to an enemy or the enemy Nexus.",
        [op("discard", amount=1, side="own", pick="random"), dmg("chosen", 2)], "common",
        "a letter bursting into flame and flying like a firebird at a target", target="enemy_unit", kw=["siege"])
B.unit("ash_familiar", "Ash Familiar", 3, 3, 4, [],
       "When you discard a card, deal 1 to the enemy Nexus.",
       [ab("card_discarded", [dmg("enemy_nexus", 1)])], "rare", ["elemental"],
       "a fox made of drifting ash and embers curling around a fireplace")
B.spell("pyre_of_pages", "Pyre of Pages", 3, "slow", "Discard 2 at random. Deal 2 to all enemies.",
        [op("discard", amount=2, side="own", pick="random"), dmg("all_enemies", 2)], "rare",
        "a bonfire of books and letters sending a wave of fire across a battlefield")

# ---------------------------------------------------------------------------------------- Caius (spell copies)
champ("caius", "Starweald", "mirror")
B.unit("prism_novice", "Prism Novice", 1, 1, 3, [],
       "When you cast a spell, grant me +1|+0.",
       [ab("spell_cast", [perm("self", 1, 0)])], "common", ["mage"],
       "a young mage holding a glass prism that splits light into rainbows")
B.spell("split_light", "Split Light", 2, "fast", "Deal 1 to an enemy or the enemy Nexus. Create a Spark in hand.",
        [dmg("chosen", 1), create("base:spark")], "common",
        "a beam of white light splitting into colours through a crystal", target="enemy_unit", kw=["siege"])
B.unit("mirror_mage", "Mirror Mage", 4, 4, 4, [],
       "When summoned: Create a Glint Dart in hand.",
       [ab("on_summon", [create("base:glint_dart")])], "rare", ["mage"],
       "a mage surrounded by floating shards of mirror each showing his reflection")
B.landmark("hall_of_prisms", "Hall of Prisms", 3, "Round Start: Create a Spark in hand. When you cast a spell, deal 1 to the enemy Nexus.",
           [ab("round_start", [create("base:spark")]), ab("spell_cast", [dmg("enemy_nexus", 1)])], "rare",
           "a hall of hanging crystal prisms throwing rainbows across the floor")

# ---------------------------------------------------------------------------------------- Tibbet (Thistlings)
champ("tibbet", "Thornwild", "claw")
B.unit("thistle_piper", "Thistle Piper", 2, 2, 3, [],
       "When summoned: Summon a Thistling. Add 1 Thistling called.",
       [ab("on_summon", [summon("base:thistling"), ctr("thistlings_called")])], "common", ["thistling"],
       "a tiny piper in a thistle hat playing a reed flute as little creatures follow")
B.spell("burrow_call", "Burrow Call", 3, "slow", "Summon three Thistlings. Add 3 Thistlings called.",
        [summon("base:thistling", 3), ctr("thistlings_called", 3)], "common",
        "a crowd of tiny creatures bursting out of burrows in a meadow")
B.unit("warren_captain", "Warren Captain", 3, 3, 3, [],
       "When summoned: Grant your Thistlings +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="thistling")])], "rare", ["thistling"],
       "a hedgehog-like warrior in acorn armour rallying a crowd of tiny fighters")
B.spell("swarm_up", "Swarm Up", 3, "burst", "Grant your Thistlings +1|+0 and Quick Attack this round.",
        [temp("all_allies", 1, 0, with_subtype="thistling"),
         grant("all_allies", "quick_attack", "round", with_subtype="thistling")], "common",
        "a swarm of tiny furry fighters leaping at a giant all at once")

# ---------------------------------------------------------------------------------------- Rosalind (play units, Harmony)
champ("rosalind", "Hollowfen", "lantern")
B.unit("duet_singer", "Duet Singer", 1, 2, 1, [],
       "When summoned: Add 1 Harmony.",
       [ab("on_summon", [ctr("harmony")])], "common", ["wraith"],
       "a ghostly singer in a tattered gown singing a duet with an empty chair")
B.unit("chorus_wraith", "Chorus Wraith", 3, 3, 3, [],
       "When you summon another ally, grant it +1|+0.",
       [ab("ally_summoned", [perm("event_unit", 1, 0)], [OTHER])], "rare", ["wraith"],
       "a choir of translucent wraiths singing in a moonlit ruined chapel")
B.spell("crescendo", "Crescendo", 2, "fast", "Grant your allies +1|+0 this round. Add 1 Harmony. Draw 1.",
        [temp("all_allies", 1, 0), ctr("harmony"), draw(1)], "common",
        "a wave of ghostly music rising over a band of fighters")
B.spell("sustain_the_note", "Sustain the Note", 1, "burst", "Add 1 Held. Grant an ally +1|+1.",
        [ctr("held"), perm("chosen", 1, 1)], "common",
        "a singer holding one long glowing note as the air shimmers", target="ally_unit")

# ---------------------------------------------------------------------------------------- Hesper (Charge)
champ("hesper", "Saltspire", "wave")
B.unit("lightning_rod_keeper", "Rod Keeper", 2, 2, 3, [],
       "When summoned: Add 2 Charge.",
       [ab("on_summon", [ctr("charge", 2)])], "common", ["deepkin"],
       "a keeper raising a copper lightning rod on a sea tower as a storm gathers")
B.spell("static_jar", "Static Jar", 1, "burst", "Add 2 Charge. Draw 1.",
        [ctr("charge", 2), draw(1)], "common",
        "a glass jar crackling with trapped lightning on a ship's table")
B.unit("storm_eel", "Storm Eel", 3, 3, 3, [],
       "When you cast a spell, deal 1 to the weakest enemy.",
       [ab("spell_cast", [dmg("weakest_enemy", 1)])], "rare", ["deepkin"],
       "a huge eel crackling with electricity rising from a stormy sea")
B.spell("thunderhead", "Thunderhead", 4, "slow", "Deal 3 to an enemy or the enemy Nexus and 1 to all other enemies. Add 1 Charge.",
        [dmg("chosen", 3), dmg("all_enemies", 1), ctr("charge")], "rare",
        "a towering storm cloud raining lightning bolts over the sea", target="enemy_unit", kw=["siege"])

# ---------------------------------------------------------------------------------------- Garrow (alone)
champ("garrow", "Frostmere", "horns")
B.spell("lone_vigil", "Lone Vigil", 2, "burst", "Grant an ally +2|+2. If it's your only ally, add 1 Vigil.",
        [perm("chosen", 2, 2), when(ctr("vigil"), cmp({"count": "allies"}, "==", 1))], "common",
        "a lone warrior standing on a mountain pass in a snowstorm, sword planted", target="ally_unit")
B.spell("stand_alone", "Stand Alone", 2, "fast", "Grant an ally Tough and +3|+0 this round.",
        [grant("chosen", "tough"), temp("chosen", 3, 0)], "common",
        "a single knight facing a charging army on a frozen bridge", target="ally_unit")
B.equipment("cairn_shield", "Cairn Shield", 2, 0, 4, ["tough"], "", [], "rare",
            "a heavy shield made from a slab of carved cairn stone")
B.landmark("high_pass_fort", "High Pass Fort", 3, "Round Start: If you have one ally, grant it +2|+2.",
           [ab("round_start", [when(perm("strongest_ally", 2, 2), cmp({"count": "allies"}, "==", 1))])], "rare",
           "a lonely stone fort on a mountain pass, snow drifting against its walls")

# ---------------------------------------------------------------------------------------- Ilse (first card each round)
champ("ilse", "Starweald", "sun")
B.unit("dawn_novice", "Dawn Novice", 1, 2, 2, [],
       "When summoned: Grant me +1|+1 if I'm the first card you played this round.",
       [ab("on_summon", [when(perm("self", 1, 1), cmp({"counter": "cards_played_round"}, "==", 1))])], "common",
       ["monk"], "a young novice ringing a small bell at sunrise in a mountain monastery")
B.spell("first_light", "First Light", 1, "burst", "Draw 1. If this is the first card you played this round, draw 1 more.",
        [draw(1), when(draw(1), cmp({"counter": "cards_played_round"}, "==", 1))], "common",
        "the first ray of dawn striking a bell tower")
B.unit("matins_warden", "Matins Warden", 3, 3, 4, [],
       "When you play your first card each round, grant me +1|+1.",
       [ab("card_played", [when(perm("self", 1, 1), cmp({"counter": "cards_played_round"}, "==", 1))])], "rare", ["monk"],
       "a warrior-monk standing in morning prayer, golden light on her staff")
B.spell("sunrise_oath", "Sunrise Oath", 2, "fast", "Grant an ally +2|+2. Add 1 Dawn.",
        [perm("chosen", 2, 2), ctr("dawns")], "common",
        "a knight kneeling before the rising sun on a hill", target="ally_unit")

# ---------------------------------------------------------------------------------------- Kettu (ramp, giants)
champ("kettu", "Frostmere", "horns")
B.unit("mossback_tortoise", "Mossback Tortoise", 3, 2, 5, [],
       "When summoned: Gain 1 mana gem.",
       [ab("on_summon", [op("gain_gem", amount=1)])], "rare", ["giant"],
       "a giant tortoise with a mossy shell, a small shrine on its back")
B.spell("slow_seasons", "Slow Seasons", 2, "slow", "Gain 1 mana gem. Draw 1.",
        [op("gain_gem", amount=1), draw(1)], "rare",
        "a frozen valley slowly thawing into spring over many seasons")
B.unit("glacier_titan", "Glacier Titan", 8, 9, 9, ["overwhelm", "tough"],
       "When summoned: Frostbite all enemies.",
       [ab("on_summon", [op("frostbite", target="all_enemies")])], "epic", ["giant"],
       "a titan of glacier ice and stone rising from a frozen sea")
B.unit("stone_tender", "Stone Tender", 2, 2, 4, [],
       "When summoned: Reduce the cost of the costliest unit in your hand by 1.",
       [ab("on_summon", [op("reduce_cost", cards="costliest_hand_unit", amount=1)])], "common", ["giant"],
       "a gentle giant child polishing a huge standing stone")

# ---------------------------------------------------------------------------------------- Aldous (Toll)
champ("aldous", "Crimson Reach", "skull")
B.spell("debt_collector", "Coin of Passage", 0, "burst", "Pay 1 from your Nexus. Draw 1.",
        toll(1) + [draw(1)], "common",
        "a tarnished coin placed on a dead man's eye, glowing faintly")
B.unit("toll_gatherer", "Toll Gatherer", 2, 3, 3, ["gloom"],
       "When summoned: Pay 1 from your Nexus. Grant me +1|+1.",
       [ab("on_summon", toll(1) + [perm("self", 1, 1)])], "common", ["bloodsworn"],
       "a gaunt figure with a ledger collecting coins from the dying on a battlefield")
B.unit("grey_ferryman", "Grey Ferryman", 4, 4, 5, ["lifesteal"],
       "When summoned: Pay 2 from your Nexus. Draw 2.",
       [ab("on_summon", toll(2) + [draw(2)])], "rare", ["bloodsworn"],
       "a grey ferryman poling a boat across a red river under a dim moon")
B.spell("close_the_ledger", "Close the Ledger", 3, "slow", "Deal 3 to an enemy. Heal your Nexus 3.",
        [dmg("chosen", 3), heal("own_nexus", 3)], "common",
        "a cloaked collector closing a ledger as red light drains from a foe", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Mordaunt (Fearsome, stun)
champ("mordaunt", "Hollowfen", "eye")
B.unit("nightmare_lamb", "Nightmare Lamb", 1, 2, 1, ["fearsome"], "", [], "common", ["wraith"],
       "a small black lamb with glowing white eyes standing in the fog")
B.unit("dread_shepherd", "Dread Shepherd", 3, 3, 3, ["fearsome"],
       "When summoned: Stun the weakest enemy.",
       [ab("on_summon", [op("stun", target="weakest_enemy")])], "common", ["wraith"],
       "a faceless shepherd leading a flock of shadow sheep across a moor")
B.spell("dread_dreams", "Dread Dreams", 4, "slow", "Grant your allies Fearsome. Stun the strongest enemy. Add 1 Dread.",
        [grant("all_allies", "fearsome"), op("stun", target="strongest_enemy"), ctr("dread")], "rare",
        "a sleeping soldier surrounded by shadowy nightmares climbing out of the dark")
B.unit("fog_terror", "Fog Terror", 5, 5, 5, ["fearsome", "elusive"],
       "When I strike the enemy Nexus, add 1 Dread.",
       [ab("on_nexus_strike", [ctr("dread")])], "rare", ["wraith"],
       "a huge shape in the fog with a hundred eyes, looming over a village")

# ---------------------------------------------------------------------------------------- Corra (hand size, Hoard)
champ("corra", "Saltspire", "crown")
B.spell("rainy_day", "Rainy Day", 1, "burst", "Foresee 1. Draw 1. If you have 5 or more cards in hand, add 1 Hoard.",
        [op("foresee", amount=1), draw(1), when(ctr("hoard"), cmp({"count": "hand"}, ">=", 5))], "common",
        "a little iron coin box on a shelf in a rain-lashed sea cottage")
B.unit("pack_rat", "Pack Rat", 2, 2, 3, [],
       "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "common", ["pirate"],
       "a pirate weighed down by sacks of stolen trinkets")
B.unit("hoard_keeper", "Hoard Keeper", 4, 3, 5, [],
       "Round Start: Grant me +1|+1 if you have 5 or more cards in hand.",
       [ab("round_start", [when(perm("self", 1, 1), cmp({"count": "hand"}, ">=", 5))])], "rare", ["pirate"],
       "a fat pirate captain sitting on a chest of gold in a cave")
B.landmark("treasure_cache", "Buried Cache", 2, "Round End: If you have 3 or fewer cards in hand, draw 1.",
           [ab("round_end", [when(draw(1), cmp({"count": "hand"}, "<=", 3))])], "common",
           "a half-buried treasure chest on a beach with an X carved beside it")

# ---------------------------------------------------------------------------------------- Liesl (created cards)
champ("liesl", "Gearhaven", "spiral")
B.unit("loom_sprite", "Loom Sprite", 1, 1, 2, ["augment"],
       "When summoned: Create a Loose Thread in hand.",
       [ab("on_summon", [create("base:loose_thread")])], "common", ["inventor"],
       "a tiny sprite riding a weaving shuttle across a glowing loom")
B.spell("pattern_book", "Pattern Book", 1, "burst", "Conjure a spell that costs 2 or less.",
        [op("conjure", card_type="spell", max_cost=2)], "common",
        "an open pattern book with designs lifting off the page as glowing thread")
B.unit("tapestry_knight", "Tapestry Knight", 3, 3, 4, ["augment"],
       "When summoned: Create a Loose Thread in hand.",
       [ab("on_summon", [create("base:loose_thread")])], "rare", ["construct"],
       "a knight woven out of living tapestry thread stepping off a wall")
B.unit("grand_weaver", "Grand Weaver", 5, 4, 6, ["augment"],
       "When summoned: Conjure two spells that cost 2 or less.",
       [ab("on_summon", [op("conjure", card_type="spell", max_cost=2), op("conjure", card_type="spell", max_cost=2)])],
       "epic", ["inventor"], "a master weaver at a gigantic loom weaving spells out of light")

# ---------------------------------------------------------------------------------------- Maren (healing, Mended)
champ("maren", "Thornwild", "sun")
B.unit("herbal_nurse", "Herbal Nurse", 2, 2, 3, [],
       "When summoned: Heal all allies 2.",
       [ab("on_summon", [heal("all_allies", 2)])], "common", ["acolyte"],
       "a nurse with a basket of glowing herbs tending wounded soldiers")
B.unit("spring_guardian", "Spring Guardian", 3, 2, 5, [],
       "When you heal a unit or your Nexus, grant me +1|+0.",
       [ab("you_heal", [perm("self", 1, 0)])], "rare", ["acolyte"],
       "a guardian standing in a healing spring, water glowing around her ankles")
B.spell("mending_rain", "Mending Rain", 2, "slow", "Heal all allies and your Nexus 3. Add 1 Mended.",
        [heal("all_allies", 3), heal("own_nexus", 3), ctr("mended")], "common",
        "a soft silver rain falling on a battlefield, wounds closing where it lands")
B.spell("second_wind", "Second Wind", 1, "burst", "Heal an ally 3 and grant it +1|+1.",
        [heal("chosen", 3), perm("chosen", 1, 1)], "common",
        "an exhausted warrior catching her breath as green light flows into her", target="ally_unit")

# ---------------------------------------------------------------------------------------- Anselm (recall, Returns)
champ("anselm", "Saltspire", "wave")
B.unit("tide_courier", "Tide Courier", 2, 2, 3, [],
       "When summoned: Create a Turning Tide in hand.",
       [ab("on_summon", [create("base:turning_tide")])], "common", ["pirate"],
       "a courier rowing a small boat between ships at high tide")
B.unit("harbour_hand", "Harbour Hand", 1, 2, 2, [],
       "When summoned: Grant your weakest other ally +1|+1.",
       [ab("on_summon", [perm("weakest_other_ally", 1, 1)])], "common", ["pirate"],
       "a dock worker lifting a crate onto a ship with a grin")
B.unit("homecoming_captain", "Homecoming Captain", 4, 4, 4, [],
       "When you summon another ally, grant it +1|+1.",
       [ab("ally_summoned", [perm("event_unit", 1, 1)], [OTHER])], "rare", ["pirate"],
       "a captain stepping off a gangplank to a cheering harbour crowd")
B.spell("ebb_and_flow", "Ebb and Flow", 2, "burst", "Recall an ally. Draw 1. Add 1 Return.",
        [op("recall", target="chosen"), draw(1), ctr("returns")], "common",
        "a wave pulling a sailor back into the sea and leaving a gift on the shore", target="ally_unit")

# ---------------------------------------------------------------------------------------- Oswin (Toss, Deep)
champ("oswin", "Saltspire", "wave")
B.unit("tide_pool_novice", "Tide-Pool Novice", 1, 2, 2, [],
       "When summoned: Toss 2.",
       [ab("on_summon", [op("toss", amount=2)])], "common", ["deepkin"],
       "a young acolyte in a sodden robe tossing scrolls into a tide pool")
B.unit("drowned_bellringer", "Drowned Bellringer", 3, 3, 4, [],
       "Round Start: Toss 1.",
       [ab("round_start", [op("toss", amount=1)])], "common", ["deepkin"],
       "a barnacled ghost ringing an underwater bell")
B.unit("deep_leviathan", "Deep Leviathan", 6, 6, 6, ["deep", "overwhelm"],
       "When summoned: Toss 3.",
       [ab("on_summon", [op("toss", amount=3)])], "epic", ["deepkin"],
       "a colossal sea creature rising from the abyss with a sunken bell tower on its back")
B.spell("sink_the_past", "Sink the Past", 1, "burst", "Toss 3. Draw 1.",
        [op("toss", amount=3), draw(1)], "common",
        "a bundle of letters and keepsakes sinking into dark water")

if __name__ == "__main__":
    print(B.write())
    B.report()
    bad = wording_problems([c["id"] for c in B.cards])
    if bad:
        print("wording:", bad)
        sys.exit(1)
