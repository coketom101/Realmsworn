"""Standalone 3-stars and signature item rules for the 18 Astralab champions (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring). Game only: no .astrapack exports."""
from star_rewrite import (A, RS, RE, S, U, dmg, heal, drain, buff, temp, kw, tkw, draw, ctr, create, stun, op, C, N,
                          cmp, at_least, card_sub, has_kw, is_other)
from star_rewrite_astra import T, E, R, ENEMY_UP, HALF, FULL, ALLY, CHAMPIONS, awaken, plant, take

OLD = {c.cid: c for c in CHAMPIONS}


def reword1(cid, text):
    """The 1-star keeps the old 3-star's abilities in words of its own (see star_unique_beyond.reword1)."""
    c = OLD[cid]
    return {1: S(c.stars[1].name, text, *c.stars[3].abilities)}

ONCE = {"once_round": True}

UNIQUE = {
    # Reign of Torment
    T + "champ_torment_king": U(
        S("Iron Grip", "When your opponent plays their second card in a round, Stun their strongest unit.",
          A("enemy_plays", stun("strongest_enemy"), cond=[cmp(C("enemy_cards_played_round"), "==", 2), ENEMY_UP])),
        "When I strike the enemy Nexus: Grant your Tormentor allies +1|+1.",
        A("on_nexus_strike", buff("all_allies", 1, 1, with_subtype="tormentor"))),
    T + "champ_sorrowyn": U(
        S("Weeping Court", "When your opponent discards, deal 1 to their strongest unit.",
          A("enemy_discards", dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        "When summoned: Your opponent discards a random card.",
        A("on_summon", op("discard", side="enemy", amount=1, pick="random"))),
    T + "champ_casimir": U(
        S("Strings Pulled", "When you take an enemy unit, grant your Tormentor allies +1|+0 this round.",
          A("you_steal", temp("all_allies", 1, 0, with_subtype="tormentor"))),
        "When I kill a unit: Take the strongest enemy follower until Round End.",
        A("on_kill", take("strongest_enemy_follower"), cond=ENEMY_UP)),
    T + "champ_ysgarde": U(
        S("Bleeding Wrath", "Round End: If your Nexus took damage this round, grant your allies +1|+1.",
          RE(buff("all_allies", 1, 1), cond=at_least("nexus_hits_round", 1))),
        "When I attack: Deal 1 to your Nexus and grant me +2|+2.",
        A("on_attack", dmg("own_nexus", 1), buff("self", 2, 2))),
    T + "champ_grizelda": U(
        S("Hex Harvest", "When a Hex goes off, draw 1 (once a round).",
          A("hex_bursts", draw(1), **ONCE)),
        "When I attack: Plant a Hex among the top 3 cards of your opponent's deck.",
        A("on_attack", plant(1, within=3))),
    T + "champ_brask": U(
        S("Next in Line", "When an enemy dies, grant your weakest ally Execute.",
          A("enemy_dies", kw("weakest_ally", T + "execute"))),
        "When I kill a unit: Heal me fully and drain 1 from the enemy Nexus.",
        A("on_kill", heal("self", 99), drain("enemy_nexus", 1)),
        fix=reword1(T + "champ_brask", "Game Start: Count 1 toward my level-up. Round Start: The weakest and the strongest "
                                       "enemy each take 1 damage.")),
    # Order of the Eternal Light
    E + "champ_elight_aurelian": U(
        S("Dawn Tribunal", "Round Start: Grant your weakest ally Judgement.",
          RS(kw("weakest_ally", E + "judgement_keyword"))),
        "When I attack: Create a Divine Blessing in hand.",
        A("on_attack", create(E + "elight_divine_blessing"))),
    E + "champ_celestine": U(
        S("Vigil Oils", "Round End: Grant the units in your hand +0|+1 and add 1 Anoint.",
          RE(op("buff_hand", cards="hand_units", power=0, health=1), ctr("anoints", 1))),
        "When I attack: Grant your Templar allies +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_subtype="templar"))),
    E + "champ_aldwin": U(
        S("Shield Bash", "When an ally's Barrier breaks, grant it +2|+0.",
          A("ally_barrier_breaks", buff("event_unit", 2, 0))),
        "When I attack: Grant all attacking allies Barrier.",
        A("on_attack", tkw("attacking_allies", "barrier"))),
    E + "champ_mirabel": U(
        S("Light Pack", "Round End: If you have 1 card or none in hand, draw 1.",
          RE(draw(1), cond=cmp(N("hand"), "<=", 1))),
        "When I attack: Your Pilgrim allies get +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_subtype="pilgrim"))),
    E + "champ_seraphine": U(
        S("Choir of Wings", "Round End: If your Nexus is at full health, grant your Celestial allies +1|+1.",
          RE(buff("all_allies", 1, 1, with_subtype="celestial"), cond=FULL)),
        "When I block: Heal your Nexus 3.",
        A("on_block", heal("own_nexus", 3))),
    E + "champ_halvard": U(
        S("Rally the Wounded", "When your Nexus takes damage, grant your strongest ally Valor.",
          A("nexus_damaged", kw("strongest_ally", E + "valor"), ctr("valor", 1))),
        "When I attack: If your Nexus is at half health or less, grant me +3|+3 this round.",
        A("on_attack", temp("self", 3, 3), cond=HALF)),
    # The Final Revelation
    R + "champ_rev_eternus": U(
        S("Prophecy Read", "When you cast a spell, Awakening 1.",
          A("spell_cast", awaken(1))),
        "When summoned: Heal your Nexus 5 and grant your Herald allies +1|+1.",
        A("on_summon", heal("own_nexus", 5), buff("all_allies", 1, 1, with_subtype="herald"))),
    R + "champ_ilyth": U(
        S("Hatching", "When you summon an ally with Gestate, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[has_kw(R + "gestate"), is_other()], **ONCE)),
        "When I attack: Grant the units in your hand +1|+0.",
        A("on_attack", op("buff_hand", cards="hand_units", power=1, health=0))),
    R + "champ_azrakel": U(
        S("Statue Garden", "When an enemy dies, grant your Herald allies +1|+1.",
          A("enemy_dies", buff("all_allies", 1, 1, with_subtype="herald"))),
        "When I attack: Stun the strongest enemy.",
        A("on_attack", stun("strongest_enemy"), cond=ENEMY_UP)),
    R + "champ_vaeth": U(
        S("Late Hour", "Round Start: Draw 1 and grant your strongest Herald ally +1|+1.",
          RS(draw(1), buff("strongest_ally", 1, 1, with_subtype="herald"))),
        "When I attack: Deal 1 to all enemies for every 4 rounds played.",
        A("on_attack", dmg("all_enemies", {"div": [{"round": True}, 4]}))),
    R + "champ_thessilune": U(
        S("Mirror Strike", "When you swap an ally's Power and Health, deal 1 to the strongest enemy.",
          A("you_invert", dmg("strongest_enemy", 1), cond=[ALLY, ENEMY_UP])),
        "When I attack: Swap the Power and Health of the weakest enemy.",
        A("on_attack", op("swap_stats", target="weakest_enemy"), ctr("inverts", 1), cond=ENEMY_UP)),
    R + "champ_morvath": U(
        S("Cold Comfort", "Round End: Grant your allies with Endure +0|+2.",
          RE(buff("all_allies", 0, 2, with_keyword=R + "endure"))),
        "When I block: The attacker gets -2|-2 for good.",
        A("on_block", buff("event_unit", -2, -2))),
}
