"""Adventure power rewrites (2026-12-07, uniqueness thread, adventure power direction 2).

Thomas tapped "All 7 power directions"; direction 2 is the repeat clean-up: once tools/uniqueness_check.py also
compared adventure powers, 141 of them read like another power, a relic, a card item or a Champion Mark (the same
trigger and effect with other numbers, or a keyword giver written from one template: "When you summon an ally that
costs 2 or less, grant it <keyword>"). Each one gets words and an effect of its own here, picked to fit its theme,
and moved off "Round Start" where it could (direction 7). Never weaker than before (Thomas's rule), and no
once-a-round limit except on card draw and on effects that could fire themselves again.

tools/uniqueness_pass.py applies these with the relic and item rewrites (by id, guarded by the old text, in whatever
file holds the power), so re-running a power batch script and then that pass keeps the new versions.
"""
from relic_designs.dsl import (A, GS, RS, RE, dmg, heal, buff, rbuff, kw, rkw, stacks, draw, create, summon, gem, smana,
                               refill, frost, silence, advance, mill, forge, revive, cost, hand_buff, gold, recruit,
                               conjure, copy_spell, volley, execute, stat, count, cnt, has_kw, card_type, card_sub,
                               is_champ, card_champ, not_, ge, le)

ALL = "all_allies"


def W(old, text, **fields):
    return {"old": old, "text": text, "fields": fields}


def cmp(left, op, right):
    return {"type": "compare", "left": left, "op": op, "right": right}


def any_(*conds):
    return {"type": "any", "conditions": list(conds)}


def op(name, **params):
    return dict({"op": name}, **params)


EV = "event_unit"
COST = stat("cost")
POWER = stat("power")
HEALTH = stat("health")
EV_COST = {"event_cost": True}
HAS_ENEMY = cmp(count("enemies"), ">=", 1)
HAS_ALLY = cmp(count("allies"), ">=", 1)
HAS_DEAD = cmp(count("dead_allies"), ">=", 1)
DRAKE, TITAN, RIDER = card_sub("drake"), card_sub("titan"), card_sub("rider")


def summoned(*effects, c=None):
    return A("ally_summoned", *effects, c=c)


