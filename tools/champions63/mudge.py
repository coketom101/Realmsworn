"""Mudge (Mirelight Fens, Expansion 1, 2026-12-22): a friendly bog that is bigger for every piece of itself still in your
deck. Dollops are shuffled into the deck; everything Sodden enters with +1|+1 for each Dollop in there (value
copies_in_deck) and grows again whenever another goes in (trigger card_shuffled_in). Drawing a Dollop is drawing a unit
that is as big as the bog behind it. Level-ups count Dollops shuffled in (counter dollops)."""
from champions63.small_extras import *

B = Batch("expansion1", "mudge")
DOL = X + "dollop"
SOD = B.keyword("sodden", "Sodden",
                "Sodden: When summoned, I get +1|+1 for each Dollop in your deck. When another goes in: I get +1|+1.",
                [ab("on_summon", perm("self", {"copies_in_deck": DOL}, {"copies_in_deck": DOL})),
                 ab("card_shuffled_in", perm("self", 1, 1), cond=cond("event_card_is", card=DOL))],
                glyph="a round blob of mud with two small eyes, dripping", look="tide", ai_value=2.0)


def slop(n):
    """Shuffle n Dollops into your deck."""
    return [op("shuffle_into_deck", card=DOL, side="own", count=n), ctr("dollops", n)]


def into(*e, **k):
    return ab("card_shuffled_in", *e, cond=cond("event_card_is", card=DOL), **k)


ch = B.champion("mudge", "Mudge", "The Bog That Follows You Home", "Mirelight Fens", "wherever it was wettest this morning",
                "Mudge is most of a swamp. The rest of Mudge is in your boots, your bedding and the soup. It does not mean any "
                "harm by it. It has simply never understood where it stops and other things start.",
                "midrange", ["swarm", "growth"], "beginner", ["swarm", "empower"], "elemental", "lantern")
B.form("mudge", "Mudge", 3, 2, 4, [SOD],
       "When summoned: Shuffle 2 Dollops into your deck. Level up: 7 Dollops shuffled in.", [ab("on_summon", *slop(2))],
       "a huge gentle mound of dark green mud with two big round puppy eyes, a small shy closed smile and reeds for hair, waving a dripping arm in a "
       "misty swamp", level_up=lu("dollops", 7, "mudge_2"))
B.form("mudge_2", "Mudge, Rather a Lot of It", 3, 3, 3, [SOD],
       "Round Start: Shuffle 2 Dollops into your deck. Level up: 16 Dollops shuffled in.", [rs(*slop(2))],
       "a mud creature the size of a barn with a cottage and a rowing boat stuck in it, big round friendly eyes, a small closed smile, no teeth",
       level_up=lu("dollops", 16, "mudge_3"))
B.form("mudge_3", "Mudge, the Whole Bog", 3, 6, 6, [SOD, "overwhelm"],
       "Round Start: Shuffle 3 Dollops into your deck. When one goes in: Heal your Nexus 1.",
       [rs(*slop(3)), into(heal("own_nexus", 1))],
       "an entire swamp standing up under the moon, trees and lanterns on its shoulders, two kind eyes like green moons, a sleepy closed smile, no teeth")

B.unit("dollop", "Dollop", 1, 1, 2, [SOD], "", None, None, "a small round blob of mud with big curious eyes on a doorstep",
       token=True)
B.unit("puddle_jumper", "Puddle Jumper", 1, 3, 2, [], "When summoned: Shuffle a Dollop into your deck.",
       [ab("on_summon", *slop(1))], "common", "a child in rain boots leaping into a puddle that is smiling", subtypes=["soldier"])
B.unit("reed_wader", "Reed Wader", 2, 3, 4, [], "When summoned: Shuffle 2 Dollops into your deck.", [ab("on_summon", *slop(2))],
       "common", "a tall heron-legged woman wading through reeds with a basket of mud")
B.spell("something_in_the_boots", "Something in the Boots", 1, "burst", "Shuffle a Dollop into your deck. Draw 1.",
        slop(1) + [draw(1)], "common", "a pair of old boots with small glowing eyes peering out of them")
B.unit("moss_hound", "Moss Hound", 3, 3, 2, [SOD], "", None, "common", "a wet shaggy dog made of moss and mud shaking itself dry",
       subtypes=["beast"])
