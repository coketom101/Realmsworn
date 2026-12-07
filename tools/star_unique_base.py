"""Standalone 3-stars and signature item rules for the base game's 40 champions (uniqueness step 4, Thomas 2026-12-07:
"each of the star powers unique to the champion and very powerful", the 3-star not tied to the 1-star).

tools/star_rewrite.py reads UNIQUE: the 1-star takes the old 3-star's bigger numbers, the 3-star below stands beside it
(its constellation node no longer replaces the 1-star), and the 5-star's signature item gains the rule after its stats
and keywords. `fix` swaps other stars that read like another champion's (tools/uniqueness_check.py).
"""
from star_rewrite import (A, GS, RS, RE, S, U, dmg, heal, drain, buff, temp, kw, tkw, draw, gem, ctr, summon, stun,
                          op, C, N, SUB, cmp, at_least, card_type, card_sub, has_kw, is_champ, not_, any_, here)

ENEMY_UP = cmp(N("enemies"), ">=", 1)



UNIQUE = {
    # ---------------------------------------------------------------- Crimson Reach
    "base:champ_veyra": U(
        S("Red Reprisal", "When an ally survives damage, deal 1 to the weakest enemy.",
          A("ally_survives_damage", dmg("weakest_enemy", 1), cond=ENEMY_UP)),
        "When I survive damage: Grant all allies +1|+0.",
        A("on_survive_damage", buff("all_allies", 1, 0))),
    "base:champ_kael": U(
        S("Thrown to the Crowd", "When an enemy dies, grant your champions +1|+0. When an ally kills a unit, heal your Nexus 1.",
          A("enemy_dies", buff("ally_champions", 1, 0)), A("ally_kills", heal("own_nexus", 1))),
        "When I kill a unit: Heal me fully and grant me Barrier this round.",
        A("on_kill", heal("self", 99), tkw("self", "barrier"))),
    "base:champ_grask": U(
        S("Wrath Unleashed", "When a champion of yours survives damage, deal 1 to all enemies and add 1 Rage.",
          A("ally_survives_damage", dmg("all_enemies", 1), ctr("rage", 1), cond=is_champ())),
        "When I attack: Add 1 Rage and grant all attacking allies Overwhelm this round.",
        A("on_attack", ctr("rage", 1), tkw("attacking_allies", "overwhelm"))),
    "base:champ_aldous": U(
        S("Collateral", "Round End: If your Nexus has less Health than the enemy Nexus, drain 2 from it.",
          RE(drain("enemy_nexus", 2), cond=cmp({"nexus": "own"}, "<", {"nexus": "enemy"}))),
        "When I strike the enemy Nexus: Add 2 Toll and draw 1.",
        A("on_nexus_strike", ctr("toll", 2), draw(1), once_round=True)),
    "base:champ_varek": U(
        S("Ashen Duel", "Round Start: Your strongest ally duels the strongest enemy. If it wins, add 1 Pride.",
          RS(op("duel", target="strongest_enemy", fighter="strongest_ally", on_win=[ctr("pride", 1)]), cond=ENEMY_UP)),
        "When I kill a unit: Add 2 Pride and grant me +1|+1.",
        A("on_kill", ctr("pride", 2), buff("self", 1, 1))),
    # ---------------------------------------------------------------- Iron Dominion
    "base:champ_sorvane": U(
        S("Iron Reprisal", "When an ally dies, deal 2 to the strongest enemy.",
          A("ally_dies", dmg("strongest_enemy", 2), cond=ENEMY_UP)),
        "Round Start: Grant your Soldiers +1|+1.",
        A("round_start", buff("all_allies", 1, 1, with_subtype="soldier"))),
    "base:champ_tova": U(
        S("Line Breakers", "When an ally attacks beside 2 or more others, grant it Quick Attack this round.",
          A("ally_attacks", tkw("event_unit", "quick_attack"), cond=cmp(N("attackers"), ">=", 3))),
        "When I attack: Grant all attacking allies +1|+0 this round and add 1 Command.",
        A("on_attack", temp("attacking_allies", 1, 0), ctr("command", 1))),
    # ---------------------------------------------------------------- Frostmere
    "base:champ_ysolde": U(
        S("Rime Lance", "When you Frostbite an enemy, deal 1 to it.",
          A("enemy_frostbitten", dmg("event_unit", 1))),
        "When summoned: Advance your landmarks 2.",
        A("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=2))),
    "base:champ_rhoswen": U(
        S("Watch Fires", "When an ally blocks, deal 1 to the enemy Nexus. The first time each round, also draw 1.",
          A("ally_blocks", dmg("enemy_nexus", 1)), A("ally_blocks", draw(1), once_round=True)),
        "When I block: Heal all allies 2.",
        A("on_block", heal("all_allies", 2))),
    "base:champ_garrow": U(
        S("Avalanche Charge", "When an ally attacks alone, deal 2 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 2), cond=cmp(N("attackers"), "==", 1))),
        "When I strike the enemy Nexus: Heal me fully and add 1 Vigil.",
        A("on_nexus_strike", heal("self", 99), ctr("vigil", 1))),
    "base:champ_kettu": U(
        S("Mountain Quake", "When you play a unit that costs 6 or more, it shakes the ground: deal 2 to all enemies.",
          A("card_played", dmg("all_enemies", 2), cond=[card_type("unit"), cmp({"event_cost": True}, ">=", 6)])),
        "Round Start: Grant me +1|+1.",
        A("round_start", buff("self", 1, 1))),
    # ---------------------------------------------------------------- Gearhaven
    "base:champ_tamsin": U(
        S("Clock Strikes Three", "When you cast your third spell each round, deal 3 to all enemies.",
          A("spell_cast", dmg("all_enemies", 3), cond=cmp(C("spells_cast_round"), "==", 3))),
        "When I attack: Deal 1 to the enemy Nexus for each spell you cast this round.",
        A("on_attack", dmg("enemy_nexus", C("spells_cast_round")))),
    "base:champ_specimen_v": U(
        S("Graft Harvest", "When an ally dies, your champions take its keywords.",
          A("ally_dies", op("inherit", target="ally_champions"), cond=not_(is_champ()))),
        "When I kill a unit: Add 1 Assimilated and grant me +1|+1.",
        A("on_kill", ctr("assimilated", 1), buff("self", 1, 1))),
    "base:champ_skarn": U(
        S("Treasure in the Heap", "When you discard a card, grant your strongest ally +1|+0 for each mana it cost.",
          A("card_discarded", buff("strongest_ally", {"event_cost": True}, 0))),
        "When I attack: Discard your cheapest card, then draw 1.",
        A("on_attack", op("discard", amount=1, pick="cheapest"), draw(1), once_round=True)),
    "base:champ_idris": U(
        S("Burned Index", "Round End: If your opponent holds 4 or more cards, they discard one at random.",
          RE(op("discard", amount=1, pick="random", side="enemy"), cond=cmp(N("enemy_hand"), ">=", 4))),
        "When I strike the enemy Nexus: Your opponent discards their top 3 cards.",
        A("on_nexus_strike", op("mill", amount=3, side="enemy"))),
    "base:champ_liesl": U(
        S("Patchwork", "When you create a card, grant it +1|+1 if it is a unit.",
          A("card_created", op("buff_hand", cards="newest_hand_card", power=1, health=1), cond=card_type("unit"))),
        "When I attack: Conjure a spell that costs 2 or less.",
        A("on_attack", op("conjure", card_type="spell", max_cost=2))),
    # ---------------------------------------------------------------- Cinderholt
    "base:champ_orla": U(
        S("Hand-Me-Down", "When you equip an ally, heal it fully. When an equipped ally dies, its equipment passes to your strongest ally, which gets +1|+1.",
          A("ally_equipped", heal("event_unit", 99)),
          A("ally_dies", op("pass_equipment", target="strongest_ally", power=1, health=1))),
        "When I attack: Grant your equipped allies +1|+1 this round.",
        A("on_attack", temp("all_equipped_allies", 1, 1))),
    "base:champ_hessa": U(
        S("Sparks Fly", "When you Forge an ally, deal 1 to the strongest enemy.",
          A("ally_forged", dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        "When I strike: Forge me 1.",
        A("on_strike", op("forge", target="self", amount=1))),
    "base:champ_sefa": U(
        S("Dawn Kindling", "Round Start: Revive your most recently dead ally. It is Ephemeral.",
          RS(op("revive", count=1, ephemeral=True), cond=cmp(N("dead_allies"), ">=", 1))),
        "When summoned: Revive your most recently dead ally.",
        A("on_summon", op("revive", count=1))),
    "base:champ_vesna": U(
        S("Paper Storm", "When you discard a spell, deal 1 to all enemies.",
          A("card_discarded", dmg("all_enemies", 1), cond=card_type("spell"))),
        "When I attack: Grant me +1|+0 this round for every 2 cards you have discarded.",
        A("on_attack", temp("self", {"div": [C("cards_discarded"), 2]}, 0))),
    # ---------------------------------------------------------------- Hollowfen
    "base:champ_corvin": U(
        S("Pale Ferry", "Round Start: Kill your weakest follower and grant your champions +2|+2.",
          RS(op("kill", target="weakest_ally_follower"), buff("ally_champions", 2, 2))),
        "When I kill a unit: Revive your most recently dead ally.",
        A("on_kill", op("revive", count=1)),
        fix={2: S("Ferry Toll", "Game Start: Gain 1 mana gem. When an enemy dies, grant your weakest ally +1|+1.",
                  GS(gem()), A("enemy_dies", buff("weakest_ally", 1, 1)))}),
    "base:champ_gorm": U(
        S("Second Helping", "Round End: Gorm eats every Morsel you have: heal your Nexus 1 for each, then they die.",
          RE(heal("own_nexus", SUB("morsel")), op("kill", target="all_allies", with_subtype="morsel"),
             cond=[here("base:gorm"), cmp(SUB("morsel"), ">=", 1)])),
        "When I strike: Summon a Morsel.",
        A("on_strike", summon("base:morsel"))),
    "base:champ_velzhar": U(
        S("Hollow Gaze", "Round Start: Corrupted enemies get -1|-0 for good.",
          RS(buff("all_enemies", -1, 0, with_keyword="corrupted"))),
        "When I attack: Corrupt every enemy with 2 or less Power.",
        A("on_attack", kw("all_enemies", "corrupted", max_power=2))),
    "base:champ_mordaunt": U(
        S("Night Terrors", "Round End: Deal 2 to every Stunned enemy.",
          RE(dmg("stunned_enemies", 2))),
        "When I strike the enemy Nexus: Stun the strongest enemy.",
        A("on_nexus_strike", stun("strongest_enemy"))),
    "base:champ_rosalind": U(
        S("Chorus Line", "When you play a unit, grant your other allies +1|+0 this round.",
          A("card_played", temp("other_allies", 1, 0), cond=card_type("unit"))),
        "Round Start: Add 1 Harmony and heal me 2.",
        A("round_start", ctr("harmony", 1), heal("self", 2))),
    # ---------------------------------------------------------------- Saltspire
    "base:champ_nerra": U(
        S("Riptide Haul", "Round End: If an ally struck the enemy Nexus this round, draw 1 and grant your Elusive allies +1|+1.",
          RE(draw(1), buff("all_allies", 1, 1, with_keyword="elusive"), cond=at_least("nexus_strikes_round", 1))),
        "When I attack: Grant your weakest ally Elusive this round.",
        A("on_attack", tkw("weakest_ally", "elusive"))),
    "base:champ_hesper": U(
        S("Spark Gap", "Round End: Deal 1 to the strongest enemy for every 3 Charge you have.",
          RE(dmg("strongest_enemy", {"div": [C("charge"), 3]}), cond=ENEMY_UP)),
        "When I attack: Add 2 Charge.",
        A("on_attack", ctr("charge", 2))),
    "base:champ_corra": U(
        S("Hoarder's Scales", "When you draw a card, grant your champions +0|+1.",
          A("card_drawn", buff("ally_champions", 0, 1))),
        "When I attack: Draw 1.",
        A("on_attack", draw(1), once_round=True)),
    "base:champ_anselm": U(
        S("Ebb and Return", "Round End: Recall your weakest follower. It costs 1 less.",
          RE(op("recall", target="weakest_ally_follower"), op("reduce_cost", cards="newest_hand_card", amount=1))),
        "When summoned: Grant your other allies +1|+1.",
        A("on_summon", buff("other_allies", 1, 1))),
    "base:champ_oswin": U(
        S("Crushing Depths", "When an ally with Deep attacks, grant it +2|+0 and Overwhelm this round.",
          A("ally_attacks", temp("event_unit", 2, 0), tkw("event_unit", "overwhelm"), cond=has_kw("deep"))),
        "When summoned: Toss 3 and draw 1.",
        A("on_summon", op("toss", amount=3), draw(1))),
    # ---------------------------------------------------------------- Starweald
    "base:champ_kaito": U(
        S("Disciples", "When you summon a Monk, grant it +1|+1 and add 1 Ascension.",
          A("ally_summoned", buff("event_unit", 1, 1), ctr("ascension", 1), cond=card_sub("monk"))),
        "When I strike: Heal your Nexus 2.",
        A("on_strike", heal("own_nexus", 2))),
    "base:champ_mirela": U(
        S("Star Chart", "When you Foresee, the costliest card in your hand costs 1 less.",
          A("foreseen", op("reduce_cost", cards="costliest_hand_card", amount=1))),
        "When I attack: Foresee 2.",
        A("on_attack", op("foresee", amount=2))),
    "base:champ_lio": U(
        S("Refrain", "When you cast your second spell each round, grant your champions +2|+2.",
          A("spell_cast", buff("ally_champions", 2, 2), cond=cmp(C("spells_cast_round"), "==", 2))),
        "When I attack: Gain 2 spell mana.",
        A("on_attack", op("gain_spell_mana", amount=2))),
    "base:champ_caius": U(
        S("Splinter", "When you cast a spell that costs 3 or more, deal 2 to all enemies.",
          A("spell_cast", dmg("all_enemies", 2), cond=cmp({"event_cost": True}, ">=", 3))),
        "When I strike the enemy Nexus: Gain 1 spell mana and add 1 Refraction.",
        A("on_nexus_strike", op("gain_spell_mana", amount=1), ctr("refractions", 1)),
        fix={2: S("Prism Bloom", "Game Start: Gain 1 mana gem. Round Start: Gain 1 spell mana.",
                  GS(gem()), RS(op("gain_spell_mana", amount=1))),
             4: S("Lens Storm", "Spells you create cost 2 less.",
                  A("card_created", op("reduce_cost", cards="newest_hand_card", amount=2), cond=card_type("spell")))}),
    "base:champ_ilse": U(
        S("Lark's Strike", "When you play your first card each round, deal 2 to the strongest enemy.",
          A("card_played", dmg("strongest_enemy", 2), cond=[cmp(C("cards_played_round"), "==", 1), ENEMY_UP])),
        "When I strike the enemy Nexus: Add 1 Dawn and draw 1.",
        A("on_nexus_strike", ctr("dawns", 1), draw(1), once_round=True)),
    # ---------------------------------------------------------------- Thornwild
    "base:champ_tibbet": U(
        S("Warren Wardens", "When a Thistling dies, grant your Thistlings +1|+1.",
          A("ally_dies", buff("all_allies", 1, 1, with_subtype="thistling"), cond=card_sub("thistling"))),
        "When I attack: Grant your Thistlings +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_subtype="thistling"))),
    "base:champ_oren": U(
        S("Spirit Kin", "When an ally with Quick Attack, Elusive or Tough attacks, grant it +1|+1 this round.",
          A("ally_attacks", temp("event_unit", 1, 1), cond=any_(has_kw("quick_attack"), has_kw("elusive"), has_kw("tough")))),
        "When I attack: Grant me +1|+1 and add 1 mask worn.",
        A("on_attack", buff("self", 1, 1), ctr("masks_worn", 1))),
    "base:champ_brisa": U(
        S("Shared Hearth", "Round Start: Heal your Nexus 1 for each ally you have.",
          RS(heal("own_nexus", N("allies")))),
        "When summoned: Heal all allies fully.",
        A("on_summon", heal("all_allies", 99))),
    "base:champ_hollis": U(
        S("Foundations", "When your landmark is destroyed, grant all allies +1|+1. The first time each round, also draw 1.",
          A("landmark_destroyed", buff("all_allies", 1, 1)), A("landmark_destroyed", draw(1), once_round=True)),
        "When I attack: Grant me +1|+1 for each landmark you have.",
        A("on_attack", buff("self", N("landmarks"), N("landmarks")))),
    "base:champ_maren": U(
        S("River Blessing", "Round Start: Heal your weakest ally fully and grant it +0|+2.",
          RS(heal("weakest_ally", 99), buff("weakest_ally", 0, 2))),
        "When I strike the enemy Nexus: Heal your Nexus 3.",
        A("on_nexus_strike", heal("own_nexus", 3))),
}
