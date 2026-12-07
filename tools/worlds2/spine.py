"""The Worldspine: a Worlds Beyond set of ten titan champions (Thomas, 2026-12-07: "titans"). Everything about each
champion lives here: keywords, cards, forms, starting deck, stars, kit pieces, item, emblem motif and Journey stories.
tools/worlds2/build.py writes the content; spine_support.py and spine_extras.py add the rest of the set.

  Ommu (Dormant: sleeping giants grow until they attack)     Hrafa Stormstride (Footfall: attacks shake every enemy)
  Grenna Splitstone (Splinter: stone that breaks into more)  Kethra Spinecaller (Titanborn: titans lift each other)
  Uvvu, the Deep Maw (Engulf: swallow an enemy whole)        Ragna Hornbreaker (Hurl: boulders on every attack)
  Brunhar Ironhoof (Trample: Nexus strikes make him bigger)  Gaurok, the Roaring Peak (Roar: the whole army surges)
  Tiko, the Titan-Child (Growth Spurt: grows every round)    Vellka Stonewright (Assemble: builds a stone colossus)
"""
from worlds2.build import WorldSet, k, ab
from star_rewrite import (A, GS, RS, RE, S, Champ, dmg, heal, buff, temp, kw, tkw, draw, gem, ctr, summon, create, stun,
                          op, N, cmp, at_least, card_type, card_sub, has_kw)
from kits.fx import R, M3, M6

SET = WorldSet(
    "spine", "The Worldspine", 95, "paint",
    "mythic land of sleeping titans theme, mountains that are giants' backs, colossal stone faces in cliffs, storm clouds "
    "around peaks, mossy ruins, tiny villages for scale, warm dawn and storm light",
    "mythic titan theme, carved stone, moss, bronze and storm light", "horns")
W = SET
ENEMY_UP = cmp(N("enemies"), ">=", 1)
UNIT = card_type("unit")
SPELL = card_type("spell")
TITANS = {"subtype_count": "titan"}


def subs_get(sub, keyword):
    return A("ally_summoned", kw("event_unit", keyword, with_subtype=sub))


# ============================================================================================ keywords
DORMANT = W.keyword("dormant", "Dormant", "Round Start: I get +1|+1. When I attack, I wake and lose Dormant.",
                    [ab("round_start", [buff("self", 1, 1)]),
                     ab("on_attack", [op("remove_keyword", target="self", keyword=k("dormant")), ctr("wakes")])],
                    glyph="a closed stone eye with a single crack of light")
FOOTFALL = W.keyword("footfall", "Footfall", "When I attack, deal 1 to all enemies.",
                     [ab("on_attack", [dmg("all_enemies", 1), ctr("footfalls")], cond=ENEMY_UP)],
                     glyph="a giant footprint sending out shock rings")
SHARD = k("stone_shard")
SPLINTER = W.keyword("splinter", "Splinter", "Last Breath: Summon two Stone Shards.",
                     [ab("on_death", [summon(SHARD, 2), ctr("splinters")])],
                     glyph="a boulder breaking into two smaller stones")
TITANBORN = W.keyword("titanborn", "Titanborn", "When summoned: Grant your other Titans +1|+1.",
                      [ab("on_summon", [buff("other_allies", 1, 1, with_subtype="titan")])],
                      glyph="a small horn above a huge horned silhouette")
ENGULF = W.keyword("engulf", "Engulf", "When summoned: I capture the weakest enemy follower (it comes back when I leave).",
                   [ab("on_summon", [op("capture", target="weakest_enemy_follower", holder="self"), ctr("engulfs")],
                       cond=ENEMY_UP)],
                   glyph="a round gaping maw ringed with stone teeth")
HURL = W.keyword("hurl", "Hurl", "When I attack, deal 2 to the weakest enemy.",
                 [ab("on_attack", [dmg("weakest_enemy", 2), ctr("hurls")], cond=ENEMY_UP)],
                 glyph="a boulder flying in a high arc")
TRAMPLE = W.keyword("trample", "Trample", "When I attack, I get +1|+0 this round. When I strike the enemy Nexus, I get "
                    "+1|+1 for good.",
                    [ab("on_attack", [temp("self", 1, 0)]), ab("on_nexus_strike", [buff("self", 1, 1), ctr("tramples")])],
                    glyph="a hoof crushing a cracked shield")
ROAR = W.keyword("roar", "Roar", "When summoned: Grant your allies +1|+0 this round.",
                 [ab("on_summon", [temp("all_allies", 1, 0), ctr("roars")])],
                 glyph="an open roaring mouth with sound waves")
GROWTH = W.keyword("growth_spurt", "Growth Spurt", "Stacking. Round Start: I gain 1 Growth and +1|+1.",
                   [ab("round_start", [op("add_stacks", target="self", keyword=k("growth_spurt"), amount=1),
                                       buff("self", 1, 1), ctr("spurts")])],
                   stacking=True, glyph="a sprout growing from a cracked stone with an upward arrow")
ASSEMBLE = W.keyword("assemble", "Assemble", "When summoned: Grant your strongest Titan +1|+1 and count a Part.",
                     [ab("on_summon", [buff("strongest_ally", 1, 1, with_subtype="titan"), ctr("parts")])],
                     glyph="a stone gear fitting into a carved socket")


# ============================================================================================ helpers
def forms(key, name, cost, stats, kws, texts, abilities, levels, counter, subs):
    out = []
    for i in range(3):
        fid = key if i == 0 else "%s_%d" % (key, i + 1)
        c = W.unit(fid, name[i], cost, stats[i][0], stats[i][1], kws[i], texts[i], abilities[i], "epic", subs,
                   LOOKS[fid], token=i > 0, champion=True)
        if i < 2:
            c["level_up"] = {"counter": counter, "at_least": levels[i], "into": k("%s_%d" % (key, i + 2))}
        out.append(c)
    return out


LOOKS = {}

W.unit("stone_shard", "Stone Shard", 1, 1, 1, [], "", [], "common", ["elemental"],
       "a small walking chunk of basalt with glowing amber cracks, hopping over pebbles", token=True)

# ============================================================================================ 1. Ommu
LOOKS.update({
    "ommu": "a sleeping mountain with a calm stone face in its cliffs, pine forests on its shoulders and mist in its "
            "beard, one great eye just beginning to open at dawn",
    "ommu_2": "a mountain titan sitting up out of the earth, landslides pouring off its shoulders, birds bursting from its "
              "forests, villages tiny at its knees",
    "ommu_3": "a colossal mountain titan standing at full height above the clouds, its stone body covered in forests, "
              "lakes and waterfalls, the sun rising behind its head",
})
W.unit("moss_giant", "Moss Giant", 2, 1, 4, [DORMANT], "", [], "common", ["giant"],
       "a hunched giant covered in thick moss and ferns, asleep against a hillside, a fox curled on its knee")
W.unit("pebble_sprite", "Pebble Sprite", 1, 1, 2, [], "When summoned: Grant your Dormant allies +0|+2.",
       [ab("on_summon", [buff("all_allies", 0, 2, with_keyword=DORMANT)])], "common", ["elemental"],
       "a tiny glowing spirit of river pebbles tucking a blanket of moss over a sleeping stone giant")
W.unit("sleeping_hill", "Sleeping Hill", 3, 2, 5, [DORMANT, "tough"], "", [], "common", ["titan"],
       "a grassy hill with a huge stone hand and a closed eye showing through the turf, sheep grazing on it")
W.spell("awakening_tremor", "Awakening Tremor", 2, "burst", "Grant an ally +2|+2. It loses Dormant.",
        [buff("chosen", 2, 2), op("remove_keyword", target="chosen", keyword=DORMANT), ctr("wakes")], "common",
        "the ground splitting in a glowing line as something huge stirs beneath a meadow", target="ally_unit")
W.landmark("cradle_of_moss", "Cradle of Moss", 3, "Round Start: Grant your Dormant allies +1|+1.",
           [ab("round_start", [buff("all_allies", 1, 1, with_keyword=DORMANT)])], "rare",
           "a deep green valley shaped like a giant's cupped palm, mist pooling in it at dawn")
W.unit("stone_slumberer", "Stone Slumberer", 5, 4, 7, [DORMANT, "tough"], "", [], "epic", ["titan"],
       "a titan asleep on its side so long that a small village has been built along its ribs")
W.spell("the_mountain_wakes", "The Mountain Wakes", 5, "slow", "Grant your Dormant allies +3|+3. They lose Dormant.",
        [buff("all_allies", 3, 3, with_keyword=DORMANT), op("remove_keyword", target="all_allies", keyword=DORMANT),
         ctr("wakes", 2)], "epic",
        "a whole mountain range rising to its feet at sunrise, avalanches pouring from its shoulders",
        champion_spell_of=k("ommu"))
ommu = forms("ommu", ["Ommu", "Ommu, the Rising Range", "Ommu, the Mountain That Walks"], 5, [(3, 7), (6, 9), (8, 11)],
             [[DORMANT, "tough"], ["tough"], ["tough", "overwhelm"]],
             ["Round Start: Grant your other Dormant allies +0|+1. Level up: 3 allies have woken.",
              "Round Start: Grant your Dormant allies +1|+1. Level up: 8 allies have woken.",
              "Round Start: Grant all allies +1|+1."],
             [[ab("round_start", [buff("other_allies", 0, 1, with_keyword=DORMANT)])],
              [ab("round_start", [buff("all_allies", 1, 1, with_keyword=DORMANT)])],
              [ab("round_start", [buff("all_allies", 1, 1)])]],
             (3, 8), "wakes", ["titan"])
