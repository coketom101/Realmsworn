"""Final Revelation big units: each becomes the own big unit of one of the pack's champions."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

R = "astra_rev:"


def c(key, champ, text, abilities, **kw):
    return Sig(R + key, R + "champ_" + champ, text, abilities, **kw)


DESIGNS = [
    c("herald_of_the_last_hour", "vaeth", "When summoned: Add 2 Doom Hours. Round Start: From round 4 on, deal 2 to the enemy Nexus.",
      [ab(S, [ctr("doom_hour", 2)]), ab("round_start", [dmg("enemy_nexus", 2)], [cond("round_at_least", value=4)])],
      kw=[R + "doom"]),
    c("riftborn_sentinel", "thessilune", "When summoned: Grant your other allies Invert. Round Start: Your weakest ally gets +0|+3.",
      [ab(S, [grant("other_allies", R + "invert")]), ab("round_start", [perm("weakest_ally", 0, 3)])],
      kw=["spellshield", R + "invert"]),
    c("void_leviathan", "null", "Round Start: Unmake the weakest enemy follower with 4 or less Power.",
      [ab("round_start", [op("obliterate", target="weakest_enemy_follower"), ctr("void", 1), ctr("unmade", 1)],
          [cmp({"stat": "power", "of": "weakest_enemy_follower"}, "<=", 4)])], kw=["elusive", R + "unmake"]),
    c("event_horizon_titan", "morvath", "When summoned: Grant your allies Endure. Round End: Enemies get -1|-1.",
      [ab(S, [grant("all_allies", R + "endure")]),
       ab("round_end", [perm("all_enemies", -1, -1, count_as="entropy")])], kw=["spellshield", R + "endure"]),
]
