"""Aurick Tonewell (Saltspire, Expansion 1; design-space champion 2026-12-08): Harmonize. Your cheapest followers whose
costs add up to N leave the board and become one great singer of the deep (op harmonize {total, card}; nothing happens
if all your followers together fall short). Counter harmonized. Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "aurick")
SS = "Saltspire"

HARMONIZE = B.keyword("harmonize", "Harmonize",
                      "Harmonize N: Your cheapest followers whose costs add up to N or more leave the board and become "
                      "one great singer. If they fall short, nothing happens.",
                      glyph="three musical notes joining into one large glowing note", look="tide", ai_value=0.0)


def harm(total, card):
    return op("harmonize", total=total, card=X + card)


ch = B.champion("aurick", "Aurick Tonewell", "The Shanty-Master", SS, "the singing docks of Tonewell Bay",
                "Aurick leads the loudest crew on the coast. One sailor singing is a sailor; a whole crew singing in "
                "tune is something the sea itself comes up to hear, and it has very large teeth.",
                "combo", ["swarm", "growth"], "intermediate", ["swarm", "giants"], "pirate", "wave")
B.form("aurick", "Aurick Tonewell", 3, 3, 3, [HARMONIZE],
       "When summoned: Summon a Cabin Tenor. Level up: You've Harmonized once.",
       [ab("on_summon", summon(X + "cabin_tenor"))],
       "a barrel-chested sea captain with a grey beard conducting with a fish-bone baton, mouth open in song",
       level_up=lu("harmonized", 1, "aurick_2"))
B.form("aurick_2", "Aurick, Voice of the Crew", 3, 4, 4, [HARMONIZE],
       "When summoned: Summon a Cabin Tenor. Round Start: Harmonize 4 into a Sea Chorus. Level up: You've Harmonized "
       "3 times.",
       [ab("on_summon", summon(X + "cabin_tenor")), rs(harm(4, "sea_chorus"))],
       "the sea captain on a ship's prow leading a whole crew in song as the waves rise",
       level_up=lu("harmonized", 3, "aurick_3"))
B.form("aurick_3", "Aurick, Caller of the Deep", 3, 6, 6, [HARMONIZE, "overwhelm"],
       "Round Start: Summon a Cabin Tenor, then Harmonize 6 into a Leviathan Choir. Grant all allies +1|+1.",
       [rs(summon(X + "cabin_tenor"), harm(6, "leviathan_choir"), perm("all_allies", 1, 1))],
       "the sea captain singing on a storm-tossed deck as a colossal singing leviathan rises from the waves")

# what they become
B.unit("shanty_crew", "Shanty Crew", 3, 4, 3, ["quick_attack"], "", [], "common",
       "four sailors arm in arm singing, one with a squeezebox", token=True, subtypes=["pirate"])
B.unit("sea_chorus", "Sea Chorus", 4, 5, 5, ["elusive"], "", [], "rare",
       "a ring of glowing sea spirits singing above the waves", token=True, subtypes=["deepkin"])
B.unit("leviathan_choir", "Leviathan Choir", 8, 9, 9, ["overwhelm", "tough"], "", [], "epic",
       "a colossal whale-like sea beast singing, its song a visible ripple across the sea", token=True,
       subtypes=["deepkin"])

# own cards
B.unit("cabin_tenor", "Cabin Tenor", 1, 2, 2, [], "", [], "common",
       "a skinny cabin boy singing high with his hat in his hand", subtypes=["pirate"])
B.unit("bosun_baritone", "Bosun Baritone", 2, 2, 3, [], "When summoned: Summon a Cabin Tenor.",
       [ab("on_summon", summon(X + "cabin_tenor"))], "common",
       "a broad bosun singing deep with a coil of rope over his shoulder", subtypes=["pirate"])
B.unit("lantern_alto", "Lantern Alto", 2, 2, 2, [], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "common",
       "a sailor woman singing with a lantern held high on a dark deck", subtypes=["pirate"])
B.spell("sing_together", "Sing Together", 2, "slow", "Harmonize 4 into a Sea Chorus.", [harm(4, "sea_chorus")],
        "common", "sailors and sea spirits singing one note together, a light rising between them", kw=[HARMONIZE])
B.spell("grand_crescendo", "Grand Crescendo", 4, "slow", "Harmonize 6 into a Leviathan Choir.",
        [harm(6, "leviathan_choir")], "rare", "a whole harbour singing as a giant sea beast surfaces", kw=[HARMONIZE])
B.spell("tuning_fork", "Tuning Fork", 1, "burst", "Create 2 Cabin Tenors in hand.", [create(X + "cabin_tenor", 2)],
        "common", "a silver tuning fork humming above a ship's wheel")
B.landmark("singing_docks", "Singing Docks", 3, "Round Start: Summon a Cabin Tenor.",
           [rs(summon(X + "cabin_tenor"))], "rare", "a busy dock at dusk where every worker is singing")
B.unit("old_salt_soloist", "Old Salt Soloist", 3, 3, 3, [],
       "When summoned: If you have 3 or more allies, Harmonize 3 into a Shanty Crew.",
       [ab("on_summon", when(harm(3, "shanty_crew"), cmp({"count": "allies"}, ">=", 3)))], "common",
       "an old sailor with a wooden leg singing a solo, eyes closed", subtypes=["pirate"])
B.champion_spell("call_and_answer", "Call and Answer", 2, "slow",
                 "Summon 2 Cabin Tenors. Harmonize 2 into a Shanty Crew.",
                 [summon(X + "cabin_tenor", 2), harm(2, "shanty_crew")],
                 "a captain calling out a line of song and a whole crew answering")

# support cards (8)
B.unit("deck_hummer", "Deck Hummer", 1, 1, 2, [], "When summoned: Create a Cabin Tenor in hand.",
       [ab("on_summon", create(X + "cabin_tenor"))], "common", "a young sailor humming while scrubbing the deck",
       support=True, subtypes=["pirate"])
B.unit("rope_chanter", "Rope Chanter", 2, 3, 2, [], "Last Breath: Summon a Cabin Tenor.",
       [ab("on_death", summon(X + "cabin_tenor"))], "common",
       "a sailor chanting a rhythm while hauling a rope", support=True, subtypes=["pirate"])
B.spell("in_tune", "In Tune", 1, "burst", "Grant your followers +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "common", "a row of sailors hitting the same note, faces lit up",
        support=True)
B.spell("rising_refrain", "Rising Refrain", 3, "slow", "Harmonize 3 into a Shanty Crew. Summon a Cabin Tenor.",
        [harm(3, "shanty_crew"), summon(X + "cabin_tenor")], "common",
        "a song rising from a ship as more sailors climb up to join", support=True, kw=[HARMONIZE])
B.landmark("bell_buoy", "Bell Buoy", 2, "Round Start: Grant your weakest follower +1|+1.",
           [rs(perm("weakest_ally", 1, 1))], "common", "a bell buoy ringing in the swell off a rocky coast",
           support=True)
B.unit("choirmaster_gull", "Choirmaster Gull", 3, 2, 3, ["elusive"], "When summoned: Summon 2 Cabin Tenors.",
       [ab("on_summon", summon(X + "cabin_tenor", 2))], "rare",
       "a big seagull in a tiny captain's hat conducting with one wing", support=True, subtypes=["beast"])
B.unit("tidecaller_diva", "Tidecaller Diva", 5, 4, 5, [], "When summoned: Harmonize 4 into a Sea Chorus.",
       [ab("on_summon", harm(4, "sea_chorus"))], "epic",
       "a woman in a gown of seafoam singing on a rock as the tide rises", support=True, subtypes=["deepkin"])
B.spell("full_voice", "Full Voice", 4, "slow", "Grant all allies +2|+2.", [perm("all_allies", 2, 2)], "rare",
        "a whole crew singing so loud the sails fill", support=True)

ch.deck = {X + "aurick": 2, X + "call_and_answer": 2, X + "cabin_tenor": 2, X + "bosun_baritone": 2,
           X + "lantern_alto": 2, X + "sing_together": 2, X + "tuning_fork": 2, X + "old_salt_soloist": 2,
           X + "deck_hummer": 2, X + "rope_chanter": 2}
ch.reward_cards = [X + "grand_crescendo", X + "singing_docks", X + "lantern_alto"]

ch.stars = {
    1: S("Warm-Up", "Game Start: Summon a Bosun Baritone. Aurick counts 1 Harmonize toward his level-up.",
         gs(summon(X + "bosun_baritone"), ctr("harmonized", 1))),
    2: S("Sea Legs", "Game Start: Gain 1 mana gem and create a Lantern Alto in hand.",
         gs(gem(), create(X + "lantern_alto"))),
    3: S("Perfect Pitch", "Round Start: If you have 4 or more allies, Harmonize 4 into a Sea Chorus and draw 1.",
         rs(when(harm(4, "sea_chorus"), cmp({"count": "allies"}, ">=", 4)),
            when(draw(1), cmp({"count": "allies"}, ">=", 4)))),
    4: S("Encore from the Deep", "Round End: Grant your deepkin +1|+1.",
         re_(perm("all_allies", 1, 1, with_subtype="deepkin"))),
    5: S("Crew Spirit", "When you summon an ally: Grant it +1|+0.",
         ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_is_other"))),
    6: S("Song of the Leviathan", "Round Start: Summon 3 Cabin Tenors, then Harmonize 3 into a Leviathan Choir.",
         rs(summon(X + "cabin_tenor", 3), harm(3, "leviathan_choir"))),
}
ch.alone3 = True
ch.sig = ("Fish-Bone Baton", 2, 2, ["elusive"])
ch.sig_text = "+2|+2 and Elusive. When I attack: Summon a Cabin Tenor."
ch.sig_abilities = [ab("on_attack", summon(X + "cabin_tenor"))]
ch.relic = ("Shell Pitch Pipe", "Game Start: Summon 2 Cabin Tenors.", [gs(summon(X + "cabin_tenor", 2))])
ch.mark3 = ("Mark of the Shanty-Master", "One voice is a sailor. Twenty is a storm.",
            "Round End: With 4 or more allies, grant your champions +1|+1 and summon a Cabin Tenor.",
            [re_(when(perm("ally_champions", 1, 1), cmp({"count": "allies"}, ">=", 4)),
                 when(summon(X + "cabin_tenor"), cmp({"count": "allies"}, ">=", 4)))])
ch.mark6 = ("Mark of the Deep Song", "Sing loud enough and something sings back.",
            "Round Start: Summon a Cabin Tenor and grant your deepkin +2|+2.",
            [rs(summon(X + "cabin_tenor"), perm("all_allies", 2, 2, with_subtype="deepkin"))])
ch.item = dict(slug="tuned_conch", name="Tuned Conch", rarity="rare", slots=["unit"],
               text="When summoned: Summon a Cabin Tenor.", look="a pink conch shell carved with musical notes",
               arch="swarm", abilities=[ab("on_summon", summon(X + "cabin_tenor"))])
ch.level_items = level_items(("cabin_tenor", "Cabin Tenor", VEST), ("bosun_baritone", "Bosun Baritone", WHET),
                             ("lantern_alto", "Lantern Alto", VEST), ("sing_together", "Sing Together", THRIFT),
                             ("old_salt_soloist", "Old Salt Soloist", WHET))
ch.story = [("The Silent Harbour", "Nobody in {adventure} has sung for a year.",
             "Aurick started a shanty on the dock. By the third verse the whole town had joined."),
            ("The Rival Choir", "A rival crew in {adventure} claims the best voices on the coast.",
             "They were good. Aurick's crew was louder, and louder wins."),
            ("Off Key", "Something under {adventure} hates music.",
             "Aurick sang to it anyway. It hated the music less by the end."),
            ("The Deep Song", "The oldest thing in the sea lies under {adventure}, waiting for the right tune.",
             "Aurick found the tune. It came up singing.")]
ch.look = ("a barrel-chested sea captain with a grey beard conducting with a fish-bone baton",
           "a ship's deck at dusk full of singing sailors, the sea glowing below")
ch.final_look = "the sea captain singing on a storm-tossed deck as a colossal singing leviathan rises from the waves"
ch.star_motif = "a musical note made of waves"
ch.relic_look = "a small pitch pipe carved from a spiral shell"

# general reward cards
B.unit("wandering_cantor", "Wandering Cantor", 2, 2, 3, [], "When summoned: Summon a Cabin Tenor.",
       [ab("on_summon", summon(X + "cabin_tenor"))], "common", "a travelling singer with a walking staff and a lute",
       general=True, subtypes=["acolyte"])
B.spell("chorus_line", "Chorus Line", 3, "slow", "Harmonize 3 into a Shanty Crew. Draw 1.",
        [harm(3, "shanty_crew"), draw(1)], "common", "a line of performers kicking in step on a stage",
        general=True, kw=[HARMONIZE])
