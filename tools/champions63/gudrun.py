"""Gudrun Gatefall (Varrow Marches, Expansion 1, 2026-12-22): a gate breaker. Any enemy Nexus gets a guard bar (op
raise_guard; bosses have their own), her cards batter it (op batter), and a broken guard means the enemy can do nothing
until the round ends and loses one of its powers to her (op steal_power; a boss's power is hers for the adventure)."""
from champions63.small_extras import *

B = Batch("expansion1", "gudrun")
BAT = B.keyword("batter", "Batter",
                "Batter N: Take N off the enemy's guard bar. When it breaks, they can't play or attack until the round "
                "ends.", glyph="an iron ram's head striking a cracked gate", look="cracks", ai_value=0.0)


def batter(n):
    return op("batter", amount=n)


def guard(n):
    return op("raise_guard", amount=n)


def steal(*otherwise):
    return op("steal_power", otherwise=list(otherwise))


def broken(*e, **k):
    return ab("guard_broken", *e, **k)


ch = B.champion("gudrun", "Gudrun Gatefall", "The Uninvited", "Varrow Marches", "the toll-gates of the lower March",
                "Every lord on the border built a gate across Gudrun's road and charged her to walk home. She does not pay "
                "tolls any more. She keeps the hinges.",
                "midrange", ["removal", "growth"], "beginner", ["assault", "thievery"], "soldier", "anvil")
B.form("gudrun", "Gudrun Gatefall", 4, 5, 7, [BAT],
       "When summoned: Guard the enemy Nexus with 5. Attack: Batter 3. Guard broken: Steal a power. Level up: Break 1.",
       [ab("on_summon", guard(5)), ab("on_attack", batter(3)), broken(steal(perm("self", 3, 3)))],
       "a huge good-humoured woman with a grey braid and an iron-shod log on her shoulder, a splintered castle gate behind her",
       level_up=lu("guard_breaks", 1, "gudrun_2"))
B.form("gudrun_2", "Gudrun, Through the Gate", 4, 7, 9, [BAT],
       "Attack: Batter 4. Guard broken: Steal a power and grant all allies +2|+1. Level up: Break 2.",
       [ab("on_summon", guard(5)), ab("on_attack", batter(4)), broken(steal(perm("self", 3, 3)), perm("all_allies", 2, 1))],
       "the grey-braided woman bursting shoulder first through an oak gate, splinters and iron bands flying",
       level_up=lu("guard_breaks", 2, "gudrun_3"))
B.form("gudrun_3", "Gudrun, No Door Too Great", 4, 10, 12, [BAT, "overwhelm"],
       "Attack: Batter 5. Guard broken: Steal a power, grant all allies +3|+2 and stun all enemies.",
       [ab("on_summon", guard(5)), ab("on_attack", batter(5)), broken(steal(perm("self", 3, 3)), perm("all_allies", 3, 2),
                                                                     stun("all_enemies"))],
       "the grey-braided woman standing on a fallen fortress wall wearing its gates as pauldrons, keys of many castles on her "
       "belt")

B.unit("ladder_runner", "Ladder Runner", 1, 3, 3, [], "When summoned: Batter 1.", [ab("on_summon", batter(1))], "common",
       "a wiry youth sprinting with a tall siege ladder over his head")
B.unit("log_team", "Log Team", 2, 4, 3, [], "Attack: Batter 1.", [ab("on_attack", batter(1))], "common",
       "six laughing villagers carrying a tree trunk between them at a run")
B.unit("hinge_thief", "Hinge Thief", 2, 3, 3, [], "Guard broken: Draw 2.", [broken(draw(2))], "common",
       "a skinny woman unscrewing the hinges of a castle door by moonlight", subtypes=["pirate"])
B.spell("crack_the_mortar", "Crack the Mortar", 2, "fast", "Deal 2 to an enemy. Batter 2.", [dmg("chosen", 2), batter(2)],
        "common", "a chisel driven into a castle wall, a crack racing up the stones", target="enemy_unit", kw=[BAT])
B.unit("toll_refuser", "Toll Refuser", 3, 4, 4, [], "When summoned: Guard the enemy Nexus with 5. Batter 1.",
       [ab("on_summon", guard(5), batter(1))], "common", "a stubborn farmer with folded arms standing before a toll bar")
