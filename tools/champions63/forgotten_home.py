"""The Forgotten One, part 2 (own pack `forgotten`, 2026-12-09): four more original champions of the modern-day town
(see forgotten.py for the region note). Engine words: Spots (op mark_spot, trigger on_spot / spot_springs, counter
spots_sprung), the Notebook and Antidote (op study / grant_studied, counter notebook_open, keyword field antidote), keep
transforms (op transform keep), Signature Move (card field move). EFFECT_ENGINE.md "The Forgotten One".

    Jarek Hearthwell     Rugs        a floor fitter who lays Rugs under his family and shields them
    Juleth Hearthwell    Spots       marks the enemy's floor: Wet Floor, Bleach, Polish, Dust Sheet, Tidy Away
    Professor Hearthwell Notebook    writes down every enemy keyword and brews the Antidote; Lab Bench move
    Drystan Fairweather  Lessons     a teacher whose Lessons grow his daughter Evelune, who ages with each level-up
"""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, perm, temp, grant, dmg, heal, draw,
                              summon, create, ctr, reset, rally, stun, frost, OTHER)
from champions63.forgotten_extras import (X, FO, gs, rs, re_, gem, lu, level_items, stacks, sub_is, has_sub, no_sub,
                                          HAS_ENEMY, VEST, WHET, INSIGHT, THRIFT, PULSE, UNDERLAY, THICK_PILE, DOORMAT,
                                          HEARTH_RUG, RUGS, WET_FLOOR, BLEACH, POLISH, DUST_SHEET, TIDY_AWAY, SPOTS,
                                          ANTIDOTE, rug_under, rug_next, spot, random_spot)

B = Batch("forgotten", "forgotten_home")
KIN, HOUSE = ["kin"], ["kin", "household"]

# ------------------------------------------------------------------------------------------------- pack keywords
# Rugs: Spots on your own board (a unit that steps on one keeps the keyword as a reminder of what it got).
B.keyword("underlay", "Underlay", "A Rug. When I step on it: +0|+2.", [ab("on_spot", perm("self", 0, 2))],
          glyph="a thick foam underlay roll", look="runes", ai_value=0.5)
B.keyword("thick_pile", "Thick Pile", "A Rug. When I step on it: Tough.", [ab("on_spot", grant("self", "tough"))],
          glyph="a deep shaggy carpet tuft", look="runes", ai_value=0.6)
B.keyword("doormat", "Doormat", "A Rug. Round End: Heal me 2 and your Nexus 1.",
          [ab("round_end", heal("self", 2), heal("own_nexus", 1))],
          glyph="a welcome doormat with a heart", look="sparks", ai_value=0.4)
B.keyword("hearth_rug", "Hearth Rug", "A Rug. When I step on it: +1|+1.", [ab("on_spot", perm("self", 1, 1))],
          glyph="a round rug in front of a glowing fireplace", look="heat", ai_value=0.6)
# Juleth's Spots: marks on the enemy's board (harmful).
B.keyword("wet_floor", "Wet Floor", "A Spot. When I step on it: I'm Stunned.", [ab("on_spot", stun("self"))],
          glyph="a yellow wet-floor warning sign", look="tide", harmful=True, ai_value=-0.8)
B.keyword("bleach", "Bleach", "A Spot. Round End: I get -1|-1.", [ab("round_end", perm("self", -1, -1))],
          glyph="a bottle of bleach with a skull-free hazard stripe", look="frost", harmful=True, ai_value=-1.0)
B.keyword("polish", "Polish", "A Spot. When I step on it: I can't block.", [ab("on_spot", grant("self", "cant_block"))],
          glyph="a gleaming polished floor with a shine star", look="sparks", harmful=True, ai_value=-0.7)
B.keyword("dust_sheet", "Dust Sheet", "A Spot. Round Start: I'm Frostbitten.", [ab("round_start", frost("self"))],
          glyph="a white dust sheet draped over a chair", look="frost", harmful=True, ai_value=-0.8)
B.keyword("tidy_away", "Tidy Away", "A Spot. Round End: If I have 2 or less Power, I'm Recalled.",
          [ab("round_end", op("recall", target="self"), cond=cmp({"stat": "power", "of": "self"}, "<=", 2))],
          glyph="a laundry basket with a lid", look="wind", harmful=True, ai_value=-0.8)
B.keyword("antidote", "Antidote", "When I fight, my foe loses every keyword in your Notebook.",
          glyph="a small glass flask with a cork and a green cross", look="runes", ai_value=0.9)
B.keywords[-1]["antidote"] = True

SHIELD = rs(grant("weakest_other_ally", "barrier", "round"))
# 2026-12-10 buff: Jarek's own Round Start shield counts toward his level-up too (the enemy AI rarely breaks Barriers,
# so a level-up on broken Barriers alone came in 40% / 10% of battles).
OTHERS = cmp(N("allies"), ">=", 2)
SHIELD_JAREK = rs(grant("weakest_other_ally", "barrier", "round"), ctr("shields"), cond=OTHERS)

# =====================================================================================================================
# 5. Jarek Hearthwell: lays Rugs (Spots on your board) under his family and shields them.
# =====================================================================================================================
ch = B.champion("jarek", "Jarek Hearthwell", "Head of the House", FO, "a family home with brand-new carpets",
                "Jarek fits floors for a living: carpets, underlay, the lot. At home, his whole job is keeping his "
                "family safe and comfortable. Nothing gets past him to the people he loves, and every room he walks "
                "into ends up a little warmer.",
                "midrange", ["defence", "growth"], "beginner", ["bulwark", "empower"], "household", "anvil")
B.form("jarek", "Jarek Hearthwell", 4, 4, 8, ["tough"],
       "When summoned: Lay a random Rug under each other ally. Round Start: Grant your weakest other ally Barrier "
       "this round. When an ally's Barrier breaks: Grant me +0|+1. Level up: 3 Shields (Barriers I grant or that "
       "break).",
       [ab("on_summon", rug_under("other_allies")), SHIELD_JAREK,
        ab("ally_barrier_breaks", perm("self", 0, 1), ctr("shields"))],
       "a broad bearded man with short dark hair in work trousers with knee pads, a carpet roll over one shoulder, "
       "standing in a doorway",
       level_up=lu("shields", 3, "jarek_2"))
B.form("jarek_2", "Jarek, Head of the House", 4, 6, 9, ["tough", "overwhelm", "titanic"],
       "Round Start: Grant your other allies Barrier this round. Round End: Lay a random Rug under each other ally. "
       "When an ally's Barrier breaks: Grant it +1|+1. Level up: 6 Shields.",
       [rs(grant("other_allies", "barrier", "round"), ctr("shields"), cond=OTHERS), re_(rug_under("other_allies")),
        ab("ally_barrier_breaks", perm("event_unit", 1, 1), ctr("shields"))],
       "the broad bearded floor fitter kneeling to stretch a new carpet across a family living room, a warm glow "
       "spreading from it",
       level_up=lu("shields", 6, "jarek_3"))
B.form("jarek_3", "Jarek, Hearth Warden", 4, 8, 11, ["tough", "regeneration", "overwhelm", "titanic"],
       "Round Start: Grant your other allies Barrier and Overwhelm this round. Round End: Lay a random Rug under each "
       "ally and grant your Household allies +1|+1.",
       [rs(grant("other_allies", "barrier", "round"), grant("other_allies", "overwhelm", "round")),
        re_(rug_under("all_allies"), perm("all_allies", 1, 1, with_subtype="household"))],
       "the bearded floor fitter as a calm giant guardian standing before a glowing family home at night, a "
       "carpet like a cape")
