"""Order of the Eternal Light big units: each becomes the own big unit of one of the pack's champions."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

A = "astra_elight:"


def c(key, champ, text, abilities, **kw):
    return Sig(A + key, A + "champ_" + champ, text, abilities, **kw)


HALF = cmp({"mul": [{"nexus": "own"}, 2]}, "<=", {"nexus_max": "own"})

DESIGNS = [
    c("pilgrim_host", "mirabel", "Round Start: With 2 or fewer cards in hand, draw 1 and your allies get +1|+1.",
      [ab("round_start", [draw(1), perm("all_allies", 1, 1)], [cmp(count("hand"), "<=", 2)])], kw=[A + "vow"]),
    c("dawnbringer_seraph", "seraphine", "Round Start: Heal your Nexus 3. When it's healed past full, deal 1 to all enemies.",
      [ab("round_start", [heal("own_nexus", 3)]), ab("nexus_overheals", [dmg("all_enemies", 1)])],
      kw=["elusive", A + "radiance"]),
    c("cathedral_guardian", "aldwin", "Round Start: Grant allies Barrier this round. An ally's Barrier breaks: It gets +1|+1.",
      [ab("round_start", [grant("all_allies", "barrier", "round")]),
       ab("ally_barrier_breaks", [perm("event_unit", 1, 1)])], kw=["tough", A + "aegis"]),
    c("sunlance_paladin", "halvard", "Attack: If your Nexus is at half or less, allies get +2|+1 and Lifesteal this round.",
      [ab("on_attack", [temp("all_allies", 2, 1), grant("all_allies", "lifesteal", "round")], [HALF])],
      kw=["challenger", A + "valor"]),
    c("eternal_archon", "elight_aurelian", "When summoned: Create 2 Divine Blessings. Round Start: Draw 1.",
      [ab(S, [create(A + "elight_divine_blessing", 2)]), ab("round_start", [draw(1)])]),
    c("abbess_of_the_bells", "odile", "When summoned: Grant your allies Hallowed. Round Start: Hallowed allies get +1|+1.",
      [ab(S, [grant("all_allies", "hallowed")]),
       ab("round_start", [perm("all_allies", 1, 1, with_keyword="hallowed")])], kw=["hallowed"]),
    c("seraph_of_judgement", "celestine", "When summoned: Your units in hand get +2|+2. Round Start: Anoint them +1|+1.",
      [ab(S, [op("buff_hand", cards="hand_units", power=2, health=2)]),
       ab("round_start", [op("buff_hand", cards="hand_units", power=1, health=1), ctr("anoints", 1)])],
      kw=["elusive", A + "anoint"]),
    c("shieldwall_of_dawn", "benedikt", "When summoned: Create 2 Lightforged Maces. Equip an ally: It gets Barrier and +1|+1.",
      [ab(S, [create(A + "lightforged_mace", 2)]),
       ab("ally_equipped", [grant("event_unit", "barrier"), perm("event_unit", 1, 1)])], kw=[A + "reliquary"]),
    c("sunlit_colossus", "lumen", "When summoned: Summon 2 Unlit Beacons. When a Beacon is lit, summon a Lantern Bearer.",
      [ab(S, [summon(A + "unlit_beacon", 2)]),
       ab("ally_countdown_completes", [summon(A + "lantern_bearer")])], kw=["lifesteal"]),
    c("lightforged_warhost", "ysmeine", "When summoned: Create a Rising Note. Round Start: Create a Fleeting Opening Note.",
      [ab(S, [create(A + "rising_note")]),
       ab("round_start", [create(A + "opening_note", fleeting=True)])], kw=["barrier", A + "hymn"]),
]
