"""Champion support cards for the 27 Expansion 1 champions (gameplay overhaul Phase 2): four new cards each, built on
that champion's own engine words (Fortune, Graft, Outfit/Hone, Reflect, Masquerade, Knot, Gambit, Seasons, Volley,
Brood, Ember, Rivalry...). Original designs.

    python tools/support_cards_exp1.py     writes content/packs/expansion1/cards/support_overhaul1.json

Each card prints "support_of": <champion id> (AdventureRun._pool: only that champion's runs). Picture subjects go to
tools/art/overhaul_card_looks.json (low quality art). The JSON is the source of truth after tuning.
"""
import glob
import json
import os
import sys

from overhaul_cards import (Batch, CONTENT, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon,
                            temp, when, wording_problems)

B = Batch("expansion1", "support_overhaul1", general=False)
OTHER = cond("event_is_other")
REGIONS = {}
for f in glob.glob(os.path.join(CONTENT, "packs", "expansion1", "champions*.json")) + \
        glob.glob(os.path.join(CONTENT, "packs", "expansion1", "champions", "*.json")):
    for ch in json.load(open(f, encoding="utf-8")).get("champions", []):
        REGIONS[ch["id"]] = ch.get("region")


def ctr(name, n=1):
    return op("add_counter", counter=name, amount=n)


def champ(key, motif):
    cid = "expansion1:champ_" + key
    B.at(REGIONS[cid], support_of=cid, motif=motif)


# ---------------------------------------------------------------------------------------- Wynn (Fortune)
champ("wynn", "eye")
B.unit("dice_runner", "Dice Runner", 1, 2, 2, [],
       "When summoned: Add 2 Fortune.",
       [ab("on_summon", [ctr("fortune", 2)])], "common", ["bloodsworn"],
       "a quick-fingered runner rolling bone dice across a gambling table")
B.spell("lucky_throw", "Lucky Throw", 1, "burst", "Add 2 Fortune. Draw 1.",
        [ctr("fortune", 2), draw(1)], "common",
        "a pair of carved bone dice tumbling through the air, glowing red")
B.unit("house_banker", "House Banker", 3, 3, 4, [],
       "When you play a card, add 1 Fortune.",
       [ab("card_played", [ctr("fortune")], [OTHER])], "rare", ["bloodsworn"],
       "a smiling banker behind a counter piled with chips and bone tokens")
B.spell("all_in", "All In", 3, "slow", "Add 4 Fortune. Grant your allies +1|+1.",
        [ctr("fortune", 4), perm("all_allies", 1, 1)], "rare",
        "a gambler pushing a whole pile of chips into the centre of the table")

# ---------------------------------------------------------------------------------------- Corwen and Ilka (Guard, Hunt)
champ("twins", "banner")
B.unit("twinholt_squire", "Twinholt Squire", 2, 2, 4, [],
       "When I block: Grant me +0|+2 this round and add 1 Guard.",
       [ab("on_block", [temp("self", 0, 2), ctr("guard")])], "common", ["knight"],
       "a young squire with a half-gold half-silver shield bracing behind it")
B.unit("hunt_tracker", "Hunt Tracker", 2, 3, 2, ["quick_attack"],
       "When I kill a unit, add 1 Hunt.",
       [ab("on_kill", [ctr("hunt")])], "common", ["hunter"],
       "a ranger with twin daggers crouching over tracks in the forest mud")
B.spell("two_as_one", "Two as One", 2, "fast", "Grant an ally +3|+3 this round. Add 1 Guard and 1 Hunt.",
        [temp("chosen", 3, 3), ctr("guard"), ctr("hunt")], "common",
        "a knight and a ranger back to back, shield and bow raised together", target="ally_unit")
B.unit("crown_warden", "Crown Warden", 4, 4, 5, ["tough"],
       "When an ally blocks, grant it +1|+0.",
       [ab("ally_blocks", [perm("event_unit", 1, 0)])], "rare", ["knight"],
       "a warden holding half a broken crown above a line of shields")

# ---------------------------------------------------------------------------------------- Orrin (sigils)
champ("orrin", "spiral")
B.unit("sigil_painter", "Sigil Painter", 2, 2, 3, [],
       "When summoned: Create a Wet Ink in hand.",
       [ab("on_summon", [create("expansion1:wet_ink")])], "common", ["mage"],
       "an apprentice painting a glowing sigil on a stone door")
