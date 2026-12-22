"""Berengar Keystone (Greywall, Expansion 1, 2026-12-22; our own idea, no champion in the game plays it): the castle itself
fights. Your Nexus has Power (op arm_nexus): it strikes back at units that strike it and strikes the weakest enemy when you
attack, and can gain Overwhelm, Lifesteal, Double Attack and Quick Attack. Value nexus_power, counter nexus_blows, trigger
nexus_strikes_unit, op nexus_strike."""
from champions63.small_extras import *

B = Batch("expansion1", "berengar")
KEEP = B.keyword("living_keep", "Living Keep",
                 "Living Keep: Your Nexus has Power. It strikes back at units that strike it, and strikes the weakest enemy "
                 "when you attack.", glyph="a castle tower with a raised stone fist", look="stone", ai_value=0.0)


def arm(n, keyword=None):
    e = op("arm_nexus", power=n)
    if keyword:
        e["keyword"] = keyword
    return e


def hit(t="weakest_enemy"):
    return op("nexus_strike", target=t)


def blow(*e, **k):
    return ab("nexus_strikes_unit", *e, **k)


ch = B.champion("berengar", "Berengar Keystone", "Who Speaks for the Walls", "Greywall", "the inside of the north wall",
                "During the last siege the north wall was one stone short. Berengar was the mason. He stood in the gap for nine "
                "days, and on the tenth nobody could find the join. He is in there still, and he has opinions.",
                "control", ["defence", "removal"], "beginner", ["bulwark", "removal"], "construct", "banner")
B.form("berengar", "Berengar Keystone", 4, 5, 9, [KEEP],
       "When summoned: Your Nexus gets +3 Power. Level up: Your Nexus strikes 3 times.", [ab("on_summon", arm(3))],
       "a bearded stonemason half emerged from a castle wall, his body made of the same grey blocks, one fist raised, moss in "
       "his beard", level_up=lu("nexus_blows", 3, "berengar_2"))
B.form("berengar_2", "Berengar, the Wall Leans In", 4, 7, 12, [KEEP],
       "Round Start: Your Nexus gets +1 Power. When it strikes a unit: Grant all allies +1|+1. Level up: 8 strikes.",
       [ab("on_summon", arm(3)), rs(arm(1)), blow(perm("all_allies", 1, 1))],
       "the stone mason towering out of a battlement, whole towers for arms, soldiers cheering between his fingers",
       level_up=lu("nexus_blows", 8, "berengar_3"))
B.form("berengar_3", "Berengar, the Castle Stands Up", 4, 10, 16, [KEEP, "tough"],
       "Round Start: Your Nexus gets +2 Power, Overwhelm and Double Attack. When it strikes a unit: Allies get +1|+1.",
       [ab("champion_levels_up", arm(2, "overwhelm"), arm(0, "double_attack")), rs(arm(2, "overwhelm"), arm(0, "double_attack")),
        blow(perm("all_allies", 1, 1))],
       "an entire castle standing up on legs of masonry, banners flying, a kind stern face in the gatehouse")

B.unit("mortar_boy", "Mortar Boy", 1, 4, 5, [], "When summoned: Your Nexus gets +1 Power.", [ab("on_summon", arm(1))], "common",
       "a boy covered in white mortar dust carrying two buckets")
B.unit("arrow_slit_archer", "Arrow-Slit Archer", 2, 5, 5, [], "When your Nexus strikes a unit: I get +1|+1.",
       [blow(perm("self", 1, 1))], "common", "an archer peering through a narrow window in a thick wall")
B.spell("murder_holes", "Murder Holes", 2, "fast", "Your Nexus strikes an enemy.", [hit("chosen")], "common",
        "boiling oil and stones pouring from openings above a castle gate", target="enemy_unit", kw=[KEEP])
B.unit("wall_warden", "Warden of the North Wall", 3, 5, 8, ["tough"], "When summoned: Your Nexus gets +1 Power.",
       [ab("on_summon", arm(1))], "common", "a stout guard with a shield shaped like a battlement")
B.spell("raise_the_ramparts", "Raise the Ramparts", 3, "slow", "Your Nexus gets +2 Power. Heal it 4.", [arm(2), heal("own_nexus", 4)],
        "common", "stone blocks rising out of the ground by themselves to form a wall", kw=[KEEP])
