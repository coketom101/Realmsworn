"""Eirlys Highmere (Veilspire, Expansion 1, 2026-12-22): she sits on the Stone Throne in the frozen tower and on the Glass
Throne in its reflection. You defend two Nexuses (op second_throne), sit on one at a time, may change once a round (action
throne), and lose only when both have fallen. Condition on_throne {seat 1 stone, 2 glass}; triggers throne_changed,
throne_falls; counter thrones_changed."""
from champions63.small_extras import *

B = Batch("expansion1", "eirlys")
THR = B.keyword("two_thrones", "Two Thrones",
                "You have two Nexuses, the Stone Throne and the Glass Throne, and sit on one. Change once a round. You lose "
                "when both fall.", glyph="two tall thrones, one the mirror image of the other", look="ward", ai_value=0.0)
STONE = cond("on_throne", seat=1)
GLASS = cond("on_throne", seat=2)


def moved(*e, **k):
    return ab("throne_changed", *e, **k)


def mend(n):
    return op("heal_throne", amount=n)


MOVE = op("change_throne")

ch = B.champion("eirlys", "Eirlys Highmere", "Who Sits Twice", "Veilspire", "the Hall of Two Chairs",
                "The tower of Veilspire has a twin in the ice below it, and the twin has a throne too. When assassins came for "
                "the queen, Eirlys stood up, sat down on the other side of the ice, and watched them stab an empty chair.",
                "control", ["defence", "growth"], "intermediate", ["bulwark", "healing"], "knight", "mirror")
B.form("eirlys", "Eirlys Highmere", 4, 6, 8, [THR],
       "Round Start: Grant all allies +0|+2 on the Stone Throne, or +2|+0 on Glass. Level up: Change thrones 2 times.",
       [rs(when(perm("all_allies", 0, 2), STONE), when(perm("all_allies", 2, 0), GLASS))],
       "a pale composed queen with black hair and a silver circlet on a stone throne, her reflection in the ice floor sitting "
       "on a throne of glass", level_up=lu("thrones_changed", 2, "eirlys_2"))
B.form("eirlys_2", "Eirlys, Through the Ice", 4, 8, 10, [THR],
       "When you change thrones: Grant all allies +1|+1 and heal your other throne 3. Level up: Change 5 times.",
       [moved(perm("all_allies", 1, 1), mend(3))],
       "the black-haired queen stepping calmly through a sheet of ice, half of her stone grey and half of her clear glass",
       level_up=lu("thrones_changed", 5, "eirlys_3"))
B.form("eirlys_3", "Eirlys, Queen on Both Sides", 4, 10, 13, [THR, "spellshield"],
       "When you change thrones: Grant all allies +2|+2, heal your other throne 4 and stun the strongest enemy.",
       [moved(perm("all_allies", 2, 2), mend(4), stun("strongest_enemy"))],
       "two identical queens back to back on one great throne, one of dark stone and one of bright glass, a tower above and "
       "a tower below")

B.unit("mirror_page", "Mirror Page", 1, 4, 5, [], "When you change thrones: I get +1|+1.", [moved(perm("self", 1, 1))],
       "common", "a young page bowing to his own reflection in a polished ice floor")
B.unit("stone_guard", "Guard of the Stone Throne", 2, 4, 7, [], "Round Start: On the Stone Throne, I get +0|+2.",
       [rs(when(perm("self", 0, 2), STONE))], "common", "an armoured guard of grey granite holding a tower shield")
B.unit("glass_guard", "Guard of the Glass Throne", 2, 6, 4, [], "Round Start: On the Glass Throne, I get +2|+0.",
       [rs(when(perm("self", 2, 0), GLASS))], "common", "a slender guard in transparent glass armour with a long glass spear")
B.spell("step_through", "Step Through", 1, "burst", "Change thrones. Draw 1.", [MOVE, draw(1)], "common",
        "a boot stepping down through ice as if it were water, ripples spreading")
B.spell("stabbed_chair", "Daggers for Nobody", 2, "fast", "Change thrones. Stun an enemy.", [MOVE, stun("chosen")], "rare",
        "daggers stuck in the back of an empty throne", target="enemy_unit")
B.unit("twice_sworn", "Twice-Sworn Knight", 3, 6, 7, [], "When you change thrones: Grant a random ally +1|+1.",
       [moved(perm("random_ally", 1, 1))], "common", "a knight kneeling between two mirrored thrones, sword on the floor")
