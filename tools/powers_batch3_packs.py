"""Adventure powers batch 3, bundled packs (overhaul Phase 2, 2026-12-06; Thomas: new content goes into every pack).

Writes one fragment per pack, content/packs/<pack>/powers/adventure_powers3.json (all "universal": true, so they join
every adventure's pool while their pack is switched on), and the icon looks: Expansion 1 in tools/art/power_looks3.json,
the Worlds Beyond sets and the Astralab packs as themed looks in tools/art/themed_looks/powers3_<set>.json (each set's
own style). Split: Expansion 1 48, Worlds Beyond 105 (17-18 per set), each Astralab pack 20. Studio Champions is not a
bundled pack, so its share went to the base game (tools/powers_batch3.py).

Powers that need a pack mechanic name it in "requires" (a deck tag: an op, trigger, counter or keyword id), so they
come only to decks that use it; keyword givers work on any deck and favour their set's decks through "synergy".
Re-run after a Worlds Beyond / Expansion 1 batch or an Astralab re-import (it only rewrites its own files).
Astralab powers stay in the game only (no .astrapack export, Thomas 2026-12-06).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import *  # noqa: E402,F401,F403

OUT = "content/packs/%s/powers/adventure_powers3.json"
BATCHES = {}
THEMED = {}   # look file key -> (header dict, {pid without prefix: look})


def batch(pack):
    if pack not in BATCHES:
        BATCHES[pack] = Batch(pack + ":", OUT % pack)
    return BATCHES[pack]


def themed(file_key, header):
    THEMED.setdefault(file_key, (header, {}))
    return THEMED[file_key][1]


def set_adder(pack, file_key, header):
    """add(...) for a themed set: the look goes into that set's themed look file."""
    b = batch(pack)
    looks = themed(file_key, header)

    def add(key, *args, **kw):
        pid = b.add(key, *args, **kw)
        looks[pid.split(":", 1)[1]] = b.looks.pop(pid)
        return pid
    return add


def kw_syn(k, n=2):
    return {"deck": k, "at_least": n, "times": 3}


# =====================================================================================================================
# EXPANSION 1 (48): the champion keywords (Oathbound, Warcry, Grudge...) and the Expansion 1 engines (Talismans, Hone,
# Reflections, the Wheel, Masks, Knots, Gambits, Grafts, Bounties, On the Beat).
# =====================================================================================================================
X = batch("expansion1")
xa = X.add

# ---- keyword givers and twists (17)
xa("sworn_vanguard", "Sworn Vanguard", "common", "oathbound", ["assault", "swarm"],
   "When you summon an ally that costs 2 or less, grant it Oathbound.",
   [ab("ally_summoned", [kw("event_unit", "oathbound")], [cmp(stat("cost"), "<=", 2)])],
   "a ring of small iron shields bound together by a single red oath-cord")
xa("cutpurse_lessons", "Cutpurse Lessons", "rare", "pickpocket", ["thievery", "evasion"],
   "When you summon an ally with Elusive, grant it Pickpocket.",
   [ab("ally_summoned", [kw("event_unit", "pickpocket")], [has_kw("elusive")])],
   "a velvet glove with a coin slipping out of its fingertips")
xa("blood_feud", "Sworn Enemies", "rare", "rivalry", ["removal", "assault"],
   "When you summon an ally with 4 or more Power, grant it Rivalry.",
   [ab("ally_summoned", [kw("event_unit", "rivalry")], [cmp(stat("power"), ">=", 4)])],
   "two crossed duelling swords over a torn family crest")
xa("war_horns", "Brass Warcry", "rare", "warcry", ["assault", "swarm"],
   "When you summon an ally that costs 2 or less, grant it Warcry.",
   [ab("ally_summoned", [kw("event_unit", "warcry")], [cmp(stat("cost"), "<=", 2)])],
   "a curled ram's horn war trumpet bound in bronze, sound waves rippling out")
xa("mirror_wake", "Mirror Wake", "epic", "afterimage", ["death", "swarm"],
   "When you summon a follower that costs 4 or more, grant it Afterimage.",
   [ab("ally_summoned", [kw("event_unit", "afterimage")], [cmp(stat("cost"), ">=", 4), not_(is_champ())])],
   "a warrior's silhouette leaving a trail of translucent copies behind it")
xa("old_grudges", "Old Grudges", "common", "grudge", ["death", "empower"],
   "When you summon an ally that costs 3 or less, grant it Grudge.",
   [ab("ally_summoned", [kw("event_unit", "grudge")], [cmp(stat("cost"), "<=", 3)])],
   "a knotted rope of grievances with a dagger tied at its end")
xa("running_start", "Fleet Footing", "common", "momentum", ["assault"],
   "When you summon an ally with Quick Attack or Scout, grant it Momentum.",
   [ab("ally_summoned", [kw("event_unit", "momentum")], [{"type": "any", "conditions": [has_kw("quick_attack"), has_kw("scout")]}])],
   "a pair of winged running boots kicking up dust")
xa("martyrs_song", "Martyrs' Song", "rare", "martyr", ["death", "empower"],
   "When you summon an ally that costs 1, grant it Martyr.",
   [ab("ally_summoned", [kw("event_unit", "martyr")], [cmp(stat("cost"), "==", 1)])],
   "a single white candle burning in front of a stained-glass hero")
xa("carrion_feast", "Crow's Share", "rare", "scavenger", ["death", "removal"],
   "Round Start: Grant your weakest ally Scavenger.",
   [ab("round_start", [kw("weakest_ally", "scavenger")])],
   "a crow perched on a broken helmet, a gleam of gold in its beak")
xa("spellbinding", "Spellbinding", "common", "spellbound", ["spells", "empower"],
   "When you cast a spell, grant your weakest ally Spellbound.",
   [ab("spell_cast", [kw("weakest_ally", "spellbound")])],
   "a silver chain of runes wrapping around a floating quill")
xa("legends_echo", "Legend's Echo", "rare", "echo_of_legend", ["empower"],
   "When you summon a follower while you have a champion on the board, grant it Echo of Legend.",
   [ab("ally_summoned", [kw("event_unit", "echo_of_legend")], [not_(is_champ()), {"type": "champion_on_board"}])],
   "a hero's statue whose shadow is a crowd of smaller cheering figures")
xa("inheritance", "Inheritance", "epic", "mantle", ["death", "empower"],
   "When you summon a champion, grant your weakest follower Mantle and +1|+1.",
   [ab("ally_summoned", [kw("weakest_ally_follower", "mantle"), perm("weakest_ally_follower", 1, 1)], [is_champ()])],
   "a fur-trimmed mantle draped over an empty throne")
xa("riptide_guard", "Riptide Guard", "rare", "undertow", ["bulwark", "lockdown"],
   "When you summon an ally with 4 or more Health, grant it Undertow.",
   [ab("ally_summoned", [kw("event_unit", "undertow")], [cmp(stat("health"), ">=", 4)])],
   "a tower shield of sea-worn bronze with a whirlpool painted on it")
xa("siegebreaker", "Siegebreaker", "epic", "sunder", ["assault", "giants"],
   "Each time an ally gains Sunder, it gains 1 more. When you summon an ally with 5 or more Power, give it 1 Sunder.",
   [ab("game_start", [rule("sunder", "stacks", 1)]),
    ab("ally_summoned", [stacks("event_unit", "sunder", 1)], [cmp(stat("power"), ">=", 5)])],
   "a battering ram with an iron ram's head splitting a castle gate")
xa("swarm_queens_tithe", "Swarm Queen's Tithe", "rare", "brood", ["swarm", "death"],
   "Each time an ally gains Brood, it gains 1 more.",
   [ab("game_start", [rule("brood", "stacks", 1)])],
   "a waxy hive crown dripping with honey and tiny eggs", requires=[deck("brood", 2)])
xa("rich_soil", "Rich Soil", "rare", "bloom", ["empower"],
   "Each time an ally gains Bloom, it gains 1 more.",
   [ab("game_start", [rule("bloom", "stacks", 1)])],
   "a clay pot of black soil with a flower blooming in fast motion", requires=[deck("bloom", 2)])
xa("family_heirloom", "Ancestor's Blade", "rare", "legacy", ["empower", "assault"],
   "When an ally with Legacy attacks, grant it +1|+1.",
   [ab("ally_attacks", [perm("event_unit", 1, 1)], [has_kw("legacy")])],
   "an old sword hilt wrapped in a faded family ribbon", requires=[deck("legacy", 2)])

# ---- engines (23)
xa("lucky_thread", "Lucky Thread", "rare", "talisman", ["equipment", "empower"],
   "When a Talisman lands on an ally, grant it +1|+1.",
   [ab("talisman_rolled", [perm("event_unit", 1, 1)])],
   "a red thread knotted around a tiny silver horseshoe charm", requires=[deck("talisman", 2)])
xa("whetstone_ritual", "Honing Rite", "rare", "hone", ["equipment", "bulwark"],
   "When an item on an ally is Honed, grant that ally +1|+0 and Barrier this round.",
   [ab("ally_honed", [perm("event_unit", 1, 0), kw("event_unit", "barrier", "round")])],
   "a glowing whetstone sliding along a rune-etched blade", requires=[deck("hone", 2)])
xa("tailors_eye", "Tailor's Eye", "rare", "outfit", ["equipment"],
   "Round Start: Outfit a random ally with a common item.",
   [ab("round_start", [op("outfit", target="random_ally", rarity="common")])],
   "a tailor's measuring tape and pins arranged around a tiny suit of armour",
   requires=[deck("outfit", 1)])
xa("hall_of_mirrors", "Gallery of Glass", "rare", "reflect", ["removal"],
   "When one of your Reflections shatters, deal 1 to the enemy Nexus.",
   [ab("reflection_shatters", [dmg("enemy_nexus", 1)])],
   "a corridor of tall gilded mirrors reflecting into infinity", requires=[deck("reflect", 2)])
xa("shatterglass", "Shatterglass", "epic", "reflect", ["removal", "empower"],
   "Round Start: Your strongest ally casts a Reflection onto the enemy's board. Your Reflections have 1 Power.",
   [ab("game_start", [op("add_counter", counter="small_reflections", amount=1)]),
    ab("round_start", [op("reflect", target="strongest_ally")])],
   "a hand mirror cracked into a star pattern, shards floating free", requires=[deck("reflect", 2)])
