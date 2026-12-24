"""Dynamic stars of the first eight Worlds Beyond sets (see __init__.py)."""
from star_dynamic.core import *  # noqa: F401,F403

B = "beyond:"


STARS = {
    # --------------------------------------------------------------------------------------------- The Starfall
    B + "champ_ixa": {
        1: P("When a countdown ends, the answer lifts your weakest ally: +1|+2.", A("ally_countdown_completes", buff("weakest_ally", 1, 2))),
        3: P("Every 3rd signal, choose your reply.",
             M("ally_countdown_completes", "ixa_reply", 3,
               pick(("We Are Here", "Grant all allies +2|+2.", buff("all_allies", 2, 2)), ("Stay Away", "Deal 3 to all enemies.", dmg("all_enemies", 3)),
                    ("Send More", "Create a Signal Spire in hand.", create(B + "signal_spire"))))),
    },
    B + "champ_quorra": {
        3: P("Every 3rd specimen teaches the fleet: your Aliens get +1|+1 and Tough.",
             M("you_capture", "quorra_fleet", 3, buff("all_allies", 1, 1, with_subtype="alien"), kw("all_allies", "tough", with_subtype="alien"))),
        4: P("With 5 captured, you know their weak points: all enemies are Vulnerable this round.",
             RS(tkw("all_enemies", "vulnerable"), cond=[at_least("units_captured", 5), FOE])),
    },
    B + "champ_nnel": {
        3: P("It also gets +1|+1 for every 4 mutations so far (up to +3|+3).",
             RS(buff("weakest_ally", upto(per(C("mutations"), 4), 3), upto(per(C("mutations"), 4), 3)), cond=at_least("mutations", 4))),
        4: P("Every 6th mutation is unstable: deal 2 to all enemies.", A("counter_added", dmg("all_enemies", 2), cond=step("mutations", 6))),
    },
    B + "champ_velorrun": {
        4: P("Each collapse pulls the rest closer: deal 1 to all enemies.", A("enemy_dies", dmg("all_enemies", 1))),
        6: P("Every 5th death feeds the core: your champions get +4|+4.", M("enemy_dies", "velorrun_core", 5, buff("ally_champions", 4, 4))),
    },
    B + "champ_oxx": {
        4: P("If none is left, the hunger bites back: deal 3 to the strongest enemy.",
             RE(dmg("strongest_enemy", 3), cond=[cmp(N("mana"), "==", 0), FOE])),
        6: P("With 10 mana eaten, it swallows the weakest enemy whole: Obliterate it.",
             RE(op("obliterate", target="weakest_enemy"), cond=[at_least("hunger", 10), FOE])),
    },
    B + "champ_kessa": {
        4: P("Every 4th clone comes out better: your Ephemeral allies get +2|+2.",
             A("counter_added", buff("all_allies", 2, 2, with_keyword="ephemeral"), cond=step("clones", 4))),
        6: P("Side by side, they grow alike: all allies get +1|+1.", RE(buff("all_allies", 1, 1))),
    },
    B + "champ_ulshen": {
        3: P("Every 3rd Alien brings a breakthrough: the units in your hand get +2|+2.",
             M("ally_summoned", "ulshen_log", 3, op("buff_hand", cards="hand_units", power=2, health=2), cond=card_sub("alien"))),
        4: P("What it reads, it weakens: that enemy gets -1|-1.", A("ally_summoned", buff("strongest_enemy", -1, -1), cond=[card_sub("alien"), FOE])),
        6: P("With 6 studied, you know them all: your allies get +2|+2.", RS(buff("all_allies", 2, 2), cond=at_least("studied", 6))),
    },
    B + "champ_vrell": {
        3: P("Every 4th Drone lost hardens the rest: your Drones get +1|+2.",
             M("ally_dies", "vrell_harden", 4, buff("all_allies", 1, 2, with_subtype="drone"), cond=card_sub("drone"))),
        4: P("With 5 or more allies, the mind is one: they get +1|+1 each Round Start.",
             RS(buff("all_allies", 1, 1), cond=cmp(N("allies"), ">=", 5))),
    },
    B + "champ_aunee": {
        3: P("If it doesn't, lift it: it gets +2|+2.",
             RE(buff("strongest_ally", 2, 2), cond=cmp(stat("power", "strongest_ally"), "<=", 7))),
    },
    B + "champ_seskra": {
        4: P("Every 5th hatching, the hive decides.",
             A("counter_added", pick(("Swarm", "Summon 2 Skitterlings.", summon(B + "skitterling", 2)),
                                     ("Spread", "All enemies get -1|-1.", buff("all_enemies", -1, -1)),
                                     ("Feed", "Grant your Broodlings +2|+2.", buff("all_allies", 2, 2, with_subtype="broodling"))),
               cond=step("hatchings", 5))),
    },
    # ---------------------------------------------------------------------------------------- The Moonward Isles
    B + "champ_hayato": {
        1: P("When an ally blocks, the sheath clicks: heal your Nexus 1.", A("ally_blocks", heal("own_nexus", 1))),
        4: P("Every 4th block, draw the blade: deal 3 to the strongest enemy and Stun it.",
             M("ally_blocks", "hayato_draw", 4, dmg("strongest_enemy", 3), stun("strongest_enemy"))),
    },
    B + "champ_chiyo": {
        3: P("Every 5th petal, a gust carries them: grant all allies +1|+1.", A("counter_added", buff("all_allies", 1, 1), cond=step("petals", 5))),
    },
    B + "champ_kuroha": {
        4: P("Every 5th Ambush, vanish: your allies get Elusive this round and you draw 1.",
             A("counter_added", tkw("all_allies", "elusive"), draw(1), cond=step("ambushes", 5))),
    },
    B + "champ_tomoe": {
        3: P("Every 3rd duel won, name the next one: the strongest enemy gets -3|-0 for good.",
             M("ally_wins_duel", "tomoe_name", 3, when(FOE, buff("strongest_enemy", -3, 0)))),
        4: P("A lone duellist fights harder: with 3 or fewer allies, it also gets +2|+2.",
             A("ally_summoned", buff("event_unit", 2, 2), cond=cmp(N("allies"), "<=", 3))),
    },
    B + "champ_sumi": {
        3: P("Every 4th spell the ink spills over: deal 2 to all enemies.", M("spell_cast", "sumi_spill", 4, dmg("all_enemies", 2))),
        4: P("At 12 growths the paper can't hold them: Inked allies also get Overwhelm.",
             RS(kw("all_allies", "overwhelm", with_keyword=B + "inked"), cond=at_least("ink_grown", 12))),
    },
    B + "champ_daigo": {
        3: P("If you attacked this round, make it 2 on your Samurai and heal them 1.",
             RE(stacks("all_allies", B + "drumbeat", 1), heal("all_allies", 1), cond=cmp(C("attacks_round"), ">=", 1))),
        4: P("Every 12 Drumbeats spent, the drums shake the field: Stun all enemies.",
             A("counter_added", stun("all_enemies"), cond=step("beats_spent", 12))),
    },
    B + "champ_hisoka": {
        4: P("Every 4th Gust, choose the wind.",
             A("counter_added", pick(("Tailwind", "Grant your Elusive allies +2|+1.", buff("all_allies", 2, 1, with_keyword="elusive")),
                                     ("Crosswind", "Deal 3 to the strongest enemy.", dmg("strongest_enemy", 3)),
                                     ("Updraft", "Your allies get Elusive this round.", tkw("all_allies", "elusive"))), cond=step("gusted", 4))),
        6: P("With 6 Gusts, what returns costs them: every card in their hand costs 1 more.",
             RS(op("tax", cards="hand", amount=1), cond=at_least("gusted", 6))),
    },
    B + "champ_tsubaki": {
        3: P("Every 3rd enemy to burn out, a tail grows: your Yokai get +2|+1.",
             M("enemy_dies", "tsubaki_tails", 3, buff("all_allies", 2, 1, with_subtype="yokai"))),
        4: P("At 20 Foxfire lit, the night burns: deal 2 to all enemies.",
             RE(dmg("all_enemies", 2), cond=[at_least("foxfire_lit", 20), FOE])),
    },
    B + "champ_hanae": {
        3: P("Every 3rd calm round, breathe.",
             RE(ctr("hanae_breath"), cond=cmp(C("attacks_round"), "==", 0)),
             full("hanae_breath", 3, pick(("In", "Heal your Nexus 6.", heal("own_nexus", 6)), ("Hold", "Grant all allies Barrier and +0|+2.",
                                                                                            kw("all_allies", "barrier"), buff("all_allies", 0, 2)),
                                          ("Out", "Deal 3 to all enemies.", dmg("all_enemies", 3))))),
    },
    # ------------------------------------------------------------------------------------------ Hikari Academy
    B + "champ_hoshi": {
        3: P("Every 4th seal closes a circle: Stun all enemies.", M("enemy_dies", "hoshi_circle", 4, stun("all_enemies"))),
        4: P("It also learns the name: +1|+1.", A("ally_kills", buff("event_unit", 1, 1))),
    },
    B + "champ_haru": {
        3: P("Every 4th Bond, nobody sits alone: grant all allies +1|+2.", A("counter_added", buff("all_allies", 1, 2), cond=step("bonds", 4))),
        6: P("With 9 Bonds, throw the caps: +2|+2 for good.", RS(buff("all_allies", 2, 2), cond=at_least("bonds", 9))),
    },
    B + "champ_kaiden": {
        1: P("When a Student ally dies, the promise holds: your champions get +2|+2.",
             A("ally_dies", buff("ally_champions", 2, 2), cond=card_sub("student"))),
        4: P("Every 3rd growth, choose how the giant lands.",
             A("counter_added", pick(("Stomp", "Deal 3 to all enemies.", dmg("all_enemies", 3)), ("Shield", "Grant all allies Barrier.", kw("all_allies", "barrier")),
                                     ("Shine", "Gain 2 Light.", ctr("light", 2))), cond=step("giant_forms", 3))),
    },
    B + "champ_koharu": {
        3: P("Round End: If you played 4 or more cards, keep the pace: gain 2 spell mana.",
             RE(op("gain_spell_mana", amount=2), cond=cmp(C("cards_played_round"), ">=", 4))),
        4: P("Every 8th Tempo is a personal record: your champions get +3|+3.", A("counter_added", buff("ally_champions", 3, 3), cond=step("momentum", 8))),
    },
    B + "champ_takumi": {
        4: P("Every 4th sortie, choose the loadout.",
             M("ally_equipped", "takumi_loadout", 4,
               pick(("Cannon", "Deal 4 to the strongest enemy and 2 to the weakest.", dmg("strongest_enemy", 4), dmg("weakest_enemy", 2)),
                    ("Boosters", "Your equipped allies get Quick Attack.", kw("all_equipped_allies", "quick_attack")),
                    ("Plating", "Your equipped allies get +0|+4.", buff("all_equipped_allies", 0, 4))))),
    },
    B + "champ_tokiko": {
        1: P("Round Start: The minute hand slips back: heal your champions fully.", RS(heal("ally_champions", 99))),
    },
    B + "champ_ayame": {
        1: P("Order is restful: Round End: heal your Nexus 1 for every 2 Detentions given (up to 4).",
             RE(heal("own_nexus", upto(per(C("detentions"), 2), 4)), cond=at_least("detentions", 2))),
        3: P("Every 6th Detention becomes an expulsion: Obliterate the weakest enemy.",
             A("counter_added", op("obliterate", target="weakest_enemy"), cond=[step("detentions", 6), FOE])),
        4: P("It writes lines, too: -1|-0 for good.", RS(buff("stunned_enemies", -1, 0), cond=FOE)),
    },
    B + "champ_kyo": {
        3: P("With 8 Psi used, stun those with 3 Power or less.", RS(stun("all_enemies", max_power=3), cond=[at_least("psi", 8), FOE])),
        4: P("Every 5th Psi turns the thought around: your allies get +2|+0.", A("counter_added", buff("all_allies", 2, 0), cond=step("psi", 5))),
    },
    B + "champ_reiko": {
        4: P("Every 6th vote, table a motion.",
             A("counter_added", pick(("Budget", "Draw 1 and refill 2 mana.", draw(1), op("refill_mana", amount=2)),
                                     ("Discipline", "Stun all enemies.", stun("all_enemies")),
                                     ("Festival", "Grant all allies +2|+1.", buff("all_allies", 2, 1))), cond=step("votes", 6))),
    },
    B + "champ_rin": {
        1: P("When an ally strikes the enemy Nexus, the king moves up: your champions get +1|+0.",
             A("ally_strikes_nexus", buff("ally_champions", 1, 0))),
        3: P("Every 4th promotion crowns a queen: your strongest ally gets +3|+3.",
             A("counter_added", buff("strongest_ally", 3, 3), cond=step("promotions", 4))),
        4: P("It also takes a pawn: deal 2 to the weakest enemy.", A("ally_strikes_nexus", dmg("weakest_enemy", 2), cond=FOE)),
    },
    B + "champ_hinako": {
        4: P("The others kept her seat: Round Start: your weakest ally gets +1|+1.", RS(buff("weakest_ally", 1, 1))),
        6: P("With 2 Worship, prayers become shields: grant your other allies Barrier each Round Start.",
             RS(kw("all_allies", "barrier"), cond=at_least("hinako_worship", 2))),
    },
    # ------------------------------------------------------------------------------------- The Ashfall Frontier
    B + "champ_ezra": {
        3: P("Every 4th prisoner breaks rocks: gain 2 adventure gold and deal 2 to all enemies.",
             M("you_capture", "ezra_rocks", 4, op("gain_gold", amount=2), dmg("all_enemies", 2))),
        4: P("The jailer keeps the keys: that ally gets +1|+1.", A("ally_summoned", buff("event_unit", 1, 1), cond=card_sub("lawman"))),
    },
    B + "champ_grady": {
        6: P("When an ally dies in the blast, the fire spreads: your other allies get +1|+0.", A("ally_dies", buff("all_allies", 1, 0))),
    },
    B + "champ_jed": {
        3: P("Every 5th Nugget, spend it in town.",
             M("card_played", "jed_town", 5,
               pick(("Saloon", "Heal your Nexus 5.", heal("own_nexus", 5)), ("Gunsmith", "Grant all allies +2|+1.", buff("all_allies", 2, 1)),
                    ("Railroad", "Draw 2.", draw(2))), cond=card_is(B + "gold_nugget"))),
        4: P("With 8 or more mana, the seam runs deep: they also get +2|+2.",
             A("ally_summoned", buff("event_unit", 2, 2), cond=cmp(N("gems"), ">=", 8))),
    },
    B + "champ_wren": {
        3: P("Every 4th hit tramples the fence: your Beasts get +1|+1.",
             M("ally_strikes_nexus", "wren_fence", 4, buff("all_allies", 1, 1, with_subtype="beast"))),
        4: P("With 4 or more attackers, the ground gives way: deal 1 to all enemies.",
             A("ally_attacks", dmg("all_enemies", 1), cond=cmp(N("attackers"), "==", 4))),
    },
    B + "champ_odessa": {
        4: S("Slow Poison", "Round End: Every enemy with Venom takes 2 and gets -1|-0 for good.",
             RE(dmg("all_enemies", 2, with_keyword=B + "venom"), buff("all_enemies", -1, 0, with_keyword=B + "venom"))),
        6: P("At 15 Venom given, one bite is enough: Round End: kill the weakest enemy.",
             RE(op("kill", target="weakest_enemy"), cond=[at_least("envenomed", 15), FOE])),
    },
    B + "champ_hosea": {
        4: S("Heavy Freight", "When you play a card that costs 5 or more, grant your allies +2|+2 and heal your Nexus 2.",
             A("card_played", buff("all_allies", 2, 2), heal("own_nexus", 2), cond=cmp({"event_cost": True}, ">=", 5))),
        3: P("Every 3rd whistle, the whole train moves: grant all allies +2|+2.",
             M("card_played", "hosea_train", 3, buff("all_allies", 2, 2), cond=[card_type("unit"), cmp({"event_cost": True}, ">=", 5)])),
    },
    B + "champ_silas": {
        3: P("Every 3rd reload, spin the cylinder.",
             M("ally_kills", "silas_spin", 3,
               pick(("Fan Fire", "Deal 2 to all enemies.", dmg("all_enemies", 2)), ("Steady Aim", "Load 4 on your strongest ally.",
                                                                                stacks("strongest_ally", B + "rounds", 4)),
                    ("Whiskey", "Heal your Nexus 5.", heal("own_nexus", 5))))),
        4: P("At 12 shots fired, they punch through: your allies get Overwhelm.",
             RS(kw("all_allies", "overwhelm"), cond=at_least("shots_fired", 12))),
        6: P("The best shot smiles: your champions get +1|+1.", A("enemy_dies", buff("ally_champions", 1, 1))),
    },
    B + "champ_ada": {
        4: P("Every 3rd one brought in, swear in the crowd: your allies get +1|+1.",
             M("enemy_dies", "ada_crowd", 3, buff("all_allies", 1, 1))),
    },
    B + "champ_hettie": {
        4: P("Every 7th Tonic, shake the bottle.",
             A("counter_added", pick(("Fizz", "Grant all allies +2|+0 and Quick Attack this round.", buff("all_allies", 2, 0),
                                      tkw("all_allies", "quick_attack")), ("Smoke", "Stun all enemies.", stun("all_enemies")),
                                     ("Honey", "Heal your Nexus and allies 4.", heal("own_nexus", 4), heal("all_allies", 4))), cond=step("tonics", 7))),
    },
    # ------------------------------------------------------------------------------------------ The Gaslit Veil
    B + "champ_linnet": {
        4: P("Every 2nd Curse strike pulls a thread: the strongest enemy gets -2|-0 for good.",
             A("counter_added", buff("strongest_enemy", -2, 0), cond=[step("curses", 2), FOE])),
        6: P("At 10 Curse strikes, the house wakes: Round Start: deal 2 to all enemies.",
             RS(dmg("all_enemies", 2), cond=[at_least("curses", 10), FOE])),
    },
    B + "champ_thale": {
        1: P("When an enemy dies, the notebook fills: your strongest ally gets +1|+0.", A("enemy_dies", buff("strongest_ally", 1, 0))),
        4: P("Every 4th Clue, name a suspect.",
             A("counter_added", pick(("The Brute", "The strongest enemy gets -3|-3.", buff("strongest_enemy", -3, -3)),
                                     ("The Accomplice", "Kill the weakest enemy.", op("kill", target="weakest_enemy")),
                                     ("The Butler", "Draw 2.", draw(2))), cond=[step("clues", 4), FOE])),
        6: P("With 9, the proof is plain: that enemy is Silenced and Vulnerable too.",
             RS(op("silence", target="strongest_enemy"), tkw("strongest_enemy", "vulnerable"), cond=[at_least("clues", 9), FOE])),
    },
    B + "champ_edmund": {
        4: P("Every 5th growth, the moon calls: Rally.", A("counter_added", op("rally"), cond=step("frenzy", 5))),
    },
    B + "champ_aisling": {
        1: P("When an ally with Wail dies, the living listen: your weakest ally gets +1|+1.",
             A("ally_dies", buff("weakest_ally", 1, 1), cond=has_kw(B + "wail"))),
        3: P("Every 4th mourner joins the choir: Stun the strongest enemy and grant all allies +1|+1.",
             M("ally_dies", "aisling_choir", 4, stun("strongest_enemy"), buff("all_allies", 1, 1))),
    },
    B + "champ_lucan": {
        1: P("If your Nexus is full, the prayer turns to steel: your weakest ally gets +1|+1.",
             RS(buff("weakest_ally", 1, 1), cond=cmp({"nexus": "own"}, ">=", {"nexus_max": "own"}))),
        4: P("Every 4th one Silenced, light the lamps: heal your Nexus 4 and grant all allies Tough.",
             A("counter_added", heal("own_nexus", 4), kw("all_allies", "tough"), cond=step("sanctified", 4))),
    },
    B + "champ_nell": {
        3: P("Every 5th feast, the flock turns black: they get +1|+1 and you draw 1.",
             A("counter_added", buff("all_allies", 1, 1, with_keyword=B + "carrion"), draw(1), cond=step("feasts", 5))),
    },
    B + "champ_grimwald": {
        4: P("Every 4th block, a gargoyle opens its eyes: summon a Stone Imp.", M("ally_blocks", "grimwald_eyes", 4, summon(B + "stone_imp"))),
        6: P("If nobody attacked, the statues grow instead: grant all allies +1|+2.",
             RE(buff("all_allies", 1, 2), cond=cmp(C("watch_round"), "==", 0))),
    },
    B + "champ_morwen": {
        4: P("Every 4th thrall, hold court.",
             A("counter_added", pick(("Feast", "Drain 4 from the enemy Nexus.", drain("enemy_nexus", 4)),
                                     ("Waltz", "Your allies get Elusive this round.", tkw("all_allies", "elusive")),
                                     ("Hunt", "Grant your Ephemeral allies +3|+2.", buff("all_allies", 3, 2, with_keyword="ephemeral"))),
               cond=step("thralls", 4))),
    },
    B + "champ_ottilie": {
        4: P("Every 3rd ghost brings a message: draw 1 and all enemies get -1|-0.",
             A("counter_added", draw(1), buff("all_enemies", -1, 0), cond=step("ghosts", 3))),
        6: P("With 8 dead allies, the table lifts: your Ephemeral allies get +2|+2.",
             RS(buff("all_allies", 2, 2, with_keyword="ephemeral"), cond=cmp(N("dead_allies"), ">=", 8))),
    },
    B + "champ_pike": {
        4: P("Every 3rd Horror stitched, it talks: your Constructs get +2|+2.",
             A("counter_added", buff("all_allies", 2, 2, with_subtype="construct"), cond=step("horrors", 3))),
        6: P("With fewer, collect: gain 2 Spare Parts.", RS(ctr("spare_parts", 2), cond=cmp(C("spare_parts"), "<", 2))),
    },
    # ------------------------------------------------------------------------------------ The Gilded Necropolis
    B + "champ_mereku": {
        1: P("When you open a Jar, its keeper is thanked: your weakest ally gets +1|+1.",
             A("card_played", buff("weakest_ally", 1, 1), cond=card_is(B + "canopic_jar"))),
    },
    B + "champ_ashenti": {
        3: P("It wraps itself as well: that ally gets +0|+2.", A("ally_summoned", buff("event_unit", 0, 2), cond=card_sub("mummy"))),
        4: P("Every 5th gust blinds them: enemies can't block this round.",
             M("ally_summoned", "ashenti_gust", 5, tkw("all_enemies", "cant_block"))),
        6: P("Your allies walk behind the dust: +1|+1.", RS(buff("all_allies", 1, 1))),
        1: P("At 6 Shrouds, the wrappings tighten: the weakest enemy gets -2|-0 too.",
             RS(buff("weakest_enemy", -2, 0), cond=[at_least("shrouded", 6), FOE])),
    },
    B + "champ_nebkhet": {
        3: P("Every 2nd round, lay another stone: your allies with Monument get +0|+2.",
             RE(ctr("nebkhet_stone")), full("nebkhet_stone", 2, buff("all_allies", 0, 2, with_keyword=B + "monument"))),
    },
    B + "champ_saphiri": {
        4: P("Every 6th spell, the sun picks its hour.",
             M("spell_cast", "saphiri_hour", 6,
               pick(("Dawn", "Heal your Nexus 6.", heal("own_nexus", 6)), ("Noon", "Deal 3 to all enemies.", dmg("all_enemies", 3)),
                    ("Dusk", "Grant all allies +2|+2.", buff("all_allies", 2, 2))))),
    },
    B + "champ_hekau": {
        4: P("Every 5th Foresee is a riddle they fail: the enemy discards a card and your Sentinels get +1|+1.",
             M("foreseen", "hekau_fail", 5, op("discard", amount=1, side="enemy", pick="random"),
               buff("all_allies", 1, 1, with_subtype="sentinel"))),
    },
    B + "champ_ourin": {
        1: P("When a glass runs out, turn it for yourself: heal your Nexus 2.", A("counter_added", heal("own_nexus", 2), cond=step("hours", 1))),
        6: P("With 9 struck, time runs out: also deal 3 to all enemies.", RE(dmg("all_enemies", 3), cond=[at_least("hours", 9), FOE])),
    },
    B + "champ_abaket": {
        1: P("Kittens learn fast: an ally with 3 or less Power gets +1|+1 when it attacks.",
             A("ally_attacks", buff("event_unit", 1, 1), cond=cmp(stat("power", "event_unit"), "<=", 3))),
    },
    B + "champ_teremun": {
        4: P("Every 5th card they play fills the treasury: draw 1 and gain 1 adventure gold.",
             M("enemy_plays", "teremun_treasury", 5, draw(1), op("gain_gold", amount=1))),
    },
    B + "champ_takharu": {
        4: P("Every 6th Scarab lost, the sun rises: grant all allies +2|+2.",
             M("ally_dies", "takharu_sun", 6, buff("all_allies", 2, 2), cond=card_is(B + "sacred_scarab"))),
    },
}
