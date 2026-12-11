"""The Forgotten One big units: most become the own big unit of one of the family's champions; the rest feed Kin."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

F = "forgotten:"
ENEMIES = cmp(count("enemies"), ">=", 1)


def c(key, champ, text, abilities, **kw):
    return Sig(F + key, (F + "champ_" + champ) if champ else None, text, abilities, **kw)


def rug():
    return op("choose_random", options=[[op("mark_spot", target="other_allies", keyword=F + k)] for k in
                                        ("underlay", "thick_pile", "doormat", "hearth_rug")])


def spot():
    return op("choose_random", options=[[op("mark_spot", side="enemy", at="next_empty", keyword=F + k)] for k in
                                        ("wet_floor", "bleach", "polish", "dust_sheet")])


def gizmo():
    return op("choose_random", options=[[summon(F + k)] for k in ("bottle_rocket", "cardboard_tank", "windup_bot")])


DESIGNS = [
    c("old_family_oak", "jarek", "When summoned and Round End: Lay a random Rug under each other ally.",
      [ab(S, [rug()]), ab("round_end", [rug()])], kw=["tough"]),
    c("grandmother_of_the_street", "drystan", "When summoned: Conjure a Lesson. When you teach a Lesson, your allies get +1|+1.",
      [ab(S, [op("conjure", card_type="spell", subtype="lesson")]),
       ab("spell_cast", [perm("all_allies", 1, 1)], [subtype("lesson")])]),
    c("workshop_contraption", "tad", "When summoned: Build 2 random Gizmos. Your Gizmos get +1|+1.",
      [ab(S, [gizmo(), gizmo(), ctr("gizmos", 2), perm("all_allies", 1, 1, with_subtype="gizmo")])]),
    c("hearth_keeper", "juleth", "Round Start: Mark 2 random Spots on the enemy's side.",
      [ab("round_start", [spot(), spot()])], kw=["regeneration"]),
    c("neighbourhood_watch", "jalena", "When summoned: Give every enemy 1 Insisted. Round Start: Deal 1 to each Insisted enemy.",
      [ab(S, [op("add_stacks", target="all_enemies", keyword=F + "insisted", amount=1)], [ENEMIES]),
       ab("round_start", [dmg("all_enemies", 1, with_keyword=F + "insisted")], [ENEMIES])]),
    c("family_reunion", "tamlin", "When summoned: Add 2 Annoyed. When you summon another ally, it gets +1|+0.",
      [ab(S, [ctr("annoyed", 2)]), ab("ally_summoned", [perm("event_unit", 1, 0)], [cond("event_is_other")])]),
    c("old_lighthouse_keeper", "professor", "Round Start: Study the strongest enemy and deal 3 to it. Its keywords go in your Notebook.",
      [ab("round_start", [op("study", target="strongest_enemy"), dmg("strongest_enemy", 3)], [ENEMIES])]),
    c("great_wolfhound", "emberlyn", "When summoned: Your Dogs gain 2 Devoted.",
      [ab(S, [op("add_stacks", target="all_allies", keyword=F + "devoted", amount=2, with_subtype="dog",
                 count_as="devotion")])], kw=["challenger"]),
    # Kin pool engines (no champion).
    c("allotment_giant", None, "Your Kin allies get +1|+1. When you summon a Kin ally, it gets +1|+0.",
      [ab(S, [perm("all_allies", 1, 1, with_subtype="kin")]),
       ab("ally_summoned", [perm("event_unit", 1, 0)], [subtype("kin"), cond("event_is_other")])]),
    c("village_fete_organiser", None, "When summoned: Kin cards in your hand cost 1 less. Draw 1.",
      [ab(S, [op("reduce_cost", cards="hand_subtype:kin", amount=1), draw(1)])]),
    c("grandfather_clockmaker", None, "Round Start: Your Household allies get +1|+1.",
      [ab("round_start", [perm("all_allies", 1, 1, with_subtype="household")])]),
]