xa("wyrm_bell", "Wyrm-Waking Bell", "rare", "din", ["bulwark", "engine"],
   "When the Wyrm wakes on your opponent, grant your allies +2|+2.",
   [ab("wyrm_wakes_on_enemy", [perm("all_allies", 2, 2)])],
   "a great bronze bell with a coiled serpent cast around its rim", requires=[deck("din", 1)])
xa("turning_wheel", "Turning Wheel", "epic", "season", ["swarm", "empower"],
   "When the Wheel of seasons starts or turns, grant your allies +1|+1.",
   [ab("season_turns", [perm("all_allies", 1, 1)])],
   "a wooden wheel carved with spring, summer, autumn and winter, slowly turning",
   requires=[deck("season", 1)])
xa("masked_ball", "Midnight Ball", "rare", "masquerade", ["evasion", "empower"],
   "When one of your Masks shatters, grant its real unit +1|+1.",
   [ab("mask_shatters", [perm("event_unit", 1, 1)])],
   "a venetian mask on a ribbon, glitter falling from its cracked edge", requires=[deck("masquerade", 2)])
xa("spare_masks", "Spare Masks", "epic", "masquerade", ["evasion", "swarm"],
   "When you summon a follower that costs 4 or more, it summons a Mask of itself.",
   [ab("ally_summoned", [op("masquerade", target="event_unit", count=1)], [cmp(stat("cost"), ">=", 4), not_(is_champ())])],
   "a rack of identical porcelain masks staring blankly", requires=[deck("masquerade", 2)])
xa("true_knots", "True Knots", "rare", "knot", ["spells", "engine"],
   "When you play a Knot, draw 1. Once per round.",
   [ab("knot_played", [draw(1)], restriction=once_round())],
   "a sailor's knot of golden rope glowing where the strands cross", requires=[deck("knot", 1)])
xa("cats_cradle", "Cat's Cradle", "epic", "knot", ["spells", "engine"],
   "Round Start: Knot your cheapest unit and cheapest spell in hand.",
   [ab("round_start", [op("knot", pick="unit_and_spell")])],
   "a cat's cradle string figure stretched between two glowing hands", requires=[deck("knot", 1)])
xa("called_shot", "Named Target", "rare", "gambit", ["removal", "engine"],
   "When one of your Gambits comes true, deal 2 to the strongest enemy.",
   [ab("gambit_pays", [dmg("strongest_enemy", 2)])],
   "a playing card pinned to a target board by a throwing knife", requires=[deck("gambit", 1)])
xa("graft_vine", "Graft Vine", "rare", "graft", ["equipment", "engine"],
   "When you Graft, draw 1. Once per round.",
   [ab("ally_grafted", [draw(1)], restriction=once_round())],
   "two branches of different trees bound together and budding", requires=[deck("graft", 1)])
xa("bounty_ledger", "Bounty Ledger", "rare", "gold", ["removal"],
   "When an ally kills a unit, gain 2 gold (paid if you win).",
   [ab("ally_kills", [op("gain_gold", amount=2)])],
   "a bounty hunter's ledger with names struck through in gold ink")
xa("sticky_fingers", "Honeyed Gloves", "common", "steal", ["thievery", "empower"],
   "When you steal a card or unit, grant your weakest ally +1|+1.",
   [ab("you_steal", [perm("weakest_ally", 1, 1)])],
   "a glove with honey-coated fingertips holding a stolen ring", requires=[deck("steal_card", 1)])
xa("fickle_hearts", "Fickle Hearts", "rare", "fickle", ["thievery", "swarm"],
   "When a unit crosses to your side, grant it +1|+1 and draw 1. Once per round.",
   [ab("ally_joins", [perm("event_unit", 1, 1), draw(1)], restriction=once_round())],
   "a weathervane shaped like a heart, spinning in a storm", requires=[deck("fickle", 1)])
xa("volley_drill", "Volley Drill", "rare", "volley", ["assault"],
   "Round Start: Volley 1.",
   [ab("round_start", [op("volley", count=1)])],
   "a quiver of spectral arrows that glow when drawn", requires=[deck("volley", 2)])
xa("rallying_banner", "Charge Pennant", "rare", "rally", ["assault", "swarm"],
   "Round Start: If you have the attack token, grant your allies +1|+0 this round.",
   [ab("round_start", [temp("all_allies", 1, 0)], [cmp(count("attack_token"), "==", 1)])],
   "a tall cavalry banner whipping forward in the wind", requires=[deck("rally", 2)])
xa("recruiting_drum", "Enlistment Drum", "common", "recruit", ["swarm"],
   "When you summon a champion, Recruit 1 (a unit from your deck that costs 2 or less).",
   [ab("ally_summoned", [op("recruit", count=1, max_cost=2)], [is_champ()])],
   "a painted recruiting drum with a quill and enlistment roll on top")
xa("fortunes_favour", "Hot Streak", "rare", "fortune", ["engine"],
   "Round Start: Add 2 Fortune.",
   [ab("round_start", [op("add_counter", counter="fortune", amount=2)])],
   "a gambler's table with a wheel of fortune spinning above it", requires=[deck("fortune", 2)])
xa("gallop_spurs", "Gallop Spurs", "common", "gallops", ["assault"],
   "Round Start: Add 1 Gallop.",
   [ab("round_start", [op("add_counter", counter="gallops", amount=1)])],
   "a pair of silver riding spurs with tiny wings", requires=[deck("gallops", 1)])
xa("beat_keeper", "Beat Keeper", "rare", "cadence", ["assault", "engine"],
   "When you play a card On the Beat, grant your strongest ally +1|+0.",
   [ab("on_beat", [perm("strongest_ally", 1, 0)])],
   "a metronome made of bone and brass ticking with light", requires=[deck("on_beat", 1)])
xa("drumroll_finale", "Drumroll Finale", "epic", "cadence", ["assault"],
   "When you Drumroll (3 cards On the Beat in a round), Rally.",
   [ab("drumroll", [op("rally")])],
   "a war drum with sticks crossed on top, shockwaves of sound around it", requires=[deck("drumroll", 1)])

# ---- combo chains (2)
xa("shatter_cascade", "Shatter Cascade", "epic", "reflect", ["removal", "engine"],
   "When one of your Reflections shatters, draw 1. Once per round. (Needs Shatterglass.)",
   [ab("reflection_shatters", [draw(1)], restriction=once_round())],
   "a waterfall of mirror shards catching the light",
   requires=[{"power": "expansion1:power_shatterglass"}])
xa("weighted_charms", "Weighted Charms", "epic", "talisman", ["equipment", "empower"],
   "Round Start: A Talisman lands on 1 ally with Luck 1. (Needs Lucky Thread.)",
   [ab("round_start", [op("talisman", count=1, luck=1)])],
   "a bracelet of tiny lead charms, each stamped with a lucky sign",
   requires=[{"power": "expansion1:power_lucky_thread"}])

# ---- legendaries (6)
xa("grand_masquerade", "Grand Masquerade", "legendary", "masquerade", ["evasion", "swarm"],
   "When you summon a follower, it summons a Mask of itself.",
   [ab("ally_summoned", [op("masquerade", target="event_unit", count=1)], [not_(is_champ())])],
   "a ballroom full of floating masks circling a single golden mask")
xa("infinite_reflections", "Infinite Reflections", "legendary", "reflect", ["removal", "empower"],
   "When you summon an ally, it casts a Reflection onto the enemy's board. Your Reflections have 1 Power.",
   [ab("game_start", [op("add_counter", counter="small_reflections", amount=1)]),
    ab("ally_summoned", [op("reflect", target="event_unit")])],
   "two great mirrors facing each other with an endless tunnel of light between them")
xa("wheel_of_ages", "Wheel of Ages", "legendary", "season", ["swarm", "empower"],
   "Game Start: Start the Wheel of seasons. When it turns, grant your allies +2|+2.",
   [ab("game_start", [op("season", amount=1)]), ab("season_turns", [perm("all_allies", 2, 2)])],
   "a colossal stone wheel of the four seasons set into a mountainside")
xa("gilded_talismans", "Gilded Talismans", "legendary", "talisman", ["equipment", "empower"],
   "Round Start: A Talisman lands on 2 allies with Luck 3.",
   [ab("round_start", [op("talisman", count=2, luck=3)])],
   "a necklace of solid gold talismans blazing with fortune")
xa("endless_muster", "Ceaseless Muster", "legendary", "recruit", ["swarm"],
   "When you summon a champion, Recruit 3 (units from your deck that cost 2 or less).",
   [ab("ally_summoned", [op("recruit", count=3, max_cost=2)], [is_champ()])],
   "a war horn whose call raises an army marching out of the mist")
xa("oath_of_kings", "Oath of Kings", "legendary", "oathbound", ["assault", "swarm"],
   "When you summon an ally, grant it Oathbound and Warcry.",
   [ab("ally_summoned", [kw("event_unit", "oathbound"), kw("event_unit", "warcry")])],
   "a crown resting on a sword driven into an oath stone")


# =====================================================================================================================
# WORLDS BEYOND: six sets, 17-18 each. Ids "beyond:power_<key>", looks in tools/art/themed_looks/powers3_<set>.json.
# =====================================================================================================================
def wb_header(set_key, object_theme=None):
    base = json.load(open(os.path.join(ROOT, "tools", "art", "themed_looks", set_key + ".json"), encoding="utf-8"))
    h = {"_about": "Adventure powers batch 3 icons for %s (tools/powers_batch3_packs.py writes this file)." % base["region"],
         "region": base["region"], "prefix": base.get("prefix", "beyond:"), "style": base.get("style", "paint"),
         "theme": base["theme"], "object_theme": object_theme or base.get("object_theme", base["theme"])}
    return h


# ---------------------------------------------------------------- The Starfall (17)
sa = set_adder("beyond", "starfall", wb_header("starfall", "alien science-fantasy theme, crashed sky-ship metal, bioluminescent teal and violet glow"))
sa("skitter_plague", "Skitter Plague", "rare", "infest", ["lockdown", "swarm"],
   "Round Start: Infest a random enemy (it takes 1 each Round Start; when it dies, you summon a Skitterling).",
   [ab("round_start", [kw("random_enemy", "beyond:infest")])],
   "a cracked alien egg pod leaking glowing violet spores", synergy=kw_syn("beyond:infest"))
