"""Void War big units that were plain or generic: each now feeds the champion whose starting deck holds it.

The pack's other big units already carry its own mechanics; the Dreadnought Titan is a treasure (loot) and stays."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

V = "voidwar:"


def c(key, champ, text, abilities, **kw):
    return Sig(V + key, V + "champ_" + champ, text, abilities, **kw)


def stacks(t, name, n):
    return op("add_stacks", target=t, keyword=V + name, amount=n)


DESIGNS = [
    c("siege_beast", "gorvax", "When summoned: Your allies gain 2 Carapace.",
      [ab(S, [stacks("all_allies", "carapace", 2)])], kw=["tough"]),
    c("apex_adaptoid", "sythrix", "When your opponent plays a card, I get +1|+1.",
      [ab("enemy_plays", [perm("self", 1, 1)])], kw=["spellshield", V + "reactive"]),
    c("stormwing_interceptor", "kaela", "When you cast a spell, your allies gain 1 Airspeed.",
      [ab("spell_cast", [stacks("all_allies", "airspeed", 1)])], kw=["elusive", "quick_attack"]),
    c("prism_colossus", "seralyth", "When summoned: Grow 2 Prisms. When you cast a spell, deal 1 to a random enemy.",
      [ab(S, [summon(V + "prism_crystal", 2)]), ab("spell_cast", [dmg("random_enemy", 1)])]),
    c("ruin_colossus", "malzareth", "When summoned: Grant your allies 2 Ward. When an ally's Barrier breaks, it gets +2|+1.",
      [ab(S, [stacks("all_allies", "ward", 2)]), ab("ally_barrier_breaks", [perm("event_unit", 2, 1)])],
      kw=["fury"]),
]
