"""The Hollow Carnival, part B: The Mirthmaker (Clockwork), Tilda Tumble (Leap), Barnaby Cage (Caged), Calliope
(Lullaby), Gutterlamp the Fire-Eater (Swallow), and the set's general reward cards (two per champion)."""
from champions63.carnival_base_extras import (B, X, HC, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp,
                                              grant, dmg, heal, draw, summon, create, ctr, rally, stun, HAS_ENEMY, OTHER,
                                              lu, gs, rs, re_, gem, with_sub, with_kw, max_p, sub_count, harmful,
                                              balloon, BALLOON, IS_BALLOON, NOT_BALLOON, pop_all)
import champions63.carnival_a_extras as A

# =====================================================================================================================
# 59. The Mirthmaker (Clockwork): turns weak enemies into Wind-up Toys (1|1, no abilities) for good.
# =====================================================================================================================
B.current = None
TOY = B.unit("windup_toy", "Wind-up Toy", 1, 1, 1, [], "", [], None,
             "a little tin wind-up toy soldier with a big brass key in its back, marching stiffly",
             subtypes=["toy"], token=True)


def toyify(target="weakest_enemy", n=2, count=True):
    """Turn the target into a Wind-up Toy if its Power is n or less (and count it)."""
    out = [max_p(op("transform", target=target, card=TOY), n)]
    if count:
        out = [when(ctr("toys"), cmp({"stat": "power", "of": target}, "<=", n), HAS_ENEMY)] + out
    return out


B.keyword("clockwork", "Clockwork",
          "When summoned: Turn the weakest enemy with 3 or less Power into a Wind-up Toy (1|1, no abilities) for good.",
          [ab("on_summon", *toyify(n=3))], glyph="a brass wind-up key turning in a tin heart", look="runes", ai_value=0.9)
CLOCK = X + "clockwork"
ch = B.champion("mirthmaker", "The Mirthmaker", "Maker of Toys", HC, "the Toy Tent",
                "Nobody has seen the Mirthmaker's face, only the white gloves and the brass key. Children who wander "
                "into the Toy Tent come out with a new toy. Grown-ups who wander in come out as one.",
                "control", ["removal"], "expert", ["removal", "lockdown"], "toy", "gear")
ch.short = "Mirthmaker"
B.form("mirthmaker", "The Mirthmaker", 3, 3, 5, [CLOCK], "Level up: 3 enemies have become Wind-up Toys.", [],
       "a tall thin toymaker in a long coat and porcelain smiling mask, white gloves turning a big brass key",
       level_up=lu("toys", 3, "mirthmaker_2"))
B.form("mirthmaker_2", "The Mirthmaker, Winding Up", 3, 4, 6, [CLOCK],
       "Round Start: Turn the weakest enemy with 3 or less Power into a Wind-up Toy. Enemy Toys can't block. "
       "Level up: 8 enemies have become Toys.",
       [rs(*toyify(n=3), with_sub(grant("all_enemies", "cant_block", "round"), "toy"))], "the masked toymaker at a cluttered workbench, tin soldiers marching off the edge",
       level_up=lu("toys", 8, "mirthmaker_3"))
B.form("mirthmaker_3", "The Mirthmaker, All Wound Up", 3, 5, 7, [CLOCK],
       "Round Start: Turn the weakest enemy with 4 or less Power into a Wind-up Toy. Enemy Toys can't block. When an enemy "
       "Toy dies, draw 1 (once a round).",
       [rs(*toyify(n=4), with_sub(grant("all_enemies", "cant_block", "round"), "toy")),
        ab("enemy_dies", draw(1), cond=cond("event_card_subtype", subtype="toy"), per_round=1)],
       "the masked toymaker conducting a marching army of tin wind-up toys with a brass key like a baton")
B.unit("tin_drummer", "Tin Drummer", 1, 2, 3, [], "When summoned: Give the weakest enemy -1|-0 this round.",
       [ab("on_summon", temp("weakest_enemy", -1, 0), cond=HAS_ENEMY)], "common",
       "a tin toy drummer with a painted grin beating a tiny drum", subtypes=["toy"])
B.unit("key_turner", "Key-Turner", 2, 3, 2, [CLOCK], "", [], "common",
       "a small hunched helper in a cap carrying a ring of brass wind-up keys")
B.spell("wind_down", "Wind Down", 1, "burst", "Give an enemy -3|-0 this round. Draw 1.", [temp("chosen", -3, 0), draw(1)], "common",
        "a wind-up key slowly unwinding, the toy slumping", target="enemy_unit")
B.unit("jack_in_the_box", "Jack-in-the-Box", 3, 4, 3, [CLOCK], "", [], "rare",
       "a faded jack-in-the-box springing open with a grinning painted face", subtypes=["toy"])
B.unit("music_box_dancer", "Music Box Dancer", 4, 4, 6, [CLOCK], "When summoned: Grant me +1|+1 for each enemy Toy.",
       [ab("on_summon", perm("self", sub_count("toy", "enemies"), sub_count("toy", "enemies")))], "rare",
       "a porcelain ballerina turning on a music box, her painted eyes following you")
B.spell("toy_box", "Toy Box", 4, "slow", "Turn an enemy with 4 or less Power into a Wind-up Toy.",
        [max_p(op("transform", target="chosen", card=TOY), 4), when(ctr("toys"), cmp({"stat": "power", "of": "chosen"}, "<=", 4))],
        "rare", "a painted toy box with its lid creaking open and something peering out", target="enemy_unit")
