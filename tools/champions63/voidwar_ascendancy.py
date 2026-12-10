"""The Void War, faction 2: the Astral Ascendancy (own pack `voidwar`, 2026-12-10, Thomas). An ancient alien people
of consciousness, crystal engineering, dimensional science and starlight. Five wholly original six-star champions:

    Aethurion, the Solar Ascendant  Sunblades   six orbiting blades; each round he flies them in a Formation you pick
    Vael'Kor, the Riftwalker        Rifts       opens Rifts; Riftstep attackers strike a far-off enemy through them
    Seralyth, the Crystal Oracle    Prisms      grows Prisms that answer every spell; Refract spells split sideways
    Mal'Zareth, the Broken Hierarch Wards       breaks his own Wards for power, and ends with none at all
    Chron'Vel, the Eternal Mind     Recorded    records every attack and plays it back at the next Round Start
"""
from champions63.core import (S, ab, op, when, cond, cmp, C, N, perm, temp, grant, dmg, heal, draw, summon, create,
                              ctr, stun)
from champions63.voidwar_extras import (VBatch, X, VW, ASCENDANT, gs, rs, re_, gem, lu, level_items, stacks, sub_is,
                                        stacks_at_least, HAS_ENEMY, VEST, WHET, INSIGHT, THRIFT, PULSE, SUNBLADE,
                                        RIFTSTEP, REFRACT, WARD, RECORDED, RIFTS, PRISMS)

B = VBatch("voidwar", "voidwar_ascendancy")
CHAMP = cond("event_unit_is_champion")

# ------------------------------------------------------------------------------------------------- faction keywords
B.keyword("sunblade", "Sunblade", "Sunblade N: N solar blades orbit me (max 6). Formations fly them.",
          glyph="a ring of six small golden blades around a sun", look="halo", stacking=True, ai_value=0.6)
RIFT_STRIKE = ab("on_attack", dmg("random_enemy_follower", {"stat": "power", "of": "self"}), ctr("riftstrikes"),
                 cond=[cmp(RIFTS, ">=", 1), cmp(N("enemies"), ">=", 1)])
B.keyword("riftstep", "Riftstep", "When I attack: If you have a Rift, I deal my Power to a random enemy follower.",
          [RIFT_STRIKE], glyph="a violet crack in the air with a blade passing through it", look="shadow",
          ai_value=1.0)
B.keyword("refract", "Refract", "This spell splits past its target into the units beside it.",
          glyph="a beam of light splitting into three through a crystal", look="sparks", ai_value=0.2)
B.keyword("ward", "Ward", "Ward N: Round Start: I get Barrier this round. When my Barrier breaks, I lose 1 Ward.",
          [rs(grant("self", "barrier", "round")), ab("on_barrier_break", stacks("self", WARD, -1))],
          glyph="a cracked golden seal with three runes", look="ward", stacking=True, ai_value=1.2)
B.keywords[-1]["loss_counter"] = "wards_broken"
B.keyword("recorded", "Recorded", "Round Start: I strike the strongest enemy again, then lose Recorded.",
          [rs(dmg("strongest_enemy", {"stat": "power", "of": "self"}), op("remove_keyword", target="self",
                                                                           keyword=RECORDED), ctr("replays"),
              cond=HAS_ENEMY)],
          glyph="a bronze clock hand looping back on itself", look="runes", ai_value=1.0)

ASC = [ASCENDANT]

# =====================================================================================================================
# 6. Aethurion, the Solar Ascendant: six Sunblades; every Round Start he offers Formations to fly them in.
# =====================================================================================================================
LANCE, HALO, CORONA = X + "lance_formation", X + "halo_formation", X + "corona_formation"
CHAMP_BLADES = {"stacks": SUNBLADE, "of": "ally_champions"}
GROW = lambda n=1: stacks("self", SUNBLADE, {"min": [n, {"sub": [6, {"stacks": SUNBLADE}]}]})
FORM = ["formation"]
ch = B.champion("aethurion", "Aethurion", "The Solar Ascendant", VW, "a sun-temple ship of the Astral Ascendancy",
                "Aethurion has led the Ascendancy's honour guard for four thousand years. Six solar blades circle "
                "him, each forged from the light of a dead star, and he moves them the way a conductor moves an "
                "orchestra: a spear, a shield, a crown of fire. He has never needed to hold one.",
                "control", ["spells", "defence"], "intermediate", ["spells", "bulwark", "removal"], ASCENDANT, "sun")
B.form("aethurion", "Aethurion", 4, 3, 5, [],
       "Round Start: I gain 1 Sunblade (max 6). Create a Fleeting Lance and Halo Formation. Level up: 6 Formations.",
       [rs(GROW(), create(LANCE, fleeting=True), create(HALO, fleeting=True))],
       "a tall elongated alien with luminous gold markings on smooth ivory skin, ornate ivory and gold ceremonial "
       "armour and flowing white fabric, six golden solar blades orbiting him in a slow ring",
       level_up=lu("formations", 6, "aethurion_2"))
B.form("aethurion_2", "Aethurion, Sunwright", 4, 4, 6, [],
       "Round Start: +1 Sunblade (max 6). Create a Fleeting Lance, Halo and Corona Formation. Level up: 15 "
       "Formations.",
       [rs(GROW(), create(LANCE, fleeting=True), create(HALO, fleeting=True), create(CORONA, fleeting=True))],
       "the ivory and gold alien raising one hand as his six solar blades lock into a spear point aimed ahead",
       level_up=lu("formations", 15, "aethurion_3"))
B.form("aethurion_3", "Aethurion, Solar Coronation", 4, 5, 7, ["spellshield"],
       "Round Start: +2 Sunblades and a Fleeting Lance, Halo and Corona. Formations also deal 1 to the strongest "
       "enemy.",
       [rs(GROW(2), create(LANCE, fleeting=True), create(HALO, fleeting=True), create(CORONA, fleeting=True)),
        ab("spell_cast", dmg("strongest_enemy", 1), cond=[sub_is("formation"), HAS_ENEMY])],
       "the ivory and gold alien floating above a battlefield crowned by his six blades blazing like a small sun, "
       "golden light raining down")
B.spell("lance_formation", "Lance Formation", 1, "burst", "Deal 1 to an enemy, plus 1 per Sunblade your champions "
                                                          "have.",
        [dmg("chosen", {"add": [1, CHAMP_BLADES]}), ctr("formations")], "common",
        "six golden solar blades locked into a spear point streaking at a target", target="enemy_unit",
        token=True, subtypes=FORM)
B.spell("halo_formation", "Halo Formation", 1, "burst", "Grant your allies +0|+2 this round.",
        [temp("all_allies", 0, 2), ctr("formations")], "common",
        "six golden solar blades spinning into a shield ring over a line of soldiers", token=True, subtypes=FORM)
B.spell("corona_formation", "Corona Formation", 2, "fast", "Deal 1 to every enemy, plus 1 per 3 Sunblades your "
                                                           "champions have.",
        [dmg("all_enemies", {"add": [1, {"div": [CHAMP_BLADES, 3]}]}), ctr("formations")], "rare",
        "six golden solar blades spiralling outward in a crown of fire over a battlefield", token=True, subtypes=FORM)
B.unit("orbiting_shard", "Orbiting Shard", 2, 2, 3, [], "When summoned: Give your champions 1 Sunblade.",
       [ab("on_summon", stacks("ally_champions", SUNBLADE, 1))], "common",
       "a floating golden crystal shard trailing light, circling a sun-temple column")
B.unit("solar_acolyte", "Solar Acolyte", 3, 3, 3, [], "When you cast a Formation: Grant me +1|+1.",
       [ab("spell_cast", perm("self", 1, 1), cond=sub_is("formation"))], "common",
       "an elongated ivory-skinned alien acolyte in white robes, golden markings glowing on the forehead")
