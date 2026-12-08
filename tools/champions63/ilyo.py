"""Master Ilyo Stillwater (Starweald, Expansion 1; design-space champion 2026-12-08): Signature Move. While Ilyo is on
the board you have a move button: once a round, pay its cost and the move happens at once, like a Burst spell (card
field "move" {name, cost, text, effects} on each form; action {"type": "move"}; Combat.can_move; trigger
signature_move; counter moves; op extra_moves for more uses a round). Engine: tests/suites/mechanics_batch3.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "ilyo")
SW = "Starweald"
MOVED = "signature_move"

MOVE = B.keyword("signature_move", "Signature Move",
                 "While I'm on the board, you have my move: once a round, pay its cost to use it at once.",
                 glyph="an open palm with a ring of motion lines around it", look="wind", ai_value=0.0)

MOVES = {
    "ilyo": {"name": "Palm Strike", "cost": 1, "text": "Deal 1 to the strongest enemy. Grant Ilyo +1|+0.",
             "effects": [dmg("strongest_enemy", 1), perm("self", 1, 0)]},
    "ilyo_2": {"name": "Flowing Palm", "cost": 1, "text": "Deal 2 to the strongest enemy. Grant Ilyo +1|+1.",
               "effects": [dmg("strongest_enemy", 2), perm("self", 1, 1)]},
    "ilyo_3": {"name": "Thousand Palms", "cost": 2,
               "text": "Deal 2 to all enemies. Grant Ilyo +1|+1 and your other allies +1|+0.",
               "effects": [dmg("all_enemies", 2), perm("self", 1, 1), perm("other_allies", 1, 0)]},
}

ch = B.champion("ilyo", "Master Ilyo Stillwater", "The Still Palm", SW, "the mountain dojo of the Quiet Stars",
                "Master Ilyo has taught the same move for sixty years. It looks like nothing: an open palm, a single "
                "step. Students laugh at it once. Then they spend the rest of their lives practising it.",
                "tempo", ["growth", "removal"], "beginner", ["empower", "removal"], "monk", "sun")
B.form("ilyo", "Master Ilyo Stillwater", 3, 3, 5, [MOVE],
       "Signature Move, Palm Strike (1 mana): Deal 1 to the strongest enemy. Grant me +1|+0. Level up: You've used "
       "your move 2 times.", [],
       "a small wiry old master with a long white topknot and a drooping white moustache, in a sleeveless rust-red training gi, balanced on one foot on a wooden post above a misty river",
       level_up=lu("moves", 2, "ilyo_2"))
B.form("ilyo_2", "Ilyo, the Flowing Palm", 3, 4, 6, [MOVE],
       "Signature Move, Flowing Palm (1 mana): Deal 2 to the strongest enemy. Grant me +1|+1. Level up: You've used "
       "your move 5 times.", [],
       "the wiry old master with the white topknot and rust-red gi striking with one palm, a ripple of air flattening the river reeds",
       level_up=lu("moves", 5, "ilyo_3"))
B.form("ilyo_3", "Ilyo, the Still Palm", 3, 6, 8, [MOVE, "elusive"],
       "Signature Move, Thousand Palms (2 mana): Deal 2 to all enemies. Grant me +1|+1 and your other allies "
       "+1|+0.", [],
       "the wiry old master with the white topknot and rust-red gi standing on the water itself as a thousand glowing palm prints fill the air, stars above")
for c in B.cards:   # B.form takes no extra fields: each form carries its own move
    key = c["id"].split(":")[-1]
    if key in MOVES:
        c["move"] = MOVES[key]

# own cards
B.unit("temple_novice", "Temple Novice", 1, 2, 3, [], "When your champion uses its Signature Move: Grant me +1|+1.",
       [ab(MOVED, perm("self", 1, 1))], "common", "a young novice monk with a shaved head copying a master's stance",
       subtypes=["monk"])
B.unit("still_water_disciple", "Still-Water Disciple", 2, 3, 4, [],
       "When your champion uses its Signature Move: Draw 1.", [ab(MOVED, draw(1), per_round=1)], "common",
       "a disciple balancing on one foot on a stone in a still pond", subtypes=["monk"])
B.unit("temple_bell_ringer", "Temple Bell Ringer", 2, 4, 3, [], "When summoned: Grant your champions +1|+0.",
       [ab("on_summon", perm("ally_champions", 1, 0))], "common",
       "a monk swinging a log to ring a huge bronze temple bell", subtypes=["monk"])
B.spell("centre_yourself", "Centre Yourself", 2, "burst", "Grant your champions +1|+1. Draw 1.",
        [perm("ally_champions", 1, 1), draw(1)], "common",
        "a young monk balancing a cup of tea on his head on a narrow stone bridge over a waterfall")
B.spell("rising_kick", "Rising Kick", 2, "fast", "Deal 3 to an enemy. Grant your strongest ally +1|+0 this round.",
        [dmg("chosen", 3), temp("strongest_ally", 1, 0)], "common",
        "a monk's foot rising in a perfect arc, a trail of starlight behind it", target="enemy_unit")
B.spell("one_more_lesson", "One More Lesson", 3, "burst", "For the rest of this battle, use your Signature Move 1 more time "
        "each round. Draw 1.", [op("extra_moves", amount=1), draw(1)], "epic",
        "an old master holding up one finger to a tired student at sunset")
B.landmark("quiet_star_dojo", "Quiet Star Dojo", 3,
           "When your champion uses its Signature Move: Grant all allies +1|+0.", [ab(MOVED, perm("all_allies", 1, 0))],
           "rare", "a wooden dojo on a mountain ledge under a sky full of quiet stars")
B.unit("wandering_master", "Wandering Master", 4, 5, 5, [], "When your champion uses its Signature Move: Grant me "
       "+2|+0 this round.", [ab(MOVED, temp("self", 2, 0))], "rare",
       "a travelling monk with a straw hat and staff, stepping lightly over a rope bridge", subtypes=["monk"])
B.champion_spell("the_open_palm", "The Open Palm", 2, "burst",
                 "Deal 2 to the strongest enemy. Grant your champions +1|+1.",
                 [dmg("strongest_enemy", 2), perm("ally_champions", 1, 1)],
                 "an open palm stopping a falling blade in mid-air, a ring of light spreading out")

# support cards (8)
B.unit("practice_dummy", "Practice Dummy", 1, 1, 5, ["tough"], "When your champion uses its Signature Move: Grant "
       "me +1|+0.", [ab(MOVED, perm("self", 1, 0))], "common",
       "a battered straw training dummy in a dojo yard", support=True, subtypes=["construct"])
B.unit("tea_master", "Tea Master", 2, 3, 4, [], "When your champion uses its Signature Move: Heal it 2.",
       [ab(MOVED, op("heal", target="event_unit", amount=2))], "common",
       "an old monk pouring tea with perfect stillness", support=True, subtypes=["monk"])
B.spell("form_practice", "Form Practice", 1, "burst", "Grant an ally +2|+1. Draw 1.",
        [perm("chosen", 2, 1), draw(1)], "common", "a row of students practising the same stance in the morning mist",
        target="ally_unit", support=True)
B.spell("deflecting_palm", "Deflecting Palm", 2, "fast", "Grant an ally Barrier this round. Deal 1 to the strongest "
        "enemy.", [grant("chosen", "barrier", "round"), dmg("strongest_enemy", 1)], "common",
        "an open palm turning an arrow aside", target="ally_unit", support=True)
B.landmark("stone_garden", "Stone Garden", 1, "Round Start: Grant your champions +1|+0.",
           [rs(perm("ally_champions", 1, 0))], "common", "a raked stone garden around three mossy boulders",
           support=True)
B.unit("senior_student", "Senior Student", 3, 4, 4, [], "When your champion uses its Signature Move: Grant me "
       "+1|+1.", [ab(MOVED, perm("self", 1, 1))], "common", "a confident young monk in a black belt and grey robes",
       support=True, subtypes=["monk"])
B.unit("mountain_hermit", "Mountain Hermit", 4, 4, 6, [], "When summoned: Draw 1. Grant your champions +1|+1.",
       [ab("on_summon", draw(1), perm("ally_champions", 1, 1))], "rare",
       "a hermit with a long grey beard sitting in a cave mouth high on a mountain", support=True, subtypes=["monk"])
B.spell("perfect_form", "Perfect Form", 4, "slow", "Grant all allies +1|+1. Grant your champions Elusive.",
        [perm("all_allies", 1, 1), grant("ally_champions", "elusive")], "rare",
        "a whole dojo moving in one perfect motion under the stars", support=True)

ch.deck = {X + "ilyo": 2, X + "the_open_palm": 2, X + "temple_novice": 2, X + "still_water_disciple": 2,
           X + "temple_bell_ringer": 2, X + "centre_yourself": 2, X + "rising_kick": 2, X + "tea_master": 2,
           X + "form_practice": 2, X + "senior_student": 2}
ch.reward_cards = [X + "one_more_lesson", X + "quiet_star_dojo", X + "wandering_master"]

ch.stars = {
    1: S("First Lesson", "Game Start: Create a Temple Novice in hand. Ilyo counts 1 move toward his level-up.",
         gs(create(X + "temple_novice"), ctr("moves", 1))),
    2: S("Morning Tea", "Game Start: Gain 1 mana gem and create a Centre Yourself in hand.",
         gs(gem(), create(X + "centre_yourself"))),
    3: S("Echoing Palm", "When your champion uses its Signature Move: Deal 1 to the weakest enemy and grant your "
         "monks +1|+0.", ab(MOVED, dmg("weakest_enemy", 1), perm("all_allies", 1, 0, with_subtype="monk"))),
    4: S("Two Breaths", "Game Start: You may use your Signature Move 1 more time each round.",
         gs(op("extra_moves", amount=1))),
    5: S("Students Follow", "When your champion uses its Signature Move: Grant your other allies +0|+1.",
         ab(MOVED, perm("other_allies", 0, 1))),
    6: S("The Endless Form", "When your champion uses its Signature Move: Grant it +2|+2 and Overwhelm.",
         ab(MOVED, perm("event_unit", 2, 2), grant("event_unit", "overwhelm"))),
}
ch.alone3 = True
ch.sig = ("Worn Prayer Beads", 2, 2, ["barrier"])
ch.sig_text = "+2|+2 and Barrier. When I attack: Grant your monks +1|+1."
ch.sig_abilities = [ab("on_attack", perm("all_allies", 1, 1, with_subtype="monk"))]
ch.relic = ("Master's Walking Stick", "Game Start: Summon a Temple Novice.", [gs(summon(X + "temple_novice"))])
ch.mark3 = ("Mark of the Still Palm", "One move, sixty years.",
            "When your champion uses its Signature Move: Grant your champions +1|+0.",
            [ab(MOVED, perm("ally_champions", 1, 0))])
ch.mark6 = ("Mark of the Thousand Palms", "He never learned a second move. He never needed one.",
            "When your champion uses its Signature Move: Grant all allies +1|+1.",
            [ab(MOVED, perm("all_allies", 1, 1))])
ch.item = dict(slug="dojo_sash", name="Dojo Sash", rarity="rare", slots=["unit"],
               text="When your champion uses its Signature Move: Grant me +1|+0.",
               look="a faded grey sash tied in a simple knot", arch="empower", abilities=[ab(MOVED, perm("self", 1, 0))])
ch.level_items = level_items(("temple_novice", "Temple Novice", VEST), ("still_water_disciple", "Still-Water Disciple",
                                                                       WHET),
                             ("temple_bell_ringer", "Temple Bell Ringer", VEST), ("rising_kick", "Rising Kick", THRIFT),
                             ("centre_yourself", "Centre Yourself", INSIGHT))
ch.story = [("The Rude Student", "A loud young fighter in {adventure} wants to test the old master.",
             "Ilyo raised one palm. The fighter is his student now. He sweeps the dojo."),
            ("The Bandit Pass", "Bandits hold the mountain pass of {adventure}.",
             "Ilyo walked through. Behind him, the bandits sat down to think about their lives."),
            ("The Rival School", "A rival dojo in {adventure} teaches a hundred moves.",
             "They showed him all hundred. He showed them one."),
            ("The Still Point", "At the heart of {adventure} is a storm that never stops.",
             "Ilyo stepped into the eye of it and stood still. The storm stopped to watch.")]
ch.look = ("a small wiry old master with a long white topknot and drooping white moustache in a rust-red training gi",
           "a mountain dojo under a sky full of quiet stars")
ch.final_look = "the wiry old master with the white topknot and rust-red gi standing on the water itself as a thousand glowing palm prints fill the air, stars above"
ch.star_motif = "an open palm inside a ring of stars"
ch.relic_look = "a smooth old wooden walking stick wrapped in a grey cloth"

# general reward cards
B.unit("dojo_sparring_partner", "Dojo Sparring Mate", 2, 2, 3, [], "When summoned: Grant your champions +1|+0.",
       [ab("on_summon", perm("ally_champions", 1, 0))], "common",
       "a young fighter in padded gloves bowing before a sparring match", general=True, subtypes=["monk"])
B.spell("moment_of_stillness", "Moment of Stillness", 1, "burst", "Grant an ally +1|+2 this round. Draw 1.",
        [temp("chosen", 1, 2), draw(1)], "common", "a single drop of water hanging still above a pond",
        target="ally_unit", general=True)
