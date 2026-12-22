"""Dominy Fallstone (Varrow Marches, Expansion 1, 2026-12-22): a girl who sets up rows of standing stones and pushes the
first one. Domino (card field tumble): the effect happens when the card is played and once more when the next card is
played this round; op tumble {count} makes the last cards of the round fall again (counter tumbles)."""
from champions63.small_extras import *

B = Batch("expansion1", "dominy")
DOM = B.keyword("domino", "Domino",
                "Domino: This happens when you play me, and again when you play your next card this round.",
                glyph="a row of three standing stones, the first one falling onto the second", look="impact", ai_value=0.0)


def fall(n=1, newest=False):
    """The last n cards before the one just played fall again (newest: the last n cards, for moments with no card)."""
    return op("tumble", count=n, newest=True) if newest else op("tumble", count=n)


def dom(key, name, cost, p, h, kw, effects, text, rarity, look, **k):
    return B.unit(key, name, cost, p, h, [DOM] + kw, "Domino: " + text, None, rarity, look,
                  tumble=effects if isinstance(effects, list) else [effects], **k)


def trick(key, name, cost, speed, text, effects, tumble, rarity, look, **k):
    return B.spell(key, name, cost, speed, text, effects, rarity, look, kw=[DOM],
                   tumble=tumble if isinstance(tumble, list) else [tumble], **k)


THIRD = cmp(C("cards_played_round"), "==", 3)

ch = B.champion("dominy", "Dominy Fallstone", "The First Push", "Varrow Marches", "the stone rows above Fallstone hamlet",
                "Nobody remembers who raised the thousand stones of the March in one long row. Dominy found them, saw what they "
                "were for, and has been looking for the right moment to push ever since.",
                "combo", ["engine", "spells"], "intermediate", ["engine", "removal"], "mage", "spiral")
B.form("dominy", "Dominy Fallstone", 3, 5, 6, [DOM],
       "When you play your third card in a round: The last 2 Dominoes fall again. Level up: 5 Dominoes fall again.",
       [ab("card_played", fall(2), cond=THIRD)],
       "a barefoot girl with wind-blown red hair and a grey cloak, one finger touching a tall standing stone that begins to "
       "tip, a long row of stones behind it", level_up=lu("tumbles", 5, "dominy_2"))
B.form("dominy_2", "Dominy, Stones in Motion", 3, 7, 8, [DOM],
       "When you play a card: The last Domino falls once more. Level up: 14 Dominoes fall again.",
       [ab("card_played", fall(1))],
       "the red-haired girl running along the top of a row of falling standing stones, dust and grass flying",
       level_up=lu("tumbles", 14, "dominy_3"))
B.form("dominy_3", "Dominy, Who Pushed the Mountain", 3, 10, 10, [DOM, "overwhelm"],
       "When you play a card: The last 3 Dominoes fall again and I get +1|+1.",
       [ab("card_played", fall(3), perm("self", 1, 1))],
       "the red-haired girl laughing on a hilltop as a mountain itself leans over like the last stone in a row, storm sky")

B.spell("standing_tile", "Standing Tile", 0, "burst", "Heal your Nexus 1. Domino: Grant your strongest ally +1|+1.",
        [heal("own_nexus", 1)], None, "a small carved stone tile standing on its edge in the grass", token=True, kw=[DOM],
        tumble=[perm("strongest_ally", 1, 1)])
dom("tile_carrier", "Tile Carrier", 1, 4, 5, [], perm("weakest_ally", 1, 1), "Grant your weakest ally +1|+1.", "common",
    "a sturdy farm boy carrying a flat stone slab on his back up a hill")
dom("cairn_nudger", "Cairn Nudger", 2, 4, 5, [], dmg("weakest_enemy", 2), "Deal 2 to the weakest enemy.", "common",
    "an old shepherd nudging a leaning cairn with her crook")
B.unit("row_setter", "Row Setter", 2, 4, 5, [], "When summoned: Create 2 Standing Tiles.",
       [ab("on_summon", create(X + "standing_tile", 2))], "common",
       "a patient woman kneeling to set carved tiles on edge in a long curving line")
