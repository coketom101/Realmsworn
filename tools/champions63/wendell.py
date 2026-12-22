"""Wendell Thornapple (Thornhollow, Expansion 1, 2026-12-22): a shy giant who gardens, loses his temper several times in
one round and is very sorry by the end of it. Gentle Soul (card field calms): he levels up on Temper (counter rage), and at
Round End goes back to his first form, keeps +1|+1 for each level he had climbed, and the Temper starts again. The third
form boils over (op boil_over) for more level-ups without a new form."""
from champions63.small_extras import *

B = Batch("expansion1", "wendell")
GEN = B.keyword("gentle_soul", "Gentle Soul",
                "Gentle Soul: At Round End I calm down to my first form and keep +1|+1 for each level I had climbed.",
                glyph="a huge clenched fist holding a tiny flower", look="veins", ai_value=0.5)


def temper(n=1):
    return ctr("rage", n)


def snaps(*e, **k):
    """Whenever Wendell levels up or boils over."""
    return ab("champion_levels_up", *e, **k)


ch = B.champion("wendell", "Wendell Thornapple", "The Sorry Giant", "Thornhollow", "the walled garden at the hollow's heart",
                "Wendell is eleven feet tall and grows prize marrows. He does not remember much of what happens after somebody "
                "treads on them. In the evening he goes round with a basket of vegetables and says sorry to everyone.",
                "midrange", ["growth", "sacrifice"], "intermediate", ["empower", "giants"], "giant", "claw")
B.form("wendell", "Wendell Thornapple", 4, 5, 8, [GEN],
       "When I'm hurt or an ally dies: Gain 1 Temper. When you attack: Gain 1. Level up: 2 Temper.",
       [ab("on_damaged", temper()), ab("ally_dies", temper()), ab("ally_attacks", temper(), per_round=1)],
       "a shy giant in a straw hat and patched apron holding a tiny watering can in a garden of huge marrows, blushing",
       level_up=lu("rage", 2, "wendell_2"))
B.form("wendell_2", "Wendell, Who Trod on That", 4, 7, 11, [GEN, "overwhelm"],
       "When I'm hurt or an ally dies: Gain 1 Temper. When I level up: Grant all allies +1|+0. Level up: 4 Temper.",
       [ab("on_damaged", temper()), ab("ally_dies", temper()), ab("on_strike", temper()), snaps(perm("all_allies", 1, 0))],
       "the giant gardener standing very still with a crushed marrow in his hand, veins on his neck, straw hat smoking",
       level_up=lu("rage", 4, "wendell_3"))
B.form("wendell_3", "Wendell, Oh No", 4, 11, 14, [GEN, "overwhelm"],
       "When I'm hurt or strike: I boil over (it counts as a level-up) and get +2|+2.",
       [ab("on_damaged", op("boil_over", target="self"), perm("self", 2, 2)),
        ab("on_strike", op("boil_over", target="self"), perm("self", 2, 2))],
       "the giant roaring with an uprooted oak in each hand, eyes glowing green, vegetables flying everywhere")
on_forms(B, "wendell", "wendell_2", "wendell_3", calms={"power": 1, "health": 1})

B.unit("bean_pole", "Bean Pole", 1, 3, 3, [], "When summoned: Gain 1 Temper.", [ab("on_summon", temper())], "common",
       "a tall thin boy in a straw hat tripping over a garden cane", subtypes=["soldier"])
B.unit("nettle_hedger", "Nettle Hedger", 2, 3, 4, [], "When I survive damage: Gain 1 Temper and I get +1|+0.",
       [ab("on_survive_damage", temper(), perm("self", 1, 0))], "common",
       "a grumbling gardener covered in nettle stings holding hedge shears")
B.spell("trodden_marrow", "Trodden Marrow", 1, "burst", "Gain 2 Temper. Draw 1.", [temper(2), draw(1)], "common",
        "a large boot standing in the middle of a squashed prize marrow")
B.spell("deep_breaths", "Deep Breaths", 2, "fast", "Grant an ally +1|+3 and Tough this round.",
        [perm("chosen", 1, 3), grant("chosen", "tough", "round")], "common",
        "a giant with his eyes shut tight counting on his fingers", target="ally_unit")
B.unit("the_other_gardener", "The Other Gardener", 3, 3, 5, [], "When your champion levels up: I get +1|+1.",
       [snaps(perm("self", 1, 1))], "common", "a nervous man peeking out from behind a wheelbarrow")
