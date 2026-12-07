"""Celandine Galefair, the Chime-Keeper (Starweald, Expansion 1; Thomas 2026-12-07: a chime deck of our own).

Every ally you summon shuffles Chimes into your deck: 1, plus 1 for every 6 Power and Health it has together, twice as
many once 8 Chimes have rung (her level-1 power, Wind Through the Chimes). A Chime rings the moment you draw it (card
field "chime": a random blessing, then you draw again); op ring takes Chimes straight from the deck. Engine:
Combat.ring_chime, counters chimes_rung / chimes_rung_round, trigger chime_rung (tests/suites/chimes.gd).
Every piece of the kit lives in this block (see core.py)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, perm, temp, grant, dmg, draw, create, ctr,
                              heal)

B = Batch("expansion1", "celandine")
X = "expansion1:"
SW = "Starweald"
CHIME = X + "chime"
DOUBLE_AT = 8          # Chimes rung before generation doubles (and Celandine's first level-up)
FINAL_AT = 20          # Chimes rung for her final form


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


def ring(n=1):
    return op("ring", count=n)


def shuffle(n, within=None):
    """Chimes are scattered at random through the deck (Thomas); any that land next to each other ring together."""
    e = op("shuffle_into_deck", card=CHIME, count=n)
    if within:
        e["within"] = within
    return e


RUNG = C("chimes_rung")
DOUBLED = cmp(RUNG, ">=", DOUBLE_AT)
ON_RING = "chime_rung"

# ------------------------------------------------------------------------------------------- Chimes
# What a summoned ally adds: 1 + (Power + Health) / 6, doubled once 8 Chimes have rung.
SIZE = {"add": [1, {"div": [{"add": [{"stat": "power", "of": "event_unit"}, {"stat": "health", "of": "event_unit"}]}, 6]}]}
WIND = [when(shuffle(SIZE), NOT(DOUBLED)), when(shuffle({"mul": [SIZE, 2]}), DOUBLED)]
WILD_KEYWORDS = ["overwhelm", "quick_attack", "tough", "lifesteal", "challenger", "regeneration", "elusive",
                 "spellshield"]


def blessings():
    """The six blessings a Chime gives (one at random)."""
    return op("choose_random", options=[
        [perm("strongest_ally", 2, 2)],
        [perm("all_allies", 0, 1)],
        [op("choose_random", options=[[grant("random_ally", k)] for k in WILD_KEYWORDS])],
        [heal("own_nexus", 2), op("refill_mana", amount=1)],
        [dmg("random_enemy", 2)],
        [op("reduce_cost", cards="random_hand_card", amount=1)],
    ])


RESONANT = B.keyword("resonant", "Resonant", "When a Chime rings: I get +1|+0.",
                     [ab(ON_RING, perm("self", 1, 0))],
                     glyph="a small starglass wind chime with three hanging rods, ringing", look="runes", ai_value=0.8)

# =====================================================================================================================
# Celandine Galefair, the Chime-Keeper (Starweald): Chimes, Resonant, ring chains.
# =====================================================================================================================
ch = B.champion("celandine", "Celandine Galefair", "Chime-Keeper", SW, "the Windward Stair",
                "Celandine hangs starglass wind chimes along the cliff stairs of the Starweald, one for every pilgrim "
                "who climbs them. When the mountain wind finds them, the whole stair sings, and everyone on it stands "
                "a little taller.",
                "combo", ["growth", "engine"], "intermediate", ["empower", "giants"], "monk", "lantern")
B.form("celandine", "Celandine Galefair", 3, 2, 4, [RESONANT],
       "When a Chime rings: I get +1|+1. Level up: %d Chimes have rung." % DOUBLE_AT,
       [ab(ON_RING, perm("self", 1, 1))],
       "a young woman in sky-blue monastery robes and a wind-whipped grey scarf, holding a tall pole hung with "
       "glittering starglass wind chimes on a mountain stair",
       level_up=lu("chimes_rung", DOUBLE_AT, "celandine_2"))
B.form("celandine_2", "Celandine, Wind-Singer", 3, 4, 6, [RESONANT],
       "When summoned: Ring a Chime. Round Start: Ring a Chime. When a Chime rings: I get +1|+1. "
       "Level up: %d Chimes have rung." % FINAL_AT,
       [ab("on_summon", ring()), rs(ring()), ab(ON_RING, perm("self", 1, 1))],
       "the chime-keeper singing into a gale on a cliff edge, dozens of starglass chimes spinning around her",
       level_up=lu("chimes_rung", FINAL_AT, "celandine_3"))
B.form("celandine_3", "Celandine, Voice of the High Wind", 3, 6, 8, [RESONANT, "tough"],
       "When summoned: Ring a Chime. Round Start: Ring 2 Chimes. When a Chime rings: I get +1|+1 and deal 1 to the "
       "enemy Nexus.",
       [ab("on_summon", ring()), rs(ring(2)), ab(ON_RING, perm("self", 1, 1), dmg("enemy_nexus", 1))],
       "the chime-keeper floating above a mountain peak in a storm of singing starglass chimes and starlight")

# The Chime itself (never in hand: it rings when drawn)
B.spell("chime", "Chime", 0, "burst",
        "Rings when drawn and pulls another Chime from your deck to ring too, then you draw again. One at random: strongest ally +2|+2; all allies +0|+1; a random ally "
        "gets a random keyword; heal your Nexus 2 and refill 1 mana; deal 2 to a random enemy; or a card in hand "
        "costs 1 less.",
        [blessings()], "common", "a single starglass wind chime ringing in the mountain wind, sparks of light falling",
        token=True, chime=True, chime_pull=1)

# own cards
B.unit("choir_novice", "Choir Novice", 1, 1, 2, [RESONANT], "", [], "common",
       "a small novice in blue robes singing with a tiny chime in her hands")
B.unit("chime_hanger", "Chime-Hanger", 2, 2, 2, [], "When summoned: Shuffle 2 Chimes into your deck.",
       [ab("on_summon", shuffle(2))], "common",
       "a monk on a ladder hanging wind chimes from a cliffside pine")
B.spell("toll_the_hour", "Toll the Hour", 1, "burst", "Ring a Chime. Shuffle a Chime into your deck.",
        [ring(), shuffle(1)], "common", "a hand striking a starglass chime at dawn above the clouds")
B.unit("stair_pilgrim", "Stair Pilgrim", 3, 3, 3, [RESONANT], "When summoned: Ring a Chime.",
       [ab("on_summon", ring())], "common", "a tired pilgrim climbing endless mountain stairs lined with chimes")
B.spell("gust_ward", "Gust Ward", 2, "burst", "Grant an ally +1|+2 and Resonant.",
        [perm("chosen", 1, 2), grant("chosen", RESONANT)], "common",
        "a swirl of wind and chiming glass wrapping around a young monk", target="ally_unit")
B.unit("glasswind_sentinel", "Glasswind Sentinel", 4, 4, 5, [RESONANT, "tough"], "", [], "rare",
       "a tall guardian in starglass armour that rings softly when the wind blows")
B.spell("updraft", "Updraft", 3, "slow", "Shuffle 4 Chimes into the top 6 cards of your deck. Ring a Chime.",
        [shuffle(4, within=6), ring()], "rare", "a column of wind lifting hundreds of wind chimes into the sky")
B.landmark("wind_tower", "Wind Tower", 4, "Round Start: Ring a Chime.", [rs(ring())], "rare",
           "a slender stone tower on a peak, every window hung with starglass chimes")
B.unit("starglass_colossus", "Starglass Colossus", 7, 7, 7, [RESONANT], "When summoned: Ring 3 Chimes.",
       [ab("on_summon", ring(3))], "epic",
       "a giant made of mountain stone and starglass chimes, singing as it walks")
B.champion_spell("catch_the_wind", "Catch the Wind", 2, "burst",
                 "Ring 2 Chimes. Shuffle 2 Chimes into your deck.", [ring(2), shuffle(2)],
                 "a young woman catching a gust in her scarf while chimes ring all around her")

# support cards (8)
B.unit("glassblower", "Glassblower", 2, 2, 3, [], "When a Chime rings: Grant me +1|+0.",
       [ab(ON_RING, perm("self", 1, 0))], "common", "a monk glassblower shaping a glowing chime rod", support=True)
B.spell("mountain_hymn", "Mountain Hymn", 2, "burst", "Ring a Chime. Grant an ally +1|+1.",
        [ring(), perm("chosen", 1, 1)], "common", "a row of monks singing on a snowy ledge at sunrise",
        target="ally_unit", support=True)
B.unit("bellrope_porter", "Wind-Pole Porter", 3, 2, 4, [], "When summoned: Shuffle 3 Chimes into your deck.",
       [ab("on_summon", shuffle(3))], "common", "a porter carrying a bundle of wind-chime poles up a mountain",
       support=True)
B.unit("echo_listener", "Echo Listener", 3, 3, 3, [RESONANT], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "common", "a blindfolded monk listening to distant chimes with a calm smile", support=True)
B.spell("still_air", "Still Air", 3, "fast", "Grant an ally Barrier this round. Ring a Chime.",
        [grant("chosen", "barrier", duration="round"), ring()], "rare",
        "a monk raising one hand to stop the wind while a chime hangs perfectly still", target="ally_unit",
        support=True)
B.landmark("chime_garden", "Chime Garden", 3, "Round End: Shuffle 2 Chimes into your deck.",
           [re_(shuffle(2))], "rare", "a terraced garden full of wind chimes hanging from blossoming trees",
           support=True)
B.unit("peak_warden", "Peak Warden", 5, 5, 5, [RESONANT], "When a Chime rings: Grant your other allies +0|+1.",
       [ab(ON_RING, perm("other_allies", 0, 1))], "epic",
       "a veteran monk warden on a windy summit, robes and chimes streaming", support=True)
B.spell("chorus_of_glass", "Chorus of Glass", 5, "slow", "Ring 4 Chimes.", [ring(4)], "epic",
        "a cathedral of starglass chimes all ringing at once in a mountain storm", support=True)

ch.deck = {X + "celandine": 2, X + "catch_the_wind": 2, X + "choir_novice": 2, X + "chime_hanger": 2,
           X + "toll_the_hour": 2, X + "stair_pilgrim": 2, X + "gust_ward": 2, X + "glasswind_sentinel": 2,
           X + "glassblower": 2, X + "mountain_hymn": 2}
ch.reward_cards = [X + "updraft", X + "wind_tower", X + "starglass_colossus"]

# Her engine, from level 1: every summoned ally shuffles Chimes into your deck.
ch.innate = [{"id": X + "power_wind_through_the_chimes", "name": "Wind Through the Chimes", "rarity": "rare",
              "text": "When you summon an ally: Shuffle 1 Chime, +1 per 6 Power and Health, into your deck. "
                      "Doubled after %d ring." % DOUBLE_AT,
              "abilities": [ab("ally_summoned", *WIND)]}]

EARLY = [cmp(RUNG, ">=", 5), cmp(RUNG, "<", DOUBLE_AT)]
ch.stars = {
    1: S("Pocket Chimes", "Game Start: Shuffle 4 Chimes into your top 10 cards. When you summon an ally: "
         "Shuffle 1 more Chime into your deck.",
         gs(shuffle(4, within=10)), ab("ally_summoned", shuffle(1))),
    2: S("Mountain Air", "Game Start: Gain 1 mana gem and create a Toll the Hour in hand.",
         gs(gem(), create(X + "toll_the_hour"))),
    3: S("Gathered Wind", "Game Start: Shuffle 6 Chimes into your top 10 cards. When you summon an ally: "
         "Shuffle 1 more Chime. Your Chimes double after 5 ring, not %d." % DOUBLE_AT,
         gs(shuffle(6, within=10)), ab("ally_summoned", shuffle(1)), ab("ally_summoned", when(shuffle(SIZE), *EARLY))),
    4: S("Double Peal", "Every Chime gives a second blessing at random.", ab(ON_RING, blessings())),
    5: S("A Song for Everyone", "When a Chime rings: Grant all other allies +1|+0 and Celandine +0|+1.",
         ab(ON_RING, perm("other_allies", 1, 0), perm("ally_champions", 0, 1))),
    6: S("The Endless Peal", "Your Chimes triple instead of doubling. Round Start: If %d Chimes have rung, ring "
         "every Chime in your deck." % DOUBLE_AT,
         ab("ally_summoned", when(shuffle(SIZE), DOUBLED)), rs(op("ring", all=True), cond=DOUBLED)),
}
ch.sig = ("Starglass Pendant", 1, 2, ["elusive"])
ch.sig_text = "+1|+2 and Elusive. When summoned: Ring a Chime."
ch.sig_abilities = [ab("on_summon", ring())]
ch.relic = ("Wind-Pole of the Stair", "Game Start: Shuffle 3 Chimes into your deck. 2 Chimes count as rung.",
            [gs(shuffle(3), ctr("chimes_rung", 2))])
ch.mark3 = ("Mark of the Chime-Keeper", "Every pilgrim on the stair gets a chime. Every chime gets a pilgrim.",
            "When a Chime rings: Grant your champions +0|+1.",
            [ab(ON_RING, perm("ally_champions", 0, 1))])
ch.mark6 = ("Mark of the High Wind", "When the whole mountain sings, nobody stands still.",
            "Round End: If 3 or more Chimes rang this round, grant all allies +1|+1.",
            [re_(perm("all_allies", 1, 1), cond=cmp(C("chimes_rung_round"), ">=", 3))])
ch.item = dict(slug="starglass_chime_charm", name="Starglass Charm", rarity="rare", slots=["unit"],
               text="When summoned: Shuffle 2 Chimes into your deck.",
               look="a tiny starglass wind chime worn as a charm on a blue cord",
               arch="engine", abilities=[ab("on_summon", shuffle(2))])
ch.level_items = [(X + "choir_novice", "base:item_padded_vest", "Your Choir Novices start with Padded Vest (+0|+3)"),
                  (X + "toll_the_hour", "base:item_insight_rune", "Your Tolls the Hour start with Insight Rune"),
                  (X + "stair_pilgrim", "base:item_whetstone", "Your Stair Pilgrims start with Whetstone (+2|+0)"),
                  (X + "gust_ward", "base:item_thrift_rune", "Your Gust Wards start with Thrift Rune (cost 1 less)"),
                  (X + "glasswind_sentinel", "base:item_whetstone",
                   "Your Glasswind Sentinels start with Whetstone (+2|+0)")]
ch.story = [("The Silent Stair", "The wind has stopped on the stair to {adventure}, and the chimes hang still.",
             "Celandine found the wind sulking in a cave. She sang to it until it came out again."),
            ("A Chime for Every Pilgrim", "Pilgrims lost in {adventure} have no chime to guide them home.",
             "Celandine hung one chime for each of them. They followed the sound back, one by one."),
            ("Cracked Glass", "Someone in {adventure} is smashing the starglass chimes.",
             "It was a child who hated the noise. Celandine taught her to make chimes that sing softly."),
            ("The Whole Mountain Sings", "Celandine wants every chime in {adventure} to ring at once.",
             "They did. People heard it in the valley, and nobody there has forgotten it.")]
ch.look = ("a young woman in sky-blue monastery robes and a wind-whipped grey scarf, holding a tall pole hung with "
           "glittering starglass wind chimes",
           "a cliff stair climbing into the clouds on a mountain monastery, wind chimes hanging from every pine")
ch.final_look = "the chime-keeper floating above a mountain peak in a storm of singing starglass chimes and starlight"
ch.star_motif = "a starglass wind chime with five rods inside a ring of wind"
ch.relic_look = "a tall carved wooden pole hung with small starglass wind chimes and blue ribbons"

# general reward cards (any champion)
B.unit("windchime_seller", "Wind-Chime Seller", 2, 2, 3, [], "When summoned: Grant your strongest other ally +1|+1.",
       [ab("on_summon", perm("strongest_other_ally", 1, 1))], "common",
       "a market stall hung with dozens of glass wind chimes and a cheerful old seller", general=True)
B.spell("ringing_gale", "Ringing Gale", 2, "fast", "Grant all allies +1|+0 this round. Draw 1.",
        [temp("all_allies", 1, 0), draw(1)], "rare",
        "a gust of wind full of ringing chimes sweeping across a battlefield", general=True)