B.landmark("hall_of_two_chairs", "Hall of Two Chairs", 3, "Round Start: Heal your Nexus 1 and your other throne 2.",
           [rs(heal("own_nexus", 1), mend(2))], "rare", "a long frozen hall with a throne at each end, one stone and one glass")
B.unit("ice_chamberlain", "Ice Chamberlain", 4, 6, 8, [], "When summoned: Change thrones. Heal your other throne 5.",
       [ab("on_summon", MOVE, mend(5))], "rare", "a tall chamberlain with a frosted staff opening a door in a frozen lake")
B.champion_spell("the_other_side", "On the Other Side", 3, "fast", "Change thrones. Grant all allies +1|+2.",
                 [MOVE, perm("all_allies", 1, 2)], "a queen's hand meeting its reflection on a sheet of ice", kw=[THR])

B.unit("doorkeeper_twins", "Doorkeeper of the Deep Hall", 1, 3, 6, [], "When summoned: Heal your other throne 3.",
       [ab("on_summon", mend(3))], "common", "a small stern doorkeeper with a lantern standing on a frozen pond", support=True)
B.unit("shard_courtier", "Shard Courtier", 2, 5, 5, [], "On the Glass Throne: When summoned, deal 2 to an enemy at random.",
       [ab("on_summon", dmg("random_enemy", 2), cond=GLASS)], "common", "an elegant courtier with a coat of glass splinters",
       support=True)
B.unit("granite_courtier", "Granite Courtier", 2, 4, 6, [], "On the Stone Throne: When summoned, grant all allies +0|+1.",
       [ab("on_summon", perm("all_allies", 0, 1), cond=STONE)], "common", "a heavy courtier with a cloak carved from granite",
       support=True)
B.spell("shared_wound", "Shared Wound", 2, "burst", "Heal your Nexus 4 and your other throne 4.", [heal("own_nexus", 4), mend(4)],
        "common", "two reflected hands holding one bandage between them", support=True)
B.spell("glass_verdict", "Glass Verdict", 3, "fast", "Deal 3 to an enemy, or 5 on the Glass Throne.",
        [when(dmg("chosen", 3), NOT(GLASS)), when(dmg("chosen", 5), GLASS)], "rare",
        "a huge shard of glass falling point first like a sword", target="enemy_unit", support=True)
B.landmark("moon_under_ice", "The Moon Under the Ice", 2, "When you change thrones: Draw 1. Round Start: Grant your weakest ally +1|+1.",
           [moved(draw(1)), rs(perm("weakest_ally", 1, 1))],
           "rare", "a full moon shining up from beneath a frozen lake", support=True)
B.unit("the_understudy", "The Reflection's Understudy", 3, 6, 6, [], "When a throne falls: Grant all allies +3|+3.",
       [ab("throne_falls", perm("all_allies", 3, 3))], "epic", "a mirror image climbing out of a cracked wall mirror", support=True)
B.spell("raise_the_fallen", "Raise the Fallen Chair", 4, "slow", "Your other throne stands again and heals 10. Grant all allies +1|+2.",
        [op("heal_throne", amount=10, raise_=True), perm("all_allies", 1, 2)], "epic", "broken pieces of a throne floating back together", support=True)
big(B, "the_tower_below", "The Tower Below", 7, 8, 13, ["tough"], "When you change thrones: I get +2|+2 and stun the weakest enemy.",
    [moved(perm("self", 2, 2), stun("weakest_enemy"))], "epic",
    "a colossal golem shaped like an upside-down ice tower rising through the floor of a hall", subtypes=["construct"])

ch.innate = [innate("the_second_chair", "The Second Chair", "eirlys",
                    "Game Start: Raise the Glass Throne, a second Nexus with 50% of your health.",
                    gs(op("second_throne", percent=50)))]
ch.deck = {X + "eirlys": 2, X + "the_other_side": 2, X + "mirror_page": 2, X + "stone_guard": 2, X + "glass_guard": 2,
           X + "step_through": 2, X + "twice_sworn": 2, X + "stabbed_chair": 1, X + "shard_courtier": 2,
           X + "granite_courtier": 2, X + "the_tower_below": 1}
