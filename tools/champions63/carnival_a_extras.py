"""The Hollow Carnival, part A: Moxie Puffwright (Pop), Ringmaster Corvo Lurch (Spotlight, WIN), Madame Zell (Tarot),
Iron Otto (Strongman), Vesper Knell (Knives). Every piece of each kit lives in its champion's block (see core.py)."""
from champions63.carnival_base_extras import (B, X, HC, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp,
                                              grant, dmg, heal, draw, summon, create, ctr, rally, stun, HAS_ENEMY, OTHER,
                                              lu, gs, rs, re_, gem, with_sub, with_kw, harmful, balloon, BALLOON,
                                              IS_BALLOON, NOT_BALLOON, POPS, pop_all)

# =====================================================================================================================
# 54. Moxie Puffwright (Pop): each Pop unit also makes a Balloon of itself; when the Balloon pops, the unit's When
# summoned effect happens again. Balloons are Ephemeral, so most pop at Round End.
# =====================================================================================================================
B.keyword("pop", "Pop", "When summoned: Summon a Balloon of me. When it pops, my When summoned effect happens again.",
          [ab("on_summon", balloon("self"))],
          glyph="a striped balloon bursting into paper confetti", look="sparks", ai_value=0.8)
POP = X + "pop"
ch = B.champion("moxie", "Moxie Puffwright", "the Balloon Seller", HC, "the Balloon Wagon",
                "Moxie sells balloons from a painted wagon at the carnival gate. Every balloon she ties is shaped like "
                "someone in the crowd, and when it pops, that someone does what they did all over again.",
                "combo", ["swarm", "engine"], "intermediate", ["swarm", "engine"], "performer", "spiral")
B.form("moxie", "Moxie Puffwright", 2, 2, 3, [POP], "When summoned: Summon a Balloon. Level up: 4 Balloons have popped.",
       [ab("on_summon", balloon())],
       "a wiry young woman balloon seller with short dark curls in a patched striped coat holding a bunch of many-coloured paper balloons",
       level_up=lu("pops", 4, "moxie_2"))
B.form("moxie_2", "Moxie, Queen of Strings", 2, 3, 4, [POP],
       "When summoned: Summon a Balloon. When you summon another ally, summon a Balloon of it (twice a round). "
       "Level up: 12 Balloons have popped.",
       [ab("on_summon", balloon()), ab("ally_summoned", balloon("event_unit"), cond=[OTHER, NOT_BALLOON], per_round=2)],
       "the young woman balloon seller with short dark curls standing on her wagon roof, a great cloud of balloons tied to her wrists",
       level_up=lu("pops", 12, "moxie_3"))
B.form("moxie_3", "Moxie, the Thousand Strings", 2, 5, 5, [POP],
       "When summoned: Summon a Balloon. When you summon another ally, summon a Balloon of it. When a Balloon pops, "
       "deal 1 to the weakest enemy.",
       [ab("on_summon", balloon()), ab("ally_summoned", balloon("event_unit"), cond=[OTHER, NOT_BALLOON]),
        ab("balloon_pops", dmg("weakest_enemy", 1), cond=HAS_ENEMY)],
       "the young woman balloon seller with short dark curls floating above the big top on a thousand balloon strings, confetti falling like snow")
B.unit("squeaky_twister", "Squeaky Twister", 1, 1, 2, [POP], "When summoned: Grant your weakest ally +1|+1.",
       [ab("on_summon", perm("weakest_ally", 1, 1))], "common",
       "a gangly balloon twister folding a long balloon into a crooked dog shape")
