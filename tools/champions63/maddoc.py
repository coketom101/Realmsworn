"""Maddoc Oxcall (Oakhallow, Expansion 1, 2026-12-22): a drover whose war beasts climb his deck. Climb N (card field
climbs): each Round Start the beast (which starts the battle at the bottom) moves N cards up your deck and grows +1|+1; at the top, or when drawn, it bursts out
and is summoned for free. Op herd puts a beast at the bottom, op climb moves the herd now, counter climb_more makes every
climb longer. Counters climbs, bursts; trigger beast_bursts."""
from champions63.small_extras import *

B = Batch("expansion1", "maddoc")
CLB = B.keyword("climb", "Climb",
                "Climb N: I start at the bottom of your deck. Round Start: I move N cards up and get +1|+1. At the top I "
                "burst out for free.", glyph="a horned beast climbing a steep stair of cards", look="impact", ai_value=0.3)


def herd(card, n=1):
    e = op("herd", card=X + card)
    if n != 1:
        e["count"] = n
    return e


def climb(n):
    return op("climb", amount=n)


def bursts(*e, **k):
    return ab("beast_bursts", *e, **k)


def beast(key, name, cost, p, h, kw, climbs, text, abil, rarity, look, **k):
    return B.unit(key, name, cost, p, h, [CLB] + kw, ("Climb %d. " % climbs + text).strip(), abil, rarity, look, climbs=climbs,
                  subtypes=["beast"], **k)


ch = B.champion("maddoc", "Maddoc Oxcall", "The Long Drover", "Oakhallow", "the drove roads of the Oakhallow",
                "Maddoc calls, and somewhere a long way off something very large turns around. It takes a few days to arrive. "
                "He has never once called it back.",
                "ramp", ["growth", "engine"], "beginner", ["giants", "engine"], "hunter", "horns")
B.form("maddoc", "Maddoc Oxcall", 3, 4, 5, [CLB],
       "When summoned: Send Old Thunder to the bottom of your deck. Your beasts climb 2. Level up: Climb 12 times.",
       [ab("on_summon", herd("old_thunder"), climb(2))],
       "a weathered bearded drover in a green cloak blowing a huge curved cow horn on a forest ridge, dust rising far away",
       level_up=lu("climbs", 12, "maddoc_2"))
B.form("maddoc_2", "Maddoc, Dust on the Road", 3, 5, 6, [CLB],
       "When a beast bursts out: Grant all allies +1|+1 and send a Moss Calf after it. Level up: 4 beasts burst out.",
       [bursts(perm("all_allies", 1, 1), herd("moss_calf"))],
       "the green-cloaked drover running beside a stampede of huge shaggy cattle, horn in hand",
       level_up=lu("bursts", 4, "maddoc_3"))
B.form("maddoc_3", "Maddoc, the Herd Arrives", 3, 8, 9, [CLB, "overwhelm"],
       "Round Start: Your beasts climb 3. When a beast bursts out: Grant all allies +2|+2 and Overwhelm.",
       [rs(climb(3)), bursts(perm("all_allies", 2, 2), grant("all_allies", "overwhelm"))],
       "the drover standing on the head of a hill-sized horned bull, a horizon full of horns behind him, golden dust")

beast("old_thunder", "Old Thunder", 7, 7, 8, ["overwhelm"], 3, "Last Breath: I go back to the bottom of your deck.",
      [ab("on_death", herd("old_thunder"))], None,
      "a gigantic black war bull with cracked iron-shod horns, moss on its back and lightning in its breath", token=True)
beast("moss_calf", "Moss Calf", 3, 4, 4, [], 4, "", None, None, "a chubby shaggy calf with moss and small flowers growing on its back",
      token=True)
B.unit("goad_boy", "Goad Boy", 1, 3, 3, [], "When summoned: Your beasts climb 1.", [ab("on_summon", climb(1))], "common",
       "a skinny boy with a long stick walking confidently behind an enormous cow")
B.unit("drove_dog", "Drove Dog", 2, 3, 3, [], "When a beast bursts out: I get +2|+2.", [bursts(perm("self", 2, 2))], "common",
       "a scruffy grey herding dog barking at something much bigger than itself", subtypes=["beast"])
beast("ridge_boar", "Ridge Boar", 4, 4, 4, [], 2, "When summoned: Deal 2 to the weakest enemy.",
      [ab("on_summon", dmg("weakest_enemy", 2))], "common", "a bristling giant boar crashing through a hedge")
