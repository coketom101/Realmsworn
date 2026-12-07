"""Batch 3d of the 63 new champions: Hollowfen (Sabeth, Mordecai) and Saltspire (Marisol, Wrack). Every piece of each
kit lives in its champion's block below (see core.py). Engine words: op swell (counters swells, swelled) and mill
wash_up (counter washed_up) (tests/suites/champions63_engine3.gd). The Rite is a Countdown landmark (no new words)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b7")
X = "expansion1:"
HF = "Hollowfen"
SS = "Saltspire"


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


def has_kw(k):
    return cond("event_unit_has_keyword", keyword=k)


IS_SPELL = cond("event_card_type", card_type="spell")

# =====================================================================================================================
# 28. Sabeth Nine-Candles (Hollowfen): Rite, a Countdown 12 landmark your cards keep advancing. WIN when it completes.
# =====================================================================================================================
RITE = X + "rite_of_unmaking"


def adv(n=1):
    """Advance your landmarks (the Rite of Unmaking) and count it for Sabeth's level-up."""
    return [op("advance_countdown", target="all_ally_landmarks", amount=n), ctr("rite", n)]


B.keyword("rite", "Rite", "When played: Advance your landmarks 1.", [ab("on_play", *adv())],
          glyph="nine black candles in a circle", look="runes", ai_value=0.8)
RT = X + "rite"
ch = B.champion("sabeth", "Sabeth Nine-Candles", "Nine-Candles", HF, "the Drowned Chapel",
                "Sabeth lights a candle in the Drowned Chapel every year, and every year the Hollowfen gets a little "
                "darker. When the ninth candle is lit, she says, something will be undone. She will not say what.",
                "control", ["alt_win", "defence"], "expert", ["landmarks", "bulwark"], "witch", "lantern")
B.form("sabeth", "Sabeth Nine-Candles", 4, 3, 4, [],
       "When summoned: Place the Rite of Unmaking (Countdown 12: you win). Level up: Advance the Rite 6 times.",
       [ab("on_summon", summon(RITE))],
       "a pale witch in a black lace veil holding a candelabra of nine black candles",
       level_up=lu("rite", 6, "sabeth_2"))
B.form("sabeth_2", "Sabeth, Seventh Candle", 4, 4, 5, [],
       "When summoned: Place the Rite of Unmaking. Round Start: Advance your landmarks 1. Level up: Advance the Rite "
       "12 times.",
       [ab("on_summon", summon(RITE)), rs(*adv())],
       "the witch in a flooded chapel, seven of her nine candles burning green",
       level_up=lu("rite", 12, "sabeth_3"))
B.form("sabeth_3", "Sabeth, the Ninth Candle", 6, 6, 6, ["spellshield"],
       "When summoned: Place the Rite of Unmaking. Round Start: Advance your landmarks 2 and grant all allies +1|+1.",
       [ab("on_summon", summon(RITE)), rs(*adv(2)), rs(perm("all_allies", 1, 1))],
       "the witch floating over a black lake, all nine candles burning with a cold green fire")
B.landmark("rite_of_unmaking", "Rite of Unmaking", 5, "Countdown 12: You win the game.",
           [ab("on_countdown", op("win_game", reason="the Rite of Unmaking is complete"))], "epic",
           "a circle of nine candles on a flooded chapel floor, a dark rune glowing between them", countdown=12,
           token=True)
B.landmark("lesser_rite", "Lesser Rite", 4, "Countdown 7: You win the game.",
           [ab("on_countdown", op("win_game", reason="the Lesser Rite is complete"))], "epic",
           "three black candles in a small circle of salt", countdown=7, token=True)
B.unit("candle_acolyte", "Candle Acolyte", 1, 1, 2, [RT], "", [], "common", "a young acolyte carrying a black candle",
       subtypes=["acolyte"])
B.unit("chanting_witch", "Chanting Witch", 3, 2, 4, [RT], "", [], "common", "a witch chanting over a bubbling cauldron",
       subtypes=["witch"])
B.spell("black_candle", "Black Candle", 1, "burst", "Advance your landmarks 1. Draw 1.", adv() + [draw(1)], "common",
        "a single black candle burning with a green flame", kw=[RT])
B.spell("circle_of_salt", "Circle of Salt", 2, "fast", "Grant an ally +0|+3. Advance your landmarks 1.",
        [perm("chosen", 0, 3)] + adv(), "common", "a circle of white salt around a frightened villager",
        target="ally_unit", kw=[RT])
B.unit("bog_hag", "Bog Hag", 4, 3, 5, [RT, "tough"], "", [], "common", "a hag rising out of a black bog",
       subtypes=["witch"])
B.spell("ninefold_chant", "Ninefold Chant", 4, "slow", "Advance your landmarks 2. Grant all allies +1|+1.",
        adv(2) + [perm("all_allies", 1, 1)], "rare", "nine voices chanting in a flooded chapel", kw=[RT])
B.unit("grand_coven", "Grand Coven", 6, 5, 6, [RT], "When summoned: Advance your landmarks 2.",
       [ab("on_summon", *adv(2))], "epic", "a coven of witches dancing around a bonfire in the marsh",
       subtypes=["witch"])
B.spell("the_unmaking_hour", "The Unmaking Hour", 7, "slow", "Advance your landmarks 4.", adv(4), "epic",
        "a church clock striking midnight over a drowned village", kw=[RT])
B.champion_spell("light_the_candles", "Light the Candles", 3, "slow", "Advance your landmarks 2. Draw 1.",
                 adv(2) + [draw(1)], "the witch lighting a candle from another, green fire leaping between them",
                 kw=[RT])
B.unit("bog_lantern", "Bog Lantern", 2, 2, 3, [RT], "", [], "common", "a floating will-o'-wisp over a bog",
       support=True, subtypes=["wraith"])
