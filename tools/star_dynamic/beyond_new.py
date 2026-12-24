"""Dynamic stars of the four later Worlds Beyond sets and the Drake Clans (see __init__.py)."""
from star_dynamic.core import *  # noqa: F401,F403

B = "beyond:"
HACKED, VIRUS = B + "hacked", B + "virus"

STARS = {
    # --------------------------------------------------------------------------------------- The Hollow Carnival
    B + "champ_moxie": {
        1: P("When a Balloon pops, somebody laughs: heal your Nexus 1.", A("balloon_pops", heal("own_nexus", 1))),
        4: P("Every 5th pop, name the game.",
             M("balloon_pops", "moxie_game", 5,
               pick(("Tag", "Deal 2 to all enemies.", dmg("all_enemies", 2)), ("Piggyback", "Your strongest ally gets +3|+3.", buff("strongest_ally", 3, 3)),
                    ("Hide and Seek", "Your allies get Elusive this round.", tkw("all_allies", "elusive"))))),
        6: P("The crowd below cheers: your allies get +1|+1.", RS(buff("all_allies", 1, 1))),
    },
    B + "champ_corvo": {
        4: P("Every 6th pop is an ovation: grant all allies +2|+2.", M("balloon_pops", "corvo_ovation", 6, buff("all_allies", 2, 2))),
    },
    B + "champ_zell": {
        1: P("When a Fortune comes true, the cards smile on you: your weakest ally gets +1|+2.", A("hex_bursts", buff("weakest_ally", 1, 2))),
        3: P("Every 3rd one, turn the last card.",
             M("hex_bursts", "zell_last", 3,
               pick(("Death", "Kill the weakest enemy.", op("kill", target="weakest_enemy")), ("The Sun", "Heal your Nexus 5.", heal("own_nexus", 5)),
                    ("Strength", "Grant all allies +2|+1.", buff("all_allies", 2, 1))))),
        4: P("It also lands on their best: deal 2 to the strongest enemy.", A("hex_bursts", dmg("strongest_enemy", 2), cond=FOE)),
        6: P("When they draw, fate leans in: deal 1 to the weakest enemy.", A("enemy_draws", dmg("weakest_enemy", 1), cond=FOE)),
    },
    B + "champ_otto": {
        4: P("Every 8th lift, the crowd counts along: grant all allies Tough and +0|+2.",
             A("counter_added", kw("all_allies", "tough"), buff("all_allies", 0, 2), cond=step("lifts", 8))),
    },
    B + "champ_vesper": {
        4: P("Every 5th card you play, a blade finds the gap: deal 3 to the strongest enemy.",
             M("card_played", "vesper_gap", 5, when(FOE, dmg("strongest_enemy", 3)))),
    },
    B + "champ_mirthmaker": {
        1: P("Every Toy made makes yours tick faster: your Toys get +1|+1.",
             A("counter_added", buff("all_allies", 1, 1, with_subtype="toy"), cond=step("toys", 1))),
        3: P("Every 3rd turn of the key, the whole shop dances: Stun all enemies.", RE(ctr("mirth_key")), full("mirth_key", 3, stun("all_enemies"))),
        4: P("It is repainted for its new home: your weakest ally gets +2|+2.", RE(buff("weakest_ally", 2, 2))),
        6: P("With 6 Toys made, the strongest gets wound up too: -4|-0 for good.",
             RS(buff("strongest_enemy", -4, 0), cond=[at_least("toys", 6), FOE])),
    },
    B + "champ_tilda": {
        4: P("Every 5th Leap is the big trick: that round your attackers get Overwhelm and +2|+0.",
             A("counter_added", tkw("all_allies", "overwhelm"), temp("all_allies", 2, 0), cond=step("leaps", 5))),
        6: P("With 5 or more flyers, nobody falls: they get Barrier.", RS(kw("all_allies", "barrier"), cond=cmp(N("allies"), ">=", 5))),
    },
    B + "champ_barnaby": {
        4: P("What gets out remembers you: when a countdown ends, your strongest ally gets +2|+2.",
             A("ally_countdown_completes", buff("strongest_ally", 2, 2))),
        6: P("Every 3rd beast set free, the crowd runs: enemies get -2|-0 for good.",
             M("ally_countdown_completes", "barnaby_run", 3, buff("all_enemies", -2, 0))),
    },
    B + "champ_calliope": {
        1: P("While an enemy sleeps, you rest: heal your Nexus 1.", RS(heal("own_nexus", 1), cond=FOE)),
        3: P("Every 3rd one put to Sleep has a nightmare: deal 4 to the strongest enemy.",
             A("counter_added", dmg("strongest_enemy", 4), cond=[step("lulled", 3), FOE])),
        6: P("The song carries your own: grant all allies +0|+2.", RS(buff("all_allies", 0, 2))),
    },
    B + "champ_gutterlamp": {
        4: P("Every 5th spell sets the curtain alight: choose where it burns.",
             M("spell_cast", "gutterlamp_curtain", 5,
               pick(("The Stage", "Give your strongest ally 3 Swallow.", stacks("strongest_ally", B + "swallow", 3)),
                    ("The Seats", "Deal 3 to all enemies.", dmg("all_enemies", 3)), ("The Till", "Draw 2.", draw(2))))),
        6: P("When one attacks, it gets +1|+0 for good.", A("ally_attacks", buff("event_unit", 1, 0))),
    },
    # ------------------------------------------------------------------------------------------- The Drake Clans
    B + "champ_vashka": {
        3: P("Every 3rd Egg, the clutch hums: grant your drakes +2|+1.",
             A("counter_added", buff("all_allies", 2, 1, with_subtype="drake"), cond=step("eggs_hatched", 3))),
        4: P("If none are left, lay a Drake Egg.", RS(summon(B + "drake_egg"), cond=cmp(N("landmarks"), "==", 0))),
    },
    B + "champ_kestrel": {
        3: P("Every 3rd mount, call the formation.",
             M("ally_grafted", "kestrel_formation", 3,
               pick(("Arrowhead", "Grant all allies +2|+0 and Quick Attack this round.", buff("all_allies", 2, 0), tkw("all_allies", "quick_attack")),
                    ("Shield Wall", "Grant all allies +0|+3.", buff("all_allies", 0, 3)), ("Dive", "Deal 3 to the strongest enemy and Stun it.",
                                                                                         dmg("strongest_enemy", 3), stun("strongest_enemy"))))),
        4: P("The rider remembers: your champions get +1|+1.", A("ally_dies", buff("ally_champions", 1, 1), cond=has_kw(B + "mount"))),
    },
    B + "champ_thorvaxis": {
        4: P("Every 4th call, one comes early: refill 3 mana.", A("counter_added", op("refill_mana", amount=3), cond=step("wyrmcalls", 4))),
    },
    B + "champ_rangva": {
        1: P("When one dies, the clan answers: your drakes get +1|+0.",
             A("ally_dies", buff("all_allies", 1, 0, with_subtype="drake"), cond=card_sub("drake"))),
        3: P("Every 5th drake, the elders vote for war: Rally.", M("ally_summoned", "rangva_vote", 5, op("rally"), cond=card_sub("drake"))),
    },
    B + "champ_glimmerscale": {
        3: P("Every 5th coin, buy something nice.",
             A("counter_added", pick(("A Crown", "Your champions get +3|+3.", buff("ally_champions", 3, 3)),
                                     ("Mercenaries", "Grant all allies +2|+1.", buff("all_allies", 2, 1)),
                                     ("Loyalty", "Heal your Nexus 6.", heal("own_nexus", 6))), cond=step("coins_spent", 5))),
        4: P("When an enemy dies, its pockets are yours: refill 1 mana and gain 1 adventure gold.",
             A("enemy_dies", op("refill_mana", amount=1), op("gain_gold", amount=1))),
        6: P("With 8 coins spent, the hoard burns bright: deal 2 to all enemies.",
             RS(dmg("all_enemies", 2), cond=[at_least("coins_spent", 8), FOE])),
    },
    B + "champ_durga": {
        4: P("Every 3rd equip, a scale is left over: grant all allies +1|+2.", M("ally_equipped", "durga_scale", 3, buff("all_allies", 1, 2))),
    },
    B + "champ_pip_and_cinder": {
        6: P("Then the strongest shows off: +2|+2.", RS(buff("strongest_ally", 2, 2))),
    },
    B + "champ_vyrrith": {
        4: P("Every 4th drake to die leaves its strength: your drakes get +2|+2.",
             M("ally_dies", "vyrrith_shed", 4, buff("all_allies", 2, 2, with_subtype="drake"), cond=card_sub("drake"))),
        6: P("The old one bites on the way out: when a drake dies, deal 2 to the weakest enemy.",
             A("ally_dies", dmg("weakest_enemy", 2), cond=[card_sub("drake"), FOE])),
    },
    # ------------------------------------------------------------------------------------------------ Neon Verge
    B + "champ_juno": {
        3: P("Every 5th Hack opens a door.",
             A("counter_added", pick(("Drain", "Drain 4 from the enemy Nexus.", drain("enemy_nexus", 4)),
                                     ("Crash", "Stun all enemies.", stun("all_enemies")), ("Leak", "Draw 2.", draw(2))), cond=step("hacks", 5))),
        4: P("It slips through the gap: +1|+1.", A("ally_attacks", buff("event_unit", 1, 1), cond=has_kw(B + "backdoor"))),
    },
    B + "champ_brakka": {
        4: P("Every 5th Overclock blows a fuse: deal 3 to all enemies.", A("counter_added", dmg("all_enemies", 3), cond=step("overclocks", 5))),
    },
    B + "champ_nyx": {
        3: P("Every 5th Sync, the reflection thinks for itself: summon a Sync Node.",
             A("counter_added", summon(B + "sync_node"), cond=step("syncs", 5))),
        4: P("The net hardens: all allies with Sync get +0|+1.",
             A("ally_summoned", buff("all_allies", 0, 1, with_keyword=B + "sync"), cond=has_kw(B + "sync"))),
        6: P("With 12 Syncs, the mind reaches theirs: enemies get -1|-1.",
             RE(buff("all_enemies", -1, -1), cond=[at_least("syncs", 12), FOE])),
    },
    B + "champ_ines": {
        2: P("Round Start: The costliest unit in your hand gets +1|+1.", RS(op("buff_hand", cards="costliest_hand_unit", power=1, health=1))),
        3: P("Every 3rd round, operate.",
             RE(ctr("ines_operate")),
             full("ines_operate", 3, pick(("Reflex", "Your Cyborgs get Quick Attack.", kw("all_allies", "quick_attack", with_subtype="cyborg")),
                                          ("Plating", "Your Cyborgs get Tough and +0|+2.", kw("all_allies", "tough", with_subtype="cyborg"),
                                           buff("all_allies", 0, 2, with_subtype="cyborg")),
                                          ("Adrenaline", "Refill 3 mana.", op("refill_mana", amount=3))))),
        4: P("The patient walks out smiling: that unit gets +1|+1.",
             A("ally_summoned", buff("event_unit", 1, 1), cond=cmp(stat("cost", "event_unit"), ">=", 4))),
        6: P("With 8 Installs, they come off the table at once: the costliest costs 2 less.",
             RS(op("reduce_cost", cards="costliest_hand_card", amount=2), cond=at_least("installs", 8))),
    },
    B + "champ_halden": {
        4: P("Every 3rd return, ship the fix: your allies with Patch get +2|+2.",
             M("ally_dies", "halden_fix", 3, buff("all_allies", 2, 2, with_keyword=B + "patch"), cond=has_kw(B + "patch"))),
    },
    B + "champ_ozzie": {
        3: P("Every 5th Drone, give the order.",
             A("counter_added", pick(("Swarm", "Your Drones get +2|+1.", buff("all_allies", 2, 1, with_subtype="drone")),
                                     ("Jam", "Enemies can't block this round.", tkw("all_enemies", "cant_block")),
                                     ("Strafe", "Deal 2 to all enemies.", dmg("all_enemies", 2))), cond=step("drones", 5))),
    },
    B + "champ_kaz": {
        1: P("When an ally strikes the enemy Nexus, shift up: it gets +1|+1.", A("ally_strikes_nexus", buff("event_unit", 1, 1))),
        3: P("Every 3rd Getaway pays out: draw 1 and gain 1 adventure gold.",
             A("counter_added", draw(1), op("gain_gold", amount=1), cond=step("getaways", 3))),
        6: P("Every 6th hit, the whole street watches: grant all allies +2|+2.", M("ally_strikes_nexus", "kaz_street", 6, buff("all_allies", 2, 2))),
    },
    B + "champ_lumen": {
        1: P("When Hype pays out, the lights warm you: heal your Nexus 2.", A("counter_added", heal("own_nexus", 2), cond=step("shows", 1))),
        3: P("Every 3rd show, take the requests.",
             A("counter_added", pick(("Ballad", "Grant all allies +0|+4.", buff("all_allies", 0, 4)), ("Anthem", "Grant all allies +2|+1.",
                                                                                                    buff("all_allies", 2, 1)),
                                     ("Drop", "Deal 3 to all enemies.", dmg("all_enemies", 3))), cond=step("shows", 3))),
        4: P("From your 3rd card each round, refill 1 mana as well.",
             A("card_played", op("refill_mana", amount=1), cond=cmp(C("cards_played_round"), "==", 3))),
    },
    B + "champ_warden": {
        6: P("Every 4th one on camera is met at the door: deal 4 to the strongest enemy.",
             M("enemy_plays", "warden_camera", 4, when(FOE, dmg("strongest_enemy", 4)), cond=card_type("unit"))),
    },
    B + "champ_sev": {
        6: P("At 10 infections it jumps the wall: drain 3 from the enemy Nexus.", RE(drain("enemy_nexus", 3), cond=at_least("infections", 10))),
    },
    # --------------------------------------------------------------------------------------------- The Worldspine
    B + "champ_ommu": {
        3: P("Every 3rd waking, the ground turns over: Stun all enemies.", A("counter_added", stun("all_enemies"), cond=step("wakes", 3))),
    },
    B + "champ_hrafa": {
        4: P("Every 5th Footfall, call the bolt.",
             A("counter_added", pick(("Down", "Deal 6 to the strongest enemy.", dmg("strongest_enemy", 6)),
                                     ("Across", "Deal 2 to all enemies.", dmg("all_enemies", 2)),
                                     ("Through Us", "Grant all allies +2|+0 and Overwhelm.", buff("all_allies", 2, 0), kw("all_allies", "overwhelm"))),
               cond=step("footfalls", 5))),
    },
    B + "champ_grenna": {
        6: P("With 5 or more allies, the pieces lock together: they get +1|+1.", RE(buff("all_allies", 1, 1), cond=cmp(N("allies"), ">=", 5))),
    },
    B + "champ_kethra": {
        3: P("Every 3rd Titan, the ground answers: deal 3 to the strongest enemy and your weakest ally gets +2|+2.",
             A("counter_added", dmg("strongest_enemy", 3), buff("weakest_ally", 2, 2), cond=step("titans", 3))),
        4: P("With 6 Titans called, the horn never stops: refill 2 mana each Round Start.",
             RS(op("refill_mana", amount=2), cond=at_least("titans", 6))),
    },
    B + "champ_ragna": {
        2: P("When you cast a Boulder, heal your Nexus 1.", A("spell_cast", heal("own_nexus", 1), cond=card_is(B + "boulder"))),
    },
    B + "champ_brunhar": {
        3: P("Every 3rd Trample, pick the path.",
             A("counter_added", pick(("Straight Through", "Grant your allies with Trample +2|+1.", buff("all_allies", 2, 1, with_keyword=B + "trample")),
                                     ("Over Them", "Deal 3 to all enemies.", dmg("all_enemies", 3)), ("Again", "Rally.", op("rally"))),
               cond=step("tramples", 3))),
    },
    B + "champ_tiko": {
        3: P("Every 5th spurt is a big one: your strongest ally gets +4|+4.", A("counter_added", buff("strongest_ally", 4, 4), cond=step("spurts", 5))),
        4: P("With 3 or more allies, they lift each other: +1|+0.", RS(buff("all_allies", 1, 0), cond=cmp(N("allies"), ">=", 3))),
    },
    B + "champ_vellka": {
        3: P("Every 4th Part, choose the fitting.",
             A("counter_added", pick(("Rivets", "Grant all allies +0|+3.", buff("all_allies", 0, 3)), ("Pistons", "Grant all allies +2|+0.", buff("all_allies", 2, 0)),
                                     ("Bearings", "The costliest card in your hand costs 3 less.",
                                      op("reduce_cost", cards="costliest_hand_card", amount=3))), cond=step("parts", 4))),
        4: P("It arrives polished: +1|+1.", A("ally_summoned", buff("event_unit", 1, 1), cond=card_sub("titan"))),
    },
}