B.spell("horn_at_dawn", "Horn at Dawn", 2, "burst", "Your beasts climb 3. Draw 1.", [climb(3), draw(1)], "common",
        "a great cow horn blown at dawn, the sound rolling visibly over a forest")
B.unit("fence_mender", "Fence Mender", 3, 3, 5, [], "When summoned: Send a Moss Calf to the bottom of your deck.",
       [ab("on_summon", herd("moss_calf"))], "common", "a stout woman mending a fence with a beast-shaped hole in it")
beast("antler_king", "Antler King", 6, 6, 6, ["tough"], 2, "Attack: Grant other allies +1|+0.",
      [ab("on_attack", perm("other_allies", 1, 0))], "rare", "an elk the size of a house with candles burning on its antlers")
B.landmark("the_drove_road", "The Drove Road", 3, "Round Start: Your beasts climb 2.", [rs(climb(2))], "rare",
           "a wide ancient cattle track worn deep between oak trees")
B.champion_spell("come_by", "Come By!", 3, "slow", "Send Old Thunder to the bottom of your deck. Your beasts climb 5.",
                 [herd("old_thunder"), climb(5)], "a drover's silhouette with arms spread wide before an onrushing herd",
                 kw=[CLB])

beast("hedge_ram", "Hedge Ram", 2, 3, 3, [], 2, "Attack: I get +1|+0.", [ab("on_attack", perm("self", 1, 0))], "common",
      "a ram with thorn branches tangled in its fleece bursting through a hedge", support=True)
B.unit("salt_lick_sister", "Salt-Lick Sister", 2, 3, 4, [], "When a beast bursts out: Heal your Nexus 3.",
       [bursts(heal("own_nexus", 3))], "common", "a smiling nun feeding salt to a gigantic cow over a wall", support=True)
B.spell("fresh_tracks", "Fresh Tracks", 1, "burst", "Your beasts climb 1. Draw 1.", [climb(1), draw(1)], "common",
        "hoofprints as big as cartwheels filled with rainwater", support=True)
beast("bramble_bear", "Bramble Bear", 5, 6, 6, ["regeneration"], 2, "", None, "common",
      "a big sleepy bear with brambles and berries growing in its fur", support=True)
B.spell("stampede_warning", "Clear the Road", 2, "fast", "Deal 2 to an enemy, or 4 if a beast has burst out.",
        [when(dmg("chosen", 2), cmp(C("bursts"), "<", 1)), when(dmg("chosen", 4), cmp(C("bursts"), ">=", 1))], "rare",
        "villagers diving out of the way of thundering hooves", target="enemy_unit", support=True)
B.landmark("winter_barn", "Winter Barn", 2, "Round Start: Grant all allies +0|+1.",
           [rs(perm("all_allies", 0, 1))], "common", "a vast timber barn in snow, warm light and huge shadows inside", support=True)
B.unit("the_beast_midwife", "Calving Midwife", 4, 5, 5, [], "When summoned: Send 2 Moss Calves to the bottom of your deck.",
       [ab("on_summon", herd("moss_calf", 2))], "rare", "a strong-armed woman holding a wobbly newborn calf bigger than she is",
       support=True)
B.spell("the_whole_herd", "The Whole Herd", 5, "slow", "Your beasts climb 6. Grant all allies +1|+1.",
        [climb(6), perm("all_allies", 1, 1)], "epic", "an endless river of horns and shaggy backs pouring through a mountain pass",
        support=True)
big(B, "mother_of_herds", "Mother of Herds", 8, 7, 8, [CLB, "tough"],
    "Climb 1. When another beast bursts out: I get +3|+3.",
    [bursts(perm("self", 3, 3), cond=cond("event_is_other"))], "epic",
    "a mountain-sized shaggy cow with a forest on her back and calves sheltering between her legs", climbs=1, subtypes=["beast"])

ch.innate = [innate("something_far_away", "Something Far Away", "maddoc",
                    "Game Start: Send Old Thunder to the bottom of your deck.", gs(herd("old_thunder")))]
ch.deck = {X + "maddoc": 2, X + "come_by": 2, X + "goad_boy": 2, X + "drove_dog": 2, X + "ridge_boar": 2,
           X + "horn_at_dawn": 1, X + "fence_mender": 2, X + "hedge_ram": 1, X + "stampede_warning": 1, X + "salt_lick_sister": 2, X + "fresh_tracks": 2,
           X + "mother_of_herds": 1}