B.landmark("toy_tent", "The Toy Tent", 3,
           "When played: Turn the weakest enemy with 3 or less Power into a Wind-up Toy. Round Start: Deal 1 to the weakest enemy.",
           [ab("on_play", *toyify(n=3)), rs(dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "epic",
           "a small striped tent spilling tin toys, its flap tied back with ribbon")
B.champion_spell("wind_them_all_up", "Wind Them All Up", 5, "slow",
                 "Turn every enemy with 3 or less Power into a Wind-up Toy.",
                 [max_p(op("transform", target="all_enemies", card=TOY), 3), ctr("toys")],
                 "the masked toymaker turning a giant key in the ground as every small thing around becomes tin")
B.unit("porcelain_twins", "Porcelain Twins", 2, 2, 3, [], "When summoned: Give all enemies -1|-0 this round.",
       [ab("on_summon", temp("all_enemies", -1, 0))], "common",
       "two porcelain dolls holding hands on a shelf, cracks in their cheeks", support=True, subtypes=["toy"])
B.spell("unwind", "Unwind", 2, "fast", "Give an enemy -3|-0 this round. Draw 1.", [temp("chosen", -3, 0), draw(1)],
        "common", "a broken mainspring uncoiling from a cracked toy", target="enemy_unit", support=True)
B.unit("clockwork_mouse", "Clockwork Mouse", 1, 1, 1, ["elusive"], "When summoned: Give the strongest enemy -1|-0 this round.",
       [ab("on_summon", temp("strongest_enemy", -1, 0), cond=HAS_ENEMY)], "common",
       "a tin clockwork mouse scuttling across floorboards", support=True, subtypes=["toy"])
B.unit("toy_soldier_captain", "Toy Soldier Captain", 3, 3, 3, [], "When summoned: Grant your other Toys +1|+1.",
       [ab("on_summon", with_sub(perm("other_allies", 1, 1), "toy"))], "common",
       "a tall tin toy officer with a painted moustache and a sabre", support=True, subtypes=["toy"])
B.spell("broken_spring", "Broken Spring", 3, "fast", "Deal 2 to an enemy. If it's a Toy, kill it instead. Draw 1.",
        [dmg("chosen", 2), with_sub(op("kill", target="chosen"), "toy"), draw(1)], "rare",
        "a tin toy falling over with its spring bursting out", target="enemy_unit", support=True)
B.unit("rocking_horse", "Rocking Horse", 4, 3, 6, [CLOCK], "", [], "rare",
       "a painted rocking horse with real glass eyes, rocking by itself", support=True, subtypes=["toy"])
B.unit("puppet_cutter", "Puppet Cutter", 3, 2, 3, ["quick_attack"], "When I kill an enemy Toy: Draw 1.",
       [ab("on_kill", draw(1), cond=cond("event_card_subtype", subtype="toy"))], "common",
       "a puppeteer with silver scissors snipping marionette strings", support=True)
B.landmark("workbench", "The Toymaker's Bench", 2, "When played: Draw 1. Round Start: Give the strongest enemy -1|-0 for good.",
           [ab("on_play", draw(1)), rs(perm("strongest_enemy", -1, 0), cond=HAS_ENEMY)], "rare",
           "a cluttered toymaker's bench of springs, keys and half-painted tin faces", support=True)
ch.deck = {X + "mirthmaker": 2, X + "wind_them_all_up": 2, X + "tin_drummer": 2, X + "key_turner": 2, X + "wind_down": 2,
           X + "jack_in_the_box": 2, X + "music_box_dancer": 2, X + "toy_box": 2, X + "unwind": 2, X + "porcelain_twins": 2}
ch.reward_cards = [X + "toy_tent", X + "rocking_horse", X + "broken_spring"]
ch.stars = {
    1: S("Spare Keys", "Game Start: Add 1 Toy toward my level-up. Round Start: Give the weakest enemy -1|-0 this round.",
         gs(ctr("toys", 1)), rs(temp("weakest_enemy", -1, 0), cond=HAS_ENEMY)),
    2: S("Fresh Paint", "Game Start: Gain 1 mana gem and create a Wind Down in hand.", gs(gem(), create(X + "wind_down"))),
    3: S("A Drawer of Keys", "Game Start: Add 2 Toys toward my level-up. Round Start: Give the weakest enemy -2|-0 this round.",
         gs(ctr("toys", 2)), rs(temp("weakest_enemy", -2, 0), cond=HAS_ENEMY)),
    4: S("Finders Keepers", "Round End: Steal the weakest enemy if it's a Toy.",
         re_(with_sub(op("steal_unit", target="weakest_enemy"), "toy"))),
    5: S("Toy Parade", "Round Start: Grant all allies +1|+0 this round for each enemy Toy (up to 3). Grant your Toys +1|+1.",
         rs(temp("all_allies", {"min": [sub_count("toy", "enemies"), 3]}, 0), with_sub(perm("all_allies", 1, 1), "toy"))),
    6: S("Everyone Is a Toy", "Round Start: Turn the weakest enemy into a Wind-up Toy.",
         rs(*toyify(n=99))),
}
ch.sig = ("The Golden Key", 1, 1, ["spellshield"])
ch.relic = ("Silver Wind-up Key", "Round Start: Give the strongest enemy -1|-0 for good.",
            [rs(perm("strongest_enemy", -1, 0), cond=HAS_ENEMY)])
ch.mark3 = ("Mark of the Tin Heart", "Every toy needs a heart that ticks.", "Round Start: Enemy Toys can't block this round.",
            [rs(with_sub(grant("all_enemies", "cant_block", "round"), "toy"))])
ch.mark6 = ("Mark of the Toymaker", "Everything is a toy if you hold it right.",
            "Round End: Turn the weakest enemy with 3 or less Power into a Wind-up Toy.", [re_(*toyify(n=3))])
ch.item = dict(slug="brass_wind_up_key", name="Brass Wind-up Key", rarity="rare", slots=["unit"],
               text="When summoned: Turn the weakest enemy with 1 or less Power into a Wind-up Toy.",
               look="a big brass wind-up key with a heart-shaped bow", arch="removal",
               abilities=[ab("on_summon", *toyify(n=1))])
ch.level_items = [(X + "tin_drummer", "base:item_padded_vest", "Your Tin Drummers start with Padded Vest (+0|+3)"),
                  (X + "wind_down", "base:item_insight_rune", "Your Wind Downs start with Insight Rune (also draw 1)"),
                  (X + "key_turner", "base:item_whetstone", "Your Key-Turners start with Whetstone (+2|+0)"),
                  (X + "toy_box", "base:item_thrift_rune", "Your Toy Boxes start with Thrift Rune (cost 1 less)"),
                  (X + "music_box_dancer", "base:item_giants_pulse", "Your Music Box Dancers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A New Toy", "The Mirthmaker needs tin and paint, and {adventure} has plenty of both.",
             "There are more toys on the shelves of the Toy Tent tonight. Some of them still blink."),
            ("The Broken Key", "The Mirthmaker's golden key has snapped. The only smith who could mend it is in {adventure}.",
             "The key turns again. The smith was very grateful, in a tinny little voice."),
            ("Runaway Toys", "A shelf of toys has wound itself up and marched off to {adventure}.",
             "They came home. Toys always come home. That is what the key is for."),
            ("All Wound Up", "The Mirthmaker winds the biggest key of all, in the middle of {adventure}.",
             "When it stopped ticking, the whole of {adventure} was very small, very bright, and very still.")]
ch.look = ("a tall thin toymaker in a long patched coat and a smiling porcelain mask, white gloves holding a brass key",
           "the inside of a toymaker's tent crammed with tin soldiers, dolls and music boxes, lit by one lamp")
ch.final_look = "the masked toymaker conducting a marching army of tin wind-up toys with a brass key"
ch.star_motif = "a brass wind-up key with a heart-shaped bow"
ch.relic_look = "a tarnished silver wind-up key on a velvet cushion"

# =====================================================================================================================
# 60. Tilda Tumble (Leap): Leaping allies strike twice when they attack.
# =====================================================================================================================
LEAPS = cond("event_unit_has_keyword", keyword=X + "leap")
B.keyword("leap", "Leap", "When I attack: I strike twice this round.",
          [ab("on_attack", grant("self", "double_attack", "round"), ctr("leaps"))],
          glyph="a small figure somersaulting between two trapeze bars", look="wind", ai_value=0.8)
LEAP = X + "leap"
ch = B.champion("tilda", "Tilda Tumble", "the Trapeze Flyer", HC, "the High Trapeze",
                "Tilda was born in a travelling wagon and learned to fly before she could walk. She never uses a net. "
                "When the carnival goes to war, she goes over the top of it, twice.",
                "aggro", ["evasion", "growth"], "beginner", ["assault", "evasion"], "performer", "moon")
B.form("tilda", "Tilda Tumble", 2, 2, 2, [LEAP, "scout"], "Level up: Your allies have Leapt 4 times.", [],
       "a small fierce trapeze artist in a spangled leotard mid-somersault, her hair streaming",
       level_up=lu("leaps", 4, "tilda_2"))
B.form("tilda_2", "Tilda, Flyer of the High Wire", 2, 3, 3, [LEAP, "scout", "elusive"],
       "When I attack: Grant other attackers +1|+0 this round. Level up: Your allies have Leapt 12 times.",
       [ab("on_attack", with_kw(temp("attacking_allies", 1, 0), LEAP)), ab("on_attack", temp("attacking_allies", 1, 0))],
       "the trapeze artist letting go of the bar high in the big top, arms wide",
       level_up=lu("leaps", 12, "tilda_3"))
B.form("tilda_3", "Tilda, the Girl Who Flies", 2, 5, 4, [LEAP, "scout", "elusive"],
       "When I attack: Grant all attackers Leap and +1|+0 this round.",
       [ab("on_attack", grant("attacking_allies", LEAP, "round"), temp("attacking_allies", 1, 0))],
       "the trapeze artist soaring over the whole carnival at night, the big top far below")
B.unit("tumbling_twin", "Tumbling Twin", 1, 1, 1, [LEAP, "scout"], "", [], "common",
       "a young tumbler cartwheeling across sawdust")
B.unit("trapeze_flyer", "Trapeze Flyer", 2, 2, 1, [LEAP, "elusive"], "", [], "common",
       "a flyer hanging by her knees from a trapeze bar, reaching down")
B.spell("hup", "Hup!", 1, "burst", "Grant an ally Leap and +1|+1.",
        [grant("chosen", LEAP), perm("chosen", 1, 1)], "common", "a catcher's hands reaching for a flyer",
        target="ally_unit")
B.unit("human_pyramid", "Human Pyramid", 3, 2, 4, [], "When summoned: Grant your Leap allies +1|+1.",
       [ab("on_summon", with_kw(perm("all_allies", 1, 1), LEAP))], "rare",
       "three acrobats stacked on each other's shoulders, arms out")
B.unit("tightrope_walker", "Tightrope Walker", 3, 3, 3, [LEAP, "scout", "quick_attack"], "", [], "common",
       "a tightrope walker with a parasol on a wire high above the crowd")
B.unit("cannon_act", "Human Cannonball", 4, 4, 3, [LEAP, "scout", "overwhelm"], "", [], "rare",
       "a performer in a leather helmet shooting out of a painted cannon")
B.landmark("high_wire", "The High Wire", 2, "When played: Draw 1. When an ally Leaps, grant it +1|+1.",
           [ab("on_play", draw(1)), ab("ally_attacks", perm("event_unit", 1, 1), cond=LEAPS)], "epic",
           "a wire strung between two tall poles high over the sawdust ring")
B.champion_spell("flying_finale", "Flying Finale", 4, "slow", "Rally. Grant all allies Leap this round.",
                 [rally(), grant("all_allies", LEAP, "round")],
                 "a whole troupe of flyers crossing in the air under the big top")
B.unit("springboard_tumbler", "Springboard Tumbler", 2, 2, 2, ["scout"], "When I attack: Grant me +1|+0 this round.",
       [ab("on_attack", temp("self", 1, 0))], "common", "a tumbler bouncing off a springboard into a flip", support=True)
B.spell("safety_net", "No Safety Net", 2, "fast", "Grant an ally +2|+2 this round. If it has Leap, draw 1.",
        [temp("chosen", 2, 2), when(draw(1), cond("event_unit_has_keyword", keyword=LEAP))], "common",
        "a torn old safety net hanging under an empty trapeze", target="ally_unit", support=True)
B.unit("catcher", "The Catcher", 3, 2, 5, [], "When an ally Leaps, grant it +1|+0 this round.",
       [ab("ally_attacks", temp("event_unit", 1, 0), cond=LEAPS)], "rare",
       "a broad-shouldered catcher hanging upside down from a trapeze, hands open", support=True)
B.unit("stilt_jumper", "Stilt Jumper", 3, 3, 2, [LEAP], "", [], "common", "a performer bounding on spring stilts",
       support=True)
B.spell("double_somersault", "Double Somersault", 3, "fast", "Grant an ally Leap and +2|+2. Draw 1.",
        [grant("chosen", LEAP), perm("chosen", 2, 2), draw(1)], "rare", "a flyer turning two somersaults in mid-air",
        target="ally_unit", support=True)
B.unit("bareback_rider", "Bareback Rider", 4, 4, 4, [LEAP, "scout"], "", [], "common",
       "a rider standing on the back of a galloping white horse", support=True)
B.unit("flyer_in_training", "Flyer in Training", 1, 1, 2, ["scout"], "When summoned: Grant your weakest ally Leap.",
       [ab("on_summon", grant("weakest_ally", LEAP))], "common", "a child on a low practice trapeze, chalk on her hands",
       support=True)
B.landmark("trapeze_rig", "Trapeze Rig", 3, "Round Start: Grant your weakest ally Leap.",
           [rs(grant("weakest_ally", LEAP))], "rare", "a tangle of ropes, bars and pulleys high under the big top",
           support=True)
ch.deck = {X + "tilda": 2, X + "flying_finale": 2, X + "tumbling_twin": 2, X + "trapeze_flyer": 2, X + "hup": 2,
           X + "human_pyramid": 2, X + "tightrope_walker": 2, X + "cannon_act": 2, X + "springboard_tumbler": 2,
           X + "safety_net": 2}
ch.reward_cards = [X + "high_wire", X + "catcher", X + "double_somersault"]
ch.stars = {
    1: S("Chalked Hands", "Game Start: Add 2 Leaps toward my level-up. When an ally Leaps, grant it +1|+0 this round.",
         gs(ctr("leaps", 2)), ab("ally_attacks", temp("event_unit", 1, 0), cond=LEAPS)),
    2: S("Morning Practice", "Game Start: Gain 1 mana gem and create a Tumbling Twin in hand.",
         gs(gem(), create(X + "tumbling_twin"))),
    3: S("Steady Hands", "Game Start: Add 4 Leaps toward my level-up. When an ally Leaps, grant it +1|+1 this round.",
         gs(ctr("leaps", 4)), ab("ally_attacks", temp("event_unit", 1, 1), cond=LEAPS)),
    4: S("Everyone Flies", "Your Scouts have Leap.",
         ab("ally_summoned", grant("event_unit", LEAP), cond=cond("event_unit_has_keyword", keyword="scout"))),
    5: S("Light on Their Feet", "When you summon an ally that costs 2 or less, grant it Scout.",
         ab("ally_summoned", grant("event_unit", "scout"), cond=cmp({"event_cost": True}, "<=", 2))),
    6: S("The Flying Troupe", "Round Start: Grant all allies Leap and Scout.",
         rs(grant("all_allies", LEAP), grant("all_allies", "scout"))),
}
ch.sig = ("Tilda's Spangled Leotard", 1, 0, ["elusive"])
ch.relic = ("Pouch of Chalk", "When an ally Leaps, draw 1 (once a round).",
            [ab("ally_attacks", draw(1), cond=LEAPS, per_round=1)])
ch.mark3 = ("Mark of the Trapeze", "Never look down.", "When you summon a Scout, grant it +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_unit_has_keyword", keyword="scout"))])
ch.mark6 = ("Mark of the Double Somersault", "Twice as high, twice as fast.",
            "Round Start: Grant your strongest ally Leap, Scout and Quick Attack.",
            [rs(grant("strongest_ally", LEAP), grant("strongest_ally", "scout"), grant("strongest_ally", "quick_attack"))])
