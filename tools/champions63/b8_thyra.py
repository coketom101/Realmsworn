"""Thyra Glasswinter, the Tomb-Singer (Frostmere, Expansion 1; Thomas 2026-12-07: an ice witch in the playstyle of
Frostbite control, cheap frozen giants, a colossus and a deck attack that wins). Every card, number and word is our own.
Rework 2026-12-08 (Thomas): her plan is Glacier Tombs, 9-mana countdown landmarks that open into 8|8 Tomb Giants, made
and discounted by Thyra, Tomb-Wright, her stars, relic and Mark; Melt also counts the tombs down. Two giants rising level
her and raise Hrimgard, whose wake leaves the enemy 3 cards. Rimehide and the 1-damage storms stay as a bonus only.

Engine words (tests/suites/thyra_thaw.gd): trigger on_stacks_gone (a unit's last stack of a keyword is gone),
keywords.json "loss_counter" (Thaw lost counts as Meltwater), op mill `bottom` + `leave` (Bury)."""
from champions63.core import (Batch, S, ab, op, cond, cmp, NOT, C, N, perm, grant, dmg, draw, summon, create, ctr,
                              frost, OTHER)

B = Batch("expansion1", "b8")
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


# =====================================================================================================================
# Thyra Glasswinter, the Tomb-Singer (Frostmere): Sleepers wake as giants when their Thaw melts; Frostbite melts it
# faster. Hrimgard, the Glacier Colossus, buries the enemy deck by Meltwater. WIN: Round End, Hrimgard awake beside
# Thyra's final form and 3 or fewer cards in the enemy deck.
# =====================================================================================================================
TH = X + "thaw"
B.keyword("thaw", "Thaw", "Round Start: 1 Thaw melts. When the last one melts, I wake.",
          [rs(op("add_stacks", target="self", keyword=TH, amount=-1))],
          glyph="a giant's eye opening inside a block of blue ice", look="mist", stacking=True, ai_value=-0.4)
B.keywords[-1]["loss_counter"] = "meltwater"
MW = C("meltwater")
WOKEN = cmp({"stacks": TH}, "<=", 0)


def melt(n=1):
    """Melt n: your allies with Thaw lose n Thaw (each counts as Meltwater) and your Glacier Tombs count down n.
    Two ops, so call sites unpack it: ab(..., *melt())."""
    return (op("add_stacks", target="all_allies", keyword=TH, amount=-n, with_keyword=TH), tick(n))


def tick(n=1):
    """The tomb half of Melt: your countdown landmarks count down n."""
    return op("advance_countdown", target="all_ally_landmarks", amount=n)


def bury(n, leave=0):
    e = op("mill", amount=n, side="enemy", bottom=True)
    if leave:
        e["leave"] = leave
    return e


def wake(into, *before):
    """A Sleeper's wake: its own effects, count it, then become the giant."""
    return ab("on_stacks_gone", *before, ctr("giants_risen"), op("transform", target="self", card=X + into),
              cond=WOKEN)


SLEEPER = ["immobile", TH]
B.keyword("rimehide", "Rimehide", "When I survive damage: Grant me +2|+2.", [ab("on_survive_damage", perm("self", 2, 2))],
          glyph="a crack in a shield of ice sealing over with a thicker new layer", look="mist", ai_value=1.5)
RH = X + "rimehide"
HRIM = X + "hrimgard"
RAISE = summon(HRIM)
TOMB = X + "glacier_tomb"


def cheaper_tombs(n):
    """Your Glacier Tombs in hand cost n less."""
    return op("reduce_cost", cards="hand", amount=n, card=TOMB)


MAKE_TOMB = create(TOMB)
ch = B.champion("thyra", "Thyra Glasswinter", "Tomb-Singer", FM, "the Hollow Glacier",
                "Thyra raises tombs of glacier ice and sings to the giants asleep inside them. The ice keeps everything "
                "it swallows, and when her song ends, it gives the giants back.",
                "control", ["engine", "removal", "alt_win"], "expert", ["landmarks", "giants", "lockdown"], "witch",
                "snowflake")
B.form("thyra", "Thyra Glasswinter", 4, 2, 5, [RH],
       "When summoned: Create a Glacier Tomb in hand. Your Glacier Tombs in hand cost 4 less. When you Frostbite an "
       "enemy: Melt 1. Level up: 2 of your giants rise.",
       [ab("on_summon", MAKE_TOMB, cheaper_tombs(4)), ab("enemy_frostbitten", *melt())],
       "a pale ice witch in a long white cloak singing, blue light rising from a glacier behind her",
       level_up=lu("giants_risen", 2, "thyra_2"))
