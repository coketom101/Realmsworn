"""Hinako Sorano, the Girl Who Became the Sky (Hikari Academy, Worlds Beyond; Thomas 2026-12-07: a schoolgirl who
rises through forms into an eternal goddess, her hair turning weightless and ethereal as she climbs; the goddess
should be broken, the deck must make her its centre and she is its only win condition).

An original character: a quiet first-year who trains alone on the shrine steps behind the school. Five forms, each
reached by one of two Trials (level_paths whose paths share the next form; whichever is done first wins):

    1 Hinako Sorano             survive damage twice  | block twice
    2 Hinako, Unbraided         kill 2 units          | strike the enemy Nexus twice
    3 Hinako, Lightwoven        receive 4 Devotions   | cast 3 spells
    4 Hinako, Skyborne          see 2 Round Ends      | strike with 12+ Power
    5 Hinako, Goddess of the Open Sky: 3 Divine Gifts every Round Start (a random keyword, +2|+2 when she already has
      it, stacking keywords stack); 1 Worship every Round End; 3 Worship wins.

Godspark (her keyword): she heals fully each time she rises. Devotions (pack subtype "devotion") are the cards that
buff her; each adds 1 Devotion while she is on the board. Units she picks up in a run arrive with a Devotee's Charm
(champion field unit_items, AdventureRun.roll_unit_item). Every piece of the kit lives in this block (see core.py)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, perm, temp, grant, heal, draw, summon,
                              create, ctr, OTHER)

B = Batch("beyond", "hinako")
B.pack_subtypes = [("devotion", "Devotion", "Devotions", ["Hikari Academy"],
                    "Cards that lift Hinako Sorano toward the sky: every Devotion buffs her and counts toward her "
                    "Trials while she is on the board.")]
X = "beyond:"
HA = "Hikari Academy"
FORMS = ["hinako", "hinako_2", "hinako_3", "hinako_4", "hinako_5"]
DEV = "devotion"


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gs(*e, **k):
    return ab("game_start", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def on_board(*forms):
    forms = forms or FORMS
    return cond("any", conditions=[cond("champion_on_board", card=X + f) for f in forms])


ON_BOARD = on_board()
GODDESS = cond("champion_on_board", card=X + "hinako_5")

# ------------------------------------------------------------------------------------------- keyword
GS = B.keyword("godspark", "Godspark",
               "I rise to my next form when I finish one of my Trials, keeping every buff and keyword. When I rise: "
               "I heal fully.",
               [ab("champion_levels_up", heal("self", 99), ctr("hinako_rises"), cond=NOT(OTHER))],
               glyph="a small spark of rose and teal light rising from an open palm", look="runes", ai_value=1.0)


def her(effect):
    """An effect aimed at Hinako: every ally with Godspark (only she has it)."""
    e = dict(effect)
    if e.get("target") in (None, "self"):
        e["target"] = "all_allies"
    e["with_keyword"] = GS
    return e


def devote(*effects):
    """A Devotion: the effects, then 1 Devotion toward her third Trial while she is on the board."""
    out = []
    for e in effects:
        out += e if isinstance(e, list) else [e]
    return out + [when(ctr("hinako_devotion"), ON_BOARD)]


# Divine Gifts: plain keywords (+2|+2 instead when she already has it) and stacking ones (2 more stacks).
PLAIN_GIFTS = ["overwhelm", "lifesteal", "regeneration", "tough", "spellshield", "double_attack", "fearsome", "elusive",
               "challenger", "deathless", "momentum", "quick_attack"]
STACK_GIFTS = ["bloom", "thorns", "sunder"]


def gift_self():
    opts = [[perm("self", 2, 2, with_keyword=k), grant("self", k, without_keyword=k)] for k in PLAIN_GIFTS]
    opts += [[op("add_stacks", target="self", keyword=k, amount=2)] for k in STACK_GIFTS]
    return op("choose_random", options=opts)


def gift_her():
    """A smaller Divine Gift from another card: +1|+1 and a random keyword (or 1 stack)."""
    opts = [[her(perm("self", 1, 1)), her(grant("self", k))] for k in PLAIN_GIFTS]
    opts += [[her(perm("self", 1, 1)), her(op("add_stacks", target="self", keyword=k, amount=1))] for k in STACK_GIFTS]
    return op("choose_random", options=opts)


def path(pid, name, counter, n, into, text):
    return {"id": pid, "name": name, "counter": counter, "at_least": n, "into": X + into, "text": text}


# The 6-star sets this; the goddess then takes 2 more Gifts and 1 more Worship.
HEAVEN = cmp(C("hinako_heaven"), ">=", 1)
WORSHIP_WIN = when(op("win_game", reason="The sky answers Hinako's prayer"), cmp(C("hinako_worship"), ">=", 3))

# =====================================================================================================================
# Hinako Sorano (Hikari Academy): Trials, Devotions, the Goddess of the Open Sky.
# =====================================================================================================================
ch = B.champion("hinako", "Hinako Sorano", "Girl Who Became the Sky", HA, "the shrine steps behind Hikari Academy",
                "A quiet first-year who trains alone on the old shrine steps behind the school, a hundred palm strikes "
                "before every class. Nobody told her the shrine was still listening. Each Trial she passes, her braid "
                "comes a little looser and a little lighter, and the sky leans a little closer.",
                "midrange", ["growth", "defence"], "intermediate", ["empower", "bulwark"], "student", "sun")
ch.short = "Hinako"
B.form("hinako", "Hinako Sorano", 3, 3, 5, [GS, "tough"],
       "Level up: Survive damage twice, or block once.",
       [ab("on_survive_damage", ctr("hinako_endure")), ab("on_block", ctr("hinako_guard"))],
       "one single scene: a quiet first-year academy student, a young woman of eighteen, with a long silver-grey braid tied with red temple cord, navy "
       "academy blazer with the sleeves rolled up, bandaged palms, striking an open palm at the dawn mist on old "
       "stone shrine steps",
       level_paths=[path("endure", "Trial of Endurance", "hinako_endure", 2, "hinako_2", "Survive damage twice."),
                    path("guard", "Trial of the Shield", "hinako_guard", 1, "hinako_2", "Block once.")])
B.form("hinako_2", "Hinako, Unbraided", 3, 5, 5, [GS, "quick_attack"],
       "Level up: Kill a unit, or strike the enemy Nexus once.",
       [ab("on_kill", ctr("hinako_conquer")), ab("on_nexus_strike", ctr("hinako_breach"))],
       "one single scene: the same silver-haired student mid palm strike on the shrine steps, her braid come loose, "
       "the silver-grey strands drifting slowly upward with no weight as if she were underwater, a few rose motes of "
       "light rising around her",
       level_paths=[path("conquer", "Trial of Conquest", "hinako_conquer", 1, "hinako_3", "Kill a unit."),
                    path("breach", "Trial of the Gate", "hinako_breach", 1, "hinako_3",
                         "Strike the enemy Nexus once.")])
B.form("hinako_3", "Hinako, Lightwoven", 3, 7, 7, [GS, "quick_attack"],
       "Round Start: Grant me Barrier. Level up: Receive 3 Devotions, or cast 2 spells.",
       [rs(grant("self", "barrier", duration="round")), ab("spell_cast", ctr("hinako_calm"))],
       "one single scene: the young student standing calm at the top of the shrine steps, the ends of her long silver-grey hair "
       "unravelling into rose and teal ribbons of light that rise far above her head, a thin halo of floating glass "
       "petals behind her",
       level_paths=[path("devotion", "Trial of Devotion", "hinako_devotion", 3, "hinako_4", "Receive 3 Devotions."),
                    path("calm", "Trial of Stillness", "hinako_calm", 2, "hinako_4", "Cast 2 spells.")])
B.form("hinako_4", "Hinako, Skyborne", 3, 9, 9, [GS, "quick_attack", "overwhelm"],
       "Round Start: Grant me Barrier and SpellShield. Level up: Be here at a Round End, or strike with 12+ Power.",
       [rs(grant("self", "barrier", duration="round"), grant("self", "spellshield", duration="round")),
        re_(ctr("hinako_vigil")),
        ab("on_strike", ctr("hinako_zenith"), cond=cmp({"stat": "power", "of": "self"}, ">=", 12))],
       "one single scene: the young student floating above the shrine roof in her academy uniform, her silver-grey hair "
       "rising into a column of rose, teal and indigo aurora mist threaded with streaks of silver starlight and tiny stars, a full ring of orbiting stone petals as her "
       "halo, the town lights far below",
       level_paths=[path("vigil", "Trial of the Vigil", "hinako_vigil", 1, "hinako_5", "Be on the board at a Round End."),
                    path("zenith", "Trial of the Zenith", "hinako_zenith", 1, "hinako_5", "Strike with 12+ Power.")])
B.form("hinako_5", "Hinako, Goddess of the Open Sky", 3, 12, 12, [GS, "quick_attack", "overwhelm"],
       "Round Start: Grant me Barrier and receive 3 Divine Gifts (a random keyword, or +2|+2 if I have it). "
       "Round End: Add 1 Worship. At 3 Worship, you win.",
       [rs(grant("self", "barrier", duration="round"), gift_self(), gift_self(), gift_self(),
           when(gift_self(), HEAVEN), when(gift_self(), HEAVEN)),
        re_(ctr("hinako_worship"), when(ctr("hinako_worship"), HEAVEN), WORSHIP_WIN)],
       "one single scene: a serene young goddess who was once an academy student, floating in an open sky at dawn, her silver-grey hair "
       "become a vast crown of rose, teal and indigo aurora light streaked with bright silver starlight, pouring upward into the heavens like "
       "a waterfall in reverse, her skin faintly see-through like stained glass, three slow halos of stone petals "
       "turning behind her, the academy tiny far below")

# ------------------------------------------------------------------------------------------- own cards
B.unit("shrine_sweeper", "Shrine Sweeper", 1, 1, 2, [], "When summoned: Grant Hinako +1|+1.",
       [ab("on_summon", devote(her(perm("self", 1, 1))))], "common",
       "a first-year in an apron sweeping cherry petals off old shrine steps with a bamboo broom",
       subtypes=["student", DEV])
B.unit("sparring_partner", "Sparring Partner", 2, 2, 3, [],
       "When summoned: Grant Hinako +1|+2, then deal 2 to her.",
       [ab("on_summon", devote(her(perm("self", 1, 2)), her(op("damage", target="self", amount=2))))], "common",
       "a grinning club senior in a padded practice vest holding up striking pads for a partner",
       subtypes=["student", DEV])
B.spell("morning_kata", "Morning Kata", 1, "burst", "Grant Hinako +2|+1.", devote(her(perm("self", 2, 1))), "common",
        "a student's silhouette moving through a slow palm kata on shrine steps at sunrise", subtypes=[DEV])
B.spell("prayer_ribbon", "Prayer Ribbon", 1, "burst",
        "Give Hinako a Divine Gift: +1|+1 and a random keyword.", devote(gift_her()), "common",
        "a white paper prayer ribbon tied to a shrine rope, glowing faintly rose and teal", subtypes=[DEV])
B.unit("old_shrine_keeper", "Old Shrine Keeper", 3, 2, 4, [],
       "Round Start: Grant Hinako Barrier this round.",
       [rs(her(grant("self", "barrier", duration="round")))], "rare",
       "a tiny old shrine keeper with a lantern and a kind smile, waiting at the top of the steps",
       subtypes=["student", DEV])
B.landmark("hilltop_shrine", "Hilltop Shrine", 3,
           "Round Start: Grant Hinako +1|+1. If she isn't on the board and no champion is in hand, draw her.",
           [rs(devote(her(perm("self", 1, 1))),
               when(op("draw", amount=1, card=X + "hinako", unless_in_hand=True), NOT(ON_BOARD)))], "rare",
           "a small weathered hilltop shrine behind a school, red gate and stone lanterns, the sky very close")
B.spell("iron_palm_drill", "Iron Palm Drill", 2, "fast",
        "Grant your strongest ally +2|+1, then it duels an enemy.",
        [perm("strongest_ally", 2, 1), op("duel", target="chosen", fighter="strongest_ally")], "rare",
        "an open palm strike stopping a hair from a startled rival's face, the air rippling", target="enemy_unit")
B.spell("sky_lantern_night", "Sky Lantern Night", 5, "slow",
        "Give Hinako 2 Divine Gifts and grant her +2|+2.", devote(gift_her(), gift_her(), her(perm("self", 2, 2))),
        "epic", "hundreds of paper lanterns rising over a school festival at night, one girl watching them go",
        subtypes=[DEV])
B.unit("first_year_pilgrim", "First-Year Pilgrim", 4, 3, 5, [],
       "When summoned: Add 1 to each of Hinako's Trials in progress.",
       [ab("on_summon", ctr("hinako_endure"), ctr("hinako_guard"), ctr("hinako_conquer"), ctr("hinako_breach"),
           ctr("hinako_calm"), ctr("hinako_vigil"))], "epic",
       "a determined first-year with a hiking pack climbing the thousand shrine steps at dawn",
       subtypes=["student", DEV])
B.champion_spell("halo_vow", "Halo Vow", 2, "burst",
                 "Grant Hinako Barrier and SpellShield this round. If she isn't on the board, her cards in hand "
                 "and deck cost 1 less.",
                 devote(her(grant("self", "barrier", duration="round")),
                        her(grant("self", "spellshield", duration="round")),
                        when(op("reduce_cost", cards="hand", card=X + "hinako", amount=1, deck=True), NOT(ON_BOARD))),
                 "a student's hands pressed together in a vow, a thin halo of light forming over her bowed head",
                 subtypes=[DEV])

# ------------------------------------------------------------------------------------------- support cards (8)
B.spell("bento_for_two", "Bento for Two", 1, "burst", "Heal Hinako fully and grant her +0|+2.",
        devote(her(heal("self", 99)), her(perm("self", 0, 2))), "common",
        "two lunch boxes shared on the shrine steps, rice balls and tamagoyaki, cherry petals falling",
        support=True, subtypes=[DEV])
B.unit("cheer_squad", "Cheer Squad", 2, 2, 3, [], "When Hinako attacks: Grant her +2|+0 this round.",
       [ab("ally_attacks", op("buff", target="event_unit", power=2, health=0, duration="round"),
           cond=cond("event_unit_has_keyword", keyword=GS))], "common",
       "three classmates with paper fans and a hand-painted banner cheering from the shrine wall",
       support=True, subtypes=["student", DEV])
B.spell("council_seal", "Council Seal", 2, "burst", "Grant Hinako SpellShield and Tough.",
        devote(her(grant("self", "spellshield")), her(grant("self", "tough"))), "common",
        "a red student council seal stamped on a permission slip that glows like a ward",
        support=True, subtypes=[DEV])
B.spell("trial_notes", "Trial Notes", 1, "burst", "Add 1 to each of Hinako's Trials in progress. Draw 1.",
        devote(ctr("hinako_endure"), ctr("hinako_guard"), ctr("hinako_conquer"), ctr("hinako_breach"),
               ctr("hinako_calm"), ctr("hinako_vigil"), draw(1)), "common",
        "a battered notebook full of training notes and diagrams of palm strikes, a pencil tucked in it",
        support=True, subtypes=[DEV])
B.spell("second_wind", "Second Wind", 6, "slow",
        "If Hinako isn't on the board, summon her in the highest form she has reached.",
        [when(summon(X + "hinako"), NOT(ON_BOARD), cmp(C("hinako_rises"), "<", 1)),
         when(summon(X + "hinako_2"), NOT(ON_BOARD), cmp(C("hinako_rises"), "==", 1)),
         when(summon(X + "hinako_3"), NOT(ON_BOARD), cmp(C("hinako_rises"), "==", 2)),
         when(summon(X + "hinako_4"), NOT(ON_BOARD), cmp(C("hinako_rises"), "==", 3)),
         when(summon(X + "hinako_5"), NOT(ON_BOARD), cmp(C("hinako_rises"), ">=", 4))], "epic",
        "a fallen student's ribbon lifting off the shrine steps on a sudden wind of rose light",
        support=True, subtypes=[DEV])
B.spell("late_for_class", "Late for Class", 1, "burst", "Draw Hinako. Draw 1.",
        [op("draw", amount=1, card=X + "hinako"), draw(1)], "common",
        "a student sprinting up the shrine steps with toast in her mouth and her bag flying",
        support=True, subtypes=[DEV])
B.spell("mirror_practice", "Mirror Practice", 3, "burst",
        "Hinako and your other allies share their keywords. Grant Hinako +1|+1.",
        devote(op("share_keywords", target="all_allies"), her(perm("self", 1, 1))), "rare",
        "a student copying the stance of her reflection in a tall dojo mirror, both glowing faintly",
        support=True, subtypes=[DEV])
B.unit("pilgrim_choir", "Pilgrim Choir", 4, 2, 5, [], "Round End: Grant Hinako +1|+1.",
       [re_(devote(her(perm("self", 1, 1))))], "rare",
       "a school choir in robes singing on the shrine steps at dusk, lanterns in their hands",
       support=True, subtypes=["student", DEV])

ch.deck = {X + "hinako": 2, X + "halo_vow": 2, X + "shrine_sweeper": 2, X + "sparring_partner": 2,
           X + "morning_kata": 2, X + "prayer_ribbon": 2, X + "old_shrine_keeper": 2, X + "hilltop_shrine": 2,
           X + "bento_for_two": 2, X + "cheer_squad": 2}
ch.reward_cards = [X + "iron_palm_drill", X + "sky_lantern_night", X + "first_year_pilgrim"]

RISES = ab("champion_levels_up", cond=cond("event_unit_has_keyword", keyword=GS))


def on_rise(*effects):
    a = dict(RISES)
    a["effects"] = list(effects)
    return a


def first_trials(n):
    return [ctr("hinako_endure", n), ctr("hinako_guard", n)]


ch.stars = {
    1: S("First Bell", "Game Start: Hinako's first two Trials start 1 step done. Create a Morning Kata in hand.",
         gs(first_trials(1), create(X + "morning_kata"))),
    2: S("Packed Lunch", "Game Start: Gain 1 mana gem and create a Bento for Two in hand.",
         gs(gem(), create(X + "bento_for_two"))),
    3: S("Rising Light", "Game Start: Hinako's first two Trials start 1 step done. When she rises: Grant her "
         "Barrier and your other allies +1|+1.",
         gs(first_trials(1)),
         on_rise(op("grant_keyword", target="event_unit", keyword="barrier", duration="round"),
                 perm("all_allies", 1, 1, without_keyword=GS))),
    4: S("She Always Comes Back", "Round Start: If Hinako has risen and isn't on the board, summon her in her "
         "highest form. Once per battle.",
         ab("round_start",
            when(summon(X + "hinako_2"), cmp(C("hinako_rises"), "==", 1)),
            when(summon(X + "hinako_3"), cmp(C("hinako_rises"), "==", 2)),
            when(summon(X + "hinako_4"), cmp(C("hinako_rises"), "==", 3)),
            when(summon(X + "hinako_5"), cmp(C("hinako_rises"), ">=", 4)),
            cond=[NOT(ON_BOARD), cmp(C("hinako_rises"), ">=", 1)], per_game=1)),
    5: S("Faithful Classmates", "When you play a Devotion: Grant your other allies +1|+0.",
         ab("card_played", perm("all_allies", 1, 0, without_keyword=GS),
            cond=cond("event_card_subtype", subtype=DEV))),
    6: S("Eternal Sky", "Game Start: As a goddess, Hinako receives 2 more Divine Gifts each Round Start and adds 1 "
         "more Worship each Round End.", gs(ctr("hinako_heaven"))),
}
ch.sig = ("Shrine Hair Cord", 1, 1, ["tough"])
ch.sig_text = "+1|+1 and Tough. When I rise: Draw 1."
ch.sig_abilities = [ab("champion_levels_up", draw(1), cond=NOT(OTHER))]
ch.relic = ("Temple Prayer Bell", "Game Start: Create a Halo Vow in hand. When she rises: Grant her +1|+1.",
            [gs(create(X + "halo_vow")), on_rise(op("buff", target="event_unit", power=1, health=1,
                                                    duration="permanent"))])
ch.mark3 = ("Mark of the Shrine Steps", "A hundred strikes before class, every day, for nobody.",
            "When you play a Devotion: Grant your champions +1|+0.",
            [ab("card_played", perm("ally_champions", 1, 0), cond=cond("event_card_subtype", subtype=DEV))])
ch.mark6 = ("Mark of the Open Sky", "The sky leaned down, and she reached up.",
            "When Hinako rises: Draw 1 and grant her +2|+2.",
            [on_rise(draw(1), op("buff", target="event_unit", power=2, health=2, duration="permanent"))])
ch.item = dict(slug="devotee_charm", name="Devotee's Charm", rarity="rare", slots=["unit"],
               text="When summoned: Grant Hinako +1|+1. It counts as a Devotion.",
               look="a small rose and teal shrine charm on a red cord, stitched with a rising spark",
               arch="engine", abilities=[ab("on_summon", devote(her(perm("self", 1, 1))))])
ch.unit_items = [X + "item_devotee_charm"]
ch.level_items = [(X + "shrine_sweeper", "base:item_padded_vest", "Your Shrine Sweepers start with Padded Vest (+0|+3)"),
                  (X + "morning_kata", "base:item_insight_rune", "Your Morning Katas start with Insight Rune"),
                  (X + "sparring_partner", "base:item_whetstone", "Your Sparring Partners start with Whetstone (+2|+0)"),
                  (X + "prayer_ribbon", "base:item_insight_rune", "Your Prayer Ribbons start with Insight Rune"),
                  (X + "old_shrine_keeper", "base:item_padded_vest", "Your Old Shrine Keepers start with Padded Vest (+0|+3)")]
ch.story = [("The Hundredth Strike", "Someone has been knocking over the stone lanterns on the shrine steps in "
             "{adventure}, and Hinako trains there every morning.",
             "It was a spirit that wanted to spar. Hinako obliged. The lanterns are standing again."),
            ("Unbraided", "Hinako's braid came loose on its own and will not stay tied. The answer is somewhere in "
             "{adventure}.",
             "Her hair is lighter now. She has decided not to worry about it."),
            ("The Thousand Steps", "The old shrine keeper says the steps in {adventure} go higher than the hill.",
             "They do. Hinako climbed all of them, and the view was worth it."),
            ("Open Sky", "Something in {adventure} wants to know if a girl can become the sky.",
             "She can. She still came back in time for class.")]
ch.look = ("a quiet first-year academy student, a slender young woman of eighteen with calm grey eyes, navy academy "
           "blazer with gold trim and rolled-up sleeves, bandaged palms",
           "old stone shrine steps behind a school at dawn, cherry petals and mist")
ch.final_look = B.looks[X + "hinako_5"]
ch.star_motif = "a braid of hair unravelling upward into rays of rose and teal light under a halo"
ch.relic_look = "a small bronze temple prayer bell on a red cord with a white paper prayer slip"

# general reward cards (any champion)
B.spell("paper_omamori", "Paper Omamori", 1, "burst", "Grant an ally +1|+1 and Barrier this round.",
        [perm("chosen", 1, 1), grant("chosen", "barrier", duration="round")], "common",
        "a little paper good-luck charm in a silk pouch, glowing softly", target="ally_unit", general=True)
B.unit("lantern_bearer", "Lantern Bearer", 2, 2, 3, [], "When summoned: Grant your champions +1|+1.",
       [ab("on_summon", perm("ally_champions", 1, 1))], "common",
       "an academy student carrying a paper lantern up a dark stairway", general=True)
