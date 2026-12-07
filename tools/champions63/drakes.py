"""Worlds Beyond: The Drake Clans (2026-12-07, ten champions, designs 44-53 in the 63-champion list).

Drake riders and their broods in volcanic aeries. Drakes share the base subtype "drake", riders the pack subtype
"rider", Hoard Coins the pack subtype "hoard". Each champion has one pack keyword of its own:

    Vashka     Eggbound   Last Breath: lay a Drake Egg (Countdown 2, hatches an Ember Whelp). WIN: 6 drakes at Round End.
    Kestrel    Mount      a follower rider mounts your strongest other ally (graft) when summoned, if you have a drake.
    Thorvaxis  Wyrmcall   when summoned, the costliest unit in your hand costs 1 less.
    Rangva     Clanbond   when summoned, +1|+1 for each other drake you have (up to +3).
    Glimmerscale Glint    when I attack, +1|+0 this round for each Hoard Coin in your hand.
    Ysra       Breath     when I attack, deal 1 to all enemies.
    Tavi       Wingborne  a follower that strikes the enemy Nexus returns to hand costing 1 less.
    Durga      Scaled     Last Breath: create a Drakescale Mail (equipment) in hand.
    Pip and Cinder Imprint when summoned, copy the Power, Health and keywords of your strongest other drake.
    Vyrrith    Molt       Last Breath: summon a drake from your deck costing up to 2 more than me.

Every piece of each kit lives in its champion's block (see core.py). The set's own extras (relics, powers, foes,
adventure, region pictures, music, lore) are in drakes_extras.py."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("beyond", "drakes")
X = "beyond:"
DC = "The Drake Clans"
DRAKE, RIDER, SMITH = ["drake"], ["rider"], ["smith"]
B.pack_subtypes = [
    ("rider", "Rider", "Riders", [DC], "Drake riders of the Clans, who fly to war in the saddle."),
    ("hoard", "Hoard", "Hoards", [DC], "Coins, cups and crowns from a dragon's hoard."),
]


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


def ws(effect, sub="drake"):
    e = dict(effect)
    e["with_subtype"] = sub
    return e


def wk(effect, k):
    e = dict(effect)
    e["with_keyword"] = k
    return e


IS_DRAKE = cond("event_card_subtype", subtype="drake")
IS_RIDER = cond("event_card_subtype", subtype="rider")
DRAKES = {"subtype_count": "drake"}
HAS_DRAKE = cmp(DRAKES, ">=", 1)
EV_COST = {"stat": "cost", "of": "event_unit"}
ADV_LANDMARKS = op("advance_countdown", target="all_ally_landmarks", amount=1)
CHEAPEN = op("reduce_cost", cards="costliest_hand_unit", amount=1)

# =====================================================================================================================
# 44. Broodmother Vashka: Eggbound. Drake Eggs hatch into Ember Whelps; six drakes at Round End wins.
# =====================================================================================================================
EGG, WHELP = X + "drake_egg", X + "ember_whelp"
LAY = summon(EGG)
B.keyword("eggbound", "Eggbound", "Last Breath: Lay a Drake Egg.", [ab("on_death", LAY)],
          glyph="a cracked dragon egg glowing in a nest of embers", look="embers", ai_value=0.8)
EB = X + "eggbound"
WIN6 = re_(op("win_game", reason="The brood fills the sky"), cond=cmp(DRAKES, ">=", 6))
ch = B.champion("vashka", "Broodmother Vashka", "Broodmother", DC, "the Ember Aerie",
                "Vashka is the oldest drake in the Ember Aerie and mother of half its clans. She lays her eggs in the hot "
                "rock of the mountain, and when the sky over the Aerie is full of her children, nothing can stand "
                "against them.",
                "combo", ["swarm", "engine", "alt_win"], "intermediate", ["swarm", "landmarks"], "drake", "flame")
B.form("vashka", "Broodmother Vashka", 3, 2, 4, [EB],
       "When summoned: Lay a Drake Egg. Level up: 3 Drake Eggs have hatched.",
       [ab("on_summon", LAY)],
       "a great ember-scaled mother drake curling around a clutch of glowing eggs in a volcanic nest",
       level_up=lu("eggs_hatched", 3, "vashka_2"))
B.form("vashka_2", "Vashka, Mother of the Aerie", 3, 3, 5, [EB],
       "Round Start: Lay a Drake Egg. Round End: If you have 6 drakes, you win. Level up: 8 Drake Eggs have hatched.",
       [rs(LAY), WIN6],
       "the mother drake spreading her wings over a ledge crowded with hatching eggs and squawking whelps",
       level_up=lu("eggs_hatched", 8, "vashka_3"))
B.form("vashka_3", "Vashka, Queen of a Thousand Wings", 3, 5, 7, [EB, "tough"],
       "Round Start: Lay a Drake Egg and advance your landmarks 1. Round End: If you have 6 drakes, you win.",
       [rs(LAY, ADV_LANDMARKS), WIN6],
       "the mother drake roaring from a volcano peak while a sky full of her young drakes circles above")
B.landmark("drake_egg", "Drake Egg", 1, "Countdown 2: Summon an Ember Whelp.",
           [ab("on_countdown", summon(WHELP), ctr("eggs_hatched"))], None,
           "a large speckled dragon egg resting in glowing coals, a crack of orange light across its shell",
           countdown=2, token=True)
B.unit("ember_whelp", "Ember Whelp", 2, 2, 2, [], "", [], None,
       "a newly hatched red drake whelp with bits of shell still on its head, sparks puffing from its nose",
       subtypes=DRAKE, token=True)
B.unit("clutch_drakeling", "Clutch Drakeling", 1, 1, 2, [EB], "", [], "common",
       "a small young drake guarding a single egg with its wings spread", subtypes=DRAKE)
B.unit("brood_guard", "Brood Guard", 2, 2, 3, [EB, "tough"], "", [], "common",
       "a stocky armoured-scaled drake planted in front of a nest, snarling", subtypes=DRAKE)
B.unit("nest_warden", "Nest Warden", 3, 2, 5, [EB], "When summoned: Advance your landmarks 1.",
       [ab("on_summon", ADV_LANDMARKS)], "common",
       "a patient grey drake breathing warm smoke over a clutch of eggs", subtypes=DRAKE)
B.spell("clutch_of_eggs", "Clutch of Eggs", 2, "slow", "Lay 2 Drake Eggs.", [summon(EGG, 2)], "common",
        "two speckled dragon eggs nestled together in a ring of hot stones")
B.spell("warm_the_clutch", "Warm the Clutch", 1, "burst", "Advance your landmarks 1. Draw 1.",
        [ADV_LANDMARKS, draw(1)], "common", "a drake breathing a gentle orange flame over a nest of eggs")
B.unit("brood_matriarch", "Brood Matriarch", 5, 4, 6, [EB], "When summoned: Lay a Drake Egg. Round Start: Advance your "
       "landmarks 1.", [ab("on_summon", LAY), rs(ADV_LANDMARKS)], "rare",
       "an old broad-winged drake matron sitting on a ledge of eggs, eyes half closed", subtypes=DRAKE)
B.landmark("aerie_hearth", "Aerie Hearth", 2, "When an allied countdown ends, grant your drakes +1|+1.",
           [ab("ally_countdown_completes", ws(perm("all_allies", 1, 1)))], "epic",
           "a great stone hearth carved into a mountain cave, nests of eggs around its glowing fire")
B.champion_spell("hatching_song", "Hatching Song", 3, "slow", "Advance your landmarks 2. Grant your drakes +1|+1.",
                 [op("advance_countdown", target="all_ally_landmarks", amount=2), ws(perm("all_allies", 1, 1))],
                 "the mother drake humming a deep song as a whole clutch of eggs cracks open at once")
B.unit("egg_gatherer", "Egg Gatherer", 1, 1, 2, [], "When summoned: Lay a Drake Egg.", [ab("on_summon", LAY)], "common",
       "a young clan girl in a padded jacket carrying a warm dragon egg in a sling", subtypes=RIDER, support=True)
B.unit("ember_nursemaid", "Ember Nursemaid", 2, 2, 3, [], "When an allied countdown ends, draw 1 (once a round).",
       [ab("ally_countdown_completes", draw(1), per_round=1)], "common",
       "a clan elder with burn-scarred hands turning eggs in the coals", subtypes=RIDER, support=True)
B.spell("brooding_ground", "Brooding Ground", 3, "slow", "Lay a Drake Egg. Grant your drakes +1|+1.",
        [LAY, ws(perm("all_allies", 1, 1))], "rare", "a volcanic hollow full of nests, steam rising between them",
        support=True)
B.spell("hatchling_rush", "Hatchling Rush", 2, "fast", "Grant your drakes +1|+0 and Quick Attack this round.",
        [ws(temp("all_allies", 1, 0)), ws(grant("all_allies", "quick_attack", "round"))], "common",
        "a flock of young drakes tumbling out of a cave mouth into the sky", support=True)
B.unit("clutch_sentinel", "Clutch Sentinel", 4, 3, 5, ["tough"], "When summoned: Lay a Drake Egg.",
       [ab("on_summon", LAY)], "rare", "a heavy horned drake sitting on top of a rock nest like a fortress",
       subtypes=DRAKE, support=True)
B.unit("hungry_whelpling", "Hungry Whelpling", 2, 3, 2, [], "Last Breath: Advance your landmarks 1.",
       [ab("on_death", ADV_LANDMARKS)], "common", "a skinny squawking whelp snapping at a thrown chunk of meat",
       subtypes=DRAKE, support=True)
B.spell("hot_coals", "Hot Coals", 1, "burst", "Advance your landmarks 2. Draw 1.",
        [op("advance_countdown", target="all_ally_landmarks", amount=2), draw(1)], "common",
        "a heap of glowing coals raked over a single egg", support=True)
B.unit("mother_of_flames", "Mother of Flames", 6, 5, 6, [], "When summoned: Lay 2 Drake Eggs.",
       [ab("on_summon", summon(EGG, 2))], "epic",
       "a huge flame-maned drake landing on a nest, two eggs glowing between her claws", subtypes=DRAKE, support=True)
ch.deck = {X + "vashka": 2, X + "hatching_song": 2, X + "clutch_drakeling": 2, X + "brood_guard": 2,
           X + "nest_warden": 2, X + "clutch_of_eggs": 2, X + "warm_the_clutch": 2, X + "brood_matriarch": 2,
           X + "egg_gatherer": 2, X + "ember_nursemaid": 2}
ch.reward_cards = [X + "aerie_hearth", X + "brooding_ground", X + "mother_of_flames"]
ch.stars = {
    1: S("Warm Nest", "Game Start: Add 1 hatched Egg toward my level-up and lay a Drake Egg. When you summon a drake, "
         "grant it +0|+1.", gs(ctr("eggs_hatched"), LAY), ab("ally_summoned", perm("event_unit", 0, 1), cond=IS_DRAKE)),
    2: S("Gathered Clutch", "Game Start: Gain 1 mana gem and create a Clutch of Eggs in hand.",
         gs(gem(), create(X + "clutch_of_eggs"))),
    3: S("Brood of Plenty", "Game Start: Add 2 hatched Eggs toward my level-up and lay a Drake Egg. When you summon a "
         "drake, grant it +1|+1.", gs(ctr("eggs_hatched", 2), LAY),
         ab("ally_summoned", perm("event_unit", 1, 1), cond=IS_DRAKE)),
    4: S("Quick Hatch", "Round Start: Advance your landmarks 1.", rs(ADV_LANDMARKS)),
    5: S("Born of the Brood", "Your drakes have Eggbound.",
         ab("ally_summoned", grant("event_unit", EB), cond=IS_DRAKE)),
    6: S("Twin Yolks", "When an allied countdown ends, summon an Ember Whelp and grant your drakes +1|+1.",
         ab("ally_countdown_completes", summon(WHELP), ws(perm("all_allies", 1, 1)))),
}
ch.sig = ("Brood Crown", 1, 2, ["tough"])
ch.relic = ("Ember Egg Charm", "When an allied countdown ends, grant your drakes +1|+0.",
            [ab("ally_countdown_completes", ws(perm("all_allies", 1, 0)))])
ch.mark3 = ("Mark of the Clutch", "There is always another egg.",
            "Round End: If you have no landmarks, lay a Drake Egg.",
            [re_(LAY, cond=cmp(N("landmarks"), "<", 1))])
ch.mark6 = ("Mark of the Brood Sky", "Look up. All of them are hers.",
            "When a Drake ally attacks, grant your other Drakes +1|+0 this round.",
            [{'trigger': 'ally_attacks', 'effects': [{'op': 'buff', 'target': 'other_allies', 'power': 1, 'health': 0, 'duration': 'round', 'with_subtype': 'drake'}], 'conditions': [{'type': 'event_card_subtype', 'subtype': 'drake'}]}])
ch.item = dict(slug="nest_warmstone", name="Nest Warmstone", rarity="rare", slots=["unit"],
               text="Last Breath: Lay a Drake Egg.", look="a smooth red stone that glows like a coal", arch="swarm",
               abilities=[ab("on_death", LAY)])
ch.level_items = [(X + "clutch_drakeling", "base:item_whetstone", "Your Clutch Drakelings start with Whetstone (+2|+0)"),
                  (X + "warm_the_clutch", "base:item_thrift_rune", "Your Warm the Clutches start with Thrift Rune (cost 1 less)"),
                  (X + "brood_guard", "base:item_padded_vest", "Your Brood Guards start with Padded Vest (+0|+3)"),
                  (X + "clutch_of_eggs", "base:item_thrift_rune", "Your Clutches of Eggs start with Thrift Rune (cost 1 less)"),
                  (X + "brood_matriarch", "base:item_giants_pulse", "Your Brood Matriarchs start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Cold Nests", "The nests of the Ember Aerie have gone cold. The heat is being drawn off from {adventure}.",
             "Something below was drinking the mountain's fire. Vashka took it back, and the eggs warmed again."),
            ("Egg Thieves", "Thieves took a clutch of Vashka's eggs and fled to {adventure}.",
             "Every egg came home. The thieves did not."),
            ("The Wild Brood", "A wild brood with no mother is burning the valleys around {adventure}.",
             "Vashka called the wild young drakes to her, and they came. The Aerie is louder than ever."),
            ("A Thousand Wings", "Vashka leads every clan of the Aerie into the sky over {adventure}.",
             "The sky went dark with wings from one horizon to the other. Songs about that day are still sung.")]
ch.look = ("a vast ember-scaled mother drake with a crown of curved horns and warm golden eyes",
           "a volcanic aerie at dusk, nests of glowing eggs on the ledges and young drakes in the sky")
ch.final_look = "the mother drake roaring from a volcano peak with a sky full of her young circling above"
ch.star_motif = "a cracked glowing egg inside a ring of drake wings"
ch.relic_look = "a small charm shaped like a cracked dragon egg, orange light glowing from the crack"

# =====================================================================================================================
# 45. Kestrel Ashwing, Drake-Rider: Mount. Follower riders graft into your strongest other ally.
# =====================================================================================================================
B.keyword("mount", "Mount", "When summoned: If I'm a follower and you have a drake, I mount your strongest other ally: "
          "it gains my Power, Health and keywords and I leave play.",
          [ab("on_summon", op("graft", target="self", into="strongest_other_ally"),
              cond=[NOT(cond("source_is_champion")), HAS_DRAKE])],
          glyph="a riding saddle with stirrups and drake-wing straps", look="wind", ai_value=0.6)
MT = X + "mount"
FR = X + "fledgling_rider"
MOUNTED = cond("event_unit_has_keyword", keyword=MT)
ch = B.champion("kestrel", "Kestrel Ashwing", "Drake-Rider", DC, "the Ashwing Roost",
                "Kestrel and her drake Ashwing have flown together since she was nine. She trains the clan's riders, "
                "and her rule is simple: a rider on the ground is half a rider. Every lancer she sends up makes the "
                "drake beneath them deadlier.",
                "tempo", ["equipment", "growth"], "intermediate", ["equipment", "assault"], "drake", "claw")
B.form("kestrel", "Kestrel Ashwing", 3, 3, 3, [MT, "quick_attack"],
       "When you mount an ally, draw 1 (once a round). Level up: You've mounted 3 times.",
       [ab("ally_grafted", draw(1), per_round=1)],
       "a young drake-rider in a leather flying coat lifting her lance from the saddle of a grey-winged drake",
       level_up=lu("grafts", 3, "kestrel_2"))
B.form("kestrel_2", "Kestrel, Sky Lancer", 3, 4, 4, [MT, "quick_attack"],
       "When you mount an ally, grant it Quick Attack and draw 1 (once a round). Level up: You've mounted 7 times.",
       [ab("ally_grafted", grant("event_unit", "quick_attack")), ab("ally_grafted", draw(1), per_round=1)],
       "the drake-rider diving through clouds on her grey drake, lance levelled at an enemy below",
       level_up=lu("grafts", 7, "kestrel_3"))
B.form("kestrel_3", "Kestrel, Wing-Marshal", 3, 6, 5, [MT, "quick_attack", "overwhelm"],
       "When you mount an ally, grant it Quick Attack and +2|+1. When a mounted ally strikes the enemy Nexus, draw 1 "
       "(once a round).",
       [ab("ally_grafted", grant("event_unit", "quick_attack"), perm("event_unit", 2, 1)),
        ab("ally_strikes_nexus", draw(1), cond=MOUNTED, per_round=1)],
       "the drake-rider leading a whole wing of mounted lancers across a burning sky, a banner streaming from her lance")
B.unit("fledgling_rider", "Fledgling Rider", 1, 1, 1, [MT, "quick_attack"], "", [], "common",
       "an eager young rider in an oversized flying helmet clutching a short lance", subtypes=RIDER)
B.unit("clan_lancer", "Clan Lancer", 2, 2, 2, [MT, "challenger"], "", [], "common",
       "a clan lancer with a long barbed lance and a red pennant", subtypes=RIDER)
B.unit("shield_rider", "Shield Rider", 2, 1, 4, [MT, "tough"], "", [], "common",
       "a broad rider carrying a round shield painted with a drake's eye", subtypes=RIDER)
B.unit("veteran_skyrider", "Veteran Skyrider", 4, 3, 3, [MT, "overwhelm"], "When summoned: Draw 1.",
       [ab("on_summon", draw(1))], "rare", "a grizzled rider with a scarred face and wind-burnt goggles",
       subtypes=RIDER)
B.unit("saddled_drake", "Saddled Drake", 3, 3, 4, [], "When summoned: Create a Fledgling Rider in hand.",
       [ab("on_summon", create(FR))], "common",
       "a sturdy brown drake wearing an empty saddle, looking back for its rider", subtypes=DRAKE)
B.spell("saddle_up", "Saddle Up", 1, "burst", "Create a Fledgling Rider in hand. It costs 1 less.",
        [create(FR), op("reduce_cost", cards="newest_hand_card", amount=1)], "common",
        "a rider swinging up into a drake's saddle in one smooth motion")
B.spell("riders_charge", "Riders' Charge", 3, "slow", "Grant your drakes +2|+1 and Quick Attack this round.",
        [ws(temp("all_allies", 2, 1)), ws(grant("all_allies", "quick_attack", "round"))], "rare",
        "a line of drake-riders diving together out of the sun, lances down")
B.champion_spell("wing_and_saddle", "Wing and Saddle", 3, "slow",
                 "Summon a Fledgling Rider. Grant your strongest ally +2|+2.",
                 [summon(FR), perm("strongest_ally", 2, 2)],
                 "the drake-rider hauling a young rider up into the saddle behind her as her drake takes off")
B.unit("sky_squire", "Sky Squire", 1, 2, 1, [MT, "scout"], "", [], "common",
       "a squire running along a cliff edge with a spare saddle on his back", subtypes=RIDER, support=True)
B.unit("harness_maker", "Harness Maker", 2, 2, 3, [], "When you mount an ally, grant it +1|+1.",
       [ab("ally_grafted", perm("event_unit", 1, 1))], "common",
       "a leatherworker stitching a great drake harness in a cave workshop", subtypes=SMITH, support=True)
B.equipment("drake_saddle", "Drake Saddle", 2, 1, 1, [], "When equipped: Create a Fledgling Rider in hand.",
            [ab("on_equip", create(FR))], "common", "a worn leather drake saddle with brass rings and stirrups",
            support=True)
B.spell("rider_ambush", "Rider Ambush", 2, "fast", "Summon a Fledgling Rider. Grant your allies +1|+0 this round.",
        [summon(FR), temp("all_allies", 1, 0)], "common", "riders dropping from a cloud bank onto surprised foes",
        support=True)
B.unit("wind_rider", "Wind Rider", 3, 2, 2, [MT, "elusive"], "", [], "rare",
       "a slim rider in pale silks almost lost in a gust of wind", subtypes=RIDER, support=True)
B.unit("ashwing_broodling", "Ashwing Broodling", 4, 4, 5, [], "When summoned: Create a Clan Lancer in hand.",
       [ab("on_summon", create(X + "clan_lancer"))], "rare",
       "a grey-winged young drake of Ashwing's line, spreading its wings on a roost", subtypes=DRAKE, support=True)
B.spell("rising_thermals", "Rising Thermals", 1, "burst", "Grant an ally +1|+1 and Elusive this round.",
        [temp("chosen", 1, 1), grant("chosen", "elusive", "round")], "common",
        "a drake riding a column of hot air up a cliff face", target="ally_unit", support=True)
B.unit("elder_rider", "Elder Rider", 5, 4, 4, [MT, "barrier"], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "epic", "a white-haired rider in gleaming scale armour, calm and sure", subtypes=RIDER, support=True)
ch.deck = {X + "kestrel": 2, X + "wing_and_saddle": 2, X + "fledgling_rider": 2, X + "clan_lancer": 2,
           X + "shield_rider": 2, X + "veteran_skyrider": 2, X + "saddled_drake": 2, X + "saddle_up": 2,
           X + "sky_squire": 2, X + "ashwing_broodling": 2}
ch.reward_cards = [X + "riders_charge", X + "harness_maker", X + "elder_rider"]
ch.stars = {
    1: S("First Flight", "Game Start: Add 1 mount toward my level-up. When you mount an ally, grant it +1|+0.",
         gs(ctr("grafts")), ab("ally_grafted", perm("event_unit", 1, 0))),
    2: S("Spare Saddle", "Game Start: Gain 1 mana gem and create a Fledgling Rider in hand.", gs(gem(), create(FR))),
    3: S("Sky Bond", "Game Start: Add 2 mounts toward my level-up. When you mount an ally, grant it +1|+1.",
         gs(ctr("grafts", 2)), ab("ally_grafted", perm("event_unit", 1, 1))),
    4: S("Bail Out", "When a mounted ally dies, summon a Fledgling Rider.",
         ab("ally_dies", summon(FR), cond=cond("event_card_subtype", subtype="drake"))),
    5: S("Riders of the Clans", "Your riders have Quick Attack.",
         ab("ally_summoned", grant("event_unit", "quick_attack"), cond=IS_RIDER)),
    6: S("A Thousand Saddles", "Round Start: Summon a Fledgling Rider. When a mounted ally attacks, grant all attackers "
         "+1|+1 this round.", rs(summon(FR)), ab("ally_attacks", temp("attacking_allies", 1, 1), cond=MOUNTED)),
}
ch.sig = ("Ashwing Harness", 1, 1, ["overwhelm"])
ch.relic = ("Ashwing Spur", "When you mount an ally, grant it Barrier this round.",
            [ab("ally_grafted", grant("event_unit", "barrier", "round"))])
ch.mark3 = ("Mark of the Saddle", "First the saddle, then the sky.",
            "When you summon a rider, grant it +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=IS_RIDER)])
ch.mark6 = ("Mark of the Wing-Marshal", "When she flies, the whole clan flies.",
            "When you mount an ally, grant all allies +1|+0 this round.",
            [ab("ally_grafted", temp("all_allies", 1, 0))])
ch.item = dict(slug="riders_pennant", name="Rider's Pennant", rarity="rare", slots=["unit"],
               text="When summoned: Create a Fledgling Rider in hand.",
               look="a long red pennant with a drake-wing emblem tied to a lance tip", arch="equipment",
               abilities=[ab("on_summon", create(FR))])
ch.level_items = [(X + "fledgling_rider", "base:item_whetstone", "Your Fledgling Riders start with Whetstone (+2|+0)"),
                  (X + "saddle_up", "base:item_insight_rune", "Your Saddle Ups start with Insight Rune (also draw 1)"),
                  (X + "shield_rider", "base:item_padded_vest", "Your Shield Riders start with Padded Vest (+0|+3)"),
                  (X + "clan_lancer", "base:item_ram_plating", "Your Clan Lancers start with Ram Plating (Overwhelm)"),
                  (X + "saddled_drake", "base:item_giants_pulse", "Your Saddled Drakes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Empty Saddles", "Young riders keep vanishing on their first flights over {adventure}. Kestrel goes to look.",
             "A rogue drake had been hunting the newcomers. Ashwing chased it off the mountain for good."),
            ("The Long Flight", "A message must reach the far clans across {adventure} before the passes close.",
             "Kestrel flew it through a storm in a day and a night. The far clans still talk about it."),
            ("Rival Wings", "A rival roost says its riders are the best in the Clans, and dares Kestrel's to {adventure}.",
             "Kestrel's lancers won every race and every joust. The rivals now train at the Ashwing Roost."),
            ("Wing-Marshal", "Every roost sends its riders to Kestrel for one great flight over {adventure}.",
             "Wing after wing filled the sky behind her. The clans gave her the marshal's banner that night.")]
ch.look = ("a young woman drake-rider with short wind-tangled black hair, flying goggles and a scarred leather coat, "
           "seated on a grey-winged drake",
           "a high cliff roost above the clouds with saddled drakes waiting on the ledges")
ch.final_look = "the drake-rider leading a whole wing of mounted lancers across a burning sky"
ch.star_motif = "a drake-wing saddle with a crossed lance"
ch.relic_look = "a silver riding spur shaped like a drake's talon"

# =====================================================================================================================
# 46. Thorvaxis the Elder Wyrm: Wyrmcall. Small drakes make the huge ones cheaper.
# =====================================================================================================================
B.keyword("wyrmcall", "Wyrmcall", "When summoned: The costliest unit in your hand costs 1 less.",
          [ab("on_summon", CHEAPEN, ctr("wyrmcalls"))],
          glyph="a curled horn with a dragon's roar coming out of it", look="heat", ai_value=0.6)
WC = X + "wyrmcall"
BIG = cmp(EV_COST, ">=", 6)
ch = B.champion("thorvaxis", "Thorvaxis", "the Elder Wyrm", DC, "the Sleeping Peaks",
                "Thorvaxis has slept under the Sleeping Peaks for a thousand years. When the young drakes call loudly "
                "enough, the mountain shakes, the snow slides away, and the oldest wyrm of all opens his eyes.",
                "ramp", ["growth"], "beginner", ["giants", "empower"], "drake", "horns")
B.form("thorvaxis", "Thorvaxis", 7, 7, 7, [WC, "overwhelm"],
       "When summoned: Grant your other drakes +1|+1. Level up: Wyrmcall has gone off 6 times.",
       [ab("on_summon", ws(perm("other_allies", 1, 1)))],
       "a colossal ancient dragon with stone-grey scales rising out of a cracking mountainside, snow sliding off his back",
       level_up=lu("wyrmcalls", 6, "thorvaxis_2"))
B.form("thorvaxis_2", "Thorvaxis, the Wakened Wyrm", 7, 8, 8, [WC, "overwhelm"],
       "When I attack: Grant your other drakes +2|+0 this round. Round Start: The costliest unit in your hand costs 1 "
       "less. Level up: Wyrmcall has gone off 12 times.",
       [ab("on_attack", ws(temp("other_allies", 2, 0))), rs(CHEAPEN)],
       "the colossal grey dragon spreading wings that cover half a valley, young drakes flying in his shadow",
       level_up=lu("wyrmcalls", 12, "thorvaxis_3"))
B.form("thorvaxis_3", "Thorvaxis, the Mountain That Flies", 7, 10, 10, [WC, "overwhelm", "tough"],
       "When I attack: Grant other attackers +3|+0 and Overwhelm this round. Round Start: The costliest unit in your "
       "hand costs 2 less.",
       [ab("on_attack", temp("attacking_allies", 3, 0), grant("attacking_allies", "overwhelm", "round")),
        rs(op("reduce_cost", cards="costliest_hand_unit", amount=2))],
       "the ancient dragon in flight with a whole mountain ridge still clinging to his back, clouds parting around him")
B.unit("cinder_drakeling", "Cinder Drakeling", 1, 1, 2, [WC], "", [], "common",
       "a small sooty drakeling shrieking up at a smoking mountain", subtypes=DRAKE)
B.unit("ridge_drake", "Ridge Drake", 2, 2, 3, [WC], "", [], "common",
       "a lean brown drake perched on a narrow ridge, calling into the wind", subtypes=DRAKE)
B.unit("cliff_drake", "Cliff Drake", 3, 3, 3, [WC], "When summoned: Draw a drake.", [ab("on_summon", draw(1, subtype="drake"))],
       "common", "a heavy-jawed drake clinging to a cliff face with all four claws", subtypes=DRAKE)
B.unit("old_bone_drake", "Old Bone Drake", 6, 6, 6, [WC, "overwhelm"], "", [], "rare",
       "a huge old drake with pale scales like weathered bone and moss on its horns", subtypes=DRAKE)
B.unit("ash_wyrm", "Ash Wyrm", 8, 9, 8, ["overwhelm"], "When summoned: Deal 3 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 3), cond=HAS_ENEMY)], "epic",
       "a black wyrm wreathed in ash clouds bursting out of a volcanic vent", subtypes=DRAKE)
B.spell("wake_the_ancients", "Wake the Ancients", 1, "burst", "The costliest unit in your hand costs 2 less. Draw 1.",
        [op("reduce_cost", cards="costliest_hand_unit", amount=2), draw(1)], "common",
        "a crowd of young drakes roaring at a sleeping mountain until it opens one eye")
B.spell("aerie_feast", "Aerie Feast", 3, "slow", "Gain 1 mana gem. Draw a drake.", [gem(), draw(1, subtype="drake")],
        "rare", "drakes tearing into a roasted ox on a mountain ledge")
B.landmark("wyrm_hollow", "Wyrm Hollow", 3, "Round Start: The costliest unit in your hand costs 1 less.",
           [rs(CHEAPEN)], "epic", "a vast cave mouth in a mountain, warm breath steaming out of the dark")
B.champion_spell("elders_roar", "Elder's Roar", 5, "slow",
                 "Grant your drakes +2|+2. The costliest unit in your hand costs 2 less.",
                 [ws(perm("all_allies", 2, 2)), op("reduce_cost", cards="costliest_hand_unit", amount=2)],
                 "the ancient grey dragon roaring at the sky as the young drakes around him roar back")
B.unit("ridge_whelp", "Ridge Whelp", 1, 2, 1, [WC], "", [], "common",
       "a scrappy little drake whelp hopping between boulders", subtypes=DRAKE, support=True)
B.unit("mountain_shaker", "Mountain Shaker", 7, 7, 7, ["overwhelm"], "When summoned: Deal 2 to all enemies.",
       [ab("on_summon", dmg("all_enemies", 2))], "epic",
       "a giant drake landing so hard the mountain cracks beneath it", subtypes=DRAKE, support=True)
B.spell("burning_ascent", "Burning Ascent", 2, "slow", "Gain 1 mana gem. Draw 1.", [gem(), draw(1)], "common",
        "a drake climbing a column of volcanic smoke toward a red sky", support=True)
B.unit("wyrm_keeper", "Wyrm Keeper", 3, 2, 4, [], "When you summon a unit costing 6 or more, grant it +2|+2.",
       [ab("ally_summoned", perm("event_unit", 2, 2), cond=BIG)], "rare",
       "an old clan keeper with a staff of dragon bone, tending a sleeping wyrm", subtypes=RIDER, support=True)
B.unit("skyfall_drake", "Skyfall Drake", 5, 5, 5, [WC, "overwhelm"], "", [], "rare",
       "a big crimson drake diving out of the clouds", subtypes=DRAKE, support=True)
B.spell("elder_scale", "Elder Scale", 2, "fast", "Grant an ally +3|+3 this round.", [temp("chosen", 3, 3)], "common",
        "a single huge dragon scale held up like a shield", target="ally_unit", support=True)
B.spell("ancient_awakening", "Ancient Awakening", 4, "slow", "Gain 1 mana gem. Draw 2.", [gem(), draw(2)], "rare",
        "an old dragon's eye opening in the dark of a cave", support=True)
B.unit("primeval_drake", "Primeval Drake", 9, 10, 10, ["overwhelm", "tough"],
       "When summoned: Grant your other drakes +2|+2.", [ab("on_summon", ws(perm("other_allies", 2, 2)))], "epic",
       "a primeval dragon as old as the mountains, lava glowing between its scales", subtypes=DRAKE, support=True)
ch.deck = {X + "thorvaxis": 2, X + "elders_roar": 2, X + "cinder_drakeling": 2, X + "ridge_drake": 2,
           X + "cliff_drake": 2, X + "old_bone_drake": 2, X + "ash_wyrm": 2, X + "wake_the_ancients": 2,
           X + "ridge_whelp": 2, X + "burning_ascent": 2}
ch.reward_cards = [X + "aerie_feast", X + "wyrm_hollow", X + "primeval_drake"]
ch.stars = {
    1: S("Old Bones Stir", "Game Start: Add 1 Wyrmcall toward my level-up. The costliest unit in your hand costs 1 less.",
         gs(ctr("wyrmcalls"), CHEAPEN)),
    2: S("Mountain Hoard", "Game Start: Gain 1 mana gem and create a Wake the Ancients in hand.",
         gs(gem(), create(X + "wake_the_ancients"))),
    3: S("The Peaks Tremble", "Game Start: Add 2 Wyrmcalls toward my level-up. The costliest unit in your hand costs 2 less.",
         gs(ctr("wyrmcalls", 2), op("reduce_cost", cards="costliest_hand_unit", amount=2))),
    4: S("Echoing Call", "When you summon an ally with Wyrmcall, the costliest unit in your hand costs 1 less again.",
         ab("ally_summoned", CHEAPEN, cond=cond("event_unit_has_keyword", keyword=WC))),
    5: S("Giants of the Clans", "When you summon a drake costing 6 or more, grant it +2|+2 and Overwhelm.",
         ab("ally_summoned", perm("event_unit", 2, 2), grant("event_unit", "overwhelm"), cond=[IS_DRAKE, BIG])),
    6: S("The Sky Darkens", "When you summon a drake costing 7 or more, deal 3 to all enemies and grant your other drakes "
         "+2|+2.", ab("ally_summoned", dmg("all_enemies", 3), ws(perm("other_allies", 2, 2)),
                     cond=[IS_DRAKE, cmp(EV_COST, ">=", 7)])),
}
ch.sig = ("Elder Crown", 2, 2, ["tough"])
ch.relic = ("Wyrmheart Ember", "When you summon a drake costing 7 or more, draw 1.",
            [ab("ally_summoned", draw(1), cond=[IS_DRAKE, cmp(EV_COST, ">=", 7)])])
ch.mark3 = ("Mark of the Sleeping Peaks", "Small voices wake big things.",
            "When you summon a drake costing 3 or less, the costliest unit in your hand costs 1 less.",
            [ab("ally_summoned", CHEAPEN, cond=[IS_DRAKE, cmp(EV_COST, "<=", 3)])])
ch.mark6 = ("Mark of the Mountain That Flies", "When he moves, the map changes.",
            "When an ally costing 7 or more attacks, grant all attackers +2|+0 this round.",
            [ab("ally_attacks", temp("attacking_allies", 2, 0), cond=cmp(EV_COST, ">=", 7))])
ch.item = dict(slug="wyrmbone_horn", name="Wyrmbone Horn", rarity="rare", slots=["unit"], text="Wyrmcall.",
               look="a long curled horn carved from dragon bone", arch="giants", keywords=[WC])
ch.level_items = [(X + "cinder_drakeling", "base:item_whetstone", "Your Cinder Drakelings start with Whetstone (+2|+0)"),
                  (X + "wake_the_ancients", "base:item_insight_rune", "Your Wake the Ancients start with Insight Rune (also draw 1)"),
                  (X + "ridge_drake", "base:item_padded_vest", "Your Ridge Drakes start with Padded Vest (+0|+3)"),
                  (X + "cliff_drake", "base:item_giants_pulse", "Your Cliff Drakes start with Giant's Pulse (+3|+3 and Regeneration)"),
                  (X + "old_bone_drake", "base:item_lean_build", "Your Old Bone Drakes start with Lean Build (cost 1 less)")]
ch.story = [("Restless Sleep", "Thorvaxis turns in his sleep, and avalanches bury the roads to {adventure}.",
             "Something was gnawing at the roots of the mountain. One snort of the old wyrm's breath ended it."),
            ("The Calling", "The young drakes gather in {adventure} to call the elder awake.",
             "They called for a night and a day, and the mountain answered."),
            ("Old Debts", "Something that wronged Thorvaxis a thousand years ago still lives in {adventure}.",
             "It had grown old and small. Thorvaxis had not. The debt is paid."),
            ("The Mountain Flies", "Thorvaxis lifts the ridge from his back and flies for {adventure}.",
             "The clans watched a mountain cross the sky. There is a new valley where he used to sleep.")]
ch.look = ("a colossal ancient dragon with stone-grey scales, moss and snow on his horns and eyes like molten gold",
           "a range of snowy peaks splitting open as the dragon rises from beneath them")
ch.final_look = "the ancient dragon in flight with a mountain ridge still clinging to his back"
ch.star_motif = "a dragon's eye opening inside a mountain peak"
ch.relic_look = "a fist-sized ember shaped like a dragon's heart, glowing inside a cage of bone"

# =====================================================================================================================
# 47. Rangva Scalebreaker, Clan-Chief: Clanbond. Every drake grows with the clan around it.
# =====================================================================================================================
CBV = {"min": [{"sub": [DRAKES, 1]}, 3]}
B.keyword("clanbond", "Clanbond", "When summoned: I get +1|+1 for each other drake you have (up to +3).",
          [ab("on_summon", perm("self", CBV, CBV), ctr("clanbonds"))],
          glyph="three drake claws gripping one iron ring", look="bloodglow", ai_value=0.7)
CB = X + "clanbond"
WHELPLING = X + "clan_whelp"
ch = B.champion("rangva", "Rangva Scalebreaker", "Clan-Chief", DC, "the Iron Crag",
                "Rangva broke the scales of three rival chiefs to unite the clans of the Iron Crag. She is a scarred "
                "war-drake with a voice like a rockslide, and every drake that flies beside her fights like two.",
                "aggro", ["swarm", "growth"], "beginner", ["swarm", "empower"], "drake", "crown")
B.form("rangva", "Rangva Scalebreaker", 3, 3, 3, [CB],
       "When you summon another drake, grant it +1|+0. Level up: You've summoned 5 other drakes.",
       [ab("ally_summoned", perm("event_unit", 1, 0), ctr("drakes_summoned"), cond=[IS_DRAKE, OTHER])],
       "a scarred iron-grey war-drake with broken horns and a chieftain's torc around her neck, roaring",
       level_up=lu("drakes_summoned", 5, "rangva_2"))
B.form("rangva_2", "Rangva, Breaker of Chiefs", 3, 4, 4, [CB, "quick_attack"],
       "When you summon another drake, grant it +1|+1. Round Start: Grant your drakes +1|+0. Level up: You've summoned "
       "12 other drakes.",
       [ab("ally_summoned", perm("event_unit", 1, 1), ctr("drakes_summoned"), cond=[IS_DRAKE, OTHER]),
        rs(ws(perm("all_allies", 1, 0)))],
       "the scarred war-drake standing on a crag over three broken chieftain banners",
       level_up=lu("drakes_summoned", 12, "rangva_3"))
B.form("rangva_3", "Rangva, Chief of All Clans", 3, 6, 6, [CB, "quick_attack", "overwhelm"],
       "When you summon another drake, grant it +2|+1 and grant your other drakes +1|+0. Round Start: Grant your "
       "drakes +1|+0.",
       [ab("ally_summoned", perm("event_unit", 2, 1), ws(perm("other_allies", 1, 0)), cond=[IS_DRAKE, OTHER]),
        rs(ws(perm("all_allies", 1, 0)))],
       "the war-drake chieftain roaring from a mountain top while every clan's drakes fly in formation behind her")
B.unit("clan_whelp", "Clan Whelp", 1, 1, 1, [CB], "", [], "common",
       "a fierce little drake whelp with clan war paint on its snout", subtypes=DRAKE)
B.unit("clan_skirmisher", "Clan Skirmisher", 2, 2, 2, [CB, "quick_attack"], "", [], "common",
       "a fast red drake darting low over the rocks", subtypes=DRAKE)
B.unit("clan_drake", "Clan Drake", 3, 3, 3, [CB], "", [], "common",
       "a sturdy clan war-drake with iron rings through its frills", subtypes=DRAKE)
B.unit("scarred_warwing", "Scarred Warwing", 4, 4, 4, [CB, "tough"], "", [], "rare",
       "an old war-drake covered in healed scars and patched armour plates", subtypes=DRAKE)
B.spell("warhorn_of_the_clans", "Warhorn of the Clans", 2, "fast", "Grant your drakes +2|+1 this round.",
        [ws(temp("all_allies", 2, 1))], "common", "a clan warrior blowing a huge horn from a mountain ledge")
B.spell("call_the_clans", "Call the Clans", 4, "slow", "Summon 2 Clan Whelps.", [summon(WHELPLING, 2)], "rare",
        "young drakes swooping down to a chieftain's rock from every direction")
B.unit("clan_elder", "Clan Elder", 5, 4, 5, [CB], "When summoned: Grant your other drakes +1|+1.",
       [ab("on_summon", ws(perm("other_allies", 1, 1)))], "rare",
       "a white-bearded old drake with a staff of carved horn", subtypes=DRAKE)
B.landmark("clanhold", "Clanhold", 3, "When you summon a drake, grant it +0|+1 and +1|+0.",
           [ab("ally_summoned", perm("event_unit", 1, 1), cond=IS_DRAKE)], "epic",
           "a mountain fortress built into a crag, clan banners hanging from every ledge")
B.champion_spell("blood_of_the_clans", "Blood of the Clans", 4, "slow", "Summon a Clan Whelp. Grant your drakes +1|+1.",
                 [summon(WHELPLING), ws(perm("all_allies", 1, 1))],
                 "the scarred war-drake chieftain pressing her claw to a young whelp's brow before the clan")
B.unit("clan_runner", "Clan Runner", 1, 2, 1, ["scout"], "", [], "common",
       "a lean young drake racing along a mountain path with a message tied to its neck", subtypes=DRAKE, support=True)
B.unit("war_drum_drake", "War-Drum Drake", 2, 2, 3, [], "When you summon another drake, grant it +1|+0.",
       [ab("ally_summoned", perm("event_unit", 1, 0), cond=[IS_DRAKE, OTHER])], "common",
       "a drake with war drums strapped to its sides, drumming with its tail", subtypes=DRAKE, support=True)
B.spell("rallying_roar", "Rallying Roar", 2, "burst", "Grant your drakes +1|+1 this round. Draw 1.",
        [ws(temp("all_allies", 1, 1)), draw(1)], "common", "a chieftain drake roaring, the clan roaring back",
        support=True)
B.equipment("clan_banner", "Clan Banner", 2, 1, 1, [], "When equipped: Grant your other drakes +1|+0.",
            [ab("on_equip", ws(perm("other_allies", 1, 0)))], "rare",
            "a tattered clan banner with three claw marks on an iron pole", support=True)
B.unit("shieldscale_drake", "Shieldscale Drake", 3, 2, 5, [CB, "tough"], "", [], "common",
       "a heavy drake with plate-like scales, standing in front of the others", subtypes=DRAKE, support=True)
B.unit("fanged_charger", "Fanged Charger", 4, 5, 3, ["overwhelm"], "When I attack: Grant me +1|+0 this round for each "
       "other drake you have.", [ab("on_attack", temp("self", {"sub": [DRAKES, 1]}, 0))], "rare",
       "a long-fanged drake charging along the ground with its wings folded back", subtypes=DRAKE, support=True)
B.spell("clan_reunion", "Clan Reunion", 5, "slow", "Summon 2 Clan Runners. Grant your drakes +1|+1.",
        [summon(X + "clan_runner", 2), ws(perm("all_allies", 1, 1))], "rare",
        "drakes of every colour landing together in a great mountain hall", support=True)
B.unit("the_great_moot", "The Great Moot", 7, 6, 6, [CB, "overwhelm"], "When summoned: Grant your other drakes +2|+2.",
       [ab("on_summon", ws(perm("other_allies", 2, 2)))], "epic",
       "an enormous gathering of drakes around one huge ancient chief drake", subtypes=DRAKE, support=True)
ch.deck = {X + "rangva": 2, X + "blood_of_the_clans": 2, X + "clan_whelp": 2, X + "clan_skirmisher": 2,
           X + "clan_drake": 2, X + "scarred_warwing": 2, X + "warhorn_of_the_clans": 2, X + "call_the_clans": 2,
           X + "clan_runner": 2, X + "war_drum_drake": 2}
ch.reward_cards = [X + "clan_elder", X + "clanhold", X + "the_great_moot"]
ch.stars = {
    1: S("Kin Gathered", "Game Start: Add 1 drake toward my level-up. When you summon a drake, grant it +0|+1.",
         gs(ctr("drakes_summoned")), ab("ally_summoned", perm("event_unit", 0, 1), cond=IS_DRAKE)),
    2: S("Young Blood", "Game Start: Gain 1 mana gem and create a Clan Whelp in hand.", gs(gem(), create(WHELPLING))),
    3: S("Kin United", "Game Start: Add 2 drakes toward my level-up. When you summon a drake, grant it +1|+1.",
         gs(ctr("drakes_summoned", 2)), ab("ally_summoned", perm("event_unit", 1, 1), cond=IS_DRAKE)),
    4: S("Roar of the Clan", "When you summon a drake, grant your other drakes +1|+0 this round.",
         ab("ally_summoned", ws(temp("other_allies", 1, 0)), cond=IS_DRAKE)),
    5: S("One Clan", "When you summon a drake without Clanbond, grant it +1|+1 for each other drake you have (up to +2).",
         ab("ally_summoned", perm("event_unit", {"min": [{"sub": [DRAKES, 1]}, 2]}, {"min": [{"sub": [DRAKES, 1]}, 2]}),
            cond=[IS_DRAKE, NOT(cond("event_unit_has_keyword", keyword=CB))])),
    6: S("Moot of All Clans", "Round Start: If you have 4 or more drakes, grant them +2|+2 and Overwhelm.",
         rs(ws(perm("all_allies", 2, 2)), ws(grant("all_allies", "overwhelm")), cond=cmp(DRAKES, ">=", 4))),
}
ch.sig = ("Chieftain's Torc", 1, 1, ["quick_attack"])
ch.relic = ("Scalebreaker Torc", "Round End: Grant your drakes +0|+1.", [re_(ws(perm("all_allies", 0, 1)))])
ch.mark3 = ("Mark of the Iron Crag", "Lose one, and the clan grows angrier.",
            "When an allied drake dies, grant your strongest ally +1|+1.",
            [ab("ally_dies", perm("strongest_ally", 1, 1), cond=IS_DRAKE)])
ch.mark6 = ("Mark of the Chief of Chiefs", "She calls, and the young ones come.",
            "Round Start: If you have 3 or more drakes, summon a Clan Whelp.",
            [rs(summon(WHELPLING), cond=cmp(DRAKES, ">=", 3))])
ch.item = dict(slug="clan_warpaint", name="Clan Warpaint", rarity="rare", slots=["unit"], text="Clanbond.",
               look="three red claw marks of war paint on a scaled hide", arch="swarm", keywords=[CB])
ch.level_items = [(X + "clan_whelp", "base:item_whetstone", "Your Clan Whelps start with Whetstone (+2|+0)"),
                  (X + "warhorn_of_the_clans", "base:item_thrift_rune", "Your Warhorns of the Clans start with Thrift Rune (cost 1 less)"),
                  (X + "clan_drake", "base:item_padded_vest", "Your Clan Drakes start with Padded Vest (+0|+3)"),
                  (X + "clan_skirmisher", "base:item_duelists_ribbon", "Your Clan Skirmishers start with Duelist's Ribbon (Challenger)"),
                  (X + "scarred_warwing", "base:item_giants_pulse", "Your Scarred Warwings start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Chief Falls", "The chief of a small clan was killed in {adventure}. Rangva goes to avenge him.",
             "The killer was a hired beast. Rangva found who hired it, and the small clan joined hers."),
            ("Three Chiefs", "Three rival chiefs refuse Rangva's peace and wait for her in {adventure}.",
             "Rangva broke a scale from each of them. All three fly under her banner now."),
            ("The Old Feud", "Two clans have fought over {adventure} for a hundred years. Rangva says it ends now.",
             "She made both clans share the valley. They grumble, but they share it."),
            ("Chief of All Clans", "Every clan of the Drake Clans gathers in {adventure} for the Great Moot.",
             "The Moot named Rangva chief of all clans. She roared so loudly the snow fell from every peak.")]
ch.look = ("a scarred iron-grey war-drake chieftain with broken horns, a heavy torc of red iron and fierce amber eyes",
           "a rocky crag at sunrise with clan banners and war-drakes gathered on every ledge")
ch.final_look = "the war-drake chieftain roaring from a mountain top while every clan flies behind her"
ch.star_motif = "three drake claws gripping a red iron ring"
ch.relic_look = "a heavy torc of red iron with three claw-shaped ends"

# =====================================================================================================================
# 48. Glimmerscale the Hoard-Keeper: Glint. Hoard Coins in hand make drakes hit harder; spend them for mana and gold.
# =====================================================================================================================
COIN = X + "hoard_coin"
COINS = {"subtype_count": "hoard", "in": "hand"}
B.keyword("glint", "Glint", "When I attack: I get +1|+0 this round for each Hoard Coin in your hand.",
          [ab("on_attack", temp("self", COINS, 0))],
          glyph="a stack of gold coins with a gleam of light on top", look="gilded", ai_value=0.6)
GL = X + "glint"
COIN_CAST = cond("event_card_subtype", subtype="hoard")
ch = B.champion("glimmerscale", "Glimmerscale", "the Hoard-Keeper", DC, "the Gilded Deep",
                "Glimmerscale sleeps on the greatest hoard in the Clans and knows every coin in it by name. Her scales "
                "shine brighter the richer she is, and she is very, very rich. She lends coins to the clans, and "
                "always, always gets them back.",
                "midrange", ["engine", "growth"], "intermediate", ["engine", "empower"], "drake", "crown")
B.form("glimmerscale", "Glimmerscale", 4, 4, 6, [GL],
       "When summoned: Create 2 Hoard Coins in hand. Level up: You've spent 4 Hoard Coins.",
       [ab("on_summon", create(COIN, 2))],
       "a gleaming gold-scaled dragon curled on a mountain of coins and goblets, one eye open",
       level_up=lu("coins_spent", 4, "glimmerscale_2"))
B.form("glimmerscale_2", "Glimmerscale, Hoard-Warden", 4, 6, 6, [GL, "tough"],
       "Round Start: Create a Hoard Coin in hand. Level up: You've spent 10 Hoard Coins.",
       [rs(create(COIN))],
       "the gold-scaled dragon rising from her hoard, coins sliding off her back in a glittering stream",
       level_up=lu("coins_spent", 10, "glimmerscale_3"))
B.form("glimmerscale_3", "Glimmerscale, the Golden Wyrm", 4, 7, 8, [GL, "tough"],
       "Round Start: Create a Hoard Coin in hand. When I attack: Grant other attackers +1|+0 this round for each "
       "Hoard Coin in your hand.",
       [rs(create(COIN)), ab("on_attack", temp("attacking_allies", COINS, 0))],
       "the golden dragon in flight trailing a river of coins, her scales blazing like the sun")
B.spell("hoard_coin", "Hoard Coin", 0, "burst", "Refill 1 mana. If you win this battle, gain 1 gold.",
        [op("refill_mana", amount=1), op("gain_gold", amount=1), ctr("coins_spent")], None,
        "a heavy gold coin stamped with a coiled dragon, glinting", token=True, subtypes=["hoard"])
B.unit("coin_snatcher", "Coin Snatcher", 1, 1, 2, [], "When summoned: Create a Hoard Coin in hand.",
       [ab("on_summon", create(COIN))], "common", "a grinning young clan thief with a pouch full of gold coins",
       subtypes=RIDER)
B.unit("gilded_drakeling", "Gilded Drakeling", 2, 3, 3, [GL], "", [], "common",
       "a small drake with gold leaf flaking from its scales, clutching one coin", subtypes=DRAKE)
B.unit("hoard_sentry", "Hoard Sentry", 3, 3, 5, [GL], "When summoned: Create a Hoard Coin in hand.",
       [ab("on_summon", create(COIN))], "common", "a suspicious drake sitting on a chest of gold, glaring",
       subtypes=DRAKE)
B.spell("count_the_hoard", "Count the Hoard", 2, "slow", "Draw 1, and 1 more for each 3 Hoard Coins in your hand.",
        [draw({"add": [1, {"div": [COINS, 3]}]})], "common", "a dragon's claw sorting coins into neat towers")
B.spell("gold_rush", "Gold Rush", 1, "burst", "Create 2 Hoard Coins in hand.", [create(COIN, 2)], "common",
        "a spill of gold coins pouring from a split sack")
B.unit("treasure_drake", "Treasure Drake", 5, 4, 6, [GL, "tough"], "When summoned: Create 2 Hoard Coins in hand.",
       [ab("on_summon", create(COIN, 2))], "rare", "a big drake wearing a jewelled crown and gold chains",
       subtypes=DRAKE)
B.landmark("vault_of_glimmer", "Vault of Glimmer", 2, "When played: Create a Hoard Coin in hand. When you spend a Hoard "
           "Coin, grant your drakes +1|+0.",
           [ab("on_play", create(COIN)), ab("spell_cast", ws(perm("all_allies", 1, 0)), cond=COIN_CAST)], "epic",
           "a vast cave vault piled high with gold, gems and crowns")
B.champion_spell("glittering_breath", "Glittering Breath", 3, "fast",
                 "Create 2 Hoard Coins in hand. Grant an ally +1|+0 this round for each Hoard Coin in your hand.",
                 [create(COIN, 2), temp("chosen", COINS, 0)],
                 "the golden dragon breathing a cloud of glittering gold dust over her allies", target="ally_unit")
B.unit("gold_hungry_whelp", "Gold-Hungry Whelp", 1, 1, 2, [GL], "", [], "common",
       "a tiny drake whelp trying to swallow a coin bigger than its head", subtypes=DRAKE, support=True)
B.unit("clan_merchant", "Clan Merchant", 2, 2, 3, [], "When summoned: Create a Hoard Coin in hand.",
       [ab("on_summon", create(COIN))], "common", "a round-faced clan trader with scales and a money belt",
       subtypes=RIDER, support=True)
B.spell("golden_scales", "Golden Scales", 2, "burst", "Grant your drakes +1|+1 this round. Create a Hoard Coin in hand.",
        [ws(temp("all_allies", 1, 1)), create(COIN)], "common", "drake scales turning to shining gold", support=True)
B.spell("big_spender", "Big Spender", 3, "slow", "Draw 2. Create a Hoard Coin in hand.", [draw(2), create(COIN)],
        "rare", "a dragon tossing a handful of gold coins into the air", support=True)
B.unit("coinscale_drake", "Coinscale Drake", 3, 2, 4, [GL, "elusive"], "", [], "rare",
       "a slim drake whose scales are overlapping gold coins, gleaming in the dark", subtypes=DRAKE, support=True)
B.landmark("hoard_vault", "Hoard Vault", 3, "Round End: If you have 3 or more Hoard Coins in hand, grant your drakes +1|+1.",
           [re_(ws(perm("all_allies", 1, 1)), cond=cmp(COINS, ">=", 3))], "rare",
           "an iron-bound vault door in a cliff, gold light leaking around its edges", support=True)
B.unit("jewelled_drake", "Jewelled Drake", 4, 4, 4, [GL], "When I attack: Create a Hoard Coin in hand.",
       [ab("on_attack", create(COIN))], "rare", "a drake with gemstones grown into its hide, flashing in the light",
       subtypes=DRAKE, support=True)
B.unit("ancient_hoardwyrm", "Ancient Hoardwyrm", 7, 6, 8, [GL, "overwhelm"], "When summoned: Create 3 Hoard Coins in hand.",
       [ab("on_summon", create(COIN, 3))], "epic",
       "an ancient wyrm buried to its shoulders in treasure, coins raining from its wings", subtypes=DRAKE,
       support=True)
ch.deck = {X + "glimmerscale": 2, X + "glittering_breath": 2, X + "gilded_drakeling": 2,
           X + "hoard_sentry": 3, X + "gold_rush": 2, X + "treasure_drake": 2, X + "coin_snatcher": 3,
           X + "clan_merchant": 2, X + "coinscale_drake": 2}
ch.reward_cards = [X + "vault_of_glimmer", X + "count_the_hoard", X + "big_spender", X + "ancient_hoardwyrm"]
ch.stars = {
    1: S("Nest Egg", "Game Start: Add 1 spent coin toward my level-up and create a Hoard Coin in hand. When you spend a "
         "Hoard Coin, grant your strongest ally +1|+0.", gs(ctr("coins_spent"), create(COIN)),
         ab("spell_cast", perm("strongest_ally", 1, 0), cond=COIN_CAST)),
    2: S("Golden Morning", "Game Start: Gain 1 mana gem and create a Gold Rush in hand.", gs(gem(), create(X + "gold_rush"))),
    3: S("Hoard of Ages", "Game Start: Add 2 spent coins toward my level-up and create 2 Hoard Coins in hand. When you "
         "spend a Hoard Coin, grant your strongest ally +1|+1.", gs(ctr("coins_spent", 2), create(COIN, 2)),
         ab("spell_cast", perm("strongest_ally", 1, 1), cond=COIN_CAST)),
    4: S("Compound Interest", "Your Hoard Coins refill 1 more mana.",
         ab("spell_cast", op("refill_mana", amount=1), cond=COIN_CAST)),
    5: S("Gilded Clan", "Your drakes have Glint.", ab("ally_summoned", grant("event_unit", GL), cond=IS_DRAKE)),
    6: S("Dragon's Ransom", "Round Start: Grant your drakes +1|+1 for each 2 Hoard Coins in your hand.",
         rs(ws(perm("all_allies", {"div": [COINS, 2]}, {"div": [COINS, 2]})), cond=cmp(COINS, ">=", 2))),
}
ch.sig = ("Glimmering Scales", 1, 2, ["tough"])
ch.relic = ("Glimmer Pouch", "Game Start: Create 2 Hoard Coins in hand.", [gs(create(COIN, 2))])
ch.mark3 = ("Mark of the Gilded Deep", "Every coin comes home.",
            "When you spend a Hoard Coin, grant your weakest ally +1|+1.",
            [ab("spell_cast", perm("weakest_ally", 1, 1), cond=COIN_CAST)])
ch.mark6 = ("Mark of the Golden Wyrm", "Rich enough to buy the sky.",
            "Round Start: If you have 3 or more Hoard Coins in hand, draw 1.",
            [rs(draw(1), cond=cmp(COINS, ">=", 3))])
ch.item = dict(slug="coin_studded_collar", name="Coin-Studded Collar", rarity="rare", slots=["unit"],
               text="When summoned: Create a Hoard Coin in hand.", look="a leather collar studded with gold dragon coins",
               arch="engine", abilities=[ab("on_summon", create(COIN))])
ch.level_items = [(X + "gilded_drakeling", "base:item_whetstone", "Your Gilded Drakelings start with Whetstone (+2|+0)"),
                  (X + "gold_rush", "base:item_insight_rune", "Your Gold Rushes start with Insight Rune (also draw 1)"),
                  (X + "hoard_sentry", "base:item_padded_vest", "Your Hoard Sentries start with Padded Vest (+0|+3)"),
                  (X + "count_the_hoard", "base:item_thrift_rune", "Your Count the Hoards start with Thrift Rune (cost 1 less)"),
                  (X + "treasure_drake", "base:item_giants_pulse", "Your Treasure Drakes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("One Coin Missing", "One coin is missing from Glimmerscale's hoard. She tracks its smell to {adventure}.",
             "She found the coin, and the thief, and a second hoard the thief had been hiding. She took that too."),
            ("Bad Debts", "A clan that borrowed from Glimmerscale has stopped paying. Its chief hides in {adventure}.",
             "The chief paid in full, with interest, and a song in Glimmerscale's honour."),
            ("The Rival Hoard", "Rumour says a hoard bigger than hers lies under {adventure}.",
             "It was not bigger. It is now part of hers, which is bigger still."),
            ("The Golden Wyrm", "Glimmerscale rises from the Gilded Deep for {adventure}, every coin she owns trailing behind.",
             "The sky rained gold for an hour. Every coin found its way home by morning.")]
ch.look = ("a gleaming gold-scaled dragon with jewels set in her horns and clever emerald eyes",
           "a vast cavern piled with mountains of gold coins, goblets and crowns, lit by lava light")
ch.final_look = "the golden dragon in flight trailing a river of coins, her scales blazing like the sun"
ch.star_motif = "a dragon coiled around a single gold coin"
ch.relic_look = "a small velvet pouch bulging with gold dragon coins, one spilling out"

# =====================================================================================================================
# 49. Ysra Flamecaller: Breath. Drakes that attack sweep the enemy board with fire.
# =====================================================================================================================
B.keyword("breath", "Breath", "When I attack: Deal 1 to all enemies.",
          [ab("on_attack", dmg("all_enemies", 1), ctr("breaths"))],
          glyph="a cone of fire pouring from a dragon's open jaws", look="heat", ai_value=0.8)
BR = X + "breath"
HAS_BR = cond("event_unit_has_keyword", keyword=BR)
KINDLE = X + "kindle_the_flame"
ch = B.champion("ysra", "Ysra Flamecaller", "Flamecaller", DC, "the Burning Steps",
                "Ysra is the flamecaller of the clans: she sings to drakes and they breathe fire on her word. In battle "
                "she rides in the middle of the wing, calling the flames down on whoever stands below.",
                "control", ["removal", "growth"], "intermediate", ["removal", "assault"], "rider", "flame")
B.form("ysra", "Ysra Flamecaller", 3, 3, 4, [BR],
       "When summoned: Grant your strongest other ally Breath. Level up: Breath has gone off 5 times.",
       [ab("on_summon", grant("strongest_other_ally", BR))],
       "a tall drake-rider priestess in red robes raising a burning staff as a drake breathes fire behind her",
       level_up=lu("breaths", 5, "ysra_2"))
B.form("ysra_2", "Ysra, Voice of Fire", 3, 4, 5, [BR],
       "Round Start: Grant your strongest ally Breath. Level up: Breath has gone off 12 times.",
       [rs(grant("strongest_ally", BR))],
       "the flamecaller singing on a burning stair while three drakes breathe fire in a spiral around her",
       level_up=lu("breaths", 12, "ysra_3"))
B.form("ysra_3", "Ysra, the Firestorm", 3, 6, 6, [BR, "spellshield"],
       "Round Start: Grant your drakes Breath. When an ally with Breath attacks, deal 1 to the enemy Nexus.",
       [rs(ws(grant("all_allies", BR))), ab("ally_attacks", dmg("enemy_nexus", 1), cond=HAS_BR)],
       "the flamecaller floating above a sea of fire with a whole wing of drakes breathing flame below her")
B.unit("ember_acolyte", "Ember Acolyte", 1, 2, 2, [], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a young acolyte in singed red robes flicking a spark from her fingers", subtypes=RIDER)
B.unit("smoke_drake", "Smoke Drake", 2, 2, 3, [BR], "", [], "common",
       "a soot-black drake trailing smoke from its nostrils", subtypes=DRAKE)
B.unit("firebreath_drake", "Firebreath Drake", 4, 4, 4, [BR], "", [], "common",
       "a red drake rearing back, fire building in its throat", subtypes=DRAKE)
B.unit("pyre_drake", "Pyre Drake", 5, 4, 5, [BR, "overwhelm"], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 2), cond=HAS_ENEMY)], "rare",
       "a huge drake with glowing cracks in its scales landing on a burning pyre", subtypes=DRAKE)
B.spell("kindle_the_flame", "Kindle the Flame", 1, "burst", "Grant an ally Breath and +1|+0.",
        [grant("chosen", BR), perm("chosen", 1, 0)], "common",
        "a flamecaller blowing a spark into a drake's open mouth", target="ally_unit")
B.spell("searing_gust", "Searing Gust", 4, "slow", "Deal 2 to all enemies.", [dmg("all_enemies", 2)], "rare",
        "a wall of fire rolling down a mountain slope")
B.spell("ash_choked_sky", "Ash-Choked Sky", 3, "slow", "Deal 1 to all enemies. Create a Kindle the Flame in hand.",
        [dmg("all_enemies", 1), create(KINDLE)], "rare", "a sky turned black with ash over a burning valley")
B.champion_spell("flamecallers_rite", "Flamecaller's Rite", 4, "slow", "Grant your drakes Breath and +1|+0.",
                 [ws(grant("all_allies", BR)), ws(perm("all_allies", 1, 0))],
                 "the flamecaller standing in a ring of fire as every drake around her breathes flame upward")
B.unit("cinder_page", "Cinder Page", 1, 1, 1, [], "Last Breath: Deal 1 to all enemies.",
       [ab("on_death", dmg("all_enemies", 1))], "common", "a little page boy carrying a brazier of coals",
       subtypes=RIDER, support=True)
B.unit("spark_drake", "Spark Drake", 2, 3, 2, [], "When I attack: Deal 1 to the weakest enemy.",
       [ab("on_attack", dmg("weakest_enemy", 1))], "common", "a quick little drake spitting sparks as it flies",
       subtypes=DRAKE, support=True)
B.spell("lick_of_flame", "Lick of Flame", 1, "burst", "Deal 2 to an enemy. Grant an ally +1|+0 this round.",
        [dmg("chosen", 2), temp("chosen2", 1, 0)], "common", "a tongue of flame curling around a shield",
        targets=["enemy_unit", "ally_unit"], support=True)
B.unit("ember_drake", "Ember Drake", 3, 3, 3, [BR], "", [], "common",
       "an orange drake with glowing embers drifting off its wings", subtypes=DRAKE, support=True)
B.unit("flamecaller_novice", "Flamecaller Novice", 2, 2, 3, [], "When an ally with Breath attacks, grant it +0|+1.",
       [ab("ally_attacks", perm("event_unit", 0, 1), cond=HAS_BR)], "common",
       "a young novice in red robes singing to a drake with her eyes closed", subtypes=RIDER, support=True)
B.unit("scorchwing", "Scorchwing", 4, 4, 3, [BR, "elusive"], "", [], "rare",
       "a narrow drake with flaming wingtips streaking through smoke", subtypes=DRAKE, support=True)
B.spell("firestorm", "Firestorm", 6, "slow", "Deal 3 to all enemies.", [dmg("all_enemies", 3)], "epic",
        "a storm of fire falling from a red sky onto a battlefield", support=True)
B.unit("elder_flamecaller", "Elder Flamecaller", 5, 3, 6, [], "Round Start: Grant your strongest drake Breath this round.",
       [rs(grant("strongest_ally", BR, "round"))], "rare",
       "an old flamecaller with a burning crown of iron, leaning on a staff", subtypes=RIDER, support=True)
ch.deck = {X + "ysra": 2, X + "flamecallers_rite": 2, X + "ember_acolyte": 2, X + "smoke_drake": 2,
           X + "firebreath_drake": 2, X + "pyre_drake": 2, X + "kindle_the_flame": 2, X + "searing_gust": 2,
           X + "spark_drake": 2, X + "ember_drake": 2}
ch.reward_cards = [X + "ash_choked_sky", X + "scorchwing", X + "firestorm"]
ch.stars = {
    1: S("Smouldering", "Game Start: Add 1 Breath toward my level-up. When an ally with Breath attacks, grant it +1|+0 "
         "this round.", gs(ctr("breaths")), ab("ally_attacks", temp("event_unit", 1, 0), cond=HAS_BR)),
    2: S("Spare Spark", "Game Start: Gain 1 mana gem and create a Kindle the Flame in hand.", gs(gem(), create(KINDLE))),
    3: S("Burning Bright", "Game Start: Add 2 Breaths toward my level-up. When an ally with Breath attacks, grant it "
         "+2|+1 this round.", gs(ctr("breaths", 2)), ab("ally_attacks", temp("event_unit", 2, 1), cond=HAS_BR)),
    4: S("Scorched Earth", "Round Start: Deal 1 to all enemies.", rs(dmg("all_enemies", 1))),
    5: S("Clan of Flame", "Your drakes have Breath.", ab("ally_summoned", grant("event_unit", BR), cond=IS_DRAKE)),
    6: S("Inferno", "When an ally with Breath attacks, deal 1 more to all enemies.",
         ab("ally_attacks", dmg("all_enemies", 1), cond=HAS_BR)),
}
ch.sig = ("Flamecaller's Brand", 1, 1, ["overwhelm"])
ch.relic = ("Ember Torc", "When an ally with Breath attacks, grant it Barrier this round.",
            [ab("ally_attacks", grant("event_unit", "barrier", "round"), cond=HAS_BR)])
ch.mark3 = ("Mark of the Burning Steps", "Big lungs, big fire.",
            "When you summon a drake costing 4 or more, grant it Breath.",
            [ab("ally_summoned", grant("event_unit", BR), cond=[IS_DRAKE, cmp(EV_COST, ">=", 4)])])
ch.mark6 = ("Mark of the Firestorm", "She calls, and the sky burns.",
            "When an ally with Breath attacks, grant all allies +1|+0 this round.",
            [ab("ally_attacks", temp("all_allies", 1, 0), cond=HAS_BR)])
ch.item = dict(slug="flame_etched_scale", name="Flame-Etched Scale", rarity="rare", slots=["unit"], text="Breath.",
               look="a red dragon scale with a flame rune burnt into it", arch="removal", keywords=[BR])
ch.level_items = [(X + "smoke_drake", "base:item_whetstone", "Your Smoke Drakes start with Whetstone (+2|+0)"),
                  (X + "kindle_the_flame", "base:item_insight_rune", "Your Kindle the Flames start with Insight Rune (also draw 1)"),
                  (X + "ember_acolyte", "base:item_padded_vest", "Your Ember Acolytes start with Padded Vest (+0|+3)"),
                  (X + "searing_gust", "base:item_thrift_rune", "Your Searing Gusts start with Thrift Rune (cost 1 less)"),
                  (X + "firebreath_drake", "base:item_giants_pulse", "Your Firebreath Drakes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Cold Drake", "A young drake in {adventure} has lost its fire. Ysra goes to sing it back.",
             "It took three days of singing. When the drake finally breathed, it set Ysra's sleeve alight. She laughed."),
            ("Stolen Songs", "Someone has been teaching the flame songs to strangers in {adventure}.",
             "The teacher was one of Ysra's own novices. She is now teaching only the clans, and much more carefully."),
            ("The Fireless Winter", "A winter with no fire grips {adventure}. The clans are freezing.",
             "Ysra called the flames down from the sky. That valley has never been cold since."),
            ("Firestorm", "Ysra climbs to the top of {adventure} to sing the greatest flame song of all.",
             "The whole sky caught fire, and then went out, gently, like a candle. Every drake in the Clans heard it.")]
ch.look = ("a tall drake-rider priestess in her forties with copper skin, braided red hair, red robes and a staff "
           "that burns at the tip",
           "a stair of black rock climbing a volcano, rivers of lava on both sides and drakes breathing fire above")
ch.final_look = "the flamecaller floating above a sea of fire with a wing of drakes breathing flame below"
ch.star_motif = "a flame in the shape of a singing mouth"
ch.relic_look = "a torc of hammered copper with a living flame trapped in a glass bead"

# =====================================================================================================================
# 50. Tavi Skyclaw: Wingborne. Elusive followers strike the Nexus and fly home cheaper.
# =====================================================================================================================
B.keyword("wingborne", "Wingborne", "When I strike the enemy Nexus: If I'm a follower, return me to hand. I cost 1 less.",
          [ab("on_nexus_strike", op("recall", target="self"), op("reduce_cost", cards="newest_hand_card", amount=1),
              ctr("wingborne"), cond=NOT(cond("source_is_champion")))],
          glyph="a feathered drake wing curling back toward a nest", look="wind", ai_value=0.6)
WB = X + "wingborne"
HAS_WB = cond("event_unit_has_keyword", keyword=WB)
UPDRAFT = X + "sky_lift"
ch = B.champion("tavi", "Tavi Skyclaw", "Sky-Raider", DC, "the High Winds",
                "Tavi is the fastest drake in the Clans and she knows it. She leads a flight of sky-raiders that hit an "
                "enemy where it hurts and are home before supper. They are back the next morning, faster still.",
                "tempo", ["evasion", "engine"], "beginner", ["evasion", "assault"], "drake", "claw")
B.form("tavi", "Tavi Skyclaw", 2, 2, 2, [WB, "elusive"],
       "When an ally strikes the enemy Nexus, grant me +1|+0. Level up: Wingborne has gone off 4 times.",
       [ab("ally_strikes_nexus", perm("self", 1, 0))],
       "a sleek sky-blue drake with feathered wingtips and a cheeky grin, banking hard through clouds",
       level_up=lu("wingborne", 4, "tavi_2"))
B.form("tavi_2", "Tavi, Wind-Raider", 2, 3, 3, [WB, "elusive"],
       "When you summon an ally with Wingborne, grant it +1|+0. Level up: Wingborne has gone off 10 times.",
       [ab("ally_summoned", perm("event_unit", 1, 0), cond=HAS_WB)],
       "the sky-blue drake leading a flight of raiders out of a cloud bank, all of them diving",
       level_up=lu("wingborne", 10, "tavi_3"))
B.form("tavi_3", "Tavi, Queen of the High Winds", 2, 5, 4, [WB, "elusive", "quick_attack"],
       "When you summon an ally with Wingborne, grant it +1|+1 and Quick Attack. When an ally with Wingborne strikes "
       "the enemy Nexus, draw 1 (once a round).",
       [ab("ally_summoned", perm("event_unit", 1, 1), grant("event_unit", "quick_attack"), cond=HAS_WB),
        ab("ally_strikes_nexus", draw(1), cond=HAS_WB, per_round=1)],
       "the sky-blue drake riding the top of a great storm with a hundred raiders flying in her slipstream")
B.unit("gust_drakeling", "Gust Drakeling", 1, 1, 1, [WB, "elusive"], "", [], "common",
       "a tiny pale drake tumbling along on a gust of wind", subtypes=DRAKE)
B.unit("cloud_courier", "Cloud Courier", 3, 2, 2, [WB, "elusive"], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "rare", "a light drake with a satchel of letters strapped to its back, diving through clouds", subtypes=DRAKE)
B.unit("talon_diver", "Talon Diver", 2, 2, 2, [WB, "elusive"], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a hawk-like drake diving talons first out of the sun", subtypes=DRAKE)
B.unit("stormwing", "Stormwing", 4, 4, 3, [WB, "elusive"], "When summoned: Grant your other allies +1|+0 this round.",
       [ab("on_summon", temp("other_allies", 1, 0))], "rare",
       "a storm-grey drake with lightning crackling along its wings", subtypes=DRAKE)
B.spell("sky_lift", "Sky Lift", 1, "burst", "Grant an ally +1|+0 and Elusive this round.",
        [temp("chosen", 1, 0), grant("chosen", "elusive", "round")], "common",
        "a drake lifted high by a sudden rush of warm wind", target="ally_unit")
B.spell("fly_home", "Fly Home", 2, "fast", "Return an ally to hand. It costs 2 less.",
        [op("recall", target="chosen"), op("reduce_cost", cards="newest_hand_card", amount=2)], "common",
        "a small drake gliding home toward a distant mountain nest at sunset", target="ally_unit")
B.landmark("eyrie_perch", "Eyrie Perch", 1, "When an ally strikes the enemy Nexus, draw 1 (once a round).",
           [ab("ally_strikes_nexus", draw(1), per_round=1)], "epic",
           "a jagged stone perch high above the clouds, feathers caught on its edges")
B.champion_spell("skyclaw_dive", "Skyclaw Dive", 3, "fast", "Grant your Elusive allies +2|+0 this round. Draw 1.",
                 [wk(temp("all_allies", 2, 0), "elusive"), draw(1)],
                 "the sky-blue drake and her raiders folding their wings and diving like falling stars")
B.unit("wind_pup", "Wind Pup", 1, 2, 1, ["elusive"], "", [], "common",
       "a playful little drake chasing its own tail through the wind", subtypes=DRAKE, support=True)
B.unit("cliff_lookout", "Cliff Lookout", 2, 1, 3, [], "When an ally strikes the enemy Nexus, grant it +1|+0.",
       [ab("ally_strikes_nexus", perm("event_unit", 1, 0))], "common",
       "a clan lookout with a spyglass on a windy cliff top", subtypes=RIDER, support=True)
B.spell("following_wind", "Following Wind", 2, "burst", "Grant your Elusive allies +2|+1 this round.",
        [wk(temp("all_allies", 2, 1), "elusive")], "common", "drakes flying fast with a wind streaming behind them",
        support=True)
B.unit("feather_drake", "Feather Drake", 3, 3, 2, [WB, "elusive"], "", [], "common",
       "a drake with soft white feathers instead of scales, gliding silently", subtypes=DRAKE, support=True)
B.unit("sky_mail_rider", "Sky Mail Rider", 2, 2, 2, ["elusive"], "Last Breath: Draw 1.", [ab("on_death", draw(1))],
       "common", "a young rider with a mail bag clinging to a fast drake", subtypes=RIDER, support=True)
B.spell("dive_bomb", "Dive Bomb", 3, "fast", "Deal 2 to an enemy. Grant an ally Elusive this round.",
        [dmg("chosen", 2), grant("chosen2", "elusive", "round")], "rare",
        "a drake plunging out of the clouds onto a surprised enemy", targets=["enemy_unit", "ally_unit"],
        support=True)
B.unit("squall_drake", "Squall Drake", 5, 4, 4, [WB, "elusive"], "When summoned: Grant your other Elusive allies +1|+1.",
       [ab("on_summon", wk(perm("other_allies", 1, 1), "elusive"))], "epic",
       "a big blue-grey drake riding a squall of rain and wind", subtypes=DRAKE, support=True)
B.spell("high_wind", "High Wind", 4, "slow", "Grant your allies Elusive this round. Draw 1.",
        [grant("all_allies", "elusive", "round"), draw(1)], "rare",
        "a howling wind lifting a whole flight of drakes off a mountain", support=True)
ch.deck = {X + "tavi": 2, X + "skyclaw_dive": 2, X + "gust_drakeling": 2, X + "cloud_courier": 2,
           X + "talon_diver": 2, X + "stormwing": 2, X + "sky_lift": 2, X + "fly_home": 2,
           X + "wind_pup": 2, X + "following_wind": 2}
ch.reward_cards = [X + "eyrie_perch", X + "squall_drake", X + "high_wind"]
ch.stars = {
    1: S("First Gust", "Game Start: Add 1 Wingborne toward my level-up. When an ally strikes the enemy Nexus, grant it "
         "+1|+0.", gs(ctr("wingborne")), ab("ally_strikes_nexus", perm("event_unit", 1, 0))),
    2: S("Light Packing", "Game Start: Gain 1 mana gem and create a Sky Lift in hand.", gs(gem(), create(UPDRAFT))),
    3: S("Second Wind", "Game Start: Add 2 Wingbornes toward my level-up. When an ally strikes the enemy Nexus, grant it "
         "+1|+1.", gs(ctr("wingborne", 2)), ab("ally_strikes_nexus", perm("event_unit", 1, 1))),
    4: S("Light as Air", "When you summon an ally that costs 1 or less, grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cmp(EV_COST, "<=", 1))),
    5: S("Sky Clan", "Your drakes have Elusive.", ab("ally_summoned", grant("event_unit", "elusive"), cond=IS_DRAKE)),
    6: S("Endless Sky", "Round Start: Your units in hand cost 1 less and your Elusive allies get +1|+1.",
         rs(op("reduce_cost", cards="hand_units", amount=1), wk(perm("all_allies", 1, 1), "elusive"))),
}
ch.sig = ("Skyclaw Feathers", 1, 1, ["quick_attack"])
ch.relic = ("Windcatcher Charm", "The first time an ally strikes the enemy Nexus each round, draw 1.",
            [ab("ally_strikes_nexus", draw(1), per_round=1)])
ch.mark3 = ("Mark of the High Winds", "Fast is good. Faster is better.",
            "When you summon an ally with Elusive, grant it +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_unit_has_keyword", keyword="elusive"))])
ch.mark6 = ("Mark of the Storm Queen", "Nobody sees her coming. Nobody sees her go.",
            "Round Start: Grant your Elusive allies +1|+1.", [rs(wk(perm("all_allies", 1, 1), "elusive"))])
ch.item = dict(slug="sky_feather_charm", name="Sky-Feather Charm", rarity="rare", slots=["unit"],
               text="Elusive and Wingborne.", look="a bundle of sky-blue drake feathers tied with a silver thread",
               arch="evasion", keywords=["elusive", WB])
ch.level_items = [(X + "gust_drakeling", "base:item_whetstone", "Your Gust Drakelings start with Whetstone (+2|+0)"),
                  (X + "sky_lift", "base:item_insight_rune", "Your Sky Lifts start with Insight Rune (also draw 1)"),
                  (X + "talon_diver", "base:item_blood_thorn", "Your Talon Divers start with Blood Thorn (Lifesteal)"),
                  (X + "fly_home", "base:item_thrift_rune", "Your Fly Homes start with Thrift Rune (cost 1 less)"),
                  (X + "stormwing", "base:item_giants_pulse", "Your Stormwings start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Dare", "Another flight dares Tavi to touch the far peak of {adventure} and be back by sundown.",
             "She was back by midday, with a pine cone from the peak to prove it."),
            ("The Raid", "A warlord's fort in {adventure} has been stealing the clans' cattle. Tavi plans a raid.",
             "The raiders hit the fort ten times in one night. In the morning the cattle were home and the fort was empty."),
            ("Grounded", "A storm in {adventure} has grounded every drake in the Clans except one.",
             "Tavi flew through it to find what was making it. The storm stopped the moment she did."),
            ("Queen of the High Winds", "Tavi races every flight of the Clans across {adventure}.",
             "Nobody else even saw the finish line. The winds have been called hers ever since.")]
ch.look = ("a sleek sky-blue drake with feathered wingtips, bright eyes and a cheeky grin",
           "high windy peaks above a sea of clouds with drakes racing between them")
ch.final_look = "the sky-blue drake riding the top of a great storm with a hundred raiders in her slipstream"
ch.star_motif = "a feathered wing curling back into a circle"
ch.relic_look = "a small charm of woven feathers and a silver bell that rings in the wind"

# =====================================================================================================================
# 51. Durga Scale-Smith: Scaled. Dead drakes leave their scales behind as armour.
# =====================================================================================================================
MAIL = X + "drakescale_mail"
B.keyword("scaled", "Scaled", "Last Breath: Create a Drakescale Mail in hand.", [ab("on_death", create(MAIL), ctr("scales"))],
          glyph="a hammer striking a single large dragon scale on an anvil", look="gilded", ai_value=0.5)
SC = X + "scaled"
SPEAR = X + "wyrmfang_spear"
ch = B.champion("durga", "Durga Scale-Smith", "Scale-Smith", DC, "the Anvil Caves",
                "Durga is the clans' master smith. No drake's scales are ever wasted: when a drake falls she gathers "
                "what it left behind and hammers it into armour, so the drake goes on fighting beside its kin.",
                "midrange", ["equipment", "growth"], "intermediate", ["equipment", "death"], "smith", "anvil")
B.form("durga", "Durga Scale-Smith", 3, 2, 4, [SC],
       "When you equip an ally, grant it +1|+1. Level up: You've equipped allies 3 times.",
       [ab("ally_equipped", perm("event_unit", 1, 1))],
       "a broad-shouldered smith woman with a leather apron and a great hammer, hammering a red dragon scale on an anvil",
       level_up=lu("allies_equipped", 3, "durga_2"))
B.form("durga_2", "Durga, Master of Scales", 3, 3, 5, [SC],
       "When you equip an ally, grant it +1|+1. Round Start: Create a Drakescale Mail in hand. Level up: You've equipped "
       "allies 8 times.",
       [ab("ally_equipped", perm("event_unit", 1, 1)), rs(create(MAIL))],
       "the smith in her cave forge holding up a gleaming coat of dragon-scale armour to the firelight",
       level_up=lu("allies_equipped", 8, "durga_3"))
B.form("durga_3", "Durga, Forge-Queen of the Clans", 3, 5, 7, [SC, "tough"],
       "When you equip an ally, grant it +2|+2 and Overwhelm. Round Start: Create a Drakescale Mail in hand.",
       [ab("ally_equipped", perm("event_unit", 2, 2), grant("event_unit", "overwhelm")), rs(create(MAIL))],
       "the smith in full dragon-scale armour standing before a line of armoured drakes in a vast cave forge")
B.equipment("drakescale_mail", "Drakescale Mail", 1, 1, 2, ["tough"], "", [], None,
            "a coat of overlapping red dragon scales on a stand, shining", token=True)
B.unit("forge_apprentice", "Forge Apprentice", 1, 1, 2, [], "When summoned: Create a Drakescale Mail in hand.",
       [ab("on_summon", create(MAIL))], "common", "a soot-faced young apprentice carrying an armful of dragon scales",
       subtypes=SMITH)
B.unit("scalecoat_drake", "Scalecoat Drake", 2, 2, 3, [SC], "", [], "common",
       "a drake with thick red scales like roof tiles", subtypes=DRAKE)
B.unit("anvil_drake", "Anvil Drake", 4, 3, 6, [SC, "tough"], "", [], "common",
       "a squat heavy drake with a flat anvil-like head", subtypes=DRAKE)
B.unit("armoured_wyrm", "Armoured Wyrm", 5, 5, 5, [SC], "When summoned: Create a Drakescale Mail in hand.",
       [ab("on_summon", create(MAIL))], "rare", "a long wyrm wearing riveted plates of scale armour", subtypes=DRAKE)
B.equipment("wyrmfang_spear", "Wyrmfang Spear", 2, 2, 1, ["quick_attack"], "", [], "common",
            "a long spear tipped with a curved dragon fang")
B.spell("hammer_and_scale", "Hammer and Scale", 2, "fast", "Grant an equipped ally +2|+2 this round. Draw 1.",
        [temp("chosen", 2, 2), draw(1)], "common", "a smith's hammer coming down on a glowing scale, sparks flying",
        target="ally_equipped_unit")
B.landmark("scale_forge", "Scale Forge", 2, "Round Start: Grant your equipped allies +1|+0.",
           [rs(perm("all_equipped_allies", 1, 0))], "epic",
           "a cave forge with a lava-fed furnace and racks of dragon-scale armour")
B.champion_spell("scale_smiths_masterwork", "Scale-Smith's Masterwork", 3, "slow",
                 "Create a Drakescale Mail in hand. Grant your equipped allies +2|+2.",
                 [create(MAIL), perm("all_equipped_allies", 2, 2)],
                 "the smith lifting a finished suit of dragon-scale armour as the whole forge cheers")
B.unit("bellows_hand", "Forge Bellower", 1, 2, 1, [SC], "", [], "common",
       "a burly young smith working a huge leather bellows", subtypes=SMITH, support=True)
B.equipment("scale_buckler", "Scale Buckler", 2, 1, 3, [], "", [], "common",
            "a round buckler covered with one huge dragon scale", support=True)
B.spell("hissing_quench", "Hissing Quench", 1, "burst", "Grant your equipped allies +2|+2 this round. Create a Drakescale Mail in hand.",
        [temp("all_equipped_allies", 2, 2), create(MAIL)], "common",
        "red-hot scale armour plunged hissing into a water barrel", support=True)
B.unit("smithy_drake", "Smithy Drake", 3, 3, 3, [], "When you equip an ally, grant me +1|+1.",
       [ab("ally_equipped", perm("self", 1, 1))], "common",
       "a drake curled around a forge, breathing into the coals to keep them hot", subtypes=DRAKE, support=True)
B.unit("chainmail_drake", "Chainmail Drake", 4, 4, 4, [SC, "challenger"], "", [], "rare",
       "a drake wearing a coat of chain mail, a war banner on its back", subtypes=DRAKE, support=True)
B.spell("molten_temper", "Molten Temper", 3, "slow", "Grant your equipped allies +1|+1 and Overwhelm.",
        [perm("all_equipped_allies", 1, 1), grant("all_equipped_allies", "overwhelm")], "rare",
        "molten metal poured over armour in a dark forge", support=True)
B.unit("master_armourer", "Master Armourer", 4, 3, 5, [], "When summoned: Create 2 Drakescale Mails in hand.",
       [ab("on_summon", create(MAIL, 2))], "rare", "an old armourer with a white beard and a dragon-scale apron",
       subtypes=SMITH, support=True)
B.equipment("dragonplate", "Dragonplate", 4, 3, 3, ["overwhelm"], "", [], "epic",
            "a full set of black dragon-scale plate armour on a stand", support=True)
ch.deck = {X + "durga": 2, X + "scale_smiths_masterwork": 2, X + "forge_apprentice": 2, X + "scalecoat_drake": 2,
           X + "anvil_drake": 2, X + "armoured_wyrm": 2, X + "wyrmfang_spear": 2, X + "hammer_and_scale": 2,
           X + "bellows_hand": 2, X + "scale_buckler": 2}
ch.reward_cards = [X + "scale_forge", X + "molten_temper", X + "dragonplate"]
ch.stars = {
    1: S("Warm Forge", "Game Start: Add 1 equip toward my level-up and create a Drakescale Mail in hand. When an allied "
         "drake dies, grant your equipped allies +1|+0.", gs(ctr("allies_equipped"), create(MAIL)),
         ab("ally_dies", perm("all_equipped_allies", 1, 0), cond=IS_DRAKE)),
    2: S("Spare Fang", "Game Start: Gain 1 mana gem and create a Wyrmfang Spear in hand.", gs(gem(), create(SPEAR))),
    3: S("Hot Forge", "Game Start: Add 2 equips toward my level-up and create a Drakescale Mail in hand. When an allied "
         "drake dies, grant your equipped allies +1|+1.", gs(ctr("allies_equipped", 2), create(MAIL)),
         ab("ally_dies", perm("all_equipped_allies", 1, 1), cond=IS_DRAKE)),
    4: S("Nothing Wasted", "Your drakes have Scaled.", ab("ally_summoned", grant("event_unit", SC), cond=IS_DRAKE)),
    5: S("Clad in Kin", "When you equip an ally, grant it Overwhelm.",
         ab("ally_equipped", grant("event_unit", "overwhelm"))),
    6: S("Drakeplate Legion", "Round Start: Grant your equipped allies +2|+2.", rs(perm("all_equipped_allies", 2, 2))),
}
ch.sig = ("Scale-Smith's Hammer", 2, 1, ["overwhelm"])
ch.relic = ("Smith's Tongs", "Game Start: Create a Drakescale Mail and a Wyrmfang Spear in hand.",
            [gs(create(MAIL), create(SPEAR))])
ch.mark3 = ("Mark of the Anvil Caves", "Every scale has a second life.",
            "When an allied drake dies, create a Drakescale Mail in hand.",
            [ab("ally_dies", create(MAIL), cond=IS_DRAKE)])
ch.mark6 = ("Mark of the Forge-Queen", "Her armour has never failed a drake.",
            "When you equip an ally, draw 1 (once a round).", [ab("ally_equipped", draw(1), per_round=1)])
ch.item = dict(slug="drakescale_rivets", name="Drakescale Rivets", rarity="rare", slots=["unit"], text="Scaled.",
               look="a handful of iron rivets with tiny dragon scales set in their heads", arch="equipment",
               keywords=[SC])
ch.level_items = [(X + "forge_apprentice", "base:item_whetstone", "Your Forge Apprentices start with Whetstone (+2|+0)"),
                  (X + "hammer_and_scale", "base:item_thrift_rune", "Your Hammer and Scales start with Thrift Rune (cost 1 less)"),
                  (X + "scalecoat_drake", "base:item_padded_vest", "Your Scalecoat Drakes start with Padded Vest (+0|+3)"),
                  (X + "wyrmfang_spear", "base:item_masterwork", "Your Wyrmfang Spears start with Masterwork (+2|+2)"),
                  (X + "anvil_drake", "base:item_giants_pulse", "Your Anvil Drakes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Cold Furnace", "The great furnace of the Anvil Caves has gone out. Its fire came from {adventure}.",
             "Durga carried a coal back from the heart of the mountain in her bare hands. The furnace has burned ever since."),
            ("The Broken Line", "An old drake fell in {adventure}, and nobody brought back its scales.",
             "Durga brought them back herself, and made armour for its grandchildren."),
            ("A Smith's Challenge", "A boastful smith from beyond the Clans says he can out-forge Durga in {adventure}.",
             "His armour was beautiful. Hers stopped his hammer. He went home quietly."),
            ("The Last Coat", "Durga forges armour for every drake in the Clans before the march on {adventure}.",
             "Not one drake in her armour fell that day. The clans call it the Day of the Scale.")]
ch.look = ("a broad-shouldered smith woman in her fifties with dark skin, grey braids, a leather apron and burn-scarred arms",
           "a vast cave forge lit by lava, racks of dragon-scale armour and drakes resting by the fires")
ch.final_look = "the smith in full dragon-scale armour before a line of armoured drakes in a cave forge"
ch.star_motif = "a hammer crossed over a single dragon scale"
ch.relic_look = "a pair of heavy smith's tongs holding a glowing red dragon scale"

# =====================================================================================================================
# 52. Pip and Cinder: Imprint. Hatchlings copy the strongest drake they can see.
# =====================================================================================================================
B.keyword("imprint", "Imprint", "When summoned: I copy the Power, Health and keywords of your strongest other drake.",
          [ab("on_summon", op("mirror_strongest", target="self", with_subtype="drake"), ctr("imprints"))],
          glyph="a small drake footprint inside a big drake footprint", look="regrowth", ai_value=0.7)
IM = X + "imprint"
MIMIC = X + "mimic_hatchling"
ch = B.champion("pip_and_cinder", "Pip and Cinder", "the Hatchling and the Herd-Girl", DC, "the Little Aerie",
                "Pip is a clan girl of ten and Cinder is the drake she hatched in her own bed. Cinder copies whatever "
                "the biggest drake around is doing, and Pip copies Cinder. Together they are growing up much faster than "
                "anyone expected.",
                "midrange", ["growth", "swarm"], "beginner", ["empower", "swarm"], "drake", "flame")
ch.short = "Cinder"
B.form("pip_and_cinder", "Pip and Cinder", 3, 2, 3, [IM],
       "Round End: Grant me +1|+1. Level up: Imprint has gone off 3 times.",
       [re_(perm("self", 1, 1))],
       "a freckled clan girl with a wooden sword riding on the back of a small orange drake hatchling",
       level_up=lu("imprints", 3, "pip_and_cinder_2"))
B.form("pip_and_cinder_2", "Pip and Cinder, Fast Friends", 3, 3, 4, [IM],
       "Round End: Grant me and your Imprint allies +1|+1. Level up: Imprint has gone off 7 times.",
       [re_(wk(perm("all_allies", 1, 1), IM))],
       "the clan girl and her young orange drake flying together for the first time, both of them shouting",
       level_up=lu("imprints", 7, "pip_and_cinder_3"))
B.form("pip_and_cinder_3", "Pip and Cinder, All Grown Up", 3, 5, 6, [IM, "quick_attack"],
       "Round End: Grant your drakes +1|+1.",
       [re_(ws(perm("all_allies", 1, 1)))],
       "a grown young woman in rider's armour on a full-grown orange drake, both of them proud, a flight of young drakes behind")
B.unit("playful_whelp", "Playful Whelp", 1, 1, 2, [], "When summoned: Grant your strongest ally +1|+0.",
       [ab("on_summon", perm("strongest_other_ally", 1, 0))], "common",
       "a playful drake whelp pouncing on a bigger drake's tail", subtypes=DRAKE)
B.unit("nursery_drake", "Nursery Drake", 2, 2, 3, [], "Round End: Grant me +1|+0.", [re_(perm("self", 1, 0))], "common",
       "a gangly young drake trying to copy an adult's roar", subtypes=DRAKE)
B.unit("mimic_hatchling", "Mimic Hatchling", 3, 1, 1, [IM], "", [], "common",
       "a hatchling drake standing on its hind legs copying the pose of a big drake behind it", subtypes=DRAKE)
B.unit("imprinted_youngling", "Imprinted Youngling", 4, 2, 2, [IM], "Round End: Grant me +1|+1.",
       [re_(perm("self", 1, 1))], "rare", "a young drake following a giant drake step for step", subtypes=DRAKE)
B.unit("big_sister_drake", "Big Sister Drake", 5, 5, 5, [], "When summoned: Grant your other drakes +1|+1.",
       [ab("on_summon", ws(perm("other_allies", 1, 1)))], "rare",
       "a big orange drake shielding three little hatchlings under her wing", subtypes=DRAKE)
B.spell("follow_the_leader", "Follow the Leader", 2, "burst",
        "An allied drake copies the Power, Health and keywords of your strongest other drake.",
        [op("mirror_strongest", target="chosen", with_subtype="drake")], "rare",
        "a line of little drakes copying the walk of a big drake in front of them", target="ally_unit")
B.spell("flying_lesson", "Flying Lesson", 2, "fast", "Grant an ally +2|+1 and Quick Attack this round.",
        [temp("chosen", 2, 1), grant("chosen", "quick_attack", "round")], "common",
        "a hatchling leaping off a ledge with its wings spread for the first time", target="ally_unit")
B.landmark("hatchery_playground", "Hatchery Playground", 2, "Round End: Grant your weakest ally +1|+1.",
           [re_(perm("weakest_ally", 1, 1))], "epic",
           "a sandy cave floor full of toys, bones and tumbling young drakes")
B.champion_spell("pips_promise", "Pip's Promise", 3, "slow", "Summon a Mimic Hatchling. Grant your drakes +1|+1.",
                 [summon(MIMIC), ws(perm("all_allies", 1, 1))],
                 "the clan girl hugging her little drake as a new hatchling peeks out of its shell beside them")
B.unit("village_kid", "Village Kid", 1, 1, 2, [], "When summoned: Grant your weakest ally +1|+1.",
       [ab("on_summon", perm("weakest_other_ally", 1, 1))], "common",
       "a grinning clan kid with a stick sword and a dragon-shaped kite", subtypes=RIDER, support=True)
B.spell("bedtime_story", "Bedtime Story", 2, "slow", "Grant your drakes +0|+2. Draw 1.",
        [ws(perm("all_allies", 0, 2)), draw(1)], "common",
        "an old rider telling a story to a pile of sleepy hatchlings by a fire", support=True)
B.unit("copycat_drake", "Copycat Drake", 3, 2, 2, [IM, "elusive"], "", [], "rare",
       "a cheeky little drake hiding behind a big one and pulling the same face", subtypes=DRAKE, support=True)
B.unit("proud_parent", "Proud Parent", 6, 6, 6, ["tough"], "Round End: Grant your other drakes +1|+0.",
       [re_(ws(perm("other_allies", 1, 0)))], "rare", "a huge old drake watching its young play with a proud smile",
       subtypes=DRAKE, support=True)
B.spell("game_of_chase", "Game of Chase", 1, "burst", "Grant an ally +2|+2 this round. Draw 1.", [temp("chosen", 2, 2), draw(1)],
        "common", "two young drakes chasing each other around a rock pillar", target="ally_unit", support=True)
B.equipment("toy_sword", "Toy Sword", 1, 1, 1, [], "When equipped: Grant the equipped ally +0|+1.",
            [ab("on_equip", perm("event_unit", 0, 1))], "common", "a carved wooden sword with a drake-head pommel",
            support=True)
B.spell("hatchling_pack", "Hatchling Pack", 5, "slow", "Summon 2 Mimic Hatchlings.", [summon(MIMIC, 2)], "epic",
        "two hatchlings tumbling out of the same cracked egg", support=True)
B.unit("eldest_brother", "Eldest Brother", 4, 4, 4, [], "When summoned: Grant your weakest drake +2|+2.",
       [ab("on_summon", perm("weakest_other_ally", 2, 2))], "rare",
       "a tall young drake carrying a small one on its back", subtypes=DRAKE, support=True)
ch.deck = {X + "pip_and_cinder": 2, X + "pips_promise": 2, X + "playful_whelp": 2, X + "nursery_drake": 2,
           X + "mimic_hatchling": 2, X + "imprinted_youngling": 2, X + "big_sister_drake": 2,
           X + "follow_the_leader": 2, X + "village_kid": 2, X + "eldest_brother": 2}
ch.reward_cards = [X + "hatchery_playground", X + "flying_lesson", X + "hatchling_pack"]
ch.stars = {
    1: S("Little Footsteps", "Game Start: Add 1 Imprint toward my level-up. Round End: Grant your weakest ally +1|+0.",
         gs(ctr("imprints")), re_(perm("weakest_ally", 1, 0))),
    2: S("Egg in the Bed", "Game Start: Gain 1 mana gem and create a Mimic Hatchling in hand.", gs(gem(), create(MIMIC))),
    3: S("Growing Fast", "Game Start: Add 2 Imprints toward my level-up. Round End: Grant your weakest ally +1|+1.",
         gs(ctr("imprints", 2)), re_(perm("weakest_ally", 1, 1))),
    4: S("Big Kids", "When you summon a drake, grant your Imprint allies +1|+1.",
         ab("ally_summoned", wk(perm("all_allies", 1, 1), IM), cond=IS_DRAKE)),
    5: S("Family Resemblance", "When you summon a drake costing 2 or less, it copies the Power, Health and keywords of "
         "your strongest other drake.",
         ab("ally_summoned", op("mirror_strongest", target="event_unit", with_subtype="drake"),
            cond=[IS_DRAKE, cmp(EV_COST, "<=", 2)])),
    6: S("All Grown Up", "Round Start: Your drakes copy the Power, Health and keywords of your strongest drake.",
         rs(op("mirror_strongest", target="all_allies", with_subtype="drake"))),
}
ch.sig = ("Cinder's Little Crown", 1, 2, ["quick_attack"])
ch.relic = ("Pip's Wooden Drake", "Round End: Grant your Imprint allies +1|+0.", [re_(wk(perm("all_allies", 1, 0), IM))])
ch.mark3 = ("Mark of the Little Aerie", "Everyone helps the little ones.",
            "When you summon a drake, grant your weakest ally +1|+0.",
            [ab("ally_summoned", perm("weakest_ally", 1, 0), cond=IS_DRAKE)])
ch.mark6 = ("Mark of Growing Up", "One day they'll be the biggest of all.",
            "When you summon an ally with Imprint, draw 1 (once a round).",
            [ab("ally_summoned", draw(1), cond=cond("event_unit_has_keyword", keyword=IM), per_round=1)])
ch.item = dict(slug="hatchlings_ribbon", name="Hatchling's Ribbon", rarity="rare", slots=["unit"],
               text="Round End: Grant me +1|+1 and your Imprint allies +1|+0.", look="a faded blue ribbon tied in a bow, a few orange scales caught in it",
               arch="empower", abilities=[re_(perm("self", 1, 1), wk(perm("all_allies", 1, 0), IM))])
ch.level_items = [(X + "playful_whelp", "base:item_whetstone", "Your Playful Whelps start with Whetstone (+2|+0)"),
                  (X + "follow_the_leader", "base:item_insight_rune", "Your Follow the Leaders start with Insight Rune (also draw 1)"),
                  (X + "nursery_drake", "base:item_padded_vest", "Your Nursery Drakes start with Padded Vest (+0|+3)"),
                  (X + "mimic_hatchling", "base:item_lean_build", "Your Mimic Hatchlings start with Lean Build (cost 1 less)"),
                  (X + "big_sister_drake", "base:item_giants_pulse", "Your Big Sister Drakes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Runaway", "Cinder followed a big drake all the way to {adventure}. Pip goes after him.",
             "Pip found Cinder copying a wyrm's roar. It came out as a squeak. They walked home together."),
            ("First Flight", "Cinder is finally big enough to carry Pip. Their first flight is over {adventure}.",
             "They crashed twice, and flew home the third time. Pip says the crashes were on purpose."),
            ("The Lost Hatchlings", "A clutch of hatchlings has wandered off into {adventure}.",
             "Cinder called and every one of them followed him home, copying his walk."),
            ("All Grown Up", "Pip and Cinder fly with the grown-up riders for the first time, to {adventure}.",
             "They came home as riders of the clan. Pip's mother cried. Cinder copied her.")]
ch.look = ("a freckled clan girl of ten with messy orange braids and a wooden sword, beside a small orange drake "
           "hatchling with oversized wings",
           "a cosy cave nursery in a mountain aerie with eggs, toys and young drakes everywhere")
ch.final_look = "a grown young woman in rider's armour on a full-grown orange drake, young drakes behind"
ch.star_motif = "a small drake footprint inside a large one"
ch.relic_look = "a small carved wooden drake toy with one wheel missing, painted orange"

# =====================================================================================================================
# 53. Vyrrith the Molting: Molt. A drake that dies sheds its skin and something bigger climbs out of the deck.
# =====================================================================================================================
B.keyword("molt", "Molt", "Last Breath: Summon a drake from your deck costing up to 2 more than me.",
          [ab("on_death", op("recruit", max_cost={"add": [{"event_cost": True}, 2]}, subtype="drake"), ctr("molts"))],
          glyph="an empty shed dragon skin with a bigger shape climbing out of it", look="regrowth", ai_value=0.8)
MOLT = X + "molt"
SHED = X + "shed_the_skin"
ch = B.champion("vyrrith", "Vyrrith", "the Molting", DC, "the Shedding Hollow",
                "Vyrrith is a long, pale drake who has shed her skin more times than anyone can count. Each time she "
                "climbs out larger. She teaches the clans that a fall is only a molt, and the drake who rises after "
                "is always bigger.",
                "combo", ["death", "growth"], "expert", ["death", "giants"], "drake", "skull")
B.form("vyrrith", "Vyrrith", 4, 3, 5, [MOLT],
       "When an allied drake dies, grant your strongest ally +1|+1. Level up: Molt has gone off 3 times.",
       [ab("ally_dies", perm("strongest_ally", 1, 1), cond=IS_DRAKE)],
       "a long pale serpentine drake pulling herself out of an old split skin in a dim cave",
       level_up=lu("molts", 3, "vyrrith_2"))
B.form("vyrrith_2", "Vyrrith, Twice-Shed", 4, 4, 6, [MOLT],
       "When an allied drake dies, grant your drakes +1|+0. Level up: Molt has gone off 8 times.",
       [ab("ally_dies", ws(perm("all_allies", 1, 0)), cond=IS_DRAKE)],
       "the pale drake coiled around a heap of shed skins, each one bigger than the last",
       level_up=lu("molts", 8, "vyrrith_3"))
B.form("vyrrith_3", "Vyrrith, the Endless Molt", 4, 6, 8, [MOLT, "regeneration"],
       "When an allied drake dies, grant your other drakes +1|+1.",
       [ab("ally_dies", ws(perm("other_allies", 1, 1)), cond=IS_DRAKE)],
       "a vast shining white drake rising out of a cave of shed skins, new scales gleaming like pearl")
B.unit("brittle_hatchling", "Brittle Hatchling", 1, 1, 1, [MOLT], "", [], "common",
       "a thin pale hatchling with flaking skin", subtypes=DRAKE)
B.unit("shedding_drake", "Shedding Drake", 2, 2, 2, [MOLT], "", [], "common",
       "a drake with its old skin peeling off in long strips", subtypes=DRAKE)
B.unit("husk_drake", "Husk Drake", 3, 3, 2, [MOLT, "challenger"], "", [], "common",
       "a hollow-eyed drake that looks like it is made of dry old skin", subtypes=DRAKE)
B.unit("moult_elder", "Moult Elder", 5, 5, 5, [MOLT], "", [], "rare",
       "an old drake with a translucent new skin showing beneath its cracking hide", subtypes=DRAKE)
B.unit("great_shedder", "Great Shedder", 7, 7, 7, ["overwhelm"], "When summoned: Grant your other drakes +1|+1.",
       [ab("on_summon", ws(perm("other_allies", 1, 1)))], "epic",
       "an enormous drake bursting out of a cocoon of old skin in a shower of scales", subtypes=DRAKE)
B.spell("shed_the_skin", "Shed the Skin", 1, "burst", "Kill an ally. Draw 2.", [op("kill", target="chosen"), draw(2)],
        "common", "a drake tearing off its own old skin with its teeth", target="ally_unit")
B.spell("skin_and_bone", "Skin and Bone", 3, "slow", "Summon a drake costing 3 or less from your deck. Grant it +1|+1.",
        [op("recruit", max_cost=3, subtype="drake"), perm("summoned", 1, 1)], "rare",
        "a skinny drake crawling out of a pile of old skins and bones")
B.landmark("molting_grounds", "Molting Grounds", 2, "When an allied drake dies, draw 1 (once a round).",
           [ab("ally_dies", draw(1), cond=IS_DRAKE, per_round=1)], "epic",
           "a warm cave floor carpeted with shed dragon skins, glowing faintly")
B.champion_spell("the_long_molt", "The Long Molt", 4, "slow",
                 "Summon a drake costing 3 or less from your deck. Grant your drakes +2|+1.",
                 [op("recruit", max_cost=3, subtype="drake"), ws(perm("all_allies", 2, 1))],
                 "the pale drake shedding her whole skin in one long piece as a larger drake climbs out beside her")
B.unit("carrion_whelp", "Carrion Whelp", 1, 2, 2, [], "Last Breath: Grant your strongest ally +1|+0.",
       [ab("on_death", perm("strongest_ally", 1, 0))], "common", "a scrawny whelp nibbling on an old shed skin",
       subtypes=DRAKE, support=True)
B.spell("molting_season", "Molting Season", 3, "slow", "Grant your drakes +1|+0. Summon a Brittle Hatchling.",
        [ws(perm("all_allies", 1, 0)), summon(X + "brittle_hatchling")], "common",
        "a valley full of drakes shedding their skins in the sun", support=True)
B.unit("dying_ember_drake", "Dying Ember Drake", 3, 3, 3, [], "Last Breath: Deal 2 to the strongest enemy.",
       [ab("on_death", dmg("strongest_enemy", 2))], "common", "an old drake whose inner fire is burning out in embers",
       subtypes=DRAKE, support=True)
B.unit("cast_off_husk", "Cast-Off Husk", 2, 1, 4, ["tough"], "Last Breath: Draw 1.", [ab("on_death", draw(1))],
       "common", "an empty drake skin standing up by itself, filled with nothing but wind", subtypes=DRAKE,
       support=True)
B.unit("deep_sleeper", "Deep Sleeper", 6, 6, 6, [MOLT, "tough"], "", [], "rare",
       "a huge drake asleep inside a cocoon of its own old skin", subtypes=DRAKE, support=True)
B.spell("offering_to_flame", "Offering to Flame", 2, "fast", "Kill an ally. Deal 3 to an enemy.",
        [op("kill", target="chosen"), dmg("chosen2", 3)], "rare", "a drake skin thrown into a fire, flaring white",
        targets=["ally_unit", "enemy_unit"], support=True)
B.unit("renewed_wyrm", "Renewed Wyrm", 8, 8, 8, ["overwhelm"], "When summoned: Grant your other drakes +2|+2.",
       [ab("on_summon", ws(perm("other_allies", 2, 2)))], "epic",
       "a gleaming new wyrm spreading pearl-white wings over its old skin", subtypes=DRAKE, support=True)
B.unit("skinshifter", "Skinshifter", 4, 4, 3, [MOLT], "When summoned: Grant your other drakes +1|+0.",
       [ab("on_summon", ws(perm("other_allies", 1, 0)))], "rare", "a drake whose scales shift colour as it moves",
       subtypes=DRAKE, support=True)
ch.deck = {X + "vyrrith": 2, X + "the_long_molt": 2, X + "brittle_hatchling": 2, X + "shedding_drake": 2,
           X + "husk_drake": 2, X + "moult_elder": 2, X + "great_shedder": 2, X + "shed_the_skin": 2,
           X + "carrion_whelp": 2, X + "cast_off_husk": 2}
ch.reward_cards = [X + "skin_and_bone", X + "molting_grounds", X + "renewed_wyrm"]
ch.stars = {
    1: S("First Shed", "Game Start: Add 1 Molt toward my level-up. When you summon a drake, grant it +1|+1.",
         gs(ctr("molts")), ab("ally_summoned", perm("event_unit", 1, 1), cond=[IS_DRAKE])),
    2: S("Old Skin", "Game Start: Gain 1 mana gem and create a Shed the Skin in hand.", gs(gem(), create(SHED))),
    3: S("New Skin", "Game Start: Add 2 Molts toward my level-up. When you summon a drake, grant it +2|+2.",
         gs(ctr("molts", 2)), ab("ally_summoned", perm("event_unit", 2, 2), cond=[IS_DRAKE])),
    4: S("Twice-Shed", "Game Start: Your Last Breath effects go off twice for the rest of the battle.",
         gs(op("echo", trigger="on_death", amount=1))),
    5: S("Skin of the Clan", "Your drakes have Molt.", ab("ally_summoned", grant("event_unit", MOLT), cond=IS_DRAKE)),
    6: S("The Endless Molt", "Round Start: Summon a drake costing 4 or less from your deck, or a Shedding Drake once your deck "
                           "is down to 4 cards.",
         rs(op("recruit", max_cost=4, subtype="drake"), cond=cmp(N("deck"), ">", 4)),
         rs(summon(X + "shedding_drake"), cond=cmp(N("deck"), "<=", 4))),
}
ch.sig = ("Shed Crown", 1, 2, ["regeneration"])
ch.relic = ("Shed-Skin Talisman", "When an allied drake dies, grant your champions +1|+1.",
            [ab("ally_dies", perm("ally_champions", 1, 1), cond=IS_DRAKE)])
ch.mark3 = ("Mark of the Shedding Hollow", "Every fall leaves something behind.",
            "When an allied drake dies, deal 1 to the strongest enemy.",
            [ab("ally_dies", dmg("strongest_enemy", 1), cond=IS_DRAKE)])
ch.mark6 = ("Mark of the Pearl Wyrm", "What climbs out is always bigger.",
            "When an allied drake dies, grant all allies +1|+0 this round.",
            [ab("ally_dies", temp("all_allies", 1, 0), cond=IS_DRAKE)])
ch.item = dict(slug="cast_off_scale", name="Cast-Off Scale", rarity="rare", slots=["unit"], text="Molt.",
               look="a translucent pale dragon scale, light shining through it", arch="death", keywords=[MOLT])
ch.level_items = [(X + "brittle_hatchling", "base:item_whetstone", "Your Brittle Hatchlings start with Whetstone (+2|+0)"),
                  (X + "shed_the_skin", "base:item_insight_rune", "Your Shed the Skins start with Insight Rune (also draw 1)"),
                  (X + "shedding_drake", "base:item_padded_vest", "Your Shedding Drakes start with Padded Vest (+0|+3)"),
                  (X + "husk_drake", "base:item_last_gift", "Your Husk Drakes start with Last Gift (Last Breath: Draw 1)"),
                  (X + "moult_elder", "base:item_giants_pulse", "Your Moult Elders start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Stuck Skin", "A young drake in {adventure} cannot finish its molt, and it is getting weak.",
             "Vyrrith helped it out of its old skin. It came out twice its size and very grateful."),
            ("Skin Thieves", "Somebody is stealing shed skins from the Shedding Hollow and selling them in {adventure}.",
             "The skins were being made into fake drake armour. Durga was told. The thieves have retired."),
            ("A Thousand Skins", "Vyrrith goes to {adventure} to shed her thousandth skin in the place she shed her first.",
             "The thousandth skin was as big as a ship. The clans hung it in the Hollow as a banner."),
            ("The Endless Molt", "Vyrrith leads the drakes of the Clans through {adventure} in the great molting.",
             "Every drake came out larger. Vyrrith came out shining white. Nobody has seen a drake like her since.")]
ch.look = ("a long pale serpentine drake with milky pearl scales, thin whiskers and calm silver eyes",
           "a dim cave hollow with shed dragon skins hanging from the walls like curtains, faintly glowing")
ch.final_look = "a vast shining white drake rising out of a cave of shed skins"
ch.star_motif = "an empty shed dragon skin coiled in a circle"
ch.relic_look = "a talisman of a folded shed dragon skin on a leather thong"

# =====================================================================================================================
# General reward cards (reward_pool: every adventure's card pool), two per champion, in each champion's theme.
# =====================================================================================================================
B.use("vashka")
B.unit("clutch_guardian", "Clutch Guardian", 3, 2, 4, [EB], "When summoned: Lay a Drake Egg.", [ab("on_summon", LAY)],
       "common", "a drake curled protectively around one glowing egg in a rocky nest", subtypes=DRAKE, general=True)
B.spell("ember_clutch", "Ember Clutch", 3, "slow", "Lay a Drake Egg. Draw 1.", [LAY, draw(1)], "common",
        "a single ember-red egg sitting in a nest of black rock and moss", general=True)
B.use("kestrel")
B.unit("wandering_skyrider", "Wandering Skyrider", 2, 2, 2, [MT, "elusive"], "", [], "common",
       "a lone rider in a patched cloak scanning the horizon", subtypes=RIDER, general=True)
B.spell("heel_and_spur", "Heel and Spur", 1, "burst", "Grant an ally +1|+1 and Quick Attack this round.",
        [temp("chosen", 1, 1), grant("chosen", "quick_attack", "round")], "common",
        "a rider digging in her heels as her drake surges forward", target="ally_unit", general=True)
B.use("thorvaxis")
B.unit("highland_drake", "Highland Drake", 6, 6, 6, [WC, "overwhelm"], "", [], "rare",
       "a huge shaggy highland drake standing on a snowy summit", subtypes=DRAKE, general=True)
B.spell("call_of_the_peaks", "Call of the Peaks", 1, "burst", "The costliest unit in your hand costs 2 less. Draw a drake.",
        [op("reduce_cost", cards="costliest_hand_unit", amount=2), draw(1, subtype="drake")], "common",
        "a horn call echoing across a range of snowy peaks", general=True)
B.use("rangva")
B.unit("clan_hunter", "Clan Hunter", 2, 2, 2, [CB], "", [], "common",
       "a lean hunting drake with clan paint stalking along a ridge", subtypes=DRAKE, general=True)
B.spell("clanfire_feast", "Clanfire Feast", 3, "slow", "Grant your drakes +1|+1.", [ws(perm("all_allies", 1, 1))],
        "common", "drakes and riders feasting around a huge bonfire", general=True)
B.use("glimmerscale")
B.unit("hoard_pup", "Hoard Pup", 1, 1, 2, [GL], "When summoned: Create a Hoard Coin in hand.",
       [ab("on_summon", create(COIN))], "common", "a little drake sleeping on a single gold coin",
       subtypes=DRAKE, general=True)
B.spell("dragons_tithe", "Dragon's Tithe", 2, "slow", "Create 2 Hoard Coins in hand. Draw 1.", [create(COIN, 2), draw(1)],
        "rare", "a chest of gold set down before a dragon's cave as tribute", general=True)
B.use("ysra")
B.unit("smokewing_drake", "Smokewing Drake", 3, 3, 3, [BR], "", [], "common",
       "a grey drake with smoke billowing from its wings", subtypes=DRAKE, general=True)
B.spell("breath_of_embers", "Breath of Embers", 2, "fast", "Deal 1 to all enemies. Draw 1.", [dmg("all_enemies", 1), draw(1)],
        "common", "a sweeping breath of embers across a battlefield", general=True)
B.use("tavi")
B.unit("gale_skimmer", "Gale Skimmer", 2, 2, 1, [WB, "elusive"], "", [], "common",
       "a slender drake skimming low over a windswept plain", subtypes=DRAKE, general=True)
B.spell("wind_shear", "Wind Shear", 3, "fast", "Deal 2 to an enemy. Grant an ally Elusive this round.",
        [dmg("chosen", 2), grant("chosen2", "elusive", "round")], "common",
        "a sudden blade of wind cutting across a cliff", targets=["enemy_unit", "ally_unit"], general=True)
B.use("durga")
B.equipment("scale_gauntlet", "Scale Gauntlet", 2, 2, 1, [], "", [], "common",
            "a gauntlet of overlapping red dragon scales", general=True)
B.unit("clan_armourer", "Clan Armourer", 3, 2, 4, [], "When summoned: Create a Drakescale Mail in hand.",
       [ab("on_summon", create(MAIL))], "common", "a smith with an armful of dragon-scale shirts",
       subtypes=SMITH, general=True)
B.use("pip_and_cinder")
B.unit("clutch_mate", "Clutch-Mate", 3, 1, 2, [IM], "", [], "common",
       "a hatchling peering out from under a bigger drake's wing", subtypes=DRAKE, general=True)
B.spell("grow_up_fast", "Grow Up Fast", 2, "slow", "Grant an ally +2|+2.", [perm("chosen", 2, 2)], "common",
        "a young drake stretching to its full size for the first time", target="ally_unit", general=True)
B.use("vyrrith")
B.unit("moulting_wyrmling", "Moulting Wyrmling", 2, 2, 2, [MOLT], "", [], "common",
       "a young wyrm wriggling out of its first old skin", subtypes=DRAKE, general=True)
B.spell("old_scales_fall", "Old Scales Fall", 2, "fast", "Kill an ally. Summon a drake costing 4 or less from your deck.",
        [op("kill", target="chosen"), op("recruit", max_cost=4, subtype="drake")], "rare",
        "old scales falling like leaves from a drake as new ones shine beneath", target="ally_unit", general=True)
