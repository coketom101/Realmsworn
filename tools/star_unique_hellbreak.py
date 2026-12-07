"""Standalone 3-stars and signature item rules for the 10 Hellbreak champions (uniqueness step 4; see
tools/star_unique_base.py and tools/star_rewrite.py's docstring). Their kits live in tools/champions63/hellbreak_*.py."""
from star_rewrite import (A, RS, RE, S, U, temp, kw, tkw, draw, ctr, op, C, SUB, cmp, at_least, card_sub,
                          has_kw, N)

H = "hellbreak:"
ONCE = {"once_round": True}
ENEMY_UP = cmp(N("enemies"), ">=", 1)


def pin(t):
    return kw(t, H + "pinned")


UNIQUE = {
    H + "champ_vaultmaw": U(
        S("Compound Interest", "Round End: Every enemy that owes Debt owes 1 more.",
          RE(op("add_stacks", target="all_enemies", keyword=H + "debt", amount=1, with_keyword=H + "debt"))),
        "When I kill a unit: Gain 2 Souls.",
        A("on_kill", ctr("souls", 2))),
    H + "champ_cressida": U(
        S("Booster Shot", "Round Start: Your Infused allies take another dose: 1 more Infused each.",
          RS(op("add_stacks", target="all_allies", keyword=H + "infused", amount=1, with_keyword=H + "infused"))),
        "When I attack: Grant your Infused allies +1|+1 this round.",
        A("on_attack", temp("all_allies", 1, 1, with_keyword=H + "infused"))),
    H + "champ_harrow": U(
        S("Blood Trail", "When a Quarry dies, gain 1 Trophy and the strongest enemy becomes the next Quarry.",
          A("enemy_dies", ctr("trophies", 1), kw("strongest_enemy", H + "quarry"),
            cond=[has_kw(H + "quarry"), ENEMY_UP])),
        "When I attack: Deal 2 to every Quarry.",
        A("on_attack", op("damage", target="all_enemies", amount=2, with_keyword=H + "quarry"))),
    H + "champ_velvetine": U(
        S("Stage Presence", "When you borrow a unit, it takes the stage with Quick Attack and Elusive this round.",
          A("you_steal", tkw("event_unit", "quick_attack"), tkw("event_unit", "elusive"))),
        "When I attack: Borrow the weakest enemy follower until Round End.",
        A("on_attack", op("steal_unit", target="weakest_enemy_follower", until="round_end", mark=H + "bewitched"),
          cond=ENEMY_UP)),
    H + "champ_gorrow": U(
        S("Coupling Crew", "When you Graft, heal your strongest ally fully and draw 1 (once a round).",
          A("ally_grafted", op("heal", target="strongest_ally", amount=99), draw(1), **ONCE)),
        "When I attack: Grant me +1|+0 this round for each Graft you've made.",
        A("on_attack", temp("self", C("grafts"), 0))),
    H + "champ_sol": U(
        S("Crowd Pleaser", "Round Start: With 3 or more Flair, your equipped allies get +2|+1 this round.",
          RS(temp("all_equipped_allies", 2, 1), cond=at_least("flair", 3))),
        "When I strike: Gain 2 Flair.",
        A("on_strike", ctr("flair", 2))),
    H + "champ_ambrose": U(
        S("Borrowed Time", "Round Start: Gain 1 Hour for each familiar you have.",
          RS(ctr("hour", SUB("familiar")))),
        "When I attack: Foresee 2.",
        A("on_attack", op("foresee", amount=2))),
    H + "champ_teo": U(
        S("Pit Crew", "When you equip a Rig, refill 1 mana and its wielder gets +1|+1.",
          A("ally_equipped", op("refill_mana", amount=1), op("buff", target="event_unit", power=1, health=1,
                                                                 duration="permanent"), cond=card_sub("rig"))),
        "When I attack: Gain 2 Flair.",
        A("on_attack", ctr("flair", 2))),
    H + "champ_bridget": U(
        S("Ricochet", "When an ally with Sharpshot attacks, deal 2 to the strongest enemy.",
          A("ally_attacks", op("damage", target="strongest_enemy", amount=2), cond=[has_kw(H + "sharpshot"), ENEMY_UP])),
        "When I attack: Grant your allies with Sharpshot +1|+0 this round.",
        A("on_attack", temp("all_allies", 1, 0, with_keyword=H + "sharpshot"))),
    H + "champ_rhea": U(
        S("Thunder Front", "Round End: Pin the strongest enemy, so it opens next round Stunned.",
          RE(pin("strongest_enemy"), cond=ENEMY_UP)),
        "When I attack: Pin the strongest enemy.",
        A("on_attack", pin("strongest_enemy"), cond=ENEMY_UP)),
}
