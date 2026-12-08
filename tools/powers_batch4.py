"""Adventure powers batch 4 (2026-12-07, uniqueness thread; Thomas tapped "All 7 power directions").

Direction 3, standing rules: short always-on powers ("Your units with Elusive have +1|+1", "Enemy units arrive
Vulnerable"), built from Game Start Everywhere buffs (they reach your units on the board, in hand, in the deck and
made later), keyword rules and arrival triggers. Direction 6, randomness that surprises: powers built on random
keywords, random items, coin flips and chances.

Writes content/base/powers/adventure_powers4.json (all "universal": true) and the icon looks in
tools/art/power_looks4.json. Keyword powers need a few cards with that keyword in the deck (requires). Nothing is
capped except a loop guard, and nothing aims a star, relic or power at the enemy Nexus.
Re-run after changing this script, then tools/uncap_pass.py --check, tools/card_wording.py and
tools/uniqueness_check.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import *  # noqa: E402,F401,F403

B = Batch("base:", "content/base/powers/adventure_powers4.json")
add = B.add
ALL, CHAMPS, EV = "all_allies", "ally_champions", "event_unit"


def every(p, h, **f):
    """A standing stat rule: a Game Start Everywhere buff."""
    return perm(ALL, p, h, everywhere=True, **f)


def every_kw(k, target=ALL, **f):
    return kw(target, k, everywhere=True, **f)


def gs(*effects):
    return [ab("game_start", list(effects))]


def needs(k, n=3):
    return {"requires": [deck(k, n)], "synergy": {"deck": k, "at_least": 5, "times": 2}}


def arrive(effects, conds=None):
    return ab("ally_summoned", effects, conds)


def foe_arrives(effects, conds=None):
    return ab("enemy_plays", effects, [card_type("unit"), cmp(count("enemies"), ">=", 1)] + (conds or []))


def cost_at_most(n):
    return cmp(stat("cost"), "<=", n)


def cost_at_least(n):
    return cmp(stat("cost"), ">=", n)


def pick(*options):
    """One of the effect lists, at random."""
    return op("choose_random", options=[list(o) if isinstance(o, (list, tuple)) else [o] for o in options])


def chance(pct):
    return {"type": "chance", "percent": pct}


# =====================================================================================================================
# DIRECTION 3: STANDING RULES (29)
# =====================================================================================================================
add("keen_edges", "Keen Edges", "epic", "assault", ["assault", "bulwark"],
    "Your units have Everywhere +1|+1.",
    gs(every(1, 1)), "a whetstone and a fan of freshly honed blades on a leather roll")
add("vanguard_drill", "Vanguard Drill", "rare", "swarm", ["swarm", "assault"],
    "Your allies that cost 2 or less arrive with Quick Attack.",
    [arrive([kw(EV, "quick_attack")], [cost_at_most(2)])], "a young recruit's spear lunging forward, motion trails")
add("overrun_doctrine", "Overrun Doctrine", "rare", "giants", ["giants", "assault"],
    "Your Overwhelm units have Everywhere +2|+0.",
    gs(every(2, 0, with_keyword="overwhelm")), "a battering ram crashing through a splintered palisade",
    **needs("overwhelm"))
add("mist_mantle", "Mist Mantle", "rare", "evasion", ["evasion"],
    "Your Elusive units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="elusive")), "a grey hooded cloak dissolving into fog at its hem", **needs("elusive"))
add("stone_skin", "Stone Skin", "rare", "bulwark", ["bulwark"],
    "Your Tough units have Everywhere +0|+2.",
    gs(every(0, 2, with_keyword="tough")), "a forearm turning to granite, cracks glowing faintly", **needs("tough"))
add("duelists_code", "Duelist's Code", "rare", "assault", ["assault", "removal"],
    "Your Challenger units have Everywhere +2|+0.",
    gs(every(2, 0, with_keyword="challenger")), "a thrown gauntlet lying in a dueling circle of chalk",
    **needs("challenger"))
add("crimson_thirst", "Crimson Thirst", "rare", "healing", ["healing", "assault"],
    "Your Lifesteal units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="lifesteal")), "a goblet of dark red wine glowing from within", **needs("lifesteal"))
add("dread_banner", "Dread Banner", "rare", "assault", ["assault"],
    "Your Fearsome units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="fearsome")), "a tattered black banner with a screaming skull sigil",
    **needs("fearsome"))
add("evergreen_law", "Evergreen Law", "rare", "healing", ["healing", "bulwark"],
    "Your Regeneration units have Everywhere +0|+3.",
    gs(every(0, 3, with_keyword="regeneration")), "a living oak shield sprouting fresh green leaves",
    **needs("regeneration"))
add("runic_lattice", "Runic Lattice", "rare", "spells", ["spells", "evasion"],
    "Your SpellShield units have Everywhere +2|+0.",
    gs(every(2, 0, with_keyword="spellshield")), "a lattice of floating blue runes around an empty space",
    **needs("spellshield"))
add("first_blood_drill", "First-Blood Drill", "rare", "assault", ["assault"],
    "Your Quick Attack units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="quick_attack")), "a sprinter's sandal kicking up sand at a starting line",
    **needs("quick_attack"))
add("pathfinders_law", "Pathfinder's Law", "common", "assault", ["assault", "swarm"],
    "Your Scout units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="scout")), "a ranger's compass and a trail map pinned with arrows", **needs("scout"))
add("royal_bodyguard", "Royal Bodyguard", "epic", "bulwark", ["bulwark", "empower"],
    "Your champions have Everywhere Tough.",
    gs(every_kw("tough", CHAMPS)), "a heavy tower shield bearing a crown, set before a throne")
add("iron_tide", "Iron Tide", "epic", "assault", ["assault", "giants"],
    "Your Overwhelm units also have Everywhere Quick Attack.",
    gs(every_kw("quick_attack", with_keyword="overwhelm")), "a wave of armoured cavalry breaking over a hill",
    **needs("overwhelm"))
add("shadow_feast", "Shadow Feast", "epic", "evasion", ["evasion", "healing"],
    "Your Elusive units also have Everywhere Lifesteal.",
    gs(every_kw("lifesteal", with_keyword="elusive")), "a shadowy hand drawing a red thread from a candle flame",
    **needs("elusive"))
add("living_bastion", "Living Bastion", "epic", "bulwark", ["bulwark", "healing"],
    "Your Tough units also have Everywhere Regeneration.",
    gs(every_kw("regeneration", with_keyword="tough")), "a mossy stone wall knitting its own cracks with vines",
    **needs("tough"))
add("hunters_creed", "Hunter's Creed", "epic", "assault", ["assault", "removal"],
    "Your Challenger units also have Everywhere Overwhelm.",
    gs(every_kw("overwhelm", with_keyword="challenger")), "a hunting horn hung on a stag's antler",
    **needs("challenger"))
add("terror_charge", "Terror Charge", "epic", "assault", ["assault"],
    "Your Fearsome units also have Everywhere Overwhelm.",
    gs(every_kw("overwhelm", with_keyword="fearsome")), "a nightmare horse rearing with smoke for a mane",
    **needs("fearsome"))
add("glass_winter", "Glass Winter", "epic", "frostbite", ["lockdown", "removal"],
    "Frostbitten enemies shatter and die when dealt any damage.",
    gs(rule("frostbite", "shatter", 1, on="enemies")), "a frozen warrior cracking apart into glass shards",
    **needs("frostbite", 2))
add("heavy_air", "Heavy Air", "epic", "lockdown", ["lockdown", "removal"],
    "Enemy units arrive with -1|-1.",
    [foe_arrives([perm(EV, -1, -1)])], "a thick yellow haze pressing down on a battlefield")
add("marked_prey", "Marked Prey", "rare", "removal", ["removal", "assault"],
    "Enemy units arrive Vulnerable.",
    [foe_arrives([kw(EV, "vulnerable")])], "a red hunter's mark painted on a tree trunk")
add("rime_toll", "Rime Toll", "epic", "frostbite", ["lockdown"],
    "Enemy units that cost 4 or more arrive Frostbitten.",
    [foe_arrives([op("frostbite", target=EV)], [cost_at_least(4)])], "an iron bell coated in frost, ringing")
add("small_wonders", "Small Wonders", "rare", "swarm", ["swarm"],
    "Your allies that cost 1 arrive with +2|+2.",
    [arrive([perm(EV, 2, 2)], [cost_at_most(1)])], "a tiny squire holding a huge glowing sword")
add("chosen_ones", "Chosen Ones", "epic", "empower", ["empower"],
    "Your champions have Everywhere +2|+2.",
    gs(perm(CHAMPS, 2, 2, everywhere=True)), "a laurel crown floating above a pedestal in a beam of light")
add("underdog_spirit", "Underdog Spirit", "rare", "swarm", ["swarm", "empower"],
    "Your allies with 1 or less Power arrive with +2|+0.",
    [arrive([perm(EV, 2, 0)], [cmp(stat("power"), "<=", 1)])], "a small fox baring its teeth at a wolf's shadow")
add("titans_footing", "Titan's Footing", "epic", "giants", ["giants", "bulwark"],
    "Your allies that cost 5 or more arrive with Tough and +1|+1.",
    [arrive([kw(EV, "tough"), perm(EV, 1, 1)], [cost_at_least(5)])], "a giant's stone sandal planted on a mountain")
add("aegis_and_anvil", "Aegis and Anvil", "epic", "bulwark", ["bulwark"],
    "Your Barrier units also have Everywhere Tough.",
    gs(every_kw("tough", with_keyword="barrier")), "a shining shield resting against a blacksmith's anvil",
    **needs("barrier"))
add("shepherds_law", "Shepherd's Law", "rare", "bulwark", ["bulwark", "swarm"],
    "Your Support units have Everywhere +1|+2.",
    gs(every(1, 2, with_keyword="support")), "a shepherd's crook leaning on a mossy gate", **needs("support"))
add("final_words", "Final Words", "rare", "death", ["death"],
    "Your Last Breath units have Everywhere +1|+1.",
    gs(every(1, 1, with_keyword="last_breath")), "a quill writing a last letter by a guttering candle",
    **needs("last_breath"))

# =====================================================================================================================
# DIRECTION 6: RANDOMNESS THAT SURPRISES (20)
# =====================================================================================================================
add("wild_gift", "Wild Gift", "rare", "empower", ["empower"],
    "When you summon an ally, grant it Tough, Elusive, Challenger, Quick Attack or Lifesteal at random.",
    [arrive([pick(*[kw(EV, k) for k in ("tough", "elusive", "challenger", "quick_attack", "lifesteal")])])],
    "a wrapped gift box bursting open with five coloured lights")
add("dice_of_war", "Dice of War", "rare", "assault", ["assault"],
    "When an ally attacks, it gets +3|+0, Overwhelm or Barrier this round, at random.",
    [ab("ally_attacks", [pick(temp(EV, 3, 0), kw(EV, "overwhelm", "round"), kw(EV, "barrier", "round"))])],
    "two carved bone dice tumbling across a war table map")
add("lucky_star", "Lucky Star", "common", "empower", ["empower"],
    "Round End: Grant a random ally +2|+0, +0|+2 or +1|+1, at random.",
    [ab("round_end", [pick(perm("random_ally", 2, 0), perm("random_ally", 0, 2), perm("random_ally", 1, 1))],
        [cmp(count("allies"), ">=", 1)])], "a small shooting star falling into an open palm")
add("gamblers_coin", "Gambler's Coin", "rare", "spells", ["spells", "healing"],
    "When you cast a spell, flip a coin: deal 3 to a random enemy, or heal your Nexus 3.",
    [ab("spell_cast", [pick(dmg("random_enemy", 3), heal("own_nexus", 3))])],
    "a gold coin spinning in the air, one face a flame, the other a heart")
add("fickle_tailor", "Fickle Tailor", "epic", "equipment", ["equipment", "empower"],
    "When you summon a follower, outfit it with a common, rare or epic item, at random.",
    [arrive([pick(op("outfit", target=EV, rarity="common"), op("outfit", target=EV, rarity="rare"),
                  op("outfit", target=EV, rarity="epic"))], [not_(is_champ())])],
    "a tailor's dummy wearing mismatched armour pieces, a measuring tape flying")
add("wheel_of_whims", "Wheel of Whims", "epic", "engine", ["engine"],
    "Round End, one at random: draw 1, gain 1 spell mana, or grant your allies +1|+1.",
    [ab("round_end", [pick(draw(1), op("gain_spell_mana", amount=1), perm(ALL, 1, 1))])],
    "a carnival prize wheel with three painted wedges, mid-spin")
add("chaos_wake", "Chaos Wake", "rare", "death", ["death", "removal"],
    "When an ally dies, deal 2 to a random enemy or grant a random ally +2|+2, at random.",
    [ab("ally_dies", [pick(dmg("random_enemy", 2), perm("random_ally", 2, 2))])],
    "a broken mask splitting into a red half and a gold half")
add("twin_blessing", "Twin Blessing", "epic", "empower", ["empower"],
    "When you summon a champion, grant it two of Tough, Overwhelm, Lifesteal and Elusive, at random.",
    [arrive([pick(kw(EV, "tough"), kw(EV, "overwhelm"), kw(EV, "lifesteal"), kw(EV, "elusive")),
             pick(kw(EV, "tough"), kw(EV, "overwhelm"), kw(EV, "lifesteal"), kw(EV, "elusive"))], [is_champ()])],
    "two cupped hands each holding a different glowing rune")
add("roulette_volley", "Roulette Volley", "epic", "removal", ["removal", "lockdown"],
    "When an ally strikes the enemy Nexus, deal 2 to, Frostbite or Stun a random enemy, at random.",
    [ab("ally_strikes_nexus", [pick(dmg("random_enemy", 2), op("frostbite", target="random_enemy"),
                                    op("stun", target="random_enemy"))], [cmp(count("enemies"), ">=", 1)])],
    "a revolving crossbow loaded with three different coloured bolts")
add("strange_tonic", "Strange Tonic", "common", "healing", ["healing"],
    "When you heal an ally, grant it +1|+0 or +0|+2, at random.",
    [ab("you_heal", [pick(perm(EV, 1, 0), perm(EV, 0, 2))])], "a bubbling flask changing colour from green to violet")
add("fortune_cards", "Fortune Cards", "rare", "engine", ["engine"],
    "When you draw a card, 1 in 4 chance it costs 1 less.",
    [ab("card_drawn", [op("reduce_cost", cards="newest_hand_card", amount=1)], [chance(25)])],
    "a fan of tarot-like cards, one glowing at the edge")
add("storm_omen", "Storm Omen", "rare", "lockdown", ["lockdown"],
    "When your opponent plays a unit, 1 in 2 chance to Frostbite it.",
    [foe_arrives([op("frostbite", target=EV)], [chance(50)])], "a storm cloud shaped like an eye, crackling with hail")
add("jesters_luck", "Jester's Luck", "common", "empower", ["empower", "swarm"],
    "When you summon an ally, 1 in 3 chance to grant it +2|+2.",
    [arrive([perm(EV, 2, 2)], [chance(33)])], "a jester's belled cap with one bell glowing gold")
add("spoils_of_chance", "Spoils of Chance", "rare", "removal", ["removal", "empower"],
    "When an enemy dies, 1 in 2 chance to grant your strongest ally +2|+2.",
    [ab("enemy_dies", [perm("strongest_ally", 2, 2)], [chance(50), cmp(count("allies"), ">=", 1)])],
    "a fallen helmet with a gold coin spinning out of it")
add("shifting_sands", "Shifting Sands", "epic", "lockdown", ["lockdown", "removal"],
    "Round End: Swap the Power and Health of a random enemy.",
    [ab("round_end", [op("swap_stats", target="random_enemy")], [cmp(count("enemies"), ">=", 1)])],
    "an hourglass on its side with sand flowing upward")
add("pandoras_crate", "Pandora's Crate", "epic", "empower", ["empower"],
    "When you summon a champion, grant all allies Quick Attack, Lifesteal, Tough or Elusive, at random.",
    [arrive([pick(*[kw(ALL, k) for k in ("quick_attack", "lifesteal", "tough", "elusive")])], [is_champ()])],
    "a heavy wooden crate cracking open, many coloured lights pouring out")
add("all_or_nothing", "All or Nothing", "legendary", "assault", ["assault"],
    "When an ally attacks, flip a coin: double its Power this round, or grant it Barrier this round.",
    [ab("ally_attacks", [pick(temp(EV, stat("power"), 0), kw(EV, "barrier", "round"))])],
    "a gold coin balanced on the edge of a sword blade")
add("threads_of_fate", "Threads of Fate", "rare", "bulwark", ["bulwark"],
    "When an ally blocks, it gets Tough, Barrier or +0|+3 this round, at random.",
    [ab("ally_blocks", [pick(kw(EV, "tough", "round"), kw(EV, "barrier", "round"), temp(EV, 0, 3))])],
    "three glowing threads, red, gold and blue, knotted around a shield")
add("wild_surge", "Wild Surge", "epic", "spells", ["spells", "empower"],
    "When you cast a spell, a random ally gains Elusive, Overwhelm, Lifesteal or Quick Attack, at random.",
    [ab("spell_cast", [pick(*[kw("random_ally", k) for k in ("elusive", "overwhelm", "lifesteal", "quick_attack")])],
        [cmp(count("allies"), ">=", 1)])], "a spellbook whose pages flutter out as four coloured birds")
add("mirror_coin", "Mirror Coin", "epic", "swarm", ["swarm"],
    "When you summon a follower, 1 in 4 chance to summon an Ephemeral copy of it. Once per round.",
    [ab("ally_summoned", [op("summon_copy", ephemeral=True)], [chance(25), not_(is_champ())], once_round())],
    "a silver coin with a twin reflection hovering beside it")


def main():
    taken = existing_power_ids(B.out_path)
    clash = [p["id"] for p in B.powers if p["id"] in taken]
    assert not clash, clash
    n = B.write()
    write_json("tools/art/power_looks4.json", dict(sorted(B.looks.items())))
    by = {}
    for p in B.powers:
        by[p["rarity"]] = by.get(p["rarity"], 0) + 1
    print("powers batch 4: %d %s" % (n, by))


if __name__ == "__main__":
    main()
