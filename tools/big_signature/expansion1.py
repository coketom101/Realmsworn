"""Expansion 1 big units: each becomes the own big unit of one Expansion 1 champion and feeds that champion's plan.

Expansion 1 champions also find the base game's regional big units in their runs; these are the pack's own."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

E1 = "expansion1:"


def c(key, champ, text, abilities, **kw):
    return Sig(E1 + key, (E1 + "champ_" + champ) if champ else None, text, abilities, **kw)


DESIGNS = [
    # Ulla: Frostbitten or Stunned Slumber allies grow at Round End.
    c("ancient_tortoise", "ulla", "When summoned: Grant your allies Slumber. Round Start: Frostbite your other allies.",
      [ab(S, [grant("all_allies", E1 + "slumber")]), ab("round_start", [op("frostbite", target="other_allies")])],
      kw=["tough", E1 + "slumber"]),
    # Dagny: gallops when she attacks.
    c("wildland_aurochs", "dagny", "Attack: Add 2 Gallops. Your allies get +2|+0 this round.",
      [ab("on_attack", [ctr("gallops", 2), temp("all_allies", 2, 0)])], kw=["overwhelm"]),
    # Caldera: eruptions every Round End; Fireproof allies are spared.
    c("thunder_ram", "caldera", "When summoned: Grant your allies Fireproof and add 1 Eruption.",
      [ab(S, [grant("all_allies", E1 + "fireproof"), ctr("eruption", 1)])], kw=[E1 + "fireproof"]),
    # Ignatia: Cinder Scripts from a round of spells.
    c("cinder_phoenix", "ignatia", "When summoned: Create 2 Cinder Scripts. When you cast a spell, deal 1 to a random enemy.",
      [ab(S, [create(E1 + "cinder_script", 2)]), ab("spell_cast", [dmg("random_enemy", 1)])],
      kw=["elusive", E1 + "blaze"]),
    # Hadda: Constructs and golems.
    c("watchtower_golem", "hadda", "When summoned: Summon a Brick and a Clay Golem. Your Constructs get +1|+1.",
      [ab(S, [summon(E1 + "brick_golem"), summon(E1 + "clay_golem"), perm("all_allies", 1, 1, with_subtype="construct")])],
      kw=["tough", E1 + "kiln"]),
    # Celandine: Chimes ring.
    c("roving_bard", "celandine", "When summoned: Ring 2 Chimes. When a Chime rings, your allies get +1|+0 this round.",
      [ab(S, [op("ring", count=2)]), ab("chime_rung", [temp("all_allies", 1, 0)])], kw=[E1 + "resonant"]),
    # Selka: Celestials.
    c("starwatch_magus", "selka", "When summoned: Conjure 2 Celestial units. Celestials in your hand cost 1 less.",
      [ab(S, [op("conjure", card_type="unit", subtype="celestial"), op("conjure", card_type="unit", subtype="celestial"),
              op("reduce_cost", cards="hand_subtype:celestial", amount=1)])], kw=[E1 + "constellate"]),
    # Dorrit: Reflections on the enemy board.
    c("mirror_knight", "dorrit", "Round Start: Reflect your strongest ally. When a Reflection shatters, I get +2|+2.",
      [ab("round_start", [op("reflect", target="strongest_ally")]), ab("reflection_shatters", [perm("self", 2, 2)])],
      kw=["spellshield", "reflect"]),
    # Almer: the Wheel of seasons.
    c("hollow_oak_guardian", "almer", "When summoned: Turn the Wheel. When the season turns, your allies get +1|+1.",
      [ab(S, [op("season")]), ab("season_turns", [perm("all_allies", 1, 1)])]),
    # Isveig: Rime and Frostbite.
    c("wyrmscale_guardian", "isveig", "When summoned: Give every enemy 2 Rime. When an enemy is Frostbitten, I get +1|+0.",
      [ab(S, [op("add_stacks", target="all_enemies", keyword=E1 + "rime", amount=2)], [cmp(count("enemies"), ">=", 1)]),
       ab("enemy_frostbitten", [perm("self", 1, 0)])]),
    # Sorrel: Bane.
    c("bog_sovereign", "sorrel", "When summoned: Grant your other allies Bane.",
      [ab(S, [grant("other_allies", E1 + "bane")])], kw=[E1 + "bane"]),
]
