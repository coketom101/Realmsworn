"""Ottoline Tickwell, the Clocksapper (Gearhaven, Expansion 1; Thomas 2026-12-07: a champion whose bombs count down on
the board, go off for damage, force a draw, and plant the next bomb when one is drawn, so a deck full of bombs chains
explosions to win). Every card, name, number and word is our own.

Engine words (tests/suites/ottoline_bombs.gd, EFFECT_ENGINE.md "Armed bombs"): keyword field plant_when_drawn
(Armed: a landmark that plants itself when drawn), counter bombs_go_off_when_jammed (No Duds: no room -> it goes off at
once), counters countdowns_round and bombs_planted, op copy_landmark, ally_countdown_completes carries event_card."""
from champions63.core import (Batch, S, ab, op, cond, cmp, NOT, C, at_least, perm, temp, grant, dmg, heal, draw,
                              summon, create, ctr, reset, stun, HAS_ENEMY, OTHER)

B = Batch("expansion1", "ottoline")
X = "expansion1:"
GH = "Gearhaven"


def lu(counter, n, into):
    return {"counter": counter, "at_least": n, "into": X + into}


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


# =====================================================================================================================
# Ottoline Tickwell, the Clocksapper (Gearhaven): Bombs are Armed countdown landmarks. Drawn, they plant themselves;
# when one goes off it hits the enemy and you draw, so the next Bomb plants itself. Her second form ticks every other
# landmark when one goes off (a chain), her final form adds Blast (+1 Bomb damage) with every explosion.
# =====================================================================================================================
B.keyword("armed", "Armed", "When you draw me, I plant myself if there is room. When I'm planted, your other landmark closest "
          "to going off ticks down 1.", None,
          glyph="a round brass bomb with a little clock face and a lit spark on top", look="gilded", ai_value=0.8)
B.keywords[-1]["plant_when_drawn"] = True
AR = X + "armed"
BL = C("blast")
CC = X + "clockwork_charge"
SC = X + "shrapnel_charge"
FC = X + "flash_charge"
TICK = op("advance_countdown", target="all_ally_landmarks", amount=1)


def tick(n=1):
    return op("advance_countdown", target="all_ally_landmarks", amount=n)


SOONEST = op("advance_countdown", target="soonest_ally_landmark", amount=1)
DRAWC = op("draw", amount=1, subtype="charge")   # draw the first charge in your deck (none left: nothing)


def boom(n):
    """n + Blast."""
    return {"add": [n, BL]}


def stash(card, n, within):
    e = op("shuffle_into_deck", card=card, within=within)
    if n != 1:
        e["count"] = n
    return e


def bomb(key, name, cost, countdown, text, effects, rarity, look, support=False, token=False, general=False):
    """An Armed countdown landmark: `effects` run when its countdown ends (it goes off)."""
    # Planted (drawn, played from hand or made): your other landmark closest to going off ticks down 1 (Thomas,
    # 2026-12-08), so a fresh bomb can set off the one before it.
    cid = B.landmark(key, name, cost, text, [ab("on_summon", SOONEST), ab("on_countdown", *effects)], rarity, look,
                     countdown=countdown,
                     kw=[AR], support=support, token=token, subtypes=["charge"])
    if general:
        B.cards[-1]["reward_pool"] = True
        B.current.card_ids.remove(cid)
    return cid


ch = B.champion("ottoline", "Ottoline Tickwell", "Clocksapper", GH, "the Tick-Tock Quarter",
                "Ottoline builds bombs the way other Gearhaven tinkers build clocks: small, neat and very punctual. "
                "She packs a satchel full of them every morning, and by evening the satchel is empty.",
                "combo", ["engine"], "intermediate", ["landmarks", "engine"], "inventor", "gear")
B.form("ottoline", "Ottoline Tickwell", 3, 2, 3, [],
       "When summoned: Shuffle 2 Clockwork Charges into the top 6 cards of your deck. Level up: 4 of your "
       "countdowns end.",
       [ab("on_summon", stash(CC, 2, 6))],
       "a young demolitions engineer with soot-smudged goggles and a belt of ticking brass bombs, grinning",
       level_up=lu("countdowns_completed", 4, "ottoline_2"))