POWER_REWRITES = {
    # ---------- Astralab: Eternal Light ----------
    "astra_elight:power_anointing_oil": W(
        "Round Start: Grant the costliest unit in your hand +1|+1.",
        "When you cast a spell, grant the costliest unit in your hand +2|+2.",
        abilities=[A("spell_cast", hand_buff("costliest_hand_unit", 2, 2))]),
    "astra_elight:power_crusaders_zeal": W(
        "When you summon an ally that costs 2 or less, grant it Conviction.",
        "When you heal an ally, grant it Conviction.",
        abilities=[A("you_heal", kw(EV, "astra_elight:conviction_keyword"))]),
    "astra_elight:power_order_of_the_dawn": W(
        "When you heal your Nexus past full, grant all allies +1|+0.",
        "When you heal your Nexus past full, grant all allies +1|+0 and gain 1 spell mana.",
        abilities=[A("nexus_overheals", buff(ALL, 1, 0), smana(1))]),
    "astra_elight:power_radiant_font": W(
        "Round Start: Heal your Nexus 2.",
        "When you summon an ally, heal your Nexus 1.",
        abilities=[summoned(heal("own_nexus", 1))]),
    "astra_elight:power_shield_wall_of_light": W(
        "When an ally's Barrier breaks, grant it +1|+1.",
        "When an ally's Barrier breaks, deal 1 to the strongest enemy and grant the ally +1|+1.",
        abilities=[A("ally_barrier_breaks", dmg("strongest_enemy", 1), buff(EV, 1, 1))]),
    "astra_elight:power_templar_vigil": W(
        "When an ally blocks, grant it +1|+0 this round.",
        "When an ally blocks, grant the allies beside it Barrier this round.",
        abilities=[A("ally_blocks", rkw("event_neighbours", "barrier"))]),
    "astra_elight:power_valiant_hearts": W(
        "When you summon a champion, grant it Valor.",
        "When your champion levels up, grant all allies Valor.",
        abilities=[A("champion_levels_up", kw(ALL, "astra_elight:valor"))]),
    "astra_elight:power_martyrs_light": W(
        "When an ally dies, heal your Nexus 2.",
        "When an ally dies, heal your Nexus 2 and grant your champions +1|+0.",
        abilities=[A("ally_dies", heal("own_nexus", 2), buff("ally_champions", 1, 0))]),
    # ---------- Astralab: Revelation ----------
    "astra_rev:power_awakening_bell": W(
        "Round Start: The costliest unit in your hand costs 1 less.",
        "When you play a unit, the costliest unit in your hand costs 1 less.",
        abilities=[A("card_played", cost("costliest_hand_unit", 1), c=card_type("unit"))]),
    "astra_rev:power_comet_trail": W(
        "When you summon an ally that costs 6 or more, grant it +1|+1.",
        "When you summon an ally that costs 6 or more, the costliest card in your hand costs 1 less.",
        abilities=[summoned(cost("costliest_hand_card", 1), c=cmp(COST, ">=", 6))]),
    "astra_rev:power_devotion_candles": W(
        "When an ally attacks, grant it +0|+1 this round.",
        "When an ally attacks, grant the allies beside it +0|+2 this round.",
        abilities=[A("ally_attacks", rbuff("event_neighbours", 0, 2))]),
    "astra_rev:power_doomsday_clock": W(
        "When you summon an ally that costs 5 or more, grant it Doom.",
        "When you summon an ally that costs 5 or more, grant all your allies Doom.",
        abilities=[summoned(kw(ALL, "astra_rev:doom"), c=cmp(COST, ">=", 5))]),
    "astra_rev:power_last_trumpet": W(
        "When you summon an ally that costs 8 or more, grant all allies +2|+2.",
        "When you play a card that costs 7 or more, the units in your hand and all allies get +2|+2.",
        abilities=[A("card_played", hand_buff("hand_units", 2, 2), buff(ALL, 2, 2), c=cmp(EV_COST, ">=", 7))]),
    "astra_rev:power_nursery_of_stars": W(
        "Round Start: Grant the units in your hand +1|+0.",
        "When you cast a spell, grant the units in your hand +1|+0.",
        abilities=[A("spell_cast", hand_buff("hand_units", 1, 0))]),
    "astra_rev:power_revelation_eye": W(
        "Round Start: Silence the strongest enemy follower.",
        "When your opponent plays a unit that costs 4 or more, Silence it.",
        abilities=[A("enemy_plays", silence(EV), c=[card_type("unit"), cmp(EV_COST, ">=", 4)])]),
    # ---------- Astralab: Torment ----------
    "astra_torment:power_cruel_court": W(
        "When an enemy dies, deal 1 to the enemy Nexus.",
        "When an enemy dies, deal 1 to the enemy Nexus and grant your strongest ally +1|+0.",
        abilities=[A("enemy_dies", dmg("enemy_nexus", 1), buff("strongest_ally", 1, 0))]),
    "astra_torment:power_dungeon_keys": W(
        "When you steal a card or unit, deal 2 to the enemy Nexus.",
        "When you steal a card or unit, deal 2 to the strongest enemy and the enemy Nexus.",
        abilities=[A("you_steal", dmg("strongest_enemy", 2), dmg("enemy_nexus", 2))]),
    "astra_torment:power_gallows_bell": W(
        "Round End: Kill each enemy with 1 Health or less.",
        "Round End: Deal 1 to the weakest enemy, then kill each enemy with 1 Health or less.",
        abilities=[RE(dmg("weakest_enemy", 1), execute(1))]),
    "astra_torment:power_headsmans_reign": W(
        "Round End: Kill each enemy with 3 Health or less.",
        "Round End: Kill each enemy with 3 Health or less. Each kill grants your strongest ally +1|+1.",
        abilities=[RE(execute(3, buff("strongest_ally", 1, 1)))]),
    "astra_torment:power_iron_maiden": W(
        "When an ally blocks, deal 1 to the strongest enemy.",
        "When an ally blocks, deal 1 to the strongest enemy and 1 to the weakest enemy.",
        abilities=[A("ally_blocks", dmg("strongest_enemy", 1), dmg("weakest_enemy", 1))]),
    "astra_torment:power_torment_crown": W(
        "When your opponent draws a card, deal 1 to their Nexus.",
        "When your opponent draws a card, deal 1 to the weakest enemy and their Nexus.",
        abilities=[A("enemy_draws", dmg("weakest_enemy", 1), dmg("enemy_nexus", 1))]),
    "astra_torment:power_tyrants_tax": W(
        "Round Start: A random card in the enemy's hand costs 1 more.",
        "When your opponent plays a card, a random card in their hand costs 1 more.",
        abilities=[A("enemy_plays", {"op": "tax", "cards": "random_hand_card", "amount": 1})]),
    "astra_torment:power_vengeful_spirit": W(
        "When your Nexus takes damage, deal 1 to the strongest enemy.",
        "When your Nexus takes damage, deal 1 to all enemies.",
        abilities=[A("nexus_damaged", dmg("all_enemies", 1))]),
    # ---------- base ----------
    "base:power_ancestor_bell": W(
        "When an ally dies, grant your strongest ally +2|+0.",
        "When an ally dies, the costliest unit in your hand costs 1 less and gets +1|+1.",
        abilities=[A("ally_dies", cost("costliest_hand_unit", 1), hand_buff("costliest_hand_unit", 1, 1))]),
    "base:power_anvil_blessing": W(
        "Game Start: Create an Iron Edge in hand. When you equip an ally, grant it +0|+2.",
        "Game Start: Create an Iron Edge in hand. When you equip an ally, Forge it 1 and grant it Tough.",
        abilities=[GS(create("base:iron_edge")), A("ally_equipped", forge(EV, 1), kw(EV, "tough"))]),
    "base:power_bellows_song": W(
        "When you summon an ally, Forge it 2.",
        "When you summon an ally, Forge it 2 and your strongest ally 1.",
        abilities=[summoned(forge(EV, 2), forge("strongest_ally", 1))]),
    "base:power_blight_dust": W(
        "Round Start: Give the strongest enemy 1 Wither.",
        "When you cast a spell, give the strongest enemy 1 Wither.",
        abilities=[A("spell_cast", stacks("strongest_enemy", "wither", 1), c=HAS_ENEMY)]),
    "base:power_blood_moon_pact": W(
        "When an ally survives damage, grant it +2|+2.",
        "When an ally survives damage, grant it +0|+2, then double its Power.",
        abilities=[A("ally_survives_damage", buff(EV, 0, 2), buff(EV, POWER, 0))]),
    "base:power_boiling_blood": W(
        "Game Start: Add 1 Rage. When an ally survives damage, grant it +2|+0 this round.",
        "Game Start: Add 1 Rage. When an ally survives damage, add 1 Rage and grant it +2|+0 this round.",
        abilities=[GS(op("add_counter", counter="rage", amount=1)),
                   A("ally_survives_damage", op("add_counter", counter="rage", amount=1), rbuff(EV, 2, 0))]),
    "base:power_callused_hands": W(
        "When an ally survives damage, grant it +0|+2.",
        "When an ally survives damage, heal it to full and grant it +0|+2.",
        abilities=[A("ally_survives_damage", heal(EV, 99), buff(EV, 0, 2))]),
    "base:power_cartographers_luck": W(
        "Game Start: Draw 2. Round Start: Foresee 1.",
        "Game Start: Draw 2 and Foresee 2. Round End: Foresee 1.",
        abilities=[GS(draw(2), op("foresee", amount=2)), RE(op("foresee", amount=1))]),
    "base:power_covenant_of_scars": W(
        "Round Start: Deal 1 to all allies, then grant them +2|+2.",
        "When you summon an ally, grant all allies +1|+1, then deal 1 to them.",
        abilities=[summoned(buff(ALL, 1, 1), dmg(ALL, 1))]),
    "base:power_crowded_lanes": W(
        "Round Start: If you have 4 or more allies, grant them +2|+0 this round.",
        "When an ally attacks alongside 3 or more others, grant it +2|+1 this round.",
        abilities=[A("ally_attacks", rbuff(EV, 2, 1), c=cmp(count("attackers"), ">=", 4))]),
    "base:power_deep_pockets": W(
        "Game Start: Reduce the cost of the costliest card in your hand by 2.",
        "Game Start: The costliest card in your hand costs 2 less, and you gain 1 spell mana.",
        abilities=[GS(cost("costliest_hand_card", 2), smana(1))]),
    "base:power_deep_roots": W(
        "Round Start: Heal your Nexus 2.",
        "When you summon an ally with 4 or more Health, heal your Nexus 2.",
        abilities=[summoned(heal("own_nexus", 2), c=cmp(HEALTH, ">=", 4))]),
    "base:power_echoing_choir": W(
        "When you cast a spell, create a copy of it in hand that costs 1 less. Once per round.",
        "When you cast a spell, create a free copy of it in hand. Once per round.",
        abilities=[A("spell_cast", op("copy_to_hand", count=1, amount=EV_COST), once=1)]),
    "base:power_featherstep": W(
        "When you summon an ally with Elusive, grant it +2|+2.",
        "When you summon an ally with Elusive, grant it +2|+2 and your Elusive allies +1|+0.",
        abilities=[summoned(buff(EV, 2, 2), buff(ALL, 1, 0, with_keyword="elusive"), c=has_kw("elusive"))]),
    "base:power_gearwound_heart": W(
        "Round Start: Advance your landmarks 1.",
        "When you cast a spell, advance your landmarks 1.",
        abilities=[A("spell_cast", advance(1))]),
    "base:power_glacier_heart": W(
        "When you Frostbite an enemy, grant your weakest ally +1|+1. (Needs Rime Breath.)",
        "When you Frostbite an enemy, grant all allies +0|+1 and your weakest ally +1|+0. (Needs Rime Breath.)",
        abilities=[A("enemy_frostbitten", buff(ALL, 0, 1), buff("weakest_ally", 1, 0))]),
    "base:power_gold_teeth": W(
        "When an enemy dies, gain 1 gold (paid if you win).",
        "When an enemy follower dies, gain 1 gold; a champion, 3 gold (paid if you win).",
        abilities=[A("enemy_dies", gold(1), c=not_(card_champ())), A("enemy_dies", gold(3), c=card_champ())]),
    "base:power_hagglers_ledger": W(
        "Shop prices are 10% lower.",
        "Shop prices are 10% lower and battles pay 10% more gold.",
        run={"price_percent": -10, "gold_percent": 10}),
    "base:power_hoarfrost_kin": W(
        "When you summon a Rimeborn, Frostbite the strongest enemy.",
        "When a Rimeborn ally attacks or blocks, Frostbite the strongest enemy.",
        abilities=[A("ally_attacks", frost("strongest_enemy"), c=card_sub("rimeborn")),
                   A("ally_blocks", frost("strongest_enemy"), c=card_sub("rimeborn"))]),
    "base:power_hoarfrost_veil": W(
        "When you Frostbite an enemy, grant your weakest ally +2|+2.",
        "When you Frostbite an enemy, it gets -1|-0 for good and your strongest ally gets +2|+2.",
        abilities=[A("enemy_frostbitten", buff(EV, -1, 0), buff("strongest_ally", 2, 2))]),
    "base:power_last_watch_oath": W(
        "When an ally blocks, grant it +0|+3 this round.",
        "When an ally blocks, heal your Nexus 2 and grant the blocker +0|+3 this round.",
        abilities=[A("ally_blocks", heal("own_nexus", 2), rbuff(EV, 0, 3))]),
    "base:power_late_letters": W(
        "Round Start: Draw 1.",
        "Round End: Draw 1, or 2 if your hand is empty.",
        abilities=[RE(draw(1), c=cmp(count("hand"), ">=", 1)), RE(draw(2), c=cmp(count("hand"), "==", 0))]),
    "base:power_leaking_satchel": W(
        "Round End: The enemy discards the top card of their deck.",
        "When your opponent plays a spell, they discard the top card of their deck.",
        abilities=[A("enemy_plays", mill(1), c=card_type("spell"))]),
    "base:power_light_pockets": W(
        "When you discard a card, deal 2 to the enemy Nexus.",
        "When you discard a card, deal 2 to the enemy Nexus and 1 to the weakest enemy.",
        abilities=[A("card_discarded", dmg("enemy_nexus", 2), dmg("weakest_enemy", 1))]),
    "base:power_little_drums": W(
        "When you summon an ally that costs 1 or less, grant it +2|+0.",
        "When you play a unit that costs 1 or less, grant it +2|+0 and Quick Attack.",
        abilities=[A("card_played", buff(EV, 2, 0), kw(EV, "quick_attack"),
                     c=[card_type("unit"), cmp(EV_COST, "<=", 1)])]),
    "base:power_living_bulwark": W(
        "Round Start: Grant your weakest ally +0|+3.",
        "When you summon an ally, grant your weakest ally +0|+2.",
        abilities=[summoned(buff("weakest_ally", 0, 2))]),
    "base:power_long_memory": W(
        "When you summon an ally that costs 3 or more, grant it Grudge.",
        "When an ally dies, grant your strongest ally Grudge.",
        abilities=[A("ally_dies", kw("strongest_ally", "grudge"), c=HAS_ALLY)]),
    "base:power_mana_well": W(
        "Game Start: Gain 1 mana gem.",
        "Game Start: Gain 1 mana gem and Foresee 2.",
        abilities=[GS(gem(1), op("foresee", amount=2))]),
    "base:power_masterwork_kit": W(
        "Game Start: Create an Iron Edge in hand. When you equip an ally, grant it +2|+2.",
        "Game Start: Create 2 Iron Edges in hand. Equipped allies get +2|+2 and Overwhelm.",
        abilities=[GS(create("base:iron_edge", 2)), A("ally_equipped", buff(EV, 2, 2), kw(EV, "overwhelm"))]),
    "base:power_mirrored_script": W(
        "The first spell you cast each round is cast again.",
        "The first spell you cast each round is cast again, and a third time if it costs 3 or more.",
        abilities=[A("spell_cast", copy_spell(), once=1),
                   A("spell_cast", copy_spell(), c=cmp(EV_COST, ">=", 3), once=1)]),
    "base:power_muster_drums": W(
        "When you summon an ally, grant it +2|+0.",
        "When you summon an ally, grant it +2|+0 and the allies beside it +1|+0.",
        abilities=[summoned(buff(EV, 2, 0), buff("event_neighbours", 1, 0))]),
    "base:power_muster_horn": W(
        "Round Start: Recruit 1 (summon the first unit in your deck that costs 3 or less).",
        "Round End: Recruit 1 and grant it +1|+1 (the first unit in your deck that costs 3 or less).",
        abilities=[RE(recruit(1, 3), buff("summoned", 1, 1))]),
    "base:power_nesting_straw": W(
        "When you summon an ally that costs 3 or more, give it 1 Brood.",
        "When you summon a follower, give it 1 Brood.",
        abilities=[summoned(stacks(EV, "brood", 1), c=not_(is_champ()))]),
    "base:power_padded_gambeson": W(
        "Game Start: Grant the units in your hand +0|+1.",
        "Round End: Grant the units in your hand +0|+1.",
        abilities=[RE(hand_buff("hand_units", 0, 1))]),
    "base:power_pattern_book": W(
        "When you create a card, grant your weakest ally +2|+0.",
        "When you create a card, it costs 1 less and your weakest ally gets +1|+0.",
        abilities=[A("card_created", cost("newest_hand_card", 1), buff("weakest_ally", 1, 0))]),
    "base:power_rag_and_bone": W(
        "When you discard a card, grant your weakest ally +2|+2.",
        "When you discard a card, grant the units in your hand +1|+1.",
        abilities=[A("card_discarded", hand_buff("hand_units", 1, 1))]),
    "base:power_riptide_charm": W(
        "When you summon an ally with 4 or more Health, grant it Undertow.",
        "When you summon an ally with Tough, grant it Undertow.",
        abilities=[summoned(kw(EV, "undertow"), c=has_kw("tough"))]),
    "base:power_rune_lattice": W(
        "When you summon a champion, grant it SpellShield.",
        "When you summon a champion, grant it SpellShield and Barrier.",
        abilities=[summoned(kw(EV, "spellshield"), kw(EV, "barrier"), c=is_champ())]),
    "base:power_scarlet_tithe": W(
        "Round Start: Deal 1 to your weakest ally, then grant it +2|+2.",
        "Round End: Deal 1 to your strongest ally, then grant it +3|+3.",
        abilities=[RE(dmg("strongest_ally", 1), buff("strongest_ally", 3, 3), c=HAS_ALLY)]),
    "base:power_scarred_resolve": W(
        "When an ally survives damage, grant it +2|+0.",
        "When an ally survives damage, it gets +2|+0 and Challenger.",
        abilities=[A("ally_survives_damage", buff(EV, 2, 0), kw(EV, "challenger"))]),
    "base:power_second_voice": W(
        "Game Start: Create 2 Sparks in hand.",
        "Game Start: Create 2 Sparks in hand. When you cast a Spark, grant your weakest ally +1|+0.",
        abilities=[GS(create("base:spark", 2)),
                   A("spell_cast", buff("weakest_ally", 1, 0), c={"type": "event_card_is", "card": "base:spark"})]),
    "base:power_sharpened_spears": W(
        "Game Start: Grant the units in your hand +1|+0.",
        "When you draw a card, grant your strongest ally +1|+0.",
        abilities=[A("card_drawn", buff("strongest_ally", 1, 0))]),
    "base:power_spare_parts": W(
        "Round Start: Summon a Lab Drone.",
        "Game Start and Round End: Summon a Lab Drone.",
        abilities=[GS(summon("base:lab_drone")), RE(summon("base:lab_drone"))]),
    "base:power_spare_spool": W(
        "Game Start: Conjure a spell that costs 2 or less (choose 1 of 3 to create in hand).",
        "Game Start: Conjure a unit and a spell that cost 2 or less (choose 1 of 3 each).",
        abilities=[GS(conjure("unit", 2), conjure("spell", 2))]),
    "base:power_spare_whetstone": W(
        "When you equip an ally, grant it +2|+0.",
        "When you equip an ally, Forge it 2 and your weakest ally 1.",
        abilities=[A("ally_equipped", forge(EV, 2), forge("weakest_ally", 1))]),
    "base:power_star_readers_ink": W(
        "When you Foresee, grant your weakest ally +2|+0.",
        "When you Foresee, grant your weakest ally +2|+0 and the units in your hand +1|+0.",
        abilities=[A("foreseen", buff("weakest_ally", 2, 0), hand_buff("hand_units", 1, 0))]),
    "base:power_steppe_wells": W(
        "Round Start: Gain 1 mana gem.",
        "Round End: Gain 1 mana gem and 1 spell mana.",
        abilities=[RE(gem(1), smana(1))]),
    "base:power_tempered_steel": W(
        "When you equip an ally, grant it +2|+2.",
        "When you equip an ally, grant it +1|+1 and all equipped allies +1|+1.",
        abilities=[A("ally_equipped", buff("all_equipped_allies", 1, 1), buff(EV, 1, 1))]),
    "base:power_trampling_hooves": W(
        "When you summon an ally with 5 or more Power, grant it Overwhelm.",
        "Allies with 5 or more Power have Overwhelm.",
        abilities=[summoned(kw(EV, "overwhelm"), c=cmp(POWER, ">=", 5)),
                   A("ally_attacks", kw(EV, "overwhelm"), c=cmp(POWER, ">=", 5)),
                   A("ally_blocks", kw(EV, "overwhelm"), c=cmp(POWER, ">=", 5))]),
    "base:power_unwritten_end": W(
        "Round Start: The enemy discards the top 2 cards of their deck.",
        "When you cast a spell, the enemy discards the top 2 cards of their deck.",
        abilities=[A("spell_cast", mill(2))]),
    "base:power_unwritten_margins": W(
        "Game Start: The enemy discards the top 3 cards of their deck.",
        "Game Start: The enemy discards 4 cards from the top of their deck.",
        abilities=[GS(mill(4))]),
    "base:power_watchful_eye": W(
        "When an ally blocks, grant it +0|+3 this round.",
        "When an ally blocks, grant it +0|+3 this round and heal your weakest ally 2.",
        abilities=[A("ally_blocks", rbuff(EV, 0, 3), heal("weakest_ally", 2))]),
    "base:power_bulwark_doctrine": W(
        "When you summon an ally with more Health than Power, grant it Formidable.",
        "When an ally survives damage, grant it Formidable.",
        abilities=[A("ally_survives_damage", kw(EV, "formidable"))]),
    # ---------- Worlds Beyond ----------
    "beyond:power_banshee_veil": W(
        "When you summon an ally that costs 2 or less, grant it Wail.",
        "When an ally dies, grant your weakest ally Wail.",
        abilities=[A("ally_dies", kw("weakest_ally", "beyond:wail"), c=HAS_ALLY)]),
    "beyond:power_bonsai_shears": W(
        "Round Start: Deal 1 to your weakest ally, then grant it +1|+2.",
        "When you cast a spell, deal 1 to your weakest ally, then grant it +1|+2.",
        abilities=[A("spell_cast", dmg("weakest_ally", 1), buff("weakest_ally", 1, 2), c=HAS_ALLY)]),
    "beyond:power_bottomless_maw": W(
        "When you summon an ally with Engulf, grant it +2|+2.",
        "When one of your units captures, grant all allies +1|+1 and the captor +1|+1.",
        abilities=[A("you_capture", buff(ALL, 1, 1), buff(EV, 1, 1))]),
    "beyond:power_burial_shroud": W(
        "Round Start: The strongest enemy gets -2|-0 this round.",
        "When your opponent plays a unit, it gets -1|-0 for good.",
        abilities=[A("enemy_plays", buff(EV, -1, 0), c=card_type("unit"))]),
    "beyond:power_cattle_drive": W(
        "When you summon an ally with 3 or more Power, grant it Stampede.",
        "When you summon an ally, grant your strongest ally Stampede.",
        abilities=[summoned(kw("strongest_ally", "beyond:stampede"))]),
    "beyond:power_chain_reaction": W(
        "When an ally with Fuse dies, deal 2 to all enemies.",
        "When an ally with Fuse dies, deal 2 to all enemies, then 2 more to the strongest.",
        abilities=[A("ally_dies", dmg("all_enemies", 2), dmg("strongest_enemy", 2), c=has_kw("beyond:fuse"))]),
    "beyond:power_collapsing_star": W(
        "Round Start: The strongest enemy loses 1 Power for good.",
        "When you cast a spell, the strongest enemy loses 1 Power for good.",
        abilities=[A("spell_cast", buff("strongest_enemy", -1, 0), c=HAS_ENEMY)]),
    "beyond:power_council_seal": W(
        "When you summon a Council ally, grant it +1|+1.",
        "When you summon a Council ally, grant all your Council allies +1|+1.",
        abilities=[summoned(buff(ALL, 1, 1, with_keyword="beyond:council"), c=has_kw("beyond:council"))]),
    "beyond:power_deep_roots": W(
        "When you summon an ally that costs 5 or more, grant it +0|+3.",
        "When an ally blocks, if it costs 5 or more, grant it +0|+3.",
        abilities=[A("ally_blocks", buff(EV, 0, 3), c=cmp(COST, ">=", 5))]),
    "beyond:power_dueling_ground": W(
        "When you summon an ally with 4 or more Power, grant it Duel.",
        "When you summon a champion, grant it Duel. When an ally wins a duel, grant it +1|+1.",
        abilities=[summoned(kw(EV, "beyond:duel"), c=is_champ()), A("ally_wins_duel", buff(EV, 1, 1))]),
    "beyond:power_dust_devil": W(
        "When an ally strikes the enemy Nexus, grant it +1|+0.",
        "When an ally strikes the enemy Nexus, grant it +1|+0 and the units in your hand +1|+0.",
        abilities=[A("ally_strikes_nexus", buff(EV, 1, 0), hand_buff("hand_units", 1, 0))]),
    "beyond:power_embalmers_oil": W(
        "When you summon an ally that costs 4 or more, grant it Deathless.",
        "Round End: Grant your strongest ally Deathless.",
        abilities=[RE(kw("strongest_ally", "deathless"), c=HAS_ALLY)]),
    "beyond:power_eternal_blossom": W(
        "When an ally dies, deal 2 to the enemy Nexus and 1 to all enemies.",
        "When an ally dies, the enemy Nexus and every enemy take 2 damage.",
        abilities=[A("ally_dies", dmg("enemy_nexus", 2), dmg("all_enemies", 2))]),
    "beyond:power_eternal_dynasty": W(
        "When you summon an ally, grant it Deathless.",
        "When you summon an ally, grant it Deathless. When an ally refuses death, grant it +2|+2.",
        abilities=[summoned(kw(EV, "deathless")), A("ally_refuses_death", buff(EV, 2, 2))]),
    "beyond:power_falling_petals": W(
        "When you summon an ally that costs 2 or less, grant it Blossom.",
        "Round End: Grant your allies with 2 or less Power Blossom.",
        abilities=[RE(kw(ALL, "beyond:blossom", max_power=2))]),
    "beyond:power_fire_breath": W(
        "When you cast a spell, grant your strongest ally +1|+0.",
        "When you cast a spell, deal 1 to the strongest enemy and grant your strongest ally +1|+0.",
        abilities=[A("spell_cast", dmg("strongest_enemy", 1), buff("strongest_ally", 1, 0))]),
    "beyond:power_fortune_tent": W(
        "Round Start: Plant a random Fortune in the enemy deck.",
        "Round End: Plant a random Fortune in the enemy deck.",
        trigger_swap=("round_start", "round_end")),
    "beyond:power_gaslamp_alley": W(
        "Round Start: Grant your weakest ally Elusive this round.",
        "When your opponent plays a spell, grant your weakest ally Elusive.",
        abilities=[A("enemy_plays", kw("weakest_ally", "elusive"), c=card_type("spell"))]),
    "beyond:power_ghost_in_the_wire": W(
        "When you summon an ally that costs 2 or less, grant it Backdoor.",
        "When an ally strikes the enemy Nexus, grant it and your weakest ally Backdoor.",
        abilities=[A("ally_strikes_nexus", kw(EV, "beyond:backdoor"), kw("weakest_ally", "beyond:backdoor"))]),
    "beyond:power_gold_rush": W(
        "Round Start: Create a Fleeting Gold Nugget in hand.",
        "Round End: Create a Gold Nugget in hand.",
        abilities=[RE(create("beyond:gold_nugget"))]),
    "beyond:power_grand_parade": W(
        "Round End: Grant all allies +0|+1.",
        "When you summon an ally, grant all allies +0|+1.",
        abilities=[summoned(buff(ALL, 0, 1))]),
    "beyond:power_haunted_manor": W(
        "When an ally dies, heal your Nexus 1.",
        "When an ally dies, heal your Nexus 1 and all allies 1.",
        abilities=[A("ally_dies", heal("own_nexus", 1), heal(ALL, 1))]),
    "beyond:power_hive_relay": W(
        "When you summon an ally that costs 2 or less, grant it Hive.",
        "When you summon an Alien or a Drone, grant it Hive.",
        abilities=[summoned(kw(EV, "beyond:hive"), c=any_(card_sub("alien"), card_sub("drone")))]),
    "beyond:power_hot_wheels": W(
        "When you summon an ally that costs 1, grant it Getaway.",
        "When you play a unit that costs 2 or less, grant it Getaway.",
        abilities=[A("card_played", kw(EV, "beyond:getaway"), c=[card_type("unit"), cmp(EV_COST, "<=", 2)])]),
    "beyond:power_ink_spirit": W(
        "When you cast a spell, grant your weakest ally Inked.",
        "When you summon an ally after casting a spell this round, grant it Inked.",
        abilities=[summoned(kw(EV, "beyond:inked"), c=cmp(cnt("spells_cast_round"), ">=", 1))]),
    "beyond:power_long_slumber": W(
        "When you summon an ally that costs 4 or more, grant it Dormant.",
        "When an ally blocks, grant it Dormant.",
        abilities=[A("ally_blocks", kw(EV, "beyond:dormant"))]),
    "beyond:power_lunch_break": W(
        "Round Start: Heal your weakest ally 2 and your Nexus 1.",
        "When you cast a spell, heal all allies 1 and your Nexus 1.",
        abilities=[A("spell_cast", heal(ALL, 1), heal("own_nexus", 1))]),
    "beyond:power_mecha_hangar": W(
        "When you equip an ally, grant it +1|+1.",
        "When you equip an ally, grant it +1|+1 and Elusive this round.",
        abilities=[A("ally_equipped", buff(EV, 1, 1), rkw(EV, "elusive"))]),
    "beyond:power_midway_lights": W(
        "Round Start: Your middle ally gets +1|+1 this round.",
        "When an ally attacks, your middle ally gets +1|+1 this round.",
        abilities=[A("ally_attacks", rbuff("centre_ally", 1, 1))]),
    "beyond:power_moonlit_vow": W(
        "When an ally blocks, grant it +0|+2 this round.",
        "When an ally blocks, deal 1 to the weakest enemy and grant the blocker +0|+2 this round.",
        abilities=[A("ally_blocks", dmg("weakest_enemy", 1), rbuff(EV, 0, 2))]),
    "beyond:power_mountain_feast": W(
        "Round End: Grant your Drakes Everywhere +1|+1.",
        "When a Drake attacks, grant your Drakes Everywhere +1|+1.",
        abilities=[A("ally_attacks", buff(ALL, 1, 1, with_subtype="drake", everywhere=True), c=DRAKE)]),
    "beyond:power_mountain_heart": W(
        "When you summon a Titan, grant it +2|+2.",
        "When you summon a Titan, grant it +2|+2 and your other allies +1|+1.",
        abilities=[summoned(buff(ALL, 1, 1), buff(EV, 1, 1), c=TITAN)]),
    "beyond:power_pilots_harness": W(
        "When you summon an ally with Elusive, grant it +1|+1.",
        "When an ally with Elusive attacks, grant it +1|+1.",
        abilities=[A("ally_attacks", buff(EV, 1, 1), c=has_kw("elusive"))]),
    "beyond:power_rewind_watch": W(
        "When you summon a follower that costs 3 or more, grant it Rewind.",
        "When a follower dies, if it costs 3 or more, create a copy of it in hand.",
        abilities=[A("ally_dies", op("copy_to_hand", count=1), c=[not_(card_champ()), cmp(EV_COST, ">=", 3)])]),
    "beyond:power_ring_toss": W(
        "Round Start: Deal 1 to the strongest enemy.",
        "When you play a card that costs 1 or less, deal 1 to a random enemy.",
        abilities=[A("card_played", dmg("random_enemy", 1), c=cmp(EV_COST, "<=", 1))]),
    "beyond:power_saddle_drill": W(
        "When you summon a Rider, grant it +1|+1.",
        "When a Rider ally attacks, grant it +1|+1.",
        abilities=[A("ally_attacks", buff(EV, 1, 1), c=RIDER)]),
    "beyond:power_scale_harvest": W(
        "When an allied Drake dies, create a Drakescale Mail in hand.",
        "When an allied Drake dies, create a Drakescale Mail in hand and grant your strongest Drake +1|+1.",
        abilities=[A("ally_dies", create("beyond:drakescale_mail"), c=DRAKE),
                   A("ally_dies", buff("strongest_ally", 1, 1, with_subtype="drake"), c=DRAKE)]),
    "beyond:power_seance_table": W(
        "Round End: Revive your most recently dead ally as Ephemeral.",
        "Round End: Revive your 2 most recently dead allies as Ephemeral.",
        abilities=[RE(revive(2, ephemeral=True), c=cmp(count("dead_allies"), ">=", 1))]),
    "beyond:power_second_skin": W(
        "When an allied Drake dies, grant your strongest ally +1|+1.",
        "When an allied Drake dies, grant your Drakes +1|+1.",
        abilities=[A("ally_dies", buff(ALL, 1, 1, with_subtype="drake"), c=DRAKE)]),
    "beyond:power_shaking_ground": W(
        "Round Start: Deal 1 to the strongest enemy.",
        "When you summon an ally with 5 or more Power, deal 1 to all enemies.",
        abilities=[summoned(dmg("all_enemies", 1), c=cmp(POWER, ">=", 5))]),
    "beyond:power_spare_parts": W(
        "When an ally dies, grant your strongest ally +1|+0.",
        "When an ally dies, grant your strongest and weakest allies +1|+0.",
        abilities=[A("ally_dies", buff("strongest_ally", 1, 0), buff("weakest_ally", 1, 0))]),
    "beyond:power_starlit_ascent": W(
        "Round End: If your strongest ally has 6 or more Power, grant it Elusive and +0|+2.",
        "When an ally with 6 or more Power attacks, grant it Elusive and +0|+2.",
        abilities=[A("ally_attacks", kw(EV, "elusive"), buff(EV, 0, 2), c=cmp(POWER, ">=", 6))]),
    "beyond:power_stilt_walkers": W(
        "When you summon an ally with 5 or more Power, grant it +0|+2.",
        "When you summon an ally with 2 or less Power, grant it +0|+3.",
        abilities=[summoned(buff(EV, 0, 3), c=cmp(POWER, "<=", 2))]),
    "beyond:power_strongmans_breakfast": W(
        "Round Start: Grant your strongest ally +0|+2.",
        "Round End: Grant your strongest ally +1|+2.",
        abilities=[RE(buff("strongest_ally", 1, 2))]),
    "beyond:power_student_council": W(
        "When you summon an ally that costs 2 or less, grant it Council.",
        "When you summon a Student, grant it Council.",
        abilities=[summoned(kw(EV, "beyond:council"), c=card_sub("student"))]),
    "beyond:power_tea_garden_calm": W(
        "When you summon an ally with more Health than Power, grant it Serenity.",
        "Round End: If you didn't attack this round, grant your weakest ally Serenity and +0|+1.",
        abilities=[RE(kw("weakest_ally", "beyond:serenity"), buff("weakest_ally", 0, 1),
                      c=[cmp(cnt("attacks_round"), "==", 0), HAS_ALLY])]),
    "beyond:power_thick_scales": W(
        "When you summon a Drake, grant it +0|+2.",
        "When an allied Drake survives damage, grant it +0|+2.",
        abilities=[A("ally_survives_damage", buff(EV, 0, 2), c=DRAKE)]),
    "beyond:power_thunder_steps": W(
        "When you summon a Titan, grant it Footfall.",
        "When you summon a Titan, grant it and the allies beside it Footfall.",
        abilities=[summoned(kw(EV, "beyond:footfall"), kw("event_neighbours", "beyond:footfall"), c=TITAN)]),
    "beyond:power_tomb_tax": W(
        "Round Start: The costliest card in the enemy's hand costs 1 more.",
        "When your opponent plays a card that costs 4 or more, the costliest card in their hand costs 2 more.",
        abilities=[A("enemy_plays", {"op": "tax", "cards": "costliest_hand_card", "amount": 2}, c=cmp(EV_COST, ">=", 4))]),
    "beyond:power_vampires_kiss": W(
        "When you summon an ally with 3 or more Power, grant it Lifesteal.",
        "When an ally kills a unit, grant it Lifesteal.",
        abilities=[A("ally_kills", kw(EV, "lifesteal"))]),
    # ---------- Expansion 1 ----------
    "expansion1:power_beat_keeper": W(
        "When you play a card On the Beat, grant your strongest ally +1|+0.",
        "When you play a card On the Beat, refill 1 mana.",
        abilities=[A("on_beat", refill(1))]),
    "expansion1:power_blood_feud": W(
        "When you summon an ally with 4 or more Power, grant it Rivalry.",
        "When you summon a champion or an ally with 4 or more Power, grant it Rivalry and +1|+0.",
        abilities=[summoned(kw(EV, "rivalry"), buff(EV, 1, 0), c=any_(is_champ(), cmp(POWER, ">=", 4)))]),
    "expansion1:power_carrion_feast": W(
        "Round Start: Grant your weakest ally Scavenger.",
        "When you summon a follower, grant it Scavenger.",
        abilities=[summoned(kw(EV, "scavenger"), c=not_(is_champ()))]),
    "expansion1:power_lucky_thread": W(
        "When a Talisman lands on an ally, grant it +1|+1.",
        "When a Talisman lands on an ally, grant all allies +1|+1.",
        abilities=[A("talisman_rolled", buff(ALL, 1, 1))]),
    "expansion1:power_masked_ball": W(
        "When one of your Masks shatters, grant its real unit +1|+1.",
        "When one of your Masks shatters, grant its real unit +1|+1 and your other allies +1|+0.",
        abilities=[A("mask_shatters", buff(ALL, 1, 0), buff(EV, 0, 1))]),
    "expansion1:power_old_grudges": W(
        "When you summon an ally that costs 3 or less, grant it Grudge.",
        "When an enemy dies, grant your weakest ally Grudge.",
        abilities=[A("enemy_dies", kw("weakest_ally", "grudge"), c=HAS_ALLY)]),
    "expansion1:power_swarm_queens_tithe": W(
        "Each time an ally gains Brood, it gains 1 more.",
        "Each time an ally gains Brood, it gains 1 more. When an ally with Brood dies, grant your strongest ally +1|+0.",
        abilities=[GS(op("keyword_rule", keyword="brood", rule="stacks", amount=1)),
                   A("ally_dies", buff("strongest_ally", 1, 0), c=has_kw("brood"))]),
    "expansion1:power_sworn_vanguard": W(
        "When you summon an ally that costs 2 or less, grant it Oathbound.",
        "When you summon a champion, grant all allies Oathbound.",
        abilities=[summoned(kw(ALL, "oathbound"), c=is_champ())]),
    "expansion1:power_volley_drill": W(
        "Round Start: Volley 1.",
        "When you cast a spell, Volley 1.",
        abilities=[A("spell_cast", volley(1))]),
    "expansion1:power_war_horns": W(
        "When you summon an ally that costs 2 or less, grant it Warcry.",
        "Round End: Grant your weakest follower Warcry.",
        abilities=[RE(kw("weakest_ally_follower", "warcry"), c=HAS_ALLY)]),
    # ---------- The Hellbreak ----------
    "hellbreak:power_back_alley_deal": W(
        "Game Start: Conjure a Hellforged Arm.",
        "Game Start: Conjure a Hellforged Arm. When you equip an ally, Forge it 1.",
        abilities=[GS(conjure("equipment", subtype="arm")), A("ally_equipped", forge(EV, 1))]),
    "hellbreak:power_crack_in_the_road": W(
        "Round Start: Deal 1 to the strongest enemy.",
        "When an ally kills a unit, deal 1 to the strongest enemy.",
        abilities=[A("ally_kills", dmg("strongest_enemy", 1), c=HAS_ENEMY)]),
    "hellbreak:power_neon_rain": W(
        "Round Start: Grant your weakest ally Elusive this round.",
        "Round End: Grant your weakest ally Elusive.",
        abilities=[RE(kw("weakest_ally", "elusive"), c=HAS_ALLY)]),
    "hellbreak:power_night_shift": W(
        "Round Start: Grant your strongest ally +1|+0.",
        "When an ally kills a unit, grant your strongest ally +1|+0.",
        abilities=[A("ally_kills", buff("strongest_ally", 1, 0))]),
    "hellbreak:power_quick_draw_holster": W(
        "When you equip an ally, grant it +0|+1.",
        "When you equip an ally, grant it Quick Attack this round and +0|+1.",
        abilities=[A("ally_equipped", rkw(EV, "quick_attack"), buff(EV, 0, 1))]),
}


