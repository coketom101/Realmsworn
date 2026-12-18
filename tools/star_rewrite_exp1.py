"""New star powers for Expansion 1's 27 champions (tools/star_rewrite.py applies them; read its docstring first).

Same pattern as the base batch: 1/3-star head start + engine, 2-star gem + perk, 4-star rule change of the champion's
own mechanic, 5-star signature card item + team effect, 6-star capstone. The pack mechanics (Fortune, Debts, Grafts,
Gambits, Knots, Masks, Reflections, the Wheel, the Din...) are run by the champions' cards and powers; these stars only
use the triggers and counters those already have.
"""
from star_rewrite import (A, GS, RS, RE, S, Champ, dmg, heal, buff, temp, kw, tkw, draw, gem, ctr, reset, summon,
                          create, frost, rule, echo, stacks, op, C, N, cmp, at_least, card_is, card_sub, has_kw,
                          is_champ, not_, here)

X = "expansion1:"
ENEMY_UP = cmp(N("enemies"), ">=", 1)
DEBTS = {"add": [C("owes_blood"), C("owes_hunger"), C("owes_stone")]}
SIGILS = ["blood", "ward", "ember", "tide", "crown", "star", "ash"]
LEARNABLE = ["barrier", "challenger", "elusive", "fearsome", "lifesteal", "overwhelm", "quick_attack", "regeneration",
             "spellshield", "tough"]


def subs_get(sub, keyword):
    """Your <sub> allies have <keyword>: every one you summon gets it."""
    return A("ally_summoned", kw("event_unit", keyword, with_subtype=sub))


def set_to(name, value):
    return {"op": "add_counter", "counter": name, "amount": {"sub": [value, C(name)]}}


def mark_random():
    """Orrin's Door: mark a random sigil (nothing if it is already full, as the Wet Ink does)."""
    opts = []
    for s in SIGILS:
        full = [cmp(C("sigil_" + s), "<=", 1)]
        opts.append([ctr("marks", 1, conditions=full), ctr("sigil_" + s, 1, conditions=full)])
    return op("choose_random", options=opts)


def door():
    return op("gain_power", power_id=X + "power_the_door", unique=True)


def learn(k):
    """Nim learns keyword k for this adventure (one lesson, only if Nim doesn't know it yet)."""
    new = [cmp({"counter": "learned_" + k, "scope": "adventure"}, "<=", 0)]
    return [ctr("lessons", 1, conditions=new), ctr("learned_" + k, 1, scope="adventure", conditions=new)]


def learned_keywords(target, dur="permanent"):
    """Every keyword Nim has learned this adventure, on target."""
    return [kw(target, k, dur, conditions=[cmp({"counter": "learned_" + k, "scope": "adventure"}, ">=", 1)])
            for k in LEARNABLE]


def random_pact():
    return op("choose_random", options=[[create(X + "pact_of_blades")], [create(X + "pact_of_plenty")],
                                        [create(X + "pact_of_stone")]])