B.spell("carpet_offcut", "Carpet Offcut", 1, "burst", "Lay a Thick Pile under an ally and grant it +1|+1.",
        [op("mark_spot", target="chosen", keyword=THICK_PILE), perm("chosen", 1, 1)], "common",
        "a square of thick carpet offcut rolled under an arm", target="ally_unit")
B.spell("gripper_rod", "Gripper Rod", 2, "fast", "Stun an enemy. Lay an Underlay on your next empty spot.",
        [stun("chosen"), rug_next(UNDERLAY)], "common", "a wooden gripper rod with tiny sharp tacks along it",
        target="enemy_unit")
B.landmark("van_full_of_tools", "Van Full of Tools", 2, "Round Start: Lay a random Rug on your next empty spot.",
           [rs(rug_next())], "rare", "a white work van with its back doors open, full of carpet rolls and tools")
B.spell("measure_twice", "Measure Twice", 1, "burst", "Draw 1. Lay an Underlay on your next empty spot.",
        [draw(1), rug_next(UNDERLAY)], "common", "a tape measure stretched across a bare floor, a pencil behind an ear")
B.unit("apprentice_fitter", "Apprentice Fitter", 2, 2, 4, [], "When summoned: Lay a Doormat under me.",
       [ab("on_summon", op("mark_spot", target="self", keyword=DOORMAT))], "common",
       "a young apprentice carrying a carpet roll down a hallway", subtypes=KIN)
B.unit("family_friend", "Family Friend", 3, 3, 4, [], "When summoned: Lay a random Rug under your weakest ally.",
       [ab("on_summon", rug_under("weakest_ally"))], "common",
       "a friendly neighbour bringing a casserole to a family's door", subtypes=KIN)
B.spell("sunday_roast", "Sunday Roast", 3, "slow", "Heal your allies 3 and grant them +1|+1. Draw 1.",
        [heal("all_allies", 3), perm("all_allies", 1, 1), draw(1)], "rare",
        "a family table with a big Sunday roast, steam rising")
B.champion_spell("fitted_wall_to_wall", "Fitted Wall to Wall", 3, "slow",
                 "Lay a random Rug under every ally. Grant your Household allies +0|+2.",
                 [rug_under("all_allies"), perm("all_allies", 0, 2, with_subtype="household")],
                 "a bearded fitter unrolling a glowing carpet across a whole house, every room lighting up warm")
# support (8)
B.unit("house_guard_dog", "Old Guard Dog", 2, 2, 4, ["tough"], "", [], "common",
       "an old guard dog asleep across a front doorstep", subtypes=["kin", "dog"], support=True)
B.spell("knee_pads", "Knee Pads", 1, "burst", "Grant an ally +0|+3.", [perm("chosen", 0, 3)], "common",
        "a pair of worn black knee pads on a carpet", target="ally_unit", support=True)
B.unit("weekend_handyman", "Weekend Handyman", 3, 3, 4, [], "When summoned: Lay an Underlay on your next empty spot.",
       [ab("on_summon", rug_next(UNDERLAY))], "common", "a handyman with a toolbelt fixing a garden fence",
       subtypes=KIN, support=True)
B.spell("family_photo", "Family Photo", 2, "burst", "Grant your Kin allies +1|+1.",
        [perm("all_allies", 1, 1, with_subtype="kin")], "common",
        "a framed family photo on a mantelpiece, glowing softly", support=True)
B.unit("protective_uncle", "Protective Uncle", 4, 3, 7, ["tough"],
       "Round Start: Grant your weakest other ally Barrier this round.", [SHIELD], "rare",
       "a big protective uncle standing with crossed arms in a doorway", subtypes=KIN, support=True)
B.spell("night_in", "Night In", 2, "fast", "Grant your allies Barrier this round.",
        [grant("all_allies", "barrier", "round")], "common", "a family on a sofa under blankets watching a film",
        support=True)
B.unit("carpet_layer", "Carpet Layer", 2, 3, 3, [], "When summoned: Lay a Hearth Rug under me.",
       [ab("on_summon", op("mark_spot", target="self", keyword=HEARTH_RUG))], "common",
       "a carpet layer kneeling with a knee-kicker tool", subtypes=KIN, support=True)
B.spell("spare_key", "Spare Key", 1, "burst", "Recall an ally. Draw 1.", [op("recall", target="chosen"), draw(1)],
        "common", "a spare house key hidden under a flowerpot", target="ally_unit", support=True)
ch.deck = {X + "jarek": 2, X + "fitted_wall_to_wall": 2, X + "carpet_offcut": 2, X + "gripper_rod": 2,
           X + "measure_twice": 2, X + "apprentice_fitter": 2, X + "family_friend": 2, X + "evander": 2,
           X + "house_guard_dog": 2, X + "weekend_handyman": 2}
ch.reward_cards = [X + "van_full_of_tools", X + "sunday_roast", X + "protective_uncle"]
ch.stars = {
    1: S("Off-Cuts", "Game Start: Add 1 Shield toward my level-up. When you summon an ally, lay an Underlay under "
                     "it and grant it Barrier this round.",
         gs(ctr("shields")), ab("ally_summoned", op("mark_spot", target="event_unit", keyword=UNDERLAY),
                                grant("event_unit", "barrier", "round"))),
    2: S("Trade Discount", "Game Start: Gain 1 mana gem and create a Carpet Offcut in hand.",
         gs(gem(), create(X + "carpet_offcut"))),
    3: S("Thick Pile Throughout", "When you summon an ally, lay a Thick Pile under it and grant it +2|+1.",
         ab("ally_summoned", op("mark_spot", target="event_unit", keyword=THICK_PILE), perm("event_unit", 2, 1))),
    4: S("Nobody Touches Them", "Round Start: Grant your allies Barrier this round and heal your Nexus 2.",
         rs(grant("all_allies", "barrier", "round"), heal("own_nexus", 2))),
    5: S("Warm Floors", "When a Rug springs under an ally, grant it +1|+1 and Overwhelm and your other allies +1|+0.",
         ab("spot_springs", perm("event_unit", 1, 1), grant("event_unit", "overwhelm"), perm("all_allies", 1, 0),
            cond=cond("event_unit_is_ally"))),
    6: S("Home Is Where the Rug Is", "When an ally's Barrier breaks, grant your allies +2|+1, heal them 1 and heal "
                                     "your Nexus 1.",
         ab("ally_barrier_breaks", perm("all_allies", 2, 1), heal("all_allies", 1), heal("own_nexus", 1))),
}
ch.sig = ("Knee-Kicker", 2, 2, ["tough", "regeneration"])
ch.relic = ("Roll of Underlay", "Round Start: Lay an Underlay under your weakest ally.",
            [rs(op("mark_spot", target="weakest_ally", keyword=UNDERLAY))])
ch.mark3 = ("Mark of the Welcome Mat", "Wipe your feet.",
            "When a Rug springs under an ally, heal your champion 2.",
            [ab("spot_springs", heal("ally_champions", 2), cond=cond("event_unit_is_ally"))])
ch.mark6 = ("Mark of the Head of the House", "Nothing gets past him. Nothing.",
            "When an ally's Barrier breaks, deal 2 to the strongest enemy.",
            [ab("ally_barrier_breaks", dmg("strongest_enemy", 2), cond=HAS_ENEMY)])
