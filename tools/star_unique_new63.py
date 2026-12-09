"""Standalone 3-stars and signature item rules for the 63 champions of 2.1 (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring). Their kits live in tools/champions63."""
from star_rewrite import (A, RS, RE, S, U, dmg, heal, buff, gem, temp, kw, tkw, draw, ctr, summon, create, stun, frost,
                          stacks, op, C, N, SUB, cmp, at_least, card_is, card_type, card_sub, has_kw, is_other, any_)
from star_rewrite_new63 import CHAMPIONS

OLD = {c.cid: c for c in CHAMPIONS}
ONCE = {"once_round": True}
ENEMY_UP = cmp(N("enemies"), ">=", 1)
EC = {"event_cost": True}
TE, RE_, TO, X, B = "astra_elight:", "astra_rev:", "astra_torment:", "expansion1:", "beyond:"
RUNES = [X + "rune_of_" + r for r in ("iron", "star", "wolf", "ash", "ice")]
FORTUNES = [B + "fortune_" + f for f in ("falling_tent", "empty_chair", "cracked_mirror")]


def shackle(t):
    return [tkw(t, "cant_block"), kw(t, TO + "shackle"), ctr("shackled")]


def sleep(t):
    return [kw(t, B + "asleep"), stun(t), ctr("lulled")]


def old_item(cid):
    return list(OLD[cid].item_abilities or [])