B.landmark("gatepost_trophies", "Gatepost Trophies", 3, "Guard broken: Grant all allies +2|+2 and draw 1.",
           [broken(perm("all_allies", 2, 2), draw(1))], "rare", "a hillside planted with broken gates from many castles")
B.spell("all_together_now", "All Together Now", 3, "slow", "Grant all allies +1|+0. Batter 1 for each ally.",
        [perm("all_allies", 1, 0), batter(N("allies"))], "rare", "a crowd of villagers pushing a wall over by hand",
        kw=[BAT])
B.unit("wall_walker", "Wall Walker", 4, 5, 5, ["challenger"], "Strike: Batter 1.", [ab("on_strike", batter(1))], "rare",
       "an armoured man balancing along the top of a battlement with a warhammer")
B.champion_spell("knock_knock", "Knock Knock", 3, "fast", "Batter 3. Grant an ally +2|+2.", [batter(3), perm("chosen", 2, 2)],
                 "a giant fist-shaped iron ram knocking on a castle gate", target="ally_unit", kw=[BAT])

B.unit("gate_goat", "Gate Goat", 1, 3, 3, [], "Nexus Strike: Batter 2.", [ab("on_nexus_strike", batter(2))], "common",
       "a stocky goat with an iron helmet lowering its horns at a wooden door", support=True, subtypes=["beast"])
B.unit("rubble_picker", "Rubble Picker", 2, 2, 4, [], "Guard broken: I get +3|+3.", [broken(perm("self", 3, 3))], "common",
       "a girl sorting good stones out of a collapsed wall", support=True)
B.spell("loose_brick", "Loose Brick", 1, "burst", "Batter 1. Draw 1.", [batter(1), draw(1)], "common",
        "a single brick sliding out of a wall, light shining through the gap", support=True, kw=[BAT])
B.unit("under_the_wall", "Tunnel Moles", 3, 3, 4, [], "When summoned: Batter 2. Round Start: Batter 1.",
       [ab("on_summon", batter(2)), rs(batter(1))], "rare", "a family of armoured moles digging under a fortress wall",
       support=True, subtypes=["beast"])
B.spell("while_they_reel", "While They Reel", 2, "fast", "Deal 3 to an enemy. If you've broken a guard: Draw 1.",
        [dmg("chosen", 3), when(draw(1), cmp(C("guard_breaks"), ">=", 1))], "common",
        "soldiers stumbling in dust as raiders leap through a broken gate", target="enemy_unit", support=True)
B.landmark("the_big_log", "The Big Log", 2, "Round Start: Batter 1 and grant your strongest ally +2|+1.",
           [rs(batter(1), perm("strongest_ally", 2, 1))], "rare", "an enormous iron-banded log hanging on chains from a frame",
           support=True)
B.unit("keys_of_the_house", "Keeper of Taken Keys", 4, 4, 5, [], "Guard broken: Create a Knock Knock in hand.",
       [broken(create(X + "knock_knock"))], "common", "a woman wearing a coat covered in hundreds of stolen keys", support=True)
B.spell("open_road", "The Open Road", 4, "slow", "Batter 4. Grant all allies +1|+1.", [batter(4), perm("all_allies", 1, 1)],
        "common", "a road running straight through a row of broken gates into the sunrise", support=True, kw=[BAT])
big(B, "the_walking_ram", "Grandfather Ram", 7, 6, 6, ["overwhelm"], "When summoned: Batter 4. Guard broken: Grant all allies Overwhelm.",
    [ab("on_summon", batter(4)), broken(grant("all_allies", "overwhelm"))], "epic",
    "a mammoth old ram with horns like tower gates and moss on its back, charging downhill", subtypes=["beast"])

ch.deck = {X + "gudrun": 2, X + "knock_knock": 2, X + "ladder_runner": 2, X + "log_team": 2, X + "hinge_thief": 2,
           X + "crack_the_mortar": 2, X + "toll_refuser": 2, X + "gate_goat": 2, X + "rubble_picker": 2, X + "loose_brick": 1,
           X + "the_walking_ram": 1}