W.champion(
    key="ommu", name="Ommu", title="the Mountain That Wakes", homeland="The Long Sleep",
    desc="Ommu has slept so long that forests grew on its shoulders and villages on its knees. Every year it sleeps, it "
         "grows. The villagers pray it never wakes. The ones who know it best pray that it does.",
    look="a colossal mountain titan of grey stone, pine forests and moss on its shoulders, a calm ancient face carved in "
         "the cliffs, waterfalls for a beard, glowing amber eyes",
    forms=ommu, spell=k("the_mountain_wakes"), profile=("ramp", ["growth", "defence"], "beginner"),
    synergies=["giants", "bulwark"], subtypes=["titan"],
    deck={k("ommu"): 2, k("the_mountain_wakes"): 2, k("moss_giant"): 3, k("pebble_sprite"): 3, k("sleeping_hill"): 3,
          k("awakening_tremor"): 3, k("cradle_of_moss"): 2, k("stone_slumberer"): 2},
    ladder=[k("moss_giant"), k("awakening_tremor"), k("sleeping_hill"), k("stone_slumberer")], level5=k("cradle_of_moss"),
    relic=("seed_of_the_range", "Seed of the Range"),
    relic_look="a smooth grey stone seed with a tiny pine tree growing out of its crack, glowing amber inside",
    stars=Champ(k("champ_ommu"), ("Moss Mantle", 0, 3, ["regeneration"]), sub="titan", stars={
        1: S("Deep Slumber", "Game Start: Count 1 toward my level-up. Round Start: Grant your Dormant allies +0|+1.",
             GS(ctr("wakes", 1)), RS(buff("all_allies", 0, 1, with_keyword=DORMANT))),
        2: S("Pebble Friends", "Game Start: Gain 1 mana gem and summon a Pebble Sprite.", GS(gem(), summon(k("pebble_sprite")))),
        3: S("Deep Slumber III", "Game Start: Count 2 toward my level-up. Round Start: Grant your Dormant allies +1|+1.",
             GS(ctr("wakes", 2)), RS(buff("all_allies", 1, 1, with_keyword=DORMANT))),
        4: S("Rude Awakening", "When an ally with Dormant attacks, it gets +2|+0 this round.",
             A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw(DORMANT))),
        5: S("Living Range", "Your Titan allies have Dormant.", subs_get("titan", DORMANT)),
        6: S("The World Stands Up", "Round Start: If 6 or more allies have woken, grant all allies +2|+2 and Overwhelm.",
             RS(buff("all_allies", 2, 2), kw("all_allies", "overwhelm"), cond=at_least("wakes", 6))),
    }),
    kit=dict(
        relic=R("Round Start: Grant your Dormant allies +1|+0 and heal them 1.",
                ab("round_start", [buff("all_allies", 1, 0, with_keyword=DORMANT), heal("all_allies", 1, with_keyword=DORMANT)])),
        mark3_meta=("Mark of the Long Sleep", "Every year asleep is a year of growing."),
        mark3=M3("When you summon a Titan, grant it Dormant.",
                 ab("ally_summoned", [kw("event_unit", DORMANT)], cond=card_sub("titan"))),
        mark6=M6("Mark of the Waking Range", "When the mountain stands, the sky moves aside.",
                 "When an ally with Dormant attacks, grant your other allies +1|+1.",
                 ab("ally_attacks", [buff("other_allies", 1, 1)], cond=has_kw(DORMANT)))),
    item=dict(key="moss_cloak", name="Moss Cloak", rarity="rare", text="+0|+2 and Dormant.",
              look="a heavy cloak of living moss and tiny ferns, dew glittering on it", arch="bulwark", health=2,
              keywords=[DORMANT]),
    star_motif="a sleeping stone face in a mountainside with one amber eye opening",
    stories=[("The Long Sleep", "In {adventure} the villagers on Ommu's knees ask for one more quiet year.",
              "Ommu sleeps on. The forests on its shoulders grow a little taller."),
             ("The Tremor", "Something in {adventure} is shaking the ground to wake Ommu too early.",
              "Ommu opens one eye, and the shaking stops for good."),
             ("Moss and Stone", "In {adventure} Ommu's sleeping children must hold the line until they are ready.",
              "When they finally rise, they rise twice as tall."),
             ("The Mountain Walks", "Ommu stands up in {adventure} for the first time in a thousand years.",
              "Rivers change course, the clouds part, and the whole world feels a little smaller.")],
)

# ============================================================================================ 2. Hrafa Stormstride
LOOKS.update({
    "hrafa": "striding across a ridge of storm clouds, lightning crackling in her braided white hair, thunder rings "
             "around her bronze boots, a spear of lightning in her hand",
    "hrafa_2": "leaping between mountain peaks in a storm, every footstep sending a ring of lightning across the valley "
               "below",
    "hrafa_3": "standing at the eye of a vast hurricane, the whole sky turning around her, a hundred lightning bolts "
               "falling at once to the plains",
})
W.unit("gale_runner", "Gale Runner", 1, 2, 1, ["quick_attack"], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 1)], cond=ENEMY_UP)], "common", ["giant"],
       "a long-legged young giant sprinting across a windy plateau, grass flattened by the wind behind her")
W.unit("storm_eagle", "Storm Eagle", 2, 2, 2, [], "When summoned: Stun the weakest enemy.",
       [ab("on_summon", [stun("weakest_enemy")], cond=ENEMY_UP)], "common", ["beast"],
       "a huge eagle with lightning crackling along its wings diving out of a thundercloud")
W.unit("thunderhoof_giant", "Thunderhoof Giant", 3, 3, 4, [FOOTFALL], "", [], "common", ["giant"],
       "a giant in bronze greaves stamping a foot down, a ring of lightning bursting across the ground")
W.spell("static_charge", "Static Charge", 1, "burst", "Grant an ally +2|+0 and Footfall this round.",
        [temp("chosen", 2, 0), tkw("chosen", FOOTFALL)], "common",
        "a giant's fist crackling with blue static as it clenches", target="ally_unit")
W.landmark("thunder_drum", "Thunder Drum", 2, "Round Start: Grant your allies with Footfall +1|+0 this round.",
           [ab("round_start", [temp("all_allies", 1, 0, with_keyword=FOOTFALL)])], "rare",
           "a drum the size of a house on a mountaintop, struck by lightning with every beat")
W.unit("cloud_strider", "Cloud Strider", 5, 5, 5, [FOOTFALL, "overwhelm"], "", [], "epic", ["titan"],
       "a storm titan walking through clouds, only its legs visible below them, lightning around its knees")
W.spell("thunder_stride", "Thunder Stride", 4, "slow", "Deal 2 to all enemies. Stun the strongest enemy.",
        [dmg("all_enemies", 2), stun("strongest_enemy"), ctr("footfalls", 2)], "epic",
        "a single giant footstep landing in a valley, a dome of lightning bursting outward from it",
        champion_spell_of=k("hrafa"))
hrafa = forms("hrafa", ["Hrafa Stormstride", "Hrafa, Storm Unleashed", "Hrafa, Eye of the Hurricane"], 4,
              [(4, 4), (5, 5), (7, 6)],
              [[FOOTFALL], [FOOTFALL, "quick_attack"], [FOOTFALL, "quick_attack", "overwhelm"]],
              ["Level up: your Footfalls have struck 4 times.",
               "When I attack, Stun the weakest enemy. Level up: your Footfalls have struck 10 times.",
               "When I attack, Stun the weakest and the strongest enemy and deal 1 to the enemy Nexus."],
              [[], [ab("on_attack", [stun("weakest_enemy")], cond=ENEMY_UP)],
               [ab("on_attack", [stun("weakest_enemy"), stun("strongest_enemy"), dmg("enemy_nexus", 1)])]],
              (4, 10), "footfalls", ["titan"])