# ---------- Direction 4: plain-number legendaries become rule-breakers (numbers kept) ----------
FIRST_PLAY = cmp(cnt("cards_played_round"), "==", 1)
POWER_REWRITES.update({
    "base:power_thousand_banners": W(
        "Round Start: Summon a Legion Soldier and grant your allies +1|+0 this round.",
        "Round buffs and keywords on allies stay for good. Round Start: Summon a Legion Soldier and grant "
        "allies +1|+0.",
        abilities=[GS(op("keyword_rule", keyword="buffs", rule="stay", amount=1)),
                   RS(summon("base:legion_soldier"), rbuff(ALL, 1, 0))]),
    "base:power_mana_wellspring": W(
        "Round Start: Refill 2 mana and gain 1 spell mana.",
        "Your spells deal double damage and drain double. Round Start: Refill 2 mana and gain 1 spell mana.",
        abilities=[GS(op("keyword_rule", keyword="spells", rule="double", amount=1)),
                   RS(refill(2), smana(1))]),
    "base:power_infinite_library": W(
        "Round Start: Draw 1. The newest card in your hand costs 2 less.",
        "Round Start: Draw 1. The newest card in hand costs 2 less. The first card you play each round returns "
        "as a copy.",
        abilities=[RS(draw(1), op("reduce_cost", cards="newest_hand_card", amount=2)),
                   A("card_played", op("copy_to_hand"), c=FIRST_PLAY)]),
    "base:power_gravekeepers_lantern": W(
        "Round End: Revive your most recently dead ally.",
        "The first ally to die each round comes straight back. Round End: Revive your most recently dead ally.",
        abilities=[A("ally_dies", revive(1), once=1),
                   A("round_end", revive(1), c=HAS_DEAD)]),
    "base:power_undying_ember": W(
        "When your Nexus first falls to half health, heal it 15 and Stun all enemies.",
        "The first blow that would destroy your Nexus leaves it at 1. At half health, heal it 15 and Stun "
        "all enemies (once).",
        abilities=[GS(op("keyword_rule", keyword="nexus", rule="shield", amount=1)),
                   A("nexus_half", heal("own_nexus", 15), op("stun", target="all_enemies"))]),
})