B.spell("ink_spill", "Ink Spill", 1, "burst", "Create two Wet Inks in hand.",
        [create("expansion1:wet_ink", 2)], "common",
        "a pot of glowing ink spilling across a parchment and forming runes")
B.unit("doorward", "Doorward", 4, 4, 5, [],
       "When summoned: Summon an Ink Shade. Create a Wet Ink in hand.",
       [ab("on_summon", [summon("expansion1:ink_shade"), create("expansion1:wet_ink")])], "rare", ["mage"],
       "a hooded guardian standing before a great door covered in seven glowing sigils")
B.spell("inkblot_bolt", "Inkblot Bolt", 2, "fast", "Deal 2 to an enemy or the enemy Nexus. Create a Wet Ink in hand.",
        [dmg("chosen", 2), create("expansion1:wet_ink")], "common",
        "a bolt of black ink fired from a quill like an arrow", target="enemy_unit", kw=["siege"])

# ---------------------------------------------------------------------------------------- Severine (Debts, Oaths)
champ("severine", "skull")
B.unit("debt_collector", "Debt Collector", 2, 3, 3, [],
       "When summoned: Grant your strongest ally +2|+0.",
       [ab("on_summon", [perm("strongest_ally", 2, 0)])], "common", ["witch"],
       "a tall bailiff in a black coat holding a ledger stamped with red seals")
B.spell("fine_print", "Fine Print", 1, "burst", "Grant an ally +2|+1. Draw 1.",
        [perm("chosen", 2, 1), draw(1)], "common",
        "tiny glowing letters crawling across the bottom of a contract", target="ally_unit")
B.unit("market_witch", "Market Witch", 3, 3, 4, [],
       "Round Start: Grant me +1|+0 this round for each Debt you have taken.",
       [ab("round_start", [op("buff", target="self", power={"counter": "debts_taken"}, health=0, duration="round")])],
       "rare", ["witch"], "a witch at a crooked market stall selling bottled promises")
B.spell("paid_in_full", "Paid in Full", 3, "slow", "Heal your Nexus 4. Grant your allies +1|+1.",
        [heal("own_nexus", 4), perm("all_allies", 1, 1)], "rare",
        "a stamped receipt glowing gold as chains fall from a warrior's wrists")

# ---------------------------------------------------------------------------------------- Nim (learned keywords)
champ("nim", "mirror")
B.unit("kiln_tutor", "Kiln Tutor", 2, 2, 3, ["tough"], "", [], "common", ["construct"],
       "a clay golem teacher pointing at a chalkboard of keyword symbols")
B.unit("shapeshift_clay", "Shapeshift Clay", 3, 3, 3, ["quick_attack", "lifesteal"], "", [], "common", ["construct"],
       "a lump of living clay reshaping itself into a fighter")
B.spell("hard_lesson", "Hard Lesson", 2, "fast", "Deal 3 to an enemy. Grant your champions +1|+1.",
        [dmg("chosen", 3), perm("ally_champions", 1, 1)], "common",
        "a clay student getting knocked down and getting back up stronger", target="enemy_unit")
B.unit("glazed_guardian", "Glazed Guardian", 4, 3, 5, ["barrier", "challenger"], "", [], "rare", ["construct"],
       "a shining glazed ceramic knight with a cracked shield")

# ---------------------------------------------------------------------------------------- Sola (Graft)
champ("sola", "claw")
B.unit("grafted_hound", "Grafted Hound", 2, 2, 3, [],
       "When summoned: Graft your weakest other ally into me.",
       [ab("on_summon", [op("graft", target="weakest_other_ally", into="self")])], "common", ["beast"],
       "a hound with bark and blossoms growing along its back")
B.spell("splice_and_bind", "Splice and Bind", 2, "fast", "Graft an ally into your strongest other ally. Draw 1.",
        [op("graft", target="chosen", into="strongest_other_ally"), draw(1)], "common",
        "two branches being bound together with glowing twine", target="ally_unit")
B.unit("orchard_keeper", "Orchard Keeper", 3, 3, 4, [],
       "When you Graft, grant the receiver +1|+1.",
       [ab("ally_grafted", [perm("event_unit", 1, 1)])], "rare", ["treant"],
       "a gardener treant pruning a tree that bears many kinds of fruit")