B.unit("tent_peg_urchin", "Tent-Peg Urchin", 2, 2, 2, [POP], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a grinning scamp in a flat cap hammering a tent peg, a balloon tied to his belt")
B.unit("helium_hawker", "Helium Hawker", 3, 3, 2, [POP], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "rare",
       "a hawker with a brass gas tank on her back filling balloons in the dusk")
B.unit("ribbon_juggler", "Ribbon Juggler", 2, 2, 3, [POP], "When summoned: Grant your other allies +0|+1.",
       [ab("on_summon", perm("other_allies", 0, 1))], "common",
       "a juggler spinning hoops trailing long faded ribbons")
B.unit("big_top_strongarm", "Big Top Strongarm", 5, 5, 5, [POP], "When summoned: Grant your other allies +1|+1.",
       [ab("on_summon", perm("other_allies", 1, 1))], "epic",
       "a huge tent-rigger hauling a big-top rope, balloons bobbing on his shoulders")
B.spell("pin_prick", "Pin Prick", 1, "burst", "Pop an ally Balloon. Draw 2.", [op("kill", target="chosen"), draw(2)],
        "common", "a long hat pin pricking a balloon, a burst of paper confetti", target="ally_unit",
        target_subtype="balloon")
B.landmark("balloon_wagon", "The Balloon Wagon", 3, "Round Start: Summon a Balloon of your strongest ally.",
           [rs(balloon("strongest_ally"))], "epic", "a painted wagon at a carnival gate, heaped with balloons on strings")
B.champion_spell("up_up_and_away", "Up, Up and Away", 3, "slow", "Summon a Balloon of each ally. Draw 1.",
                 [balloon("all_allies"), draw(1)],
                 "the balloon seller letting go of a hundred strings as the balloons rise over the tents")
B.unit("candy_floss_vendor", "Candy Floss Vendor", 2, 2, 2, [POP], "When summoned: Heal your Nexus 2.",
       [ab("on_summon", heal("own_nexus", 2))], "common", "a vendor spinning pale pink candy floss on a cart", support=True)
B.unit("carousel_rider", "Carousel Rider", 1, 1, 2, ["scout"], "When summoned: Summon a Balloon.",
       [ab("on_summon", balloon())], "common", "a rider on a chipped carousel horse with a balloon tied to the pole",
       support=True)
B.spell("tie_a_string", "Tie a String", 2, "fast", "Summon a Balloon of an ally. Draw 1.", [balloon("chosen"), draw(1)],
        "common", "two hands tying a balloon string around a performer's wrist", target="ally_unit", support=True)
B.unit("ticket_taker", "Ticket Taker", 3, 3, 3, [], "When a Balloon pops, grant me +1|+1.",
       [ab("balloon_pops", perm("self", 1, 1))], "rare", "a gaunt ticket taker in a booth punching torn tickets",
       support=True)
B.unit("gas_lamp_tender", "Gas Lamp Tender", 2, 1, 4, [], "Round End: Summon a Balloon.", [re_(balloon())], "common",
       "a lamp tender lighting gas lamps along the midway with a long pole", support=True)
B.spell("confetti_burst", "Confetti Burst", 2, "fast", "Deal 1 to a random enemy for each Balloon you have. Pop them.",
        [op("repeat", times={"subtype_count": "balloon"}, effects=[dmg("random_enemy", 1)]), pop_all()], "rare",
        "an explosion of paper confetti and burst balloon skins over a crowd", support=True)
B.unit("ring_acrobat", "Ring Acrobat", 4, 4, 3, [POP], "When summoned: Summon a Balloon of your strongest other ally.",
       [ab("on_summon", balloon("strongest_other_ally"))], "rare",
       "an acrobat in sequins hanging from a ring under the big top", support=True)
B.landmark("pump_house", "The Pump House", 2, "When played: Summon 2 Balloons. When a Balloon pops, grant your strongest ally +1|+1.",
           [ab("on_play", balloon(n=2)), ab("balloon_pops", perm("strongest_ally", 1, 1))], "rare",
           "a little shed of brass pipes and gauges that fills the carnival's balloons", support=True)
ch.deck = {X + "moxie": 2, X + "up_up_and_away": 2, X + "squeaky_twister": 2, X + "tent_peg_urchin": 2,
           X + "helium_hawker": 2, X + "ribbon_juggler": 2, X + "big_top_strongarm": 2, X + "pin_prick": 2,
           X + "candy_floss_vendor": 2, X + "tie_a_string": 2}
ch.reward_cards = [X + "balloon_wagon", X + "ring_acrobat", X + "confetti_burst"]
ch.stars = {
    1: S("Loose Strings", "Game Start: Add 2 pops toward my level-up. Round Start: Summon a Balloon.",
         gs(ctr("pops", 2)), rs(balloon())),
    2: S("Fresh Stock", "Game Start: Gain 1 mana gem and create a Squeaky Twister in hand.",
         gs(gem(), create(X + "squeaky_twister"))),
    3: S("Tangled Strings", "Game Start: Add 4 pops toward my level-up. Round Start: Summon a Balloon of your strongest ally.",
         gs(ctr("pops", 4)), rs(balloon("strongest_ally"))),
    4: S("Pick a Fight", "When you summon a Balloon, grant it Challenger.",
         ab("ally_summoned", grant("event_unit", "challenger"), cond=IS_BALLOON)),
    5: S("Lighter Than Air", "When a Balloon pops, grant all allies +0|+1.", ab("balloon_pops", perm("all_allies", 0, 1))),
    6: S("A Sky Full of Faces", "Round Start: Summon a Balloon of every ally.", rs(balloon("all_allies"))),
}
ch.sig = ("Moxie's Lucky String", 1, 2, ["scout"])
ch.relic = ("Bundle of Strings", "When a Balloon pops, draw 1 (once a round).",
            [ab("balloon_pops", draw(1), per_round=1)])
ch.mark3 = ("Mark of the Wagon", "Every face in the crowd has a balloon waiting.",
            "When you summon an ally that costs 2 or less, summon a Balloon of it (once a round).",
            [ab("ally_summoned", balloon("event_unit"), cond=[cmp({"event_cost": True}, "<=", 2), NOT_BALLOON], per_round=1)])
ch.mark6 = ("Mark of the Thousand Strings", "Hold on tight.",
            "When a Balloon pops, grant your champions +1|+1.",
            [ab("balloon_pops", perm("ally_champions", 1, 1))])
ch.item = dict(slug="helium_charm", name="Helium Charm", rarity="rare", slots=["unit"],
               text="When summoned: Summon a Balloon of me.", look="a tiny brass gas valve charm on a striped ribbon",
               arch="swarm", abilities=[ab("on_summon", balloon("self"))])
ch.level_items = [(X + "squeaky_twister", "base:item_padded_vest", "Your Squeaky Twisters start with Padded Vest (+0|+3)"),
                  (X + "pin_prick", "base:item_insight_rune", "Your Pin Pricks start with Insight Rune (also draw 1)"),
                  (X + "tent_peg_urchin", "base:item_whetstone", "Your Tent-Peg Urchins start with Whetstone (+2|+0)"),
                  (X + "helium_hawker", "base:item_lean_build", "Your Helium Hawkers start with Lean Build (cost 1 less)"),
                  (X + "big_top_strongarm", "base:item_giants_pulse", "Your Big Top Strongarms start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The First Balloon", "A crowd gathers at the wagon in {adventure}, and none of them have faces Moxie knows.",
             "By the end of the night every stranger had a balloon, and every balloon knew a name."),
            ("Strings Cut", "Someone in {adventure} is cutting the strings of Moxie's balloons.",
             "The cutter turned out to be a balloon too, one that wanted to float away. Moxie let it."),
            ("The Gas Runs Low", "The brass tanks are nearly empty. There is said to be more in {adventure}.",
             "The tanks are full again, and they hiss in a voice that sounds a little like laughing."),
            ("The Thousand Strings", "Moxie ties the biggest balloon the carnival has ever seen, over {adventure}.",
             "It rose over the big top and burst like a firework, and for a moment every act played twice.")]
ch.look = ("a wiry young woman balloon seller with short dark curls in a patched striped coat and fingerless gloves, a bunch of many-coloured paper "
           "balloons on strings", "a carnival gate at dusk, faded bunting and gas lamps, pale balloons drifting overhead")
ch.final_look = "the balloon seller floating above a faded big top on a thousand balloon strings, confetti falling"
ch.star_motif = "a cluster of striped balloons on tangled strings"
ch.relic_look = "a bundle of frayed balloon strings tied with a brass ring"

# =====================================================================================================================
# 55. Ringmaster Corvo Lurch (Spotlight): the ally in the centre of the board takes the act's bonus. WIN: 15 Balloons
# have popped in one battle (the show sells out).
# =====================================================================================================================
B.keyword("spotlight", "Spotlight", "Round Start: Grant the ally in the centre of your board +1|+1 this round.",
          [rs(temp("centre_ally", 1, 1))], glyph="a round spotlight beam falling on an empty ring", look="halo",
          ai_value=0.5)
SPOT = X + "spotlight"
WIN15 = ab("balloon_pops", op("win_game", reason="The show sold out: 15 Balloons popped"), cond=at_least("pops", 15))
ch = B.champion("corvo", "Ringmaster Corvo Lurch", "the Ringmaster", HC, "the Big Top",
                "Corvo has run the Hollow Carnival for longer than anyone can remember, and the posters never change. "
                "He promises that one night the show will sell out, and when it does, the carnival will finally rest.",
                "combo", ["alt_win", "swarm"], "expert", ["swarm", "empower"], "performer", "crown")
ch.short = "Corvo"
B.form("corvo", "Corvo Lurch", 3, 2, 4, [SPOT],
       "When summoned: Summon 2 Balloons. When 15 Balloons have popped, you win. Level up: 5 Balloons have popped.",
       [ab("on_summon", balloon(n=2)), WIN15],
       "a tall gaunt ringmaster in a moth-eaten red tailcoat and top hat raising a silver-tipped cane",
       level_up=lu("pops", 5, "corvo_2"))
B.form("corvo_2", "Corvo, Master of the Ring", 3, 3, 5, [SPOT],
       "Round Start: Summon a Balloon. When 15 Balloons have popped, you win. Level up: 10 Balloons have popped.",
       [rs(balloon()), WIN15],
       "the gaunt ringmaster in the centre ring under a single spotlight, arms spread to an unseen crowd",
       level_up=lu("pops", 10, "corvo_3"))
B.form("corvo_3", "Corvo, the Show That Never Ends", 3, 5, 6, [SPOT],
       "Round Start: Summon 2 Balloons. When a Balloon pops, grant the centre ally +1|+0. When 15 Balloons have popped, "
       "you win.",
       [rs(balloon(n=2)), ab("balloon_pops", perm("centre_ally", 1, 0)), WIN15],
       "the ringmaster bowing before a packed phantom audience as balloons rise to the top of the tent")
B.unit("balloon_seller", "Balloon Barker", 2, 2, 2, [SPOT], "When summoned: Summon a Balloon.", [ab("on_summon", balloon())],
       "common", "a barker in a striped waistcoat waving a fistful of balloons at passers-by")
B.unit("stilt_walker", "Stilt Walker", 4, 3, 5, [SPOT], "When summoned: Summon 2 Balloons.",
       [ab("on_summon", balloon(n=2))], "common", "a towering stilt walker in a long coat over the crowd, balloons in hand")
B.spell("bravo", "Bravo!", 2, "fast", "Grant the centre ally +2|+2 this round. Summon a Balloon.",
        [temp("centre_ally", 2, 2), balloon()], "common", "a crowd of shadowy hands applauding under a spotlight")
B.unit("hoop_dancer", "Fire Hoop Dancer", 3, 3, 3, [SPOT], "When a Balloon pops, grant me +1|+0.",
       [ab("balloon_pops", perm("self", 1, 0))], "rare", "a dancer leaping through a burning hoop in the ring")
B.unit("brass_band", "Ringside Brass Band", 4, 3, 5, [SPOT], "Round Start: Summon a Balloon.", [rs(balloon())], "rare",
       "a little ringside brass band in faded uniforms, tuba and drum")
B.spell("grand_finale", "Grand Finale", 4, "slow", "Grant all allies +1|+1. Draw 1. Pop all your Balloons.",
        [perm("all_allies", 1, 1), draw(1), pop_all()], "epic", "the whole ring bursting with balloons and streamers as the acts bow")
B.landmark("the_big_top", "The Big Top", 3, "Round Start: Summon a Balloon and grant the centre ally +1|+1.",
           [rs(balloon(), perm("centre_ally", 1, 1))], "epic",
           "a huge faded red and cream big top tent glowing from inside at night")
B.champion_spell("showstopper", "Showstopper", 3, "slow", "Summon 3 Balloons. Grant the centre ally +2|+2.",
                 [balloon(n=3), perm("centre_ally", 2, 2)],
                 "the ringmaster pointing his cane up as balloons burst from his top hat")
B.unit("usher_of_the_ring", "Usher of the Ring", 1, 1, 2, [SPOT], "When summoned: Grant the centre ally +1|+0.",
       [ab("on_summon", perm("centre_ally", 1, 0))], "common", "a small usher with a lantern guiding guests to their seats",
       support=True)
B.spell("roll_up", "Roll Up, Roll Up!", 1, "burst", "Summon 2 Balloons.", [balloon(n=2)], "common",
        "a barker's megaphone with balloons streaming out of it", support=True)
B.unit("poster_paster", "Poster Paster", 2, 2, 3, [], "When a Balloon pops, grant the centre ally +0|+1.",
       [ab("balloon_pops", perm("centre_ally", 0, 1))], "common",
       "a man pasting peeling carnival posters on a fence at night", support=True)
B.unit("lion_of_the_ring", "Ring Lion", 4, 4, 4, [SPOT, "challenger"], "", [], "common",
       "a scarred old lion on a painted tub in the ring", support=True, subtypes=["beast"])
B.spell("in_the_spotlight", "In the Spotlight", 2, "fast", "Grant the centre ally +3|+0 and Barrier this round.",
        [temp("centre_ally", 3, 0), grant("centre_ally", "barrier", "round")], "common",
        "a white spotlight beam hitting a performer frozen mid-bow", support=True)
B.unit("sell_out_crowd", "Sell-Out Crowd", 5, 4, 6, [], "When a Balloon pops, grant me +1|+0. When summoned: Summon 2 Balloons.",
       [ab("on_summon", balloon(n=2)), ab("balloon_pops", perm("self", 1, 0))], "epic",
       "a packed stand of pale faceless audience members in their best clothes", support=True)
B.spell("intermission", "Intermission", 3, "slow", "Draw 2. Summon a Balloon.", [draw(2), balloon()], "rare",
        "an empty ring during the interval, a single balloon drifting down", support=True)
B.landmark("ticket_booth", "Ticket Booth", 2, "Round End: Summon a Balloon. If 10 Balloons have popped, draw 1.",
           [re_(balloon(), when(draw(1), at_least("pops", 10)))], "rare",
           "a little gilded ticket booth with a cracked glass window", support=True)
ch.deck = {X + "corvo": 2, X + "showstopper": 2, X + "balloon_seller": 2, X + "stilt_walker": 2, X + "bravo": 2,
           X + "hoop_dancer": 2, X + "brass_band": 2, X + "grand_finale": 2, X + "usher_of_the_ring": 2,
           X + "roll_up": 2}
ch.reward_cards = [X + "the_big_top", X + "sell_out_crowd", X + "ticket_booth"]
ch.stars = {
    1: S("Opening Night", "Game Start: Add 2 pops toward my level-up. Round Start: Grant the centre ally +1|+0.",
         gs(ctr("pops", 2)), rs(perm("centre_ally", 1, 0))),
    2: S("Free Tickets", "Game Start: Gain 1 mana gem and create a Balloon Barker in hand.",
         gs(gem(), create(X + "balloon_seller"))),
    3: S("Second Night", "Game Start: Add 4 pops toward my level-up. Round Start: Grant the centre ally +1|+1.",
         gs(ctr("pops", 4)), rs(perm("centre_ally", 1, 1))),
    4: S("Standing Room Only", "Balloons count twice toward my win and level-ups.",
         ab("balloon_pops", ctr("pops", 1))),
    5: S("House Lights", "Round Start: Summon a Balloon.", rs(balloon())),
    6: S("Sold Out", "When 10 Balloons have popped, you win.",
         ab("balloon_pops", op("win_game", reason="The show sold out early"), cond=at_least("pops", 10))),
}
ch.sig = ("Ringmaster's Top Hat", 1, 1, ["challenger"])
ch.relic = ("Ringmaster's Whistle", "When a Balloon pops, grant the centre ally +1|+1 (once a round).",
            [ab("balloon_pops", perm("centre_ally", 1, 1), per_round=1)])
ch.mark3 = ("Mark of the Ring", "Everyone gets one night in the light.",
            "When you summon a Balloon, grant the centre ally +0|+1.",
            [ab("ally_summoned", perm("centre_ally", 0, 1), cond=IS_BALLOON)])
ch.mark6 = ("Mark of the Sell-Out Show", "Not a seat left in the house.", "Round End: Summon 2 Balloons.",
            [re_(balloon(n=2))])
ch.item = dict(slug="ringmasters_cane", name="Ringmaster's Cane", rarity="rare", slots=["unit"],
               text="Round Start: Summon a Balloon and grant the centre ally +1|+0.",
               look="a black cane with a tarnished silver ball top", arch="swarm",
               abilities=[rs(balloon(), perm("centre_ally", 1, 0))])
ch.level_items = [(X + "balloon_seller", "base:item_padded_vest", "Your Balloon Barkers start with Padded Vest (+0|+3)"),
                  (X + "bravo", "base:item_thrift_rune", "Your Bravos start with Thrift Rune (cost 1 less)"),
                  (X + "stilt_walker", "base:item_lean_build", "Your Stilt Walkers start with Lean Build (cost 1 less)"),
                  (X + "grand_finale", "base:item_insight_rune", "Your Grand Finales start with Insight Rune (also draw 1)"),
                  (X + "brass_band", "base:item_giants_pulse", "Your Ringside Brass Bands start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Roll Up", "The posters have appeared in {adventure} overnight. Corvo has a show to fill.",
             "Every seat in {adventure} was taken, and nobody remembers buying a ticket."),
            ("The Missing Act", "One of Corvo's acts has run off to {adventure}. The show cannot go on without it.",
             "The act came back. It says it never left. Corvo says that's what they all say."),
            ("A Rival Show", "A brighter, newer carnival has pitched its tents in {adventure}.",
             "By morning the rival's tents were faded and patched, and its posters showed Corvo's face."),
            ("The Last Night", "Corvo announces the final show in {adventure}. Tonight, the house sells out.",
             "The last balloon popped and the crowd stood up as one. The carnival rested, for a little while.")]
ch.look = ("a tall gaunt ringmaster in a moth-eaten crimson tailcoat and battered top hat with a silver-tipped cane",
           "the inside of a faded big top, an empty centre ring under one spotlight, tiers of dark seats")
ch.final_look = "the ringmaster bowing before a packed phantom audience as balloons rise to the top of the tent"
ch.star_motif = "a battered top hat under a spotlight beam"
ch.relic_look = "a dented brass ringmaster's whistle on a red cord"

# =====================================================================================================================
# 56. Madame Zell (Tarot): plants cursed Fortunes in the enemy deck; they come true when drawn.
# =====================================================================================================================
B.current = None
FALL = B.spell("fortune_falling_tent", "The Falling Tent", 0, "burst",
               "Fortune. When your opponent draws me: Deal 3 to their strongest unit.",
               [dmg("strongest_enemy", 3)], None, "a tarot-style card showing a big top collapsing in the wind",
               token=True, hex=True)
CHAIR = B.spell("fortune_empty_chair", "The Empty Chair", 0, "burst",
                "Fortune. When your opponent draws me: Stun their strongest unit. If you have room, draw 1.",
                # only with room: a chain of Fortunes with a full hand burned Zell's own deck (2026-12-25)
                [stun("strongest_enemy"), draw({"min": [1, {"sub": [10, {"count": "hand"}]}]})], None,
                "a tarot-style card showing an empty ringside chair under a spotlight", token=True, hex=True)
MIRROR = B.spell("fortune_cracked_mirror", "The Cracked Mirror", 0, "burst",
                 "Fortune. When your opponent draws me: Deal 1 to each of their units and their Nexus.",
                 [dmg("all_enemies", 1), dmg("enemy_nexus", 1)], None,
                 "a tarot-style card showing a cracked hall-of-mirrors glass", token=True, hex=True)
FINAL = B.spell("fortune_final_card", "The Final Card", 0, "burst",
                "Fortune. When your opponent draws me: Kill their strongest unit.",
                [op("kill", target="strongest_enemy")], None,
                "a tarot-style card showing a hooded figure snuffing a candle", token=True, hex=True)


def plant(within=None, n=1):
    """Plant a random Fortune (one of three) in the enemy deck, among the top `within` cards if given."""
    opts = []
    for card in (FALL, CHAIR, MIRROR):
        e = op("shuffle_into_deck", side="enemy", card=card)
        if within:
            e["within"] = within
        opts.append([e])
    out = op("choose_random", options=opts)
    return out if n == 1 else op("repeat", times=n, effects=[out])


B.keyword("tarot", "Tarot", "When summoned: Plant a random Fortune in the top 3 of the enemy deck. It comes true when they draw it.",
          [ab("on_summon", plant(within=3))], glyph="a fanned hand of three tarot-style cards", look="runes", ai_value=0.6)
TAROT = X + "tarot"
BURST = C("hexes_burst")
ch = B.champion("zell", "Madame Zell", "the Fortune Teller", HC, "the Fortune Wagon",
                "Madame Zell reads cards in a wagon hung with beads and old silk. She has never told a happy fortune, "
                "and every one she has told has come true. Now she deals them out to the carnival's enemies.",
                "control", ["removal", "engine"], "intermediate", ["removal", "engine"], "performer", "eye")
B.form("zell", "Madame Zell", 3, 3, 4, [TAROT], "Level up: 3 of your Fortunes have come true.", [],
       "an old fortune teller in a beaded shawl and silk headscarf turning over a tarot-style card by candlelight",
       level_up=lu("hexes_burst", 3, "zell_2"))
B.form("zell_2", "Zell, Reader of Ruin", 3, 4, 5, [TAROT],
       "Round Start: Plant a random Fortune in the top 3 of the enemy deck. Level up: 8 of your Fortunes have come true.",
       [rs(plant(within=3))],
       "the fortune teller with a spread of glowing cards floating in the air before her",
       level_up=lu("hexes_burst", 8, "zell_3"))
B.form("zell_3", "Zell, the Last Fortune", 3, 5, 6, [TAROT],
       "Round Start: Plant 2 random Fortunes in the top 3 of the enemy deck. When a Fortune comes true, deal 1 to the "
       "enemy Nexus.",
       [rs(plant(within=3, n=2)), ab("hex_bursts", dmg("enemy_nexus", 1))],
       "the fortune teller's eyes white as the cards circle her like moths around a flame")
B.unit("palm_reader", "Palm Reader", 1, 1, 3, [TAROT], "", [], "common",
       "a young palm reader holding a stranger's hand up to a lantern")
B.unit("crystal_gazer", "Crystal Gazer", 2, 2, 3, [TAROT], "When a Fortune comes true, draw 1 (once a round).",
       [ab("hex_bursts", draw(1), per_round=1)], "rare", "a veiled woman peering into a clouded crystal ball")
B.spell("cross_my_palm", "Cross My Palm", 1, "burst", "Plant a random Fortune in the top 3 of the enemy deck. Draw 1.",
        [plant(within=3), draw(1)], "common", "a silver coin pressed into an open palm")
B.spell("read_the_cards", "Read the Cards", 3, "fast",
        "Plant 2 random Fortunes in the top 3 of the enemy deck. Your opponent draws 1.",
        [plant(within=3, n=2), op("draw", amount=1, side="enemy")], "rare",
        "three tarot-style cards laid out on a velvet cloth, the middle one turning by itself")
B.unit("veiled_seer", "Veiled Seer", 4, 3, 5, [TAROT], "When a Fortune comes true, grant me +1|+1.",
       [ab("hex_bursts", perm("self", 1, 1))], "common", "a seer in a long black veil sitting very still")
B.unit("lantern_medium", "Lantern-Eyed Medium", 5, 4, 6, [TAROT], "When summoned: Plant 2 more random Fortunes.",
       [ab("on_summon", plant(within=8, n=2))], "epic", "a medium with glowing lantern-light eyes holding a planchette")
B.landmark("fortune_booth", "Fortune Teller's Booth", 2, "Round Start: Plant a random Fortune in the enemy deck.",
           [rs(plant(within=8))], "epic", "a little wagon booth hung with beads, a painted eye over the door")
B.champion_spell("the_last_card", "The Last Card", 4, "slow",
                 "Plant The Final Card in the top 2 of the enemy deck. Draw 1.",
                 [op("shuffle_into_deck", side="enemy", card=FINAL, within=2), draw(1)],
                 "the fortune teller laying down a single black card with a candle snuffed beside it")
B.unit("bead_curtain_lurker", "Bead-Curtain Lurker", 2, 3, 2, [TAROT], "", [], "common",
       "a pale face peering through a curtain of glass beads", support=True)
B.spell("ill_omen", "Ill Omen", 2, "fast", "Deal 1 to an enemy. Plant a random Fortune in the top 3 of the enemy deck.",
        [dmg("chosen", 1), plant(within=3)], "common", "a black moth landing on a lit candle", target="enemy_unit",
        support=True)
B.unit("fate_weaver", "Fate Weaver", 3, 3, 4, [], "When a Fortune comes true, deal 1 to the weakest enemy.",
       [ab("hex_bursts", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "rare",
       "an old woman knitting with red thread that runs off into the dark", support=True)
B.spell("stack_the_deck", "Stack the Deck", 2, "burst", "Plant 2 random Fortunes in the top 4 of the enemy deck.",
        [plant(within=4, n=2)], "common", "a dealer's hands shuffling a deck of cards in a blur", support=True)
B.unit("candle_keeper", "Candle Keeper", 1, 1, 3, [], "When a Fortune comes true, heal your Nexus 1.",
       [ab("hex_bursts", heal("own_nexus", 1))], "common", "a hunched keeper carrying a tray of dripping candles",
       support=True)
B.unit("fortune_raven", "Fortune Raven", 3, 2, 2, [TAROT, "elusive"], "", [], "common",
       "a ragged raven carrying a tarot-style card in its beak", support=True, subtypes=["beast"])
B.spell("seal_their_fate", "Seal Their Fate", 3, "slow", "Plant a random Fortune on top of the enemy deck. Your opponent draws 2.",
        [plant(within=1), op("draw", amount=2, side="enemy")], "rare", "a wax seal pressed onto a folded fortune",
        support=True)
B.landmark("hall_of_tarot", "Hall of Fortunes", 2,
           "When played: Plant 2 random Fortunes in the enemy deck. When a Fortune comes true, grant all allies +1|+0 this round.",
           [ab("on_play", plant(within=8, n=2)), ab("hex_bursts", temp("all_allies", 1, 0))], "rare",
           "a long tent lined with giant painted fortune cards", support=True)
ch.deck = {X + "zell": 2, X + "the_last_card": 2, X + "palm_reader": 2, X + "crystal_gazer": 2, X + "cross_my_palm": 2,
           X + "read_the_cards": 2, X + "veiled_seer": 2, X + "lantern_medium": 2, X + "ill_omen": 2,
           X + "bead_curtain_lurker": 2}
ch.reward_cards = [X + "fortune_booth", X + "fate_weaver", X + "stack_the_deck"]
ch.stars = {
    1: S("Marked Cards", "Game Start: Add 1 Fortune toward my level-up and plant a random Fortune in the top 5 of the enemy deck.",
         gs(ctr("hexes_burst", 1), plant(within=5))),
    2: S("A Coin for the Reading", "Game Start: Gain 1 mana gem and create a Cross My Palm in hand.",
         gs(gem(), create(X + "cross_my_palm"))),
    3: S("Marked Deck", "Game Start: Add 2 Fortunes toward my level-up and plant 2 random Fortunes in the top 5 of the enemy deck.",
         gs(ctr("hexes_burst", 2), plant(within=5, n=2))),
    4: S("Fate Repeats", "When a Fortune comes true, plant another in the enemy deck.",
         ab("hex_bursts", plant(within=8))),
    5: S("Good Omens", "When a Fortune comes true, grant all allies +0|+1.", ab("hex_bursts", perm("all_allies", 0, 1))),
    6: S("It Is Written", "Round Start: Plant a random Fortune on top of the enemy deck.", rs(plant(within=1))),
}
ch.sig = ("Zell's Silk Scarf", 0, 2, ["spellshield"])
ch.relic = ("Deck of Ill Omens", "When a Fortune comes true, heal your Nexus 2.",
            [ab("hex_bursts", heal("own_nexus", 2))])
ch.mark3 = ("Mark of the Crystal", "It was always going to happen.",
            "When a Fortune comes true, deal 1 to the weakest enemy.",
            [ab("hex_bursts", dmg("weakest_enemy", 1), cond=HAS_ENEMY)])
ch.mark6 = ("Mark of the Final Card", "There is always one more card.",
            "Round Start: Plant The Final Card in the enemy deck (once a game).",
            [rs(op("shuffle_into_deck", side="enemy", card=FINAL, within=6), per_game=1)])
ch.item = dict(slug="fortune_beads", name="Fortune Beads", rarity="rare", slots=["unit"],
               text="When summoned: Plant a random Fortune in the top 3 of the enemy deck.",
               look="a string of glass fortune beads with a painted eye charm", arch="removal",
               abilities=[ab("on_summon", plant(within=3))])
ch.level_items = [(X + "palm_reader", "base:item_padded_vest", "Your Palm Readers start with Padded Vest (+0|+3)"),
                  (X + "cross_my_palm", "base:item_insight_rune", "Your Cross My Palms start with Insight Rune (also draw 1)"),
                  (X + "crystal_gazer", "base:item_whetstone", "Your Crystal Gazers start with Whetstone (+2|+0)"),
                  (X + "read_the_cards", "base:item_thrift_rune", "Your Read the Cards start with Thrift Rune (cost 1 less)"),
                  (X + "lantern_medium", "base:item_giants_pulse", "Your Lantern-Eyed Mediums start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Reading", "A stranger in {adventure} asks Zell for a reading. She already knows how it ends.",
             "The stranger's fortune came true before the candle burned down."),
            ("The Torn Card", "One card is missing from Zell's deck. She saw it last in {adventure}.",
             "She found the card. It showed her own face, and she put it back very carefully."),
            ("The Rival Seer", "A seer in {adventure} tells only happy fortunes, and the crowds love her.",
             "None of the happy fortunes came true. Zell's did, every one."),
            ("The Last Fortune", "Zell deals the last card of her deck in {adventure}.",
             "The card was blank. Zell smiled for the first time anyone can remember, and dealt again.")]
ch.look = ("an old fortune teller in a beaded shawl and silk headscarf, rings on every finger, a tarot-style card in hand",
           "the inside of a fortune teller's wagon hung with beads and old silk, a crystal ball and candles")
ch.final_look = "the fortune teller's eyes glowing white as painted cards circle her like moths"
ch.star_motif = "a single tarot-style card with a painted eye"
ch.relic_look = "a worn deck of tarot-style cards tied with black ribbon"

# =====================================================================================================================
# 57. Iron Otto (Strongman): when attacking or blocking, a Strongman unit's Power rises to its Health this round.
# =====================================================================================================================
LIFT = [temp("self", {"max": [0, {"sub": [{"stat": "health", "of": "self"}, {"stat": "power", "of": "self"}]}]}, 0),
        ctr("lifts")]
B.keyword("strongman", "Strongman", "When I attack or block: My Power rises to my Health this round.",
          [ab("on_attack", *LIFT), ab("on_block", *LIFT)],
          glyph="a round iron barbell bending in two fists", look="stone", ai_value=0.6)
STRONG = X + "strongman"
ch = B.champion("otto", "Iron Otto", "the Strongman", HC, "the Strongman's Stage",
                "Otto bends iron bars for the crowd twice a night. He has never once been hurt, and he has never once "
                "been seen without his iron belt. He lifts the wagons when they sink, and he lifts his friends when they fall.",
                "midrange", ["defence", "growth"], "beginner", ["bulwark", "empower"], "performer", "banner")
ch.short = "Otto"
B.form("otto", "Iron Otto", 3, 1, 6, [STRONG, "tough"], "Level up: Strongman has lifted 4 times.", [],
       "a huge moustached strongman in a striped leotard and iron belt bending an iron bar",
       level_up=lu("lifts", 4, "otto_2"))
B.form("otto_2", "Otto, the Iron Wall", 3, 2, 8, [STRONG, "tough"],
       "Round Start: Grant all allies +0|+1. Level up: Strongman has lifted 12 times.",
       [rs(perm("all_allies", 0, 1))], "the strongman holding a carnival wagon up over his head",
       level_up=lu("lifts", 12, "otto_3"))
B.form("otto_3", "Otto, Strongest in the World", 3, 3, 11, [STRONG, "tough"],
       "Your allies have Strongman. Round Start: Grant all allies +0|+2.",
       [rs(perm("all_allies", 0, 2), grant("all_allies", STRONG)),
        ab("ally_summoned", grant("event_unit", STRONG), cond=OTHER), ab("on_summon", grant("all_allies", STRONG))],
       "the strongman holding up the whole big top on his shoulders like a tent pole")
B.unit("barbell_boy", "Barbell Boy", 1, 0, 3, [STRONG], "", [], "common",
       "a stocky boy straining to lift a wooden barbell painted to look like iron")
B.unit("chain_breaker", "Chain-Breaker", 2, 1, 4, [STRONG], "When summoned: Grant your weakest ally +0|+2.",
       [ab("on_summon", perm("weakest_ally", 0, 2))], "common", "a bald strongwoman snapping a chain across her chest")
B.spell("iron_grip", "Iron Grip", 1, "burst", "Grant an ally +0|+3.", [perm("chosen", 0, 3)], "common",
        "a huge fist crushing a horseshoe", target="ally_unit")
B.unit("anvil_juggler", "Anvil Juggler", 3, 1, 6, [STRONG], "Round End: Grant me +0|+1.", [re_(perm("self", 0, 1))],
       "common", "a strongman juggling three small iron anvils")
B.unit("plate_bender", "Plate Bender", 4, 2, 7, [STRONG, "challenger"], "", [], "rare",
       "a strongman folding an iron plate in half while the crowd gasps")
B.spell("feat_of_iron", "Feat of Iron", 3, "fast", "Grant an ally +0|+4 and Strongman.",
        [perm("chosen", 0, 4), grant("chosen", STRONG)], "rare", "an iron bar bent into a knot", target="ally_unit")
B.landmark("weight_rack", "The Weight Rack", 2, "Round Start: Grant your weakest ally +0|+2.",
           [rs(perm("weakest_ally", 0, 2))], "epic", "a rack of old iron weights and barbells beside a striped stage")
B.champion_spell("lift_the_wagon", "Lift the Wagon", 4, "slow", "Grant all allies +0|+2. Grant them Strongman this round.",
                 [perm("all_allies", 0, 2), grant("all_allies", STRONG, "round")],
                 "the strongman lifting a sunken wagon out of the mud with the whole troupe on it")
B.unit("tent_pole_hauler", "Tent-Pole Hauler", 2, 2, 4, [], "When I block: Grant me +0|+2.",
       [ab("on_block", perm("self", 0, 2))], "common", "a rigger carrying a huge tent pole on one shoulder", support=True)
B.spell("deep_breath", "Deep Breath", 2, "burst", "Grant an ally Strongman and +0|+2.",
        [grant("chosen", STRONG), perm("chosen", 0, 2)], "common",
        "a strongman's chest swelling with a deep breath", target="ally_unit", support=True)
B.unit("iron_jaw", "Iron Jaw", 3, 2, 5, [STRONG], "When summoned: Grant your other allies +0|+1.",
       [ab("on_summon", perm("other_allies", 0, 1))], "common",
       "a performer hanging from a rope by her teeth", support=True)
B.unit("bareknuckle_bear", "Bareknuckle Bear", 5, 3, 8, [STRONG, "tough"], "", [], "rare",
       "a big brown bear in a boxing ring, wearing a battered belt", support=True, subtypes=["beast"])
B.spell("stand_firm", "Stand Firm", 3, "fast", "Grant all allies +0|+2.", [perm("all_allies", 0, 2)], "common",
        "a row of strongmen bracing their shoulders against a door", support=True)
B.unit("kettlebell_twins", "Kettlebell Twins", 4, 2, 6, [STRONG], "Round Start: Grant your strongest ally +0|+1.",
       [rs(perm("strongest_ally", 0, 1))], "rare", "two identical strongmen tossing kettlebells to each other",
       support=True)
B.spell("show_of_strength", "Show of Strength", 2, "fast", "An ally deals damage equal to its Health to an enemy.",
        [dmg("chosen2", {"stat": "health", "of": "chosen"})], "rare",
        "a strongman hurling a barbell across the ring", targets=["ally_unit", "enemy_unit"], support=True)
B.landmark("strongmans_stage", "The Strongman's Stage", 2,
           "When played: Grant all allies +0|+2. When an ally blocks, grant it +0|+2.",
           [ab("on_play", perm("all_allies", 0, 2)), ab("ally_blocks", perm("event_unit", 0, 2))], "rare",
           "a raised wooden stage with a painted iron-bar backdrop", support=True)
ch.deck = {X + "otto": 2, X + "lift_the_wagon": 2, X + "barbell_boy": 2, X + "chain_breaker": 2, X + "iron_grip": 2,
           X + "anvil_juggler": 2, X + "plate_bender": 2, X + "feat_of_iron": 2, X + "iron_jaw": 2,
           X + "show_of_strength": 2}
ch.reward_cards = [X + "weight_rack", X + "bareknuckle_bear", X + "kettlebell_twins"]
ch.stars = {
    1: S("Warm-Up", "Game Start: Add 2 lifts toward my level-up. Round Start: Grant your weakest ally +0|+1.",
         gs(ctr("lifts", 2)), rs(perm("weakest_ally", 0, 1))),
    2: S("Morning Weights", "Game Start: Gain 1 mana gem and create a Barbell Boy in hand.",
         gs(gem(), create(X + "barbell_boy"))),
    3: S("Heavier Weights", "Game Start: Add 4 lifts toward my level-up. Round Start: Grant your weakest ally +0|+2.",
         gs(ctr("lifts", 4)), rs(perm("weakest_ally", 0, 2))),
    4: S("Iron Act", "Your allies have Strongman.",
         ab("ally_summoned", grant("event_unit", STRONG))),
    5: S("Brace Yourselves", "Round End: Grant all allies +0|+1.", re_(perm("all_allies", 0, 1))),
    6: S("Strongest in the World", "When an ally with Strongman attacks, grant it Overwhelm and +0|+2 this round.",
         ab("ally_attacks", grant("event_unit", "overwhelm", "round"), temp("event_unit", 0, 2),
            cond=cond("event_unit_has_keyword", keyword=STRONG))),
}
ch.sig = ("Otto's Iron Belt", 0, 3, ["regeneration"])
ch.relic = ("Iron Dumbbell", "Round Start: Grant your champions +0|+2.", [rs(perm("ally_champions", 0, 2))])
ch.mark3 = ("Mark of the Iron Bar", "Bend, never break.", "When an ally with Strongman blocks, grant it +1|+2.",
            [{'trigger': 'ally_blocks', 'effects': [{'op': 'buff', 'target': 'event_unit', 'power': 1, 'health': 2, 'duration': 'permanent'}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'beyond:strongman'}]}])
ch.mark6 = ("Mark of the Unbent", "He has never once been hurt.",
            "When an ally with Strongman attacks, grant all allies +1|+0 this round.",
            [{'trigger': 'ally_attacks', 'effects': [{'op': 'buff', 'target': 'all_allies', 'power': 1, 'health': 0, 'duration': 'round'}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'beyond:strongman'}]}])
ch.item = dict(slug="iron_belt_buckle", name="Iron Belt Buckle", rarity="rare", slots=["unit"],
               text="+0|+2. When I attack or block: My Power rises to my Health this round.",
               look="a heavy iron belt buckle stamped with a barbell", arch="bulwark", health=2,
               abilities=[ab("on_attack", LIFT[0]), ab("on_block", LIFT[0])])
ch.level_items = [(X + "barbell_boy", "base:item_padded_vest", "Your Barbell Boys start with Padded Vest (+0|+3)"),
                  (X + "iron_grip", "base:item_insight_rune", "Your Iron Grips start with Insight Rune (also draw 1)"),
                  (X + "chain_breaker", "base:item_regrowth_moss", "Your Chain-Breakers start with Regrowth Moss (+0|+2 and Regeneration)"),
                  (X + "feat_of_iron", "base:item_thrift_rune", "Your Feats of Iron start with Thrift Rune (cost 1 less)"),
                  (X + "plate_bender", "base:item_giants_pulse", "Your Plate Benders start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Sinking Wagon", "The carnival's wagons are sinking in the mud of {adventure}.",
             "Otto lifted every wagon out, one by one, and then he lifted the mud off his boots."),
            ("The Challenger", "A brute in {adventure} says he can out-lift the Hollow Carnival's strongman.",
             "The brute lifted the anvil. Otto lifted the brute, and the anvil with him."),
            ("The Iron Belt", "Someone in {adventure} has stolen Otto's iron belt.",
             "Otto got his belt back. He will not say what it holds in, and nobody asks twice."),
            ("Holding Up the Sky", "A storm over {adventure} is tearing the big top apart.",
             "Otto held the centre pole all night. In the morning the tent stood, and so did he.")]
ch.look = ("a huge moustached strongman in a faded striped leotard and a heavy iron belt, arms like tree trunks",
           "a raised carnival stage with iron weights and a painted backdrop, gas lamps and a dark crowd")
ch.final_look = "the strongman holding up the whole big top on his shoulders like a tent pole"
ch.star_motif = "an iron barbell bent into a horseshoe"
ch.relic_look = "a single round iron dumbbell with a worn leather grip"

# =====================================================================================================================
# 58. Vesper Knell (Knives): every second spell you cast in a round, each Knives unit throws a knife (2 damage).
# =====================================================================================================================
EVEN_SPELL = cmp({"mod": [C("spells_cast_round"), 2]}, "==", 0)
B.keyword("knives", "Knives", "When you cast your 2nd, 4th or 6th spell in a round: Deal 2 to a random enemy.",
          [ab("spell_cast", dmg("random_enemy", 2), ctr("knives"), cond=[EVEN_SPELL, HAS_ENEMY])],
          glyph="three throwing knives fanned around a spinning wheel", look="streaks", ai_value=0.6)
KNIVES = X + "knives"
B.current = None
KNIFE = B.spell("thrown_knife", "Thrown Knife", 0, "burst", "Deal 1 to an enemy.", [dmg("chosen", 1)], None,
                "a single thin throwing knife spinning through the air", target="enemy_unit", token=True)
ch = B.champion("vesper", "Vesper Knell", "the Knife Thrower", HC, "the Wheel of Knives",
                "Vesper throws knives at a spinning wheel with someone strapped to it. She has never missed. "
                "Whoever is on the wheel tonight is always someone who annoyed her yesterday.",
                "tempo", ["spells", "removal"], "intermediate", ["spells", "removal"], "performer", "blade")
B.form("vesper", "Vesper Knell", 3, 3, 3, [KNIVES], "Level up: Knives have been thrown 4 times.", [],
       "a sharp-faced knife thrower in a black sequinned bodice, a fan of thin knives between her fingers",
       level_up=lu("knives", 4, "vesper_2"))
B.form("vesper_2", "Vesper, Wheel Spinner", 3, 4, 4, [KNIVES],
       "Round Start: Create a Fleeting Thrown Knife in hand. Level up: Knives have been thrown 12 times.",
       [rs(create(KNIFE, fleeting=True))], "the knife thrower in mid-throw beside a spinning painted wheel",
       level_up=lu("knives", 12, "vesper_3"))
B.form("vesper_3", "Vesper, Thirteen Blades", 3, 5, 5, [KNIVES, "quick_attack"],
       "Round Start: Create 2 Fleeting Thrown Knives in hand. When you cast a spell, deal 1 to a random enemy.",
       [rs(create(KNIFE, 2, fleeting=True)), ab("spell_cast", dmg("random_enemy", 1), cond=HAS_ENEMY)],
       "the knife thrower surrounded by a ring of thirteen floating knives, the wheel behind her splintered")
B.unit("knife_assistant", "Knife Thrower's Assistant", 1, 1, 2, [KNIVES], "", [], "common",
       "a nervous assistant in sequins holding up a target board")
B.unit("knife_juggler", "Knife Juggler", 2, 2, 2, [KNIVES], "When summoned: Create a Thrown Knife in hand.",
       [ab("on_summon", create(KNIFE))], "common", "a juggler keeping five knives spinning in the air")
B.spell("flick", "Flick", 1, "burst", "Deal 1 to an enemy. Draw 1.", [dmg("chosen", 1), draw(1)], "common",
        "a flick of the wrist and a knife already in flight", target="enemy_unit")
B.spell("spin_the_wheel", "Spin the Wheel", 2, "fast", "Deal 2 to an enemy and 2 to the enemy Nexus.",
        [dmg("chosen", 2), dmg("enemy_nexus", 2)], "common", "a painted knife-throwing wheel spinning in a blur",
        target="enemy_unit")
B.unit("wheel_spinner", "Wheel Spinner", 3, 3, 3, [KNIVES], "When you cast a spell, grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "rare", "a muscular stagehand spinning the great wheel by its spokes")
B.unit("masked_knife_master", "Masked Knife Master", 4, 4, 4, [KNIVES, "elusive"], "", [], "rare",
       "a knife thrower in a white half-mask throwing blindfolded")
B.landmark("spinning_wheel", "The Spinning Wheel", 2, "Round Start: Create a Thrown Knife in hand.",
           [rs(create(KNIFE))], "epic", "a huge painted wheel studded with knives on an empty stage")
B.champion_spell("thirteen_knives", "Thirteen Knives", 3, "fast", "Deal 1 to all enemies. Deal 2 to an enemy.",
                 [dmg("all_enemies", 1), dmg("chosen", 2)],
                 "the knife thrower hurling a storm of thin knives across the ring", target="enemy_unit")
B.unit("blindfold_volunteer", "Blindfold Volunteer", 1, 1, 3, [], "When you cast a spell, grant me +0|+1.",
       [ab("spell_cast", perm("self", 0, 1))], "common", "a blindfolded volunteer strapped to a target board, smiling",
       support=True)
B.spell("sharpen", "Sharpen", 1, "burst", "Create a Thrown Knife in hand. Draw 1.", [create(KNIFE), draw(1)], "common",
        "a knife being drawn across a whetstone, sparks in the dark", support=True)
B.unit("dagger_dancer", "Dagger Dancer", 3, 3, 2, [KNIVES, "quick_attack"], "", [], "common",
       "a dancer twirling with two daggers held high", support=True)
B.spell("near_miss", "Near Miss", 2, "fast", "Deal 2 to an enemy. If it survives, Stun it.",
        [dmg("chosen", 2), stun("chosen")], "rare", "a knife quivering in the board an inch from a face",
        target="enemy_unit", support=True)
B.unit("sword_box_magician", "Sword-Box Magician", 4, 3, 4, [KNIVES], "When summoned: Create 2 Thrown Knives in hand.",
       [ab("on_summon", create(KNIFE, 2))], "rare", "a magician pushing swords through a painted box", support=True)
B.spell("fan_of_blades", "Fan of Blades", 2, "fast", "Deal 1 to three random enemies.",
        [dmg("random_enemy", 1), dmg("random_enemy", 1), dmg("random_enemy", 1)], "common",
        "a fan of knives spreading through the air", support=True)
B.unit("target_girl", "Target Board Ghost", 2, 2, 3, [KNIVES], "When summoned: Draw 1 if you cast a spell this round.",
       [ab("on_summon", when(draw(1), cmp(C("spells_cast_round"), ">=", 1)))], "common",
       "a pale ghost of a performer still strapped to a knife-scarred board", support=True)
B.landmark("knife_rack", "Knife Rack", 2,
           "When played: Create 2 Thrown Knives in hand. When you cast your second spell in a round, draw 1.",
           [ab("on_play", create(KNIFE, 2)), ab("spell_cast", draw(1), cond=cmp(C("spells_cast_round"), "==", 2))], "rare",
           "a velvet-lined rack of gleaming throwing knives", support=True)
ch.deck = {X + "vesper": 2, X + "thirteen_knives": 2, X + "knife_assistant": 2, X + "knife_juggler": 2, X + "flick": 2,
           X + "spin_the_wheel": 2, X + "wheel_spinner": 2, X + "masked_knife_master": 2, X + "sharpen": 2,
           X + "near_miss": 2}
ch.reward_cards = [X + "spinning_wheel", X + "sword_box_magician", X + "knife_rack"]
ch.stars = {
    1: S("Warm Steel", "Game Start: Add 1 knife toward my level-up and create a Thrown Knife in hand.",
         gs(ctr("knives", 1), create(KNIFE))),
    2: S("Polished Blades", "Game Start: Gain 1 mana gem and create a Flick in hand.", gs(gem(), create(X + "flick"))),
    3: S("Bandolier", "Game Start: Add 2 knives toward my level-up and create 2 Thrown Knives in hand.",
         gs(ctr("knives", 2), create(KNIFE, 2))),
    4: S("Second Nature", "Round Start: Gain 1 spell mana.", rs(op("gain_spell_mana", amount=1))),
    5: S("Applause", "When you cast a spell, grant all allies +1|+0 this round.", ab("spell_cast", temp("all_allies", 1, 0))),
    6: S("Never Misses", "Your allies have Knives. When you cast a spell, deal 1 to a random enemy.",
         ab("ally_summoned", grant("event_unit", KNIVES)), gs(grant("all_allies", KNIVES)),
         ab("spell_cast", dmg("random_enemy", 1), cond=HAS_ENEMY)),
}
ch.sig = ("Vesper's Black Ribbon", 2, 0, ["quick_attack"])
ch.relic = ("Bandolier of Knives", "When you cast your second spell in a round, draw 1.",
            [ab("spell_cast", draw(1), cond=cmp(C("spells_cast_round"), "==", 2))])
ch.mark3 = ("Mark of the Wheel", "Round and round it goes.",
            "When you cast your second spell in a round, grant your strongest ally +1|+1.",
            [ab("spell_cast", perm("strongest_ally", 1, 1), cond=cmp(C("spells_cast_round"), "==", 2))])
ch.mark6 = ("Mark of Thirteen Blades", "She has never missed.", "Round Start: Create 2 Thrown Knives in hand.",
            [rs(create(KNIFE, 2))])
ch.item = dict(slug="throwing_glove", name="Throwing Glove", rarity="rare", slots=["unit"],
               text="When you cast your second spell in a round: Deal 2 to a random enemy.",
               look="a black leather glove with knife loops on the wrist", arch="spells",
               abilities=[ab("spell_cast", dmg("random_enemy", 2), cond=[cmp(C("spells_cast_round"), "==", 2), HAS_ENEMY])])
ch.level_items = [(X + "knife_assistant", "base:item_padded_vest", "Your Knife Thrower's Assistants start with Padded Vest (+0|+3)"),
                  (X + "flick", "base:item_spark_rune", "Your Flicks start with Spark Rune (also deal 2 to the enemy Nexus)"),
                  (X + "knife_juggler", "base:item_whetstone", "Your Knife Jugglers start with Whetstone (+2|+0)"),
                  (X + "spin_the_wheel", "base:item_insight_rune", "Your Spin the Wheels start with Insight Rune (also draw 1)"),
                  (X + "masked_knife_master", "base:item_giants_pulse", "Your Masked Knife Masters start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A New Volunteer", "Vesper needs someone new for the wheel. The crowd in {adventure} looks promising.",
             "The volunteer survived. They always do. They just never volunteer again."),
            ("The Bent Blade", "One of Vesper's knives flew wide last night and landed somewhere in {adventure}.",
             "She found it buried in a door. Behind the door was someone who deserved it."),
            ("The Rival Thrower", "A knife thrower in {adventure} says Vesper's act is a trick.",
             "There was no trick. The rival's hat is still pinned to the wheel."),
            ("Thirteen Blades", "Vesper prepares the act no one has ever seen, in {adventure}.",
             "Thirteen knives, one wheel, no misses. The crowd did not breathe until the last one landed.")]
ch.look = ("a sharp-faced knife thrower in a black sequinned bodice and long gloves, thin knives fanned in her fingers",
           "a stage with a huge painted spinning wheel scarred by knife marks, gas lamps and a dark crowd")
ch.final_look = "the knife thrower in a ring of thirteen floating knives before a splintered wheel"
ch.star_motif = "a thin throwing knife across a spinning wheel"
ch.relic_look = "a black leather bandolier full of thin throwing knives"