B.form("ottoline_2", "Ottoline, Chain-Wright", 3, 3, 4, [],
       "When I level up: Plant a Clockwork Charge. When one of your countdowns ends: Advance your landmarks 1. "
       "Level up: 10 of your countdowns end.",
       [ab("champion_levels_up", summon(CC), cond=NOT(OTHER), per_game=1),
        ab("ally_countdown_completes", TICK)],
       "the demolitions engineer running along a line of brass bombs as they go off one after another behind her",
       level_up=lu("countdowns_completed", 10, "ottoline_3"))
B.form("ottoline_3", "Ottoline, the Grand Detonator", 3, 5, 5, ["tough"],
       "When one of your countdowns ends: Add 1 Blast and advance your landmarks 1.",
       [ab("ally_countdown_completes", ctr("blast", 1), TICK)],
       "the demolitions engineer standing calm on a rooftop as a whole street of bombs goes off in a chain of "
       "golden blasts")

# Bombs (Armed countdown landmarks). OpenAI refused the pictures of Shrapnel Charge, Twin-Cog Charge, Blueprint Copy and
# Ticking Workshop (bomb prompts); Thomas then asked (2026-12-07) for new scenes without bombs in them for those four.
bomb("clockwork_charge", "Clockwork Charge", 1, 2,
     "Countdown 2: Deal 2 to the enemy Nexus, plus 1 for each Blast. Draw a charge.",
     [dmg("enemy_nexus", boom(2)), DRAWC], "common", "a round brass bomb with a little ticking clock face")
bomb("shrapnel_charge", "Shrapnel Charge", 2, 2,
     "Countdown 2: Deal 1 to all enemies, plus 1 for each Blast. Draw a charge.",
     [dmg("all_enemies", boom(1)), DRAWC], "common", "a burst of tiny brass cog teeth and golden sparks scattering across a workshop floor")
bomb("flash_charge", "Flash Charge", 1, 1, "Countdown 1: Stun the strongest enemy. Draw a charge.",
     [stun("strongest_enemy"), DRAWC], "common", "a small copper bomb bursting into a blinding white flash")
bomb("twincog_charge", "Twin-Cog Charge", 1, 3,
     "Countdown 3: Deal 1 to the enemy Nexus. Shuffle 2 Clockwork Charges into the top 6 cards of your deck. Draw a charge.",
     [dmg("enemy_nexus", 1), stash(CC, 2, 6), DRAWC], "rare",
     "two large brass cogwheels turning together, each one casting off a smaller glowing cog")
bomb("thunder_keg", "Thunder Keg", 5, 3,
     "Countdown 3: Deal 4 to the enemy Nexus and 2 to all enemies, plus 1 each for each Blast. Draw 2.",
     [dmg("enemy_nexus", boom(4)), dmg("all_enemies", boom(2)), draw(2)], "epic",
     "a huge oak powder keg wrapped in brass bands with a big clock dial on its lid")

# The arsenal (Thomas 2026-12-07: "make her an explosives expert so she has many types of explosives"): one charge for
# every job. Their pictures show what each one does (frost, smoke, fireworks, confetti), not the charge itself.
bomb("frost_charge", "Frost Charge", 2, 2, "Countdown 2: Frostbite all enemies. Draw a charge.",
     [op("frostbite", target="all_enemies"), DRAWC], "rare",
     "a burst of blue frost spreading across a cobbled street, freezing lamp posts and gears in ice")
bomb("smoke_charge", "Smoke Charge", 1, 1, "Countdown 1: Grant your allies Elusive this round. Draw a charge.",
     [grant("all_allies", "elusive", "round"), DRAWC], "common",
     "thick grey smoke rolling through a Gearhaven alley as cloaked figures slip away into it")
bomb("firework_rocket", "Firework Rocket", 2, 2,
     "Countdown 2: Three times, deal 1 to a random enemy, plus 1 for each Blast. Draw a charge.",
     [op("repeat", times=3, effects=[dmg("random_enemy", boom(1))]), DRAWC], "common",
     "a brass firework rocket streaking up over clock towers and bursting into golden stars")
bomb("sticky_charge", "Sticky Charge", 2, 2,
     "Countdown 2: Deal 3 to the strongest enemy, plus 1 for each Blast. Draw a charge.",
     [dmg("strongest_enemy", boom(3)), DRAWC], "common",
     "a lump of glowing tar-black clockwork stuck fast to a knight's shield, sparks spitting from it")