ch.reward_cards = [X + "ice_chamberlain", X + "stabbed_chair", X + "hall_of_two_chairs"]
ch.stars = {
    1: S("Practised Steps", "Game Start: Add 1 throne change toward my level-up. When you change thrones: Grant your weakest "
         "ally +2|+2.", gs(ctr("thrones_changed", 1)), moved(perm("weakest_ally", 2, 2))),
    2: S("A Door in the Ice", "Game Start: Gain 1 mana gem and create a Step Through in hand.",
         gs(gem(), create(X + "step_through"))),
    3: S("Court in Session", "Round Start: On the Stone Throne, heal your Nexus 3. On the Glass Throne, deal 1 to all enemies.",
         rs(when(heal("own_nexus", 3), STONE), when(dmg("all_enemies", 1), GLASS))),
    4: S("Never the Same Chair", "Round End: Change thrones.", re_(MOVE)),
    5: S("Circlet of Ice and Stone", "When you change thrones: Grant your champions +2|+2.",
         moved(perm("ally_champions", 2, 2))),
    6: S("Long Live Both Queens", "When a throne falls: It stands again at half health. Kill the strongest enemy.",
         ab("throne_falls", op("heal_throne", amount={"div": [{"nexus_max": "own"}, 2]}, raise_=True),
            op("kill", target="strongest_enemy"), per_game=2)),
}
ch.alone3 = True
ch.sig = ("Circlet of Both Courts", 1, 4, ["tough"])
ch.sig_text = "+1|+4 and Tough. When you change thrones: Draw 1."
ch.sig_abilities = [moved(draw(1))]
ch.relic = ("Splinter of the Glass Throne", "Round Start: Heal your other throne 3. When you change thrones: Refill 1 mana.",
            [rs(mend(3)), moved(op("refill_mana", amount=1))])
ch.mark3 = ("Mark of the Stone Throne", "Sit. The mountain will hold you.",
            "Round End: On the Stone Throne, grant all allies +0|+1. On Glass, +1|+0.",
            [re_(when(perm("all_allies", 0, 1), STONE), when(perm("all_allies", 1, 0), GLASS))])
ch.mark6 = ("Mark of the Glass Throne", "Everything it reflects, it keeps.",
            "When you change thrones: Frostbite the strongest and the weakest enemy.",
            [moved(frost("strongest_enemy"), frost("weakest_enemy"))])
ch.item = dict(slug="folding_mirror", name="Folding Mirror", rarity="rare", slots=["unit"],
               text="When summoned: Heal your other throne 3.", look="a small silver folding mirror showing a room that is not there",
               arch="bulwark", abilities=[ab("on_summon", mend(3))])
ch.level_items = level_items(("mirror_page", "Mirror Page", WHET), ("stone_guard", "Guard of the Stone Throne", WHET),
                             ("glass_guard", "Guard of the Glass Throne", VEST), ("step_through", "Step Through", INSIGHT),
                             ("twice_sworn", "Twice-Sworn Knight", VEST))
ch.story = [("The Empty Audience", "Petitioners in {adventure} kneel to an empty throne and swear it answers them.",
             "It does. You have to look at the floor."),
            ("The Assassin's Mistake", "A blade was sent from {adventure} for the queen on the stone chair.",
             "It found the chair. The queen was having tea on the other side of the ice."),
            ("The Thaw", "Spring has come too early to {adventure}, and the ice under the tower is thinning.",
             "Eirlys sat very still for a week, one hand on each throne, until the frost came back."),
            ("The Third Chair", "There is another tower in {adventure}, and another queen, and she has been waiting.",
             "They talked all night. In the morning only one of them stood up, and nobody asked which.")]
ch.look = ("a pale composed queen with black hair and a silver circlet on a stone throne, her reflection on a throne of glass",
           "a vast frozen throne hall with a mirror-smooth ice floor")
ch.final_look = "two identical queens back to back on one great throne, one of dark stone and one of bright glass"
ch.star_motif = "a throne and its reflection"
ch.relic_look = "a long splinter of clear glass shaped like the arm of a throne, faintly glowing"

B.unit("glazier_of_the_spire", "Spire Glazier", 2, 3, 4, [], "When summoned: Heal your Nexus 3.", [ab("on_summon", heal("own_nexus", 3))],
       "common", "a woman carrying a tall pane of glass across a snowy bridge", general=True)
B.unit("reflected_squire", "Reflected Squire", 3, 4, 4, [], "When summoned: Stun the weakest enemy.",
       [ab("on_summon", stun("weakest_enemy"))], "common", "a squire saluting while his reflection draws a sword", general=True)
