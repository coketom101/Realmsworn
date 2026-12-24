"""Dynamic stars of Expansion 1, the regional champions (see __init__.py)."""
from star_dynamic.core import *  # noqa: F401,F403

E = "expansion1:"


def late(n):
    return {"type": "round_at_least", "value": n}


STARS = {
    E + "champ_annis": {
        1: P("Whenever an enemy attacks, the water stirs: your copies get +1|+0.",
             A("enemy_attacks", buff("all_allies", 1, 0, with_keyword=E + "distorted"))),
        3: P("Every 3rd time, the original forgets itself: Silence it.",
             RS(ctr("annis_tide"), cond=FOE), full("annis_tide", 3, op("silence", target="strongest_enemy"))),
        4: P("Every 3rd enemy that dies feeds the mirror: draw 1 and grant your champions +2|+2.",
             M("enemy_dies", "annis_mirror", 3, draw(1), buff("ally_champions", 2, 2))),
        6: P("Then the tide pulls: every enemy gets -1|-0 for good.", RS(buff("all_enemies", -1, 0), cond=FOE)),
    },
    E + "champ_aurenne": {
        1: P("When you claim the Regalia, your strongest ally gets +2|+2.", A("regalia_claimed", buff("strongest_ally", 2, 2))),
        4: P("If the enemy holds it, choose your answer: a duel or a siege.",
             RS(pick(("Duel", "Deal 4 to the strongest enemy.", dmg("strongest_enemy", 4)),
                     ("Siege", "Grant all allies Challenger and +2|+0 this round.", tkw("all_allies", "challenger"), temp("all_allies", 2, 0))),
                cond=[{"type": "holds_regalia", "side": "enemy"}, FOE])),
    },
    E + "champ_aurick": {
        1: P("Every 3rd ally you summon joins in: your weakest ally gets +2|+2.",
             M("ally_summoned", "aurick_verse", 3, buff("weakest_ally", 2, 2))),
        3: P("With 3 or fewer, summon a Cabin Tenor instead.",
             RS(summon(E + "cabin_tenor"), cond=cmp(N("allies"), "<=", 3))),
        6: P("When a deepkin ally attacks, it gets Overwhelm this round.",
             A("ally_attacks", tkw("event_unit", "overwhelm"), cond=card_sub("deepkin"))),
    },
    E + "champ_averil": {
        3: P("At half health the steel turns white: charge 15% more.", A("nexus_damaged", op("charge_ultimate", amount=15), cond=nexus_low())),
        4: P("The metal keeps its heat: grant all allies +2|+1.", A("ultimate_used", buff("all_allies", 2, 1))),
        6: P("Every 3rd Ultimate burns the field clean: deal 5 to all enemies.",
             M("ultimate_used", "averil_candle", 3, dmg("all_enemies", 5))),
    },
    E + "champ_ruska": {
        4: P("Every 4th hit on the enemy Nexus, the pack runs again: Rally.", M("ally_strikes_nexus", "ruska_raid", 4, op("rally"))),
    },
    E + "champ_vexa": {
        3: P("Every 3rd kill the crowd throws roses: your Gladiators get +2|+1.",
             M("ally_kills", "vexa_roses", 3, buff("all_allies", 2, 1, with_subtype="gladiator"))),
        4: P("Every 6th Crowd, give them what they came for.",
             A("counter_added", pick(("Blood", "Deal 2 to all enemies.", dmg("all_enemies", 2)),
                                     ("Glory", "Grant your champions +3|+3.", buff("ally_champions", 3, 3)),
                                     ("An Encore", "Draw 2.", draw(2))), cond=step("crowd", 6))),
    },
    E + "champ_hrodna": {
        4: P("Every 3rd kill shakes the ground: grant all allies +1|+0 and Overwhelm.",
             M("ally_kills", "hrodna_quake", 3, buff("all_allies", 1, 0), kw("all_allies", "overwhelm"))),
    },
    E + "champ_aldric": {
        3: P("With 4 or more allies, form up: they get +0|+2 this round.",
             RS(temp("all_allies", 0, 2), cond=cmp(N("allies"), ">=", 4))),
    },
    E + "champ_hask": {
        3: P("Every 4th recruit, inspection: your Soldiers get +1|+1.",
             M("ally_summoned", "hask_inspection", 4, buff("all_allies", 1, 1, with_subtype="soldier"), cond=card_sub("soldier"))),
        4: P("The pair in front gets +1|+2 this round.",
             A("ally_attacks", temp("event_unit", 1, 2), cond=cmp(N("attackers"), "<=", 2))),
    },
    E + "champ_ulfra": {
        4: P("Every 8th Might tips the scales: deal 3 to the strongest enemy and it can't block this round.",
             A("counter_added", dmg("strongest_enemy", 3), tkw("strongest_enemy", "cant_block"), cond=[step("might", 8), FOE])),
    },
    E + "champ_isveig": {
        1: P("Every 3rd Frostbite spreads: Frostbite the strongest enemy too.",
             M("enemy_frostbitten", "isveig_spread", 3, frost("strongest_enemy"))),
        3: P("One that is already Frostbitten takes 2.", RE(dmg("frostbitten_enemies", 2), cond=FOE)),
        4: P("From Round 5 the cold comes indoors: they discard another and you heal 2.",
             RE(op("discard", amount=1, side="enemy", pick="random"), heal("own_nexus", 2), cond=late(5))),
        6: P("With 12 Frost, everything stops: Stun all enemies each Round Start.",
             RS(stun("all_enemies"), cond=[at_least("frost", 12), FOE])),
    },
    E + "champ_brynja": {
        6: P("Every 8th spell is a chorus: grant all allies +3|+3.", M("spell_cast", "brynja_chorus", 8, buff("all_allies", 3, 3))),
    },
    E + "champ_tharald": {
        1: P("When you cast a Rune, grant your weakest ally +1|+1.",
             A("spell_cast", buff("weakest_ally", 1, 1), cond=any_(*[card_is(E + "rune_of_" + r) for r in ("ash", "ice", "iron", "star", "wolf")]))),
        2: P("When you cast your first spell each round, heal your Nexus 2.",
             A("spell_cast", heal("own_nexus", 2), cond=cmp(C("spells_cast_round"), "==", 1))),
        3: P("Every 5th Rune, carve deeper: choose its line.",
             M("spell_cast", "tharald_line", 5,
               pick(("Ash", "Deal 3 to all enemies.", dmg("all_enemies", 3)), ("Ice", "Frostbite all enemies.", frost("all_enemies")),
                    ("Iron", "Grant all allies +0|+4.", buff("all_allies", 0, 4))),
               cond=any_(*[card_is(E + "rune_of_" + r) for r in ("ash", "ice", "iron", "star", "wolf")]))),
    },
    E + "champ_sigrun": {
        1: P("When you Foresee, your weakest ally gets +1|+0.", A("foreseen", buff("weakest_ally", 1, 0))),
        3: P("Every 3rd vision shows a battle won: grant all allies +1|+1.", M("foreseen", "sigrun_vision", 3, buff("all_allies", 1, 1))),
        6: P("If it is a unit, your allies get +1|+2 instead.",
             RS(buff("all_allies", 1, 2), cond={"type": "top_card_type", "card_type": "unit"})),
    },
    E + "champ_ignatia": {
        6: P("If you cast 4 or more, the fire feeds itself: draw 2.",
             RE(draw(2), cond=cmp(C("spells_cast_round"), ">=", 4), once_round=True)),
    },
    E + "champ_hadda": {
        1: P("When you summon a Construct, the clay is still wet: grant it +1|+1.",
             A("ally_summoned", buff("event_unit", 1, 1), cond=card_sub("construct"))),
        3: P("With 5 or more, they come out glazed: they get SpellShield.",
             RE(kw("all_allies", "spellshield", with_subtype="construct"), cond=cmp(SUB("construct"), ">=", 5))),
        4: P("When a Construct survives damage, it hardens: +1|+1.", A("ally_survives_damage", buff("event_unit", 1, 1), cond=card_sub("construct"))),
        6: P("With 4 or more, they march as one: Overwhelm this round.",
             RS(tkw("all_allies", "overwhelm", with_subtype="construct"), cond=cmp(SUB("construct"), ">=", 4))),
    },
    E + "champ_caldera": {
        1: P("Every 2nd round the pressure builds: deal 2 to the weakest enemy.",
             RS(ctr("caldera_pressure")), full("caldera_pressure", 2, when(FOE, dmg("weakest_enemy", 2)))),
        4: P("When one survives damage, the rock cools harder: it gets +1|+1.",
             A("ally_survives_damage", buff("event_unit", 1, 1), cond=has_kw(E + "fireproof"))),
    },
    E + "champ_garn": {
        1: P("When you equip an ally, it gets +1|+1.", A("ally_equipped", buff("event_unit", 1, 1))),
        3: P("Every 4th Forge vents steam: deal 1 to all enemies and draw 1.", M("ally_forged", "garn_steam", 4, dmg("all_enemies", 1), draw(1))),
        4: P("Every 3rd Quench, choose the edge.",
             M("spell_cast", "garn_edge", 3,
               pick(("Keen", "Your strongest ally gets Quick Attack and +2|+0.", kw("strongest_ally", "quick_attack"), buff("strongest_ally", 2, 0)),
                    ("Heavy", "Your strongest ally gets Overwhelm and +0|+3.", kw("strongest_ally", "overwhelm"), buff("strongest_ally", 0, 3))),
               cond=any_(card_is(E + "quench"), card_is(E + "hiss_and_steam"), card_is(E + "sootbeards_quench")))),
    },
    E + "champ_hulda": {
        1: P("When an enemy dies, its scrap is worth 1 spell mana.", A("enemy_dies", op("gain_spell_mana", amount=1))),
    },
    E + "champ_ambrel": {
        2: P("Every 5th card you play is a donation: refill 1 mana.", M("card_played", "ambrel_donation", 5, op("refill_mana", amount=1))),
    },
    E + "champ_pell": {
        3: P("Every 3rd test is a breakthrough: draw 1 and your strongest ally gets +3|+3.",
             M("ally_summoned", "pell_tests", 3, draw(1), buff("strongest_ally", 3, 3), cond=has_kw(E + "prototype"))),
        4: P("With 10 Iterations, refill 2 mana as well.",
             A("card_played", op("refill_mana", amount=2), cond=at_least("iterations", 10), once_round=True)),
        6: P("With 12 Iterations, they strike twice: Double Attack this round.",
             RS(tkw("all_allies", "double_attack", with_keyword=E + "prototype"), cond=at_least("iterations", 12))),
    },
    E + "champ_vosk": {
        1: P("When a champion of yours survives damage, it runs hotter: +2|+0.",
             A("ally_survives_damage", buff("event_unit", 2, 0), cond=is_champ())),
    },
    E + "champ_ilvane": {
        2: P("Round Start: Gain 1 more.", RS(op("gain_spell_mana", amount=1))),
        3: P("If you cast nothing in a round, the charge jumps: Round End: deal 3 to the strongest enemy.",
             RE(dmg("strongest_enemy", 3), cond=[cmp(C("spells_cast_round"), "==", 0), FOE])),
        4: P("Then lightning strikes: deal 2 to all enemies.",
             A("spell_cast", dmg("all_enemies", 2), cond=cmp(C("spells_cast_round"), "==", 3))),
    },
    E + "champ_selka": {
        1: P("When you play a Celestial, heal your Nexus 2.", A("card_played", heal("own_nexus", 2), cond=card_sub("celestial"))),
        2: P("Round Start: Gain 1 spell mana.", RS(op("gain_spell_mana", amount=1))),
        3: P("With fewer, the sky answers: conjure a Celestial.",
             RS(op("conjure", subtype="celestial"), cond=cmp(SUB("celestial"), "<=", 0), once_round=True)),
        4: P("Every 3rd Celestial aligns: grant all allies +2|+2.",
             M("card_played", "selka_align", 3, buff("all_allies", 2, 2), cond=card_sub("celestial"))),
        6: P("The pair burns bright: your Celestials get +1|+1.",
             A("card_played", buff("all_allies", 1, 1, with_subtype="celestial"), cond=card_sub("celestial"))),
    },
    E + "champ_teodric": {
        6: P("Every 3rd answer is a verdict: Stun the strongest enemy and deal 3 to it.",
             M("enemy_plays", "teodric_verdict", 3, stun("strongest_enemy"), dmg("strongest_enemy", 3), cond=card_type("spell"))),
    },
    E + "champ_grenna": {
        1: P("When you play a unit that costs 5 or more, grant it +2|+2.",
             A("card_played", buff("strongest_ally", 2, 2), cond=[card_type("unit"), cmp({"event_cost": True}, ">=", 5)])),
        6: P("Each Ring thickens the bark: Round Start: grant all allies +0|+1 per Ring.",
             RS(buff("all_allies", 0, C("rings")), cond=at_least("rings", 1))),
    },
    E + "champ_fen": {
        1: P("When an ally with Companion survives damage, it bites back: +1|+1.",
             A("ally_survives_damage", buff("event_unit", 1, 1), cond=has_kw(E + "companion"))),
        3: P("Every 3rd treat is one for you: heal your Nexus 3.",
             M("card_played", "fen_treats", 3, heal("own_nexus", 3), cond=card_is(E + "badger_treat"))),
        4: P("When it kills an enemy, it brings you something: refill 1 mana.",
             A("ally_kills", op("refill_mana", amount=1), cond=has_kw(E + "companion"))),
        6: P("If you have only 2 allies or fewer, the friends fight back to back: +2|+2 each Round Start.",
             RS(buff("all_allies", 2, 2), cond=[cmp(N("allies"), "<=", 2), ALLY])),
    },
    E + "champ_morel": {
        6: P("Every 6th ally to die, the wood takes one of theirs: kill the weakest enemy.",
             M("ally_dies", "morel_rot", 6, when(FOE, op("kill", target="weakest_enemy")))),
    },
    E + "champ_sabeth": {
        4: P("When a Rite or candle ends, deal 2 to all enemies.", A("ally_countdown_completes", dmg("all_enemies", 2))),
        6: P("Every 4th round a voice joins in: choose what it asks.",
             RS(ctr("sabeth_voice")),
             full("sabeth_voice", 4, pick(("Haste", "Advance your landmarks 2.", op("advance_countdown", target="all_ally_landmarks", amount=2)),
                                          ("Shelter", "Grant all allies +2|+4.", buff("all_allies", 2, 4)),
                                          ("Ruin", "Deal 4 to all enemies.", dmg("all_enemies", 4))))),
    },
    E + "champ_mordecai": {
        1: P("When you cast a spell, a drop runs: the strongest enemy gets -1|-0.",
             A("spell_cast", buff("strongest_enemy", -1, 0), cond=FOE)),
        6: P("With 10 Ink, also strike out the weakest enemy: Obliterate it.",
             RS(op("obliterate", target="weakest_enemy"), cond=[at_least("ink", 10), FOE])),
    },
    E + "champ_marisol": {
        2: P("Round Start: Heal it 1.", RS(heal("own_nexus", 1))),
        3: P("Every 3rd flood breaks the shore: deal 3 to all enemies.",
             M("nexus_overheals", "marisol_flood", 3, dmg("all_enemies", 3))),
    },
    E + "champ_wrack": {
        2: P("When an Ephemeral ally dies, heal your Nexus 1.", A("ally_dies", heal("own_nexus", 1), cond=has_kw("ephemeral"))),
        3: P("Every 4th wreck, the best plank floats: your strongest ally gets +3|+3.",
             M("ally_dies", "wrack_plank", 4, buff("strongest_ally", 3, 3))),
        4: P("What washes up is angry: Ephemeral allies you summon get +2|+0.",
             A("ally_summoned", buff("event_unit", 2, 0), cond=has_kw("ephemeral"))),
        6: P("When their deck runs low, the bell drowns them: with 10 washed up, all enemies get -2|-2.",
             RS(buff("all_enemies", -2, -2), cond=[at_least("washed_up", 10), FOE])),
    },
    E + "champ_thyra": {
        1: P("At 12 Meltwater the floes move: deal 1 to all enemies each Round Start.",
             RS(dmg("all_enemies", 1), cond=[at_least("meltwater", 12), FOE])),
        4: P("When a countdown of yours ends, what wakes is well rested: your strongest ally gets +2|+2.",
             A("ally_countdown_completes", buff("strongest_ally", 2, 2))),
        6: P("Every 5th Frostbite, he takes a step: Stun the strongest enemy and deal 4 to it.",
             M("enemy_frostbitten", "thyra_step", 5, stun("strongest_enemy"), dmg("strongest_enemy", 4))),
    },
    E + "champ_berengar": {
        3: P("Every 3rd blow brings the house down: Stun all enemies.",
             M("nexus_strikes_unit", "berengar_house", 3, stun("all_enemies"))),
        4: P("With 5 or more allies inside, they get +1|+2 each Round Start.",
             RS(buff("all_allies", 1, 2), cond=cmp(N("allies"), ">=", 5))),
    },
}