bomb("mining_charge", "Mining Charge", 2, 2, "Countdown 2: Draw 2.", [draw(2)], "rare",
     "a mine tunnel blasted open in a shower of rock, a glittering seam of gems shining behind it")
bomb("confetti_charge", "Confetti Charge", 1, 1, "Countdown 1: Grant your allies +1|+1.",
     [perm("all_allies", 1, 1)], "common",
     "a shower of golden confetti and streamers over cheering Gearhaven soldiers")
bomb("mortar_shell", "Mortar Shell", 3, 3,
     "Countdown 3: Deal 3 to the enemy Nexus and 2 to the weakest enemy, plus 1 each for each Blast. Draw a charge.",
     [dmg("enemy_nexus", boom(3)), dmg("weakest_enemy", boom(2)), DRAWC], "rare",
     "a squat brass mortar on a city wall firing a glowing arc over the rooftops at night")
ARSENAL = [CC, SC, FC, X + "frost_charge", X + "smoke_charge", X + "firework_rocket", X + "sticky_charge",
           X + "mining_charge", X + "confetti_charge", X + "mortar_shell"]


def any_charge(n, within):
    """Shuffle n random charges from her arsenal into the top `within` cards of your deck."""
    one = op("choose_random", options=[[stash(c, 1, within)] for c in ARSENAL])
    return one if n == 1 else op("repeat", times=n, effects=[one])


B.spell("grab_bag", "Grab Bag", 2, "burst",
        "Shuffle 3 random charges from Ottoline's arsenal into the top 8 cards of your deck. Draw 1.",
        [any_charge(3, 8), draw(1)], "rare",
        "an open tinker's trunk overflowing with brass gadgets, coloured rockets and glowing jars")

# The rest of her own cards.
B.unit("sapper_apprentice", "Sapper Apprentice", 1, 1, 2, [],
       "When summoned: Shuffle a Clockwork Charge into the top 4 cards of your deck.",
       [ab("on_summon", stash(CC, 1, 4))], "common",
       "a nervous young apprentice carrying a crate of ticking bombs very carefully", subtypes=["inventor"])
B.unit("powder_mole", "Powder Mole", 2, 2, 2, [], "When summoned: Draw a Clockwork Charge.",
       [ab("on_summon", draw(1, card=CC))], "common",
       "a mole in a tiny miner's helmet pushing a brass bomb out of a tunnel", subtypes=["beast"])
B.unit("blast_warden", "Blast Warden", 3, 3, 4, ["tough"],
       "When one of your countdowns ends: Grant me +1|+1.",
       [ab("ally_countdown_completes", perm("self", 1, 1))], "common",
       "a broad soldier in a soot-black blast suit holding a riveted iron shield", subtypes=["soldier"])
B.unit("clocktower_gunner", "Clocktower Gunner", 4, 4, 4, [], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", TICK)], "rare",
       "a gunner on top of a clock tower lighting a cannon as the clock strikes", subtypes=["soldier"])
B.spell("short_wick", "Short Wick", 1, "burst", "Advance your landmarks 1. Draw 1.", [TICK, draw(1)], "common",
        "a gloved hand snipping a bomb's wick much shorter with brass scissors")
B.spell("stockpile", "Stockpile", 2, "slow",
        "Shuffle 3 Clockwork Charges into the top 8 cards of your deck. Draw 2.",
        [stash(CC, 3, 8), draw(2)], "common", "a cellar stacked to the ceiling with brass bombs")
B.spell("blueprint_copy", "Blueprint Copy", 2, "fast",
        "Plant a copy of one of your landmarks, with the same countdown left.",
        [op("copy_landmark", target="chosen")], "rare",
        "a young tinker tracing a glowing clockwork blueprint onto a second sheet of paper on a drafting table", target="ally_landmark")
B.landmark("ticking_workshop", "Ticking Workshop", 3,
           "Round Start: Shuffle 2 Clockwork Charges into the top 4 cards of your deck.",
           [rs(stash(CC, 2, 4))], "rare",
           "a cluttered clockmaker's workshop with hundreds of clocks and gears ticking on the shelves")
B.spell("blast_primer", "Blast Primer", 2, "burst", "Add 1 Blast. Draw 2.", [ctr("blast", 1), draw(2)], "rare",
        "a tinker pouring glittering black powder into a funnel")
