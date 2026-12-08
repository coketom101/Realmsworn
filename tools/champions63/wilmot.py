"""Wilmot Latterday (Cinderholt, Expansion 1; design-space champion 2026-12-08): Prelude and Bide. Prelude spells
(subtype prelude) do a small thing now and put their Coda in your hand to finish later (Codas count coda_cast). Bide
puts a card on a slow fuse: it waits some Round Starts, then goes off for free (op bide {card, rounds}; counter bided,
which levels Wilmot). Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "wilmot")
CH = "Cinderholt"

BIDE = B.keyword("bide", "Bide",
                 "Bide: The card is set on a slow fuse. After the rounds shown, at Round Start, it goes off for free: "
                 "a unit is summoned, a spell's effects happen.", glyph="an hourglass with a burning fuse wound round "
                 "it", look="embers", ai_value=0.0)
PRELUDE = B.keyword("prelude", "Prelude",
                    "Prelude: I do a small thing now and put my Coda in your hand to finish the piece later.",
                    glyph="a sheet of music torn in two halves, both glowing", look="runes", ai_value=0.0)


def bide(card, rounds):
    return op("bide", card=X + card, rounds=rounds)


def prelude(key, name, cost, speed, text, effects, coda, rarity, look, **k):
    return B.spell(key, name, cost, speed, text, list(effects) + [create(X + coda)], rarity, look,
                   kw=[PRELUDE], subtypes=["prelude"], **k)


def coda(key, name, cost, speed, text, effects, rarity, look, **k):
    return B.spell(key, name, cost, speed, text, list(effects) + [ctr("coda_cast")], rarity, look, token=True,
                   subtypes=["prelude"], **k)


ch = B.champion("wilmot", "Wilmot Latterday", "The Patient Flame", CH, "the slow furnaces of Emberdeep",
                "Everyone in Cinderholt is in a hurry except Wilmot. He lights a fuse, sits down, pours a cup of tea "
                "and waits. He has never once been early, and nothing he has ever lit has failed to go off.",
                "control", ["spells", "engine"], "expert", ["spells", "engine"], "mage", "lantern")
B.form("wilmot", "Wilmot Latterday", 3, 2, 4, [BIDE],
       "When summoned: Bide a Slow Ember for 2 rounds. Level up: 3 Bide cards have gone off.",
       [ab("on_summon", bide("slow_ember", 2))],
       "a calm old man in a soot-grey coat holding a long lit fuse and a teacup, waiting",
       level_up=lu("bided", 3, "wilmot_2"))
B.form("wilmot_2", "Wilmot, Keeper of Fuses", 3, 3, 5, [BIDE],
       "Round Start: Bide a Slow Ember for 1 round. Level up: 7 Bide cards have gone off.",
       [rs(bide("slow_ember", 1))],
       "the old man sitting in an armchair among a dozen burning fuses that run off in every direction",
       level_up=lu("bided", 7, "wilmot_3"))
B.form("wilmot_3", "Wilmot, the Patient Flame", 3, 5, 7, [BIDE],
       "Round Start: Bide a Patient Inferno for 1 round. When summoned: Bide a Slumbering Golem for 1 round.",
       [rs(bide("patient_inferno", 1)), ab("on_summon", bide("slumbering_golem", 1))],
       "the old man calmly sipping tea as a hundred fuses finally reach the end and the sky lights up behind him")

# Bide payloads (tokens)
B.spell("slow_ember", "Slow Ember", 2, "slow", "Deal 2 to all enemies.", [dmg("all_enemies", 2)], "common",
        "a single glowing ember drifting down onto a field and bursting into a ring of fire", token=True)
B.spell("patient_inferno", "Patient Inferno", 6, "slow", "Deal 3 to all enemies and 2 to the enemy Nexus.",
        [dmg("all_enemies", 3), dmg("enemy_nexus", 2)], "epic",
        "a slow-burning wall of fire rolling over a battlefield", token=True)
B.unit("slumbering_golem", "Slumbering Golem", 7, 7, 7, ["overwhelm"], "", [], "epic",
       "a huge golem of black iron and slow lava waking up and stretching", token=True, subtypes=["elemental"])
B.unit("ember_whelp", "Kindling Whelp", 2, 3, 2, [], "", [], "common",
       "a small lizard of glowing coals stretching after a long nap", token=True, subtypes=["elemental"])

# own cards
B.spell("light_the_fuse", "Long Fuse", 1, "burst", "Bide a Slow Ember for 2 rounds. Draw 1.",
        [bide("slow_ember", 2), draw(1)], "common", "a match lighting a long fuse that runs off into the dark",
        kw=[BIDE])
B.spell("wait_for_it", "Wait for It", 2, "slow", "Bide a Slumbering Golem for 2 rounds.",
        [bide("slumbering_golem", 2)], "rare", "an old man raising one finger, a huge shadow rising behind a hill",
        kw=[BIDE])
B.unit("fuse_tender", "Fuse Tender", 2, 2, 3, [], "When summoned: Bide a Kindling Whelp for 1 round.",
       [ab("on_summon", bide("ember_whelp", 1))], "common",
       "a young apprentice in a soot apron carefully lighting a row of fuses", subtypes=["smith"])
prelude("spark_overture", "Spark Overture", 1, "burst", "Deal 1 to an enemy. Create its Coda, Spark Finale, in hand.",
        [dmg("chosen", 1)], "spark_finale", "common", "a conductor's baton throwing a single spark", target="enemy_unit")
coda("spark_finale", "Spark Finale", 2, "fast", "Deal 3 to an enemy.", [dmg("chosen", 3)], "common",
     "a baton coming down and a great burst of sparks exploding", target="enemy_unit")
prelude("opening_of_ash", "Opening of Ash", 2, "slow", "Summon a Kindling Whelp. Create its Coda, Closing of Ash, "
        "in hand.", [summon(X + "ember_whelp")], "closing_of_ash", "common",
        "the first notes of music turning into curls of ash in the air")
coda("closing_of_ash", "Closing of Ash", 3, "slow", "Summon 2 Kindling Whelps. Grant all allies +1|+0.",
     [summon(X + "ember_whelp", 2), perm("all_allies", 1, 0)], "common",
     "the last notes of music bursting into glowing ash creatures")
B.unit("hourglass_keeper", "Hourglass Keeper", 3, 2, 4, [], "Round Start: Grant me +1|+1.",
       [rs(perm("self", 1, 1))], "common", "a tiny clockwork owl perched on a pile of sand-filled glass bulbs, turning one over with its beak",
       subtypes=["mage"])
B.landmark("long_furnace", "Long Furnace", 3, "Round Start: Bide a Slow Ember for 2 rounds.",
           [rs(bide("slow_ember", 2))], "rare", "a long low furnace with fuses snaking out of its doors")
B.champion_spell("all_in_good_time", "All in Good Time", 3, "slow",
                 "Bide a Slow Ember for 1 round and a Slumbering Golem for 2 rounds.",
                 [bide("slow_ember", 1), bide("slumbering_golem", 2)],
                 "an old man winding a pocket watch as fuses burn toward a distant hill", kw=[BIDE])

# support cards (8)
B.unit("tea_boy", "Tea Boy", 1, 1, 2, [], "When summoned: Draw 1.",
       [ab("on_summon", draw(1))], "common", "a boy carrying a tray of steaming tea through a smoky workshop",
       support=True, subtypes=["smith"])
B.spell("slow_burn", "Slow Burn", 1, "burst", "Bide a Kindling Whelp for 1 round. Draw 1.",
        [bide("ember_whelp", 1), draw(1)], "common", "a fuse burning very slowly into a pile of coals",
        support=True, kw=[BIDE])
prelude("first_movement", "First Movement", 2, "fast", "Grant an ally +2|+0 this round. Create its Coda, Last "
        "Movement, in hand.", [temp("chosen", 2, 0)], "last_movement", "common",
        "a fighter stepping forward on the first beat of a drum", target="ally_unit", support=True)
coda("last_movement", "Last Movement", 2, "fast", "Grant an ally +2|+2.", [perm("chosen", 2, 2)], "common",
     "a fighter striking a final pose as the music ends", target="ally_unit")
B.unit("cinder_sentry", "Cinder Sentry", 3, 3, 4, ["tough"], "When summoned: Bide a Kindling Whelp for 2 rounds.",
       [ab("on_summon", bide("ember_whelp", 2))], "common",
       "a guard in blackened armour standing calmly by a burning fuse", support=True, subtypes=["smith"])
B.landmark("clocktower_of_ash", "Clocktower of Ash", 2, "Round End: Bide a Slow Ember for 3 rounds.",
           [re_(bide("slow_ember", 3))], "common", "a tall soot-black clock tower over a smelting town",
           support=True)
B.unit("delayed_drake", "Delayed Drake", 4, 4, 4, [], "When summoned: Bide a Slow Ember for 2 rounds.",
       [ab("on_summon", bide("slow_ember", 2))], "rare", "a sleepy red drake yawning out a little puff of fire",
       support=True, subtypes=["drake"])
B.spell("grand_finale_of_cinders", "Cinder Cadenza", 5, "slow", "Bide a Patient Inferno for 2 rounds. Draw 2.",
        [bide("patient_inferno", 2), draw(2)], "epic", "an orchestra of fire playing its last chord",
        support=True, kw=[BIDE])
B.unit("patient_hermit", "Lava Hermit", 2, 1, 3, [], "When summoned: Bide a Slumbering Golem for 4 rounds.",
       [ab("on_summon", bide("slumbering_golem", 4))], "common",
       "an old hermit sitting cross-legged on a cooling lava rock, eyes closed", support=True, subtypes=["mage"])

ch.deck = {X + "wilmot": 2, X + "all_in_good_time": 2, X + "light_the_fuse": 2, X + "fuse_tender": 2,
           X + "spark_overture": 2, X + "opening_of_ash": 2, X + "hourglass_keeper": 2, X + "slow_burn": 2,
           X + "tea_boy": 2, X + "cinder_sentry": 2}
ch.reward_cards = [X + "wait_for_it", X + "long_furnace", X + "first_movement"]

ch.stars = {
    1: S("Pocket Watch", "Game Start: Bide a Slow Ember for 1 round. Wilmot counts 1 Bide toward his level-up.",
         gs(bide("slow_ember", 1), ctr("bided", 1))),
    2: S("Tea Break", "Game Start: Gain 1 mana gem and create a Long Fuse in hand.",
         gs(gem(), create(X + "light_the_fuse"))),
    3: S("Well Worth the Wait", "Round Start: Grant all allies +1|+0 and Bide a Kindling Whelp for 1 round.",
         rs(perm("all_allies", 1, 0), bide("ember_whelp", 1))),
    4: S("Patience Pays", "Game Start: Bide a Slumbering Golem for 3 rounds.",
         gs(bide("slumbering_golem", 3))),
    5: S("Second Movement", "When you cast a spell: Grant your weakest ally +1|+1.",
         ab("spell_cast", perm("weakest_ally", 1, 1))),
    6: S("All Fuses Lit", "Round Start: Bide a Patient Inferno for 2 rounds.",
         rs(bide("patient_inferno", 2))),
}
ch.alone3 = True
ch.sig = ("Smouldering Teacup", 2, 2, ["tough"])
ch.sig_text = "+2|+2 and Tough. When I attack: Bide a Slow Ember for 1 round."
ch.sig_abilities = [ab("on_attack", bide("slow_ember", 1))]
ch.relic = ("Coil of Long Fuse", "Game Start: Bide a Patient Inferno for 3 rounds and create a Cinder Cadenza in hand.",
            [gs(bide("patient_inferno", 3), create(X + "grand_finale_of_cinders"))])
ch.mark3 = ("Mark of the Patient Flame", "Never early. Never late.",
            "Round Start: Bide a Kindling Whelp for 2 rounds and grant your champions +1|+0.",
            [rs(bide("ember_whelp", 2), perm("ally_champions", 1, 0))])
ch.mark6 = ("Mark of the Last Fuse", "Everything he lit goes off in the end.",
            "Round Start: Bide a Slow Ember for 1 round and grant your champions +1|+1.",
            [rs(bide("slow_ember", 1), perm("ally_champions", 1, 1))])
ch.item = dict(slug="slow_match", name="Slow Match", rarity="rare", slots=["unit"],
               text="When summoned: Bide a Kindling Whelp for 1 round.", look="a coil of slow-burning match cord",
               arch="engine", abilities=[ab("on_summon", bide("ember_whelp", 1))])
ch.level_items = level_items(("fuse_tender", "Fuse Tender", VEST), ("hourglass_keeper", "Hourglass Keeper", WHET),
                             ("light_the_fuse", "Long Fuse", INSIGHT), ("spark_overture", "Spark Overture",
                                                                            THRIFT),
                             ("cinder_sentry", "Cinder Sentry", WHET))
ch.story = [("The Hurried Town", "Everyone in {adventure} is rushing to beat a coming fire.",
             "Wilmot sat down and had tea. The fire went round him."),
            ("The Unlit Beacon", "The great beacon of {adventure} will not light.",
             "Wilmot lit a fuse a week long. It lit on time, to the minute."),
            ("The Impatient Rival", "A young fire-mage in {adventure} says Wilmot is too slow.",
             "The young mage burned out by lunch. Wilmot's fuses were still going at supper."),
            ("The Last Fuse", "A fuse laid a hundred years ago runs under {adventure}.",
             "Wilmot followed it to the end and lit it. He'd always wanted to see what it did.")]
ch.look = ("a calm old man in a soot-grey coat holding a long lit fuse and a teacup",
           "a smoky furnace hall with fuses running along the walls like vines")
ch.final_look = "the old man calmly sipping tea as a hundred fuses finally reach the end and the sky lights up behind him"
ch.star_motif = "an hourglass with a flame inside"
ch.relic_look = "a coil of slow-burning fuse cord with a tiny glowing end"

# general reward cards
B.unit("sleepy_salamander", "Sleepy Salamander", 2, 2, 2, [], "When summoned: Bide a Kindling Whelp for 2 rounds.",
       [ab("on_summon", bide("ember_whelp", 2))], "common",
       "a fat orange salamander dozing on a warm rock", general=True, subtypes=["elemental"])
B.spell("later_then", "Later, Then", 1, "burst", "Bide a Slow Ember for 3 rounds. Draw 1.",
        [bide("slow_ember", 3), draw(1)], "common", "a candle being set on a windowsill to burn through the night",
        general=True, kw=[BIDE])