CHAMPIONS = [
    # ---------------------------------------------------------------- Wynn: Fortune and Jackpots
    Champ(X + "champ_wynn", ("Gambler's Coin", 1, 1, ["lifesteal"]), stars={
        1: S("Lucky Start", "Game Start: Add 5 Fortune. When you cast a spell, add 1 Fortune.",
             GS(ctr("fortune", 5)), A("spell_cast", ctr("fortune", 1))),
        2: S("Pocket Dice", "Game Start: Gain 1 mana gem and create a Loaded Bone in hand.",
             GS(gem(), create(X + "loaded_bone"))),
        3: S("Lucky Start III", "Game Start: Add 8 Fortune. When you cast a spell, add 1 Fortune and grant your allies +1|+0 this round.",
             GS(ctr("fortune", 8)), A("spell_cast", ctr("fortune", 1), temp("all_allies", 1, 0))),
        4: S("Card Sharp", "Round End: If your Fortune is over 21, it drops to 18 instead of going Bust.",
             RE(set_to("fortune", 18), cond=[cmp(C("fortune"), ">", 21)])),
        5: S("Hot Streak", "When you play a card with 15 or more Fortune, grant your allies +1|+0 this round.",
             A("card_played", temp("all_allies", 1, 0), cond=[cmp(C("fortune"), ">=", 15)])),
        6: S("Double Down", "Every Jackpot counts twice: Round End: At exactly 21 Fortune, add 1 more Jackpot and deal 5 more to the enemy Nexus.",
             RE(ctr("jackpots", 1), dmg("enemy_nexus", 5), cond=[cmp(C("fortune"), "==", 21)])),
    }),
    # ---------------------------------------------------------------- Corwen and Ilka: Guard and Hunt
    Champ(X + "champ_twins", ("Twin Circlet", 1, 1, ["spellshield"]), short="Corwen", sub="knight", stars={
        1: S("Twin Bond", "Game Start: Add 1 Guard and 1 Hunt. When an ally blocks, grant your champions +0|+1.",
             GS(ctr("guard", 1), ctr("hunt", 1)), A("ally_blocks", buff("ally_champions", 0, 1))),
        2: S("Shieldmaiden", "Game Start: Gain 1 mana gem and summon a Twinholt Shieldmaiden.",
             GS(gem(), summon(X + "twinholt_shieldmaiden"))),
        3: S("Twin Bond III", "Game Start: Add 2 Guard and 2 Hunt. When an ally blocks, grant your champions +1|+1.",
             GS(ctr("guard", 2), ctr("hunt", 2)), A("ally_blocks", buff("ally_champions", 1, 1))),
        4: S("Crossed Oaths", "Every block also adds 1 Hunt, and every Nexus strike also adds 1 Guard.",
             A("ally_blocks", ctr("hunt", 1)), A("ally_strikes_nexus", ctr("guard", 1))),
        5: S("Shield Wall", "Your Knight allies have Tough.",
             subs_get("knight", "tough")),
        6: S("One Crown", "Round Start: If both twins are on the board, grant your champions +2|+2 and Double Attack this round.",
             RS(buff("ally_champions", 2, 2), tkw("ally_champions", "double_attack"),
                cond=[here(X + "corwen"), here(X + "ilka")])),
    }),
    # ---------------------------------------------------------------- Orrin: the Door of seven sigils
    Champ(X + "champ_orrin", ("Seventh Key", 1, 1, ["spellshield"]), sub="mage", stars={
        1: S("Open Door", "Game Start: Begin the Door and mark a random sigil. When you cast a spell, heal your Nexus 1.",
             GS(door(), mark_random()), A("spell_cast", heal("own_nexus", 1))),
        2: S("Fresh Ink", "Game Start: Gain 1 mana gem and create a Wet Ink in hand.",
             GS(gem(), create(X + "wet_ink"))),
        3: S("Open Door III", "Game Start: Begin the Door and mark 2 random sigils. When you cast a spell, heal your Nexus 1 and grant your champions +1|+0 this round.",
             GS(door(), mark_random(), mark_random()), A("spell_cast", heal("own_nexus", 1), temp("ally_champions", 1, 0))),
        4: S("Ink Spill", "Your Wet Inks mark a second sigil.",
             A("card_played", mark_random(), cond=[card_is(X + "wet_ink")])),
        5: S("Spellwright's Circle", "When you cast a spell, grant your Mage allies +1|+1.",
             A("spell_cast", buff("all_allies", 1, 1, with_subtype="mage"))),
        6: S("The Door Opens Wide", "Round End: If 11 or more marks are set and Orrin is on the board, you win.",
             RE(op("win_game", reason="the door opens wide"), cond=[cmp(C("marks"), ">=", 11), here(X + "orrin")])),
    }),
    # ---------------------------------------------------------------- Severine: Debts and Pacts
    Champ(X + "champ_severine", ("Red Quill", 1, 1, ["fearsome"]), sub="witch", stars={
        1: S("Signed in Red", "Game Start: Create a Pact of Blades in hand and count 1 Oath toward my level-up. Round Start: If you owe a Debt, grant your champions +1|+0 this round.",
             GS(create(X + "pact_of_blades"), ctr("oaths_kept", 1)),
             RS(temp("ally_champions", 1, 0), cond=[cmp(DEBTS, ">=", 1)])),
        2: S("Fine Print", "Game Start: Gain 1 mana gem and create a Settle Accounts in hand.",
             GS(gem(), create(X + "settle_accounts"))),
        3: S("Signed in Red III", "Game Start: Create a random Pact in hand and count 1 Oath toward my level-up. Round Start: If you owe a Debt, gain 1 spell mana and grant your champions +1|+1 this round.",
             GS(random_pact(), ctr("oaths_kept", 1)),
             RS(op("gain_spell_mana", amount=1), temp("ally_champions", 1, 1), cond=[cmp(DEBTS, ">=", 1)])),
        4: S("Both Ways", "Round Start: For each Debt you owe, deal 1 to the enemy Nexus and heal yours 1.",
             RS(dmg("enemy_nexus", DEBTS), heal("own_nexus", DEBTS), cond=[cmp(DEBTS, ">=", 1)])),
        5: S("Witch's Bargain", "Your Witch allies have Lifesteal.",
             subs_get("witch", "lifesteal")),
        6: S("All Debts Due", "Round End: If you owe all three Debts, deal 7 to the enemy Nexus and grant your allies +2|+2.",
             RE(dmg("enemy_nexus", 7), buff("all_allies", 2, 2), cond=[cmp(DEBTS, ">=", 3)])),
    }),
    # ---------------------------------------------------------------- Nim: keywords learned this adventure
    Champ(X + "champ_nim", ("Kiln Mark", 1, 1, ["fury"]), sub="construct", stars={
        1: S("First Lesson", "Game Start: Nim learns Tough. When an enemy dies, grant your champions +1|+0 this round.",
             GS(*learn("tough")), A("enemy_dies", temp("ally_champions", 1, 0))),
        2: S("Kiln Fire", "Game Start: Gain 1 mana gem and create a Kiln Lesson in hand.",
             GS(gem(), create(X + "kiln_lesson"))),
        3: S("First Lesson III", "Game Start: Nim learns Tough, Quick Attack and Overwhelm. When an enemy dies, grant your champions +1|+0.",
             GS(*(learn("tough") + learn("quick_attack") + learn("overwhelm"))),
             A("enemy_dies", buff("ally_champions", 1, 0))),
        4: S("Classmates", "When you summon a Construct ally, it gets every keyword Nim has learned.",
             A("ally_summoned", *learned_keywords("event_unit"), cond=[card_sub("construct")])),
        5: S("Study Group", "Round Start: Grant your allies +1|+1 this round for every 3 keywords Nim has learned.",
             RS(temp("all_allies", {"div": [C("lessons"), 3]}, {"div": [C("lessons"), 3]}),
                cond=[cmp(C("lessons"), ">=", 3)])),
        6: S("Graduation", "Round Start: Your allies get every keyword Nim has learned this round.",
             RS(*learned_keywords("all_allies", "round"))),
    }),
    # ---------------------------------------------------------------- Sola: Grafts
    Champ(X + "champ_sola", ("Grafting Twine", 1, 1, ["tough"]), sub="treant", stars={
        1: S("Grafter's Kit", "Game Start: Create a Grafting Knife in hand and add 1 Graft. When you Graft, grant the receiver +1|+0.",
             GS(create(X + "grafting_knife"), ctr("grafts", 1)), A("ally_grafted", buff("event_unit", 1, 0))),
        2: S("Seedbed", "Game Start: Gain 1 mana gem and summon a Budding Sapling.",
             GS(gem(), summon(X + "budding_sapling"))),
        3: S("Grafter's Kit III", "Game Start: Create a Grafting Knife in hand and add 2 Grafts. When you Graft, grant the receiver +1|+1.",
             GS(create(X + "grafting_knife"), ctr("grafts", 2)), A("ally_grafted", buff("event_unit", 1, 1))),
        4: S("Rootweave", "When you Graft, the receiver gets 1 Bloom.",
             A("ally_grafted", stacks("event_unit", "bloom", 1))),
        5: S("Green Kin", "Your Treant allies have Regeneration.",
             subs_get("treant", "regeneration")),
        6: S("Hundred Branches", "When you Graft, grant all allies +1|+1 and draw 1 (draw once a round).",
             A("ally_grafted", buff("all_allies", 1, 1)), A("ally_grafted", draw(1), once_round=True)),
    }),
    # ---------------------------------------------------------------- Dagny: Gallops and charges
    Champ(X + "champ_dagny", ("Warhorn Strap", 1, 1, ["quick_attack"]), sub="gladiator", stars={
        1: S("Horn Call", "Game Start: Summon a Horn-Bearer and add 1 Gallop. When an ally attacks, grant it +1|+0 this round.",
             GS(summon(X + "horn_bearer"), ctr("gallops", 1)), A("ally_attacks", temp("event_unit", 1, 0))),
        2: S("Saddle Up", "Game Start: Gain 1 mana gem and summon a Steppe Outrider.",
             GS(gem(), summon(X + "steppe_outrider"))),
        3: S("Horn Call III", "Game Start: Summon a Horn-Bearer and add 1 Gallop. When an ally attacks, grant it +1|+1 this round.",
             GS(summon(X + "horn_bearer"), ctr("gallops", 1)), A("ally_attacks", temp("event_unit", 1, 1))),
        4: S("Thundering Line", "When you attack with 3 or more allies, Rally (once a round).",
             A("ally_attacks", op("rally"), cond=[cmp(N("attackers"), ">=", 3)], once_round=True)),
        5: S("Steppe Blood", "Your Gladiator allies have Overwhelm.",
             subs_get("gladiator", "overwhelm")),
        6: S("Endless Charge", "When an ally attacks, grant it +1|+0 this round for each Gallop you have.",
             A("ally_attacks", temp("event_unit", C("gallops"), 0), cond=[cmp(C("gallops"), ">=", 1)])),
    }),
    # ---------------------------------------------------------------- Quenna: marks and Bounties
    Champ(X + "champ_quenna", ("Brass Badge", 1, 1, ["quick_attack"]), sub="hunter", stars={
        1: S("Price on Their Heads", "Game Start: Add 1 Bounty. When a marked enemy dies, gain 1 adventure gold.",
             GS(ctr("bounties", 1)), A("enemy_dies", op("gain_gold", amount=1), cond=[has_kw("vulnerable")])),
        2: S("Posted Notice", "Game Start: Gain 1 mana gem and create a Wanted Poster in hand.",
             GS(gem(), create(X + "wanted_poster"))),
        3: S("Price on Their Heads III", "Game Start: Add 1 Bounty. When a marked enemy dies, gain 1 adventure gold and draw 1 (draw once a round).",
             GS(ctr("bounties", 1)), A("enemy_dies", op("gain_gold", amount=1), cond=[has_kw("vulnerable")]),
             A("enemy_dies", draw(1), cond=[has_kw("vulnerable")], once_round=True)),
        4: S("Hunted", "Marked (Vulnerable) enemies take 1 more damage from everything.",
             GS(rule("vulnerable", "damage", 1, on="enemies"))),
        5: S("The Posse", "Your Hunter allies have Challenger.",
             subs_get("hunter", "challenger")),
        6: S("Open Season", "Round Start: Mark every enemy. When a marked enemy dies, deal 1 to the enemy Nexus.",
             RS(kw("all_enemies", "vulnerable")), A("enemy_dies", dmg("enemy_nexus", 1), cond=[has_kw("vulnerable")])),
    }),
    # ---------------------------------------------------------------- Juniper: the 3rd card each round
    Champ(X + "champ_juniper", ("Mainspring Charm", 1, 1, ["elusive"]), sub="construct", stars={
        1: S("Tinker's Kit", "Game Start: Add 1 Flurry and create a Spare Cog in hand. When you play your 2nd card in a round, grant your champions +1|+0 this round.",
             GS(ctr("flurries", 1), create(X + "spare_cog")),
             A("card_played", temp("ally_champions", 1, 0), cond=[cmp(C("cards_played_round"), "==", 2)])),
        2: S("Oiled Gears", "Game Start: Gain 1 mana gem and create a Clockspring in hand.",
             GS(gem(), create(X + "clockspring"))),
        3: S("Tinker's Kit III", "Game Start: Add 2 Flurries and create a Spare Cog in hand. When you play your 2nd card in a round, grant your champions +1|+1 this round.",
             GS(ctr("flurries", 2), create(X + "spare_cog")),
             A("card_played", temp("ally_champions", 1, 1), cond=[cmp(C("cards_played_round"), "==", 2)])),
        4: S("Wound Tight", "Round Start: Your first card each round counts as two, so your 3rd card comes one card sooner.",
             RS(ctr("cards_played_round", 1))),
        5: S("Clockwork Crew", "When you play your 4th card or later in a round, grant your allies +1|+0 this round.",
             A("card_played", temp("all_allies", 1, 0), cond=[cmp(C("cards_played_round"), ">=", 4)])),
        6: S("Perpetual Motion", "When you play your 5th card in a round, refill 3 mana, deal 3 to the enemy Nexus and draw 2.",
             A("card_played", op("refill_mana", amount=3), dmg("enemy_nexus", 3), draw(2),
               cond=[cmp(C("cards_played_round"), "==", 5)])),
    }),
    # ---------------------------------------------------------------- Gilda: Outfit and Hone
    Champ(X + "champ_gilda", ("Master Rivet", 1, 1, ["overwhelm"]), sub="soldier", stars={
        1: S("Fresh Stock", "Game Start: Count 1 Hone toward my level-up. When you summon a Soldier ally, Outfit it with a common item.",
             GS(ctr("hones", 1)), A("ally_summoned", op("outfit", target="event_unit", rarity="common"), cond=[card_sub("soldier")])),
        2: S("Oiled Edges", "Game Start: Gain 1 mana gem. When an item on an ally is Honed, heal that ally 2.",
             GS(gem()), A("ally_honed", heal("event_unit", 2))),
        3: S("Fresh Stock III", "Game Start: Count 2 Hones toward my level-up. When you summon a Soldier ally, Outfit it with a rare item.",
             GS(ctr("hones", 2)), A("ally_summoned", op("outfit", target="event_unit", rarity="rare"), cond=[card_sub("soldier")])),
        4: S("Night Shift", "Round End: Hone every ally's items 1.",
             RE(op("hone", target="all_allies", amount=1, each=True))),
        5: S("Kitted Out", "Your Soldier allies have Tough.",
             subs_get("soldier", "tough")),
        6: S("Masterwork", "When an item is Honed to legendary, grant that ally +2|+2 and Overwhelm, then Hone every ally's items 1.",
             A("ally_honed", buff("event_unit", 2, 2), kw("event_unit", "overwhelm"),
               op("hone", target="all_allies", amount=1, each=True),
               cond=[{"type": "event_rarity_at_least", "rarity": "legendary"}])),
    }),
    # ---------------------------------------------------------------- Peregrine: Talismans and Luck
    Champ(X + "champ_peregrine", ("Lucky Thread", 1, 1, ["spellshield"]), sub="witch", stars={
        1: S("Lucky Stitch", "Game Start: Gain 1 Luck and count 1 Fortune Thread toward my level-up.",
             GS(ctr("luck", 1), ctr("fortune_threads", 1)),
             A("talisman_rolled", buff("ally_champions", 1, 0))),
        2: S("Charm Pouch", "Game Start: Gain 1 mana gem and create a Talisman in hand.",
             GS(gem(), create(X + "talisman"))),
        3: S("Lucky Stitch III", "Game Start: Gain 3 Luck and count 2 Fortune Threads toward my level-up. When you use a Talisman, grant your champions +1|+1.",
             GS(ctr("luck", 3), ctr("fortune_threads", 2)), A("talisman_rolled", buff("ally_champions", 1, 1))),
        4: S("Second Roll", "Every Talisman rolls twice and keeps the better result.",
             GS(ctr("talisman_rolls", 1))),
        5: S("Good Omens", "When a Talisman rolls epic or better, grant your allies +1|+1.",
             A("talisman_rolled", buff("all_allies", 1, 1), cond=[{"type": "event_rarity_at_least", "rarity": "epic"}])),
        6: S("Born Lucky", "Every third Talisman rolls at least epic, and a legendary Talisman blesses every ally.",
             GS(ctr("talisman_pity", 3), ctr("talisman_legend_all", 1))),
    }),
    # ---------------------------------------------------------------- Agathe: Fickle units cross over
    Champ(X + "champ_agathe", ("Wickmere Shawl", 1, 1, ["fearsome"]), sub="wraith", stars={
        1: S("Open Door", "Game Start: Count 1 crossing toward my level-up. When a unit crosses over to you, grant your allies +1|+0.",
             GS(ctr("units_joined", 1)), A("ally_joins", buff("all_allies", 1, 0))),
        2: S("Hearth Light", "Game Start: Gain 1 mana gem and create a Bog Gift in hand.",
             GS(gem(), create(X + "bog_gift"))),
        3: S("Open Door III", "Game Start: Count 2 crossings toward my level-up and create a Marsh Lantern in hand. When a unit crosses over to you, grant your allies +1|+1.",
             GS(ctr("units_joined", 2), create(X + "marsh_lantern")), A("ally_joins", buff("all_allies", 1, 1))),
        4: S("Wandering Eyes", "Round Start: Grant the strongest enemy follower Fickle. Enemies with Fickle are Vulnerable this round.",
             RS(kw("strongest_enemy_follower", "fickle"), cond=[ENEMY_UP]),
             RS(tkw("all_enemies", "vulnerable", with_keyword="fickle"))),
        5: S("Lantern Ghosts", "Your Wraith allies have Elusive.",
             subs_get("wraith", "elusive")),
        6: S("The Long Procession", "Round Start: If the enemy has as many units as you or more, take their weakest unit.",
             RS(op("steal_unit", target="weakest_enemy"), cond=[ENEMY_UP, cmp(N("enemies"), ">=", N("allies"))])),
    }),
    # ---------------------------------------------------------------- Dorrit: Reflections
    Champ(X + "champ_dorrit", ("Silvered Lens", 1, 1, ["tough"]), sub="mage", stars={
        1: S("First Glint", "Game Start: Create a Silvered Footman in hand and count 1 shattered Reflection toward my level-up. When one of your Reflections shatters, grant your allies +1|+0.",
             GS(create(X + "silvered_footman"), ctr("reflections_shattered", 1)),
             A("reflection_shatters", buff("all_allies", 1, 0))),
        2: S("Cold Glass", "Game Start: Gain 1 mana gem and create a Glass Gaze in hand.",
             GS(gem(), create(X + "glass_gaze"))),
        3: S("First Glint III", "Game Start: Create a Silvered Footman in hand and count 2 shattered Reflections toward my level-up. When one of your Reflections shatters, grant your allies +1|+1.",
             GS(create(X + "silvered_footman"), ctr("reflections_shattered", 2)),
             A("reflection_shatters", buff("all_allies", 1, 1))),
        4: S("Double Image", "Your \"when a Reflection shatters\" effects go off twice. When one of your Reflections shatters, deal 1 to the strongest enemy.",
             GS(echo("reflection_shatters")), A("reflection_shatters", dmg("strongest_enemy", 1), cond=[ENEMY_UP])),
        5: S("Hall of Glass", "When you summon a Mage ally, it casts its Reflection.",
             A("ally_summoned", op("reflect", target="event_unit"), cond=[card_sub("mage")])),
        6: S("Endless Hall", "Round Start: Every ally casts its Reflection. When one of your Reflections shatters, shuffle a Silvered Footman into your deck.",
             RS(op("reflect", target="all_allies")),
             A("reflection_shatters", op("shuffle_into_deck", card=X + "silvered_footman"))),
    }),
    # ---------------------------------------------------------------- Wenna: the Din and the Wyrm
    Champ(X + "champ_wenna", ("Wyrmscale Cloak", 1, 1, ["regeneration"]), sub="rimeborn", stars={
        1: S("Light Feet", "Game Start: The Wyrm stirs (the Din is at least 6). When the Wyrm wakes on the enemy, grant your allies +1|+1.",
             GS(op("din", at_least=6)), A("wyrm_wakes_on_enemy", buff("all_allies", 1, 1))),
        2: S("Thin Ice", "Game Start: Gain 1 mana gem and create a Quiet Theft in hand.",
             GS(gem(), create(X + "quiet_theft"))),
        3: S("Light Feet III", "Game Start: The Wyrm stirs (the Din is at least 9) and create a Tiptoe Courier in hand. When the Wyrm wakes on the enemy, grant your allies +2|+2.",
             GS(op("din", at_least=9), create(X + "tiptoe_courier")), A("wyrm_wakes_on_enemy", buff("all_allies", 2, 2))),
        4: S("Rumble", "Round End: The Din rises by 1 for each enemy unit.",
             RE(op("din", amount=N("enemies")), cond=[ENEMY_UP])),
        5: S("Snow Hush", "When you summon a Hushed ally, grant it +1|+1.",
             A("ally_summoned", buff("event_unit", 1, 1), cond=[has_kw("hushed")])),
        6: S("Glutton", "When the Wyrm wakes on the enemy, it eats their strongest unit and Frostbites the rest.",
             A("wyrm_wakes_on_enemy", op("kill", target="strongest_enemy"), frost("all_enemies"))),
    }),
    # ---------------------------------------------------------------- Corisande: Gambits
    Champ(X + "champ_corisande", ("Reader's Monocle", 1, 1, ["challenger"]), sub="knight", stars={
        1: S("Sharp Eyes", "Game Start: Create a Read the Field in hand and count 1 Insight toward my level-up. When one of your Gambits comes true, grant your champions +1|+1.",
             GS(create(X + "read_the_field"), ctr("insight", 1)), A("gambit_pays", buff("ally_champions", 1, 1))),
        2: S("Steady Nerve", "Game Start: Gain 1 mana gem and summon a Pike Sergeant.",
             GS(gem(), summon(X + "pike_sergeant"))),
        3: S("Sharp Eyes III", "Game Start: Create a Read the Field in hand and count 2 Insight toward my level-up. When one of your Gambits comes true, grant your champions +2|+2.",
             GS(create(X + "read_the_field"), ctr("insight", 2)), A("gambit_pays", buff("ally_champions", 2, 2))),
        4: S("Called It", "Your \"when a Gambit comes true\" effects go off twice.",
             GS(echo("gambit_pays"))),
        5: S("Pressed Advantage", "When one of your Gambits comes true, grant your allies +1|+0 this round.",
             A("gambit_pays", temp("all_allies", 1, 0))),
        6: S("Three Moves Ahead", "Round Start: Make two more Gambits. Each that comes true deals 2 to the enemy's strongest unit and 2 to the enemy Nexus.",
             RS(op("gambit", pay=[dmg("strongest_enemy", 2), dmg("enemy_nexus", 2)]),
                op("gambit", pay=[dmg("strongest_enemy", 2), dmg("enemy_nexus", 2)]))),
    }),
    # ---------------------------------------------------------------- Tessaly: Knots
    Champ(X + "champ_tessaly", ("Bowline Charm", 1, 1, ["quick_attack"]), sub="pirate", stars={
        1: S("Spare Rope", "Game Start: Create a Netmender in hand and count 1 Knot toward my level-up. When you play a Knot, refill 1 mana and grant your allies +1|+0 this round.",
             GS(create(X + "netmender"), ctr("knots_played", 1)),
             A("knot_played", op("refill_mana", amount=1), temp("all_allies", 1, 0))),
        2: S("Fair Wind", "Game Start: Gain 1 mana gem and create a Bowline Drill in hand.",
             GS(gem(), create(X + "bowline_drill"))),
        3: S("Spare Rope III", "Game Start: Create a Netmender in hand and count 1 Knot toward my level-up. When you play a Knot, refill 1 mana and grant your allies +1|+1.",
             GS(create(X + "netmender"), ctr("knots_played", 1)),
             A("knot_played", op("refill_mana", amount=1), buff("all_allies", 1, 1))),
        4: S("Running Line", "Round End: Knot your two cheapest cards in hand.",
             RE(op("knot", pick="cheapest"))),
        5: S("Taut Line", "When you play a Knot, deal 2 to the enemy Nexus.",
             A("knot_played", dmg("enemy_nexus", 2))),
        6: S("Never Undone", "Your \"when you play a Knot\" effects go off twice. When you play a Knot, shuffle a Netmender into your deck.",
             GS(echo("knot_played")), A("knot_played", op("shuffle_into_deck", card=X + "netmender"))),
    }),
    # ---------------------------------------------------------------- Sabine: Masks
    Champ(X + "champ_sabine", ("Star-Court Fan", 1, 1, ["elusive"]), sub="celestial", stars={
        1: S("Guest List", "Game Start: Create a Courtier of Smoke in hand and add 1 Ruse. When one of your Masks shatters, grant the real unit +1|+1.",
             GS(create(X + "courtier_of_smoke"), ctr("ruses", 1)), A("mask_shatters", buff("event_unit", 1, 1))),
        2: S("Powdered Glass", "Game Start: Gain 1 mana gem and create a Gilded Mask in hand.",
             GS(gem(), create(X + "gilded_mask"))),
        3: S("Guest List III", "Game Start: Create a Courtier of Smoke in hand and add 2 Ruses. When one of your Masks shatters, grant the real unit +2|+2.",
             GS(create(X + "courtier_of_smoke"), ctr("ruses", 2)), A("mask_shatters", buff("event_unit", 2, 2))),
        # 4-star: was "Your Masks have Elusive", which kept Masks from blocking, her only defence (gameplay round 2,
        # 2026-12-18: 4/12 Nightmare runs won with 3 stars, 1/12 with all).
        4: S("Slippery Guests", "When one of your Masks shatters, heal your Nexus 1. Round Start: Your weakest ally summons a Mask of itself.",
             A("mask_shatters", heal("own_nexus", 1)),
             RS(op("masquerade", target="weakest_ally", count=1), cond=[cmp(N("allies"), ">=", 1)])),
        5: S("Applause", "When one of your Masks shatters, grant your allies +1|+0 this round.",
             A("mask_shatters", temp("all_allies", 1, 0))),
        6: S("The Dance Goes On", "Round Start: Every ally summons a Mask of itself.",
             RS(op("masquerade", target="all_allies", count=1))),
    }),
    # ---------------------------------------------------------------- Kesh: On the Beat
    Champ(X + "champ_kesh", ("Pit Drumstick", 1, 1, ["quick_attack"]), sub="gladiator", stars={
        1: S("Opening Beat", "Game Start: Create a Change of Tempo in hand and count 1 Beat toward my level-up. When you play a card On the Beat, grant your champions +1|+0 this round.",
             GS(create(X + "change_of_tempo"), ctr("beats", 1)), A("on_beat", temp("ally_champions", 1, 0))),
        2: S("Steady Rhythm", "Game Start: Gain 1 mana gem and summon a Warband Drummer.",
             GS(gem(), summon(X + "warband_drummer"))),
        3: S("Opening Beat III", "Game Start: Create a Change of Tempo in hand and count 2 Beats toward my level-up. When you play a card On the Beat, grant your champions +1|+1 this round.",
             GS(create(X + "change_of_tempo"), ctr("beats", 2)), A("on_beat", temp("ally_champions", 1, 1))),
        4: S("Endless Song", "Drumroll: Your next 3 cards are On the Beat.",
             A("drumroll", ctr("beat_wild", 3))),
        5: S("War Dance", "Drumroll: Grant your allies +2|+0 this round.",
             A("drumroll", temp("all_allies", 2, 0))),
        6: S("The Whole Pit Sings", "Every card you play is On the Beat.",
             GS(ctr("beat_wild", 999))),
    }),
    # ---------------------------------------------------------------- Almer: the Wheel of seasons
    Champ(X + "champ_almer", ("Pressed Leaf Charm", 1, 1, ["regeneration"]), sub="treant", stars={
        1: S("Almanac", "Game Start: Create a Turn of the Year in hand and count 1 turn toward my level-up. When the Wheel turns, grant your strongest ally +1|+1.",
             GS(create(X + "turn_of_the_year"), ctr("seasons_turned", 1)), A("season_turns", buff("strongest_ally", 1, 1))),
        2: S("Mild Weather", "Game Start: Gain 1 mana gem and summon a Spring Sower.",
             GS(gem(), summon(X + "spring_sower"))),
        3: S("Almanac III", "Game Start: Start the Wheel, create a Turn of the Year in hand and count 2 turns toward my level-up. When the Wheel turns, grant your strongest ally +2|+2.",
             GS(op("season"), create(X + "turn_of_the_year"), ctr("seasons_turned", 2)),
             A("season_turns", buff("strongest_ally", 2, 2))),
        4: S("Quick Seasons", "Round Start: Turn the Wheel one more season.",
             RS(op("season", amount=1))),
        5: S("Harvest Folk", "When the Wheel turns, grant your Treant allies +1|+1.",
             A("season_turns", buff("all_allies", 1, 1, with_subtype="treant"))),
        6: S("The Year Turns", "When the Wheel turns, deal 2 to the enemy Nexus and grant your allies +1|+1.",
             A("season_turns", dmg("enemy_nexus", 2), buff("all_allies", 1, 1))),
    }),
    # ---------------------------------------------------------------- Tansy: stealing cards
    Champ(X + "champ_tansy", ("Pickpocket's Glove", 1, 1, ["quick_attack"]), sub="pirate", stars={
        1: S("Quick Hands", "Game Start: Steal the top card of the enemy deck and count 1 stolen card toward my level-up. When you steal a card, grant your champions +1|+0.",
             GS(op("steal_card", **{"from": "deck", "amount": 1}), ctr("cards_stolen", 1)),
             A("you_steal", buff("ally_champions", 1, 0))),
        2: S("Loose Purse", "Game Start: Gain 1 mana gem and steal a card from the enemy hand.",
             GS(gem(), op("steal_card", **{"from": "hand", "amount": 1}))),
        3: S("Quick Hands III", "Game Start: Steal the top 2 cards of the enemy deck and count 2 stolen cards toward my level-up. When you steal a card, grant your champions +1|+1.",
             GS(op("steal_card", **{"from": "deck", "amount": 2}), ctr("cards_stolen", 2)),
             A("you_steal", buff("ally_champions", 1, 1))),
        4: S("Light Fingers", "When an ally strikes the enemy Nexus, steal the top card of the enemy deck.",
             A("ally_strikes_nexus", op("steal_card", **{"from": "deck", "amount": 1}))),
        5: S("Spoils", "When you steal a card, grant your allies +1|+0 this round.",
             A("you_steal", temp("all_allies", 1, 0))),
        6: S("Grand Larceny", "Cards you steal cost 2 less. Round Start: Steal the top card of the enemy deck.",
             A("you_steal", op("reduce_cost", cards="newest_hand_card", amount=2)),
             RS(op("steal_card", **{"from": "deck", "amount": 1}))),
    }),
    # ---------------------------------------------------------------- Seren: Volley and Spectral Blades
    Champ(X + "champ_seren", ("Mirrorsteel Edge", 1, 1, ["elusive"]), sub="blade", stars={
        1: S("Called Blades", "Game Start: Create a Glinting Cut in hand and count 2 Spectral Blades toward my level-up. Your Spectral Blades have +1|+0.",
             GS(create("base:glinting_cut"), ctr("volley_units", 2)),
             A("ally_summoned", buff("event_unit", 1, 0), cond=[card_is("base:volley_blade")])),
        2: S("Edge Song", "Game Start: Gain 1 mana gem and create a Mirror Lake Form in hand.",
             GS(gem(), create(X + "mirror_lake_form"))),
        3: S("Called Blades III", "Game Start: Create a Glinting Cut in hand and count 4 Spectral Blades toward my level-up. Your Spectral Blades have +1|+1.",
             GS(create("base:glinting_cut"), ctr("volley_units", 4)),
             A("ally_summoned", buff("event_unit", 1, 1), cond=[card_is("base:volley_blade")])),
        4: S("Hundred Edges", "Your Spectral Blades have Impact.",
             A("ally_summoned", kw("event_unit", "impact"), cond=[card_is("base:volley_blade")])),
        5: S("Bladesworn", "Your Blade allies have Quick Attack.",
             subs_get("blade", "quick_attack")),
        6: S("Storm of Edges", "When your champion attacks, Volley 3.",
             A("ally_attacks", op("volley", count=3), cond=[is_champ()])),
    }),
    # ---------------------------------------------------------------- Brannoc: Ember and Sunder
    Champ(X + "champ_brannoc", ("Coal Gauntlet", 1, 1, ["tough"]), sub="smith", stars={
        1: S("Stoked", "Game Start: Count 2 keyword stacks toward my level-up. Round Start: Grant your strongest ally 1 Ember.",
             GS(ctr("stacks_added", 2)), RS(stacks("strongest_ally", "ember", 1))),
        2: S("Bellows", "Game Start: Gain 1 mana gem and create a Stoke in hand.",
             GS(gem(), create("base:stoke"))),
        3: S("Stoked III", "Game Start: Count 4 keyword stacks toward my level-up. Round Start: Grant your strongest ally 2 Ember.",
             GS(ctr("stacks_added", 4)), RS(stacks("strongest_ally", "ember", 2))),
        4: S("Banked Fire", "Each time an ally gains Ember, it gains 1 more.",
             GS(rule("ember", "stacks", 1))),
        5: S("Forge Brothers", "Round Start: Grant your Smith allies 1 Sunder.",
             RS(dict(stacks("all_allies", "sunder", 1), with_subtype="smith"))),
        6: S("Wildfire", "Round Start: Grant all allies 1 Ember and 1 Sunder.",
             RS(stacks("all_allies", "ember", 1), stacks("all_allies", "sunder", 1))),
    }),
    # ---------------------------------------------------------------- Oriel: Bloom and Wither
    Champ(X + "champ_oriel", ("Acorn Locket", 1, 1, ["spellshield"]), sub="treant", stars={
        1: S("Green Thumb", "Game Start: Count 2 keyword stacks toward my level-up. When you summon an ally, grant it 1 Bloom.",
             GS(ctr("stacks_added", 2)), A("ally_summoned", stacks("event_unit", "bloom", 1))),
        2: S("Blight Breath", "Game Start: Gain 1 mana gem and create a Seedling Sprite in hand.",
             GS(gem(), create("base:seedling_sprite"))),
        3: S("Green Thumb III", "Game Start: Count 4 keyword stacks toward my level-up. When you summon an ally, grant it 1 Bloom and +0|+1.",
             GS(ctr("stacks_added", 4)), A("ally_summoned", stacks("event_unit", "bloom", 1), buff("event_unit", 0, 1))),
        4: S("Rot Deepens", "Wither takes 1 more from enemies.",
             GS(rule("wither", "amount", 1, on="enemies"))),
        5: S("Garden Hour", "Round Start: Grant your allies 1 Bloom.",
             RS(stacks("all_allies", "bloom", 1))),
        6: S("The Long Season", "Round Start: Give every enemy 1 Wither, and every enemy with Wither 1 more.",
             RS(stacks("all_enemies", "wither", 1), dict(stacks("all_enemies", "wither", 1), with_keyword="wither"))),
    }),
    # ---------------------------------------------------------------- Dain: Rivals
    Champ(X + "champ_dain", ("Feud Ring", 1, 1, ["fearsome"]), sub="knight", stars={
        1: S("Old Grudge", "Game Start: Create a Call Out in hand and count 1 Rival toward my level-up. When a Rival is defeated, grant your champions +1|+1.",
             GS(create("base:call_out"), ctr("rivals_defeated", 1)), A("on_rival_defeated", buff("ally_champions", 1, 1))),
        2: S("Hired Grudge", "Game Start: Gain 1 mana gem and summon a Bitter Contender.",
             GS(gem(), summon("base:bitter_contender"))),
        3: S("Old Grudge III", "Game Start: Create a Call Out in hand and count 2 Rivals toward my level-up. When a Rival is defeated, grant your champions +2|+2.",
             GS(create("base:call_out"), ctr("rivals_defeated", 2)), A("on_rival_defeated", buff("ally_champions", 2, 2))),
        4: S("Everyone's Feud", "When you summon an ally, grant it Rivalry.",
             A("ally_summoned", kw("event_unit", "rivalry"))),
        5: S("Lance Line", "Your Knight allies have Challenger.",
             subs_get("knight", "challenger")),
        6: S("Blood Feud", "Round Start: Grant your strongest ally Rivalry. Round End: If your allies have defeated 10 Rivals this battle, you win.",
             RS(kw("strongest_ally", "rivalry")),
             RE(op("win_game", reason="the blood feud ends"), cond=[cmp(C("rivals_defeated"), ">=", 10)])),
    }),
    # ---------------------------------------------------------------- Vessa: Brood and Broodlings
    Champ(X + "champ_vessa", ("Amber Clasp", 1, 1, ["overwhelm"]), sub="broodling", stars={
        1: S("Clutch", "Game Start: Count 1 Broodling toward my level-up. When you summon an ally other than a Broodling, grant it Brood 1.",
             GS(ctr("broodlings", 1)), A("ally_summoned", stacks("event_unit", "brood", 1), cond=[not_(card_is("base:broodling"))])),
        2: S("Warm Nest", "Game Start: Gain 1 mana gem and summon a Broodling.",
             GS(gem(), summon("base:broodling"))),
        3: S("Clutch III", "Game Start: Count 2 Broodlings toward my level-up and create a Lay Eggs in hand. When you summon an ally other than a Broodling, grant it Brood 1 and +0|+1.",
             GS(ctr("broodlings", 2), create("base:lay_eggs")),
             A("ally_summoned", stacks("event_unit", "brood", 1), buff("event_unit", 0, 1), cond=[not_(card_is("base:broodling"))])),
        4: S("Swarm Mind", "When a Broodling dies, deal 1 to the strongest enemy.",
             A("ally_dies", dmg("strongest_enemy", 1), cond=[card_is("base:broodling"), ENEMY_UP])),
        5: S("Hive Guard", "Your Broodlings have +1|+0.",
             A("ally_summoned", buff("event_unit", 1, 0), cond=[card_is("base:broodling")])),
        6: S("Endless Hive", "When you summon a Broodling, grant it Brood 1, so each one hatches another when it dies. When a Broodling dies, grant your champions +1|+1.",
             A("ally_summoned", stacks("event_unit", "brood", 1), cond=[card_is("base:broodling")]),
             A("ally_dies", buff("ally_champions", 1, 1), cond=[card_is("base:broodling")])),
    }),
    # ---------------------------------------------------------------- Hallam: Oathbound and Legacy
    Champ(X + "champ_hallam", ("Oak Signet", 1, 1, ["challenger"]), sub="knight", stars={
        1: S("Sworn Squire", "Game Start: Create a Banner of Oaths in hand and add 1 Oath. When you summon an Oathbound ally, grant it +1|+0.",
             GS(create("base:banner_of_oaths"), ctr("oaths", 1)), A("ally_summoned", buff("event_unit", 1, 0), cond=[has_kw("oathbound")])),
        2: S("Young Page", "Game Start: Gain 1 mana gem and summon an Oathsworn Page.",
             GS(gem(), summon("base:oathsworn_page"))),
        3: S("Sworn Squire III", "Game Start: Create a Banner of Oaths in hand and add 1 Oath. When you summon an Oathbound ally, grant it +1|+1.",
             GS(create("base:banner_of_oaths"), ctr("oaths", 1)), A("ally_summoned", buff("event_unit", 1, 1), cond=[has_kw("oathbound")])),
        4: S("Old Names", "Your allies with Legacy also have Oathbound.",
             A("ally_summoned", kw("event_unit", "oathbound"), cond=[has_kw("legacy")])),
        5: S("Order of the Oak", "Your Knight allies have Oathbound.",
             subs_get("knight", "oathbound")),
        6: S("Oath Eternal", "Round Start: Grant all allies Oathbound. When an Oathbound ally strikes the enemy Nexus, grant all allies +1|+0.",
             RS(kw("all_allies", "oathbound")), A("ally_strikes_nexus", buff("all_allies", 1, 0), cond=[has_kw("oathbound")])),
    }),
    # ---------------------------------------------------------------- Ebba: recruiting cheap units
    Champ(X + "champ_ebba", ("Marshal's Sash", 1, 1, ["tough"]), sub="soldier", stars={
        1: S("First Levy", "Game Start: Create a Raw Levy in hand and count 1 recruit toward my level-up. When you summon an ally, grant it +0|+1.",
             GS(create("base:raw_levy"), ctr("recruited", 1)), A("ally_summoned", buff("event_unit", 0, 1))),
        2: S("Call the Reserves", "Game Start: Gain 1 mana gem and recruit a unit that costs 2 or less.",
             GS(gem(), op("recruit", count=1, max_cost=2))),
        3: S("First Levy III", "Game Start: Create a Muster Horn in hand and count 2 recruits toward my level-up. When you summon an ally, grant it +1|+1.",
             GS(create("base:muster_horn"), ctr("recruited", 2)), A("ally_summoned", buff("event_unit", 1, 1))),
        4: S("The Line Holds", "When an ally dies, recruit a unit that costs the same or less.",
             A("ally_dies", op("recruit", count=1, max_cost={"event_cost": True}))),
        5: S("Shoulder to Shoulder", "Round Start: If you have 3 or more allies, grant them +1|+1.",
             RS(buff("all_allies", 1, 1), cond=[cmp(N("allies"), ">=", 3)])),
        6: S("Grand Muster", "Round Start: Recruit units that cost 2 or less until you have 5 allies.",
             RS(op("recruit", count={"sub": [5, N("allies")]}, max_cost=2), cond=[cmp(N("allies"), "<", 5)])),
    }),
]
