"""Merrit Kinsworth (Thornwild, Expansion 1; design-space champion 2026-12-08): Kindred. A Kindred creature is a sleepy
young thing; when a second copy of it comes into play, the two wake as one grown creature (op coalesce copies 1,
keyword kindred; card field coalesce_into). Counter coalesced, trigger ally_coalesces.
Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "merrit")
TW = "Thornwild"

KINDRED = B.keyword("kindred", "Kindred",
                    "When summoned: If another copy of me is on your board, we wake as one grown creature with both "
                    "our Power and Health.",
                    abilities=[ab("on_summon", op("coalesce", target="self", copies=1, keyword="kindred"))],
                    glyph="two small antlered heads leaning together under a crescent leaf", look="petals",
                    ai_value=0.6)


def kin(key, name, cost, p, h, kw, into, text, abil, rarity, look, sub="beast", **k):
    return B.unit(key, name, cost, p, h, [KINDRED] + list(kw), text, abil, rarity, look, coalesce_into=X + into,
                  subtypes=[sub], **k)


def grown(key, name, cost, p, h, kw, text, abil, rarity, look, sub="beast"):
    return B.unit(key, name, cost, p, h, kw, text, abil, rarity, look, token=True, subtypes=[sub])


ch = B.champion("merrit", "Merrit Kinsworth", "Keeper of the Twinwood", TW, "the hollow oaks of the Twinwood",
                "In the Twinwood, nothing grows up alone. Merrit raises the forest's young in pairs, and when two of a "
                "kind find each other, they wake into something the old woods remember.",
                "midrange", ["growth", "swarm"], "beginner", ["swarm", "giants"], "thistling", "spiral")
B.form("merrit", "Merrit Kinsworth", 3, 2, 4, [],
       "When summoned: Create a Dozing Fawn in hand. Level up: Kindred have woken twice.",
       [ab("on_summon", create(X + "dozing_fawn"))],
       "a young man in a moss-green cloak with a fawn and an owlet sleeping in his arms, in a twilit oak wood",
       level_up=lu("coalesced", 2, "merrit_2"))
B.form("merrit_2", "Merrit, Twinwood Warden", 3, 3, 5, [],
       "Round Start: Create a Dozing Fawn in hand. When Kindred wake: Grant them +1|+1. Level up: Kindred have woken "
       "4 times.",
       [rs(create(X + "dozing_fawn")), ab("ally_coalesces", perm("event_unit", 1, 1))],
       "the young warden walking between two great stags under a canopy of glowing leaves",
       level_up=lu("coalesced", 4, "merrit_3"))
B.form("merrit_3", "Merrit, Voice of the Kin", 3, 5, 7, ["regeneration"],
       "Round Start: Create 2 Dozing Fawns in hand. When Kindred wake: Grant them +2|+2 and draw 1.",
       [rs(create(X + "dozing_fawn", 2)), ab("ally_coalesces", perm("event_unit", 2, 2), draw(1))],
       "the warden with antlers of light, a whole herd of great twin beasts waking around him in a silver wood")

kin("dozing_fawn", "Dozing Fawn", 1, 1, 1, [], "waking_stag", "", [], "common",
    "a tiny spotted fawn curled up asleep in the moss")
grown("waking_stag", "Waking Stag", 3, 3, 3, ["challenger"], "", [], "rare",
      "a great stag with branching antlers rising from the moss, eyes opening")
kin("sleepy_owlet", "Sleepy Owlet", 2, 1, 2, [], "great_horned_owl", "When summoned: Draw 1.",
    [ab("on_summon", draw(1))], "common",
    "a fluffy grey owlet blinking sleepily on a branch")
grown("great_horned_owl", "Great Horned Owl", 4, 3, 5, ["elusive"], "", [], "rare",
      "a huge horned owl spreading its wings over a moonlit wood")
kin("nesting_hare", "Nesting Hare", 2, 2, 1, ["quick_attack"], "thunder_hare", "", [], "common",
    "a small brown hare asleep in a nest of grass")
grown("thunder_hare", "Thunder Hare", 4, 5, 3, ["quick_attack", "overwhelm"], "", [], "rare",
      "a giant hare bounding through the trees, its feet striking sparks")
kin("burrow_badger", "Burrow Badger", 3, 2, 4, ["tough"], "badger_brute", "", [], "common",
    "a badger in a little leather helmet digging a tunnel with its claws, dirt flying, seen from inside the tunnel")
grown("badger_brute", "Badger Brute", 6, 5, 8, ["tough", "challenger"], "", [], "epic",
      "a badger the size of a bear standing on its hind legs, claws like scythes")
B.spell("lullaby_of_kin", "Lullaby of Kin", 2, "slow", "Create a Sleepy Owlet and a Nesting Hare in hand.",
        [create(X + "sleepy_owlet"), create(X + "nesting_hare")], "common",
        "a young man humming to two sleeping animals under a glowing leaf")
B.spell("wake_the_wood", "Wake the Wood", 3, "slow", "Summon a Dozing Fawn and a Nesting Hare.",
        [summon(X + "dozing_fawn"), summon(X + "nesting_hare")], "common",
        "small animals waking in the dawn light of an old oak wood")
B.landmark("twin_oaks", "Twin Oaks", 3, "Round Start: Create a Dozing Fawn in hand.",
           [rs(create(X + "dozing_fawn"))], "rare", "two huge oaks grown together into one trunk, nests in the branches")
B.champion_spell("two_of_a_kind", "Two of a Kind", 2, "burst",
                 "Summon a Dozing Fawn. Create a Dozing Fawn in hand.",
                 [summon(X + "dozing_fawn"), create(X + "dozing_fawn")],
                 "two fawns touching noses in a ring of mushrooms, a glow between them")

# support cards (8)
kin("pine_kit", "Pine Kit", 1, 1, 2, [], "pine_fox", "", [], "common", "a tiny red fox kit asleep in pine needles",
    support=True)
grown("pine_fox", "Pine Fox", 3, 4, 3, ["elusive"], "", [], "rare",
      "a sleek red fox with a tail like a torch darting between pines")
kin("mossling_twin", "Mossling Twin", 2, 2, 2, [], "moss_elder", "", [], "common",
    "a little moss creature hugging its own reflection in a pool", sub="thistling", support=True)
grown("moss_elder", "Moss Elder", 5, 5, 5, ["regeneration"], "", [], "epic",
      "a tall moss-covered elder of the wood with a lantern of fireflies", sub="treant")
B.unit("kin_caller", "Kin Caller", 2, 2, 3, [], "When summoned: Create a Pine Kit in hand.",
       [ab("on_summon", create(X + "pine_kit"))], "common", "a girl blowing a reed whistle among the ferns",
       support=True, subtypes=["thistling"])
B.spell("call_of_the_pair", "Call of the Pair", 1, "burst", "Create a Pine Kit in hand. Draw 1.",
        [create(X + "pine_kit"), draw(1)], "common", "two pawprints side by side glowing in the mud", support=True)
B.spell("grown_together", "Grown Together", 2, "burst", "Grant your Kindred +2|+2.",
        [perm("all_allies", 2, 2, with_keyword=KINDRED)], "common",
        "two vines twisting together into one thick trunk", support=True, kw=[KINDRED])
B.landmark("den_of_pairs", "Den of Pairs", 2, "Round Start: Create a Pine Kit in hand. When Kindred wake: Grant "
           "them +1|+1.", [rs(create(X + "pine_kit")), ab("ally_coalesces", perm("event_unit", 1, 1))], "common",
           "a cosy burrow under tree roots with pairs of sleeping animals", support=True)
B.unit("twinwood_ranger", "Twinwood Ranger", 4, 4, 4, [], "When summoned: Summon a Nesting Hare.",
       [ab("on_summon", summon(X + "nesting_hare"))], "rare",
       "a ranger with a longbow and a hare sitting on her boot", support=True, subtypes=["hunter"])
B.unit("antler_matriarch", "Antler Matriarch", 6, 5, 6, ["challenger"],
       "When summoned: Summon 2 Dozing Fawns.", [ab("on_summon", summon(X + "dozing_fawn", 2))], "epic",
       "a towering white doe with silver antlers guarding two fawns", support=True, subtypes=["beast"])

ch.deck = {X + "merrit": 2, X + "two_of_a_kind": 2, X + "dozing_fawn": 2, X + "sleepy_owlet": 2,
           X + "nesting_hare": 2, X + "burrow_badger": 2, X + "lullaby_of_kin": 2, X + "pine_kit": 2,
           X + "kin_caller": 2, X + "grown_together": 2}
ch.reward_cards = [X + "wake_the_wood", X + "twin_oaks", X + "mossling_twin"]

ch.stars = {
    1: S("Early Riser", "Game Start: Create a Sleepy Owlet in hand. Merrit counts 1 waking toward his level-up.",
         gs(create(X + "sleepy_owlet"), ctr("coalesced", 1))),
    2: S("Warm Nest", "Game Start: Gain 1 mana gem and create a Nesting Hare in hand.",
         gs(gem(), create(X + "nesting_hare"))),
    3: S("Never the Last", "When Kindred wake: Create a Pine Kit in hand and grant your Kindred +1|+0.",
         ab("ally_coalesces", create(X + "pine_kit"), perm("all_allies", 1, 0, with_keyword=KINDRED))),
    4: S("Seasoned Kin", "Round Start: Grant your Kindred Everywhere +1|+1.",
         rs(op("buff", target="all_allies", power=1, health=1, duration="permanent", with_keyword=KINDRED,
               everywhere=True))),
    5: S("The Herd Moves", "When Kindred wake: Grant your other allies +1|+0.",
         ab("ally_coalesces", perm("other_allies", 1, 0))),
    6: S("All Grown Up", "Round Start: Summon a Waking Stag. Your Kindred wake with Overwhelm.",
         rs(summon(X + "waking_stag")), ab("ally_coalesces", grant("event_unit", "overwhelm"))),
}
ch.alone3 = True
ch.sig = ("Twinwood Crook", 2, 2, ["regeneration"])
ch.sig_text = "+2|+2 and Regeneration. When I attack: Create a Dozing Fawn in hand."
ch.sig_abilities = [ab("on_attack", create(X + "dozing_fawn"))]
ch.relic = ("Pair of Acorns", "Game Start: Summon a Dozing Fawn.", [gs(summon(X + "dozing_fawn"))])
ch.mark3 = ("Mark of the Twinwood", "Nothing in the Twinwood grows up alone.",
            "When Kindred wake: Grant your champions +2|+0.", [ab("ally_coalesces", perm("ally_champions", 2, 0))])
ch.mark6 = ("Mark of the Waking Herd", "Two by two, the forest stands up.",
            "Round Start: Grant your Kindred +1|+1 and create a Pine Kit in hand.",
            [rs(perm("all_allies", 1, 1, with_keyword=KINDRED), create(X + "pine_kit"))])
ch.item = dict(slug="twin_acorn_charm", name="Twin Acorn Charm", rarity="rare", slots=["unit"],
               text="When summoned: Grant your Kindred +1|+0.", look="two acorns joined at the cap on a green cord",
               arch="swarm", abilities=[ab("on_summon", perm("all_allies", 1, 0, with_keyword=KINDRED))])
ch.level_items = level_items(("dozing_fawn", "Dozing Fawn", VEST), ("nesting_hare", "Nesting Hare", WHET),
                             ("burrow_badger", "Burrow Badger", VEST), ("lullaby_of_kin", "Lullaby of Kin", THRIFT),
                             ("sleepy_owlet", "Sleepy Owlet", WHET))
ch.story = [("The Lonely Fawn", "A fawn in {adventure} lost its twin and will not wake.",
             "Merrit found the other one hiding in a stump. They woke up as a stag."),
            ("The Silent Wood", "Every creature in {adventure} has fallen into a sleep it cannot leave.",
             "Merrit sang them awake two at a time. It took all night."),
            ("The Poacher", "Someone in {adventure} is catching young animals in pairs.",
             "Merrit opened every cage. The poacher met the grown-ups."),
            ("The Old Twins", "Two ancient beasts sleep under {adventure}, apart for a thousand years.",
             "Merrit brought them back together. The whole wood woke up to watch.")]
ch.look = ("a young man in a moss-green cloak with a fawn and an owlet sleeping in his arms",
           "a twilit wood of hollow oaks with pairs of glowing eyes in the branches")
ch.final_look = "the warden with antlers of light, a whole herd of great twin beasts waking around him in a silver wood"
ch.star_motif = "two leaves joined at one stem"
ch.relic_look = "two acorns joined at the cap, glowing green"

# general reward cards
kin("pond_duckling", "Pond Duckling", 1, 1, 2, [], "river_swan", "", [], "common",
    "a fluffy duckling asleep on a lily pad", general=True)
grown("river_swan", "River Swan", 3, 3, 4, ["elusive"], "", [], "rare",
      "a proud white swan with wings spread over a misty river")
kin("cub_of_the_hills", "Cub of the Hills", 3, 2, 3, [], "hill_bear", "", [], "common",
    "a round bear cub snoozing on a hillside", general=True)
grown("hill_bear", "Hill Bear", 6, 6, 6, ["overwhelm"], "", [], "epic",
      "a huge brown bear roaring on a hilltop")