sa("hive_relay", "Hive Relay", "rare", "hive", ["swarm", "death"],
   "When you summon an ally that costs 2 or less, grant it Hive.",
   [ab("ally_summoned", [kw("event_unit", "beyond:hive")], [cmp(stat("cost"), "<=", 2)])],
   "a pulsing organic antenna dish grown from chitin", requires=[deck("beyond:hive", 2)])
sa("collapsing_star", "Collapsing Star", "rare", "crush", ["removal", "lockdown"],
   "Round Start: The strongest enemy loses 1 Power for good.",
   [ab("round_start", [perm("strongest_enemy", -1, 0)])],
   "a tiny dying star crushing in on itself inside a glass sphere", synergy=kw_syn("beyond:crush"))
sa("mutation_vats", "Mutation Vats", "rare", "mutagen", ["empower"],
   "Round Start: Your weakest ally mutates: it gains Tough, Quick Attack, Overwhelm, Lifesteal or Regeneration at random.",
   [ab("round_start", [op("choose_random", options=[[kw("weakest_ally", k)] for k in
                                                    ("tough", "quick_attack", "overwhelm", "lifesteal", "regeneration")])])],
   "a row of bubbling glass vats with something twisting inside", synergy=kw_syn("beyond:mutagen"))
sa("deep_space_beacon", "Deep-Space Beacon", "rare", "signal", ["landmarks", "empower"],
   "When an allied countdown ends, grant your allies +1|+1.",
   [ab("ally_countdown_completes", [perm("all_allies", 1, 1)])],
   "a glass spire beacon humming a beam of light into the stars", requires=[deck("landmark", 2)],
   synergy=kw_syn("beyond:signal"))
sa("starlit_ascent", "Starlit Ascent", "epic", "ascended", ["evasion", "empower"],
   "Round End: If your strongest ally has 6 or more Power, grant it Elusive and +0|+2.",
   [ab("round_end", [kw("strongest_ally", "elusive"), perm("strongest_ally", 0, 2)],
       [cmp(stat("power", "strongest_ally"), ">=", 6)])],
   "a column of starlight lifting a feather into the night sky", synergy=kw_syn("beyond:ascended", 1))
sa("hungry_void", "Hungry Void", "epic", "hunger", ["giants", "empower"],
   "Round End: Grant your strongest ally +1|+1 for each unspent mana.",
   [ab("round_end", [perm("strongest_ally", count("mana"), count("mana"))], [cmp(count("mana"), ">=", 1)])],
   "a swirling black maw drinking a stream of blue mana motes", synergy=kw_syn("beyond:hunger"))
sa("clone_bay", "Clone Bay", "epic", "clone", ["swarm"],
   "When the first card you play each round is a follower, summon an Ephemeral copy of it.",
   [ab("card_played", [op("summon_copy", ephemeral=True)],
       [card_type("unit"), not_({"type": "event_card_is_champion"}), cmp(counter("cards_played_round"), "==", 1)])],
   "a row of glass birthing pods with identical silhouettes inside", synergy=kw_syn("beyond:clone"))
sa("abductor_beam", "Abductor Beam", "epic", "abduct", ["thievery", "removal"],
   "When you summon a champion, it captures the weakest enemy until it leaves play.",
   [ab("ally_summoned", [op("capture", target="weakest_enemy", holder="event_unit")], [is_champ()])],
   "a cone of pale green light beaming down from a saucer-shaped hull", synergy=kw_syn("beyond:abduct"))
sa("specimen_jars", "Specimen Jars", "rare", "study", ["engine", "thievery"],
   "When you summon a champion, create a copy of the strongest enemy in hand.",
   [ab("ally_summoned", [op("create_copy", target="strongest_enemy")], [is_champ()])],
   "glass specimen jars with tiny warriors floating in teal fluid", synergy=kw_syn("beyond:study"))
sa("crater_glass_shards", "Crater-Glass Shards", "common", "starfall", ["removal"],
   "When an ally strikes the enemy Nexus, deal 1 to the weakest enemy.",
   [ab("ally_strikes_nexus", [dmg("weakest_enemy", 1)])],
   "jagged shards of green crater glass humming with starlight")
sa("pilots_harness", "Pilot's Harness", "common", "starfall", ["evasion"],
   "When you summon an ally with Elusive, grant it +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1)], [has_kw("elusive")])],
   "a scorched alien pilot harness strung with glass charms")
sa("spore_bloom", "Spore Bloom", "common", "infest", ["lockdown"],
   "When an Infested enemy dies, grant your allies +1|+0 this round.",
   [ab("enemy_dies", [temp("all_allies", 1, 0)], [has_kw("beyond:infest")])],
   "a fungal flower opening to release a cloud of glowing spores", synergy=kw_syn("beyond:infest"))
sa("drone_swarm", "Drone Swarm", "rare", "hive", ["swarm"],
   "Round Start: If you have 3 or more allies, summon a Skitterling.",
   [ab("round_start", [summon("beyond:skitterling")], [cmp(count("allies"), ">=", 3)])],
   "a cloud of tiny chitin drones circling a hive spire", synergy=kw_syn("beyond:hive"))
sa("ark_signal", "Ark Signal", "epic", "signal", ["giants"],
   "When your champion levels up, summon an Ark Sentinel.",
   [ab("champion_levels_up", [summon("beyond:ark_sentinel")])],
   "a burning signal flare rising toward an ark-ship in the clouds")
sa("event_horizon", "Gravity Collapse", "legendary", "crush", ["removal", "lockdown"],
   "Round Start: Every enemy loses 1 Power for good.",
   [ab("round_start", [perm("all_enemies", -1, 0)])],
   "a black hole ringed with a blazing violet accretion disk")
sa("cloning_array", "Cloning Array", "legendary", "clone", ["swarm", "empower"],
   "When you play a follower, summon an Ephemeral copy of it.",
   [ab("card_played", [op("summon_copy", ephemeral=True)], [card_type("unit"), not_({"type": "event_card_is_champion"})])],
   "a vast chamber of cloning pods glowing teal, each holding the same shape")

# ---------------------------------------------------------------- The Moonward Isles (18)
ma = set_adder("beyond", "moonward", wb_header("moonward", "feudal moonlit island realm, lacquer, paper lanterns and cool moonlight"))
ma("iai_stance", "Iai Stance", "rare", "iai", ["bulwark", "removal"],
   "When you summon an ally with 3 or more Health, grant it Iai (when it blocks, it deals 2 to the attacker first).",
   [ab("ally_summoned", [kw("event_unit", "beyond:iai")], [cmp(stat("health"), ">=", 3)])],
   "a katana half drawn from a black lacquer scabbard, moonlight on the blade", synergy=kw_syn("beyond:iai"))
ma("falling_petals", "Petal Drift", "common", "blossom", ["death"],
   "When you summon an ally that costs 2 or less, grant it Blossom.",
   [ab("ally_summoned", [kw("event_unit", "beyond:blossom")], [cmp(stat("cost"), "<=", 2)])],
   "a branch of pale cherry blossom shedding glowing petals", synergy=kw_syn("beyond:blossom"))
ma("dueling_ground", "Dueling Ground", "rare", "duel", ["removal", "assault"],
   "When you summon an ally with 4 or more Power, grant it Duel.",
   [ab("ally_summoned", [kw("event_unit", "beyond:duel")], [cmp(stat("power"), ">=", 4)])],
   "a ring of white sand raked in circles around two crossed swords", synergy=kw_syn("beyond:duel"))
ma("ink_spirit", "Ink Spirit", "rare", "inked", ["spells", "empower"],
   "When you cast a spell, grant your weakest ally Inked.",
   [ab("spell_cast", [kw("weakest_ally", "beyond:inked")])],
   "a calligraphy brush painting a stroke that comes alive as a spirit", synergy=kw_syn("beyond:inked"))
ma("war_drums_of_dawn", "War Drums of Dawn", "rare", "drumbeat", ["assault", "empower"],
   "Each time an ally gains Drumbeat, it gains 1 more. Round Start: Give your strongest ally 1 Drumbeat.",
   [ab("game_start", [rule("beyond:drumbeat", "stacks", 1)]), ab("round_start", [stacks("strongest_ally", "beyond:drumbeat", 1)])],
   "a great taiko drum under a red sunrise", synergy=kw_syn("beyond:drumbeat"))
ma("foxfire_lanterns", "Foxfire Lanterns", "epic", "foxfire", ["removal", "lockdown"],
   "Each time an enemy gains Foxfire, it gains 1 more. Round Start: Give the strongest enemy 1 Foxfire.",
   [ab("game_start", [rule("beyond:foxfire", "stacks", 1, "enemies")]),
    ab("round_start", [stacks("strongest_enemy", "beyond:foxfire", 1)])],
   "paper lanterns burning with ghostly blue fox flames", synergy=kw_syn("beyond:foxfire"))
ma("tea_garden_calm", "Tea Garden Calm", "rare", "serenity", ["bulwark", "healing"],
   "When you summon an ally with more Health than Power, grant it Serenity.",
   [ab("ally_summoned", [kw("event_unit", "beyond:serenity")], [cmp(stat("health"), ">", stat("power"))])],
   "a steaming tea bowl on a stone in a quiet moss garden", synergy=kw_syn("beyond:serenity"))
ma("bonsai_shears", "Pruning Knife", "common", "prune", ["empower"],
   "Round Start: Deal 1 to your weakest ally, then grant it +1|+2.",
   [ab("round_start", [dmg("weakest_ally", 1), perm("weakest_ally", 1, 2)])],
   "a pair of fine bonsai shears beside a tiny twisted pine", synergy=kw_syn("beyond:prune"))
ma("shinobi_smoke", "Shinobi Smoke", "rare", "ambush", ["evasion", "removal"],
   "When you summon an ally with Elusive, deal 1 to the weakest enemy.",
   [ab("ally_summoned", [dmg("weakest_enemy", 1)], [has_kw("elusive")])],
   "a smoke bomb bursting into a cloud with shuriken spinning out", synergy=kw_syn("beyond:ambush"))
ma("mountain_gust", "Mountain Gust", "epic", "gust", ["lockdown", "evasion"],
   "Round Start: Return the weakest enemy follower to its owner's hand.",
   [ab("round_start", [op("recall", target="weakest_enemy_follower")])],
   "a swirl of wind carrying pine needles and a torn banner", synergy=kw_syn("beyond:gust"))