B.landmark("sunforge_altar", "Sunforge Altar", 3, "Round Start: Create a Fleeting Lance Formation in hand.",
           [rs(create(LANCE, fleeting=True))], "rare",
           "an ivory altar with a golden blade hovering above it in a beam of sunlight")
B.unit("radiant_lancer", "Radiant Lancer", 4, 4, 4, [], "When summoned: Deal 2 to an enemy.",
       [ab("on_summon", dmg("random_enemy", 2), cond=HAS_ENEMY)], "common",
       "an Ascendant warrior hurling a spear of solid sunlight from a floating platform")
B.spell("daybreak_ward", "Daybreak Ward", 2, "burst", "Grant an ally Barrier this round. Give your champions 1 "
                                                      "Sunblade.",
        [grant("chosen", "barrier", "round"), stacks("ally_champions", SUNBLADE, 1)], "common",
        "a golden dome of dawn light closing over a kneeling warrior", target="ally_unit")
B.spell("corona_flare", "Corona Flare", 3, "fast", "Deal 1 to every enemy. Draw 1 if your champions have 4+ "
                                                   "Sunblades.",
        [dmg("all_enemies", 1), when(draw(1), cmp(CHAMP_BLADES, ">=", 4))], "common",
        "a ring of golden fire bursting outward from a sun-shaped emblem")
B.unit("solar_colossus", "Solar Colossus", 7, 6, 8, [], "Round Start: Give your champions 1 Sunblade.",
       [rs(stacks("ally_champions", SUNBLADE, 1))], "epic",
       "a colossal ivory and gold statue-like guardian with a sun disc for a face, golden blades orbiting it",
       subtypes=ASC)
B.champion_spell("solar_coronation", "Solar Coronation", 5, "slow",
                 "Give your champions 3 Sunblades. Create a Lance, Halo and Corona Formation.",
                 [stacks("ally_champions", SUNBLADE, 3), create(LANCE), create(HALO), create(CORONA)],
                 "an ivory and gold alien lifting his arms as six golden blades form a blazing crown above him")
# support (8)
B.unit("ivory_herald", "Ivory Herald", 1, 1, 2, [], "When summoned: Create a Fleeting Halo Formation in hand.",
       [ab("on_summon", create(HALO, fleeting=True))], "common",
       "a slender ivory-skinned alien herald blowing a long golden horn", support=True)
B.unit("gilded_sentinel", "Gilded Sentinel", 3, 2, 5, [], "Round Start: Grant me Barrier this round.",
       [rs(grant("self", "barrier", "round"))], "common",
       "an Ascendant sentinel in gilded ivory armour behind a floating golden shield", support=True)
B.unit("light_weaver", "Light Weaver", 2, 2, 3, [], "When you cast a Formation: Draw 1 (once a round).",
       [ab("spell_cast", draw(1), cond=sub_is("formation"), per_round=1)], "common",
       "an alien weaver pulling threads of golden light between long fingers", support=True)
B.spell("solar_flare", "Solar Flare", 2, "fast", "Deal 2 to an enemy. Deal 2 more if your champions have 4+ "
                                                 "Sunblades.",
        [dmg("chosen", 2), when(dmg("chosen", 2), cmp(CHAMP_BLADES, ">=", 4))], "common",
        "a lash of golden flame leaping from a solar disc", target="enemy_unit", support=True)
B.spell("crown_of_rays", "Crown of Rays", 4, "slow", "Grant your allies +1|+1. Give your champions 2 Sunblades.",
        [perm("all_allies", 1, 1), stacks("ally_champions", SUNBLADE, 2)], "rare",
        "a crown of golden rays settling over a line of ivory-armoured warriors", support=True)
B.unit("ascendant_warden", "Ascendant Warden", 4, 3, 6, [], "Round Start: Grant your weakest ally Barrier this round.",
       [rs(grant("weakest_ally", "barrier", "round"))], "rare",
       "a towering alien warden with four arms, each holding a small golden shield", support=True)
B.unit("dawnspear_adept", "Dawnspear Adept", 3, 3, 2, ["quick_attack"],
       "When summoned: Create a Fleeting Lance Formation in hand.", [ab("on_summon", create(LANCE, fleeting=True))],
       "common", "a quick alien adept twirling a golden spear of light", support=True)
B.spell("sunlit_procession", "Sunlit Procession", 4, "slow", "Summon 2 Orbiting Shards.",
        [summon(X + "orbiting_shard", 2)], "common",
        "two golden crystal shards rising out of a sunlit temple floor", support=True)
ch.deck = {X + "aethurion": 2, X + "solar_coronation": 2, X + "solar_colossus": 2, X + "orbiting_shard": 2,
           X + "solar_acolyte": 2, X + "radiant_lancer": 2, X + "daybreak_ward": 2, X + "corona_flare": 2,
           X + "ivory_herald": 2, X + "light_weaver": 2}
ch.reward_cards = [X + "sunforge_altar", X + "crown_of_rays", X + "solar_flare"]
ch.stars = {
    1: S("First Light Orbit", "Game Start: Add 2 Formations toward my level-up. When you cast a Formation, heal your "
                              "champions 1.",
         gs(ctr("formations", 2)), ab("spell_cast", heal("ally_champions", 1), cond=sub_is("formation"))),
    2: S("Dawn Reliquary", "Game Start: Gain 1 mana gem and create a Daybreak Ward in hand.",
         gs(gem(), create(X + "daybreak_ward"))),
    3: S("Second Orbit", "Round Start: Give your champions 1 Sunblade.", rs(stacks("ally_champions", SUNBLADE, 1))),
    4: S("Weightless Formations", "When you create a Formation, reduce its cost by 1.",
         ab("card_created", op("reduce_cost", cards="newest_hand_card", amount=1), cond=sub_is("formation"))),
    5: S("Choir of Blades", "When you cast a Formation, grant your allies +1|+0 this round.",
         ab("spell_cast", temp("all_allies", 1, 0), cond=sub_is("formation"))),
    6: S("Six-Blade Crown", "Round End: Deal 1 to every enemy for each 2 Sunblades your champions have.",
         re_(dmg("all_enemies", {"div": [CHAMP_BLADES, 2]}))),
}
ch.sig = ("Ring of Six Suns", 2, 3, ["spellshield"])
ch.relic = ("Orrery of Dead Stars", "Round Start: Create a Fleeting Corona Formation in hand.",
            [rs(create(CORONA, fleeting=True))])
ch.mark3 = ("Mark of the Solar Ascendant", "He has never needed to hold a blade.",
            "When you cast a Formation, draw 1 (once a round).",
            [ab("spell_cast", draw(1), cond=sub_is("formation"), per_round=1)])
ch.mark6 = ("Mark of the Coronation", "Six suns, one crown.", "Round End: Give your champions 1 Sunblade.",
            [re_(stacks("ally_champions", SUNBLADE, 1))])
ch.item = dict(slug="orbit_shard", name="Orbit Shard", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Give your champions 1 Sunblade.", power=1, health=1,
               abilities=[ab("on_summon", stacks("ally_champions", SUNBLADE, 1))],
               look="a small golden crystal blade orbiting a glowing ivory bead", arch="spells")
ch.level_items = level_items(("orbiting_shard", "Orbiting Shards", VEST), ("daybreak_ward", "Daybreak Wards", INSIGHT),
                             ("solar_acolyte", "Solar Acolytes", WHET), ("corona_flare", "Corona Flares", THRIFT),
                             ("solar_colossus", "Solar Colossi", PULSE))