B.spell("whispered_verse", "Whispered Verse", 2, "burst", "Advance your landmarks 1. Grant an ally +1|+1.",
        adv() + [perm("chosen", 1, 1)], "common", "a witch whispering into a candle flame", target="ally_unit",
        kw=[RT], support=True)
B.unit("chapel_warden", "Chapel Warden", 4, 3, 6, [RT], "When summoned: Grant me Tough.",
       [ab("on_summon", grant("self", "tough"))], "rare", "a drowned knight guarding a flooded chapel door",
       support=True, subtypes=["wraith"])
B.spell("drowned_bell", "Drowned Bell", 3, "fast", "Stun an enemy. Advance your landmarks 1.",
        [stun("chosen")] + adv(), "rare", "a bell ringing under black water", target="enemy_unit", kw=[RT],
        support=True)
ch.deck = {X + "sabeth": 2, X + "light_the_candles": 2, X + "candle_acolyte": 2, X + "chanting_witch": 2,
           X + "black_candle": 2, X + "circle_of_salt": 2, X + "bog_hag": 2, X + "ninefold_chant": 2,
           X + "bog_lantern": 2, X + "whispered_verse": 2}
ch.reward_cards = [X + "grand_coven", X + "the_unmaking_hour", X + "chapel_warden"]
ch.stars = {
    1: S("First Candle", "Game Start: Add 2 Rite steps toward my level-up. Create a Black Candle in hand.",
         gs(ctr("rite", 2), create(X + "black_candle"))),
    2: S("Salt and Ash", "Game Start: Gain 1 mana gem and create a Circle of Salt in hand.",
         gs(gem(), create(X + "circle_of_salt"))),
    3: S("Three Candles Lit", "Game Start: Add 3 Rite steps toward my level-up. Create 2 Black Candles in hand.",
         gs(ctr("rite", 3), create(X + "black_candle", 2))),
    4: S("Deeper Chant", "When you play an ally with Rite, advance your landmarks 1 more.",
         ab("card_played", *adv(), cond=has_kw(RT))),
    5: S("The Coven Gathers", "When you summon an ally with Rite, grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=has_kw(RT))),
    6: S("A Shorter Rite", "Game Start: Place a Lesser Rite (Countdown 7: you win). Round Start: Advance your landmarks 1.",
         gs(summon(X + "lesser_rite")), rs(*adv())),
}
ch.sig = ("Nine-Candle Candelabra", 0, 2, ["spellshield"])
ch.relic = ("Book of Unmaking", "Round End: If you have a landmark, grant all allies +0|+1.",
            [re_(perm("all_allies", 0, 1), cond=cmp(N("landmarks"), ">=", 1))])
ch.mark3 = ("Mark of Nine Candles", "Seven are lit. Two to go.",
            "Round End: If you advanced the Rite 4 or more times, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(C("rite"), ">=", 4))])
ch.mark6 = ("Mark of the Drowned Chapel", "The water is rising, candle by candle.",
            "Round End: Advance your landmarks 1.", [re_(*adv())])
ch.item = dict(slug="black_wax_seal", name="Black Wax Seal", rarity="rare", slots=["unit"],
               text="When summoned: Advance your landmarks 1.", look="a black wax seal stamped with a candle",
               arch="engine", abilities=[ab("on_summon", *adv())])
ch.level_items = [(X + "candle_acolyte", "base:item_padded_vest", "Your Candle Acolytes start with Padded Vest (+0|+3)"),
                  (X + "black_candle", "base:item_insight_rune", "Your Black Candles start with Insight Rune"),
                  (X + "chanting_witch", "base:item_whetstone", "Your Chanting Witches start with Whetstone (+2|+0)"),
                  (X + "ninefold_chant", "base:item_thrift_rune", "Your Ninefold Chants start with Thrift Rune (cost 1 less)"),
                  (X + "bog_hag", "base:item_whetstone", "Your Bog Hags start with Whetstone (+2|+0)")]
ch.story = [("The Stolen Candle", "One of Sabeth's nine candles was stolen and carried to {adventure}.",
             "The thief could not light it. Nobody can, except Sabeth."),
            ("The Village Priest", "A priest in {adventure} is preaching against the Drowned Chapel.",
             "Sabeth went to hear him. Afterwards he lit a candle of his own."),
            ("The Rising Water", "The water in {adventure} is rising, and it smells of the Chapel.",
             "Sabeth sang to it. The water went back to the marsh, for now."),
            ("The Ninth Candle", "The ninth candle can only be lit in {adventure}.",
             "Sabeth lit it. Something was undone. Nobody is sure what, but everyone sleeps better.")]
ch.look = ("a pale tall witch in a black lace veil and a long black dress, holding a candelabra of nine black candles",
           "a flooded stone chapel in a dark marsh, candles burning green on the water")
ch.final_look = "the witch floating over a black lake, all nine candles burning with a cold green fire"
ch.star_motif = "nine candles in a circle"
ch.relic_look = "a black leather book bound with a ribbon and nine candle stubs"

# =====================================================================================================================
# 29. Mordecai Inkwell, Oblivion Clerk (Hollowfen): Redact, spells add Ink; Expunge mills the enemy deck by Ink.
# =====================================================================================================================
INK = C("ink")
B.keyword("redact", "Redact", "When you cast a spell: Add 1 Ink.", [ab("spell_cast", ctr("ink"), ctr("ink_written"))],
          glyph="a quill crossing out a line of text with a black bar", look="shadow", ai_value=0.6)
RD = X + "redact"


def ink(n=1):
    return [ctr("ink", n), ctr("ink_written", n)]


EXPUNGE = [op("mill", amount=INK, side="enemy"), reset("ink")]
ch = B.champion("mordecai", "Mordecai Inkwell, Oblivion Clerk", "Oblivion Clerk", HF, "the Office of Oblivion",
                "Mordecai keeps the records of the Office of Oblivion, where things are written down so that they can "
                "be crossed out. When he strikes a name from the ledger, it is gone from the world.",
                "control", ["spells", "alt_win"], "expert", ["spells", "removal"], "mage", "eye")
B.form("mordecai", "Mordecai Inkwell", 3, 2, 4, [RD],
       "When summoned: Create an Expunge in hand. Level up: Add 8 Ink.",
       [ab("on_summon", create(X + "expunge"))],
       "a thin clerk in a black coat and spectacles, a long quill dripping black ink",
       level_up=lu("ink_written", 8, "mordecai_2"))
B.form("mordecai_2", "Mordecai, Keeper of the Ledger", 3, 3, 5, [RD],
       "When summoned: Create an Expunge. Round End: If you have 5 or more Ink, create an Expunge. Level up: Add 20 Ink.",
       [ab("on_summon", create(X + "expunge")), re_(create(X + "expunge"), cond=cmp(INK, ">=", 5))],
       "the clerk at a huge black ledger, names fading from its pages as he strikes them out",
       level_up=lu("ink_written", 20, "mordecai_3"))
B.form("mordecai_3", "Mordecai, the Oblivion Clerk", 5, 5, 6, [RD, "spellshield"],
       "When you cast a spell: Add 1 more Ink. Round Start: Create an Expunge.",
       [ab("spell_cast", *ink()), rs(create(X + "expunge"))],
       "the clerk in a void of blank pages, the whole world fading behind his quill")
B.spell("expunge", "Expunge", 3, "slow", "The enemy discards the top cards of their deck, one for each Ink you have. "
        "Lose all Ink.", EXPUNGE, "epic", "a page of a ledger turning black as names are struck out", token=True)
B.unit("ink_familiar", "Ink Familiar", 2, 2, 2, [RD], "", [], "common", "a little cat made of dripping black ink",
       subtypes=["elemental"])
B.unit("archive_clerk", "Archive Clerk", 3, 2, 4, [RD], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "common",
       "a junior clerk carrying a tower of ledgers", subtypes=["mage"])
B.spell("blot", "Blot", 1, "burst", "Draw 1. Add 1 Ink.", [draw(1)] + ink(), "common", "a big drop of ink spreading on a page")
B.spell("strike_through", "Strike Through", 2, "fast", "Deal 3 to an enemy.", [dmg("chosen", 3)], "common",
        "a black line cutting through a soldier", target="enemy_unit")
B.spell("marginalia", "Marginalia", 1, "burst", "Add 2 Ink. Grant an ally +1|+1.", ink(2) + [perm("chosen", 1, 1)],
        "common", "tiny notes scribbled in the margin of an old book", target="ally_unit")
B.spell("erasure", "Erasure", 4, "slow", "Kill an enemy with 3 or less Power. Add 1 Ink.",
        [op("kill", target="chosen", max_power=3)] + ink(), "rare", "a monster fading out like a rubbed-out drawing",
        target="enemy_unit")
B.spell("oblivion_ledger", "Oblivion Ledger", 6, "slow", "The enemy discards the top 6 cards of their deck. Draw 2.",
        [op("mill", amount=6, side="enemy"), draw(2)], "epic", "a vast black ledger with every page crossed out")
B.unit("ink_leviathan", "Ink Leviathan", 6, 5, 6, [RD, "elusive"], "When summoned: Add 3 Ink.",
       [ab("on_summon", *ink(3))], "epic", "a sea serpent made of black ink rising from a giant inkwell",
       subtypes=["elemental"])
B.champion_spell("redaction", "Redaction", 2, "burst", "Add 2 Ink. Draw 1.", ink(2) + [draw(1)],
                 "a hand drawing a thick black bar across a line of writing")
B.unit("quill_imp", "Quill Imp", 1, 1, 2, [RD], "", [], "common", "a tiny imp riding a feather quill",
       support=True, subtypes=["elemental"])
B.spell("ink_footnote", "Inked Footnote", 1, "burst", "Draw 1. Add 1 Ink.", [draw(1)] + ink(), "common",
        "a tiny footnote glowing at the bottom of a page", support=True)
B.unit("ledger_keeper", "Ledger Keeper", 4, 3, 5, [RD], "When summoned: Add 2 Ink.", [ab("on_summon", *ink(2))],
       "rare", "an old clerk chained to a huge ledger", support=True, subtypes=["mage"])
B.spell("struck_from_record", "Struck from the Record", 5, "slow", "Kill an enemy. Add 2 Ink.",
        [op("kill", target="chosen")] + ink(2), "rare", "a name scratched out of a book as a warrior vanishes",
        target="enemy_unit", support=True)
ch.deck = {X + "mordecai": 2, X + "redaction": 2, X + "ink_familiar": 2, X + "archive_clerk": 2, X + "blot": 2,
           X + "strike_through": 2, X + "marginalia": 2, X + "erasure": 2, X + "quill_imp": 2, X + "ink_footnote": 2}
ch.reward_cards = [X + "oblivion_ledger", X + "ink_leviathan", X + "struck_from_record"]
ch.stars = {
    1: S("Fresh Ink", "Game Start: Add 2 Ink. Create a Blot in hand.", gs(*ink(2), create(X + "blot"))),
    2: S("Office Hours", "Game Start: Gain 1 mana gem and create a Marginalia in hand.",
         gs(gem(), create(X + "marginalia"))),
    3: S("Full Inkwell", "Game Start: Add 4 Ink. Create 2 Blots in hand.", gs(*ink(4), create(X + "blot", 2))),
    4: S("Double Entry", "When you cast a spell, add 1 more Ink.", ab("spell_cast", *ink())),
    5: S("Clerks of Oblivion", "When you cast a spell, grant your allies with Redact +1|+0.",
         ab("spell_cast", perm("all_allies", 1, 0, with_keyword=RD))),
    6: S("Struck Out", "Round Start: The enemy discards the top card of their deck for every 2 Ink you have.",
         rs(op("mill", amount={"div": [INK, 2]}, side="enemy"))),
}
ch.sig = ("Oblivion Quill", 1, 1, ["spellshield"])
ch.relic = ("Bottomless Inkwell", "When you cast a spell that costs 3 or more, add 1 Ink.",
            [ab("spell_cast", *ink(), cond=cmp({"event_cost": True}, ">=", 3))])
ch.mark3 = ("Mark of the Clerk", "Every name is written so it can be crossed out.",
            "Round End: If you have 4 or more Ink, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(INK, ">=", 4))])
ch.mark6 = ("Mark of Oblivion", "What is struck from the ledger is gone.",
            "Round End: The enemy discards the top card of their deck.", [re_(op("mill", amount=1, side="enemy"))])
ch.item = dict(slug="ink_stained_cuffs", name="Ink-Stained Cuffs", rarity="rare", slots=["unit"],
               text="When summoned: Add 2 Ink.", look="a pair of clerk's sleeve cuffs stained black with ink",
               arch="spells", abilities=[ab("on_summon", *ink(2))])
ch.level_items = [(X + "blot", "base:item_insight_rune", "Your Blots start with Insight Rune"),
                  (X + "ink_familiar", "base:item_padded_vest", "Your Ink Familiars start with Padded Vest (+0|+3)"),
                  (X + "strike_through", "base:item_thrift_rune", "Your Strike Throughs start with Thrift Rune (cost 1 less)"),
                  (X + "archive_clerk", "base:item_whetstone", "Your Archive Clerks start with Whetstone (+2|+0)"),
                  (X + "erasure", "base:item_thrift_rune", "Your Erasures start with Thrift Rune (cost 1 less)")]
ch.story = [("The Missing Page", "A page has been torn from the Ledger of Oblivion and hidden in {adventure}.",
             "Mordecai found it. The name on it was his own, so he crossed it out twice to be sure."),
            ("The Clerk's Error", "Someone in {adventure} was struck from the ledger by mistake.",
             "Mordecai wrote them back in, very neatly. They never knew they had been gone."),
            ("The Unwritten", "A creature in {adventure} has no name, so it can't be struck out.",
             "Mordecai gave it a name. Then he crossed it out."),
            ("The Last Entry", "The last empty line of the ledger can only be written in {adventure}.",
             "Mordecai wrote a single word on it. Nobody knows what it was. That's rather the point.")]
ch.look = ("a thin pale clerk in a black frock coat and round spectacles, holding a long quill dripping black ink",
           "a dark office of endless shelves of black ledgers, ink dripping from the ceiling")
ch.final_look = "the clerk in a void of blank pages, the whole world fading behind his quill"
ch.star_motif = "a quill drawing a black bar through a line"
ch.relic_look = "a heavy glass inkwell full of black ink with no bottom"

# =====================================================================================================================
# 30. Marisol Tidewarden, the Highwater (Saltspire): Swell, healing past full raises your Nexus. WIN at 20 swelled.
# =====================================================================================================================
SWELLED = C("swelled")
B.keyword("swell", "Swell", "When your Nexus is healed past full: Raise your Nexus and its maximum by the extra.",
          [ab("nexus_overheals", op("swell", amount={"event_amount": True}))],
          glyph="a rising wave lifting over a sea wall", look="tide", ai_value=0.6)
SW = X + "swell"


def tide_win(n=20, reason="the Highwater has risen"):
    return re_(op("win_game", reason=reason), cond=cmp(SWELLED, ">=", n))


ch = B.champion("marisol", "Marisol Tidewarden, the Highwater", "Tidewarden", SS, "the Highwater Wall",
                "Marisol keeps the Highwater Wall that holds the sea back from Saltspire. When the tide rises, she "
                "rises with it, and the wall gets taller.",
                "control", ["defence", "alt_win"], "intermediate", ["healing"], "deepkin", "wave")
B.form("marisol", "Marisol Tidewarden", 4, 3, 5, [SW],
       "Round End: Heal your Nexus 2. If your Nexus has Swelled 20 in total, you win. Level up: Swell 4 times.",
       [re_(heal("own_nexus", 2)), tide_win()],
       "a tall sea-warden woman in blue-green armour with a trident, waves curling around her feet",
       level_up=lu("swells", 4, "marisol_2"))
B.form("marisol_2", "Marisol, Rising Tide", 4, 4, 6, [SW],
       "Round End: Heal your Nexus 3. If your Nexus has Swelled 20 in total, you win. Level up: Swell 10 times.",
       [re_(heal("own_nexus", 3)), tide_win()],
       "the sea-warden on top of a sea wall as a huge wave rises behind her",
       level_up=lu("swells", 10, "marisol_3"))
B.form("marisol_3", "Marisol, the Highwater", 6, 6, 7, [SW, "lifesteal"],
       "Round End: Heal your Nexus 4 and grant all allies +0|+1. If your Nexus has Swelled 20 in total, you win.",
       [re_(heal("own_nexus", 4), perm("all_allies", 0, 1)), tide_win()],
       "the sea-warden riding the crest of a towering tide over the Highwater Wall")
B.spell("tide_pool", "Tide Pool", 1, "burst", "Heal your Nexus 3. Grant an ally +1|+1.", [heal("own_nexus", 3), perm("chosen", 1, 1)], "common",
        "a clear rock pool full of starfish and glowing anemones", target="ally_unit")
B.unit("shell_priestess", "Shell Priestess", 2, 2, 3, [], "Round End: Heal your Nexus 1.",
       [re_(heal("own_nexus", 1))], "common", "a priestess with a crown of seashells", subtypes=["deepkin"])
B.unit("salt_warden", "Salt Warden", 3, 2, 5, ["lifesteal"], "", [], "common",
       "a warden in salt-crusted armour on a sea wall", subtypes=["soldier"])
B.spell("high_tide", "High Tide", 2, "slow", "Heal your Nexus 5. Draw 1.", [heal("own_nexus", 5), draw(1)], "common",
        "the tide rising over a stone harbour")
B.unit("coral_guardian", "Coral Guardian", 4, 3, 6, [SW], "When summoned: Heal your Nexus 3.",
       [ab("on_summon", heal("own_nexus", 3))], "common", "a hulking guardian grown from living coral",
       subtypes=["deepkin"])
B.spell("sea_spray", "Sea Spray", 2, "fast", "Grant an ally Lifesteal and +1|+1 this round.",
        [grant("chosen", "lifesteal", "round"), temp("chosen", 1, 1)], "common",
        "a burst of sea spray around a fighting warrior", target="ally_unit")
B.spell("tidal_surge", "Tidal Surge", 5, "slow", "Heal your Nexus 8. Grant all allies +1|+1.",
        [heal("own_nexus", 8), perm("all_allies", 1, 1)], "epic", "a huge surge of sea water flooding over a wall")
B.unit("leviathan_mother", "Leviathan Mother", 7, 6, 8, [SW, "lifesteal"], "", [], "epic",
       "a vast gentle sea beast with barnacles on her back", subtypes=["deepkin"])
B.champion_spell("highwater_hymn", "Highwater Hymn", 2, "burst", "Heal your Nexus 3. Grant an ally +0|+2.",
                 [heal("own_nexus", 3), perm("chosen", 0, 2)], "the sea-warden singing as waves rise in rhythm",
                 target="ally_unit")
B.unit("harbour_nurse", "Harbour Nurse", 1, 1, 3, [], "When summoned: Heal your Nexus 2.",
       [ab("on_summon", heal("own_nexus", 2))], "common", "a harbour nurse with a basket of bandages and seaweed",
       support=True)
B.spell("rising_water", "Rising Water", 2, "burst", "Heal your Nexus 2. Raise it and its maximum by 1.",
        [heal("own_nexus", 2), op("swell", amount=1)], "common", "water rising slowly up a set of stone steps",
        kw=[SW], support=True)
B.unit("wall_keeper", "Wall Keeper", 4, 2, 7, ["tough"], "Round End: Heal your Nexus 2.",
       [re_(heal("own_nexus", 2))], "rare", "an old keeper patching a crack in a sea wall", support=True,
       subtypes=["soldier"])
B.spell("spring_tide", "Spring Tide", 4, "slow", "Heal your Nexus 5. Raise it and its maximum by 2.",
        [heal("own_nexus", 5), op("swell", amount=2)], "rare", "a spring tide flooding a moonlit beach",
        kw=[SW], support=True)
ch.deck = {X + "marisol": 2, X + "highwater_hymn": 2, X + "tide_pool": 2, X + "shell_priestess": 2,
           X + "salt_warden": 2, X + "high_tide": 2, X + "coral_guardian": 2, X + "sea_spray": 2,
           X + "harbour_nurse": 2, X + "rising_water": 2}
ch.reward_cards = [X + "tidal_surge", X + "leviathan_mother", X + "spring_tide"]
ch.stars = {
    1: S("Morning Tide", "Game Start: Add 1 Swell toward my level-up. Create a Tide Pool in hand.",
         gs(ctr("swells", 1), create(X + "tide_pool"))),
    2: S("Sea Wall", "Game Start: Gain 1 mana gem. Raise your Nexus and its maximum by 2.",
         gs(gem(), op("swell", amount=2))),
    3: S("Flood Tide", "Game Start: Add 2 Swells toward my level-up. Create 2 Tide Pools in hand.",
         gs(ctr("swells", 2), create(X + "tide_pool", 2))),
    4: S("The Wall Holds", "When your Nexus is healed past full, grant your champions +1|+1.",
         ab("nexus_overheals", perm("ally_champions", 1, 1))),
    5: S("Salt in the Blood", "When you heal, grant all allies +0|+1.",
         ab("you_heal", perm("all_allies", 0, 1))),
    6: S("Highwater Rising", "Round End: If your Nexus has Swelled 12 in total, you win.",
         tide_win(12, "Highwater Rising")),
}
ch.sig = ("Tidewarden's Trident", 1, 2, ["lifesteal"])
ch.relic = ("Highwater Shell", "Round Start: Heal your Nexus 2.", [rs(heal("own_nexus", 2))])
ch.mark3 = ("Mark of the Tidewarden", "The sea always comes back.",
            "Round End: If your Nexus has Swelled 5 or more in total, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(SWELLED, ">=", 5))])
ch.mark6 = ("Mark of the Highwater", "Higher every tide.",
            "When you play a unit, heal your Nexus 1.",
            [ab("card_played", heal("own_nexus", 1), cond=cond("event_card_type", card_type="unit"))])
ch.item = dict(slug="sea_glass_charm", name="Sea Glass Charm", rarity="rare", slots=["unit"],
               text="When summoned: Heal your Nexus 2.", look="a smooth green piece of sea glass on a cord",
               arch="bulwark", abilities=[ab("on_summon", heal("own_nexus", 2))])
ch.level_items = [(X + "tide_pool", "base:item_insight_rune", "Your Tide Pools start with Insight Rune"),
                  (X + "shell_priestess", "base:item_padded_vest", "Your Shell Priestesses start with Padded Vest (+0|+3)"),
                  (X + "high_tide", "base:item_thrift_rune", "Your High Tides start with Thrift Rune (cost 1 less)"),
                  (X + "salt_warden", "base:item_whetstone", "Your Salt Wardens start with Whetstone (+2|+0)"),
                  (X + "coral_guardian", "base:item_lean_build", "Your Coral Guardians start with Lean Build (cost 1 less)")]
ch.story = [("The Crack in the Wall", "The Highwater Wall has cracked, and the crack runs all the way to {adventure}.",
             "Marisol mended it with salt and coral. It is stronger there now than anywhere else."),
            ("The Drowned Bells", "Church bells are ringing under the sea off {adventure}.",
             "Marisol dived down. A drowned town was asking for help, and she gave it."),
            ("The Storm Surge", "A storm surge is coming for {adventure}, taller than any wall.",
             "Marisol stood on the wall and lifted her trident. The surge stopped and bowed."),
            ("The Highest Tide", "Once in a lifetime, the tide rises higher than the Highwater Wall at {adventure}.",
             "Marisol rose with it, and the wall rose with her. Saltspire has never been drier.")]
ch.look = ("a tall sea-warden woman with dark braided hair, blue-green scale armour and a silver trident",
           "a huge stone sea wall holding back a stormy grey sea")
ch.final_look = "the sea-warden riding the crest of a towering tide over the Highwater Wall"
ch.star_motif = "a wave rising over a wall"
ch.relic_look = "a large spiral seashell glowing with sea light"

# =====================================================================================================================
# 31. Captain Wrack of the Drowned Bell (Saltspire): Flotsam, steady mill; milled units wash up on your side.
# =====================================================================================================================
B.keyword("flotsam", "Flotsam", "Round Start: The enemy discards the top card of their deck. A unit washes up on "
          "your side as an Ephemeral copy.", [ab("round_start", op("mill", amount=1, side="enemy", wash_up=True))],
          glyph="a broken barrel and a plank floating on a wave", look="tide", ai_value=1.0)
FL = X + "flotsam"


def wash(n):
    return op("mill", amount=n, side="enemy", wash_up=True)


ch = B.champion("wrack", "Captain Wrack of the Drowned Bell", "Captain", SS, "the Drowned Bell",
                "Captain Wrack's ship sank a hundred years ago, and he is still its captain. Whatever the sea takes, "
                "the Drowned Bell brings back, and it all belongs to Wrack now.",
                "control", ["death", "alt_win"], "expert", ["removal"], "pirate", "skull")
B.form("wrack", "Captain Wrack", 4, 3, 4, [FL],
       "Round Start: The enemy discards 1 more card from the top of their deck (units wash up). Level up: 4 units "
       "wash up.",
       [rs(wash(1))],
       "a drowned pirate captain with seaweed in his beard and a ship's bell on his belt",
       level_up=lu("washed_up", 4, "wrack_2"))
B.form("wrack_2", "Wrack, Bell-Ringer", 4, 4, 5, [FL],
       "Round Start: The enemy discards 2 more cards from the top of their deck (units wash up). Level up: 10 units "
       "wash up.",
       [rs(wash(2))],
       "the drowned captain ringing a huge green bronze bell on a sunken deck",
       level_up=lu("washed_up", 10, "wrack_3"))
B.form("wrack_3", "Wrack, the Drowned Bell", 6, 6, 6, [FL, "overwhelm"],
       "Round Start: The enemy discards 3 more cards from the top of their deck (units wash up) and your Ephemeral "
       "allies get +1|+1.",
       [rs(wash(3)), rs(perm("all_allies", 1, 1, with_keyword="ephemeral"))],
       "the drowned captain at the wheel of a ghost ship rising from the sea, its bell tolling")
B.unit("drowned_deckhand", "Drowned Deckhand", 2, 2, 3, [FL], "", [], "common",
       "a drowned sailor with barnacles on his cheeks", subtypes=["pirate"])
B.unit("bell_ringer", "Bell Ringer", 3, 3, 4, [], "When summoned: The enemy discards the top 2 cards of their deck "
       "(units wash up).", [ab("on_summon", wash(2))], "common", "a ghostly sailor pulling a bell rope",
       subtypes=["pirate"])
B.spell("salvage", "Salvage", 1, "burst", "The enemy discards the top card of their deck (units wash up). Draw 1.",
        [wash(1), draw(1)], "common", "a net pulling up treasure from the sea floor")
B.spell("undertow", "Undertow", 3, "fast", "Deal 2 to an enemy. The enemy discards the top 2 cards of their deck "
        "(units wash up).", [dmg("chosen", 2), wash(2)], "common", "a swirling undertow dragging a sailor down",
        target="enemy_unit")
B.unit("wreck_diver", "Wreck Diver", 1, 2, 2, [], "When summoned: The enemy discards the top card of their deck.",
       [ab("on_summon", op("mill", amount=1, side="enemy"))], "common", "a diver in a brass helmet exploring a wreck",
       subtypes=["pirate"])
B.spell("tidal_haul", "Tidal Haul", 4, "slow", "The enemy discards the top 4 cards of their deck (units wash up).",
        [wash(4)], "rare", "a huge net full of wreckage hauled onto a deck")
B.unit("ghost_ship", "Ghost Ship", 6, 6, 6, [FL], "When summoned: The enemy discards the top 3 cards of their deck "
       "(units wash up).", [ab("on_summon", wash(3))], "epic", "a glowing ghost ship sailing through fog",
       subtypes=["pirate"])
B.spell("deep_trawl", "Deep Trawl", 6, "slow", "The enemy discards the top 6 cards of their deck (units wash up).",
        [wash(6)], "epic", "a trawl net dragging the bottom of the sea, full of bones and gold")
B.champion_spell("toll_the_bell", "Toll the Drowned Bell", 2, "burst",
                 "The enemy discards the top 2 cards of their deck (units wash up).", [wash(2)],
                 "a drowned bell tolling under the waves, ripples spreading")
B.unit("barnacle_brute", "Barnacle Brute", 3, 3, 4, [FL], "", [], "common", "a hulking sailor encrusted in barnacles",
       support=True, subtypes=["pirate"])
B.spell("flotsam_and_jetsam", "Flotsam and Jetsam", 2, "burst", "The enemy discards the top card of their deck "
        "(units wash up). Grant your Ephemeral allies +1|+1.",
        [wash(1), perm("all_allies", 1, 1, with_keyword="ephemeral")], "common",
        "crates and barrels bobbing on a grey sea", support=True)
B.unit("sea_hag", "Sea Hag", 4, 4, 5, [], "Round Start: The enemy discards the top card of their deck (units wash up).",
       [rs(wash(1))], "rare", "a hag with seaweed hair sitting on a rock in the surf", support=True,
       subtypes=["witch"])
B.spell("davy_s_locker", "The Drowned Locker", 5, "slow", "Kill an enemy. The enemy discards the top 2 cards of "
        "their deck (units wash up).", [op("kill", target="chosen"), wash(2)], "rare",
        "an old sea chest at the bottom of the ocean, chains wrapped around it", target="enemy_unit", support=True)
ch.deck = {X + "wrack": 2, X + "toll_the_bell": 2, X + "drowned_deckhand": 2, X + "bell_ringer": 2, X + "salvage": 2,
           X + "undertow": 2, X + "wreck_diver": 2, X + "tidal_haul": 2, X + "barnacle_brute": 2,
           X + "flotsam_and_jetsam": 2}
ch.reward_cards = [X + "ghost_ship", X + "deep_trawl", X + "sea_hag"]
ch.stars = {
    1: S("Wreckage", "Game Start: Add 1 washed-up unit toward my level-up. Create a Salvage in hand.",
         gs(ctr("washed_up", 1), create(X + "salvage"))),
    2: S("Low Tide", "Game Start: Gain 1 mana gem. The enemy discards the top 2 cards of their deck.",
         gs(gem(), op("mill", amount=2, side="enemy"))),
    3: S("Shipwreck Coast", "Game Start: Add 2 washed-up units toward my level-up. Create 2 Salvages in hand.",
         gs(ctr("washed_up", 2), create(X + "salvage", 2))),
    4: S("Everything Floats", "Round Start: The enemy discards the top card of their deck (units wash up).",
         rs(wash(1))),
    5: S("Crew of the Drowned", "Round End: Grant your Ephemeral allies +1|+0.",
         re_(perm("all_allies", 1, 0, with_keyword="ephemeral"))),
    6: S("The Bell Tolls for All", "Round Start: The enemy discards the top card of their deck for each ally you have "
         "(units wash up).", rs(op("mill", amount=N("allies"), side="enemy", wash_up=True))),
}
ch.sig = ("Drowned Bell Clapper", 2, 1, ["tough"])
ch.relic = ("Barnacled Spyglass", "When summoned: Allies with Flotsam make the enemy discard the top card of their "
            "deck.", [ab("ally_summoned", op("mill", amount=1, side="enemy"), cond=has_kw(FL))])
ch.mark3 = ("Mark of the Drowned Captain", "The sea gives back what it takes, to him.",
            "Round End: If 3 or more units washed up, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(C("washed_up"), ">=", 3))])
ch.mark6 = ("Mark of the Bell-Ringer", "Every bell rings for the drowned.",
            "When an Ephemeral ally dies, deal 1 to the weakest enemy.",
            [{'trigger': 'ally_dies', 'effects': [{'op': 'damage', 'target': 'weakest_enemy', 'amount': 1}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'ephemeral'}, {'type': 'compare', 'left': {'count': 'enemies'}, 'op': '>=', 'right': 1}]}])
ch.item = dict(slug="drowned_doubloon", name="Drowned Doubloon", rarity="rare", slots=["unit"],
               text="When summoned: The enemy discards the top card of their deck (units wash up).",
               look="a green barnacled gold coin", arch="lockdown", abilities=[ab("on_summon", wash(1))])
ch.level_items = [(X + "salvage", "base:item_insight_rune", "Your Salvages start with Insight Rune"),
                  (X + "drowned_deckhand", "base:item_padded_vest", "Your Drowned Deckhands start with Padded Vest (+0|+3)"),
                  (X + "bell_ringer", "base:item_whetstone", "Your Bell Ringers start with Whetstone (+2|+0)"),
                  (X + "undertow", "base:item_thrift_rune", "Your Undertows start with Thrift Rune (cost 1 less)"),
                  (X + "tidal_haul", "base:item_thrift_rune", "Your Tidal Hauls start with Thrift Rune (cost 1 less)")]
ch.story = [("The Bell Thief", "Someone in {adventure} has stolen the clapper of the Drowned Bell.",
             "Wrack got it back. The thief now rings the bell every evening, and seems quite happy about it."),
            ("The Lost Crew", "Wrack's old crew washed ashore in {adventure}, still loyal after a hundred years.",
             "He welcomed them aboard. The ship is crowded now, but nobody minds."),
            ("The Rival Captain", "A living captain in {adventure} claims the Drowned Bell's waters.",
             "Wrack rang the bell once. The living captain sailed home very fast."),
            ("The Bell Tolls", "The Drowned Bell will ring a last time over {adventure}, they say.",
             "Wrack rang it. Every wreck in the sea rose for a moment, and then sank back to sleep.")]
ch.look = ("a drowned pirate captain with pale green skin, seaweed in his beard, a tattered coat and a ship's bell "
           "on his belt", "a sunken ship on the sea floor with a huge green bronze bell")
ch.final_look = "the drowned captain at the wheel of a ghost ship rising from the sea, its bell tolling"
ch.star_motif = "a ship's bell under a wave"
ch.relic_look = "a barnacle-crusted brass spyglass"

# =====================================================================================================================
# General cards (reward pool) and support cards 5-8.
# =====================================================================================================================
B.use("sabeth")
B.unit("hollow_crone", "Hollow Crone", 2, 2, 3, [], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", *adv())], "common", "a stooped crone with a lantern in a foggy bog", general=True,
       subtypes=["witch"])
B.spell("fen_fog", "Fen Fog", 2, "fast", "Grant an enemy -2|-0 this round. Draw 1.", [temp("chosen", -2, 0), draw(1)],
        "common", "a thick green fog rolling over a marsh", target="enemy_unit", general=True)
B.use("mordecai")
B.unit("clerk_of_records", "Clerk of Records", 2, 3, 3, [], "When summoned: The enemy discards the top card of their "
       "deck.", [ab("on_summon", op("mill", amount=1, side="enemy"))], "common", "a clerk filing papers in a cabinet",
       general=True, subtypes=["mage"])
B.spell("redline_edit", "Red Pen", 1, "burst", "Grant an enemy -1|-0 this round. Draw 1.",
        [temp("chosen", -1, 0), draw(1)], "common", "a red pen correcting a page full of mistakes",
        target="enemy_unit", general=True)
B.use("marisol")
B.unit("tide_caller", "Tide Caller", 3, 2, 4, [], "When summoned: Heal your Nexus 3.",
       [ab("on_summon", heal("own_nexus", 3))], "common", "a caller blowing a conch shell at the waves",
       general=True, subtypes=["deepkin"])
B.spell("sea_foam", "Sea Foam", 1, "burst", "Heal an ally 3, grant it +1|+1 and heal your Nexus 2.",
        [heal("chosen", 3), perm("chosen", 1, 1), heal("own_nexus", 2)], "common", "white sea foam washing over a wounded sailor",
        target="ally_unit", general=True)
B.use("wrack")
B.unit("beachcomber", "Beachcomber", 2, 2, 2, [], "When summoned: Draw 1 if you have another ally.",
       [ab("on_summon", draw(1), cond=cmp({"count": "allies"}, ">=", 2))], "common",
       "a beachcomber with a sack of shells and driftwood", general=True, subtypes=["pirate"])
B.spell("shipwreck", "Shipwreck", 4, "slow", "Deal 3 to an enemy and 1 to all other enemies.",
        [dmg("chosen", 3), dmg("all_enemies", 1)], "rare", "a ship breaking apart on black rocks in a storm",
        target="enemy_unit", general=True)

B.use("sabeth")
B.unit("wisp_lighter", "Wisp-Lighter", 1, 1, 1, [RT, "elusive"], "", [], "common",
       "a tiny figure lighting will-o'-wisps over the marsh", support=True, subtypes=["wraith"])
B.spell("salt_and_ash", "Salt and Ash", 1, "burst", "Advance your landmarks 1. Grant an ally +0|+2.",
        adv() + [perm("chosen", 0, 2)], "common", "a handful of salt and ash thrown into a candle flame",
        target="ally_unit", kw=[RT], support=True)
B.unit("drowned_choir", "Drowned Choir", 5, 4, 6, [RT], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", *adv())], "rare", "a choir of drowned singers rising from black water", support=True,
       subtypes=["wraith"])
B.spell("midnight_vigil", "Midnight Vigil", 4, "slow", "Advance your landmarks 2. Grant all allies +0|+2.",
        adv(2) + [perm("all_allies", 0, 2)], "rare", "a vigil of candles burning at midnight in a ruined chapel",
        kw=[RT], support=True)
B.use("mordecai")
B.unit("blotted_scribe", "Blotted Scribe", 2, 2, 2, [RD], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "common", "a scribe with ink blots all over his face", support=True, subtypes=["mage"])
B.spell("crossed_out", "Crossed Out", 2, "fast", "Grant an enemy -3|-0 this round. Add 1 Ink. Draw 1.",
        [temp("chosen", -3, 0)] + ink() + [draw(1)], "common", "a warrior being crossed out by a giant black line",
        target="enemy_unit", support=True)
B.unit("oblivion_scrivener", "Oblivion Scrivener", 5, 4, 6, [RD], "When you cast a spell: Grant me +1|+1.",
       [ab("spell_cast", perm("self", 1, 1))], "rare", "a hooded scrivener writing in a book that eats light",
       support=True, subtypes=["mage"])
B.spell("lost_volume", "Lost Volume", 4, "slow", "Draw 2. Add 2 Ink.", [draw(2)] + ink(2), "rare",
        "a dusty book found under a floorboard", support=True)
B.use("marisol")
B.unit("tide_maiden", "Tide Maiden", 2, 2, 3, [SW], "When summoned: Heal your Nexus 2.",
       [ab("on_summon", heal("own_nexus", 2))], "common", "a maiden with seaweed hair singing on a rock",
       support=True, subtypes=["deepkin"])
B.spell("salt_wind", "Salt Wind", 2, "fast", "Grant an ally +1|+2. Heal your Nexus 2.",
        [perm("chosen", 1, 2), heal("own_nexus", 2)], "common", "a salty wind blowing across a sea wall",
        target="ally_unit", support=True)
B.unit("reef_colossus", "Reef Colossus", 6, 5, 8, [SW, "tough"], "When summoned: Heal your Nexus 4.",
       [ab("on_summon", heal("own_nexus", 4))], "rare", "a colossus of living reef rising from the shallows",
       support=True, subtypes=["deepkin"])
B.spell("king_tide", "King Tide", 6, "slow", "Heal your Nexus 6. Raise it and its maximum by 3. Draw 1.",
        [heal("own_nexus", 6), op("swell", amount=3), draw(1)], "rare", "the highest tide of the year flooding a town",
        kw=[SW], support=True)
B.use("wrack")
B.unit("drowned_bosun", "Drowned Bosun", 2, 3, 3, [], "When summoned: The enemy discards the top card of their "
       "deck (units wash up).", [ab("on_summon", wash(1))], "common", "a drowned bosun with a rusty whistle",
       support=True, subtypes=["pirate"])
B.spell("message_in_a_bottle", "Message in a Bottle", 1, "burst", "Draw 1. The enemy discards the top card of their "
        "deck.", [draw(1), op("mill", amount=1, side="enemy")], "common", "a corked bottle with a rolled note washing ashore",
        support=True)
B.unit("kraken_spawn", "Kraken Spawn", 5, 5, 5, [FL], "", [], "rare", "a young kraken climbing over a ship's rail",
       support=True, subtypes=["deepkin"])
B.spell("all_hands_lost", "All Hands Lost", 6, "slow", "Deal 2 to all enemies. The enemy discards the top 3 cards "
        "of their deck (units wash up).", [dmg("all_enemies", 2), wash(3)], "rare",
        "a ship going down with all hands in a terrible storm", support=True)
