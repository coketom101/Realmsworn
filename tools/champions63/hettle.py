"""Hettle Mossbrood (Thornwild, Expansion 1; design-space champion 2026-12-08): Coalesce. When a third copy of a
Coalesce follower comes into play, it takes in two other copies (their Power and Health add up, they are obliterated)
and, if its card names one, becomes a bigger creature (card field coalesce_into). Op coalesce, counter coalesced,
trigger ally_coalesces. Engine: tests/suites/mechanics_batch1.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, heal, grant, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "hettle")
TW = "Thornwild"

COALESCE = B.keyword("coalesce", "Coalesce",
                     "When summoned: If 2 other copies of me are on your board, I take them in. I get their Power and "
                     "Health, they are gone, and some of us grow into something bigger.",
                     abilities=[ab("on_summon", op("coalesce", target="self"))],
                     glyph="three small green blobs melting together into one large one", look="bubble", ai_value=0.6)


def sprouts(n=1):
    return summon(X + "moss_sprout", n)


ch = B.champion("hettle", "Hettle Mossbrood", "Mossmother", TW, "the dripping hollows of the Greenmire",
                "Hettle keeps a brood of moss-things that are small, soft and harmless one at a time. She never keeps "
                "them one at a time. When three of them huddle together, they stop being three.",
                "midrange", ["swarm", "growth"], "beginner", ["swarm", "empower"], "treant", "spiral")
B.form("hettle", "Hettle Mossbrood", 3, 2, 4, [COALESCE],
       "When summoned: Summon 2 Moss Sprouts. Level up: Your followers have coalesced twice.",
       [ab("on_summon", sprouts(2))],
       "a plump rosy-cheeked middle-aged woman with wild auburn hair full of moss and tiny flowers, sitting cross-legged on a mossy stump, small green moss creatures in her lap merging into one",
       level_up=lu("coalesced", 2, "hettle_2"))
B.form("hettle_2", "Hettle, Broodmother", 3, 3, 5, [COALESCE],
       "When summoned and Round Start: Summon a Moss Sprout. Level up: Your followers have coalesced 4 times.",
       [ab("on_summon", sprouts()), rs(sprouts())],
       "the plump auburn-haired woman laughing in a hollow as small green moss creatures pile up and merge into a bigger one",
       level_up=lu("coalesced", 4, "hettle_3"))
B.form("hettle_3", "Hettle, the Mossmother", 3, 5, 7, [COALESCE, "regeneration"],
       "Round Start: Summon 2 Moss Sprouts. When an ally coalesces: Grant it +2|+2 and Overwhelm.",
       [rs(sprouts(2)), ab("ally_coalesces", perm("event_unit", 2, 2), grant("event_unit", "overwhelm"))],
       "the plump auburn-haired woman riding on the back of a towering beast made of a hundred merged moss creatures")

# Coalesce followers and what they become
B.unit("moss_sprout", "Moss Sprout", 1, 1, 2, [COALESCE], "", [], "common",
       "a tiny round moss creature with two bright eyes", coalesce_into=X + "moss_hulk", subtypes=["treant"])
B.unit("moss_hulk", "Moss Hulk", 3, 3, 3, ["overwhelm"], "", [], "rare",
       "a hulking mound of moss with long arms and three pairs of eyes", token=True, subtypes=["treant"])
B.unit("bramble_pup", "Bramble Pup", 2, 1, 2, [COALESCE], "When played: Summon a Bramble Pup.",
       [ab("on_play", summon(X + "bramble_pup"))], "common",
       "a small thorny puppy made of brambles, tail wagging", coalesce_into=X + "bramble_wolf", subtypes=["beast"])
B.unit("bramble_wolf", "Bramble Wolf", 4, 4, 4, ["quick_attack"], "", [], "rare",
       "a great wolf of thorns and briars snarling, its fur full of red berries", token=True, subtypes=["beast"])
B.unit("bog_beetle", "Bog Beetle", 3, 2, 3, [COALESCE, "tough"], "When played: Summon a Bog Beetle.",
       [ab("on_play", summon(X + "bog_beetle"))], "common",
       "a shiny green beetle the size of a dog wading through a bog", coalesce_into=X + "beetle_colossus",
       subtypes=["beast"])
B.unit("beetle_colossus", "Beetle Colossus", 6, 5, 6, ["tough", "challenger"], "", [], "epic",
       "a colossal armoured beetle with a moss garden growing on its shell", token=True, subtypes=["beast"])
B.unit("spore_puff", "Spore Puff", 1, 1, 1, [COALESCE], "Last Breath: Summon a Moss Sprout.",
       [ab("on_death", sprouts())], "common", "a puffball mushroom with little legs releasing a cloud of spores",
       subtypes=["treant"])
B.spell("fungal_twins", "Fungal Twins", 2, "slow", "Summon 2 Moss Sprouts.", [sprouts(2)], "common",
        "two identical moss creatures hatching from one mushroom cap")
B.landmark("mycelium_web", "Mycelium Web", 3, "Round Start: Summon a Moss Sprout.", [rs(sprouts())], "rare",
           "a glowing web of fungus threads under the forest floor, sprouts pushing up through it")
B.spell("root_burst", "Root Burst", 3, "fast", "Grant your Coalesce allies +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_keyword=COALESCE), draw(1)], "common",
        "roots bursting out of the ground and wrapping around small moss creatures, making them glow")
B.unit("copse_elder", "Copse Elder", 5, 3, 5, [], "When summoned: Summon 2 Moss Sprouts.",
       [ab("on_summon", sprouts(2))], "rare", "an ancient tree-shepherd with moss sprouts nesting in its branches")
B.unit("overgrown_mound", "Overgrown Mound", 4, 3, 4, [], "When an ally coalesces: Draw 1.",
       [ab("ally_coalesces", draw(1), per_round=1)], "epic",
       "a grassy mound that opens one great eye whenever something grows beside it")
B.champion_spell("bloom_together", "Bloom Together", 3, "fast",
                 "Summon 2 Moss Sprouts. Grant your Coalesce allies +1|+0.",
                 [sprouts(2), perm("all_allies", 1, 0, with_keyword=COALESCE)],
                 "a moss-woman cupping her hands as small green creatures tumble out and huddle together")

# support cards (8)
B.unit("lichen_crawler", "Lichen Crawler", 1, 1, 2, [], "When summoned: Summon a Moss Sprout.",
       [ab("on_summon", sprouts())], "common", "a flat grey-green crawler leaving a trail of lichen",
       support=True, subtypes=["beast"])
B.unit("thistle_kit", "Thistle Kit", 2, 1, 1, [COALESCE], "When played: Summon 2 Thistle Kits.",
       [ab("on_play", summon(X + "thistle_kit", 2))], "common",
       "three tiny fox kits made of thistledown tumbling together", coalesce_into=X + "thistle_fox",
       support=True, subtypes=["beast"])
B.unit("thistle_fox", "Thistle Fox", 4, 4, 3, ["elusive"], "", [], "rare",
       "a big silver fox whose fur is made of thistledown, drifting like smoke", token=True, subtypes=["beast"])
B.spell("compost", "Compost", 1, "burst", "Grant an ally +1|+2.", [perm("chosen", 1, 2)], "common",
        "rich dark compost heaped around a sprouting moss creature", target="ally_unit", support=True)
B.unit("moss_shelled_toad", "Moss-Shelled Toad", 3, 2, 4, [], "When an ally coalesces: Grant me +2|+2.",
       [ab("ally_coalesces", perm("self", 2, 2))], "common",
       "a huge toad with a moss garden on its back", support=True, subtypes=["beast"])
B.spell("spore_bloom", "Spore Bloom", 3, "slow", "Summon 3 Moss Sprouts.", [sprouts(3)], "rare",
        "giant orange mushrooms bursting open into rings of glowing spores, small moss sprouts popping up around them", support=True)
B.landmark("rotting_log", "Rotting Log", 2, "Round Start: Grant your Coalesce allies +1|+1.",
           [rs(perm("all_allies", 1, 1, with_keyword=COALESCE))], "common",
           "a huge rotting log covered in moss and tiny mushrooms", support=True)
B.unit("bog_mother", "Bog Mother", 5, 4, 5, [],
       "When summoned: Summon 2 Moss Sprouts. Grant your Coalesce allies +1|+1.",
       [ab("on_summon", sprouts(2), perm("all_allies", 1, 1, with_keyword=COALESCE))], "rare",
       "a hulking bog spirit cradling three moss creatures in her arms", support=True, subtypes=["treant"])
B.spell("great_merging", "Great Merging", 5, "slow", "Summon 3 Moss Sprouts. Grant all allies +1|+1.",
        [sprouts(3), perm("all_allies", 1, 1)], "epic",
        "a whirlpool of moss and roots pulling many creatures into one giant shape", support=True)

ch.deck = {X + "hettle": 2, X + "bloom_together": 2, X + "moss_sprout": 2, X + "bramble_pup": 2, X + "spore_puff": 2,
           X + "fungal_twins": 2, X + "root_burst": 2, X + "bog_beetle": 2, X + "lichen_crawler": 2,
           X + "compost": 2}
ch.reward_cards = [X + "mycelium_web", X + "copse_elder", X + "overgrown_mound"]

ch.stars = {
    1: S("Seedling Brood", "Game Start: Create a Fungal Twins in hand and count 1 coalesce toward Hettle's level-up.",
         gs(create(X + "fungal_twins"), ctr("coalesced", 1))),
    2: S("Damp Hollow", "Game Start: Gain 1 mana gem and create a Bramble Pup in hand.",
         gs(gem(), create(X + "bramble_pup"))),
    3: S("Mossy Welcome", "When an ally coalesces: Summon a Moss Sprout.",
         ab("ally_coalesces", sprouts())),
    4: S("Huddle Close", "Round Start: Heal all allies 2 and grant your Coalesce allies +1|+1.",
         rs(heal("all_allies", 2), perm("all_allies", 1, 1, with_keyword=COALESCE))),
    5: S("One Great Body", "When an ally coalesces: Grant all allies +1|+0.",
         ab("ally_coalesces", perm("all_allies", 1, 0))),
    6: S("The Green Tide", "Round Start: Summon 3 Moss Sprouts.", rs(sprouts(3))),
}
ch.alone3 = True
ch.sig = ("Moss-Root Shawl", 1, 2, ["regeneration"])
ch.sig_text = "+1|+2 and Regeneration. When I attack: Summon a Moss Sprout."
ch.sig_abilities = [ab("on_attack", sprouts())]
ch.relic = ("Brood Basket", "Game Start: Summon a Moss Sprout.", [gs(sprouts())])
ch.mark3 = ("Mark of the Mossmother", "Three small things, held close, are never small again.",
            "When an ally coalesces: Grant your champions +1|+1.",
            [ab("ally_coalesces", perm("ally_champions", 1, 1))])
ch.mark6 = ("Mark of the Green Tide", "The moss does not hurry. It does not have to.",
            "Round Start: Summon a Moss Sprout and grant your Coalesce allies +1|+0.",
            [rs(sprouts(), perm("all_allies", 1, 0, with_keyword=COALESCE))])
ch.item = dict(slug="moss_charm", name="Moss Charm", rarity="rare", slots=["unit"],
               text="When summoned: Summon a Moss Sprout.", look="a tiny charm of woven moss with a green bead",
               arch="swarm", abilities=[ab("on_summon", sprouts())])
ch.level_items = level_items(("moss_sprout", "Moss Sprout", WHET), ("bramble_pup", "Bramble Pup", VEST),
                             ("spore_puff", "Spore Puff", VEST), ("root_burst", "Root Burst", THRIFT),
                             ("lichen_crawler", "Lichen Crawler", WHET))
ch.story = [("The Lost Sprouts", "Three of Hettle's moss sprouts wandered off into {adventure}.",
             "She found them huddled under a stone. By then they were one sprout, and it was very large."),
            ("The Dry Season", "No rain has fallen on {adventure} for a month, and the moss is dying.",
             "Hettle sat in the dust and waited. The moss came back around her, and the rain came after it."),
            ("The Wolf Pack", "A pack of wolves is hunting Hettle's brood through {adventure}.",
             "The wolves found three bramble pups. Then they found one bramble wolf, and ran."),
            ("The Green Tide", "The forest of {adventure} has been cut down to the stumps.",
             "Hettle walked through it once, slowly. Behind her the whole valley turned green.")]
ch.look = ("a plump rosy-cheeked middle-aged woman with wild auburn hair full of moss and tiny flowers",
           "a damp green forest hollow full of moss, mushrooms and dripping roots")
ch.final_look = "the plump auburn-haired woman riding on the back of a towering beast made of a hundred merged moss creatures"
ch.star_motif = "three small moss balls joining into one"
ch.relic_look = "a woven reed basket overflowing with soft green moss and two blinking eyes"

# general reward cards
B.unit("puddle_imp", "Puddle Imp", 1, 1, 1, [COALESCE], "When played: Summon a Puddle Imp.",
       [ab("on_play", summon(X + "puddle_imp"))], "common",
       "a little imp made of muddy water splashing in a puddle", coalesce_into=X + "puddle_giant", general=True,
       subtypes=["elemental"])
B.unit("puddle_giant", "Puddle Giant", 4, 4, 4, ["regeneration"], "", [], "rare",
       "a giant of churning muddy water rising out of a pond", token=True, subtypes=["elemental"])
B.spell("budding_friends", "Budding Friends", 2, "slow", "Summon 2 Moss Sprouts.", [sprouts(2)], "common",
        "two moss sprouts popping up out of the ground holding tiny leaf hands", general=True)