ch.story = [("The Honour Guard", "An Ascendant temple in {adventure} has gone dark. Aethurion is sent to relight it.",
             "He relit it. The light reached three moons."),
            ("A Dead Star's Blade", "One of Aethurion's six blades was forged from a star that died in {adventure}. It "
                                    "is calling him back.", "He let the blade sing over its old home, then took it with "
                                                            "him."),
            ("The Conductor", "The battle in {adventure} is a mess of noise. Aethurion brings order.",
             "Six blades, one song. The noise stopped."),
            ("Solar Coronation", "The Ascendancy crowns its guardians in {adventure}, under a sun that has not risen in "
                                 "an age.", "It rose for him.")]
ch.look = ("a tall elongated alien with luminous gold markings on ivory skin, ornate ivory and gold ceremonial armour "
           "and flowing white fabric, six golden solar blades orbiting him", "a sun-temple of white stone floating in space")
ch.final_look = "an ivory and gold alien crowned by six blazing blades like a small sun above a battlefield"
ch.star_motif = "six golden blades arranged as a sun's rays"
ch.relic_look = "a brass and ivory orrery of six tiny suns, each a golden blade"

# =====================================================================================================================
# 7. Vael'Kor, the Riftwalker: opens Rifts; Riftstep attackers strike a far-off enemy through them.
# =====================================================================================================================
RIFT = X + "rift"
OPEN = lambda n=1: summon(RIFT, n)
ch = B.champion("vaelkor", "Vael'Kor", "The Riftwalker", VW, "the folded corridors between Ascendant stars",
                "Vael'Kor is the Ascendancy's quiet blade: obsidian armour cracked with violet light, limbs a little "
                "too long, a face that never quite settles. Where it walks the air tears open, and an enemy on the "
                "far side of the field learns too late that distance is a suggestion.",
                "aggro", ["evasion", "removal"], "expert", ["evasion", "removal", "assault"], ASCENDANT, "mirror")
B.form("vaelkor", "Vael'Kor", 3, 3, 3, [RIFTSTEP, "elusive"],
       "When summoned: Open a Rift. Level up: Riftstep strikes 4 times.",
       [ab("on_summon", OPEN())],
       "an unusually tall and thin alien with elongated limbs in obsidian ceremonial armour cracked with violet "
       "dimensional fractures, a smooth narrow face with four small violet eyes, a curved glass blade",
       level_up=lu("riftstrikes", 4, "vaelkor_2"))
B.form("vaelkor_2", "Vael'Kor, Gatebreaker", 3, 4, 4, [RIFTSTEP, "elusive"],
       "Round Start: Open a Rift. Level up: Riftstep strikes 10 times.", [rs(OPEN())],
       "the elongated obsidian alien stepping out of one violet tear in the air and into another across a battlefield",
       level_up=lu("riftstrikes", 10, "vaelkor_3"))
B.form("vaelkor_3", "Vael'Kor, Fractured Reality", 3, 5, 5, [RIFTSTEP, "elusive"],
       "Round Start: Open a Rift and grant your allies Riftstep.",
       [rs(OPEN(), grant("all_allies", RIFTSTEP))],
       "the elongated obsidian alien at the centre of a battlefield shattered like a mirror, every shard a violet rift "
       "with a blade coming through it")
B.landmark("rift", "Rift", 1, "When my countdown ends: Deal 2 to a random enemy follower.",
           [ab("on_countdown", dmg("random_enemy_follower", 2), cond=HAS_ENEMY)], "common",
           "a jagged violet tear hanging in the air, another battlefield visible through it", countdown=3,
           token=True, subtypes=["rift"])
B.spell("open_rift", "Open Rift", 1, "burst", "Open a Rift. Draw 1.", [OPEN(), draw(1)], "common",
        "a long-fingered alien hand drawing a violet line in the air that splits open")
B.unit("riftblade_initiate", "Riftblade Initiate", 2, 2, 2, [RIFTSTEP], "", [], "common",
       "a young elongated alien in obsidian training armour holding a glass blade that flickers violet")
B.spell("fracture_step", "Fracture Step", 2, "burst", "Grant an ally Riftstep and Elusive this round.",
        [grant("chosen", RIFTSTEP, "round"), grant("chosen", "elusive", "round")], "common",
        "a warrior's silhouette breaking into violet shards and reforming two steps away", target="ally_unit")
B.unit("gate_stalker", "Gate Stalker", 3, 3, 2, [RIFTSTEP, "elusive"], "When summoned: Open a Rift.",
       [ab("on_summon", OPEN())], "rare",
       "a hunched long-limbed alien hunter half in and half out of a violet rift")
B.spell("dimensional_cut", "Dimensional Cut", 3, "fast", "Deal 3 to an enemy. If you have a Rift, deal 2 to a "
                                                          "random enemy follower too.",
        [dmg("chosen", 3), when(dmg("random_enemy_follower", 2), cmp(RIFTS, ">=", 1))], "common",
        "a violet slash through the air that lands on two enemies at once", target="enemy_unit")
B.unit("obsidian_gatekeeper", "Obsidian Gatekeeper", 4, 3, 5, [], "Round Start: Open a Rift if you have none.",
       [rs(OPEN(), cond=cmp(RIFTS, "<", 1))], "common",
       "a heavy obsidian-armoured alien guarding a stone arch filled with violet light")
B.spell("collapse_the_gate", "Collapse the Gate", 2, "fast", "Destroy your Rift to deal 4 to an enemy.",
        [op("destroy_landmark", target="chosen"), dmg("chosen2", 4)], "common",
        "a violet rift folding shut with a crack of thunder, the backlash slamming into a soldier",
        targets=["ally_landmark", "enemy_unit"])
B.unit("riftborne_leviathan", "Riftborne Leviathan", 7, 6, 6, [RIFTSTEP, "elusive"], "When summoned: Open a Rift.",
       [ab("on_summon", OPEN())], "epic",
       "a vast eel-like obsidian creature with violet cracks along its body coiling out of a rift in the sky")
B.champion_spell("fractured_reality", "Fractured Reality", 5, "slow",
                 "Open 2 Rifts. Grant your allies Riftstep and +1|+0 this round.",
                 [OPEN(2), grant("all_allies", RIFTSTEP, "round"), temp("all_allies", 1, 0)],
                 "a battlefield cracking like glass into a dozen violet rifts, blades coming through every one")
# support (8)
B.unit("rift_scout", "Rift Scout", 1, 1, 1, [RIFTSTEP, "elusive"], "", [], "common",
       "a tiny thin alien scout peeking through a coin-sized violet rift", support=True)
B.unit("fold_mage", "Fold Mage", 2, 2, 3, [], "When summoned: Open a Rift.", [ab("on_summon", OPEN())], "common",
       "an alien mage folding a sheet of violet light like paper", support=True)
B.landmark("echo_gate", "Echo Gate", 3, "Round Start: Grant your strongest ally Riftstep this round.",
           [rs(grant("strongest_ally", RIFTSTEP, "round"))], "rare",
           "a ring of obsidian stones with violet light pooling in the middle", support=True)
B.spell("phase_strike", "Phase Strike", 2, "burst", "Grant an ally +2|+0 this round. If you have a Rift, grant it "
                                                    "Elusive too.",
        [temp("chosen", 2, 0), when(grant("chosen", "elusive", "round"), cmp(RIFTS, ">=", 1))], "common",
        "a blade striking from a violet rift that opened inches from its target", target="ally_unit", support=True)
B.unit("voidwalker_adept", "Voidwalker Adept", 4, 4, 3, [RIFTSTEP, "elusive"], "", [], "common",
       "a long-limbed alien in obsidian robes walking calmly out of thin air", support=True)
B.spell("gate_sweep", "Gate Sweep", 4, "slow", "Deal damage equal to your Rifts to every enemy.",
        [dmg("all_enemies", RIFTS)], "rare", "violet light lashing out of every open rift at once", support=True)