ma("moonlit_vow", "Moonlit Vow", "common", "moonward", ["bulwark"],
   "When an ally blocks, grant it +0|+2 this round.",
   [ab("ally_blocks", [temp("event_unit", 0, 2)])],
   "a full moon reflected in a still pond beside a kneeling sword")
ma("cherry_rain", "Cherry Rain", "rare", "blossom", ["death", "removal"],
   "When an ally with Blossom dies, deal 1 to the weakest enemy too.",
   [ab("ally_dies", [dmg("weakest_enemy", 1)], [has_kw("beyond:blossom")])],
   "a storm of cherry petals falling like sharp pink rain", synergy=kw_syn("beyond:blossom"))
ma("brush_and_blade", "Brush and Blade", "rare", "inked", ["spells"],
   "When you cast a spell, grant your Inked allies +0|+1.",
   [ab("spell_cast", [perm("all_allies", 0, 1, with_keyword="beyond:inked")])],
   "a calligraphy brush and a short blade crossed on a scroll", requires=[deck("beyond:inked", 2)])
ma("shrine_of_foxes", "Shrine of Foxes", "rare", "foxfire", ["removal"],
   "When an enemy with Foxfire dies, deal 2 to the enemy Nexus.",
   [ab("enemy_dies", [dmg("enemy_nexus", 2)], [has_kw("beyond:foxfire")])],
   "a small red fox shrine with two stone foxes holding blue flames", requires=[deck("beyond:foxfire", 1)])
ma("ronin_road", "Ronin Road", "epic", "duel", ["assault"],
   "When an ally wins a duel, grant it +2|+1.",
   [ab("ally_wins_duel", [perm("event_unit", 2, 1)])],
   "a lone straw hat on a mountain road under a full moon", requires=[deck("beyond:duel", 1)])
ma("thousand_cranes", "Thousand Cranes", "epic", "moonward", ["healing", "empower"],
   "Round End: If you didn't attack this round, heal your Nexus 3 and grant your allies +0|+1.",
   [ab("round_end", [heal("own_nexus", 3), perm("all_allies", 0, 1)], [cmp(counter("attacks_round"), "==", 0)])],
   "a string of a thousand folded paper cranes glowing softly")
ma("eternal_blossom", "Eternal Blossom", "legendary", "blossom", ["death", "removal"],
   "When an ally dies, deal 2 to the enemy Nexus and 1 to all enemies.",
   [ab("ally_dies", [dmg("enemy_nexus", 2), dmg("all_enemies", 1)])],
   "a cherry tree in full bloom under the moon, petals falling forever")
ma("blade_saint", "Blade Saint", "legendary", "duel", ["assault", "removal"],
   "When an ally attacks, it duels the weakest enemy first.",
   [ab("ally_attacks", [op("duel", target="weakest_enemy", fighter="event_unit")])],
   "a sacred katana floating above a shrine, wrapped in prayer ropes")

# ---------------------------------------------------------------- Hikari Academy (18)
ha = set_adder("beyond", "hikari", wb_header("hikari"))
ha("seal_of_victory", "Seal of Victory", "rare", "seal", ["engine", "removal"],
   "When you summon a champion, grant it Seal (when it kills a unit, create a copy of that unit in hand).",
   [ab("ally_summoned", [kw("event_unit", "beyond:seal")], [is_champ()])],
   "a glowing paper seal talisman stamped with a red school crest", synergy=kw_syn("beyond:seal"))
ha("rewind_watch", "Rewind Watch", "epic", "rewind", ["death", "engine"],
   "When you summon a follower that costs 3 or more, grant it Rewind.",
   [ab("ally_summoned", [kw("event_unit", "beyond:rewind")], [cmp(stat("cost"), ">=", 3), not_(is_champ())])],
   "a pocket watch with hands spinning backwards in a swirl of light", synergy=kw_syn("beyond:rewind"))
ha("student_council", "Student Council", "rare", "council", ["swarm", "empower"],
   "When you summon an ally that costs 2 or less, grant it Council.",
   [ab("ally_summoned", [kw("event_unit", "beyond:council")], [cmp(stat("cost"), "<=", 2)])],
   "a gold council armband on a navy school blazer", synergy=kw_syn("beyond:council"))
ha("detention_slip", "Tardy Notice", "rare", "detention", ["lockdown"],
   "Round End: Give the strongest enemy Detention (it is Stunned next Round Start).",
   [ab("round_end", [kw("strongest_enemy", "beyond:detention")])],
   "a pink detention slip pinned to a desk with a red pencil", synergy=kw_syn("beyond:detention"))
ha("promotion_exam", "Promotion Exam", "rare", "promote", ["assault", "evasion"],
   "When you summon an ally with Elusive, grant it Promote.",
   [ab("ally_summoned", [kw("event_unit", "beyond:promote")], [has_kw("elusive")])],
   "an exam paper with a glowing gold star at the top", synergy=kw_syn("beyond:promote"))
ha("mecha_hangar", "Hangar Bay Pass", "rare", "pilot", ["equipment"],
   "When you equip an ally, grant it +1|+1.",
   [ab("ally_equipped", [perm("event_unit", 1, 1)])],
   "a mecha frame helmet with glowing visor in a school hangar", requires=[deck("equipment", 2)],
   synergy=kw_syn("beyond:pilot"))
ha("tempo_metronome", "Tempo Metronome", "rare", "tempo", ["engine", "empower"],
   "When you play your third card in a round, grant your allies +1|+1 this round.",
   [ab("card_played", [temp("all_allies", 1, 1)], [cmp(counter("cards_played_round"), "==", 3)])],
   "a neon metronome ticking with bright musical notes", synergy=kw_syn("beyond:momentum"))
ha("psi_headband", "Psi Headband", "rare", "psi", ["lockdown", "removal"],
   "Round Start: The strongest enemy gets -2|-0 this round.",
   [ab("round_start", [temp("strongest_enemy", -2, 0)])],
   "a white headband with a glowing violet psychic gem", synergy=kw_syn("beyond:psi"))
ha("bonded_charm", "Bonded Charm", "common", "bonded", ["empower"],
   "When you summon a follower while you have a champion on the board, grant both +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1), perm("ally_champions", 1, 1)],
       [not_(is_champ()), {"type": "champion_on_board"}])],
   "two matching friendship charms on red strings", synergy=kw_syn("beyond:bonded"))
ha("kindled_spirit", "Kindled Spirit", "rare", "kindle", ["giants", "empower"],
   "Round Start: If your strongest ally has 5 or more Power, grant it +2|+2 this round.",
   [ab("round_start", [temp("strongest_ally", 2, 2)], [cmp(stat("power", "strongest_ally"), ">=", 5)])],
   "a spirit flame blazing in the shape of a giant over a schoolyard", synergy=kw_syn("beyond:kindle"))
ha("study_group", "Cram Session", "common", "hikari", ["engine"],
   "When you play your third card in a round, draw 1. Once per round.",
   [ab("card_played", [draw(1)], [cmp(counter("cards_played_round"), "==", 3)], once_round())],
   "a stack of textbooks and highlighters on a sunset classroom desk")
ha("lunch_break", "Lunch Break", "common", "hikari", ["healing"],
   "Round Start: Heal your weakest ally 2 and your Nexus 1.",
   [ab("round_start", [heal("weakest_ally", 2), heal("own_nexus", 1)])],
   "a lacquered bento box with rice and a glowing onigiri")
ha("rooftop_rivals", "Rooftop Rivals", "rare", "hikari", ["assault"],
   "When an ally attacks alone, grant it +3|+0 this round.",
   [ab("ally_attacks", [temp("event_unit", 3, 0)], [cmp(count("attackers"), "==", 1)])],
   "a school rooftop at sunset with a chain-link fence and a lone shoe")
ha("time_loop", "Time Loop", "epic", "rewind", ["death"],
   "When an ally with Rewind dies, grant your allies +1|+0 this round.",
   [ab("ally_dies", [temp("all_allies", 1, 0)], [has_kw("beyond:rewind")])],
   "an hourglass wrapped in a looping ribbon of light", requires=[deck("beyond:rewind", 1)])
ha("council_seal", "Council Seal", "epic", "council", ["swarm"],
   "When you summon a Council ally, grant it +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1)], [has_kw("beyond:council")])],
   "an official wax seal with the academy crest stamped in gold", requires=[deck("beyond:council", 2)])
ha("transfer_student", "New Face in Class", "rare", "hikari", ["engine"],
   "When you summon a champion, Conjure a unit that costs 3 or less.",
   [ab("ally_summoned", [op("conjure", card_type="unit", max_cost=3)], [is_champ()])],
   "a new student's name tag and a single cherry petal on a desk")
ha("final_form_festival", "Final Form Festival", "legendary", "champion", ["empower", "engine"],
   "When your champion levels up, grant all allies +2|+2 and Barrier this round.",
   [ab("champion_levels_up", [perm("all_allies", 2, 2), kw("all_allies", "barrier", "round")])],
   "fireworks over a school festival with a giant glowing silhouette on stage")
ha("rewound_clock", "Rewound Clock", "legendary", "rewind", ["death", "engine"],
   "When you summon an ally, grant it Rewind and +1|+1.",
   [ab("ally_summoned", [kw("event_unit", "beyond:rewind"), perm("event_unit", 1, 1)])],
   "a great clock tower with its hands spinning backwards in golden light")

# ---------------------------------------------------------------- The Ashfall Frontier (17)
aa = set_adder("beyond", "ashfall", wb_header("ashfall"))
aa("prospectors_pan", "Prospector's Pan", "rare", "prospect", ["giants", "engine"],
   "When you summon a champion, grant it Prospect (it digs up a Gold Nugget each Round Start).",
   [ab("ally_summoned", [kw("event_unit", "beyond:prospect")], [is_champ()])],
   "a gold pan full of ash with glittering nuggets", synergy=kw_syn("beyond:prospect"))
aa("cattle_drive", "Herd Thunder", "rare", "stampede", ["assault", "swarm"],
   "When you summon an ally with 3 or more Power, grant it Stampede.",
   [ab("ally_summoned", [kw("event_unit", "beyond:stampede")], [cmp(stat("power"), ">=", 3)])],
   "a branded cow skull over crossed lassos", synergy=kw_syn("beyond:stampede"))
