"""Brea Thornwick (Hollowfen, Expansion 1; design-space champion 2026-12-08): Snares. A Snare is a spell you set face
down instead of casting (card field snare: enemy_attacks or enemy_plays, optional snare_type); the first one that
matches the enemy's next such move springs on that unit or card (Combat.set_snare/_spring_snare, op set_snare, counters
snares_set and snares_sprung, trigger snare_sprung). The AI never sees your Snares. Engine: mechanics_batch3.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "brea")
HF = "Hollowfen"
SPRUNG = "snare_sprung"

SNARE = B.keyword("snare", "Snare",
                  "Snare: I'm set face down instead of cast. The enemy can't see me. I spring on the first enemy move "
                  "I'm waiting for. You can have 3 Snares set.",
                  glyph="a loop of thorny vine hidden under fallen leaves", look="thorns", ai_value=0.0)


def snare(key, name, cost, when_, text, effects, rarity, look, kind="", **k):
    extra = {"snare": when_}
    if kind:
        extra["snare_type"] = kind
    return B.spell(key, name, cost, "burst", text, effects, rarity, look, kw=[SNARE], **extra, **k)


def set_(card):
    return op("set_snare", card=X + card)


def random_snare():
    return op("choose_random", options=[[set_(c)] for c in ("bramble_snare", "leech_pit", "hex_tripwire")])


ch = B.champion("brea", "Brea Thornwick", "The Trapper of Hollowfen", HF, "the drowned paths of the Hollowfen",
                "Brea knows every path through the Hollowfen, and every path through the Hollowfen has one of her "
                "traps on it. Visitors are welcome. They just have to watch where they step.",
                "control", ["removal", "engine"], "expert", ["lockdown", "removal"], "witch", "claw")
B.form("brea", "Brea Thornwick", 3, 4, 4, [SNARE],
       "When summoned: Set a Briar Tripwire. Level up: 2 of your Snares have sprung.",
       [ab("on_summon", set_("bramble_snare"))],
       "a wiry young woman in a mossy hooded cloak crouching in the reeds, a coil of thorny vine in her hands",
       level_up=lu("snares_sprung", 2, "brea_2"))
B.form("brea_2", "Brea, Mistress of Snares", 3, 5, 5, [SNARE],
       "Round Start: Set a random Snare. When a Snare springs: Grant me +1|+1 and deal 1 to the enemy Nexus. Level "
       "up: 5 of your Snares have sprung.", [rs(random_snare()), ab(SPRUNG, perm("self", 1, 1), dmg("enemy_nexus", 1))],
       "the trapper drawing a hidden vine tight across a misty path, a trapped beast struggling behind her",
       level_up=lu("snares_sprung", 5, "brea_3"))
B.form("brea_3", "Brea, Heart of the Hollowfen", 3, 7, 7, [SNARE, "elusive"],
       "Round Start: Set 2 random Snares. When a Snare springs: Deal 1 to all enemies and 2 to the enemy Nexus.",
       [rs(random_snare(), random_snare()), ab(SPRUNG, dmg("all_enemies", 1), dmg("enemy_nexus", 2))],
       "the trapper standing in a drowned forest where every root and vine is a waiting trap, glowing eyes in the mist")

# snares
snare("bramble_snare", "Briar Tripwire", 1, "enemy_attacks", "Snare: When the enemy attacks, Stun that attacker.",
      [op("stun", target="event_unit")], "common", "a loop of thorny bramble snapping shut around a charging leg")
snare("leech_pit", "Leech Pit", 2, "enemy_plays", "Snare: When the enemy plays a unit, deal 3 to it.",
      [dmg("event_unit", 3)], "common", "a muddy pit full of fat glowing leeches under a thin crust of moss",
      kind="unit")
snare("hex_tripwire", "Hex Tripwire", 2, "enemy_attacks", "Snare: When the enemy attacks, deal 3 to that attacker "
      "and draw 1.", [dmg("event_unit", 3), draw(1)], "common",
      "a thread of purple witch-light strung between two dead trees")
snare("mire_sinkhole", "Mire Sinkhole", 3, "enemy_plays", "Snare: When the enemy plays a unit with 4 Power or less, "
      "kill it.", [op("kill", target="event_unit", max_power=4)], "rare",
      "a patch of solid-looking ground that is really a black sucking bog", kind="unit")
snare("spell_eater", "Spell-Eater Bog", 2, "enemy_plays", "Snare: When the enemy plays a spell, draw 2.",
      [draw(2)], "rare", "a bog that swallows a glowing spell like a frog swallows a fly", kind="spell")

# own cards
B.unit("reed_lurker", "Reed Lurker", 2, 4, 5, [], "When a Snare springs: Grant me +1|+1.",
       [ab(SPRUNG, perm("self", 1, 1))], "common", "a frog-faced bog creature peering from the reeds",
       subtypes=["wraith"])
B.unit("trapper_apprentice", "Trapper's Apprentice", 1, 3, 4, [], "When summoned: Set a Briar Tripwire.",
       [ab("on_summon", set_("bramble_snare"))], "common", "a muddy boy setting a little snare of grass and twigs",
       subtypes=["witch"])
B.spell("lay_the_traps", "Lay the Traps", 2, "slow", "Set a Leech Pit and a Hex Tripwire.",
        [set_("leech_pit"), set_("hex_tripwire")], "common",
        "hands pressing moss over a hidden pit in a foggy marsh", kw=[SNARE])
B.landmark("trappers_hut", "Trapper's Hut", 3, "Round Start: Set a random Snare.", [rs(random_snare())], "rare",
           "a crooked hut on stilts over the bog hung with nets, ropes and traps")
B.unit("bog_hound", "Bog Hound", 3, 5, 5, ["quick_attack"], "When a Snare springs: Grant me +2|+0 this round.",
       [ab(SPRUNG, temp("self", 2, 0))], "common", "a lean black hound with glowing green eyes stalking through fog",
       subtypes=["beast"])
B.champion_spell("watch_your_step", "Watch Your Step", 2, "burst",
                 "Set a Briar Tripwire and a Leech Pit. Draw 1.", [set_("bramble_snare"), set_("leech_pit"), draw(1)],
                 "a trapper's grin in the dark as a foot comes down on a hidden vine", kw=[SNARE])

# support cards (8)
B.unit("marsh_watcher", "Marsh Watcher", 1, 3, 5, [], "When a Snare springs: Draw 1.",
       [ab(SPRUNG, draw(1), per_round=1)], "common", "an old woman on a stool in the reeds with a lantern and pipe",
       support=True, subtypes=["witch"])
snare("tangling_moss", "Tangling Moss", 1, "enemy_attacks", "Snare: When the enemy attacks, grant that attacker "
      "-2|-0 this round.", [temp("event_unit", -2, 0)], "common", "a blanket of grey moss wrapping a warrior's legs",
      support=True)
B.unit("snare_setter", "Snare-Setter", 2, 4, 4, [], "When summoned: Set a Hex Tripwire.",
       [ab("on_summon", set_("hex_tripwire"))], "common", "a hooded woman stringing a glowing thread across a path",
       support=True, subtypes=["witch"])
B.spell("sprung", "Sprung!", 2, "fast", "Deal 2 to an enemy. Draw 1.",
        [dmg("chosen", 2), draw(1)], "common", "a vine snapping up from the mud to catch an ankle",
        target="enemy_unit", support=True)
B.landmark("fog_of_hollowfen", "Fog of Hollowfen", 1, "When a Snare springs: Grant your strongest ally +2|+1.",
           [ab(SPRUNG, perm("strongest_ally", 2, 1))], "common", "pale lanterns floating in thick violet mist among drowned trees, small hidden traps glinting in the reeds",
           support=True)
B.unit("drowned_ranger", "Drowned Ranger", 4, 5, 5, ["elusive"], "When summoned: Set a random Snare.",
       [ab("on_summon", random_snare())], "rare", "a pale ranger with river weed in her hair, a bow of black wood",
       support=True, subtypes=["wraith"])
snare("bog_mouth", "Bog Mouth", 4, "enemy_attacks", "Snare: When the enemy attacks, kill that attacker if it has 5 "
      "Power or less.", [op("kill", target="event_unit", max_power=5)], "epic",
      "a huge mouth of mud and roots opening under a charging knight", support=True)
B.unit("thornwick_kin", "Thornwick Kin", 3, 3, 4, [], "When a Snare springs: Grant all allies +1|+0.",
       [ab(SPRUNG, perm("all_allies", 1, 0))], "common", "two trappers who look like Brea, cousins with snare poles",
       support=True, subtypes=["witch"])

ch.deck = {X + "brea": 2, X + "watch_your_step": 2, X + "bramble_snare": 2, X + "leech_pit": 2,
           X + "hex_tripwire": 2, X + "reed_lurker": 2, X + "trapper_apprentice": 2, X + "bog_hound": 2,
           X + "marsh_watcher": 2, X + "snare_setter": 2}
ch.reward_cards = [X + "mire_sinkhole", X + "trappers_hut", X + "lay_the_traps"]

ch.stars = {
    1: S("Old Tricks", "Game Start: Set a Hex Tripwire. Brea counts 1 sprung Snare toward her level-up.",
         gs(set_("hex_tripwire"), ctr("snares_sprung", 1))),
    2: S("Muddy Boots", "Game Start: Gain 1 mana gem and create a Trapper's Apprentice in hand.",
         gs(gem(), create(X + "trapper_apprentice"))),
    3: S("Spring-Loaded", "When a Snare springs: Grant your champions +1|+1 and deal 1 to the weakest enemy.",
         ab(SPRUNG, perm("ally_champions", 1, 1), dmg("weakest_enemy", 1))),
    4: S("Every Path Covered", "Round End: Set a Briar Tripwire.", re_(set_("bramble_snare"))),
    5: S("Know the Ground", "When a Snare springs: Grant all allies +0|+1.", ab(SPRUNG, perm("all_allies", 0, 1))),
    6: S("The Whole Fen Bites", "When a Snare springs: Set a Mire Sinkhole.", ab(SPRUNG, set_("mire_sinkhole"))),
}
ch.alone3 = True
ch.sig = ("Thornwick Snare-Pole", 2, 2, ["elusive"])
ch.sig_text = "+2|+2 and Elusive. When I attack: Set a Briar Tripwire."
ch.sig_abilities = [ab("on_attack", set_("bramble_snare"))]
ch.relic = ("Coil of Witch-Vine", "Game Start: Set a Briar Tripwire and a Leech Pit.",
            [gs(set_("bramble_snare"), set_("leech_pit"))])
ch.mark3 = ("Mark of the Trapper", "Watch where you step. She already has.",
            "When a Snare springs: Grant your champions +1|+0.", [ab(SPRUNG, perm("ally_champions", 1, 0))])
ch.mark6 = ("Mark of the Hungry Fen", "The marsh is patient. So is she.",
            "Round Start: Set a random Snare and grant your champions +1|+0.",
            [rs(random_snare(), perm("ally_champions", 1, 0))])
ch.item = dict(slug="hidden_thorn", name="Hidden Thorn", rarity="rare", slots=["unit"],
               text="When summoned: Set a Briar Tripwire.", look="a single black thorn hidden in a tuft of moss",
               arch="lockdown", abilities=[ab("on_summon", set_("bramble_snare"))])
ch.level_items = level_items(("reed_lurker", "Reed Lurker", VEST), ("trapper_apprentice", "Trapper's Apprentice", VEST),
                             ("bog_hound", "Bog Hound", WHET), ("bramble_snare", "Briar Tripwire", THRIFT),
                             ("hex_tripwire", "Hex Tripwire", INSIGHT))
ch.story = [("The Lost Patrol", "A patrol marched into {adventure} and never came out.",
             "Brea found them all in her traps, unhurt and very embarrassed. She let them go."),
            ("The Poacher's Path", "A poacher is setting cruel traps across {adventure}.",
             "Brea set better ones. The poacher stepped in all of them."),
            ("The Hunt", "Something big and hungry hunts the paths of {adventure}.",
             "Brea let it chase her. She knew exactly where every path ended."),
            ("The Heart of the Fen", "The oldest thing in {adventure} wants the marsh for itself.",
             "The whole fen was a trap, and Brea had been setting it all her life.")]
ch.look = ("a wiry young woman in a mossy hooded cloak crouching in the reeds, a coil of thorny vine in her hands",
           "a foggy drowned marsh of reeds and dead trees")
ch.final_look = ("the trapper standing in a drowned forest where every root and vine is a waiting trap, glowing eyes "
                 "in the mist")
ch.star_motif = "a loop of thorns closing like a jaw"
ch.relic_look = "a coil of dark thorny vine glowing faint purple"

# general reward cards
snare("tripwire_bell", "Tripwire Bell", 1, "enemy_attacks", "Snare: When the enemy attacks, deal 1 to that "
      "attacker and draw 1.", [dmg("event_unit", 1), draw(1)], "common", "a tiny bell on a thread across a dark path",
      general=True)
B.unit("swamp_poacher", "Swamp Poacher", 3, 3, 3, [], "When summoned: Set a Tripwire Bell.",
       [ab("on_summon", set_("tripwire_bell"))], "common", "a grubby poacher with a sack and a net in a misty bog",
       general=True, subtypes=["hunter"])
