"""Ondine Vatwright (Gearhaven, Expansion 1; design-space champion 2026-12-08): Amalgam. The newest followers in your
graveyard leave it and come back as one Vat Amalgam carrying all their Power, Health and printed keywords (op amalgam
{count, card}; nothing happens with too few). Counter amalgams. Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "ondine")
GH = "Gearhaven"
DEAD2 = cmp({"count": "dead_allies"}, ">=", 2)

AMALGAM = B.keyword("amalgam", "Amalgam",
                    "Amalgam N: Your last N dead followers climb out of the graveyard as one Vat Amalgam with all "
                    "their Power, Health and keywords. With fewer than N, nothing happens.",
                    glyph="a bubbling glass vat with several shadows merging inside", look="bubble", ai_value=0.0)


def amalg(n=2):
    return op("amalgam", count=n, card=X + "vat_amalgam")


ch = B.champion("ondine", "Ondine Vatwright", "The Vat-Mother", GH, "the bubbling cellars under Brassmouth",
                "Ondine never wastes anything, least of all a fallen soldier. Whatever breaks on her side of the "
                "battle goes into the vat, and whatever climbs out of the vat is bigger than everything that went "
                "in.", "combo", ["death", "growth"], "expert", ["death", "giants"], "inventor", "helix")
B.form("ondine", "Ondine Vatwright", 3, 3, 5, [AMALGAM],
       "When summoned: Amalgam 2. Level up: You've made 2 Amalgams.",
       [ab("on_summon", amalg(2))],
       "a small woman in rubber gloves and a leather apron beside a huge bubbling glass vat, goggles on her head",
       level_up=lu("amalgams", 2, "ondine_2"))
B.form("ondine_2", "Ondine, Mistress of the Vat", 3, 4, 6, [AMALGAM],
       "Round Start: Amalgam 2. Level up: You've made 4 Amalgams.",
       [rs(amalg(2))],
       "the alchemist pulling a lever as a hulking stitched creature climbs out of a vat of green liquid",
       level_up=lu("amalgams", 4, "ondine_3"))
B.form("ondine_3", "Ondine, the Vat-Mother", 3, 6, 8, [AMALGAM, "regeneration"],
       "Round Start: Amalgam 2, then grant your strongest ally +2|+2.",
       [rs(amalg(2), perm("strongest_ally", 2, 2))],
       "the alchemist standing on a catwalk above a whole hall of vats, giant creatures rising from every one")

B.unit("vat_amalgam", "Vat Amalgam", 2, 2, 2, [], "", [], "rare",
       "a hulking stitched-together creature of brass, leather and green glowing flesh, climbing from a vat",
       token=True, subtypes=["construct"])

# own cards
B.unit("vat_rat", "Vat Rat", 1, 3, 3, [], "", [], "common", "a scruffy rat with a brass tail and glowing green eyes",
       subtypes=["vermin"])
B.unit("willing_subject", "Willing Subject", 1, 2, 3, [], "Last Breath: Draw 1.", [ab("on_death", draw(1))],
       "common", "a nervous young man in a hospital gown holding a numbered tag", subtypes=["inventor"])
B.unit("spare_parts_golem", "Spare-Parts Golem", 3, 4, 3, ["tough"], "Last Breath: Summon a Vat Rat.",
       [ab("on_death", summon(X + "vat_rat"))], "common",
       "a lopsided golem bolted together from old pipes and armour", subtypes=["construct"])
B.unit("acid_spitter", "Acid Spitter", 2, 3, 3, ["quick_attack"], "", [], "common",
       "a frog-like creature with a brass jaw dripping green acid", subtypes=["construct"])
B.spell("into_the_vat", "Into the Vat", 3, "slow", "Amalgam 3.", [amalg(3)], "common",
        "three shadows tumbling into a vat of glowing green liquid", kw=[AMALGAM])
B.spell("volatile_reagent", "Volatile Reagent", 2, "fast", "Deal 2 to all enemies and 1 to all allies.",
        [dmg("all_enemies", 2), dmg("all_allies", 1)], "common",
        "a cracked flask of green liquid exploding in a puff of fumes")
B.spell("stir_the_vat", "Stir the Vat", 1, "burst", "Grant an ally +2|+1. If 2 or more allies have died, draw 1.",
        [perm("chosen", 2, 1), when(draw(1), DEAD2)], "common",
        "a long brass paddle stirring a bubbling vat", target="ally_unit")
B.landmark("bubbling_vats", "Bubbling Vats", 3, "Round End: Amalgam 2.", [re_(amalg(2))], "rare",
           "a cellar full of tall glass vats bubbling with green light")
B.unit("vat_tender", "Vat Minder", 2, 3, 4, [], "When summoned: If 2 or more allies have died, gain +2|+0.",
       [ab("on_summon", when(perm("self", 2, 0), DEAD2))], "common",
       "an assistant in thick gloves checking dials on a vat", subtypes=["inventor"])
B.champion_spell("best_of_both", "Best of Both", 3, "slow", "Summon a Vat Rat. Amalgam 2.",
                 [summon(X + "vat_rat"), amalg(2)],
                 "two creatures dissolving into one glowing vat as a bigger shape forms inside")

# support cards (8)
B.unit("lab_leech", "Lab Leech", 1, 3, 3, ["lifesteal"], "", [], "common",
       "a fat glowing leech in a jar, pressed against the glass", support=True, subtypes=["vermin"])
B.unit("stitched_hound", "Stitched Hound", 2, 4, 3, [], "Last Breath: Create a Vat Rat in hand.",
       [ab("on_death", create(X + "vat_rat"))], "common", "a dog stitched from three dogs, wagging two tails",
       support=True, subtypes=["construct"])
B.unit("brass_carapace", "Brass Carapace", 3, 2, 6, ["tough"], "Last Breath: Amalgam 2.",
       [ab("on_death", amalg(2))], "common",
       "a beetle-like creature in a heavy brass shell", support=True, subtypes=["construct"])
B.spell("recycle", "Recycle", 1, "burst", "Draw 1. If 2 or more allies have died, draw 1 more.",
        [draw(1), when(draw(1), DEAD2)], "common", "a conveyor belt carrying scrap into a glowing furnace",
        support=True)
B.spell("reanimating_jolt", "Reanimating Jolt", 4, "slow", "Amalgam 2. Grant all allies +1|+0.",
        [amalg(2), perm("all_allies", 1, 0)], "rare", "lightning crackling between two brass poles over a vat",
        support=True, kw=[AMALGAM])
B.landmark("drain_pipes", "Drain Pipes", 1, "When an ally dies: Grant your strongest ally +1|+1.",
           [ab("ally_dies", perm("strongest_ally", 1, 1))], "common",
           "a tangle of copper pipes draining green liquid into a sewer", support=True)
B.unit("chimera_prototype", "Chimera Prototype", 5, 6, 6, ["overwhelm"], "When summoned: Amalgam 2.",
       [ab("on_summon", amalg(2))], "epic", "a lion-goat-serpent creature of brass and flesh on an operating table",
       support=True, subtypes=["construct"])
B.unit("vat_intern", "Vat Intern", 2, 3, 3, [], "Last Breath: Summon a Lab Leech.",
       [ab("on_death", summon(X + "lab_leech"))], "common", "a terrified intern holding a clipboard and a mop",
       support=True, subtypes=["inventor"])

ch.deck = {X + "ondine": 2, X + "best_of_both": 2, X + "vat_rat": 2, X + "willing_subject": 2,
           X + "spare_parts_golem": 2, X + "acid_spitter": 2, X + "into_the_vat": 2, X + "stir_the_vat": 2,
           X + "stitched_hound": 2, X + "vat_intern": 2}
ch.reward_cards = [X + "volatile_reagent", X + "bubbling_vats", X + "vat_tender"]

ch.stars = {
    1: S("Spare Bodies", "Game Start: Create an Into the Vat in hand. Ondine counts 1 Amalgam toward her level-up.",
         gs(create(X + "into_the_vat"), ctr("amalgams", 1))),
    2: S("Fresh Supplies", "Game Start: Gain 1 mana gem and create a Willing Subject in hand.",
         gs(gem(), create(X + "willing_subject"))),
    3: S("Better Than New", "Round End: Grant your constructs +1|+1. If 2 or more allies have died, draw 1.",
         re_(perm("all_allies", 1, 1, with_subtype="construct"), when(draw(1), DEAD2))),
    4: S("Nothing Wasted", "When an ally dies: Amalgam 3.",
         ab("ally_dies", amalg(3))),
    5: S("Reinforced Stitches", "When you summon a construct: Grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_subtype", subtype="construct"))),
    6: S("The Great Work", "Round Start: Amalgam 2. Your constructs have Overwhelm and +2|+0.",
         rs(amalg(2), grant("all_allies", "overwhelm", with_subtype="construct"),
            perm("all_allies", 2, 0, with_subtype="construct"))),
}
ch.alone3 = True
ch.sig = ("Brass Stirring Paddle", 2, 2, ["regeneration"])
ch.sig_text = "+2|+2 and Regeneration. When I attack: Amalgam 2."
ch.sig_abilities = [ab("on_attack", amalg(2))]
ch.relic = ("Bottled Spark", "Game Start: Summon a Vat Rat and a Willing Subject.",
            [gs(summon(X + "vat_rat"), summon(X + "willing_subject"))])
ch.mark3 = ("Mark of the Vat-Mother", "What goes in small comes out tall.",
            "Round End: If 2 or more allies have died, grant your champions +2|+1.",
            [re_(when(perm("ally_champions", 2, 1), DEAD2))])
ch.mark6 = ("Mark of the Great Vat", "Nothing is ever really gone in her cellar.",
            "Round End: Amalgam 2 and grant your constructs +1|+1.",
            [re_(amalg(2), perm("all_allies", 1, 1, with_subtype="construct"))])
ch.item = dict(slug="green_flask", name="Green Flask", rarity="rare", slots=["unit"],
               text="Last Breath: Amalgam 2.", look="a corked flask of glowing green liquid with a brass cage",
               arch="death", abilities=[ab("on_death", amalg(2))])
ch.level_items = level_items(("vat_rat", "Vat Rat", WHET), ("willing_subject", "Willing Subject", VEST),
                             ("spare_parts_golem", "Spare-Parts Golem", WHET), ("into_the_vat", "Into the Vat",
                                                                              THRIFT),
                             ("acid_spitter", "Acid Spitter", VEST))
ch.story = [("The Broken Army", "An army of clockwork soldiers lies broken in {adventure}.",
             "Ondine took them home in a wheelbarrow. They came back as one very large soldier."),
            ("The Missing Vat", "Someone in {adventure} stole Ondine's best vat.",
             "She found it. Something had already climbed out of it. They became friends."),
            ("The Monster Hunter", "A hunter in {adventure} has come for Ondine's creations.",
             "He met the biggest one. He works in the cellar now, mopping."),
            ("The Great Work", "Under {adventure} lies the biggest vat ever built.",
             "Ondine filled it. The thing that climbed out had seventeen keywords.")]
ch.look = ("a small woman in rubber gloves and a leather apron beside a huge bubbling glass vat",
           "a cellar laboratory full of bubbling glass vats and copper pipes, green light")
ch.final_look = "the alchemist standing on a catwalk above a whole hall of vats, giant creatures rising from every one"
ch.star_motif = "a vat with a double helix of bubbles"
ch.relic_look = "a sealed glass bottle with a tiny bolt of lightning trapped inside"

# general reward cards
B.unit("scrap_heap", "Scrap Heap", 2, 1, 4, [], "Last Breath: Summon a Vat Rat.",
       [ab("on_death", summon(X + "vat_rat"))], "common", "a heap of scrap metal with two glowing eyes",
       general=True, subtypes=["construct"])
B.spell("salvage_run", "Salvage Run", 2, "slow", "Amalgam 2. Draw 1.", [amalg(2), draw(1)], "common",
        "scavengers dragging broken machines out of a ruined workshop", general=True, kw=[AMALGAM])