B.unit("budding_sprout", "Budding Sprout", 1, 1, 2, [],
       "When summoned: Grant your strongest ally +1|+1.",
       [ab("on_summon", [perm("strongest_ally", 1, 1)])], "common", ["treant"],
       "a tiny sapling creature with a single bright bud on its head")

# ---------------------------------------------------------------------------------------- Dagny (charges)
champ("dagny", "horns")
B.unit("steppe_horn_rider", "Horn Rider", 2, 3, 2, [],
       "When I attack: Grant attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "common", ["gladiator"],
       "a rider blowing a curved horn while galloping over the steppe")
B.spell("thundering_hooves", "Thundering Hooves", 3, "slow", "Summon two Horn-Bearers. Add 1 Gallop.",
        [summon("expansion1:horn_bearer", 2), ctr("gallops")], "rare",
        "a wave of horses thundering across a plain under a red sky")
B.unit("war_mare", "War Mare", 3, 4, 3, ["overwhelm"],
       "When I attack: Grant me +1|+1.",
       [ab("on_attack", [perm("self", 1, 1)])], "common", ["beast"],
       "a huge armoured war mare rearing up with flaring nostrils")
B.spell("ride_down", "Ride Down", 2, "fast", "Grant your attacking allies +2|+1 this round. Draw 1.",
        [temp("attacking_allies", 2, 1), draw(1)], "common",
        "riders lowering spears together as they charge a broken line")

# ---------------------------------------------------------------------------------------- Quenna (bounties)
champ("quenna", "blade")
B.unit("bounty_scout", "Bounty Scout", 1, 2, 1, [],
       "When summoned: Give the strongest enemy Vulnerable.",
       [ab("on_summon", [grant("strongest_enemy", "vulnerable")])], "common", ["hunter"],
       "a scout pinning a wanted poster to a harbour post")
B.spell("net_and_hook", "Net and Hook", 2, "fast", "Stun an enemy. Deal 1 to it.",
        [op("stun", target="chosen"), dmg("chosen", 1)], "common",
        "a weighted net flying over a fleeing pirate on a dock", target="enemy_unit")
B.unit("harbour_marshal", "Harbour Marshal", 4, 4, 4, ["challenger"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)], per_round=1)], "rare", ["hunter"],
       "a tough marshal with a hook and a coil of rope on a rain-soaked pier")