UNIQUE = {
    # ------------------------------------------------------------------ Order of the Eternal Light
    TE + "champ_odile": U(
        S("Bell Tower", "When a Hallowed ally dies, heal your Nexus 2. Draw 1 the first time each round.",
          A("ally_dies", heal("own_nexus", 2), cond=has_kw("hallowed")),
          A("ally_dies", draw(1), cond=has_kw("hallowed"), **ONCE)),
        "When I block: Grant your Templar allies +0|+2.",
        A("on_block", buff("all_allies", 0, 2, with_subtype="templar"))),
    TE + "champ_benedikt": U(
        S("Mace Rack", "When you equip an ally, refill 1 mana and draw 1 (once a round).",
          A("ally_equipped", op("refill_mana", amount=1), draw(1), **ONCE)),
        "When I attack: Grant your Smith allies +1|+1.",
        A("on_attack", buff("all_allies", 1, 1, with_subtype="smith"))),
    TE + "champ_ysmeine": U(
        S("Choir Practice", "Round End: Grant your Pilgrim allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="pilgrim"))),
        "When summoned: Add a Verse and grant your allies +0|+1.",
        A("on_summon", ctr("verse", 1), buff("all_allies", 0, 1))),
    TE + "champ_lumen": U(
        S("Lantern Watch", "Round End: Grant your Knight allies +0|+2.",
          RE(buff("all_allies", 0, 2, with_subtype="knight"))),
        "When I attack: Advance your Beacons 1.",
        A("on_attack", op("advance_countdown", target="all_ally_landmarks", amount=1))),
    # ------------------------------------------------------------------ The Final Revelation
    RE_ + "champ_unburdened": U(
        S("Cast Off", "When you play a card that costs 0, draw 1 (once a round).",
          A("card_played", draw(1), cond=cmp(EC, "==", 0), **ONCE)),
        "When I attack: The costliest card in your hand costs 2 less.",
        A("on_attack", op("reduce_cost", cards="costliest_hand_card", amount=2))),
    RE_ + "champ_null": U(
        # Null rework (2026-12-09): enemies the Unmaking shrank to nothing are Unmade at Round End.
        S("Into the Hollow", "Round End: Unmake the weakest enemy follower if it has 1 or less Power.",
          RE(op("obliterate", target="weakest_enemy_follower"), ctr("void", 1), ctr("unmade", 1),
             cond=[cmp({"stat": "power", "of": "weakest_enemy_follower"}, "<=", 1), ENEMY_UP])),
        "When I kill a unit: Add 2 Void Shards.",
        A("on_kill", ctr("void", 2))),
    RE_ + "champ_orvanne": U(
        S("Echoing Step", "When an ally Recurs, draw 1 (once a round).",
          A("ally_recurs", draw(1), **ONCE)),
        "When summoned: Grant your other allies Recur.",
        A("on_summon", kw("other_allies", RE_ + "recur"))),
    RE_ + "champ_kethra": U(
        S("Counterweight", "Round End: If you have fewer units than the enemy, draw 1.",
          RE(draw(1), cond=cmp(N("allies"), "<", N("enemies")))),
        "When I block: If you have fewer units than the enemy, grant me +2|+2.",
        A("on_block", buff("self", 2, 2), cond=cmp(N("allies"), "<", N("enemies")))),
    # ------------------------------------------------------------------ Reign of Torment
    TO + "champ_vexis": U(
        S("Iron Cell", "When a Shackled enemy dies, draw 1 (once a round).",
          A("enemy_dies", draw(1), cond=has_kw(TO + "shackle"), **ONCE)),
        "When I attack: Shackle the strongest enemy.",
        A("on_attack", *shackle("strongest_enemy"), cond=ENEMY_UP)),
    TO + "champ_hollowmaw": U(
        S("Blood Altar", "When an ally with Last Breath dies, add 1 Offering and grant your Acolyte allies +1|+0.",
          A("ally_dies", ctr("offerings", 1), buff("all_allies", 1, 0, with_subtype="acolyte"), cond=has_kw("last_breath"))),
        "When I attack: Grant your allies with Last Breath +1|+0 this round.",
        *old_item(TO + "champ_hollowmaw"),
        A("on_attack", temp("all_allies", 1, 0, with_keyword="last_breath"))),
    TO + "champ_seratha": U(
        S("Fever Breaks", "When an enemy with Contagion dies, heal your Nexus 2 and draw 1 (once a round).",
          A("enemy_dies", heal("own_nexus", 2), draw(1), cond=has_kw(TO + "contagion"), **ONCE)),
        "When I strike: Give the strongest enemy Contagion.",
        A("on_strike", kw("strongest_enemy", TO + "contagion"), ctr("contagion", 1), cond=ENEMY_UP)),
    TO + "champ_dreadmaw": U(
        S("Dread Howl", "When an ally with Terror strikes the enemy Nexus, draw 1 (once a round).",
          A("ally_strikes_nexus", draw(1), cond=has_kw(TO + "terror"), **ONCE)),
        "When I attack: Enemies with 2 Power or less can't block this round.",
        A("on_attack", tkw("all_enemies", "cant_block", max_power=2))),
    # ------------------------------------------------------------------ Expansion 1 regions
    X + "champ_ruska": U(
        S("Blood Trail", "Round End: If an ally struck the enemy Nexus this round, grant your Bloodsworn allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="bloodsworn"), cond=at_least("nexus_strikes_round", 1))),
        "When I attack: Grant your Scouts +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_keyword="scout"))),
    X + "champ_vexa": U(
        S("Bloodsport", "When an ally with Challenger kills an enemy, add 2 Crowd and draw 1 (once a round).",
          A("ally_kills", ctr("crowd", 2), draw(1), cond=has_kw("challenger"), **ONCE)),
        "When I kill a unit: Add 2 Crowd and heal me fully.",
        A("on_kill", ctr("crowd", 2), heal("self", 99))),
    X + "champ_hrodna": U(
        S("Wreckage", "When an ally with Rampage kills an enemy, deal 1 to all enemies.",
          A("ally_kills", dmg("all_enemies", 1), cond=has_kw("rampage"))),
        "When I kill a unit: Grant your Gladiator allies +1|+1.",
        A("on_kill", buff("all_allies", 1, 1, with_subtype="gladiator"))),
    X + "champ_odran": U(
        S("Kindred Beasts", "When you summon a Beast, grant it +1|+1 and Barrier this round.",
          A("ally_summoned", buff("event_unit", 1, 1), tkw("event_unit", "barrier"), cond=card_sub("beast"))),
        "When I attack: Every Spirit gains 1 Bond.",
        A("on_attack", *[ctr("odran_bond_" + s) for s in ("boar", "wolf", "elk", "owl")])),
    X + "champ_ottavia": U(
        S("Close Ranks", "When you summon an ally with Flank, grant your allies +0|+1.",
          A("ally_summoned", buff("all_allies", 0, 1), cond=has_kw(X + "flank"))),
        "When I block: Grant me +2|+2 this round.",
        A("on_block", temp("self", 2, 2))),
    X + "champ_aldric": U(
        S("Muster Roll", "Round Start: Summon a Line Recruit.",
          RS(summon(X + "line_recruit"))),
        "When I attack: Grant your Soldier allies +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_subtype="soldier"))),
    X + "champ_livia": U(
        S("Dividends", "Round Start: If the Treasury holds 6 or more, draw 1.",
          RS(draw(1), cond=at_least("treasury", 6))),
        "When I strike: Add 2 to the Treasury.",
        A("on_strike", ctr("treasury", 2))),
    X + "champ_hask": U(
        S("Drill Sergeant", "When you summon a Yard Recruit, grant it Drill. Draw 1 the first time each round.",
          A("ally_summoned", kw("event_unit", X + "drill"), cond=card_is(X + "yard_recruit")),
          A("ally_summoned", draw(1), cond=card_is(X + "yard_recruit"), **ONCE)),
        "When I attack: Summon a Yard Recruit.",
        A("on_attack", summon(X + "yard_recruit"))),
    X + "champ_ulfra": U(
        S("Heavy Swing", "When an ally with Mighty attacks, deal 1 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 1), cond=has_kw(X + "mighty"))),
        "When I survive damage: Add 2 Might and grant me +1|+1.",
        A("on_survive_damage", ctr("might", 2), buff("self", 1, 1))),
    X + "champ_isveig": U(
        S("Rime Bite", "When you Frostbite an enemy, give it 1 Rime.",
          A("enemy_frostbitten", stacks("event_unit", X + "rime", 1))),
        "When I attack: Frostbite the strongest enemy.",
        A("on_attack", frost("strongest_enemy"), cond=ENEMY_UP)),
    X + "champ_brynja": U(
        S("Saga's End", "Round End: If you cast a spell this round, grant your Rimeborn allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="rimeborn"), cond=at_least("spells_cast_round", 1))),
        "When I strike: Create a Verse of Frost in hand.",
        A("on_strike", create(X + "verse_of_frost"))),
    X + "champ_tharald": U(
        S("Rune Echo", "When you cast a Rune, draw 1 (once a round).",
          A("spell_cast", draw(1), cond=any_(*[card_is(r) for r in RUNES]), **ONCE)),
        "When I attack: Grant your Rimeborn allies +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_subtype="rimeborn"))),
    X + "champ_ulla": U(
        S("Bear Hug", "When an ally with Slumber blocks, grant it +3|+0 this round.",
          A("ally_blocks", temp("event_unit", 3, 0), cond=has_kw(X + "slumber"))),
        "When I block: Heal me fully and grant me +1|+1.",
        A("on_block", heal("self", 99), buff("self", 1, 1))),
    X + "champ_sigrun": U(
        S("Omen of Plenty", "When you Foresee, draw 1 (once a round).",
          A("foreseen", draw(1), **ONCE)),
        "When I strike the enemy Nexus: Foresee 3.",
        A("on_nexus_strike", op("foresee", amount=3))),
    X + "champ_ignatia": U(
        S("Cinder Margin", "When you cast a Cinder Script, deal 2 to the strongest enemy.",
          A("spell_cast", dmg("strongest_enemy", 2), cond=[card_is(X + "cinder_script"), ENEMY_UP])),
        "When I strike the enemy Nexus: Create a Cinder Script in hand.",
        A("on_nexus_strike", create(X + "cinder_script"))),
    X + "champ_hadda": U(
        S("Kiln Glow", "Round End: Grant your Construct allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="construct"))),
        "When summoned: Create a Clay Golem in hand.",
        A("on_summon", create(X + "clay_golem"))),
    X + "champ_caldera": U(
        S("Lava Flow", "When an ally with Fireproof attacks, deal 1 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 1), cond=has_kw(X + "fireproof"))),
        "When I block: Grant your allies Fireproof.",
        A("on_block", kw("all_allies", X + "fireproof"))),
    X + "champ_garn": U(
        S("Quench Steam", "When you cast a spell, Forge your strongest ally 1.",
          A("spell_cast", op("forge", target="strongest_ally", amount=1))),
        "When I attack: Forge me 2.",
        A("on_attack", op("forge", target="self", amount=2))),
    X + "champ_hulda": U(
        S("Melt Down", "When an enemy dies, smelt 1 Ingot and your strongest ally gets +1|+0.",
          A("enemy_dies", ctr("ingots", 1), buff("strongest_ally", 1, 0))),
        "When I kill a unit: Grant your Smith allies +1|+1.",
        A("on_kill", buff("all_allies", 1, 1, with_subtype="smith"))),
    X + "champ_ambrel": U(
        S("Grand Catalogue", "Round End: If you have played 8 or more different cards, draw 1.",
          RE(draw(1), cond=at_least("different_cards", 8))),
        "When summoned: Conjure a card that costs 3 or less.",
        A("on_summon", op("conjure", max_cost=3))),
    X + "champ_pell": U(
        S("Beta Testers", "When you summon a Prototype ally, Iterate.",
          A("ally_summoned", op("iterate", keyword=X + "prototype", power=1, health=1), ctr("iterations", 1),
            cond=has_kw(X + "prototype"))),
        "When I attack: Iterate.",
        A("on_attack", op("iterate", keyword=X + "prototype", power=1, health=1), ctr("iterations", 1))),
    X + "champ_vosk": U(
        S("Pressure Valve", "When an ally with Redline survives damage, grant it +2|+0.",
          A("ally_survives_damage", buff("event_unit", 2, 0), cond=has_kw(X + "redline"))),
        "When I kill a unit: Heal me fully and add 1 Overclock.",
        A("on_kill", heal("self", 99), ctr("overclocks", 1))),
    X + "champ_ilvane": U(
        S("Static Charge", "When you cast your first spell in a round, gain 1 spell mana.",
          A("spell_cast", op("gain_spell_mana", amount=1), cond=cmp(C("spells_cast_round"), "==", 1))),
        "When I attack: Create a Storm Spark in hand.",
        A("on_attack", create(X + "storm_spark"))),
    X + "champ_selka": U(
        S("Night Sky", "Round Start: If you have 2 or more Celestial allies, draw 1.",
          RS(draw(1), cond=cmp(SUB("celestial"), ">=", 2))),
        "When summoned: Conjure a Celestial.",
        A("on_summon", op("conjure", card_type="unit", subtype="celestial"))),
    X + "champ_teodric": U(
        S("Mirror Shield", "When the enemy casts a spell, heal your allies 1.",
          A("enemy_plays", heal("all_allies", 1), cond=card_type("spell"))),
        "When summoned: Grant your Monk allies Spellshield.",
        A("on_summon", kw("all_allies", "spellshield", with_subtype="monk"))),
    X + "champ_grenna": U(
        S("Deep Roots", "Round End: Grant your Treant allies +2|+2.",
          RE(buff("all_allies", 2, 2, with_subtype="treant"))),
        "When summoned: Gain 1 mana gem.",
        A("on_summon", gem())),
    X + "champ_fen": U(
        S("Shared Snack", "When you play a Badger Treat, draw 1.",
          A("card_played", draw(1), cond=card_is(X + "badger_treat"))),
        "When I attack: Grant your allies with Companion +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_keyword=X + "companion"))),
    X + "champ_morel": U(
        S("Mushroom Ring", "When a Spore dies, grant your weakest ally +1|+1.",
          A("ally_dies", buff("weakest_ally", 1, 1), cond=card_is(X + "spore"))),
        "When I attack: Summon a Spore.",
        A("on_attack", summon(X + "spore"))),
    X + "champ_sabeth": U(
        S("Candle Vigil", "Round End: If you have a landmark, grant your Witch allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="witch"), cond=cmp(N("landmarks"), ">=", 1))),
        "When summoned: Create a Black Candle in hand.",
        A("on_summon", create(X + "black_candle"))),
    X + "champ_mordecai": U(
        S("Margins", "Round End: If you have 6 or more Ink, draw 1.",
          RE(draw(1), cond=at_least("ink", 6))),
        "When I attack: Add 2 Ink and draw 1 (once a round).",
        A("on_attack", ctr("ink", 2), draw(1), **ONCE)),
    X + "champ_marisol": U(
        S("Spring Tide", "When you heal your Nexus past full, draw 1 (once a round).",
          A("nexus_overheals", draw(1), **ONCE)),
        "When I strike: Heal your Nexus 3.",
        A("on_strike", heal("own_nexus", 3))),
    X + "champ_wrack": U(
        S("Wreckers' Haul", "When an Ephemeral ally dies, draw 1 (once a round).",
          A("ally_dies", draw(1), cond=has_kw("ephemeral"), **ONCE)),
        "When I attack: The enemy discards the top 2 cards of their deck.",
        A("on_attack", op("mill", amount=2, side="enemy", wash_up=True))),
    # ------------------------------------------------------------------ The Hollow Carnival
    B + "champ_moxie": U(
        S("Big Top", "When a Balloon pops, deal 1 to the strongest enemy.",
          A("balloon_pops", dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        "When I attack: Summon a Balloon.",
        A("on_attack", op("balloon"))),
    B + "champ_corvo": U(
        S("Curtain Call", "When a Balloon pops, grant your Performer allies +1|+0.",
          A("balloon_pops", buff("all_allies", 1, 0, with_subtype="performer"))),
        "When summoned: Summon 2 Balloons.",
        A("on_summon", op("balloon"), op("balloon"))),
    B + "champ_zell": U(
        S("Reading the Cards", "When a Fortune comes true, draw 1 (once a round).",
          A("hex_bursts", draw(1), **ONCE)),
        "When I attack: Plant a random Fortune among the top 3 cards of the enemy deck.",
        A("on_attack", op("choose_random", options=[[op("shuffle_into_deck", side="enemy", card=f, within=3)]
                                                    for f in FORTUNES]))),
    B + "champ_otto": U(
        S("Spotter", "When an ally with Strongman survives damage, grant it +1|+1.",
          A("ally_survives_damage", buff("event_unit", 1, 1), cond=has_kw(B + "strongman"))),
        "When I survive damage: Add 1 lift and grant me +1|+2.",
        A("on_survive_damage", ctr("lifts", 1), buff("self", 1, 2))),
    B + "champ_vesper": U(
        S("Knife Trick", "When you play a Thrown Knife, grant your weakest ally +1|+1.",
          A("card_played", buff("weakest_ally", 1, 1), cond=card_is(B + "thrown_knife"))),
        "When I attack: Create a Thrown Knife in hand.",
        A("on_attack", create(B + "thrown_knife"))),
    B + "champ_mirthmaker": U(
        S("Wind-Up", "Round End: Grant your Toy allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="toy"))),
        "When I kill a unit: Create a Wind-up Toy in hand.",
        A("on_kill", create(B + "windup_toy"))),
    B + "champ_tilda": U(
        S("Safety Net", "When an ally with Leap attacks, heal it fully and grant it +0|+1.",
          A("ally_attacks", heal("event_unit", 99), buff("event_unit", 0, 1), cond=has_kw(B + "leap"))),
        "When summoned: Grant your Scouts +1|+1.",
        A("on_summon", buff("all_allies", 1, 1, with_keyword="scout"))),
    B + "champ_barnaby": U(
        S("Feeding Time", "When an allied countdown ends, grant your Beast allies +2|+0 this round.",
          A("ally_countdown_completes", temp("all_allies", 2, 0, with_subtype="beast"))),
        "When I block: Grant your Beast allies +1|+1.",
        A("on_block", buff("all_allies", 1, 1, with_subtype="beast"))),
    B + "champ_calliope": U(
        S("Sweet Dreams", "When a Sleeping enemy dies, draw 1 (once a round).",
          A("enemy_dies", draw(1), cond=has_kw(B + "asleep"), **ONCE)),
        "When I attack: Put the weakest enemy to Sleep.",
        A("on_attack", *sleep("weakest_enemy"), cond=ENEMY_UP)),
    B + "champ_gutterlamp": U(
        S("Fire Eater", "When an ally with Swallow attacks, deal 1 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 1), cond=has_kw(B + "swallow"))),
        "When I attack: Grant me 1 Swallow.",
        A("on_attack", stacks("self", B + "swallow", 1))),
    # ------------------------------------------------------------------ The Drake Clans
    B + "champ_vashka": U(
        S("Egg Tooth", "When you summon a drake, give your weakest ally Eggbound.",
          A("ally_summoned", kw("weakest_ally", B + "eggbound"), cond=[card_sub("drake"), is_other()])),
        "When summoned: Lay a Drake Egg.",
        A("on_summon", summon(B + "drake_egg"))),
    B + "champ_kestrel": U(
        S("Wingman", "When you mount an ally, draw 1 (once a round).",
          A("ally_grafted", draw(1), **ONCE)),
        "When I attack: Summon a Fledgling Rider.",
        A("on_attack", summon(B + "fledgling_rider"))),
    B + "champ_thorvaxis": U(
        S("Ancient Fury", "When you summon a drake costing 5 or more, deal 2 to the strongest enemy.",
          A("ally_summoned", dmg("strongest_enemy", 2), cond=[card_sub("drake"), cmp(EC, ">=", 5), ENEMY_UP])),
        "When I attack: Grant your drakes +2|+0 this round.",
        A("on_attack", temp("all_allies", 2, 0, with_subtype="drake"))),
    B + "champ_rangva": U(
        S("Clan Moot", "When you summon a drake with Clanbond, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[card_sub("drake"), has_kw(B + "clanbond"), is_other()], **ONCE)),
        "When summoned: Summon a Clan Whelp.",
        A("on_summon", summon(B + "clan_whelp"))),
    B + "champ_glimmerscale": U(
        S("Dragon's Tithe", "When you spend a Hoard Coin, draw 1 (once a round).",
          A("spell_cast", draw(1), cond=card_is(B + "hoard_coin"), **ONCE)),
        "When I strike the enemy Nexus: Create a Hoard Coin in hand.",
        A("on_nexus_strike", create(B + "hoard_coin"))),
    B + "champ_ysra": U(
        S("Saddle Fire", "When you summon a Rider ally, grant it Breath and +1|+0.",
          A("ally_summoned", kw("event_unit", B + "breath"), buff("event_unit", 1, 0),
            cond=[card_sub("rider"), is_other()])),
        "When I strike: Deal 2 to the weakest enemy.",
        A("on_strike", dmg("weakest_enemy", 2), cond=ENEMY_UP)),
    B + "champ_tavi": U(
        S("Updraft", "When you summon a drake, grant it Elusive this round and +1|+0.",
          A("ally_summoned", tkw("event_unit", "elusive"), buff("event_unit", 1, 0),
            cond=[card_sub("drake"), is_other()])),
        "When I strike the enemy Nexus: The units in your hand cost 1 less.",
        A("on_nexus_strike", op("reduce_cost", cards="hand_units", amount=1))),
    B + "champ_durga": U(
        S("Scale Wall", "When an ally with Scaled blocks, grant it +2|+2 this round.",
          A("ally_blocks", temp("event_unit", 2, 2), cond=has_kw(B + "scaled"))),
        "When I attack: Create a Drakescale Mail in hand.",
        A("on_attack", create(B + "drakescale_mail"))),
    B + "champ_pip_and_cinder": U(
        S("Play Fight", "When an ally with Imprint attacks, grant it +2|+0 this round.",
          A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw(B + "imprint"))),
        "When summoned: Grant your drakes +1|+1.",
        A("on_summon", buff("all_allies", 1, 1, with_subtype="drake"))),
    B + "champ_vyrrith": U(
        S("Old Skin", "When an allied drake dies, heal your Nexus 2 and grant your Molt allies +1|+0.",
          A("ally_dies", heal("own_nexus", 2), buff("all_allies", 1, 0, with_keyword=B + "molt"), cond=card_sub("drake"))),
        "When I survive damage: Grant me +2|+2.",
        A("on_survive_damage", buff("self", 2, 2))),
    # ------------------------------------------------------------------ Expansion 1 additions (after 2.1)
    X + "champ_thyra": U(
        S("Tomb of Glass", "When you Frostbite an enemy: Bury 1 card from the bottom of the enemy deck and grant your "
          "Thaw allies +0|+1.",
          A("enemy_frostbitten", op("mill", amount=1, side="enemy", bottom=True),
            buff("all_allies", 0, 1, with_keyword=X + "thaw"))),
        "When summoned: Frostbite every enemy with 3 or less Power.",
        A("on_summon", frost("all_enemies", max_power=3))),
    X + "champ_celandine": U(
        S("Bells in the Pack", "When a Chime rings: Grant the units in your hand +1|+1.",
          A("chime_rung", op("buff_hand", cards="hand_units", power=1, health=1))),
        "When I attack: Ring a Chime.",
        A("on_attack", op("ring", count=1))),
    # ------------------------------------------------------------------ Hikari Academy addition (after 2.1)
    B + "champ_hinako": U(
        S("Shrine of Small Prayers", "When an ally dies: Grant Hinako Everywhere +1|+1, and 1 Devotion if she is on "
          "the board.",
          A("ally_dies", buff("all_allies", 1, 1, with_keyword=B + "godspark", everywhere=True),
            dict(ctr("hinako_devotion"), conditions=[any_(*[{"type": "champion_on_board", "card": B + f} for f in
                                                           ("hinako", "hinako_2", "hinako_3", "hinako_4",
                                                            "hinako_5")])]))),
        "When I strike: Grant your other allies +1|+1.",
        A("on_strike", buff("all_allies", 1, 1, without_keyword=B + "godspark"))),
}