def kwr(keyword, rule, amount=1):
    return op("keyword_rule", keyword=keyword, rule=rule, amount=amount)


def echo(trigger):
    return op("echo", trigger=trigger, amount=1)


def ebuff(target, power, health, **kw):
    """A permanent buff that also reaches matching cards in hand and deck (Everywhere)."""
    return buff(target, power, health, everywhere=True, **kw)


CHAMPS = "ally_champions"
COST_6 = cmp(stat("cost", "event_unit"), ">=", 6)
POWER_REWRITES.update({
    "base:power_champions_ascent": W(
        "Round Start: Grant your champions Everywhere +2|+2 and Barrier this round.",
        "Allies with Barrier have +2|+0. Round Start: Grant your champions Everywhere +2|+2 and Barrier this round.",
        abilities=[GS(kwr("barrier", "power", 2)), RS(ebuff(CHAMPS, 2, 2), rkw(CHAMPS, "barrier"))]),
    "base:power_pantheon_gate": W(
        "When you summon a champion, grant all allies +2|+2 and Barrier this round.",
        "When you summon a champion, grant all allies Everywhere +2|+2 and Barrier this round.",
        abilities=[A("ally_summoned", ebuff(ALL, 2, 2), rkw(ALL, "barrier"), c=is_champ())]),
    "beyond:power_final_form_festival": W(
        "When your champion levels up, grant all allies +2|+2 and Barrier this round.",
        "Your level-up effects go off twice. When your champion levels up, grant all allies +2|+2 and Barrier this "
        "round.",
        abilities=[GS(echo("champion_levels_up")),
                   A("champion_levels_up", buff(ALL, 2, 2), rkw(ALL, "barrier"))]),
    "base:power_giants_footfall": W(
        "When you summon an ally that costs 5 or more, grant it +4|+4 and Overwhelm, and draw 1.",
        "Your Overwhelm deals 2 more. When you summon an ally that costs 5+, grant it +4|+4 and Overwhelm, and draw 1.",
        abilities=[GS(kwr("overwhelm", "extra", 2)),
                   A("ally_summoned", buff(EV, 4, 4), kw(EV, "overwhelm"), draw(1),
                     c=cmp(stat("cost", "event_unit"), ">=", 5))]),
    "base:power_colossus_engine": W(
        "Round Start: Units in your hand cost 1 less.",
        "Round Start: Units in your hand cost 1 less. Your allies that cost 6+ arrive with Titanic and Overwhelm.",
        abilities=[RS(op("reduce_cost", cards="hand_units", amount=1)),
                   A("ally_summoned", kw(EV, "titanic"), kw(EV, "overwhelm"), c=COST_6)]),
    "beyond:power_sun_god_ascendant": W(
        "Round Start: Gain 2 spell mana and grant your strongest ally +2|+2.",
        "Your Round Start effects go off twice. Round Start: Gain 2 spell mana and grant your strongest ally +2|+2.",
        abilities=[GS(echo("round_start")), RS(smana(2), buff("strongest_ally", 2, 2))]),
    "beyond:power_the_world_awakes": W(
        "Round Start: Grant all allies +1|+1. When you summon a Titan, grant it Overwhelm.",
        "Round Start: Grant all allies Everywhere +1|+1. When you summon a Titan, grant it Overwhelm.",
        abilities=[RS(ebuff(ALL, 1, 1)), A("ally_summoned", kw(EV, "overwhelm"), c=TITAN)]),
    "beyond:power_mother_lode": W(
        "Round Start: Refill 1 mana, gain 1 spell mana and grant your champions Everywhere +1|+1.",
        "Battles pay 50% more gold. Round Start: Refill 1 mana, gain 1 spell mana and grant your champions "
        "Everywhere +1|+1.",
        abilities=[RS(refill(1), smana(1), ebuff(CHAMPS, 1, 1))], run={"gold_percent": 50}),
    "base:power_clockmakers_heart": W(
        "Round Start: Advance your landmarks 1. When an allied countdown ends, grant your allies +2|+2.",
        "Your countdown-end effects go off twice. Round Start: Advance your landmarks 1. When a countdown ends, "
        "allies get +2|+2.",
        abilities=[GS(echo("ally_countdown_completes")),
                   RS(advance(1)),
                   A("ally_countdown_completes", buff(ALL, 2, 2))]),
    "expansion1:power_wheel_of_ages": W(
        "Game Start: Start the Wheel of seasons. When it turns, grant your allies +2|+2.",
        "Game Start: Start the Wheel of seasons; your season-turn effects go off twice. When it turns, grant "
        "allies +2|+2.",
        abilities=[GS(op("season", amount=1), echo("season_turns")), A("season_turns", buff(ALL, 2, 2))]),
    "beyond:power_showstopper": W(
        "When one of your Balloons pops, grant all allies +1|+1.",
        "Your Balloon-pop effects go off twice. When one of your Balloons pops, grant all allies +1|+1.",
        abilities=[GS(echo("balloon_pops")), A("balloon_pops", buff(ALL, 1, 1))]),
    "base:power_thieves_guildmark": W(
        "Round Start: Filch the enemy's top card. When you steal, allies get +2|+0 this round.",
        "Your steal effects go off twice. Round Start: Filch the enemy's top card. When you steal, allies get +2|+0 "
        "this round.",
        abilities=[GS(echo("you_steal")), RS(op("steal_card", **{"from": "deck", "amount": 1})),
                   A("you_steal", rbuff(ALL, 2, 0))]),
    "beyond:power_eternal_dynasty": W(
        "When you summon an ally, grant it Deathless. When an ally refuses death, grant it +2|+2.",
        "Your refuse-death effects go off twice. Allies arrive with Deathless. When one refuses death, grant it +2|+2.",
        abilities=[GS(echo("ally_refuses_death")), A("ally_summoned", kw(EV, "deathless")),
                   A("ally_refuses_death", buff(EV, 2, 2))]),
    "astra_elight:power_eternal_light": W(
        "Round Start: Heal your Nexus 3 and grant all allies Barrier this round.",
        "Each hit on your Nexus is 1 smaller. Round Start: Heal your Nexus 3 and grant all allies Barrier this round.",
        abilities=[GS(kwr("nexus", "tough", 1)), RS(heal("own_nexus", 3), rkw(ALL, "barrier"))]),
})