B.spell("severing_rift", "Severing Rift", 3, "fast", "Deal 2 to an enemy. Recall it if you have 2+ Rifts.",
        [dmg("chosen", 2), when(op("recall", target="chosen"), cmp(RIFTS, ">=", 2))], "rare",
        "an enemy soldier being swallowed by a violet tear and spat out far behind the lines", target="enemy_unit",
        support=True)
B.unit("rift_sentinel", "Rift Sentinel", 5, 4, 6, [], "When summoned: Open 2 Rifts.", [ab("on_summon", OPEN(2))],
       "rare", "a towering obsidian sentinel with a violet rift glowing in its hollow chest", support=True)
ch.deck = {X + "vaelkor": 2, X + "fractured_reality": 2, X + "riftborne_leviathan": 2, X + "open_rift": 2,
           X + "riftblade_initiate": 2, X + "fracture_step": 2, X + "gate_stalker": 2, X + "dimensional_cut": 2,
           X + "rift_scout": 2, X + "fold_mage": 2}
ch.reward_cards = [X + "obsidian_gatekeeper", X + "collapse_the_gate", X + "echo_gate"]
ch.stars = {
    1: S("Thin Places", "Game Start: Add 2 Riftstrikes toward my level-up and open a Rift.",
         gs(ctr("riftstrikes", 2), OPEN())),
    2: S("Folded Map", "Game Start: Gain 1 mana gem and create an Open Rift in hand.",
         gs(gem(), create(X + "open_rift"))),
    3: S("Hungry Gates", "When a Rift's countdown ends, deal 2 to the strongest enemy.",
         ab("ally_countdown_completes", dmg("strongest_enemy", 2), cond=[sub_is("rift"), HAS_ENEMY])),
    4: S("Every Door at Once", "Round Start: If you have 2+ Rifts, grant your allies Riftstep this round.",
         rs(grant("all_allies", RIFTSTEP, "round"), cond=cmp(RIFTS, ">=", 2))),
    5: S("Through the Fold", "Round Start: Grant your allies +1|+0 this round for each Rift.",
         rs(temp("all_allies", RIFTS, 0))),
    6: S("Reality Unmade", "When an ally attacks with 2+ Rifts open, it deals its Power to the strongest enemy.",
         ab("ally_attacks", dmg("strongest_enemy", {"stat": "power", "of": "event_unit"}),
            cond=[cmp(RIFTS, ">=", 2), HAS_ENEMY])),
}
ch.sig = ("Obsidian Rift Circlet", 2, 0, ["elusive", "quick_attack"])
ch.relic = ("Fractured Keystone", "Round Start: Open a Rift if you have none.", [rs(OPEN(), cond=cmp(RIFTS, "<", 1))])
ch.mark3 = ("Mark of the Riftwalker", "Distance is a suggestion.",
            "When an ally with Riftstep kills a unit, draw 1 (once a round).",
            [ab("ally_kills", draw(1), cond=cond("event_unit_has_keyword", keyword=RIFTSTEP), per_round=1)])
ch.mark6 = ("Mark of the Fractured Sky", "The sky cracked, and something stepped through.",
            "When an ally attacks, grant it +1|+0 this round for each Rift.",
            [ab("ally_attacks", temp("event_unit", RIFTS, 0))])
ch.item = dict(slug="phase_blade", name="Phase Blade", rarity="rare", slots=["unit"],
               text="+1|+0 and Riftstep.", power=1, health=0, keywords=[RIFTSTEP], abilities=[],
               look="a curved glass blade with violet cracks of light running through it", arch="aggro")
ch.level_items = level_items(("riftblade_initiate", "Riftblade Initiates", WHET), ("open_rift", "Open Rifts", INSIGHT),
                             ("gate_stalker", "Gate Stalkers", VEST), ("dimensional_cut", "Dimensional Cuts", THRIFT),
                             ("riftborne_leviathan", "Riftborne Leviathans", PULSE))
ch.story = [("A Door in the Air", "The enemy's commanders hide deep in {adventure}. Vael'Kor doesn't need to walk "
                                  "there.", "It opened a door behind them. They never turned round."),
            ("The Folded Road", "An Ascendant pilgrim is lost in the folded corridors of {adventure}.",
             "Vael'Kor found every fold of the road and walked the pilgrim home in a single step."),
            ("Unsettled", "Something in {adventure} has learned to open Rifts too. Vael'Kor goes to see who taught it.",
             "It had taught itself. Vael'Kor closed the lesson."),
            ("Fractured Reality", "The last fortress of {adventure} sits behind walls no army can cross.",
             "Vael'Kor cracked the sky above it like a mirror. The army walked in through the pieces.")]
ch.look = ("an unusually tall thin alien with elongated limbs in obsidian ceremonial armour cracked with violet "
           "fractures, a narrow face with four small violet eyes", "a corridor of folded space with violet tears in it")
ch.final_look = "an elongated obsidian alien at the centre of a battlefield shattered like a mirror into violet rifts"
ch.star_motif = "a violet crack splitting a black mirror"
ch.relic_look = "a broken obsidian keystone with violet light leaking from its cracks"

# =====================================================================================================================
# 8. Seralyth, the Crystal Oracle: Prisms answer every spell; Refract spells split into the units beside the target.
# =====================================================================================================================
PRISM = X + "prism_crystal"
GROWP = lambda n=1: summon(PRISM, n)
REF = lambda n: dmg("chosen_neighbours", {"mul": [n, PRISMS]})
ch = B.champion("seralyth", "Seralyth", "The Crystal Oracle", VW, "a singing crystal garden of the Ascendancy",
                "Seralyth hears the future as a chord of light. Turquoise crystals grow wherever she stands and hum "
                "along with her, and every spell she casts goes through them first: split, bent, sharpened, sent "
                "somewhere nobody expected. She rarely says what she has seen. She just moves the crystals.",
                "control", ["spells", "removal"], "expert", ["spells", "removal", "engine"], ASCENDANT, "mirror")
B.form("seralyth", "Seralyth", 3, 2, 4, [],
       "When summoned: Grow a Prism. Level up: Cast 5 Refract spells.",
       [ab("on_summon", GROWP())],
       "an elegant slender alien woman in fitted silver armour, long pale turquoise hair like spun glass, floating "
       "turquoise crystal formations orbiting her raised hands",
       level_up=lu("refractions", 5, "seralyth_2"))
B.form("seralyth_2", "Seralyth, Prism Mind", 3, 3, 5, [],
       "Round Start: Grow a Prism if you have fewer than 3. Level up: Cast 12 Refract spells.",
       [rs(GROWP(), cond=cmp(PRISMS, "<", 3))],
       "the silver-armoured alien oracle standing in a ring of tall turquoise crystals, light beams bending between "
       "them",
       level_up=lu("refractions", 12, "seralyth_3"))
B.form("seralyth_3", "Seralyth, Infinite Refraction", 3, 4, 6, ["spellshield"],
       "Round Start: Grow a Prism if you have fewer than 4. When you cast a spell: Deal 1 to every enemy per 2 "
       "Prisms.",
       [rs(GROWP(), cond=cmp(PRISMS, "<", 4)), ab("spell_cast", dmg("all_enemies", {"div": [PRISMS, 2]}))],
       "the silver-armoured oracle floating in a cathedral of turquoise crystal, one beam of light split into a "
       "thousand across the battlefield")
B.landmark("prism_crystal", "Prism Crystal", 1, "When you cast a spell: Deal 1 to a random enemy.",
           [ab("spell_cast", dmg("random_enemy", 1), cond=HAS_ENEMY)], "common",
           "a floating turquoise crystal the height of a person, humming with light", token=True, subtypes=["prism"])
B.spell("mirror_facet", "Mirror Facet", 1, "burst", "Refract. Deal 1 to an enemy and 1 per Prism to the units "
                                                    "beside it.",
        [dmg("chosen", 1), REF(1), ctr("refractions")], "common",
        "a thin beam of light hitting a crystal facet and splitting in three", target="enemy_unit", kw=[REFRACT])