W.champion(
    key="hrafa", name="Hrafa Stormstride", title="Titan of Thunder", homeland="The High Ridges",
    desc="Hrafa never walks anywhere quietly. Every step she takes is a thunderclap, and the plains below the ridges have "
         "learned to look up when the ground starts to hum.",
    look="a tall storm giantess with long braided white hair crackling with lightning, grey-blue skin, bronze armour and "
         "boots ringed with thunder, a spear of lightning",
    forms=hrafa, spell=k("thunder_stride"), profile=("aggro", ["removal"], "beginner"),
    synergies=["assault", "removal"], subtypes=["titan"],
    deck={k("hrafa"): 2, k("thunder_stride"): 2, k("gale_runner"): 3, k("storm_eagle"): 3, k("thunderhoof_giant"): 3,
          k("static_charge"): 3, k("thunder_drum"): 2, k("cloud_strider"): 2},
    ladder=[k("gale_runner"), k("static_charge"), k("thunderhoof_giant"), k("cloud_strider")], level5=k("thunder_drum"),
    relic=("thunder_bell", "Thunder Bell"),
    relic_look="a bronze bell with a lightning bolt for a clapper, humming with static",
    stars=Champ(k("champ_hrafa"), ("Stormstride Boots", 2, 1, ["quick_attack"]), sub="titan", stars={
        1: S("Rolling Thunder", "Game Start: Count 1 toward my level-up. Round Start: Deal 1 to the weakest enemy.",
             GS(ctr("footfalls", 1)), RS(dmg("weakest_enemy", 1), cond=ENEMY_UP)),
        2: S("Eagle Call", "Game Start: Gain 1 mana gem and create a Static Charge in hand.", GS(gem(), create(k("static_charge")))),
        3: S("Rolling Thunder III", "Game Start: Count 2 toward my level-up. Round Start: Deal 1 to the weakest and the strongest enemy.",
             GS(ctr("footfalls", 2)), RS(dmg("weakest_enemy", 1), dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        4: S("Aftershock", "When an ally with Footfall attacks, Stun the weakest enemy.",
             A("ally_attacks", stun("weakest_enemy"), cond=[has_kw(FOOTFALL), ENEMY_UP])),
        5: S("Storm Host", "Your Titan allies have Footfall.", subs_get("titan", FOOTFALL)),
        6: S("Endless Storm", "Round Start: If your Footfalls have struck 8 or more times, deal 2 to all enemies and Stun "
             "the strongest enemy.",
             RS(dmg("all_enemies", 2), stun("strongest_enemy"), cond=[at_least("footfalls", 8), ENEMY_UP])),
    }),
    kit=dict(
        relic=R("When an ally with Footfall attacks, deal 1 to the enemy Nexus.",
                ab("ally_attacks", [dmg("enemy_nexus", 1)], cond=has_kw(FOOTFALL))),
        mark3_meta=("Mark of the Stormstride", "Every step a thunderclap."),
        mark3=M3("When you summon a Titan, grant it Footfall.",
                 ab("ally_summoned", [kw("event_unit", FOOTFALL)], cond=card_sub("titan"))),
        mark6=M6("Mark of the Hurricane", "The plains learn to look up.",
                 "Round Start: Grant your allies with Footfall +1|+1 and Quick Attack this round.",
                 ab("round_start", [temp("all_allies", 1, 1, with_keyword=FOOTFALL),
                                    tkw("all_allies", "quick_attack", with_keyword=FOOTFALL)]))),
    item=dict(key="thunder_greaves", name="Thunder Greaves", rarity="rare", text="+1|+0 and Footfall.",
              look="a pair of bronze greaves etched with lightning, sparks dancing between them", arch="assault", power=1,
              keywords=[FOOTFALL]),
    star_motif="a bronze boot print ringed with crackling blue lightning",
    stories=[("The Humming Ground", "In {adventure} the ground hums, and Hrafa follows the sound.",
              "She finds an old storm drum and beats it once. The whole valley answers."),
             ("Footfall", "Hrafa must cross {adventure} without stopping once.",
              "Her footprints are still smoking when the sun comes up."),
             ("The Eagle's Nest", "Storm eagles are falling from the sky over {adventure}.",
              "Hrafa calms the storm that threw them, and the eagles follow her home."),
             ("Eye of the Hurricane", "Hrafa walks into the heart of the great storm over {adventure}.",
              "When she walks out, the storm walks with her.")],
)

# ============================================================================================ 3. Grenna Splitstone
LOOKS.update({
    "grenna": "a cracked basalt colossus woman held together by glowing amber seams, shards of stone orbiting her, "
              "standing in a quarry",
    "grenna_2": "a basalt giantess breaking apart mid-stride, every falling shard landing as a small stone warrior",
    "grenna_3": "a towering colossus made of a thousand floating stone shards in the shape of a woman, an army of "
                "little stone figures at her feet",
})
W.unit("basalt_golem", "Basalt Golem", 2, 2, 2, [SPLINTER], "", [], "common", ["elemental"],
       "a squat black basalt golem with glowing cracks running all over its body")
W.unit("shard_thrower", "Shard Thrower", 1, 1, 2, [], "When summoned: Summon a Stone Shard.",
       [ab("on_summon", [summon(SHARD)])], "common", ["giant"],
       "a young giant tossing sharp stone shards like skipping stones across a quarry pool")
W.unit("cracked_colossus", "Cracked Colossus", 4, 4, 4, [SPLINTER, "tough"], "", [], "common", ["titan"],
       "a stone colossus with a huge crack down its chest, light pouring out of it")
W.spell("splitstone", "Splitstone", 1, "burst", "Kill an ally. Summon two Stone Shards. Draw 1.",
        [op("kill", target="chosen"), summon(SHARD, 2), ctr("splinters"), draw(1)], "common",
        "a chisel striking the exact point where a stone statue splits cleanly in two", target="ally_unit")
W.landmark("shard_quarry", "Shard Quarry", 2, "Round Start: Summon a Stone Shard.",
           [ab("round_start", [summon(SHARD)])], "rare",
           "a deep quarry of glowing black stone where small shards climb out of the rubble by themselves")
W.unit("rockslide_titan", "Rockslide Titan", 5, 5, 5, [SPLINTER], "When summoned: Grant your Stone Shards +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_subtype="elemental")])], "epic", ["titan"],
       "a titan made of a moving landslide, boulders tumbling and reforming as it walks")
W.spell("shattering_blow", "Shattering Blow", 3, "fast", "Kill an ally. Summon three Stone Shards. Grant your Stone Shards +1|+0.",
        [op("kill", target="chosen"), summon(SHARD, 3), buff("all_allies", 1, 0, with_subtype="elemental"),
         ctr("splinters")], "epic",
        "a stone fist smashing down on a boulder that bursts into a dozen glowing shards", target="ally_unit",
        champion_spell_of=k("grenna"))
grenna = forms("grenna", ["Grenna Splitstone", "Grenna, the Breaking Stone", "Grenna, the Shattered Colossus"], 3,
               [(3, 4), (5, 5), (6, 7)],
               [[SPLINTER], [SPLINTER, "tough"], [SPLINTER, "tough"]],
               ["When an ally with Splinter dies, grant me +1|+1. Level up: 4 allies have Splintered.",
                "When an ally with Splinter dies, grant your allies +1|+0 this round. Level up: 12 allies have Splintered.",
                "When an ally with Splinter dies, grant your allies +1|+1."],
               [[ab("ally_dies", [buff("self", 1, 1)], cond=has_kw(SPLINTER))],
                [ab("ally_dies", [temp("all_allies", 1, 0)], cond=has_kw(SPLINTER))],
                [ab("ally_dies", [buff("all_allies", 1, 1)], cond=has_kw(SPLINTER))]],
               (4, 12), "splinters", ["titan"])
W.champion(
    key="grenna", name="Grenna Splitstone", title="the Shattered Colossus", homeland="The Black Quarries",
    desc="Grenna was carved for a war that ended before she woke. She has been breaking ever since, and every piece of "
         "her that falls gets up and keeps fighting.",
    look="a colossal woman of black basalt cracked all over, glowing amber light in the seams, shards of stone orbiting "
         "her shoulders, a calm stern face",
    forms=grenna, spell=k("shattering_blow"), profile=("midrange", ["swarm", "sacrifice"], "intermediate"),
    synergies=["swarm", "death"], subtypes=["titan"],
    deck={k("grenna"): 2, k("shattering_blow"): 2, k("basalt_golem"): 3, k("shard_thrower"): 3, k("cracked_colossus"): 3,
          k("splitstone"): 3, k("shard_quarry"): 2, k("rockslide_titan"): 2},
    ladder=[k("basalt_golem"), k("splitstone"), k("shard_thrower"), k("cracked_colossus")], level5=k("rockslide_titan"),
    relic=("amber_seam", "Amber Seam"),
    relic_look="a glowing strip of amber poured into a crack in black stone, warm light inside",
    stars=Champ(k("champ_grenna"), ("Basalt Heart", 1, 2, ["tough"]), sub="elemental", stars={
        1: S("Fault Lines", "Game Start: Count 1 toward my level-up. Round Start: Summon a Stone Shard.",
             GS(ctr("splinters", 1)), RS(summon(SHARD))),
        2: S("Quarry Gift", "Game Start: Gain 1 mana gem and create a Shatterpoint in hand.", GS(gem(), create(k("splitstone")))),
        3: S("Fault Lines III", "Game Start: Count 2 toward my level-up. Round Start: Summon a Stone Shard and grant your "
             "Stone Shards +1|+0.", GS(ctr("splinters", 2)),
             RS(summon(SHARD), buff("all_allies", 1, 0, with_subtype="elemental"))),
        4: S("Shards Remember", "When a Stone Shard dies, grant your strongest ally +1|+1.",
             A("ally_dies", buff("strongest_ally", 1, 1), cond={"type": "event_card_is", "card": SHARD})),
        5: S("Broken Army", "Your Elemental allies have Splinter.", subs_get("elemental", SPLINTER)),
        6: S("A Thousand Pieces", "Round End: Summon a Stone Shard for each 3 allies that have Splintered this game.",
             RE(summon(SHARD, {"div": [{"counter": "splinters"}, 3]}))),
    }),
    kit=dict(
        relic=R("When an ally with Splinter dies, grant your Stone Shards +1|+0.",
                ab("ally_dies", [buff("all_allies", 1, 0, with_subtype="elemental")], cond=has_kw(SPLINTER))),
        mark3_meta=("Mark of the Split Stone", "Every piece keeps fighting."),
        mark3=M3("When you summon a Stone Shard, grant it +0|+1.",
                 ab("ally_summoned", [buff("event_unit", 0, 1)], cond={"type": "event_card_is", "card": SHARD})),
        mark6=M6("Mark of the Shattered Colossus", "She was never whole, and never weaker for it.",
                 "When an ally with Splinter dies, summon a Stone Shard and grant it Splinter.",
                 ab("ally_dies", [summon(SHARD), kw("summoned", SPLINTER)], cond=has_kw(SPLINTER)))),
    item=dict(key="faultline_core", name="Faultline Core", rarity="rare", text="+1|+1 and Splinter.",
              look="a fist-sized basalt core with glowing amber fractures", arch="swarm", power=1, health=1,
              keywords=[SPLINTER]),
    star_motif="a black stone splitting into glowing amber shards",
    stories=[("The War That Ended", "Grenna wakes in {adventure} to find her war long over.",
              "She decides to fight for the people who live there now."),
             ("Pieces", "In {adventure} Grenna must break to win.",
              "Every shard that falls gets up again, and the field fills with stone soldiers."),
             ("The Quarry", "Someone in {adventure} is mining Grenna's fallen pieces.",
              "She gets them back, and gives the miners a better quarry."),
             ("The Shattered Colossus", "Grenna breaks completely in {adventure}, on purpose.",
              "A thousand shards rise as one, taller than she ever was.")],
)

# ============================================================================================ 4. Kethra Spinecaller
LOOKS.update({
    "kethra": "a small fierce woman in hide and bone standing on a titan's spine, blowing a huge curved horn, giants "
              "rising out of the mist behind her",
    "kethra_2": "riding on the head of a walking titan, horn raised, a herd of titans following through a canyon",
    "kethra_3": "standing on a cliff with her horn as dozens of titans of every size kneel in a vast valley before her",
})
W.unit("horn_singer", "Horn Singer", 1, 1, 2, [], "When summoned: Draw a Titan.",
       [ab("on_summon", [draw(1, subtype="titan")])], "common", ["acolyte"],
       "a young horn singer in bone beads blowing a small curved horn on a misty ridge")
W.unit("titan_calf", "Titan Calf", 2, 2, 3, [TITANBORN], "", [], "common", ["titan"],
       "a young titan the size of a house lumbering after its herd, moss sprouting on its back")
W.spell("call_of_the_horn", "Call of the Horn", 1, "burst", "Draw a Titan. Your Titans in hand cost 1 less.",
        [draw(1, subtype="titan"), op("reduce_cost", cards="hand_subtype:titan", amount=1)], "common",
        "a great horn of bone sounding over a valley, the mist parting to show huge shapes")
W.landmark("titan_road", "Titan Road", 2, "When you summon a Titan, grant it +2|+2.",
           [ab("ally_summoned", [buff("event_unit", 2, 2)], cond=card_sub("titan"))], "rare",
           "an ancient road of enormous footprints pressed deep into stone, leading over the mountains")
W.unit("spine_titan", "Spine Titan", 5, 5, 6, [TITANBORN], "", [], "common", ["titan"],
       "a titan with a ridge of stone spines along its back, carrying a village of tents on them")
W.unit("elder_titan", "Elder Titan", 7, 8, 8, [TITANBORN, "overwhelm"], "", [], "epic", ["titan"],
       "an ancient grey titan with a beard of vines walking slowly through clouds")
W.spell("great_calling", "The Great Calling", 6, "slow", "Summon a Spine Titan. Grant your Titans +1|+1.",
        [summon(k("spine_titan")), buff("all_allies", 1, 1, with_subtype="titan"), ctr("titans")], "epic",
        "a horn blast echoing across a whole continent as titans rise from every mountain at once",
        champion_spell_of=k("kethra"))
kethra = forms("kethra", ["Kethra Spinecaller", "Kethra, Herd-Leader", "Kethra, Voice of the Titans"], 2,
               [(1, 3), (2, 4), (3, 5)],
               [[TITANBORN], [TITANBORN, "tough"], [TITANBORN, "tough"]],
               ["When you summon a Titan, count it. Level up: you've summoned 4 Titans.",
                "When you summon a Titan, grant it +1|+1. Level up: you've summoned 10 Titans.",
                "When you summon a Titan, grant it +2|+2 and draw 1 (once a round)."],
               [[ab("ally_summoned", [ctr("titans")], cond=card_sub("titan"))],
                [ab("ally_summoned", [buff("event_unit", 1, 1), ctr("titans")], cond=card_sub("titan"))],
                [ab("ally_summoned", [buff("event_unit", 2, 2), ctr("titans")], cond=card_sub("titan")),
                 ab("ally_summoned", [draw(1)], cond=card_sub("titan"), per_round=1)]],
               (4, 10), "titans", ["acolyte"])
W.champion(
    key="kethra", name="Kethra Spinecaller", title="the Titan-Caller", homeland="The Herd Roads",
    desc="Kethra is the smallest person in her tribe and the only one the titans listen to. When she blows her horn, "
         "mountains turn around.",
    look="a small fierce woman with braided red hair, tanned skin painted with white clay lines, hide and bone armour, "
         "a huge curved horn of carved bone on her back",
    forms=kethra, spell=k("great_calling"), profile=("ramp", ["growth", "swarm"], "intermediate"),
    synergies=["giants", "empower"], subtypes=["acolyte"],
    deck={k("kethra"): 2, k("great_calling"): 2, k("horn_singer"): 3, k("titan_calf"): 3, k("call_of_the_horn"): 3,
          k("spine_titan"): 3, k("titan_road"): 2, k("elder_titan"): 2},
    ladder=[k("titan_calf"), k("call_of_the_horn"), k("horn_singer"), k("spine_titan")], level5=k("titan_road"),
    relic=("bone_horn", "Bone Horn of the Herd"),
    relic_look="a huge curved horn of carved white bone wrapped in red leather, painted with titan figures",
    stars=Champ(k("champ_kethra"), ("Herd Horn", 1, 2, ["tough"]), sub="titan", stars={
        1: S("First Call", "Game Start: Count 1 toward my level-up. Round Start: Grant your Titans +0|+1.",
             GS(ctr("titans", 1)), RS(buff("all_allies", 0, 1, with_subtype="titan"))),
        2: S("Young Herd", "Game Start: Gain 1 mana gem and summon a Titan Calf.", GS(gem(), summon(k("titan_calf")))),
        3: S("First Call III", "Game Start: Count 2 toward my level-up. Round Start: Grant your Titans +1|+1.",
             GS(ctr("titans", 2)), RS(buff("all_allies", 1, 1, with_subtype="titan"))),
        4: S("Answer the Horn", "When you summon a Titan, your Titans in hand cost 1 less.",
             A("ally_summoned", op("reduce_cost", cards="hand_subtype:titan", amount=1), cond=card_sub("titan"))),
        5: S("Herd Blood", "Your Titan allies have Titanborn.", subs_get("titan", TITANBORN)),
        6: S("The Great Migration", "Round Start: If you have 3 or more Titans, summon a Spine Titan, then grant your "
             "Titans +2|+2 and Overwhelm.",
             RS(summon(k("spine_titan")), buff("all_allies", 2, 2, with_subtype="titan"),
                kw("all_allies", "overwhelm", with_subtype="titan"), cond=cmp(TITANS, ">=", 3))),
    }),
    kit=dict(
        relic=R("When you summon a Titan, heal your Nexus 2.",
           {'trigger': 'ally_summoned', 'effects': [{'op': 'heal', 'target': 'own_nexus', 'amount': 2}], 'conditions': [{'type': 'event_card_subtype', 'subtype': 'titan'}]}),
        mark3_meta=("Mark of the Titan-Caller", "The smallest voice the mountains listen to."),
        mark3=M3("Round Start: Your Titans in hand cost 1 less.", ab("round_start", [op("reduce_cost", cards="hand_subtype:titan", amount=1)])),
        mark6=M6("Mark of the Great Herd", "When she calls, the horizon answers.",
                 "When you summon a Titan, grant all allies +1|+1.",
           {'trigger': 'ally_summoned', 'effects': [{'op': 'buff', 'target': 'all_allies', 'power': 1, 'health': 1, 'duration': 'permanent'}], 'conditions': [{'type': 'event_card_subtype', 'subtype': 'titan'}]})),
    item=dict(key="herd_bells", name="Herd Bells", rarity="rare", text="+1|+1 and Titanborn.",
              look="a string of heavy bronze bells sized for a titan's neck", arch="empower", power=1, health=1,
              keywords=[TITANBORN]),
    star_motif="a curved bone horn sounding over a huge horned silhouette",
    stories=[("The Lost Calf", "A titan calf has wandered into {adventure}.",
              "Kethra finds it, sings to it, and walks it home on her shoulders, well, beside it."),
             ("The Horn", "In {adventure} Kethra must call titans through enemy lines.",
              "They come, one after another, until the enemy runs out of lines."),
             ("Herd Roads", "Hunters in {adventure} are laying traps on the titan roads.",
              "Kethra clears the roads, and the herd walks through without breaking stride."),
             ("Voice of the Titans", "Kethra blows the great horn in {adventure}.",
              "Every mountain on the horizon turns its head to listen.")],
)

# ============================================================================================ 5. Uvvu, the Deep Maw
LOOKS.update({
    "uvvu": "a whale-sized cave beast crawling out of a canyon, its mouth ringed with stalactite teeth, a glowing lure "
            "dangling over its head in the dark",
    "uvvu_2": "a vast cave beast opening its jaws wide in an underground lake, the glow of its lure lighting a whole "
              "cavern",
    "uvvu_3": "a cave beast so huge its open mouth is the entrance to a mountain cave, a whole army walking unaware "
              "toward the glowing lure",
})
W.unit("glowworm_lure", "Glowworm Lure", 1, 2, 2, [], "When summoned: The strongest enemy gets -1|-0 this round.",
       [ab("on_summon", [temp("strongest_enemy", -1, 0)], cond=ENEMY_UP)], "common", ["beast"],
       "a glowing blue worm dangling on a silk thread in a pitch-black cave")
W.unit("cave_lurker", "Cave Lurker", 3, 2, 3, [ENGULF], "", [], "common", ["beast"],
       "a pale eyeless cave creature with an enormous mouth waiting under a ledge")
W.unit("maw_spawn", "Maw Spawn", 2, 2, 3, [], "When summoned: Grant your allies with Engulf +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_keyword=ENGULF)])], "common", ["beast"],
       "a small round cave beast that is mostly teeth, waddling after a bigger one")
W.spell("into_the_maw", "Into the Maw", 4, "slow", "Your strongest ally captures an enemy (it comes back when your ally leaves).",
        [op("capture", target="chosen", holder="strongest_ally"), ctr("engulfs")], "rare",
        "a huge jaw of stone teeth closing around a terrified knight in a dark cavern", target="enemy_unit")
W.landmark("sunless_lake", "Sunless Lake", 2, "Round Start: Grant your allies with Engulf +1|+1.",
           [ab("round_start", [buff("all_allies", 1, 1, with_keyword=ENGULF)])], "rare",
           "a black underground lake lit only by glowing lures drifting under the surface")
W.unit("deep_horror", "Deep Horror", 6, 6, 7, [ENGULF, "tough"], "", [], "epic", ["beast"],
       "a cave beast the size of a church rising out of a sinkhole, its lure glowing like a moon")
W.spell("deep_hunger", "Deep Hunger", 3, "fast", "Grant your allies with Engulf +2|+2. Deal 2 to the strongest enemy.",
        [buff("all_allies", 2, 2, with_keyword=ENGULF), dmg("strongest_enemy", 2), ctr("engulfs")], "epic",
        "a giant maw opening in the dark with a rumbling growl, glowing drool falling", champion_spell_of=k("uvvu"))
uvvu = forms("uvvu", ["Uvvu, the Deep Maw", "Uvvu, Hunger Below", "Uvvu, the Mouth of the World"], 5,
             [(4, 6), (6, 8), (8, 10)],
             [[ENGULF], [ENGULF, "tough"], [ENGULF, "tough", "overwhelm"]],
             ["Level up: you've Engulfed 3 enemies.",
              "Round Start: Grant me +1|+1 for each enemy I've captured. Level up: you've Engulfed 8 enemies.",
              "Round Start: Capture the weakest enemy follower."],
             [[], [ab("round_start", [buff("self", 1, 1)], cond=at_least("engulfs", 1))],
              [ab("round_start", [op("capture", target="weakest_enemy_follower", holder="self"), ctr("engulfs")],
                  cond=ENEMY_UP)]],
             (3, 8), "engulfs", ["beast"])
W.champion(
    key="uvvu", name="Uvvu", title="the Deep Maw", homeland="The Sunless Deep",
    desc="Under the Worldspine there are caves so deep the titans themselves will not enter them. Uvvu lives at the bottom, "
         "and it is always, always hungry.",
    look="an enormous cave beast with rough grey hide, a mouth ringed with stalactite teeth, tiny pale eyes and a long "
         "glowing blue lure hanging over its head",
    forms=uvvu, spell=k("deep_hunger"), profile=("control", ["removal", "growth"], "intermediate"),
    synergies=["removal", "giants"], subtypes=["beast"],
    deck={k("uvvu"): 2, k("deep_hunger"): 2, k("glowworm_lure"): 3, k("maw_spawn"): 3, k("cave_lurker"): 3,
          k("into_the_maw"): 3, k("sunless_lake"): 2, k("deep_horror"): 2},
    ladder=[k("glowworm_lure"), k("into_the_maw"), k("maw_spawn"), k("cave_lurker")], level5=k("deep_horror"),
    relic=("glowing_lure", "Glowing Lure"),
    relic_look="a long glowing blue lure on a fleshy stalk, light pulsing slowly in the dark",
    stars=Champ(k("champ_uvvu"), ("Stalactite Fangs", 2, 1, ["tough"]), sub="beast", stars={
        1: S("Patient Hunger", "Game Start: Count 1 toward my level-up. Round Start: The strongest enemy gets -1|-0 this round.",
             GS(ctr("engulfs", 1)), RS(temp("strongest_enemy", -1, 0), cond=ENEMY_UP)),
        2: S("Lure Light", "Game Start: Gain 1 mana gem and summon a Glowworm Lure.", GS(gem(), summon(k("glowworm_lure")))),
        3: S("Patient Hunger III", "Game Start: Count 2 toward my level-up. Round Start: The strongest enemy gets -2|-0 "
             "this round.", GS(ctr("engulfs", 2)), RS(temp("strongest_enemy", -2, 0), cond=ENEMY_UP)),
        4: S("Full Belly", "When an ally with Engulf is summoned, heal your Nexus 2 and grant it +1|+1.",
             A("ally_summoned", heal("own_nexus", 2), buff("event_unit", 1, 1), cond=has_kw(ENGULF))),
        5: S("Many Mouths", "Your Beast allies have Engulf.", subs_get("beast", ENGULF)),
        6: S("Swallow the World", "Round Start: If you've Engulfed 6 or more enemies, your strongest ally captures the "
             "strongest enemy follower.",
             RS(op("capture", target="strongest_enemy_follower", holder="strongest_ally"), ctr("engulfs"),
                cond=[at_least("engulfs", 6), ENEMY_UP])),
    }),
    kit=dict(
        relic=R("When you summon an ally with Engulf, grant it +1|+1 and Tough.",
                ab("ally_summoned", [buff("event_unit", 1, 1), kw("event_unit", "tough")], cond=has_kw(ENGULF))),
        mark3_meta=("Mark of the Deep Maw", "Always, always hungry."),
        mark3=M3("When you summon a Beast, the strongest enemy gets -1|-0 this round.",
                 ab("ally_summoned", [temp("strongest_enemy", -1, 0)], cond=[card_sub("beast"), ENEMY_UP])),
        mark6=M6("Mark of the Mouth Below", "The deepest cave has teeth.",
                 "Round End: Grant your allies with Engulf +2|+2.",
                 ab("round_end", [buff("all_allies", 2, 2, with_keyword=ENGULF)]))),
    item=dict(key="cave_jaw", name="Cave Jaw", rarity="rare", text="+1|+1 and Engulf.",
              look="a huge jawbone lined with stalactite teeth, glowing faintly blue", arch="removal", power=1, health=1,
              keywords=[ENGULF]),
    star_motif="a gaping stone maw beneath a single glowing blue lure",
    stories=[("The Lure", "A strange blue light is drawing travellers into {adventure}.",
              "Uvvu has eaten very well. The travellers come back out, eventually."),
             ("Hunger Below", "In {adventure} Uvvu must swallow its enemies one at a time.",
              "By the end there is nobody left to swallow, and Uvvu is enormous."),
             ("The Other Maw", "Another deep beast has claimed the caves of {adventure}.",
              "Uvvu settles the matter with one bite."),
             ("The Mouth of the World", "Uvvu climbs up into {adventure} for the first time.",
              "The sun is too bright, the land is too flat, and everything looks delicious.")],
)

# ============================================================================================ 6. Ragna Hornbreaker
LOOKS.update({
    "ragna": "a horned giantess winding up to throw a house-sized boulder, dust and gravel trailing from it, on a rocky "
             "hillside",
    "ragna_2": "a horned giantess hurling two boulders at once from a cliff top, an enemy fort below already cracked",
    "ragna_3": "a horned titaness tearing the top off a mountain to throw it, the sky dark with flying rocks",
})
BOULDER = k("boulder")
W.spell("boulder", "Boulder", 1, "burst", "Deal 2 to an enemy.", [dmg("chosen", 2), ctr("hurls")], "common",
        "a huge round boulder in mid-flight trailing dust against the sky", target="enemy_unit", token=True)
W.unit("rock_tosser", "Rock Tosser", 2, 2, 2, [HURL], "", [], "common", ["giant"],
       "a young giant juggling three rocks and grinning, one already flying off to the side")
W.unit("mountain_sling", "Mountain Slinger", 3, 3, 3, [], "When summoned: Create a Boulder in hand.",
       [ab("on_summon", [create(BOULDER)])], "common", ["giant"],
       "a giant with a sling made of a ship's sail whirling a boulder overhead")
W.unit("hill_giant", "Hill Giant", 4, 4, 5, [HURL, "tough"], "", [], "common", ["giant"],
       "a craggy hill giant with a club made of a pine trunk, picking up a boulder with one hand")
W.landmark("boulder_field", "Boulder Field", 2, "Round Start: Create a Boulder in hand.",
           [ab("round_start", [create(BOULDER)])], "rare",
           "a high meadow scattered with perfectly round boulders, each one sized for a giant's hand")
W.spell("avalanche", "Avalanche", 5, "slow", "Deal 3 to all enemies.", [dmg("all_enemies", 3), ctr("hurls")], "epic",
        "a mountainside of snow and rocks crashing down onto a pass")
W.spell("skybreaker_throw", "Skybreaker Throw", 3, "fast", "Deal 4 to an enemy. Create a Boulder in hand.",
        [dmg("chosen", 4), create(BOULDER), ctr("hurls")], "epic",
        "a mountain-sized boulder arcing across a red sky toward a distant fortress", target="enemy_unit",
        champion_spell_of=k("ragna"))
ragna = forms("ragna", ["Ragna Hornbreaker", "Ragna, Cliff-Hurler", "Ragna, Breaker of Mountains"], 4,
              [(4, 5), (5, 6), (7, 7)],
              [[HURL], [HURL, "tough"], [HURL, "tough", "overwhelm"]],
              ["Level up: you've Hurled 5 times.",
               "When I attack, create a Boulder in hand. Level up: you've Hurled 14 times.",
               "Your Hurls deal 4. When I attack, create a Boulder in hand."],
              [[], [ab("on_attack", [create(BOULDER)])],
               [ab("on_attack", [create(BOULDER), dmg("weakest_enemy", 2)], cond=ENEMY_UP)]],
              (5, 14), "hurls", ["titan"])
W.champion(
    key="ragna", name="Ragna Hornbreaker", title="the Boulder-Thrower", homeland="The Broken Peaks",
    desc="The Broken Peaks are not broken by weather. Ragna has been throwing pieces of them at her enemies for three "
         "hundred years, and she has very good aim.",
    look="a muscular horned giantess with grey-green skin, curling ram horns, a braided dark beard of moss, leather and "
         "fur armour, a boulder held in one hand",
    forms=ragna, spell=k("skybreaker_throw"), profile=("midrange", ["removal"], "beginner"),
    synergies=["removal", "giants"], subtypes=["titan"],
    deck={k("ragna"): 2, k("skybreaker_throw"): 2, k("rock_tosser"): 3, k("mountain_sling"): 3, k("hill_giant"): 3,
          k("avalanche"): 2, k("boulder_field"): 2, k("boulder"): 3},
    ladder=[k("rock_tosser"), k("boulder"), k("mountain_sling"), k("hill_giant")], level5=k("avalanche"),
    relic=("throwing_stone", "First Throwing Stone"),
    relic_look="a smooth egg-shaped boulder worn shiny by a giant's grip, notched with tally marks",
    stars=Champ(k("champ_ragna"), ("Horned Helm", 1, 2, ["challenger"]), sub="giant", stars={
        1: S("Warm-Up Throw", "Game Start: Count 1 toward my level-up. Round Start: Deal 1 to the weakest enemy.",
             GS(ctr("hurls", 1)), RS(dmg("weakest_enemy", 1), cond=ENEMY_UP)),
        2: S("Pocket Rock", "Game Start: Gain 1 mana gem and create a Boulder in hand.", GS(gem(), create(BOULDER))),
        3: S("Warm-Up Throw III", "Game Start: Count 2 toward my level-up. Round Start: Deal 2 to the weakest enemy.",
             GS(ctr("hurls", 2)), RS(dmg("weakest_enemy", 2), cond=ENEMY_UP)),
        4: S("Rebound", "When an ally with Hurl attacks, deal 1 to the strongest enemy too.",
             A("ally_attacks", dmg("strongest_enemy", 1), cond=[has_kw(HURL), ENEMY_UP])),
        5: S("Giant Arms", "Your Giant allies have Hurl.", subs_get("giant", HURL)),
        6: S("Rain of Mountains", "Round Start: If you've Hurled 10 or more times, deal 2 to all enemies.",
             RS(dmg("all_enemies", 2), cond=[at_least("hurls", 10), ENEMY_UP])),
    }),
    kit=dict(
        relic=R("When an ally with Hurl attacks, grant it +1|+0 this round.",
                ab("ally_attacks", [temp("event_unit", 1, 0)], cond=has_kw(HURL))),
        mark3_meta=("Mark of the Hornbreaker", "Very good aim, and plenty of mountains."),
        mark3=M3("When you summon a Giant, create a Boulder in hand.",
                 ab("ally_summoned", [create(BOULDER)], cond=card_sub("giant"))),
        mark6=M6("Mark of the Broken Peaks", "Every peak is a weapon.",
                 "Round Start: Reduce the cost of spells in your hand by 1.",
                 ab("round_start", [op("reduce_cost", cards="hand_spells", amount=1)]))),
    item=dict(key="sling_strap", name="Sling Strap", rarity="rare", text="+1|+0 and Hurl.",
              look="a thick leather sling strap sized for a giant, a boulder still in its pouch", arch="removal", power=1,
              keywords=[HURL]),
    star_motif="a boulder flying in a high arc over a broken mountain peak",
    stories=[("Good Aim", "Ragna must clear a pass in {adventure} from a very long way off.",
              "Three throws. The pass is clear, and so is the valley behind it."),
             ("The Broken Peaks", "Someone in {adventure} wants to stop Ragna breaking mountains.",
              "She agrees to stop, after one last throw."),
             ("Rock Tossers", "Young giants in {adventure} want to learn to throw.",
              "Ragna teaches them, and the next village over gets a new lake."),
             ("Breaker of Mountains", "Ragna lifts a whole mountain in {adventure}.",
              "She does not throw it. Everyone gets the message anyway.")],
)

# ============================================================================================ 7. Brunhar Ironhoof
LOOKS.update({
    "brunhar": "a bull-headed titan with iron hooves charging through a stone wall, sparks flying off his hooves, dust "
               "everywhere",
    "brunhar_2": "a bull-headed titan stampeding across a burning plain, a herd of iron-hoofed beasts thundering behind",
    "brunhar_3": "a bull-headed titan the size of a mountain crashing through a city wall, the ground cracking for miles",
})
W.unit("stampede_calf", "Stampede Calf", 1, 2, 2, [TRAMPLE], "", [], "common", ["beast"],
       "a young iron-hoofed bull calf charging with its head down, kicking up sparks")
W.unit("iron_bull", "Iron Bull", 3, 3, 4, [TRAMPLE, "overwhelm"], "", [], "common", ["beast"],
       "a huge bull with iron hooves and horns tipped in bronze, steam snorting from its nose")
W.unit("herd_leader", "Herd Leader", 4, 4, 4, [TRAMPLE], "When summoned: Grant your other allies Trample.",
       [ab("on_summon", [kw("other_allies", TRAMPLE)])], "rare", ["beast"],
       "a scarred old bull standing at the front of a stampeding herd, bellowing")
W.spell("war_horn", "War Horn", 2, "burst", "Grant an ally +2|+1 and Overwhelm this round.",
        [temp("chosen", 2, 1), tkw("chosen", "overwhelm")], "common",
        "a horn of iron blown by a giant on horseback, the sound shaking dust from the hills", target="ally_unit")
W.landmark("trampled_road", "Trampled Road", 2, "Round Start: Grant your allies with Trample +1|+0 this round.",
           [ab("round_start", [temp("all_allies", 1, 0, with_keyword=TRAMPLE)])], "rare",
           "a wide road churned into deep hoofprints, broken fences on both sides")
W.unit("charging_titan", "Charging Titan", 6, 6, 6, [TRAMPLE, "overwhelm"], "", [], "epic", ["titan"],
       "a titan with the head of a bull charging downhill, trees snapping like twigs around it")
W.spell("unstoppable_charge", "Unstoppable Charge", 3, "slow", "Grant your allies +2|+0 and Overwhelm this round.",
        [temp("all_allies", 2, 0), tkw("all_allies", "overwhelm"), ctr("tramples")], "epic",
        "a whole herd of iron bulls breaking through a palisade in a storm of splinters",
        champion_spell_of=k("brunhar"))
brunhar = forms("brunhar", ["Brunhar Ironhoof", "Brunhar, Stampede-Lord", "Brunhar, the Trampling Titan"], 4,
                [(5, 5), (7, 6), (9, 8)],
                [[TRAMPLE, "overwhelm"], [TRAMPLE, "overwhelm"], [TRAMPLE, "overwhelm", "tough"]],
                ["When I attack, grant your allies with Trample +2|+0 this round. Level up: you've Trampled the enemy Nexus 3 times.",
                 "When I attack, grant your other allies Overwhelm this round. Level up: you've Trampled 8 times.",
                 "When I attack, grant your other allies +2|+0 and Overwhelm this round."],
                [[ab("on_attack", [temp("all_allies", 2, 0, with_keyword=TRAMPLE)])], [ab("on_attack", [tkw("other_allies", "overwhelm")])],
                 [ab("on_attack", [temp("other_allies", 2, 0), tkw("other_allies", "overwhelm")])]],
                (3, 8), "tramples", ["titan"])
W.champion(
    key="brunhar", name="Brunhar Ironhoof", title="the Trampling Titan", homeland="The Wide Plains",
    desc="Brunhar does not go around things. Walls, rivers, armies: he goes through, and every time he breaks through he "
         "comes out a little bigger.",
    look="a huge titan with the head and horns of a black bull, a broad muscled body in battered bronze plates, iron "
         "hooves striking sparks, a ring through his nose",
    forms=brunhar, spell=k("unstoppable_charge"), profile=("aggro", ["growth"], "beginner"),
    synergies=["assault", "empower"], subtypes=["titan"],
    deck={k("brunhar"): 2, k("unstoppable_charge"): 2, k("stampede_calf"): 3, k("iron_bull"): 3, k("war_horn"): 3,
          k("herd_leader"): 3, k("trampled_road"): 2, k("charging_titan"): 2},
    ladder=[k("stampede_calf"), k("war_horn"), k("iron_bull"), k("herd_leader")], level5=k("charging_titan"),
    relic=("iron_horseshoe", "Iron Horseshoe"),
    relic_look="an enormous iron horseshoe, dented and sparking, hanging from a chain",
    stars=Champ(k("champ_brunhar"), ("Iron Hooves", 2, 0, ["overwhelm"]), sub="beast", stars={
        1: S("Head Down", "Game Start: Count 1 toward my level-up. Round Start: Grant your allies with Trample +1|+0 this round.",
             GS(ctr("tramples", 1)), RS(temp("all_allies", 1, 0, with_keyword=TRAMPLE))),
        2: S("Calf Run", "Game Start: Gain 1 mana gem and summon a Stampede Calf.", GS(gem(), summon(k("stampede_calf")))),
        3: S("Head Down III", "Game Start: Count 2 toward my level-up. Round Start: Grant your allies with Trample +2|+0 "
             "this round.", GS(ctr("tramples", 2)), RS(temp("all_allies", 2, 0, with_keyword=TRAMPLE))),
        4: S("Bulldoze", "When an ally with Trample strikes the enemy Nexus, grant your other allies +1|+0.",
             A("ally_strikes_nexus", buff("other_allies", 1, 0), cond=has_kw(TRAMPLE))),
        5: S("Iron Herd", "Your Beast allies have Trample.", subs_get("beast", TRAMPLE)),
        6: S("Stampede", "Round Start: If you've Trampled 8 or more times, grant all allies Trample, Overwhelm and +2|+0.",
             RS(kw("all_allies", TRAMPLE), kw("all_allies", "overwhelm"), buff("all_allies", 2, 0),
                cond=at_least("tramples", 8))),
    }),
    kit=dict(
        relic=R("When an ally with Trample strikes the enemy Nexus, deal 1 to the enemy Nexus.",
                ab("ally_strikes_nexus", [dmg("enemy_nexus", 1)], cond=has_kw(TRAMPLE))),
        mark3_meta=("Mark of the Ironhoof", "He goes through."),
        mark3=M3("When you summon a Beast, grant it Trample.",
                 ab("ally_summoned", [kw("event_unit", TRAMPLE)], cond=card_sub("beast"))),
        mark6=M6("Mark of the Endless Stampede", "Nothing stands between the herd and the horizon.",
                 "When an ally with Trample attacks, grant it +2|+0 this round.",
                 ab("ally_attacks", [temp("event_unit", 2, 0)], cond=has_kw(TRAMPLE)))),
    item=dict(key="iron_shoes", name="Iron Shoes", rarity="rare", text="+1|+1 and Trample.",
              look="four heavy iron horseshoes on a leather strap, glowing hot", arch="assault", power=1, health=1,
              keywords=[TRAMPLE]),
    star_motif="an iron hoof crushing a cracked bronze shield",
    stories=[("Through", "A wall stands across the road in {adventure}.",
              "It does not stand across it any more."),
             ("The Herd", "Brunhar's herd is scattered across {adventure}.",
              "He calls them back, and they arrive at a full charge."),
             ("The River", "A river blocks the plains in {adventure}.",
              "Brunhar walks across the bottom of it, and the herd follows on his back."),
             ("The Trampling Titan", "Brunhar charges the heart of {adventure}.",
              "The ground still shows his hoofprints, a mile deep.")],
)

# ============================================================================================ 8. Gaurok, the Roaring Peak
LOOKS.update({
    "gaurok": "a volcano-shaped titan roaring at the sky, a shockwave of ash and sound rolling across the valley below",
    "gaurok_2": "a volcanic titan roaring with lava pouring from its shoulders, an army of fire elementals answering",
    "gaurok_3": "a volcanic titan roaring so loud that the clouds above split in a ring, the whole range glowing red",
})
W.unit("ash_hound", "Ash Hound", 1, 2, 1, [ROAR], "", [], "common", ["beast"],
       "a lean hound made of cooling lava and ash howling on a black rock")
W.unit("echoing_crag", "Echoing Crag", 2, 2, 3, [ROAR], "", [], "common", ["elemental"],
       "a rock elemental with a cave for a mouth, its roar echoing off the canyon walls")
W.unit("magma_herald", "Magma Herald", 3, 3, 3, [], "When you summon an ally with Roar, grant it +1|+1.",
       [ab("ally_summoned", [buff("event_unit", 1, 1)], cond=has_kw(ROAR))], "rare", ["elemental"],
       "a herald of molten rock beating a drum made from a volcano's crater rim")
W.spell("ash_howl", "Ash Howl", 1, "burst", "Grant your allies +1|+1 this round. Count a Roar.",
        [temp("all_allies", 1, 1), ctr("roars")], "common",
        "a crowd of giants roaring together, their breath steaming in the cold mountain air")
W.landmark("caldera", "Roaring Caldera", 3, "Round Start: Grant your allies +1|+0 this round. Count a Roar.",
           [ab("round_start", [temp("all_allies", 1, 0), ctr("roars")])], "rare",
           "a glowing volcanic crater that rumbles like a giant animal, ash rising in a column")
W.unit("lava_titan", "Lava Titan", 5, 5, 5, [ROAR, "overwhelm"], "", [], "epic", ["titan"],
       "a titan of cooling lava striding out of a volcano, roaring, cracks of fire across its chest")
W.spell("mountain_bellow", "Mountain Bellow", 4, "fast", "Grant your allies +2|+2 this round. Count 2 Roars.",
        [temp("all_allies", 2, 2), ctr("roars", 2)], "epic",
        "a whole mountain range roaring at once, a ring of shockwaves flattening the forests below",
        champion_spell_of=k("gaurok"))
gaurok = forms("gaurok", ["Gaurok, the Roaring Peak", "Gaurok, the Thundering Crater", "Gaurok, Voice of the World"], 5,
               [(5, 5), (6, 6), (8, 8)],
               [[ROAR], [ROAR, "overwhelm"], [ROAR, "overwhelm", "tough"]],
               ["Level up: you've Roared 4 times.",
                "Round Start: Grant your allies +1|+0 this round. Level up: you've Roared 12 times.",
                "Round Start: Grant your allies +2|+1 this round and a random keyword: Quick Attack, Overwhelm or Tough."],
               [[], [ab("round_start", [temp("all_allies", 1, 0), ctr("roars")])],
                [ab("round_start", [temp("all_allies", 2, 1), ctr("roars"),
                                    op("choose_random", options=[[tkw("all_allies", x)] for x in
                                                                 ["quick_attack", "overwhelm", "tough"]])])]],
               (4, 12), "roars", ["titan"])
W.champion(
    key="gaurok", name="Gaurok", title="the Roaring Peak", homeland="The Burning Range",
    desc="When Gaurok roars, every warrior who hears it runs a little faster and hits a little harder. When Gaurok roars "
         "twice, nobody on the other side wants to hear the third.",
    look="a colossal volcanic titan shaped like a mountain peak, black rock body with glowing lava cracks, a crater on "
         "its head pouring smoke, a huge roaring mouth",
    forms=gaurok, spell=k("mountain_bellow"), profile=("aggro", ["swarm"], "beginner"),
    synergies=["assault", "swarm"], subtypes=["titan"],
    deck={k("gaurok"): 2, k("mountain_bellow"): 2, k("ash_hound"): 3, k("echoing_crag"): 3, k("magma_herald"): 3,
          k("ash_howl"): 3, k("caldera"): 2, k("lava_titan"): 2},
    ladder=[k("ash_hound"), k("ash_howl"), k("echoing_crag"), k("magma_herald")], level5=k("lava_titan"),
    relic=("ember_lung", "Ember Lung"),
    relic_look="a glowing stone shaped like a lung, breathing out little puffs of fire",
    stars=Champ(k("champ_gaurok"), ("Lava Heart", 2, 2, ["quick_attack"]), sub="elemental", stars={
        1: S("First Rumble", "Game Start: Count 1 toward my level-up. Round Start: Grant your strongest ally +1|+0 this round.",
             GS(ctr("roars", 1)), RS(temp("strongest_ally", 1, 0))),
        2: S("Pup's Howl", "Game Start: Gain 1 mana gem and summon an Ash Hound.", GS(gem(), summon(k("ash_hound")))),
        3: S("First Rumble III", "Game Start: Count 2 toward my level-up. Round Start: Grant your allies +1|+0 this round.",
             GS(ctr("roars", 2)), RS(temp("all_allies", 1, 0))),
        4: S("Echoes", "When you summon an ally with Roar, grant your allies +0|+1 this round too.",
             A("ally_summoned", temp("all_allies", 0, 1), cond=has_kw(ROAR))),
        5: S("Chorus of Fire", "Your Elemental allies have Roar.", subs_get("elemental", ROAR)),
        6: S("The World Roars", "Round Start: If you've Roared 10 or more times, grant all allies +2|+2.",
             RS(buff("all_allies", 2, 2), cond=at_least("roars", 10))),
    }),
    kit=dict(
        relic=R("When you summon an ally with Roar, grant it +1|+0.",
                ab("ally_summoned", [buff("event_unit", 1, 0)], cond=has_kw(ROAR))),
        mark3_meta=("Mark of the Roaring Peak", "Everyone runs faster after the roar."),
        mark3=M3("When you summon a Titan, grant it Roar.", ab("ally_summoned", [kw("event_unit", ROAR)], cond=card_sub("titan"))),
        mark6=M6("Mark of the Burning Range", "Nobody wants to hear the third roar.",
                 "When an ally with Roar attacks, grant your allies +1|+1 this round.",
           {'trigger': 'ally_attacks', 'effects': [{'op': 'buff', 'target': 'all_allies', 'power': 1, 'health': 1, 'duration': 'round'}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'beyond:roar'}]})),
    item=dict(key="ember_tusk", name="Ember Tusk", rarity="rare", text="+1|+0 and Roar.",
              look="a curved tusk of black obsidian glowing with lava at its tip", arch="assault", power=1,
              keywords=[ROAR]),
    star_motif="a roaring volcanic peak sending out rings of sound and ash",
    stories=[("The First Roar", "Gaurok wakes in {adventure} and clears its throat.",
              "Three villages move house. The rest learn to wear earplugs."),
             ("Echoes", "In {adventure} Gaurok's army needs one roar at the right moment.",
              "The roar comes, and the army charges like a landslide."),
             ("The Burning Range", "Something has quieted the volcanoes of {adventure}.",
              "Gaurok roars them back to life."),
             ("Voice of the World", "Gaurok roars from the top of {adventure}.",
              "For a moment every creature in the world stands a little taller.")],
)

# ============================================================================================ 9. Tiko, the Titan-Child
LOOKS.update({
    "tiko": "a cheerful young titan girl sitting in a crater playground, toy-sized villages and trees at her knees, "
            "holding a pine tree like a flower",
    "tiko_2": "a young titan girl standing up, now taller than the hills, waving at birds flying past her face",
    "tiko_3": "a young titaness taller than the mountains, laughing, clouds around her shoulders, a whole forest in her arms",
})
W.unit("sprout_titan", "Sprout Titan", 1, 2, 2, [GROWTH], "", [], "common", ["titan"],
       "a tiny titan child the size of a cottage stumbling through a meadow, chasing a deer")
W.unit("playmate_giant", "Playmate Giant", 3, 2, 4, [], "When summoned: Grant your allies with Growth Spurt +1|+1.",
       [ab("on_summon", [buff("all_allies", 1, 1, with_keyword=GROWTH)])], "common", ["giant"],
       "a gentle young giant giving a smaller titan child a piggyback ride across a river")
W.spell("big_step", "Big Step", 1, "burst", "Grant an ally +2|+2 and Growth Spurt.",
        [buff("chosen", 2, 2), kw("chosen", GROWTH)], "common",
        "a young titan's foot stepping over a whole village for the first time", target="ally_unit")
W.landmark("crater_playground", "Crater Playground", 2, "Round Start: Grant your allies with Growth Spurt +1|+0.",
           [ab("round_start", [buff("all_allies", 1, 0, with_keyword=GROWTH)])], "rare",
           "a huge crater with boulders arranged like toys, a log see-saw and a small lake for splashing")
W.unit("growing_guardian", "Growing Guardian", 4, 3, 5, [GROWTH, "tough"], "", [], "common", ["titan"],
       "a shy titan teenager with mossy shoulders standing guard over a sleeping village")
W.unit("titan_youngster", "Titan Youngster", 2, 3, 3, [GROWTH], "", [], "common", ["titan"],
       "a young titan boy kicking a boulder like a ball across a field")
W.spell("big_day", "Big Day", 3, "slow", "Grant your allies +1|+1 and Growth Spurt. Count 2 Growth Spurts.",
        [buff("all_allies", 1, 1), kw("all_allies", GROWTH), ctr("spurts", 2)], "epic",
        "a young titan blowing out candles on a cake the size of a hill while the whole valley cheers",
        champion_spell_of=k("tiko"))
tiko = forms("tiko", ["Tiko", "Tiko, Growing Up", "Tiko, Taller Than Mountains"], 2, [(1, 2), (4, 5), (7, 8)],
             [[GROWTH], [GROWTH, "tough"], [GROWTH, "tough", "overwhelm"]],
             ["Level up: your allies have had 5 Growth Spurts.",
              "Round Start: Grant your other allies with Growth Spurt +1|+1. Level up: 12 Growth Spurts.",
              "Round Start: Grant your other allies with Growth Spurt +2|+2."],
             [[], [ab("round_start", [buff("other_allies", 1, 1, with_keyword=GROWTH)])],
              [ab("round_start", [buff("other_allies", 2, 2, with_keyword=GROWTH)])]],
             (5, 12), "spurts", ["titan"])
W.champion(
    key="tiko", name="Tiko", title="the Titan-Child", homeland="The Crater Valley",
    desc="Tiko is only three hundred years old, which is very young for a titan. She is already taller than the old oak, "
         "and she grows a little more every single day.",
    look="a cheerful young titan girl with round rosy stone cheeks, messy moss-green hair with flowers in it, a simple "
         "tunic of woven grass, big curious eyes",
    forms=tiko, spell=k("big_day"), profile=("midrange", ["growth"], "beginner"),
    synergies=["empower", "giants"], subtypes=["titan"],
    deck={k("tiko"): 2, k("big_day"): 2, k("sprout_titan"): 3, k("titan_youngster"): 3, k("big_step"): 3,
          k("playmate_giant"): 3, k("crater_playground"): 2, k("growing_guardian"): 2},
    ladder=[k("sprout_titan"), k("big_step"), k("titan_youngster"), k("playmate_giant")], level5=k("growing_guardian"),
    relic=("growth_chart", "Growth Chart Stone"),
    relic_look="a tall standing stone scratched with height marks and dates, a flower tied at the top",
    stars=Champ(k("champ_tiko"), ("Flower Crown", 1, 1, ["regeneration"]), sub="titan", stars={
        1: S("Little Steps", "Game Start: Count 1 toward my level-up. Round Start: Grant your allies with Growth Spurt +0|+1.",
             GS(ctr("spurts", 1)), RS(buff("all_allies", 0, 1, with_keyword=GROWTH))),
        2: S("Playdate", "Game Start: Gain 1 mana gem and summon a Sprout Titan.", GS(gem(), summon(k("sprout_titan")))),
        3: S("Little Steps III", "Game Start: Count 2 toward my level-up. Round Start: Grant your allies with Growth Spurt "
             "+1|+1.", GS(ctr("spurts", 2)), RS(buff("all_allies", 1, 1, with_keyword=GROWTH))),
        4: S("Growing Together", "When you summon a Titan, grant it Growth Spurt.",
             A("ally_summoned", kw("event_unit", GROWTH), cond=card_sub("titan"))),
        5: S("Big Family", "Your Giant allies have Growth Spurt.", subs_get("giant", GROWTH)),
        6: S("Taller Than the Sky", "Round Start: If your allies have had 10 or more Growth Spurts, double my Power and "
             "Health.", RS(buff("self", {"stat": "power", "of": "self"}, {"stat": "health", "of": "self"}),
                           cond=at_least("spurts", 10))),
    }),
    kit=dict(
        relic=R("Round Start: Grant your allies with Growth Spurt +1|+0.",
                ab("round_start", [buff("all_allies", 1, 0, with_keyword=GROWTH)])),
        mark3_meta=("Mark of the Titan-Child", "A little taller every single day."),
        mark3=M3("When an ally with Growth Spurt attacks, grant it +1|+1.",
           {'trigger': 'ally_attacks', 'effects': [{'op': 'buff', 'target': 'event_unit', 'power': 1, 'health': 1, 'duration': 'permanent'}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'beyond:growth_spurt'}]}),
        mark6=M6("Mark of the Growing World", "Everything grows when she laughs.",
                 "Round Start: Grant all allies Growth Spurt.", ab("round_start", [kw("all_allies", GROWTH)]))),
    item=dict(key="sun_seed", name="Sun Seed", rarity="rare", text="+1|+1 and Growth Spurt.",
              look="a glowing golden seed sprouting a tiny green shoot", arch="empower", power=1, health=1,
              keywords=[GROWTH]),
    star_motif="a small sprout growing out of a cracked stone with a bright upward arrow of light",
    stories=[("Little Steps", "Tiko wants to see {adventure}, but her mother says she's too small.",
              "She goes anyway, and comes home a head taller."),
             ("Growing Pains", "In {adventure} Tiko grows so fast she trips over a castle.",
              "She builds them a better one, with a slide."),
             ("Playmates", "Other young titans in {adventure} are being bullied by an old one.",
              "Tiko stands up for them. She's taller than he is now."),
             ("Taller Than Mountains", "Tiko reaches the top of {adventure}, and keeps going.",
              "She waves down at the whole world from above the clouds.")],
)

