"""Reign of Torment big units: each becomes the own big unit of one of the pack's champions."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

T = "astra_torment:"
ENEMIES = cmp(count("enemies"), ">=", 1)


def c(key, champ, text, abilities, **kw):
    return Sig(T + key, T + "champ_" + champ, text, abilities, **kw)


DESIGNS = [
    c("torment_warlord", "ysgarde", "When summoned: Deal 2 to your Nexus. When it takes damage, deal 2 to the strongest enemy.",
      [ab(S, [dmg("own_nexus", 2)]), ab("nexus_damaged", [dmg("strongest_enemy", 2)])], kw=[T + "spite"]),
    c("flayed_titan", "hollowmaw", "When summoned: Offer your weakest follower and draw 2. When an ally dies, I get +2|+1.",
      [ab(S, [op("kill", target="weakest_ally_follower"), ctr("offerings", 1), draw(2)],
          [cmp(count("allies"), ">=", 2)]),
       ab("ally_dies", [perm("self", 2, 1)])], kw=["lifesteal", T + "offering"]),
    c("pain_choir_conductor", "torment_king", "When your opponent plays a card, deal 1 to the strongest enemy and I get +1|+1.",
      [ab("enemy_plays", [dmg("strongest_enemy", 1), perm("self", 1, 1)])], kw=[T + "torment_keyword"]),
    c("rack_master", "vexis", "When summoned: Shackle the strongest enemy. Attack: Deal 2 to each Shackled enemy.",
      [ab(S, [grant("strongest_enemy", "cant_block"), grant("strongest_enemy", T + "shackle"), ctr("shackled", 1)],
          [ENEMIES]),
       ab("on_attack", [dmg("all_enemies", 2, with_keyword=T + "shackle")])]),
    c("scourge_hound_pack", "dreadmaw", "When summoned: Grant your allies Terror. An ally strikes the enemy Nexus: It gets +2|+0.",
      [ab(S, [grant("all_allies", T + "terror")]), ab("ally_strikes_nexus", [perm("event_unit", 2, 0)])],
      kw=["overwhelm", T + "terror"]),
    c("tyrant_of_thorns", "brask", "When summoned: Execute every enemy with 3 or less Health. Drain 1 per kill.",
      [ab(S, [op("execute", amount=3, per_kill=[drain("enemy_nexus", 1)])])], kw=["lifesteal", T + "execute"]),
    c("warden_of_screams", "casimir", "When summoned: Take the strongest enemy follower this round. Puppets get +2|+0 this round.",
      [ab(S, [op("steal_unit", target="strongest_enemy_follower", until="round_end", mark=T + "puppet"),
              temp("all_allies", 2, 0, with_keyword=T + "puppet")], [ENEMIES])], kw=[T + "strings"]),
    c("hex_crone_matriarch", "grizelda", "When summoned: Plant 3 Hexes in the enemy deck. When one goes off, deal 2 to their Nexus.",
      [ab(S, [op("shuffle_into_deck", side="enemy", card=T + "hex", count=3, within=6)]),
       ab("hex_bursts", [dmg("enemy_nexus", 2)])], kw=[T + "hexcraft"]),
    c("lord_of_chains", "seratha", "When summoned: Give every enemy Contagion. When one dies, drain 1 from their Nexus.",
      [ab(S, [grant("all_enemies", T + "contagion"), ctr("contagion", count("enemies"))], [ENEMIES]),
       ab("enemy_dies", [drain("enemy_nexus", 1)], [cond("event_unit_has_keyword", keyword=T + "contagion")])],
      kw=["lifesteal"]),
    c("torturers_engine", "sorrowyn", "When summoned and Round Start: Your opponent discards a random card.",
      [ab(S, [op("discard", side="enemy", amount=1, pick="random")]),
       ab("round_start", [op("discard", side="enemy", amount=1, pick="random")])], kw=[T + "despair"]),
]