ch.item = dict(slug="carpet_knife", name="Fitter's Knife", rarity="rare", slots=["unit"],
               text="+1|+2. When summoned: Lay a random Rug under me.", power=1, health=2,
               abilities=[ab("on_summon", rug_under("self"))],
               look="a fitter's hooked carpet knife with a worn wooden handle", arch="bulwark")
ch.level_items = level_items(("apprentice_fitter", "Apprentice Fitters", WHET), ("measure_twice", "Measure Twices",
                                                                                 INSIGHT),
                             ("family_friend", "Family Friends", VEST), ("carpet_offcut", "Carpet Offcuts", THRIFT),
                             ("weekend_handyman", "Weekend Handymen", PULSE))
ch.story = [("Big Job", "Jarek has a whole house to carpet before Sunday, and the carpet roll is stuck in {adventure}.",
             "The carpet went down on time. Nobody asked about the claw marks on the underlay."),
            ("Safe at Home", "Something from {adventure} is sniffing round the family's front door.",
             "It never got past the doormat. Jarek made sure of that."),
            ("Family Day Out", "The boys wanted a day out. They picked {adventure}. Jarek is going first.",
             "Everyone came home safe, tired and happy. That's all Jarek ever wanted."),
            ("Hearth Warden", "The whole town needs keeping safe tonight, and the trouble starts in {adventure}.",
             "By morning every house in the street had a new rug and the lights were on.")]
ch.look = ("a broad bearded man with short dark hair, work trousers with knee pads and a carpet roll over one "
           "shoulder", "a warm family living room at night with new carpet and lamplight")
ch.final_look = "a calm bearded guardian before a glowing family home, a carpet worn like a cape"
ch.star_motif = "a rolled carpet under a house roof"
ch.relic_look = "a thick roll of foam underlay tied with string"

# =====================================================================================================================
# 6. Juleth Hearthwell: marks Spots on the enemy's board; every move tells an enemy off.
# =====================================================================================================================
TELL_OFF = ab("enemy_attacks", temp("event_unit", -1, 0))
ch = B.champion("juleth", "Juleth Hearthwell", "Mistress of the House", FO, "a spotless house with a polished floor",
                "Juleth keeps the cleanest house in the street and has never once been afraid to say what she thinks. "
                "Walk across her floor in muddy boots and you will hear about it. Better still, you will slip.",
                "control", ["removal", "defence"], "intermediate", ["lockdown", "removal"], "household", "eye")
B.form("juleth", "Juleth Hearthwell", 3, 4, 5, [],
       "When summoned: Mark a Wet Floor on the enemy's next empty spot. Round Start: Mark a random Spot. When an "
       "enemy attacks, give it -1|-0 this round. Level up: Your Spots sprang 3 times.",
       [ab("on_summon", spot(WET_FLOOR)), rs(random_spot()), TELL_OFF],
       "a sharp-eyed woman with windswept auburn-red hair, a long purple wool coat and a patterned magenta scarf, "
       "yellow rubber gloves and a feather duster held like a wand",
       level_up=lu("spots_sprung", 3, "juleth_2"))
B.form("juleth_2", "Juleth, Spotless", 3, 5, 7, [],
       "Round Start: Mark 2 random Spots. When an enemy steps on your Spot, it's Vulnerable this round. When an enemy "
       "attacks, give it -1|-0 this round. Level up: Your Spots sprang 8 times.",
       [rs(random_spot(), random_spot()),
        ab("spot_springs", grant("event_unit", "vulnerable", "round"), cond=NOT(cond("event_unit_is_ally"))),
        TELL_OFF],
       "the auburn-haired woman in the purple coat sweeping a gleaming floor that shines like ice, a feather duster "
       "trailing sparkles",
       level_up=lu("spots_sprung", 8, "juleth_3"))
B.form("juleth_3", "Juleth, House Rules", 3, 7, 8, ["spellshield", "overwhelm"],
       "When summoned: Your Spots never fade. Round Start: Mark 2 random Spots. When an enemy steps on your Spot, "
       "deal 1 to every enemy. When an enemy attacks, give it -2|-0 this round.",
       [ab("on_summon", ctr("spots_keep")), rs(random_spot(), random_spot()),
        ab("spot_springs", dmg("all_enemies", 1), cond=NOT(cond("event_unit_is_ally"))),
        ab("enemy_attacks", temp("event_unit", -2, 0))],
       "the auburn-haired woman in the purple coat standing in a spotless grand hall, glowing rune-like marks across "
       "the shining floor, a feather duster raised like a sceptre")
B.spell("spring_clean", "Spring Clean", 3, "slow", "Recall the weakest enemy, then the next weakest. Mark a Polish.",
        [op("recall", target="weakest_enemy"), op("recall", target="weakest_enemy"), spot(POLISH)], "rare",
        "a whirlwind of dust and suds sweeping through a room, a mop at its heart")
B.spell("elbow_grease", "Elbow Grease", 2, "fast", "Frostbite an enemy and give it -2|-0.",
        [frost("chosen"), perm("chosen", -2, 0)], "common",
        "yellow rubber gloves scrubbing hard at a stubborn stain, foam flying", target="enemy_unit")
B.spell("not_on_my_carpet", "Not on My Carpet!", 3, "fast", "Stun an enemy and mark a Wet Floor.",
        [stun("chosen"), spot(WET_FLOOR)], "common", "a woman pointing at muddy boot prints with a furious glare",
        target="enemy_unit")
B.spell("withering_look", "Withering Look", 1, "burst", "Give an enemy -2|-0 this round. Draw 1.",
        [temp("chosen", -2, 0), draw(1)], "common", "a raised eyebrow and a withering stare over reading glasses",
        target="enemy_unit")
B.spell("spot_check", "Spot Check", 1, "burst", "Mark a Bleach and a Dust Sheet on the enemy's empty spots.",
        [spot(BLEACH), spot(DUST_SHEET)], "common", "a gloved finger running along a shelf, checking for dust")
B.unit("house_proud_neighbour", "House-Proud Neighbour", 2, 3, 4, [],
       "When summoned: Mark a Tidy Away on the enemy's next empty spot.", [ab("on_summon", spot(TIDY_AWAY))], "common",
       "a house-proud neighbour polishing her front door knocker", subtypes=KIN)
B.unit("cleaning_crew", "Cleaning Crew", 3, 4, 4, [], "When summoned: Mark a random Spot.",
       [ab("on_summon", random_spot())], "common", "a team of cleaners with mops and buckets marching in",
       subtypes=KIN)
B.champion_spell("deep_clean", "Deep Clean", 5, "slow",
                 "Mark a Wet Floor on every empty enemy spot. Frostbite all enemies.",
                 [spot(WET_FLOOR, "all_empty"), frost("all_enemies")],
                 "a woman in a purple coat lifting her feather duster as a glittering wave of suds floods a hall")
# support (8)
B.spell("mop_and_bucket", "Mop and Bucket", 1, "burst", "Mark a Wet Floor on the enemy's next empty spot.",
        [spot(WET_FLOOR)], "common", "a mop leaning in a sudsy bucket on a gleaming floor", support=True)
B.unit("strict_aunt", "Strict Aunt", 2, 3, 3, [], "When an enemy attacks, give it -2|-0 this round.",
       [ab("enemy_attacks", temp("event_unit", -2, 0))], "common",
       "a strict aunt with folded arms and pursed lips", subtypes=KIN, support=True)
