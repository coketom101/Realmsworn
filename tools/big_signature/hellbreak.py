"""Hellbreak big units: each becomes the own big unit of one of the pack's hunters or fiends."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

H = "hellbreak:"
ENEMIES = cmp(count("enemies"), ">=", 1)


def c(key, champ, text, abilities, **kw):
    return Sig(H + key, H + "champ_" + champ, text, abilities, **kw)


def debt(t, n):
    return op("add_stacks", target=t, keyword=H + "debt", amount=n)


DESIGNS = [
    c("veteran_demon_hunter", "harrow", "When summoned: Make the strongest enemy Quarry. A Quarry dies: Your allies get +1|+1.",
      [ab(S, [grant("strongest_enemy", H + "quarry")], [ENEMIES]),
       ab("enemy_dies", [perm("all_allies", 1, 1)], [cond("event_unit_has_keyword", keyword=H + "quarry")])],
      kw=["challenger"]),
    c("pit_gaoler", "vaultmaw", "When summoned: Give every enemy 2 Debt. Round End: Give the strongest enemy 1 Debt.",
      [ab(S, [debt("all_enemies", 2)], [ENEMIES]), ab("round_end", [debt("strongest_enemy", 1)], [ENEMIES])]),
    c("silver_cross_paladin", "teo", "When summoned: Gain 3 Flair. When you equip an ally, gain 1 Flair.",
      [ab(S, [ctr("flair", 3)]), ab("ally_equipped", [ctr("flair", 1)])], kw=["lifesteal", H + "hotblood"]),
    c("sinbound_colossus", "cressida", "When summoned: Give your other allies 2 Infused.",
      [ab(S, [op("add_stacks", target="other_allies", keyword=H + "infused", amount=2), ctr("infusions", 2)],
          [cmp(count("allies"), ">=", 2)])], kw=["overwhelm"]),
    c("night_market_broker", "velvetine", "When summoned: Borrow the 2 weakest enemy followers this round. Summon a Velvet Moth.",
      [ab(S, [op("steal_unit", target="weakest_enemy_follower", until="round_end", mark=H + "bewitched"),
              op("steal_unit", target="weakest_enemy_follower", until="round_end", mark=H + "bewitched"),
              summon(H + "velvet_moth")])]),
    c("hellfire_gunslinger", "bridget", "When summoned: Create 2 Fleeting Twinbore Pistols. Equip a gun: Draw 1.",
      [ab(S, [create(H + "twinbore_pistols", 2, fleeting=True)]),
       ab("ally_equipped", [draw(1)], [subtype("gun")])], kw=["quick_attack", H + "sharpshot"]),
    c("chain_warden_demon", "rhea", "Round Start: Stun and Pin the strongest enemy.",
      [ab("round_start", [op("stun", target="strongest_enemy"), grant("strongest_enemy", H + "pinned")], [ENEMIES])]),
    c("grand_exorcist", "ambrose", "Round Start: Foresee 2. When you Foresee, gain 1 Hour and deal 1 to the strongest enemy.",
      [ab("round_start", [op("foresee", amount=2)]),
       ab("foreseen", [ctr("hour", 1), dmg("strongest_enemy", 1)])], kw=["lifesteal", H + "foretold"]),
    c("cinder_ogre", "gorrow", "When summoned: Summon 2 Rusted Carriages. When you Graft, deal 2 to the strongest enemy.",
      [ab(S, [summon(H + "rusted_carriage", 2)]), ab("ally_grafted", [dmg("strongest_enemy", 2)])],
      kw=["overwhelm", H + "carriage"]),
    c("abyssal_gatehound", "sol", "When summoned: Conjure 2 Hellforged Arms. Arms in your hand cost 1 less.",
      [ab(S, [op("conjure", card_type="equipment", subtype="arm"), op("conjure", card_type="equipment", subtype="arm"),
              op("reduce_cost", cards="hand_subtype:arm", amount=1)])], kw=["challenger", H + "flourish"]),
]
