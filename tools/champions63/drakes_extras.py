#!/usr/bin/env python3
"""The Drake Clans, set extras (2026-12-07): everything a whole new Worlds Beyond set needs beyond its ten champions
(tools/champions63/drakes.py holds the champions' kits).

Writes only files of its own, so other threads' sets never clash with it:
  content/packs/beyond/relics/drakes_set.json       17 relics (one legendary)
  content/packs/beyond/powers/drakes_set.json       17 adventure powers (two legendary)
  content/packs/beyond/foes/drakes_set.json         5 foes (three encounters, two elites) + their powers in
  content/packs/beyond/powers/drakes_foes.json
  content/packs/beyond/adventures/drakes_set.json   the set's long adventure + its boss power in
  content/packs/beyond/powers/drakes_adventure.json
  content/base/music/drake_clans.json               map and battle music (CC0, OpenGameArt) -> assets/music/regions/
  tools/art/themed_looks/drakes.json                every picture subject of the set (champions, cards, relics, powers)
  tools/art/art_list/drakes_regions.csv             the four regional pictures' prompts
The four subtype items go through tools/make_items_batch2.py (champions63.items() reads SET_ITEMS below).
The region's lore line, screen background entry and star motifs are added to their shared files by id (re-runnable).

    python tools/champions63/drakes_extras.py            # content, looks, lore
    python tools/champions63/drakes_extras.py --music    # also download + encode the two music tracks (needs ffmpeg)
    python tools/champions63/drakes_extras.py --art      # place painted adventure picture (pack_adventures --art)
Run tools/champions63/run_chain.sh afterwards (uncap_pass, card_wording --fix).
"""
import csv
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "music"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))

from champions63 import drakes as D  # noqa: E402
from champions63.core import relic_entry  # noqa: E402

X = "beyond:"
DC = "The Drake Clans"
DRAKE_TAG = "drake"


def p(path):
    return os.path.join(ROOT, path)


def write(path, kind, entries):
    os.makedirs(os.path.dirname(p(path)), exist_ok=True)
    with open(p(path), "w", encoding="utf-8") as f:
        json.dump({"schema_version": 1, kind: entries}, f, indent=1, ensure_ascii=False)
        f.write("\n")