# ============================================================================================ 10. Vellka Stonewright
LOOKS.update({
    "vellka": "a stocky engineer woman in a leather apron on wooden scaffolding round a half-built stone colossus, "
              "chains and pulleys everywhere, a hammer in her hand",
    "vellka_2": "an engineer standing on the shoulder of a nearly finished stone colossus, shouting orders to giants "
                "hauling an arm into place",
    "vellka_3": "an engineer riding on the head of a finished stone colossus as it takes its first step out of a quarry",
})
COLOSSUS = k("stone_colossus")
W.unit("stone_colossus", "Stone Colossus", 6, 6, 6, ["tough"], "", [], "epic", ["titan"],
       "a newly built stone colossus with bronze joints and glowing rune eyes stepping out of scaffolding", token=True)
W.unit("ridge_crew", "Ridge Crew", 1, 1, 2, [ASSEMBLE], "", [], "common", ["smith"],
       "a crew of small workers on wooden scaffolding hauling a stone block with ropes")
W.unit("crane_ox", "Crane Ox", 2, 2, 3, [ASSEMBLE], "", [], "common", ["beast"],
       "a giant ox pulling a wooden crane that lifts a colossal stone hand into place")
W.spell("chisel_and_chain", "Chisel and Chain", 1, "burst", "Grant an ally +1|+2. Count a Part.",
        [buff("chosen", 1, 2), ctr("parts")], "common",
        "a giant chisel and a heavy chain laid on a block of carved stone", target="ally_unit")
