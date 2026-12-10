"""Kragmaw the Ruinous (Crimson Reach, Expansion 1; design-space champion 2026-12-08, Thomas asked for this one by
name from the MTG list): Ruin N, a stacking keyword. When a unit with Ruin attacks, the N weakest enemy followers die
(op repeat over kill weakest_enemy_follower; counter ruined). Our own word and rule; no card names or text taken."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "kragmaw")
CR = "Crimson Reach"
HAS_FOLLOWER = cmp({"count": "enemies"}, ">=", 1)

RUIN = B.keyword("ruin", "Ruin",
                 "Ruin N: When I attack, the N weakest enemy followers die.",
                 abilities=[ab("on_attack", op("repeat", times={"stacks": X + "ruin"},
                                                effects=[when(ctr("ruined"), HAS_FOLLOWER),
                                                         op("kill", target="weakest_enemy_follower")]))],
                 glyph="a cracked stone tablet crumbling to dust under a clawed foot", look="embers", stacking=True,
                 ai_value=1.2)


def give_ruin(target, n=1, **kw):
    return op("add_stacks", target=target, keyword=RUIN, amount=n, **kw)


ch = B.champion("kragmaw", "Kragmaw the Ruinous", "the Ruinous", CR, "the broken causeways of old Karsk",
                "Kragmaw was a siege beast that outlived its masters, its war and its city. It wanders the Crimson "
                "Reach now, and wherever it walks, the small things in its path are simply gone.",
                "aggro", ["removal", "growth"], "beginner", ["removal", "assault"], "giant", "skull")
B.form("kragmaw", "Kragmaw the Ruinous", 4, 6, 6, [RUIN, "overwhelm"],
       "When summoned: Kill the weakest enemy follower. Level up: Ruin has destroyed 3 enemies.",
       [ab("on_summon", op("kill", target="weakest_enemy_follower"))],
       "a colossal horned siege beast with broken chains on its legs, stone crumbling under its feet",
       level_up=lu("ruined", 3, "kragmaw_2"))
B.form("kragmaw_2", "Kragmaw, the Unmaker", 4, 8, 8, [RUIN, "overwhelm"],
       "Round Start: Give me 1 Ruin. Level up: Ruin has destroyed 6 enemies.", [rs(give_ruin("self"))],
       "the siege beast tearing through a stone wall, the masonry turning to dust around it",
       level_up=lu("ruined", 6, "kragmaw_3"))
B.cards[-1]["stacks"] = {RUIN: 2}
B.form("kragmaw_3", "Kragmaw, World-Ender", 4, 10, 10, [RUIN, "overwhelm", "fearsome"],
       "Round Start: Give me 1 Ruin. When I attack: Give other attacking allies 1 Ruin.",
       [rs(give_ruin("self")), ab("on_attack", give_ruin("attacking_allies"))],
       "the siege beast standing on the ruins of a whole city under a blood-red sky")
B.cards[-1]["stacks"] = {RUIN: 3}

# own cards
B.unit("ruinsworn_cultist", "Ruinsworn Cultist", 1, 3, 3, [], "Last Breath: Give your strongest ally 1 Ruin.",
       [ab("on_death", give_ruin("strongest_ally"))], "common",
       "a hooded cultist in red rags kneeling before a crumbling idol", subtypes=["bloodsworn"])
B.unit("rubble_gnasher", "Rubble Gnasher", 4, 5, 5, [RUIN], "", [], "common",
       "a squat beast with jaws like a quarry, chewing on a broken pillar", stacks={X + "ruin": 1},
       subtypes=["beast"])
B.unit("ruinous_brute", "Ruinous Brute", 5, 5, 6, [RUIN, "overwhelm"], "", [], "rare",
       "a hulking brute with a wrecking-ball fist, the wall behind him falling down", stacks={X + "ruin": 1},
       subtypes=["bloodsworn"])
B.spell("taste_of_ruin", "Taste of Ruin", 2, "burst", "Give an ally 1 Ruin.", [give_ruin("chosen")], "common",
        "a drop of black blood falling onto a beast's tongue, its eyes going red", target="ally_unit", kw=[RUIN])
B.unit("bone_grinder", "Bone Grinder", 4, 5, 5, ["overwhelm"], "When I attack: Deal 1 to all enemies.",
       [ab("on_attack", op("damage", target="all_enemies", amount=1))], "rare",
       "a monstrous cart with grinding iron wheels pulled by a red-eyed beast", subtypes=["construct"])
B.spell("crumbling_earth", "Crumbling Earth", 3, "slow", "Kill the weakest enemy follower. Draw 1.",
        [op("kill", target="weakest_enemy_follower"), draw(1)], "common",
        "the ground splitting open and swallowing a line of enemy soldiers")
B.landmark("doom_drums", "Doom Drums", 3, "Round Start: Grant your allies with Ruin +1|+1.",
           [rs(perm("all_allies", 1, 1, with_keyword=RUIN))], "rare",
           "huge war drums of stretched red hide beaten by cultists on a ruined wall")
B.unit("herald_of_ruin", "Herald of Ruin", 3, 4, 5, [], "When summoned: Give your strongest other ally 1 Ruin.",
       [ab("on_summon", give_ruin("strongest_other_ally"))], "common",
       "a gaunt herald blowing a cracked horn from a toppled watchtower", subtypes=["bloodsworn"])
B.unit("causeway_stalker", "Causeway Stalker", 3, 5, 4, ["quick_attack"],
       "When an enemy dies: Grant me +1|+0.", [ab("enemy_dies", perm("self", 1, 0))], "common",
       "a lean red hound slinking through broken causeway stones", subtypes=["beast"])
B.champion_spell("call_of_ruin", "Call of Ruin", 4, "slow", "Give an ally 2 Ruin and +2|+2.",
                 [give_ruin("chosen", 2), perm("chosen", 2, 2)],
                 "a siege beast raising its head to a red sky as the ruins around it start to shake",
                 target="ally_unit")

# support cards (8)
B.unit("rubble_crow", "Rubble Crow", 2, 4, 5, [], "When an enemy dies: Grant me +1|+0.",
       [ab("enemy_dies", perm("self", 1, 0))], "common", "a carrion bird with an iron beak picking at old bones",
       support=True, subtypes=["beast"])
B.unit("wasteland_raider", "Wasteland Raider", 4, 4, 4, [RUIN, "quick_attack"], "", [], "rare",
       "a raider in red leathers on a charging war-boar", stacks={X + "ruin": 1}, support=True,
       subtypes=["bloodsworn"])
B.spell("hollow_out", "Hollow Out", 1, "burst", "Kill an enemy follower with 2 or less Power.",
        [op("kill", target="chosen", max_power=2)], "common",
        "a small enemy soldier crumbling to dust in a gust of red wind", target="enemy_unit", support=True)
B.spell("ruinsong", "Ruinsong", 3, "slow", "Give your strongest ally 1 Ruin and Overwhelm.",
        [give_ruin("strongest_ally"), grant("strongest_ally", "overwhelm")], "common",
        "cultists chanting around a fire as their champion's shadow grows huge on the cliff", support=True,
        kw=[RUIN])
B.unit("dust_eater", "Dust Eater", 5, 6, 6, [], "When summoned: Kill the weakest enemy follower.",
       [ab("on_summon", op("kill", target="weakest_enemy_follower"))], "rare",
       "a huge burrowing beast surfacing in a cloud of dust, swallowing a soldier whole", support=True,
       subtypes=["beast"])
B.landmark("ruined_shrine", "Ruined Shrine", 2, "Round Start: Kill the weakest enemy follower if it has 1 Power or less.",
           [rs(op("kill", target="weakest_enemy_follower", max_power=1))], "common",
           "a shattered shrine where small creatures that wander in never come out", support=True)
B.spell("end_of_days", "End of Days", 6, "slow", "Give all allies 1 Ruin.", [give_ruin("all_allies")], "epic",
        "a red sky over a ruined plain, an army of beasts marching under it", support=True, kw=[RUIN])
B.unit("gorge_tyrant", "Gorge Tyrant", 6, 7, 7, [RUIN, "fearsome"], "", [], "epic",
       "a towering horned beast climbing out of a red gorge, rocks falling from its back", stacks={X + "ruin": 1},
       support=True, subtypes=["beast"])

ch.deck = {X + "kragmaw": 2, X + "call_of_ruin": 2, X + "ruinsworn_cultist": 2, X + "herald_of_ruin": 2,
           X + "causeway_stalker": 2, X + "cave_in": 2, X + "rubble_gnasher": 2, X + "crumbling_earth": 2,
           X + "rubble_crow": 2, X + "hollow_out": 2}
ch.reward_cards = [X + "ruinous_brute", X + "bone_grinder", X + "doom_drums"]

ch.stars = {
    1: S("Hungry Earth", "Game Start: Create a Taste of Ruin in hand and count 2 enemies toward Kragmaw's level-up.",
         gs(create(X + "taste_of_ruin"), ctr("ruined", 2))),
    2: S("Broken Chains", "Game Start: Gain 1 mana gem and create a Ruinsworn Cultist in hand.",
         gs(gem(), create(X + "ruinsworn_cultist"))),
    3: S("Ruin Upon Ruin", "When an ally with Ruin attacks: Give it 1 more Ruin and +2|+0 this round.",
         ab("ally_attacks", give_ruin("event_unit"), temp("event_unit", 2, 0), cond=cond("event_unit_has_stacks", keyword=RUIN, value=1))),
    4: S("Spreading Ruin", "Round Start: Give your allies with Ruin 1 more Ruin.",
         rs(give_ruin("all_allies", with_keyword=RUIN))),
    5: S("Feast on Rubble", "When an enemy dies: Grant your strongest ally +1|+1.",
         ab("enemy_dies", perm("strongest_ally", 1, 1))),
    6: S("World-Ender", "Round Start: Give all allies 1 Ruin.", rs(give_ruin("all_allies"))),
}
ch.alone3 = True
ch.sig = ("Maw-Tooth Torc", 2, 1, ["quick_attack"])
ch.sig_text = "+2|+1 and Quick Attack. When I kill a unit: Grant me +1|+1."
ch.sig_abilities = [ab("on_kill", perm("self", 1, 1))]
ch.relic = ("Broken Siege Chain", "Game Start: Give your champion cards 1 Ruin Everywhere.",
            [gs(give_ruin("ally_champions", everywhere=True))])
ch.mark3 = ("Mark of the Ruinous", "It does not hate the small things. It just does not see them.",
            "When an enemy dies while you attack: Grant your champions +1|+0.",
            [ab("enemy_dies", perm("ally_champions", 1, 0), cond=cmp({"count": "attackers"}, ">=", 1))])
ch.mark6 = ("Mark of the World-Ender", "Cities are only rubble that has not happened yet.",
            "Round Start: Give your strongest ally 1 Ruin and +1|+1.",
            [rs(give_ruin("strongest_ally"), perm("strongest_ally", 1, 1))])
ch.item = dict(slug="rubble_crown", name="Rubble Crown", rarity="rare", slots=["unit"],
               text="When summoned: Give me 1 Ruin.", look="a crude crown of broken masonry bound with red rope",
               arch="removal", abilities=[ab("on_summon", give_ruin("self"))])
ch.level_items = level_items(("rubble_gnasher", "Rubble Gnasher", VEST), ("causeway_stalker", "Causeway Stalker", WHET),
                             ("herald_of_ruin", "Herald of Ruin", VEST), ("ruinsworn_cultist", "Ruinsworn Cultist", WHET),
                             ("rubble_crow", "Rubble Crow", VEST))
ch.story = [("The Toll Bridge", "Bandits in {adventure} have built a toll bridge right across Kragmaw's path.",
             "Kragmaw did not pay. There is no bridge now, and no bandits either."),
            ("The Siege That Never Ended", "An old siege still grinds on in {adventure}, long after its reasons died.",
             "Kragmaw remembered the sound of it and came to look. Both armies went home."),
            ("The Last Wall", "The last wall of old Karsk still stands in {adventure}.",
             "Kragmaw leaned on it, the way it used to lean on walls in the war. Then it walked on."),
            ("The Red Sky", "The sky over {adventure} has gone red, and an army waits under it.",
             "Kragmaw walked into the army. Where it walked, the army simply was not.")]
ch.look = ("a colossal horned siege beast with broken chains on its legs, stone crumbling under its feet",
           "a red sky over a plain of broken causeways and fallen city walls")
ch.final_look = "the siege beast standing on the ruins of a whole city under a blood-red sky"
ch.star_motif = "a cracked horned skull over crumbling stones"
ch.relic_look = "a length of huge broken iron chain, each link the size of a shield"

# general reward cards
B.unit("wrecker", "Wrecker", 5, 4, 4, [RUIN], "", [], "rare",
       "a hulking wrecker swinging a chain with a boulder on the end", stacks={X + "ruin": 1}, general=True,
       subtypes=["bloodsworn"])
B.spell("cave_in", "Cave-In", 2, "slow", "Kill the weakest enemy follower.",
        [op("kill", target="weakest_enemy_follower")], "common",
        "a rotten wooden watchtower collapsing on the soldier underneath it", general=True)
