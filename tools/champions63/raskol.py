"""Raskol Deepfield (Frostmere, Expansion 1; design-space champion 2026-12-08): Terrain. Terrain landmarks (subtype
terrain) shape the whole table: only one Terrain can lie on it, so a new one (yours or the enemy's) buries the old
(Combat.place_landmark). Each of Raskol's Terrains counts terrain_rounds at Round Start for his level-up.
Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, one_of, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "raskol")
FM = "Frostmere"
HAS_LAND = cmp({"count": "landmarks"}, ">=", 1)

TERRAIN = B.keyword("terrain", "Terrain",
                    "Only one Terrain lies on the whole table. When a Terrain is placed, every other Terrain, yours or "
                    "the enemy's, is buried under it.", glyph="a mountain range rising out of a flat white plain",
                    look="stone", ai_value=0.0)


def terrain(key, name, cost, text, effects, rarity, look, **k):
    return B.landmark(key, name, cost, "Round Start: " + text, [rs(ctr("terrain_rounds"), *effects)], rarity, look,
                      kw=[TERRAIN], subtypes=["terrain"], **k)


ANY_TERRAIN = [X + "frozen_tundra", X + "glacier_field", X + "blizzard_pass", X + "hot_springs"]


def random_terrain():
    return one_of(*ANY_TERRAIN)


ch = B.champion("raskol", "Raskol Deepfield", "The Landshaper", FM, "the deep valleys under the Long Glacier",
                "Raskol does not fight on the ground he is given. He stamps once, and the valley becomes a frozen "
                "lake; twice, and it becomes a mountain pass. Armies that came to fight on grass find themselves on "
                "ice.", "control", ["defence", "engine"], "intermediate", ["landmarks", "bulwark"], "giant",
                "snowflake")
B.form("raskol", "Raskol Deepfield", 3, 5, 7, [],
       "When summoned: Create a random Terrain in hand. Level up: Your Terrains have lasted 3 rounds.",
       [ab("on_summon", random_terrain())],
       "a towering clean-shaven giant with grey granite skin and ice crystals growing from his shoulders, in a long leather surveyor's coat, planting a carved stone marker into frozen ground",
       level_up=lu("terrain_rounds", 3, "raskol_2"))
B.form("raskol_2", "Raskol, Shaper of Valleys", 3, 6, 8, ["tough"],
       "Round Start: With a landmark, grant all allies +1|+0 and deal 1 to the enemy Nexus. Otherwise create a random "
       "Terrain in hand. Level up: Terrains have lasted 7 rounds.",
       [rs(when(perm("all_allies", 1, 0), HAS_LAND), when(dmg("enemy_nexus", 1), HAS_LAND), when(random_terrain(), cmp({"count": "landmarks"}, "<", 1)))],
       "the granite-skinned giant in the surveyor's coat pressing a carved stone marker down, a whole valley cracking open into ice and stone",
       level_up=lu("terrain_rounds", 7, "raskol_3"))
B.form("raskol_3", "Raskol, the Living Mountain", 3, 8, 10, ["tough"],
       "Round Start: If you have a landmark, grant all allies +1|+1, deal 1 to all enemies and 2 to the enemy Nexus. "
       "Otherwise create a random Terrain in hand.",
       [rs(when(perm("all_allies", 1, 1), HAS_LAND), when(dmg("all_enemies", 1), HAS_LAND), when(dmg("enemy_nexus", 2), HAS_LAND),
           when(random_terrain(), cmp({"count": "landmarks"}, "<", 1)))],
       "the granite-skinned giant grown as tall as a mountain, crystal ice spires on his shoulders, unrolling the land like a map in his footsteps")

terrain("frozen_tundra", "Frozen Tundra", 2, "Grant all allies +0|+1.", [perm("all_allies", 0, 1)], "common",
        "a flat endless tundra of white snow under a pale sky")
terrain("glacier_field", "Glacier Field", 3, "Frostbite the strongest enemy.", [op("frostbite", target="strongest_enemy")],
        "common", "a field of blue glacier ice cracked with deep crevasses")
terrain("blizzard_pass", "Blizzard Pass", 4, "Deal 1 to all enemies.", [dmg("all_enemies", 1)], "rare",
        "a narrow mountain pass buried in a howling blizzard")
terrain("hot_springs", "Hot Springs", 3, "Heal all allies 2.", [op("heal", target="all_allies", amount=2)], "common",
        "steaming hot springs in a ring of snowy rocks, mist rising")
terrain("mammoth_plains", "Mammoth Plains", 5, "Summon a Tusked Calf.", [summon(X + "tusked_calf")], "rare",
        "a wide snowy plain with a herd of woolly mammoths on the horizon")
B.unit("tusked_calf", "Tusked Calf", 2, 4, 5, ["tough"], "", [], "common",
       "a young woolly mammoth calf with short tusks", token=True, subtypes=["beast"])
B.unit("rime_surveyor", "Rime Surveyor", 2, 5, 5, [], "When summoned: Create a random Terrain in hand.",
       [ab("on_summon", random_terrain())], "common", "a surveyor in furs with a brass rod and map of the ice",
       subtypes=["rimeborn"])
B.unit("tundra_strider", "Tundra Strider", 4, 7, 8, [], "When summoned: If you have a landmark, gain +2|+2.",
       [ab("on_summon", when(perm("self", 2, 2), HAS_LAND))], "common",
       "a long-legged frost giant striding across a snowfield", subtypes=["giant"])
B.spell("shift_the_ground", "Shift the Ground", 2, "slow", "Create a random Terrain in hand. Draw 1.",
        [random_terrain(), draw(1)], "common", "the ground heaving up into a ridge of ice and stone")
B.unit("glacier_warden", "Glacier Warden", 5, 6, 9, ["tough"], "Round Start: If you have a landmark, grant all "
       "allies +0|+1.", [rs(when(perm("all_allies", 0, 1), HAS_LAND))], "rare",
       "a broad-faced frost giant in a heavy sealskin coat leaning on an ice pick, guarding a crack in a glacier", subtypes=["giant"])
B.champion_spell("stamp_the_earth", "Stamp the Earth", 3, "slow",
                 "Create a random Terrain in hand. It costs 2 less. Grant all allies +0|+2.",
                 [random_terrain(), op("reduce_cost", cards="newest_hand_card", amount=2), perm("all_allies", 0, 2)],
                 "a giant boot stamping down and cracking the ground into a frozen valley")

# support cards (8)
terrain("pine_ridge", "Pine Ridge", 2, "Grant your strongest ally +1|+1.", [perm("strongest_ally", 1, 1)], "common",
        "a ridge of snowy pines above a frozen river", support=True)
terrain("frozen_lake", "Frozen Lake", 3, "Frostbite the weakest enemy and draw 1.",
        [op("frostbite", target="weakest_enemy"), draw(1)], "rare",
        "a huge frozen lake, smooth as glass, with things moving beneath the ice", support=True)
B.unit("snow_hare_scout", "Snow Hare Scout", 1, 4, 5, [], "When summoned: If you have a landmark, draw 1.",
       [ab("on_summon", when(draw(1), HAS_LAND))], "common", "a brown-and-white hare mid-leap across a frozen river, a tiny red scarf fluttering",
       support=True, subtypes=["beast"])
B.unit("valley_herder", "Valley Herder", 3, 5, 7, [], "When summoned: Summon a Tusked Calf.",
       [ab("on_summon", summon(X + "tusked_calf"))], "common",
       "a herder in thick furs leading a mammoth calf on a rope", support=True, subtypes=["rimeborn"])
B.spell("lay_of_the_land", "Lay of the Land", 1, "burst", "Grant all allies +1|+0 this round. If you have a "
        "landmark, draw 1.", [temp("all_allies", 1, 0), when(draw(1), HAS_LAND)], "common",
        "a scout pointing out a hidden path across a glacier map", support=True)
B.spell("avalanche", "Snowslide", 5, "slow", "Deal 3 to all enemies.", [dmg("all_enemies", 3)], "rare",
        "a wall of snow thundering down a mountainside", support=True)
B.unit("stoneback_giant", "Stoneback Giant", 6, 8, 10, ["tough"], "When summoned: Create a random Terrain in hand.",
       [ab("on_summon", random_terrain())], "epic", "a giant with a mountain ridge grown along his spine",
       support=True, subtypes=["giant"])
B.unit("ice_cartographer", "Ice Cartographer", 2, 4, 5, [], "Round Start: If you have a landmark, grant me +1|+1.",
       [rs(when(perm("self", 1, 1), HAS_LAND))], "common",
       "an old mapmaker scratching lines on a sheet of ice with a knife", support=True, subtypes=["rimeborn"])

ch.deck = {X + "raskol": 2, X + "stamp_the_earth": 2, X + "frozen_tundra": 2, X + "glacier_field": 2,
           X + "hot_springs": 2, X + "rime_surveyor": 2, X + "tundra_strider": 2, X + "ice_cartographer": 2,
           X + "snow_hare_scout": 2, X + "valley_herder": 2}
ch.reward_cards = [X + "blizzard_pass", X + "mammoth_plains", X + "glacier_warden"]

ch.stars = {
    1: S("Lay of the Land", "Game Start: Create a Frozen Tundra in hand. Raskol counts 1 Terrain round toward his "
         "level-up.", gs(create(X + "frozen_tundra"), ctr("terrain_rounds", 1))),
    2: S("Home Ground", "Game Start: Gain 1 mana gem and create a Rime Surveyor in hand.",
         gs(gem(), create(X + "rime_surveyor"))),
    3: S("Deep Roots", "Round Start: If you have a landmark, grant your champions +1|+1 and draw 1.",
         rs(when(perm("ally_champions", 1, 1), HAS_LAND), when(draw(1), HAS_LAND))),
    4: S("Shaped Ground", "Round Start: Your landmarks count 1 more Terrain round toward Raskol's level-up.",
         rs(when(ctr("terrain_rounds"), HAS_LAND))),
    5: S("Highland Muster", "Round Start: If you have a landmark, grant all allies +0|+1.",
         rs(when(perm("all_allies", 0, 1), HAS_LAND))),
    6: S("The World Moves", "Game Start: Place a Mammoth Plains. Round Start: If you have a landmark, deal 2 to all "
         "enemies.", gs(op("summon", card=X + "mammoth_plains")),
         rs(when(dmg("all_enemies", 2), HAS_LAND))),
}
ch.alone3 = True
ch.sig = ("Glacier Maul", 2, 2, ["tough"])
ch.sig_text = "+2|+2 and Tough. When I attack: Create a random Terrain in hand."
ch.sig_abilities = [ab("on_attack", random_terrain())]
ch.relic = ("Map of the Long Glacier", "Game Start: Place a Frozen Tundra.",
            [gs(op("summon", card=X + "frozen_tundra"))])
ch.mark3 = ("Mark of the Landshaper", "He does not fight on your ground. He makes his own.",
            "When you play a landmark: Grant your champions +1|+1.",
            [ab("card_played", perm("ally_champions", 1, 1), cond=cond("event_card_type", card_type="landmark"))])
ch.mark6 = ("Mark of the Moving Mountain", "Mountains are just giants that sat down.",
            "Round Start: If you have a landmark, grant all allies +1|+1.", [rs(when(perm("all_allies", 1, 1), HAS_LAND))])
ch.item = dict(slug="surveyors_rod", name="Surveyor's Rod", rarity="rare", slots=["unit"],
               text="When summoned: If you have a landmark, gain +1|+2.", look="a brass surveying rod frosted with rime",
               arch="landmarks", abilities=[ab("on_summon", when(perm("self", 1, 2), HAS_LAND))])
ch.level_items = level_items(("rime_surveyor", "Rime Surveyor", VEST), ("tundra_strider", "Tundra Strider", WHET),
                             ("snow_hare_scout", "Snow Hare Scout", VEST), ("ice_cartographer", "Ice Cartographer",
                                                                             WHET),
                             ("valley_herder", "Valley Herder", WHET))
ch.story = [("The Wrong Valley", "The army waiting in {adventure} chose the ground for the battle.",
             "Raskol stamped twice. They were standing on a frozen lake."),
            ("The Thaw", "Something in {adventure} is melting the old glaciers.",
             "Raskol found it and built a new glacier on top of it."),
            ("The Missing Pass", "The mountain pass through {adventure} has vanished in a single night.",
             "Raskol made a new one. It is a little to the left."),
            ("The Last Mountain", "An old power in {adventure} wants to flatten the world.",
             "Raskol stood up. It turned out he was the mountain.")]
ch.look = ("a towering clean-shaven giant with grey granite skin and ice crystals on his shoulders",
           "a deep snowy valley under a vast glacier wall")
ch.final_look = "the granite-skinned giant grown as tall as a mountain, crystal ice spires on his shoulders, unrolling the land like a map in his footsteps"
ch.star_motif = "a mountain peak over a snowflake"
ch.relic_look = "a rolled map of ice and mountains drawn on sealskin"

# general reward cards
B.unit("moor_shepherd", "Moor Shepherd", 3, 3, 3, [], "When summoned: Create a Frozen Tundra in hand.",
       [ab("on_summon", create(X + "frozen_tundra"))], "common",
       "a shepherd in a heavy cloak on a grey windswept moor with standing stones", general=True,
       subtypes=["rimeborn"])
B.unit("mountain_goat", "Mountain Goat", 2, 2, 3, [], "When summoned: If you have a landmark, gain +1|+1.",
       [ab("on_summon", when(perm("self", 1, 1), HAS_LAND))], "common",
       "a shaggy mountain goat leaping between snowy rocks", general=True, subtypes=["beast"])