B.spell("splitting_beam", "Splitting Beam", 2, "fast", "Refract. Deal 2 to an enemy and 1 per Prism to the units "
                                                       "beside it.",
        [dmg("chosen", 2), REF(1), ctr("refractions")], "common",
        "a turquoise beam splitting around a crystal into a fan of three rays", target="enemy_unit", kw=[REFRACT])
B.spell("prismatic_lance", "Prismatic Lance", 4, "slow", "Refract. Deal 4 to an enemy and 2 per Prism to the units "
                                                         "beside it.",
        [dmg("chosen", 4), REF(2), ctr("refractions")], "rare",
        "a great lance of turquoise light passing through three crystals and multiplying", target="enemy_unit",
        kw=[REFRACT])
B.spell("grow_crystal", "Grow Crystal", 2, "burst", "Grow a Prism. Draw 1.", [GROWP(), draw(1)], "common",
        "a turquoise crystal pushing up out of white stone with a chime")
B.unit("turquoise_seer", "Turquoise Seer", 2, 2, 3, [], "When summoned: Grow a Prism.", [ab("on_summon", GROWP())],
       "common", "a young alien seer with crystal growths on her shoulders, eyes glowing turquoise")
B.unit("crystal_choir", "Crystal Choir", 4, 3, 5, [], "When you cast a spell: Heal your champions 1.",
       [ab("spell_cast", heal("ally_champions", 1))], "common",
       "a choir of slender aliens singing to a field of humming crystals")
B.spell("shardstorm", "Shardstorm", 5, "slow", "Refract. Deal 1 to every enemy, plus 1 per Prism.",
        [dmg("all_enemies", {"add": [1, PRISMS]}), ctr("refractions")], "rare",
        "a storm of turquoise crystal shards sweeping a battlefield", kw=[REFRACT])
B.unit("prism_colossus", "Prism Colossus", 6, 5, 7, [], "When you cast a spell: Deal 1 to a random enemy.",
       [ab("spell_cast", dmg("random_enemy", 1), cond=HAS_ENEMY)], "epic",
       "a colossal walking statue of turquoise crystal and silver, light bending through its body", subtypes=ASC)
B.champion_spell("infinite_refraction", "Infinite Refraction", 5, "slow",
                 "Grow 2 Prisms. Then deal 1 to every enemy per Prism.",
                 [GROWP(2), dmg("all_enemies", PRISMS), ctr("refractions")],
                 "one beam of turquoise light splitting endlessly through a lattice of crystals across a battlefield",
                 kw=[REFRACT])
# support (8)
B.unit("shard_apprentice", "Shard Apprentice", 1, 1, 2, [], "When summoned: Create a Mirror Facet in hand.",
       [ab("on_summon", create(X + "mirror_facet"))], "common",
       "a young alien apprentice polishing a small turquoise crystal", support=True)
B.landmark("lightwell", "Lightwell", 2, "Round Start: Create a Fleeting Mirror Facet in hand.",
           [rs(create(X + "mirror_facet", fleeting=True))], "rare",
           "a well of liquid light ringed with turquoise crystals", support=True)
B.unit("glimmer_sage", "Glimmer Sage", 3, 3, 3, [], "Round End: Draw 1 if you have 2+ Prisms.",
       [re_(draw(1), cond=cmp(PRISMS, ">=", 2))], "common",
       "an old alien sage reading the future in a crystal's glimmer", support=True)
B.spell("facet_burst", "Facet Burst", 3, "fast", "Refract. Deal 3 to an enemy and 1 per Prism to the units beside "
                                                 "it.",
        [dmg("chosen", 3), REF(1), ctr("refractions")], "common",
        "a crystal facet exploding into bright shards", target="enemy_unit", kw=[REFRACT], support=True)
B.unit("crystal_warden", "Crystal Warden", 4, 3, 6, [], "When summoned: Grow a Prism.", [ab("on_summon", GROWP())],
       "common", "a heavy alien warden with a shield of turquoise crystal", support=True)
B.spell("echoing_chorus", "Echoing Chorus", 4, "slow", "Draw 2. Grow a Prism.", [draw(2), GROWP()], "rare",
        "a ring of crystals echoing a single note into a rainbow", support=True)
B.unit("oracle_guard", "Oracle Guard", 2, 2, 3, [], "When summoned: Deal 1 to a random enemy per Prism.",
       [ab("on_summon", dmg("random_enemy", PRISMS), cond=HAS_ENEMY)], "common",
       "a silver-armoured alien guard holding a crystal-tipped halberd", support=True)
B.spell("prism_wall", "Prism Wall", 3, "burst", "Grant your allies +0|+2 this round. Grow a Prism.",
        [temp("all_allies", 0, 2), GROWP()], "common",
        "a wall of turquoise crystal springing up in front of a line of soldiers", support=True)
ch.deck = {X + "seralyth": 2, X + "infinite_refraction": 2, X + "prism_colossus": 2, X + "mirror_facet": 2,
           X + "splitting_beam": 2, X + "grow_crystal": 2, X + "turquoise_seer": 2, X + "crystal_choir": 2,
           X + "shard_apprentice": 2, X + "oracle_guard": 2}
ch.reward_cards = [X + "prismatic_lance", X + "shardstorm", X + "lightwell"]
ch.stars = {
    1: S("Seed Crystal", "Game Start: Add 2 Refract spells toward my level-up and grow a Prism.",
         gs(ctr("refractions", 2), GROWP())),
    2: S("Polished Facets", "Game Start: Gain 1 mana gem and create a Mirror Facet in hand.",
         gs(gem(), create(X + "mirror_facet"))),
    3: S("Resonance", "Round End: Deal 1 to the strongest enemy for each Prism you have.",
         re_(dmg("strongest_enemy", PRISMS), cond=HAS_ENEMY)),
    4: S("Crystal Garden", "Round Start: Grow a Prism if you have fewer than 3.",
         rs(GROWP(), cond=cmp(PRISMS, "<", 3))),
    5: S("Lit From Within", "When you cast a spell, grant your allies +0|+1.",
         ab("spell_cast", perm("all_allies", 0, 1))),
    6: S("Endless Facets", "Game Start: Your spells deal double damage this battle.",
         gs(op("keyword_rule", keyword="spells", rule="double", amount=1))),
}
ch.sig = ("Turquoise Prism Diadem", 1, 4, ["spellshield"])
ch.relic = ("Oracle's Lens", "When you cast your first spell each round, grow a Prism.",
            [ab("spell_cast", GROWP(), cond=cmp(C("spells_cast_round"), "==", 1))])
ch.mark3 = ("Mark of the Crystal Oracle", "She heard it before it happened.",
            "When you cast a spell with 2+ Prisms, draw 1 (once a round).",
            [ab("spell_cast", draw(1), cond=cmp(PRISMS, ">=", 2), per_round=1)])
ch.mark6 = ("Mark of Infinite Light", "One beam. A thousand paths.", "Round Start: Grow a Prism if you have none.",
            [rs(GROWP(), cond=cmp(PRISMS, "<", 1))])
ch.item = dict(slug="focusing_shard", name="Focusing Shard", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Grow a Prism.", power=1, health=1,
               abilities=[ab("on_summon", GROWP())],
               look="a small turquoise crystal shard in a silver setting, a beam of light bending through it",
               arch="spells")
ch.level_items = level_items(("turquoise_seer", "Turquoise Seers", VEST), ("grow_crystal", "Grow Crystals", INSIGHT),
                             ("crystal_choir", "Crystal Choirs", WHET), ("splitting_beam", "Splitting Beams", THRIFT),
                             ("prism_colossus", "Prism Colossi", PULSE))
