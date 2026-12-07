"""Standalone 3-stars and signature item rules for Expansion 1's 27 champions (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring)."""
from star_rewrite import (A, GS, RS, RE, S, U, dmg, heal, buff, temp, kw, tkw, draw, gem, ctr, summon, frost, op, C,
                          N, cmp, at_least, card_type, has_kw, is_champ, not_)

ENEMY_UP = cmp(N("enemies"), ">=", 1)
DEBTS = {"add": [C("owes_blood"), C("owes_hunger"), C("owes_stone")]}

UNIQUE = {
    "expansion1:champ_wynn": U(
        S("Riding the Odds", "Round Start: Grant your allies +1|+0 this round for every 5 Fortune you have.",
          RS(temp("all_allies", {"div": [C("fortune"), 5]}, 0))),
        "When I strike the enemy Nexus: Add 3 Fortune and heal your Nexus 2.",
        A("on_nexus_strike", ctr("fortune", 3), heal("own_nexus", 2))),
    "expansion1:champ_twins": U(
        S("Twin Vigil", "Round End: Heal your champions fully and grant them +0|+2.",
          RE(heal("ally_champions", 99), buff("ally_champions", 0, 2))),
        "When I block: Grant me +2|+0 this round and add 1 Hunt.",
        A("on_block", temp("self", 2, 0), ctr("hunt", 1))),
    "expansion1:champ_orrin": U(
        S("Inked Wards", "Round Start: Deal 1 to all enemies for every 3 marks you have set.",
          RS(dmg("all_enemies", {"div": [C("marks"), 3]}), cond=at_least("marks", 3))),
        "When I attack: Gain 1 spell mana and heal your Nexus 2.",
        A("on_attack", op("gain_spell_mana", amount=1), heal("own_nexus", 2))),
    "expansion1:champ_severine": U(
        S("Usury", "Round End: Grant your strongest ally +1|+1 for each Debt you owe.",
          RE(buff("strongest_ally", DEBTS, DEBTS))),
        "When I kill a unit: Draw 1 and gain 1 spell mana.",
        A("on_kill", draw(1), op("gain_spell_mana", amount=1), once_round=True)),
    "expansion1:champ_nim": U(
        S("Lesson Learned", "When an enemy dies, your strongest ally takes its keywords.",
          A("enemy_dies", op("inherit", target="strongest_ally"))),
        "When I kill a unit: Grant me +2|+2.",
        A("on_kill", buff("self", 2, 2))),
    "expansion1:champ_sola": U(
        S("Living Graft", "Round End: Graft your weakest follower into your strongest other ally.",
          RE(op("graft", target="weakest_ally_follower", into="strongest_other_ally"))),
        "When I survive damage: Graft your weakest follower into me.",
        A("on_survive_damage", op("graft", target="weakest_ally_follower", into="self"))),
    "expansion1:champ_dagny": U(
        S("Gallop Onward", "Round End: If you attacked this round, add 1 Gallop and grant your allies +1|+0.",
          RE(ctr("gallops", 1), buff("all_allies", 1, 0), cond=at_least("attacks_round", 1))),
        "When I strike the enemy Nexus: Rally (once a round).",
        A("on_nexus_strike", op("rally"), per_round=1)),
    "expansion1:champ_quenna": U(
        S("Open Hunt", "Round Start: Deal 1 to every marked (Vulnerable) enemy.",
          RS(dmg("all_enemies", 1, with_keyword="vulnerable"))),
        "When I kill a unit: Gain 2 adventure gold.",
        A("on_kill", op("gain_gold", amount=2))),
    "expansion1:champ_juniper": U(
        S("Spring-Loaded", "When you play your 3rd card in a round, refill 1 mana and grant your allies +1|+1 this round.",
          A("card_played", op("refill_mana", amount=1), temp("all_allies", 1, 1), cond=cmp(C("cards_played_round"), "==", 3))),
        "When I attack: Grant me +1|+0 this round for each card you played this round.",
        A("on_attack", temp("self", C("cards_played_round"), 0))),
    "expansion1:champ_gilda": U(
        S("Shop Window", "Round Start: Outfit your weakest ally with an epic item.",
          RS(op("outfit", target="weakest_ally", rarity="epic"))),
        "When I attack: Hone my items 1.",
        A("on_attack", op("hone", target="self", amount=1))),
    "expansion1:champ_peregrine": U(
        S("Four-Leaf Morning", "Round Start: Roll a Talisman for one ally.",
          RS(op("talisman", count=1))),
        "When I attack: Gain 1 Luck and grant me +1|+0 this round.",
        A("on_attack", ctr("luck", 1), temp("self", 1, 0))),
    "expansion1:champ_agathe": U(
        S("Turncoat's Price", "When a unit crosses over to you, deal 2 to the enemy Nexus. The first time each round, also draw 1.",
          A("ally_joins", dmg("enemy_nexus", 2)), A("ally_joins", draw(1), once_round=True)),
        "When summoned: Grant the strongest enemy follower Fickle.",
        A("on_summon", kw("strongest_enemy_follower", "fickle"))),
    "expansion1:champ_dorrit": U(
        S("Shatterpoint", "When one of your Reflections shatters, heal your Nexus 2. The first time each round, also draw 1.",
          A("reflection_shatters", heal("own_nexus", 2)), A("reflection_shatters", draw(1), once_round=True)),
        "When I attack: I cast my Reflection.",
        A("on_attack", op("reflect", target="self"))),
    "expansion1:champ_wenna": U(
        S("Rumbling Below", "Round Start: The Wyrm stirs: the Din rises by 2.",
          RS(op("din", amount=2))),
        "When I strike the enemy Nexus: Frostbite the strongest enemy.",
        A("on_nexus_strike", frost("strongest_enemy"))),
    "expansion1:champ_corisande": U(
        S("Measured Gains", "When one of your Gambits comes true, gain 1 mana gem.",
          A("gambit_pays", gem())),
        "When summoned: Make a Gambit. If it comes true, grant your champions +2|+2.",
        A("on_summon", op("gambit", pay=[buff("ally_champions", 2, 2)]))),
    "expansion1:champ_tessaly": U(
        S("Bosun's Call", "When you play a Knot, deal 1 to all enemies.",
          A("knot_played", dmg("all_enemies", 1))),
        "When I attack: Knot your two cheapest cards in hand.",
        A("on_attack", op("knot", pick="cheapest"))),
    "expansion1:champ_sabine": U(
        S("Smoke and Daggers", "When one of your Masks shatters, deal 1 to the strongest enemy.",
          A("mask_shatters", dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        "When I attack: I summon a Mask of myself.",
        A("on_attack", op("masquerade", target="self", count=1))),
    "expansion1:champ_kesh": U(
        S("Downbeat", "Drumroll: Draw 2.",
          A("drumroll", draw(2), once_round=True)),
        "When I attack: Grant all attacking allies Quick Attack this round.",
        A("on_attack", tkw("attacking_allies", "quick_attack"))),
    "expansion1:champ_almer": U(
        S("Kind Weather", "When the Wheel turns, heal your Nexus 2 and your allies 1.",
          A("season_turns", heal("own_nexus", 2), heal("all_allies", 1))),
        "When summoned: Turn the Wheel one season.",
        A("on_summon", op("season", amount=1))),
    "expansion1:champ_tansy": U(
        S("Deep Pockets", "Round Start: If the enemy holds 4 or more cards, steal one from their hand.",
          RS(op("steal_card", **{"from": "hand", "amount": 1}), cond=cmp(N("enemy_hand"), ">=", 4))),
        "When I strike the enemy Nexus: Steal a card from the enemy hand.",
        A("on_nexus_strike", op("steal_card", **{"from": "hand", "amount": 1}))),
    "expansion1:champ_seren": U(
        S("Sharpened Will", "Round Start: Grant your champions +1|+0 for every 4 Spectral Blades you have called.",
          RS(buff("ally_champions", {"div": [C("volley_units"), 4]}, 0))),
        "When I strike: Grant your Blade allies +1|+0.",
        A("on_strike", buff("all_allies", 1, 0, with_subtype="blade"))),
    "expansion1:champ_brannoc": U(
        S("Spark Shower", "Round Start: Deal 1 to all enemies for every 4 keyword stacks your allies have gained this battle.",
          RS(dmg("all_enemies", {"div": [C("stacks_added"), 4]}), cond=at_least("stacks_added", 4))),
        "When I attack: Grant me 2 Sunder.",
        A("on_attack", op("add_stacks", target="self", keyword="sunder", amount=2))),
    "expansion1:champ_oriel": U(
        S("Compost", "When an enemy dies, grant your weakest ally 1 Bloom and +1|+1.",
          A("enemy_dies", op("add_stacks", target="weakest_ally", keyword="bloom", amount=1), buff("weakest_ally", 1, 1))),
        "Round Start: Grant me 1 Bloom.",
        A("round_start", op("add_stacks", target="self", keyword="bloom", amount=1))),
    "expansion1:champ_dain": U(
        S("Grudge Settled", "When a Rival is defeated, refill 1 mana. The first time each round, also draw 1.",
          A("on_rival_defeated", op("refill_mana", amount=1)), A("on_rival_defeated", draw(1), once_round=True)),
        "When I kill a unit: Heal your Nexus 2 and grant your other allies +1|+0.",
        A("on_kill", heal("own_nexus", 2), buff("other_allies", 1, 0))),
    "expansion1:champ_vessa": U(
        S("Brood Frenzy", "When a Broodling dies, grant all allies +1|+0 this round.",
          A("ally_dies", temp("all_allies", 1, 0), cond={"type": "event_card_is", "card": "base:broodling"})),
        "When I attack: Summon a Broodling.",
        A("on_attack", summon("base:broodling"))),
    "expansion1:champ_hallam": U(
        S("Oath Kept", "When an Oathbound ally attacks, grant it +1|+1 this round.",
          A("ally_attacks", temp("event_unit", 1, 1), cond=has_kw("oathbound"))),
        "When I attack: Add 1 Oath and heal all allies 1.",
        A("on_attack", ctr("oaths", 1), heal("all_allies", 1))),
    "expansion1:champ_ebba": U(
        S("Veterans of the Levy", "Round Start: Grant your allies with 2 or less Power +1|+1.",
          RS(buff("all_allies", 1, 1, max_power=2))),
        "When I block: Recruit a unit that costs 2 or less.",
        A("on_block", op("recruit", count=1, max_cost=2))),
}
