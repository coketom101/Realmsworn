"""The Void War, faction 3: the Abyssal Brood (own pack `voidwar`, 2026-12-10, Thomas). Living swarms of evolving
alien organisms that consume, mutate and assimilate. Five wholly original six-star champions:

    Vorath, the Devourer          Gorge        every kill grows him and gives him a random mutation
    Xyra, the Spore Queen         Spores       seeds enemies with Spores that bloom at three
    Gorvax, the Living Fortress   Carapace     sheds armour plates that come alive as Volatile Husks
    Nethryx, the Hive Mind        Assimilated  borrows enemy minds each round; the ones that die stay as Neural Thralls
    Sythrix, Adaptive Perfection  Reactive     takes the form the enemy's own play calls for (three Trials, one perfect end)
"""
from champions63.core import (S, ab, op, when, cond, cmp, C, N, perm, temp, grant, dmg, heal, draw, summon, create,
                              ctr, stun)
from champions63.voidwar_extras import (VBatch, X, VW, BROOD, gs, rs, re_, gem, lu, level_items, stacks, sub_is,
                                        no_sub, stacks_at_least, spell_type, unit_type, HAS_ENEMY, VEST, WHET, INSIGHT,
                                        THRIFT, PULSE, GORGE, SPORES, CARAPACE, ASSIMILATED, REACTIVE)

B = VBatch("voidwar", "voidwar_brood")
CHAMP = cond("event_unit_is_champion")
HAS_FOLLOWER = cmp(N("enemies"), ">=", 1)

# ------------------------------------------------------------------------------------------------- mutations
MUTATIONS = ["quick_attack", "overwhelm", "regeneration", "lifesteal", "tough", "challenger"]


def MUT(t="self"):
    """A random mutation (one of six keywords) for the target; every one counts toward Vorath's level-up."""
    return op("sequence", effects=[op("choose_random", options=[[grant(t, k)] for k in MUTATIONS]),
                                   ctr("mutations")])


# ------------------------------------------------------------------------------------------------- faction keywords
B.keyword("gorge", "Gorge", "When I kill a unit: I get +1|+1 and a random mutation.",
          [ab("on_kill", perm("self", 1, 1), MUT())],
          glyph="a fanged maw closing around a glowing seed", look="bloodglow", ai_value=1.0)
SPORE_BLOOM = re_(dmg("self", 3), stacks("self", SPORES, {"mul": [{"stacks": SPORES}, -1]}),
                  cond=stacks_at_least(SPORES, 3))
B.keyword("spores", "Spores", "Spores N: Round End: I take 1. At 3+ Spores, I bloom: take 3 more and lose them all.",
          [re_(dmg("self", 1)), SPORE_BLOOM],
          glyph="three round spore pods bursting into a cloud of specks", look="decay", stacking=True, harmful=True,
          ai_value=-1.2)
B.keyword("carapace", "Carapace", "Carapace N: When I take damage, I shed 1 Carapace and summon a Volatile Husk.",
          [ab("on_damaged", stacks("self", CARAPACE, -1), summon(X + "volatile_husk"),
              cond=stacks_at_least(CARAPACE, 1))],
          glyph="an armoured shell plate cracking off with a small spark", look="bulwark", stacking=True,
          ai_value=1.0)
B.keywords[-1]["loss_counter"] = "carapace_shed"
B.keyword("assimilated", "Assimilated", "A mind the Hive borrowed this round. When I die: Summon a Neural "
                                        "Specialist.",
          [ab("on_death", summon(X + "neural_specialist"))],
          glyph="a branching nerve web gripping a small skull shape", look="veins", ai_value=0.4)
B.keyword("reactive", "Reactive", "When I survive damage: I get +1|+0.", [ab("on_survive_damage", perm("self", 1, 0))],
          glyph="a ridged scale flaring outward with spines", look="thorns", ai_value=0.6)

BRD = [BROOD]

# =====================================================================================================================
# 11. Vorath, the Devourer: every kill makes him bigger and gives him a mutation; Devour lets him pick the fight.
# =====================================================================================================================
DEVOUR = lambda fighter, target: op("duel", target=target, fighter=fighter, on_win=[perm("event_unit", 1, 1),
                                                                                       MUT("event_unit")])
ch = B.champion("vorath", "Vorath", "The Devourer", VW, "the deep hive-moons of the Abyssal Brood",
                "Vorath is the Brood's apex predator: a beast of black plated chitin and red bioluminescent veins that "
                "eats what it kills and keeps what it eats. Every victim leaves something behind inside it - a "
                "faster leg, a harder shell, a hungrier mouth - and it has never stopped growing.",
                "aggro", ["growth", "removal"], "beginner", ["assault", "empower", "removal"], BROOD, "claw")
B.form("vorath", "Vorath", 4, 4, 4, [GORGE],
       "When summoned: Devour the weakest enemy follower (I strike it; a kill feeds me). Level up: 3 mutations.",
       [ab("on_summon", DEVOUR("self", "weakest_enemy_follower"), cond=HAS_FOLLOWER)],
       "a huge four-legged alien predator of black plated chitin with glowing red veins, a long split jaw lined "
       "with teeth, bony spines along its back, crouched low and hungry",
       level_up=lu("mutations", 3, "vorath_2"))
B.form("vorath_2", "Vorath, Apex Strain", 4, 5, 5, [GORGE, "regeneration"],
       "When I attack: Devour the weakest enemy follower. Level up: 8 mutations.",
       [ab("on_attack", DEVOUR("self", "weakest_enemy_follower"), cond=HAS_FOLLOWER)],
       "the black chitin predator grown larger, new red-veined limbs and armoured plates sprouting at odd angles, "
       "a second row of teeth glowing in its jaw",
       level_up=lu("mutations", 8, "vorath_3"))
B.form("vorath_3", "Vorath, Apex Metamorphosis", 4, 7, 7, [GORGE, "regeneration", "overwhelm"],
       "Round Start: I get a random mutation. When I attack: Devour the weakest enemy follower.",
       [rs(MUT()), ab("on_attack", DEVOUR("self", "weakest_enemy_follower"), cond=HAS_FOLLOWER)],
       "a colossal black chitin beast rearing over a ruined battlefield, red light pouring from cracks in its "
       "plates, wings of bone half-grown on its back, jaws wide")
B.spell("feeding_frenzy", "Feeding Frenzy", 2, "burst", "Grant an ally +2|+0 and Gorge this round.",
        [temp("chosen", 2, 0), grant("chosen", GORGE, "round")], "common",
        "a swarm of small black chitin creatures tearing into a fallen war machine", target="ally_unit")
B.unit("brood_ravager", "Brood Ravager", 2, 3, 2, [GORGE], "", [], "common",
       "a lean six-legged chitin hunter with red glowing eyes sprinting across ash")
B.spell("devour", "Devour", 2, "fast",
        "An ally gets +1|+0 this round and strikes an enemy follower. A kill: +1|+1 and a mutation.",
        [temp("chosen", 1, 0), DEVOUR("chosen", "chosen2")], "common",
        "a black chitin jaw snapping shut around an armoured soldier in a burst of red light",
        targets=["ally_unit", "enemy_unit"])
B.unit("chitin_stalker", "Chitin Stalker", 3, 3, 3, [GORGE, "quick_attack"], "", [], "common",
       "a sleek chitin stalker with blade-like forelimbs leaping from a cave mouth")
B.landmark("feeding_grounds", "Feeding Grounds", 3,
           "Round Start: Your strongest ally gets Gorge. When an ally kills, it gets a mutation.",
           [rs(grant("strongest_ally", GORGE)), ab("ally_kills", MUT("event_unit"))], "rare",
           "a vast cavern floor of red glowing pools and gnawed armour, hive towers in the gloom")
B.spell("primal_mutation", "Primal Mutation", 2, "fast", "Give an ally two random mutations.",
        [MUT("chosen"), MUT("chosen")], "rare",
        "a chitin creature's body bulging as new spines and limbs burst out in red light", target="ally_unit")