aa("iron_rails", "Iron Rails", "rare", "rails", ["giants"],
   "When you summon a champion, grant it Rails (each Round Start your costliest card costs 1 less).",
   [ab("ally_summoned", [kw("event_unit", "beyond:rails")], [is_champ()])],
   "a railroad spike and section of track glowing with ember light", synergy=kw_syn("beyond:rails"))
aa("bandolier", "Cartridge Belt", "rare", "rounds", ["removal", "assault"],
   "Each time an ally gains Rounds, it gains 1 more. Round Start: Give your strongest ally 1 Rounds.",
   [ab("game_start", [rule("beyond:rounds", "stacks", 1)]), ab("round_start", [stacks("strongest_ally", "beyond:rounds", 1)])],
   "a leather bandolier of brass cartridges glowing hot", synergy=kw_syn("beyond:rounds"))
aa("rattlesnake_oil", "Rattlesnake Oil", "epic", "venom", ["removal", "lockdown"],
   "Each time an enemy gains Venom, it gains 1 more. Round Start: Give the strongest enemy 1 Venom.",
   [ab("game_start", [rule("beyond:venom", "stacks", 1, "enemies")]),
    ab("round_start", [stacks("strongest_enemy", "beyond:venom", 1)])],
   "a green glass bottle of snake oil with a rattlesnake coiled around it", synergy=kw_syn("beyond:venom"))
aa("wanted_posters", "Wanted Posters", "rare", "bounty", ["removal", "engine"],
   "Round Start: Post a Bounty on the strongest enemy (when it dies, you draw 1).",
   [ab("round_start", [kw("strongest_enemy", "beyond:bounty")])],
   "a wanted poster nailed to a post, a bullet hole through the face", synergy=kw_syn("beyond:bounty"))
aa("powder_keg", "Powder Keg", "rare", "fuse", ["removal", "death"],
   "When you summon an ally that costs 1, give it 2 Fuse (it explodes when the last one burns).",
   [ab("ally_summoned", [stacks("event_unit", "beyond:fuse", 2)], [cmp(stat("cost"), "==", 1)])],
   "a powder keg with a lit fuse sputtering sparks", synergy=kw_syn("beyond:fuse"))
aa("quick_hands", "Quick Hands", "common", "quickdraw", ["removal"],
   "When you summon an ally with Quick Attack, deal 1 to the weakest enemy.",
   [ab("ally_summoned", [dmg("weakest_enemy", 1)], [has_kw("quick_attack")])],
   "a revolver spinning out of a holster in a blur", synergy=kw_syn("beyond:quickdraw"))
aa("lockup_keys", "Lockup Keys", "epic", "lockup", ["thievery", "lockdown"],
   "When you summon an ally with 5 or more Health, it captures the weakest enemy until it leaves play.",
   [ab("ally_summoned", [op("capture", target="weakest_enemy", holder="event_unit")], [cmp(stat("health"), ">=", 5)])],
   "a ring of iron jail keys on a sheriff's star", synergy=kw_syn("beyond:lockup"))
aa("tonic_wagon", "Tonic Wagon", "common", "brew", ["engine", "healing"],
   "Round Start: Create a Fleeting Sweet Tonic in hand.",
   [ab("round_start", [create("beyond:sweet_tonic", fleeting=True)])],
   "a painted medicine wagon with bottles of glowing tonic", synergy=kw_syn("beyond:brew"))
aa("gold_rush", "Gold Rush", "rare", "prospect", ["giants", "engine"],
   "Round Start: Create a Fleeting Gold Nugget in hand.",
   [ab("round_start", [create("beyond:gold_nugget", fleeting=True)])],
   "a mine cart overflowing with gold nuggets under ash fall", requires=[deck("beyond:prospect", 1)])
aa("high_noon", "Noon Showdown", "rare", "ashfall", ["assault", "removal"],
   "Round Start: Deal 1 to the strongest enemy and grant your strongest ally +1|+0 this round.",
   [ab("round_start", [dmg("strongest_enemy", 1), temp("strongest_ally", 1, 0)])],
   "a pocket watch at noon dangling over a dusty main street")
aa("dust_devil", "Dust Devil", "common", "ashfall", ["evasion"],
   "When an ally strikes the enemy Nexus, grant it +1|+0.",
   [ab("ally_strikes_nexus", [perm("event_unit", 1, 0)])],
   "a whirling dust devil of ash and embers across the prairie")
aa("chain_reaction", "Chain Reaction", "epic", "fuse", ["removal"],
   "When an ally with Fuse dies, deal 2 to all enemies.",
   [ab("ally_dies", [dmg("all_enemies", 2)], [has_kw("beyond:fuse")])],
   "a row of glowing brass lanterns lighting one after another along a cord, sparks leaping between them", requires=[deck("beyond:fuse", 1)])
aa("snake_bite", "Fang Strike", "rare", "venom", ["removal"],
   "When an enemy with Venom dies, give a random enemy 1 Venom.",
   [ab("enemy_dies", [stacks("random_enemy", "beyond:venom", 1)], [has_kw("beyond:venom")])],
   "a rattlesnake fang dripping green venom on a rock", requires=[deck("beyond:venom", 1)])
aa("frontier_justice", "Frontier Justice", "legendary", "rounds", ["removal", "assault"],
   "When an ally attacks, give it 1 Rounds. Each time an ally gains Rounds, it gains 1 more.",
   [ab("game_start", [rule("beyond:rounds", "stacks", 1)]), ab("ally_attacks", [stacks("event_unit", "beyond:rounds", 1)])],
   "a pair of crossed six-shooters smoking over a sheriff's badge")
aa("mother_lode", "Vein of Plenty", "legendary", "prospect", ["giants", "engine"],
   "Round Start: Refill 1 mana, gain 1 spell mana and grant your champions +1|+1.",
   [ab("round_start", [op("refill_mana", amount=1), op("gain_spell_mana", amount=1), perm("ally_champions", 1, 1)])],
   "a cavern wall of solid gold glittering in lantern light")

# ---------------------------------------------------------------- The Gaslit Veil (18)
ga = set_adder("beyond", "gaslit", wb_header("gaslit"))
ga("inspectors_lens", "Inspector's Lens", "rare", "clue", ["engine", "evasion"],
   "When you summon an ally with Elusive, grant it Clue.",
   [ab("ally_summoned", [kw("event_unit", "beyond:clue")], [has_kw("elusive")])],
   "a brass magnifying lens over a bloodstained letter", synergy=kw_syn("beyond:clue"))
ga("moonstruck", "Moonstruck", "rare", "feral", ["bulwark", "empower"],
   "When you summon an ally with 3 or more Health, grant it Feral (when it survives damage, it gets +1|+1).",
   [ab("ally_summoned", [kw("event_unit", "beyond:feral")], [cmp(stat("health"), ">=", 3)])],
   "a torn silver locket under a full moon with claw marks", synergy=kw_syn("beyond:feral"))
ga("banshee_veil", "Banshee Veil", "rare", "wail", ["death", "removal"],
   "When you summon an ally that costs 2 or less, grant it Wail.",
   [ab("ally_summoned", [kw("event_unit", "beyond:wail")], [cmp(stat("cost"), "<=", 2)])],
   "a tattered lace veil drifting in a ghostly wind", synergy=kw_syn("beyond:wail"))
ga("carrion_crows", "Carrion Crows", "common", "carrion", ["death", "removal"],
   "Round Start: Grant your weakest ally Carrion.",
   [ab("round_start", [kw("weakest_ally", "beyond:carrion")])],
   "three crows perched on a crooked iron gravestone", synergy=kw_syn("beyond:carrion"))
ga("night_vigil", "Night Vigil", "rare", "vigil", ["bulwark"],
   "When an ally blocks, grant it Vigil.",
   [ab("ally_blocks", [kw("event_unit", "beyond:vigil")])],
   "a lantern burning in a cemetery window on a foggy night", synergy=kw_syn("beyond:vigil"))
ga("dollmakers_gift", "Dollmaker's Gift", "epic", "cursed", ["lockdown", "removal"],
   "Round Start: Curse the strongest enemy (it deals 1 to its own Nexus each Round Start).",
   [ab("round_start", [kw("strongest_enemy", "beyond:cursed")])],
   "a cracked porcelain doll with stitched lips in a gift box", synergy=kw_syn("beyond:gift"))
ga("sanctified_water", "Sanctified Water", "rare", "sanctify", ["lockdown"],
   "When you summon a champion, Silence the weakest enemy.",
   [ab("ally_summoned", [op("silence", target="weakest_enemy")], [is_champ()])],
   "a silver flask of holy water with a cross-shaped stopper", synergy=kw_syn("beyond:sanctify"))
ga("seance_table", "Seance Table", "epic", "seance", ["death"],
   "Round End: Revive your most recently dead ally as Ephemeral.",
   [ab("round_end", [op("revive", count=1, ephemeral=True)], [cmp(count("dead_allies"), ">=", 1)])],
   "a round seance table with a planchette and floating candles", synergy=kw_syn("beyond:seance"))
ga("spare_parts", "Stitched Spares", "rare", "salvage", ["death", "empower"],
   "When an ally dies, grant your strongest ally +1|+0.",
   [ab("ally_dies", [perm("strongest_ally", 1, 0)])],
   "a surgeon's tray of stitched limbs and brass bolts", synergy=kw_syn("beyond:salvage"))
ga("embrace_of_night", "Embrace of Night", "epic", "embrace", ["death", "thievery"],
   "When you summon a champion, grant it Embrace (enemy followers that die rise on your side).",
   [ab("ally_summoned", [kw("event_unit", "beyond:embrace")], [is_champ()])],
   "a black velvet cape spread like wings over a crypt", synergy=kw_syn("beyond:embrace"))
ga("gaslamp_alley", "Gaslamp Alley", "common", "gaslit", ["evasion"],
   "Round Start: Grant your weakest ally Elusive this round.",
   [ab("round_start", [kw("weakest_ally", "elusive", "round")])],
   "a flickering green gas lamp in a fog-choked alley")
ga("case_file", "Case File", "rare", "clue", ["engine"],
   "When an ally with Clue strikes the enemy Nexus, draw 1. Once per round.",
   [ab("ally_strikes_nexus", [draw(1)], [has_kw("beyond:clue")], once_round())],
   "a case file stamped CLOSED with photographs pinned to it", requires=[deck("beyond:clue", 2)])
