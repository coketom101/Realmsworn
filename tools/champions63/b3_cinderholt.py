"""Batch 2b of the 63 new champions: Cinderholt (Ignatia, Hadda, Caldera, Garn, Hulda). Every piece of each kit lives
in its champion's block below (see core.py). No new engine words: Siege spells (printed on the card, Thomas
2026-12-06 08:19), subtype_count, unequip and forge already exist."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b3")
X = "expansion1:"
CH = "Cinderholt"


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


def forge(t, n):
    return op("forge", target=t, amount=n)


def cheaper(cards, n):
    return op("reduce_cost", cards=cards, amount=n)


# =====================================================================================================================
# 14. Ignatia Cole, Pyre-Scribe (Cinderholt): Blaze, Siege burn spells that grow with every 3 spells cast this game.
# =====================================================================================================================
B.keyword("blaze", "Blaze", "My damage grows by 1 for every 3 spells you have cast this game.",
          glyph="a quill pen burning at the tip over an open book", look="embers", ai_value=0.6)
BZ = X + "blaze"
CAST = C("spells_cast")


def blz(n):
    """Blaze damage: n, plus 1 for every 3 spells cast this game."""
    return {"add": [n, {"div": [CAST, 3]}]}


ch = B.champion("ignatia", "Ignatia Cole, Pyre-Scribe", "Pyre-Scribe", CH, "the Burning Library",
                "Ignatia writes her spells in ink that burns. Every page she reads aloud catches fire, and every fire "
                "she starts makes the next page hotter. The library behind her has been burning for years.",
                "control", ["spells", "removal"], "intermediate", ["spells", "removal"], "mage", "flame")
B.form("ignatia", "Ignatia Cole", 3, 2, 4, [BZ],
       "Round End: If you cast 2 or more spells this round, create a Cinder Script in hand. Level up: Cast 6 spells.",
       [re_(create(X + "cinder_script"), cond=cmp(C("spells_cast_round"), ">=", 2))],
       "a young scribe with soot on her cheeks and a burning quill, reading aloud from a smouldering book",
       level_up=lu("spells_cast", 6, "ignatia_2"))
B.form("ignatia_2", "Ignatia, Ink of Embers", 3, 3, 5, [BZ],
       "Round End: If you cast a spell this round, create a Cinder Script. When you cast a spell: Your hand's spells "
       "cost 1 less (once a round). Level up: Cast 15 spells.",
       [re_(create(X + "cinder_script"), cond=cmp(C("spells_cast_round"), ">=", 1)),
        ab("spell_cast", cheaper("hand_spells", 1), per_round=1)],
       "the scribe with pages of burning script swirling around her",
       level_up=lu("spells_cast", 15, "ignatia_3"))
B.form("ignatia_3", "Ignatia, the Last Page", 3, 5, 6, [BZ, "spellshield"],
       "Round End: Create a Cinder Script. When you cast a spell: Your hand's spells cost 1 less (once a round). "
       "Round Start: Once a game, create The Last Page.",
       [re_(create(X + "cinder_script")), ab("spell_cast", cheaper("hand_spells", 1), per_round=1),
        rs(create(X + "the_last_page"), per_game=1)],
       "the scribe standing in a burning library, a single glowing page lifting from her hands")
B.spell("cinder_script", "Cinder Script", 1, "burst",
        "Deal 1 to an enemy or the enemy Nexus, plus 1 for every 3 spells you have cast.",
        [dmg("chosen", blz(1))], "common", "a scrap of paper burning with glowing letters", target="enemy_unit",
        kw=["siege", BZ], token=True)
B.spell("the_last_page", "The Last Page", 4, "slow",
        "Deal damage equal to the spells you have cast this game to an enemy or the enemy Nexus.",
        [dmg("chosen", CAST)], "epic", "a single page burning white-hot in an empty library", target="enemy_unit",
        kw=["siege"], token=True)
B.spell("ember_line", "Ember Line", 1, "burst", "Deal 1 to an enemy or the enemy Nexus, plus 1 for every 3 spells you have cast.",
        [dmg("chosen", blz(1))], "common", "a single line of fiery writing across the air", target="enemy_unit",
        kw=["siege", BZ])
B.spell("searing_sentence", "Searing Sentence", 3, "fast",
        "Deal 3 to an enemy or the enemy Nexus, plus 1 for every 3 spells you have cast.",
        [dmg("chosen", blz(3))], "common", "a sentence of burning letters striking a knight", target="enemy_unit",
        kw=["siege", BZ])
B.spell("pyre_verse", "Pyre Verse", 2, "slow", "Deal 2 to all enemies. Draw 1.",
        [dmg("all_enemies", 2), draw(1)], "rare", "a ring of fire rising from an open book on the floor")
B.unit("ash_page", "Ash Page", 1, 1, 2, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "an apprentice scribe carrying a stack of singed books",
       subtypes=["mage"])
B.unit("library_warden", "Library Warden", 3, 2, 5, [], "When summoned: Create a Cinder Script in hand.",
       [ab("on_summon", create(X + "cinder_script"))], "common", "a warden in a scorched robe guarding a book vault",
       subtypes=["mage"])
B.unit("burning_scholar", "Burning Scholar", 4, 3, 4, [BZ], "When you cast a spell: Deal 1 to the strongest enemy.",
       [ab("spell_cast", dmg("strongest_enemy", 1))], "rare", "a scholar whose hair and beard are made of fire",
       subtypes=["mage"])
B.spell("index_of_flames", "Index of Flames", 2, "burst", "Draw 2.",
        [draw(2)], "common",
        "a card index whose drawers glow with fire")
B.spell("burn_the_library", "Burn the Library", 6, "slow",
        "Deal 4 to every enemy, plus 1 for every 3 spells you have cast.",
        [dmg("all_enemies", blz(4))], "epic", "a vast library collapsing in flames", kw=[BZ])
B.champion_spell("pyre_scribes_quill", "Pyre-Scribe's Quill", 3, "fast",
                 "Deal 3 to an enemy or the enemy Nexus. Create a Cinder Script in hand.",
                 [dmg("chosen", 3), create(X + "cinder_script")],
                 "the scribe's quill writing a burning word in the air", target="enemy_unit", kw=["siege"])
B.unit("ink_imp", "Ink Imp", 1, 2, 1, [], "When you cast a spell: Grant me +1|+1 (once a round).",
       [ab("spell_cast", perm("self", 1, 1), per_round=1)], "common", "a tiny imp made of burning ink", support=True,
       subtypes=["elemental"])
B.spell("scorch_note", "Scorch Note", 1, "burst", "Deal 2 to an enemy. Draw 1 if it dies.",
        [dmg("chosen", 2), when(draw(1), cmp({"stat": "health", "of": "chosen"}, "<=", 0))], "common",
        "a note scribbled in fire pinned to a door", target="enemy_unit", support=True)
B.unit("candle_keeper", "Candle Keeper", 3, 2, 4, [], "When summoned: Reduce the cost of your hand's spells by 1.",
       [ab("on_summon", cheaper("hand_spells", 1))], "rare", "an old keeper lighting candles in a library", support=True,
       subtypes=["mage"])
B.spell("bonfire_of_pages", "Bonfire of Pages", 4, "slow", "Deal 4 to an enemy or the enemy Nexus. Deal 1 to all other enemies.",
        [dmg("chosen", 4), dmg("all_enemies", 1)], "rare", "a bonfire of torn pages blazing in a courtyard",
        target="enemy_unit", kw=["siege"], support=True)
ch.deck = {X + "ignatia": 2, X + "pyre_scribes_quill": 2, X + "ember_line": 2, X + "searing_sentence": 2,
           X + "pyre_verse": 2, X + "ash_page": 2, X + "library_warden": 2, X + "index_of_flames": 2,
           X + "ink_imp": 2, X + "scorch_note": 2}
ch.reward_cards = [X + "burning_scholar", X + "burn_the_library", X + "bonfire_of_pages"]
ch.stars = {
    1: S("Kindling", "Game Start: Add 2 spells cast toward my level-up. Create a Cinder Script in hand.",
         gs(ctr("spells_cast", 2), create(X + "cinder_script"))),
    2: S("Scribe's Desk", "Game Start: Gain 1 mana gem and create an Ember Line in hand.",
         gs(gem(), create(X + "ember_line"))),
    3: S("Inferno Notes", "Game Start: Add 3 spells cast toward my level-up. Create 2 Cinder Scripts in hand.",
         gs(ctr("spells_cast", 3), create(X + "cinder_script", 2))),
    4: S("Burning Margins", "When you cast your second spell each round, deal 1 to all enemies.",
         ab("spell_cast", dmg("all_enemies", 1), cond=cmp(C("spells_cast_round"), "==", 2))),
    5: S("Scribes of the Pyre", "Your Mage allies get +1|+0 when you cast a spell.",
         ab("spell_cast", perm("all_allies", 1, 0, with_subtype="mage"))),
    6: S("Everything Burns", "Round End: Deal 1 to all enemies for every 2 spells you cast this round.",
         re_(dmg("all_enemies", {"div": [C("spells_cast_round"), 2]}), cond=cmp(C("spells_cast_round"), ">=", 2))),
}
ch.sig = ("Burning Quill", 1, 1, ["spellshield"])
ch.relic = ("Unburnt Codex", "When you cast your third spell each round, create a Cinder Script in hand.",
            [ab("spell_cast", create(X + "cinder_script"), cond=cmp(C("spells_cast_round"), "==", 3))])
ch.mark3 = ("Mark of the Burning Library", "Every book she reads is the last copy.",
            "When you cast a spell that costs 3 or more, grant your champions +1|+0.",
            [ab("spell_cast", perm("ally_champions", 1, 0), cond=cmp({"event_cost": True}, ">=", 3))])
ch.mark6 = ("Mark of the Final Chapter", "The last chapter is always the hottest.",
            "Round Start: Reduce the cost of your hand's spells by 1 and grant your champions +1|+0.",
            [rs(cheaper("hand_spells", 1), perm("ally_champions", 1, 0))])
ch.item = dict(slug="ember_inkwell", name="Ember Inkwell", rarity="rare", slots=["unit"],
               text="When summoned: Create a Cinder Script in hand.", look="a glass inkwell full of glowing orange ink",
               arch="spells", abilities=[ab("on_summon", create(X + "cinder_script"))])
ch.level_items = [(X + "ember_line", "base:item_insight_rune", "Your Ember Lines start with Insight Rune"),
                  (X + "ash_page", "base:item_whetstone", "Your Ash Pages start with Whetstone (+2|+0)"),
                  (X + "searing_sentence", "base:item_thrift_rune", "Your Searing Sentences start with Thrift Rune (cost 1 less)"),
                  (X + "library_warden", "base:item_padded_vest", "Your Library Wardens start with Padded Vest (+0|+3)"),
                  (X + "pyre_verse", "base:item_thrift_rune", "Your Pyre Verses start with Thrift Rune (cost 1 less)")]
ch.story = [("The Damp Library", "A library in {adventure} will not burn, and Ignatia takes that personally.",
             "The books were soaked in river water. She dried them one page at a time, then read them aloud."),
            ("The Ink Thief", "Someone in {adventure} has stolen her burning ink.",
             "The thief tried to write with it. Ignatia found him by the smoke."),
            ("The Fireproof Scribe", "A rival scribe in {adventure} writes in ink that cannot burn.",
             "Ignatia read his pages aloud anyway. They burned beautifully."),
            ("The Last Page", "The last page of the oldest book in Cinderholt is kept in {adventure}.",
             "Ignatia read it once. The whole sky over Cinderholt glowed for a night.")]
ch.look = ("a young scribe woman with soot on her cheeks, ink-stained fingers and a burning quill, in a scorched robe",
           "a vast library on fire, burning pages drifting through the air")
ch.final_look = "the scribe standing in a burning library, a single glowing page lifting from her hands"
ch.star_motif = "a burning quill over an open book"
ch.relic_look = "a thick leather codex with a burning clasp that does not burn"

# =====================================================================================================================
# 15. Kilnmother Hadda (Cinderholt): Kiln, clay golems grow with every other Construct; Hadda bakes the units in hand.
# =====================================================================================================================
GOLEMS = {"subtype_count": "construct"}
B.keyword("kiln", "Kiln", "When summoned: Grant me +1|+1 for each other Construct you have.",
          [ab("on_summon", perm("self", {"sub": [GOLEMS, 1]}, {"sub": [GOLEMS, 1]}))],
          glyph="a brick kiln with a small clay figure glowing inside", look="stone", ai_value=0.8)
KI = X + "kiln"
ch = B.champion("hadda", "Kilnmother Hadda", "Kilnmother", CH, "the Red Clay Kilns",
                "Hadda shapes golems from the red clay of Cinderholt and bakes them in her kilns until they wake. "
                "Each golem she makes is a little bigger than the last, because the others help.",
                "midrange", ["swarm", "growth"], "beginner", ["swarm", "empower"], "construct", "anvil")
B.form("hadda", "Kilnmother Hadda", 4, 3, 5, [],
       "Round Start: Grant the units in your hand +1|+1. When you summon a Construct, add 1 Golem. Level up: 4 Golems.",
       [rs(op("buff_hand", cards="hand_units", power=1, health=1)),
        ab("ally_summoned", ctr("golems"), cond=cond("event_card_subtype", subtype="construct"))],
       "a broad old potter woman with clay up to her elbows, a small golem at her feet",
       level_up=lu("golems", 4, "hadda_2"))
B.form("hadda_2", "Hadda, Mother of Clay", 4, 4, 6, [],
       "Round Start: Grant the units in your hand +1|+1. When you summon a Construct, add 1 Golem and grant it "
       "+1|+0. Level up: 10 Golems.",
       [rs(op("buff_hand", cards="hand_units", power=1, health=1)),
        ab("ally_summoned", ctr("golems"), perm("event_unit", 1, 0), cond=cond("event_card_subtype", subtype="construct"))],
       "the potter opening a glowing kiln door as clay golems climb out",
       level_up=lu("golems", 10, "hadda_3"))
B.form("hadda_3", "Hadda, the Great Kiln", 4, 6, 8, [],
       "Round Start: Grant the units in your hand +2|+2. When you summon a Construct, grant all your Constructs +1|+1.",
       [rs(op("buff_hand", cards="hand_units", power=2, health=2)),
        ab("ally_summoned", perm("all_allies", 1, 1, with_subtype="construct"),
           cond=cond("event_card_subtype", subtype="construct"))],
       "the potter riding the shoulder of a huge clay golem glowing with kiln fire")
B.unit("clay_golem", "Clay Golem", 2, 2, 2, [KI], "", [], "common", "a small red clay golem with glowing eyes",
       subtypes=["construct"])
B.unit("brick_golem", "Brick Golem", 3, 3, 3, [KI], "", [], "common", "a square golem made of baked bricks",
       subtypes=["construct"])
B.unit("kiln_golem", "Kiln Golem", 5, 4, 5, [KI], "When summoned: Summon a Clay Golem.",
       [ab("on_summon", summon(X + "clay_golem"))], "rare", "a golem with an open kiln glowing in its chest",
       subtypes=["construct"])
B.unit("terracotta_giant", "Terracotta Giant", 7, 6, 7, [KI, "overwhelm"], "", [], "epic",
       "a towering terracotta golem with cracks of fire across its body", subtypes=["construct"])
B.unit("kiln_apprentice", "Kiln Apprentice", 1, 1, 2, [], "When summoned: Grant the units in your hand +1|+0.",
       [ab("on_summon", op("buff_hand", cards="hand_units", power=1, health=0))], "common",
       "a child shaping a lumpy clay figure at a wheel")
B.spell("fire_the_kiln", "Fire the Kiln", 2, "slow", "Grant the units in your hand +1|+1. Draw 1.",
        [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)], "common",
        "a kiln roaring with fire as its door is slammed shut")
B.spell("glaze", "Glaze", 1, "burst", "Grant an ally +1|+2. If it is a Construct, also Tough.",
        [perm("chosen", 1, 2), grant("chosen", "tough", with_subtype="construct")], "common",
        "a golem being painted with a shining red glaze", target="ally_unit")
B.spell("golem_army", "Golem Army", 5, "slow", "Summon 2 Clay Golems.", [summon(X + "clay_golem", 2)], "rare",
        "a line of clay golems marching out of a row of kilns")
B.landmark("great_kiln", "The Great Kiln", 3, "Round Start: Grant the units in your hand +1|+1.",
           [rs(op("buff_hand", cards="hand_units", power=1, health=1))], "rare",
           "a huge brick kiln glowing in a potters' yard at night")
B.champion_spell("kilnmothers_call", "Kilnmother's Call", 4, "slow", "Summon a Clay Golem and a Brick Golem.",
                 [summon(X + "clay_golem"), summon(X + "brick_golem")],
                 "the potter raising her clay-covered hands as two golems rise from the ground")
B.unit("pot_shard_sprite", "Pot-Shard Sprite", 1, 1, 1, [KI], "", [], "common",
       "a tiny golem made of broken pot shards", support=True, subtypes=["construct"])
B.spell("wet_clay", "Wet Clay", 1, "burst", "Grant an ally +2|+2 this round. Draw 1 if it is a Construct.",
        [temp("chosen", 2, 2), when(draw(1), cmp(GOLEMS, ">=", 1))], "common", "hands pressing wet red clay",
        target="ally_unit", support=True)
B.unit("kiln_tender", "Kiln Tender", 3, 2, 4, [], "When summoned: Summon a Clay Golem.",
       [ab("on_summon", summon(X + "clay_golem"))], "rare", "a tender stoking a kiln with a long iron poker",
       support=True)
B.spell("firing_day", "Firing Day", 3, "slow", "Grant all Constructs +2|+1.",
        [perm("all_allies", 2, 1, with_subtype="construct")], "rare", "potters cheering as a kiln opens on a row of golems",
        support=True)
ch.deck = {X + "hadda": 2, X + "kilnmothers_call": 2, X + "clay_golem": 2, X + "brick_golem": 2,
           X + "kiln_golem": 2, X + "kiln_apprentice": 2, X + "fire_the_kiln": 2, X + "glaze": 2,
           X + "pot_shard_sprite": 2, X + "kiln_tender": 2}
ch.reward_cards = [X + "terracotta_giant", X + "golem_army", X + "great_kiln"]
ch.stars = {
    1: S("Fresh Clay", "Game Start: Add 1 Golem and create a Clay Golem in hand.",
         gs(ctr("golems", 1), create(X + "clay_golem"))),
    2: S("Potter's Wheel", "Game Start: Gain 1 mana gem and create a Glaze in hand.",
         gs(gem(), create(X + "glaze"))),
    3: S("Kiln Fire", "Game Start: Add 2 Golems and create a Clay Golem and a Brick Golem in hand.",
         gs(ctr("golems", 2), create(X + "clay_golem"), create(X + "brick_golem"))),
    4: S("Baked Hard", "When you summon a Construct, grant it Tough.",
         ab("ally_summoned", grant("event_unit", "tough"), cond=cond("event_card_subtype", subtype="construct"))),
    5: S("Clay Kin", "Your Construct allies have Kiln.",
         ab("ally_summoned", grant("event_unit", KI), cond=cond("event_card_subtype", subtype="construct"))),
    6: S("A Kiln for Every Golem", "Round Start: Grant all your Constructs +1|+1 for each Construct you have, up to +3|+3.",
         rs(perm("all_allies", {"min": [GOLEMS, 3]}, {"min": [GOLEMS, 3]}, with_subtype="construct"))),
}
ch.sig = ("Kilnmother's Apron", 1, 2, ["tough"])
ch.relic = ("Red Clay Pot", "When you summon a Construct, grant the units in your hand +1|+0.",
            [ab("ally_summoned", op("buff_hand", cards="hand_units", power=1, health=0),
                cond=cond("event_card_subtype", subtype="construct"))])
ch.mark3 = ("Mark of the Potter", "Every golem starts as a lump of clay.",
            "When you draw a Construct, grant it +2|+1.",
            [{'trigger': 'card_drawn', 'effects': [{'op': 'buff_hand', 'cards': 'newest_hand_card', 'power': 2, 'health': 1}], 'conditions': [{'type': 'event_card_subtype', 'subtype': 'construct'}]}])
ch.mark6 = ("Mark of the Great Kiln", "The great kiln never cools.",
            "When you summon a Construct, summon a Clay Golem (once a round).",
            [ab("ally_summoned", summon(X + "clay_golem"), cond=cond("event_card_subtype", subtype="construct"), per_round=1)])
ch.item = dict(slug="kiln_brick", name="Kiln Brick", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Grant the units in your hand +1|+0.", look="a hot red kiln brick glowing at the edges",
               arch="empower", power=1, health=1,
               abilities=[ab("on_summon", op("buff_hand", cards="hand_units", power=1, health=0))])
ch.level_items = [(X + "clay_golem", "base:item_padded_vest", "Your Clay Golems start with Padded Vest (+0|+3)"),
                  (X + "glaze", "base:item_thrift_rune", "Your Glazes start with Thrift Rune (cost 1 less)"),
                  (X + "brick_golem", "base:item_whetstone", "Your Brick Golems start with Whetstone (+2|+0)"),
                  (X + "fire_the_kiln", "base:item_thrift_rune", "Your Fire the Kilns start with Thrift Rune (cost 1 less)"),
                  (X + "kiln_golem", "base:item_giants_pulse", "Your Kiln Golems start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Cracked Clay", "Golems in {adventure} are cracking before they wake. Hadda goes to see why.",
             "The clay pit was poisoned. Hadda dug a new one and the golems woke strong."),
            ("The Runaway Golem", "One of Hadda's golems has wandered off to {adventure}.",
             "It had gone to find more clay to make friends. Hadda brought them all home."),
            ("The Cold Kiln", "The great kiln of {adventure} has gone cold for the first time in a century.",
             "Hadda lit it with her own hands, and it has not gone out since."),
            ("The Great Kiln", "Cinderholt needs an army, and the only kiln big enough is in {adventure}.",
             "Hadda baked a hundred golems in one night. Each was bigger than the last.")]
ch.look = ("a broad old potter woman with clay up to her elbows, a leather apron and kind fierce eyes",
           "a potters' yard full of glowing brick kilns and clay golems at night")
ch.final_look = "the potter riding the shoulder of a huge clay golem glowing with kiln fire"
ch.star_motif = "a brick kiln with a small clay figure inside"
ch.relic_look = "a round red clay pot glowing from the inside"

# =====================================================================================================================
# 16. Mother Caldera (Cinderholt): Fireproof, a growing Round End eruption hurts every unit without Fireproof.
# =====================================================================================================================
B.keyword("fireproof", "Fireproof", "Eruptions don't hurt me.", glyph="a shield of black obsidian with flames sliding off it",
          look="heat", ai_value=0.6)
FP = X + "fireproof"
ERUPT = C("eruption")


def erupt(cap):
    """Erupt: the eruption grows by 1 (up to cap) and hits every unit without Fireproof, both sides."""
    return [ctr("eruption"), dmg("all_units", {"min": [ERUPT, cap]}, without_keyword=FP)]


ch = B.champion("caldera", "Mother Caldera", "Caldera", CH, "the Smoking Mountain",
                "Caldera lives in the crater of a mountain that never stops smoking. She speaks for it, and when it is "
                "angry the ground opens. Her people walk through the fire unhurt. Nobody else does.",
                "control", ["removal", "defence"], "expert", ["removal"], "elemental", "flame")
B.form("caldera", "Mother Caldera", 5, 3, 7, [FP],
       "Round End: Erupt: deal 1 to every unit without Fireproof, more each round, up to 2. Level up: Erupt 3 times.",
       [re_(*erupt(2))],
       "an old woman with skin like cooling lava and hair of smoke, standing at the edge of a crater",
       level_up=lu("eruption", 3, "caldera_2"))
B.form("caldera_2", "Caldera, the Mountain's Voice", 5, 4, 8, [FP],
       "Round End: Erupt: deal 1 to every unit without Fireproof, more each round, up to 3. Grant your Fireproof "
       "allies +1|+0. Level up: Erupt 6 times.",
       [re_(*erupt(3)), re_(perm("all_allies", 1, 0, with_keyword=FP))],
       "the old woman raising her arms as the crater behind her glows and smokes",
       level_up=lu("eruption", 6, "caldera_3"))
B.form("caldera_3", "Caldera, Heart of the Mountain", 5, 6, 10, [FP],
       "Round End: Erupt: deal 1 to every unit without Fireproof, more each round, up to 4. Grant your Fireproof "
       "allies +1|+1.",
       [re_(*erupt(4)), re_(perm("all_allies", 1, 1, with_keyword=FP))],
       "the old woman made of living lava rising from an erupting volcano")
B.unit("ash_walker", "Ash Walker", 1, 1, 3, [FP], "", [], "common", "a hooded pilgrim walking barefoot over hot ash",
       subtypes=["elemental"])
B.unit("lava_hound", "Lava Hound", 2, 3, 2, [FP], "", [], "common", "a hound with a body of cracked cooling lava",
       subtypes=["beast"])
B.unit("cinder_priest", "Cinder Priest", 3, 2, 4, [FP], "When summoned: Grant your other allies Fireproof this round.",
       [ab("on_summon", grant("other_allies", FP, "round"))], "rare", "a priest in an obsidian mask swinging a censer of embers")
B.unit("magma_brute", "Magma Brute", 5, 5, 6, [FP], "When summoned: Deal 1 to every unit without Fireproof.",
       [ab("on_summon", dmg("all_units", 1, without_keyword=FP))], "rare", "a hulking brute of magma and black rock",
       subtypes=["elemental"])
B.spell("rain_of_ash", "Rain of Ash", 3, "slow", "Deal 2 to every unit without Fireproof.",
        [dmg("all_units", 2, without_keyword=FP)], "common", "a grey rain of burning ash falling on a battlefield")
B.spell("obsidian_skin", "Obsidian Skin", 1, "burst", "Grant an ally Fireproof and +0|+2.",
        [grant("chosen", FP), perm("chosen", 0, 2)], "common", "a warrior's skin turning to black glass",
        target="ally_unit")
B.spell("fissure", "Fissure", 2, "fast", "Deal 3 to an enemy without Fireproof.",
        [dmg("chosen", 3)], "common", "the ground cracking open under a soldier's feet, fire below", target="enemy_unit")
B.landmark("smoking_vent", "Smoking Vent", 2, "Round End: Deal 1 to every enemy without Fireproof.",
           [re_(dmg("all_enemies", 1, without_keyword=FP))], "rare", "a hissing vent of smoke in black volcanic rock")
B.unit("mountain_wrath", "Mountain's Wrath", 7, 7, 7, [FP, "overwhelm"],
       "When summoned: Deal 2 to every unit without Fireproof.",
       [ab("on_summon", dmg("all_units", 2, without_keyword=FP))], "epic", "a giant of molten rock climbing out of a volcano",
       subtypes=["elemental"])
B.champion_spell("calderas_eruption", "Caldera's Eruption", 4, "slow",
                 "Grant all allies Fireproof this round. Deal 2 to every unit without Fireproof.",
                 [grant("all_allies", FP, "round"), dmg("all_units", 2, without_keyword=FP)],
                 "a volcano erupting behind the old woman as her people stand unharmed in the fire")
B.unit("ember_child", "Ember Child", 1, 2, 2, [FP], "", [], "common", "a laughing child made of glowing embers",
       support=True, subtypes=["elemental"])
B.spell("cooling_crust", "Cooling Crust", 2, "burst", "Grant an ally +1|+3 and Fireproof.",
        [perm("chosen", 1, 3), grant("chosen", FP)], "common", "lava cooling into a black crust over a warrior's armour",
        target="ally_unit", support=True)
B.unit("crater_guard", "Crater Guard", 4, 3, 6, [FP, "tough"], "", [], "rare", "a guard in obsidian plate at a crater's edge",
       support=True)
B.spell("pyroclast", "Pyroclast", 5, "slow", "Deal 3 to every unit without Fireproof.",
        [dmg("all_units", 3, without_keyword=FP)], "epic", "a cloud of fire and rock rolling down a mountain",
        support=True)
ch.deck = {X + "caldera": 2, X + "calderas_eruption": 2, X + "ash_walker": 2, X + "lava_hound": 2,
           X + "cinder_priest": 2, X + "magma_brute": 2, X + "obsidian_skin": 2, X + "fissure": 2,
           X + "ember_child": 2, X + "cooling_crust": 2}
ch.reward_cards = [X + "rain_of_ash", X + "smoking_vent", X + "mountain_wrath"]
ch.stars = {
    1: S("Rumbling", "Game Start: Add 1 eruption. Round Start: Grant your weakest ally Fireproof.",
         gs(ctr("eruption", 1)), rs(grant("weakest_ally", FP))),
    2: S("Volcanic Soil", "Game Start: Gain 1 mana gem and create an Obsidian Skin in hand.",
         gs(gem(), create(X + "obsidian_skin"))),
    3: S("Restless Mountain", "Game Start: Add 2 eruptions. Round Start: Grant your two weakest allies Fireproof.",
         gs(ctr("eruption", 2)), rs(grant("weakest_ally", FP), grant("weakest_other_ally", FP))),
    4: S("Children of the Mountain", "When you summon an ally, grant it Fireproof.",
         ab("ally_summoned", grant("event_unit", FP))),
    5: S("Elemental Kin", "Your Elemental allies get +1|+1 when summoned.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_subtype", subtype="elemental"))),
    6: S("The Mountain Wakes", "Round End: Deal 2 more to every enemy without Fireproof.",
         re_(dmg("all_enemies", 2, without_keyword=FP))),
}
ch.sig = ("Obsidian Mantle", 1, 3, ["tough"])
ch.relic = ("Heart of Obsidian", "Round Start: Grant your champions Fireproof and +0|+1.",
            [rs(grant("ally_champions", FP), perm("ally_champions", 0, 1))])
ch.mark3 = ("Mark of the Ash Walkers", "They walk through fire because they were born in it.",
            "When you summon an ally with Fireproof, grant it +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_unit_has_keyword", keyword=FP))])
ch.mark6 = ("Mark of the Smoking Mountain", "The mountain is never quiet for long.",
            "Round Start: Deal 1 to every enemy without Fireproof.",
            [rs(dmg("all_enemies", 1, without_keyword=FP))])
ch.item = dict(slug="obsidian_charm", name="Obsidian Charm", rarity="rare", slots=["unit"],
               text="+0|+2. When summoned: Grant me Fireproof.", look="a sharp black obsidian charm on a red cord",
               arch="bulwark", health=2, abilities=[ab("on_summon", grant("self", FP))])
ch.level_items = [(X + "ash_walker", "base:item_padded_vest", "Your Ash Walkers start with Padded Vest (+0|+3)"),
                  (X + "obsidian_skin", "base:item_thrift_rune", "Your Obsidian Skins start with Thrift Rune (cost 1 less)"),
                  (X + "lava_hound", "base:item_whetstone", "Your Lava Hounds start with Whetstone (+2|+0)"),
                  (X + "fissure", "base:item_thrift_rune", "Your Fissures start with Thrift Rune (cost 1 less)"),
                  (X + "magma_brute", "base:item_giants_pulse", "Your Magma Brutes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Silent Mountain", "The mountain at {adventure} has stopped smoking. Caldera fears what that means.",
             "Something had sealed the crater. Caldera opened it, and the mountain breathed again."),
            ("Fire Thieves", "Raiders in {adventure} are stealing the mountain's fire in iron jars.",
             "Caldera let them keep one jar. It is still burning their camp."),
            ("The Cold Lake", "A lake in {adventure} is creeping toward the mountain, cooling everything it touches.",
             "The lake boiled away in one night. The mountain was very pleased."),
            ("The Great Eruption", "The mountain is ready to wake fully in {adventure}.",
             "Caldera spoke for it one last time. The new land it made is still warm under your feet.")]
ch.look = ("an old woman with skin like cooling lava, hair of grey smoke and glowing orange eyes",
           "the smoking crater of a volcano at night, rivers of lava below")
ch.final_look = "the old woman made of living lava rising from an erupting volcano"
ch.star_motif = "a volcano with three plumes of smoke"
ch.relic_look = "a heart-shaped lump of black obsidian with fire glowing inside"

# =====================================================================================================================
# 17. Garn Sootbeard, Quenchmaster (Cinderholt): Quenchfire, destroy an ally's equipment to hurl its strength at an
#     enemy and draw; every quench makes the next forge hotter.
# =====================================================================================================================
B.keyword("quenchfire", "Quenchfire", "My Quench clause has an ally strike an enemy with its Power, then destroys its equipment.",
          glyph="a red-hot sword plunged into a bucket of hissing water", look="sparks", ai_value=0.4)
QF = X + "quenchfire"
QUENCHES = C("quenches")


def quench(extra=0):
    """Quench: the equipped ally strikes an enemy for its Power, its equipment is destroyed, draw 1."""
    amt = {"stat": "power", "of": "chosen"} if not extra else {"add": [{"stat": "power", "of": "chosen"}, extra]}
    return [dmg("chosen2", amt), op("unequip", target="chosen", into="destroy"), draw(1), ctr("quenches")]


ch = B.champion("garn", "Garn Sootbeard, Quenchmaster", "Quenchmaster", CH, "the Hissing Forge",
                "Garn says a blade is never finished until it has been quenched, and a blade quenched in battle is "
                "finished for good. He breaks his own work on purpose, and every piece he breaks teaches him how to "
                "make the next one hotter.",
                "tempo", ["equipment", "removal"], "expert", ["equipment", "empower"], "smith", "anvil")
B.form("garn", "Garn Sootbeard", 3, 3, 4, [QF],
       "When you equip an ally: Forge it by 1, plus 1 for every 2 quenches. Level up: Quench 3 times.",
       [ab("ally_equipped", forge("event_unit", {"add": [1, {"div": [QUENCHES, 2]}]}))],
       "a broad smith with a soot-black beard and a red-hot hammer, steam rising from a bucket at his feet",
       level_up=lu("quenches", 3, "garn_2"))
B.form("garn_2", "Garn, Master of the Quench", 3, 4, 5, [QF],
       "When you equip an ally: Forge it by 2, plus 1 for every 2 quenches. Round Start: Create a Rough Blade in "
       "hand. Level up: Quench 7 times.",
       [ab("ally_equipped", forge("event_unit", {"add": [2, {"div": [QUENCHES, 2]}]})), rs(create(X + "rough_blade"))],
       "the smith plunging a glowing sword into a trough of water in a burst of steam",
       level_up=lu("quenches", 7, "garn_3"))
B.form("garn_3", "Garn, the Last Quench", 3, 6, 6, [QF, "tough"],
       "When you equip an ally: Forge it by 2, plus 1 for each quench. Round Start: Create a Rough Blade in hand.",
       [ab("ally_equipped", forge("event_unit", {"add": [2, QUENCHES]})), rs(create(X + "rough_blade"))],
       "the smith in a storm of steam and sparks, a glowing great sword over his shoulder")
B.equipment("rough_blade", "Rough Blade", 1, 2, 0, [], "", [], "common", "a rough unfinished sword still glowing from the forge",
            token=True)
B.equipment("tempered_axe", "Tempered Axe", 2, 3, 2, [], "", [], "common", "a heavy axe with a blue tempered edge")
B.equipment("forge_hammer", "Forge Hammer", 3, 3, 2, [], "When equipped: Forge me by 1.",
            [ab("on_equip", forge("self", 1))], "rare", "a smith's hammer with a head of glowing red iron")
B.spell("quench", "Quench", 2, "fast",
        "Quench: An ally deals its Power to an enemy, then its equipment is destroyed. Draw 1.",
        quench(), "common", "a glowing blade thrust into water in a burst of steam",
        targets=["ally_unit", "enemy_unit"], kw=[QF])
B.spell("hiss_and_steam", "Hiss and Steam", 3, "fast",
        "Quench: An ally deals its Power +2 to an enemy, then its equipment is destroyed. Draw 1.",
        quench(2), "rare", "a cloud of hot steam blasting from a forge trough", targets=["ally_unit", "enemy_unit"],
        kw=[QF])
B.unit("bellows_boy", "Bellows Boy", 1, 1, 2, [], "When you equip an ally: Grant me +1|+1.",
       [ab("ally_equipped", perm("self", 1, 1))], "common", "a boy pumping big leather bellows at a forge",
       subtypes=["smith"])
B.unit("anvil_guard", "Anvil Guard", 2, 2, 3, [], "When summoned: Create a Rough Blade in hand.",
       [ab("on_summon", create(X + "rough_blade"))], "common", "a smith's guard carrying a small anvil like a shield",
       subtypes=["smith"])
B.unit("steam_smith", "Steam Smith", 3, 3, 3, [QF], "When summoned: Forge your strongest equipped ally by 2.",
       [ab("on_summon", forge("strongest_ally", 2))], "common", "a smith wreathed in steam holding tongs",
       subtypes=["smith"])
B.unit("quench_master_apprentice", "Quench Apprentice", 4, 4, 4, [QF], "When summoned: Create a Quench in hand.",
       [ab("on_summon", create(X + "quench"))], "rare", "a young smith lowering a red-hot blade into water",
       subtypes=["smith"])
B.spell("second_temper", "Second Temper", 1, "burst", "Forge an ally by 2.", [forge("chosen", 2)], "common",
        "a blade glowing again in the coals for a second temper", target="ally_unit")
B.champion_spell("sootbeards_quench", "Sootbeard's Quench", 3, "fast",
                 "Quench: An ally deals its Power to an enemy, then its equipment is destroyed. Draw 1. Create a Rough Blade in hand.",
                 quench() + [create(X + "rough_blade")],
                 "the smith hurling a white-hot blade that hisses through the air", targets=["ally_unit", "enemy_unit"])
B.unit("ash_scraper", "Ash Scraper", 1, 2, 1, [], "When summoned: Create a Rough Blade in hand.",
       [ab("on_summon", create(X + "rough_blade"))], "common", "a scrawny smith scraping ash out of a forge",
       support=True, subtypes=["smith"])
B.equipment("water_cured_spear", "Water-Cured Spear", 2, 2, 2, [], "When equipped: Draw 1.", [ab("on_equip", draw(1))],
            "common", "a spear with a dark water-cured iron head", support=True)
B.unit("hissing_forge_keeper", "Forge Keeper", 3, 3, 4, [], "When you equip an ally: Forge it by 1.",
       [ab("ally_equipped", forge("event_unit", 1))], "rare", "a keeper beside a huge forge trough full of steaming water",
       support=True, subtypes=["smith"])
B.spell("white_heat", "White Heat", 3, "slow", "Forge all equipped allies by 2.", [forge("all_equipped_allies", 2)], "rare",
        "a row of blades glowing white in a forge", support=True)
ch.deck = {X + "garn": 2, X + "sootbeards_quench": 2, X + "tempered_axe": 2, X + "quench": 2,
           X + "bellows_boy": 2, X + "anvil_guard": 2, X + "steam_smith": 2, X + "second_temper": 2,
           X + "ash_scraper": 2, X + "water_cured_spear": 2}
ch.reward_cards = [X + "forge_hammer", X + "hiss_and_steam", X + "quench_master_apprentice"]
ch.stars = {
    1: S("Hot Coals", "Game Start: Add 1 quench. Create a Rough Blade in hand.",
         gs(ctr("quenches", 1), create(X + "rough_blade"))),
    2: S("Smith's Stock", "Game Start: Gain 1 mana gem and create a Tempered Axe in hand.",
         gs(gem(), create(X + "tempered_axe"))),
    3: S("Seasoned Quench", "Game Start: Add 2 quenches. Create a Rough Blade and a Quench in hand.",
         gs(ctr("quenches", 2), create(X + "rough_blade"), create(X + "quench"))),
    4: S("Nothing Wasted", "When you Quench, Forge your strongest ally by 2.",
         ab("spell_cast", forge("strongest_ally", 2), cond=cond("any", conditions=[
             cond("event_card_is", card=X + c) for c in ["quench", "hiss_and_steam", "sootbeards_quench"]]))),
    5: S("Forge Brothers", "Your Smith allies get +1|+1 when you equip an ally.",
         ab("ally_equipped", perm("all_allies", 1, 1, with_subtype="smith"))),
    6: S("The Hottest Forge", "When you equip an ally, grant it Overwhelm and +2|+0.",
         ab("ally_equipped", grant("event_unit", "overwhelm"), perm("event_unit", 2, 0))),
}
ch.sig = ("Quenching Tongs", 2, 1, ["overwhelm"])
ch.relic = ("Hissing Trough", "When you equip an ally, grant it +1|+1.",
            [ab("ally_equipped", perm("event_unit", 1, 1))])
ch.mark3 = ("Mark of the Quench", "A blade is not finished until it hisses.",
            "Game Start: Create a Rough Blade in hand. It costs 1 less.",
            [gs(create(X + "rough_blade"), op("reduce_cost", cards="newest_hand_card", amount=1))])
ch.mark6 = ("Mark of the Last Quench", "Every broken blade makes the next one better.",
            "Round Start: Forge all equipped allies by 1 for every 2 quenches.",
            [rs(forge("all_equipped_allies", {"div": [QUENCHES, 2]}))])
ch.item = dict(slug="steaming_bucket", name="Steaming Bucket", rarity="rare", slots=["unit"],
               text="When summoned: Create a Rough Blade in hand.", look="a wooden bucket of steaming water with a blade in it",
               arch="equipment", abilities=[ab("on_summon", create(X + "rough_blade"))])
ch.level_items = [(X + "bellows_boy", "base:item_whetstone", "Your Bellows Boys start with Whetstone (+2|+0)"),
                  (X + "quench", "base:item_thrift_rune", "Your Quenches start with Thrift Rune (cost 1 less)"),
                  (X + "anvil_guard", "base:item_padded_vest", "Your Anvil Guards start with Padded Vest (+0|+3)"),
                  (X + "second_temper", "base:item_insight_rune", "Your Second Tempers start with Insight Rune"),
                  (X + "steam_smith", "base:item_giants_pulse", "Your Steam Smiths start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Unquenched Blade", "A blade in {adventure} glows red and will not cool.",
             "Garn quenched it in the river. The river hissed for a mile downstream."),
            ("The Rival Forge", "A forge in {adventure} claims its blades never break.",
             "Garn broke one on the first swing, then showed the smith how to make it better."),
            ("Dry Season", "There is no water left in {adventure} to quench a blade.",
             "Garn quenched his blades in the enemy's moat instead."),
            ("The Last Quench", "The greatest blade Garn ever made waits unfinished in {adventure}.",
             "He quenched it in battle, as he always said he would. It is finished now, and so is the war.")]
ch.look = ("a broad dwarf-like smith with a soot-black braided beard, leather apron and a red-hot hammer",
           "a forge full of steam and sparks with troughs of hissing water")
ch.final_look = "the smith in a storm of steam and sparks, a glowing great sword over his shoulder"
ch.star_motif = "a red-hot sword in a bucket of water"
ch.relic_look = "a long iron quenching trough full of steaming water"

# =====================================================================================================================
# 18. Smelter Hulda (Cinderholt): Smelt, spells that kill their target create an Ingot (equipment).
# =====================================================================================================================
B.keyword("smelt", "Smelt", "My Smelt clause creates an Ingot when this spell kills its target.",
          glyph="a glowing ingot poured from a crucible", look="gilded", ai_value=0.5)
SM = X + "smelt"
KILLED = cmp({"stat": "health", "of": "chosen"}, "<=", 0)
INGOT = X + "ingot"


def smelt():
    return when(op("sequence", effects=[create(INGOT), ctr("ingots")]), KILLED)


ch = B.champion("hulda", "Smelter Hulda", "Smelter", CH, "the Slag Pits",
                "Hulda melts down whatever falls in battle, armour, blades and all, and pours it into ingots for her "
                "own side. Nothing is wasted at the Slag Pits, least of all an enemy.",
                "control", ["removal", "equipment"], "intermediate", ["removal", "equipment"], "smith", "anvil")
B.form("hulda", "Smelter Hulda", 4, 3, 5, [SM],
       "When an enemy dies: Grant me +1|+0. Level up: Smelt 4 Ingots.",
       [ab("enemy_dies", perm("self", 1, 0))],
       "a tall smelter woman in a heavy leather apron pouring glowing metal from a crucible",
       level_up=lu("ingots", 4, "hulda_2"))
B.form("hulda_2", "Hulda, Mistress of Slag", 4, 4, 6, [SM],
       "When an enemy dies: Grant me +1|+0. Round Start: Create an Ingot in hand. Level up: Smelt 10 Ingots.",
       [ab("enemy_dies", perm("self", 1, 0)), rs(create(INGOT))],
       "the smelter standing over a pit of molten metal with ingots stacked behind her",
       level_up=lu("ingots", 10, "hulda_3"))
B.form("hulda_3", "Hulda, the Crucible", 4, 6, 8, [SM, "tough"],
       "When an enemy dies: Create an Ingot in hand (once a round). Round Start: Create an Ingot in hand.",
       [ab("enemy_dies", create(INGOT), per_round=1), rs(create(INGOT))],
       "the smelter in armour of poured gold and iron, a river of molten metal at her feet")
B.equipment("ingot", "Ingot", 1, 2, 1, [], "", [], "common", "a glowing bar of fresh-poured iron", token=True)
B.spell("slag_spray", "Slag Spray", 2, "fast", "Deal 2 to an enemy. If it dies, create an Ingot.",
        [dmg("chosen", 2), smelt()], "common", "a spray of glowing slag splashing a soldier", target="enemy_unit",
        kw=[SM])
B.spell("crucible_pour", "Crucible Pour", 4, "slow", "Deal 4 to an enemy. If it dies, create an Ingot.",
        [dmg("chosen", 4), smelt()], "common", "a crucible tipping molten iron onto a knight", target="enemy_unit",
        kw=[SM])
B.spell("melt_down", "Melt Down", 5, "slow", "Kill an enemy. Create an Ingot.",
        [op("kill", target="chosen"), create(INGOT), ctr("ingots")], "epic",
        "a knight's armour melting into a glowing puddle", target="enemy_unit", kw=[SM])
B.unit("slag_pit_worker", "Slag Pit Worker", 2, 2, 3, [], "When summoned: Create an Ingot in hand.",
       [ab("on_summon", create(INGOT))], "common", "a worker raking glowing slag in a pit", subtypes=["smith"])
B.unit("ingot_hauler", "Ingot Hauler", 3, 3, 4, [], "When you equip an ally: Grant me +1|+1.",
       [ab("ally_equipped", perm("self", 1, 1))], "common", "a big hauler carrying a stack of iron ingots",
       subtypes=["smith"])
B.unit("crucible_golem", "Crucible Golem", 5, 4, 6, [SM], "When an enemy dies: Grant me +1|+1.",
       [ab("enemy_dies", perm("self", 1, 1))], "rare", "a golem with a crucible of molten iron for a head",
       subtypes=["construct"])
B.spell("hot_shrapnel", "Hot Shrapnel", 1, "burst", "Deal 1 to an enemy. If it dies, create an Ingot.",
        [dmg("chosen", 1), smelt()], "common", "red-hot shards of metal flying from a hammer blow", target="enemy_unit",
        kw=[SM])
B.spell("pour_the_mould", "Pour the Mould", 3, "slow", "Deal 2 to all enemies. Create an Ingot.",
        [dmg("all_enemies", 2), create(INGOT), ctr("ingots")], "rare", "molten metal poured across a stone mould",
        kw=[SM])
B.champion_spell("smelters_crucible", "Smelter's Crucible", 3, "fast", "Deal 3 to an enemy. If it dies, create 2 Ingots.",
                 [dmg("chosen", 3), when(op("sequence", effects=[create(INGOT, 2), ctr("ingots", 2)]), KILLED)],
                 "the smelter swinging a crucible of molten iron at an enemy", target="enemy_unit")
B.unit("smelting_apprentice", "Smelting Apprentice", 1, 1, 2, [], "When an enemy dies: Grant me +1|+0.",
       [ab("enemy_dies", perm("self", 1, 0))], "common", "an apprentice in thick gloves holding a small crucible",
       support=True, subtypes=["smith"])
B.spell("scrap_salvage", "Scrap Salvage", 1, "burst", "Create an Ingot in hand. Draw 1.", [create(INGOT), draw(1)],
        "common", "a pile of broken weapons being sorted for the furnace", support=True)
B.unit("slag_giant", "Slag Giant", 6, 6, 6, [], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 2))], "rare", "a giant made of cooling slag dripping fire", support=True,
       subtypes=["construct"])
B.spell("molten_tide", "Molten Tide", 5, "slow", "Deal 3 to all enemies.", [dmg("all_enemies", 3)], "epic",
        "a wave of molten iron rolling over a battlefield", support=True)
ch.deck = {X + "hulda": 2, X + "smelters_crucible": 2, X + "slag_spray": 2, X + "crucible_pour": 2,
           X + "hot_shrapnel": 2, X + "slag_pit_worker": 2, X + "ingot_hauler": 2, X + "pour_the_mould": 2,
           X + "smelting_apprentice": 2, X + "scrap_salvage": 2}
ch.reward_cards = [X + "melt_down", X + "crucible_golem", X + "slag_giant"]
ch.stars = {
    1: S("First Pour", "Game Start: Add 1 Ingot smelted and create an Ingot in hand.",
         gs(ctr("ingots", 1), create(INGOT))),
    2: S("Furnace Stock", "Game Start: Gain 1 mana gem and create a Hot Shrapnel in hand.",
         gs(gem(), create(X + "hot_shrapnel"))),
    3: S("Full Crucible", "Game Start: Add 2 Ingots smelted and create 2 Ingots in hand.",
         gs(ctr("ingots", 2), create(INGOT, 2))),
    4: S("Melt Them Down", "When an enemy dies, grant your equipped allies +1|+1.",
         ab("enemy_dies", perm("all_equipped_allies", 1, 1))),
    5: S("Slag Brothers", "Your Smith allies get +1|+0 when an enemy dies.",
         ab("enemy_dies", perm("all_allies", 1, 0, with_subtype="smith"))),
    6: S("The Great Crucible", "When you equip an ally, grant all equipped allies +1|+1 and Overwhelm.",
         ab("ally_equipped", perm("all_equipped_allies", 1, 1), grant("all_equipped_allies", "overwhelm"))),
}
ch.sig = ("Smelter's Ladle", 2, 1, ["overwhelm"])
ch.relic = ("Slag Pit Crucible", "When an enemy dies, grant your champions and equipped allies +1|+0.",
            [ab("enemy_dies", perm("ally_champions", 1, 0), perm("all_equipped_allies", 1, 0))])
ch.mark3 = ("Mark of the Slag Pits", "Nothing that falls in battle is wasted.",
            "Game Start: Create an Ingot in hand. It costs 0.",
            [gs(create(INGOT), op("reduce_cost", cards="newest_hand_card", amount=1))])
ch.mark6 = ("Mark of the Crucible", "Everything melts in the end.",
            "Round End: Deal 1 to all enemies for each equipped ally, up to 3.",
            [re_(dmg("all_enemies", {"min": [N("equipped_allies"), 3]}), cond=cmp(N("equipped_allies"), ">=", 1))])
ch.item = dict(slug="slag_gauntlet", name="Slag Gauntlet", rarity="rare", slots=["unit"],
               text="+1|+0. When an enemy dies: Grant me +1|+1 (once a round).", look="a heavy gauntlet crusted with cooled slag",
               arch="removal", power=1, abilities=[ab("enemy_dies", perm("self", 1, 1), per_round=1)])
ch.level_items = [(X + "hot_shrapnel", "base:item_insight_rune", "Your Hot Shrapnels start with Insight Rune"),
                  (X + "slag_pit_worker", "base:item_padded_vest", "Your Slag Pit Workers start with Padded Vest (+0|+3)"),
                  (X + "slag_spray", "base:item_thrift_rune", "Your Slag Sprays start with Thrift Rune (cost 1 less)"),
                  (X + "ingot_hauler", "base:item_whetstone", "Your Ingot Haulers start with Whetstone (+2|+0)"),
                  (X + "crucible_pour", "base:item_thrift_rune", "Your Crucible Pours start with Thrift Rune (cost 1 less)")]
ch.story = [("Cold Furnaces", "The furnaces of {adventure} have run out of metal to melt.",
             "Hulda brought them an enemy army's worth. They are warm again."),
            ("The Iron Knight", "A knight in {adventure} boasts that his armour cannot melt.",
             "It could. Hulda poured it into twelve good ingots."),
            ("Slag Floods", "A slag pit in {adventure} has overflowed and is burning the fields.",
             "Hulda poured the slag into a wall, and the wall still keeps the raiders out."),
            ("The Crucible", "The greatest crucible in Cinderholt waits to be filled in {adventure}.",
             "Hulda filled it in one battle. The bell they cast from it rings over the Slag Pits now.")]
ch.look = ("a tall strong smelter woman in a heavy leather apron and thick gloves, short soot-black hair",
           "a pit of glowing slag and molten metal under a smoky sky")
ch.final_look = "the smelter in armour of poured gold and iron, a river of molten metal at her feet"
ch.star_motif = "a crucible pouring a glowing ingot"
ch.relic_look = "a heavy iron crucible glowing with molten metal"

# =====================================================================================================================
# General reward cards, two per champion.
# =====================================================================================================================
B.use("ignatia")
B.spell("flash_fire", "Flash Fire", 2, "fast", "Deal 2 to an enemy or the enemy Nexus.", [dmg("chosen", 2)], "common",
        "a burst of fire leaping from a torch", target="enemy_unit", kw=["siege"], general=True)
B.unit("torch_scholar", "Torch Scholar", 2, 2, 3, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a scholar reading by the light of a burning torch",
       general=True, subtypes=["mage"])
B.use("hadda")
B.unit("clay_sentry", "Clay Sentry", 3, 3, 4, [KI], "", [], "common", "a clay golem standing guard with a clay spear",
       general=True, subtypes=["construct"])
B.spell("potters_gift", "Potter's Gift", 2, "slow", "Grant the units in your hand +1|+1. Draw 1.",
        [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)], "common",
        "a potter handing a small clay charm to a soldier", general=True)
B.use("caldera")
B.unit("cinder_monk", "Cinder Monk", 2, 2, 3, [FP], "", [], "common", "a monk meditating on a bed of glowing coals",
       general=True)
B.spell("ash_storm", "Ash Storm", 4, "slow", "Deal 2 to every unit without Fireproof. Draw 1.",
        [dmg("all_units", 2, without_keyword=FP), draw(1)], "rare", "a storm of hot ash sweeping across a valley",
        general=True)
B.use("garn")
B.equipment("forged_cleaver", "Forged Cleaver", 2, 3, 1, [], "", [], "common", "a heavy cleaver fresh from the forge",
            general=True)
B.unit("forge_hand", "Forge Hand", 3, 3, 3, [], "When summoned: Forge your strongest ally by 1.",
       [ab("on_summon", forge("strongest_ally", 1))], "common", "a forge hand carrying a glowing ingot in tongs",
       general=True, subtypes=["smith"])
B.use("hulda")
B.spell("molten_splash", "Molten Splash", 3, "fast", "Deal 3 to an enemy. If it dies, draw 1.",
        [dmg("chosen", 3), when(draw(1), KILLED)], "common", "a splash of molten iron arcing through the air",
        target="enemy_unit", general=True)
B.unit("slag_hound", "Slag Hound", 2, 3, 2, [], "When an enemy dies: Grant me +1|+0.",
       [ab("enemy_dies", perm("self", 1, 0))], "common", "a hound made of cooling slag with glowing eyes",
       general=True, subtypes=["construct"])

# =====================================================================================================================
# Support cards 5-8 (eight per champion).
# =====================================================================================================================
B.use("ignatia")
B.unit("burning_page_kite", "Burning Page Kite", 2, 2, 1, ["elusive"], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a kite made of burning pages riding the wind", support=True,
       subtypes=["elemental"])
B.spell("footnote", "Footnote", 1, "burst", "Draw 1. Reduce the cost of your hand's spells by 1.",
        [draw(1), cheaper("hand_spells", 1)], "rare", "a tiny burning footnote at the bottom of a page", support=True)
B.unit("archive_flame", "Archive Flame", 4, 4, 4, [BZ], "When summoned: Create a Cinder Script in hand.",
       [ab("on_summon", create(X + "cinder_script"))], "rare", "a spirit of fire curled around an archive shelf",
       support=True, subtypes=["elemental"])
B.spell("closing_chapter", "Closing Chapter", 5, "slow", "Deal 5 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 5), draw(1)], "epic", "the final chapter of a book bursting into flame", target="enemy_unit",
        kw=["siege"], support=True)
B.use("hadda")
B.unit("mud_golem", "Mud Golem", 2, 2, 3, [KI], "", [], "common", "a wet lumpy golem made of river mud", support=True,
       subtypes=["construct"])
B.spell("reshape", "Reshape", 2, "fast", "Grant a Construct +2|+2.", [perm("chosen", 2, 2)], "common",
        "clay hands smoothing a crack in a golem", target="ally_unit", support=True)
B.unit("kiln_warden", "Kiln Warden", 4, 3, 5, [KI], "When summoned: Grant the units in your hand +1|+1.",
       [ab("on_summon", op("buff_hand", cards="hand_units", power=1, health=1))], "rare",
       "a golem with a kiln door on its belly, glowing inside", support=True, subtypes=["construct"])
B.spell("mass_firing", "Mass Firing", 4, "slow", "Summon a Clay Golem. Grant all Constructs +1|+1.",
        [summon(X + "clay_golem"), perm("all_allies", 1, 1, with_subtype="construct")], "rare",
        "a dozen kilns opening at once in a red glow", support=True)
B.use("caldera")
B.unit("smoke_seer", "Smoke Seer", 2, 1, 4, [FP], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "common",
       "a seer reading shapes in volcanic smoke", support=True)
B.spell("lava_wall", "Lava Wall", 2, "burst", "Grant all allies with Fireproof +0|+2.",
        [perm("all_allies", 0, 2, with_keyword=FP)], "common", "a wall of glowing lava rising before a line of warriors",
        support=True)
B.unit("caldera_drake", "Caldera Drake", 5, 5, 5, [FP, "overwhelm"], "", [], "rare",
       "a small drake with lava dripping from its scales", support=True, subtypes=["drake"])
B.spell("earthquake", "Earthquake", 6, "slow", "Deal 3 to every unit without Fireproof. Draw 1.",
        [dmg("all_units", 3, without_keyword=FP), draw(1)], "epic", "the ground splitting under a whole army",
        support=True)
B.use("garn")
B.unit("rivet_runner", "Rivet Runner", 2, 2, 2, [], "When you equip an ally: Draw 1 (once a round).",
       [ab("ally_equipped", draw(1), per_round=1)], "common", "a quick young smith running with a bag of rivets",
       support=True, subtypes=["smith"])
B.equipment("quenched_shield", "Quenched Shield", 2, 0, 4, ["tough"], "", [], "common",
            "a round shield of dark quenched steel", support=True)
B.unit("old_anvil", "Old Anvil", 4, 3, 6, [], "Round Start: Forge your strongest equipped ally by 1.",
       [rs(forge("strongest_ally", 1))], "rare", "an ancient dented anvil with a smith's spirit living in it",
       support=True, subtypes=["smith"])
B.spell("steam_burst", "Steam Burst", 4, "fast", "Quench: An ally deals its Power +3 to an enemy, then its equipment is destroyed. Draw 1.",
        quench(3), "epic", "a huge burst of scalding steam from a forge", targets=["ally_unit", "enemy_unit"],
        kw=[QF], support=True)
B.use("hulda")
B.unit("ingot_smith", "Ingot Smith", 3, 2, 4, [], "When summoned: Create an Ingot in hand.",
       [ab("on_summon", create(INGOT))], "common", "a smith hammering an ingot into a blade", support=True,
       subtypes=["smith"])
B.spell("molten_drip", "Molten Drip", 1, "burst", "Deal 1 to an enemy. If it dies, create an Ingot.",
        [dmg("chosen", 1), smelt()], "common", "a drop of molten metal falling from a ladle", target="enemy_unit",
        kw=[SM], support=True)
B.unit("furnace_brute", "Furnace Brute", 5, 5, 5, [], "When an enemy dies: Grant me +1|+0.",
       [ab("enemy_dies", perm("self", 1, 0))], "rare", "a huge brute stoking a furnace with his bare hands",
       support=True, subtypes=["smith"])
B.spell("render", "Render", 3, "slow", "Deal 3 to an enemy. If it dies, create 2 Ingots.",
        [dmg("chosen", 3), when(op("sequence", effects=[create(INGOT, 2), ctr("ingots", 2)]), KILLED)], "rare",
        "a suit of armour melting into two glowing bars", target="enemy_unit", kw=[SM], support=True)