B.spell("the_rising_damp", "The Rising Damp", 3, "slow", "Shuffle 4 Dollops into your deck.", slop(4), "rare",
        "dark water climbing the walls of a cellar, eyes blinking in it")
B.landmark("leaky_cellar", "Leaky Cellar", 2, "Round Start: Shuffle a Dollop into your deck.", [rs(*slop(1))], "rare",
           "a stone cellar with a steady drip and a growing green puddle")
B.unit("mudlark", "Mudlark", 2, 4, 3, [], "When a Dollop goes into your deck: I get +1|+0.", [into(perm("self", 1, 0))], "common",
       "a ragged treasure hunter digging in river mud at low tide", subtypes=["pirate"])
B.unit("bogfather", "Marsh Grandfather", 5, 3, 4, [SOD, "tough"], "When summoned: Summon a Dollop.",
       [ab("on_summon", summon(DOL))], "rare", "an ancient mossy mud giant with a pipe and a beard of roots")
B.champion_spell("more_of_mudge", "More of Mudge", 2, "slow", "Shuffle 2 Dollops into your deck. Summon a Dollop.",
                 slop(2) + [summon(DOL)], "a wave of happy mud pouring in through a front door", kw=[SOD])

B.unit("rain_caller", "Rain Caller", 2, 3, 3, [], "Round Start: Shuffle a Dollop into your deck.", [rs(*slop(1))], "rare",
       "an old man dancing in a downpour with his arms raised", support=True, subtypes=["mage"])
B.spell("splat", "Splat", 2, "fast", "Deal 2 to an enemy, plus 1 for every 2 Dollops in your deck.",
        [dmg("chosen", {"add": [2, {"div": [{"copies_in_deck": DOL}, 2]}]})], "rare",
        "an enormous ball of mud flying at a surprised knight", target="enemy_unit", support=True)
B.unit("eel_basket", "Eel Basket", 1, 2, 3, [], "Last Breath: Shuffle 2 Dollops into your deck.", [ab("on_death", *slop(2))],
       "common", "a wicker basket with legs, full of eels and mud", support=True, subtypes=["beast"])
B.unit("lantern_wisp", "Fen Lantern", 3, 2, 3, [SOD, "elusive"], "", None, "common",
       "a small floating light inside a bubble of swamp water", support=True)
B.spell("ladle_it_out", "Ladle It Out", 3, "slow", "Summon 2 Dollops.", [summon(DOL, 2)], "common",
        "a ladle scooping two little mud creatures out of a cauldron", support=True)
B.unit("duck_flotilla", "Duck Flotilla", 2, 3, 4, [], "When a Dollop goes into your deck: Grant a random ally +0|+1.",
       [into(perm("random_ally", 0, 1))], "common", "a proud line of ducks sailing across a very muddy pond", support=True,
       subtypes=["beast"])
B.landmark("the_overflow_ditch", "The Overflow Ditch", 3, "Round End: Summon a Dollop.", [re_(summon(DOL))], "epic",
           "a roadside ditch brimming over with mud and little eyes", support=True)
B.spell("mud_bath", "Mud Bath", 1, "burst", "Heal your Nexus 3. Shuffle a Dollop into your deck.", [heal("own_nexus", 3)] + slop(1),
        "common", "a tired soldier asleep in a warm mud bath with a flower on his head", support=True)
big(B, "the_deep_end", "The Deep End", 7, 4, 5, [SOD, "overwhelm"], "When summoned: Shuffle 4 Dollops into your deck.",
    [ab("on_summon", *slop(4))], "epic", "a bottomless black pool rising up into a towering wave with a gentle face")

ch.deck = {X + "mudge": 2, X + "more_of_mudge": 2, X + "puddle_jumper": 2, X + "reed_wader": 2, X + "something_in_the_boots": 2,
           X + "moss_hound": 2, X + "mudlark": 2, X + "rain_caller": 1, X + "eel_basket": 2, X + "duck_flotilla": 2,
           X + "the_deep_end": 1}