B.landmark("prize_bed", "The Prize Bed", 2, "When your champion levels up: Grant all allies +1|+1.",
           [snaps(perm("all_allies", 1, 1))], "rare", "a perfect vegetable bed with a rosette pinned to a giant marrow")
B.spell("say_sorry", "Say Sorry", 2, "slow", "Heal your Nexus 3 and all allies 3. Draw 1.",
        [heal("own_nexus", 3), heal("all_allies", 3), draw(1)], "common",
        "a giant offering a basket of vegetables with his head bowed")
B.unit("scarecrow_brother", "Scarecrow Brother", 4, 4, 8, [], "When summoned: Deal 1 to all your other allies and gain 1 Temper.",
       [ab("on_summon", dmg("other_allies", 1), temper())], "rare",
       "a giant scarecrow with a turnip head stepping down from its pole", subtypes=["construct"])
B.champion_spell("that_was_my_hat", "That Was My Hat", 2, "fast", "Gain 3 Temper. Grant an ally +2|+1.",
                 [temper(3), perm("chosen", 2, 1)], "a trampled straw hat in the mud, an enormous shadow falling over it",
                 target="ally_unit", kw=[GEN])

B.unit("wasp_keeper", "Wasp Keeper", 2, 3, 3, [], "Round Start: Gain 1 Temper.", [rs(temper())], "common",
       "a veiled woman holding a humming clay wasp nest", support=True)
B.unit("mole_catcher", "Mole Catcher", 1, 3, 3, [], "Last Breath: Gain 2 Temper.", [ab("on_death", temper(2))], "common",
       "a squinting man with a shovel standing on a lawn full of molehills", support=True)
B.spell("rake_in_the_face", "Rake in the Grass", 2, "fast", "Deal 1 to an ally and 3 to the strongest enemy.",
        [dmg("chosen", 1), dmg("strongest_enemy", 3)], "common", "a garden rake swinging up from long grass", target="ally_unit",
        support=True)
B.unit("compost_heap", "Living Compost", 3, 3, 7, [], "When your champion levels up: Heal your Nexus 2.",
       [snaps(heal("own_nexus", 2))], "common", "a steaming heap of compost with kind eyes and mushrooms on its head",
       support=True, subtypes=["treant"])
B.spell("chamomile", "Chamomile", 1, "burst", "Heal an ally fully. Grant it +0|+2.", [heal("chosen", 20), perm("chosen", 0, 2)],
        "common", "a tiny teacup steaming between two enormous fingers", target="ally_unit", support=True)
B.landmark("no_ball_games", "The Garden Wall", 2, "When an ally is hurt: Gain 1 Temper. Round Start: Your champions get +0|+1.",
           [ab("ally_survives_damage", temper()), rs(perm("ally_champions", 0, 1))], "rare",
           "a high brick garden wall with a hole in it shaped like a giant", support=True)
B.unit("pumpkin_hurler", "Pumpkin Hurler", 4, 4, 6, [], "When your champion levels up: Deal 2 to the strongest enemy.",
       [snaps(dmg("strongest_enemy", 2))], "rare", "a broad farmer woman throwing a pumpkin with both hands", support=True)
B.spell("the_last_straw", "The Last Straw", 3, "slow", "Gain 4 Temper. Grant all allies +2|+1.", [temper(4), perm("all_allies", 2, 1)],
        "rare", "a single straw floating down onto a giant's shaking shoulder", support=True)
big(B, "mother_marrow", "The Prize Marrow", 6, 4, 8, ["tough"], "When your champion levels up: I get +2|+2.",
    [snaps(perm("self", 2, 2))], "epic", "a house-sized striped marrow with a sleepy face and a winner's rosette",
    subtypes=["treant"])

ch.deck = {X + "wendell": 2, X + "that_was_my_hat": 2, X + "bean_pole": 2, X + "nettle_hedger": 2, X + "trodden_marrow": 2,
           X + "the_other_gardener": 2, X + "deep_breaths": 1, X + "wasp_keeper": 2, X + "mole_catcher": 2, X + "compost_heap": 2,
           X + "mother_marrow": 1}