W.landmark("titan_forge", "Titan Workshop", 3, "Round Start: Grant your strongest Titan +1|+1. Count a Part.",
           [ab("round_start", [buff("strongest_ally", 1, 1, with_subtype="titan"), ctr("parts")])], "rare",
           "a vast open-air workshop in a quarry, half-finished stone limbs lying everywhere")
W.unit("titan_arm", "Titan Arm", 3, 4, 2, [ASSEMBLE], "", [], "common", ["titan"],
       "a huge walking stone arm with a hand that grips the ground like legs")
W.unit("colossus_frame", "Colossus Frame", 5, 5, 6, [ASSEMBLE, "tough"], "", [], "epic", ["titan"],
       "the stone skeleton of a colossus held together by bronze bolts, already starting to move")
W.spell("raise_the_colossus", "Raise the Colossus", 6, "slow", "Summon a Stone Colossus. Count 2 Parts. Draw 1.",
        [summon(COLOSSUS), ctr("parts", 2), draw(1)], "epic",
        "a team of giants pulling ropes to raise a finished stone colossus upright in a quarry at sunset",
        champion_spell_of=k("vellka"))
vellka = forms("vellka", ["Vellka Stonewright", "Vellka, Master Builder", "Vellka, Colossus-Maker"], 3,
               [(2, 4), (3, 5), (4, 6)],
               [[ASSEMBLE], [ASSEMBLE, "tough"], [ASSEMBLE, "tough"]],
               ["Round Start: Grant your strongest Titan +1|+1. Level up: you've counted 4 Parts.",
                "Round Start: Grant your Titans +1|+1. Level up: you've counted 10 Parts.",
                "Round Start: Summon a Stone Colossus."],
               [[ab("round_start", [buff("strongest_ally", 1, 1, with_subtype="titan")])],
                [ab("round_start", [buff("all_allies", 1, 1, with_subtype="titan")])],
                [ab("round_start", [summon(COLOSSUS)])]],
               (4, 10), "parts", ["smith"])
