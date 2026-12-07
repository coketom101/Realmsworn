"""Batch 3b of the 63 new champions: Starweald (Ilvane, Selka, Teodric). Every piece of each kit lives in its champion's
block below (see core.py). Engine words: copy_to_hand fleeting (Rebuke); Storm spells repeat their own effects once for
each other spell cast this round (op repeat, no new op) (tests/suites/champions63_engine3.gd)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b5")
X = "expansion1:"
SW = "Starweald"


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


ROUND = C("spells_cast_round")
IS_SPELL = cond("event_card_type", card_type="spell")

# =====================================================================================================================
# 22. Ilvane Stormvigil, Tempest-Caller (Starweald): Storm spells cast again once per other spell this round. WIN at 7.
# =====================================================================================================================
B.keyword("storm", "Storm", "I'm cast again once for each other spell you cast this round (up to 3 times).",
          glyph="a storm cloud with three lightning bolts", look="sparks", ai_value=0.8)
ST = X + "storm"


def storm(effects, cap=3):
    """A Storm spell: its effects, then the same again once for every other spell cast this round (up to cap)."""
    return list(effects) + [op("repeat", times={"min": [ROUND, cap]}, effects=list(effects))]


WIN_STORM = ab("spell_cast", op("win_game", reason="the Tempest breaks"), cond=cmp(ROUND, ">=", 7))
ch = B.champion("ilvane", "Ilvane Stormvigil, Tempest-Caller", "Tempest-Caller", SW, "the Thunder Spire",
                "Ilvane keeps the vigil on the Thunder Spire, where every storm in the Starweald is born. She can call "
                "one with a word. Calling seven at once has never been done, and she means to do it.",
                "combo", ["spells", "alt_win"], "expert", ["spells", "removal"], "mage", "spiral")
B.form("ilvane", "Ilvane Stormvigil", 4, 3, 4, [],
       "When you cast your 2nd spell each round: Create a Storm Spark in hand. Level up: Cast 3 spells in one round.",
       [ab("spell_cast", create(X + "storm_spark"), cond=cmp(ROUND, "==", 2))],
       "a tall storm-priestess with silver hair standing in rain, lightning crackling between her fingers",
       level_up=lu("spells_cast_round", 3, "ilvane_2"))
B.form("ilvane_2", "Ilvane, Eye of the Storm", 4, 4, 5, [],
       "When you cast your 2nd or 4th spell each round: Create a Storm Spark. When you cast your 7th spell in a "
       "round, you win. Level up: Cast 15 spells.",
       [ab("spell_cast", create(X + "storm_spark"), cond=cmp(ROUND, "==", 2)),
        ab("spell_cast", create(X + "storm_spark"), cond=cmp(ROUND, "==", 4)), WIN_STORM],
       "the priestess floating in the calm eye of a huge storm",
       level_up=lu("spells_cast", 15, "ilvane_3"))
B.form("ilvane_3", "Ilvane, the Tempest", 4, 6, 6, ["spellshield"],
       "Round Start: Gain 3 spell mana. When you cast your 2nd or 4th spell each round: Create a Storm Spark. When "
       "you cast your 7th spell in a round, you win.",
       [rs(op("gain_spell_mana", amount=3)),
        ab("spell_cast", create(X + "storm_spark"), cond=cmp(ROUND, "==", 2)),
        ab("spell_cast", create(X + "storm_spark"), cond=cmp(ROUND, "==", 4)), WIN_STORM],
       "the priestess as a figure of living lightning above the Thunder Spire")
B.spell("storm_spark", "Storm Spark", 0, "burst", "Deal 1 to an enemy.", storm([dmg("chosen", 1)]), "common",
        "a little crackling spark of blue lightning", target="enemy_unit", kw=[ST], token=True)
B.spell("static_charge", "Static Charge", 1, "burst", "Deal 1 to an enemy.", storm([dmg("chosen", 1)]), "common",
        "a crackle of static leaping from a fingertip", target="enemy_unit", kw=[ST])
B.spell("gale_step", "Gale Step", 1, "burst", "Grant an ally +1|+0 this round.", storm([temp("chosen", 1, 0)]),
        "common", "a warrior carried forward on a gust of wind", target="ally_unit", kw=[ST])
B.spell("thunderclap", "Thunderclap", 3, "fast", "Deal 1 to all enemies.", storm([dmg("all_enemies", 1)]), "rare",
        "a deafening clap of thunder knocking soldiers off their feet", kw=[ST])
B.spell("sky_reading", "Sky Reading", 2, "burst", "Draw 1. If you cast 2 or more spells this round, draw 1 more.",
        [draw(1), when(draw(1), cmp(ROUND, ">=", 2))], "common", "a seer reading the shapes of storm clouds")
B.unit("storm_acolyte", "Storm Acolyte", 2, 2, 3, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a young acolyte with hair standing on end from static",
       subtypes=["mage"])
B.unit("cloud_herald", "Cloud Herald", 3, 2, 4, [], "When summoned: Create a Storm Spark in hand.",
       [ab("on_summon", create(X + "storm_spark"))], "common", "a herald blowing a horn made of cloud",
       subtypes=["mage"])
B.spell("eye_of_the_storm", "Eye of the Storm", 6, "slow", "Deal 2 to all enemies.", storm([dmg("all_enemies", 2)]),
        "epic", "a vast spiral storm over a battlefield, lightning striking everywhere", kw=[ST])
B.unit("tempest_drake", "Tempest Drake", 5, 4, 5, ["elusive"], "When you cast a spell: Deal 1 to a random enemy.",
       [ab("spell_cast", dmg("random_enemy", 1))], "epic", "a drake made of storm clouds with lightning for eyes",
       subtypes=["drake"])
B.champion_spell("call_the_storm", "Call the Storm", 2, "burst", "Deal 1 to an enemy. Draw 1.",
                 storm([dmg("chosen", 1)]) + [draw(1)], "the priestess raising her staff as lightning answers",
                 target="enemy_unit", kw=[ST])
B.unit("rain_dancer", "Rain Dancer", 1, 2, 2, [], "When you cast a spell: Grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "common", "a dancer spinning in the rain, arms raised", support=True,
       subtypes=["mage"])
B.spell("squall", "Squall", 2, "fast", "Grant an ally +1|+1 this round.", storm([temp("chosen", 1, 1)]), "common",
        "a sudden squall of rain and wind around a warrior", target="ally_unit", kw=[ST], support=True)
B.unit("lightning_rod", "Lightning Rod", 3, 1, 5, [], "When you cast a spell: Deal 1 to the weakest enemy (once a round).",
       [ab("spell_cast", dmg("weakest_enemy", 1), per_round=1)], "rare",
       "a tall iron rod on a hill drawing lightning down", support=True, subtypes=["construct"])
B.spell("chain_lightning", "Chain Lightning", 4, "fast", "Deal 2 to an enemy.", storm([dmg("chosen", 2)]), "rare",
        "lightning jumping from soldier to soldier", target="enemy_unit", kw=[ST], support=True)
ch.deck = {X + "ilvane": 2, X + "call_the_storm": 2, X + "static_charge": 2, X + "gale_step": 2, X + "thunderclap": 2,
           X + "sky_reading": 2, X + "storm_acolyte": 2, X + "cloud_herald": 2, X + "rain_dancer": 2, X + "squall": 2}
ch.reward_cards = [X + "eye_of_the_storm", X + "tempest_drake", X + "chain_lightning"]
ch.stars = {
    1: S("First Rumble", "Game Start: Add 3 spells cast toward my level-up. Create a Storm Spark in hand.",
         gs(ctr("spells_cast", 3), create(X + "storm_spark"))),
    2: S("Charged Air", "Game Start: Gain 1 mana gem and 2 spell mana.",
         gs(gem(), op("gain_spell_mana", amount=2))),
    3: S("Gathering Clouds", "Game Start: Add 6 spells cast toward my level-up. Create 2 Storm Sparks in hand.",
         gs(ctr("spells_cast", 6), create(X + "storm_spark", 2))),
    4: S("Rolling Thunder", "When you cast your 3rd spell each round, gain 2 spell mana.",
         ab("spell_cast", op("gain_spell_mana", amount=2), cond=cmp(ROUND, "==", 3))),
    5: S("Storm Front", "When you cast your 2nd or later spell each round, grant all allies +1|+0 this round.",
         ab("spell_cast", temp("all_allies", 1, 0), cond=cmp(ROUND, ">=", 2))),
    6: S("Seven Storms", "When you cast your 5th spell in a round, you win.",
         ab("spell_cast", op("win_game", reason="Seven Storms"), cond=cmp(ROUND, ">=", 5))),
}
ch.sig = ("Stormvigil Staff", 1, 1, ["spellshield"])
ch.relic = ("Thunder Bell", "Round Start: If you cast 3 or more spells last round, create a Storm Spark.",
            [re_(create(X + "storm_spark"), cond=cmp(ROUND, ">=", 3))])
ch.mark3 = ("Mark of the Tempest", "The storm listens when she speaks.",
            "When you cast your 3rd spell each round, grant your champions +1|+1.",
            [ab("spell_cast", perm("ally_champions", 1, 1), cond=cmp(ROUND, "==", 3))])
ch.mark6 = ("Mark of the Thunder Spire", "Every storm is born on her spire.",
            "When you cast your 4th spell each round, deal 2 to all enemies.",
            [ab("spell_cast", dmg("all_enemies", 2), cond=cmp(ROUND, "==", 4))])
ch.item = dict(slug="storm_glass", name="Storm Glass", rarity="rare", slots=["unit"],
               text="When summoned: Create a Storm Spark in hand.", look="a glass globe with a tiny storm swirling inside",
               arch="spells", abilities=[ab("on_summon", create(X + "storm_spark"))])
ch.level_items = [(X + "static_charge", "base:item_insight_rune", "Your Static Charges start with Insight Rune"),
                  (X + "storm_acolyte", "base:item_padded_vest", "Your Storm Acolytes start with Padded Vest (+0|+3)"),
                  (X + "thunderclap", "base:item_thrift_rune", "Your Thunderclaps start with Thrift Rune (cost 1 less)"),
                  (X + "cloud_herald", "base:item_whetstone", "Your Cloud Heralds start with Whetstone (+2|+0)"),
                  (X + "sky_reading", "base:item_thrift_rune", "Your Sky Readings start with Thrift Rune (cost 1 less)")]
ch.story = [("The Quiet Sky", "No storm has broken over {adventure} for a year, and the crops are dying.",
             "Ilvane called one. It rained for a week, and the farmers named a well after her."),
            ("The Stolen Thunder", "A thief in {adventure} has caught a storm in a bottle.",
             "Ilvane opened the bottle. The thief has not stopped running."),
            ("Six Storms", "The old record of six storms at once was set in {adventure}.",
             "Ilvane matched it on her first try, then sat down because she was very tired."),
            ("The Seventh Storm", "The seventh storm can only be called from the highest peak of {adventure}.",
             "She called it. The whole Starweald lit up, and for a moment it was brighter than day.")]
ch.look = ("a tall storm-priestess with long silver hair, a dark blue robe and lightning crackling between her fingers",
           "a black spire on a mountain under a sky full of storm clouds and lightning")
ch.final_look = "the priestess as a figure of living lightning above the Thunder Spire"
ch.star_motif = "a storm cloud with seven lightning bolts"
ch.relic_look = "a bronze bell crackling with blue lightning"

# =====================================================================================================================
# 23. Selka Starwright (Starweald): Constellate, every Celestial you play makes the others in your hand cheaper.
# =====================================================================================================================
CEL = "celestial"
CEL_HAND = "hand_subtype:celestial"
B.keyword("constellate", "Constellate", "When played: The Celestials in your hand cost 1 less.",
          [ab("on_play", op("reduce_cost", cards=CEL_HAND, amount=1))],
          glyph="five stars joined by fine glowing lines", look="halo", ai_value=0.6)
CN = X + "constellate"
IS_CEL = cond("event_card_subtype", subtype=CEL)


def conjure_cel():
    return op("conjure", card_type="unit", subtype=CEL)


def cheaper_cel(n=1):
    return op("reduce_cost", cards=CEL_HAND, amount=n)


ch = B.champion("selka", "Selka Starwright", "Starwright", SW, "the Star Loom",
                "Selka weaves the stars of the Starweald into beasts and lets them down to walk the earth. Each one "
                "she weaves makes the next a little easier.",
                "ramp", ["growth", "engine"], "intermediate", ["giants", "empower"], "mage", "moon")
B.form("selka", "Selka Starwright", 3, 2, 3, [],
       "When summoned: Conjure a Celestial. When you play a Celestial: Grant me +1|+1. Level up: Play 3 Celestials.",
       [ab("on_summon", conjure_cel()), ab("card_played", perm("self", 1, 1), ctr("celestials"), cond=IS_CEL)],
       "a young weaver in a starry shawl pulling a glowing thread from the night sky",
       level_up=lu("celestials", 3, "selka_2"))
B.form("selka_2", "Selka, Weaver of Stars", 3, 3, 4, [],
       "When you play a Celestial: Grant me +1|+1 and the Celestials in your hand cost 1 less. Level up: Play 7 "
       "Celestials.",
       [ab("card_played", perm("self", 1, 1), cheaper_cel(), ctr("celestials"), cond=IS_CEL)],
       "the weaver at a loom of starlight, a glowing star beast forming on it",
       level_up=lu("celestials", 7, "selka_3"))
B.form("selka_3", "Selka, the Star Loom", 5, 5, 6, ["elusive"],
       "When you play a Celestial: Grant all allies +1|+1 and the Celestials in your hand cost 1 less. Round End: "
       "Conjure a Celestial.",
       [ab("card_played", perm("all_allies", 1, 1), cheaper_cel(), ctr("celestials"), cond=IS_CEL),
        re_(conjure_cel())],
       "the weaver among a herd of star beasts walking down from the night sky")
B.unit("star_whelp", "Star Whelp", 2, 3, 2, [CN], "", [], "common", "a small fox made of starlight",
       subtypes=[CEL])
B.unit("comet_hound", "Comet Hound", 3, 3, 3, [CN], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "common",
       "a hound with a blazing comet tail", subtypes=[CEL])
B.unit("nebula_serpent", "Nebula Serpent", 5, 5, 5, [CN, "elusive"], "", [], "rare",
       "a long serpent of purple and blue nebula clouds", subtypes=[CEL])
B.unit("stargazer", "Stargazer", 1, 1, 2, [], "When summoned: Conjure a Celestial.", [ab("on_summon", conjure_cel())],
       "common", "a child with a brass telescope on a hilltop at night", subtypes=["mage"])
B.spell("star_chart", "Star Chart", 1, "burst", "The Celestials in your hand cost 1 less. Draw 1.",
        [cheaper_cel(), draw(1)], "common", "a chart of the night sky with beasts drawn between the stars")
B.spell("falling_star", "Falling Star", 2, "fast", "Deal 3 to an enemy, plus 1 for each Celestial ally.",
        [dmg("chosen", {"add": [3, {"subtype_count": CEL}]})], "common", "a star falling onto a monster",
        target="enemy_unit")
B.unit("sky_leviathan", "Sky Leviathan", 8, 8, 8, [CN, "overwhelm"], "", [], "epic",
       "a whale made of stars swimming through the night sky", subtypes=[CEL])
B.spell("starwright_map", "Starwright's Map", 4, "slow", "Conjure 2 Celestials. The Celestials in your hand cost "
        "1 less.", [conjure_cel(), conjure_cel(), cheaper_cel()], "rare",
        "a huge star map unrolled across a stone floor")
B.champion_spell("starwrights_thread", "Starwright's Thread", 2, "burst",
                 "Conjure a Celestial. The Celestials in your hand cost 1 less.", [conjure_cel(), cheaper_cel()],
                 "a single glowing thread of starlight between two fingers")
B.unit("moon_moth", "Moon Moth", 1, 1, 1, [CN, "elusive"], "", [], "common", "a pale moth whose wings glow like the moon",
       support=True, subtypes=[CEL])
B.unit("astral_guide", "Astral Guide", 3, 2, 4, [], "When summoned: The Celestials in your hand cost 1 less.",
       [ab("on_summon", cheaper_cel())], "common", "a robed guide pointing at a constellation", support=True,
       subtypes=["mage"])
B.spell("star_shower", "Star Shower", 3, "slow", "Deal 1 to all enemies. Conjure a Celestial.",
        [dmg("all_enemies", 1), conjure_cel()], "rare", "a shower of tiny stars falling on a battlefield",
        support=True)
B.unit("zodiac_lion", "Zodiac Lion", 6, 6, 6, [CN], "When summoned: Grant your other Celestial allies +1|+1.",
       [ab("on_summon", perm("other_allies", 1, 1, with_subtype=CEL))], "rare",
       "a great lion whose mane is a ring of stars", support=True, subtypes=[CEL])
ch.deck = {X + "selka": 2, X + "starwrights_thread": 2, X + "star_whelp": 2, X + "comet_hound": 2,
           X + "nebula_serpent": 2, X + "stargazer": 2, X + "star_chart": 2, X + "falling_star": 2, X + "moon_moth": 2,
           X + "astral_guide": 2}
ch.reward_cards = [X + "sky_leviathan", X + "starwright_map", X + "zodiac_lion"]
ch.stars = {
    1: S("First Thread", "Game Start: Add 1 Celestial toward my level-up. Conjure a Celestial.",
         gs(ctr("celestials", 1), conjure_cel())),
    2: S("Night Sky", "Game Start: Gain 1 mana gem. The Celestials in your hand cost 1 less.",
         gs(gem(), cheaper_cel())),
    3: S("Woven Herd", "Game Start: Add 2 Celestials toward my level-up. Conjure 2 Celestials.",
         gs(ctr("celestials", 2), conjure_cel(), conjure_cel())),
    4: S("Rising Stars", "Round Start: The Celestials in your hand cost 1 less.", rs(cheaper_cel())),
    5: S("Starlit Host", "When you play a Celestial, grant all allies +1|+0.",
         ab("card_played", perm("all_allies", 1, 0), cond=IS_CEL)),
    6: S("Twin Stars", "When you play a Celestial, summon an Ephemeral copy of it.",
         ab("card_played", op("summon_copy", ephemeral=True), cond=IS_CEL)),
}
ch.sig = ("Starwright's Shawl", 1, 2, ["elusive"])
ch.relic = ("Star Loom Shuttle", "When you play your first Celestial each round, the Celestials in your hand cost 1 less.",
            [ab("card_played", cheaper_cel(), cond=IS_CEL, per_round=1)])
ch.mark3 = ("Mark of the Starwright", "Every star is a beast waiting to wake.",
            "When you summon a Celestial, grant it +1|+1.",
            [ab("ally_summoned", perm("event_unit", 1, 1), cond=IS_CEL)])
ch.mark6 = ("Mark of the Star Loom", "The loom never stops.",
            "Round End: Grant your Celestial allies +2|+2.",
            [re_(perm("all_allies", 2, 2, with_subtype=CEL))])
ch.item = dict(slug="star_thread_spool", name="Star Thread Spool", rarity="rare", slots=["unit"],
               text="When summoned: The Celestials in your hand cost 1 less.",
               look="a wooden spool wound with glowing starlight thread", arch="empower",
               abilities=[ab("on_summon", cheaper_cel())])
ch.level_items = [(X + "star_whelp", "base:item_padded_vest", "Your Star Whelps start with Padded Vest (+0|+3)"),
                  (X + "star_chart", "base:item_insight_rune", "Your Star Charts start with Insight Rune"),
                  (X + "comet_hound", "base:item_whetstone", "Your Comet Hounds start with Whetstone (+2|+0)"),
                  (X + "nebula_serpent", "base:item_lean_build", "Your Nebula Serpents start with Lean Build (cost 1 less)"),
                  (X + "falling_star", "base:item_thrift_rune", "Your Falling Stars start with Thrift Rune (cost 1 less)")]
ch.story = [("The Lost Star Beast", "One of Selka's star beasts wandered down into {adventure} and cannot find the sky.",
             "She sang it a road of starlight. It went home, but it still visits."),
            ("The Dark Night", "Clouds have covered {adventure} for a month, and Selka cannot see her stars.",
             "She wove a beast out of a single lantern. It was small, but it was enough."),
            ("The Star Thief", "Someone in {adventure} is stealing stars from the sky to sell.",
             "Selka put every star back. The thief now has a beast of his own, and it follows him everywhere."),
            ("The Great Constellation", "Once a hundred years, every star lines up over {adventure}.",
             "Selka wove the whole sky into one beast that night. It still walks the Starweald.")]
ch.look = ("a young weaver woman with dark skin, a shawl of stars and a glowing thread of starlight wound around her "
           "fingers", "a hilltop loom under a sky full of stars shaped like beasts")
ch.final_look = "the weaver among a herd of star beasts walking down from the night sky"
ch.star_motif = "a star with a thread spiralling around it"
ch.relic_look = "a silver weaving shuttle glowing with starlight"

# =====================================================================================================================
# 24. Brother Teodric of the Mirror Gate (Starweald): Rebuke, when the enemy casts a spell you get a Fleeting copy.
# =====================================================================================================================
RB = X + "rebuke"
B.keyword("rebuke", "Rebuke", "When the enemy casts a spell: Create a Fleeting copy of it in hand (once a round).",
          [ab("enemy_plays", op("copy_to_hand", fleeting=True), ctr("rebukes"), cond=IS_SPELL, per_round=1)],
          glyph="a hand mirror reflecting a spell back", look="ward", ai_value=0.8)
ch = B.champion("teodric", "Brother Teodric of the Mirror Gate", "Brother", SW, "the Mirror Gate",
                "Teodric guards the Mirror Gate, where every spell cast at the monastery is caught in silver and "
                "handed back. He does not fight. He simply returns what he is given.",
                "control", ["spells", "defence"], "intermediate", ["spells", "removal"], "monk", "mirror")
B.form("teodric", "Brother Teodric", 3, 2, 4, [RB],
       "When you cast a spell: Grant me +0|+1. Level up: Rebuke 4 times.",
       [ab("spell_cast", perm("self", 0, 1))],
       "a calm bald monk in grey robes holding up a round silver mirror",
       level_up=lu("rebukes", 4, "teodric_2"))
B.form("teodric_2", "Teodric, Silver Hand", 3, 3, 5, [RB, "spellshield"],
       "When you cast a spell: Grant me +1|+1. Level up: Rebuke 8 times.",
       [ab("spell_cast", perm("self", 1, 1))],
       "the monk with a ring of silver mirrors floating around him",
       level_up=lu("rebukes", 8, "teodric_3"))
B.form("teodric_3", "Teodric, the Mirror Gate", 5, 5, 6, [RB, "spellshield"],
       "When you cast a spell: Grant all allies +1|+1. When the enemy casts a spell: Create a copy of it that costs "
       "1 less.",
       [ab("spell_cast", perm("all_allies", 1, 1)),
        ab("enemy_plays", op("copy_to_hand", amount=1), ctr("rebukes"), cond=IS_SPELL)],
       "the monk standing in a vast silver gate, the reflection of a whole army behind him")
B.unit("mirror_novice", "Mirror Novice", 1, 1, 2, [RB], "", [], "common", "a young monk polishing a hand mirror",
       subtypes=["monk"])
B.unit("gatekeeper_monk", "Gatekeeper Monk", 3, 2, 5, [RB, "tough"], "", [], "common",
       "a broad monk standing in a silver doorway", subtypes=["monk"])
B.spell("reflecting_ward", "Reflecting Ward", 2, "fast", "Grant an ally Spellshield and +1|+1 this round.",
        [grant("chosen", "spellshield", "round"), temp("chosen", 1, 1)], "common",
        "a silver shield of light around a warrior", target="ally_unit")
B.spell("returned_blow", "Returned Blow", 3, "fast", "Deal 2 to an enemy. Draw 1.", [dmg("chosen", 2), draw(1)],
        "common", "a spell bouncing off a mirror and back at its caster", target="enemy_unit")
B.spell("silver_glimpse", "Silver Glimpse", 1, "burst", "Draw 1. Grant an ally +0|+2.",
        [draw(1), perm("chosen", 0, 2)], "common", "a monk glimpsing the future in a silver mirror",
        target="ally_unit")
B.unit("brother_of_the_gate", "Brother of the Gate", 2, 2, 3, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a monk with a small mirror tied to his staff",
       subtypes=["monk"])
B.unit("mirror_abbot", "Mirror Abbot", 5, 4, 6, [RB, "spellshield"], "When summoned: Draw 2.",
       [ab("on_summon", draw(2))], "epic", "an old abbot with mirrors sewn into his robes", subtypes=["monk"])
B.spell("great_reflection", "Great Reflection", 6, "slow", "Grant all allies Spellshield and +2|+2.",
        [grant("all_allies", "spellshield"), perm("all_allies", 2, 2)], "epic",
        "a whole army reflected in a giant silver mirror")
B.champion_spell("mirror_rite", "Mirror Rite", 2, "burst", "Grant an ally Spellshield. Draw 1.",
                 [grant("chosen", "spellshield"), draw(1)], "the monk raising his mirror as light gathers in it",
                 target="ally_unit")
B.unit("silver_acolyte", "Silver Acolyte", 2, 1, 4, [RB], "", [], "common",
       "an acolyte holding two small mirrors", support=True, subtypes=["monk"])
B.spell("turn_aside", "Turn Aside", 2, "burst", "Grant an ally +0|+3 this round. Draw 1.",
        [temp("chosen", 0, 3), draw(1)], "common", "a monk turning a sword aside with a flick of his sleeve",
        target="ally_unit", support=True)
B.unit("gate_warden", "Gate Warden", 4, 3, 5, [RB], "When summoned: Grant me Spellshield.",
       [ab("on_summon", grant("self", "spellshield"))], "rare", "a warden in silver armour at a mirrored gate",
       support=True, subtypes=["monk"])
B.spell("mirror_burst", "Mirror Burst", 4, "fast", "Deal 3 to an enemy. Grant your allies with Rebuke +1|+1.",
        [dmg("chosen", 3), perm("all_allies", 1, 1, with_keyword=RB)], "rare",
        "a mirror shattering into a spray of blinding light", target="enemy_unit", support=True)
ch.deck = {X + "teodric": 2, X + "mirror_rite": 2, X + "mirror_novice": 2, X + "gatekeeper_monk": 2,
           X + "reflecting_ward": 2, X + "returned_blow": 2, X + "silver_glimpse": 2, X + "brother_of_the_gate": 2,
           X + "silver_acolyte": 2, X + "turn_aside": 2}
ch.reward_cards = [X + "mirror_abbot", X + "great_reflection", X + "mirror_burst"]
ch.stars = {
    1: S("Polished Silver", "Game Start: Add 2 Rebukes toward my level-up. Create a Mirror Novice in hand. When you cast a spell, grant your weakest ally +1|+1.",
         gs(ctr("rebukes", 2), create(X + "mirror_novice")), ab("spell_cast", perm("weakest_ally", 1, 1))),
    2: S("Morning Vigil", "Game Start: Gain 1 mana gem and create a Silver Glimpse in hand.",
         gs(gem(), create(X + "silver_glimpse"))),
    3: S("Hall of Mirrors", "Game Start: Add 3 Rebukes toward my level-up. Create 2 Mirror Novices in hand. When you cast a spell, grant your allies +1|+0.",
         gs(ctr("rebukes", 3), create(X + "mirror_novice", 2)), ab("spell_cast", perm("all_allies", 1, 0))),
    4: S("Answer in Kind", "When the enemy casts a spell, grant your allies +1|+1.",
         ab("enemy_plays", perm("all_allies", 1, 1), cond=IS_SPELL)),
    5: S("Brothers in Silver", "When you summon an ally with Rebuke, grant it Spellshield.",
         ab("ally_summoned", grant("event_unit", "spellshield"), cond=has_kw(RB))),
    6: S("Nothing Is Lost", "When the enemy casts a spell, create a copy of it in hand that costs 2 less.",
         ab("enemy_plays", op("copy_to_hand", amount=2), cond=IS_SPELL)),
}
ch.sig = ("Silver Hand Mirror", 0, 2, ["spellshield"])
ch.relic = ("Mirror of Returning", "When you cast a spell that costs 3 or more, grant your allies with Rebuke +1|+1.",
            [ab("spell_cast", perm("all_allies", 1, 1, with_keyword=RB), cond=cmp({"event_cost": True}, ">=", 3))])
ch.mark3 = ("Mark of the Mirror Gate", "What is given is returned.",
            "Round Start: If you Rebuked 2 or more times, grant your champions Spellshield.",
            [rs(grant("ally_champions", "spellshield"), cond=cmp(C("rebukes"), ">=", 2))])
ch.mark6 = ("Mark of the Silver Hand", "Every spell bends toward him.",
            "When the enemy casts a spell, draw 1 (once a round).",
            [ab("enemy_plays", draw(1), cond=IS_SPELL, per_round=1)])
ch.item = dict(slug="mirror_shard", name="Mirror Shard", rarity="rare", slots=["unit"],
               text="When summoned: Grant me Spellshield.", look="a sharp shard of silver mirror on a leather cord",
               arch="bulwark", abilities=[ab("on_summon", grant("self", "spellshield"))])
ch.level_items = [(X + "mirror_novice", "base:item_padded_vest", "Your Mirror Novices start with Padded Vest (+0|+3)"),
                  (X + "silver_glimpse", "base:item_insight_rune", "Your Silver Glimpses start with Insight Rune"),
                  (X + "gatekeeper_monk", "base:item_whetstone", "Your Gatekeeper Monks start with Whetstone (+2|+0)"),
                  (X + "returned_blow", "base:item_thrift_rune", "Your Returned Blows start with Thrift Rune (cost 1 less)"),
                  (X + "brother_of_the_gate", "base:item_padded_vest", "Your Brothers of the Gate start with Padded Vest (+0|+3)")]
ch.story = [("The Cracked Mirror", "The oldest mirror of the Gate cracked, and the pieces were carried off to {adventure}.",
             "Teodric found every piece. The mirror is whole again, and a little wiser."),
            ("The Spell-Thrower", "A wizard in {adventure} has sworn to break the Mirror Gate.",
             "Every spell came back to him. He left as Teodric's newest student."),
            ("The Silent Monk", "A monk in {adventure} has stopped speaking after seeing something in a mirror.",
             "Teodric looked in the same mirror and laughed. The monk laughed too, at last."),
            ("The Gate Opens", "Once in a lifetime, the Mirror Gate opens onto {adventure}.",
             "Teodric stepped through and handed back every spell ever cast at the monastery. It took all night.")]
ch.look = ("a calm bald monk with a grey beard and grey robes, holding up a round silver hand mirror",
           "a monastery gate made of tall silver mirrors on a mountain path")
ch.final_look = "the monk standing in a vast silver gate, the reflection of a whole army behind him"
ch.star_motif = "a round hand mirror with a spell reflected in it"
ch.relic_look = "an old round silver mirror in a carved wooden frame"

# =====================================================================================================================
# General cards (reward pool) and support cards 5-8.
# =====================================================================================================================
B.use("ilvane")
B.spell("lightning_lance", "Lightning Lance", 2, "fast", "Deal 3 to an enemy.", [dmg("chosen", 3)], "common",
        "a spear of lightning hurled from a storm cloud", target="enemy_unit", general=True)
B.unit("thunder_squire", "Thunder Squire", 2, 2, 3, [], "When you cast a spell: Grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "common", "a squire with a lightning-shaped sword", general=True,
       subtypes=["soldier"])
B.use("selka")
B.unit("dusk_owl", "Dusk Owl", 2, 2, 2, ["elusive"], "When summoned: Draw 1 if you have a Celestial.",
       [ab("on_summon", draw(1), cond=cmp({"subtype_count": CEL}, ">=", 1))], "common",
       "an owl with stars in its feathers", general=True, subtypes=["beast"])
B.unit("star_calf", "Star Calf", 3, 3, 3, [CN], "", [], "common", "a calf made of soft starlight", general=True,
       subtypes=[CEL])
B.use("teodric")
B.spell("reprimand", "Reprimand", 2, "fast", "Grant an enemy -2|-0 this round. Draw 1.",
        [temp("chosen", -2, 0), draw(1)], "common", "a monk raising a finger at a towering brute", target="enemy_unit",
        general=True)
B.unit("quiet_brother", "Quiet Brother", 2, 1, 4, ["spellshield"], "", [], "common",
       "a silent monk with his hands folded in his sleeves", general=True, subtypes=["monk"])

B.use("ilvane")
B.unit("storm_crow", "Storm Crow", 2, 2, 1, ["elusive"], "When summoned: Create a Storm Spark in hand.",
       [ab("on_summon", create(X + "storm_spark"))], "common", "a black crow with lightning in its wings", support=True,
       subtypes=["beast"])
B.spell("crackle", "Crackle", 1, "burst", "Deal 1 to an enemy. Draw 1 if you cast 2 or more spells this round.",
        [dmg("chosen", 1), when(draw(1), cmp(ROUND, ">=", 2))], "common", "sparks dancing over a puddle",
        target="enemy_unit", support=True)
B.unit("thunder_priest", "Thunder Priest", 4, 3, 5, [], "When summoned: Gain 2 spell mana. Create a Storm Spark.",
       [ab("on_summon", op("gain_spell_mana", amount=2), create(X + "storm_spark"))], "rare",
       "a priest holding a staff topped with a lightning rod", support=True, subtypes=["mage"])
B.spell("downpour", "Downpour", 3, "slow", "Grant all allies +1|+0 this round.", storm([temp("all_allies", 1, 0)]),
        "rare", "heavy rain pouring over a line of warriors", kw=[ST], support=True)
B.use("selka")
B.unit("comet_rider", "Comet Rider", 2, 2, 2, [], "When summoned: Conjure a Celestial.",
       [ab("on_summon", conjure_cel())], "common", "a rider on the back of a small glowing comet", support=True)
B.spell("starfall_blessing", "Starfall Blessing", 2, "burst", "Grant a Celestial ally +2|+2.",
        [perm("chosen", 2, 2)], "common", "starlight pouring down onto a glowing beast", target="ally_unit",
        support=True)
B.unit("great_bear_of_stars", "Great Bear of Stars", 7, 7, 7, [CN], "When summoned: Grant your other allies +1|+1.",
       [ab("on_summon", perm("other_allies", 1, 1))], "rare", "a vast bear made of stars rising from the horizon",
       support=True, subtypes=[CEL])
B.spell("weave_the_sky", "Weave the Sky", 5, "slow", "Conjure 2 Celestials. They cost 2 less.",
        [conjure_cel(), conjure_cel(), cheaper_cel(2)], "rare", "a loom weaving the whole night sky",
        support=True)
B.use("teodric")
B.unit("mirror_initiate", "Mirror Initiate", 2, 2, 3, [RB], "", [], "common",
       "an initiate holding up a cracked mirror", support=True, subtypes=["monk"])
B.spell("silver_word", "Silver Word", 1, "burst", "Grant an ally Spellshield this round. Draw 1.",
        [grant("chosen", "spellshield", "round"), draw(1)], "common", "a single silver word glowing in the air",
        target="ally_unit", support=True)
B.unit("abbot_of_echoes", "Abbot of Echoes", 5, 4, 5, [RB], "When you cast a spell: Grant me +1|+1.",
       [ab("spell_cast", perm("self", 1, 1))], "rare", "an abbot whose voice echoes from many mirrors",
       support=True, subtypes=["monk"])
B.spell("judgement_returned", "Judgement Returned", 5, "slow", "Deal 4 to an enemy. Grant your allies with Rebuke "
        "Spellshield.", [dmg("chosen", 4), grant("all_allies", "spellshield", with_keyword=RB)], "rare",
        "a beam of judgement bouncing off a mirror onto a monster", target="enemy_unit", support=True)