trick("tip_the_next", "Tip the Next", 1, "burst", "Draw 1. Domino: Deal 1 to the weakest enemy.", [draw(1)],
      dmg("weakest_enemy", 1), "common", "a finger flicking the first of a row of small upright stones")
B.spell("the_long_row", "The Long Row", 3, "slow", "The last 4 Dominoes fall again. Draw 1.", [fall(4), draw(1)], "rare",
        "an endless row of standing stones toppling across green hills to the horizon", kw=[DOM])
dom("leaning_giant", "Leaning Stone", 4, 6, 8, ["tough"], stun("strongest_enemy"), "Stun the strongest enemy.", "rare",
    "a massive weathered menhir with a worn face leaning forward out of the mist", subtypes=["construct"])
B.landmark("counting_hill", "Counting Hill", 2, "When a Domino falls again: Grant a random ally +1|+1.",
           [ab("card_tumbles", perm("random_ally", 1, 1))], "rare",
           "a round green hill ringed with rows of numbered standing stones", kw=[DOM])
B.champion_spell("just_one_push", "Just One Push", 2, "burst", "Draw 1. The last 2 Dominoes fall again.",
                 [draw(1), fall(2)], "a girl's hand pressed flat on a towering stone as it starts to move", kw=[DOM])

dom("slate_runner", "Slate Runner", 1, 5, 4, [], perm("strongest_ally", 2, 0), "Grant your strongest ally +2|+0.",
    "common", "a courier sprinting along a wall with slates under both arms", support=True)
trick("clack", "Clack", 1, "burst", "Create a Standing Tile. Domino: Heal your Nexus 2.", [create(X + "standing_tile")],
      heal("own_nexus", 2), "common", "two stone tiles striking each other with a spark", support=True)
dom("quarry_ox", "Quarry Ox", 3, 6, 7, [], perm("all_allies", 0, 1), "Grant all allies +0|+1.", "common",
    "a broad shaggy ox pulling a sled with a standing stone on it", support=True, subtypes=["beast"])
trick("gravel_slide", "Gravel Slide", 3, "fast", "Deal 3 to an enemy. Domino: Deal 1 to all enemies.",
      [dmg("chosen", 3)], dmg("all_enemies", 1), "rare", "a slope of gravel sliding down onto a road", target="enemy_unit",
      support=True)
B.unit("stone_reader", "Stone Reader", 3, 5, 7, [], "When a Domino falls again: I get +1|+1.",
       [ab("card_tumbles", perm("self", 1, 1))], "rare", "a blind scholar reading carvings on a standing stone with her fingers",
       support=True)
trick("second_thought", "Second Thought", 2, "burst", "Draw 2. Domino: Grant your weakest ally Tough.", [draw(2)],
      grant("weakest_ally", "tough"), "common", "a girl stopping her hand a hair away from a stone tile", support=True)
dom("avalanche_goat", "Avalanche Goat", 2, 5, 4, [], dmg("enemy_nexus", 1), "Deal 1 to the enemy Nexus.", "common",
    "a proud mountain goat kicking a boulder off a cliff edge", support=True, subtypes=["beast"])
B.landmark("the_first_stone", "The First Stone", 3, "Round Start: Create a Standing Tile. Your Dominoes count 1 more.",
           [rs(create(X + "standing_tile"), ctr("tumbles", 1))], "common",
           "a single ancient standing stone with a child's handprint worn into it", support=True)
big(B, "the_last_stone", "The Last Stone", 7, 10, 12, ["tough"],
    "When summoned: Every Domino you played this round falls again.", [ab("on_summon", fall(10))], "epic",
    "a mountain-sized standing stone with a sleeping face, tipping slowly over a valley", subtypes=["construct"])

ch.deck = {X + "dominy": 2, X + "just_one_push": 2, X + "tile_carrier": 2, X + "cairn_nudger": 2, X + "row_setter": 2,
           X + "tip_the_next": 2, X + "slate_runner": 2, X + "clack": 2, X + "quarry_ox": 2, X + "the_long_row": 1,
           X + "the_last_stone": 1}