W.champion(
    key="vellka", name="Vellka Stonewright", title="the Colossus-Builder", homeland="The Quarry Towns",
    desc="The titans are dying out, so Vellka builds new ones. Her colossi are made of quarry stone and bronze, and they "
         "are the only titans in the world who say thank you.",
    look="a stocky middle-aged engineer woman with a thick grey braid, soot on her cheeks, goggles on her forehead, a "
         "leather apron full of chisels, a big bronze hammer",
    forms=vellka, spell=k("raise_the_colossus"), profile=("combo", ["engine", "growth"], "expert"),
    synergies=["giants", "engine"], subtypes=["smith"],
    deck={k("vellka"): 2, k("raise_the_colossus"): 2, k("ridge_crew"): 3, k("crane_ox"): 3, k("chisel_and_chain"): 3,
          k("titan_arm"): 3, k("titan_forge"): 2, k("colossus_frame"): 2},
    ladder=[k("ridge_crew"), k("chisel_and_chain"), k("crane_ox"), k("titan_arm")], level5=k("colossus_frame"),
    relic=("master_chisel", "Master Chisel"),
    relic_look="a bronze chisel as long as a sword, its edge glowing with carved runes",
    stars=Champ(k("champ_vellka"), ("Bronze Hammer", 1, 2, ["tough"]), sub="titan", stars={
        1: S("Blueprints", "Game Start: Count 1 toward my level-up. Round Start: Grant your strongest Titan +0|+2.",
             GS(ctr("parts", 1)), RS(buff("strongest_ally", 0, 2, with_subtype="titan"))),
        2: S("Spare Hands", "Game Start: Gain 1 mana gem and summon a Scaffold Crew.", GS(gem(), summon(k("ridge_crew")))),
        3: S("Blueprints III", "Game Start: Count 2 toward my level-up. Round Start: Grant your strongest Titan +1|+2.",
             GS(ctr("parts", 2)), RS(buff("strongest_ally", 1, 2, with_subtype="titan"))),
        4: S("Built to Last", "When you summon a Titan, grant it Tough and count a Part.",
             A("ally_summoned", kw("event_unit", "tough"), ctr("parts"), cond=card_sub("titan"))),
        5: S("Workshop Crew", "Your Smith allies have Assemble.", subs_get("smith", ASSEMBLE)),
        6: S("The Colossus Walks", "Round End: If you've counted 12 or more Parts, summon a Stone Colossus, then grant "
             "every Titan +3|+3 and Tough.",
             RE(summon(COLOSSUS), buff("all_allies", 3, 3, with_subtype="titan"),
                kw("all_allies", "tough", with_subtype="titan"), cond=at_least("parts", 12))),
    }),
    kit=dict(
        relic=R("When you summon an ally with Assemble, grant your Titans +0|+1.",
                ab("ally_summoned", [buff("all_allies", 0, 1, with_subtype="titan")], cond=has_kw(ASSEMBLE))),
        mark3_meta=("Mark of the Stonewright", "Built from quarry stone, and good manners."),
        mark3=M3("When you summon a Smith, count a Part.", ab("ally_summoned", [ctr("parts")], cond=card_sub("smith"))),
        mark6=M6("Mark of the Colossus-Maker", "The only titans who say thank you.",
                 "When you summon a Stone Colossus, grant it +3|+3 and Overwhelm.",
                 ab("ally_summoned", [buff("event_unit", 3, 3), kw("event_unit", "overwhelm")],
                    cond={"type": "event_card_is", "card": COLOSSUS}))),
    item=dict(key="bronze_rivets", name="Bronze Rivets", rarity="rare", text="+0|+2 and Assemble.",
              look="a handful of huge bronze rivets with carved runes on their heads", arch="engine", health=2,
              keywords=[ASSEMBLE]),
    star_motif="a stone gear fitting into a carved colossus socket under a bronze hammer",
    stories=[("Blueprints", "Vellka needs one last piece of special stone from {adventure}.",
              "She finds it, carves it on the spot, and carries it home on a borrowed giant."),
             ("Assembly", "In {adventure} Vellka has to build while the enemy attacks.",
              "The colossus is finished just in time to step on the attack."),
             ("The Last Titans", "An old titan in {adventure} asks Vellka why she builds new ones.",
              "She shows him. He asks if she can build him a friend."),
             ("The Colossus Walks", "Vellka's greatest colossus takes its first step in {adventure}.",
              "It says thank you, and the whole quarry town cries.")],
)


def support(key):
    W.support.at(W.region, support_of=k("champ_" + key), motif=W.motif)
    return W.support