B.landmark("the_north_tower", "The North Tower", 3, "Round Start: Your Nexus strikes the weakest enemy.", [rs(hit())], "rare",
           "a lone round tower with one lit window and a cannon-sized crossbow on its roof", kw=[KEEP])
B.unit("gargoyle_lookout", "Gargoyle Lookout", 4, 6, 7, ["elusive"], "When summoned: Your Nexus gets Quick Attack and +1 Power.",
       [ab("on_summon", arm(1, "quick_attack"))], "rare", "a stone gargoyle leaning from a gutter, one claw shading its eyes")
B.spell("doors_that_bite", "Doors That Bite", 1, "burst", "Your Nexus gets +1 Power. Draw 1.", [arm(1), draw(1)], "common",
        "a castle door with iron teeth slamming shut", kw=[KEEP])
B.champion_spell("the_wall_remembers", "The Wall Remembers", 3, "fast", "Your Nexus gets +1 Power and strikes an enemy.",
                 [arm(1), hit("chosen")], "a fist of grey stone blocks punching out of a castle wall", target="enemy_unit",
                 kw=[KEEP])

B.unit("night_porter", "Night Porter", 1, 3, 6, [], "When your Nexus strikes a unit: Heal it 1.", [blow(heal("own_nexus", 1))],
       "common", "an old porter with a candle and a huge ring of keys at a postern gate", support=True)
B.unit("plank_masons", "Masons at Lunch", 2, 4, 6, [], "When your Nexus strikes a unit: I get +1|+1.", [ab("nexus_strikes_unit", perm("self", 1, 1))], "common",
       "three masons eating lunch on a plank high on a wall", support=True)
B.spell("hold_the_gate", "Hold the Gate", 2, "fast", "Grant an ally +0|+4. Your Nexus strikes the weakest enemy.",
        [perm("chosen", 0, 4), hit()], "common", "a line of defenders bracing a gate with their shoulders", target="ally_unit",
        support=True, kw=[KEEP])
B.unit("chimney_ghost", "Chimney Ghost", 3, 5, 6, [], "When summoned: Your Nexus gets Lifesteal.",
       [ab("on_summon", arm(0, "lifesteal"))], "rare", "a sooty friendly ghost rising from a castle chimney", support=True,
       subtypes=["wraith"])
B.spell("falling_masonry", "Falling Masonry", 3, "fast", "Deal 2 to all enemies. Your Nexus gets +1 Power.",
        [dmg("all_enemies", 2), arm(1)], "rare", "a shower of cut stones falling from a high tower", support=True, kw=[KEEP])
B.landmark("the_kitchens", "The Castle Kitchens", 2, "Round Start: Grant your weakest ally +1|+1 and heal your Nexus 1.",
           [rs(perm("weakest_ally", 1, 1), heal("own_nexus", 1))], "common",
           "a huge vaulted castle kitchen with roaring ovens and hanging copper pots", support=True)
B.unit("drawbridge_troll", "Drawbridge Troll", 4, 6, 9, ["challenger"], "Block: Your Nexus strikes the unit I block.",
       [ab("on_block", hit("event_unit"))], "rare", "a mossy troll holding up a drawbridge with one hand", support=True,
       subtypes=["giant"])
B.spell("every_stone_a_hand", "Every Stone a Hand", 5, "slow", "Your Nexus strikes the weakest enemy 3 times.",
        [op("repeat", times=3, effects=[hit()])], "epic", "a hundred stone hands reaching out of a long grey wall", support=True, kw=[KEEP])
big(B, "the_inner_keep", "The Inner Keep", 7, 8, 14, ["tough"], "When summoned: Your Nexus gets Overwhelm and +3 Power.",
    [ab("on_summon", arm(3, "overwhelm"))], "epic",
    "a walking square keep with a portcullis for a mouth and four corner turrets")

ch.deck = {X + "berengar": 2, X + "the_wall_remembers": 2, X + "mortar_boy": 2, X + "arrow_slit_archer": 2, X + "murder_holes": 2,
           X + "wall_warden": 2, X + "raise_the_ramparts": 1, X + "doors_that_bite": 2, X + "night_porter": 2, X + "plank_masons": 2,
           X + "the_inner_keep": 1}