ch.story = [("A Chord of Light", "Seralyth heard a wrong note from {adventure}. She has come to find it.",
             "She found it, and moved one crystal. The song is right again."),
            ("Glass Garden", "The crystal gardens of {adventure} are being smashed. Seralyth grows them back.",
             "They grew back faster than they could be broken."),
            ("The Unseen Future", "Seralyth has seen something in {adventure} she won't talk about.",
             "She changed it. She still won't talk about it."),
            ("Infinite Refraction", "The enemy in {adventure} hides behind a wall of mirrors. Seralyth is better at "
                                    "mirrors.", "Every one of them pointed back at the enemy.")]
ch.look = ("an elegant slender alien woman in fitted silver armour, long pale turquoise hair like spun glass, "
           "floating turquoise crystal formations", "a garden of tall singing turquoise crystals under two moons")
ch.final_look = "a silver-armoured oracle in a cathedral of crystal splitting one beam into a thousand"
ch.star_motif = "a turquoise prism splitting one ray into three"
ch.relic_look = "a silver monocle with a turquoise crystal lens, light fanning out of it"

# =====================================================================================================================
# 9. Mal'Zareth, the Broken Hierarch: breaks his own Wards for power; with none left he is Ascendant Ruin.
# =====================================================================================================================
BREAK = [perm("self", 2, 1)]
ch = B.champion("malzareth", "Mal'Zareth", "The Broken Hierarch", VW, "a shattered cathedral-ship of the Ascendancy",
                "Mal'Zareth was the Ascendancy's high priest until he broke his own vows to win a war. The seven "
                "seals that held his power in check are cracking one by one, and every crack makes him stronger. "
                "His followers pray he stops before the last one. He has no intention of stopping.",
                "aggro", ["growth", "defence"], "expert", ["assault", "empower", "bulwark"], ASCENDANT, "crown")
B.form("malzareth", "Mal'Zareth", 4, 3, 4, [WARD],
       "When my Barrier breaks: Grant me +2|+1. Level up: Break 3 Wards.",
       [ab("on_barrier_break", *BREAK)],
       "a towering alien hierarch in fractured crimson and black ceremonial armour, cracked golden seals floating "
       "around his shoulders, a massive floating energy greatblade hanging behind him",
       level_up=lu("wards_broken", 3, "malzareth_2"))
B.cards[-1]["stacks"] = {WARD: 3}
B.form("malzareth_2", "Mal'Zareth, Unsealed", 4, 5, 5, [WARD, "overwhelm"],
       "When my Barrier breaks: Grant me +2|+1 and deal 2 to every enemy. Level up: Break 6 Wards.",
       [ab("on_barrier_break", *BREAK, dmg("all_enemies", 2))],
       "the crimson and black hierarch with half his golden seals shattered, the floating greatblade blazing red",
       level_up=lu("wards_broken", 6, "malzareth_3"))
B.cards[-1]["stacks"] = {WARD: 2}
B.form("malzareth_3", "Mal'Zareth, Ascendant Ruin", 4, 9, 6, ["overwhelm", "fury"],
       "Round Start: I take 2 damage. When I attack: Deal 2 to every enemy.",
       [rs(dmg("self", 2)), ab("on_attack", dmg("all_enemies", 2))],
       "the hierarch with every seal broken, armour split open on red-gold light, swinging the vast floating blade "
       "through a collapsing cathedral")
B.spell("break_the_seal", "Break the Seal", 1, "burst", "An ally loses 1 Ward. Grant it +3|+2.",
        [stacks("chosen", WARD, -1), perm("chosen", 3, 2)], "common",
        "a golden seal cracking in two with a burst of crimson light", target="ally_unit")
B.unit("fractured_acolyte", "Fractured Acolyte", 2, 2, 2, [WARD], "When my Barrier breaks: Grant me +2|+0.",
       [ab("on_barrier_break", perm("self", 2, 0))], "common",
       "an alien acolyte in cracked crimson robes, a single golden seal floating at his chest")
B.spell("hierarch_ward", "Ward of the Hierarch", 2, "burst", "Give an ally 1 Ward and Barrier this round.",
        [stacks("chosen", WARD, 1), grant("chosen", "barrier", "round")], "common",
        "a golden seal sliding into place over a warrior's heart", target="ally_unit")
B.unit("crimson_zealot", "Crimson Zealot", 3, 3, 3, [], "When an ally's Barrier breaks: Grant me +1|+1.",
       [ab("ally_barrier_breaks", perm("self", 1, 1))], "common",
       "a frenzied alien zealot in crimson and black, eyes burning gold")
B.spell("ruinous_cleave", "Ruinous Cleave", 2, "fast", "Deal 2 to an enemy, plus 1 for each Ward you broke this "
                                                       "battle (up to 4).",
        [dmg("chosen", {"add": [2, {"min": [C("wards_broken"), 4]}]})], "common",
        "a red-gold greatblade cleaving down from the sky", target="enemy_unit")
B.landmark("penance_field", "Penance Field", 3, "Round Start: Give your weakest ally 1 Ward.",
           [rs(stacks("weakest_ally", WARD, 1))], "rare",
           "a cracked courtyard of floating golden seals around a broken altar")
B.spell("shatterfall", "Shatterfall", 4, "slow", "Deal 1 to every enemy, plus 1 for each 2 Wards you broke this "
                                                 "battle.",
        [dmg("all_enemies", {"add": [1, {"div": [C("wards_broken"), 2]}]})], "rare",
        "a rain of broken golden seals falling like meteors on a battlefield")
B.unit("ruin_colossus", "Ruin Colossus", 7, 7, 6, [WARD, "fury"], "", [], "epic",
       "a colossal cracked crimson and gold statue-warrior with seals breaking off it as it walks", subtypes=ASC)
B.cards[-1]["stacks"] = {WARD: 2}
B.champion_spell("ascendant_ruin", "Ascendant Ruin", 4, "slow",
                 "Your champions lose all their Wards and get +2|+1 for each.",
                 [op("spend_stacks", target="ally_champions", keyword=WARD,
                     effects=[perm("ally_champions", {"mul": [2, {"spent": True}]}, {"spent": True}),
                              ctr("wards_broken", {"spent": True})])],
                 "every golden seal around a crimson alien hierarch shattering at once in a storm of red light")
# support (8)
B.unit("seal_keeper", "Seal Keeper", 1, 1, 2, [WARD], "", [], "common",
       "a small alien monk carrying a golden seal on a chain", support=True)
B.unit("blood_choir", "Blood Choir", 2, 2, 3, [], "When an ally's Barrier breaks: Draw 1 (once a round).",
       [ab("ally_barrier_breaks", draw(1), per_round=1)], "common",
       "a choir of crimson-robed aliens singing over a cracked altar", support=True)
B.unit("zealous_initiate", "Zealous Initiate", 3, 3, 3, ["fury"], "", [], "common",
       "a young alien initiate tearing a golden seal off her own armour", support=True)
B.spell("reckless_vow", "Reckless Vow", 2, "burst", "Grant an ally +3|+0 and Overwhelm this round.",
        [temp("chosen", 3, 0), grant("chosen", "overwhelm", "round")], "common",
        "a warrior swearing an oath over a burning red blade", target="ally_unit", support=True)
B.unit("crimson_bulwark", "Crimson Bulwark", 4, 2, 6, [WARD, "tough"], "", [], "common",
       "a heavy alien guard in crimson plate, a ring of golden seals around his shield", support=True)
B.cards[-1]["stacks"] = {WARD: 2}
B.spell("last_seal", "Last Seal", 3, "fast", "Give an ally 2 Ward and heal it 3.",
        [stacks("chosen", WARD, 2), heal("chosen", 3)], "common",
        "two golden seals locking over a wounded alien warrior", target="ally_unit", support=True)