B.spell("telling_off", "Telling Off", 2, "fast", "Give an enemy -2|-1 and Vulnerable this round.",
        [temp("chosen", -2, -1), grant("chosen", "vulnerable", "round")], "common",
        "a wagging finger and a speech bubble of stern words", target="enemy_unit", support=True)
B.unit("caretaker", "Caretaker", 3, 3, 5, [], "Round Start: Mark a Dust Sheet on the enemy's next empty spot.",
       [rs(spot(DUST_SHEET))], "common", "a school caretaker with a big ring of keys and a broom", subtypes=KIN,
       support=True)
B.spell("polish_the_floor", "Polish the Floor", 2, "burst", "Mark a Polish and a Wet Floor.",
        [spot(POLISH), spot(WET_FLOOR)], "common", "a floor polisher machine leaving a mirror shine", support=True)
B.unit("laundry_lady", "Laundry Lady", 4, 4, 5, [], "When summoned: Frostbite the strongest enemy.",
       [ab("on_summon", frost("strongest_enemy"), cond=HAS_ENEMY)], "rare",
       "a woman carrying a huge basket of laundry through a steamy room", subtypes=KIN, support=True)
B.spell("sharp_tongue", "Sharp Tongue", 3, "fast", "Deal 3 to an enemy. Mark a Bleach.",
        [dmg("chosen", 3), spot(BLEACH)], "common", "a sharp remark cutting through the air like a blade of light",
        target="enemy_unit", support=True)
B.unit("feather_duster_sprite", "Feather Duster Sprite", 1, 1, 2, ["elusive"], "When summoned: Mark a random Spot.",
       [ab("on_summon", random_spot())], "common", "a tiny sprite made of a feather duster, sneezing glitter",
       subtypes=KIN, support=True)
ch.deck = {X + "juleth": 2, X + "deep_clean": 2, X + "elbow_grease": 2, X + "not_on_my_carpet": 2,
           X + "withering_look": 2, X + "laundry_lady": 2, X + "house_proud_neighbour": 2, X + "cleaning_crew": 2,
           X + "caretaker": 2, X + "strict_aunt": 2}
ch.reward_cards = [X + "spring_clean", X + "spot_check", X + "polish_the_floor", X + "mop_and_bucket"]
ch.stars = {
    1: S("House Rules", "Game Start: Add 1 Spot toward my level-up. Mark a Wet Floor on the enemy's next empty spot.",
         gs(ctr("spots_sprung"), spot(WET_FLOOR))),
    2: S("Cleaning Cupboard", "Game Start: Gain 1 mana gem and create a Spot Check in hand.",
         gs(gem(), create(X + "spot_check"))),
    3: S("Spotless Standards", "Game Start: Mark a Wet Floor and a Polish. When your Spot springs, draw 1 (once a "
                               "round).",
         gs(spot(WET_FLOOR), spot(POLISH)), ab("spot_springs", draw(1), per_round=1)),
    4: S("Mind the Floor", "Your Spots never fade.", gs(ctr("spots_keep"))),
    5: S("Shoes Off", "When an enemy steps on your Spot, grant your allies +1|+0.",
         ab("spot_springs", perm("all_allies", 1, 0), cond=NOT(cond("event_unit_is_ally")))),
    6: S("Not in My House", "Round Start: Mark a random Spot on every empty enemy spot.",
         rs(random_spot("all_empty"))),
}
ch.sig = ("Yellow Rubber Gloves", 1, 3, ["spellshield", "tough"])
ch.relic = ("Bottomless Bucket", "Round Start: Mark a Wet Floor. When an enemy steps on your Spot, deal 1 to it.",
            [rs(spot(WET_FLOOR)), ab("spot_springs", dmg("event_unit", 1), cond=NOT(cond("event_unit_is_ally")))])
ch.mark3 = ("Mark of the Mistress", "She saw that.",
            "When an enemy attacks, Frostbite it if it's on a Spot.",
            [ab("enemy_attacks", frost("event_unit"),
                cond=cond("any", conditions=[cond("event_unit_has_keyword", keyword=k) for k in SPOTS]))])
ch.mark6 = ("Mark of House Rules", "Her house. Her rules.",
            "When your Spot springs, mark another random Spot.",
            [ab("spot_springs", random_spot(), cond=NOT(cond("event_unit_is_ally")), per_round=2)])
ch.item = dict(slug="feather_duster", name="Feather Duster", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Mark a random Spot.", power=1, health=1,
               abilities=[ab("on_summon", random_spot())],
               look="a purple feather duster with a polished wooden handle, sparkling", arch="lockdown")
ch.level_items = level_items(("house_proud_neighbour", "House-Proud Neighbours", WHET), ("withering_look",
                                                                                         "Withering Looks", INSIGHT),
                             ("cleaning_crew", "Cleaning Crews", VEST), ("elbow_grease", "Elbow Greases", THRIFT),
                             ("strict_aunt", "Strict Aunts", PULSE))
ch.story = [("Muddy Boots", "Someone walked mud all the way from {adventure} into Juleth's hall.",
             "She followed the footprints back, and gave the owner a telling off they'll never forget."),
            ("Spring Clean", "It's spring, and {adventure} is the dirtiest place Juleth has ever seen.",
             "It is now the cleanest. The monsters who lived there have moved somewhere messier."),
            ("Speaking Her Mind", "The mayor of {adventure} said something Juleth didn't like.",
             "She told him exactly what she thought. He agreed with all of it by the end."),
            ("House Rules", "Something has moved into {adventure} and isn't wiping its feet.",
             "It slipped on the Wet Floor, landed on the Bleach and was Tidied Away before it stood up.")]
ch.look = ("a sharp-eyed woman with windswept auburn-red hair, a long purple wool coat, a patterned magenta scarf, "
           "yellow rubber gloves and a feather duster held like a wand", "a spotless polished hallway at dusk")
ch.final_look = "a woman in a purple coat in a spotless grand hall with glowing marks across the floor"
ch.star_motif = "a feather duster crossed with a wet-floor sign"
ch.relic_look = "a bright plastic bucket brimming with glowing suds"

# =====================================================================================================================
# 7. Professor Edric Hearthwell: writes enemy keywords in his Notebook; Lab Bench gives them to followers.
# =====================================================================================================================
NOTEBOOK = N("notebook")
# 2026-12-10 buff: every bench also cleanses (Frostbite foes used to stall him into decking out).
CURE = op("cleanse", target="all_allies")
FUMES = lambda n: dmg("all_enemies", n)   # 2026-12-10 buff: something always bubbles over on the bench
BENCH = {
    "professor": {"name": "Lab Bench", "cost": 1, "text": "Grant your strongest follower a keyword from your Notebook "
                                                          "and +1|+1. Cleanse your allies.",
                  "effects": [op("grant_studied", target="strongest_ally_follower", count=1),
                              perm("strongest_ally_follower", 1, 1), CURE]},
    "professor_2": {"name": "Lab Bench", "cost": 1, "text": "Grant your strongest follower 2 keywords from your "
                                                            "Notebook, Antidote, Overwhelm and +1|+1. Cleanse your allies.",
                    "effects": [op("grant_studied", target="strongest_ally_follower", count=2),
                                grant("strongest_ally_follower", ANTIDOTE),
                                grant("strongest_ally_follower", "overwhelm"), perm("strongest_ally_follower", 1, 1),
                                CURE]},
    "professor_3": {"name": "Grand Formula", "cost": 1, "text": "Grant your followers a keyword from your Notebook, "
                                                                "Antidote, Overwhelm and +1|+1. Cleanse your allies.",
                    "effects": [op("grant_studied", target="all_allies", count=1),
                                grant("all_allies", ANTIDOTE), grant("all_allies", "overwhelm"),
                                perm("all_allies", 1, 1), CURE]},
}
ch = B.champion("professor", "Professor Edric Hearthwell", "The Chemist", FO, "a study lined with tall bookshelves",
                "The Professor is the cleverest man in the family and a chemical engineer to his fingertips. He "
                "watches every enemy, writes down every trick they have in his Notebook, then brews something that "
                "takes those tricks away and hands them to his own side instead.",
                "control", ["engine", "growth"], "expert", ["engine", "empower"], "household", "eye")