ch.reward_cards = [X + "gargoyle_lookout", X + "raise_the_ramparts", X + "the_north_tower"]
ch.stars = {
    1: S("One Stone Short", "Game Start: Your Nexus gets +2 Power. When it strikes a unit: Grant your strongest ally +1|+1.",
         gs(arm(2)), blow(perm("strongest_ally", 1, 1))),
    2: S("Fresh Mortar", "Game Start: Gain 1 mana gem and create a Doors That Bite in hand.",
         gs(gem(), create(X + "doors_that_bite"))),
    3: S("The Wall Has Opinions", "Round End: Your Nexus strikes the strongest enemy.", re_(hit("strongest_enemy"))),
    4: S("Everyone Inside", "Your Nexus takes 1 less from every blow. When it takes damage: It gets +1 Power.",
         gs(op("keyword_rule", keyword="nexus", rule="tough", amount=1, on="allies")), ab("nexus_damaged", arm(1))),
    5: S("Mason's Mark", "When your Nexus strikes a unit: Grant your champions +1|+2.", blow(perm("ally_champions", 1, 2))),
    6: S("The Castle Stands", "Round Start: Deal a third of your Nexus's Power, at least 2, to all enemies. Heal it 2.",
         rs(dmg("all_enemies", {"max": [2, {"div": [{"nexus_power": True}, 3]}]}), heal("own_nexus", 2))),
}
ch.alone3 = True
ch.sig = ("Mason's Great Maul", 3, 3, ["tough"])
ch.sig_text = "+3|+3 and Tough. Attack: Your Nexus gets +1 Power."
ch.sig_abilities = [ab("on_attack", arm(1))]
ch.relic = ("The Tenth Day's Stone", "Game Start: Your Nexus gets +1 Power. When an ally is summoned: Heal it 1.",
            [gs(arm(1)), ab("ally_summoned", heal("own_nexus", 1))])
ch.mark3 = ("Mark of the Speaking Wall", "It asks you to wipe your feet.",
            "When your Nexus strikes a unit: Give it -1|-0 and heal your Nexus 1.",
            [blow(perm("event_unit", -1, 0), heal("own_nexus", 1))])
ch.mark6 = ("Mark of the Standing Castle", "The siege ended when the castle walked over.",
            "Round Start: Your Nexus gets +1 Power and Lifesteal.", [rs(arm(1, "lifesteal"))])
ch.item = dict(slug="loose_cobble", name="Loose Cobble", rarity="rare", slots=["unit"],
               text="When summoned: Your Nexus gets +1 Power.", look="a square grey cobblestone with a tiny stern face",
               arch="bulwark", abilities=[ab("on_summon", arm(1))])
ch.level_items = level_items(("mortar_boy", "Mortar Boy", VEST), ("arrow_slit_archer", "Arrow-Slit Archer", VEST),
                             ("murder_holes", "Murder Holes", INSIGHT), ("wall_warden", "Warden of the North Wall", WHET),
                             ("night_porter", "Night Porter", WHET))
ch.story = [("The Draughty Hall", "There is a draught in {adventure}, and the masons cannot find where it comes in.",
             "Berengar was sighing. He stopped when somebody asked him how he was."),
            ("The Siege of Tuesday", "An army has brought ladders to {adventure}. The wall has been watching them count the rungs.",
             "It let them get to the top. Then it leaned."),
            ("The New Gate", "The council of {adventure} wants to knock a new gate through the north wall.",
             "They held a vote. The wall voted twice."),
            ("The Last Stone Short", "One wall is still a stone short, beyond {adventure}, and the enemy knows it.",
             "Berengar stood up. All of him.")]
ch.look = ("a bearded stonemason half emerged from a castle wall, his body made of the same grey blocks, moss in his beard",
           "the high grey walls of a fortified market town under heavy clouds")
ch.final_look = "an entire castle standing up on legs of masonry, banners flying, a kind stern face in the gatehouse"
ch.star_motif = "a castle tower with a stone fist"
ch.relic_look = "a single squared grey stone with the print of a human hand pressed into it"

B.unit("wall_sentry", "Greywall Sentry", 2, 2, 5, [], "When summoned: Your Nexus gets +1 Power.", [ab("on_summon", arm(1))],
       "common", "a bored sentry in a grey tabard leaning on a spear on a wall walk", general=True, subtypes=["soldier"])
B.spell("stone_answer", "Stone Answer", 2, "fast", "Your Nexus gets +2 Power and strikes the weakest enemy.", [arm(2), hit()],
        "common", "a single block shooting out of a wall like a cannonball", general=True, kw=[KEEP])