B.form("thyra_2", "Thyra, Glacier-Caller", 4, 3, 6, [RH],
       "When I level up: Raise Hrimgard and create a Glacier Tomb. Round Start: Frostbite the strongest enemy. When "
       "you Frostbite an enemy: Melt 1. Level up: Hrimgard wakes.",
       [ab("champion_levels_up", RAISE, MAKE_TOMB, cond=NOT(OTHER), per_game=1), rs(frost("strongest_enemy")),
        ab("enemy_frostbitten", *melt())],
       "the ice witch with arms raised as a colossal frozen face rises out of a glacier behind her",
       level_up=lu("colossus_woken", 1, "thyra_3"))
B.form("thyra_3", "Thyra, Voice of the Deep Ice", 4, 4, 8, [RH, "tough"],
       "Round Start: Frostbite the 2 strongest enemies. When you Frostbite an enemy: Melt 1. With me here, an awake "
       "Hrimgard wins if the enemy deck has 3 or fewer cards.",
       [rs(frost("strongest_enemy"), frost("strongest_enemy")), ab("enemy_frostbitten", *melt())],
       "the ice witch standing on the shoulder of an awakened glacier colossus over a buried frozen army")
B.unit("hrimgard", "Hrimgard, Asleep in the Glacier", 8, 0, 10, ["immobile", "tough", TH],
       "When I wake: Bury 2 cards from the bottom of the enemy deck per Meltwater, never below 3 cards. Then I "
       "become Hrimgard, the Glacier Colossus.",
       [ab("on_stacks_gone", ctr("colossus_woken"), bury({"mul": [MW, 2]}, 3),
           op("transform", target="self", card=X + "hrimgard_awake"), cond=WOKEN)],
       "epic", "a colossal giant's face and hands frozen inside a cliff of blue glacier ice", token=True,
       stacks={TH: 6}, subtypes=["giant"])
B.unit("hrimgard_awake", "Hrimgard, the Glacier Colossus", 8, 12, 12, ["overwhelm"],
       "Round Start: Bury the bottom card of the enemy deck. Round End: If Thyra's final form is here and the enemy "
       "deck has 3 or fewer cards, you win.",
       [rs(bury(1)),
        re_(op("win_game", reason="The glacier closed over them"),
            cond=[cond("champion_on_board", card=X + "thyra_3"), cmp(N("enemy_deck"), "<=", 3)])],
       "epic", "a colossal giant of blue glacier ice breaking free, chunks of ice falling from its shoulders",
       token=True, subtypes=["giant"])
B.unit("glacier_sleeper", "Glacier Sleeper", 2, 0, 4, SLEEPER, "When I wake, I become a Risen Ice Giant.",
       [wake("risen_ice_giant")], "common", "a huge sleeping giant curled up inside a block of glacier ice",
       stacks={TH: 3}, subtypes=["giant"])
B.unit("risen_ice_giant", "Risen Ice Giant", 2, 8, 8, [RH], "", [], "common",
       "a giant of ice and stone shaking off frost as it stands up", token=True, subtypes=["giant"])
B.unit("rimelocked_mammoth", "Rime-Locked Mammoth", 1, 0, 3, SLEEPER, "When I wake, I become a Woken Mammoth.",
       [wake("woken_mammoth")], "common", "a woolly mammoth frozen mid-stride in a wall of ice", stacks={TH: 2},
       subtypes=["beast"])
B.unit("woken_mammoth", "Woken Mammoth", 1, 5, 5, [RH, "tough"], "", [], "common",
       "a woolly mammoth bursting out of the ice with a furious trumpet", token=True, subtypes=["beast"])
B.unit("icelocked_jarl", "Ice-Locked Jarl", 4, 0, 6, SLEEPER,
       "When I wake: Frostbite all enemies. Then I become Jarl of the Old Ice.",
       [wake("jarl_of_the_old_ice", frost("all_enemies"))], "rare",
       "an ancient giant king on a throne, frozen solid in a glacier", stacks={TH: 3}, subtypes=["giant"])
B.unit("jarl_of_the_old_ice", "Jarl of the Old Ice", 4, 9, 7, [RH, "overwhelm"], "", [], "rare",
       "an ancient giant king with a crown of icicles raising a frozen axe", token=True, subtypes=["giant"])
B.unit("icebound_troll", "Ice-Bound Troll", 3, 0, 5, SLEEPER, "When I wake, I become a Thawed Troll.",
       [wake("thawed_troll")], "rare", "a hulking troll frozen in a block of ice with its mouth open", stacks={TH: 3},
       subtypes=["giant"])