ch.reward_cards = [X + "wall_walker", X + "all_together_now", X + "gatepost_trophies"]
ch.stars = {
    1: S("No Such Thing as Locked", "Game Start: Guard the enemy Nexus with 4. Round Start: Batter 2. When an ally strikes "
         "the enemy Nexus: Batter 1.", gs(guard(4)), rs(batter(2)), ab("ally_strikes_nexus", batter(1))),
    2: S("Travelling Light", "Game Start: Gain 1 mana gem and create a Loose Brick in hand.",
         gs(gem(), create(X + "loose_brick"))),
    3: S("Hinges for Breakfast", "Guard broken: Grant your champions +3|+3 and your strongest ally +4|+0.",
         broken(perm("ally_champions", 3, 3), perm("strongest_ally", 4, 0))),
    4: S("What Was Yours", "Round Start: If you've broken a guard, heal your Nexus 6 and grant all allies +2|+3.",
         rs(when(heal("own_nexus", 6), cmp(C("guard_breaks"), ">=", 1)), when(perm("all_allies", 2, 3), cmp(C("guard_breaks"), ">=", 1)))),
    5: S("Shoulder First", "When your champion attacks: Batter 2 and grant it +2|+2.",
         ab("ally_attacks", batter(2), perm("event_unit", 2, 2), cond=cond("event_unit_is_champion"))),
    6: S("The House Is Mine", "Guard broken: Stun all enemies and steal 2 powers. If there are none, draw 2 and gain 2 mana gems.",
         broken(stun("all_enemies"), op("steal_power", count=2, otherwise=[draw(2), gem(2)]))),
}
ch.alone3 = True
ch.sig = ("Gate-Iron Pauldrons", 3, 3, ["tough"])
ch.sig_text = "+3|+3 and Tough. Strike: Batter 1."
ch.sig_abilities = [ab("on_strike", batter(1))]
ch.relic = ("Hinge of the First Gate", "Round Start: Guard the enemy Nexus with 3, then Batter 1.",
            [rs(guard(3), batter(1))])
ch.mark3 = ("Mark of the Uninvited", "The door was open. It is now.", "Guard broken: Heal your Nexus 4 and draw 1.",
            [broken(heal("own_nexus", 4), draw(1))])
ch.mark6 = ("Mark of the Open Road", "There used to be a wall here.",
            "Guard broken: Deal 4 to all enemies.", [broken(dmg("all_enemies", 4))])
ch.item = dict(slug="ram_head", name="Iron Ram Head", rarity="rare", slots=["unit"],
               text="Attack: Batter 1.", look="a small cast-iron ram's head on a leather strap", arch="assault",
               abilities=[ab("on_attack", batter(1))])
ch.level_items = level_items(("ladder_runner", "Ladder Runner", WHET), ("log_team", "Log Team", VEST),
                             ("hinge_thief", "Hinge Thief", VEST), ("crack_the_mortar", "Crack the Mortar", INSIGHT),
                             ("gate_goat", "Gate Goat", WHET))
ch.story = [("The Toll", "A new gate stands across the road to {adventure}. The toll is everything you have.",
             "Gudrun had a log. It turned out to be the right change."),
            ("The Lord of Seven Doors", "The lord of {adventure} sleeps behind seven doors, each stronger than the last.",
             "She knocked on all seven. He answered the eighth, which was a window."),
            ("The Gate Without a Wall", "A single gate stands alone in {adventure}, and nobody dares walk around it.",
             "Gudrun walked around it. Then she came back and broke it anyway, on principle."),
            ("The Way Home", "One gate is left between Gudrun and her own front door in {adventure}.",
             "It was open. Her mother had left a lamp in the window.")]
ch.look = ("a huge good-humoured woman with a grey braid and an iron-shod log on her shoulder",
           "a splintered castle gate on a green border road at dawn")
ch.final_look = "the grey-braided woman standing on a fallen fortress wall wearing its gates as pauldrons"
ch.star_motif = "a broken castle gate"
ch.relic_look = "a heavy rusted iron gate hinge torn from its post, a splinter of oak still attached"

B.unit("march_wrecker", "March Wrecker", 3, 3, 2, [], "When summoned: Guard the enemy Nexus with 5. Attack: Batter 2.",
       [ab("on_summon", guard(5)), ab("on_attack", batter(2))], "common", "a man with a sledgehammer grinning at a stone wall",
       general=True)
B.spell("shake_the_gate", "Shake the Gate", 2, "fast", "Batter 2. Stun the weakest enemy.", [batter(2), stun("weakest_enemy")],
        "common", "a heavy portcullis rattling in its frame, dust falling", general=True, kw=[BAT])