ch.short = "the Professor"
MOVE_KW = B.keyword("lab_bench", "Lab Bench",
                    "While I'm on the board, you have my move: once a round, pay its cost to use it at once.",
                    glyph="a lab bench with a bubbling flask and a notebook", look="runes", ai_value=0.0)
B.form("professor", "Professor Edric Hearthwell", 3, 5, 7, [MOVE_KW],
       "Enemy keywords go in your Notebook. When summoned: Study every enemy and summon a Lab Assistant. Round "
       "Start: Deal 1 to all enemies. "
       "Signature Move, Lab Bench (1 mana): Grant your strongest follower a Notebook keyword and +1|+1. Cleanse your allies. Level "
       "up: 3 Notebook keywords.",
       [ab("on_summon", op("study", target="all_enemies"), summon(X + "lab_assistant")), rs(FUMES(1), cond=HAS_ENEMY)],
       "an elderly professor with grey hair and glasses in a brown knit cardigan, in an armchair before tall "
       "bookshelves, holding up a glowing flask",
       level_up=lu("studied", 3, "professor_2"))
B.form("professor_2", "Professor Hearthwell, Senior Chemist", 3, 7, 8, [MOVE_KW, "overwhelm"],
       "Round Start: Study every enemy and deal 1 to all of them. Signature Move, Lab Bench (1 mana): Grant your strongest follower 2 "
       "Notebook keywords, Antidote, Overwhelm and +1|+1. Cleanse your allies. Level up: 6 Notebook keywords.",
       [rs(op("study", target="all_enemies")), rs(FUMES(1), cond=HAS_ENEMY)],
       "the grey-haired professor in glasses and a knit cardigan at a lab bench of bubbling glassware, a notebook "
       "full of glowing symbols open beside him",
       level_up=lu("studied", 6, "professor_3"))
B.form("professor_3", "Professor Hearthwell, Grand Formula", 3, 8, 10, [MOVE_KW, ANTIDOTE, "overwhelm"],
       "Round Start: Study every enemy, deal 2 to all of them and grant your followers Antidote. Signature Move, Grand "
       "Formula (1 mana): Grant your allies a Notebook keyword, Antidote, Overwhelm and +1|+1. Cleanse them.",
       [rs(op("study", target="all_enemies"), grant("all_allies", ANTIDOTE)), rs(FUMES(2), cond=HAS_ENEMY)],
       "the grey-haired professor in his cardigan raising a flask that pours out a swirling galaxy of glowing "
       "formulas, books flying open around him")
for c in B.cards:
    key = c["id"].split(":")[-1]
    if key in BENCH:
        c["move"] = BENCH[key]
ch.innate = [{"id": X + "power_field_notes", "name": "Field Notes", "rarity": "rare",
              "text": "Game Start: Open your Notebook. Every keyword on an enemy that comes into play is written in it.",
              "abilities": [gs(ctr("notebook_open"))]}]
B.unit("lab_assistant", "Lab Assistant", 1, 2, 4, [], "When summoned: Study the strongest enemy. Draw 1 if your "
                                                      "Notebook has 3+ keywords.",
       [ab("on_summon", op("study", target="strongest_enemy"), when(draw(1), cmp(NOTEBOOK, ">=", 3)))], "common",
       "a young lab assistant in a white coat holding a clipboard and a test tube", subtypes=KIN)
B.spell("litmus_test", "Litmus Test", 1, "burst", "Study an enemy. Grant an ally Antidote.",
        [op("study", target="chosen"), grant("chosen2", ANTIDOTE)], "common",
        "a strip of litmus paper changing colour in a test tube", targets=["enemy_unit", "ally_unit"])
B.spell("catalyst", "Catalyst", 2, "burst", "Grant an ally 2 keywords from your Notebook.",
        [op("grant_studied", target="chosen", count=2)], "common",
        "a single drop falling into a flask and setting off a bright reaction", target="ally_unit")
B.equipment("safety_goggles", "Safety Goggles", 1, 0, 2, ["spellshield", ANTIDOTE], "", [], "common",
            "a pair of scratched safety goggles on a lab bench")
B.spell("peer_review", "Peer Review", 2, "fast", "Study every enemy. Grant your followers +1|+0 for each 2 Notebook "
                                                "keywords this round.",
        [op("study", target="all_enemies"), temp("all_allies", {"div": [NOTEBOOK, 2]}, 0)], "common",
        "two scientists arguing over a chalkboard of formulas")
B.unit("research_fellow", "Research Fellow", 3, 4, 5, [ANTIDOTE], "When summoned: Grant me a Notebook keyword.",
       [ab("on_summon", op("grant_studied", target="self", count=1))], "common",
       "a research fellow in a lab coat holding up a glowing sample to the light", subtypes=KIN)
B.landmark("home_laboratory", "Home Laboratory", 3, "Round Start: Study every enemy. Grant your weakest ally a "
                                                    "Notebook keyword.",
           [rs(op("study", target="all_enemies"), op("grant_studied", target="weakest_ally", count=1))], "rare",
           "a garden shed turned into a laboratory, glassware glowing in the window")
B.champion_spell("titration", "Titration", 2, "burst", "Study an enemy. Grant an ally Antidote and 2 Notebook "
                                                       "keywords.",
                 [op("study", target="chosen"), grant("chosen2", ANTIDOTE),
                  op("grant_studied", target="chosen2", count=2)],
                 "a steady hand dripping a glowing liquid from a burette into a flask, drop by drop",
                 targets=["enemy_unit", "ally_unit"])
# support (8)
B.unit("bookworm", "Bookworm", 1, 2, 3, [], "When summoned: Study every enemy.",
       [ab("on_summon", op("study", target="all_enemies"))], "common",
       "a student hidden behind a tower of library books", subtypes=KIN, support=True)
B.spell("hypothesis", "Hypothesis", 1, "burst", "Draw 1. Study the strongest enemy.",
        [draw(1), op("study", target="strongest_enemy")], "common", "a chalk question mark on a blackboard",
        support=True)
B.unit("lab_technician", "Lab Technician", 3, 3, 4, [], "When summoned: Grant your other followers Antidote.",
       [ab("on_summon", grant("other_allies", ANTIDOTE))], "common",
       "a technician in goggles carefully pouring between two flasks", subtypes=KIN, support=True)
B.spell("neutralise", "Neutralise", 2, "fast", "Silence an enemy and deal 2 to it.",
        [op("silence", target="chosen"), dmg("chosen", 2)], "common", "a hissing green liquid neutralising a bubbling purple one",
        target="enemy_unit", support=True)
