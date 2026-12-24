"""Dynamic stars of the three Astralab packs (see __init__.py)."""
from star_dynamic.core import *  # noqa: F401,F403

J = "astra_elight:judgement_keyword"
HAL = "hallowed"


def awaken(n):
    """Awakening n: Eternus costs n less, wherever he is."""
    return op("reduce_cost", card="astra_rev:rev_eternus", cards="hand", deck=True, amount=n)


STARS = {
    # ------------------------------------------------------------------------------------------- Eternal Light
    "astra_elight:champ_elight_aurelian": {
        3: P("Every 5th card you draw calls the court to order: your allies with Judgement get +1|+1.",
             M("card_drawn", "aurelian_court", 5, buff("all_allies", 1, 1, with_keyword=J))),
        4: P("Every 6th verdict is final: Obliterate the weakest enemy.",
             M("ally_attacks", "aurelian_verdict", 6, when(FOE, op("obliterate", target="weakest_enemy")), cond=has_kw(J))),
        6: P("When your Nexus is full, the light turns outward: Round Start: deal 2 to all enemies.",
             RS(dmg("all_enemies", 2), cond=[cmp({"nexus": "own"}, ">=", {"nexus_max": "own"}), FOE])),
    },
    "astra_elight:champ_odile": {
        4: P("Every 4th toll wakes the crypt: revive your 2 last dead allies.",
             A("counter_added", op("revive", count=2), cond=step("tolls", 4))),
        6: P("At 8 tolls, your Hallowed allies are Deathless.",
             RS(kw("all_allies", "deathless", with_keyword=HAL), cond=at_least("tolls", 8))),
    },
    "astra_elight:champ_benedikt": {
        2: P("When you equip an ally, heal your Nexus 2.", A("ally_equipped", heal("own_nexus", 2))),
        3: P("Every 4th equip, a saint's hand guides it: your equipped allies get +2|+2.",
             M("ally_equipped", "benedikt_saints", 4, buff("all_equipped_allies", 2, 2))),
        4: P("Round Start: With 3 heirlooms passed on, all allies get +1|+1 and Tough.",
             RS(buff("all_allies", 1, 1), kw("all_allies", "tough"), cond=at_least("equipment_passed", 3))),
    },
    "astra_elight:champ_ysmeine": {
        4: P("Every 4th Verse, choose the harmony: high, low or full.",
             A("counter_added", pick(("High", "Grant all allies +2|+0 and Quick Attack this round.", buff("all_allies", 2, 0), tkw("all_allies", "quick_attack")),
                                     ("Low", "Grant all allies +0|+3.", buff("all_allies", 0, 3)),
                                     ("Full", "Draw 1 and refill 2 mana.", draw(1), op("refill_mana", amount=2))), cond=step("verse", 4))),
        6: P("The third Crescendo and every one after also Rallies.",
             A("counter_added", op("rally"), cond=[step("crescendos", 1), at_least("crescendos", 3)])),
    },
    "astra_elight:champ_lumen": {
        1: S("First Light", "Game Start: Play an Unlit Beacon and add 1 Beacon lit toward my level-up. Round Start: Advance your Beacons 2.",
             GS(summon("astra_elight:unlit_beacon"), ctr("countdowns_completed", 1)),
             RS(op("advance_countdown", target="all_ally_landmarks", amount=2))),
        4: P("A lamp with nothing to shield burns: with 2 or fewer allies, it deals 3 to all enemies.",
             A("ally_countdown_completes", dmg("all_enemies", 3), cond=cmp(N("allies"), "<=", 2))),
    },
    "astra_elight:champ_celestine": {
        4: P("Every 7th Anoint fills the font: the units in your hand get +2|+2.",
             A("counter_added", op("buff_hand", cards="hand_units", power=2, health=2), cond=step("anoints", 7))),
    },
    "astra_elight:champ_aldwin": {
        2: P("Round Start: The gauntlet is thrown: Vulnerable goes to the weakest enemy this round.", RS(tkw("weakest_enemy", "vulnerable"), cond=FOE)),
        4: P("Every 5th broken Barrier the wall re-forms: grant all allies Barrier and +1|+1.",
             M("ally_barrier_breaks", "aldwin_wall", 5, kw("all_allies", "barrier"), buff("all_allies", 1, 1))),
    },
    "astra_elight:champ_mirabel": {
        2: P("Round Start: The road is kind to light feet: with 3 or fewer cards in hand, they get +1|+1.",
             RS(buff("ally_champions", 1, 1), cond=cmp(N("hand"), "<=", 3))),
        3: S("Light Pack", "Round End: If you have 2 cards or fewer in hand, draw 1 and grant all allies +0|+1.",
             RE(draw(1), buff("all_allies", 0, 1), cond=cmp(N("hand"), "<=", 2), once_round=True)),
        4: P("Every 3rd kept Vow, the road gives back: draw 2 and refill 2 mana.",
             A("counter_added", draw(2), op("refill_mana", amount=2), cond=step("vows_kept", 3))),
    },
    "astra_elight:champ_seraphine": {
        2: P("Round Start: Heal your Nexus 2.", RS(heal("own_nexus", 2))),
        4: P("Every 3rd time, a wing unfolds: grant all allies Barrier.",
             M("nexus_overheals", "seraphine_wings", 3, kw("all_allies", "barrier"))),
    },
    "astra_elight:champ_halvard": {
        2: P("When your Nexus takes damage, they get +1|+0.", A("nexus_damaged", buff("ally_champions", 1, 0))),
        3: P("It also gets +2|+1.", A("nexus_damaged", buff("strongest_ally", 2, 1))),
        4: P("Below half health they charge as one: allies with Valor also have Quick Attack and Overwhelm.",
             A("ally_attacks", tkw("event_unit", "quick_attack"), tkw("event_unit", "overwhelm"),
               cond=[has_kw("astra_elight:valor"), nexus_low()])),
    },
    # ------------------------------------------------------------------------------------------- Revelation
    "astra_rev:champ_rev_eternus": {
        1: S("Revelation Dawns", "Game Start: Awakening 15. Round Start: Awakening 5.", GS(awaken(15)), RS(awaken(5))),
        3: S("Prophecy Read", "When you cast a spell, Awakening 2. Every 4th spell is a sign: choose which one.",
             A("spell_cast", awaken(2)),
             M("spell_cast", "eternus_signs", 4,
               pick(("Trumpets", "Awakening 6.", awaken(6)), ("Falling Stars", "Deal 3 to all enemies.", dmg("all_enemies", 3)),
                    ("Open Heavens", "Heal your Nexus 5 and all allies fully.", heal("own_nexus", 5), heal("all_allies", 99))))),
        4: S("The Faithful Fall", "When an ally dies, Awakening 3. Every 5th martyr calls the rest: grant all allies +2|+2.",
             A("ally_dies", awaken(3)), M("ally_dies", "eternus_martyrs", 5, buff("all_allies", 2, 2))),
        6: P("From Round 5 the sky splits: also deal 2 to all enemies.",
             RS(dmg("all_enemies", 2), cond={"type": "round_at_least", "value": 5})),
    },
    "astra_rev:champ_unburdened": {
        3: P("Every 4th free card, let one more go: the costliest card in your hand costs 3 less.",
             M("card_played", "unburdened_gifts", 4, op("reduce_cost", cards="costliest_hand_card", amount=3),
               cond=cmp({"event_cost": True}, "==", 0))),
        4: P("Every 10th Unburden you float: your allies get +2|+2 and Elusive this round.",
             A("counter_added", buff("all_allies", 2, 2), tkw("all_allies", "elusive"), cond=step("unburdened", 10))),
    },
    "astra_rev:champ_null": {
        3: S("Into the Hollow", "Round End: Unmake the weakest enemy follower if it has 2 or less Power, or 1 per 3 Void Shards you have.",
             RE(op("obliterate", target="weakest_enemy_follower"), ctr("void", 1), ctr("unmade", 1),
                cond=[cmp(stat("power", "weakest_enemy_follower"), "<=", {"max": [2, per(C("void"), 3)]}), FOE])),
        6: P("At 15 Void Shards the silence is complete: Round End: Obliterate the strongest enemy.",
             RE(op("obliterate", target="strongest_enemy"), cond=[at_least("void", 15), FOE])),
    },
    "astra_rev:champ_orvanne": {
        3: P("Every 3rd Recur calls louder: revive your last dead ally.", M("ally_recurs", "orvanne_call", 3, op("revive", count=1))),
        4: P("Each return is louder: an ally that Recurs gets +1|+1 for every 3 Recurs so far (up to +4).",
             A("ally_recurs", buff("event_unit", upto(per(C("recurs"), 3), 4), upto(per(C("recurs"), 3), 4)))),
    },
    "astra_rev:champ_kethra": {
        3: P("If you have as many or more, the pans tip back: heal your Nexus 3.",
             RE(heal("own_nexus", 3), cond=cmp(N("allies"), ">=", N("enemies")))),
        4: P("Round Start: Choose a pan: feathers (allies +1|+2) or lead (enemies -1|-0).",
             RS(pick(("Feathers", "Grant all allies +1|+2.", buff("all_allies", 1, 2)), ("Lead", "Grant all enemies -1|-0 for good.", buff("all_enemies", -1, 0))))),
        6: P("With the sides even, justice pays: grant all allies +2|+2.",
             RS(buff("all_allies", 2, 2), cond=cmp(N("allies"), "==", N("enemies")))),
    },
    "astra_rev:champ_ilyth": {
        3: P("Every 4th hatching the brood is loud: grant all allies +2|+2.",
             M("ally_summoned", "ilyth_brood", 4, buff("all_allies", 2, 2), cond=cmp(stat("power", "event_unit"), ">=", 5))),
    },
    "astra_rev:champ_azrakel": {
        2: P("Its dust settles on your weakest ally: +0|+2.", A("enemy_dies", buff("weakest_ally", 0, 2))),
        4: P("Every 4th statue, the court applauds: your Heralds get +2|+2 and Overwhelm.",
             A("counter_added", buff("all_allies", 2, 2, with_subtype="herald"), kw("all_allies", "overwhelm", with_subtype="herald"),
               cond=step("petrified", 4))),
        6: P("The statues crumble in time: Round End: deal 1 to all enemies.", RE(dmg("all_enemies", 1), cond=FOE)),
    },
    "astra_rev:champ_vaeth": {
        4: P("From Round 6 the hour is late: Doom also gives them +0|+2 and Overwhelm.",
             RS(buff("all_allies", 0, 2, with_keyword="astra_rev:doom"), kw("all_allies", "overwhelm", with_keyword="astra_rev:doom"),
                cond={"type": "round_at_least", "value": 6})),
        6: S("The End Is Here", "Round Start: Deal damage equal to half the round number to the enemy Nexus and all enemies. From Round 8, the "
             "full number.",
             RS(when(not_({"type": "round_at_least", "value": 8}), dmg("enemy_nexus", per({"round": True}, 2))),
                when(not_({"type": "round_at_least", "value": 8}), dmg("all_enemies", per({"round": True}, 2))),
                when({"type": "round_at_least", "value": 8}, dmg("enemy_nexus", {"round": True})),
                when({"type": "round_at_least", "value": 8}, dmg("all_enemies", {"round": True})))),
    },
    "astra_rev:champ_thessilune": {
        4: P("Every 5th Invert, choose which way is up.",
             M("you_invert", "thessilune_sky", 5,
               pick(("The Sky Falls", "Deal 3 to all enemies and Stun the strongest.", dmg("all_enemies", 3), stun("strongest_enemy")),
                    ("The Sky Holds", "Grant all allies +2|+2.", buff("all_allies", 2, 2))))),
    },
    "astra_rev:champ_morvath": {
        4: P("What the cold takes, the still keep: your Endure allies get +1|+1.",
             RE(buff("all_allies", 1, 1, with_keyword="astra_rev:endure"))),
        6: P("At 20 worn down, nothing moves: enemies are also Stunned.", RS(stun("all_enemies"), cond=at_least("entropy", 20))),
    },
    # ------------------------------------------------------------------------------------------- Torment
    "astra_torment:champ_torment_king": {
        3: P("Every 5th card they play tightens it further: drain 3 from their Nexus.",
             M("enemy_plays", "torment_grip", 5, drain("enemy_nexus", 3))),
        4: P("Every 4th card they draw breaks the strongest: it gets -3|-0 for good.",
             M("enemy_draws", "torment_rack", 4, when(FOE, buff("strongest_enemy", -3, 0)))),
    },
    "astra_torment:champ_vexis": {
        3: P("Each cell emptied hardens the wardens: your Tormentors get +1|+1.",
             A("enemy_dies", buff("all_allies", 1, 1, with_subtype="tormentor"), cond=has_kw("astra_torment:shackle"))),
        4: P("Every 5th Shackle locks the whole row: no enemy can block this round.",
             A("counter_added", tkw("all_enemies", "cant_block"), cond=step("shackled", 5))),
    },
    "astra_torment:champ_hollowmaw": {
        4: P("Every 5th Offering the flock is blessed: your allies get +2|+2.",
             A("counter_added", buff("all_allies", 2, 2), cond=step("offerings", 5))),
        6: P("With 10 allies dead, the Maw rises: Round End: drain 4 from the enemy Nexus.",
             RE(drain("enemy_nexus", 4), cond=cmp(N("dead_allies"), ">=", 10))),
    },
    "astra_torment:champ_seratha": {
        6: P("Every 5th plague death, the fever crowns her: your champions get +4|+4.",
             M("enemy_dies", "seratha_fever", 5, buff("ally_champions", 4, 4))),
    },
    "astra_torment:champ_dreadmaw": {
        3: P("The howl carries: your Terror allies get +1|+0.",
             A("ally_strikes_nexus", buff("all_allies", 1, 0, with_keyword="astra_torment:terror"), cond=has_kw("astra_torment:terror"))),
        4: P("With no blockers left, fear feeds: they get +2|+0 this round.",
             A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw("astra_torment:terror"))),
        6: P("At 10 Nexus strikes the night never lifts: Terror allies have Double Attack.",
             A("ally_attacks", tkw("event_unit", "double_attack"), cond=at_least("nexus_strikes", 10))),
    },
    "astra_torment:champ_sorrowyn": {
        2: P("Their grief is your comfort: heal your Nexus 1.", A("enemy_discards", heal("own_nexus", 1))),
        4: P("Every 4th discard, the sorrow turns on them: their strongest unit gets -3|-3.",
             M("enemy_discards", "sorrowyn_grief", 4, when(FOE, buff("strongest_enemy", -3, -3)))),
    },
    "astra_torment:champ_casimir": {
        4: P("Every 3rd unit to fall there, choose the next act.",
             M("ally_dies", "casimir_acts", 3,
               pick(("Tragedy", "Deal 3 to all enemies.", dmg("all_enemies", 3)), ("Farce", "Stun all enemies.", stun("all_enemies")),
                    ("Romance", "Grant all allies +2|+2.", buff("all_allies", 2, 2))), cond=has_kw("astra_torment:puppet"))),
    },
    "astra_torment:champ_ysgarde": {
        2: P("Round Start: At half health, they get +2|+0.", RS(buff("ally_champions", 2, 0), cond=nexus_low())),
        6: P("Every scar counts: when your Nexus is hit, your champions get +1|+1.", A("nexus_damaged", buff("ally_champions", 1, 1))),
    },
    "astra_torment:champ_grizelda": {
        2: S("Cauldron Seeds", "Game Start: Gain 1 mana gem and plant 3 Hexes in your opponent's deck. Round Start: Plant 1 more.",
             GS(gem(1), op("shuffle_into_deck", card="astra_torment:hex", count=3, side="enemy", within=8)),
             RS(op("shuffle_into_deck", card="astra_torment:hex", count=1, side="enemy", within=6))),
        3: P("It costs them: a random card in their hand costs 2 more.", A("hex_bursts", op("tax", cards="random_hand_card", amount=2))),
        4: P("Every 4th Hex to go off, choose the curse: Toad, Fog or Rot.",
             M("hex_bursts", "grizelda_curse", 4,
               pick(("Toad", "The strongest enemy becomes 1|1 and loses its words.", op("silence", target="strongest_enemy"),
                     op("set_stats", target="strongest_enemy", power=1, health=1)),
                    ("Fog", "Stun all enemies.", stun("all_enemies")), ("Rot", "Grant all enemies -1|-2.", buff("all_enemies", -1, -2))))),
        6: P("With 8 burst, the coven dances: your Witches get +2|+2 each Round Start.",
             RS(buff("all_allies", 2, 2, with_subtype="witch"), cond=at_least("hexes_burst", 8))),
    },
    "astra_torment:champ_brask": {
        3: P("Every 3rd head is a trophy: it gets +3|+3.", M("enemy_dies", "brask_trophies", 3, buff("weakest_ally", 3, 3))),
        4: S("Sharper Axe", "Round End: Execute every enemy with 3 Health or less. The axe drinks: each grants your champions +1|+1.",
             RE(op("execute", amount=3, per_kill=[ctr("executions"), buff("ally_champions", 1, 1)]))),
    },
}