B.unit("shattered_hierophant", "Shattered Hierophant", 5, 5, 5, [WARD],
       "When my Barrier breaks: Deal 3 to the strongest enemy.",
       [ab("on_barrier_break", dmg("strongest_enemy", 3), cond=HAS_ENEMY)], "rare",
       "a crimson-robed alien priest with a broken halo, a red-gold blade in each hand", support=True)
B.spell("broken_vow", "Broken Vow", 2, "fast", "Deal 2 to an ally and 3 to an enemy.",
        [dmg("chosen", 2), dmg("chosen2", 3)], "common",
        "a vow-ribbon tearing in two with a flash of red light", targets=["ally_unit", "enemy_unit"], support=True)
ch.deck = {X + "malzareth": 2, X + "ascendant_ruin": 2, X + "ruin_colossus": 2, X + "break_the_seal": 2,
           X + "fractured_acolyte": 2, X + "hierarch_ward": 2, X + "crimson_zealot": 2, X + "ruinous_cleave": 2,
           X + "seal_keeper": 2, X + "reckless_vow": 2}
ch.reward_cards = [X + "penance_field", X + "shatterfall", X + "blood_choir"]
ch.stars = {
    1: S("Cracked Seal", "Game Start: Add 1 broken Ward toward my level-up. Round Start: Give your weakest ally 1 "
                         "Ward.",
         gs(ctr("wards_broken", 1)), rs(stacks("weakest_ally", WARD, 1))),
    2: S("Hierarch's Reliquary", "Game Start: Gain 1 mana gem and create a Ward of the Hierarch in hand.",
         gs(gem(), create(X + "hierarch_ward"))),
    3: S("Sevenfold Sigil", "Round Start: Give your champions without Ward 2 Ward.",
         rs(stacks("ally_champions", WARD, 2, without_keyword=WARD))),
    4: S("Glass Altar", "When an ally's Barrier breaks, it deals its Power to the strongest enemy.",
         ab("ally_barrier_breaks", dmg("strongest_enemy", {"stat": "power", "of": "event_unit"}), cond=HAS_ENEMY)),
    5: S("Shared Ruin", "When an ally's Barrier breaks, grant your allies +1|+0 this round.",
         ab("ally_barrier_breaks", temp("all_allies", 1, 0))),
    6: S("Ruin Unbound", "When your champion's Barrier breaks, deal 3 to every enemy.",
         ab("ally_barrier_breaks", dmg("all_enemies", 3), cond=CHAMP)),
}
ch.sig = ("Shattered Halo Greatblade", 3, 1, ["overwhelm"])
ch.relic = ("Fractured Seal Stone", "Round Start: Grant your allies with Ward +1|+0 this round.",
            [rs(temp("all_allies", 1, 0, with_keyword=WARD))])
ch.mark3 = ("Mark of the Broken Hierarch", "Seven seals. Seven promises. All of them broken.",
            "When an ally's Barrier breaks, draw 1 (once a round).",
            [ab("ally_barrier_breaks", draw(1), per_round=1)])
ch.mark6 = ("Mark of Ascendant Ruin", "His followers prayed he would stop.",
            "When your champion attacks, grant it Barrier this round.",
            [ab("ally_attacks", grant("event_unit", "barrier", "round"), cond=CHAMP)])
ch.item = dict(slug="cracked_aegis", name="Cracked Aegis", rarity="rare", slots=["unit"],
               text="+2|+0 and Ward.", power=2, health=0, keywords=[WARD], abilities=[],
               look="a round golden shield-seal with a red crack running through it", arch="aggro")
ch.level_items = level_items(("fractured_acolyte", "Fractured Acolytes", VEST), ("break_the_seal", "Break the Seals", INSIGHT),
                             ("crimson_zealot", "Crimson Zealots", WHET), ("ruinous_cleave", "Ruinous Cleaves", THRIFT),
                             ("ruin_colossus", "Ruin Colossi", PULSE))
ch.story = [("The First Seal", "The Ascendancy sent a tribunal to {adventure} to judge Mal'Zareth. He went to meet it.",
             "He broke one seal in front of them. The tribunal adjourned."),
            ("Faithful Few", "Mal'Zareth's last followers are trapped in {adventure}.",
             "He broke another seal to reach them. They cheered, and then they prayed."),
            ("What Was Sealed", "Something sealed away in {adventure} shares Mal'Zareth's name.",
             "It was the part of him he locked up first. He let it out."),
            ("Ascendant Ruin", "The war that broke him ends in {adventure}. So do the last seals.",
             "He won. The cathedral did not survive it. Neither did the seals.")]
ch.look = ("a towering alien hierarch in fractured crimson and black ceremonial armour, cracked golden seals floating "
           "around his shoulders, a massive floating energy greatblade behind him", "a shattered cathedral-ship in space")
ch.final_look = "an alien hierarch with every seal broken, armour split on red-gold light, swinging a floating blade"
ch.star_motif = "a cracked golden seal with a red blade through it"
ch.relic_look = "a heavy golden seal stone split by a glowing crimson crack"

# =====================================================================================================================
# 10. Chron'Vel, the Eternal Mind: every attack is Recorded and played back at the next Round Start.
# =====================================================================================================================
REC = lambda t: grant(t, RECORDED)
ch = B.champion("chronvel", "Chron'Vel", "The Eternal Mind", VW, "an observatory at the end of time",
                "Chron'Vel is older than the Ascendancy, older perhaps than the stars it was born under. Bronze "
                "rings of celestial clockwork turn around its pale body, and every one of them is a memory. What "
                "happened once can happen again, if Chron'Vel decides it should. It usually decides it should.",
                "combo", ["swarm", "growth"], "expert", ["engine", "assault", "empower"], ASCENDANT, "spiral")
B.form("chronvel", "Chron'Vel", 4, 2, 5, [],
       "When an ally attacks: Record it. Level up: 5 Replays.",
       [ab("ally_attacks", REC("event_unit"))],
       "an ancient slender alien figure with a pale white face and deep blue robes, rotating bronze rings of "
       "celestial clockwork and star charts orbiting its body, calm glowing eyes",
       level_up=lu("replays", 5, "chronvel_2"))
B.form("chronvel_2", "Chron'Vel, Keeper of Hours", 4, 3, 6, [],
       "When an ally attacks: Record it. Round Start: Record your strongest ally. Level up: 12 Replays.",
       [ab("ally_attacks", REC("event_unit")), rs(REC("strongest_ally"))],
       "the ancient alien with its bronze clockwork rings spinning faster, ghostly blue afterimages of soldiers "
       "repeating their strikes around it",
       level_up=lu("replays", 12, "chronvel_3"))
B.form("chronvel_3", "Chron'Vel, Temporal Paradox", 4, 4, 7, ["spellshield"],
       "When an ally attacks, Record it. Round Start: Record your allies. From now on, When summoned effects "
       "happen twice.",
       [ab("ally_attacks", REC("event_unit")), rs(REC("all_allies")),
        ab("champion_levels_up", op("echo", trigger="on_summon", amount=1),
           cond=cond("event_card_is", card=X + "chronvel_3"), per_game=1)],
       "the ancient alien at the centre of a vast bronze and deep-blue clockwork of stars, two copies of the same "
       "battle overlapping around it")
B.unit("moment_recorder", "Moment Recorder", 2, 2, 2, [], "When summoned: Record your strongest other ally.",
       [ab("on_summon", REC("strongest_other_ally"))], "common",
       "a small bronze clockwork drone with a blue lens recording a soldier", subtypes=ASC)
B.spell("rewind_pulse", "Rewind Pulse", 2, "fast", "Heal an ally 3 and Record it.",
        [heal("chosen", 3), REC("chosen")], "common",
        "a wound closing backwards in a ripple of blue light, a bronze clock hand turning back", target="ally_unit")
B.spell("echo_of_yesterday", "Echo of Yesterday", 3, "slow", "Revive your most recently dead ally and Record it.",
        [op("revive", count=1), REC("summoned")], "rare",
        "a fallen warrior standing back up as a blue afterimage, bronze clock gears around him")