ch.item = dict(slug="spangled_wristbands", name="Spangled Wristbands", rarity="rare", slots=["unit"],
               text="When I attack: I strike twice this round.", look="a pair of sequinned wristbands with chalk dust",
               arch="assault", abilities=[ab("on_attack", grant("self", "double_attack", "round"))])
ch.level_items = [(X + "tumbling_twin", "base:item_whetstone", "Your Tumbling Twins start with Whetstone (+2|+0)"),
                  (X + "hup", "base:item_insight_rune", "Your Hup!s start with Insight Rune (also draw 1)"),
                  (X + "trapeze_flyer", "base:item_padded_vest", "Your Trapeze Flyers start with Padded Vest (+0|+3)"),
                  (X + "human_pyramid", "base:item_lean_build", "Your Human Pyramids start with Lean Build (cost 1 less)"),
                  (X + "cannon_act", "base:item_giants_pulse", "Your Human Cannonballs start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("No Net", "The carnival's safety net was left behind in {adventure}. Tilda says she doesn't need it.",
             "She didn't. The net stayed where it was, and nobody has dared to fetch it."),
            ("The Fall", "Someone cut a trapeze rope in {adventure}. Tilda wants to know who.",
             "She found them. They are still falling, as far as anyone can tell."),
            ("The Rival Troupe", "A troupe of flyers in {adventure} says no one can do the triple.",
             "Tilda did the triple. Then she did it backwards, to be sure."),
            ("The Girl Who Flies", "There is no trapeze high enough in {adventure}. Tilda will go without one.",
             "The crowd says she went up and never came down. Tilda says she came down twice.")]
ch.look = ("a small fierce trapeze artist in a spangled blue leotard with chalked hands, mid-somersault",
           "the top of a faded big top full of trapeze bars and ropes, a dark ring far below")
ch.final_look = "the trapeze artist soaring over the whole carnival at night, the big top far below"
ch.star_motif = "a figure somersaulting between two trapeze bars"
ch.relic_look = "a little leather pouch spilling white chalk"

# =====================================================================================================================
# 61. Barnaby Cage, Menagerie Keeper (Caged): caged beasts wait as landmarks and break free when the Countdown ends.
# =====================================================================================================================
B.keyword("caged", "Caged", "A cage with a Countdown. When it ends, the beast inside breaks free onto the board.",
          glyph="a round iron animal cage with a broken door", look="chains", ai_value=0.4)
