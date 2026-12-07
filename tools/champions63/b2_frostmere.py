"""Batch 2 of the 63 new champions: Frostmere (Isveig, Brynja, Tharald, Ulla, Sigrun). Every piece of each kit lives in
its champion's block below (see core.py). Engine words: op saga, targets frostbitten_allies / stunned_allies,
conditions source_has_status and top_card_type (tests/suites/champions63_engine2.gd)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b2")
X = "expansion1:"
FM = "Frostmere"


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


def stacks(t, k, n):
    return op("add_stacks", target=t, keyword=k, amount=n)


def any_of(*cs):
    return cond("any", conditions=list(cs))


def foresee(n):
    return op("foresee", amount=n)


# =====================================================================================================================
# 9. Queen Isveig of the Long Winter (Frostmere): Rime keeps enemies Frostbitten round after round. WIN: at Round End,
#    if the enemy has no units and no cards in hand, the winter outlasts them.
# =====================================================================================================================
B.keyword("rime", "Rime", "Stacking, harmful. Round Start: I'm Frostbitten, then one Rime melts.",
          [rs(frost("self"), stacks("self", X + "rime", -1))],
          glyph="a crown of black ice over a single snowflake", look="mist", stacking=True, harmful=True)
RI = X + "rime"
WINTER = [cmp(N("enemies"), "==", 0), cmp(N("enemy_hand"), "==", 0)]
WIN = op("win_game", reason="The Long Winter outlasted them")
ch = B.champion("isveig", "Queen Isveig of the Long Winter", "Long Winter", FM, "the Black Ice Throne",
                "Isveig has ruled the far north for longer than the oldest songs. Her cold does not bite and let go. "
                "It settles in and stays, and the lands she visits wait for a spring that does not come.",
                "control", ["removal", "alt_win"], "expert", ["lockdown", "removal"], "rimeborn", "snowflake")
B.form("isveig", "Queen Isveig", 5, 3, 6, ["tough"],
       "Round Start: Give the strongest enemy 1 Rime. When you Frostbite an enemy, add 1 Frost. Level up: 6 Frost.",
       [rs(stacks("strongest_enemy", RI, 1)), ab("enemy_frostbitten", ctr("frost"))],
       "an ancient ice queen with an antler crown of black ice and a cloak of white wolf fur on a frozen throne",
       level_up=lu("frost", 6, "isveig_2"))
B.form("isveig_2", "Isveig, the Deep Cold", 5, 4, 7, ["tough"],
       "Round Start: Give all enemies 1 Rime. Round End: If the enemy has no units and no cards in hand, you win. "
       "Level up: 14 Frost.",
       [rs(stacks("all_enemies", RI, 1)), ab("enemy_frostbitten", ctr("frost")), re_(WIN, cond=WINTER)],
       "the ice queen raising one hand as a blizzard freezes an army in its tracks",
       level_up=lu("frost", 14, "isveig_3"))
B.form("isveig_3", "Isveig, Queen of the Long Winter", 5, 6, 9, ["tough"],
       "Round Start: Give all enemies 2 Rime. Round End: Deal 2 to each Frostbitten enemy. If the enemy has no units "
       "and no cards in hand, you win.",
       [rs(stacks("all_enemies", RI, 2)), re_(dmg("frostbitten_enemies", 2)), re_(WIN, cond=WINTER)],
       "the ice queen on a throne of black ice above a frozen kingdom under an endless night")
B.unit("rime_maiden", "Rime Maiden", 1, 1, 3, [], "When summoned: Give the strongest enemy 1 Rime.",
       [ab("on_summon", stacks("strongest_enemy", RI, 1))], "common",
       "a pale maiden in white furs breathing frost into her cupped hands")
B.unit("whiteout_wolf", "Whiteout Wolf", 2, 3, 2, [], "When summoned: Frostbite the weakest enemy.",
       [ab("on_summon", frost("weakest_enemy"))], "common", "a white wolf leaping out of a snowstorm")
B.unit("winter_herald", "Winter Herald", 3, 2, 5, [], "Round Start: Give a random enemy 1 Rime.",
       [rs(stacks("random_enemy", RI, 1))], "common", "a herald in white blowing a horn made of ice")
B.spell("ice_shackles", "Ice Shackles", 2, "fast", "Frostbite an enemy and give it 2 Rime.",
        [frost("chosen"), stacks("chosen", RI, 2)], "common", "chains of blue ice wrapping a soldier's legs",
        target="enemy_unit")
B.spell("hailstorm", "Hailstorm", 3, "slow", "Deal 1 to all enemies and give them 1 Rime.",
        [dmg("all_enemies", 1), stacks("all_enemies", RI, 1)], "rare", "a storm of huge hailstones over a battlefield")
B.spell("whiteout", "Whiteout", 5, "slow", "Frostbite all enemies. The enemy discards 1 card.",
        [frost("all_enemies"), op("discard", amount=1, side="enemy", pick="random")], "epic",
        "a wall of white snow swallowing a whole army")
B.unit("glacier_giant", "Glacier Giant", 6, 6, 7, ["tough"], "When summoned: Give all enemies 1 Rime.",
       [ab("on_summon", stacks("all_enemies", RI, 1))], "rare", "a giant made of blue glacier ice dragging a frozen club",
       subtypes=["giant"])
B.landmark("the_long_night", "The Long Night", 3, "Round End: Deal 1 to each Frostbitten enemy.",
           [re_(dmg("frostbitten_enemies", 1))], "rare", "a frozen fjord under a starless night sky")
B.champion_spell("crown_of_winter", "Crown of Winter", 4, "slow",
                 "Frostbite the 2 strongest enemies. Give all enemies 1 Rime.",
                 [frost("strongest_enemy"), frost("strongest_enemy"), stacks("all_enemies", RI, 1)],
                 "the ice queen lifting her antler crown as frost spreads across the ground")
B.unit("snow_sentry", "Snow Sentry", 2, 1, 4, ["tough"], "When summoned: Frostbite the strongest enemy.",
       [ab("on_summon", frost("strongest_enemy"))], "common", "a sentry in white furs on a frozen wall", support=True)
B.spell("frozen_tear", "Frozen Tear", 1, "burst", "Frostbite an enemy. Draw 1.",
        [frost("chosen"), draw(1)], "common", "a single tear frozen into a shard of ice", target="enemy_unit",
        support=True)
B.unit("frost_warden", "Frost Warden", 4, 3, 6, [], "Round End: Give each Frostbitten enemy 1 Rime.",
       [re_(stacks("frostbitten_enemies", RI, 1))], "rare", "an armoured warden holding a lantern of blue fire",
       support=True)
B.spell("deep_freeze", "Deep Freeze", 3, "slow", "Give an enemy 3 Rime. The enemy discards 1 card.",
        [stacks("chosen", RI, 3), op("discard", amount=1, side="enemy", pick="random")], "rare",
        "a knight frozen solid inside a block of ice", target="enemy_unit", support=True)
ch.deck = {X + "isveig": 2, X + "crown_of_winter": 2, X + "rime_maiden": 2, X + "whiteout_wolf": 2,
           X + "winter_herald": 2, X + "ice_shackles": 2, X + "hailstorm": 2, X + "glacier_giant": 2,
           X + "snow_sentry": 2, X + "frozen_tear": 2}
ch.reward_cards = [X + "whiteout", X + "the_long_night", X + "frost_warden"]
ch.stars = {
    1: S("First Frost", "Game Start: Add 2 Frost. Round Start: Frostbite the weakest enemy.",
         gs(ctr("frost", 2)), rs(frost("weakest_enemy"))),
    2: S("Winter Court", "Game Start: Gain 1 mana gem and create an Ice Shackles in hand.",
         gs(gem(), create(X + "ice_shackles"))),
    3: S("Hard Frost", "Game Start: Add 4 Frost. Round Start: Frostbite the weakest enemy and give it 1 Rime.",
         gs(ctr("frost", 4)), rs(frost("weakest_enemy"), stacks("weakest_enemy", RI, 1))),
    4: S("Endless Winter", "Round End: The enemy discards 1 card. Give the strongest enemy 1 Rime.",
         re_(op("discard", amount=1, side="enemy", pick="random"), stacks("strongest_enemy", RI, 1))),
    5: S("Rimeborn Court", "Your Rimeborn allies have Tough.",
         ab("ally_summoned", grant("event_unit", "tough"), cond=cond("event_card_subtype", subtype="rimeborn"))),
    6: S("No Spring", "Round Start: Give all enemies 1 Rime. Frostbitten enemies take 1 damage at Round End.",
         rs(stacks("all_enemies", RI, 1)), re_(dmg("frostbitten_enemies", 1))),
}
ch.sig = ("Black Ice Crown", 1, 2, ["spellshield"])
ch.relic = ("Antler of Black Ice", "Round Start: Give the 2 strongest enemies 1 Rime.",
            [rs(stacks("strongest_enemy", RI, 1), stacks("strongest_enemy", RI, 1))])
ch.mark3 = ("Mark of the White Wolf", "The wolves run ahead of the winter.",
            "When you Frostbite an enemy, grant your weakest ally +1|+1.",
            [ab("enemy_frostbitten", perm("weakest_ally", 1, 1))])
ch.mark6 = ("Mark of the Long Winter", "Every winter ends. Except hers.",
            "Round Start: Frostbite all enemies with 3 or less Power.",
            [rs(op("frostbite", target="all_enemies", max_power=3))])
ch.item = dict(slug="rime_brooch", name="Rime Brooch", rarity="rare", slots=["unit"],
               text="+0|+2. When summoned: Give the strongest enemy 2 Rime.", look="a silver brooch with a snowflake of black ice",
               arch="lockdown", health=2,
               abilities=[ab("on_summon", stacks("strongest_enemy", RI, 2))])
ch.level_items = [(X + "rime_maiden", "base:item_padded_vest", "Your Rime Maidens start with Padded Vest (+0|+3)"),
                  (X + "ice_shackles", "base:item_thrift_rune", "Your Ice Shackles start with Thrift Rune (cost 1 less)"),
                  (X + "winter_herald", "base:item_padded_vest", "Your Winter Heralds start with Padded Vest (+0|+3)"),
                  (X + "hailstorm", "base:item_thrift_rune", "Your Hailstorms start with Thrift Rune (cost 1 less)"),
                  (X + "glacier_giant", "base:item_giants_pulse", "Your Glacier Giants start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The First Snow", "Snow fell in summer at {adventure}. Isveig goes to see who dared to copy her.",
             "It was a young frost spirit. Isveig taught it patience, and it follows her now."),
            ("The Thaw", "A fire cult in {adventure} wants to melt the north for good.",
             "The fires went out one by one. The cult is still there, frozen mid-chant."),
            ("The Warm Heart", "A hero in {adventure} carries a heart of fire that no cold can touch.",
             "Isveig did not touch the heart. She simply waited, and winter is very patient."),
            ("The Long Winter", "The southern kingdoms gather at {adventure} to drive the winter back.",
             "The armies stayed home the next year, and the year after. The snow did not leave.")]
ch.look = ("an ancient ice queen with an antler crown of black ice, white wolf furs and pale grey eyes",
           "a throne hall of black ice under the northern lights")
ch.final_look = "the ice queen on a throne of black ice above a frozen kingdom under an endless night"
ch.star_motif = "a black ice crown over a snowflake"
ch.relic_look = "a single antler made of black ice, glittering with frost"

# =====================================================================================================================
# 10. Skald Brynja Ashvoice (Frostmere): Saga, units with Saga sing the last spell cast this round again at Round End.
# =====================================================================================================================
B.keyword("saga", "Saga", "Round End: Sing your Saga: cast the last spell you cast this round again, free.",
          [re_(op("saga"))], glyph="an open mouth singing over a rune-carved harp", look="wind", ai_value=1.0)
SA = X + "saga"
SPELLS = C("spells_cast_round")
ch = B.champion("brynja", "Skald Brynja Ashvoice", "Ashvoice", FM, "the Singing Fjord",
                "Brynja sings the old sagas, and the old sagas listen. When she sings a deed, it happens again: the "
                "spear flies twice, the shield holds twice, the storm breaks twice.",
                "combo", ["spells", "engine"], "intermediate", ["spells", "engine"], "rimeborn", "spiral")
B.form("brynja", "Skald Brynja", 3, 2, 4, [SA],
       "When you cast a spell: Grant me +1|+0. Level up: Sing 3 Sagas.",
       [ab("spell_cast", perm("self", 1, 0))],
       "a young skald with braided ash-blond hair singing on a rock above a fjord, a small harp on her hip",
       level_up=lu("sagas", 3, "brynja_2"))
B.form("brynja_2", "Brynja, Voice of the Fjord", 3, 3, 5, [SA],
       "When you cast a spell: Grant me +1|+1. Round Start: Create a Verse of Frost in hand. Level up: Sing 8 Sagas.",
       [ab("spell_cast", perm("self", 1, 1)), rs(create(X + "verse_of_frost"))],
       "the skald singing on the prow of a longship, her voice turning to visible frost in the air",
       level_up=lu("sagas", 8, "brynja_3"))
B.form("brynja_3", "Brynja, the Last Saga", 3, 5, 6, [SA, "spellshield"],
       "When you cast a spell: Grant all allies +1|+0. Round End: If you cast a spell this round, draw 1.",
       [ab("spell_cast", perm("all_allies", 1, 0)), re_(draw(1), cond=cmp(SPELLS, ">=", 1))],
       "the skald singing on a mountain top as the old heroes of her sagas appear in the snow behind her")
B.spell("verse_of_frost", "Verse of Frost", 1, "burst", "Deal 1 to an enemy. Frostbite it if it has 3 or less Power.",
        [dmg("chosen", 1), op("frostbite", target="chosen", max_power=3)], "common",
        "a line of glowing runes drifting from a singer's mouth like breath", target="enemy_unit")
B.unit("saga_singer", "Saga Singer", 2, 2, 2, [SA], "", [], "common",
       "a young singer beating a small drum on a snowy hillside")
B.unit("fjord_chorus", "Fjord Chorus", 4, 3, 5, [SA], "When summoned: Create a Verse of Frost in hand.",
       [ab("on_summon", create(X + "verse_of_frost"))], "rare", "three cloaked singers on a cliff above dark water")
B.spell("hero_song", "Hero Song", 1, "burst", "Grant an ally +2|+2 this round.",
        [temp("chosen", 2, 2)], "common", "a warrior glowing gold as a song rises around her", target="ally_unit")
B.spell("spear_verse", "Spear Verse", 3, "fast", "Deal 2 to an enemy. If you cast another spell this round, deal 3 instead.",
        [when(dmg("chosen", 2), cmp(SPELLS, "<", 1)), when(dmg("chosen", 3), cmp(SPELLS, ">=", 1))], "common",
        "a spear of ice flying across a fjord", target="enemy_unit")
B.spell("shield_verse", "Shield Verse", 2, "burst", "Grant an ally Barrier this round and +0|+2.",
        [grant("chosen", "barrier", "round"), perm("chosen", 0, 2)], "rare",
        "a round shield ringed with glowing runes", target="ally_unit")
B.unit("hall_of_echoes_skald", "Echo Hall Skald", 3, 3, 3, [SA], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a skald singing in a long hall whose walls echo with light")
B.spell("the_great_saga", "The Great Saga", 6, "slow", "Deal 2 to all enemies. Grant all allies +2|+2.",
        [dmg("all_enemies", 2), perm("all_allies", 2, 2)], "epic",
        "a whole village singing as ghostly heroes march out of the snow")
B.champion_spell("ashvoice_ballad", "Ashvoice Ballad", 3, "fast", "Deal 2 to an enemy and grant an ally +2|+0.",
                 [dmg("chosen2", 2), perm("chosen", 2, 0)],
                 "the skald singing as a spectral spear flies from her song", targets=["ally_unit", "enemy_unit"])
B.unit("harp_bearer", "Harp Bearer", 1, 1, 2, [], "When you cast a spell: Grant me +1|+1 (once a round).",
       [ab("spell_cast", perm("self", 1, 1), per_round=1)], "common", "a child carrying a big carved harp through snow",
       support=True)
B.spell("second_verse", "Second Verse", 2, "fast", "Draw 1. Grant an ally +1|+1.",
        [draw(1), perm("chosen", 1, 1)], "common", "a page of runes turning to frost in the wind", target="ally_unit",
        support=True)
B.unit("mead_hall_bard", "Mead Hall Bard", 3, 2, 4, [], "When summoned: Conjure a spell that costs 1 or less.",
       [ab("on_summon", op("conjure", card_type="spell", max_cost=1))], "rare",
       "a bard standing on a mead hall table with a horn of mead raised", support=True)
B.spell("sung_storm", "Sung Storm", 4, "slow", "Deal 3 to an enemy and 1 to the other enemies.",
        [dmg("chosen", 3), dmg("all_enemies", 1)], "rare", "lightning striking from a storm shaped like a singing mouth",
        target="enemy_unit", support=True)
ch.deck = {X + "brynja": 2, X + "ashvoice_ballad": 2, X + "saga_singer": 2, X + "fjord_chorus": 2,
           X + "verse_of_frost": 2, X + "hero_song": 2, X + "spear_verse": 2, X + "shield_verse": 2,
           X + "harp_bearer": 2, X + "second_verse": 2}
ch.reward_cards = [X + "the_great_saga", X + "hall_of_echoes_skald", X + "mead_hall_bard"]
ch.stars = {
    1: S("Warm-Up Verse", "Game Start: Add 1 Saga sung toward my level-up and create a Verse of Frost in hand.",
         gs(ctr("sagas", 1), create(X + "verse_of_frost"))),
    2: S("Skald's Welcome", "Game Start: Gain 1 mana gem and create a Hero Song in hand.",
         gs(gem(), create(X + "hero_song"))),
    3: S("Full Voice", "Game Start: Add 2 Sagas sung toward my level-up and create a Verse of Frost in hand. "
         "When you cast a spell, grant your weakest ally +1|+0.",
         gs(ctr("sagas", 2), create(X + "verse_of_frost")), ab("spell_cast", perm("weakest_ally", 1, 0))),
    4: S("Chorus", "Round End: If you cast 2 or more spells this round, grant all allies +1|+1.",
         re_(perm("all_allies", 1, 1), cond=cmp(SPELLS, ">=", 2))),
    5: S("Skald's Harp", "Your Rimeborn allies have Saga.",
         ab("ally_summoned", grant("event_unit", SA), cond=cond("event_card_subtype", subtype="rimeborn"))),
    6: S("The Endless Song", "For the rest of the battle, your When you cast a spell effects go off 1 more time.",
         gs(op("echo", trigger="spell_cast", amount=1))),
}
ch.sig = ("Ashvoice Harp", 1, 1, ["spellshield"])
ch.relic = ("Harp of the Fjord", "Round End: If you cast a spell this round, create a Verse of Frost in hand.",
            [re_(create(X + "verse_of_frost"), cond=cmp(SPELLS, ">=", 1))])
ch.mark3 = ("Mark of the Skald", "A song is a deed that happens twice.",
            "When you cast your second spell in a round, grant all allies +1|+0.",
            [ab("spell_cast", perm("all_allies", 1, 0), cond=cmp(SPELLS, "==", 2))])
ch.mark6 = ("Mark of the Last Saga", "Every hero in her songs is still listening.",
            "Round End: If you cast 3 or more spells this round, deal 2 to all enemies.",
            [re_(dmg("all_enemies", 2), cond=cmp(SPELLS, ">=", 3))])
ch.item = dict(slug="skalds_torque", name="Skald's Torque", rarity="rare", slots=["unit"],
               text="Round End: Sing your Saga (cast the last spell you cast this round again).",
               look="a silver neck torque carved with tiny singing faces", arch="spells",
               abilities=[re_(op("saga"))])
ch.level_items = [(X + "verse_of_frost", "base:item_insight_rune", "Your Verses of Frost start with Insight Rune"),
                  (X + "hero_song", "base:item_thrift_rune", "Your Hero Songs start with Thrift Rune (cost 1 less)"),
                  (X + "saga_singer", "base:item_padded_vest", "Your Saga Singers start with Padded Vest (+0|+3)"),
                  (X + "spear_verse", "base:item_thrift_rune", "Your Spear Verses start with Thrift Rune (cost 1 less)"),
                  (X + "fjord_chorus", "base:item_giants_pulse", "Your Fjord Choruses start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Song Unsung", "An old saga ends half way. The rest is said to be written in {adventure}.",
             "Brynja found the ending carved on a cliff. She sang it, and the hero of the saga woke to hear it."),
            ("The Rival Skald", "A skald in {adventure} sings songs that make the deeds in them fail.",
             "Brynja out-sang him for a night and a day. His songs work again now, but only the kind ones."),
            ("The Silent Hall", "Something in {adventure} has eaten every song in the north.",
             "It ate one song too many. Brynja's last verse came back out of it twice as loud."),
            ("The Last Saga", "The old heroes are gathering in {adventure} for one more song.",
             "Brynja sang them home. Every skald in Frostmere now ends a saga with her name.")]
ch.look = ("a young skald woman with braided ash-blond hair, a fur cloak and a small carved harp, singing",
           "a dark fjord between snowy cliffs with longships and northern lights")
ch.final_look = "the skald singing on a mountain top as the old heroes of her sagas appear in the snow behind her"
ch.star_motif = "a carved harp under a crescent of frost"
ch.relic_look = "a small carved wooden harp with silver strings rimed with frost"

# =====================================================================================================================
# 11. Tharald Runecarver (Frostmere): Rune, five Rune spells (Ice, Iron, Ash, Wolf, Star) each carve their rune once;
#     each new rune makes the others stronger, and all five unleash the Worldstone.
# =====================================================================================================================
B.keyword("rune", "Rune", "The first time you cast each Rune, carve it. Five different Runes unleash the Worldstone.",
          glyph="five small runes in a ring around a standing stone", look="runes", ai_value=0.5)
RN = X + "rune"
RUNES = C("runes")
WORLD = [cmp(RUNES, ">=", 5), cmp(C("worldstone"), "==", 0)]


def carve(name):
    """Carve a rune: count it once, and unleash the Worldstone when the fifth different rune is carved."""
    flag = "rune_" + name
    return [when(ctr("runes"), cmp(C(flag), "==", 0)), ctr(flag),
            when(op("sequence", effects=[create(X + "the_worldstone"), ctr("worldstone")]), *WORLD)]


ch = B.champion("tharald", "Tharald Runecarver", "Runecarver", FM, "the Stone Circle of Hvar",
                "Tharald carves the five runes of the north into anything that will hold still. Each rune is a "
                "promise, and when all five are carved together the Worldstone answers.",
                "combo", ["spells", "engine"], "expert", ["spells", "engine"], "rimeborn", "spiral")
B.form("tharald", "Tharald Runecarver", 4, 3, 5, [RN],
       "When summoned: Create a random Rune in hand. Level up: Carve 3 different Runes.",
       [ab("on_summon", op("choose_random", options=[[create(X + r)] for r in
                                                       ["rune_of_ice", "rune_of_iron", "rune_of_ash", "rune_of_wolf",
                                                        "rune_of_star"]]))],
       "an old runecarver with a white beard and a chisel, carving glowing runes into a standing stone",
       level_up=lu("runes", 3, "tharald_2"))
RANDOM_RUNE = op("choose_random", options=[[create(X + r)] for r in
                                          ["rune_of_ice", "rune_of_iron", "rune_of_ash", "rune_of_wolf", "rune_of_star"]])
B.form("tharald_2", "Tharald, Keeper of the Five", 4, 4, 6, [RN],
       "Round Start: Create a random Rune in hand. Level up: Carve all 5 Runes.",
       [rs(RANDOM_RUNE)],
       "the runecarver with five glowing runes floating around his chisel hand",
       level_up=lu("runes", 5, "tharald_3"))
B.form("tharald_3", "Tharald, Voice of the Worldstone", 4, 6, 8, [RN],
       "Round Start: Create a random Rune in hand. Grant your strongest ally +1|+1 for each Rune carved.",
       [rs(RANDOM_RUNE, perm("strongest_ally", RUNES, RUNES))],
       "the runecarver standing before a huge glowing standing stone, the five runes blazing on it")
B.spell("rune_of_ice", "Rune of Ice", 2, "fast", "Frostbite an enemy. Deal 1 to it for each Rune carved. Carve Ice.",
        [frost("chosen"), dmg("chosen", RUNES)] + carve("ice"), "common", "a rune of ice glowing blue on a stone",
        target="enemy_unit", kw=[RN])
B.spell("rune_of_iron", "Rune of Iron", 2, "burst", "Grant an ally +1|+2, and +1|+1 more for each Rune carved. Carve Iron.",
        [perm("chosen", 1, 2), perm("chosen", RUNES, RUNES)] + carve("iron"), "common",
        "an iron rune glowing grey on a shield", target="ally_unit", kw=[RN])
B.spell("rune_of_ash", "Rune of Ash", 2, "slow", "Deal 2 to an enemy, plus 1 for each Rune carved. Carve Ash.",
        [dmg("chosen", 2), dmg("chosen", RUNES)] + carve("ash"), "common", "a rune of ash smouldering on a black stone",
        target="enemy_unit", kw=[RN])
B.spell("rune_of_wolf", "Rune of Wolf", 2, "slow", "Summon a Rune Wolf. Grant it +1|+1 for each Rune carved. Carve Wolf.",
        [summon(X + "rune_wolf"), perm("summoned", RUNES, RUNES)] + carve("wolf"), "common",
        "a wolf rune glowing white on a standing stone in the snow", kw=[RN])
B.spell("rune_of_star", "Rune of Star", 2, "burst", "Draw 1, plus 1 more if 3 or more Runes are carved. Carve Star.",
        [draw(1), when(draw(1), cmp(RUNES, ">=", 3))] + carve("star"), "common",
        "a star rune glowing gold on a stone under the night sky", kw=[RN])
B.unit("rune_wolf", "Rune Wolf", 2, 2, 2, [], "", [], "common",
       "a grey wolf with a glowing rune on its brow", token=True, subtypes=["beast"])
B.landmark("the_worldstone", "The Worldstone", 0, "Round Start: Grant all allies +2|+2.",
           [rs(perm("all_allies", 2, 2))], "epic", "a huge standing stone blazing with five runes on a snowy hill",
           token=True)
B.unit("stone_circle_acolyte", "Stone Circle Acolyte", 2, 2, 3, [RN], "When summoned: Create a random Rune in hand.",
       [ab("on_summon", RANDOM_RUNE)], "common", "a young acolyte in grey robes kneeling inside a circle of stones")
B.unit("runebound_guard", "Runebound Guard", 3, 3, 3, [RN], "When summoned: Grant me +1|+1 for each Rune carved.",
       [ab("on_summon", perm("self", RUNES, RUNES))], "common", "a guard whose armour is covered in glowing runes")
B.unit("standing_stone_giant", "Standing Stone Giant", 6, 5, 6, [RN],
       "When summoned: Grant me +1|+1 for each Rune carved. Create a random Rune in hand.",
       [ab("on_summon", perm("self", RUNES, RUNES), RANDOM_RUNE)], "rare",
       "a giant made of a carved standing stone, runes glowing on its chest", subtypes=["giant"])
B.champion_spell("runecarvers_chisel", "Runecarver's Chisel", 3, "slow", "Create 2 random Runes in hand. They cost 1 less.",
                 [RANDOM_RUNE, RANDOM_RUNE, op("reduce_cost", cards="newest_hand_card", amount=1)],
                 "the runecarver's chisel striking sparks of five colours from a stone")
B.unit("chisel_apprentice", "Chisel Apprentice", 1, 1, 2, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a boy with a too-big chisel carving a wobbly rune",
       support=True)
B.spell("carved_ward", "Carved Ward", 2, "burst", "Grant an ally Spellshield and +0|+2.",
        [grant("chosen", "spellshield"), perm("chosen", 0, 2)], "common", "a rune carved into a wooden shield glowing blue",
        target="ally_unit", support=True)
B.unit("rune_seer", "Rune Seer", 3, 2, 4, [], "When summoned: Conjure a spell.",
       [ab("on_summon", op("conjure", card_type="spell"))], "rare", "a seer casting rune stones onto a fur",
       support=True)
B.landmark("circle_of_hvar", "Circle of Hvar", 3, "Round Start: Create a random Rune in hand.",
           [rs(RANDOM_RUNE)], "epic", "a ring of carved standing stones on a windswept hill", support=True)
ch.deck = {X + "tharald": 2, X + "runecarvers_chisel": 2, X + "rune_of_ice": 2, X + "rune_of_iron": 2,
           X + "rune_of_ash": 2, X + "rune_of_wolf": 2, X + "rune_of_star": 2, X + "stone_circle_acolyte": 2,
           X + "chisel_apprentice": 2, X + "carved_ward": 2}
ch.reward_cards = [X + "runebound_guard", X + "standing_stone_giant", X + "circle_of_hvar"]
ch.stars = {
    1: S("Practised Hand", "Game Start: Create a Rune of Iron and a Rune of Star in hand.",
         gs(create(X + "rune_of_iron"), create(X + "rune_of_star"))),
    2: S("Stonemason", "Game Start: Gain 1 mana gem and create a Rune of Ice in hand.",
         gs(gem(), create(X + "rune_of_ice"))),
    3: S("Master Carver", "Game Start: Create a Rune of Iron, a Rune of Star and a Rune of Wolf in hand.",
         gs(create(X + "rune_of_iron"), create(X + "rune_of_star"), create(X + "rune_of_wolf"))),
    4: S("Living Runes", "Round End: Grant all allies +1|+0 if 3 or more Runes are carved.",
         re_(perm("all_allies", 1, 0), cond=cmp(RUNES, ">=", 3))),
    5: S("Runed Kin", "Your Rimeborn allies get +1|+1 for each Rune carved when summoned.",
         ab("ally_summoned", perm("event_unit", RUNES, RUNES), cond=cond("event_card_subtype", subtype="rimeborn"))),
    6: S("Song of the Stones", "When you cast a Rune, grant all allies +1|+1.",
         ab("spell_cast", perm("all_allies", 1, 1), cond=any_of(*[cond("event_card_is", card=X + r) for r in
            ["rune_of_ice", "rune_of_iron", "rune_of_ash", "rune_of_wolf", "rune_of_star"]]))),
}
ch.sig = ("Runecarver's Mallet", 1, 1, ["spellshield"])
ch.relic = ("Hvar Rune Stone", "When you cast a spell: Grant your champions +1|+0 for each Rune carved (once a round).",
            [ab("spell_cast", perm("ally_champions", RUNES, 0), per_round=1)])
ch.mark3 = ("Mark of the Five", "Ice, iron, ash, wolf and star.",
            "Game Start: Create a random Rune in hand. It costs 1 less.",
            [gs(RANDOM_RUNE, op("reduce_cost", cards="newest_hand_card", amount=1))])
ch.mark6 = ("Mark of the Worldstone", "The stone remembers every hand that carved it.",
            "Round Start: If 5 Runes are carved, grant all allies +1|+1 and draw 1.",
            [rs(perm("all_allies", 1, 1), draw(1), cond=cmp(RUNES, ">=", 5))])
ch.item = dict(slug="rune_chisel", name="Rune Chisel", rarity="rare", slots=["unit"],
               text="When summoned: Create a random Rune in hand.", look="a small steel chisel with a rune-carved handle",
               arch="spells", abilities=[ab("on_summon", RANDOM_RUNE)])
ch.level_items = [(X + "rune_of_iron", "base:item_thrift_rune", "Your Runes of Iron start with Thrift Rune (cost 1 less)"),
                  (X + "stone_circle_acolyte", "base:item_padded_vest", "Your Stone Circle Acolytes start with Padded Vest (+0|+3)"),
                  (X + "rune_of_ash", "base:item_thrift_rune", "Your Runes of Ash start with Thrift Rune (cost 1 less)"),
                  (X + "chisel_apprentice", "base:item_whetstone", "Your Chisel Apprentices start with Whetstone (+2|+0)"),
                  (X + "rune_of_wolf", "base:item_thrift_rune", "Your Runes of Wolf start with Thrift Rune (cost 1 less)")]
ch.story = [("The Broken Rune", "A rune stone in {adventure} has cracked, and the cold pours out of it.",
             "Tharald carved a new rune over the crack. The cold went back where it belongs."),
            ("Stolen Runes", "Thieves have chiselled runes off the old stones and carried them to {adventure}.",
             "The runes were heavier than the thieves thought. Tharald found them stuck where they fell."),
            ("The Fifth Rune", "Nobody has carved the Star rune in a hundred years. Its stone stands in {adventure}.",
             "Tharald carved it on the first try. He says the stone did most of the work."),
            ("The Worldstone", "The Worldstone of {adventure} is waking, and it wants a carver.",
             "Tharald carved all five runes into it, and the north felt the ground hum for a week.")]
ch.look = ("an old runecarver with a long white beard, a leather apron and a chisel, runes glowing on his hands",
           "a circle of standing stones on a snowy hill under the northern lights")
ch.final_look = "the runecarver before a huge glowing standing stone, the five runes blazing on it"
ch.star_motif = "five runes in a ring around a standing stone"
ch.relic_look = "a flat grey stone carved with five glowing runes"

# =====================================================================================================================
# 12. Ulla Barrowmother (Frostmere): Slumber, allies Frostbitten or Stunned at Round End wake up stronger; she Frostbites
#     her own bears to protect and grow them.
# =====================================================================================================================
SLEEPING = any_of(cond("source_has_status", status="frostbitten"), cond("source_has_status", status="stunned"))
B.keyword("slumber", "Slumber", "Round End: If I'm Frostbitten or Stunned, grant me +2|+2.",
          [re_(perm("self", 2, 2), ctr("slumbers"), cond=SLEEPING)],
          glyph="a sleeping bear curled under a crescent moon of ice", look="stone", ai_value=0.7)
SL = X + "slumber"
ch = B.champion("ulla", "Ulla Barrowmother", "Barrowmother", FM, "the Bear Barrows",
                "Ulla keeps the barrows where the great bears sleep through the winter. She sings them to sleep with "
                "frost, and every bear that wakes in spring is bigger than the one that lay down.",
                "midrange", ["growth", "defence"], "intermediate", ["empower", "lockdown"], "beast", "claw")
B.form("ulla", "Ulla Barrowmother", 3, 2, 5, [SL],
       "Round Start: Frostbite your weakest other ally. Level up: 5 Slumbers.",
       [rs(frost("weakest_other_ally"))],
       "an old woman in a bearskin cloak with a staff of antler, sitting beside a huge sleeping bear",
       level_up=lu("slumbers", 5, "ulla_2"))
B.form("ulla_2", "Ulla, Keeper of the Barrows", 3, 3, 6, [SL],
       "Round Start: Frostbite your weakest other ally and grant it +0|+2. Level up: 12 Slumbers.",
       [rs(frost("weakest_other_ally"), perm("weakest_other_ally", 0, 2))],
       "the old woman singing at the mouth of a snowy barrow as bears sleep inside",
       level_up=lu("slumbers", 12, "ulla_3"))
B.form("ulla_3", "Ulla, Mother of Bears", 3, 5, 8, [SL, "regeneration"],
       "Round Start: Frostbite your weakest other ally. Round End: Grant each Frostbitten or Stunned ally +1|+1.",
       [rs(frost("weakest_other_ally")), re_(perm("frostbitten_allies", 1, 1), perm("stunned_allies", 1, 1))],
       "the old woman riding a giant white bear out of a barrow into the spring sun")
B.unit("barrow_cub", "Barrow Cub", 1, 1, 2, [SL], "When summoned: Frostbite me.",
       [ab("on_summon", frost("self"))], "common", "a bear cub curled asleep in the snow", subtypes=["beast"])
B.unit("cave_bear", "Cave Bear", 4, 4, 5, [SL], "", [], "common", "a huge brown bear yawning at the mouth of a cave",
       subtypes=["beast"])
B.unit("frost_bear", "Frost Bear", 5, 5, 5, [SL, "tough"], "When summoned: Frostbite me.",
       [ab("on_summon", frost("self"))], "rare", "a white bear with ice crusted on its fur", subtypes=["beast"])
B.spell("hibernate", "Hibernate", 1, "burst", "Frostbite an ally and grant it +0|+3.",
        [frost("chosen"), perm("chosen", 0, 3)], "common", "a bear sinking into a deep sleep under falling snow",
        target="ally_unit")
B.spell("wake_the_den", "Wake the Den", 3, "slow", "Grant each Frostbitten or Stunned ally +2|+2.",
        [perm("frostbitten_allies", 2, 2), perm("stunned_allies", 2, 2)], "rare",
        "bears pushing out of the snow, shaking frost from their fur")
B.unit("barrow_keeper", "Barrow Keeper", 2, 2, 3, [], "Round End: Grant each Frostbitten ally +0|+1.",
       [re_(perm("frostbitten_allies", 0, 1))], "common", "a hooded keeper with a lantern beside a snowy mound")
B.spell("lullaby_of_frost", "Lullaby of Frost", 2, "fast", "Frostbite an enemy and an ally.",
        [frost("chosen2"), frost("chosen")], "common", "an old woman singing as frost curls from her lips",
        targets=["ally_unit", "enemy_unit"])
B.unit("great_white", "The Great White", 7, 7, 8, [SL, "overwhelm"], "When summoned: Frostbite me and grant me +0|+2.",
       [ab("on_summon", frost("self"), perm("self", 0, 2))], "epic", "an enormous white bear asleep on a glacier",
       subtypes=["beast"])
B.champion_spell("barrowmothers_song", "Barrowmother's Song", 3, "slow",
                 "Frostbite all allies. Grant all allies +1|+2.",
                 [frost("all_allies"), perm("all_allies", 1, 2)],
                 "the old woman singing over a field of sleeping bears under the stars")
B.unit("snow_hare", "Snow Hare", 1, 2, 1, [], "When summoned: Grant your weakest other ally +0|+2.",
       [ab("on_summon", perm("weakest_other_ally", 0, 2))], "common", "a white hare sitting up in fresh snow",
       support=True, subtypes=["beast"])
B.spell("warm_furs", "Warm Furs", 1, "burst", "Frostbite an ally and grant it +1|+2. Draw 1.",
        [frost("chosen"), perm("chosen", 1, 2), draw(1)],
        "common", "a heavy bearskin cloak thrown over a sleeping warrior", target="ally_unit", support=True)
B.unit("den_mother", "Den Mother", 3, 3, 4, [SL], "When summoned: Frostbite me.",
       [ab("on_summon", frost("self"))], "rare", "a she-bear with three cubs asleep against her", support=True,
       subtypes=["beast"])
B.spell("long_sleep", "Long Sleep", 4, "slow", "Stun an enemy and an ally. Grant the ally +3|+3.",
        [stun("chosen2"), stun("chosen"), perm("chosen", 3, 3)], "rare",
        "two figures asleep under a blanket of snow and starlight", targets=["ally_unit", "enemy_unit"], support=True)
ch.deck = {X + "ulla": 2, X + "barrowmothers_song": 2, X + "barrow_cub": 2, X + "cave_bear": 2,
           X + "frost_bear": 2, X + "hibernate": 2, X + "barrow_keeper": 2, X + "lullaby_of_frost": 2,
           X + "snow_hare": 2, X + "den_mother": 2}
ch.reward_cards = [X + "wake_the_den", X + "great_white", X + "long_sleep"]
ch.stars = {
    1: S("Deep Sleep", "Game Start: Add 2 Slumbers. Round Start: Grant your weakest ally +0|+1.",
         gs(ctr("slumbers", 2)), rs(perm("weakest_ally", 0, 1))),
    2: S("Barrow Gifts", "Game Start: Gain 1 mana gem and create a Hibernate in hand.",
         gs(gem(), create(X + "hibernate"))),
    3: S("Long Dreams", "Game Start: Add 4 Slumbers. Round Start: Grant your weakest ally +1|+1.",
         gs(ctr("slumbers", 4)), rs(perm("weakest_ally", 1, 1))),
    4: S("Wake Hungry", "Round Start: Grant your allies with Slumber +1|+1.",
         rs(perm("all_allies", 1, 1, with_keyword=SL))),
    5: S("Bearskin Kin", "Your Beast allies have Slumber.",
         ab("ally_summoned", grant("event_unit", SL), cond=cond("event_card_subtype", subtype="beast"))),
    6: S("Spring Awakening", "Round End: Grant each Frostbitten or Stunned ally +2|+2 and Regeneration.",
         re_(perm("frostbitten_allies", 2, 2), grant("frostbitten_allies", "regeneration"),
             perm("stunned_allies", 2, 2), grant("stunned_allies", "regeneration"))),
}
ch.sig = ("Antler Staff", 1, 2, ["regeneration"])
ch.relic = ("Barrow Lantern", "Round End: Grant each Frostbitten ally +1|+1.",
            [re_(perm("frostbitten_allies", 1, 1))])
ch.mark3 = ("Mark of the Den", "Nothing is safer than a sleeping bear.",
            "When you summon an ally with Slumber, grant it +0|+2.",
            [ab("ally_summoned", perm("event_unit", 0, 2), cond=cond("event_unit_has_keyword", keyword=SL))])
ch.mark6 = ("Mark of the Mother of Bears", "Spring always comes for her bears.",
            "Round Start: Frostbite your two weakest allies and grant them +1|+1.",
            [rs(frost("weakest_ally"), perm("weakest_ally", 1, 1), frost("weakest_other_ally"),
                perm("weakest_other_ally", 1, 1))])
ch.item = dict(slug="bear_tooth_charm", name="Bear Tooth Charm", rarity="rare", slots=["unit"],
               text="+0|+2. Round End: If I'm Frostbitten or Stunned, grant me +2|+2.",
               look="a huge bear tooth on a leather cord", arch="empower", health=2,
               abilities=[re_(perm("self", 2, 2), cond=SLEEPING)])
ch.level_items = [(X + "barrow_cub", "base:item_padded_vest", "Your Barrow Cubs start with Padded Vest (+0|+3)"),
                  (X + "hibernate", "base:item_thrift_rune", "Your Hibernates start with Thrift Rune (cost 1 less)"),
                  (X + "cave_bear", "base:item_lean_build", "Your Cave Bears start with Lean Build (cost 1 less)"),
                  (X + "barrow_keeper", "base:item_padded_vest", "Your Barrow Keepers start with Padded Vest (+0|+3)"),
                  (X + "frost_bear", "base:item_giants_pulse", "Your Frost Bears start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Restless Bear", "A great bear in {adventure} will not sleep, and it is wrecking the valley.",
             "Ulla sang until it yawned. It sleeps now, and it will wake twice the size."),
            ("Barrow Robbers", "Robbers have broken into a barrow in {adventure}, looking for gold.",
             "They found a bear instead. Ulla let them run before she woke it all the way."),
            ("The Early Thaw", "A warm wind in {adventure} is waking the bears too soon.",
             "Ulla turned the wind back with a lullaby, and the bears slept on until true spring."),
            ("Mother of Bears", "The oldest bear of the north is ready to wake in {adventure}.",
             "It woke as big as a hill and walked beside Ulla all the way home.")]
ch.look = ("an old woman in a heavy bearskin cloak with a staff of antler, frost in her long grey hair",
           "snowy barrow mounds in a birch forest at dusk")
ch.final_look = "the old woman riding a giant white bear out of a barrow into the spring sun"
ch.star_motif = "a sleeping bear curled under a crescent moon"
ch.relic_look = "an old iron lantern with blue frost light inside, hung on an antler"

# =====================================================================================================================
# 13. Sigrun Ice-Reader (Frostmere): Augury, cards that pay out when the top card of your deck is the type they name.
# =====================================================================================================================
TOP_UNIT = cond("top_card_type", card_type="unit")
TOP_SPELL = cond("top_card_type", card_type="spell")
B.keyword("augury", "Augury", "My Augury clause pays out when the top card of your deck is the type it names.",
          glyph="an eye reflected in a disc of clear ice", look="halo", ai_value=0.5)
AU = X + "augury"
# Sigrun rework (2026-12-07): the lake never runs dry, and a spell on top freezes the strongest enemy.
LOW_DECK = cmp({"count": "deck"}, "<=", 5)
REFILL = rs(op("shuffle_into_deck", card=X + "glimpse", count=3), cond=LOW_DECK)
ch = B.champion("sigrun", "Sigrun Ice-Reader", "Ice-Reader", FM, "the Mirror Lake",
                "Sigrun reads the future in the ice of the Mirror Lake. She does not see everything, only what is "
                "coming next, but she has never once been wrong about that.",
                "tempo", ["engine", "spells"], "intermediate", ["engine", "spells"], "rimeborn", "eye")
B.form("sigrun", "Sigrun Ice-Reader", 3, 2, 4, [AU],
       "Round Start: Foresee 2. If the top card is a unit, grant me +1|+1 and add 1 Augury. With 5 or fewer cards left, "
       "shuffle 3 Glimpses into your deck. Level up: 6 Auguries.",
       [rs(foresee(2)), rs(perm("self", 1, 1), ctr("auguries"), cond=TOP_UNIT), REFILL],
       "a young seer with silver hair kneeling on a frozen lake, reading shapes in the ice",
       level_up=lu("auguries", 6, "sigrun_2"))
B.form("sigrun_2", "Sigrun, Reader of Ice", 3, 3, 5, [AU],
       "Round Start: Foresee 2. Unit on top: allies get +1|+0. Spell on top: deal 2 to the strongest enemy, "
       "Frostbite it. Low deck: shuffle in 3 Glimpses. Level up: 14 Auguries.",
       [rs(foresee(2)), rs(perm("all_allies", 1, 0), ctr("auguries"), cond=TOP_UNIT),
        rs(dmg("strongest_enemy", 2), frost("strongest_enemy"), ctr("auguries"), cond=TOP_SPELL), REFILL],
       "the seer standing on the lake as images of what is coming rise from the ice around her",
       level_up=lu("auguries", 14, "sigrun_3"))
B.form("sigrun_3", "Sigrun, Who Sees the Thaw", 3, 5, 6, [AU, "spellshield"],
       "Round Start: Foresee 3. Unit on top: allies get +1|+1. Spell on top: deal 3 to the strongest enemy and "
       "Frostbite it. Low deck: shuffle in 3 Glimpses.",
       [rs(foresee(3)), rs(perm("all_allies", 1, 1), cond=TOP_UNIT),
        rs(dmg("strongest_enemy", 3), frost("strongest_enemy"), cond=TOP_SPELL), REFILL],
       "the seer with eyes of clear ice over a frozen lake that shows the whole battlefield")
B.unit("lake_watcher", "Lake Watcher", 1, 1, 2, [AU], "When summoned: If the top card of your deck is a unit, grant me +2|+1.",
       [ab("on_summon", perm("self", 2, 1), ctr("auguries"), cond=TOP_UNIT)], "common",
       "a child staring into a hole in the ice")
B.unit("ice_reader_novice", "Ice-Reader Novice", 2, 2, 3, [AU],
       "When summoned: Foresee 2. If the top card is a spell, draw 1.",
       [ab("on_summon", foresee(2)), ab("on_summon", draw(1), ctr("auguries"), cond=TOP_SPELL)], "common",
       "a novice seer in a white hood tracing patterns on a frozen pond")
B.unit("mirror_lake_guard", "Mirror Lake Guard", 3, 3, 4, [AU],
       "Round Start: If the top card of your deck is a unit, grant me +1|+1. Low deck: shuffle in 2 Glimpses.",
       [rs(perm("self", 1, 1), ctr("auguries"), cond=TOP_UNIT),
        rs(op("shuffle_into_deck", card=X + "glimpse", count=2), cond=LOW_DECK)], "common",
       "a guard whose shield is polished like ice")
B.spell("glimpse", "Glimpse", 1, "burst", "Foresee 3. If the top card is a spell, draw 1.",
        [foresee(3), when(op("sequence", effects=[draw(1), ctr("auguries")]), TOP_SPELL)], "common",
        "a face reflected in a shard of ice, showing a different face")
B.spell("read_the_ice", "Read the Ice", 2, "fast", "Deal 2 to an enemy. If the top card of your deck is a spell, deal 4 instead.",
        [when(dmg("chosen", 2), NOT(TOP_SPELL)), when(op("sequence", effects=[dmg("chosen", 4), ctr("auguries")]), TOP_SPELL)],
        "common", "cracks running across a frozen lake toward a soldier", target="enemy_unit")
B.spell("foretold_strength", "Foretold Strength", 2, "burst", "Grant an ally +2|+2. If the top card of your deck is a unit, also Barrier.",
        [perm("chosen", 2, 2), when(op("sequence", effects=[grant("chosen", "barrier", "round"), ctr("auguries")]), TOP_UNIT)],
        "rare", "a warrior glowing as an image of her future self appears beside her", target="ally_unit")
B.unit("seer_of_the_north", "Seer of the North", 4, 3, 5, [AU],
       "When summoned: Foresee 3. If the top card is a unit, summon a Lake Watcher.",
       [ab("on_summon", foresee(3)), ab("on_summon", summon(X + "lake_watcher"), ctr("auguries"), cond=TOP_UNIT)],
       "rare", "an old blind seer whose eyes reflect a frozen lake")
B.unit("fate_bound_jarl", "Fate-Bound Jarl", 6, 6, 6, [AU],
       "When summoned: If the top card of your deck is a unit, Rally.",
       [ab("on_summon", rally(), ctr("auguries"), cond=TOP_UNIT)], "epic", "a jarl in a winged helm whose fate is carved on his shield")
B.champion_spell("ice_readers_vision", "Ice-Reader's Vision", 2, "fast",
                 "Foresee 3. Draw 1. If the top card is a unit, grant all allies +1|+0 this round.",
                 [foresee(3), draw(1), when(temp("all_allies", 1, 0), TOP_UNIT)],
                 "the seer's eyes glowing as a vision of the battle spreads across the ice")
B.unit("ice_fisher", "Ice Fisher", 1, 1, 2, [], "When summoned: Foresee 2.",
       [ab("on_summon", foresee(2))], "common", "an old fisher sitting on a stool beside a hole in the ice", support=True)
B.spell("cold_omen", "Cold Omen", 1, "burst", "Foresee 2. Draw 1.", [foresee(2), draw(1)], "common",
        "a raven landing on a frozen branch at dawn", support=True)
B.unit("frost_oracle", "Frost Oracle", 3, 3, 3, [], "Round Start: Foresee 2.",
       [rs(foresee(2))], "rare", "an oracle surrounded by floating shards of ice", support=True)
B.spell("what_comes_next", "What Comes Next", 3, "slow", "Draw 2. Foresee 2.", [draw(2), foresee(2)], "rare",
        "a pair of hands lifting a disc of clear ice to the moon", support=True)
ch.deck = {X + "sigrun": 2, X + "ice_readers_vision": 2, X + "lake_watcher": 2, X + "ice_reader_novice": 2,
           X + "mirror_lake_guard": 2, X + "glimpse": 2, X + "read_the_ice": 2, X + "foretold_strength": 2,
           X + "ice_fisher": 2, X + "cold_omen": 2}
ch.reward_cards = [X + "seer_of_the_north", X + "fate_bound_jarl", X + "frost_oracle"]
ch.stars = {
    1: S("Clear Ice", "Game Start: Add 2 Auguries. Round Start: Foresee 1 more.",
         gs(ctr("auguries", 2)), rs(foresee(2))),
    2: S("Seer's Gift", "Game Start: Gain 1 mana gem and create a Glimpse in hand.",
         gs(gem(), create(X + "glimpse"))),
    3: S("Long Sight", "Game Start: Add 4 Auguries. Round Start: Foresee 3.",
         gs(ctr("auguries", 4)), rs(foresee(3))),
    4: S("True Omens", "Round Start: If the top card of your deck is a unit, grant your allies +1|+0.",
         rs(perm("all_allies", 1, 0), cond=TOP_UNIT)),
    5: S("Rimeborn Seers", "Your Rimeborn allies get +1|+1 when summoned if the top card of your deck is a unit.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=[cond("event_card_subtype", subtype="rimeborn"), TOP_UNIT])),
    6: S("The Thaw Foretold", "Round Start: If the top card of your deck is a spell, draw it and it costs 0 this round.",
         rs(draw(1), op("reduce_cost", cards="newest_hand_card", amount=99), cond=TOP_SPELL)),
}
ch.sig = ("Disc of Clear Ice", 1, 1, ["spellshield"])
ch.relic = ("Mirror Lake Shard", "Round Start: If the top card of your deck is a unit, grant your strongest ally +1|+1.",
            [rs(perm("strongest_ally", 1, 1), cond=TOP_UNIT)])
ch.mark3 = ("Mark of the Ice-Reader", "She only sees what comes next. It is enough.",
            "When you Foresee, grant your weakest ally +1|+0.",
            [ab("foreseen", perm("weakest_ally", 1, 0))])
ch.mark6 = ("Mark of the Mirror Lake", "The lake has never been wrong.",
            "Round Start: If the top card of your deck is a spell, deal 2 to all enemies.",
            [rs(dmg("all_enemies", 2), cond=TOP_SPELL)])
ch.item = dict(slug="seers_lens", name="Seer's Lens", rarity="rare", slots=["unit"],
               text="When summoned: Foresee 2. If the top card is a unit, grant me +1|+1.",
               look="a round lens of clear ice in a silver frame", arch="engine",
               abilities=[ab("on_summon", foresee(2)), ab("on_summon", perm("self", 1, 1), cond=TOP_UNIT)])
ch.level_items = [(X + "lake_watcher", "base:item_whetstone", "Your Lake Watchers start with Whetstone (+2|+0)"),
                  (X + "glimpse", "base:item_insight_rune", "Your Glimpses start with Insight Rune"),
                  (X + "ice_reader_novice", "base:item_padded_vest", "Your Ice-Reader Novices start with Padded Vest (+0|+3)"),
                  (X + "read_the_ice", "base:item_thrift_rune", "Your Read the Ices start with Thrift Rune (cost 1 less)"),
                  (X + "mirror_lake_guard", "base:item_giants_pulse", "Your Mirror Lake Guards start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Clouded Ice", "The ice of {adventure} shows nothing but fog. Sigrun goes to clear it.",
             "Something below the ice was breathing on it. Sigrun asked it politely to stop."),
            ("The False Seer", "A seer in {adventure} sells futures that never come true.",
             "Sigrun told him what would happen next. It did, and he left town."),
            ("Two Futures", "In {adventure} the ice shows two futures at once, and they are fighting.",
             "Sigrun chose the kinder one. The other cracked and sank."),
            ("The Thaw", "The ice of the Mirror Lake shows a spring that never comes. The answer is in {adventure}.",
             "The thaw came the next morning, exactly as Sigrun had seen it.")]
ch.look = ("a young seer woman with silver hair and pale eyes, a white hooded cloak and a disc of clear ice",
           "a huge frozen lake under the northern lights, mountains reflected in the ice")
ch.final_look = "the seer with eyes of clear ice over a frozen lake that shows the whole battlefield"
ch.star_motif = "an eye reflected in a disc of clear ice"
ch.relic_look = "a sharp shard of mirror-clear ice reflecting stars"

# =====================================================================================================================
# General reward cards (reward_pool: every adventure's card pool), two per champion, in each champion's theme.
# =====================================================================================================================
B.use("isveig")
B.unit("rimebound_raider", "Rimebound Raider", 2, 2, 3, [], "When summoned: Give the weakest enemy 1 Rime.",
       [ab("on_summon", stacks("weakest_enemy", RI, 1))], "common", "a raider in white furs with frost on his axe",
       general=True)
B.spell("bitter_wind", "Bitter Wind", 2, "fast", "Frostbite an enemy. Deal 1 to it.", [frost("chosen"), dmg("chosen", 1)],
        "common", "a howling white wind tearing across a snowfield", target="enemy_unit", general=True)
B.use("brynja")
B.unit("wandering_skald", "Wandering Skald", 3, 3, 3, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common", "a skald with a harp walking a snowy mountain path",
       general=True)
B.spell("battle_hymn", "Battle Hymn", 3, "slow", "Grant all allies +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "rare", "warriors singing as they march into battle", general=True)
B.use("tharald")
B.unit("runestone_bearer", "Runestone Bearer", 2, 2, 3, [], "When summoned: Grant me Spellshield.",
       [ab("on_summon", grant("self", "spellshield"))], "common", "a warrior carrying a small rune stone on her back",
       general=True)
B.spell("rune_flare", "Rune Flare", 1, "burst", "Deal 1 to an enemy. Draw 1.", [dmg("chosen", 1), draw(1)], "common",
        "a rune flaring bright as a struck match", target="enemy_unit", general=True)
B.use("ulla")
B.unit("snowfield_bear", "Snowfield Bear", 3, 3, 4, [SL], "", [], "common", "a bear lumbering across a snowfield",
       general=True, subtypes=["beast"])
B.spell("winter_rest", "Winter Rest", 1, "burst", "Frostbite an ally and grant it +1|+3.",
        [frost("chosen"), perm("chosen", 1, 3)], "common", "a soldier asleep in the snow under a fur", target="ally_unit",
        general=True)
B.use("sigrun")
B.unit("omen_reader", "Omen Reader", 2, 2, 2, [], "When summoned: Foresee 2. Draw 1.",
       [ab("on_summon", foresee(2), draw(1))], "common", "a hooded reader turning over carved bones", general=True)
B.spell("foretold_strike", "Foretold Strike", 3, "fast", "Deal 3 to an enemy. Foresee 2.",
        [dmg("chosen", 3), foresee(2)], "common", "a spear thrown at the spot an enemy is about to step",
        target="enemy_unit", general=True)

# =====================================================================================================================
# Support cards 5-8 (eight per champion; the starting deck uses two of them).
# =====================================================================================================================
B.use("isveig")
B.unit("ice_crowned_guard", "Ice-Crowned Guard", 3, 3, 4, ["tough"], "When summoned: Give the strongest enemy 1 Rime.",
       [ab("on_summon", stacks("strongest_enemy", RI, 1))], "common", "a royal guard in armour of blue ice",
       support=True)
B.spell("frozen_court", "Frozen Court", 3, "slow", "Frostbite the 2 weakest enemies. Draw 1.",
        [frost("weakest_enemy"), frost("weakest_enemy"), draw(1)], "common", "a frozen throne room full of ice statues",
        support=True)
B.unit("winters_hand", "Winter's Hand", 5, 4, 6, [], "When summoned: The enemy discards 1 card. Give the strongest enemy 2 Rime.",
       [ab("on_summon", op("discard", amount=1, side="enemy", pick="random"), stacks("strongest_enemy", RI, 2))], "rare",
       "a tall pale knight whose hand freezes whatever it touches", support=True)
B.spell("black_ice", "Black Ice", 4, "slow", "Kill an enemy with 3 or less Power.", [op("kill", target="chosen", max_power=3)], "epic",
        "a soldier slipping on black ice and shattering", target="enemy_unit", support=True)
B.use("brynja")
B.unit("drum_skald", "Drum Skald", 2, 2, 3, [SA], "", [], "common", "a skald pounding a big drum on a longship",
       support=True)
B.spell("rallying_verse", "Rallying Verse", 3, "slow", "Rally. Grant all allies +1|+0 this round.",
        [rally(), temp("all_allies", 1, 0)], "rare", "warriors turning back toward the enemy as a song rises",
        support=True)
B.spell("frost_chant", "Frost Chant", 2, "fast", "Frostbite an enemy. Grant an ally +1|+1.",
        [frost("chosen2"), perm("chosen", 1, 1)], "common", "a chant turning to frost in the air between two warriors",
        targets=["ally_unit", "enemy_unit"], support=True)
B.unit("saga_keeper", "Saga Keeper", 4, 3, 5, [SA], "When summoned: Conjure a spell.",
       [ab("on_summon", op("conjure", card_type="spell"))], "rare", "an old skald holding a huge book of sagas",
       support=True)
B.use("tharald")
B.unit("rune_wolf_pack", "Rune Wolf Packleader", 3, 3, 3, [], "When summoned: Summon a Rune Wolf.",
       [ab("on_summon", summon(X + "rune_wolf"))], "common", "a big grey wolf leading a pack with glowing runes",
       support=True, subtypes=["beast"])
B.spell("etch", "Etch", 1, "burst", "Grant an ally +1|+1. Draw 1.",
        [perm("chosen", 1, 1), draw(1)], "common", "a rune scratched into a spear shaft", target="ally_unit",
        support=True)
B.unit("rune_golem", "Rune Golem", 5, 5, 5, [RN], "When summoned: Grant me Spellshield.",
       [ab("on_summon", grant("self", "spellshield"))], "rare", "a golem of stacked stones held together by runes",
       support=True)
B.spell("five_fold_ward", "Five-Fold Ward", 3, "slow", "Grant all allies Spellshield and +0|+1.",
        [grant("all_allies", "spellshield"), perm("all_allies", 0, 1)], "rare",
        "five runes glowing over a shield wall", support=True)
B.use("ulla")
B.unit("barrow_wolf", "Barrow Wolf", 2, 3, 2, [], "When summoned: Frostbite the weakest enemy.",
       [ab("on_summon", frost("weakest_enemy"))], "common", "a grey wolf guarding a snowy barrow", support=True,
       subtypes=["beast"])
B.spell("bears_embrace", "Bear's Embrace", 2, "fast", "Grant an ally +2|+2.", [perm("chosen", 2, 2)],
        "common", "a huge bear wrapping its arms around a warrior", target="ally_unit", support=True)
B.unit("sleeping_giant", "Sleeping Giant", 6, 6, 8, [SL], "When summoned: Stun me.", [ab("on_summon", stun("self"))],
       "rare", "a giant asleep against a mountain, snow on his shoulders", support=True, subtypes=["giant"])
B.spell("first_light_of_spring", "First Light of Spring", 4, "slow", "Grant all allies +1|+1. Grant each Frostbitten ally +1|+1 more.",
        [perm("all_allies", 1, 1), perm("frostbitten_allies", 1, 1)], "rare",
        "the first sunbeam of spring falling on a sleeping bear", support=True)
B.use("sigrun")
B.unit("raven_watcher", "Raven Watcher", 2, 2, 2, ["elusive"], "When summoned: Foresee 2.",
       [ab("on_summon", foresee(2))], "common", "a raven perched on a frozen spear", support=True)
B.spell("sign_in_the_ice", "Sign in the Ice", 2, "burst", "Foresee 3. If the top card is a unit, grant your champions +1|+1.",
        [foresee(3), when(perm("ally_champions", 1, 1), TOP_UNIT)], "common", "a rune shape appearing in cracking ice",
        support=True)
B.unit("lake_oracle", "Lake Oracle", 4, 3, 5, [AU], "When summoned: Draw 1. If the top card is a spell, draw 1 more.",
       [ab("on_summon", draw(1)), ab("on_summon", draw(1), cond=TOP_SPELL)], "rare",
       "an oracle rising from a hole in a frozen lake", support=True)
B.spell("seen_it_coming", "Seen It Coming", 3, "fast", "Deal 3 to an enemy. Foresee 2.",
        [dmg("chosen", 3), foresee(2)], "rare", "a seer stepping aside as an arrow flies past", target="enemy_unit",
        support=True)
