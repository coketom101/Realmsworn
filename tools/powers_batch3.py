"""Adventure powers batch 3, base game (overhaul Phase 2, 2026-12-06).

Writes content/base/powers/adventure_powers3.json (all "universal": true, so every adventure offers them), the icon
looks in tools/art/power_looks3.json, and rewrites the dull legendaries of batches 1 and 2 by id (REWRITES below).
Pack powers live in tools/powers_batch3_packs.py. Groups here:
  * subtype powers, one per unit subtype (content/base/subtypes.json); offered once the deck holds that subtype
  * keyword givers and twists (op keyword_rule) for base keywords that had no power
  * run-shaping powers (shop prices, healer healing, reward choices, reward gold, elite and boss pay)
  * combo chains: a follow-up that needs an older power
  * game-breaking legendaries ("boss_offer": offered mostly after boss and Nightmare fights)
Re-run after changing this script (it rewrites its own files; the rewrites edit the older JSON files in place).
Then run tools/uncap_pass.py --check and tools/card_wording.py --check.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import *  # noqa: E402,F401,F403

B = Batch("base:", "content/base/powers/adventure_powers3.json")
add = B.add

# =====================================================================================================================
# SUBTYPE POWERS (27): one per subtype. Each needs 3 cards of that subtype in the deck (or the token maker).
# =====================================================================================================================
def sub_req(s, n=3):
    return {"requires": [deck(s, n)], "synergy": {"deck": s, "at_least": 5, "times": 2}}

add("bloodsworn_pact", "Bloodsworn Pact", "rare", "bloodsworn", ["bulwark", "assault"],
    "When a Bloodsworn ally survives damage, grant it +2|+0.",
    [ab("ally_survives_damage", [perm("event_unit", 2, 0, with_subtype="bloodsworn")])],
    "a dagger laid across an open palm, a thin red oath-line glowing across the skin", **sub_req("bloodsworn"))
add("pit_roar", "Arena Roar", "rare", "gladiator", ["assault", "removal"],
    "When a Gladiator ally kills a unit, grant it +1|+1 and heal your Nexus 2.",
    [ab("ally_kills", [perm("event_unit", 1, 1, with_subtype="gladiator"), heal("own_nexus", 2)], [{"type": "event_unit_subtype", "subtype": "gladiator"}])],
    "a dented arena helm on bloody sand, a laurel of iron thorns around it", **sub_req("gladiator"))
add("drill_sergeant", "Drill Whistle", "common", "soldier", ["swarm", "empower"],
    "When you summon a Soldier, grant your Soldiers +1|+0.",
    [ab("ally_summoned", [perm("all_allies", 1, 0, with_subtype="soldier")], [sub_is("soldier")])],
    "a brass drill whistle hanging from a braided cord over a row of polished spearheads", **sub_req("soldier"))
add("lance_and_pennant", "Lance and Pennant", "rare", "knight", ["assault", "bulwark"],
    "When you summon a Knight, grant it Challenger. When a Knight attacks, grant it +1|+1 this round.",
    [ab("ally_summoned", [kw("event_unit", "challenger", with_subtype="knight")]),
     ab("ally_attacks", [temp("event_unit", 1, 1, with_subtype="knight")])],
    "a knight's lance with a long swallow-tailed pennant snapping in the wind", **sub_req("knight"))
add("hoarfrost_kin", "Hoarfrost Kin", "rare", "rimeborn", ["lockdown"],
    "When you summon a Rimeborn, Frostbite the strongest enemy.",
    [ab("ally_summoned", [op("frostbite", target="strongest_enemy")], [sub_is("rimeborn")])],
    "a jagged crown of blue ice resting on a snowdrift, frost creeping out from it", **sub_req("rimeborn"))
add("earthshaker_stride", "Earthshaker Stride", "epic", "giant", ["giants", "removal"],
    "When you summon a Giant, deal 2 to all enemies.",
    [ab("ally_summoned", [dmg("all_enemies", 2)], [sub_is("giant")])],
    "a colossal stone footprint cracking a frozen plain, shards flung outward", **sub_req("giant", 2))
add("spare_cogs", "Spare Cogs", "common", "construct", ["swarm", "death"],
    "When a Construct ally dies, grant your Constructs +1|+1.",
    [ab("ally_dies", [perm("all_allies", 1, 1, with_subtype="construct")], [sub_is("construct")])],
    "a heap of brass cogs and springs spilling from a cracked clockwork chest", **sub_req("construct"))
add("patent_office", "Patent Office", "rare", "inventor", ["engine", "giants"],
    "When you summon an Inventor, the costliest card in your hand costs 1 less.",
    [ab("ally_summoned", [op("reduce_cost", cards="costliest_hand_card", amount=1)], [sub_is("inventor")])],
    "a rolled blueprint sealed with a brass gear-shaped wax seal, ink diagrams glowing", **sub_req("inventor"))
add("smithy_bellows", "Smithy Bellows", "rare", "smith", ["equipment", "empower"],
    "When you summon a Smith, Forge your strongest ally 1.",
    [ab("ally_summoned", [op("forge", target="strongest_ally", amount=1)], [sub_is("smith")])],
    "a leather forge bellows breathing white-hot sparks onto an anvil", **sub_req("smith"))
add("living_ember", "Living Ember", "common", "elemental", ["empower", "assault"],
    "When you summon an Elemental, give it 2 Ember.",
    [ab("ally_summoned", [stacks("event_unit", "ember", 2)], [sub_is("elemental")])],
    "a fist-sized ember with a tiny flickering face of flame inside it", **sub_req("elemental"))
add("restless_marsh", "Restless Marsh", "rare", "wraith", ["death", "removal"],
    "When a Wraith ally dies, deal 1 to the weakest enemy and the enemy Nexus.",
    [ab("ally_dies", [dmg("weakest_enemy", 1), dmg("enemy_nexus", 1)], [sub_is("wraith")])],
    "a pale marsh light drifting over black water between drowned grave posts", **sub_req("wraith"))
add("coven_circle", "Coven Circle", "rare", "witch", ["lockdown", "removal"],
    "When you summon a Witch, give the strongest enemy 1 Wither.",
    [ab("ally_summoned", [stacks("strongest_enemy", "wither", 1)], [sub_is("witch")])],
    "a ring of crooked candles around a bubbling iron cauldron, green smoke rising", **sub_req("witch"))
add("plunder_share", "Plunder Share", "common", "pirate", ["thievery", "assault"],
    "When a Pirate ally strikes the enemy Nexus, grant it +1|+0 and gain 2 gold (paid if you win).",
    [ab("ally_strikes_nexus", [perm("event_unit", 1, 0, with_subtype="pirate"), op("gain_gold", amount=2)], [sub_is("pirate")])],
    "an open sea chest of tarnished doubloons with a cutlass stuck in the lid", **sub_req("pirate"))
add("sunken_hymn", "Sunken Hymn", "rare", "deepkin", ["discard", "giants"],
    "Round Start: If your deck has 15 or fewer cards, grant your Deepkin +1|+1.",
    [ab("round_start", [perm("all_allies", 1, 1, with_subtype="deepkin")], [cmp(count("deck"), "<=", 15)])],
    "a barnacled conch shell glowing from within, kelp drifting around it in dark water", **sub_req("deepkin"))
add("still_water_form", "Still Water Form", "rare", "monk", ["spells", "empower"],
    "When you cast a spell, grant your Monks +1|+1 this round.",
    [ab("spell_cast", [temp("all_allies", 1, 1, with_subtype="monk")], [cmp({"subtype_count": "monk"}, ">=", 1)])],
    "a calm pool reflecting a single floating prayer bead, ripples frozen in place", **sub_req("monk"))
add("star_chart", "Stargazer's Map", "epic", "celestial", ["engine", "empower"],
    "When you summon a Celestial, grant it +1|+1 and Foresee 2.",
    [ab("ally_summoned", [perm("event_unit", 1, 1, with_subtype="celestial"), op("foresee", amount=2)], [sub_is("celestial")])],
    "an unrolled star chart of deep blue vellum with constellations shining gold", **sub_req("celestial"))
add("thistle_tide", "Thistle Tide", "common", "thistling", ["swarm"],
    "Round End: If you have 3 or more Thistlings, summon a Thistling.",
    [ab("round_end", [summon("base:thistling")], [cmp({"subtype_count": "thistling"}, ">=", 3)])],
    "a spiky thistle head bursting with tiny glowing seeds riding the wind", requires=[deck("base:thistling", 2)],
    synergy={"deck": "thistling", "at_least": 4, "times": 2})
add("rootbed_rite", "Rootbed Rite", "rare", "treant", ["empower", "bulwark"],
    "When you summon a Treant, give it 2 Bloom.",
    [ab("ally_summoned", [stacks("event_unit", "bloom", 2)], [sub_is("treant")])],
    "a gnarled root ball glowing with green sap, a sapling sprouting from its crown", **sub_req("treant"))
add("pack_instinct", "Pack Instinct", "common", "beast", ["swarm", "empower"],
    "When you summon a Beast, grant it +1|+1 for each other Beast you have.",
    [ab("ally_summoned", [perm("event_unit", {"sub": [{"subtype_count": "beast"}, 1]}, {"sub": [{"subtype_count": "beast"}, 1]},
                              with_subtype="beast")])],
    "three wolf claw marks raked across a mossy standing stone", **sub_req("beast"))
add("drake_hoard", "Drake Hoard", "epic", "drake", ["giants", "removal"],
    "When you summon a Drake, grant it Overwhelm and deal 2 to the weakest enemy.",
    [ab("ally_summoned", [kw("event_unit", "overwhelm", with_subtype="drake"), dmg("weakest_enemy", 2)], [sub_is("drake")])],
    "a mound of gold coins with a smouldering dragon egg nested on top", **sub_req("drake", 2))
add("shrine_bells", "Shrine Bells", "rare", "acolyte", ["healing", "empower"],
    "When you summon an Acolyte, heal your Nexus 2 and grant your champions +1|+0.",
    [ab("ally_summoned", [heal("own_nexus", 2), perm("ally_champions", 1, 0)], [sub_is("acolyte")])],
    "a cluster of bronze shrine bells on a red cord, chiming with soft light", **sub_req("acolyte"))
add("apprentice_circle", "Apprentice Circle", "epic", "mage", ["spells", "removal"],
    "When you cast a spell, deal 1 to the strongest enemy for each Mage you have.",
    [ab("spell_cast", [dmg("strongest_enemy", {"subtype_count": "mage"})], [cmp({"subtype_count": "mage"}, ">=", 1)])],
    "a chalk circle of runes on a stone floor with three floating spellbooks", **sub_req("mage"))
add("plague_tide", "Plague Tide", "common", "vermin", ["swarm", "lockdown"],
    "When a Vermin ally dies, give a random enemy 1 Wither.",
    [ab("ally_dies", [stacks("random_enemy", "wither", 1)], [sub_is("vermin")])],
    "a cracked clay jar spilling dark beetles and a green plague mist", **sub_req("vermin"))
add("trackers_mark", "Tracker's Mark", "rare", "hunter", ["removal", "assault"],
    "When you summon a Hunter, deal 1 to the weakest enemy and give it Vulnerable this round.",
    [ab("ally_summoned", [dmg("weakest_enemy", 1), kw("weakest_enemy", "vulnerable", "round")], [sub_is("hunter")])],
    "an arrow with red fletching pinned through a hunting map", **sub_req("hunter"))
add("clutch_mother", "Clutch Mother", "rare", "broodling", ["swarm", "death"],
    "When you summon a Broodling, grant it +1|+1.",
    [ab("ally_summoned", [perm("event_unit", 1, 1, with_subtype="broodling")])],
    "a cluster of leathery eggs in a warm nest of moss, one hatching", requires=[deck("brood", 2)],
    synergy={"deck": "brood", "at_least": 4, "times": 2})
add("feast_table", "Feast Table", "rare", "morsel", ["death", "empower"],
    "When a Morsel ally dies, grant your champions +1|+1.",
    [ab("ally_dies", [perm("ally_champions", 1, 1)], [sub_is("morsel")])],
    "a long banquet table laden with tiny pies and a single carving knife", requires=[deck("base:morsel", 1)])
add("dancing_steel", "Dancing Steel", "rare", "blade", ["assault"],
    "When you summon a Blade, grant it +1|+0.",
    [ab("ally_summoned", [perm("event_unit", 1, 0, with_subtype="blade")])],
    "a ring of floating spectral swords spinning around a point of light", requires=[deck("volley", 2)],
    synergy={"deck": "volley", "at_least": 4, "times": 2})

# =====================================================================================================================
# KEYWORD GIVERS AND TWISTS (20) for base keywords that had none. Twists use op keyword_rule at Game Start.
# =====================================================================================================================
add("exposed_weakness", "Exposed Weakness", "rare", "vulnerable", ["removal", "assault"],
    "Vulnerable enemies take 1 more damage. Round Start: Give the strongest enemy Vulnerable this round.",
    [ab("game_start", [rule("vulnerable", "damage", 1, "enemies")]),
     ab("round_start", [kw("strongest_enemy", "vulnerable", "round")])],
    "a cracked shield with a glowing red fault line running through its centre")
add("hair_trigger", "Hair Trigger", "common", "quick_attack", ["assault"],
    "When you summon an ally with 2 or less Power, grant it Quick Attack.",
    [ab("ally_summoned", [kw("event_unit", "quick_attack")], [cmp(stat("power"), "<=", 2)])],
    "a crossbow with its trigger already pulled, a bolt frozen just leaving the string")
add("twinned_fangs", "Twinned Fangs", "epic", "double_attack", ["assault", "empower"],
    "Round Start: Grant your strongest ally Double Attack this round.",
    [ab("round_start", [kw("strongest_ally", "double_attack", "round")])],
    "two curved fangs crossed like daggers over a blood-red moon")
add("verdant_pulse", "Verdant Pulse", "rare", "regeneration", ["healing", "bulwark"],
    "When you summon an ally with 5 or more Health, grant it Regeneration. Regeneration allies grow +1|+0 each Round End.",
    [ab("game_start", [rule("regeneration", "grow", 1)]),
     ab("ally_summoned", [kw("event_unit", "regeneration")], [cmp(stat("health"), ">=", 5)])],
    "a beating green heart of woven vines pulsing with sap-light")
add("rune_lattice", "Rune Lattice", "common", "spellshield", ["bulwark"],
    "When you summon a champion, grant it SpellShield.",
    [ab("ally_summoned", [kw("event_unit", "spellshield")], [is_champ()])],
    "a lattice of floating blue runes forming a dome over an empty pedestal")
add("hammerfall", "Falling Hammer", "rare", "impact", ["assault", "giants"],
    "Impact deals 1 more. When you summon an ally with 4 or more Power, grant it Impact.",
    [ab("game_start", [rule("impact", "damage", 1)]),
     ab("ally_summoned", [kw("event_unit", "impact")], [cmp(stat("power"), ">=", 4)])],
    "a huge war hammer slammed into cracked stone, a shockwave ring around it")
add("creeping_rot", "Creeping Rot", "epic", "corrupted", ["lockdown", "removal"],
    "Corrupted enemies take 1 more each Round Start. Round Start: Corrupt the strongest enemy.",
    [ab("game_start", [rule("corrupted", "damage", 1, "enemies")]),
     ab("round_start", [kw("strongest_enemy", "corrupted")])],
    "a black rose oozing violet rot, its petals curling into ash")
add("bulwark_doctrine", "Bulwark Doctrine", "rare", "formidable", ["bulwark"],
    "When you summon an ally with more Health than Power, grant it Formidable.",
    [ab("ally_summoned", [kw("event_unit", "formidable")], [cmp(stat("health"), ">", stat("power"))])],
    "a tower shield planted in the ground with a heavy iron book chained to it")
add("mountains_blood", "Mountain's Blood", "epic", "titanic", ["giants"],
    "When you summon an ally that costs 6 or more, grant it Titanic and +2|+2.",
    [ab("ally_summoned", [kw("event_unit", "titanic"), perm("event_unit", 2, 2)], [cmp(stat("cost"), ">=", 6)])],
    "a vein of molten gold running through a split mountain boulder")
add("swagger", "Swagger", "common", "brash", ["assault"],
    "When you summon an ally with Brash, grant it +2|+0. Round Start: Grant your strongest ally Brash this round.",
    [ab("ally_summoned", [perm("event_unit", 2, 0)], [has_kw("brash")]),
     ab("round_start", [kw("strongest_ally", "brash", "round")])],
    "a feathered duelling hat tipped at a jaunty angle over a gleaming rapier")
add("grave_refusal", "Grave Refusal", "epic", "deathless", ["death", "bulwark"],
    "When you summon a champion, grant it Deathless. When an ally refuses death, grant it +2|+2.",
    [ab("ally_summoned", [kw("event_unit", "deathless")], [is_champ()]),
     ab("ally_refuses_death", [perm("event_unit", 2, 2)])],
    "a hand bursting out of a grave mound clutching a burning candle")
add("lingering_wisps", "Lingering Wisps", "epic", "ephemeral", ["death", "swarm"],
    "Your Ephemeral allies have +2|+0. Round Start: Summon a Wisp.",
    [ab("game_start", [rule("ephemeral", "power", 2)]), ab("round_start", [summon("base:wisp")])],
    "a lantern full of pale drifting wisps leaking through its cracked glass")
add("dusk_pact", "Dusk Pact", "rare", "gloom", ["death", "assault"],
    "Gloom works at 15 Nexus or less, and Gloom allies get +1|+0 more.",
    [ab("game_start", [rule("gloom", "threshold", 5), rule("gloom", "power", 1)])],
    "a sundial whose shadow is pooling into a black puddle at dusk",
    requires=[deck("gloom", 2)])
add("tinkers_rush", "Tinker's Rush", "rare", "augment", ["engine", "empower"],
    "Round Start: Create a Fleeting Spark. When you create a card, grant your Augment allies +0|+1.",
    [ab("round_start", [create("base:spark", fleeting=True)]),
     ab("card_created", [perm("all_allies", 0, 1, with_keyword="augment")])],
    "a tinker's toolbelt of tiny glowing screwdrivers and spark plugs", requires=[deck("augment", 2)])
add("briar_hauberk", "Briar Hauberk", "rare", "thorns", ["bulwark"],
    "Each time an ally gains Thorns, it gains 1 more. Round Start: Give your weakest ally 1 Thorns.",
    [ab("game_start", [rule("thorns", "stacks", 1)]), ab("round_start", [stacks("weakest_ally", "thorns", 1)])],
    "a coat of mail woven from thorny briars, beads of red sap on the spikes")
add("blight_bloom", "Blight Bloom", "epic", "wither", ["lockdown", "removal"],
    "Withered enemies lose 1 more each Round Start. When an enemy dies, give a random enemy 1 Wither.",
    [ab("game_start", [rule("wither", "amount", 1, "enemies")]), ab("enemy_dies", [stacks("random_enemy", "wither", 1)])],
    "a grey flower blooming from cracked earth, everything around it withering")
add("forge_breath", "Forge Breath", "rare", "ember", ["empower", "assault"],
    "Each time an ally gains Ember, it gains 1 more. When you summon an ally that costs 3 or more, give it 1 Ember.",
    [ab("game_start", [rule("ember", "stacks", 1)]),
     ab("ally_summoned", [stacks("event_unit", "ember", 1)], [cmp(stat("cost"), ">=", 3)])],
    "a dragon-mouthed brazier exhaling a stream of glowing embers")
add("bloodhound_frenzy", "Bloodhound Frenzy", "rare", "fury", ["assault", "removal"],
    "Fury allies gain +1|+1 more when they kill. When an ally kills a unit, grant it Fury.",
    [ab("game_start", [rule("fury", "power", 1), rule("fury", "health", 1)]), ab("ally_kills", [kw("event_unit", "fury")])],
    "a spiked hound collar dripping red, a broken chain hanging from it")
add("sanguine_font", "Sanguine Font", "rare", "lifesteal", ["healing"],
    "Lifesteal heals your Nexus 1 more. When you summon a champion, grant it Lifesteal.",
    [ab("game_start", [rule("lifesteal", "extra", 1)]), ab("ally_summoned", [kw("event_unit", "lifesteal")], [is_champ()])],
    "a stone font brimming with glowing crimson water, a silver chalice beside it")
add("gleaming_aegis", "Gleaming Aegis", "rare", "barrier", ["bulwark", "empower"],
    "Allies with Barrier have +2|+0. Round Start: Grant your weakest ally Barrier this round.",
    [ab("game_start", [rule("barrier", "power", 2)]), ab("round_start", [kw("weakest_ally", "barrier", "round")])],
    "a round golden shield ringed with a bubble of shimmering light")
add("bitter_cold", "Bitter Cold", "rare", "frostbite", ["lockdown", "removal"],
    "When you Frostbite or Stun an enemy, deal 1 to it.",
    [ab("game_start", [rule("frostbite", "damage", 1, "enemies"), rule("stun", "damage", 1, "enemies")])],
    "an icicle dagger with a blue gem pommel, frost spreading from the blade",
    synergy={"deck": "frostbite", "at_least": 2, "times": 2})

# =====================================================================================================================
# RUN-SHAPING (20): gold, rerolls, revives, shops, healers, choices, elite and boss pay.
# =====================================================================================================================
add("hagglers_ledger", "Haggler's Ledger", "common", "economy", ["engine"],
    "Shop prices are 10% lower.", [], "a merchant's ledger with prices crossed out in red ink",
    run={"price_percent": -10}, stack=2)
add("merchants_seal", "Merchant's Seal", "rare", "economy", ["engine"],
    "Shop prices are 20% lower.", [], "a heavy guild signet ring stamped into a blob of golden wax",
    run={"price_percent": -20})
add("wide_roads", "Wide Roads", "epic", "economy", ["engine"],
    "Rewards that let you choose show 1 more option.", [],
    "a signpost at a crossroads with four glowing arrows pointing different ways", run={"reward_options": 1})
add("field_surgeon", "Field Surgeon", "common", "economy", ["healing"],
    "Healers heal 50% more.", [], "a leather surgeon's roll of shining tools and fresh bandages",
    run={"heal_percent": 50})
add("bounty_board", "Bounty Board", "rare", "economy", ["removal"],
    "Gold rewards give 25% more.", [], "a wooden board pinned with wanted posters and a purse of coins",
    run={"gold_percent": 25})
add("trophy_tally", "Elite Tally", "common", "economy", ["assault"],
    "After you win an elite fight, gain 30 gold and a reroll.", [],
    "a notched hunting stick with trophy teeth tied to it", after_elite={"gold": 30, "rerolls": 1}, stack=2)
add("trophy_wall", "Trophy Hall", "rare", "economy", ["bulwark"],
    "After you win a boss fight, gain 5 max Nexus health and heal 5.", [],
    "a mounted beast skull over a stone hearth with hanging banners", after_boss={"max_nexus": 5, "heal": 5})
add("spare_lifeline", "Spare Lifeline", "rare", "economy", ["death"],
    "When you take this, gain a revive.", [], "a feather drifting upward out of a cold brazier, rekindling a flame",
    on_gain={"revives": 1})
add("loaded_dice", "Weighted Bones", "common", "economy", ["engine"],
    "When you take this, gain 3 rerolls.", [], "three bone dice all landing on the same glowing face",
    on_gain={"rerolls": 3})
add("pilgrims_flask", "Pilgrim's Flask", "common", "economy", ["healing"],
    "After each battle you win, heal 3.", [], "a dented pilgrim's water flask with a shell charm on its cord",
    after_win={"heal": 3}, stack=2)
add("loan_shark", "Loan Shark", "rare", "economy", ["thievery"],
    "When you take this, gain 120 gold. Shop prices are 15% higher.", [],
    "a stack of gold coins clamped in the jaws of a brass shark-head clip", on_gain={"gold": 120},
    run={"price_percent": 15})
add("treasure_map", "Treasure Map", "rare", "economy", ["thievery"],
    "After you win an elite fight, gain 50 gold.", [], "a torn treasure map with a red X burned through it",
    after_elite={"gold": 50})
add("lucky_coin", "Lucky Coin", "epic", "economy", ["engine"],
    "After each battle you win, gain a reroll.", [], "a gold coin spinning on its edge, a four-leaf clover stamped on it",
    after_win={"rerolls": 1})
add("kings_ransom", "King's Ransom", "epic", "economy", ["thievery"],
    "After you win a boss fight, gain 100 gold and 2 rerolls.", [],
    "an overflowing iron-bound chest with a crown resting on the coins", after_boss={"gold": 100, "rerolls": 2})
add("hearthstone_ring", "Hearthstone Ring", "common", "economy", ["healing"],
    "When you take this, gain 6 max Nexus health. Healers heal 25% more.", [],
    "a ring set with a warm glowing stone like a tiny hearth fire", on_gain={"max_nexus": 6, "heal": 6},
    run={"heal_percent": 25})
add("war_chest", "Campaign Chest", "rare", "economy", ["assault"],
    "After each battle you win, gain 12 gold.", [], "a small iron war chest with a sword-shaped lock",
    after_win={"gold": 12}, stack=2)
add("battlefield_salvage", "Battlefield Salvage", "common", "economy", ["bulwark"],
    "After you win an elite fight, heal 6 and gain 2 max Nexus health.", [],
    "a pile of dented shields and helmets with a healing herb growing through them",
    after_elite={"heal": 6, "max_nexus": 2})
add("guild_charter", "Guild Charter", "epic", "economy", ["engine"],
    "Shop prices are 15% lower and gold rewards give 15% more.", [],
    "a guild charter scroll with dangling ribbon seals of every trade", run={"price_percent": -15, "gold_percent": 15})
add("iron_rations", "Hardtack Tin", "rare", "economy", ["bulwark"],
    "After you win a boss fight, gain a revive.", [], "a tin of hard tack biscuits tied with a soldier's ribbon",
    after_boss={"revives": 1})
add("gold_teeth", "Gold Teeth", "common", "economy", ["removal"],
    "When an enemy dies, gain 1 gold (paid if you win).",
    [ab("enemy_dies", [op("gain_gold", amount=1)])], "a jar of gold teeth rattling on a shelf")

# =====================================================================================================================
# COMBO CHAINS (8): a follow-up offered only once you hold the power it builds on.
# =====================================================================================================================
add("heavy_purse", "Heavy Purse", "rare", "economy", ["engine"],
    "After each battle you win, gain 10 gold. Gold rewards give 15% more. (Needs Coin Purse.)", [],
    "a bulging purse so full of gold its drawstring has snapped", requires=[{"power": "base:power_coin_purse"}],
    after_win={"gold": 10}, run={"gold_percent": 15})
add("wildfire", "Grassfire", "rare", "ember", ["empower", "assault"],
    "Round Start: Give all allies 1 Ember. (Needs Tinderbox.)",
    [ab("round_start", [stacks("all_allies", "ember", 1)])],
    "a grass fire racing across a plain, a line of embers leaping ahead of it",
    requires=[{"power": "base:power_tinderbox"}])
add("overgrown_garden", "Overgrown Garden", "rare", "bloom", ["empower", "swarm"],
    "Round Start: Give your weakest ally 1 Bloom. (Needs Seed Packet.)",
    [ab("round_start", [stacks("weakest_ally", "bloom", 1)])],
    "a walled garden bursting with flowers growing over the wall", requires=[{"power": "base:power_seed_packet"}])
add("glacier_heart", "Glacier Heart", "epic", "frostbite", ["lockdown", "empower"],
    "When you Frostbite an enemy, grant your weakest ally +1|+1. (Needs Rime Breath.)",
    [ab("enemy_frostbitten", [perm("weakest_ally", 1, 1)])],
    "a heart carved of glacier ice with a slow blue pulse", requires=[{"power": "base:power_rime_breath"}])
add("war_parade", "War Parade", "rare", "swarm", ["swarm", "assault"],
    "When you summon an ally that costs 1 or less, grant all allies +1|+0 this round. (Needs Little Drums.)",
    [ab("ally_summoned", [temp("all_allies", 1, 0)], [cmp(stat("cost"), "<=", 1)])],
    "a row of tiny war drums decorated with ribbons and bells", requires=[{"power": "base:power_little_drums"}])
add("illuminated_codex", "Illuminated Codex", "epic", "spells", ["spells", "empower"],
    "When you cast a spell, grant all allies +1|+0 this round. (Needs Wet Ink.)",
    [ab("spell_cast", [temp("all_allies", 1, 0)])],
    "an illuminated manuscript whose painted letters glow and lift off the page",
    requires=[{"power": "base:power_wet_ink"}])
add("grand_tourney", "Grand Tourney", "epic", "challenger", ["assault", "removal"],
    "When an ally with Challenger attacks, grant it +2|+0 and Barrier this round. (Needs Thrown Gauntlet.)",
    [ab("ally_attacks", [temp("event_unit", 2, 0), kw("event_unit", "barrier", "round")], [has_kw("challenger")])],
    "a tournament pavilion flag over two crossed lances", requires=[{"power": "base:power_thrown_gauntlet"}])
add("apothecary", "Apothecary", "rare", "heal", ["healing", "empower"],
    "When you heal an ally, grant it +1|+0. (Needs Herb Satchel.)",
    [ab("you_heal", [perm("event_unit", 1, 0)])],
    "an apothecary shelf of glowing tinctures and dried herbs", requires=[{"power": "base:power_herb_satchel"}])

# =====================================================================================================================
# GAME-BREAKING LEGENDARIES (14): offered mostly after boss and Nightmare fights.
# =====================================================================================================================
add("undying_ember", "Undying Ember", "legendary", "defence", ["healing", "bulwark"],
    "When your Nexus first falls to half health, heal it 15 and Stun all enemies.",
    [ab("nexus_half", [heal("own_nexus", 15), op("stun", target="all_enemies")])],
    "a phoenix feather burning in a glass reliquary, flames that never go out")
add("crown_of_edges", "Crown of Edges", "legendary", "keywords", ["assault", "bulwark"],
    "Your Impact, Tough, Lifesteal, Fury, Barrier and Overwhelm are each two steps stronger.",
    [ab("game_start", [rule("impact", "damage", 2), rule("tough", "amount", 2), rule("lifesteal", "extra", 2),
                       rule("fury", "power", 2), rule("fury", "health", 2), rule("barrier", "power", 4),
                       rule("overwhelm", "extra", 4)])],
    "a crown of six different blades, each glowing a different colour")
add("echoing_choir", "Echoing Choir", "legendary", "spells", ["spells", "engine"],
    "When you cast a spell, create a copy of it in hand that costs 1 less. Once per round.",
    [ab("spell_cast", [op("copy_to_hand", count=1, amount=1)], restriction=once_round())],
    "a choir of floating golden bells ringing the same note in echoes")
add("mana_wellspring", "Mana Wellspring", "legendary", "ramp", ["giants", "spells"],
    "Round Start: Refill 2 mana and gain 1 spell mana.",
    [ab("round_start", [op("refill_mana", amount=2), op("gain_spell_mana", amount=1)])],
    "a stone spring overflowing with glowing blue mana water")
add("thousand_banners", "Thousand Banners", "legendary", "swarm", ["swarm", "empower"],
    "Round Start: Summon a Legion Soldier and grant your allies +1|+0 this round.",
    [ab("round_start", [summon("base:legion_soldier"), temp("all_allies", 1, 0)])],
    "a forest of war banners stretching to the horizon under a red sky")
add("sundial_of_ruin", "Sundial of Ruin", "legendary", "aggro", ["assault", "removal"],
    "Round Start: Deal damage to the enemy Nexus equal to the round number.",
    [ab("round_start", [dmg("enemy_nexus", {"round": True})])],
    "a black sundial whose shadow is a blade pointing at a burning city")
add("sovereigns_decree", "Sovereign's Decree", "legendary", "lockdown", ["lockdown"],
    "Round Start: Stun the strongest enemy and Frostbite the weakest.",
    [ab("round_start", [op("stun", target="strongest_enemy"), op("frostbite", target="weakest_enemy")])],
    "a royal decree scroll sealed with a crown, chains of light wrapping it")
add("gilded_ascension", "Gilded Ascension", "legendary", "champion", ["empower", "engine"],
    "When your champion levels up, grant all allies +3|+3 and draw 2. Once per round.",
    [ab("champion_levels_up", [perm("all_allies", 3, 3), draw(2)], restriction=once_round())],
    "a golden stairway of light climbing into the clouds, a crown at the top")
add("endless_horde", "Endless Horde", "legendary", "death", ["death", "swarm"],
    "When an ally that isn't a Wisp dies, summon a Wisp and grant your strongest ally +1|+1.",
    [ab("ally_dies", [summon("base:wisp"), perm("strongest_ally", 1, 1)], [not_(card_is("base:wisp"))])],
    "a graveyard gate swinging open with countless pale wisps pouring through")
add("colossus_engine", "Colossus Engine", "legendary", "ramp", ["giants"],
    "Round Start: Units in your hand cost 1 less.",
    [ab("round_start", [op("reduce_cost", cards="hand_units", amount=1)])],
    "a giant brass engine heart with pistons the size of towers")
add("hundred_blade_storm", "Hundred-Blade Storm", "legendary", "removal", ["removal", "assault"],
    "Round Start: Deal 1 to all enemies. When an enemy dies, deal 1 to the enemy Nexus.",
    [ab("round_start", [dmg("all_enemies", 1)]), ab("enemy_dies", [dmg("enemy_nexus", 1)])],
    "a whirlwind of a hundred swords spinning in a storm cloud")
add("pantheon_gate", "Pantheon Gate", "legendary", "champion", ["empower", "bulwark"],
    "When you summon a champion, grant all allies +2|+2 and Barrier this round.",
    [ab("ally_summoned", [perm("all_allies", 2, 2), kw("all_allies", "barrier", "round")], [is_champ()])],
    "a towering temple gate with statues of heroes on either side, light pouring out")
add("infinite_library", "Infinite Library", "legendary", "draw", ["engine", "spells"],
    "Round Start: Draw 1. The newest card in your hand costs 2 less.",
    [ab("round_start", [draw(1), op("reduce_cost", cards="newest_hand_card", amount=2)])],
    "endless spiral shelves of glowing books twisting up into darkness")
add("blood_moon_pact", "Blood Moon Pact", "legendary", "self_damage", ["bulwark", "assault"],
    "When an ally survives damage, grant it +2|+2.",
    [ab("ally_survives_damage", [perm("event_unit", 2, 2)])],
    "a crimson moon reflected in a goblet of dark wine, a knife beside it")

# =====================================================================================================================
# REWRITES of dull legendaries from batches 1 and 2 (same id and name, new text and abilities, boss_offer).
# =====================================================================================================================
REWRITES = {
    "base:power_star_well": {
        "text": "Game Start: Gain 2 mana gems. Round Start: Gain 1 spell mana.",
        "abilities": [ab("game_start", [op("gain_gem", amount=2)]), ab("round_start", [op("gain_spell_mana", amount=1)])],
        "synergies": [SYN["giants"], SYN["spells"]]},
    "base:power_champions_ascent": {
        "text": "Round Start: Grant your champions +2|+2 and Barrier this round.",
        "abilities": [ab("round_start", [perm("ally_champions", 2, 2), kw("ally_champions", "barrier", "round")])],
        "synergies": [SYN["empower"], SYN["bulwark"]]},
    "base:power_titans_stride": {
        "text": "Your champions enter with +3|+3 and Overwhelm. When a champion attacks, grant all allies +2|+0 this round.",
        "abilities": [ab("ally_summoned", [perm("event_unit", 3, 3), kw("event_unit", "overwhelm")], [is_champ()]),
                      ab("ally_attacks", [temp("all_allies", 2, 0)], [is_champ()])],
        "synergies": [SYN["giants"], SYN["assault"]]},
    "base:power_library_of_ages": {
        "text": "Round Start: Spells in your hand cost 1 less, and create a Fleeting Spark.",
        "abilities": [ab("round_start", [op("reduce_cost", cards="hand_spells", amount=1), create("base:spark", fleeting=True)])],
        "synergies": [SYN["spells"], SYN["engine"]]},
    "base:power_hive_mother": {
        "text": "When you summon an ally that isn't a Broodling, give it 1 Brood. When you summon a Broodling, grant it +1|+1.",
        "abilities": [ab("ally_summoned", [stacks("event_unit", "brood")], [not_(card_is("base:broodling"))]),
                      ab("ally_summoned", [perm("event_unit", 1, 1)], [card_is("base:broodling")])],
        "synergies": [SYN["swarm"], SYN["death"]]},
    "base:power_crown_of_conquest": {
        "text": "When an ally attacks, grant it +2|+1 this round. The first time an ally attacks each battle, Rally.",
        "abilities": [ab("ally_attacks", [temp("event_unit", 2, 1)]), ab("ally_attacks", [op("rally")], restriction=per_game(1))],
        "synergies": [SYN["assault"]]},
    "base:power_phoenix_ember": {
        "text": "When an allied champion dies, revive it and grant your champions +2|+2. Twice per battle.",
        "abilities": [ab("ally_dies", [op("revive", count=1), perm("ally_champions", 2, 2)], [{"type": "event_card_is_champion"}], per_game(2))],
        "synergies": [SYN["death"], SYN["empower"]]},
    # strong already: only marked as boss offers and tagged
    "base:power_everwinter": {"synergies": [SYN["lockdown"]]},
    "base:power_gravekeepers_lantern": {"synergies": [SYN["death"]]},
    "base:power_giants_footfall": {"synergies": [SYN["giants"]]},
    "base:power_endless_winter": {"synergies": [SYN["lockdown"], SYN["removal"]]},
    "base:power_blade_tempest": {"synergies": [SYN["assault"]]},
}
REWRITE_FILES = ["content/base/powers/adventure_powers_batch1.json", "content/base/powers/adventure_powers2.json"]


def apply_rewrites():
    done = set()
    for rel in REWRITE_FILES:
        path = os.path.join(ROOT, rel)
        d = json.load(open(path, encoding="utf-8"))
        changed = False
        for p in d["powers"]:
            if p["id"] in REWRITES:
                new = dict(REWRITES[p["id"]])
                new["boss_offer"] = True
                for k, v in new.items():
                    if p.get(k) != v:
                        p[k] = v
                        changed = True
                done.add(p["id"])
        if changed:
            write_json(rel, d)
    missing = set(REWRITES) - done
    assert not missing, missing


def main():
    taken = existing_power_ids(B.out_path)
    clash = [p["id"] for p in B.powers if p["id"] in taken]
    assert not clash, clash
    n = B.write()
    apply_rewrites()
    looks_path = os.path.join(ROOT, "tools", "art", "power_looks3.json")
    looks = json.load(open(looks_path, encoding="utf-8")) if os.path.exists(looks_path) else {}
    looks.update(B.looks)
    write_json("tools/art/power_looks3.json", dict(sorted(looks.items())))
    by = {}
    for p in B.powers:
        by[p["rarity"]] = by.get(p["rarity"], 0) + 1
    print("base powers batch 3: %d %s, rewrites %d" % (n, by, len(REWRITES)))


if __name__ == "__main__":
    main()