ch.reward_cards = [X + "scarecrow_brother", X + "prize_bed", X + "say_sorry"]
ch.stars = {
    1: S("A Bad Morning", "Round Start: Gain 1 Temper. When I level up: I get +2|+2.", rs(temper()),
         snaps(perm("ally_champions", 2, 2))),
    2: S("Basket of Peas", "Game Start: Gain 1 mana gem and create a Trodden Marrow in hand.",
         gs(gem(), create(X + "trodden_marrow"))),
    3: S("Everyone Out of the Garden", "When I level up: Deal 2 to all enemies.", snaps(dmg("all_enemies", 2))),
    4: S("Sorry About the Fence", "Round End: Heal your Nexus 1 for each level-up this battle, up to 5.", re_(heal("own_nexus", {"min": [C("champion_levelups"), 5]}))),
    5: S("Straw Hat, Slightly Burnt", "When I level up: Grant your weakest ally +3|+3 and refill 1 mana.",
         snaps(perm("weakest_ally", 3, 3), op("refill_mana", amount=1))),
    6: S("Oh Dear, Oh Dear", "Every second time I level up in a battle: Rally.",
         snaps(when(rally(), cmp({"mod": [C("champion_levelups"), 2]}, "==", 0)))),
}
ch.alone3 = True
ch.sig = ("Garden Fork, Bent", 2, 4, ["regeneration"])
ch.sig_text = "+2|+4 and Regeneration. Block: Gain 2 Temper."
ch.sig_abilities = [ab("on_block", temper(2))]
ch.relic = ("Trampled Straw Hat", "When you cast a spell: Gain 1 Temper. When I level up: Grant all allies +0|+1.",
            [ab("spell_cast", temper()), snaps(perm("all_allies", 0, 1))])
ch.mark3 = ("Mark of the Sorry Giant", "He left a cabbage on every doorstep.",
            "When your champion levels up: Give the strongest enemy -2|-0.", [snaps(perm("strongest_enemy", -2, 0))])
ch.mark6 = ("Mark of the Flattened Garden", "It will grow back. It always does.",
            "When your champion levels up: Draw 1. Round End: Grant your champions +1|+1.",
            [snaps(draw(1)), re_(perm("ally_champions", 1, 1))])
ch.item = dict(slug="wasp_jar", name="Jar of Wasps", rarity="rare", slots=["unit"],
               text="When summoned: Gain 1 Temper.", look="a jam jar full of angry wasps with holes punched in the lid",
               arch="empower", abilities=[ab("on_summon", temper())])
ch.level_items = level_items(("bean_pole", "Bean Pole", VEST), ("nettle_hedger", "Nettle Hedger", WHET),
                             ("the_other_gardener", "The Other Gardener", WHET), ("trodden_marrow", "Trodden Marrow", INSIGHT),
                             ("mole_catcher", "Mole Catcher", VEST))
ch.story = [("The Marrow Show", "The vegetable show of {adventure} has three judges and one very large entrant.",
             "Wendell came second. Everyone held their breath. He clapped, and the tent fell down."),
            ("The Short Cut", "An army has taken a short cut to {adventure}, straight through a certain garden.",
             "He does not remember the afternoon. The army does."),
            ("The Apology", "Wendell has come to {adventure} to say sorry, and nobody will open the gate.",
             "He left the basket outside and mended the wall while he waited."),
            ("The Quiet Evening", "Nothing at all has happened in {adventure} today. Wendell is watering the beans.",
             "It was the best day of his life.")]
ch.look = ("a shy giant in a straw hat and patched apron holding a tiny watering can, blushing",
           "a walled garden of enormous vegetables under twisted thorn trees")
ch.final_look = "the giant gardener roaring with an uprooted oak in each hand, eyes glowing green, vegetables flying everywhere"
ch.star_motif = "a trampled straw hat"
ch.relic_look = "a flattened, muddy straw hat with a daisy still tucked in the band"

B.unit("hedge_giantess", "Hedge Giantess", 4, 5, 5, [], "When your champion levels up: I get +2|+1.", [snaps(perm("self", 2, 1))],
       "common", "a giant woman trimming a hedge with a sword", general=True)
B.spell("mind_the_beds", "Mind the Beds", 2, "fast", "Deal 1 to an ally and 3 to an enemy at random.",
        [dmg("chosen", 1), dmg("random_enemy", 3)], "common", "a small wooden garden sign, trampled flat", target="ally_unit",
        general=True)