CAGED = X + "caged"
B.keyword("tamer", "Tamer", "When you summon a beast, grant it +1|+1.",
          [ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_subtype", subtype="beast"))],
          glyph="a lion tamer's stool and a coiled rope", look="gilded_thin", ai_value=0.5)
TAMER = X + "tamer"
ADV = op("advance_countdown", target="all_ally_landmarks", amount=1)
BEASTS = with_sub(perm("all_allies", 1, 1), "beast")
ch = B.champion("barnaby", "Barnaby Cage", "Menagerie Keeper", HC, "the Menagerie Wagons",
                "Barnaby keeps the carnival's menagerie in a row of iron-barred wagons. He feeds them at midnight and "
                "talks to them in a low voice. When the carnival needs them, he unlocks the doors and steps aside.",
                "ramp", ["growth", "engine"], "intermediate", ["giants", "landmarks"], "beast", "claw")
ch.short = "Barnaby"


def cage(key, name, cost, cd, beast, look):
    return B.landmark(key, name, cost, "Countdown %d. When my countdown ends, the beast breaks free." % cd,
                      [ab("on_countdown", summon(beast))], "common", look, countdown=cd, kw=[CAGED])


B.form("barnaby", "Barnaby Cage", 3, 3, 4, [TAMER], "When summoned: Advance your cages by 1. Level up: 2 beasts have broken free.",
       [ab("on_summon", ADV)], "a big bearded menagerie keeper in a long oilskin coat with a ring of iron keys",
       level_up=lu("countdowns_completed", 2, "barnaby_2"))
B.form("barnaby_2", "Barnaby, Keeper of Keys", 3, 4, 5, [TAMER],
       "Round Start: Advance your cages by 1. Level up: 5 beasts have broken free.",
       [rs(ADV)], "the menagerie keeper unlocking a cage door, great yellow eyes in the dark behind the bars",
       level_up=lu("countdowns_completed", 5, "barnaby_3"))
B.form("barnaby_3", "Barnaby, Master of the Menagerie", 3, 6, 7, [TAMER, "tough"],
       "Round Start: Advance your cages by 1. Round End: Grant your beasts +1|+1.",
       [rs(ADV), re_(BEASTS)], "the menagerie keeper walking ahead of a parade of huge freed beasts")
B.unit("striped_tiger", "Striped Tiger", 7, 7, 5, ["quick_attack"], "", [], None,
       "a huge lean tiger bursting out of a broken cage door", token=True)
B.unit("menagerie_grizzly", "Menagerie Grizzly", 7, 7, 7, ["tough"], "", [], None,
       "a towering grizzly bear in a torn ruff collar, roaring", token=True)
B.unit("menagerie_elephant", "Menagerie Elephant", 9, 9, 9, ["overwhelm"], "", [], None,
       "a huge old elephant in a faded jewelled headdress charging", token=True)
B.unit("menagerie_hand", "Menagerie Hand", 1, 1, 2, [TAMER], "When summoned: Advance your cages by 1.", [ab("on_summon", ADV)],
       "common", "a young stable hand carrying a bucket of meat towards the cages", subtypes=["performer"])
cage("caged_tiger", "Caged Tiger", 2, 3, X + "striped_tiger", "a tiger pacing behind the bars of a painted circus wagon")
cage("caged_grizzly", "Caged Grizzly", 3, 2, X + "menagerie_grizzly", "a grizzly bear's paw reaching between iron bars")
cage("caged_elephant", "Caged Elephant", 4, 2, X + "menagerie_elephant",
     "an elephant's eye peering through the slats of a huge wagon")
B.spell("rattle_the_bars", "Rattle the Bars", 2, "fast", "Advance your cages by 1. Draw 1. Grant an ally +1|+1.",
        [ADV, draw(1), perm("chosen", 1, 1)], "common", target="ally_unit", look=
        "a keeper's iron keys rattling against cage bars at night")
B.unit("beast_feeder", "Beast Feeder", 3, 2, 4, [TAMER], "Round Start: Advance your cages by 1.", [rs(ADV)], "rare",
       "a hunched feeder throwing meat between the bars of a cage", subtypes=["performer"])
B.unit("old_bear_hugo", "Old Bear Hugo", 6, 6, 6, [], "When summoned: Grant your other beasts +2|+2.",
       [ab("on_summon", with_sub(perm("other_allies", 2, 2), "beast"))], "epic",
       "an ancient circus bear in a tiny fez, scarred and gentle")
B.champion_spell("open_the_cages", "Open the Cages", 5, "slow", "Advance your cages by 3. Grant all allies +1|+1.",
                 [op("advance_countdown", target="all_ally_landmarks", amount=3), perm("all_allies", 1, 1)],
                 "the menagerie keeper throwing every cage door open at once as beasts pour out")
B.unit("performing_seal", "Performing Seal", 1, 1, 2, [], "When summoned: Grant your beasts +1|+0.",
       [ab("on_summon", with_sub(perm("all_allies", 1, 0), "beast"))], "common",
       "a sleek seal balancing a striped ball on its nose", support=True)
B.landmark("caged_panther", "Caged Panther", 2, "Countdown 3. When my countdown ends, the beast breaks free.",
           [ab("on_countdown", summon(X + "black_panther"))], "common",
           "two green eyes shining in a dark cage", countdown=3, kw=[CAGED], support=True)
B.unit("black_panther", "Black Panther", 7, 7, 4, ["elusive"], "", [], None,
       "a black panther leaping from a cage into the lamplight", token=True)
B.spell("feeding_time", "Feeding Time", 2, "burst", "Grant an ally +2|+2. Advance your cages by 1.",
        [perm("chosen", 2, 2), ADV], "common",
        "a bucket of raw meat swinging towards hungry jaws", target="ally_unit", support=True)
B.unit("dancing_bear", "Dancing Bear", 4, 4, 5, [], "When summoned: Advance your cages by 1.", [ab("on_summon", ADV)], "common", "a bear in a frilled collar dancing on its hind legs",
       support=True)
B.unit("great_maned_lion", "Great Maned Lion", 7, 8, 7, ["overwhelm"], "When summoned: Grant your other beasts +1|+1.",
       [ab("on_summon", with_sub(perm("other_allies", 1, 1), "beast"))], "epic",
       "a giant black-maned lion standing on a painted drum", support=True)
B.spell("key_ring", "Ring of Keys", 1, "burst", "Advance your cages by 2. Draw 1.",
        [op("advance_countdown", target="all_ally_landmarks", amount=2), draw(1)], "common",
        "a big iron ring of rusty cage keys", support=True)
B.unit("lion_tamer", "Lion Tamer", 3, 3, 3, [TAMER], "When a beast breaks free, grant all beasts +1|+1.",
       [ab("ally_countdown_completes", BEASTS)], "rare",
       "a lion tamer in a red coat holding up a stool and a chair", support=True, subtypes=["performer"])
B.landmark("menagerie_row", "Menagerie Row", 3, "Round Start: Grant your beasts +1|+0.",
           [rs(with_sub(perm("all_allies", 1, 0), "beast"))], "rare",
           "a row of iron-barred wagons in the mud, steam rising from them", support=True)
ch.deck = {X + "barnaby": 2, X + "open_the_cages": 2, X + "menagerie_hand": 2, X + "caged_tiger": 2,
           X + "caged_grizzly": 2, X + "caged_elephant": 2, X + "rattle_the_bars": 2, X + "beast_feeder": 2,
           X + "key_ring": 2, X + "dancing_bear": 2}
ch.reward_cards = [X + "old_bear_hugo", X + "great_maned_lion", X + "lion_tamer"]
ch.stars = {
    1: S("Midnight Feeding", "Game Start: Add 1 freed beast toward my level-up. Round Start: Advance your cages by 1.",
         gs(ctr("countdowns_completed", 1)), rs(ADV)),
    2: S("Fresh Straw", "Game Start: Gain 1 mana gem and create a Menagerie Hand in hand.",
         gs(gem(), create(X + "menagerie_hand"))),
    3: S("Hungry Beasts", "Game Start: Add 2 freed beasts toward my level-up. Round Start: Advance your cages by 1 and grant your beasts +1|+0.",
         gs(ctr("countdowns_completed", 2)), rs(ADV, with_sub(perm("all_allies", 1, 0), "beast"))),
    4: S("Rusty Locks", "When you play a cage, advance your cages by 1.",
         ab("card_played", ADV, cond=cond("event_card_type", card_type="landmark"))),
    5: S("Stampede", "When a beast breaks free, grant all allies +1|+1.",
         ab("ally_countdown_completes", perm("all_allies", 1, 1))),
    6: S("Two of Every Beast", "When you summon a beast that costs 7 or more, summon an Ephemeral copy of it (once a round).",
         ab("ally_summoned", op("summon_copy", ephemeral=True),
            cond=[cond("event_card_subtype", subtype="beast"), cmp({"event_cost": True}, ">=", 7)], per_round=1)),
}
ch.sig = ("Barnaby's Ring of Keys", 1, 2, ["tough"])
ch.relic = ("Ring of Brass Keys", "When a beast breaks free, draw 1.", [ab("ally_countdown_completes", draw(1))])
ch.mark3 = ("Mark of the Feeding Bell", "They know the sound of supper.",
            "When you summon a beast, grant it Quick Attack.",
            [ab("ally_summoned", grant("event_unit", "quick_attack"), cond=cond("event_card_subtype", subtype="beast"))])
ch.mark6 = ("Mark of the Open Gate", "He unlocks the doors and steps aside.",
            "When you summon a beast that costs 7 or more, grant it +2|+2 and Overwhelm.",
            [ab("ally_summoned", perm("event_unit", 2, 2), grant("event_unit", "overwhelm"),
                cond=[cond("event_card_subtype", subtype="beast"), cmp({"event_cost": True}, ">=", 7)])])
ch.item = dict(slug="feeding_bell", name="Feeding Bell", rarity="rare", slots=["unit"],
               text="When summoned: Advance your cages by 1.", look="a brass hand bell with a worn leather strap",
               arch="landmarks", abilities=[ab("on_summon", ADV)])
ch.level_items = [(X + "menagerie_hand", "base:item_padded_vest", "Your Menagerie Hands start with Padded Vest (+0|+3)"),
                  (X + "rattle_the_bars", "base:item_insight_rune", "Your Rattle the Bars start with Insight Rune (also draw 1)"),
                  (X + "caged_tiger", "base:item_quick_gears", "Your Caged Tigers start with Quick Gears (Countdown 1 less)"),
                  (X + "beast_feeder", "base:item_whetstone", "Your Beast Feeders start with Whetstone (+2|+0)"),
                  (X + "caged_elephant", "base:item_quick_gears", "Your Caged Elephants start with Quick Gears (Countdown 1 less)")]
ch.story = [("Midnight Feeding", "The menagerie is hungry, and the only butcher who still sells to Barnaby is in {adventure}.",
             "The beasts ate well. The butcher threw in the cleaver for free, and ran."),
            ("The Empty Cage", "One cage was found open this morning. The tracks lead into {adventure}.",
             "Barnaby walked the beast home on a rope of plaited straw. It came like a lamb."),
            ("The Collector", "A collector in {adventure} wants to buy the menagerie, cage by cage.",
             "The collector went to look at the elephant up close. Barnaby has kept his hat."),
            ("Open the Gates", "The carnival is under siege in {adventure}. Barnaby reaches for his keys.",
             "Every door opened at once. By dawn there was no siege, only very large footprints.")]
ch.look = ("a big bearded menagerie keeper in a long oilskin coat with a huge ring of iron keys, a lantern in one hand",
           "a row of iron-barred circus wagons in the mud at night, eyes shining between the bars")
ch.final_look = "the menagerie keeper walking ahead of a parade of huge freed beasts through the carnival"
ch.star_motif = "a round iron animal cage with its door swung open"
ch.relic_look = "a heavy ring of brass cage keys"

# =====================================================================================================================
# 62. Calliope (Lullaby): puts enemies to Sleep (Asleep: Stunned at Round Start; wakes when damaged, or by chance).
# =====================================================================================================================
B.keyword("asleep", "Asleep", "Round Start: I'm Stunned. I wake when I take damage, or by chance at Round End (1 in 3).",
          [rs(stun("self")), ab("on_damaged", op("remove_keyword", target="self", keyword=X + "asleep")),
           re_(op("remove_keyword", target="self", keyword=X + "asleep"), cond=cond("chance", percent=33))],
          glyph="a closed eye with three drifting Z shapes made of music notes", look="mist", ai_value=-1.0)
ASLEEP = harmful(X + "asleep")


def sleep(target):
    return [grant(target, ASLEEP), stun(target), ctr("lulled")]


B.keyword("lullaby", "Lullaby", "When summoned: Put a random enemy to Sleep (it's Stunned now and each Round Start until it wakes).",
          [ab("on_summon", *sleep("random_enemy"), cond=HAS_ENEMY)],
          glyph="a curl of music notes from an organ pipe", look="spectral", ai_value=0.8)
LULL = X + "lullaby"
LULLS = cond("event_unit_has_keyword", keyword=LULL)
ch = B.champion("calliope", "Calliope", "the Steam Organ Singer", HC, "the Steam Organ",
                "Calliope sings with the great steam organ that drives the carousel. Her voice is the sweetest thing "
                "in the carnival, and nobody who hears the last verse is awake to hear the end of it.",
                "control", ["defence", "removal"], "intermediate", ["lockdown", "bulwark"], "performer", "moon")
B.form("calliope", "Calliope", 3, 2, 4, [LULL], "Level up: You've put 4 enemies to Sleep.", [],
       "a pale singer in an old-fashioned lace gown beside a brass steam organ, mouth open in song",
       level_up=lu("lulled", 4, "calliope_2"))
B.form("calliope_2", "Calliope, Voice of the Organ", 3, 3, 5, [LULL],
       "Round Start: Put a random enemy to Sleep. Level up: You've put 10 enemies to Sleep.",
       [rs(*sleep("random_enemy"), cond=HAS_ENEMY)],
       "the singer standing on the steam organ as its pipes breathe white clouds over the carousel",
       level_up=lu("lulled", 10, "calliope_3"))
B.form("calliope_3", "Calliope, the Last Verse", 3, 5, 6, [LULL],
       "Round Start: Put the strongest enemy to Sleep. Sleeping enemies get -2|-0 this round.",
       [rs(*sleep("strongest_enemy"), cond=HAS_ENEMY), rs(with_kw(temp("all_enemies", -2, 0), ASLEEP))],
       "the singer surrounded by sleeping figures slumped on carousel horses, steam glowing in the lamplight")
B.spell("hush", "Hush", 2, "fast", "Put an enemy to Sleep.", sleep("chosen"), "common",
        "a gloved finger pressed to painted lips", target="enemy_unit")
B.unit("dream_organist", "Dream Organist", 2, 2, 3, [LULL], "", [], "common",
       "a blind organist playing a small barrel organ with closed eyes")
B.unit("nightcap_usher", "Nightcap Usher", 3, 2, 5, [LULL], "When summoned: Grant all allies +0|+1.",
       [ab("on_summon", perm("all_allies", 0, 1))], "common", "an usher in a striped nightcap carrying a candle")
B.unit("mesmerist", "Mesmerist", 4, 3, 5, [LULL], "When summoned: Put another random enemy to Sleep.",
       [ab("on_summon", *sleep("random_enemy"), cond=HAS_ENEMY)], "rare",
       "a mesmerist swinging a silver pocket watch on a chain")
B.spell("sweet_dreams", "Sweet Dreams", 5, "slow", "Put every enemy with 3 or less Power to Sleep.",
        [max_p(grant("all_enemies", ASLEEP), 3), max_p(stun("all_enemies"), 3), ctr("lulled")], "rare",
        "a whole crowd asleep on the benches as a carousel turns slowly")
B.unit("steam_organ_golem", "Steam Organ Golem", 5, 4, 7, [LULL, "tough"], "", [], "rare",
       "a hulking figure made of organ pipes and brass, venting steam")
B.unit("sleepy_moth", "Sleepy Moth", 1, 1, 2, ["elusive"], "When summoned: Stun the weakest enemy.",
       [ab("on_summon", stun("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a big pale moth with eye spots fluttering by a gas lamp", subtypes=["beast"])
B.landmark("steam_organ", "The Steam Organ", 3, "Round Start: Put a random enemy to Sleep.",
           [rs(*sleep("random_enemy"), cond=HAS_ENEMY)], "epic",
           "a great brass steam organ on wheels, its pipes breathing white steam")
B.champion_spell("last_lullaby", "Last Lullaby", 5, "slow", "Put all enemies to Sleep.", sleep("all_enemies"),
                 "the singer's last note drifting over the carnival as every light goes out")
B.unit("carousel_horse", "Carousel Horse", 2, 1, 4, [], "When summoned: Stun the weakest enemy.",
       [ab("on_summon", stun("weakest_enemy"), cond=HAS_ENEMY)],
       "common", "a chipped painted carousel horse with a brass pole through it", support=True, subtypes=["toy"])
B.spell("drowsy_air", "Drowsy Air", 1, "burst", "Stun an enemy with 2 or less Power. Draw 1.",
        [max_p(stun("chosen"), 2), draw(1)], "common", "white steam curling through a tent like a sleepy hand",
        target="enemy_unit", support=True)
B.unit("night_watchwoman", "Night Watchwoman", 3, 2, 6, ["tough"], "", [], "common",
       "a stern old watchwoman in a long coat with a lantern on a pole", support=True)
B.unit("sandman", "The Sandman", 4, 3, 4, [LULL, "elusive"], "", [], "rare",
       "a thin figure in a grey cloak scattering glittering sand from a sack", support=True)
B.spell("cradle_song", "Cradle Song", 3, "slow", "Put an enemy to Sleep. Grant all allies +0|+2.",
        sleep("chosen") + [perm("all_allies", 0, 2)], "rare", "a music box playing on a windowsill under the moon",
        target="enemy_unit", support=True)
B.unit("pillow_fighter", "Pillow Guard", 2, 2, 4, [], "When I block: Stun the attacker.",
       [ab("on_block", stun("event_unit"))], "common", "a burly guard holding a great feather pillow as a shield",
       support=True)
B.unit("snuffing_lamplighter", "Snuffing Lamplighter", 2, 2, 2, [], "When summoned: Stunned enemies get -1|-0 and Vulnerable this round.",
       [ab("on_summon", temp("stunned_enemies", -1, 0), grant("stunned_enemies", "vulnerable", "round"))], "common",
       "a lamplighter snuffing out gas lamps one by one with a brass cap", support=True)
B.landmark("music_box_stall", "Music Box Stall", 2, "Round Start: Put the weakest enemy with 1 or less Power to Sleep.",
           [rs(*[max_p(e, 1) if e["op"] != "add_counter" else e for e in sleep("weakest_enemy")], cond=HAS_ENEMY)], "rare", "a market stall crowded with open music boxes, each playing",
           support=True)
ch.deck = {X + "calliope": 2, X + "last_lullaby": 2, X + "hush": 2, X + "dream_organist": 2, X + "nightcap_usher": 2,
           X + "mesmerist": 2, X + "sleepy_moth": 2, X + "steam_organ_golem": 2, X + "drowsy_air": 2,
           X + "carousel_horse": 2}
ch.reward_cards = [X + "steam_organ", X + "sandman", X + "cradle_song"]
ch.stars = {
    1: S("First Verse", "Game Start: Add 1 Sleep toward my level-up. Round Start: Stunned enemies get -1|-0 this round.",
         gs(ctr("lulled", 1)), rs(temp("stunned_enemies", -1, 0))),
    2: S("Warm Steam", "Game Start: Gain 1 mana gem and create a Hush in hand.", gs(gem(), create(X + "hush"))),
    3: S("Second Verse", "Game Start: Add 2 Sleeps toward my level-up. Round Start: Stunned enemies get -2|-0 this round.",
         gs(ctr("lulled", 2)), rs(temp("stunned_enemies", -2, 0))),
    4: S("Encore Verse", "When you summon a Lullaby ally, grant it +1|+1 and draw 1 (once a round).",
         ab("ally_summoned", perm("event_unit", 1, 1), draw(1), cond=LULLS, per_round=1)),
    5: S("Hold the Note", "Round Start: Grant all allies +1|+0 this round. Sleeping enemies are Vulnerable this round.",
         rs(temp("all_allies", 1, 0), with_kw(grant("all_enemies", "vulnerable", "round"), ASLEEP))),
    6: S("Everyone Sleeps", "Round Start: Put the strongest enemy to Sleep.", rs(*sleep("strongest_enemy"), cond=HAS_ENEMY)),
}
ch.sig = ("Calliope's Music Box", 0, 2, ["barrier"])
ch.relic = ("Brass Organ Pipe", "When you summon a Lullaby ally, heal your Nexus 2.",
            [ab("ally_summoned", heal("own_nexus", 2), cond=LULLS)])
ch.mark3 = ("Mark of the Lullaby", "Close your eyes.", "Round End: Put a random enemy to Sleep.",
            [re_(*sleep("random_enemy"), cond=HAS_ENEMY)])
ch.mark6 = ("Mark of the Last Waltz", "Nobody hears the end of it.",
            "Round Start: Put the weakest enemy to Sleep and grant all allies +1|+0 this round.",
            [rs(*sleep("weakest_enemy"), cond=HAS_ENEMY), rs(temp("all_allies", 1, 0))])
ch.item = dict(slug="organ_stop", name="Organ Stop", rarity="rare", slots=["unit"],
               text="When summoned: Stun the strongest enemy.", look="an ivory organ stop knob marked with a moon",
               arch="lockdown", abilities=[ab("on_summon", stun("strongest_enemy"), cond=HAS_ENEMY)])
ch.level_items = [(X + "dream_organist", "base:item_padded_vest", "Your Dream Organists start with Padded Vest (+0|+3)"),
                  (X + "hush", "base:item_insight_rune", "Your Hushes start with Insight Rune (also draw 1)"),
                  (X + "sleepy_moth", "base:item_whetstone", "Your Sleepy Moths start with Whetstone (+2|+0)"),
                  (X + "mesmerist", "base:item_lean_build", "Your Mesmerists start with Lean Build (cost 1 less)"),
                  (X + "steam_organ_golem", "base:item_giants_pulse", "Your Steam Organ Golems start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Sleepless Town", "Nobody in {adventure} has slept for a week. Calliope has brought the organ.",
             "Everyone in {adventure} slept like stones. Most of them have woken up since."),
            ("The Cracked Pipe", "The steam organ's biggest pipe has cracked. Brass of the right note is found in {adventure}.",
             "The organ sings true again, and the brass it was mended with hums along."),
            ("The Night Choir", "A choir in {adventure} sings to keep the carnival away.",
             "Calliope joined in on the last verse. The choir is asleep, and the carnival has moved in."),
            ("The Last Verse", "Calliope will sing the last verse in {adventure}. Nobody has heard the end of it.",
             "The song ended. Calliope is the only one who knows how, and she isn't telling.")]
ch.look = ("a pale singer in a faded lace gown with her hair pinned up, standing beside a brass steam organ, singing",
           "a turning carousel at night beside a great steam organ breathing white clouds, sleeping figures on the horses")
ch.final_look = "the singer surrounded by sleeping figures slumped on carousel horses, steam glowing in the lamplight"
ch.star_motif = "a closed eye with drifting music notes"
ch.relic_look = "a single brass organ pipe with a crack, breathing a little steam"

# =====================================================================================================================
# 63. Gutterlamp the Fire-Eater (Swallow): swallows the spells you cast; at Round End he breathes them out as fire on the
# enemy Nexus.
# =====================================================================================================================
B.keyword("swallow", "Swallow", "Stacking. When you cast a spell, I gain 1 Swallow. Round End: I spend all my Swallow to "
          "deal that much to the enemy Nexus.",
          [ab("spell_cast", op("add_stacks", target="self", keyword=X + "swallow", amount=1)),
           re_(op("spend_stacks", target="self", keyword=X + "swallow",
                  effects=[dmg("enemy_nexus", {"spent": True}), ctr("swallowed", {"spent": True})]))],
          glyph="a flame curling down into an open throat", look="embers", stacking=True, ai_value=0.7)
SWALLOW = X + "swallow"


def swallow(target, n):
    return op("add_stacks", target=target, keyword=SWALLOW, amount=n)


ch = B.champion("gutterlamp", "Gutterlamp the Fire-Eater", "the Fire-Eater", HC, "the Sideshow Alley",
                "Gutterlamp eats fire in the sideshow alley for a penny a show. Nobody knows what he does with it "
                "all. Then at the end of the night he opens his mouth, and the sky over the carnival goes orange.",
                "combo", ["spells", "engine"], "intermediate", ["spells", "engine"], "performer", "flame")
ch.short = "Gutterlamp"
B.form("gutterlamp", "Gutterlamp", 3, 3, 3, [SWALLOW], "Level up: Swallow has dealt 6 damage.", [],
       "a lean soot-streaked fire-eater in a ragged waistcoat tipping a flaming torch into his open mouth",
       level_up=lu("swallowed", 6, "gutterlamp_2"))
B.form("gutterlamp_2", "Gutterlamp, Belly of Coals", 3, 4, 4, [SWALLOW],
       "When you cast a spell, I gain 1 more Swallow. Level up: Swallow has dealt 16 damage.",
       [ab("spell_cast", swallow("self", 1))], "the fire-eater breathing a long plume of fire over a gasping crowd",
       level_up=lu("swallowed", 16, "gutterlamp_3"))
B.form("gutterlamp_3", "Gutterlamp, the Dragon of the Alley", 3, 6, 5, [SWALLOW, "overwhelm"],
       "When you cast a spell, I gain 1 more Swallow and deal 1 to a random enemy.",
       [ab("spell_cast", swallow("self", 1)), ab("spell_cast", dmg("random_enemy", 1), cond=HAS_ENEMY)],
       "the fire-eater wreathed in flame like a dragon, the whole sideshow alley lit orange")
B.unit("spark_swallower", "Spark Swallower", 1, 1, 2, [SWALLOW], "", [], "common",
       "a skinny boy swallowing sparks from a sparkler")
B.unit("sword_swallower", "Sword Swallower", 2, 2, 3, [SWALLOW], "", [], "common",
       "a sideshow sword swallower tipping his head back, a blade halfway down")
B.spell("lamp_oil", "Lamp Oil", 1, "burst", "Deal 1 to an enemy. Draw 1.", [dmg("chosen", 1), draw(1)], "common",
        "a dented tin can of lamp oil with a flame on the spout", target="enemy_unit")
B.unit("torch_twirler", "Torch Twirler", 3, 3, 3, [SWALLOW], "When summoned: Create a Lamp Oil in hand.",
       [ab("on_summon", create(X + "lamp_oil"))], "rare", "a performer twirling two flaming torches in circles")
B.spell("breathe_fire", "Breathe Fire", 3, "fast", "Deal 3 to an enemy. Grant an ally 1 Swallow.",
        [dmg("chosen", 3), swallow("strongest_ally", 1)], "common", "a jet of fire roaring from a performer's mouth",
        target="enemy_unit")
B.unit("brimstone_barker", "Brimstone Barker", 4, 4, 4, [SWALLOW, "overwhelm"], "When summoned: Gain 2 Swallow.",
       [ab("on_summon", swallow("self", 2))], "rare", "a barker with a smouldering cigar and soot-black gloves")
B.landmark("fire_pit", "The Fire Pit", 2, "Round End: Deal 1 to the enemy Nexus for each spell you cast this round.",
           [re_(dmg("enemy_nexus", C("spells_cast_round")))], "epic", "a round brick fire pit glowing in the sideshow alley")
B.champion_spell("fire_eaters_feast", "Fire-Eater's Feast", 3, "fast", "Grant your Swallow allies 2 Swallow. Draw 1.",
                 [with_kw(swallow("all_allies", 2), SWALLOW), draw(1)],
                 "the fire-eater swallowing a whole bonfire in one long breath")
B.unit("ember_imp", "Ember Urchin", 1, 2, 2, [], "When you cast a spell, grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "common", "a soot-faced urchin warming her hands over a brazier",
       support=True)
B.spell("kindle", "Kindle", 1, "burst", "Grant an ally 1 Swallow. Draw 1.", [swallow("chosen", 1), draw(1)], "common",
        "a match flaring in cupped hands", target="ally_unit", support=True)
B.unit("coal_walker", "Coal Walker", 3, 3, 4, [SWALLOW], "", [], "common",
       "a barefoot performer walking calmly over glowing coals", support=True)
B.spell("flash_paper", "Flash Paper", 1, "burst", "Deal 1 to an enemy and 1 to the enemy Nexus. Draw 1.",
        [dmg("chosen", 1), dmg("enemy_nexus", 1), draw(1)], "common", target="enemy_unit", look=
        "a sheet of paper vanishing in a flash of flame", support=True)
B.unit("stoker", "Boiler Stoker", 4, 4, 5, [SWALLOW], "Round End: If you cast 2 or more spells this round, grant me +2|+0.",
       [re_(perm("self", 2, 0), cond=cmp(C("spells_cast_round"), ">=", 2))], "common",
       "a stoker shovelling coal into a carnival boiler", support=True)
B.spell("fireball_juggle", "Juggled Fireballs", 2, "fast", "Deal 1 to two random enemies. Draw 1.",
        [dmg("random_enemy", 1), dmg("random_enemy", 1), draw(1)], "common", "three fireballs juggled in a dark tent",
        support=True)
B.unit("smoke_ring_man", "Smoke Ring Man", 2, 2, 2, [SWALLOW, "elusive"], "", [], "rare",
       "a thin man blowing perfect smoke rings that hang in the air", support=True)
B.landmark("brazier_row", "Brazier Row", 2,
           "When played: Grant your Swallow allies 2 Swallow. When you cast a spell, grant your Swallow allies +1|+0 this round.",
           [ab("on_play", with_kw(swallow("all_allies", 2), SWALLOW)),
            ab("spell_cast", with_kw(temp("all_allies", 1, 0), SWALLOW))], "rare",
           "a row of iron braziers burning along the sideshow alley", support=True)
ch.deck = {X + "gutterlamp": 2, X + "fire_eaters_feast": 2, X + "spark_swallower": 2, X + "sword_swallower": 2,
           X + "lamp_oil": 2, X + "torch_twirler": 2, X + "breathe_fire": 2, X + "brimstone_barker": 2,
           X + "kindle": 2, X + "coal_walker": 2}
ch.reward_cards = [X + "fire_pit", X + "smoke_ring_man", X + "brazier_row"]
ch.stars = {
    1: S("Pilot Light", "Game Start: Add 2 Swallow damage toward my level-up. Round Start: Grant your strongest ally 1 Swallow.",
         gs(ctr("swallowed", 2)), rs(swallow("strongest_ally", 1))),
    2: S("A Penny a Show", "Game Start: Gain 1 mana gem and create a Lamp Oil in hand.", gs(gem(), create(X + "lamp_oil"))),
    3: S("Bellows", "Game Start: Add 4 Swallow damage toward my level-up. Round Start: Grant your strongest ally 2 Swallow.",
         gs(ctr("swallowed", 4)), rs(swallow("strongest_ally", 2))),
    4: S("Cheap Tricks", "Round Start: The spells in your hand cost 1 less.",
         rs(op("reduce_cost", cards="hand_spells", amount=1))),
    5: S("Warm Bellies", "When you cast a spell, grant your Swallow allies +1|+1.",
         ab("spell_cast", with_kw(perm("all_allies", 1, 1), SWALLOW))),
    6: S("The Whole Alley Burns", "Your allies have Swallow.",
         ab("ally_summoned", grant("event_unit", SWALLOW)), gs(grant("all_allies", SWALLOW))),
}
ch.sig = ("Gutterlamp's Brass Lamp", 2, 1, ["impact"])
ch.relic = ("Bottle of Lamp Oil", "When you cast a spell, grant your champions 1 Swallow.",
            [ab("spell_cast", swallow("ally_champions", 1))])
ch.mark3 = ("Mark of the Ember Throat", "A penny a show, and the fire is free.",
            "When you cast your first spell each round, draw 1.",
            [ab("spell_cast", draw(1), cond=cmp(C("spells_cast_round"), "==", 1))])
ch.mark6 = ("Mark of the Dragon's Breath", "The sky goes orange.",
            "Round End: Deal 1 to all enemies for each spell you cast this round (up to 3).",
            [re_(dmg("all_enemies", {"min": [C("spells_cast_round"), 3]}))])
ch.item = dict(slug="fire_eaters_torch", name="Fire-Eater's Torch", rarity="rare", slots=["unit"],
               text="When you cast a spell, grant me +1|+0 this round and deal 1 to the enemy Nexus (once a round).",
               look="a short black torch with a burning rag head", arch="spells",
               abilities=[ab("spell_cast", temp("self", 1, 0), dmg("enemy_nexus", 1), per_round=1)])
ch.level_items = [(X + "spark_swallower", "base:item_padded_vest", "Your Spark Swallowers start with Padded Vest (+0|+3)"),
                  (X + "lamp_oil", "base:item_spark_rune", "Your Lamp Oils start with Spark Rune (also deal 2 to the enemy Nexus)"),
                  (X + "sword_swallower", "base:item_whetstone", "Your Sword Swallowers start with Whetstone (+2|+0)"),
                  (X + "breathe_fire", "base:item_thrift_rune", "Your Breathe Fires start with Thrift Rune (cost 1 less)"),
                  (X + "brimstone_barker", "base:item_giants_pulse", "Your Brimstone Barkers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Penny a Show", "The sideshow alley in {adventure} has no fire-eater. Gutterlamp has come to fix that.",
             "He swallowed every torch in {adventure} and handed back the sticks."),
            ("Damp Coals", "Rain has put out every fire in the carnival. Dry coal is stored in {adventure}.",
             "Gutterlamp ate the coal on the way home. The carnival is warm again anyway."),
            ("The Fire Brigade", "A fire brigade in {adventure} wants to put Gutterlamp out for good.",
             "The brigade emptied every bucket. Gutterlamp drank them, and sneezed steam."),
            ("The Sky Goes Orange", "Gutterlamp has been saving something for {adventure}.",
             "He opened his mouth at midnight. They say the glow could be seen three towns away.")]
ch.look = ("a lean soot-streaked fire-eater in a ragged red waistcoat tipping a flaming torch into his open mouth",
           "a narrow sideshow alley at night lit by braziers and torches, painted banners peeling in the smoke")
ch.final_look = "the fire-eater wreathed in flame like a dragon, the whole sideshow alley lit orange"
ch.star_motif = "a flame curling down into an open mouth"
ch.relic_look = "a corked green glass bottle of lamp oil with a rag in its neck"

# =====================================================================================================================
# General reward cards (reward_pool: every adventure's card pool), two per champion, in each champion's theme.
# =====================================================================================================================
B.use("moxie")
B.unit("balloon_animal", "Balloon Animal", 2, 2, 2, [A.POP], "When summoned: Grant your weakest ally +0|+2.",
       [ab("on_summon", perm("weakest_ally", 0, 2))], "common", "a crooked balloon dog with a painted face",
       general=True)
B.spell("float_away", "Float Away", 2, "fast", "Summon a Balloon of an ally. Grant it +1|+1.",
        [balloon("chosen"), perm("chosen", 1, 1)], "common", "a performer lifted off the ground by a cluster of balloons",
        target="ally_unit", general=True)
B.use("corvo")
B.unit("carnival_barker", "Carnival Barker", 3, 3, 3, [A.SPOT], "When summoned: Summon a Balloon.",
       [ab("on_summon", balloon())], "common", "a barker in a straw boater shouting through a paper cone", general=True)
B.spell("star_turn", "Star Turn", 3, "fast", "Grant the centre ally +3|+3 this round. Draw 1.",
        [temp("centre_ally", 3, 3), draw(1)], "rare", "a single performer taking a bow in a pool of white light",
        general=True)
B.use("zell")
B.unit("cartomancer", "Cartomancer", 3, 3, 3, [A.TAROT], "", [], "common",
       "a cartomancer dealing cards onto a drum-top table", general=True)
B.spell("bad_luck", "Bad Luck", 2, "fast", "Deal 2 to an enemy. Plant a random Fortune in the enemy deck.",
        [dmg("chosen", 2), A.plant(within=8)], "common", "a black cat crossing a muddy carnival path",
        target="enemy_unit", general=True)
B.use("otto")
B.unit("tent_rigger", "Tent Rigger", 3, 2, 6, [A.STRONG], "", [], "common",
       "a rigger hauling a huge rope taut under the big top", general=True)
B.spell("brace", "Brace", 1, "burst", "Grant an ally +0|+3 this round. If it has 6+ Health, draw 1.",
        [temp("chosen", 0, 3), when(draw(1), cmp({"stat": "health", "of": "chosen"}, ">=", 6))], "common",
        "a performer bracing an iron bar across his shoulders", target="ally_unit", general=True)
B.use("vesper")
B.unit("knife_sharpener", "Knife Sharpener", 2, 2, 3, [A.KNIVES], "", [], "common",
       "a sharpener working a foot-pedal grindstone, sparks flying", general=True)
B.spell("quick_toss", "Quick Toss", 1, "burst", "Deal 1 to an enemy. If it's your second spell this round, deal 2 more.",
        [dmg("chosen", 1), when(dmg("chosen", 2), cmp(C("spells_cast_round"), "==", 2))], "common",
        "a small knife flicked from a sleeve", target="enemy_unit", general=True)
B.use("mirthmaker")
B.unit("wind_up_knight", "Wind-up Knight", 3, 3, 4, [], "When summoned: Give the strongest enemy -2|-0 this round.",
       [ab("on_summon", temp("strongest_enemy", -2, 0), cond=HAS_ENEMY)], "common",
       "a tin toy knight on a tin horse with a key in its back", subtypes=["toy"], general=True)
B.spell("new_toy", "Make a New Toy", 3, "slow", "Turn an enemy with 2 or less Power into a Wind-up Toy. Draw 1.",
        [max_p(op("transform", target="chosen", card=TOY), 2), draw(1)], "rare",
        "white gloves holding up a freshly painted tin figure", target="enemy_unit", general=True)
B.use("tilda")
B.unit("flying_tumbler", "Flying Tumbler", 2, 2, 1, [LEAP], "", [], "common",
       "a tumbler diving through a paper hoop", general=True)
B.spell("vault", "Vault", 1, "burst", "Grant an ally Leap and Elusive this round.",
        [grant("chosen", LEAP, "round"), grant("chosen", "elusive", "round")], "common",
        "an acrobat vaulting over a crowd on a long pole", target="ally_unit", general=True)
B.use("barnaby")
B.unit("escaped_ostrich", "Escaped Ostrich", 2, 3, 2, ["quick_attack"], "", [], "common",
       "a startled ostrich running through the carnival with a ribbon round its neck", subtypes=["beast"], general=True)
B.landmark("caged_hyena", "Caged Hyena", 2, "Countdown 2. When my countdown ends, the beast breaks free.",
           [ab("on_countdown", summon(X + "laughing_hyena"))], "common",
           "a hyena grinning through cage bars", countdown=2, kw=[CAGED], general=True)
B.unit("laughing_hyena", "Laughing Hyena", 5, 5, 4, ["fearsome"], "", [], None,
       "a huge spotted hyena laughing as it leaps from an open cage", token=True, subtypes=["beast"])
B.use("calliope")
B.unit("sleepwalker", "Sleepwalker", 2, 2, 3, [LULL], "", [], "common",
       "a sleepwalker in a nightgown drifting between the tents, eyes closed", general=True)
B.spell("yawn", "Yawn", 1, "burst", "Stun an enemy with 3 or less Power.", [max_p(stun("chosen"), 3)], "common",
        "a huge painted mouth on a sideshow banner caught mid-yawn", target="enemy_unit", general=True)
B.use("gutterlamp")
B.unit("fire_breather", "Fire Breather", 3, 3, 3, [SWALLOW], "", [], "common",
       "a sideshow performer spraying a cone of fire into the night", general=True)
B.spell("ignite", "Ignite", 2, "fast", "Deal 3 to an enemy.",
        [dmg("chosen", 3)], "common", "a dropped torch catching on a tent rope",
        target="enemy_unit", general=True)
