"""Standalone 3-stars and signature item rules for the 60 Worlds Beyond champions (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring)."""
from star_rewrite import (A, GS, RS, RE, S, U, dmg, heal, drain, buff, temp, kw, tkw, draw, ctr, summon, create, stun,
                          stacks, op, C, N, cmp, card_is, card_type, card_sub, has_kw, is_other)
from star_rewrite_beyond import P, ENEMY_UP, TWO_ALLIES, EC, CHAMPIONS, mutate, crush

OLD = {c.cid: c for c in CHAMPIONS}


def reword1(cid, text):
    """The 1-star keeps the old 3-star's abilities but says them in words of its own (the old III texts were one
    template shared by several champions)."""
    c = OLD[cid]
    return {1: S(c.stars[1].name, text, *c.stars[3].abilities)}


ONCE = {"once_round": True}
POWER_OF_STRONGEST = {"stat": "power", "of": "strongest_ally"}

UNIQUE = {
    # Hikari Academy
    P + "champ_ayame": U(
        S("Hall Monitor", "Round End: Give every enemy with 1 Power or less Detention.",
          RE(kw("all_enemies", P + "detention", max_power=1), ctr("detentions", 1), cond=ENEMY_UP)),
        "When summoned: Stun every enemy with 2 Power or less.",
        A("on_summon", stun("all_enemies", max_power=2))),
    P + "champ_haru": U(
        S("Fast Friends", "When you summon an ally with Bonded, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[has_kw(P + "bonded"), is_other()], **ONCE)),
        "When summoned: Grant your allies +0|+2.",
        A("on_summon", buff("all_allies", 0, 2))),
    P + "champ_hoshi": U(
        S("Sealed Away", "When an enemy dies, the costliest card in your hand costs 1 less.",
          A("enemy_dies", op("reduce_cost", cards="costliest_hand_card", amount=1))),
        "When I kill a unit: Grant your allies +1|+0 this round.",
        A("on_kill", temp("all_allies", 1, 0))),
    P + "champ_kaiden": U(
        S("Night Shift", "Round Start: Gain 1 Light and grant your Student allies +0|+1.",
          RS(ctr("light", 1), buff("all_allies", 0, 1, with_subtype="student"))),
        "When I attack: Deal 2 to the strongest enemy.",
        A("on_attack", dmg("strongest_enemy", 2), cond=ENEMY_UP)),
    P + "champ_koharu": U(
        S("Second Wind", "When you play your second card in a round, draw 1.",
          A("card_played", draw(1), cond=cmp(C("cards_played_round"), "==", 2))),
        "When I strike the enemy Nexus: Refill 2 mana.",
        A("on_nexus_strike", op("refill_mana", amount=2))),
    P + "champ_kyo": U(
        S("Mind Blank", "Round Start: Stun every enemy with 1 Power or less.",
          RS(stun("all_enemies", max_power=1), ctr("psi", 1), cond=ENEMY_UP)),
        "When I attack: The strongest enemy gets -2|-0 this round.",
        A("on_attack", temp("strongest_enemy", -2, 0), cond=ENEMY_UP)),
    P + "champ_reiko": U(
        S("Recess Vote", "Round End: Grant your Council allies +0|+2.",
          RE(buff("all_allies", 0, 2, with_keyword=P + "council"), ctr("votes", 1))),
        "When summoned: Grant your other allies +1|+0.",
        A("on_summon", buff("other_allies", 1, 0))),
    P + "champ_rin": U(
        S("Advance the Pawns", "When an ally strikes the enemy Nexus, grant your weakest ally Promote.",
          A("ally_strikes_nexus", kw("weakest_ally", P + "promote"))),
        "When I strike the enemy Nexus: Grant your weakest ally Elusive and +1|+1.",
        A("on_nexus_strike", kw("weakest_ally", "elusive"), buff("weakest_ally", 1, 1))),
    P + "champ_takumi": U(
        S("Pit Crew", "Round End: Heal your equipped allies fully. Grant your Mecha allies +0|+2.",
          RE(heal("all_equipped_allies", 99), buff("all_allies", 0, 2, with_subtype="mecha"))),
        "When I attack: Grant me +3|+0 this round.",
        A("on_attack", temp("self", 3, 0))),
    P + "champ_tokiko": U(
        S("Rewind Shock", "When an ally with Rewind dies, deal 1 to all enemies.",
          A("ally_dies", dmg("all_enemies", 1), cond=has_kw(P + "rewind"))),
        "When I survive damage: Heal me fully and grant me +1|+0.",
        A("on_survive_damage", heal("self", 99), buff("self", 1, 0))),
    # The Ashfall Frontier
    P + "champ_ada": U(
        S("Collect the Reward", "When a Vulnerable enemy dies, grant your champions +1|+1. Draw 1 the first time each round.",
          A("enemy_dies", buff("ally_champions", 1, 1), cond=has_kw("vulnerable")),
          A("enemy_dies", draw(1), cond=has_kw("vulnerable"), **ONCE)),
        "When I attack: The strongest enemy becomes Vulnerable this round.",
        A("on_attack", tkw("strongest_enemy", "vulnerable"), cond=ENEMY_UP),
        fix=reword1(P + "champ_ada", "Game Start: Count 2 toward my level-up. Round Start: Your strongest ally becomes a Challenger with +1|+0 this round.")),
    P + "champ_ezra": U(
        S("Chain Gang", "Round End: Grant your Lawman allies +1|+1 for every enemy you have captured (up to 3).",
          RE(buff("all_allies", {"min": [C("units_captured"), 3]}, {"min": [C("units_captured"), 3]},
                  with_subtype="lawman"))),
        "When I kill a unit: Grant your Lawman allies +1|+1.",
        A("on_kill", buff("all_allies", 1, 1, with_subtype="lawman"))),
    P + "champ_grady": U(
        S("Chain Reaction", "When an ally with Fuse dies, deal 2 to all enemies.",
          A("ally_dies", dmg("all_enemies", 2), cond=has_kw(P + "fuse"))),
        "When I attack: Deal 1 to all enemies.",
        A("on_attack", dmg("all_enemies", 1))),
    P + "champ_hettie": U(
        S("Tonic Tab", "When you cast a Tonic, heal your Nexus 2 and your weakest ally 2.",
          A("spell_cast", heal("own_nexus", 2), heal("weakest_ally", 2), cond=card_sub("tonic"))),
        "When I strike: Heal your allies 1.",
        A("on_strike", heal("all_allies", 1))),
    P + "champ_hosea": U(
        S("Steam Whistle", "When you play a unit that costs 5 or more, draw 1 and refill 1 mana (once a round).",
          A("card_played", draw(1), op("refill_mana", amount=1), cond=[card_type("unit"), cmp(EC, ">=", 5)], **ONCE)),
        "When summoned: The costliest unit in your hand costs 2 less.",
        A("on_summon", op("reduce_cost", cards="costliest_hand_unit", amount=2))),
    P + "champ_jed": U(
        S("Assay Office", "When you play a Gold Nugget, gain 1 adventure gold and refill 1 mana.",
          A("card_played", op("gain_gold", amount=1), op("refill_mana", amount=1), cond=card_is(P + "gold_nugget"))),
        "When I strike the enemy Nexus: Create a Gold Nugget in hand.",
        A("on_nexus_strike", create(P + "gold_nugget"))),
    P + "champ_mae": U(
        S("Covering Fire", "When you summon an ally with Quick Attack, deal 1 to the strongest enemy.",
          A("ally_summoned", dmg("strongest_enemy", 1), cond=[has_kw("quick_attack"), ENEMY_UP])),
        "When I attack: Deal 2 to the weakest enemy.",
        A("on_attack", dmg("weakest_enemy", 2), cond=ENEMY_UP)),
    P + "champ_odessa": U(
        S("Bad Blood", "When an enemy with Venom dies, heal your Nexus 2 and grant your Beast allies +1|+0.",
          A("enemy_dies", heal("own_nexus", 2), buff("all_allies", 1, 0, with_subtype="beast"), cond=has_kw(P + "venom"))),
        "When I kill a unit: Heal me fully and heal your Nexus 2.",
        A("on_kill", heal("self", 99), heal("own_nexus", 2))),
    P + "champ_silas": U(
        S("Quick Reload", "When an ally kills a unit, Load 2 on it.",
          A("ally_kills", stacks("event_unit", P + "rounds", 2))),
        "When I attack: Deal 1 to a random enemy, twice.",
        A("on_attack", dmg("random_enemy", 1), dmg("random_enemy", 1), cond=ENEMY_UP)),
    P + "champ_wren": U(
        S("Trample Trail", "When an ally with Overwhelm strikes the enemy Nexus, draw 1 (once a round).",
          A("ally_strikes_nexus", draw(1), cond=has_kw("overwhelm"), **ONCE)),
        "When I strike the enemy Nexus: Grant your Beast allies +1|+1.",
        A("on_nexus_strike", buff("all_allies", 1, 1, with_subtype="beast"))),
    # The Gaslit Veil
    P + "champ_aisling": U(
        S("Mourning Bell", "Round End: Heal your Nexus 1 for each ally that has died (up to 4).",
          RE(heal("own_nexus", {"min": [N("dead_allies"), 4]}), cond=cmp(N("dead_allies"), ">=", 1))),
        "When I attack: All enemies get -1|-0 this round.",
        A("on_attack", temp("all_enemies", -1, 0)),
        fix=reword1(P + "champ_aisling", "Game Start: Count 2 toward my level-up. Round Start: Your weakest ally gets Wail, and so does one ally at random.")),
    P + "champ_edmund": U(
        S("Thick Hide", "When an ally with Feral survives damage, heal your Nexus 2.",
          A("ally_survives_damage", heal("own_nexus", 2), cond=has_kw(P + "feral"))),
        "When I block: Grant your allies +0|+1.",
        A("on_block", buff("all_allies", 0, 1))),
    P + "champ_grimwald": U(
        S("Long Watch", "Round Start: If you don't have the attack token, grant your allies +0|+2 this round.",
          RS(temp("all_allies", 0, 2), cond=cmp(N("attack_token"), "==", 0))),
        "When I block: Stun the unit I block.",
        A("on_block", stun("event_unit"))),
    P + "champ_linnet": U(
        S("Snipped Strings", "When a Cursed enemy dies, heal your Nexus 2. Draw 1 the first time each round.",
          A("enemy_dies", heal("own_nexus", 2), cond=has_kw(P + "cursed")),
          A("enemy_dies", draw(1), cond=has_kw(P + "cursed"), **ONCE)),
        "When I survive damage: Deal 2 to the enemy Nexus.",
        A("on_survive_damage", dmg("enemy_nexus", 2))),
    P + "champ_lucan": U(
        S("Holy Ground", "When you summon a Hunter ally, heal your allies 2 and grant it +1|+1.",
          A("ally_summoned", heal("all_allies", 2), buff("event_unit", 1, 1), cond=[card_sub("hunter"), is_other()])),
        "When I attack: Silence the strongest enemy.",
        A("on_attack", op("silence", target="strongest_enemy"), ctr("sanctified", 1), cond=ENEMY_UP)),
    P + "champ_morwen": U(
        S("Blood Tithe", "When an ally with Lifesteal strikes the enemy Nexus, grant it +1|+1.",
          A("ally_strikes_nexus", buff("event_unit", 1, 1), cond=has_kw("lifesteal"))),
        "When I strike: Heal your Nexus 2 and grant me +1|+0.",
        A("on_strike", heal("own_nexus", 2), buff("self", 1, 0)),
        fix=reword1(P + "champ_morwen", "Game Start: Count 2 toward my level-up. Your Ephemeral allies arrive with Lifesteal and +1|+0.")),
    P + "champ_nell": U(
        S("Crow's Cover", "Round Start: Your allies with Carrion get Elusive this round.",
          RS(tkw("all_allies", "elusive", with_keyword=P + "carrion"))),
        "When I kill a unit: Grant your Beast allies +1|+1.",
        A("on_kill", buff("all_allies", 1, 1, with_subtype="beast"))),
    P + "champ_ottilie": U(
        S("Restless Spirits", "When an Ephemeral ally dies, deal 1 to the strongest enemy.",
          A("ally_dies", dmg("strongest_enemy", 1), cond=[has_kw("ephemeral"), ENEMY_UP])),
        "When I attack: Grant your Ephemeral allies +2|+0 this round.",
        A("on_attack", temp("all_allies", 2, 0, with_keyword="ephemeral")),
        fix=reword1(P + "champ_ottilie", "Game Start: Count 2 toward my level-up. Each Ephemeral ally you summon gets +3|+2.")),
    P + "champ_pike": U(
        S("Fresh Parts", "When an enemy dies, grant your Construct allies +1|+0.",
          A("enemy_dies", buff("all_allies", 1, 0, with_subtype="construct"))),
        "When I strike: Add 1 Spare Part and grant me +1|+0.",
        A("on_strike", ctr("spare_parts", 1), buff("self", 1, 0))),
    P + "champ_thale": U(
        S("Following Leads", "When an ally with Clue attacks, grant it +1|+1 this round.",
          A("ally_attacks", temp("event_unit", 1, 1), cond=has_kw(P + "clue"))),
        "When I kill a unit: Add 1 Clue and draw 1 (once a round).",
        A("on_kill", ctr("clues", 1), draw(1), **ONCE)),
    # The Gilded Necropolis
    P + "champ_abaket": U(
        S("Prowling Pride", "Round Start: Your Beast allies get +1|+0 and Quick Attack this round.",
          RS(temp("all_allies", 1, 0, with_subtype="beast"), tkw("all_allies", "quick_attack", with_subtype="beast"))),
        "When I kill a unit: Grant me Elusive and +1|+1.",
        A("on_kill", kw("self", "elusive"), buff("self", 1, 1)),
        fix={1: S("Temple Cats", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest and strongest allies Pounce.",
                 GS(ctr("pounces", 2)), RS(kw("weakest_ally", P + "pounce"), kw("strongest_ally", P + "pounce")))}),
    P + "champ_ashenti": U(
        S("Wrapped Tight", "When you summon a Mummy ally, all enemies get -1|-0 this round.",
          A("ally_summoned", temp("all_enemies", -1, 0), ctr("shrouded", 1), cond=[card_sub("mummy"), is_other()])),
        "When I block: The strongest enemy gets -2|-0 for good.",
        A("on_block", buff("strongest_enemy", -2, 0), cond=ENEMY_UP)),
    P + "champ_hekau": U(
        S("Riddle Ward", "When you Foresee, grant your Sentinel allies +0|+2.",
          A("foreseen", buff("all_allies", 0, 2, with_subtype="sentinel"))),
        "When I attack: Foresee 1 and draw 1 (once a round).",
        A("on_attack", op("foresee", amount=1), draw(1), **ONCE)),
    P + "champ_mereku": U(
        S("Organ Offering", "When an ally with Canopic dies, heal your Nexus 2 and grant your strongest ally +1|+0.",
          A("ally_dies", heal("own_nexus", 2), buff("strongest_ally", 1, 0), cond=has_kw(P + "canopic"))),
        "When summoned: Grant your Mummy allies +1|+1.",
        A("on_summon", buff("all_allies", 1, 1, with_subtype="mummy")),
        fix=reword1(P + "champ_mereku", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest ally Canopic. Then grant a random ally Canopic too.")),
    P + "champ_nebkhet": U(
        S("Restoration", "Round End: Heal your allies with Monument fully.",
          RE(heal("all_allies", 99, with_keyword=P + "monument"))),
        "When summoned: Grant your weakest other ally Monument.",
        A("on_summon", kw("weakest_other_ally", P + "monument"), cond=TWO_ALLIES)),
    P + "champ_nefrekka": U(
        S("Defiant Curse", "When an ally refuses to die, deal 2 to the enemy Nexus.",
          A("ally_refuses_death", dmg("enemy_nexus", 2))),
        "When summoned: Grant your strongest other ally Deathless.",
        A("on_summon", kw("strongest_other_ally", "deathless"), cond=TWO_ALLIES)),
    P + "champ_ourin": U(
        S("Hourglass Gift", "Round End: Grant your allies with Sandglass +1|+1.",
          RE(buff("all_allies", 1, 1, with_keyword=P + "sandglass"))),
        "When I strike: Refill 1 mana.",
        A("on_strike", op("refill_mana", amount=1))),
    P + "champ_saphiri": U(
        S("Morning Light", "When you cast your first spell in a round, heal your allies 2.",
          A("spell_cast", heal("all_allies", 2), cond=cmp(C("spells_cast_round"), "==", 1))),
        "When summoned: Heal your Nexus 3 and your allies 1.",
        A("on_summon", heal("own_nexus", 3), heal("all_allies", 1))),
    P + "champ_takharu": U(
        S("Shell Plating", "When you summon a Sacred Scarab, grant it Tough and +1|+0.",
          A("ally_summoned", kw("event_unit", "tough"), buff("event_unit", 1, 0), cond=card_is(P + "sacred_scarab"))),
        "When I attack: Summon a Sacred Scarab.",
        A("on_attack", summon(P + "sacred_scarab"))),
    P + "champ_teremun": U(
        S("Royal Audit", "Round End: If the enemy holds 5 or more cards, drain 2 from the enemy Nexus and Tithe.",
          RE(drain("enemy_nexus", 2), op("tax", cards="random_hand_card", amount=1), ctr("tithed", 1),
             cond=cmp(N("enemy_hand"), ">=", 5))),
        "When I attack: Tithe twice.",
        A("on_attack", op("tax", cards="random_hand_card", amount=1), op("tax", cards="random_hand_card", amount=1),
          ctr("tithed", 2))),
    # The Moonward Isles
    P + "champ_chiyo": U(
        S("Falling Petals", "When an ally with Blossom dies, draw 1 (once a round).",
          A("ally_dies", draw(1), cond=has_kw(P + "blossom"), **ONCE)),
        "When I strike: Grant your Yokai allies +1|+0.",
        A("on_strike", buff("all_allies", 1, 0, with_subtype="yokai")),
        fix=reword1(P + "champ_chiyo", "Game Start: Count 3 toward my level-up. Round Start: Grant Blossom to your weakest ally and to one random ally.")),
    P + "champ_daigo": U(
        S("Encore", "Round End: Beat 1 on every ally.",
          RE(stacks("all_allies", P + "drumbeat", 1))),
        "When I attack: Grant all attacking allies +1|+1 this round.",
        A("on_attack", temp("attacking_allies", 1, 1))),
    P + "champ_hanae": U(
        S("Guarded Calm", "When an ally with Serenity blocks, grant it +2|+2 this round.",
          A("ally_blocks", temp("event_unit", 2, 2), cond=has_kw(P + "serenity"))),
        "Round End: If you didn't attack this round, grant me +2|+2.",
        A("round_end", buff("self", 2, 2), cond=cmp(C("attacks_round"), "==", 0))),
    P + "champ_hayato": U(
        S("Counterstroke", "When an ally blocks, grant it +1|+1 and Quick Attack this round.",
          A("ally_blocks", temp("event_unit", 1, 1), tkw("event_unit", "quick_attack"))),
        "When I block: Grant me Barrier.",
        A("on_block", tkw("self", "barrier"))),
    P + "champ_hisoka": U(
        S("Tailwind", "When you summon an Elusive ally, deal 1 to the weakest enemy.",
          A("ally_summoned", dmg("weakest_enemy", 1), cond=[has_kw("elusive"), ENEMY_UP])),
        "When I strike the enemy Nexus: Gust the weakest enemy back to hand.",
        A("on_nexus_strike", op("recall", target="weakest_enemy"), ctr("gusted", 1), cond=ENEMY_UP)),
    P + "champ_kenzo": U(
        S("Pruned Strength", "When an ally with Regeneration attacks, grant it +2|+0 this round.",
          A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw("regeneration"))),
        "When I survive damage: Grant me +1|+1 and your weakest ally +1|+0.",
        A("on_survive_damage", buff("self", 1, 1), buff("weakest_ally", 1, 0))),
    P + "champ_kuroha": U(
        S("Smoke Bomb", "When an ally with Lurk attacks, deal 1 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 1), cond=has_kw("lurk"))),
        "When summoned: The units in your hand get +1|+1.",
        A("on_summon", op("buff_hand", cards="hand_units", power=1, health=1))),
    P + "champ_sumi": U(
        S("Quick Sketch", "When you cast a spell that costs 2 or less, your Inked allies get Elusive this round.",
          A("spell_cast", tkw("all_allies", "elusive", with_keyword=P + "inked"), cond=cmp(EC, "<=", 2))),
        "When I attack: Your Inked allies get +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_keyword=P + "inked"))),
    P + "champ_tomoe": U(
        S("Open Challenge", "When you summon a Samurai ally, it duels the weakest enemy.",
          A("ally_summoned", op("duel", target="weakest_enemy", fighter="event_unit"),
            cond=[card_sub("samurai"), is_other(), ENEMY_UP])),
        "When summoned: I duel the strongest enemy.",
        A("on_summon", op("duel", target="strongest_enemy", fighter="self"), cond=ENEMY_UP)),
    P + "champ_tsubaki": U(
        S("Burning Tails", "Round Start: Enemies with Foxfire get -1|-0 this round.",
          RS(temp("all_enemies", -1, 0, with_keyword=P + "foxfire"))),
        "When I attack: Deal 1 to the strongest and the weakest enemy.",
        A("on_attack", dmg("strongest_enemy", 1), dmg("weakest_enemy", 1), cond=ENEMY_UP)),
    # The Starfall
    P + "champ_aunee": U(
        S("Starward", "Round End: If your strongest ally has 8 or more Power, draw 1.",
          RE(draw(1), cond=cmp(POWER_OF_STRONGEST, ">=", 8))),
        "When I strike the enemy Nexus: Grant your strongest ally +2|+0.",
        A("on_nexus_strike", buff("strongest_ally", 2, 0))),
    P + "champ_ixa": U(
        S("Signal Received", "When an allied countdown ends, draw 1 (once a round).",
          A("ally_countdown_completes", draw(1), **ONCE)),
        "When I attack: Advance your landmarks 1.",
        A("on_attack", op("advance_countdown", target="all_ally_landmarks", amount=1))),
    P + "champ_kessa": U(
        S("Clone Rush", "When an Ephemeral ally attacks, grant it +2|+0 this round.",
          A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw("ephemeral"))),
        "When I attack: Grant your Ephemeral allies Quick Attack this round.",
        A("on_attack", tkw("all_allies", "quick_attack", with_keyword="ephemeral"))),
    P + "champ_nnel": U(
        S("Spore Cloud", "Round Start: Your weakest ally mutates twice.",
          RS(mutate("weakest_ally"), mutate("weakest_ally"))),
        "When I survive damage: I mutate.",
        A("on_survive_damage", mutate("self"))),
    P + "champ_oxx": U(
        S("Gorged", "Round End: If you have 2 or more unspent mana, draw 1.",
          RE(draw(1), cond=cmp(N("mana"), ">=", 2))),
        "When I attack: Grant me +1|+0 this round for each unspent mana.",
        A("on_attack", temp("self", N("mana"), 0))),
    P + "champ_quorra": U(
        S("Specimen Tank", "When you capture an enemy, draw 1 (once a round).",
          A("you_capture", draw(1), **ONCE)),
        "When I attack: Capture the weakest enemy follower.",
        A("on_attack", op("capture", target="weakest_enemy_follower", holder="self"), ctr("units_captured", 1),
          cond=ENEMY_UP)),
    P + "champ_seskra": U(
        S("Brood Mother", "When an infested enemy dies, grant your Alien allies +1|+1.",
          A("enemy_dies", buff("all_allies", 1, 1, with_subtype="alien"), cond=has_kw(P + "infest"))),
        "When I attack: Heal your allies 2.",
        A("on_attack", heal("all_allies", 2))),
    P + "champ_ulshen": U(
        S("Specimen Log", "When you summon an Alien ally, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[card_sub("alien"), is_other()], **ONCE)),
        "When I attack: Create a copy of the strongest enemy in hand.",
        A("on_attack", op("create_copy", target="strongest_enemy"), ctr("studied", 1), cond=ENEMY_UP)),
    P + "champ_velorrun": U(
        S("Tidal Pull", "Round End: Deal 2 to every enemy with 2 Power or less.",
          RE(dmg("all_enemies", 2, max_power=2))),
        "When I attack: Crush the strongest enemy.",
        A("on_attack", *crush("strongest_enemy"), cond=ENEMY_UP)),
    P + "champ_vrell": U(
        S("Recycled Drones", "When a Drone ally dies, draw 1 (once a round).",
          A("ally_dies", draw(1), cond=card_sub("drone"), **ONCE)),
        "When summoned: Grant your Drone allies +1|+1.",
        A("on_summon", buff("all_allies", 1, 1, with_subtype="drone"))),
}