# ------------------------------------------------------------------------------------------------ effect helpers
def ab(trigger, effects, conditions=None, restriction=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if conditions:
        a["conditions"] = list(conditions)
    if restriction:
        a["restriction"] = restriction
    return a


def buff(target, pw, hp, duration="permanent", **f):
    return dict({"op": "buff", "target": target, "power": pw, "health": hp, "duration": duration}, **f)


def kw(target, k, duration="permanent", **f):
    return dict({"op": "grant_keyword", "target": target, "keyword": k, "duration": duration}, **f)


def op(name, **f):
    return dict({"op": name}, **f)


def summon(card, n=1):
    e = {"op": "summon", "card": card}
    if n != 1:
        e["count"] = n
    return e


def create(card, n=1):
    e = {"op": "create", "card": card}
    if n != 1:
        e["count"] = n
    return e


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def cond(t, **f):
    return dict({"type": t}, **f)


def needs(tag, n=2):
    return [{"deck": tag, "at_least": n}]


def syn(tag, n=3, times=3):
    return {"deck": tag, "at_least": n, "times": times}


DRAKES = {"subtype_count": DRAKE_TAG}
IS_DRAKE = cond("event_card_subtype", subtype=DRAKE_TAG)
IS_RIDER = cond("event_card_subtype", subtype="rider")
IS_HOARD = cond("event_card_subtype", subtype="hoard")
IS_CHAMP = cond("event_unit_is_champion")
OTHER = cond("event_is_other")
EGG, EMBER_WHELP, CLAN_WHELP = X + "drake_egg", X + "ember_whelp", X + "clan_whelp"
RIDER_TOKEN, COIN, MAIL = X + "fledgling_rider", X + "hoard_coin", X + "drakescale_mail"
K = {k: X + k for k in ("eggbound", "mount", "wyrmcall", "clanbond", "glint", "breath", "wingborne", "scaled",
                        "imprint", "molt")}


def has_kw(k):
    return cond("event_unit_has_keyword", keyword=K.get(k, k))


def drakes_only(effect):
    return dict(effect, with_subtype=DRAKE_TAG)


# ================================================================================================== relics (17)
RELICS = []
RELIC_LOOKS = {}


def relic(key, name, rarity, arch, text, abilities, look, **rules):
    rid = X + "relic_" + key
    assert len(text) <= 120, (rid, len(text))
    r = {"id": rid, "name": name, "rarity": rarity, "archetype": arch, "universal": True, "text": text,
         "abilities": abilities}
    r.update(rules)
    RELICS.append(r)
    RELIC_LOOKS["relic_" + key] = look


relic("brood_lantern", "Brood Lantern", "common", "eggbound", "Game Start: Lay a Drake Egg.",
      [ab("game_start", [summon(EGG)])],
      "a brass lantern with a glowing dragon egg inside instead of a flame", requires=needs(K["eggbound"]))
relic("clan_saddlebag", "Clan Saddlebag", "common", "mount", "Game Start: Create a Fledgling Rider in hand.",
      [ab("game_start", [create(RIDER_TOKEN)])],
      "a worn leather saddlebag stitched with a drake-wing crest", requires=needs(K["mount"]))
relic("lucky_drake_coin", "Lucky Drake Coin", "common", "glint", "Game Start: Create a Hoard Coin in hand.",
      [ab("game_start", [create(COIN)])],
      "a thick gold coin stamped with a coiled dragon, glinting", requires=needs(K["glint"]))
relic("clan_torc", "Clan Torc", "common", "drake", "When you summon a Drake, grant it +0|+1.",
      [ab("ally_summoned", [buff("event_unit", 0, 1)], [IS_DRAKE])],
      "a twisted bronze neck torc ending in two drake heads", synergy=syn(DRAKE_TAG))
relic("wind_rune", "Wind Rune", "common", "wingborne", "When an ally with Wingborne attacks, grant it +1|+0 this round.",
      [ab("ally_attacks", [buff("event_unit", 1, 0, "round")], [has_kw("wingborne")])],
      "a flat slate stone carved with a swirling wind rune, feathers tied to it", requires=needs(K["wingborne"]))
relic("brood_ember", "Brood Ember", "rare", "eggbound", "When an allied countdown ends, grant your Drakes +1|+0.",
      [ab("ally_countdown_completes", [drakes_only(buff("all_allies", 1, 0))])],
      "a live ember cupped in a nest of blackened eggshell", requires=needs(K["eggbound"]))
relic("wyrm_horn", "Wyrm Horn", "rare", "wyrmcall", "When you summon a unit that costs 6 or more, grant it +2|+2.",
      [ab("ally_summoned", [buff("event_unit", 2, 2)], [cmp({"stat": "cost", "of": "event_unit"}, ">=", 6)])],
      "a great curved dragon horn bound in iron as a war horn", requires=needs(K["wyrmcall"]))
relic("gilded_scale", "Gilded Scale", "rare", "glint", "When you cast a Hoard spell, grant your strongest ally +1|+0.",
      [ab("spell_cast", [buff("strongest_ally", 1, 0)], [IS_HOARD])],
      "a single huge dragon scale covered in gold leaf", requires=needs(K["glint"]))
relic("bellows_of_flame", "Bellows of Flame", "rare", "breath", "When an ally with Breath attacks, deal 1 to the enemy Nexus.",
      [ab("ally_attacks", [op("damage", target="enemy_nexus", amount=1)], [has_kw("breath")])],
      "a pair of forge bellows breathing a jet of dragon fire", requires=needs(K["breath"]))
relic("scale_anvil", "Scale Anvil", "rare", "scaled", "When you equip an ally, grant it Tough.",
      [ab("ally_equipped", [kw("event_unit", "tough")])],
      "a small black anvil with a dragon scale half-hammered into armour on it", requires=needs(K["scaled"]))
relic("drake_whistle", "Drake Whistle", "rare", "drake", "When you summon a champion, summon a Clan Whelp.",
      [ab("ally_summoned", [summon(CLAN_WHELP)], [IS_CHAMP])],
      "a bone whistle carved like a little drake's head on a leather cord", synergy=syn(DRAKE_TAG))
relic("hatchlings_rattle", "Hatchling's Rattle", "epic", "imprint", "Round Start: Grant your weakest Drake +1|+1.",
      [ab("round_start", [drakes_only(buff("weakest_ally", 1, 1))])],
      "a child's rattle made from an empty dragon egg and three bright pebbles", requires=needs(K["imprint"]))
relic("old_skin_charm", "Old Skin Charm", "epic", "molt", "When an allied Drake dies, draw 1. Once a round.",
      [ab("ally_dies", [op("draw", amount=1)], [IS_DRAKE], {"per_round": 1})],
      "a shed dragon skin, paper-thin and glowing, folded into a charm", requires=needs(K["molt"]))
relic("dragonfire_censer", "Dragonfire Censer", "epic", "drake", "Round Start: If you have 3 or more Drakes, deal 1 to all enemies.",
      [ab("round_start", [op("damage", target="all_enemies", amount=1)], [cmp(DRAKES, ">=", 3)])],
      "a swinging iron censer pouring red dragonfire smoke", synergy=syn(DRAKE_TAG))
relic("aerie_crown", "Aerie Crown", "epic", "drake", "When you summon a Drake, grant all your Drakes +1|+0.",
      [ab("ally_summoned", [drakes_only(buff("all_allies", 1, 0))], [IS_DRAKE])],
      "a crown of black iron spikes shaped like folded dragon wings", requires=needs(DRAKE_TAG, 4))
relic("hoard_chest", "Hoard Chest", "epic", "glint", "Round Start: Create a Hoard Coin in hand.",
      [ab("round_start", [create(COIN)])],
      "an overflowing iron-bound chest of gold coins and goblets", requires=needs(K["glint"]))
relic("heart_of_the_first_wyrm", "Heart of the First Wyrm", "legendary", "drake",
      "Round Start: Summon an Ember Whelp, then grant your Drakes +1|+1 this round.",
      [ab("round_start", [summon(EMBER_WHELP), drakes_only(buff("all_allies", 1, 1, "round"))])],
      "a huge stone dragon heart still beating with molten fire inside its cracks")


# ================================================================================================== powers (17)
POWERS = []
POWER_LOOKS = {}
SYN = lambda *ks: ["base:syn_" + k for k in ks]  # noqa: E731


def power(key, name, rarity, arch, synergies, text, abilities, look, **rules):
    pid = X + "power_" + key
    assert len(text) <= 120, (pid, len(text))
    pw = {"id": pid, "name": name, "rarity": rarity, "archetype": arch, "universal": True, "synergies": SYN(*synergies),
          "text": text, "abilities": abilities}
    if rarity == "legendary":
        pw["boss_offer"] = True
    pw.update(rules)
    POWERS.append(pw)
    POWER_LOOKS["power_" + key] = look


power("broodfire", "Broodfire", "rare", "eggbound", ["swarm"], "When an allied countdown ends, summon an Ember Whelp.",
      [ab("ally_countdown_completes", [summon(EMBER_WHELP)])],
      "a ring of dragon eggs hatching in a burst of fire", requires=needs(K["eggbound"]))
power("saddle_drill", "Saddle Drill", "common", "mount", ["assault"], "When you summon a Rider, grant it +1|+1.",
      [ab("ally_summoned", [buff("event_unit", 1, 1)], [IS_RIDER])],
      "a lance and a saddle crossed over a drake-wing shield", requires=needs("rider", 2))
power("wyrmsong", "Wyrmsong", "rare", "wyrmcall", ["giants"], "Round Start: Reduce the cost of your costliest unit in hand by 1.",
      [ab("round_start", [op("reduce_cost", cards="costliest_hand_unit", amount=1)])],
      "a deep golden sound wave rolling out of a mountain cave", requires=needs(K["wyrmcall"]))
power("clan_oath", "Clan Oath", "rare", "clanbond", ["swarm"],
      "Round Start: If you have 3 or more Drakes, grant all allies +1|+0 this round.",
      [ab("round_start", [buff("all_allies", 1, 0, "round")], [cmp(DRAKES, ">=", 3)])],
      "three drake claws gripping one blood-red banner", synergy=syn(K["clanbond"], 2))
power("dragons_hoard", "Dragon's Hoard", "common", "glint", ["engine"], "Game Start: Create two Hoard Coins in hand.",
      [ab("game_start", [create(COIN, 2)])],
      "a glittering heap of gold coins with a dragon's eye in the shadows", requires=needs(K["glint"]))
power("flame_tongue", "Flame Tongue", "rare", "breath", ["removal"], "When you summon a Drake that costs 4 or more, grant it Breath.",
      [ab("ally_summoned", [kw("event_unit", K["breath"])], [IS_DRAKE, cmp({"stat": "cost", "of": "event_unit"}, ">=", 4)])],
      "a forked tongue of fire curling out of the dark", synergy=syn(K["breath"], 2))
power("sky_raid", "Sky Raid", "common", "wingborne", ["evasion"],
      "When an ally strikes the enemy Nexus, draw 1. Once a round.",
      [ab("ally_strikes_nexus", [op("draw", amount=1)], None, {"per_round": 1})],
      "drake silhouettes diving out of the clouds at a burning tower", synergy=syn(K["wingborne"], 2))
power("scale_harvest", "Scale Harvest", "rare", "scaled", ["equipment"], "When an allied Drake dies, create a Drakescale Mail in hand.",
      [ab("ally_dies", [create(MAIL)], [IS_DRAKE])],
      "a pile of shed dragon scales being hammered into a breastplate", requires=needs(K["scaled"]))
power("copycat_clutch", "Copycat Clutch", "rare", "imprint", ["empower"], "When you summon an ally with Imprint, grant it +1|+1.",
      [ab("ally_summoned", [buff("event_unit", 1, 1)], [has_kw("imprint")])],
      "two small drakes in the same pose, mirrored like a reflection", requires=needs(K["imprint"]))
power("second_skin", "Second Skin", "rare", "molt", ["death"], "When an allied Drake dies, grant your strongest ally +1|+1.",
      [ab("ally_dies", [buff("strongest_ally", 1, 1)], [IS_DRAKE])],
      "a glowing dragon shape slipping out of an old cracked skin", requires=needs(K["molt"]))
power("ember_eggs", "Ember Eggs", "epic", "eggbound", ["swarm"], "Round Start: If you have no landmarks, lay a Drake Egg.",
      [ab("round_start", [summon(EGG)], [cmp({"count": "landmarks"}, "<", 1)])],
      "a clutch of three eggs glowing on a lava rock", requires=needs(K["eggbound"]))
power("wing_and_claw", "Wing and Claw", "common", "drake", ["assault"], "When a Drake attacks, grant it +1|+0 this round.",
      [ab("ally_attacks", [buff("event_unit", 1, 0, "round")], [IS_DRAKE])],
      "a dragon wing and a dragon claw crossed like a crest", synergy=syn(DRAKE_TAG))
power("thick_scales", "Thick Scales", "common", "drake", ["bulwark"], "When you summon a Drake, grant it +0|+2.",
      [ab("ally_summoned", [buff("event_unit", 0, 2)], [IS_DRAKE])],
      "overlapping iron-grey dragon scales like a shield wall", synergy=syn(DRAKE_TAG))
power("mountain_feast", "Mountain Feast", "epic", "drake", ["empower"], "Round End: Grant your Drakes +1|+1.",
      [ab("round_end", [drakes_only(buff("all_allies", 1, 1))])],
      "a roasting fire on a mountain ledge with dragon shadows around it", requires=needs(DRAKE_TAG, 4))
power("roar_of_the_aerie", "Roar of the Aerie", "epic", "drake", ["swarm"], "When you summon a champion, grant your Drakes +1|+1.",
      [ab("ally_summoned", [drakes_only(buff("all_allies", 1, 1))], [IS_CHAMP])],
      "a great roar shaking snow off a ring of mountain nests", synergy=syn(DRAKE_TAG))
power("dragonlords_pact", "Dragonlord's Pact", "legendary", "drake", ["giants"],
      "Round Start: Reduce the cost of the Drakes in your hand by 1.",
      [ab("round_start", [op("reduce_cost", cards="hand_subtype:" + DRAKE_TAG, amount=1)])],
      "a burning handprint pressed into a dragon's scaled palm", requires=needs(DRAKE_TAG, 4))
power("sky_of_fire", "Sky of Fire", "legendary", "breath", ["removal"], "Round Start: Grant all allies Breath.",
      [ab("round_start", [kw("all_allies", K["breath"])])],
      "a whole night sky set alight by a wing of fire-breathing drakes")


# ================================================================================================== subtype items (4)
def SET_ITEMS():
    """Rows for champions63.items() (tools/items_batch2/new63.py builds them with items_batch2.kit.item)."""
    U, UC = ["unit"], ["unit", "champion"]
    return [
        {"slug": "dragon_harness", "name": "Dragon Harness", "rarity": "rare", "slots": U, "arch": "subtype",
         "text": "When summoned: Grant your Riders +1|+1.", "look": "a leather riding harness with brass buckles sized for a drake",
         "subtypes": [DRAKE_TAG], "requires": needs("rider", 3),
         "abilities": [ab("on_summon", [buff("all_allies", 1, 1, with_subtype="rider")])]},
        {"slug": "brood_bond", "name": "Brood Bond", "rarity": "epic", "slots": UC, "arch": "subtype",
         "text": "When summoned: Grant me +1|+1 for each other allied Drake.",
         "look": "a braided cord of red and gold threads tied around a dragon claw",
         "subtypes": [DRAKE_TAG], "requires": needs(DRAKE_TAG, 5), "synergy": syn(DRAKE_TAG, 7, 2),
         "abilities": [ab("on_summon", [buff("self", {"sub": [DRAKES, 1]}, {"sub": [DRAKES, 1]})])]},
        {"slug": "riders_spurs", "name": "Rider's Spurs", "rarity": "rare", "slots": U, "arch": "subtype",
         "text": "When I attack: Grant your attacking Drakes +1|+0 this round.", "look": "a pair of silver riding spurs with talon rowels",
         "subtypes": ["rider"], "requires": needs("rider", 3),
         "abilities": [ab("on_attack", [buff("attacking_allies", 1, 0, "round", with_subtype=DRAKE_TAG)])]},
        {"slug": "wyrmscale_plate", "name": "Wyrmscale Plate", "rarity": "rare", "slots": U, "arch": "subtype",
         "text": "+0|+2 and Tough.", "look": "a breastplate of overlapping dark red dragon scales", "health": 2,
         "keywords": ["tough"], "subtypes": [DRAKE_TAG], "requires": needs(DRAKE_TAG, 4)},
    ]


# ================================================================================================== foes (5)
FOE_GROUP = {
    "pack": "beyond", "region": DC, "archetype": "horde", "personality": "aggressive", "spells": 6,
    "style": "Drake Clans: whelps, riders and fire from the sky",
    "foes": [
        ("I", "wild_whelps", "Wild Whelps", "A nest of young drakes, all teeth and appetite.",
         "Whelp Nest", "common", "Round Start: Summon a Clan Whelp.", [ab("round_start", [summon(CLAN_WHELP)])]),
        ("II", "flame_riders", "Flame Riders", "Clan raiders who ride low and burn what they pass.",
         "Riders' Flame", "rare", "When you summon an ally that costs 4 or more, grant it Breath.",
         [ab("ally_summoned", [kw("event_unit", K["breath"])], [cmp({"stat": "cost", "of": "event_unit"}, ">=", 4)])]),
        ("III", "egg_hoarders", "The Egg Hoarders", "A whole clan guarding its clutch, and in no mood for guests.",
         "Ember Clutch", "epic", "Round Start: Summon an Ember Whelp and grant all allies +1|+0.",
         [ab("round_start", [summon(EMBER_WHELP), buff("all_allies", 1, 0)])]),
        ("eII", "sky_raiders", "Sky Raiders", "Elite. They strike from above before you see them.",
         "Dive From Above", "rare", "Round Start: Grant your strongest ally Quick Attack and +1|+0.",
         [ab("round_start", [kw("strongest_ally", "quick_attack"), buff("strongest_ally", 1, 0)])]),
        ("eIII", "the_ash_wyrm", "The Ash Wyrm", "Elite. An old drake grown huge on mountain fire.",
         "Ash Breath", "epic", "Round Start: Deal 1 to all enemies.",
         [ab("round_start", [op("damage", target="all_enemies", amount=1)])]),
    ]}


def build_foes():
    import foes_packs as FP
    g = FOE_GROUP
    foes, powers = [], []
    pool = FP.group_pool(g)
    assert pool, "no Drake Clans cards found for foe decks"
    rnd = random.Random("foes:beyond:drake_clans")
    by_tier = {}
    for (tier, key, name, desc, pname, rarity, text, abilities) in g["foes"]:
        pid = "beyond:foe_" + key
        powers.append({"id": pid, "name": pname, "rarity": rarity, "text": FP.CAPTION.get(tier, "Enemy power. ") + text,
                       "abilities": abilities, "weight": 0, "archetype": "foe_" + g["archetype"]})
        by_tier[tier] = pid
    worst = 0.0
    for (tier, key, name, desc, *_rest) in g["foes"]:
        pw = [by_tier[tier]]
        enc = [t for t in ("III", "II", "I") if t in by_tier and t != tier]
        if tier.startswith("e") and enc:
            pw.append(by_tier[enc[0]])
        cards = FP.build_deck(pool, g["spells"], tier, rnd)
        worst = max(worst, FP.cc.deck_ratio(FP.DB, FP.SC, cards))
        foes.append({"id": "beyond:foe_" + key, "name": name, "archetype": g["archetype"], "style": g["style"],
                     "description": desc, "tiers": FP.TIERS[tier], "stops": FP.STOPS[tier],
                     "personality": g["personality"], "powers": pw, "cards": cards, "regions": [DC]})
    write("content/packs/beyond/foes/drakes_set.json", "foes", foes)
    write("content/packs/beyond/powers/drakes_foes.json", "powers", powers)
    print("foes: %d, worst deck ratio %.3f (line %.3f)" % (len(foes), worst, FP.cc.ENEMY_DECK_MAX))
    return powers


# ================================================================================================== adventure
ADV_ID = "beyond:adv_burning_aeries"
ADVENTURE = {
    "id": ADV_ID, "pack": "beyond", "region": DC, "difficulty": 6, "walk": 21,
    "name": "The Burning Aeries",
    "description": "Climb the fire mountains where the Drake Clans nest. Riders, hoarders and a mother of broods "
                   "stand between you and the oldest wyrm on the summit.",
    "art": {"motif": "flame", "hue": 18}, "unlock": {"adventures_won": 4},
    "bosses": [("beyond:champ_rangva", "Rangva of the Clans", "Mid-boss: the clan chief rallies every drake on the mountain."),
               ("beyond:champ_glimmerscale", "Glimmerscale", "Mid-boss: a hoard dragon who pays her allies in gold."),
               ("beyond:champ_vyrrith", "Vyrrith the Shedding", "Mid-boss: each time you kill her, something bigger crawls out."),
               ("beyond:champ_thorvaxis", "Thorvaxis the Mountain", "Boss: the oldest wyrm sleeps on the summit, and the summit is him.")],
    "secret": ({"elites": 2}, "beyond:champ_ysra", "Ysra's Firestorm",
               "Secret boss: the clans' greatest rider waits above the clouds with her flame-drake.", "base:secret_ember_court"),
    "names": {
        "enc": [("Nesting Cliffs", "Every ledge has a nest, and every nest has teeth."), ("Rider Camp", "Lances and saddles by the fire."),
                ("Ash Slopes", "Something moves under the ash."), ("Hatching Grounds", "The eggs are warm, and so are the guards."),
                ("Bone Gully", "Old drakes come here to shed."), ("Scale Forge", "Smiths who work in dragon scale."),
                ("Windy Ledge", "One step wrong and you fly, briefly."), ("Smoke Caves", "Hot breath in the dark."),
                ("Lava Bridge", "The bridge is hot. So are the guards.")],
        "elite": [("The Wing of Lancers", "Elite: a whole flight of riders in formation."),
                  ("The Hoard Guard", "Elite: they would die for one more coin."),
                  ("The Brood Keepers", "Elite: they defend the clutch to the last egg."),
                  ("The Old Wyrm's Teeth", "Elite: drakes who grew up in the wyrm's shadow.")],
        "healer": ["Hot Spring", "Ember Shrine", "Rider's Rest"], "shop": ["Clan Market", "Scale Trader", "Hoard Pawnbroker"],
        "item": ["Scale Smith", "Saddle Maker"], "power": ["Fire Altar", "Wyrm Shrine"],
        "treasure": ["Dropped Hoard", "Abandoned Nest"], "relic": ["Clan Treasury", "Dragon's Den"], "upgrade": ["Riding School"],
        "removal": ["Lava Pit"], "gold": ["Gold Seam"]}}

BOSS_POWER = {
    "id": "beyond:boss_wyrmfire", "name": "Wyrmfire", "rarity": "legendary",
    "text": "Boss power. Round Start: Summon a Clan Whelp. At half health: Deal 2 to all enemies. Allies get +1|+1.",
    "abilities": [ab("round_start", [summon(CLAN_WHELP)]),
                  ab("nexus_half", [op("damage", target="all_enemies", amount=2), buff("all_allies", 1, 1)])]}


def build_adventure():
    import pack_adventures as PA
    PA.BOSS_POWERS[ADV_ID] = BOSS_POWER
    lists = PA.Lists()
    template = PA.template_adventure()
    events = PA.AL.library_events()
    trs = PA.traders()
    adv = PA.make(ADVENTURE, lists, template, events, trs[(len(PA.ADVENTURES) * 3 + 1) % len(trs)])
    worst = max(lists.check(n["enemy"]["cards"]) for n in adv["nodes"] if "cards" in n.get("enemy", {}))
    write("content/packs/beyond/adventures/drakes_set.json", "adventures", [adv])
    write("content/packs/beyond/powers/drakes_adventure.json", "powers", [BOSS_POWER])
    print("%s: %d stops on a walk, %d on the map, worst enemy list %.3f" % (ADV_ID, PA.AL.walk_length(adv), len(adv["nodes"]), worst))


def place_adventure_art():
    import pack_adventures as PA
    PA.ADVENTURES = [ADVENTURE]
    PA.place_art()


# ================================================================================================== region
LAND = ("a range of volcanic mountains with dragon nests on every cliff, rope bridges between crags, clan banners, "
        "lava rivers far below and drakes circling in an ember-orange sky")
LORE = {"lore": "Fire mountains where the Drake Clans nest, ride and squabble over gold. Every child gets an egg; "
                "every egg, sooner or later, gets a rider.",
        "unit": ["Raised on fire and mountain wind.", "The clans count wealth in eggs, then gold, then friends.",
                 "Every scale tells a story, usually about a fight."],
        "spell": ["The clans settle arguments from the air.", "Breathe in. Breathe out. Mind the fire."]}
MUSIC = [
    ("drake_clans_map", DC, "map", "Entering the Volcano", "Umplix", "ambience-of-a-fallen-age", "entering_the_volcano.wav", None),
    ("drake_clans_battle", DC, "battle", "The Fire Dragon", "Umplix", "the-fire-dragon", "the_fire_dragon_full_version.wav", None),
]
BACKGROUND_ID = "beyond_drake_clans"


def region_rows():
    import region_art as RA
    out = []
    for n, leg in enumerate(RA.LEGS, start=1):
        rid = "%s_%d" % (RA.slug(DC), n)
        out.append({"category": "regions", "what": "region picture", "id": rid, "name": "%s %d" % (DC, n),
                    "file": "regions/%s.jpg" % rid, "size": "1536x1024",
                    "shown_as": "Journey leg tile and adventure picture (wide, cropped to fit)",
                    "prompt": ", ".join([leg.format(land=LAND), RA.FRAME, RA.STYLE]), "negative": RA.NEGATIVE, "pack": "beyond"})
    return out


def write_region():
    rows = region_rows()
    path = p("tools/art/art_list/drakes_regions.csv")
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)
    # lore line (the Codex needs one per region)
    lp = p("content/base/codex/lore.json")
    lore = json.load(open(lp, encoding="utf-8"))
    if lore["regions"].get(DC) != LORE:
        lore["regions"][DC] = LORE
        with open(lp, "w", encoding="utf-8") as f:
            f.write(json.dumps(lore, indent=1, ensure_ascii=False))