B.unit("thawed_troll", "Thawed Troll", 3, 6, 6, [RH, "regeneration"], "", [], "rare",
       "a hulking blue troll roaring as ice cracks off its arms", token=True, subtypes=["giant"])
B.spell("thaw_song", "Thaw Song", 1, "burst", "Melt 1. Draw 1.", [*melt(), draw(1)], "common",
        "a witch humming as icicles drip and crack around her")
B.spell("hailfall", "Hailfall", 1, "fast", "Deal 1 to all units. Your allies take no damage from it but still count as "
        "surviving it. Melt 1.", [dmg("all_units", 1, spare_allies=True), *melt()], "common",
        "hailstones the size of fists hammering a battlefield, a witch standing calm in the middle")
B.spell("shardstorm", "Shardstorm", 3, "slow", "Deal 1 to all units. Your allies take no damage from it but still "
        "count as surviving it. Frostbite all enemies.", [dmg("all_units", 1, spare_allies=True), frost("all_enemies")], "rare",
        "a whirling storm of ice shards tearing across a battlefield under a white sky")
B.spell("hoarfrost_lance", "Hoarfrost Lance", 2, "fast", "Deal 2 to an enemy and Frostbite it.",
        [dmg("chosen", 2), frost("chosen")], "common", "a spear of white frost piercing a soldier's shield",
        target="enemy_unit")
B.spell("avalanche_hymn", "Avalanche Hymn", 5, "slow", "Frostbite all enemies. Melt 1.",
        [frost("all_enemies"), *melt()], "rare", "a witch's song bringing a wall of snow down a mountain onto an army")
B.unit("deep_ice_chorister", "Chorister of the Deep Ice", 3, 2, 4, [],
       "When summoned: Frostbite the strongest enemy and Melt 1.",
       [ab("on_summon", frost("strongest_enemy"), *melt())], "common",
       "a hooded singer in white furs, her breath freezing in the air as she sings", subtypes=["witch"])
B.landmark("hollow_glacier", "The Hollow Glacier", 3, "Round Start: Melt 1. Round End: Bury 1 card from the bottom "
           "of the enemy deck.", [rs(*melt()), re_(bury(1))], "rare",
           "a vast hollow glacier with dark shapes of giants sleeping inside the ice")
B.spell("call_of_the_deep_ice", "Call of the Deep Ice", 7, "slow", "Raise Hrimgard on your board. Melt 2.",
        [RAISE, *melt(2)], "epic", "a witch singing to a cliff of ice as a colossal frozen hand pushes out of it")
B.spell("the_long_burial", "The Long Burial", 6, "slow", "Bury 1 card from the bottom of the enemy deck for every 2 "
        "Meltwater, leaving at least 3. Draw 1.", [bury({"div": [MW, 2]}, 3), draw(1)], "epic",
        "snow and ice pouring over a battlefield, burying banners and weapons")
B.landmark("glacier_tomb", "Glacier Tomb", 9, "When summoned: Frostbite all enemies. When my countdown ends: Summon a "
           "Tomb Giant. Melt counts me down too.",
           [ab("on_summon", frost("all_enemies")),
            ab("on_countdown", ctr("giants_risen"), summon(X + "tomb_giant"))], "rare",
           "a tall tomb of blue glacier ice with runes carved into it and a giant's shadow asleep inside",
           countdown=3)
B.unit("tomb_giant", "Tomb Giant", 9, 8, 8, [RH, "overwhelm"], "When summoned: Bury 2 cards from the bottom of the "
       "enemy deck.", [ab("on_summon", bury(2))], "rare",
       "a towering giant of ice and stone stepping out of a shattered glacier tomb", token=True, subtypes=["giant"])
B.landmark("crypt_of_the_frost_king", "Crypt of the Frost King", 9, "When summoned: Melt 2. When my countdown ends: "
           "Summon 2 Tomb Giants.", [ab("on_summon", *melt(2)),
                                     ab("on_countdown", ctr("giants_risen", 2), summon(X + "tomb_giant", 2))], "epic",
           "a vast crypt carved into a glacier, two giant kings asleep in the ice behind a frozen gate",
           countdown=4)
B.unit("tomb_wright", "Tomb-Wright", 3, 2, 4, [], "When summoned: Create a Glacier Tomb in hand. Your Glacier Tombs "
       "in hand cost 2 less.", [ab("on_summon", MAKE_TOMB, cheaper_tombs(2))], "common",
       "a broad-shouldered ice mason in white furs carving runes into a block of glacier ice", subtypes=["witch"])
