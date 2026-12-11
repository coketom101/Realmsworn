"""Distinct items and relics, batch 1 (uniqueness report directions 7-10; Thomas, 2026-12-10: "do all gameplay one").

The report found that nothing outside Burdens had a drawback, only 4 relics touched the run, no item changed a card's
subtype and few items fit spells or landmarks. This batch adds base-pack entries of four kinds, all original:

  price    items and relics that are strong but cost something (Can't Block, Ephemeral, Fleeting, a higher cost,
           Nexus damage, a fading stat), so taking one is a choice rather than plain numbers
  map      relics that pay on the adventure map (relic fields run / after_elite / after_boss / start_bonus, which
           AdventureRun now reads for relics too), each with a battle half so it never reads like a pet or power
  identity items that make a unit another subtype too (item field adds_subtypes, CardDB._apply_item), each with a
           small rule of its own
  spell    spell and landmark items (cast_again, countdown, spell effects, landmark abilities)

Writes content/base/items/distinct_items.json, content/base/relics/distinct_relics.json and the icon looks
tools/art/distinct_looks.json (read by tools/art/make_art_list.py). `--check` reports drift.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import card_wording  # noqa: E402
import everywhere_pass  # noqa: E402  (Everywhere buffs stay converted)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEMS_OUT = os.path.join(ROOT, "content/base/items/distinct_items.json")
RELICS_OUT = os.path.join(ROOT, "content/base/relics/distinct_relics.json")
LOOKS = os.path.join(ROOT, "tools/art/distinct_looks.json")

U, C, S, L = "unit", "champion", "spell", "landmark"


def ab(trigger, *effects, cond=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    return a


def buff(t, p, h, dur="permanent"):
    return {"op": "buff", "target": t, "power": p, "health": h, "duration": dur}


def kw(t, k, dur="permanent"):
    return {"op": "grant_keyword", "target": t, "keyword": k, "duration": dur}


def dmg(t, n):
    return {"op": "damage", "target": t, "amount": n}


def heal(t, n):
    return {"op": "heal", "target": t, "amount": n}


def op(name, **p):
    e = {"op": name}
    e.update(p)
    return e


# ------------------------------------------------------------------------------------------- items
# (key, name, rarity, slots, text, fields, archetype, look)
ITEMS = [
    # ---- price and payoff ----
    ("glass_cleaver", "Glass Cleaver", "rare", [U, C], "+4|+0, Can't Block.",
     {"power": 4, "keywords": ["cant_block"]}, "price", "a long cleaver of thin green glass, beautiful and cracked"),
    ("featherweight_oath", "Featherweight Oath", "epic", [U], "Costs 3 less, Ephemeral. Only fits cards costing 4+.",
     {"cost": -3, "keywords": ["ephemeral"], "min_cost": 4}, "price", "a quill-light silver oath ring drifting like a feather"),
    ("titans_yoke", "Titan's Yoke", "epic", [U], "+5|+5, costs 3 more. Only fits cards costing 5 or less.",
     {"power": 5, "health": 5, "cost": 3, "max_cost": 5}, "price", "a massive bronze ox yoke sized for a giant"),
    ("rushed_ink", "Rushed Ink", "rare", [S], "Costs 2 less, Fleeting. Only fits cards costing 2+.",
     {"cost": -2, "keywords": ["fleeting"], "min_cost": 2}, "price", "a spilt inkpot with words still running wet across a page"),
    ("reckless_brand", "Reckless Brand", "rare", [U, C], "+3|+2, Vulnerable.",
     {"power": 3, "health": 2, "keywords": ["vulnerable"]}, "price", "a red-hot brand shaped like an open hand"),
    ("blood_pledge_band", "Blood Pledge Band", "rare", [U], "+4|+4. When summoned: Deal 3 to your Nexus.",
     {"power": 4, "health": 4, "abilities": [ab("on_summon", dmg("own_nexus", 3))]}, "price",
     "an iron armband with a single crimson drop beading on it"),
    ("smoulder_wick", "Smoulder Wick", "rare", [U, C], "+3|+0. Round End: Deal 1 to me.",
     {"power": 3, "abilities": [ab("round_end", dmg("self", 1))]}, "price",
     "a candle wick wound around a gauntlet, burning low"),
    ("overwound_heart", "Overwound Heart", "epic", [U, C], "+3|+3, Quick Attack. Round End: I lose 1|1 for good.",
     {"power": 3, "health": 3, "keywords": ["quick_attack"], "abilities": [ab("round_end", buff("self", -1, -1))]},
     "price", "a clockwork heart with its spring wound far too tight"),
    ("gamblers_draw", "Gambler's Draw", "rare", [U], "When summoned: Draw 2, then discard your cheapest card.",
     {"abilities": [ab("on_summon", op("draw", amount=2), op("discard", amount=1, pick="cheapest"))]}, "price",
     "two playing cards pinned to a table by a thrown knife"),
    ("borrowed_valor", "Borrowed Valor", "epic", [C], "+2|+2, Challenger. When I die, deal 4 to your Nexus.",
     {"power": 2, "health": 2, "keywords": ["challenger"], "abilities": [ab("on_death", dmg("own_nexus", 4))]},
     "price", "a lent knight's cloak with a pawnbroker's tag on the clasp"),
    # ---- identity ----
    ("squires_tabard", "Squire's Tabard", "common", [U], "I'm also a Knight. When I block: Grant me +0|+2 this round.",
     {"adds_subtypes": ["knight"], "abilities": [ab("on_block", buff("self", 0, 2, "round"))]}, "identity",
     "a plain blue squire's tabard with a stitched shield badge"),
    ("wolfskin_mantle", "Wolfskin Mantle", "common", [U], "I'm also a Beast. When I kill a unit, heal me fully.",
     {"adds_subtypes": ["beast"], "abilities": [ab("on_kill", heal("self", 99))]}, "identity",
     "a grey wolfskin cloak with the head as a hood"),
    ("corsair_sash", "Corsair Sash", "common", [U], "I'm also a Pirate. When I strike the enemy Nexus, draw 1.",
     {"adds_subtypes": ["pirate"], "abilities": [ab("on_nexus_strike", op("draw", amount=1))]}, "identity",
     "a frayed red sash knotted around a cutlass hilt"),
    ("shroud_of_ash", "Shroud of Ash", "rare", [U], "I'm also a Wraith. Last Breath: Summon a Wisp.",
     {"adds_subtypes": ["wraith"], "keywords": ["last_breath"],
      "abilities": [ab("on_death", op("summon", card="base:wisp"))]}, "identity",
     "a grey burial shroud drifting as if underwater"),
    ("forge_apron", "Forge Apron", "common", [U], "I'm also a Smith. When summoned: Grant your weakest ally +1|+0.",
     {"adds_subtypes": ["smith"], "abilities": [ab("on_summon", buff("weakest_ally", 1, 0))]}, "identity",
     "a scorched leather smith's apron hung with tongs"),
    ("apprentice_stole", "Apprentice's Stole", "common", [U], "I'm also a Mage. When summoned: Gain 1 spell mana.",
     {"adds_subtypes": ["mage"], "abilities": [ab("on_summon", op("gain_spell_mana", amount=1))]}, "identity",
     "a violet stole embroidered with small silver runes"),
    ("enlistment_tag", "Enlistment Tag", "common", [U], "I'm also a Soldier. When an ally attacks, grant me +1|+0 this round.",
     {"adds_subtypes": ["soldier"], "abilities": [ab("ally_attacks", buff("self", 1, 0, "round"))]}, "identity",
     "a stamped tin soldier's tag on a chain"),
    ("patchwork_heraldry", "Patchwork Heraldry", "epic", [U], "I'm also a Knight, Beast, Soldier and Pirate. +1|+1.",
     {"adds_subtypes": ["knight", "beast", "soldier", "pirate"], "power": 1, "health": 1}, "identity",
     "a shield sewn together from four different coats of arms"),
    # ---- spells and landmarks ----
    ("encore_ribbon", "Encore Ribbon", "epic", [S], "Costs 1 more. The spell happens twice. Only fits cards costing 2+.",
     {"cost": 1, "cast_again": True, "min_cost": 2}, "spells", "a stage ribbon tied in a double bow"),
    ("tithe_glyph", "Tithe Glyph", "rare", [S], "Also heal your Nexus 2 and gain 1 spell mana.",
     {"effects": [heal("own_nexus", 2), op("gain_spell_mana", amount=1)]}, "spells",
     "a temple glyph with coins dissolving into blue light"),
    ("cornerstone_rune", "Cornerstone Rune", "rare", [L], "Countdown -1. When played: Conjure a spell costing 2 or less.",
     {"countdown": -1, "abilities": [ab("on_play", op("conjure", card_type="spell", max_cost=2))]}, "landmarks",
     "a carved cornerstone with a glowing spell rune"),
    ("beacon_brazier", "Beacon Brazier", "rare", [L], "Round Start: Grant your rightmost ally Elusive this round and heal your Nexus 1.",
     {"abilities": [ab("round_start", kw("rightmost_ally", "elusive", "round"), heal("own_nexus", 1))]}, "landmarks",
     "a stone brazier on a hill, its signal fire burning"),
]


# ------------------------------------------------------------------------------------------- relics
# (key, name, rarity, text, fields, archetype, look). Every one is universal (offered in any adventure).
RELICS = [
    # ---- map relics ----
    ("pathfinders_compass", "Pathfinder's Compass", "rare",
     "After an elite win: +1 reroll. Round Start: Grant your strongest ally Scout this round.",
     {"after_elite": {"rerolls": 1}, "abilities": [ab("round_start", kw("strongest_ally", "scout", "round"))]},
     "map", "a brass compass whose needle points to a glowing path"),
    ("trophy_hook", "Trophy Hook", "rare",
     "After an elite win: +3 max Nexus Health. Game Start: Grant your champions +1|+0.",
     {"after_elite": {"max_nexus": 3}, "abilities": [ab("game_start", buff("ally_champions", 1, 0))]},
     "map", "an iron hook hung with claws and teeth taken as trophies"),
    ("kingslayers_ledger", "Kingslayer's Ledger", "epic",
     "After a boss win: 60 gold and 1 revive. Your champions have Challenger.",
     {"after_boss": {"gold": 60, "revives": 1}, "abilities": [ab("game_start", kw("ally_champions", "challenger"))]},
     "map", "a black ledger with crossed-out crowns on every page"),
    ("peddlers_lantern", "Peddler's Lantern", "rare",
     "Shops cost 15% less. Game Start: Create a random spell costing 1 in hand.",
     {"run": {"price_percent": -15}, "abilities": [ab("game_start", op("conjure", card_type="spell", max_cost=1))]},
     "map", "a hooded peddler's lantern hung with tiny price tags"),
    ("cartographers_quill", "Cartographer's Quill", "epic",
     "Reward choices show 1 more option. Round Start: If you hold no cards, draw 1.",
     {"run": {"reward_options": 1},
      "abilities": [ab("round_start", op("draw", amount=1), cond={"type": "compare", "left": {"count": "hand"}, "op": "<=", "right": 0})]},
     "map", "a feather quill drawing a map that glows as it is inked"),
    ("hearthkeepers_kettle", "Hearthkeeper's Kettle", "rare",
     "Healers heal 40% more. Round End: Heal your weakest ally 2.",
     {"run": {"heal_percent": 40}, "abilities": [ab("round_end", heal("weakest_ally", 2))]},
     "map", "a soot-black kettle steaming over a small hearth"),
    ("bounty_writ", "Bounty Writ", "rare",
     "Battles pay 20% more gold. When an enemy dies, grant your strongest ally +1|+0 this round.",
     {"run": {"gold_percent": 20}, "abilities": [ab("enemy_dies", buff("strongest_ally", 1, 0, "round"))]},
     "map", "a nailed-up bounty poster with a wax seal and gold coins"),
    # ---- price and payoff ----
    ("war_chest", "War Chest", "epic",
     "Start the run with 150 more gold. Game Start: Deal 3 to your Nexus.",
     {"start_bonus": {"gold": 150}, "abilities": [ab("game_start", dmg("own_nexus", 3))]},
     "price", "an iron-banded chest overflowing with coin, its lock smashed"),
    ("cracked_crown", "Cracked Crown", "epic",
     "Game Start: Deal 5 to your Nexus and draw a champion. Round Start: Champions in hand cost 1 less.",
     {"abilities": [ab("game_start", dmg("own_nexus", 5), op("draw", amount=1, champion=True)),
                    ab("round_start", op("reduce_cost", cards="hand_champions", amount=1))]},
     "price", "a golden crown split down the middle, still glowing"),
    ("ember_pact", "Ember Pact", "rare",
     "Round Start: Grant all allies +1|+0 this round, then deal 1 to your Nexus.",
     {"abilities": [ab("round_start", buff("all_allies", 1, 0, "round"), dmg("own_nexus", 1))]},
     "price", "a contract scorched at the edges, signed in glowing ember"),
    # ---- quest relics (direction 11): a small relic that turns into its finished version for the rest of the run ----
    ("unproven_blade", "Unproven Blade", "rare",
     "Quest: Win 3 battles. Game Start: Grant your champions +1|+0.",
     {"quest": {"goal": "wins", "count": 3, "becomes": "base:relic_proven_blade"},
      "abilities": [ab("game_start", buff("ally_champions", 1, 0))]},
     "quest", "a plain unadorned sword with a blank, unmarked blade"),
    ("untested_shield", "Untested Shield", "rare",
     "Quest: 2 flawless wins. Round Start: Grant your weakest ally +0|+1.",
     {"quest": {"goal": "flawless", "count": 2, "becomes": "base:relic_unbroken_aegis"},
      "abilities": [ab("round_start", buff("weakest_ally", 0, 1))]},
     "quest", "a fresh round shield with clean, unscratched paint"),
    ("hunters_tally", "Hunter's Tally", "rare",
     "Quest: Win 2 elite battles. Game Start: Create a random unit costing 2 or less in hand.",
     {"quest": {"goal": "elite", "count": 2, "becomes": "base:relic_hunters_trophy_wall"},
      "abilities": [ab("game_start", op("conjure", card_type="unit", max_cost=2))]},
     "quest", "a carved stick with two empty notches waiting to be cut"),
    ("usurpers_signet", "Usurper's Signet", "epic",
     "Quest: Win a boss battle. Round End: Heal your Nexus 1.",
     {"quest": {"goal": "boss", "count": 1, "becomes": "base:relic_usurpers_crown"},
      "abilities": [ab("round_end", heal("own_nexus", 1))]},
     "quest", "a stolen signet ring on a broken chain"),
    ("wanderers_boots", "Wanderer's Boots", "rare",
     "Quest: Win 5 battles. Round Start: If you hold 1 card or fewer, draw 1.",
     {"quest": {"goal": "wins", "count": 5, "becomes": "base:relic_seven_league_boots"},
      "abilities": [ab("round_start", op("draw", amount=1), cond={"type": "compare", "left": {"count": "hand"}, "op": "<=", "right": 1})]},
     "quest", "a pair of worn travel boots caked in road dust"),
]

# Finished quest relics: never offered at random, only reached by finishing the quest above.
QUEST_DONE = [
    ("proven_blade", "Proven Blade", "epic",
     "Game Start: Grant your champions +2|+1 and Quick Attack.",
     {"abilities": [ab("game_start", buff("ally_champions", 2, 1), kw("ally_champions", "quick_attack"))]},
     "a sword etched with the names of three victories, glowing"),
    ("unbroken_aegis", "Unbroken Aegis", "epic",
     "Round Start: Grant your weakest ally +0|+2 and Barrier this round.",
     {"abilities": [ab("round_start", buff("weakest_ally", 0, 2), kw("weakest_ally", "barrier", "round"))]},
     "a gleaming shield wrapped in a ring of pale light"),
    ("hunters_trophy_wall", "Hunter's Trophy Wall", "epic",
     "Round Start: Create a random unit costing 3 or less in hand.",
     {"abilities": [ab("round_start", op("conjure", card_type="unit", max_cost=3))]},
     "a lodge wall hung with antlers, fangs and painted shields"),
    ("usurpers_crown", "Usurper's Crown", "epic",
     "Game Start: Gain 1 mana gem and grant your champions +1|+1. Round End: Heal your Nexus 2.",
     {"abilities": [ab("game_start", op("gain_gem", amount=1), buff("ally_champions", 1, 1)), ab("round_end", heal("own_nexus", 2))]},
     "a toppled king's crown resting on a new throne"),
    ("seven_league_boots", "Seven-League Boots", "epic",
     "Round Start: If you hold 3 cards or fewer, draw 1.",
     {"abilities": [ab("round_start", op("draw", amount=1), cond={"type": "compare", "left": {"count": "hand"}, "op": "<=", "right": 3})]},
     "winged boots striding over a whole mountain range in one step"),
]


def build():
    items, relics, looks = [], [], {}
    for key, name, rarity, slots, text, fields, arch, look in ITEMS:
        iid = "base:item_" + key
        it = {"id": iid, "name": name, "rarity": rarity, "applies_to": slots, "archetype": arch, "text": text}
        it.update(fields)
        items.append(everywhere_pass.convert(it, "items"))
        looks[iid] = look
    for key, name, rarity, text, fields, arch, look in RELICS:
        rid = "base:relic_" + key
        r = {"id": rid, "name": name, "rarity": rarity, "text": text, "archetype": arch, "universal": True}
        r.update(fields)
        r.setdefault("abilities", [])
        relics.append(everywhere_pass.convert(r, "relics"))
        looks[rid] = look
    for key, name, rarity, text, fields, look in QUEST_DONE:
        rid = "base:relic_" + key
        r = {"id": rid, "name": name, "rarity": rarity, "text": text, "archetype": "quest", "universal": False}
        r.update(fields)
        relics.append(everywhere_pass.convert(r, "relics"))
        looks[rid] = look
    return {"schema_version": 1, "items": items}, {"schema_version": 1, "relics": relics}, looks


def _dump(d):
    return json.dumps(d, indent=2, ensure_ascii=False) + "\n"


def main():
    items, relics, looks = build()
    out = {ITEMS_OUT: _dump(items), RELICS_OUT: _dump(relics), LOOKS: _dump(looks)}
    if "--check" in sys.argv:
        bad = [p for p, t in out.items() if not os.path.exists(p) or open(p, encoding="utf-8").read() != t]
        print("distinct batch 1 up to date" if not bad else "changed: run python tools/distinct_batch1.py")
        return 1 if bad else 0
    for p, t in out.items():
        with open(p, "w", encoding="utf-8") as f:
            f.write(t)
    print("wrote %d items and %d relics" % (len(items["items"]), len(relics["relics"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
