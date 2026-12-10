"""Big units batch 3 (2026-12-10, Thomas: "Do all" of the open list, item 7): about 140 more reward units costing 6-8.

Batches 1 and 2 (tools/big_units_batch1.py, big_units_batch2.py) lifted every region to about 19% units costing 6+,
the share of 6+ cost followers in the original game's card data (tools/riot_curve_check.py). What stayed low were
the cards without a region: the neutral base cards, Expansion 1's region-less cards, the kit cards of the six older
Worlds Beyond sets (The Starfall, The Moonward Isles, Hikari Academy, The Ashfall Frontier, The Gaslit Veil, The
Gilded Necropolis), The Hollow Carnival and Drake Clans kits and the Astralab champions' cards. Counted per set (the
set's region cards plus its champions' cards), this batch takes each of those to about 19%. The neutral base and
Expansion 1 cards print no region, so they are offered to every champion alike. About one in five is a plain big
body. Original designs; every card is a reward_pool card.

    python tools/big_units_batch3.py         writes content/<pack>/cards/big_units3.json + picture subjects

The JSON is the source of truth after tuning; to rebuild, delete the fragments and re-run (then re-run
tools/everywhere_pass.py, tools/uncap_pass.py, tools/card_wording.py --fix and tools/card_sheet.py, which edit the
fragments in place).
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

FILE = "big_units3"
BASE = Batch("base", FILE)
EXP1 = Batch("expansion1", FILE)
BEY = Batch("beyond", FILE)
FORG = Batch("forgotten", FILE)
LIGHT = Batch("astra_elight", FILE).at("Order of the Eternal Light", motif="sun")
TORM = Batch("astra_torment", FILE).at("Reign of Torment", motif="maw")
REV = Batch("astra_rev", FILE).at("The Final Revelation", motif="spiral")
ALL = [BASE, EXP1, BEY, FORG, LIGHT, TORM, REV]

S = "on_summon"


def plain(b, key, name, cost, p, h, kw, rarity, subs, look):
    return b.unit(key, name, cost, p, h, kw, "", [], rarity, subs, look)


def sub_summoned(sub, effects):
    return ab("ally_summoned", effects, conditions=[cond("event_card_subtype", subtype=sub)])


# =============================================================================================== Neutral base (28)
B = BASE.at(None, motif="crown")
plain(B, "hill_giant_wanderer", "Hill Giant Wanderer", 7, 8, 9, ["overwhelm"], "common", ["giant"],
      "a shaggy hill giant with a tree trunk staff wading across a misty river valley")
plain(B, "old_stone_sentinel", "Old Stone Sentinel", 8, 7, 12, ["tough"], "common", ["construct"],
      "an ancient moss-covered stone guardian kneeling at a crossroads, eyes glowing faintly")
plain(B, "roc_of_the_peaks", "Roc of the High Peaks", 6, 6, 7, ["elusive"], "common", ["beast"],
      "a colossal eagle-like roc gliding between snowy mountain peaks with a goat in its talons")
plain(B, "wandering_champion", "Wandering Champion", 6, 7, 7, ["challenger"], "common", ["knight"],
      "a lone knight in a travel-stained cloak raising a notched sword on an empty road")
plain(B, "ironbark_behemoth", "Ironbark Behemoth", 8, 9, 10, ["regeneration"], "common", ["treant", "beast"],
      "a huge horned beast with bark-like hide and saplings growing from its back in a forest clearing")
plain(B, "dune_wurm", "Great Dune Wurm", 7, 9, 7, ["overwhelm"], "common", ["beast"],
      "a gigantic segmented wurm bursting out of a desert dune in a spray of sand")
B.unit("mercenary_captain", "Mercenary Captain", 6, 6, 6, [],
       "When summoned: Summon two Legion Soldiers.",
       [ab(S, [op("summon", card="base:legion_soldier", count=2)])], "common", ["soldier"],
       "a scarred sellsword captain counting coins as hired soldiers line up behind her")
B.unit("crossroads_oracle", "Crossroads Oracle", 6, 4, 7, [],
       "When summoned: Draw 2.",
       [ab(S, [draw(2)])], "common", ["mage"],
       "a blindfolded oracle at a stone crossroads, cards floating around her hands")
B.unit("wyvern_matriarch", "Wyvern Matriarch", 7, 7, 7, ["elusive"],
       "When summoned: Deal 2 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 2)])], "rare", ["drake", "beast"],
       "a green wyvern mother with ragged wings screeching from a cliff nest above her eggs")
B.unit("caravan_master", "Caravan Master", 6, 5, 7, [],
       "When summoned: Your units in hand get +1|+1. Draw 1.",
       [ab(S, [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)])], "rare", ["pirate"],
       "a bearded caravan master on a camel leading a long line of laden wagons at sunset")
B.unit("war_mammoth_rider", "War Mammoth Rider", 8, 8, 9, [],
       "Attack: Grant your other attacking allies +1|+1 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 1)])], "rare", ["beast"],
       "a rider in a howdah on a war mammoth trampling through a field of spears")
B.unit("archmage_of_the_tower", "Archmage of the Tower", 7, 5, 8, [],
       "When you cast a spell, deal 1 to all enemies.",
       [ab("spell_cast", [dmg("all_enemies", 1)])], "epic", ["mage"],
       "an archmage on a tower balcony hurling arcs of violet light down at a dark army")
B.unit("gravewarden_giant", "Gravewarden Giant", 7, 6, 9, [],
       "When an ally dies, I get +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)])], "common", ["giant", "wraith"],
       "a giant gravedigger with a lantern and a huge spade among leaning tombstones")
B.unit("dragon_slayer_veteran", "Dragon-Slayer Veteran", 7, 7, 7, ["challenger"],
       "When I kill a unit, draw 1 and I get +1|+1.",
       [ab("on_kill", [draw(1), perm("self", 1, 1)])], "rare", ["knight", "hunter"],
       "a weathered warrior in a cloak of dragon scales leaning on a massive chipped blade")
B.unit("lighthouse_colossus", "Harbour Colossus", 8, 7, 10, [],
       "Round End: Heal all allies 2 and your Nexus 2.",
       [ab("round_end", [heal("all_allies", 2), heal("own_nexus", 2)])], "rare", ["construct"],
       "a bronze colossus straddling a harbour mouth holding a blazing beacon aloft")
B.unit("highland_warchief", "Highland Warchief", 7, 7, 8, [],
       "When summoned: Grant your other allies +1|+0 and Overwhelm.",
       [ab(S, [perm("other_allies", 1, 0), grant("other_allies", "overwhelm")])], "epic", ["gladiator"],
       "a highland chief in a fur mantle bellowing a war cry from a rocky outcrop")
B.unit("storm_eagle_lord", "Storm Eagle Lord", 8, 7, 8, ["elusive"],
       "Nexus Strike: Deal 2 to all enemies.",
       [ab("on_nexus_strike", [dmg("all_enemies", 2)])], "epic", ["beast", "elemental"],
       "a giant eagle of crackling storm clouds diving with lightning in its talons")
B.unit("shield_maiden_host", "Shieldmaiden Host", 6, 5, 8, [],
       "When an ally blocks, grant it +1|+1.",
       [ab("ally_blocks", [perm("event_unit", 1, 1)])], "common", ["soldier"],
       "a host of shieldmaidens locking painted round shields on a windswept beach")
B.unit("bog_troll_elder", "Bog Troll Elder", 6, 7, 6, ["regeneration"],
       "When I survive damage, I get +1|+1.",
       [ab("on_survive_damage", [perm("self", 1, 1)])], "common", ["beast"],
       "an ancient warty troll rising from a fog-covered bog with reeds in its hair")
B.unit("sky_whale", "Drifting Sky Whale", 8, 7, 11, ["elusive"],
       "Round Start: Heal your Nexus 2.",
       [ab("round_start", [heal("own_nexus", 2)])], "rare", ["beast"],
       "a vast whale floating through the clouds above a patchwork countryside")
B.unit("forge_titan", "Forge Titan", 8, 8, 9, [],
       "When summoned: Grant your other allies +2|+2.",
       [ab(S, [perm("other_allies", 2, 2)])], "epic", ["construct", "smith"],
       "a titan of molten iron hammering on an anvil the size of a house, sparks raining")
B.unit("silent_assassin_master", "Master of Silent Knives", 6, 6, 5, ["quick_attack", "elusive"],
       "When summoned: Deal 2 to the weakest enemy.",
       [ab(S, [dmg("weakest_enemy", 2)])], "rare", ["blade"],
       "a masked assassin crouched on a moonlit rooftop, two thin blades drawn")
B.unit("hermit_druid", "Hermit of the Deep Wood", 7, 5, 8, [],
       "When summoned: Summon three Thistlings. Heal all allies 2.",
       [ab(S, [op("summon", card="base:thistling", count=3), heal("all_allies", 2)])], "rare", ["treant"],
       "an old hermit with a beard of moss calling tiny thistle sprites out of the undergrowth")
B.unit("siege_ogre", "Siege Ogre", 7, 8, 8, [],
       "Nexus Strike: Deal 3 to the enemy Nexus.",
       [ab("on_nexus_strike", [dmg("enemy_nexus", 3)])], "common", ["giant"],
       "a hulking ogre hurling a boulder at a castle wall as stones fly")
B.unit("lord_of_tides", "Lord of the Tides", 8, 7, 9, [],
       "When summoned: Recall the strongest enemy.",
       [ab(S, [op("recall", target="strongest_enemy")])], "epic", ["deepkin"],
       "a crowned sea lord rising from a crashing wave with a trident of coral")
B.unit("plague_doctor_elder", "Elder Physician", 6, 4, 8, [],
       "Round Start: Heal all allies 1. Round End: I get +0|+1.",
       [ab("round_start", [heal("all_allies", 1)]), ab("round_end", [perm("self", 0, 1)])], "common", ["acolyte"],
       "an elderly physician in a long coat tending wounded soldiers in a candlelit tent")
B.unit("hydra_of_the_mire", "Mire Hydra", 8, 8, 10, [],
       "When I survive damage, deal 2 to all enemies.",
       [ab("on_survive_damage", [dmg("all_enemies", 2)])], "epic", ["beast"],
       "a five-headed hydra rising out of a dark mire, each head hissing in a different direction")
B.unit("tournament_grand_champion", "Tournament Grand Champion", 6, 7, 6, ["challenger"],
       "Attack: I get +2|+0 this round.",
       [ab("on_attack", [temp("self", 2, 0)])], "rare", ["knight", "gladiator"],
       "a jousting champion in gleaming plate thundering down the lists with a striped lance")

# =============================================================================================== Neutral Expansion 1 (10)
B = EXP1.at(None, motif="banner")
plain(B, "wildland_aurochs", "Wildland Aurochs", 6, 7, 7, ["overwhelm"], "common", ["beast"],
      "a huge black aurochs with sweeping horns charging across a wildflower meadow")
plain(B, "watchtower_golem", "Watchtower Golem", 7, 6, 11, ["tough"], "common", ["construct"],
      "a golem built from an old stone watchtower, a lit window glowing in its chest")
B.unit("roving_bard", "Roving Saga-Bard", 6, 5, 7, [],
       "When summoned: Draw 1. Grant your other allies +1|+0.",
       [ab(S, [draw(1), perm("other_allies", 1, 0)])], "common", ["monk"],
       "a travelling bard with a lute singing on a wagon roof as villagers dance")
B.unit("ancient_tortoise", "Ancient Island Tortoise", 8, 6, 12, [],
       "Round Start: Grant your other allies +0|+2.",
       [ab("round_start", [perm("other_allies", 0, 2)])], "rare", ["beast"],
       "a gigantic tortoise with a tiny village and trees on its shell wading through shallows")
B.unit("starwatch_magus", "Starwatch Magus", 7, 5, 8, [],
       "When summoned: Draw 2. Refill 2 mana.",
       [ab(S, [draw(2), op("refill_mana", amount=2)])], "epic", ["mage", "celestial"],
       "a magus at a brass telescope on a mountain observatory, constellations swirling above")
B.unit("free_company_marshal", "Free Company Marshal", 7, 6, 8, [],
       "When summoned: Summon a Legion Soldier. Grant your Soldiers +1|+1.",
       [ab(S, [op("summon", card="base:legion_soldier"), perm("all_allies", 1, 1, with_subtype="soldier")])],
       "rare", ["soldier"], "a marshal of a free company raising a patched banner over tired troops")
B.unit("thunder_ram", "Thunderhorn Ram", 6, 7, 6, [],
       "Attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "common", ["beast", "elemental"],
       "a giant mountain ram with horns crackling with lightning leaping down a cliff")
B.unit("mirror_knight", "Knight of the Silver Mirror", 7, 7, 7, ["spellshield"],
       "When I kill a unit, I get +2|+2.",
       [ab("on_kill", [perm("self", 2, 2)])], "rare", ["knight"],
       "a knight in mirror-polished armour reflecting a burning battlefield")
B.unit("cinder_phoenix", "Cinder Phoenix", 8, 7, 8, ["elusive"],
       "When summoned: Deal 2 to all enemies. Heal your Nexus 2.",
       [ab(S, [dmg("all_enemies", 2), heal("own_nexus", 2)])], "epic", ["elemental", "beast"],
       "a phoenix of embers and ash spreading its wings over a darkened valley")
B.unit("hollow_oak_guardian", "Hollow Oak Guardian", 7, 6, 9, [],
       "When an ally blocks, heal it 2 and grant it +1|+0.",
       [ab("ally_blocks", [heal("event_unit", 2), perm("event_unit", 1, 0)])], "rare", ["treant"],
       "a walking oak with a hollow trunk sheltering a family of foxes, branches spread wide")

# =============================================================================================== The Starfall (10)
B = BEY.at("The Starfall", motif="eye")
plain(B, "crater_behemoth", "Crater Behemoth", 8, 10, 9, ["overwhelm"], "common", ["alien"],
      "a hulking six-legged alien beast climbing out of a smoking meteor crater")
plain(B, "orbital_sentry_array", "Orbital Sentry", 6, 6, 8, ["barrier"], "common", ["drone"],
      "a floating ring-shaped alien sentry drone scanning a ruined city with a green beam")
B.unit("brood_queen_of_the_wastes", "Brood Queen of the Wastes", 7, 6, 8, [],
       "When summoned: Summon three Skitterlings.",
       [ab(S, [op("summon", card="beyond:skitterling", count=3)])], "epic", ["alien"],
       "a vast insectoid alien queen on a nest of glowing eggs inside a cave of resin")
B.unit("starfall_harvester", "Harvester Walker", 7, 7, 8, [],
       "When I kill a unit, I get +2|+1.",
       [ab("on_kill", [perm("self", 2, 1)])], "common", ["drone", "alien"],
       "a tall tripod harvester walker sweeping a field with a scanning beam at night")
B.unit("psionic_overmind", "Psionic Overmind", 8, 6, 9, [],
       "When summoned: Stun all enemies.",
       [ab(S, [op("stun", target="all_enemies")])], "epic", ["alien"],
       "a giant floating alien brain in a glass dome, waves of violet psychic force rippling out")
B.unit("graviton_lancer", "Graviton Lancer", 6, 6, 6, [],
       "When summoned: Deal 3 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 3)])], "rare", ["alien"],
       "an armoured alien warrior firing a gravity lance that bends the air around a target")
B.unit("symbiote_colossus", "Symbiote Colossus", 7, 6, 9, ["regeneration"],
       "Round Start: I get +1|+1.",
       [ab("round_start", [perm("self", 1, 1)])], "rare", ["alien"],
       "a colossal creature fused with glowing symbiotic tendrils pulsing like veins of light")
B.unit("drone_carrier_mothership", "Drone Mothership", 8, 7, 9, [],
       "When you summon a Drone, grant it +2|+2.",
       [sub_summoned("drone", [perm("event_unit", 2, 2)])], "rare", ["drone"],
       "a huge flying alien carrier launching a swarm of small drones from its open belly")
B.unit("star_eater", "Star Eater", 8, 8, 10, [],
       "When summoned: Drain 3 from the strongest enemy.",
       [ab(S, [drain("strongest_enemy", 3)])], "epic", ["alien"],
       "a dark cosmic serpent coiling around a dimming star, its scales full of tiny lights")
B.unit("abductor_saucer", "Abductor Saucer", 6, 6, 6, ["elusive"],
       "Nexus Strike: Draw 1.",
       [ab("on_nexus_strike", [draw(1)])], "common", ["drone"],
       "a silver flying saucer beaming up a startled cow from a farm at midnight")

# =============================================================================================== The Moonward Isles (11)
B = BEY.at("The Moonward Isles", motif="moon")
plain(B, "mountain_oni_brute", "Mountain Oni", 7, 9, 8, ["overwhelm"], "common", ["yokai"],
      "a red-skinned oni giant with a spiked iron club striding through a pine forest at dusk")
plain(B, "ashigaru_vanguard", "Pike Vanguard", 6, 6, 7, ["tough"], "common", ["samurai"],
      "a wall of foot soldiers with long pikes and lacquered helmets on a misty bridge")
B.unit("kitsune_elder", "Nine-Tailed Elder", 7, 6, 7, ["elusive"],
       "When summoned: Summon two Petal Spirits.",
       [ab(S, [op("summon", card="beyond:petal_spirit", count=2)])], "epic", ["yokai"],
       "an ancient white fox spirit with nine glowing tails sitting before a moonlit shrine")
B.unit("daimyo_of_the_isles", "Daimyo of the Isles", 8, 7, 9, [],
       "When summoned: Grant your other Samurai +2|+1.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="samurai")])], "epic", ["samurai"],
       "a daimyo in crimson lacquered armour on a castle balcony above a fleet of ships")
B.unit("ronin_blademaster", "Wandering Blademaster", 6, 7, 5, ["quick_attack"],
       "When I kill a unit, I get +1|+1.",
       [ab("on_kill", [perm("self", 1, 1)])], "common", ["samurai"],
       "a lone swordsman in a straw hat standing in a rice field, katana drawn in the rain")
B.unit("umibozu", "Sea Giant of the Fog", 8, 8, 10, [],
       "When summoned: Recall the weakest enemy. Draw 1.",
       [ab(S, [op("recall", target="weakest_enemy"), draw(1)])], "rare", ["yokai"],
       "a vast dark shadowy sea giant rising out of the fog beside a small fishing boat")
B.unit("temple_bell_monk", "Great Bell Keeper", 6, 4, 8, [],
       "Round Start: Heal all allies 2.",
       [ab("round_start", [heal("all_allies", 2)])], "common", ["samurai"],
       "a warrior monk striking a huge bronze temple bell as petals shake from the trees")
B.unit("thunder_drum_giant", "Thunder Drum Giant", 7, 7, 9, [],
       "Attack: Grant your other attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "rare", ["yokai"],
       "a giant thunder spirit pounding a ring of drums on a storm cloud")
B.unit("ink_dragon", "Ink-Brush Dragon", 7, 6, 8, ["elusive"],
       "When you cast a spell, I get +1|+1.",
       [ab("spell_cast", [perm("self", 1, 1)])], "rare", ["yokai"],
       "a dragon painted in flowing black ink brushstrokes coiling off a hanging scroll")
B.unit("shogunate_general", "Lantern-Field General", 8, 8, 8, ["challenger"],
       "When summoned: Grant your other allies Challenger.",
       [ab(S, [grant("other_allies", "challenger")])], "epic", ["samurai"],
       "a general in black armour with a tall crested helmet leading a charge through lantern-lit fields")
B.unit("moon_rabbit_sage", "Moon Rabbit Sage", 6, 5, 7, [],
       "When summoned: Draw 2.",
       [ab(S, [draw(2)])], "common", ["yokai"],
       "a large wise rabbit spirit pounding a mortar on the surface of a glowing moon")

# =============================================================================================== Hikari Academy (12)
B = BEY.at("Hikari Academy", motif="spiral")
plain(B, "rooftop_guardian_mecha", "Rooftop Guardian", 8, 8, 11, ["tough"], "common", ["mecha"],
      "a bulky blue guardian mecha crouched on a school rooftop at dawn, cherry trees below")
plain(B, "club_captain_ace", "Kendo Club Ace", 6, 7, 6, ["challenger"], "common", ["student"],
      "a kendo club captain in armour raising a bamboo sword in a sunlit school dojo")
B.unit("student_council_president", "Council President", 7, 5, 8, [],
       "When summoned: Draw 1. Grant your other Students +1|+1.",
       [ab(S, [draw(1), perm("other_allies", 1, 1, with_subtype="student")])], "epic", ["student"],
       "a composed student council president with a clipboard on a stage before a cheering crowd")
B.unit("sports_festival_anchor", "Relay Anchor", 6, 6, 7, ["quick_attack"],
       "Attack: Grant your other attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "common", ["student"],
       "a sprinter in a headband crossing the finish line of a school relay race")
B.unit("science_club_titan", "Science Club Titan", 8, 7, 9, [],
       "When summoned: Deal 2 to all enemies.",
       [ab(S, [dmg("all_enemies", 2)])], "epic", ["mecha"],
       "a giant robot built from lab equipment and spare parts firing beams from its visor")
B.unit("library_witch", "Library Night Witch", 7, 6, 9, [],
       "When you cast a spell, draw 1. (Once a round.)",
       [ab("spell_cast", [draw(1)], per_round=1)], "rare", ["student"],
       "a student witch floating among flying books in a moonlit school library")
B.unit("transfer_mecha_pilot", "Ace Pilot Transfer", 7, 6, 7, [],
       "When summoned: Grant your Mecha +2|+2.",
       [ab(S, [perm("all_allies", 2, 2, with_subtype="mecha")])], "rare", ["student", "mecha"],
       "a student pilot in a flight suit climbing into the cockpit of a red mecha in a hangar")
B.unit("homeroom_teacher", "Homeroom Teacher", 6, 4, 8, [],
       "Round Start: Grant your Students +1|+0.",
       [ab("round_start", [perm("all_allies", 1, 0, with_subtype="student")])], "common", ["student"],
       "a tired but kind homeroom teacher writing on a chalkboard to a full classroom")
B.unit("graduation_colossus", "Graduation Colossus", 8, 8, 9, [],
       "Round End: Grant your other allies +1|+1.",
       [ab("round_end", [perm("other_allies", 1, 1)])], "epic", ["mecha"],
       "a towering mecha in a graduation cap and gown raising a diploma over the school grounds")
B.unit("delinquent_boss", "Back-Alley Boss", 6, 7, 6, [],
       "When summoned: Stun the strongest enemy.",
       [ab(S, [op("stun", target="strongest_enemy")])], "rare", ["student"],
       "a tough student in a long coat with a wooden sword over his shoulder in a back alley")
B.unit("festival_lion_dancer", "Festival Lion Troupe", 7, 6, 8, [],
       "When summoned: Your units in hand get +1|+1. Draw 1.",
       [ab(S, [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)])], "rare", ["student"],
       "students inside a giant golden festival lion costume dancing through a lantern-lit street")
B.unit("prototype_super_mecha", "Prototype Mecha Zero", 7, 8, 7, ["overwhelm"],
       "Nexus Strike: Draw 1.",
       [ab("on_nexus_strike", [draw(1)])], "common", ["mecha"],
       "an unpainted prototype mecha bursting through the gym wall in a cloud of dust")

# =============================================================================================== The Ashfall Frontier (10)
B = BEY.at("The Ashfall Frontier", motif="sun")
plain(B, "canyon_thunderbird", "Canyon Thunderbird", 7, 7, 8, ["elusive"], "common", ["beast"],
      "a giant thunderbird spreading its wings over a red canyon as a storm rolls in")
plain(B, "dust_storm_bison", "Dust-Storm Bison", 6, 8, 6, ["overwhelm"], "common", ["beast"],
      "a massive bison charging out of a swirling dust storm on the open prairie")
B.unit("territorial_governor", "Territorial Governor", 7, 5, 8, [],
       "When summoned: Grant your Lawmen +2|+1. Draw 1.",
       [ab(S, [perm("all_allies", 2, 1, with_subtype="lawman"), draw(1)])], "epic", ["lawman"],
       "a governor in a frock coat on the steps of a frontier courthouse with deputies behind him")
B.unit("train_robber_gang", "Train-Robber Gang", 7, 7, 7, [],
       "Nexus Strike: Draw 1. Grant your Outlaws +1|+0.",
       [ab("on_nexus_strike", [draw(1), perm("all_allies", 1, 0, with_subtype="outlaw")])], "rare", ["outlaw"],
       "a gang of masked outlaws on horseback galloping alongside a steam train")
B.unit("circuit_judge", "Frontier Magistrate", 8, 6, 9, [],
       "When summoned: Stun the two strongest enemies.",
       [ab(S, [op("stun", target="strongest_enemy"), op("stun", target="strongest_enemy")])], "epic", ["lawman"],
       "a stern circuit judge banging a gavel in a crowded saloon turned courtroom")
B.unit("prospector_giant", "Big Prospector", 6, 6, 8, [],
       "Round End: Heal your Nexus 2.",
       [ab("round_end", [heal("own_nexus", 2)])], "common", ["outlaw"],
       "a huge bearded prospector with a pickaxe and lantern at a mine entrance")
B.unit("sharpshooter_on_the_ridge", "Ridge Sharpshooter", 6, 6, 7, [],
       "Round Start: Deal 1 to the strongest enemy.",
       [ab("round_start", [dmg("strongest_enemy", 1)])], "rare", ["lawman"],
       "a sharpshooter lying on a rocky ridge sighting down a long rifle at sunset")
B.unit("ghost_town_marshal", "Ghost Town Marshal", 7, 7, 8, ["challenger"],
       "When I kill a unit, heal your Nexus 3.",
       [ab("on_kill", [heal("own_nexus", 3)])], "rare", ["lawman"],
       "a marshal with a silver star walking down the empty street of a ghost town at noon")
B.unit("cattle_baron", "Cattle Baron", 8, 7, 9, [],
       "When summoned: Grant your other Beasts +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="beast")])], "epic", ["outlaw"],
       "a cattle baron on a white horse overlooking a vast herd crossing a river")
B.unit("saloon_brawler", "Saloon Brawler", 6, 7, 7, [],
       "When I survive damage, I get +2|+0.",
       [ab("on_survive_damage", [perm("self", 2, 0)])], "common", ["outlaw"],
       "a burly brawler crashing through saloon doors with a chair in each hand")

# =============================================================================================== The Gaslit Veil (13)
B = BEY.at("The Gaslit Veil", motif="lantern")
plain(B, "cathedral_gargoyle", "Cathedral Gargoyle", 7, 7, 9, ["tough"], "common", ["construct"],
      "a stone gargoyle cracking free of a gothic cathedral spire in the fog")
plain(B, "moor_hound_alpha", "Moorland Black Hound", 6, 7, 6, ["fearsome"], "common", ["beast"],
      "a huge black hound with glowing eyes standing on a misty moor at night")
B.unit("grand_medium", "Grand Medium", 7, 4, 8, [],
       "When summoned: Summon two Weeping Wisps.",
       [ab(S, [op("summon", card="beyond:weeping_wisp", count=2)])], "rare", ["phantom"],
       "a medium in a veiled hat at a seance table as ghostly lights rise from candles")
B.unit("crypt_colossus", "Crypt Colossus", 8, 8, 10, [],
       "When an ally dies, I get +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)])], "rare", ["construct", "phantom"],
       "a giant made of crypt stones and iron coffin lids rising from a cemetery")
B.unit("vampire_count", "Count of the Veil", 7, 6, 7, ["lifesteal"],
       "When summoned: Drain 3 from the strongest enemy.",
       [ab(S, [drain("strongest_enemy", 3)])], "epic", ["phantom"],
       "a pale count in a high-collared cloak on a balcony of a gothic castle under a red moon")
B.unit("monster_hunter_order", "Order of the Silver Lamp", 6, 6, 7, [],
       "When summoned: Deal 2 to the strongest enemy. Grant your Hunters +1|+1.",
       [ab(S, [dmg("strongest_enemy", 2), perm("all_allies", 1, 1, with_subtype="hunter")])], "rare", ["hunter"],
       "hunters in long coats with silver lanterns and crossbows advancing through foggy alleys")
B.unit("headless_rider", "Headless Rider", 7, 8, 6, ["fearsome"],
       "Attack: Deal 1 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 1)])], "rare", ["phantom"],
       "a headless horseman on a black horse riding through a burning pumpkin field")
B.unit("werewolf_alpha", "Moonlit Alpha", 7, 8, 7, ["regeneration"],
       "When I kill a unit, I get +2|+0.",
       [ab("on_kill", [perm("self", 2, 0)])], "common", ["beast"],
       "a huge grey wolf-man howling on a rooftop under a full moon")
B.unit("ghost_ship_captain", "Ghost Ship Captain", 8, 7, 8, ["elusive"],
       "Round End: Deal 1 to all enemies.",
       [ab("round_end", [dmg("all_enemies", 1)])], "epic", ["phantom"],
       "a spectral captain at the wheel of a glowing ghost ship sailing through fog")
B.unit("carrion_flock", "Carrion Flockmother", 6, 5, 7, [],
       "When summoned: Summon a Carrion Crow.",
       [ab(S, [op("summon", card="beyond:carrion_crow")])], "common", ["beast"],
       "a giant crow with ragged feathers perched on a dead oak, a smaller crow beside her")
B.unit("asylum_keeper", "Asylum Keeper", 6, 6, 9, [],
       "When an ally blocks, deal 2 to the attacker.",
       [ab("ally_blocks", [dmg("event_unit", 2)])], "rare", ["hunter"],
       "a hulking keeper with a ring of keys guarding the iron gate of a foggy asylum")
B.unit("mourning_statue", "Mourning Statue", 8, 6, 11, ["tough"],
       "Round Start: Heal all allies 2.",
       [ab("round_start", [heal("all_allies", 2)])], "rare", ["construct"],
       "a grieving marble statue of a winged mourner in an overgrown graveyard, ivy over its wings")
B.unit("mad_inventor_creation", "The Professor's Creation", 8, 9, 9, [],
       "When summoned: Deal 2 to all other units.",
       [ab(S, [dmg("all_enemies", 2), dmg("other_allies", 2)])], "epic", ["construct"],
       "a towering patchwork giant of stitched canvas and brass fittings lifting a lab table overhead")

# =============================================================================================== The Gilded Necropolis (12)
B = BEY.at("The Gilded Necropolis", motif="sun")
plain(B, "sphinx_of_the_gate", "Sphinx of the Gate", 8, 8, 11, ["tough"], "common", ["sentinel"],
      "a colossal stone sphinx with a gold headdress guarding a tomb gate in moonlight")
plain(B, "dune_crocodile", "Sacred River Crocodile", 6, 7, 7, ["challenger"], "common", ["beast"],
      "a gigantic crocodile with gold bands on its scales surfacing in a reed-lined river")
B.unit("high_priest_of_sun", "High Priest of the Sun", 7, 5, 8, [],
       "Round Start: Heal all allies 1 and grant them +1|+0.",
       [ab("round_start", [heal("all_allies", 1), perm("all_allies", 1, 0)])], "epic", ["acolyte"],
       "a high priest in gold and white raising a sun disc atop a pyramid at dawn")
B.unit("mummy_lord", "Lord of Wrappings", 8, 7, 9, [],
       "When summoned: Revive your 2 most recently dead allies.",
       [ab(S, [op("revive", count=2)])], "epic", ["mummy"],
       "a towering wrapped mummy lord on a throne, servants rising from sarcophagi around him")
B.unit("scarab_swarm_colossus", "Scarab Swarm Colossus", 7, 7, 8, [],
       "When I survive damage, deal 1 to all enemies.",
       [ab("on_survive_damage", [dmg("all_enemies", 1)])], "rare", ["vermin"],
       "a giant humanoid shape made of thousands of golden scarabs crawling over each other")
B.unit("temple_cat_matriarch", "Temple Cat Matriarch", 6, 5, 7, [],
       "When summoned: Summon a Temple Kitten.",
       [ab(S, [op("summon", card="beyond:temple_kitten")])], "common", ["beast"],
       "a sleek black temple cat with gold earrings lounging on an altar, a kitten beside her")
B.unit("tomb_architect", "Tomb Architect", 6, 4, 7, [],
       "Round Start: Grant your Sentinels +1|+1.",
       [ab("round_start", [perm("all_allies", 1, 1, with_subtype="sentinel")])], "rare", ["acolyte"],
       "an architect with papyrus plans directing workers raising a giant statue")
B.unit("jackal_guard_captain", "Jackal Guard Captain", 7, 7, 7, ["quick_attack"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)])], "rare", ["sentinel"],
       "a jackal-headed guard captain with a gold khopesh at the entrance of a burial hall")
B.unit("sandstorm_djinn", "Sandstorm Spirit", 7, 6, 8, ["elusive"],
       "When summoned: Stun the strongest enemy.",
       [ab(S, [op("stun", target="strongest_enemy")])], "rare", ["sentinel"],
       "a towering spirit of whirling sand and gold dust rising over the dunes")
B.unit("eternal_pharaoh", "Eternal Pharaoh", 8, 8, 8, [],
       "When summoned: Grant your other allies +1|+1 and Tough.",
       [ab(S, [perm("other_allies", 1, 1), grant("other_allies", "tough")])], "epic", ["mummy"],
       "a radiant mummified ruler in a golden mask raising a crook and flail before kneeling armies")
B.unit("embalmers_guild", "Embalmers' Guild", 6, 6, 8, [],
       "When an ally dies, heal your Nexus 2.",
       [ab("ally_dies", [heal("own_nexus", 2)])], "common", ["mummy", "acolyte"],
       "robed embalmers with jars and linen working by lamplight in a stone chamber")
B.unit("obelisk_warden", "Gilded Obelisk Warden", 8, 6, 11, [],
       "When an ally blocks, grant it +1|+1.",
       [ab("ally_blocks", [perm("event_unit", 1, 1)])], "rare", ["sentinel"],
       "a guardian carved from a gold-capped obelisk, hieroglyphs glowing down its body")

# =============================================================================================== The Hollow Carnival (6)
B = BEY.at("The Hollow Carnival", motif="mirror")
plain(B, "carousel_stallion", "Carousel Warhorse", 7, 8, 8, ["overwhelm"], "common", ["toy"],
      "a giant painted carousel horse tearing free of its brass pole and galloping through a fairground")
B.unit("strongman_of_the_midway", "Midway Strongman", 6, 7, 7, [],
       "Attack: I get +0|+3 this round.",
       [ab("on_attack", [temp("self", 0, 3)])], "common", ["performer"],
       "a moustached strongman lifting a huge barbell with two clowns sitting on the ends")
B.unit("ringmaster_supreme", "Ringmaster of the Hollow Ring", 8, 7, 9, [],
       "When summoned: Grant your other Performers +2|+1.",
       [ab(S, [perm("other_allies", 2, 1, with_subtype="performer")])], "epic", ["performer"],
       "a ringmaster in a tall ragged top hat cracking a whip in the centre of a dim big top")
B.unit("hall_of_puppets", "Puppet Theatre Giant", 7, 6, 8, [],
       "When summoned: Stun the strongest enemy. Draw 1.",
       [ab(S, [op("stun", target="strongest_enemy"), draw(1)])], "rare", ["toy"],
       "a giant marionette with tangled strings looming over a tiny puppet theatre stage")
B.unit("big_wheel_titan", "Big Wheel Titan", 8, 8, 10, [],
       "Round End: Deal 1 to all enemies.",
       [ab("round_end", [dmg("all_enemies", 1)])], "rare", ["toy"],
       "a ferris wheel come to life rolling across a fairground, lights flickering")
B.unit("knife_thrower_duo", "Knife-Thrower Duo", 6, 6, 6, [],
       "When summoned: Deal 2 to the strongest enemy and 1 to the weakest.",
       [ab(S, [dmg("strongest_enemy", 2), dmg("weakest_enemy", 1)])], "rare", ["performer"],
       "two performers in sequins throwing knives at a spinning target wheel")

# =============================================================================================== The Drake Clans (4)
B = BEY.at("The Drake Clans", motif="flame")
plain(B, "mountain_drake_elder", "Mountain Drake Elder", 8, 9, 10, ["tough"], "common", ["drake"],
      "an old grey drake with broken horns curled on a mountain summit in falling snow")
B.unit("clan_hoardkeeper", "Clan Hoardkeeper", 7, 6, 8, [],
       "When summoned: Draw 2.",
       [ab(S, [draw(2)])], "rare", ["drake"],
       "a stout gold-scaled drake curled around a hoard of coins and goblets in a cave")
B.unit("storm_drake_rider", "Storm Drake Rider", 7, 7, 7, ["elusive"],
       "Nexus Strike: Summon an Ember Whelp.",
       [ab("on_nexus_strike", [op("summon", card="beyond:ember_whelp")])], "rare", ["rider"],
       "a rider with a lightning-scarred shield on a blue drake diving through thunderheads")
B.unit("clanfather_of_flame", "Clanfather of Flame", 8, 7, 9, [],
       "When summoned: Grant your other Drakes +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="drake")])], "epic", ["drake"],
       "a vast red clanfather drake with a mane of fire roaring from a volcano rim")

# =============================================================================================== The Forgotten One (3)
B = FORG.at("The Forgotten One", motif="lantern")
plain(B, "big_old_sheepdog", "Big Old Sheepdog", 6, 6, 8, ["tough"], "common", ["dog"],
      "a huge shaggy old sheepdog lying across a farmhouse doorway in the evening sun")
B.unit("village_fete_organiser", "Village Fete Organiser", 7, 5, 8, [],
       "When summoned: Your units in hand get +1|+1. Draw 1.",
       [ab(S, [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)])], "rare", ["kin"],
       "a cheerful organiser with a megaphone among bunting and cake stalls on a village green")
B.unit("grandfather_clockmaker", "Grandfather Clockmaker", 6, 5, 7, [],
       "Round Start: Grant your other allies +0|+1.",
       [ab("round_start", [perm("other_allies", 0, 1)])], "common", ["kin", "household"],
       "an old clockmaker in a workshop full of ticking grandfather clocks")

# =============================================================================================== Astralab packs (8 + 8 + 3)
B = LIGHT
plain(B, "dawnstone_bastion", "Dawnstone Bastion", 8, 7, 12, ["tough"], "common", ["templar"],
      "a walking bastion of white stone and gold, a beacon of light burning in its crown")
plain(B, "dawn_charger", "Dawn Charger", 6, 7, 6, ["quick_attack"], "common", ["knight"],
      "a knight on a white charger galloping out of the sunrise, lance glowing")
B.unit("abbess_of_the_bells", "Abbess of the Bells", 7, 5, 8, [],
       "Round Start: Heal all allies 2.",
       [ab("round_start", [heal("all_allies", 2)])], "rare", ["pilgrim"],
       "an abbess in white robes ringing a great golden bell in a bell tower at dawn")
B.unit("templar_grandmaster", "Templar Grandmaster", 8, 7, 9, [],
       "When summoned: Grant your other Templars +2|+2.",
       [ab(S, [perm("other_allies", 2, 2, with_subtype="templar")])], "epic", ["templar"],
       "a grandmaster templar raising a radiant sword as knights kneel in a great hall")
B.unit("relic_bearer_procession", "Relic Procession", 6, 5, 7, [],
       "When summoned: Draw 1. Grant your other Pilgrims +1|+1.",
       [ab(S, [draw(1), perm("other_allies", 1, 1, with_subtype="pilgrim")])], "common", ["pilgrim"],
       "a procession of pilgrims carrying a golden reliquary through a candlelit street")
B.unit("seraph_of_judgement", "Seraph of Judgement", 7, 7, 7, ["elusive"],
       "When summoned: Deal 3 to the strongest enemy.",
       [ab(S, [dmg("strongest_enemy", 3)])], "epic", ["celestial"],
       "a six-winged seraph descending with a blazing sword over a dark battlefield")
B.unit("shieldwall_of_dawn", "Shieldwall of Dawn", 7, 6, 9, [],
       "When an ally blocks, grant it Barrier this round.",
       [ab("ally_blocks", [grant("event_unit", "barrier", duration="round")])], "rare", ["templar"],
       "a row of templars with tall golden shields catching the first light of dawn")
B.unit("sunlit_colossus", "Sunlit Colossus", 8, 8, 9, ["lifesteal"],
       "Round End: Heal your Nexus 2.",
       [ab("round_end", [heal("own_nexus", 2)])], "rare", ["celestial"],
       "a colossal statue of light striding across a golden plain, sunbeams for a halo")
B = TORM
plain(B, "iron_maiden_golem", "Barbed Golem", 7, 8, 9, ["fearsome"], "common", ["tormentor"],
      "a hulking golem of black iron covered in hooks and barbs in a torchlit dungeon")
plain(B, "dungeon_brute", "Dungeon Brute", 6, 7, 7, ["overwhelm"], "common", ["tormentor"],
      "a hooded brute dragging a heavy chain and spiked ball along a dungeon corridor")
B.unit("plague_rat_king", "Rat King of the Sewers", 7, 6, 7, [],
       "When summoned: Summon three Plague Rats.",
       [ab(S, [op("summon", card="astra_torment:plague_rat", count=3)])], "rare", ["vermin"],
       "a huge crowned rat on a throne of junk in a sewer, rats swarming around it")
B.unit("warden_of_screams", "Warden of the Black Cells", 7, 6, 8, [],
       "When summoned: Stun the strongest enemy. Deal 2 to it.",
       [ab(S, [op("stun", target="strongest_enemy"), dmg("strongest_enemy", 2)])], "rare", ["tormentor"],
       "a warden in a spiked iron mask locking a cell door in a black dungeon")
B.unit("hex_crone_matriarch", "Crone of the Black Bog", 6, 5, 7, [],
       "Round End: Deal 1 to all enemies.",
       [ab("round_end", [dmg("all_enemies", 1)])], "rare", ["witch"],
       "an old witch stirring a bubbling black cauldron in a bog, green smoke rising")
B.unit("lord_of_chains", "Lord of Chains", 8, 7, 9, ["lifesteal"],
       "When summoned: Drain 3 from the strongest enemy.",
       [ab(S, [drain("strongest_enemy", 3)])], "epic", ["tormentor"],
       "a towering lord wrapped in heavy chains, links glowing red hot, in a hall of pillars")
B.unit("torturers_engine", "Engine of Torment", 8, 8, 9, [],
       "Attack: Deal 2 to all enemies.",
       [ab("on_attack", [dmg("all_enemies", 2)])], "epic", ["tormentor", "construct"],
       "a rolling siege engine of spikes and grinding wheels pushed by chained figures")
B.unit("scourge_knight", "Scourge Knight", 6, 7, 6, [],
       "When I kill a unit, I get +2|+1.",
       [ab("on_kill", [perm("self", 2, 1)])], "common", ["tormentor", "knight"],
       "a knight in thorned black plate with a flail riding a skeletal horse")
B = REV
plain(B, "event_horizon_titan", "Event Horizon Titan", 8, 9, 10, ["spellshield"], "common", ["voidborn"],
      "a titan with a swirling black hole for a chest, light bending around its body")
B.unit("prophet_of_the_end", "Prophet of the End", 7, 5, 8, [],
       "When summoned: Draw 2. Grant your Heralds +1|+1.",
       [ab(S, [draw(2), perm("all_allies", 1, 1, with_subtype="herald")])], "epic", ["herald"],
       "a hooded prophet on a cliff pointing at a cracked sky as a crowd watches")
B.unit("void_seed_mother", "Void Seed Mother", 6, 5, 7, [],
       "When summoned: Summon two Star Seeds.",
       [ab(S, [op("summon", card="astra_rev:star_seed", count=2)])], "rare", ["voidborn"],
       "a dark cosmic mother figure cradling glowing seeds of starlight in the void")


def main():
    for b in ALL:
        if b.cards:
            b.write()
    bad = []
    for b in ALL:
        if b.cards:
            bad += b.report(low=1.0, high=1.45)
    ids = {c["id"] for b in ALL for c in b.cards}
    wp = wording_problems(ids)
    for w in wp:
        print("wording:", w)
    print("total cards:", len(ids))
    return 1 if (bad or wp) and "--check" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