ch.reward_cards = [X + "leaning_giant", X + "the_long_row", X + "counting_hill"]
ch.stars = {
    1: S("Rows in the Grass", "Game Start: Add 1 fallen Domino toward my level-up. When a Domino falls again: Grant your "
         "weakest ally +1|+0.", gs(ctr("tumbles", 1)), ab("card_tumbles", perm("weakest_ally", 1, 0))),
    2: S("Carved Tiles", "Game Start: Gain 1 mana gem. Round Start: Create a Standing Tile.", gs(gem()),
         rs(create(X + "standing_tile"))),
    3: S("Chain of Stones", "When you play your second card in a round: Every Domino in the row falls again.",
         ab("card_played", fall(5), cond=cmp(C("cards_played_round"), "==", 2))),
    4: S("Nothing Left Standing", "Round End: Deal 1 to all enemies for every 3 cards you played this round.",
         re_(dmg("all_enemies", {"div": [C("cards_played_round"), 3]}))),
    5: S("Cloak of the March", "When a Domino falls again: Grant your champions +1|+1.",
         ab("card_tumbles", perm("ally_champions", 1, 1))),
    6: S("The Row That Never Ends", "When you play your fifth card in a round: Every Domino falls again and you Rally.",
         ab("card_played", fall(10), rally(), cond=cmp(C("cards_played_round"), "==", 5))),
}
ch.alone3 = True
ch.sig = ("Pocket Waystone", 2, 3, ["spellshield"])
ch.sig_text = "+2|+3 and SpellShield. Attack: The last 2 Dominoes fall again."
ch.sig_abilities = [ab("on_attack", fall(2, True))]
ch.relic = ("The Hill's First Tile", "When you play your third card in a round: Create 2 Standing Tiles.",
            [ab("card_played", create(X + "standing_tile", 2), cond=THIRD)])
ch.mark3 = ("Mark of the First Push", "It only ever takes one.",
            "When a Domino falls again: Deal 1 to the strongest enemy.", [ab("card_tumbles", dmg("strongest_enemy", 1))])
ch.mark6 = ("Mark of the Thousandth Stone", "The last stone in the row was never a stone.",
            "Round End: The last 3 Dominoes fall again.", [re_(fall(3, True))])
ch.item = dict(slug="chalk_line", name="Chalk Line", rarity="rare", slots=["unit"],
               text="When summoned: The last Domino falls again.", look="a ball of string dusted with white chalk, a line snapped on stone",
               arch="engine", abilities=[ab("on_summon", fall(1))])
ch.level_items = level_items(("tile_carrier", "Tile Carrier", VEST), ("cairn_nudger", "Cairn Nudger", WHET),
                             ("row_setter", "Row Setter", VEST), ("tip_the_next", "Tip the Next", INSIGHT),
                             ("quarry_ox", "Quarry Ox", WHET))
ch.story = [("The Row Nobody Raised", "A row of stones runs straight through {adventure}, and no one will say why.",
             "Dominy put an ear to the first one. It was waiting."),
            ("The Gap in the Line", "One stone is missing in {adventure}. Without it the row will never finish.",
             "She stood in the gap herself until the villagers dragged a new one up the hill."),
            ("A Very Small Push", "An army is camped at the end of the row in {adventure}.",
             "They heard a clack, far away. Then another, closer."),
            ("The Last Stone", "The row ends at a mountain beyond {adventure}, and the mountain is leaning.",
             "Dominy smiled, wiped the chalk from her finger, and pushed.")]
ch.look = ("a barefoot girl with wind-blown red hair and a grey cloak, one finger on a tipping standing stone",
           "green border hills crossed by an endless row of standing stones under racing clouds")
ch.final_look = "the red-haired girl laughing on a hilltop as a mountain leans over like the last stone in a row"
ch.star_motif = "a falling standing stone"
ch.relic_look = "a small worn stone tile with a spiral carved on it, balanced on its edge"

dom("fence_leaper", "Fence Leaper", 2, 4, 3, [], perm("random_ally", 1, 1), "Grant a random ally +1|+1.", "common",
    "a grinning girl vaulting a dry stone wall", general=True, subtypes=["soldier"])
trick("knock_on", "Knock-On", 2, "fast", "Deal 2 to an enemy. Domino: Deal 1 to the weakest enemy.", [dmg("chosen", 2)],
      dmg("weakest_enemy", 1), "common", "one boulder striking another down a slope", target="enemy_unit", general=True)