ch.reward_cards = [X + "antler_king", X + "horn_at_dawn", X + "the_drove_road"]
ch.stars = {
    1: S("The First Call", "Game Start: Add 1 climb toward my level-up. When a beast bursts out: Grant your strongest ally "
         "+2|+1.", gs(ctr("climbs", 1)), bursts(perm("strongest_ally", 2, 1))),
    2: S("Provisions for the Road", "Game Start: Gain 1 mana gem and create a Fresh Tracks in hand.",
         gs(gem(), create(X + "fresh_tracks"))),
    3: S("Longer Strides", "Game Start: Your beasts climb 2 further every time.", gs(ctr("climb_more", 2))),
    4: S("They Do Not Stop", "When a beast bursts out: Deal 3 to the strongest enemy.",
         bursts(dmg("strongest_enemy", 3))),
    5: S("Horn of the Oakhallow", "When a beast bursts out: Grant your champions +2|+2 and heal your Nexus 2.",
         bursts(perm("ally_champions", 2, 2), heal("own_nexus", 2))),
    6: S("The Horizon Moves", "When a beast bursts out: Rally.", bursts(rally(), per_game=3)),
}
ch.alone3 = True
ch.sig = ("Great Curved Horn", 2, 3, ["overwhelm"])
ch.sig_text = "+2|+3 and Overwhelm. Attack: Your beasts climb 2."
ch.sig_abilities = [ab("on_attack", climb(2))]
ch.relic = ("Bell of the Lead Cow", "Round Start: Your beasts climb 1. When a beast bursts out: Draw 1.",
            [rs(climb(1)), bursts(draw(1))])
ch.mark3 = ("Mark of the Long Drover", "Three days' walk. Two, if it is angry.",
            "When a beast bursts out: Give it Tough and +1|+2.", [bursts(grant("event_unit", "tough"), perm("event_unit", 1, 2))])
ch.mark6 = ("Mark of the Moving Horizon", "It was not a hill.",
            "Round Start: If a beast has burst out, send a Moss Calf to the bottom of your deck and climb 2.",
            [rs(when(herd("moss_calf"), at_least("bursts", 1)), when(climb(2), at_least("bursts", 1)))])
ch.item = dict(slug="cattle_brand", name="Cattle Brand", rarity="rare", slots=["unit"],
               text="When summoned: Your beasts climb 1.", look="an iron cattle brand shaped like a curling horn, glowing red",
               arch="giants", abilities=[ab("on_summon", climb(1))])
ch.level_items = level_items(("goad_boy", "Goad Boy", VEST), ("drove_dog", "Drove Dog", WHET), ("ridge_boar", "Ridge Boar", WHET),
                             ("fresh_tracks", "Fresh Tracks", INSIGHT), ("fence_mender", "Fence Mender", WHET))
ch.story = [("The Horn at Dusk", "Every night a horn sounds over {adventure}, and every night something answers, closer.",
             "Maddoc found the horn-blower. It was a small girl who had lost a cow. It was not lost any more."),
            ("The Bridge at {adventure}", "The bridge will hold a cart and two horses. Maddoc's herd is on the other side.",
             "It held. Then it did not. The river goes around it now."),
            ("The Market That Closed Early", "The market of {adventure} was promised one bull, for the feast.",
             "It arrived. It ate the feast. Everyone agreed it was fair."),
            ("The Hill That Walked", "There is a new hill beyond {adventure}. It was not there last week.",
             "Maddoc took off his hat to it. It lowered its head to him.")]
ch.look = ("a weathered bearded drover in a green cloak blowing a huge curved cow horn",
           "a forest ridge at dawn with dust rising far away from something enormous")
ch.final_look = "the drover standing on the head of a hill-sized horned bull, a horizon full of horns behind him"
ch.star_motif = "a great curved cattle horn"
ch.relic_look = "a dented bronze cowbell the size of a bucket on a wide leather collar"

beast("lane_heifer", "Lane Heifer", 3, 3, 4, [], 2, "", None, "common", "a stubborn brown cow blocking a country lane", general=True)
B.spell("whistle_them_in", "Whistle Them In", 1, "burst", "Your beasts climb 2. Grant an ally +1|+1.",
        [climb(2), perm("chosen", 1, 1)], "common", "a farmer whistling with two fingers at dusk", target="ally_unit", general=True)