B.unit("abyssal_leviathan", "Abyssal Leviathan", 7, 7, 7, [GORGE, "overwhelm"],
       "When summoned: Devour the weakest enemy follower.",
       [ab("on_summon", DEVOUR("self", "weakest_enemy_follower"), cond=HAS_FOLLOWER)], "epic",
       "a gigantic serpent-like chitin leviathan bursting up through the ground, red veins blazing")
B.champion_spell("apex_hunt", "Apex Hunt", 4, "slow",
                 "Your champion Devours the strongest enemy follower, then the weakest.",
                 [DEVOUR("ally_champions", "strongest_enemy_follower"), DEVOUR("ally_champions",
                                                                               "weakest_enemy_follower")],
                 "a black chitin predator leaping between two armoured targets, jaws open, red light trailing")
# support (8)
B.unit("brood_larva", "Brood Larva", 1, 1, 2, [], "When I die: Grant a random ally +1|+1.",
       [ab("on_death", perm("random_ally", 1, 1))], "common",
       "a pale glowing larva wriggling inside a split egg sac", support=True)
B.unit("razorclaw_drone", "Razorclaw Drone", 2, 3, 2, [], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a small winged chitin drone with scythe claws diving at prey", support=True)
B.spell("hunting_pack", "Hunting Pack", 3, "fast", "Grant your allies +1|+0 and Gorge this round.",
        [temp("all_allies", 1, 0), grant("all_allies", GORGE, "round")], "rare",
        "a pack of chitin hunters spreading out through a burning city", support=True)
B.unit("gut_hound", "Gut Hound", 3, 3, 3, [GORGE], "When summoned: Grant your champions +1|+0.",
       [ab("on_summon", perm("ally_champions", 1, 0))], "common",
       "a squat armoured chitin hound with a belly glowing red", support=True)
B.unit("bile_spitter", "Bile Spitter", 2, 2, 2, [], "Round Start: Deal 1 to the weakest enemy.",
       [rs(dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a hunched chitin creature spitting a glowing red glob", support=True)
B.unit("carnage_brute", "Carnage Brute", 5, 5, 5, [GORGE, "overwhelm"], "", [], "rare",
       "a hulking chitin brute smashing through an armoured barricade", support=True)
B.spell("adaptive_instinct", "Adaptive Instinct", 1, "burst", "Give an ally +1|+1 and a random mutation.",
        [perm("chosen", 1, 1), MUT("chosen")], "common", "a chitin limb splitting and reforming into a sharper shape",
        target="ally_unit", support=True)
B.spell("hunger_pangs", "Hunger Pangs", 2, "burst", "Grant an ally +2|+1 and Quick Attack this round.",
        [temp("chosen", 2, 1), grant("chosen", "quick_attack", "round")], "common",
        "a starving chitin hunter lunging forward, red veins pulsing", target="ally_unit", support=True)
ch.deck = {X + "vorath": 2, X + "apex_hunt": 2, X + "abyssal_leviathan": 2, X + "feeding_frenzy": 2,
           X + "brood_ravager": 2, X + "devour": 2, X + "chitin_stalker": 2, X + "brood_larva": 2,
           X + "razorclaw_drone": 2, X + "hunger_pangs": 2}
ch.reward_cards = [X + "feeding_grounds", X + "primal_mutation", X + "carnage_brute"]
ch.stars = {
    1: S("First Taste", "Game Start: Add 1 mutation toward my level-up. When you summon a Gorge ally, give it a "
                        "random mutation.",
         gs(ctr("mutations", 1)), ab("ally_summoned", MUT("event_unit"),
                                     cond=cond("event_unit_has_keyword", keyword=GORGE))),
    2: S("Larder", "Game Start: Gain 1 mana gem and create a Feeding Frenzy in hand.",
         gs(gem(), create(X + "feeding_frenzy"))),
    3: S("Bloodscent", "Round Start: Grant your strongest ally Gorge.", rs(grant("strongest_ally", GORGE))),
    4: S("Pack Instinct", "Round Start: Grant your allies with Gorge Quick Attack.",
         rs(grant("all_allies", "quick_attack", with_keyword=GORGE))),
    5: S("Brood Feast", "When you summon an ally, grant it Gorge.", ab("ally_summoned", grant("event_unit", GORGE))),
    6: S("Apex Predator", "When an ally kills a unit, it gets +2|+2 and a random mutation.",
         ab("ally_kills", perm("event_unit", 2, 2), MUT("event_unit"))),
}
ch.sig = ("Red-Veined Mandibles", 2, 1, ["regeneration"])
ch.relic = ("Devourer's Gland", "Round Start: Give your strongest ally a random mutation.",
            [rs(MUT("strongest_ally"))])
ch.mark3 = ("Mark of the Red Maw", "It eats what it kills, and keeps what it eats.",
            "When an ally with Gorge kills a unit, draw 1 (once a round).",
            [ab("ally_kills", draw(1), cond=cond("event_unit_has_keyword", keyword=GORGE), per_round=1)])
ch.mark6 = ("Mark of the Apex", "Nothing that hunts it lives long enough to learn.",
            "When your champion attacks, grant your other allies Gorge this round.",
            [ab("ally_attacks", grant("other_allies", GORGE, "round"), cond=CHAMP)])
ch.item = dict(slug="serrated_mandibles", name="Serrated Mandibles", rarity="rare", slots=["unit"],
               text="+1|+0 and Gorge.", power=1, health=0, keywords=[GORGE],
               look="a pair of black serrated chitin mandibles glowing red at the tips", arch="assault")
ch.level_items = level_items(("brood_ravager", "Brood Ravagers", VEST), ("feeding_frenzy", "Feeding Frenzies", INSIGHT),
                             ("chitin_stalker", "Chitin Stalkers", WHET), ("devour", "Devours", THRIFT),
                             ("abyssal_leviathan", "Abyssal Leviathans", PULSE))
ch.story = [("The First Hunt", "Something in {adventure} has been eating the patrols. Vorath wants to meet it.",
             "Vorath met it. Now Vorath has its claws."),
            ("Bigger Prey", "The war machines in {adventure} are made of steel. Vorath has never tasted steel.",
             "It liked the taste."),
            ("The Moult", "Vorath has outgrown its shell. It needs somewhere quiet in {adventure} to shed it.",
             "Nothing in {adventure} was quiet once the new shell hardened."),
            ("Apex Metamorphosis", "The deepest hive-moon of {adventure} holds the oldest predator of the Brood. Only "
                                   "one of them leaves.", "Vorath left. It walks a little differently now.")]
ch.look = ("a huge four-legged alien predator of black plated chitin with glowing red veins, a long split jaw lined "
           "with teeth and bony spines along its back", "a dark hive cavern of glowing red pools and organic towers")
ch.final_look = "a colossal black chitin beast with red light pouring from its cracked plates and half-grown bone wings"
ch.star_motif = "a fanged split jaw around a red glowing core"
ch.relic_look = "a pulsing red organ gland in a cracked black chitin cup"

# =====================================================================================================================
# 12. Xyra, the Spore Queen: Spores build up on enemies and bloom at three.
# =====================================================================================================================
SPORE = lambda t, n=1: stacks(t, SPORES, n, count_as="spores_spread")


def SPORE_N(t, n):
    """Give n Spores; each Spore counts toward Xyra's level-up (count_as counts one per unit reached)."""
    one = SPORE(t, n)
    return one if n == 1 else op("sequence", effects=[one, ctr("spores_spread", n - 1)])


ch = B.champion("xyra", "Xyra", "The Spore Queen", VW, "the fungal jungle-worlds of the Abyssal Brood",
                "Xyra does not fight. She plants. A drift of her spores settles on an army and for a while nothing "
                "happens - and then everything blooms at once. Her elegant shape of teal and violet growths moves "
                "through the cloud untouched; it is, after all, her garden.",
                "control", ["removal", "death"], "intermediate", ["removal", "lockdown", "death"], BROOD, "skull")
B.form("xyra", "Xyra", 3, 3, 4, [],
       "Round Start: Give the strongest and weakest enemy 1 Spores each. Level up: Spread 6 Spores.",
       [rs(SPORE("strongest_enemy"), SPORE("weakest_enemy"), cond=HAS_ENEMY)],
       "an elegant tall alien queen made of smooth teal and violet fungal growths, a crown of soft glowing spore "
       "caps on her head, a long trailing gown of living moss, a drifting cloud of glowing spores around her hands",
       level_up=lu("spores_spread", 6, "xyra_2"))
B.form("xyra_2", "Xyra, Bloom Mother", 3, 3, 5, [],
       "Round Start: Give every enemy 1 Spores. Level up: Spread 20 Spores.",
       [rs(SPORE("all_enemies"), cond=HAS_ENEMY)],
       "the teal and violet fungal queen with arms spread wide as great blooms open around her and release a glowing "
       "spore cloud over a battlefield",
       level_up=lu("spores_spread", 20, "xyra_3"))
B.form("xyra_3", "Xyra, Extinction Bloom", 3, 4, 6, ["spellshield"],
       "Round Start: Give every enemy 1 Spores. When an enemy dies, give every enemy 1 Spores.",
       [rs(SPORE("all_enemies"), cond=HAS_ENEMY), ab("enemy_dies", SPORE("all_enemies"), cond=HAS_ENEMY)],
       "the fungal queen floating above an entire valley turned into a glowing teal and violet bloom, spore clouds "
       "rolling over ruined war machines")
B.spell("spore_cloud", "Spore Cloud", 2, "burst", "Give an enemy and its neighbours 1 Spores.",
        [SPORE("chosen"), SPORE("chosen_neighbours")], "common",
        "a puff of glowing teal spores drifting over a line of soldiers", target="enemy_unit")
B.unit("spore_carrier", "Spore Carrier", 2, 3, 2, [], "When I die: Give every enemy 1 Spores.",
       [ab("on_death", SPORE("all_enemies"))], "common",
       "a small bloated fungal creature waddling forward, glowing sacs on its back")
B.unit("fungal_sentinel", "Fungal Sentinel", 3, 3, 5, [], "Round End: Give the strongest enemy 1 Spores.",
       [re_(SPORE("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a tall pillar-like fungal guardian with violet caps and glowing gills")
B.spell("rot_bloom", "Rot Bloom", 3, "fast", "Deal 3 to each enemy with Spores.",
        [dmg("all_enemies", 3, with_keyword=SPORES)], "common",
        "violet fungal blooms bursting open on enemy armour in a ring of glowing dust")
B.landmark("mycelium_grove", "Mycelium Grove", 3, "Round Start: Give a random enemy 2 Spores.",
           [rs(SPORE_N("random_enemy", 2), cond=HAS_ENEMY)], "rare",
           "a vast glowing grove of teal mushrooms with threads of light running through the soil")
B.unit("creeping_mold", "Creeping Mold", 1, 2, 3, [], "When summoned: Give the strongest enemy 1 Spores.",
       [ab("on_summon", SPORE("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a creeping mat of violet mold with tiny glowing eyes spreading across stone")
B.unit("spore_hive", "Spore Hive", 6, 6, 8, [], "Round Start: Give every enemy 1 Spores and heal your allies 1.",
       [rs(SPORE("all_enemies"), heal("all_allies", 1), cond=HAS_ENEMY)], "epic",
       "a towering walking fungal hive with dozens of glowing spore chimneys venting into the sky")
B.champion_spell("extinction_bloom", "Extinction Bloom", 4, "slow",
                 "Give every enemy 2 Spores, then deal 1 to each enemy with Spores.",
                 [SPORE_N("all_enemies", 2), dmg("all_enemies", 1, with_keyword=SPORES)],
                 "an elegant fungal queen raising both arms as the whole sky turns teal with spores")
# support (8)
B.unit("puffball_mite", "Puffball Mite", 1, 2, 1, [], "When I die: Give a random enemy 2 Spores.",
       [ab("on_death", SPORE_N("random_enemy", 2))], "common",
       "a round puffball creature on tiny legs, about to burst", support=True)
B.unit("spore_lancer", "Spore Lancer", 2, 2, 3, [], "When I attack: Give the weakest enemy 1 Spores.",
       [ab("on_attack", SPORE("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a slender fungal warrior with a long spore-tipped lance", support=True)
B.unit("bloom_tender", "Bloom Tender", 3, 2, 4, [], "When an enemy with Spores dies, draw 1.",
       [ab("enemy_dies", draw(1), cond=cond("event_unit_has_keyword", keyword=SPORES))], "rare",
       "a hunched fungal gardener tending a glowing patch of violet blooms", support=True)
B.spell("toxic_drift", "Toxic Drift", 4, "slow", "Give every enemy 2 Spores.", [SPORE_N("all_enemies", 2)], "rare",
        "a low teal fog of spores rolling over an enemy trench", support=True)
B.spell("rotting_gas", "Rotting Gas", 1, "burst", "Give an enemy 1 Spores and -1|-0 this round.",
        [SPORE("chosen"), temp("chosen", -1, 0)], "common",
        "a violet gas cloud seeping through the joints of armour", target="enemy_unit", support=True)
B.unit("fungal_behemoth", "Fungal Behemoth", 5, 4, 7, [], "When summoned: Give every enemy 1 Spores.",
       [ab("on_summon", SPORE("all_enemies"))], "rare",
       "a massive lumbering fungal beast with a forest of glowing caps on its back", support=True)
B.spell("cordyceps_bloom", "Cordyceps Bloom", 2, "fast", "Double an enemy's Spores.",
        [stacks("chosen", SPORES, {"stacks": SPORES, "of": "chosen"})], "common",
        "thin glowing fungal stalks sprouting from an enemy's armour", target="enemy_unit", support=True)
B.unit("spore_burrower", "Spore Burrower", 4, 3, 4, ["elusive"], "Round End: Give a random enemy 1 Spores.",
       [re_(SPORE("random_enemy"), cond=HAS_ENEMY)], "common",
       "a worm-like fungal creature tunnelling up under the enemy's feet", support=True)
ch.deck = {X + "xyra": 2, X + "extinction_bloom": 2, X + "spore_hive": 2, X + "spore_cloud": 2,
           X + "spore_carrier": 2, X + "fungal_sentinel": 2, X + "rot_bloom": 2, X + "creeping_mold": 2,
           X + "puffball_mite": 2, X + "rotting_gas": 2}
ch.reward_cards = [X + "mycelium_grove", X + "toxic_drift", X + "fungal_behemoth"]
ch.stars = {
    1: S("Fruiting Body", "Game Start: Add 3 Spores toward my level-up. When an ally dies, give a random enemy 1 Spores.",
         gs(ctr("spores_spread", 3)), ab("ally_dies", SPORE("random_enemy"), cond=HAS_ENEMY)),
    2: S("Spore Pouch", "Game Start: Gain 1 mana gem and create a Spore Cloud in hand.",
         gs(gem(), create(X + "spore_cloud"))),
    3: S("Choking Haze", "Round End: Give the strongest enemy 2 Spores.",
         re_(SPORE_N("strongest_enemy", 2), cond=HAS_ENEMY)),
    4: S("Withering Air", "Round Start: Enemies with Spores are Vulnerable.",
         rs(grant("all_enemies", "vulnerable", "round", with_keyword=SPORES))),
    5: S("Sporecloud Escort", "When you summon an ally, give a random enemy 1 Spores.",
         ab("ally_summoned", SPORE("random_enemy"), cond=HAS_ENEMY)),
    6: S("Extinction Event", "Round Start: Give every enemy 2 Spores.", rs(SPORE_N("all_enemies", 2), cond=HAS_ENEMY)),
}
ch.sig = ("Crown of Glowing Caps", 0, 3, ["spellshield", "regeneration"])
ch.relic = ("Spore Censer", "When an enemy dies, give a random enemy 1 Spores.",
            [ab("enemy_dies", SPORE("random_enemy"), cond=HAS_ENEMY)])
ch.mark3 = ("Mark of the Spore Queen", "Nothing happens for a while. Then everything blooms.",
            "When an enemy with Spores dies, draw 1 (once a round).",
            [ab("enemy_dies", draw(1), cond=cond("event_unit_has_keyword", keyword=SPORES), per_round=1)])
ch.mark6 = ("Mark of the Garden", "It is, after all, her garden.",
            "When an ally attacks, give the weakest enemy 1 Spores.",
            [ab("ally_attacks", SPORE("weakest_enemy"), cond=HAS_ENEMY)])
ch.item = dict(slug="spore_sacs", name="Spore Sacs", rarity="rare", slots=["unit"],
               text="+0|+2. When I die: Give every enemy 1 Spores.", power=0, health=2,
               abilities=[ab("on_death", SPORE("all_enemies"))],
               look="a cluster of glowing teal spore sacs on a fungal stalk", arch="death")
ch.level_items = level_items(("creeping_mold", "Creeping Molds", VEST), ("spore_cloud", "Spore Clouds", INSIGHT),
                             ("spore_carrier", "Spore Carriers", WHET), ("rot_bloom", "Rot Blooms", THRIFT),
                             ("spore_hive", "Spore Hives", PULSE))
ch.story = [("Planting Season", "The soil of {adventure} is rich and quiet. Xyra means to change one of those.",
             "{adventure} is not quiet any more."),
            ("The Patient Bloom", "An Iron Covenant fortress in {adventure} has held out for a year. Xyra only needs "
                                  "a week.", "She took six days. The seventh she spent admiring it."),
            ("A Rival Garden", "Something else is growing in {adventure}, and it is not hers.",
             "It is hers now."),
            ("Extinction Bloom", "The whole of {adventure} lies under one sky. Xyra intends to fill it.",
             "The sky was teal for a month. Then everything grew back - hers.")]
ch.look = ("an elegant tall alien queen of smooth teal and violet fungal growths, a crown of glowing spore caps and a "
           "trailing gown of living moss", "a glowing fungal jungle under a violet sky")
ch.final_look = "an elegant fungal queen floating over a valley turned into one huge teal and violet bloom"
ch.star_motif = "a ring of glowing spore caps around a teal seed"
ch.relic_look = "a hanging censer of black wood puffing glowing teal spores"

# =====================================================================================================================
# 13. Gorvax, the Living Fortress: every hit cracks off a Carapace plate that comes alive as a Volatile Husk.
# =====================================================================================================================
HUSK = X + "volatile_husk"
ch = B.champion("gorvax", "Gorvax", "The Living Fortress", VW, "the siege-hives of the Abyssal Brood",
                "Gorvax is a walking siege wall the size of a hill. Its plated shell is thick enough to stop a "
                "cannon, and every plate that cracks off doesn't fall: it scuttles away on legs of its own, swollen "
                "with acid, looking for something to burst against.",
                "midrange", ["defence", "swarm"], "beginner", ["bulwark", "swarm", "death"], BROOD, "horns")
B.form("gorvax", "Gorvax", 5, 4, 7, ["tough", CARAPACE],
       "Round Start: I gain 1 Carapace. Level up: Shed 3 Carapace.",
       [rs(stacks("self", CARAPACE, 1))],
       "a gigantic armoured alien beast like a walking fortress, a domed shell of thick grey-green plates with "
       "ridges and spikes, glowing amber cracks between the plates, small legs scuttling under its bulk",
       level_up=lu("carapace_shed", 3, "gorvax_2"))
B.cards[-1]["stacks"] = {CARAPACE: 3}
B.form("gorvax_2", "Gorvax, Shellbreaker", 5, 4, 8, ["tough", CARAPACE],
       "Round Start: I gain 2 Carapace. Level up: Shed 10 Carapace.",
       [rs(stacks("self", CARAPACE, 2))],
       "the fortress beast pushing through a barricade, plates cracking off it and scuttling away on their own legs, "
       "glowing amber acid in the cracks",
       level_up=lu("carapace_shed", 10, "gorvax_3"))
B.cards[-1]["stacks"] = {CARAPACE: 4}
B.form("gorvax_3", "Gorvax, Carapace Cataclysm", 5, 6, 10, ["tough", "challenger", CARAPACE],
       "Round Start: I gain 2 Carapace. When a Husk dies, I gain 1 Carapace.",
       [rs(stacks("self", CARAPACE, 2)), ab("ally_dies", stacks("self", CARAPACE, 1), cond=sub_is("husk"))],
       "the colossal shelled beast in the middle of a storm of bursting acid husks, a ring of amber explosions "
       "around it on a ruined battlefield")
B.cards[-1]["stacks"] = {CARAPACE: 5}
B.unit("volatile_husk", "Volatile Husk", 1, 2, 1, ["ephemeral"],
       "When I die: Deal 2 to the strongest enemy and 1 to the enemy Nexus.",
       [ab("on_death", dmg("strongest_enemy", 2), cond=HAS_ENEMY), ab("on_death", dmg("enemy_nexus", 1))], "common",
       "a cracked-off shell plate scuttling on spindly legs, swollen with glowing amber acid", subtypes=["husk"],
       token=True)
B.spell("harden_shell", "Harden Shell", 1, "burst", "Give an ally 2 Carapace.", [stacks("chosen", CARAPACE, 2)],
        "common", "grey-green shell plates growing thick and layered over a creature's back", target="ally_unit")
B.unit("chitin_guard", "Chitin Guard", 2, 2, 4, [CARAPACE], "", [], "common",
       "a squat shelled brood guard with plates overlapping like a pine cone")
B.cards[-1]["stacks"] = {CARAPACE: 2}
B.unit("shell_mother", "Shell Mother", 3, 3, 5, [], "Round Start: Give your champions 1 Carapace.",
       [rs(stacks("ally_champions", CARAPACE, 1))], "common",
       "a broad shelled mother creature with young plates growing on her back")
B.spell("molt", "Molt", 2, "fast", "An ally gets +2|+2 and sheds 1 Carapace into a Volatile Husk.",
        [perm("chosen", 2, 2), stacks("chosen", CARAPACE, -1), summon(HUSK)], "common",
        "a brood creature splitting its old shell and stepping out bigger", target="ally_unit")
B.landmark("molting_chamber", "Molting Chamber", 3,
           "Round Start: Summon a Volatile Husk. When one dies, your strongest ally gets 1 Carapace.",
           [rs(summon(HUSK)), ab("ally_dies", stacks("strongest_ally", CARAPACE, 1), cond=sub_is("husk"))], "rare",
           "a vaulted organic chamber littered with empty shells, amber light pulsing in the walls")
B.spell("husk_swarm", "Husk Swarm", 3, "slow", "Summon 2 Volatile Husks. Give your champions 1 Carapace.",
        [summon(HUSK, 2), stacks("ally_champions", CARAPACE, 1)], "rare",
        "a swarm of acid-swollen shell plates scuttling across the ground")
B.unit("siege_beast", "Brood Siege Beast", 6, 5, 10, ["tough", CARAPACE], "", [], "epic",
       "a mountain-sized shelled siege beast with a battering-ram head and amber glowing cracks")
B.cards[-1]["stacks"] = {CARAPACE: 3}
B.champion_spell("carapace_cataclysm", "Carapace Cataclysm", 3, "slow",
                 "An ally sheds all its Carapace. Summon a Volatile Husk for each.",
                 [op("spend_stacks", target="chosen", keyword=CARAPACE,
                     effects=[op("repeat", times={"spent": True}, effects=[summon(HUSK)])])],
                 "a giant shelled beast bursting its plates outward as dozens of acid husks scatter",
                 target="ally_unit")
# support (8)
B.unit("armoured_grub", "Armoured Grub", 1, 2, 3, [CARAPACE], "", [], "common",
       "a fat armoured grub curled into a ball of grey plates", support=True)
B.unit("acid_thrower", "Acid Thrower", 2, 2, 3, [], "When summoned: Summon a Volatile Husk.",
       [ab("on_summon", summon(HUSK))], "common",
       "a brood creature hurling a glowing amber acid sac like a grenade", support=True)
B.unit("husk_spawner", "Husk Spawner", 3, 2, 4, [], "Round End: Summon a Volatile Husk.",
       [re_(summon(HUSK))], "rare",
       "a swollen brood creature laying shell plates that crawl away", support=True)
B.spell("bone_plating", "Bone Plating", 2, "burst", "Give an ally 1 Carapace and +0|+3.",
        [stacks("chosen", CARAPACE, 1), perm("chosen", 0, 3)], "common",
        "white bone plates sliding over a creature's shoulders", target="ally_unit", support=True)
B.unit("living_wall", "Living Wall", 4, 2, 8, ["tough", CARAPACE], "", [], "common",
       "a wall of living shelled creatures locked together across a canyon", support=True)
B.cards[-1]["stacks"] = {CARAPACE: 2}
B.spell("detonate_husks", "Detonate", 2, "fast", "Kill your Husks. Draw 2.",
        [op("kill", target="all_allies", with_subtype="husk"), draw(2)], "common",
        "a line of acid husks bursting one after another in amber flashes", support=True)
B.unit("brood_juggernaut", "Brood Juggernaut", 5, 4, 7, [], "When summoned: Give your allies 1 Carapace.",
       [ab("on_summon", stacks("all_allies", CARAPACE, 1))], "rare",
       "a massive shelled juggernaut charging with its head lowered", support=True)
B.spell("acid_blood", "Acid Blood", 1, "burst", "Give an ally 1 Carapace and Tough this round.",
        [stacks("chosen", CARAPACE, 1), grant("chosen", "tough", "round")], "common",
        "glowing amber blood hissing on a cracked shell", target="ally_unit", support=True)
ch.deck = {X + "gorvax": 2, X + "carapace_cataclysm": 2, X + "siege_beast": 2, X + "harden_shell": 2,
           X + "chitin_guard": 2, X + "shell_mother": 2, X + "molt": 2, X + "armoured_grub": 2,
           X + "acid_thrower": 2, X + "acid_blood": 2}
ch.reward_cards = [X + "molting_chamber", X + "husk_swarm", X + "husk_spawner"]
ch.stars = {
    1: S("Thick Hide", "Game Start: Add 2 Carapace shed toward my level-up. Round End: Give your weakest ally 2 "
                       "Carapace.",
         gs(ctr("carapace_shed", 2)), re_(stacks("weakest_ally", CARAPACE, 2))),
    2: S("Shell Cache", "Game Start: Gain 1 mana gem and create a Harden Shell in hand.",
         gs(gem(), create(X + "harden_shell"))),
    3: S("Husk Brood", "Round End: Summon a Volatile Husk.", re_(summon(HUSK))),
    4: S("Shared Shell", "Round Start: Give every ally 1 Carapace.", rs(stacks("all_allies", CARAPACE, 1))),
    5: S("Acid Rush", "When you summon a Husk, grant it +2|+0.",
         ab("ally_summoned", perm("event_unit", 2, 0), cond=sub_is("husk"))),
    6: S("Cataclysm Brood", "When a Husk dies, deal 1 to every enemy.",
         ab("ally_dies", dmg("all_enemies", 1), cond=sub_is("husk"))),
}
ch.sig = ("Grey-Green Bulwark Plate", 0, 4, ["tough", "regeneration"])
ch.relic = ("Shed Shell Fragment", "Round Start: If you have no Husk, summon a Volatile Husk.",
            [rs(summon(HUSK), cond=no_sub("husk"))])
ch.mark3 = ("Mark of the Living Fortress", "Every plate that falls gets up again.",
            "When a Husk dies, draw 1 (once a round).",
            [ab("ally_dies", draw(1), cond=sub_is("husk"), per_round=1)])
ch.mark6 = ("Mark of the Siege Hive", "Walls do not usually walk. These do.",
            "When your champion blocks, give it 2 Carapace.",
            [ab("ally_blocks", stacks("event_unit", CARAPACE, 2), cond=CHAMP)])
ch.item = dict(slug="chitin_plate", name="Chitin Plate", rarity="rare", slots=["unit"],
               text="+0|+2. Round Start: I gain 1 Carapace.", power=0, health=2,
               abilities=[rs(stacks("self", CARAPACE, 1))],
               look="a thick grey-green chitin plate with amber cracks", arch="bulwark")
ch.level_items = level_items(("chitin_guard", "Chitin Guards", VEST), ("harden_shell", "Harden Shells", INSIGHT),
                             ("acid_thrower", "Acid Throwers", WHET), ("molt", "Molts", THRIFT),
                             ("siege_beast", "Brood Siege Beasts", PULSE))
ch.story = [("The Hill That Moved", "Scouts in {adventure} mapped a hill on Tuesday. On Wednesday it was gone.",
             "They found it on Thursday, sitting on their camp."),
            ("Siege Season", "The Covenant has built a wall across {adventure}. Gorvax has never met a wall it liked.",
             "It liked this one even less after it walked through it."),
            ("Moulting Ground", "Gorvax's shell has grown too heavy. It needs the warm sands of {adventure}.",
             "The new shell is lighter. The old one is still walking around {adventure}, bursting."),
            ("Carapace Cataclysm", "The Ascendancy's crystal citadel in {adventure} has never been breached.",
             "Gorvax shed every plate at its gate at once.")]
ch.look = ("a gigantic armoured alien beast like a walking fortress, a domed shell of grey-green plates with ridges "
           "and spikes and glowing amber cracks", "a sandy wasteland littered with shed shells under an amber sky")
ch.final_look = "a colossal shelled beast at the centre of a storm of bursting amber acid husks"
ch.star_motif = "a domed shell plate with amber cracks"
ch.relic_look = "a broken grey-green shell fragment with amber acid glowing in its cracks"

# =====================================================================================================================
# 14. Nethryx, the Hive Mind: borrows enemy minds every round; the ones that die stay as Neural Specialists.
# =====================================================================================================================
SPEC = X + "neural_specialist"
ASSIM = lambda t, **kw: op("steal_unit", target=t, until="round_end", mark=ASSIMILATED, **kw)
ch = B.champion("nethryx", "Nethryx", "The Hive Mind", VW, "the thinking deep of the Abyssal Brood",
                "Nethryx is the Brood's mind - a pale, many-eyed presence wrapped in floating neural tendrils that "
                "speaks to every creature of the swarm at once. It can speak to enemies too. For a little while, they "
                "listen. Some of them never stop.",
                "tempo", ["removal", "swarm"], "expert", ["thievery", "swarm", "lockdown"], BROOD, "eye")
B.form("nethryx", "Nethryx", 4, 2, 5, [],
       "When summoned and Round Start: Assimilate the weakest enemy follower this round. Level up: Assimilate 3.",
       [ab("on_summon", ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER),
        rs(ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER)],
       "a pale floating alien with a smooth elongated head of many small glowing violet eyes, a cloak of drifting "
       "neural tendrils glowing at the tips, thin hands raised as threads of light reach outward",
       level_up=lu("units_stolen", 3, "nethryx_2"))
B.form("nethryx_2", "Nethryx, Overmind", 4, 3, 6, [],
       "Round Start: Assimilate the weakest enemy follower and one with 3 or less Power this round. Level up: "
       "Assimilate 8.",
       [ab("on_summon", ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER),
        rs(ASSIM("weakest_enemy_follower"), ASSIM("random_enemy_follower", max_power=3), cond=HAS_FOLLOWER)],
       "the pale many-eyed alien hovering higher, a web of glowing tendrils linking it to the heads of enemy "
       "soldiers who stand still with violet eyes",
       level_up=lu("units_stolen", 8, "nethryx_3"))
B.form("nethryx_3", "Nethryx, the Endless Mind", 4, 4, 7, ["spellshield"],
       "Round Start: Take the weakest enemy follower for good, and Assimilate one with 3 or less Power this round.",
       [rs(op("steal_unit", target="weakest_enemy_follower"),
           ASSIM("random_enemy_follower", max_power=3), cond=HAS_FOLLOWER)],
       "a vast pale mind floating above a battlefield, an enormous web of violet neural tendrils connecting it to "
       "an army that now fights for it")
B.unit("neural_specialist", "Neural Specialist", 2, 2, 2, [],
       "When summoned: I get Quick Attack, Tough or Elusive at random.",
       [ab("on_summon", op("choose_random", options=[[grant("self", k)] for k in ["quick_attack", "tough",
                                                                                  "elusive"]]))],
       "common", "a soldier reshaped by the Brood, pale chitin over armour, violet glowing tendrils at the neck",
       subtypes=["thrall"], token=True)
B.spell("mind_tendril", "Mind Tendril", 1, "fast", "Assimilate an enemy with 2 or less Power this round.",
        [ASSIM("chosen", max_power=2)], "common",
        "a violet neural tendril wrapping around a soldier's helmet", target="enemy_unit")
B.unit("synapse_drone", "Synapse Drone", 2, 2, 3, [], "When you take a unit: Grant it +1|+0.",
       [ab("you_steal", perm("event_unit", 1, 0))], "common",
       "a floating pale drone of brain-like folds trailing glowing threads")
B.unit("neural_overseer", "Neural Overseer", 3, 3, 3, [],
       "When summoned: Assimilate the weakest enemy follower this round.",
       [ab("on_summon", ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER)], "common",
       "a tall many-eyed brood overseer with tendrils draped over its shoulders like a mantle")
B.spell("sever", "Sever", 2, "fast", "Kill an ally. Summon 2 Neural Specialists.",
        [op("kill", target="chosen"), summon(SPEC, 2)], "common",
        "a glowing neural thread snapping as two reshaped soldiers rise", target="ally_unit")
B.landmark("hive_node", "Hive Node", 3, "Round Start: Assimilate the weakest enemy follower this round.",
           [rs(ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER)], "rare",
           "a pulsing violet brain-like node rooted in the ground, tendrils reaching outward")
B.spell("hive_chorus", "Hive Chorus", 3, "slow", "Summon 2 Neural Specialists.", [summon(SPEC, 2)], "rare",
        "two reshaped soldiers rising from a violet glow, moving as one")
B.unit("neural_leviathan", "Neural Leviathan", 7, 6, 8, [], "When summoned: Summon 2 Neural Specialists.",
       [ab("on_summon", summon(SPEC, 2))], "epic",
       "a giant floating brain-like creature with a forest of violet tendrils hanging beneath it")
B.champion_spell("hive_convergence", "Hive Convergence", 4, "slow",
                 "Assimilate every enemy with 3 or less Power this round.",
                 [ASSIM("all_enemies", max_power=3)],
                 "a pale many-eyed alien raising its hands as every small enemy turns towards it with violet eyes")
# support (8)
B.unit("psionic_grub", "Psionic Grub", 1, 1, 3, [], "When summoned: Give the strongest enemy -1|-0 this round.",
       [ab("on_summon", temp("strongest_enemy", -1, 0), cond=HAS_ENEMY)], "common",
       "a small pale grub with a single glowing violet eye", support=True)
B.unit("thrall_herder", "Thrall Herder", 3, 2, 4, [], "When you take a unit, draw 1 (once a round).",
       [ab("you_steal", draw(1), per_round=1)], "rare",
       "a hunched brood herder leading a line of reshaped soldiers on violet threads", support=True)
B.unit("cerebral_leech", "Cerebral Leech", 3, 3, 2, [], "When I strike: Assimilate the weakest enemy follower this "
                                                         "round.",
       [ab("on_strike", ASSIM("weakest_enemy_follower"), cond=HAS_FOLLOWER)], "common",
       "a long pale leech-like creature latched to an armoured helmet", support=True)
B.spell("mind_spike", "Mind Spike", 3, "fast", "Deal 2 to an enemy. Summon a Neural Specialist.",
        [dmg("chosen", 2), summon(SPEC)], "common",
        "a spike of violet light driving into a soldier's mind", target="enemy_unit", support=True)
B.spell("hive_pulse", "Hive Pulse", 2, "burst", "Grant your Neural Specialists +1|+1.",
        [perm("all_allies", 1, 1, with_subtype="thrall")], "common",
        "a pulse of violet light running down a web of tendrils", support=True)
B.unit("psi_brute", "Psi Brute", 4, 4, 4, [], "When summoned: Summon a Neural Specialist.",
       [ab("on_summon", summon(SPEC))], "common",
       "a hulking brood brute with a swollen glowing skull", support=True)
B.spell("collective_will", "Collective Will", 4, "slow", "Assimilate an enemy follower this round. Grant it +2|+2.",
        [ASSIM("chosen"), perm("chosen", 2, 2)], "rare",
        "an enemy giant turning slowly round as violet threads tighten on its head", target="enemy_unit",
        support=True)
B.unit("hive_sentinel", "Hive Sentinel", 5, 3, 6, ["tough"], "Round Start: Grant your Neural Specialists Tough "
                                                              "this round.",
       [rs(grant("all_allies", "tough", "round", with_subtype="thrall"))], "common",
       "a tall pale sentinel standing guard over a group of reshaped soldiers", support=True)
ch.deck = {X + "nethryx": 2, X + "hive_convergence": 2, X + "neural_leviathan": 2, X + "mind_tendril": 2,
           X + "synapse_drone": 2, X + "neural_overseer": 2, X + "sever": 2, X + "psionic_grub": 2,
           X + "psi_brute": 2, X + "mind_spike": 2}
ch.reward_cards = [X + "hive_node", X + "hive_chorus", X + "collective_will"]
ch.stars = {
    1: S("Seed Thought", "Game Start: Add 1 Assimilation toward my level-up. When you take a unit, grant it +1|+1.",
         gs(ctr("units_stolen", 1)), ab("you_steal", perm("event_unit", 1, 1))),
    2: S("Neural Cache", "Game Start: Gain 1 mana gem and create a Mind Tendril in hand.",
         gs(gem(), create(X + "mind_tendril"))),
    3: S("Shared Will", "When you take a unit, grant your other allies +1|+0 this round.",
         ab("you_steal", temp("other_allies", 1, 0))),
    4: S("Borrowed Fury", "When you take a unit, it gets Quick Attack and Challenger this round.",
         ab("you_steal", grant("event_unit", "quick_attack", "round"), grant("event_unit", "challenger", "round"))),
    5: S("Hive Escort", "When you summon a champion, summon a Neural Specialist.",
         ab("ally_summoned", summon(SPEC), cond=CHAMP)),
    6: S("One Mind", "Round Start: Assimilate every enemy with 2 or less Power this round.",
         rs(ASSIM("all_enemies", max_power=2), cond=HAS_ENEMY)),
}
ch.sig = ("Violet Neural Crown", 1, 2, ["spellshield"])
ch.relic = ("Synaptic Lattice", "When an Assimilated ally dies, summon a Neural Specialist.",
            [ab("ally_dies", summon(SPEC), cond=cond("event_unit_has_keyword", keyword=ASSIMILATED))])
ch.mark3 = ("Mark of the Thinking Deep", "For a little while, they listen.",
            "When an Assimilated ally dies, draw 1 (once a round).",
            [ab("ally_dies", draw(1), cond=cond("event_unit_has_keyword", keyword=ASSIMILATED), per_round=1)])
ch.mark6 = ("Mark of the Endless Mind", "Some of them never stop listening.",
            "When your champion attacks, Assimilate the weakest enemy follower this round.",
            [ab("ally_attacks", ASSIM("weakest_enemy_follower"), cond=[CHAMP, HAS_FOLLOWER])])
ch.item = dict(slug="neural_spike", name="Neural Spike", rarity="rare", slots=["unit"],
               text="+1|+0. When I kill a unit: Summon a Neural Specialist.", power=1, health=0,
               abilities=[ab("on_kill", summon(SPEC))],
               look="a pale bone spike with violet glowing nerve threads wrapped round it", arch="swarm")
ch.level_items = level_items(("psionic_grub", "Psionic Grubs", VEST), ("mind_tendril", "Mind Tendrils", INSIGHT),
                             ("synapse_drone", "Synapse Drones", WHET), ("mind_spike", "Mind Spikes", THRIFT),
                             ("neural_leviathan", "Neural Leviathans", PULSE))
ch.story = [("A Quiet Word", "A Covenant squad in {adventure} has stopped answering its radio. It is listening to "
                             "something else.", "The squad answers Nethryx now."),
            ("The Thinking Deep", "The Brood's oldest minds sleep under {adventure}. Nethryx goes down to hear them.",
             "It came back knowing a hundred new voices."),
            ("Two Voices", "An Ascendant oracle in {adventure} can hear Nethryx too, and is talking back.",
             "The oracle is very quiet now."),
            ("The Endless Mind", "Every army in {adventure} has its own commander. Nethryx would like to be all of "
                                 "them.", "For one long afternoon, it was.")]
ch.look = ("a pale floating alien with a smooth elongated head of many small glowing violet eyes and a cloak of "
           "drifting neural tendrils", "a dark deep cavern lit by violet glowing nerve webs")
ch.final_look = "a vast pale mind floating above a battlefield, a web of violet tendrils linking it to a whole army"
ch.star_motif = "a many-eyed pale head inside a web of violet threads"
ch.relic_look = "a lattice of pale bone threads with violet sparks running along it"

# =====================================================================================================================
# 15. Sythrix, Adaptive Perfection: the enemy's own play picks its next shape (three Trials), all end in perfection.
# =====================================================================================================================
REACT = [REACTIVE]
ADAPT = ctr("adaptations")


def path(pid, name, counter, n, into, text):
    return {"id": pid, "name": name, "counter": counter, "at_least": n, "into": X + into, "text": text}


SEEN_SPELL = ab("enemy_plays", ctr("sythrix_null"), ADAPT, cond=spell_type())
SEEN_UNIT = ab("enemy_plays", ctr("sythrix_hunter"), ADAPT, cond=unit_type())
SEEN_HIT = ab("on_struck", ctr("sythrix_spine"), ADAPT)
ch = B.champion("sythrix", "Sythrix", "Adaptive Perfection", VW, "the evolution pits of the Abyssal Brood",
                "Sythrix is what the Brood spent ten thousand years trying to make: a creature that becomes the "
                "answer to whatever it faces. Its sleek silver-black body ripples and re-forms mid-fight - spines for "
                "a brawler, a null-shell for a spellcaster, claws for a hunter - and every shape it takes, it keeps.",
                "midrange", ["growth", "defence"], "expert", ["empower", "bulwark", "assault"], BROOD, "helix")
B.form("sythrix", "Sythrix", 4, 4, 5, [REACTIVE],
       "Level up: The enemy casts 2 spells, strikes me twice, or plays 2 units. Each grows a different me.",
       [SEEN_SPELL, SEEN_UNIT, SEEN_HIT],
       "a lithe six-legged alien shaped like a mantis crossed with a cuttlefish, smooth skin rippling through "
       "pearl, teal and gold like a chameleon, a flat wide head ringed by six glowing turquoise eyes, short "
       "tentacles under its jaw, standing poised",
       level_paths=[path("null", "Nullform", "sythrix_null", 2, "sythrix_null", "The enemy casts 2 spells."),
                    path("spine", "Spineform", "sythrix_spine", 2, "sythrix_spine", "Enemies strike me twice."),
                    path("hunter", "Hunterform", "sythrix_hunter", 2, "sythrix_hunter",
                         "The enemy plays 2 units.")])
B.form("sythrix_null", "Sythrix, Nullform", 4, 5, 5, [REACTIVE, "spellshield"],
       "Round Start: Grant me SpellShield. When the enemy casts a spell, I get +1|+1. Level up: 6 adaptations.",
       [rs(grant("self", "spellshield")), ab("enemy_plays", perm("self", 1, 1), ADAPT, cond=spell_type()),
        SEEN_UNIT, SEEN_HIT],
       "the pearl-and-teal six-legged mantis-cuttlefish alien wrapped in a smooth glassy shell that bends light "
       "around it, its six turquoise eyes fixed on a crackling spell",
       level_up=lu("adaptations", 6, "sythrix_3"))
B.form("sythrix_spine", "Sythrix, Spineform", 4, 5, 6, [REACTIVE, "tough"],
       "When I'm struck: Deal 2 to the striker and I get +0|+1. Level up: 6 adaptations.",
       [ab("on_struck", dmg("event_unit", 2), perm("self", 0, 1), ADAPT), SEEN_SPELL, SEEN_UNIT],
       "the pearl-and-teal six-legged mantis-cuttlefish alien bristling with long golden spines like a sea "
       "urchin, braced low, six turquoise eyes glowing",
       level_up=lu("adaptations", 6, "sythrix_3"))
B.form("sythrix_hunter", "Sythrix, Hunterform", 4, 6, 4, [REACTIVE, "quick_attack"],
       "When the enemy plays a unit, I get +1|+0. Level up: 6 adaptations.",
       [ab("enemy_plays", perm("self", 1, 0), ADAPT, cond=unit_type()), SEEN_SPELL, SEEN_HIT],
       "the pearl-and-teal six-legged mantis-cuttlefish alien stretched lean with two curved forelimbs raised, "
       "mid-pounce, six turquoise eyes glowing",
       level_up=lu("adaptations", 6, "sythrix_3"))
B.form("sythrix_3", "Sythrix, Perfect Adaptation", 4, 7, 7, [REACTIVE, "spellshield", "tough", "quick_attack"],
       "Round Start: Grant me SpellShield. When I'm struck: Deal 3 to the striker. When the enemy plays a card: +1|+1.",
       [rs(grant("self", "spellshield")), ab("on_struck", dmg("event_unit", 3)),
        ab("enemy_plays", perm("self", 1, 1))],
       "a flawless pearl-and-gold six-legged mantis-cuttlefish alien with golden spines, a glassy shell and "
       "curved forelimbs all at once, "
       "standing calm in a ring of defeated enemies")
B.unit("adaptive_spawn", "Adaptive Spawn", 1, 2, 2, [REACTIVE], "", [], "common",
       "a small silver-black blob creature with shifting limbs")
B.spell("mimic_shell", "Mimic Shell", 2, "burst", "Grant an ally SpellShield this round. Draw 1.",
        [grant("chosen", "spellshield", "round"), draw(1)], "common",
        "a glassy shell forming in an instant over a silver-black creature", target="ally_unit")
B.unit("spined_hunter", "Spined Hunter", 3, 3, 4, [REACTIVE], "When I'm struck: Deal 1 to the striker.",
       [ab("on_struck", dmg("event_unit", 1))], "common",
       "a lean silver-black hunter covered in short iridescent spines")
B.spell("evolution_burst", "Evolution Burst", 3, "slow", "Grant an ally +2|+2 and Reactive.",
        [perm("chosen", 2, 2), grant("chosen", REACTIVE)], "common",
        "a creature's body rippling and swelling with new silver-black muscle", target="ally_unit")
B.unit("chameleon_stalker", "Chameleon Stalker", 2, 3, 2, [REACTIVE, "elusive"], "", [], "common",
       "a silver-black stalker blending into a rock wall, only its outline visible")
B.landmark("genetic_archive", "Genetic Archive", 2,
           "Round Start: Your weakest ally gets Reactive. When an ally survives damage, it gets +1|+1.",
           [rs(grant("weakest_ally", REACTIVE)), ab("ally_survives_damage", perm("event_unit", 1, 1))], "rare",
           "a cavern of glowing glassy pods each holding a different silver-black creature")
B.spell("counter_evolve", "Counter-Evolve", 2, "fast", "Grant an ally +2|+0, Tough and Reactive this round.",
        [temp("chosen", 2, 0), grant("chosen", "tough", "round"), grant("chosen", REACTIVE, "round")], "common",
        "a creature's skin hardening into iridescent scales as a blade strikes it", target="ally_unit")
B.unit("apex_adaptoid", "Apex Adaptoid", 6, 6, 7, [REACTIVE, "spellshield"], "", [], "epic",
       "a towering silver-black organism with iridescent spines and a glassy crest")
B.champion_spell("perfect_adaptation", "Perfect Adaptation", 4, "fast",
                 "Grant an ally SpellShield, Tough and Quick Attack this round. Add 2 adaptations.",
                 [grant("chosen", "spellshield", "round"), grant("chosen", "tough", "round"),
                  grant("chosen", "quick_attack", "round"), ctr("adaptations", 2)],
                 "a sleek silver-black organism shifting into three shapes at once in a burst of iridescent light",
                 target="ally_unit")
# support (8)
B.unit("larval_mimic", "Larval Mimic", 1, 1, 2, [REACTIVE], "When summoned: Grant your champions +1|+0.",
       [ab("on_summon", perm("ally_champions", 1, 0))], "common",
       "a tiny silver-black larva copying the shape of a bigger creature", support=True)
B.unit("shellback_grazer", "Shellback Grazer", 2, 1, 5, [REACTIVE], "", [], "common",
       "a slow silver-black grazer with a thick iridescent shell", support=True)
B.unit("stinger_swarm", "Stinger Swarm", 3, 3, 2, ["quick_attack"], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a cloud of small silver-black flying stingers", support=True)
B.spell("hardening_pulse", "Hardening Pulse", 1, "burst", "Grant an ally +1|+3 this round.",
        [temp("chosen", 1, 3)], "common", "a ripple of hardening scales spreading across a creature's skin",
        target="ally_unit", support=True)
B.spell("null_membrane", "Null Membrane", 2, "fast", "Grant an ally SpellShield and +1|+1 this round.",
        [grant("chosen", "spellshield", "round"), temp("chosen", 1, 1)], "common",
        "a thin glassy membrane bending a spell around a creature", target="ally_unit", support=True)
B.unit("ambush_predator", "Ambush Predator", 4, 4, 3, [REACTIVE, "elusive"], "", [], "common",
       "a silver-black predator dropping from a cavern ceiling", support=True)
B.spell("adaptive_swarm", "Adaptive Swarm", 3, "slow", "Grant your allies Reactive and +0|+1.",
        [grant("all_allies", REACTIVE), perm("all_allies", 0, 1)], "rare",
        "a whole swarm of creatures rippling into iridescent armour at once", support=True)
B.unit("perfected_drone", "Perfected Drone", 5, 5, 5, [REACTIVE], "When summoned: Grant an ally Reactive.",
       [ab("on_summon", grant("weakest_ally", REACTIVE))], "rare",
       "a flawless silver-black drone creature hovering on iridescent wings", support=True)
ch.deck = {X + "sythrix": 2, X + "perfect_adaptation": 2, X + "apex_adaptoid": 2, X + "adaptive_spawn": 2,
           X + "mimic_shell": 2, X + "spined_hunter": 2, X + "chameleon_stalker": 2, X + "counter_evolve": 2,
           X + "larval_mimic": 2, X + "ambush_predator": 2}
ch.reward_cards = [X + "genetic_archive", X + "evolution_burst", X + "adaptive_swarm", X + "hardening_pulse"]
ch.stars = {
    1: S("Primal Instinct", "Game Start: Add 1 toward each of my Trials. When the enemy plays a unit, grant your "
                            "champions +1|+0.",
         gs(ctr("sythrix_null", 1), ctr("sythrix_spine", 1), ctr("sythrix_hunter", 1)),
         ab("enemy_plays", perm("ally_champions", 1, 0), cond=unit_type())),
    2: S("Mimic Gland", "Game Start: Gain 1 mana gem and create a Mimic Shell in hand.",
         gs(gem(), create(X + "mimic_shell"))),
    3: S("Thorned Hide", "Round Start: Your strongest ally gets Reactive, and SpellShield this round.",
         rs(grant("strongest_ally", REACTIVE), grant("strongest_ally", "spellshield", "round"))),
    4: S("Adaptive Brood", "Round Start: Grant your allies Reactive.", rs(grant("all_allies", REACTIVE))),
    5: S("Hardened by Pain", "When an ally survives damage, grant your champions +1|+1.",
         ab("ally_survives_damage", perm("ally_champions", 1, 1))),
    6: S("Perfect Organism", "Round Start: Grant your champions SpellShield, Tough and Quick Attack this round.",
         rs(grant("ally_champions", "spellshield", "round"), grant("ally_champions", "tough", "round"),
            grant("ally_champions", "quick_attack", "round"))),
}
ch.sig = ("Iridescent Gene Spine", 1, 1, ["tough", "spellshield"])
ch.relic = ("Adaptive Core", "When the enemy casts a spell, grant your champions +1|+1.",
            [ab("enemy_plays", perm("ally_champions", 1, 1), cond=spell_type())])
ch.mark3 = ("Mark of Adaptation", "It becomes the answer to whatever it faces.",
            "When the enemy plays a unit, draw 1 (once a round).",
            [ab("enemy_plays", draw(1), cond=unit_type(), per_round=1)])
ch.mark6 = ("Mark of Perfection", "Every shape it takes, it keeps.",
            "When the enemy casts a spell, your champions get +2|+0 this round.",
            [ab("enemy_plays", temp("ally_champions", 2, 0), cond=spell_type())])
ch.item = dict(slug="mutagen_gland", name="Mutagen Gland", rarity="rare", slots=["unit"],
               text="+1|+1 and Reactive.", power=1, health=1, keywords=[REACTIVE],
               look="a glowing iridescent gland pulsing inside a silver-black membrane", arch="empower")
ch.level_items = level_items(("adaptive_spawn", "Adaptive Spawns", VEST), ("mimic_shell", "Mimic Shells", INSIGHT),
                             ("spined_hunter", "Spined Hunters", WHET), ("counter_evolve", "Counter-Evolves", THRIFT),
                             ("apex_adaptoid", "Apex Adaptoids", PULSE))
ch.story = [("The Pit", "Sythrix was born in the evolution pits of {adventure}. Every other creature there was its "
                        "teacher.", "Sythrix climbed out alone. It had learned everything."),
            ("A Spellcaster's Answer", "Ascendant mages in {adventure} burn every Brood creature they see.",
             "Sythrix grew a shell their fire slid off."),
            ("A Brawler's Answer", "The Covenant's heaviest armour holds the pass in {adventure}.",
             "Every punch it threw drove a spine into its own hand."),
            ("Perfect Adaptation", "In {adventure} wait the three armies Sythrix has not yet answered.",
             "It answered all three at once.")]
ch.look = ("a lithe six-legged alien shaped like a mantis crossed with a cuttlefish, smooth skin rippling through "
           "pearl, teal and gold, a flat wide head ringed by six glowing turquoise eyes", "a deep evolution pit lit by iridescent glowing pools")
ch.final_look = "a flawless pearl-and-gold six-legged alien with spines, a glassy shell and curved forelimbs"
ch.star_motif = "a silver-black double helix with iridescent spines"
ch.relic_look = "a glassy iridescent organ core with a silver-black helix inside"