B.champion_spell("glacier_hymn", "Glacier Hymn", 3, "fast", "Frostbite an enemy. Melt 2.", [frost("chosen"), *melt(2)],
                 "the ice witch singing a single high note as a glacier cracks open", target="enemy_unit")

# Support cards (Thyra's runs only): eight.
B.unit("rimeheart_apprentice", "Rimeheart Apprentice", 1, 1, 2, [], "When summoned: Melt 1.",
       [ab("on_summon", *melt())], "common", "a young witch apprentice with frost in her hair warming her hands",
       support=True, subtypes=["witch"])
B.spell("cold_patience", "Cold Patience", 2, "burst", "Melt 1. Grant your allies with Thaw +0|+2.",
        [*melt(), perm("all_allies", 0, 2, with_keyword=TH)], "common", "snow settling softly on a frozen giant's head",
        support=True)
B.unit("glacier_hound", "Glacier Hound", 2, 3, 2, [], "When summoned: Frostbite a random enemy and Melt 1.",
       [ab("on_summon", frost("random_enemy"), *melt())], "common", "a white hound with icicle fur howling at a glacier",
       support=True, subtypes=["beast"])
B.unit("snowbound_ogre", "Snowbound Ogre", 2, 0, 4, SLEEPER, "When I wake, I become a Woken Ogre.",
       [wake("woken_ogre")], "common", "an ogre asleep under a snowdrift with only its nose showing", stacks={TH: 2},
       support=True, subtypes=["giant"])
B.unit("woken_ogre", "Woken Ogre", 2, 6, 5, [RH], "", [], "common", "a grumpy ogre rising from a snowdrift with a club",
       token=True, subtypes=["giant"])
B.spell("buried_in_snow", "Buried in Snow", 2, "slow", "Bury 3 cards from the bottom of the enemy deck. Melt 1.",
        [bury(3), *melt()], "rare", "a heavy snowfall covering a pile of weapons and banners", support=True)
B.unit("tomb_ice_matron", "Tomb-Ice Matron", 5, 3, 6, [], "When summoned: Frostbite all enemies with 3 or less Power "
       "and create a Glacier Tomb in hand.", [ab("on_summon", frost("all_enemies", max_power=3), MAKE_TOMB)], "rare",
       "a tall old witch with a staff of black ice leading a frozen procession", support=True, subtypes=["witch"])
B.landmark("sleepers_shrine", "Sleepers' Shrine", 1, "When you summon an ally with Thaw: Melt 1 and draw 1 (draw "
           "once a round).",
           [ab("ally_summoned", *melt(), cond=cond("event_unit_has_keyword", keyword=TH)),
            ab("ally_summoned", draw(1), cond=cond("event_unit_has_keyword", keyword=TH), per_round=1)], "rare",
           "a small stone shrine with blue candles in front of a glacier wall", support=True)
B.spell("frost_shatter", "Frost Shatter", 4, "fast", "Deal 3 to an enemy and Frostbite it. Melt 1.",
        [dmg("chosen", 3), frost("chosen"), *melt()], "rare", "a frozen soldier cracking into shards of ice",
        target="enemy_unit", support=True)

ch.deck = {X + "thyra": 2, X + "glacier_hymn": 2, X + "glacier_sleeper": 2, X + "rimelocked_mammoth": 2,
           X + "icelocked_jarl": 2, X + "thaw_song": 2, TOMB: 2, X + "avalanche_hymn": 2,
           X + "deep_ice_chorister": 2, X + "tomb_wright": 2}
ch.reward_cards = [X + "crypt_of_the_frost_king", X + "hollow_glacier", X + "hailfall", X + "shardstorm",
                   X + "hoarfrost_lance", X + "icebound_troll", X + "call_of_the_deep_ice", X + "the_long_burial"]