B.unit("bronze_sentinel", "Bronze Sentinel", 4, 3, 5, [RECORDED], "", [], "common",
       "a tall bronze clockwork sentinel with a glowing blue clock face for a chest")
B.landmark("sundial_shrine", "Sundial Shrine", 3, "Round Start: Record your strongest ally.",
           [rs(REC("strongest_ally"))], "rare", "a bronze sundial on a floating island, its shadow running backwards")
B.spell("paradox_loop", "Paradox Loop", 4, "fast", "Record your allies.", [REC("all_allies")], "rare",
        "a ring of blue light looping a whole squad back to the start of its charge")
B.spell("second_hand", "Second Hand", 1, "burst", "Grant an ally +1|+1 and Record it.",
        [perm("chosen", 1, 1), REC("chosen")], "common", "a bronze second hand ticking over a glowing warrior",
        target="ally_unit")
B.unit("clockwork_titan", "Celestial Clockwork Titan", 7, 6, 7, [], "When summoned: Record your allies.",
       [ab("on_summon", REC("all_allies"))], "epic",
       "a colossal walking orrery of bronze rings and deep-blue star glass", subtypes=ASC)
B.champion_spell("temporal_paradox", "Temporal Paradox", 5, "slow", "Record your allies and grant them +1|+1.",
                 [REC("all_allies"), perm("all_allies", 1, 1)],
                 "two overlapping copies of the same army in blue and bronze light, one a moment behind the other")
# support (8)
B.unit("hour_acolyte", "Hour Acolyte", 1, 1, 2, [], "When summoned: Record your champions.",
       [ab("on_summon", REC("ally_champions"))], "common",
       "a pale alien acolyte winding a small bronze pocket orrery", subtypes=ASC, support=True)
B.unit("bronze_chronicler", "Bronze Chronicler", 2, 2, 3, [], "Round End: Draw 1 if an ally attacked this round.",
       [re_(draw(1), cond=cmp(C("attacks_round"), ">=", 1))], "common",
       "an alien scribe writing on a scroll of bronze foil that rewinds itself", subtypes=ASC, support=True)
B.spell("stilled_moment", "Stilled Moment", 3, "fast", "Stun an enemy. Draw 1.", [stun("chosen"), draw(1)], "common",
        "an enemy soldier frozen mid-swing in a sphere of deep-blue still time", target="enemy_unit", support=True)
B.unit("deep_blue_archivist", "Deep Blue Archivist", 4, 3, 5, [], "Round Start: Record your weakest ally.",
       [rs(REC("weakest_ally"))], "common",
       "a robed alien archivist surrounded by floating blue memory crystals", subtypes=ASC, support=True)
B.spell("echoing_strike", "Echoing Strike", 3, "fast", "An ally deals its Power to an enemy. Record the ally.",
        [dmg("chosen2", {"stat": "power", "of": "chosen"}), REC("chosen")], "common",
        "a warrior's strike landing twice, the second a blue afterimage", targets=["ally_unit", "enemy_unit"],
        support=True)
B.landmark("celestial_gear", "Celestial Gear", 2, "Round Start: Grant your Recorded allies +1|+0 this round.",
           [rs(temp("all_allies", 1, 0, with_keyword=RECORDED))], "common",
           "a giant bronze gear turning slowly in the night sky", support=True)
B.unit("loop_sentinel", "Loop Sentinel", 5, 4, 6, [RECORDED], "When I strike: Record me.",
       [ab("on_strike", REC("self"))], "rare",
       "a heavy alien warrior wrapped in looping bands of blue light", subtypes=ASC, support=True)
B.spell("rewind", "Rewind", 2, "burst", "Recall an ally. Draw 1.", [op("recall", target="chosen"), draw(1)], "common",
        "a warrior pulled backwards into a blue spiral of time", target="ally_unit", support=True)
ch.deck = {X + "chronvel": 2, X + "temporal_paradox": 2, X + "clockwork_titan": 2, X + "moment_recorder": 2,
           X + "rewind_pulse": 2, X + "bronze_sentinel": 2, X + "second_hand": 2, X + "echoing_strike": 2,
           X + "hour_acolyte": 2, X + "bronze_chronicler": 2}
ch.reward_cards = [X + "echo_of_yesterday", X + "sundial_shrine", X + "paradox_loop"]
ch.stars = {
    1: S("First Record", "Game Start: Add 2 Replays toward my level-up. Round Start: Record your champions.",
         gs(ctr("replays", 2)), rs(REC("ally_champions"))),
    2: S("Pocket Orrery", "Game Start: Gain 1 mana gem and create a Second Hand in hand.",
         gs(gem(), create(X + "second_hand"))),
    3: S("Long Memory", "Round End: Record your strongest ally.", re_(REC("strongest_ally"))),
    4: S("Echo Chamber", "When a Recorded ally dies, draw 1 and Record your strongest ally.",
         ab("ally_dies", draw(1), REC("strongest_ally"), cond=cond("event_unit_has_keyword", keyword=RECORDED))),
    5: S("Synchronised Hours", "Round Start: Grant your Recorded allies +1|+1.",
         rs(perm("all_allies", 1, 1, with_keyword=RECORDED))),
    6: S("Paradox Engine", "Round End: Record your allies.", re_(REC("all_allies"))),
}
ch.sig = ("Bronze Orrery Mantle", 1, 2, ["tough"])
ch.relic = ("Celestial Hourglass", "When you summon an ally, Record it (once a round).",
            [ab("ally_summoned", REC("event_unit"), per_round=1)])
ch.mark3 = ("Mark of the Eternal Mind", "What happened once can happen again.",
            "When a Recorded ally attacks, draw 1 (once a round).",
            [ab("ally_attacks", draw(1), cond=cond("event_unit_has_keyword", keyword=RECORDED), per_round=1)])
ch.mark6 = ("Mark of the Paradox", "The battle happened twice. It ended the same way both times.",
            "When your champion attacks, Record your allies.",
            [ab("ally_attacks", REC("all_allies"), cond=CHAMP)])
ch.item = dict(slug="chrono_band", name="Chrono Band", rarity="rare", slots=["unit"],
               text="+1|+1. Round Start: Record me.", power=1, health=1, abilities=[rs(REC("self"))],
               look="a bronze wrist band with a tiny deep-blue clock face whose hands run backwards", arch="engine")
ch.level_items = level_items(("moment_recorder", "Moment Recorders", VEST), ("second_hand", "Second Hands", INSIGHT),
                             ("bronze_sentinel", "Bronze Sentinels", WHET), ("rewind_pulse", "Rewind Pulses", THRIFT),
                             ("clockwork_titan", "Clockwork Titans", PULSE))
ch.story = [("The First Memory", "Chron'Vel has forgotten something that happened in {adventure}. It never forgets.",
             "It remembered. Then it made it happen again, properly this time."),
            ("Second Time Round", "The Ascendancy lost a battle in {adventure} a thousand years ago.",
             "Chron'Vel replayed it. This time they won."),
            ("A Stopped Clock", "Time has stopped in {adventure}. Chron'Vel is the only one who noticed.",
             "It wound the clock and let time out, one second at a time."),
            ("Temporal Paradox", "The end of the war is in {adventure}. Chron'Vel has seen it twice.",
             "The third time, it changed the ending.")]
ch.look = ("an ancient slender alien figure with a pale white face and deep blue robes, rotating bronze rings of "
           "celestial clockwork orbiting its body", "an observatory of bronze and blue glass at the end of time")
ch.final_look = "an ancient alien in a vast clockwork of stars, two copies of one battle overlapping around it"
ch.star_motif = "bronze clock hands crossed over a blue star"
ch.relic_look = "a tall bronze hourglass whose blue sand flows upward"