B.unit("absent_minded_genius", "Absent-Minded Genius", 4, 5, 5, [ANTIDOTE],
       "When summoned: Grant me 2 Notebook keywords.", [ab("on_summon", op("grant_studied", target="self", count=2))],
       "rare", "a scientist with wild hair and three pairs of glasses on his head", subtypes=KIN, support=True)
B.spell("eureka", "Eureka!", 3, "burst", "Draw 2. Grant your followers a Notebook keyword.",
        [draw(2), op("grant_studied", target="all_allies", count=1)], "rare",
        "a light bulb blazing over a messy desk at midnight", support=True)
B.unit("grad_student", "Grad Student", 2, 3, 3, [], "When summoned: Study the strongest enemy and grant me +1|+1.",
       [ab("on_summon", op("study", target="strongest_enemy"), perm("self", 1, 1))], "common",
       "a tired grad student with a coffee and a pile of papers", subtypes=KIN, support=True)
B.equipment("lab_coat", "Lab Coat", 2, 1, 3, [ANTIDOTE], "", [], "common",
            "a crisp white lab coat on a hook, stains on the sleeves", support=True)
for c in B.cards:
    if c["id"] == X + "neutralise":
        c["text"] = "Silence an enemy and deal 2 to it."
ch.deck = {X + "professor": 2, X + "titration": 2, X + "lab_assistant": 2, X + "grad_student": 2, X + "catalyst": 2,
           X + "absent_minded_genius": 2, X + "research_fellow": 2, X + "peer_review": 2, X + "bookworm": 2,
           X + "hypothesis": 2}
ch.reward_cards = [X + "home_laboratory", X + "litmus_test", X + "eureka", X + "safety_goggles"]
ch.stars = {
    1: S("Field Journal", "Game Start: Add 1 Notebook keyword toward my level-up... Study every enemy when you "
                          "summon a follower.",
         ab("ally_summoned", op("study", target="all_enemies"), perm("event_unit", 1, 1), cond=OTHER)),
    2: S("Pocket Protector", "Game Start: Gain 1 mana gem and create a Litmus Test in hand.",
         gs(gem(), create(X + "litmus_test"))),
    3: S("Controlled Experiment", "When you summon a follower, grant it a Notebook keyword and Overwhelm.",
         ab("ally_summoned", op("grant_studied", target="event_unit", count=1), grant("event_unit", "overwhelm"),
            cond=OTHER)),
    4: S("Peer-Reviewed", "When you summon a follower, grant it Antidote. Round Start: Cleanse your allies.",
         ab("ally_summoned", grant("event_unit", ANTIDOTE), cond=OTHER), rs(op("cleanse", target="all_allies"))),
    5: S("Applied Science", "Round Start: Grant your followers +1|+1 for each 2 Notebook keywords, up to 4.",
         rs(perm("all_allies", {"min": [{"div": [NOTEBOOK, 2]}, 4]}, {"min": [{"div": [NOTEBOOK, 2]}, 4]}))),
    6: S("Breakthrough", "Round Start: Grant every ally a Notebook keyword and +1|+1. Your allies have Antidote.",
         rs(op("grant_studied", target="all_allies", count=1), perm("all_allies", 1, 1), grant("all_allies", ANTIDOTE))),
}
for n, row in ch.stars.items():
    if n == 1:
        row.text = "When you summon a follower, study every enemy and grant the follower +1|+1."
ch.sig = ("Cracked Reading Glasses", 1, 2, ["spellshield", "regeneration"])
ch.relic = ("Battered Field Notebook", "Game Start: Study every enemy... When you summon a follower, grant it Antidote "
                                       "(once a round).",
            [ab("ally_summoned", grant("event_unit", ANTIDOTE), cond=OTHER, per_round=1)])
ch.relic = ("Battered Field Notebook", "When you summon a follower, grant it Antidote (once a round).", ch.relic[2])
ch.mark3 = ("Mark of the Chemist", "Every trick written down. Every trick undone.",
            "When an ally with Antidote kills a unit, draw 1 (once a round).",
            [ab("ally_kills", draw(1), cond=cond("event_unit_has_keyword", keyword=ANTIDOTE), per_round=1)])
ch.mark6 = ("Mark of the Grand Formula", "Simple, once you know the answer.",
            "Round End: If your Notebook has 6+ keywords, grant your allies +1|+1.",
            [re_(perm("all_allies", 1, 1), cond=cmp(NOTEBOOK, ">=", 6))])
ch.item = dict(slug="glowing_flask", name="Glowing Flask", rarity="rare", slots=["unit"],
               text="+1|+1. Antidote.", power=1, health=1, keywords=[ANTIDOTE],
               look="a round glass flask with a cork, glowing green liquid swirling inside", arch="engine")
ch.level_items = level_items(("lab_assistant", "Lab Assistants", WHET), ("titration", "Titrations", INSIGHT),
                             ("research_fellow", "Research Fellows", VEST), ("catalyst", "Catalysts", THRIFT),
                             ("bookworm", "Bookworms", PULSE))
ch.story = [("Field Notes", "Strange creatures are crawling out of {adventure}. The Professor wants to study them.",
             "He filled a whole notebook, then brewed something that sent them all back where they came from."),
            ("The Formula", "A rival scientist in {adventure} claims to have a better formula.",
             "It wasn't better. The Professor explained why, at length, with diagrams."),
            ("Lab Accident", "Something escaped from a laboratory in {adventure}. It's learning fast.",
             "It learned fast. The Professor learned faster."),
            ("Grand Formula", "Every trick in the Realms is on show in {adventure}. The Professor brings a pencil.",
             "He wrote them all down, and the last page of the Notebook finally said: solved.")]
ch.look = ("an elderly professor with grey hair and glasses in a brown knit cardigan, holding a glowing flask",
           "a cosy study lined with tall bookshelves and an armchair")
ch.final_look = "an elderly professor raising a flask that pours out a galaxy of glowing formulas"
ch.star_motif = "an open notebook with a flask drawn on the page"
ch.relic_look = "a battered leather field notebook stuffed with notes, a pencil through its spine"

# =====================================================================================================================
# 8. Drystan Fairweather and Evelune: Lessons teach his daughter keywords for the whole adventure; she grows up.
# =====================================================================================================================
EVE, EVE2, EVE3 = X + "evelune", X + "evelune_2", X + "evelune_3"
TORCH = "torchbearer"
LESSONS = 'lesson'


def lesson(key, name, cost, kw, p, h, look, extra_text="", extra=()):
    """A Lesson: Evelune (and every later form of her) learns a keyword and stats for the whole adventure."""
    text = "Teach Evelune %s%s Everywhere for this adventure." % (("+%d|+%d and " % (p, h)) if (p or h) else "",
                                                       B_KW_NAMES[kw])
    eff = [grant("all_allies", kw, with_subtype=TORCH, everywhere=True, scope="adventure")]
    if p or h:
        eff.append(perm("all_allies", p, h, with_subtype=TORCH, everywhere=True, scope="adventure"))
    eff += [ctr("lessons"), perm("ally_champions", 1, 1)] + list(extra)
    return B.spell(key, name, cost, "burst", text + " Grant your champions +1|+1." + extra_text, eff, "common", look,
                   subtypes=["lesson"])


B_KW_NAMES = {"challenger": "Challenger", "lifesteal": "Lifesteal", "regeneration": "Regeneration", "tough": "Tough",
              "fearsome": "Fearsome", "elusive": "Elusive", "deathless": "Deathless", "quick_attack": "Quick Attack"}
