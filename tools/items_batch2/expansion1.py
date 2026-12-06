"""Expansion 1 items (items batch 2): one item tied to each Expansion 1 champion, plus a few pack-wide items built on
the engine words the expansion brought (Outfit, Volley, Recruit, Graft, Gambit, Reflect, Seasons)."""
from .kit import (U, C, UC, S, E, L, item, ab, dmg, heal, buff, kw, stacks, op, draw, counter, cond, cmp, needs, syn)

P = "expansion1"


def I(*a, **k):
    return item(P, *a, **k)


SIGILS = ["blood", "ward", "ember", "tide", "crown", "star", "ash"]


def mark_sigil():
    """Orrin's Door: mark a random sigil that isn't set yet (as a Wet Ink does; nothing when it is full)."""
    opts = []
    for s in SIGILS:
        free = [cmp({"counter": "sigil_" + s}, "<=", 1)]
        opts.append([dict(counter("marks"), conditions=free), dict(counter("sigil_" + s), conditions=free)])
    return op("choose_random", options=opts)


def champ(cid):
    return ["expansion1:champ_" + cid]


def items():
    out = [
        I("lucky_chip", "Lucky Chip", "rare", U, "When summoned: Add 1 Fortune and grant me +1|+1.",
          "a lucky gambling chip with a gold seven on it", "engine", champions=champ("wynn"),
          abilities=[ab("on_summon", counter("fortune"), buff("self", 1, 1))]),
        I("twin_lockets", "Twin Lockets", "rare", U, "When I block: Add 1 Guard. When I strike the enemy Nexus, add 1 Hunt.",
          "two silver lockets on one chain, one with a shield and one with an arrow", "bulwark", champions=champ("twins"),
          abilities=[ab("on_block", counter("guard")), ab("on_nexus_strike", counter("hunt"))]),
        I("sigil_chalk", "Sigil Chalk", "rare", S, "Also mark a random sigil on the Door.",
          "a stick of glowing chalk beside a door marked with seven sigils", "spells", champions=champ("orrin"),
          effects=[mark_sigil()]),
        I("repayment_seal", "Repayment Seal", "rare", U, "+1|+0, Challenger.",
          "a wax seal stamped 'paid' over a blood-red contract", "assault", champions=champ("severine"),
          power=1, keywords=["challenger"]),
        I("teaching_slate", "Teaching Slate", "rare", U, "Barrier, Quick Attack.",
          "a small school slate with keyword runes chalked on it", "empower", champions=champ("nim"),
          keywords=["barrier", "quick_attack"]),
        I("graft_twine", "Graft Twine", "rare", U, "When summoned: Graft your weakest other ally into me.",
          "a coil of living green twine binding two branches together", "empower", champions=champ("sola"),
          abilities=[ab("on_summon", op("graft", target="weakest_other_ally", into="self"))]),
        I("gallop_bells", "Gallop Bells", "rare", U, "When I attack: Add 1 Gallop and grant me +1|+0 this round.",
          "a string of brass harness bells", "assault", champions=champ("dagny"),
          abilities=[ab("on_attack", counter("gallops"), buff("self", 1, 0, "round"))]),
        I("wanted_poster", "Wanted Poster", "rare", U, "When I kill a unit, gain 2 adventure gold.",
          "a torn wanted poster pinned with a knife", "removal", champions=champ("quenna"),
          abilities=[ab("on_kill", op("gain_gold", amount=2))]),
        I("pocket_watch", "Pocket Watch", "rare", U, "When summoned: If I'm at least your third card this round, grant me +2|+2.",
          "an open brass pocket watch with quick little hands", "engine", champions=champ("juniper"),
          abilities=[ab("on_summon", buff("self", 2, 2), cond=cmp({"counter": "cards_played_round"}, ">=", 3))]),
        I("tailors_tape", "Tailor's Tape", "rare", U, "When summoned: Outfit me with a random rare item.",
          "a tailor's measuring tape coiled around a brass thimble", "equipment", champions=champ("gilda"),
          abilities=[ab("on_summon", op("outfit", target="self", rarity="rare"))]),
        I("lucky_thimble", "Lucky Thimble", "rare", U, "When summoned: Shuffle a Talisman into your deck.",
          "a silver thimble with a four-leaf clover engraved on it", "engine", champions=champ("peregrine"),
          abilities=[ab("on_summon", op("shuffle_into_deck", card="expansion1:talisman"))]),
        I("turncoat_ribbon", "Turncoat's Ribbon", "rare", U, "When summoned: Summon a Bog Mite for the enemy.",
          "a two-coloured ribbon, half green and half grey", "thievery", champions=champ("agathe"),
          abilities=[ab("on_summon", op("summon", card="expansion1:bog_mite", side="enemy"))]),
        I("looking_glass", "Looking Glass", "rare", U, "Reflect.",
          "an ornate hand mirror showing a glassy copy of a warrior", "removal", champions=champ("dorrit"),
          keywords=["reflect"]),
        I("muffled_boots", "Muffled Boots", "rare", U, "+1|+1, Hushed.",
          "soft felt boots wrapped in wool", "bulwark", champions=champ("wenna"), power=1, health=1, keywords=["hushed"]),
        I("marked_card", "Marked Card", "rare", U, "When summoned: Make a Gambit. If it comes true, draw 1.",
          "a playing card with a tiny secret mark in one corner", "engine", champions=champ("corisande"),
          abilities=[ab("on_summon", op("gambit", pay=[draw(1)]))]),
        I("double_hitch", "Double Hitch", "rare", U, "When summoned: Knot your two cheapest cards in hand.",
          "a sailor's rope tied in a neat double hitch", "spells", champions=champ("tessaly"),
          abilities=[ab("on_summon", op("knot", pick="cheapest"))]),
        I("spare_mask", "Spare Mask", "epic", U, "Masquerade.",
          "a feathered masquerade mask on a stick", "evasion", champions=champ("sabine"), keywords=["masquerade"]),
        I("metronome", "Metronome", "rare", U, "When summoned: If I'm On the Beat, draw 1 and grant me +1|+1.",
          "a wooden metronome mid-swing", "engine", champions=champ("kesh"),
          abilities=[ab("on_summon", draw(1), buff("self", 1, 1), cond=cond("on_beat"))]),
        I("seed_almanac", "Seed Almanac", "rare", U, "When summoned: Turn the Wheel of seasons 1.",
          "a farmer's almanac with a wheel of four seasons on its cover", "swarm", champions=champ("almer"),
          abilities=[ab("on_summon", op("season", amount=1))]),
        I("sticky_fingers", "Sticky Fingers", "rare", U, "Pickpocket. +1|+0.",
          "a pair of thin gloves with honey-sticky fingertips", "thievery", champions=champ("tansy"),
          power=1, keywords=["pickpocket"]),
        I("fletching_kit", "Fletching Kit", "rare", U, "When I attack: Volley 1.",
          "a fletcher's kit of feathers, glue and spectral arrowheads", "assault", champions=champ("seren"),
          abilities=[ab("on_attack", op("volley", count=1))]),
        I("forge_bellows", "Forge Bellows", "rare", U, "When summoned: Give me and your strongest other ally Ember 2.",
          "a pair of leather forge bellows puffing sparks", "assault", champions=champ("brannoc"),
          abilities=[ab("on_summon", stacks("self", "ember", 2), stacks("strongest_other_ally", "ember", 2))]),
        I("moss_poultice", "Moss Poultice", "rare", U, "When summoned: Give your weakest ally Bloom 1 and the strongest enemy Wither 1.",
          "a poultice of glowing moss bound in cloth", "empower", champions=champ("oriel"),
          abilities=[ab("on_summon", stacks("weakest_ally", "bloom", 1), stacks("strongest_enemy", "wither", 1))]),
        I("grudge_ledger", "Grudge Ledger", "rare", U, "Rivalry. When I kill a unit, draw 1. Once per round.",
          "a black ledger listing names crossed out in red", "removal", champions=champ("dain"),
          keywords=["rivalry"], abilities=[ab("on_kill", draw(1), per_round=1)]),
        I("hive_jelly", "Hive Jelly", "rare", U, "Last Breath: Summon 2 Broodlings.",
          "a jar of glowing amber hive jelly", "swarm", champions=champ("vessa"),
          keywords=["last_breath"], abilities=[ab("on_death", op("summon", card="base:broodling", count=2))]),
        I("oath_ring", "Oath Ring", "rare", U, "+1|+1, Oathbound.",
          "a plain iron oath ring on a leather cord", "assault", champions=champ("hallam"),
          power=1, health=1, keywords=["oathbound"]),
        I("recruiting_drum", "Recruiting Drum", "rare", U, "When summoned: Recruit a unit that costs 2 or less.",
          "a small marching drum painted with a stone fist", "swarm", champions=champ("ebba"),
          abilities=[ab("on_summon", op("recruit", max_cost=2))]),
    ]
    # ---------- pack-wide items on the expansion's engine words ----------
    out += [
        I("tailors_bundle", "Tailor's Bundle", "epic", C, "When summoned: Outfit your other allies with a random common item.",
          "a bundle of folded cloth, buckles and little charms", "equipment",
          abilities=[ab("on_summon", op("outfit", target="other_allies", rarity="common"))]),
        I("whetted_quiver", "Whetted Quiver", "rare", UC, "When I strike the enemy Nexus, Volley 2.",
          "a quiver of ghostly arrows humming with blue light", "assault",
          abilities=[ab("on_nexus_strike", op("volley", count=2))]),
        I("muster_bugle", "Muster Bugle", "rare", C, "When I attack: Recruit a unit that costs 3 or less.",
          "a dented cavalry bugle with a green tassel", "swarm",
          abilities=[ab("on_attack", op("recruit", max_cost=3))]),
        I("gamblers_coin", "Gambler's Coin", "rare", U, "When summoned: Make a Gambit. If it comes true, grant your allies +1|+1.",
          "a two-headed gold coin spinning in the air", "empower",
          abilities=[ab("on_summon", op("gambit", pay=[buff("all_allies", 1, 1)]))]),
        I("silvered_mirror", "Silvered Mirror", "epic", UC, "+1|+1, Reflect.",
          "a tall silvered mirror with a crack shaped like a lightning bolt", "removal", power=1, health=1,
          keywords=["reflect"]),
        I("grafting_knife", "Grafting Knife", "rare", C, "When summoned: Graft your weakest other ally into me.",
          "a curved gardener's grafting knife with a green handle", "empower",
          abilities=[ab("on_summon", op("graft", target="weakest_other_ally", into="self"))]),
        I("wheelwrights_spoke", "Wheelwright's Spoke", "rare", U, "When summoned: Turn the Wheel of seasons 1. In summer, grant me +2|+2.",
          "a carved wooden wheel spoke painted with the four seasons", "empower",
          abilities=[ab("on_summon", op("season", amount=1)), ab("on_summon", buff("self", 2, 2), cond=cond("season_is", season="summer"))]),
        I("honing_oil", "Honing Oil", "rare", UC, "When summoned: Hone 1 on me.",
          "a small flask of golden honing oil", "equipment",
          abilities=[ab("on_summon", op("hone", target="self", amount=1))]),
        I("lucky_horseshoe", "Lucky Horseshoe", "legendary", C, "Round Start: Outfit a random ally with a random epic item.",
          "a glowing golden horseshoe nailed above a door", "equipment",
          abilities=[ab("round_start", op("outfit", target="random_ally", rarity="epic"))]),
        I("wyrmscale_charm", "Wyrmscale Charm", "legendary", UC, "+2|+2, Hushed, Elusive.",
          "a single huge iridescent dragon scale on a cord", "evasion", power=2, health=2, keywords=["hushed", "elusive"]),
    ]
    return out