B.champion_spell("detonate", "Detonate", 2, "fast", "Advance your landmarks 2. Then plant a Clockwork Charge.",
                 [tick(2), summon(CC)], "a gloved thumb pressing a big red brass button")

# Support cards (Ottoline's runs only): eight.
B.unit("wick_runner", "Wick Runner", 1, 2, 2, [], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", TICK)], "common", "a quick little girl running with a lit match towards a row of bombs",
       support=True, subtypes=["inventor"])
B.unit("powder_carrier", "Powder Carrier", 2, 2, 3, [], "Last Breath: Plant a Flash Charge.",
       [ab("on_death", summon(FC))], "common", "a porter staggering under a barrel of black powder", support=True,
       subtypes=["soldier"])
B.spell("brass_satchel", "Brass Satchel", 1, "burst",
        "Shuffle 2 Shrapnel Charges into the top 6 cards of your deck. Draw 1.", [stash(SC, 2, 6), draw(1)], "common",
        "a leather satchel stuffed with spiked bombs", support=True)
B.unit("blast_shield_bearer", "Blast-Shield Bearer", 3, 2, 5, ["tough"],
       "When one of your countdowns ends: Heal your Nexus 1.",
       [ab("ally_countdown_completes", heal("own_nexus", 1))], "common",
       "a soldier crouched behind a huge riveted blast shield as sparks fly past", support=True, subtypes=["soldier"])
bomb("echo_charge", "Echo Charge", 3, 2,
     "Countdown 2: Deal 2 to the strongest enemy, plus 1 for each Blast. Plant a Clockwork Charge.",
     [dmg("strongest_enemy", boom(2)), summon(CC)], "rare",
     "a bomb going off and leaving a smaller ticking bomb behind in the smoke", support=True)
B.spell("overwound", "Overwound", 3, "fast", "Add 1 Blast and advance your landmarks 2. Draw 1.",
        [ctr("blast", 1), tick(2), draw(1)], "rare",
        "a brass key cranked so far that the clockwork springs glow red", support=True)
B.unit("chief_demolitionist", "Chief Demolitionist", 5, 5, 5, [], "When summoned: Add 1 Blast and draw 1.",
       [ab("on_summon", ctr("blast", 1), draw(1))], "rare",
       "a stern old demolitions chief with a magnificent soot-grey moustache and a plunger detonator", support=True,
       subtypes=["inventor"])
bomb("rigged_crate", "Rigged Crate", 2, 1,
     "Countdown 1: Shuffle 3 Clockwork Charges into the top 6 cards of your deck. Draw a charge.",
     [stash(CC, 3, 6), DRAWC], "rare", "a wooden crate with wires and a clock poking out of it", support=True)

ch.deck = {X + "ottoline": 2, X + "detonate": 2, CC: 2, SC: 2, X + "firework_rocket": 2, X + "sticky_charge": 2,
           X + "twincog_charge": 2, X + "sapper_apprentice": 2, X + "short_wick": 2, X + "blast_warden": 2}
ch.reward_cards = [X + "grab_bag", X + "thunder_keg", X + "stockpile", X + "blueprint_copy", X + "clocktower_gunner",
                   X + "ticking_workshop", X + "blast_primer", X + "powder_mole", FC, X + "frost_charge",
                   X + "smoke_charge", X + "mining_charge", X + "confetti_charge", X + "mortar_shell"]
