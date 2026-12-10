"""Dace Edgewise (Crimson Reach, Expansion 1; design-space champion 2026-12-08): Edgeplay. Cards with Edgeplay do more
when played from the leftmost or rightmost place in your hand (condition played_from_edge; hand cards hand_edges;
counter edge_plays). Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "dace")
CR = "Crimson Reach"
EDGE = cond("played_from_edge")

EDGEPLAY = B.keyword("edgeplay", "Edgeplay",
                     "Edgeplay: My extra effect happens only if I was played from the leftmost or rightmost place in "
                     "your hand.", glyph="a fan of cards with a dagger thrust through the outermost card",
                     look="twin_streaks", ai_value=0.3)


def edge_hand(p=1, h=0):
    return op("buff_hand", cards="hand_edges", power=p, health=h)


def edge_cheaper(n=1):
    return op("reduce_cost", cards="hand_edges", amount=n)


ch = B.champion("dace", "Dace Edgewise", "The Knife-Dealer", CR, "the gambling pits of Red Hollow",
                "Dace deals cards and knives with the same hands and never mixes them up. He always plays from the "
                "edge of the fan: the card nobody expects, the blade nobody saw coming.",
                "tempo", ["evasion", "engine"], "expert", ["assault", "engine"], "gladiator", "blade")
B.form("dace", "Dace Edgewise", 3, 3, 3, ["quick_attack", EDGEPLAY],
       "Edgeplay: When summoned, grant the cards at the edges of your hand +1|+1. Level up: You've played 5 cards "
       "from an edge of your hand.",
       [ab("on_play", edge_hand(1, 1), cond=EDGE)],
       "a lean young man in a red waistcoat fanning out cards in one hand and knives in the other, smirking",
       level_up=lu("edge_plays", 5, "dace_2"))
B.form("dace_2", "Dace, Edge Dancer", 3, 4, 4, ["quick_attack", EDGEPLAY],
       "When you play a card from an edge of your hand: Deal 1 to the weakest enemy. Level up: You've played 10 "
       "cards from an edge of your hand.",
       [ab("card_played", dmg("weakest_enemy", 1), cond=EDGE)],
       "the card-dealer spinning on one heel, a fan of knives flying from his fingers",
       level_up=lu("edge_plays", 10, "dace_3"))
B.form("dace_3", "Dace, the Knife's Edge", 3, 6, 6, ["quick_attack", "overwhelm", EDGEPLAY],
       "When you play a card from an edge of your hand: Deal 2 to the weakest enemy and grant the cards at the edges "
       "of your hand +1|+0.",
       [ab("card_played", dmg("weakest_enemy", 2), edge_hand(1, 0), cond=EDGE)],
       "the card-dealer standing in a storm of flying cards that turn into knives as they fall, a red moon behind")

# own cards
B.unit("pit_dealer", "Pit Dealer", 1, 1, 2, [EDGEPLAY], "Edgeplay: When played, draw 1.",
       [ab("on_play", draw(1), cond=EDGE)], "common", "a dealer in a red visor shuffling a deck in a fighting pit",
       subtypes=["gladiator"])
B.unit("knife_juggler", "Blade Juggler", 2, 2, 2, ["quick_attack", EDGEPLAY],
       "Edgeplay: When played, deal 1 to the weakest enemy.",
       [ab("on_play", dmg("weakest_enemy", 1), cond=EDGE)], "common",
       "a lean young woman in a red vest juggling three curved daggers on a tavern table as patrons duck", subtypes=["gladiator"])
B.unit("cardsharp_brawler", "Cardsharp Brawler", 3, 3, 3, [EDGEPLAY], "Edgeplay: When played, gain +2|+0.",
       [ab("on_play", perm("self", 2, 0), cond=EDGE)], "common",
       "a big brawler with an ace tucked behind his ear, fists raised", subtypes=["bloodsworn"])
B.spell("flick", "Flick of the Wrist", 1, "burst", "Deal 1 to an enemy. Edgeplay: Deal 2 more.",
        [dmg("chosen", 1), when(dmg("chosen", 2), EDGE)], "common",
        "a knife flicked from between two fingers spinning through the air", target="enemy_unit", kw=[EDGEPLAY])
B.spell("bottom_deal", "Bottom Deal", 2, "burst", "Draw 1. Edgeplay: The cards at the edges of your hand cost 1 less.",
        [draw(1), when(edge_cheaper(1), EDGE)], "common",
        "a hand sliding a card from the bottom of a deck under the table", kw=[EDGEPLAY])
B.spell("double_edge", "Double Edge", 3, "fast", "Grant an ally +2|+1 this round. Edgeplay: Make it +3|+2 instead "
        "and give it Quick Attack.",
        [temp("chosen", 2, 1), when(temp("chosen", 1, 1), EDGE), when(grant("chosen", "quick_attack", "round"), EDGE)], "common",
        "a long knife with a blade at both ends lying on velvet beside two playing cards cut clean in half", target="ally_unit", kw=[EDGEPLAY])
B.landmark("dealers_table", "Dealer's Table", 2,
           "Round Start: Grant the cards at the edges of your hand +1|+0.", [rs(edge_hand(1, 0))], "rare",
           "a scarred green-felt table in a fighting pit with knives stuck in it")
B.unit("red_hollow_ace", "Red Hollow Ace", 4, 4, 4, [EDGEPLAY], "Edgeplay: When played, summon a Blade Juggler.",
       [ab("on_play", summon(X + "knife_juggler"), cond=EDGE)], "rare",
       "a duelist in a long red coat holding the ace of blades", subtypes=["gladiator"])
B.champion_spell("from_the_edge", "From the Edge", 2, "burst",
                 "Deal 2 to an enemy. Edgeplay: Create a Dace in hand if you have none.",
                 [dmg("chosen", 2), when(create(X + "dace"), EDGE)],
                 "a knife flung from the edge of a fan of cards, trailing red light", target="enemy_unit",
                 kw=[EDGEPLAY])

# support cards (8)
B.unit("shill", "Shill", 1, 2, 1, [EDGEPLAY], "Edgeplay: When played, the cards at the edges of your hand cost 1 "
       "less.", [ab("on_play", edge_cheaper(1), cond=EDGE)], "common",
       "a shifty fellow in a cap cheering too loudly at a card table", support=True, subtypes=["gladiator"])
B.unit("fan_dancer", "Fan Dancer", 2, 2, 3, ["elusive", EDGEPLAY], "Edgeplay: When played, gain Quick Attack.",
       [ab("on_play", grant("self", "quick_attack"), cond=EDGE)], "common",
       "a dancer with two bladed fans mid-spin", support=True, subtypes=["gladiator"])
B.spell("palm_a_card", "Palm a Card", 1, "burst", "Draw 1. Edgeplay: Draw 1 more.",
        [draw(1), when(draw(1), EDGE)], "common", "a card vanishing up a sleeve in a blur", support=True,
        kw=[EDGEPLAY])
B.spell("cut_the_deck", "Cut the Deck", 2, "fast", "Deal 2 to an enemy. Edgeplay: Deal 2 to it again.",
        [dmg("chosen", 2), when(dmg("chosen", 2), EDGE)], "common",
        "a dagger slicing a deck of cards cleanly in two", target="enemy_unit", support=True, kw=[EDGEPLAY])
B.landmark("knife_rack", "Dagger Case", 1, "When you play a card from an edge of your hand: Grant your weakest ally "
           "+1|+1.", [ab("card_played", perm("weakest_ally", 1, 1), cond=EDGE)], "common",
           "a bandolier of slim throwing daggers hanging on a tavern door beside a painted target with one dagger dead in its centre", support=True)
B.unit("edge_runner", "Edge Runner", 3, 3, 2, ["quick_attack", EDGEPLAY], "Edgeplay: When played, gain Elusive.",
       [ab("on_play", grant("self", "elusive"), cond=EDGE)], "common",
       "a runner in red leaping across rooftops with a knife in her teeth", support=True, subtypes=["bloodsworn"])
B.unit("big_spender", "Bottomless Purse", 5, 5, 5, [EDGEPLAY], "Edgeplay: When played, draw 2.",
       [ab("on_play", draw(2), cond=EDGE)], "rare",
       "a laughing gambler in a gold-trimmed coat tossing a purse of coins into the air above a crowded gambling hall", support=True, subtypes=["bloodsworn"])
B.spell("shove_the_pot", "Shove the Pot", 4, "slow", "Grant all allies +2|+1. Edgeplay: And Quick Attack.",
        [perm("all_allies", 2, 1), when(grant("all_allies", "quick_attack"), EDGE)], "rare",
        "a gloved hand sliding a tall stack of gold coins and a jewelled ring across a card table, seen from above", support=True, kw=[EDGEPLAY])

ch.deck = {X + "dace": 2, X + "from_the_edge": 2, X + "pit_dealer": 2, X + "knife_juggler": 2,
           X + "cardsharp_brawler": 2, X + "flick": 2, X + "bottom_deal": 2, X + "shill": 2, X + "fan_dancer": 2,
           X + "palm_a_card": 2}
ch.reward_cards = [X + "double_edge", X + "dealers_table", X + "red_hollow_ace"]

ch.stars = {
    1: S("Marked Deck", "Game Start: Create a Flick of the Wrist in hand. Dace counts 2 edge plays toward his level-up.",
         gs(create(X + "flick"), ctr("edge_plays", 2))),
    2: S("Loaded Sleeve", "Game Start: Gain 1 mana gem and create a Pit Dealer in hand.",
         gs(gem(), create(X + "pit_dealer"))),
    3: S("Sleight of Hand", "When you play a card from an edge of your hand: Grant the cards at the edges of your "
         "hand +1|+1.", ab("card_played", edge_hand(1, 1), cond=EDGE)),
    4: S("Every Card an Edge", "Round Start: The cards at the edges of your hand cost 1 less.",
         rs(edge_cheaper(1))),
    5: S("Dealer's Cut", "When you play a card from an edge of your hand: Grant your strongest ally +1|+0.",
         ab("card_played", perm("strongest_ally", 1, 0), cond=EDGE)),
    6: S("Thousand Knives", "When you play a card from an edge of your hand: Deal 1 to all enemies.",
         ab("card_played", dmg("all_enemies", 1), cond=EDGE)),
}
ch.alone3 = True
ch.sig = ("Dealer's Stiletto", 2, 1, ["quick_attack"])
ch.sig_text = "+2|+1 and Quick Attack. When I attack: The cards at the edges of your hand cost 1 less."
ch.sig_abilities = [ab("on_attack", edge_cheaper(1))]
ch.relic = ("Shaved Deck", "Game Start: Draw 1, then grant the cards at the edges of your hand +1|+1.",
            [gs(draw(1), edge_hand(1, 1))])
ch.mark3 = ("Mark of the Knife-Dealer", "Always the outside card. Always.",
            "When you play a card from an edge of your hand: Grant your champions +1|+0.",
            [ab("card_played", perm("ally_champions", 1, 0), cond=EDGE)])
ch.mark6 = ("Mark of the Last Card", "He keeps one card up his sleeve. It is a knife.",
            "Round Start: Grant the cards at the edges of your hand +2|+1.", [rs(edge_hand(2, 1))])
ch.item = dict(slug="card_sleeve_blade", name="Card-Sleeve Blade", rarity="rare", slots=["unit"],
               text="When summoned: Grant the cards at the edges of your hand +1|+0.",
               look="a thin blade hidden in a leather card sleeve", arch="assault",
               abilities=[ab("on_summon", edge_hand(1, 0))])
ch.level_items = level_items(("pit_dealer", "Pit Dealer", VEST), ("knife_juggler", "Blade Juggler", WHET),
                             ("cardsharp_brawler", "Cardsharp Brawler", VEST), ("flick", "Flick of the Wrist", THRIFT),
                             ("bottom_deal", "Bottom Deal", INSIGHT))
ch.story = [("The Crooked Game", "The card tables of {adventure} are rigged.",
             "Dace played anyway. By the end, the table was rigged for him."),
            ("The Duel of Cards", "A champion knife-thrower in {adventure} has never missed.",
             "Neither had Dace. They called it a draw and split the pot."),
            ("The Stolen Ace", "Someone in {adventure} stole Dace's lucky card.",
             "He got it back from the edge of their own hand. They never felt a thing."),
            ("The House Always Wins", "The house in {adventure} has never lost a game.",
             "Dace dealt from the edge all night. The house is his now.")]
ch.look = ("a lean young man in a red waistcoat fanning out cards in one hand and knives in the other",
           "a torchlit gambling pit with green-felt tables and a crowd")
ch.final_look = "the card-dealer standing in a storm of flying cards that turn into knives as they fall, a red moon behind"
ch.star_motif = "a fan of cards with a knife through the edge"
ch.relic_look = "a deck of cards with its outer edges shaved and glowing red"

# general reward cards
B.unit("street_trickster", "Street Trickster", 2, 2, 2, [EDGEPLAY], "Edgeplay: When played, gain +1|+1.",
       [ab("on_play", perm("self", 1, 1), cond=EDGE)], "common",
       "a street magician pulling a coin from a child's ear", general=True, subtypes=["gladiator"])
B.spell("sharp_deal", "Sharp Deal", 2, "fast", "Grant an ally +2|+0 this round. Edgeplay: Draw 1.",
        [temp("chosen", 2, 0), when(draw(1), EDGE)], "common", "a dealer flipping a card that cuts the air",
        target="ally_unit", general=True, kw=[EDGEPLAY])