ga("howling_moon", "Howling Moon", "epic", "feral", ["bulwark", "assault"],
   "When an ally with Feral survives damage, grant it +1|+0 more.",
   [ab("ally_survives_damage", [perm("event_unit", 1, 0)], [has_kw("beyond:feral")])],
   "a blood-red full moon over a moor with a wolf silhouette", requires=[deck("beyond:feral", 2)])
ga("mourning_bells", "Mourning Bells", "rare", "wail", ["death", "removal"],
   "When an ally with Wail dies, deal 1 to the enemy Nexus.",
   [ab("ally_dies", [dmg("enemy_nexus", 1)], [has_kw("beyond:wail")])],
   "a cracked church bell tolling over a fogged graveyard", requires=[deck("beyond:wail", 2)])
ga("vampires_kiss", "Vampire's Kiss", "rare", "gaslit", ["healing"],
   "When you summon an ally with 3 or more Power, grant it Lifesteal.",
   [ab("ally_summoned", [kw("event_unit", "lifesteal")], [cmp(stat("power"), ">=", 3)])],
   "a crystal goblet of dark red wine with two fang marks on the rim")
ga("haunted_manor", "Haunted Manor", "common", "gaslit", ["death"],
   "When an ally dies, heal your Nexus 1.",
   [ab("ally_dies", [heal("own_nexus", 1)])],
   "a crooked manor house on a hill with one lit window")
ga("danse_macabre", "Danse Macabre", "legendary", "seance", ["death", "swarm"],
   "Round End: Revive your 2 most recently dead allies as Ephemeral. They stay in your graveyard, so they can return again.",
   [ab("round_end", [op("revive", count=2, ephemeral=True, keep=True)])],
   "skeletons dancing in a ring around a gas lamp in a graveyard")
ga("doll_house", "Doll House", "legendary", "cursed", ["lockdown", "removal"],
   "Round Start: Curse every enemy (each deals 1 to its own Nexus each Round Start).",
   [ab("round_start", [kw("all_enemies", "beyond:cursed")])],
   "a towering Victorian doll house with a doll in every window")

# ---------------------------------------------------------------- The Gilded Necropolis (17)
na = set_adder("beyond", "necropolis", wb_header("necropolis"))
na("canopic_rite", "Canopic Rite", "rare", "canopic", ["death", "empower"],
   "When you summon a follower that costs 3 or more, grant it Canopic (when it dies, create a Canopic Jar).",
   [ab("ally_summoned", [kw("event_unit", "beyond:canopic")], [cmp(stat("cost"), ">=", 3), not_(is_champ())])],
   "four carved canopic jars with animal-headed lids", synergy=kw_syn("beyond:canopic"))
na("colossus_monument", "Colossus Monument", "rare", "monument", ["empower"],
   "When you summon a champion, grant it Monument (each Round Start your strongest other ally gets +1|+1).",
   [ab("ally_summoned", [kw("event_unit", "beyond:monument")], [is_champ()])],
   "a sandstone colossus with a gold-capped crown", synergy=kw_syn("beyond:monument"))
na("solar_disc", "Solar Disc", "rare", "solar", ["spells"],
   "When you summon an ally that costs 4 or more, grant it Solar (it gives 1 spell mana each Round Start).",
   [ab("ally_summoned", [kw("event_unit", "beyond:solar")], [cmp(stat("cost"), ">=", 4)])],
   "a golden sun disc held between carved falcon wings", synergy=kw_syn("beyond:solar"))
na("sands_of_time", "Sands of Time", "rare", "sandglass", ["removal"],
   "Each time an ally gains Sandglass, it gains 1 more. Round Start: Give your strongest ally 1 Sandglass.",
   [ab("game_start", [rule("beyond:sandglass", "stacks", 1)]), ab("round_start", [stacks("strongest_ally", "beyond:sandglass", 1)])],
   "a tall gold and lapis hourglass pouring glowing sand", synergy=kw_syn("beyond:sandglass"))
na("lions_pounce", "Lion's Pounce", "common", "pounce", ["assault", "removal"],
   "When you summon an ally with 2 or less Health, grant it Pounce.",
   [ab("ally_summoned", [kw("event_unit", "beyond:pounce")], [cmp(stat("health"), "<=", 2)])],
   "a golden lioness statue mid-leap over a tomb door", synergy=kw_syn("beyond:pounce"))
na("burial_shroud", "Burial Shroud", "rare", "shroud", ["lockdown", "bulwark"],
   "Round Start: The strongest enemy gets -2|-0 this round.",
   [ab("round_start", [temp("strongest_enemy", -2, 0)])],
   "a linen burial shroud painted with hieroglyphs of a closed eye", synergy=kw_syn("beyond:shroud"))
na("embalmers_oil", "Embalmer's Oil", "epic", "embalm", ["death", "bulwark"],
   "When you summon an ally that costs 4 or more, grant it Deathless.",
   [ab("ally_summoned", [kw("event_unit", "deathless")], [cmp(stat("cost"), ">=", 4)])],
   "an alabaster jar of embalming oil with a lotus stopper", synergy=kw_syn("beyond:embalm"))
na("scarab_brood", "Scarab Brood", "rare", "rebirth", ["death", "swarm"],
   "When an ally that costs 1 dies, grant your allies +1|+0 this round.",
   [ab("ally_dies", [temp("all_allies", 1, 0)], [cmp({"event_cost": True}, "==", 1)])],
   "a cluster of golden scarab beetles rolling a sun ball", synergy=kw_syn("beyond:rebirth"))
na("tomb_tax", "Tomb Tax", "epic", "tithe", ["lockdown"],
   "Round Start: The costliest card in the enemy's hand costs 1 more.",
   [ab("round_start", [op("tax", cards="costliest_hand_card", amount=1)])],
   "a stack of gold tribute coins on a tomb altar with a ledger", synergy=kw_syn("beyond:tithe"))
na("sphinx_riddle", "Sphinx Riddle", "rare", "riddle", ["engine"],
   "When you summon a champion, Foresee 3.",
   [ab("ally_summoned", [op("foresee", amount=3)], [is_champ()])],
   "a stone sphinx head with glowing lapis eyes", synergy=kw_syn("beyond:riddle"))
na("lapis_scarab", "Lapis Scarab", "common", "necropolis", ["bulwark"],
   "When you summon an ally with Deathless, grant it +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1)], [has_kw("deathless")])],
   "a lapis lazuli scarab amulet with spread golden wings")
na("eternal_jar", "Eternal Jar", "rare", "canopic", ["death", "empower"],
   "When an ally with Canopic dies, grant your strongest ally +1|+1.",
   [ab("ally_dies", [perm("strongest_ally", 1, 1)], [has_kw("beyond:canopic")])],
   "a canopic jar glowing gold from within, sealed with wax", requires=[deck("beyond:canopic", 2)])
na("sun_kings_due", "Sun King's Due", "rare", "solar", ["spells", "removal"],
   "When you cast a spell, deal 1 to the strongest enemy.",
   [ab("spell_cast", [dmg("strongest_enemy", 1)])],
   "a sunbeam striking through a golden ankh", requires=[deck("beyond:solar", 2)])
na("river_of_the_dead", "River of the Dead", "rare", "necropolis", ["death"],
   "When an ally dies, Foresee 1.",
   [ab("ally_dies", [op("foresee", amount=1)])],
   "a reed boat carrying a lantern down a dark underground river")
na("pharaohs_curse", "Pharaoh's Curse", "epic", "necropolis", ["lockdown", "removal"],
   "When an enemy dies, give a random enemy -1|-1 for good.",
   [ab("enemy_dies", [perm("random_enemy", -1, -1)])],
   "a golden death mask with a curse written in glowing glyphs")
na("eternal_dynasty", "Eternal Dynasty", "legendary", "embalm", ["death", "bulwark"],
   "When you summon an ally, grant it Deathless.",
   [ab("ally_summoned", [kw("event_unit", "deathless")])],
   "a throne of gold flanked by mummified kings standing guard")
na("sun_god_ascendant", "Sun God Ascendant", "legendary", "solar", ["spells", "giants"],
   "Round Start: Gain 2 spell mana and grant your strongest ally +2|+2.",
   [ab("round_start", [op("gain_spell_mana", amount=2), perm("strongest_ally", 2, 2)])],
   "a blazing sun disc rising over a pyramid capped in gold")


# =====================================================================================================================
# ASTRALAB PACKS (20 each), in the game only. Thomas's own pack keywords (Valor, Gestate, Spite...).
# =====================================================================================================================
def astra_header(key):
    base = json.load(open(os.path.join(ROOT, "tools", "art", "themed_looks", key + ".json"), encoding="utf-8"))
    return {"_about": "Adventure powers batch 3 icons for %s (tools/powers_batch3_packs.py writes this file)." % base["region"],
            "region": base["region"], "prefix": base["prefix"], "style": base.get("style", "paint"),
            "theme": base["theme"], "object_theme": base.get("object_theme", base["theme"])}


# ---------------------------------------------------------------- Order of the Eternal Light (20)
ea = set_adder("astra_elight", "astra_elight", astra_header("astra_elight"))
EL = "astra_elight:"
ea("oath_of_judgement", "Oath of Judgement", "rare", "judgement", ["assault"],
   "When you summon an ally with 3 or more Power, grant it Judgement (when it attacks, deal 1 to the enemy Nexus).",
   [ab("ally_summoned", [kw("event_unit", EL + "judgement_keyword")], [cmp(stat("power"), ">=", 3)])],
   "a golden gavel resting on a marble book of law", synergy=kw_syn(EL + "judgement_keyword"))
ea("blessing_of_dawn", "Blessing of Dawn", "rare", "blessed", ["healing"],
   "When you summon a champion, grant it Blessed (it heals itself 1 and your Nexus 1 each Round Start).",
   [ab("ally_summoned", [kw("event_unit", EL + "blessed_keyword")], [is_champ()])],
   "a halo of sunrise light over a marble altar", synergy=kw_syn(EL + "blessed_keyword"))