# Drystan, level 3 (2026-12-10 buff): a new Lesson in hand instead of a draw, so his 0-cost Lessons no longer run the
# deck out by round 5.
NEW_LESSON = op("choose_random", options=[[create(X + k)] for k in
                                          ("lesson_courage", "lesson_kindness", "lesson_patience", "lesson_stand_tall",
                                           "lesson_never_give_up")])
GROW = lambda into: ab("champion_levels_up", op("transform", target="self", card=X + into, keep=True))
ch = B.champion("drystan", "Drystan Fairweather", "Passing the Torch", FO, "a classroom after hours",
                "Drystan teaches by day and spends every evening teaching his daughter too. His best lessons "
                "were never on the timetable: be brave, be kind, never give up. Every one of them sticks, and one day "
                "she will carry the torch further than he ever could.",
                "midrange", ["growth", "engine"], "beginner", ["empower", "spells"], "kin", "sun")
B.form("drystan", "Drystan Fairweather", 3, 3, 4, [],
       "When summoned: Summon Little Evelune. When you teach a Lesson: Grant me +1|+1. Level up: Teach 3 Lessons.",
       [ab("on_summon", summon(EVE)), ab("spell_cast", perm("self", 1, 1), cond=sub_is("lesson"))],
       "a friendly teacher with short ginger hair and a ginger beard, a tweed jacket and chalk on his fingers, in a "
       "classroom after hours",
       level_up=lu("lessons", 3, "drystan_2"))
B.form("drystan_2", "Drystan, Head of Year", 3, 4, 5, [],
       "When summoned: Summon Little Evelune if she isn't here. When you teach a Lesson: Grant me and Evelune +1|+1. "
       "Round Start: Your Lessons cost 1 less. Level up: Teach 6 Lessons.",
       [ab("on_summon", summon(EVE), cond=no_sub(TORCH)),
        ab("spell_cast", perm("self", 1, 1), perm("all_allies", 1, 1, with_subtype=TORCH), cond=sub_is("lesson")),
        rs(op("reduce_cost", cards="hand_subtype:lesson", amount=1))],
       "the ginger-bearded teacher in tweed walking a corridor of lockers with a stack of marking, a proud smile",
       level_up=lu("lessons", 6, "drystan_3"))
B.form("drystan_3", "Drystan, the Old Hand", 3, 7, 7, ["overwhelm"],
       "When summoned: Summon Evelune if she isn't here. When you teach a Lesson: Grant me and Evelune +2|+2 and "
       "create a random Lesson in hand. Round Start: Your Lessons cost 1 less.",
       [ab("on_summon", summon(EVE3), cond=no_sub(TORCH)),
        ab("spell_cast", perm("self", 2, 2), perm("all_allies", 2, 2, with_subtype=TORCH), NEW_LESSON,
           cond=sub_is("lesson")),
        rs(op("reduce_cost", cards="hand_subtype:lesson", amount=1))],
       "the ginger-bearded teacher, a little greyer, handing a glowing lantern-torch to his grown-up daughter at "
       "sunrise")
B.unit("evelune", "Little Evelune", 1, 1, 2, [],
       "When your champion levels up, I grow up and keep everything I've learned.", [GROW("evelune_2")], "rare",
       "a little brown-haired girl in a pale blue puffy coat holding a crayon drawing, storybook style",
       subtypes=["kin", TORCH], token=True)
B.unit("evelune_2", "Evelune, the Student", 3, 3, 3, [],
       "When your champion levels up, I grow up and keep everything I've learned.", [GROW("evelune_3")], "rare",
       "a brown-haired schoolgirl with a school bag and a book, walking to school in autumn leaves, storybook style",
       subtypes=["kin", TORCH], token=True)
B.unit("evelune_3", "Evelune Fairweather, Torchbearer", 5, 6, 6, ["overwhelm"], "When I attack: Grant your allies +1|+1.",
       [ab("on_attack", perm("other_allies", 1, 1))], "epic",
       "a brown-haired young woman in a long coat carrying a glowing lantern-torch up a hill at dawn",
       subtypes=["kin", TORCH], token=True)
lesson("lesson_courage", "Lesson: Courage", 1, "challenger", 1, 1, "a small girl standing up to a big shadow")
lesson("lesson_kindness", "Lesson: Kindness", 1, "lifesteal", 0, 1, "a child sharing an umbrella in the rain")
lesson("lesson_patience", "Lesson: Patience", 1, "regeneration", 0, 2, "a child watering a seedling in a pot")
lesson("lesson_stand_tall", "Lesson: Stand Tall", 2, "tough", 1, 2, "a girl standing straight on a school stage")
lesson("lesson_never_give_up", "Lesson: Never Give Up", 2, "deathless", 1, 1,
       "a child getting back on a bicycle after a fall")
B.unit("teaching_assistant", "Teaching Assistant", 2, 2, 3, [], "When you teach a Lesson: Grant me +1|+1.",
       [ab("spell_cast", perm("self", 1, 1), cond=sub_is("lesson"))], "common",
       "a teaching assistant handing out worksheets with a smile", subtypes=KIN)
B.champion_spell("parents_evening", "Parents' Evening", 3, "slow",
                 "Teach Evelune +2|+2 Everywhere for this adventure. Draw a Lesson. Summon Little Evelune if she isn't here.",
                 [when(summon(EVE), no_sub(TORCH)),
                  perm("all_allies", 2, 2, with_subtype=TORCH, everywhere=True, scope="adventure"),
                  op("draw", amount=1, subtype="lesson")],
                 "a father and his little daughter at a school table covered in drawings, a teacher's report glowing")
# support (8)
lesson("lesson_speak_up", "Lesson: Speak Up", 1, "fearsome", 1, 0, "a girl raising her hand high in class")
lesson("lesson_look_both_ways", "Lesson: Look Both Ways", 2, "elusive", 1, 1,
       "a child holding a parent's hand at a zebra crossing")
for c in B.cards[-2:]:
    c["support_of"] = ch.cid
    ch.card_ids.remove(c["id"])
    ch.support_ids.append(c["id"])
B.unit("school_crossing_warden", "Crossing Warden", 2, 2, 4, [], "When summoned: Grant Evelune +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1, with_subtype=TORCH))], "common",
       "a crossing warden in a bright coat holding up a lollipop sign", subtypes=KIN, support=True)
B.spell("gold_star", "Gold Star", 1, "burst", "Grant an ally +2|+2.", [perm("chosen", 2, 2)], "common",
        "a shiny gold star sticker on a page of homework", target="ally_unit", support=True)
B.unit("head_teacher", "Head Teacher", 4, 4, 5, [], "When summoned: Draw a Lesson.",
       [ab("on_summon", op("draw", amount=1, subtype="lesson"))], "rare",
       "a head teacher in a cardigan at a school gate", subtypes=KIN, support=True)
B.spell("bedtime_story", "Bedtime Story", 2, "burst", "Heal your allies 2 and draw 1.",
        [heal("all_allies", 2), draw(1)], "common", "a dad reading a picture book by a night light", support=True)
B.unit("school_friend", "School Friend", 1, 2, 1, [], "When you teach a Lesson: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0), cond=sub_is("lesson"))], "common",
       "a giggling school friend with a backpack and odd socks", subtypes=KIN, support=True)
B.spell("report_card", "Report Card", 3, "slow", "Teach Evelune +1|+1 Everywhere for this adventure. Grant your allies +1|+1.",
        [perm("all_allies", 1, 1, with_subtype=TORCH, everywhere=True, scope="adventure"), perm("all_allies", 1, 1)],
        "rare", "a school report card covered in gold stars", support=True)