ch.reward_cards = [X + "bogfather", X + "the_rising_damp", X + "leaky_cellar"]
ch.stars = {
    1: S("Wet Footprints", "Game Start: Shuffle 2 Dollops into your deck. When one goes in: Grant your weakest ally +1|+1.",
         gs(*slop(2)), into(perm("weakest_ally", 1, 1))),
    2: S("Boots by the Door", "Game Start: Gain 1 mana gem and create a Something in the Boots in hand.",
         gs(gem(), create(X + "something_in_the_boots"))),
    3: S("It Gets Everywhere", "When you draw a Dollop: Draw 1 and shuffle another into your deck.",
         ab("card_drawn", draw(1), *slop(1), cond=cond("event_card_is", card=DOL))),
    4: S("Sinking Ground", "Round Start: If 5 or more Dollops are in your deck, give all enemies -2|-0 and stun the weakest.",
         rs(when(perm("all_enemies", -2, 0), cmp({"copies_in_deck": DOL}, ">=", 5)),
            when(stun("weakest_enemy"), cmp({"copies_in_deck": DOL}, ">=", 5)))),
    5: S("Peat-Black Heart", "When a Dollop goes into your deck: Grant your champions +2|+1.", into(perm("ally_champions", 2, 1))),
    6: S("The Fens Stand Up", "Round End: Deal damage to all enemies equal to half the Dollops in your deck.",
         re_(dmg("all_enemies", {"div": [{"copies_in_deck": DOL}, 2]}))),
}
ch.alone3 = True
ch.sig = ("A Boot, Slightly Digested", 1, 3, ["regeneration"])
ch.sig_text = "+1|+3 and Regeneration. Strike: Shuffle a Dollop into your deck."
ch.sig_abilities = [ab("on_strike", *slop(1))]
ch.relic = ("Jar of Original Mud", "Game Start: Shuffle 3 Dollops into your deck. Every third round: Summon one.",
            [gs(*slop(3)), rs(when(summon(DOL), cmp({"mod": [{"round": True}, 3]}, "==", 0)))])
ch.mark3 = ("Mark of the Following Bog", "You washed it off. You think you washed it off.",
            "When you summon a Dollop: Grant it Tough and +1|+1.",
            [ab("ally_summoned", grant("event_unit", "tough"), perm("event_unit", 1, 1), cond=cond("event_card_is", card=DOL))])
ch.mark6 = ("Mark of the Whole Bog", "It is not in the swamp. It is the swamp.",
            "Round End: Summon a Dollop. Shuffle another into your deck.", [re_(summon(DOL), *slop(1))])
ch.item = dict(slug="damp_sock", name="Damp Sock", rarity="rare", slots=["unit"],
               text="When summoned: Shuffle a Dollop into your deck.", look="a single wet woollen sock with two small eyes inside",
               arch="swarm", abilities=[ab("on_summon", *slop(1))])
ch.level_items = level_items(("puddle_jumper", "Puddle Jumper", VEST), ("reed_wader", "Reed Wader", VEST),
                             ("moss_hound", "Moss Hound", WHET), ("something_in_the_boots", "Something in the Boots", INSIGHT),
                             ("mudlark", "Mudlark", VEST))
ch.story = [("The Damp Patch", "There is a damp patch on the ceiling of the inn at {adventure}. It has eyes.",
             "It only wanted to see the fire. Somebody moved a chair for it."),
            ("The Missing Cart", "A cart went into the fen near {adventure} and did not come out.",
             "Mudge gave it back. And the four carts from last year. And a tax collector."),
            ("The Drainage Works", "Engineers have come to {adventure} to drain the fen.",
             "They pumped for a month. The fen was very polite about it, and sat in their tents."),
            ("High Water", "The river is over its banks at {adventure}, and the dyke will not hold.",
             "Something large and green lay down in the gap, and went to sleep.")]
ch.look = ("a huge friendly mound of dark green mud with two big round gentle eyes, a small shy closed smile, no teeth, and reeds for hair",
           "a misty swamp at dusk with floating lights and black water")
ch.final_look = "an entire swamp standing up under the moon, trees and lanterns on its shoulders, kind eyes like green moons, a sleepy closed smile, no teeth"
ch.star_motif = "a round mud drop with two eyes"
ch.relic_look = "a corked glass jar of dark mud with two tiny glowing eyes looking out"

B.unit("fen_ferryman", "Fen Ferryman", 2, 3, 4, [], "When summoned: Shuffle 2 Dollops into your deck.",
       [ab("on_summon", *slop(2))], "common", "a hooded ferryman poling a flat boat through reeds", general=True,
       subtypes=["pirate"])
B.spell("bucket_of_bog", "Bucket of Bog", 2, "fast", "Summon a Dollop. Shuffle another into your deck.", [summon(DOL)] + slop(1),
        "common", "a wooden bucket tipped over, a small mud creature climbing out", general=True)