LAST = "last_tick"
ch.stars = {
    1: S("Packed Satchel", "Game Start: Shuffle 3 random charges from Ottoline's arsenal into the top 10 cards of your "
         "deck and count 1 countdown toward Ottoline's level-up.",
         gs(any_charge(3, 10), ctr("countdowns_completed", 1))),
    2: S("Spare Springs", "Game Start: Gain 1 mana gem and create a Short Wick in hand.",
         gs(gem(), create(X + "short_wick"))),
    3: S("Morning Delivery", "Round Start: Plant a Shrapnel Charge.", rs(summon(SC))),
    4: S("No Duds", "Game Start: Add 1 Blast. When you draw an Armed card with no room on your board, it goes off at "
         "once.", gs(ctr("bombs_go_off_when_jammed", 1), ctr("blast", 1))),
    5: S("Demolition Crew", "When one of your countdowns ends: Grant all allies +1|+0.",
         ab("ally_countdown_completes", perm("all_allies", 1, 0))),
    6: S("The Last Tick", "Game Start: Add 2 Blast. The first time 3 of your countdowns end in one round, all your "
         "other landmarks' countdowns end too.",
         gs(ctr("blast", 2)), rs(reset(LAST)),
         ab("ally_countdown_completes", ctr(LAST, 1), op("advance_countdown", target="all_ally_landmarks", amount=99),
            cond=[cmp(C("countdowns_round"), ">=", 3), cmp(C(LAST), "<=", 0)])),
}
ch.alone3 = True
ch.sig = ("Sapper's Goggles", 1, 1, ["tough"])
ch.sig_text = "+1|+1 and Tough. When one of your countdowns ends: Grant me +1|+0."
ch.sig_abilities = [ab("ally_countdown_completes", perm("self", 1, 0))]
ch.relic = ("Brass Pocket Watch", "Game Start: Plant a Clockwork Charge and advance your landmarks 1.",
            [gs(summon(CC), TICK)])
ch.mark3 = ("Mark of the Clocksapper", "Everything ends on time.",
            "When one of your countdowns ends: Deal 1 to the strongest enemy.",
            [ab("ally_countdown_completes", dmg("strongest_enemy", 1), cond=HAS_ENEMY)])
ch.mark6 = ("Mark of the Grand Detonator", "Tick, tick, tick.",
            "Round End: Add 1 Blast and advance your landmarks 1.", [re_(ctr("blast", 1), TICK)])
ch.item = dict(slug="charge_satchel", name="Charge Satchel", rarity="rare", slots=["unit"],
               text="+1|+0. When summoned: Shuffle a Clockwork Charge into the top 4 cards of your deck.",
               look="a small leather satchel with a brass clock bomb peeking out of it",
               arch="engine", power=1, abilities=[ab("on_summon", stash(CC, 1, 4))])
ch.level_items = [(X + "sapper_apprentice", "base:item_padded_vest", "Your Sapper Apprentices start with Padded Vest (+0|+3)"),
                  (X + "short_wick", "base:item_thrift_rune", "Your Short Wicks start with Thrift Rune (cost 1 less)"),
                  (X + "blast_warden", "base:item_padded_vest", "Your Blast Wardens start with Padded Vest (+0|+3)"),
                  (X + "detonate", "base:item_thrift_rune", "Your Detonates start with Thrift Rune (cost 1 less)"),
                  (X + "grab_bag", "base:item_thrift_rune", "Your Grab Bags start with Thrift Rune (cost 1 less)")]
ch.story = [("The Stuck Clock", "The great clock of {adventure} has stopped, and nobody can find the jammed cog.",
             "Ottoline found it with a very small bomb. The clock is running again, a little faster than before."),
            ("The Rubble Road", "A rockfall has closed the only road through {adventure}.",
             "Ottoline cleared it in one afternoon and nine neat bangs. The road is wider now."),
            ("The Rival Sapper", "A rival tinker in {adventure} says his bombs go off louder than Ottoline's.",
             "They do. Hers go off on time. He has gone home to work on that."),
            ("The Last Tick", "An iron fortress blocks the way through {adventure}, and its walls have never fallen.",
             "Ottoline planted one charge, then another, then all of them. The walls fell in perfect order.")]
ch.look = ("a young demolitions engineer with soot-smudged brass goggles, a leather apron and a belt of ticking bombs",
           "a Gearhaven street of clock towers and chimneys at dusk")
ch.final_look = "the demolitions engineer on a rooftop as a whole street of bombs goes off in a chain of golden blasts"
ch.star_motif = "a round brass bomb with a clock face and a spark"
ch.relic_look = "an old brass pocket watch with a tiny bomb fuse coming out of its winding crown"

# General cards (reward pool).
B.unit("gearhaven_sapper", "Gearhaven Sapper", 2, 2, 3, [], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", TICK)], "common", "a sapper in a brass helmet winding the key on a clockwork device",
       general=True, subtypes=["inventor"])
bomb("pocket_charge", "Pocket Charge", 1, 1, "Countdown 1: Deal 1 to all enemies.",
     [dmg("all_enemies", 1)], "common", "a tiny brass bomb no bigger than an apple, ticking in an open palm",
     general=True)