ch.deck = {X + "drystan": 2, X + "parents_evening": 2, X + "lesson_courage": 2, X + "lesson_kindness": 2,
           X + "lesson_patience": 2, X + "lesson_stand_tall": 2, X + "teaching_assistant": 2,
           X + "lesson_never_give_up": 2, X + "school_crossing_warden": 2, X + "gold_star": 2}
ch.reward_cards = [X + "head_teacher", X + "report_card", X + "lesson_speak_up"]
ch.stars = {
    1: S("Homework Club", "Game Start: Add 1 Lesson toward my level-up. When you teach a Lesson, grant Evelune +1|+1.",
         gs(ctr("lessons")), ab("spell_cast", perm("all_allies", 1, 1, with_subtype=TORCH), cond=sub_is("lesson"))),
    2: S("School Run", "Game Start: Gain 1 mana gem and create a Lesson: Courage in hand.",
         gs(gem(), create(X + "lesson_courage"))),
    3: S("Teacher's Pet", "When you teach a Lesson, draw 1 (once a round) and grant Evelune +1|+0.",
         ab("spell_cast", draw(1), cond=sub_is("lesson"), per_round=1),
         ab("spell_cast", perm("all_allies", 1, 0, with_subtype=TORCH), cond=sub_is("lesson"))),
    4: S("Lessons for Everyone", "When you teach a Lesson, grant your other followers +1|+1.",
         ab("spell_cast", perm("all_allies", 1, 1, without_subtype=TORCH), cond=sub_is("lesson"))),
    5: S("Proud Dad", "Round Start: Your Lessons in hand cost 1 less.",
         rs(op("reduce_cost", cards="hand_subtype:lesson", amount=1))),
    6: S("Pass the Torch", "When Evelune attacks, grant her +3|+3 and your other allies +1|+1.",
         ab("ally_attacks", perm("event_unit", 3, 3), perm("other_allies", 1, 1), cond=sub_is(TORCH))),
}
ch.sig = ("Stick of Chalk", 1, 2, ["challenger", "regeneration"])
ch.relic = ("Hand-Drawn Card", "When you teach a Lesson, grant your champions +1|+1 and heal your allies 1.",
            [ab("spell_cast", perm("ally_champions", 1, 1), heal("all_allies", 1), cond=sub_is("lesson"))])
ch.mark3 = ("Mark of the Teacher", "The best lessons aren't on the timetable.",
            "When you summon Evelune, teach her +1|+1 Everywhere for this adventure.",
            [ab("ally_summoned", perm("event_unit", 1, 1, everywhere=True, scope="adventure"), cond=sub_is(TORCH))])
ch.mark6 = ("Mark of the Torch", "One day she'll carry it further than he ever could.",
            "Round Start: Grant Evelune Overwhelm and +1|+1.",
            [rs(grant("all_allies", "overwhelm", with_subtype=TORCH), perm("all_allies", 1, 1, with_subtype=TORCH))])
ch.item = dict(slug="school_lanyard", name="School Lanyard", rarity="rare", slots=["unit"],
               text="+1|+1. When you teach a Lesson: Grant me +1|+0.", power=1, health=1,
               abilities=[ab("spell_cast", perm("self", 1, 0), cond=sub_is("lesson"))],
               look="a school lanyard with a laminated pass and a tiny lantern charm", arch="empower")
ch.level_items = level_items(("teaching_assistant", "Teaching Assistants", WHET), ("lesson_courage",
                                                                                   "Lessons: Courage", INSIGHT),
                             ("school_crossing_warden", "Crossing Wardens", VEST), ("lesson_stand_tall",
                                                                                    "Lessons: Stand Tall", THRIFT),
                             ("head_teacher", "Head Teachers", PULSE))
ch.story = [("First Day", "Evelune's first day at school, and the school bus has gone missing in {adventure}.",
             "They found the bus. Evelune told everyone at school she rode a monster there."),
            ("After Hours", "Drystan's classroom is haunted by something from {adventure}. It wants a lesson.",
             "It got one: about manners. It now waits politely outside the door."),
            ("Growing Up", "Evelune wants to go to {adventure} by herself. Drystan wants to go with her.",
             "He let her lead. He only stepped in once, and she pretended not to notice."),
            ("Passing the Torch", "The last lesson Drystan has to teach is waiting at the end of {adventure}.",
             "He handed her the torch at the top of the hill. She carried it all the way home.")]
ch.look = ("a friendly teacher with short ginger hair and a ginger beard, a tweed jacket and chalk on his fingers, "
           "with his little brown-haired daughter in a pale blue puffy coat", "a classroom after hours, rain on the "
                                                                                "windows")
ch.final_look = "a ginger-bearded teacher handing a glowing lantern-torch to his grown-up daughter at sunrise"
ch.star_motif = "a lantern-torch over an open school book"
ch.relic_look = "a child's hand-drawn card with a stick-figure dad and daughter, crayon hearts"

# =====================================================================================================================
# General reward cards (reward_pool), two per champion.
# =====================================================================================================================
B.use("jarek")
B.unit("roll_of_carpet", "Roll of Carpet", 2, 1, 5, ["tough"], "", [], "common",
       "a heavy roll of carpet standing on its end in a hallway", subtypes=KIN, general=True)
B.spell("wipe_your_feet", "Wipe Your Feet", 1, "burst", "Lay a Doormat under an ally. Draw 1.",
        [op("mark_spot", target="chosen", keyword=DOORMAT), draw(1)], "common",
        "muddy boots on a welcome doormat", target="ally_unit", general=True)
B.use("juleth")
B.unit("nosy_neighbour", "Nosy Neighbour", 2, 2, 3, [], "When summoned: Mark a Polish on the enemy's next empty spot.",
       [ab("on_summon", spot(POLISH))], "common", "a nosy neighbour peeking through net curtains", subtypes=KIN,
       general=True)
B.spell("slippery_when_wet", "Slippery When Wet", 2, "burst", "Mark 2 Wet Floors on the enemy's empty spots.",
        [spot(WET_FLOOR, count=2)], "common", "a yellow warning sign on a gleaming wet floor", general=True)
B.use("professor")
B.unit("chemistry_teacher", "Chemistry Teacher", 3, 3, 3, [ANTIDOTE], "When summoned: Study the strongest enemy.",
       [ab("on_summon", op("study", target="strongest_enemy"))], "common",
       "a chemistry teacher in goggles holding up a colourful flask", subtypes=KIN, general=True)
B.spell("trial_and_error", "Trial and Error", 2, "burst", "Grant an ally a Notebook keyword and +1|+1.",
        [op("grant_studied", target="chosen", count=1), perm("chosen", 1, 1)], "common",
        "a row of test tubes, one fizzing over", target="ally_unit", general=True)
B.use("drystan")
B.unit("supply_teacher", "Supply Teacher", 2, 2, 3, [], "When summoned: Draw a Lesson.",
       [ab("on_summon", op("draw", amount=1, subtype="lesson"))], "common",
       "a slightly lost supply teacher holding a register", subtypes=KIN, general=True)
B.spell("school_trip", "School Trip", 2, "burst", "Grant your followers +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "common", "a line of children in hi-vis vests on a museum trip",
        general=True)

for c in B.cards:
    if c["type"] == "unit":
        subs = c.setdefault("subtypes", [])
        if "kin" not in subs:
            subs.insert(0, "kin")
