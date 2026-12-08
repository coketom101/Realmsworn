"""Twin rewrites (uniqueness step 3, 2026-12-08; Thomas: every relic, item, power and Mark as unique as possible).

tools/uniqueness_check.py (threshold 0.75 since this pass) found relics, items and adventure powers that read like
another relic, item, power, Mark or star. Each pair gets one side rewritten here, by id, guarded by the CURRENT text
(after tools/uniqueness_pass.py REWRITES and tools/power_rewrites.py, which run first): an entry is only changed while
its text is still that one, so a later hand edit is never overwritten.

Every rewrite keeps what the entry did and adds a twist of its own (`add`: abilities appended after the old ones), or
says the same thing a new way with more on top (`abilities`: the whole list). Never weaker (Thomas's rule), no new
once-a-round limits except on draws (tools/uncap_pass.py).

Champion Marks and signature relics are rewritten in their kits instead (tools/kits/twins.py), signature card items
and stars in tools/star_openers.py (SIG_RULES, FIXES).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from relic_designs.dsl import (A, RS, RE, dmg, heal, buff, rbuff, kw, rkw, stacks, draw, summon, smana,  # noqa: E402
                               forge, cost, hand_buff, stat, has_kw, is_champ)


def cmp(left, op, right):
    return {"type": "compare", "left": left, "op": op, "right": right}


ENEMY_UP = cmp({"count": "enemies"}, ">=", 1)
ALLY_UP = cmp({"count": "allies"}, ">=", 1)
EVENT_COST = {"event_cost": True}


def unit_cost(n):
    return cmp(stat("cost"), ">=", n)


def T(old, text, add=None, abilities=None):
    """A twin rewrite: the text it replaces (guard), the new text, and abilities to append (add) or the whole list."""
    w = {"old": old, "text": text, "fields": {}}
    if add is not None:
        w["add"] = list(add)
    if abilities is not None:
        w["fields"]["abilities"] = list(abilities)
    return w


TWIN_REWRITES = {
    # ---------------------------------------------------------------- relics
    "base:relic_cracked_sundial": T(
        "Round Start: Advance your landmarks 1.",
        "Round Start: Advance your landmarks 1. When a countdown of yours ends, grant your strongest ally +1|+1.",
        add=[A("ally_countdown_completes", buff("strongest_ally", 1, 1), c=ALLY_UP)]),
    "base:relic_crown_of_twin_echoes": T(
        "The first two spells you cast each round are cast again.",
        "The first two spells you cast each round are cast again. Round Start: Gain 1 spell mana.",
        add=[RS(smana(1))]),
    "base:relic_salvo_cartridge": T(
        "Round Start: Deal 1 to all enemies.",
        "Round Start: Fire a salvo: deal 1 to all enemies, then 1 more to the strongest.",
        add=[RS(dmg("strongest_enemy", 1), c=ENEMY_UP)]),
    "base:relic_bellows_heart": T(
        "Game Start: Each time an ally gains Ember, it gains 1 more.",
        "Game Start: Each time an ally gains Ember, it gains 1 more. Round Start: Give your weakest ally 1 Ember.",
        add=[RS(stacks("weakest_ally", "ember", 1), c=ALLY_UP)]),
    "base:relic_plague_bell": T(
        "Game Start: Corrupted enemies take 1 more damage each Round Start.",
        "Game Start: Corrupted enemies take 1 more damage each Round Start. When a Corrupted enemy dies, heal your Nexus 2.",
        add=[A("enemy_dies", heal("own_nexus", 2), c=has_kw("corrupted"))]),
    "astra_rev:relic_second_genesis": T(
        "When you play a unit, grant the units still in your hand +1|+1.",
        "When you play a unit, grant the units still in your hand +1|+1, or +2|+2 when it costs 6 or more.",
        add=[A("card_played", hand_buff("hand_units", 1, 1),
               c=[{"type": "event_card_type", "card_type": "unit"}, cmp(EVENT_COST, ">=", 6)])]),
    "astra_rev:relic_meditation_mat": T(
        "Round Start: Reduce the cost of the costliest unit in your hand by 1.",
        "Round Start: Breathe in: the costliest unit in your hand costs 1 less and gets +1|+1.",
        add=[RS(hand_buff("costliest_hand_unit", 1, 1))]),
    "expansion1:relic_fenlight_jar": T(
        "Round Start: Grant your weakest ally +0|+2.",
        "Round Start: The jar glows: your weakest ally gets +0|+2 and your strongest Regeneration.",
        add=[RS(kw("strongest_ally", "regeneration"), c=ALLY_UP)]),
    "beyond:relic_quarantine_seal": T(
        "Round End: Deal 1 to each enemy with Virus.",
        "Round End: Deal 1 to each enemy with Virus, then the sickness spreads: the strongest enemy catches Virus.",
        add=[RE(kw("strongest_enemy", "beyond:virus"), c=ENEMY_UP)]),
    "beyond:relic_bandolier": T(
        "When you summon an ally, give it 1 Rounds.",
        "When you summon an ally, load it up: 1 Rounds, or 2 if it costs 3 or more.",
        add=[A("ally_summoned", stacks("event_unit", "beyond:rounds", 1), c=cmp(stat("cost"), ">=", 3))]),
    "expansion1:relic_gordian_spindle": T(
        "When you play a Knot, grant all allies +1|+1 this round and deal 1 to all enemies.",
        "When you play a Knot, deal 1 to all enemies, then grant all allies +1|+1 this round and your weakest +1|+1 for good.",
        add=[A("knot_played", buff("weakest_ally", 1, 1), c=ALLY_UP)]),
    "base:relic_splitting_maul": T(
        "When you summon an ally that costs 4 or more, grant it Sunder 1.",
        "When you summon an ally that costs 4 or more, grant it Sunder 1, or Sunder 2 if it costs 7 or more.",
        add=[A("ally_summoned", stacks("event_unit", "sunder", 1), c=unit_cost(7))]),
    "base:relic_giants_girdle": T(
        "When you summon an ally that costs 6 or more, grant it Overwhelm and +2|+2.",
        "When you summon an ally that costs 6 or more, grant it Overwhelm and +2|+2. Its landing deals 2 to the strongest enemy.",
        add=[A("ally_summoned", dmg("strongest_enemy", 2), c=[unit_cost(6), ENEMY_UP])]),
    "expansion1:relic_crimson_reach_tithe": T(
        "When an ally survives damage, grant it +1|+0 and deal 1 to the enemy Nexus.",
        "When an ally survives damage, the Reach takes its tithe: it gets +1|+0, the enemy Nexus loses 1 and yours heals 1.",
        add=[A("ally_survives_damage", heal("own_nexus", 1))]),
    "beyond:relic_big_top_banner": T(
        "Round Start: If you have 4 or more allies, grant all allies +1|+0 this round.",
        "Round Start: With 4 or more allies the show begins: all allies get +1|+0 this round and your weakest +1|+1 for good.",
        add=[RS(buff("weakest_ally", 1, 1), c=cmp({"count": "allies"}, ">=", 4))]),
    "astra_rev:relic_entropy_engine": T(
        "Round End: Deal 1 to all enemies without Endure.",
        "Round End: Deal 1 to all enemies without Endure and 1 to the enemy Nexus.",
        add=[RE(dmg("enemy_nexus", 1))]),
    "astra_torment:relic_witchs_cauldron": T(
        "Round Start: Plant a Hex among the top 6 cards of your opponent's deck.",
        "Round Start: Plant a Hex among the top 6 cards of your opponent's deck. When a Hex bursts, heal your Nexus 1.",
        add=[A("hex_bursts", heal("own_nexus", 1))]),
    "astra_torment:relic_tormentors_quill": T(
        "When your opponent draws a card, deal 1 to their Nexus.",
        "When your opponent draws a card, deal 1 to their Nexus. When they draw past a full hand, deal 3 more.",
        add=[A("enemy_overdraws", dmg("enemy_nexus", 3))]),
    "base:relic_ghostlight_wick": T(
        "Game Start: Your Ephemeral allies have +2|+0. When an Ephemeral ally dies, deal 1 to the enemy Nexus.",
        "Game Start: Your Ephemeral allies have +2|+0. When one dies, the enemy Nexus loses 1 and yours heals 1.",
        add=[A("ally_dies", heal("own_nexus", 1), c=has_kw("ephemeral"))]),
    "base:relic_wardstone_pendant": T(
        "When you summon a champion, grant it SpellShield.",
        "When you summon a champion, grant it SpellShield and your other allies +0|+1.",
        add=[A("ally_summoned", buff("other_allies", 0, 1), c=is_champ())]),
    "base:relic_smiths_apron": T(
        "When you summon a champion, Forge it 1.",
        "When you summon a champion, Forge it 1 and your strongest other ally 1.",
        add=[A("ally_summoned", forge("strongest_other_ally", 1), c=[is_champ(), cmp({"count": "allies"}, ">=", 2)])]),
    "beyond:relic_railroad_spike": T(
        "Round Start: Reduce the cost of the costliest card in your hand by 1.",
        "Round Start: Lay a spike: the costliest card in your hand costs 1 less, and gain 1 spell mana.",
        add=[RS(smana(1))]),
    "base:relic_patient_ledger": T(
        "When you summon an ally that costs 5 or more, draw 1. Once a round.",
        "When you summon an ally that costs 5 or more, grant it +1|+1 and draw 1 (draw once a round).",
        add=[A("ally_summoned", buff("event_unit", 1, 1), c=unit_cost(5))]),
    "base:relic_recruiting_drum": T(
        "Round Start: Recruit a unit that costs 2 or less. Once per battle.",
        "Round Start: Grant your weakest ally +1|+0. Once a battle, the drum also recruits a unit that costs 2 or less.",
        add=[RS(buff("weakest_ally", 1, 0), c=ALLY_UP)]),
    "beyond:relic_rattler_fang": T(
        "Round Start: Give the strongest enemy 1 Venom.",
        "Round Start: The rattler bites twice: 1 Venom to the strongest enemy and 1 to the weakest.",
        add=[RS(stacks("weakest_enemy", "beyond:venom", 1), c=ENEMY_UP)]),
    "base:relic_scavengers_sack": T(
        "When an enemy dies, grant your weakest ally +2|+2.",
        "When an enemy dies, grant your weakest ally +2|+2 and heal your Nexus 1.",
        add=[A("enemy_dies", heal("own_nexus", 1))]),
    "base:relic_titans_cradle": T(
        "When you summon an ally, grant it +2|+2.",
        "When you summon an ally, grant it +2|+2, or +3|+3 if it costs 6 or more.",
        add=[A("ally_summoned", buff("event_unit", 1, 1), c=unit_cost(6))]),
    "beyond:relic_sealing_tags": T(
        "When an ally kills a unit, grant it Seal.",
        "When an ally kills a unit, grant it Seal. Round Start: Your allies with Seal get +0|+1.",
        add=[RS(buff("all_allies", 0, 1, with_keyword="beyond:seal"))]),
    "beyond:relic_lucky_drake_coin": T(
        "Game Start: Create a Hoard Coin in hand.",
        "Game Start: Create a Hoard Coin in hand. When you play a Hoard Coin, grant your strongest ally +1|+1.",
        add=[A("card_played", buff("strongest_ally", 1, 1), c=[{"type": "event_card_is", "card": "beyond:hoard_coin"},
                                                              ALLY_UP])]),
    "expansion1:relic_honing_oil": T(
        "When an item on an ally is Honed, grant that ally +1|+0.",
        "When an item on an ally is Honed, grant that ally +1|+0 and heal it 2.",
        add=[A("ally_honed", heal("event_unit", 2))]),
    # ---------------------------------------------------------------- card items
    "beyond:item_brass_wind_up_key": T(
        "When summoned: Turn the weakest enemy with 1 or less Power into a Wind-up Toy.",
        "When summoned: Wind the key: the weakest enemy gets -1|-0, then becomes a Wind-up Toy if it has 1 or less Power.",
        abilities=[A("on_summon", buff("weakest_enemy", -1, 0), c=ENEMY_UP),
                   A("on_summon",
                     {"op": "add_counter", "counter": "toys", "amount": 1,
                      "conditions": [cmp(stat("power", "weakest_enemy"), "<=", 1), ENEMY_UP]},
                     {"op": "transform", "target": "weakest_enemy", "card": "beyond:windup_toy", "max_power": 1})]),
    "astra_elight:item_chrism_vial": T(
        "When summoned: Grant the costliest unit in your hand +2|+2 and add 1 Anoint.",
        "When summoned: Grant the units in your hand +1|+0 and the costliest one +2|+2 more. Add 1 Anoint.",
        add=[A("on_summon", hand_buff("hand_units", 1, 0))]),
    "base:item_grand_orrery": T(
        "Round Start: Reduce the cost of the spells in your hand by 1.",
        "Round Start: Reduce the cost of the spells in your hand by 1. When summoned: Gain 2 spell mana.",
        add=[A("on_summon", smana(2))]),
    "base:item_ink_stain": T(
        "When summoned: The enemy discards the top card of their deck.",
        "When summoned: The enemy discards the top card of their deck and I get +1|+1.",
        add=[A("on_summon", buff("self", 1, 1))]),
    "base:item_inkblot_quill": T(
        "When summoned: The enemy discards the top 2 cards of their deck.",
        "When summoned: Ink spills: the enemy discards the top 2 cards of their deck and I get +2|+0.",
        add=[A("on_summon", buff("self", 2, 0))]),
    "base:item_false_bottom": T(
        "When summoned: Filch 1 from the enemy hand.",
        "When summoned: Filch 1 from the enemy hand and I get +1|+1.",
        add=[A("on_summon", buff("self", 1, 1))]),
    "base:item_bulwark_plate": T(
        "+0|+2, Tough. When I block: Grant me +2|+0 this round.",
        "+0|+2, Tough. When I block: Grant me +2|+0 this round and heal me 3.",
        add=[A("on_block", heal("self", 3))]),
    "base:item_heros_mantle": T(
        "When summoned: Draw 1.",
        "When summoned: Draw 1 and grant your other allies +0|+1.",
        add=[A("on_summon", buff("other_allies", 0, 1))]),
    # ---------------------------------------------------------------- adventure powers
    "base:power_illuminated_codex": T(
        "When you cast a spell, grant all allies +1|+0 this round. (Needs Wet Ink.)",
        "When you cast a spell, grant all allies +1|+0 this round and your weakest ally +0|+1. (Needs Wet Ink.)",
        add=[A("spell_cast", buff("weakest_ally", 0, 1), c=ALLY_UP)]),
    "beyond:power_hungry_void": T(
        "Round End: Grant your strongest ally +1|+1 for each unspent mana.",
        "Round End: Each unspent mana feeds the void: +1|+1 on your strongest ally and 1 damage to the strongest enemy.",
        add=[RE(dmg("strongest_enemy", {"count": "mana"}), c=[cmp({"count": "mana"}, ">=", 1), ENEMY_UP])]),
    "beyond:power_war_drums": T(
        "When you summon an ally with Roar, grant your allies +0|+1.",
        "When you summon an ally with Roar, the drums answer: your allies get +0|+1 and the Roarer +1|+0.",
        add=[A("ally_summoned", buff("event_unit", 1, 0), c=has_kw("beyond:roar"))]),
    "astra_rev:power_entropy_tide": T(
        "Round End: Every enemy gets -1|-0 for good.",
        "Round End: Every enemy gets -1|-0 for good, and the strongest enemy takes 1.",
        add=[RE(dmg("strongest_enemy", 1), c=ENEMY_UP)]),
    "beyond:power_cattle_drive": T(
        "When you summon an ally, grant your strongest ally Stampede.",
        "When you summon an ally, your strongest ally gets +1|+1 if it has Stampede, then gains Stampede.",
        abilities=[A("ally_summoned", buff("strongest_ally", 1, 1, with_keyword="beyond:stampede"),
                     kw("strongest_ally", "beyond:stampede"))]),
    "base:power_ink_bound": T(
        "When you cast a spell, grant your strongest ally Spellbound.",
        "When you cast a spell, grant your strongest ally Spellbound. A spell that costs 3 or more also gives it +1|+1.",
        add=[A("spell_cast", buff("strongest_ally", 1, 1), c=[cmp(EVENT_COST, ">=", 3), ALLY_UP])]),
    "expansion1:power_spellbinding": T(
        "When you cast a spell, grant your weakest ally Spellbound.",
        "When you cast a spell, bind it to your weakest ally: Spellbound and +0|+1.",
        add=[A("spell_cast", buff("weakest_ally", 0, 1), c=ALLY_UP)]),
    "base:power_twin_fangs": T(
        "When an ally attacks, grant it +2|+0 this round.",
        "When an ally attacks, it bares both fangs: +2|+0 and Quick Attack this round.",
        add=[A("ally_attacks", rkw("event_unit", "quick_attack"))]),
    "beyond:power_inspectors_lens": T(
        "When you summon an ally with Elusive, grant it Clue.",
        "Elusive allies you summon get Clue. When an ally with Clue strikes the enemy Nexus, draw 1 (once a round).",
        add=[A("ally_strikes_nexus", draw(1), c=has_kw("beyond:clue"), once=1)]),
    "expansion1:power_cutpurse_lessons": T(
        "When you summon an ally with Elusive, grant it Pickpocket.",
        "Elusive allies you summon learn the trade: Pickpocket and +1|+0.",
        add=[A("ally_summoned", buff("event_unit", 1, 0), c=has_kw("elusive"))]),
    "base:power_first_blood": T(
        "When an ally strikes the enemy Nexus, deal 2 more to it.",
        "When an ally strikes the enemy Nexus, deal 2 more to it and grant that ally +1|+0.",
        add=[A("ally_strikes_nexus", buff("event_unit", 1, 0))]),
    "base:power_hair_trigger": T(
        "When you summon an ally with 2 or less Power, grant it Quick Attack.",
        "Allies you summon with 2 or less Power are on a hair trigger: Quick Attack and +1|+0.",
        add=[A("ally_summoned", buff("event_unit", 1, 0), c=cmp(stat("power"), "<=", 2))]),
    "expansion1:power_riptide_guard": T(
        "When you summon an ally with 4 or more Health, grant it Undertow.",
        "Allies you summon with 4 or more Health ride the riptide: Undertow and +0|+1.",
        add=[A("ally_summoned", buff("event_unit", 0, 1), c=cmp(stat("health"), ">=", 4))]),
    "beyond:power_council_seal": T(
        "When you summon a Council ally, grant all your Council allies +1|+1.",
        "When you summon a Council ally, the Council votes: each Council ally gets +1|+1 and your champions +0|+1.",
        add=[A("ally_summoned", buff("ally_champions", 0, 1), c=has_kw("beyond:council"))]),
    "base:power_rising_chorus": T(
        "When your champion levels up, grant all allies Ascendant.",
        "When your champion levels up, grant all allies Ascendant and heal your Nexus 3.",
        add=[A("champion_levels_up", heal("own_nexus", 3))]),
    "beyond:power_test_your_strength": T(
        "When you summon an ally with 5 or more Health, grant it +1|+0.",
        "When you summon an ally with 5 or more Health, it rings the bell: +1|+0, and 1 damage to the strongest enemy.",
        add=[A("ally_summoned", dmg("strongest_enemy", 1), c=[cmp(stat("health"), ">=", 5), ENEMY_UP])]),
    "astra_torment:power_dungeon_keys": T(
        "When you steal a card or unit, deal 2 to the strongest enemy and the enemy Nexus.",
        "When you steal a card or unit, deal 2 to the strongest enemy and the enemy Nexus, and grant your weakest ally +1|+1.",
        add=[A("you_steal", buff("weakest_ally", 1, 1), c=ALLY_UP)]),
    "beyond:power_carrion_crows": T(
        "When an enemy dies, grant your weakest ally Carrion.",
        "When an enemy dies, the crows descend: your weakest ally gets Carrion and heals 3.",
        add=[A("enemy_dies", heal("weakest_ally", 3), c=ALLY_UP)]),
    "expansion1:power_old_grudges": T(
        "When an enemy dies, grant your weakest ally Grudge.",
        "Every enemy that dies leaves a Grudge behind: your weakest ally takes it and +1|+0.",
        add=[A("enemy_dies", buff("weakest_ally", 1, 0), c=ALLY_UP)]),
    "beyond:power_banshee_veil": T(
        "When an ally dies, grant your weakest ally Wail.",
        "When an ally dies, its last cry passes on: your weakest ally gets Wail, then every Wailing ally gets +1|+0.",
        add=[A("ally_dies", buff("all_allies", 1, 0, with_keyword="beyond:wail"), c=ALLY_UP)]),
    "base:power_wildfire": T(
        "Round Start: Give all allies 1 Ember. (Needs Tinderbox.)",
        "Round Start: Give all allies 1 Ember, and 1 more to your strongest. (Needs Tinderbox.)",
        add=[RS(stacks("strongest_ally", "ember", 1), c=ALLY_UP)]),
    "base:power_light_fingers": T(
        "When an ally strikes the enemy Nexus, Filch 1 (steal the top card of the enemy deck).",
        "When an ally strikes the enemy Nexus, it Filches 1 (the top card of the enemy deck) and gets +1|+0.",
        add=[A("ally_strikes_nexus", buff("event_unit", 1, 0))]),
    "base:power_quench_barrel": T(
        "When you equip an ally, Forge it 2.",
        "When you equip an ally, quench it: Forge it 2 and heal it 3.",
        add=[A("ally_equipped", heal("event_unit", 3))]),
    "beyond:power_rain_city_runner": T(
        "When an ally strikes the enemy Nexus, grant your other allies +1|+0 this round.",
        "When an ally strikes the enemy Nexus, it gets +0|+1 for good and your other allies +1|+0 this round.",
        add=[A("ally_strikes_nexus", buff("event_unit", 0, 1))]),
    "beyond:power_ronin_road": T(
        "When an ally wins a duel, grant it +2|+1.",
        "When an ally wins a duel, grant it +2|+1 and heal your Nexus 2.",
        add=[A("ally_wins_duel", heal("own_nexus", 2))]),
    "expansion1:power_oath_of_kings": T(
        "When you summon an ally, grant it Oathbound and Warcry.",
        "Every ally you summon swears to the crown: Oathbound, Warcry and +0|+1.",
        add=[A("ally_summoned", buff("event_unit", 0, 1))]),
}