def music(download):
    import region_music as RM
    from pathlib import Path
    if download:
        work = Path("/tmp/drk_music_work")
        for t in MUSIC:
            dest = RM.OUT_DIR / ("%s.ogg" % t[0])
            src = Path("/tmp/drk_music") / t[6]
            RM.encode(src if src.exists() else RM.source_file(t, work), dest)
            print("%-24s %6.0f KB" % (t[0], dest.stat().st_size / 1024))
    import loop_points
    entries = []
    for t in MUSIC:
        e = RM.entry(t)
        f = Path(p("assets/music")) / e["file"]
        if f.exists():
            e.update(loop_points.points(f))
        entries.append(e)
    write("content/base/music/drake_clans.json", "music", entries)


# ================================================================================================== looks
def write_looks():
    looks = D.B.looks
    champs = {}
    for c in D.B.champions:
        forms = {c.forms[0].split(":", 1)[1]: c.look[1], c.forms[1].split(":", 1)[1]: looks.get(c.forms[1], c.final_look),
                 c.forms[2].split(":", 1)[1]: c.final_look}
        champs[c.key] = {"look": c.look[0], "forms": forms}
    cards = {cid.split(":", 1)[1]: look for cid, look in looks.items() if cid not in
             {f for c in D.B.champions for f in c.forms}}
    relics = {relic_entry(c)["id"].split(":", 1)[1]: c.relic_look for c in D.B.champions if c.relic_look}
    relics.update(RELIC_LOOKS)
    d = {"_about": "The Drake Clans (tools/champions63/drakes.py and drakes_extras.py write this file).",
         "region": DC, "prefix": X, "style": "paint",
         "theme": "dragon-rider clans of volcanic mountains, ember-orange and gold, smoke, scales and leather saddles",
         "object_theme": "dragon-rider clans theme, ember-orange fire, gold and dark dragon scale",
         "champions": champs, "cards": dict(sorted(cards.items())), "relics": dict(sorted(relics.items())),
         "powers": dict(sorted(POWER_LOOKS.items()))}
    with open(p("tools/art/themed_looks/drakes.json"), "w", encoding="utf-8") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
    # star power emblems: one motif per champion
    mp = p("tools/art/themed_star_motifs.json")
    motifs = json.load(open(mp, encoding="utf-8"))
    changed = False
    for c in D.B.champions:
        if c.star_motif and motifs.get(c.key) != c.star_motif:
            motifs[c.key] = c.star_motif
            changed = True
    if changed:
        with open(mp, "w", encoding="utf-8") as f:
            f.write(json.dumps(motifs, indent=1, ensure_ascii=False) + "\n")


def main(argv):
    if "--art" in argv:
        place_adventure_art()
        return
    write("content/packs/beyond/relics/drakes_set.json", "relics", RELICS)
    write("content/packs/beyond/powers/drakes_set.json", "powers", POWERS)
    print("relics %d, powers %d" % (len(RELICS), len(POWERS)))
    build_foes()
    build_adventure()
    write_region()
    music("--music" in argv)
    write_looks()


if __name__ == "__main__":
    main(sys.argv[1:])