# ---------- Direction 7: fewer "Round Start" openers (an event of their own, at least as often) ----------
FOE_UNIT = [card_type("unit"), cmp(count("enemies"), ">=", 1)]
POWER_REWRITES.update({
    "astra_torment:power_tormentors_lash": W(
        "Round Start: Deal 1 to the weakest enemy.",
        "When an ally attacks or blocks, deal 1 to the weakest enemy.",
        abilities=[A("ally_attacks", dmg("weakest_enemy", 1)), A("ally_blocks", dmg("weakest_enemy", 1))]),
    "base:power_battle_hymn": W(
        "Round Start: Grant your strongest ally Warcry.",
        "When you summon an ally, grant your strongest ally Warcry.",
        abilities=[summoned(kw("strongest_ally", "warcry"))]),
    "base:power_carrion_feast": W(
        "Round Start: Grant your weakest ally Scavenger.",
        "When an ally dies, grant your weakest ally Scavenger.",
        abilities=[A("ally_dies", kw("weakest_ally", "scavenger"), c=HAS_ALLY)]),
    "base:power_fog_cloak": W(
        "Round Start: Grant your weakest ally Elusive.",
        "When an ally blocks, grant your weakest ally Elusive.",
        abilities=[A("ally_blocks", kw("weakest_ally", "elusive"))]),
    "base:power_kindling": W(
        "Round Start: Deal 2 to a random enemy.",
        "When your opponent plays a unit, deal 2 to a random enemy.",
        abilities=[A("enemy_plays", dmg("random_enemy", 2), c=FOE_UNIT)]),
    "base:power_rift_seep": W(
        "Round Start: Corrupt a random enemy.",
        "When your opponent plays a unit, Corrupt it.",
        abilities=[A("enemy_plays", kw(EV, "corrupted"), c=FOE_UNIT)]),
    "base:power_twinned_fangs": W(
        "Round Start: Grant your strongest ally Double Attack this round.",
        "When an ally with 5 or more Power attacks, grant it Double Attack this round.",
        abilities=[A("ally_attacks", rkw(EV, "double_attack"), c=cmp(stat("power", "event_unit"), ">=", 5))]),
    "beyond:power_high_noon": W(
        "Round Start: Deal 1 to the strongest enemy and grant your strongest ally +1|+0 this round.",
        "When an ally attacks, deal 1 to the strongest enemy and grant the attacker +1|+0 this round.",
        abilities=[A("ally_attacks", dmg("strongest_enemy", 1), rbuff(EV, 1, 0))]),
    "expansion1:power_gallop_spurs": W(
        "Round Start: Add 1 Gallop.",
        "When an ally attacks, add 1 Gallop.",
        abilities=[A("ally_attacks", op("add_counter", counter="gallops", amount=1))]),
    "expansion1:power_tailors_eye": W(
        "Round Start: Outfit a random ally with a common item.",
        "When you summon a follower, outfit it with a common item.",
        abilities=[summoned(op("outfit", target=EV, rarity="common"), c=not_(is_champ()))]),
    "hellbreak:power_demon_blood_drip": W(
        "Round Start: Give your strongest ally 1 Infused.",
        "When an ally kills a unit, give it 1 Infused.",
        abilities=[A("ally_kills", stacks(EV, "hellbreak:infused", 1))]),
    "beyond:power_carrion_crows": W(
        "Round Start: Grant your weakest ally Carrion.",
        "When an enemy dies, grant your weakest ally Carrion.",
        abilities=[A("enemy_dies", kw("weakest_ally", "beyond:carrion"), c=HAS_ALLY)]),
    "base:power_thornwall_seeds": W(
        "Round Start: Give your weakest ally 1 Thorns.",
        "When an ally survives damage, give it 1 Thorns.",
        abilities=[A("ally_survives_damage", stacks(EV, "thorns", 1))]),
    "base:power_tinderbox": W(
        "Round Start: Give your strongest ally 1 Ember.",
        "When an ally attacks, give it 1 Ember.",
        abilities=[A("ally_attacks", stacks(EV, "ember", 1))]),
    "astra_elight:power_halo_ward": W(
        "Round Start: Grant your strongest ally Barrier this round.",
        "When an ally attacks or blocks, grant your strongest ally Barrier this round.",
        abilities=[A("ally_attacks", rkw("strongest_ally", "barrier")), A("ally_blocks", rkw("strongest_ally", "barrier"))]),
    "beyond:power_zero_patient": W(
        "Round Start: Give the strongest enemy Virus.",
        "When your opponent plays a unit, give it Virus.",
        abilities=[A("enemy_plays", kw(EV, "beyond:virus"), op("add_counter", counter="infections", amount=1), c=FOE_UNIT)]),
})
