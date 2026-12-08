"""Standalone 3-stars and signature item rules for the 20 Neon Verge and Worldspine champions (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring). Their kits live in tools/worlds2."""
from star_rewrite import (A, RS, RE, S, U, dmg, heal, buff, temp, kw, tkw, draw, ctr, summon, create, stun, stacks,
                          op, N, cmp, at_least, card_is, card_sub, has_kw, is_other)
from star_rewrite_worlds2 import CHAMPIONS

B = "beyond:"
OLD = {c.cid: c for c in CHAMPIONS}
ONCE = {"once_round": True}
ENEMY_UP = cmp(N("enemies"), ">=", 1)


def reword1(cid, text):
    """The 1-star keeps the old 3-star's abilities in words of its own (see star_unique_beyond.reword1)."""
    c = OLD[cid]
    return {1: S(c.stars[1].name, text, *c.stars[3].abilities)}


def hack(t, **f):
    return [tkw(t, "cant_block", **f), tkw(t, B + "hacked", **f), ctr("hacks", 1)]


G2 = "Game Start: Count 2 toward my level-up. "

UNIQUE = {
    # Neon Verge
    B + "champ_juno": U(
        S("Zero Day", "Round Start: Hack every enemy with 1 Power or less.",
          RS(*hack("all_enemies", max_power=1), cond=ENEMY_UP)),
        "When I attack: Hack the weakest enemy.",
        A("on_attack", *hack("weakest_enemy"), cond=ENEMY_UP)),
    B + "champ_brakka": U(
        S("Heat Sink", "When an ally with Overclock attacks, deal 1 to the strongest enemy.",
          A("ally_attacks", dmg("strongest_enemy", 1), cond=[has_kw(B + "overclock"), ENEMY_UP])),
        "When I survive damage: Grant me Overclock and +1|+0.",
        A("on_survive_damage", kw("self", B + "overclock"), buff("self", 1, 0)),
        fix=reword1(B + "champ_brakka", G2 + "Round Start: Overclock your weakest ally, then one more ally at random.")),
    B + "champ_nyx": U(
        S("Mirror Mind", "When you summon an ally with Sync, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[has_kw(B + "sync"), is_other()], **ONCE)),
        "When I attack: My fellow allies sync up and gain Sync.",
        A("on_attack", kw("other_allies", B + "sync")),
        fix=reword1(B + "champ_nyx", G2 + "Round Start: Your strongest ally grows +1|+1.")),
    B + "champ_ines": U(
        S("Triage", "Round End: Heal your Cyborg allies fully.",
          RE(heal("all_allies", 99, with_subtype="cyborg"))),
        "When I attack: The costliest unit in your hand gets +2|+2.",
        A("on_attack", op("buff_hand", cards="costliest_hand_unit", power=2, health=2)),
        fix=reword1(B + "champ_ines", G2 + "Round Start: Upgrade the costliest unit in your hand with +2|+2.")),
    B + "champ_halden": U(
        S("Service Contract", "When an ally with Patch attacks, grant it +1|+1 this round.",
          A("ally_attacks", temp("event_unit", 1, 1), cond=has_kw(B + "patch"))),
        "When summoned: Grant your Construct allies Patch.",
        A("on_summon", kw("all_allies", B + "patch", with_subtype="construct"))),
    B + "champ_ozzie": U(
        S("Drone Bay", "Round End: Summon a Scout Drone.",
          RE(summon(B + "scout_drone"))),
        "When I attack: Grant your Drone allies +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_subtype="drone"))),
    B + "champ_kaz": U(
        S("Smash and Grab", "When an ally with Getaway strikes the enemy Nexus, refill 1 mana.",
          A("ally_strikes_nexus", op("refill_mana", amount=1), cond=has_kw(B + "getaway"))),
        "When I strike the enemy Nexus: Draw 1 (once a round).",
        A("on_nexus_strike", draw(1), **ONCE),
        fix=reword1(B + "champ_kaz", G2 + "Round Start: Your weakest ally slips away (Elusive this round), and so "
                                          "does one random ally.")),
    B + "champ_lumen": U(
        S("Crowd Surge", "When you play your third card in a round, give your allies 2 Hype.",
          A("card_played", op("add_stacks", target="all_allies", keyword=B + "hype", amount=2),
            cond=cmp({"counter": "cards_played_round"}, "==", 3))),
        "When I attack: Give me 2 Hype.",
        A("on_attack", stacks("self", B + "hype", 2))),
    B + "champ_warden": U(
        S("Perimeter", "When your opponent plays a unit, grant your Construct allies +1|+0.",
          A("enemy_plays", buff("all_allies", 1, 0, with_subtype="construct"), cond={"type": "event_card_type", "card_type": "unit"})),
        "When I block: Deal 2 to the strongest enemy.",
        A("on_block", dmg("strongest_enemy", 2), cond=ENEMY_UP),
        fix=reword1(B + "champ_warden", G2 + "Round Start: Post a Sentry on your weakest ally and on one random ally.")),
    B + "champ_sev": U(
        S("Spread", "When an enemy with Virus dies, give the weakest enemy Virus and deal 1 to it.",
          A("enemy_dies", kw("weakest_enemy", B + "virus"), dmg("weakest_enemy", 1), ctr("infections", 1),
            cond=[has_kw(B + "virus"), ENEMY_UP])),
        "When I attack: Give the strongest enemy Virus.",
        A("on_attack", kw("strongest_enemy", B + "virus"), ctr("infections", 1), cond=ENEMY_UP)),
    # The Worldspine
    B + "champ_ommu": U(
        S("Stone Sleep", "Round Start: Your Dormant allies get Tough this round.",
          RS(tkw("all_allies", "tough", with_keyword=B + "dormant"))),
        "When I attack: Grant me +3|+3 this round.",
        A("on_attack", temp("self", 3, 3))),
    B + "champ_hrafa": U(
        S("Thunderhead", "When an ally with Footfall attacks, thunder deals 1 to all enemies.",
          A("ally_attacks", dmg("all_enemies", 1), cond=has_kw(B + "footfall"))),
        "When I attack: Stun the weakest enemy.",
        A("on_attack", stun("weakest_enemy"), cond=ENEMY_UP),
        fix=reword1(B + "champ_hrafa", G2 + "Round Start: Thunder strikes the weakest and the strongest enemy for 1 each.")),
    B + "champ_grenna": U(
        S("Rubble Wall", "When a Stone Shard dies, deal 1 to the strongest enemy.",
          A("ally_dies", dmg("strongest_enemy", 1), cond=[card_is(B + "stone_shard"), ENEMY_UP])),
        "When I block: Summon a Stone Shard.",
        A("on_block", summon(B + "stone_shard"))),
    B + "champ_kethra": U(
        S("Herd Call", "When you summon a Titan, draw 1 (once a round).",
          A("ally_summoned", draw(1), cond=[card_sub("titan"), is_other()], **ONCE)),
        "When I attack: Grant your Titan allies +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_subtype="titan"))),
    B + "champ_uvvu": U(
        S("Gorge", "Round End: If you have Engulfed 3 or more enemies, heal your Nexus 3.",
          RE(heal("own_nexus", 3), cond=at_least("engulfs", 3))),
        "When I kill a unit: Heal your Nexus 3.",
        A("on_kill", heal("own_nexus", 3)),
        fix=reword1(B + "champ_uvvu", G2 + "Round Start: Sap the strongest enemy: -2|-0 this round.")),
    B + "champ_ragna": U(
        S("Rockslide", "When you cast a Boulder, it also deals 2 to the strongest enemy.",
          A("spell_cast", dmg("strongest_enemy", 2), cond=[card_is(B + "boulder"), ENEMY_UP])),
        "When I kill a unit: Create a Boulder in hand.",
        A("on_kill", create(B + "boulder")),
        fix=reword1(B + "champ_ragna", G2 + "Round Start: Throw a stone for 2 at the weakest enemy.")),
    B + "champ_brunhar": U(
        S("Dust Cloud", "Round Start: Your allies with Trample get Quick Attack this round.",
          RS(tkw("all_allies", "quick_attack", with_keyword=B + "trample"))),
        "When I attack: Grant me Overwhelm and +2|+0 this round.",
        A("on_attack", tkw("self", "overwhelm"), temp("self", 2, 0))),
    B + "champ_gaurok": U(
        S("Answering Roar", "When you summon an ally with Roar, deal 1 to all enemies.",
          A("ally_summoned", dmg("all_enemies", 1), cond=has_kw(B + "roar"))),
        "When I attack: Grant your Elemental allies +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_subtype="elemental"))),
    B + "champ_tiko": U(
        S("Late Bloomer", "Round End: Grant your weakest ally Growth Spurt.",
          RE(kw("weakest_ally", B + "growth_spurt"))),
        "When summoned: Grant your Titan allies +1|+1.",
        A("on_summon", buff("all_allies", 1, 1, with_subtype="titan"))),
    B + "champ_vellka": U(
        S("Spare Bolts", "When you summon a Titan, count 2 Parts.",
          A("ally_summoned", ctr("parts", 2), cond=[card_sub("titan"), is_other()])),
        "When I block: Grant your Titan allies +0|+2.",
        A("on_block", buff("all_allies", 0, 2, with_subtype="titan"))),
}