ch.stars = {
    1: S("First Thaw", "Game Start: Add 3 Meltwater and create a Glacier Tomb in hand. Round Start: Melt 1.",
         gs(ctr("meltwater", 3), MAKE_TOMB), rs(*melt())),
    2: S("Winter's Patience", "Game Start: Gain 1 mana gem and create a Thaw Song in hand.",
         gs(gem(), create(X + "thaw_song"))),
    3: S("Deep Thaw", "Game Start: Add 6 Meltwater and create a Glacier Tomb in hand. Round Start: Melt 1 and "
         "Frostbite the weakest enemy.", gs(ctr("meltwater", 6), MAKE_TOMB), rs(*melt(), frost("weakest_enemy"))),
    4: S("Cold Sleep", "Game Start: Your Glacier Tombs cost 3 less, in hand and deck. When you summon an ally with "
         "Thaw, it loses 1 Thaw.",
         gs(op("reduce_cost", cards="hand", amount=3, card=TOMB, deck=True)),
         ab("ally_summoned", op("add_stacks", target="event_unit", keyword=TH, amount=-1),
            cond=cond("event_unit_has_keyword", keyword=TH))),
    5: S("Choir of the Deep", "When you summon an ally with Thaw, Frostbite the weakest enemy.",
         ab("ally_summoned", frost("weakest_enemy"), cond=cond("event_unit_has_keyword", keyword=TH))),
    6: S("The Glacier Remembers", "Game Start: Raise Hrimgard on your board. Round End: Bury the bottom card of the "
         "enemy deck.", gs(RAISE), re_(bury(1))),
}
ch.sig = ("Hoarfrost Circlet", 1, 2, ["tough"])
ch.sig_text = "+1|+2 and Tough. When you Frostbite an enemy: Grant me +1|+0."
ch.sig_abilities = [ab("enemy_frostbitten", perm("self", 1, 0))]
ch.relic = ("Meltwater Phial", "Game Start: Create a Glacier Tomb in hand. Your Glacier Tombs in hand cost 4 less. "
            "Round End: Melt 1.", [gs(MAKE_TOMB, cheaper_tombs(4)), re_(*melt())])
ch.mark3 = ("Mark of the Tomb-Singer", "The ice keeps what it swallows.",
            "When one of your countdowns ends: Create a Glacier Tomb in hand. Your Glacier Tombs in hand cost 4 less.",
            [ab("ally_countdown_completes", MAKE_TOMB, cheaper_tombs(4))])
ch.mark6 = ("Mark of the Deep Ice", "Under the glacier, everything waits.",
            "Round End: Frostbite the strongest enemy and Melt 2.", [re_(frost("strongest_enemy"), *melt(2))])
ch.item = dict(slug="sleepers_cradle", name="Sleeper's Cradle", rarity="rare", slots=["unit"],
               text="+0|+2. When summoned: Melt 1.", look="a cradle carved from blue glacier ice with frost runes",
               arch="lockdown", health=2, abilities=[ab("on_summon", *melt())])
ch.level_items = [(X + "glacier_sleeper", "base:item_padded_vest", "Your Glacier Sleepers start with Padded Vest (+0|+3)"),
                  (X + "thaw_song", "base:item_thrift_rune", "Your Thaw Songs start with Thrift Rune (cost 1 less)"),
                  (X + "tomb_wright", "base:item_padded_vest", "Your Tomb-Wrights start with Padded Vest (+0|+3)"),
                  (X + "avalanche_hymn", "base:item_thrift_rune", "Your Avalanche Hymns start with Thrift Rune (cost 1 less)"),
                  (X + "icelocked_jarl", "base:item_padded_vest", "Your Ice-Locked Jarls start with Padded Vest (+0|+3)")]
ch.story = [("The Cracked Glacier", "A glacier in {adventure} has cracked, and something inside it is singing back.",
             "It was a giant child, asleep for a thousand years. Thyra sang it back to sleep, very gently."),
            ("The Ice Thieves", "Miners in {adventure} are cutting the old ice and selling the giants inside.",
             "Thyra woke one of them. The miners have found other work."),
            ("The Warm Wind", "A warm wind blows over {adventure}, and the sleeping giants are waking too soon.",
             "Thyra stopped the wind with a single long note. The giants turned over and slept on."),
            ("The Last Burial", "An army marches on {adventure} to break the Hollow Glacier for good.",
             "Hrimgard woke. The army is still there, under the ice, and will be for a very long time.")]
ch.look = ("a pale ice witch with long white hair, a crown of frost and a long white cloak, singing with eyes closed",
           "a hollow glacier of blue ice with dark giant shapes asleep inside")
ch.final_look = "the ice witch standing on the shoulder of an awakened glacier colossus over a buried frozen army"
ch.star_motif = "a snowflake over a closed giant's eye"
ch.relic_look = "a small glass phial of glowing blue meltwater with a frost-rimed stopper"

# General cards (reward pool).
B.unit("glacier_pilgrim", "Glacier Pilgrim", 2, 2, 3, [], "When summoned: Grant your weakest other ally +0|+2.",
       [ab("on_summon", perm("weakest_other_ally", 0, 2))], "common",
       "a hooded pilgrim with a walking staff crossing a glacier in the wind", general=True, subtypes=["rimeborn"])
B.spell("biting_frost", "Biting Frost", 2, "fast", "Frostbite an enemy. Grant an ally +1|+1.",
        [frost("chosen"), perm("chosen2", 1, 1)], "common", "white frost creeping up a soldier's armour",
        targets=["enemy_unit", "ally_unit"], general=True)