ea("crusaders_zeal", "Crusader's Zeal", "common", "conviction", ["assault", "empower"],
   "When you summon an ally that costs 2 or less, grant it Conviction.",
   [ab("ally_summoned", [kw("event_unit", EL + "conviction_keyword")], [cmp(stat("cost"), "<=", 2)])],
   "a white tabard with a golden sunburst and a raised sword", synergy=kw_syn(EL + "conviction_keyword"))
ea("aegis_doctrine", "Aegis Doctrine", "rare", "aegis", ["bulwark", "removal"],
   "When you summon an ally with Barrier, grant it Aegis.",
   [ab("ally_summoned", [kw("event_unit", EL + "aegis")], [has_kw("barrier")])],
   "a kite shield of white marble edged with gold", synergy=kw_syn(EL + "aegis"))
ea("valiant_hearts", "Valiant Hearts", "epic", "valor", ["assault", "bulwark"],
   "When you summon a champion, grant it Valor.",
   [ab("ally_summoned", [kw("event_unit", EL + "valor")], [is_champ()])],
   "a heart-shaped gold medal on a white ribbon, glowing", synergy=kw_syn(EL + "valor"))
ea("sacred_vows", "Sacred Vows", "rare", "vow", ["empower"],
   "When you summon an ally while you have 2 or fewer cards in hand, grant it Vow.",
   [ab("ally_summoned", [kw("event_unit", EL + "vow")], [cmp(count("hand"), "<=", 2)])],
   "two rings bound by a golden ribbon on a prayer book", synergy=kw_syn(EL + "vow"))
ea("radiant_font", "Radiant Font", "rare", "radiance", ["healing"],
   "Round Start: Heal your Nexus 2.",
   [ab("round_start", [heal("own_nexus", 2)])],
   "a marble font overflowing with liquid light", synergy=kw_syn(EL + "radiance"))
ea("anointing_oil", "Anointing Oil", "rare", "anoint", ["empower"],
   "Round Start: Grant the costliest unit in your hand +1|+1.",
   [ab("round_start", [op("buff_hand", cards="costliest_hand_unit", power=1, health=1)])],
   "a golden vial of anointing oil with a sun-shaped stopper", synergy=kw_syn(EL + "anoint"))
ea("chapel_bells", "Chapel Bells", "common", "elight", ["healing", "empower"],
   "When you heal your Nexus past full, grant your weakest ally +1|+1.",
   [ab("nexus_overheals", [perm("weakest_ally", 1, 1)])],
   "a bronze chapel bell ringing beams of light")
ea("shield_wall_of_light", "Shield Wall of Light", "rare", "elight", ["bulwark"],
   "When an ally's Barrier breaks, grant it +1|+1.",
   [ab("ally_barrier_breaks", [perm("event_unit", 1, 1)])],
   "a row of shining shields forming a wall of light")
ea("paladins_charge", "Paladin's Charge", "rare", "valor", ["assault"],
   "When an ally with Valor attacks, grant your other attacking allies +1|+0 this round.",
   [ab("ally_attacks", [temp("attacking_allies", 1, 0)], [has_kw(EL + "valor")])],
   "a paladin's lance with a sunburst pennant streaming", requires=[deck(EL + "valor", 1)])
ea("judgement_day", "Judgement Day", "epic", "judgement", ["assault", "removal"],
   "When an ally with Judgement strikes the enemy Nexus, deal 1 to the strongest enemy.",
   [ab("ally_strikes_nexus", [dmg("strongest_enemy", 1)], [has_kw(EL + "judgement_keyword")])],
   "a golden scale of justice with a flaming sword", requires=[deck(EL + "judgement_keyword", 2)])
ea("hymn_of_mercy", "Hymn of Mercy", "common", "elight", ["healing"],
   "When you heal an ally, heal your Nexus 1.",
   [ab("you_heal", [heal("own_nexus", 1)], [{"type": "event_unit_is_ally"}])],
   "an open hymnal with golden notes floating up")
ea("halo_ward", "Halo Ward", "rare", "elight", ["bulwark"],
   "Round Start: Grant your strongest ally Barrier this round.",
   [ab("round_start", [kw("strongest_ally", "barrier", "round")])],
   "a floating golden halo ringing a sword")
ea("order_of_the_dawn", "Order of the Dawn", "epic", "elight", ["empower", "healing"],
   "When you heal your Nexus past full, grant all allies +1|+0.",
   [ab("nexus_overheals", [perm("all_allies", 1, 0)])],
   "a cathedral window of the rising sun in gold and white glass")
ea("martyrs_light", "Martyr's Light", "rare", "elight", ["death", "healing"],
   "When an ally dies, heal your Nexus 2.",
   [ab("ally_dies", [heal("own_nexus", 2)])],
   "a candle flame rising out of a fallen helmet")
ea("templar_vigil", "Templar Vigil", "common", "elight", ["bulwark"],
   "When an ally blocks, grant it +1|+0 this round.",
   [ab("ally_blocks", [temp("event_unit", 1, 0)])],
   "a templar's helm resting on a sword in a chapel")
ea("eternal_light", "Eternal Light", "legendary", "elight", ["healing", "bulwark"],
   "Round Start: Heal your Nexus 3 and grant all allies Barrier this round.",
   [ab("round_start", [heal("own_nexus", 3), kw("all_allies", "barrier", "round")])],
   "a sun of white gold rising out of a marble cathedral")
ea("host_of_heaven", "Host of Heaven", "legendary", "valor", ["assault", "empower"],
   "When you summon an ally, grant it Valor and Judgement.",
   [ab("ally_summoned", [kw("event_unit", EL + "valor"), kw("event_unit", EL + "judgement_keyword")])],
   "a sky full of winged golden shields in formation")
ea("saints_radiance", "Saint's Radiance", "legendary", "radiance", ["healing", "removal"],
   "Round Start: Heal your Nexus 2. When you heal your Nexus past full, deal 2 to all enemies.",
   [ab("round_start", [heal("own_nexus", 2)]), ab("nexus_overheals", [dmg("all_enemies", 2)])],
   "a saint's reliquary bursting with blinding white light")

# ---------------------------------------------------------------- The Final Revelation (20)
ra = set_adder("astra_rev", "astra_rev", astra_header("astra_rev"))
RV = "astra_rev:"
ra("star_seed_garden", "Star Seed Garden", "rare", "gestate", ["giants", "swarm"],
   "Round Start: Create a Fleeting Star Seed in hand.",
   [ab("round_start", [create(RV + "star_seed", fleeting=True)])],
   "a cupped pair of golden hands holding a glowing star seed", synergy=kw_syn(RV + "gestate"))
ra("nursery_of_stars", "Nursery of Stars", "epic", "gestate", ["giants"],
   "Round Start: Grant the units in your hand +1|+0.",
   [ab("round_start", [op("buff_hand", cards="hand_units", power=1, health=0)])],
   "a nebula cradle with tiny stars sleeping inside", synergy=kw_syn(RV + "gestate"))
ra("ash_gaze", "Ashen Stare", "epic", "petrify", ["removal", "lockdown"],
   "When you summon a champion, turn the weakest enemy follower into an Ash Statue.",
   [ab("ally_summoned", [op("transform", target="weakest_enemy_follower", card=RV + "ash_statue")], [is_champ()])],
   "a stone eye cracked with glowing magenta light", synergy=kw_syn(RV + "petrify"))
ra("doomsday_clock", "Doomsday Clock", "rare", "doom", ["giants", "assault"],
   "When you summon an ally that costs 5 or more, grant it Doom.",
   [ab("ally_summoned", [kw("event_unit", RV + "doom")], [cmp(stat("cost"), ">=", 5)])],
   "a golden clock face with its hands at one minute to midnight", synergy=kw_syn(RV + "doom"))
ra("inverted_sky", "Inverted Sky", "rare", "invert", ["lockdown"],
   "Round Start: Invert the strongest enemy (swap its Power and Health), then deal 1 to the strongest enemy.",
   [ab("round_start", [op("swap_stats", target="strongest_enemy"), dmg("strongest_enemy", 1)])],
   "a sky turned upside down with stars falling upward", synergy=kw_syn(RV + "invert"))
ra("endless_vigil", "Undimmed Lantern", "common", "preservation", ["healing", "bulwark"],
   "When you summon a champion, grant it Preservation (it heals your Nexus 1 each Round Start).",
   [ab("ally_summoned", [kw("event_unit", RV + "rev_preservation")], [is_champ()])],
   "a golden lantern with an eternal flame inside a star", synergy=kw_syn(RV + "rev_preservation"))
ra("endurance_rite", "Endurance Rite", "rare", "endure", ["bulwark"],
   "When you summon an ally with 5 or more Health, grant it Endure and +0|+1.",
   [ab("ally_summoned", [kw("event_unit", RV + "endure"), perm("event_unit", 0, 1)], [cmp(stat("health"), ">=", 5)])],
   "a monolith of black stone untouched by a storm of dust", synergy=kw_syn(RV + "endure"))
ra("awakening_bell", "Awakening Bell", "rare", "awakening", ["giants"],
   "Round Start: The costliest unit in your hand costs 1 less.",
   [ab("round_start", [op("reduce_cost", cards="costliest_hand_unit", amount=1)])],
   "a great golden bell ringing waves of starlight", synergy=kw_syn(RV + "rev_awakening"))
ra("comet_trail", "Comet Trail", "common", "revelation", ["giants"],
   "When you summon an ally that costs 6 or more, grant it +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1)], [cmp(stat("cost"), ">=", 6)])],
   "a comet streaking across a magenta sky trailing gold dust")
ra("prophecy_scroll", "Prophecy Scroll", "rare", "revelation", ["engine"],
   "Round Start: Foresee 2.",
   [ab("round_start", [op("foresee", amount=2)])],
   "an unrolled golden scroll of prophecy glowing with stars")
ra("entropy_tide", "Entropy Tide", "epic", "revelation", ["removal", "lockdown"],
   "Round End: Every enemy gets -1|-0 for good.",
   [ab("round_end", [perm("all_enemies", -1, 0)])],
   "a tide of grey dust eating away at a ring of statues")
ra("cosmic_patience", "Cosmic Patience", "rare", "revelation", ["giants", "spells"],
   "Round Start: If you have 6 or more mana gems, gain 1 spell mana and grant your strongest ally +1|+1.",
   [ab("round_start", [op("gain_spell_mana", amount=1), perm("strongest_ally", 1, 1)], [cmp(count("gems"), ">=", 6)])],
   "an hourglass full of galaxies instead of sand")