B.spell("collect_the_reward", "Collect the Reward", 3, "slow", "Deal 4 to an enemy. Heal your Nexus 2.",
        [dmg("chosen", 4), heal("own_nexus", 2)], "rare",
        "a hunter tossing a bag of coins onto a table beside a torn wanted poster", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Juniper (third card)
champ("juniper", "gear")
B.spell("spring_coil", "Spring Coil", 0, "burst", "Draw 1.",
        [draw(1)], "common", "a tightly wound brass spring bouncing across a workbench")
B.unit("whirligig", "Whirligig", 1, 2, 1, [],
       "When summoned: Refill 1 mana.",
       [ab("on_summon", [op("refill_mana", amount=1)])], "common", ["construct"],
       "a little spinning top robot whirling on one point")
B.unit("cogwork_dancer", "Cogwork Dancer", 2, 2, 3, [],
       "When you play a card, grant me +1|+0 this round.",
       [ab("card_played", [temp("self", 1, 0)], [OTHER])], "common", ["construct"],
       "a clockwork ballerina spinning faster and faster")
B.unit("grand_mainspring", "Grand Mainspring", 4, 4, 4, [],
       "When summoned: Refill 2 mana. Draw 1.",
       [ab("on_summon", [op("refill_mana", amount=2), draw(1)])], "rare", ["construct"],
       "a huge brass mainspring automaton unwinding with a blast of steam")

# ---------------------------------------------------------------------------------------- Gilda (Outfit, Hone)
champ("gilda", "anvil")
B.unit("fitting_apprentice", "Fitting Apprentice", 2, 2, 3, [],
       "When summoned: Outfit an ally with a common item.",
       [ab("on_summon", [op("outfit", target="random_ally", rarity="common")])], "common", ["soldier"],
       "a young fitter adjusting the straps on a soldier's armour")
B.spell("whetstone", "Whetstone", 1, "burst", "Hone your allies' items 1.",
        [op("hone", target="all_allies", amount=1)], "common",
        "a whetstone sending sparks off a blade edge")
B.unit("armoury_sergeant", "Armoury Sergeant", 4, 4, 4, [],
       "When summoned: Outfit your weakest ally with a rare item.",
       [ab("on_summon", [op("outfit", target="weakest_ally", rarity="rare")])], "rare", ["soldier"],
       "a burly sergeant handing out polished weapons from an armoury rack")
B.spell("full_kit", "Full Kit", 3, "slow", "Outfit each of your allies with a common item. Hone them 1.",
        [op("outfit", target="all_allies", rarity="common"), op("hone", target="all_allies", amount=1)], "rare",
        "a row of soldiers being fitted with new gear at once")

# ---------------------------------------------------------------------------------------- Peregrine (Talismans, Luck)
champ("peregrine", "moon")
B.unit("charm_seller", "Charm Seller", 2, 2, 3, [],
       "When summoned: Use a Talisman on an ally.",
       [ab("on_summon", [op("talisman")])], "common", ["witch"],
       "a hedge witch selling charms and beads from a basket")
B.spell("rabbit_foot", "Rabbit's Foot", 1, "burst", "Gain 1 Luck for this battle. Draw 1.",
        [ctr("luck"), draw(1)], "common", "a lucky charm on a string glowing green")
B.unit("fortune_crone", "Fortune Crone", 3, 3, 4, [],
       "When summoned: Use a Talisman on each of up to 2 allies.",
       [ab("on_summon", [op("talisman", count=2)])], "rare", ["witch"],
       "an old crone reading fortunes from scattered bones by a fire")
B.spell("lucky_find", "Lucky Find", 2, "slow", "Gain 1 Luck for this battle. Use a Talisman on an ally. Draw 1.",
        [ctr("luck"), op("talisman"), draw(1)], "common",
        "a four-leaf clover glowing in a muddy field")

# ---------------------------------------------------------------------------------------- Agathe (Fickle, crossing)
champ("agathe", "lantern")
B.spell("marsh_offering", "Marsh Offering", 1, "burst", "Summon a Bog Mite on the enemy's side. Draw 1.",
        [summon("expansion1:bog_mite", side="enemy"), draw(1)], "common",
        "a little offering of berries left on a mossy stone in the marsh")
B.unit("wisp_shepherd", "Wisp Shepherd", 2, 2, 3, [],
       "When summoned: Summon a Fen Wisp on the enemy's side.",
       [ab("on_summon", [summon("expansion1:fen_wisp", side="enemy")])], "common", ["wraith"],
       "a ghostly shepherd guiding glowing wisps across a bog")
B.unit("turncoat_warden", "Turncoat Warden", 3, 3, 4, [],
       "When a unit crosses to your side, grant it +1|+1.",
       [ab("ally_joins", [perm("event_unit", 1, 1)])], "rare", ["wraith"],
       "a warden in a two-coloured cloak welcoming deserters across a bridge")
B.spell("siren_lantern", "Siren Lantern", 3, "slow", "Summon two Fen Wisps on the enemy's side. Draw 1.",
        [summon("expansion1:fen_wisp", 2, side="enemy"), draw(1)], "rare",
        "a lantern glowing in the reeds, luring shapes from the far bank")

# ---------------------------------------------------------------------------------------- Dorrit (Reflect)
champ("dorrit", "mirror")
B.unit("mirror_squire", "Mirror Squire", 2, 2, 3, [],
       "When summoned: Cast my Reflection onto the enemy's board.",
       [ab("on_summon", [op("reflect", target="self")])], "common", ["mage"],
       "a squire in mirrored armour whose reflection steps out of a pool")
B.spell("silver_glass", "Silver Glass", 2, "fast", "Your weakest ally casts its Reflection onto the enemy's board. Draw 1.",
        [op("reflect", target="weakest_ally"), draw(1)], "common",
        "a polished silver hand mirror showing a ghostly warrior")
B.unit("glass_shatterer", "Glass Shatterer", 3, 3, 4, [],
       "When one of your Reflections shatters, deal 2 to the enemy Nexus.",
       [ab("reflection_shatters", [dmg("enemy_nexus", 2)])], "rare", ["mage"],
       "a mage smashing a mirror with a hammer, shards flying like knives")
B.spell("hall_of_reflections", "Hundred Reflections", 4, "slow", "Your allies cast their Reflections onto the enemy's board.",
        [op("reflect", target="all_allies")], "rare",
        "a corridor of endless mirrors showing an army of glass soldiers")

# ---------------------------------------------------------------------------------------- Wenna (Hushed, the Din)
champ("wenna", "snowflake")
B.unit("silent_scout", "Silent Scout", 1, 2, 1, ["hushed", "elusive"], "", [], "common", ["rimeborn"],
       "a scout in white furs tiptoeing across fresh snow")
B.unit("hush_sentry", "Hush Sentry", 3, 3, 4, ["hushed"],
       "When summoned: Grant your other allies Hushed.",
       [ab("on_summon", [grant("all_allies", "hushed")])], "rare", ["rimeborn"],
       "a warden holding a finger to her lips in a silent snowy forest")
B.spell("quiet_steps", "Quiet Steps", 1, "burst", "Grant an ally Elusive and Hushed this round. Draw 1.",
        [grant("chosen", "elusive", "round"), grant("chosen", "hushed", "round"), draw(1)], "common",
        "soft footprints leading across a snowfield past a sleeping giant", target="ally_unit")
B.spell("rouse_the_wyrm", "Rouse the Wyrm", 3, "slow", "Add 5 to the Din. Frostbite all enemies.",
        [op("din", amount=5), op("frostbite", target="all_enemies")], "rare",
        "an enormous white wyrm opening one eye beneath a mountain of snow")

# ---------------------------------------------------------------------------------------- Corisande (Gambits)
champ("corisande", "eye")
B.spell("hunch", "Hunch", 1, "burst", "Make a Gambit. If it comes true, draw 1. Draw 1.",
        [op("gambit", pay=[draw(1)]), draw(1)], "common",
        "a commander tapping a map piece, eyes narrowed in thought")
B.unit("decoy_captain", "Decoy Captain", 2, 3, 2, [],
       "When summoned: Make a Gambit. If it comes true, grant me +2|+2.",
       [ab("on_summon", [op("gambit", pay=[perm("self", 2, 2)])])], "common", ["knight"],
       "an officer waving a false banner to lure the enemy forward")
B.unit("war_planner", "War Planner", 4, 4, 4, [],
       "When one of your Gambits comes true, grant me +1|+1.",
       [ab("gambit_pays", [perm("self", 1, 1)])], "rare", ["knight"],
       "a planner moving carved pieces across a huge war table")
B.spell("checkmate", "Checkmate", 3, "slow", "Make a Gambit. If it comes true, deal 3 to the enemy Nexus and draw 1. Draw 1.",
        [op("gambit", pay=[dmg("enemy_nexus", 3), draw(1)]), draw(1)], "rare",
        "a black knight piece toppling a king on a giant board")

# ---------------------------------------------------------------------------------------- Tessaly (Knots)
champ("tessaly", "wave")
B.unit("rope_hand", "Rope Hand", 1, 2, 2, [],
       "When summoned: Knot your two cheapest cards in hand.",
       [ab("on_summon", [op("knot", pick="cheapest")])], "common", ["pirate"],
       "a sailor tying a thick rope knot on the deck of a ship")
B.unit("knot_master", "Knot Master", 3, 3, 4, [],
       "When you play a Knot, grant me +1|+1. Once a round, also draw 1.",
       [ab("knot_played", [perm("self", 1, 1)]), ab("knot_played", [draw(1)], per_round=1)], "rare", ["pirate"],
       "an old boatswain with a beard of braided rope tying a glowing knot")
B.spell("double_hitch", "Double Hitch", 1, "burst", "Knot your cheapest unit and cheapest spell in hand. Draw 1.",
        [op("knot", pick="unit_and_spell"), draw(1)], "common",
        "two ropes twisting together into a glowing knot")
B.spell("cast_off", "Cast Off", 2, "fast", "Grant your allies +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "common",
        "a ship's crew pulling ropes as the sails fill with wind")

# ---------------------------------------------------------------------------------------- Sabine (Masks)
champ("sabine", "mirror")
B.unit("masked_dancer", "Masked Dancer", 2, 2, 2, [],
       "When summoned: I summon two Masks of myself.",
       [ab("on_summon", [op("masquerade", target="self", count=2)])], "common", ["celestial"],
       "a dancer in a silver star mask surrounded by identical dancers")
B.spell("false_faces", "False Faces", 2, "fast", "Your strongest ally summons two Masks of itself.",
        [op("masquerade", target="strongest_ally", count=2)], "common",
        "a table of empty masks, each with glowing eyes")
B.unit("ball_hostess", "Ball Hostess", 3, 3, 4, [],
       "When one of your Masks shatters, draw 1.",
       [ab("mask_shatters", [draw(1)], per_round=1)], "rare", ["celestial"],
       "a hostess in a starry gown greeting masked guests at a moonlit ball")
B.spell("unmasking", "Unmasking", 3, "fast", "Deal 3 to an enemy. An ally summons a Mask of itself.",
        [dmg("chosen", 3), op("masquerade", target="strongest_ally", count=1)], "rare",
        "a mask cracking off a face to reveal starlight beneath", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Kesh (On the Beat)
champ("kesh", "banner")
B.unit("pit_drummer", "Pit Drummer", 1, 2, 2, [],
       "When you play a card On the Beat, grant me +1|+0.",
       [ab("on_beat", [perm("self", 1, 0)])], "common", ["gladiator"],
       "a young drummer pounding a skin drum at the edge of a fighting pit")
B.spell("steady_rhythm", "Steady Rhythm", 1, "burst", "Grant an ally +1|+1. Draw 1.",
        [perm("chosen", 1, 1), draw(1)], "common",
        "a drumstick striking a war drum, rings of sound spreading", target="ally_unit")
B.unit("crowd_chanter", "Crowd Chanter", 3, 3, 4, [],
       "When you play a card On the Beat, grant your allies +1|+0 this round.",
       [ab("on_beat", [temp("all_allies", 1, 0)])], "rare", ["gladiator"],
       "a chanter leading a roaring crowd in the stands of an arena")
B.spell("war_rhythm", "War Rhythm", 2, "fast", "Deal 2 to an enemy. On the Beat: deal 4 instead.",
        [when(dmg("chosen", 2), cond("not", condition=cond("on_beat"))), when(dmg("chosen", 4), cond("on_beat"))],
        "common", "a blast of drum sound knocking a warrior back", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Almer (Seasons)
champ("almer", "sun")
B.unit("sprout_tender", "Sprout Tender", 2, 2, 3, [],
       "When summoned: Summon a Wheel Sprout.",
       [ab("on_summon", [summon("expansion1:wheel_sprout")])], "common", ["treant"],
       "a gardener tending a row of little sprouts in rich soil")
B.spell("turn_the_wheel", "Turn the Wheel", 2, "slow", "Start the Wheel, or turn it one season on. Grant your allies +1|+0.",
        [op("season", amount=1), perm("all_allies", 1, 0)], "rare",
        "a great wooden wheel carved with the four seasons turning in a glade")
B.unit("harvest_reveller", "Harvest Reveller", 3, 3, 4, [],
       "When the Wheel turns, grant me +1|+1.",
       [ab("season_turns", [perm("self", 1, 1)])], "common", ["treant"],
       "a merry treant with a crown of wheat dancing at a harvest feast")
B.spell("seasons_gift", "Season's Gift", 1, "burst", "Summon a Wheel Sprout. Draw 1.",
        [summon("expansion1:wheel_sprout"), draw(1)], "common",
        "a basket overflowing with spring flowers, summer fruit, autumn leaves and snow")

# ---------------------------------------------------------------------------------------- Tansy (stealing)
champ("tansy", "lantern")
B.unit("pocket_lifter", "Pocket Lifter", 1, 2, 1, ["elusive"],
       "When summoned: Steal the top card of the enemy deck.",
       [ab("on_summon", [op("steal_card", **{"from": "deck", "amount": 1})])], "common", ["pirate"],
       "a grinning street thief slipping a coin purse from a belt")
B.spell("quiet_fingers", "Quiet Fingers", 2, "burst", "Steal 2 random cards from the enemy hand.",
        [op("steal_card", **{"from": "hand", "amount": 2})], "common",
        "a gloved hand reaching from the shadows to pluck a card")
B.unit("fence_queen", "Fence Queen", 3, 3, 4, [],
       "When you steal a card, grant me +1|+1.",
       [ab("you_steal", [perm("self", 1, 1)])], "rare", ["pirate"],
       "a queen of thieves on a throne of stolen goods in a smugglers' den")
B.spell("clean_sweep", "Clean Sweep", 3, "slow", "Steal the top 2 cards of the enemy deck and a random card from their hand.",
        [op("steal_card", **{"from": "deck", "amount": 2}), op("steal_card", **{"from": "hand", "amount": 1})], "rare",
        "a thief escaping across rooftops with a sack overflowing with loot")

# ---------------------------------------------------------------------------------------- Seren (Volley)
champ("seren", "blade")
B.unit("blade_acolyte", "Blade Acolyte", 2, 2, 3, [],
       "When I attack: Volley 1.",
       [ab("on_attack", [op("volley", count=1)])], "common", ["blade"],
       "a young swordswoman with a single ghostly blade hovering at her shoulder")
B.spell("spectral_storm", "Spectral Storm", 3, "fast", "Volley 3.",
        [op("volley", count=3)], "common",
        "a storm of glowing ghostly swords raining across a lake")
B.unit("lake_blademaster", "Lake Blademaster", 4, 4, 4, [],
       "When I attack: Volley 2. The blades have +1|+0.",
       [ab("on_attack", [op("volley", count=2, power=1)])], "rare", ["blade"],
       "a master swordsman standing on still water surrounded by floating blades")
B.equipment("mirror_blade", "Mirror-Lake Blade", 2, 2, 1, [],
            "When equipped: Volley 1.", [ab("on_equip", [op("volley", count=1)])], "common",
            "a silver blade whose surface ripples like a lake")

# ---------------------------------------------------------------------------------------- Brannoc (Ember stacks)
champ("brannoc", "flame")
B.unit("coal_tender", "Coal Tender", 2, 2, 3, [],
       "When summoned: Grant your strongest ally 2 Ember.",
       [ab("on_summon", [stacks("strongest_ally", "ember", 2)])], "common", ["smith"],
       "a smith shovelling glowing coals into a roaring furnace")
B.spell("stoke_the_fire", "Stoke the Fire", 1, "burst", "Grant an ally 2 Ember. Draw 1.",
        [stacks("chosen", "ember", 2), draw(1)], "common",
        "bellows blasting air into a forge so the fire leaps high", target="ally_unit")
B.unit("emberforged_giant", "Emberforged Giant", 5, 5, 6, [],
       "When summoned: Grant your allies 1 Ember.",
       [ab("on_summon", [stacks("all_allies", "ember", 1)])], "rare", ["giant"],
       "a giant of iron and glowing embers stepping out of a volcano")
B.spell("white_hot_forge", "White-Hot Forge", 2, "slow", "Grant your allies 2 Ember.",
        [stacks("all_allies", "ember", 2)], "rare", "a forge burning so hot the iron glows white")

# ---------------------------------------------------------------------------------------- Oriel (Bloom, Wither)
champ("oriel", "spiral")
B.unit("blossom_tender", "Blossom Tender", 1, 1, 3, [],
       "When summoned: Grant your weakest ally 1 Bloom.",
       [ab("on_summon", [stacks("weakest_ally", "bloom", 1)])], "common", ["treant"],
       "a tiny gardener sprite watering a glowing flower")
B.spell("rot_and_bloom", "Rot and Bloom", 2, "fast", "Give the strongest enemy 2 Wither. Grant your weakest ally 2 Bloom.",
        [stacks("strongest_enemy", "wither", 2), stacks("weakest_ally", "bloom", 2)], "common",
        "half a garden blooming and half withering under a split sky")
B.unit("thornbloom_guard", "Thornbloom Guard", 3, 3, 4, [],
       "Round Start: Grant me 1 Bloom.",
       [ab("round_start", [stacks("self", "bloom", 1)])], "rare", ["treant"],
       "a treant guard covered in thorny blossoms")
B.spell("blight_wind", "Blight Wind", 3, "slow", "Give all enemies 1 Wither.",
        [stacks("all_enemies", "wither", 1)], "rare",
        "a grey wind sweeping across a field, wilting everything it touches")

# ---------------------------------------------------------------------------------------- Dain (Rivalry)
champ("dain", "banner")
B.unit("sworn_rival", "Sworn Rival", 2, 3, 2, ["rivalry"], "", [], "common", ["knight"],
       "a young knight pointing his sword at a rival across a muddy field")
B.spell("old_grudge", "Old Grudge", 2, "fast", "Grant an ally Rivalry and +2|+1.",
        [grant("chosen", "rivalry"), perm("chosen", 2, 1)], "common",
        "two knights glaring at each other across a family crest split in two", target="ally_unit")
B.unit("feud_captain", "Feud Captain", 4, 4, 4, ["rivalry", "challenger"], "", [], "rare", ["knight"],
       "a hard-faced captain under a banner torn in half")
B.spell("settle_the_feud", "Settle the Feud", 3, "slow", "Deal 4 to an enemy. Draw 1.",
        [dmg("chosen", 4), draw(1)], "rare",
        "two old enemies crossing swords at sunset", target="enemy_unit")

# ---------------------------------------------------------------------------------------- Vessa (Brood)
champ("vessa", "claw")
B.unit("egg_tender", "Egg Tender", 1, 1, 2, ["brood"], "", [], "common", ["broodling"],
       "a small insect creature carefully carrying a glowing egg")
B.spell("hatching_season", "Hatching Season", 2, "slow", "Grant your allies 1 Brood. Draw 1.",
        [stacks("all_allies", "brood", 1), draw(1)], "common", "a clutch of glowing eggs cracking open in a swamp")
B.unit("brood_queen", "Brood Mother", 4, 3, 5, ["brood"],
       "When summoned: Grant your other allies 1 Brood.",
       [ab("on_summon", [stacks("all_allies", "brood", 1)])], "rare", ["broodling"],
       "a giant insect queen surrounded by eggs in a misty fen", stacks_={"brood": 2})
B.unit("swarm_drone", "Swarm Drone", 2, 2, 2, ["brood"],
       "When summoned: Grant your weakest ally 1 Brood.",
       [ab("on_summon", [stacks("weakest_ally", "brood", 1)])], "common", ["broodling"],
       "a buzzing winged insect darting across the water")

# ---------------------------------------------------------------------------------------- Hallam (Oathbound)
champ("hallam", "crown")
B.unit("oath_page", "Oath Page", 1, 2, 2, ["oathbound"], "", [], "common", ["knight"],
       "a young page kneeling to swear an oath before an old oak")
B.spell("swear_the_oath", "Swear the Oath", 2, "slow", "Grant your allies Oathbound and +1|+0.",
        [grant("all_allies", "oathbound"), perm("all_allies", 1, 0)], "common",
        "knights raising their swords together under a great oak")
B.unit("oak_knight", "Oak Knight", 4, 4, 5, ["oathbound"],
       "When I attack: Grant your allies with Oathbound +1|+0 this round.",
       [ab("on_attack", [temp("all_allies", 1, 0, with_keyword="oathbound")])], "rare", ["knight"],
       "a knight in bark-carved armour leading a charge out of a forest")
B.unit("legacy_herald", "Legacy Herald", 3, 3, 3, ["legacy"],
       "When summoned: Grant your weakest ally +1|+1.",
       [ab("on_summon", [perm("weakest_ally", 1, 1)])], "common", ["knight"],
       "a herald reading out the names of fallen heroes from a long scroll")

# ---------------------------------------------------------------------------------------- Ebba (recruit)
champ("ebba", "banner")
B.spell("call_for_hands", "Call for Hands", 2, "slow", "Recruit a unit that costs 2 or less. Draw 1.",
        [op("recruit", count=1, max_cost=2), draw(1)], "common",
        "a town crier ringing a bell in a crowded square")
B.unit("militia_captain", "Militia Captain", 3, 3, 4, [],
       "When summoned: Recruit a unit that costs 2 or less.",
       [ab("on_summon", [op("recruit", count=1, max_cost=2)])], "rare", ["soldier"],
       "a stout militia captain handing a spear to a farmer")
B.unit("wall_guard", "Greywall Guard", 2, 2, 4, [],
       "When summoned: Grant your weakest other ally +1|+1.",
       [ab("on_summon", [perm("weakest_other_ally", 1, 1)])], "common", ["soldier"],
       "a guard on a grey stone wall with a pike and a lantern")
B.spell("market_levy", "Market Levy", 4, "slow", "Recruit 3 units that cost 2 or less.",
        [op("recruit", count=3, max_cost=2)], "rare",
        "townsfolk grabbing pitchforks and shields from a market stall")

if __name__ == "__main__":
    missing = [k for k in ("wynn", "twins", "orrin", "severine", "nim", "sola", "dagny", "quenna", "juniper", "gilda",
                           "peregrine", "agathe", "dorrit", "wenna", "corisande", "tessaly", "sabine", "kesh", "almer",
                           "tansy", "seren", "brannoc", "oriel", "dain", "vessa", "hallam", "ebba")
               if "expansion1:champ_" + k not in REGIONS]
    assert not missing, missing
    print(B.write())
    B.report()
    bad = wording_problems([c["id"] for c in B.cards])
    if bad:
        print("wording:", bad)
        sys.exit(1)