ra("devotion_candles", "Devotion Candles", "common", "devotion", ["assault"],
   "When an ally attacks, grant it +0|+1 this round.",
   [ab("ally_attacks", [temp("event_unit", 0, 1)])],
   "a row of golden candles with magenta flames")
ra("statue_garden", "Statue Garden", "rare", "petrify", ["removal"],
   "When an enemy Ash Statue dies, draw 1. Once per round.",
   [ab("enemy_dies", [draw(1)], [card_is(RV + "ash_statue")], once_round())],
   "a garden of grey ash statues under a starry sky", requires=[deck(RV + "petrify", 1)])
ra("starfall_harvest", "Starfall Harvest", "rare", "gestate", ["swarm"],
   "When you summon an ally with Gestate, grant it +1|+1.",
   [ab("ally_summoned", [perm("event_unit", 1, 1)], [has_kw(RV + "gestate")])],
   "a basket of glowing fallen stars", requires=[deck(RV + "gestate", 2)])
ra("last_trumpet", "Last Trumpet", "epic", "revelation", ["assault", "giants"],
   "When you summon an ally that costs 8 or more, grant all allies +2|+2.",
   [ab("ally_summoned", [perm("all_allies", 2, 2)], [cmp(stat("cost"), ">=", 8)])],
   "a golden trumpet blasting a beam of light through clouds")
ra("revelation_eye", "Eye of Revelation", "rare", "revelation", ["lockdown"],
   "Round Start: Silence the strongest enemy follower.",
   [ab("round_start", [op("silence", target="strongest_enemy_follower")])],
   "a great golden eye opening in a galaxy")
ra("end_of_days", "End of Days", "legendary", "revelation", ["removal", "giants"],
   "Round End: Deal damage to all enemies equal to the round number, at most 5.",
   [ab("round_end", [dmg("all_enemies", {"min": [{"round": True}, 5]})])],
   "a burning sky raining golden stars on a dark world")
ra("medusas_court", "Court of Stone", "legendary", "petrify", ["removal", "lockdown"],
   "Round Start: Turn the strongest enemy follower into an Ash Statue.",
   [ab("round_start", [op("transform", target="strongest_enemy_follower", card=RV + "ash_statue")])],
   "a courtyard of grey statues frozen mid-scream")
ra("new_creation", "New Creation", "legendary", "gestate", ["giants", "empower"],
   "Round Start: Grant the units in your hand +2|+2.",
   [ab("round_start", [op("buff_hand", cards="hand_units", power=2, health=2)])],
   "a newborn star bursting out of a golden cosmic egg")

# ---------------------------------------------------------------- Reign of Torment (20)
ta = set_adder("astra_torment", "astra_torment", astra_header("astra_torment"))
TM = "astra_torment:"
ta("spiteful_ward", "Spiteful Ward", "rare", "spite", ["removal", "bulwark"],
   "When you summon a champion, grant it Spite (when your Nexus takes damage, deal 1 to the enemy Nexus).",
   [ab("ally_summoned", [kw("event_unit", TM + "spite")], [is_champ()])],
   "a black iron thorn crown dripping violet light", synergy=kw_syn(TM + "spite"))
ta("headsmans_writ", "Headsman's Writ", "epic", "execute", ["removal"],
   "When you summon a champion, grant it Execute (each Round End it kills every enemy with 1 Health or less).",
   [ab("ally_summoned", [kw("event_unit", TM + "execute")], [is_champ()])],
   "an executioner's axe resting on a block with a signed writ", synergy=kw_syn(TM + "execute"))
ta("puppet_strings", "Puppet Strings", "epic", "strings", ["thievery", "lockdown"],
   "Round Start: Take the weakest enemy follower until Round End. It fights for you.",
   [ab("round_start", [op("steal_unit", target="weakest_enemy_follower", until="round_end", mark=TM + "puppet")])],
   "silver marionette strings hanging from a black iron cross", synergy=kw_syn(TM + "strings"))
ta("despair_whisper", "Whispers of Despair", "rare", "despair", ["discard", "lockdown"],
   "When you summon a champion, your opponent discards a random card.",
   [ab("ally_summoned", [op("discard", amount=1, pick="random", side="enemy")], [is_champ()])],
   "a violet mist whispering out of a cracked black mirror", synergy=kw_syn(TM + "despair"))
ta("torment_crown", "Crown of Torment", "rare", "torment", ["removal"],
   "When your opponent draws a card, deal 1 to their Nexus.",
   [ab("enemy_draws", [dmg("enemy_nexus", 1)])],
   "a jagged black iron crown with violet gems", synergy=kw_syn(TM + "torment_keyword"))
ta("hex_ink", "Hex Ink", "rare", "hexcraft", ["removal", "engine"],
   "When a Hex you planted goes off, deal 1 to the strongest enemy.",
   [ab("hex_bursts", [dmg("strongest_enemy", 1)])],
   "a bottle of violet ink with hex sigils swirling inside", requires=[deck(TM + "hexcraft", 1)])
ta("gallows_bell", "Gallows Bell", "rare", "execute", ["removal"],
   "Round End: Kill each enemy with 1 Health or less.",
   [ab("round_end", [op("execute", amount=1)])],
   "a black bell hanging from a gallows over a foggy square", synergy=kw_syn(TM + "execute"))
ta("tyrants_tax", "Tyrant's Tax", "epic", "torment", ["lockdown"],
   "Round Start: A random card in the enemy's hand costs 1 more.",
   [ab("round_start", [op("tax", cards="random_hand_card", amount=1)])],
   "an iron tax chest with a crown-shaped lock")
ta("cruel_court", "Cruel Court", "common", "torment", ["removal"],
   "When an enemy dies, deal 1 to the enemy Nexus.",
   [ab("enemy_dies", [dmg("enemy_nexus", 1)])],
   "a black throne flanked by iron cages")
ta("dungeon_keys", "Dungeon Keys", "rare", "torment", ["thievery"],
   "When you steal a card or unit, deal 2 to the enemy Nexus.",
   [ab("you_steal", [dmg("enemy_nexus", 2)])],
   "a ring of rusted dungeon keys dripping with violet light", requires=[deck("steal_unit", 1)])
ta("iron_maiden", "Iron Maiden", "rare", "spite", ["bulwark", "removal"],
   "When an ally blocks, deal 1 to the strongest enemy.",
   [ab("ally_blocks", [dmg("strongest_enemy", 1)])],
   "an iron maiden cabinet with spikes glowing violet")
ta("tormentors_lash", "Tormentor's Lash", "common", "torment", ["removal"],
   "Round Start: Deal 1 to the weakest enemy.",
   [ab("round_start", [dmg("weakest_enemy", 1)])],
   "a black leather whip coiled around a spiked iron handle")
ta("bitter_memories", "Bitter Memories", "rare", "despair", ["discard"],
   "When your opponent discards a card, deal 1 to the enemy Nexus.",
   [ab("enemy_discards", [dmg("enemy_nexus", 1)])],
   "torn love letters burning in a violet flame")
ta("nightmare_feast", "Nightmare Feast", "epic", "torment", ["removal", "healing"],
   "When an enemy dies, heal your Nexus 1 and grant your strongest ally +1|+0.",
   [ab("enemy_dies", [heal("own_nexus", 1), perm("strongest_ally", 1, 0)])],
   "a black banquet table with violet candles and empty plates")
ta("vengeful_spirit", "Vengeful Spirit", "rare", "spite", ["removal"],
   "When your Nexus takes damage, deal 1 to the strongest enemy.",
   [ab("nexus_damaged", [dmg("strongest_enemy", 1)])],
   "a ghostly hand clutching a black dagger", synergy=kw_syn(TM + "spite"))
ta("oubliette", "Oubliette", "epic", "torment", ["lockdown"],
   "When you summon a champion, Stun the strongest enemy.",
   [ab("ally_summoned", [op("stun", target="strongest_enemy")], [is_champ()])],
   "a deep stone pit with an iron grate and chains")
ta("whispering_court", "Whispering Court", "common", "torment", ["engine"],
   "When your opponent plays a card, grant your weakest ally +1|+0.",
   [ab("enemy_plays", [perm("weakest_ally", 1, 0)])],
   "a throne room of hooded figures whispering behind masks")
ta("reign_of_terror", "Reign of Terror", "legendary", "torment", ["removal", "lockdown"],
   "When your opponent draws a card, deal 1 to their Nexus and 1 to a random enemy.",
   [ab("enemy_draws", [dmg("enemy_nexus", 1), dmg("random_enemy", 1)])],
   "a black iron crown floating over a burning kingdom")
ta("puppet_kings_grip", "Puppet King's Grip", "legendary", "strings", ["thievery", "lockdown"],
   "Round Start: Take the strongest enemy follower until Round End. It fights for you.",
   [ab("round_start", [op("steal_unit", target="strongest_enemy_follower", until="round_end", mark=TM + "puppet")])],
   "a giant hand of black iron pulling marionette strings over a battlefield")
ta("headsmans_reign", "Headsman's Reign", "legendary", "execute", ["removal"],
   "Round End: Kill each enemy with 3 Health or less.",
   [ab("round_end", [op("execute", amount=3)])],
   "a row of executioner's axes standing in a frozen courtyard")


def main():
    for pack, b in BATCHES.items():
        taken = existing_power_ids(b.out_path)
        clash = [p["id"] for p in b.powers if p["id"] in taken]
        assert not clash, clash
        n = b.write()
        by = {}
        for p in b.powers:
            by[p["rarity"]] = by.get(p["rarity"], 0) + 1
        print("%s: %d %s" % (pack, n, by))
    # Expansion 1 looks join the base batch's object looks.
    looks_path = os.path.join(ROOT, "tools", "art", "power_looks3.json")
    looks = json.load(open(looks_path, encoding="utf-8")) if os.path.exists(looks_path) else {}
    looks.update(BATCHES["expansion1"].looks)
    write_json("tools/art/power_looks3.json", dict(sorted(looks.items())))
    for key, (header, looks) in THEMED.items():
        d = dict(header)
        d["powers"] = dict(sorted(looks.items()))
        write_json("tools/art/themed_looks/powers3_%s.json" % key, d)
    print("total:", sum(len(b.powers) for b in BATCHES.values()))


if __name__ == "__main__":
    main()
