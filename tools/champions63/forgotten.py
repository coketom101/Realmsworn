"""The Forgotten One (own pack `forgotten`, 2026-12-09, Thomas): a modern-day town the Realms left off every map. Its
people woke one rainy night with powers shaped by who they already were. Wholly original characters drawn from broad
personality traits (no real names, likenesses or personal details). The other four champions are in forgotten_home.py,
the set's extras in forgotten_set_extras.py.

    Emberlyn Hushwood   Shy, Devoted     never attacks; her two dachshunds Shadow and Phoenix grow and protect her
    Tamlin / Grimlin    mood swap        kind when calm; enemy plays use up his Patience and he snaps into Grimlin
    Tad and Evander     Gizmos, Designs  the younger brother builds machines, the older paints Designs, then they merge
    Jalena Goldcrest    Insisted         her point lands sooner or later; Luxuries and a Holiday
"""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, perm, temp, grant, dmg, heal, draw,
                              summon, create, ctr, reset, rally, stun, frost, OTHER)
from champions63.forgotten_extras import (X, FO, gs, rs, re_, gem, lu, level_items, stacks, sub_is, has_sub, no_sub,
                                          HAS_ENEMY, DEVOTED, SHY, INSIST, VEST, WHET, INSIGHT, THRIFT, PULSE)

B = Batch("forgotten", "forgotten")
B.pack_subtypes = [
    ("kin", "Kin", "Kin", [FO], "The people of the Forgotten One, and the ones they love."),
    ("household", "Household", "Household", [FO], "The family under one roof: the carpet fitter, his partner and the "
                                                  "two boys."),
    ("dog", "Dog", "Dogs", [FO], "Loyal little dogs who are braver than their size."),
    ("gizmo", "Gizmo", "Gizmos", [FO], "Homemade machines of cardboard, tape and spare parts."),
    ("luxury", "Luxury", "Luxuries", [FO], "Expensive, glittering things."),
    ("lesson", "Lesson", "Lessons", [FO], "Lessons about life, taught after hours."),
    ("torchbearer", "Torchbearer", "Torchbearers", [FO], "The girl who grows up to carry the torch."),
]
KIN, HOUSE, DOG, GIZMO, LUX = ["kin"], ["kin", "household"], ["kin", "dog"], ["kin", "gizmo"], ["luxury"]

# ------------------------------------------------------------------------------------------------- pack keywords
B.keyword("shy", "Shy", "I can't attack.", glyph="a small figure peeking out from behind a door", look="runes",
          ai_value=-0.2)
B.keywords[-1]["no_attack"] = True
B.keyword("devoted", "Devoted", "Devoted N: I have +N|+N.", glyph="a paw print inside a heart", look="sparks",
          stacking=True, ai_value=1.0)
B.keywords[-1]["stat_per_stack"] = {"power": 1, "health": 1}
B.keyword("insisted", "Insisted", "Insisted N: Round Start: I take N damage.",
          [ab("round_start", dmg("self", {"stacks": INSIST}))],
          glyph="a pointing finger tapping three times", look="chains", stacking=True, harmful=True, ai_value=-1.0)

DOGS_GAIN = lambda n=1: stacks("all_allies", DEVOTED, n, with_subtype="dog", count_as="devotion")
SHADOW, PHOENIX = X + "shadow", X + "phoenix"
BOTH_DOGS = [summon(SHADOW), summon(PHOENIX)]

# =====================================================================================================================
# 1. Emberlyn Hushwood: Shy. Her two dachshunds grow Devoted every round and bite back when she is hurt.
# =====================================================================================================================
ch = B.champion("emberlyn", "Emberlyn Hushwood", "The Quiet Heart", FO, "a quiet flat full of dog beds",
                "Emberlyn never goes looking for trouble. She stays where it is warm and safe, with a cup of tea and "
                "her two little dachshunds. Shadow and Phoenix, on the other hand, will fight anything that comes "
                "near her, and they get braver every day she keeps them close.",
                "midrange", ["growth", "defence"], "beginner", ["empower", "bulwark"], "kin", "moon")
B.form("emberlyn", "Emberlyn Hushwood", 3, 2, 5, [SHY],
       "When summoned: Summon Shadow and Phoenix. Round Start: Your dogs gain 1 Devoted. When I take damage: Deal 1 "
       "to the strongest enemy for each dog. Level up: Your dogs gained 4 Devoted.",
       [ab("on_summon", *BOTH_DOGS), rs(DOGS_GAIN(1)),
        ab("on_damaged", dmg("strongest_enemy", {"subtype_count": "dog"}), ctr("protects"), cond=HAS_ENEMY)],
       "a shy young woman with shoulder-length auburn-brown hair under a wide sun hat, round dark glasses, a white tee "
       "and crossbody bag, holding the leads of a black-and-tan dachshund and a golden long-haired dachshund",
       level_up=lu("devotion", 4, "emberlyn_2"))
B.form("emberlyn_2", "Emberlyn, Brave Heart", 3, 3, 6, [SHY],
       "Round Start: Your dogs gain 2 Devoted. When I take damage: Deal 2 to the strongest enemy for each dog. If you "
       "have no dogs, summon Shadow and Phoenix at Round End. Level up: Your dogs gained 12 Devoted.",
       [rs(DOGS_GAIN(2)),
        ab("on_damaged", dmg("strongest_enemy", {"mul": [2, {"subtype_count": "dog"}]}), ctr("protects"),
           cond=HAS_ENEMY),
        re_(*BOTH_DOGS, cond=no_sub("dog"))],
       "the shy young woman in the sun hat standing a little taller in a park, both dachshunds puffed up and barking "
       "in front of her, warm light around them",
       level_up=lu("devotion", 12, "emberlyn_3"))
B.form("emberlyn_3", "Emberlyn, Pack Leader", 3, 4, 8, [SHY, "tough"],
       "Round Start: Your dogs gain 3 Devoted and Challenger this round. When I take damage: Deal 3 to the strongest "
       "enemy for each dog. Round End: If you have no dogs, summon Shadow and Phoenix.",
       [rs(DOGS_GAIN(3), grant("all_allies", "challenger", "round", with_subtype="dog")),
        ab("on_damaged", dmg("strongest_enemy", {"mul": [3, {"subtype_count": "dog"}]}), ctr("protects"),
           cond=HAS_ENEMY),
        re_(*BOTH_DOGS, cond=no_sub("dog"))],
       "the young woman in the sun hat smiling calmly in a golden evening meadow, two grown glowing dachshunds the "
       "size of wolves standing guard either side of her")
B.unit("shadow", "Shadow", 2, 3, 2, ["quick_attack", "elusive"], "", [], "rare",
       "a black-and-tan short-haired miniature dachshund, long low body and stubby legs, ears flying, mid-sprint",
       subtypes=DOG, token=True)
B.unit("phoenix", "Phoenix", 2, 3, 3, ["tough", "last_breath"],
       "Last Breath: Summon a Phoenix (once a game).", [ab("on_death", summon(PHOENIX), per_game=1)], "rare",
       "a golden long-haired miniature dachshund, long low body and very short legs, feathery fur glowing like embers",
       subtypes=DOG, token=True)
B.spell("big_hug", "Big Hug", 1, "burst", "Give an ally 2 Devoted and grant it Barrier this round.",
        [stacks("chosen", DEVOTED, 2), grant("chosen", "barrier", "round")], "common",
        "a young woman scooping up a little dachshund in a big hug on a doorstep", target="ally_unit")
B.spell("belly_rubs", "Belly Rubs", 2, "fast", "Heal your allies 3. Your dogs gain 1 Devoted.",
        [heal("all_allies", 3), DOGS_GAIN(1)], "common",
        "a dachshund lying on its back on a rug with its paws in the air, getting belly rubs")
B.spell("cosy_blanket", "Cosy Blanket", 2, "burst", "Grant your dogs SpellShield and +0|+2.",
        [grant("all_allies", "spellshield", with_subtype="dog"), perm("all_allies", 0, 2, with_subtype="dog")],
        "common", "two dachshunds curled up together under a knitted blanket on a sofa")
B.spell("treat_jar", "Treat Jar", 2, "burst", "Draw 1. If you have 2 dogs, draw 1 more.",
        [draw(1), when(draw(1), has_sub("dog", 2))], "common",
        "a glass jar of dog biscuits on a kitchen counter, two noses pressed against it")
B.unit("dog_walker", "Dog Walker", 2, 2, 3, [], "When summoned: Your dogs gain 1 Devoted.",
       [ab("on_summon", DOGS_GAIN(1))], "common",
       "a cheerful dog walker in a rain jacket holding a fistful of leads in a park", subtypes=KIN)
B.landmark("garden_gate", "Garden Gate", 2, "Round Start: Your weakest dog gains 1 Devoted. Heal your champion 2.",
           [rs(stacks("weakest_ally", DEVOTED, 1, with_subtype="dog", count_as="devotion"),
               heal("ally_champions", 2))], "rare",
           "a little painted wooden garden gate with a dog-shaped sign, roses either side")
B.unit("park_regular", "Park Regular", 3, 3, 4, [], "When summoned: If you have a dog, grant me +1|+1.",
       [ab("on_summon", perm("self", 1, 1), cond=has_sub("dog"))], "common",
       "a friendly old man on a park bench with a bag of dog treats", subtypes=KIN)
B.champion_spell("walkies", "Walkies!", 3, "slow",
                 "If you have a dog, your dogs gain 2 Devoted. If you have no dogs, summon Shadow and Phoenix.",
                 [when(DOGS_GAIN(2), has_sub("dog")), when(op("sequence", effects=BOTH_DOGS), no_sub("dog"))],
                 "a young woman in a sun hat jingling two leads, two dachshunds spinning with joy at her feet")
# support (8)
B.unit("rescue_pup", "Rescue Pup", 1, 2, 2, [], "When summoned: Give me 1 Devoted.",
       [ab("on_summon", stacks("self", DEVOTED, 1))], "common", "a scruffy little rescue puppy with one ear up",
       subtypes=DOG, support=True)
B.unit("groomer", "Dog Groomer", 2, 2, 3, [], "When summoned: Your dogs gain 1 Devoted and +0|+1.",
       [ab("on_summon", DOGS_GAIN(1), perm("all_allies", 0, 1, with_subtype="dog"))], "common",
       "a dog groomer with a hair dryer and a fluffy towel, a freshly washed dachshund grinning", subtypes=KIN,
       support=True)
B.spell("good_boy", "Good Boy!", 1, "burst", "Grant an ally +2|+1. If it's a dog, give it 1 Devoted too.",
        [perm("chosen", 2, 1), stacks("chosen", DEVOTED, 1, with_subtype="dog")], "common",
        "a little dog sitting proudly, being told it is a good boy", target="ally_unit", support=True)
B.unit("loyal_hound", "Loyal Hound", 3, 3, 4, ["tough"], "", [], "common",
       "a big gentle hound sitting at a door waiting for its owner", subtypes=DOG, support=True)
B.spell("fetch", "Fetch!", 2, "fast", "Deal damage equal to an ally's Power to an enemy.",
        [dmg("chosen2", {"stat": "power", "of": "chosen"})], "common",
        "a dachshund leaping for a thrown ball in a park", targets=["ally_unit", "enemy_unit"], support=True)
B.unit("pet_shop_owner", "Pet Shop Owner", 4, 4, 5, [], "When summoned: Summon a Rescue Pup.",
       [ab("on_summon", summon(X + "rescue_pup"))], "rare",
       "a kind pet shop owner behind a counter with puppies in baskets", subtypes=KIN, support=True)
B.spell("stay_close", "Stay Close", 3, "fast", "Grant your allies +0|+2 and your dogs Barrier this round.",
        [perm("all_allies", 0, 2), grant("all_allies", "barrier", "round", with_subtype="dog")], "rare",
        "a shy young woman kneeling to hold her two dogs close in a storm", support=True)
B.unit("sleepy_dachshund", "Sleepy Dachshund", 2, 2, 4, [], "Round Start: Give me 1 Devoted.",
       [rs(stacks("self", DEVOTED, 1))], "common", "a sleepy long dachshund snoring in a basket", subtypes=DOG,
       support=True)
ch.deck = {X + "emberlyn": 2, X + "walkies": 2, X + "big_hug": 2, X + "belly_rubs": 2, X + "treat_jar": 2,
           X + "dog_walker": 2, X + "park_regular": 2, X + "cosy_blanket": 2, X + "rescue_pup": 2, X + "groomer": 2}
ch.reward_cards = [X + "garden_gate", X + "good_boy", X + "stay_close"]
ch.stars = {
    1: S("First Walk", "Game Start: Add 2 Devotion toward my level-up. When you summon a dog, give it 1 Devoted.",
         gs(ctr("devotion", 2)), ab("ally_summoned", stacks("event_unit", DEVOTED, 1), cond=sub_is("dog"))),
    2: S("Biscuit Tin", "Game Start: Gain 1 mana gem and create a Big Hug in hand.",
         gs(gem(), create(X + "big_hug"))),
    3: S("Never Leave Her Side", "When you summon a dog, give it 2 Devoted and grant it Tough.",
         ab("ally_summoned", stacks("event_unit", DEVOTED, 2), grant("event_unit", "tough"), cond=sub_is("dog"))),
    4: S("Guard Dogs", "When your champion survives damage, grant your dogs Barrier this round.",
         ab("ally_survives_damage", grant("all_allies", "barrier", "round", with_subtype="dog"),
            cond=cond("event_unit_is_champion"))),
    5: S("Pack of Two", "When you summon a dog, grant your other allies +1|+1.",
         ab("ally_summoned", perm("other_allies", 1, 1), cond=sub_is("dog"))),
    6: S("The Whole Pack", "Round Start: Your dogs gain Devoted equal to the round, up to 4, and get Overwhelm.",
         rs(stacks("all_allies", DEVOTED, {"min": [{"round": 1}, 4]}, with_subtype="dog"),
            grant("all_allies", "overwhelm", with_subtype="dog"))),
}
ch.sig = ("Matching Collars", 1, 2, ["tough", "regeneration"])
ch.relic = ("Twin Dog Tags", "When a dog dies, your other dogs gain 2 Devoted.",
            [ab("ally_dies", stacks("all_allies", DEVOTED, 2, with_subtype="dog"), cond=sub_is("dog"))])
ch.mark3 = ("Mark of the Quiet Heart", "She doesn't need to be loud. They are loud for her.",
            "When you summon a dog, heal your champions 2 and draw 1 (once a round).",
            [ab("ally_summoned", heal("ally_champions", 2), draw(1), cond=sub_is("dog"), per_round=1)])
ch.mark6 = ("Mark of the Pack Leader", "Two small dogs. One very big heart.",
            "When a dog attacks, it gains 1 Devoted.",
            [ab("ally_attacks", stacks("event_unit", DEVOTED, 1), cond=sub_is("dog"))])
ch.item = dict(slug="squeaky_bone", name="Squeaky Bone", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Your dogs gain 1 Devoted.", power=1, health=1,
               abilities=[ab("on_summon", stacks("all_allies", DEVOTED, 1, with_subtype="dog"))],
               look="a rubber dog bone toy with tooth marks, glowing softly", arch="empower")
ch.level_items = level_items(("dog_walker", "Dog Walkers", WHET), ("treat_jar", "Treat Jars", INSIGHT),
                             ("park_regular", "Park Regulars", VEST), ("big_hug", "Big Hugs", THRIFT),
                             ("groomer", "Dog Groomers", PULSE))
ch.story = [("Rainy Walk", "Emberlyn only wanted a quiet walk, but something is growling in the fog of {adventure}.",
             "Shadow and Phoenix chased it off and came back muddy and very pleased with themselves."),
            ("Lost Lead", "Phoenix slipped his lead and ran into {adventure}. Emberlyn has to go after him.",
             "She found him sitting on a monster, wagging his tail. Nobody was more surprised than the monster."),
            ("Out of the Comfort Zone", "Emberlyn has never been to {adventure}. The dogs think she should go.",
             "It was loud and scary and she did it anyway. Then she went home and had a very long bath."),
            ("Pack Leader", "Everyone in {adventure} is afraid. Emberlyn isn't the bravest, but her dogs are.",
             "Three of them came home: one quiet girl and two dogs who would follow her anywhere.")]
ch.look = ("a shy young woman with shoulder-length auburn-brown hair, a wide sun hat, round dark glasses, a white tee "
           "and a crossbody bag, with a black-and-tan short-haired dachshund and a golden long-haired dachshund",
           "a quiet modern town street in soft drizzle, warm lit windows")
ch.final_look = "a calm young woman in a sun hat between two great glowing dachshunds in a golden meadow"
ch.star_motif = "a paw print inside a heart under a sun hat"
ch.relic_look = "two small engraved dog tags on one silver ring, one black and one gold"

# =====================================================================================================================
# 2. Tamlin Hearthwell / Grimlin: kind when calm; enemy plays use up his Patience and he snaps into Grimlin.
# =====================================================================================================================
ANNOYED = C("annoyed")


def snap(into, extra=()):
    """Each enemy play uses up 1 Patience; at 2 he snaps into `into`, strikes the strongest enemy and counts a snap."""
    full = cmp(ANNOYED, ">=", 2)
    return ab("enemy_plays", ctr("annoyed"),
              when(op("transform", target="self", card=X + into), full),
              when(dmg("strongest_enemy", {"stat": "power", "of": "self"}), full, HAS_ENEMY),
              *[when(e, full) for e in extra],
              when(ctr("tam_snaps"), full),
              when(reset("annoyed"), full))


def calm(into):
    # 2026-12-10: the draw stops when the deck runs low (he decked himself out at Nightmare) and he heals the Nexus.
    return re_(op("transform", target="self", card=X + into), heal("all_allies", 2), heal("own_nexus", 2),
               when(draw(1), cmp(N("deck"), ">=", 8)), reset("annoyed"))


KIND = ab("ally_summoned", perm("event_unit", 0, 1), cond=OTHER)
ch = B.champion("tamlin", "Tamlin Hearthwell", "The Earnest", FO, "a cluttered bedroom of comics and board games",
                "Tamlin tries his very best to look after everyone. He remembers birthdays, carries spare plasters and "
                "says sorry for things that weren't his fault. But everyone has a limit, and when he reaches his, "
                "something big and red and very loud takes his place for a little while.",
                "midrange", ["growth", "removal"], "intermediate", ["empower", "removal"], "household", "horns")
B.form("tamlin", "Tamlin Hearthwell", 3, 4, 5, [],
       "When you summon another ally, grant it +0|+1. When the enemy plays 2 cards, I snap into Grimlin and strike "
       "the strongest enemy. Level up: Snap 2 times.",
       [KIND, snap("grimlin")],
       "a kind nerdy young man with short ash-brown hair, a black graphic tee with an original dice print and jeans, "
       "a sheepish grin, holding a stack of comics",
       level_up=lu("tam_snaps", 2, "tamlin_2"))
B.form("grimlin", "Grimlin", 3, 7, 5, ["overwhelm"],
       "Round End: I calm down into Tamlin. Heal your allies and your Nexus 2, and draw 1 while your deck has 8+ cards. Level up: Snap 2 times.",
       [calm("tamlin")],
       "the same young man grown huge and hulking, glowing red eyes, a stormy red aura and a torn graphic tee, comic "
       "rather than scary, roaring",
       level_up=lu("tam_snaps", 2, "grimlin_2"))
B.form("tamlin_2", "Tamlin, the Loremaster", 3, 5, 6, [],
       "When you summon another ally, grant it +1|+1. When the enemy plays 2 cards, I snap into Grimlin Unleashed. "
       "Level up: Snap 5 times.",
       [ab("ally_summoned", perm("event_unit", 1, 1), cond=OTHER),
        snap("grimlin_2", [dmg("all_enemies", 1)])],
       "the kind nerdy young man in a library of comics and rulebooks, glasses glinting, explaining something "
       "excitedly with a glowing open book",
       level_up=lu("tam_snaps", 5, "tamlin_3"))
B.form("grimlin_2", "Grimlin Unleashed", 3, 9, 6, ["overwhelm", "fury"],
       "When I attack: Grant me +1|+1. Round End: I calm down into Tamlin. Heal your allies and your Nexus 2, and draw 1 while your deck has 8+ cards. Level up: "
       "Snap 5 times.",
       [ab("on_attack", perm("self", 1, 1)), calm("tamlin_2")],
       "a towering red-skinned rage giant with a torn graphic tee and glowing red eyes, smashing a bus shelter in "
       "the rain, comic and over the top",
       level_up=lu("tam_snaps", 5, "tamlin_3"))
B.form("tamlin_3", "Tam and Grim, at Peace", 3, 8, 8, ["overwhelm"],
       "When you summon another ally, grant it +1|+1. When the enemy plays a card: Deal 2 to the strongest enemy and "
       "grant me +1|+0.",
       [ab("ally_summoned", perm("event_unit", 1, 1), cond=OTHER),
        ab("enemy_plays", dmg("strongest_enemy", 2), perm("self", 1, 0), cond=HAS_ENEMY)],
       "the kind young man sitting calmly cross-legged with a small red rage spirit sitting beside him like a friend, "
       "both smiling, a warm red and blue glow")
B.spell("character_sheet", "Character Sheet", 1, "burst", "Draw 1. Tamlin's Patience runs out 1 play sooner.",
        [draw(1), ctr("annoyed")], "common", "a dog-eared role-playing character sheet covered in pencil notes")
B.spell("comic_shop_haul", "Comic Shop Haul", 3, "slow", "Draw 2. Grant the units in your hand +1|+1.",
        [draw(2), op("buff_hand", cards="hand_units", power=1, health=1)], "common",
        "a paper bag overflowing with comics and figures on a shop counter")
B.spell("rage_quit", "Rage Quit", 2, "fast", "Deal 3 to an enemy. Tamlin's Patience runs out 1 play sooner.",
        [dmg("chosen", 3), ctr("annoyed")], "common", "a game controller flying across a room, a red glow behind it",
        target="enemy_unit")
B.spell("apology_cake", "Apology Cake", 2, "burst", "Heal your allies 3 and grant them +0|+1.",
        [heal("all_allies", 3), perm("all_allies", 0, 1)], "common",
        "a lopsided homemade cake with SORRY piped on it in red icing")
B.unit("board_game_buddy", "Board Game Buddy", 2, 2, 3, [], "When summoned: Grant your champions +0|+2.",
       [ab("on_summon", perm("ally_champions", 0, 2))], "common",
       "a grinning friend shaking dice over a board game on a kitchen table", subtypes=KIN)
B.unit("convention_cosplayer", "Convention Cosplayer", 3, 3, 4, [],
       "When the enemy plays a card: Grant me +1|+0 this round.", [ab("enemy_plays", temp("self", 1, 0))], "common",
       "a cosplayer in a homemade cardboard armour suit striking a heroic pose", subtypes=KIN)
B.unit("patient_roommate", "Patient Roommate", 1, 1, 3, [],
       "When summoned: Tamlin's Patience runs out 1 play sooner.", [ab("on_summon", ctr("annoyed"))], "common",
       "a roommate quietly eating the last slice of pizza on the sofa", subtypes=KIN)
B.champion_spell("deep_breath", "Deep Breath", 2, "burst",
                 "Grant your champions +1|+1 and draw 1. Tamlin's Patience runs out 1 play sooner.",
                 [perm("ally_champions", 1, 1), draw(1), ctr("annoyed")],
                 "a young man with his eyes shut breathing in slowly, a faint red glow fading from his hands")
# support (8)
B.unit("game_night_host", "Game Night Host", 2, 3, 2, [], "When summoned: Draw 1 if the enemy has 2+ cards in hand.",
       [ab("on_summon", draw(1), cond=cmp(N("enemy_hand"), ">=", 2))], "common",
       "a host setting out snacks and dice for game night", subtypes=KIN, support=True)
B.spell("count_to_ten", "Count to Ten", 1, "burst", "Grant an ally +2|+2 this round.", [temp("chosen", 2, 2)],
        "common", "fingers counting down slowly, a red glow building behind them", target="ally_unit", support=True)
B.unit("loyal_best_mate", "Loyal Best Mate", 3, 3, 4, [], "When summoned: Grant your champions +1|+0.",
       [ab("on_summon", perm("ally_champions", 1, 0))], "common",
       "a best mate with a hand on a friend's shoulder outside a games shop", subtypes=KIN, support=True)
B.spell("tantrum", "Tantrum", 3, "fast", "Deal 2 to all enemies.", [dmg("all_enemies", 2)], "rare",
        "a red shockwave bursting out from a stamping foot, comic style", support=True)
B.unit("dungeon_master", "Dungeon Master", 4, 3, 6, [],
       "When the enemy plays a card: Grant your weakest ally +0|+1.",
       [ab("enemy_plays", perm("weakest_ally", 0, 1))], "rare",
       "a dungeon master behind a painted screen, rolling dice with a mysterious smile", subtypes=KIN, support=True)
B.spell("sorry_note", "Sorry Note", 1, "burst", "Heal an ally 3 and draw 1.", [heal("chosen", 3), draw(1)], "common",
        "a folded handwritten note saying sorry left on a pillow", target="ally_unit", support=True)
B.unit("rules_lawyer", "Rules Lawyer", 2, 2, 4, [], "When the enemy plays a spell: Grant me +1|+1.",
       [ab("enemy_plays", perm("self", 1, 1), cond=cond("event_card_type", card_type="spell"))], "common",
       "a young man in glasses pointing at a thick rulebook", subtypes=KIN, support=True)
B.unit("red_mist", "Red Mist", 5, 6, 5, ["overwhelm"], "", [], "rare",
       "a hulking shape of red mist with glowing eyes rising from a spilled drink", subtypes=KIN, support=True)
ch.deck = {X + "tamlin": 2, X + "deep_breath": 2, X + "character_sheet": 2, X + "rage_quit": 2,
           X + "board_game_buddy": 2, X + "convention_cosplayer": 2, X + "patient_roommate": 2,
           X + "apology_cake": 2, X + "game_night_host": 2, X + "loyal_best_mate": 2}
ch.reward_cards = [X + "comic_shop_haul", X + "tantrum", X + "red_mist"]
ch.stars = {
    1: S("Short Fuse", "Game Start: Add 1 Snap toward my level-up. When the enemy plays a unit, grant your weakest "
                       "ally +0|+1.",
         gs(ctr("tam_snaps")), ab("enemy_plays", perm("weakest_ally", 0, 1), cond=cond("event_card_type", card_type="unit"))),
    2: S("Snack Drawer", "Game Start: Gain 1 mana gem and create a Character Sheet in hand.",
         gs(gem(), create(X + "character_sheet"))),
    3: S("Everyone Matters", "When you summon another ally, grant it +1|+0 and heal your champions 1.",
         ab("ally_summoned", perm("event_unit", 1, 0), heal("ally_champions", 1), cond=OTHER)),
    4: S("Last Straw", "When the enemy casts a spell, deal 1 to the strongest enemy.",
         ab("enemy_plays", dmg("strongest_enemy", 1), cond=[cond("event_card_type", card_type="spell"), HAS_ENEMY])),
    5: S("Big Feelings", "When the enemy plays a card, grant your champions +1|+0.",
         ab("enemy_plays", perm("ally_champions", 1, 0))),
    6: S("Both Halves", "When the enemy plays a card, grant your allies +1|+0 this round and heal them 1.",
         ab("enemy_plays", temp("all_allies", 1, 0), heal("all_allies", 1))),
}
ch.sig = ("Lucky Twenty-Sided Die", 2, 1, ["overwhelm", "regeneration"])
ch.relic = ("Worn Dice Bag", "Round Start: Tamlin's Patience runs out 1 play sooner. Grant your weakest ally +1|+1.",
            [rs(ctr("annoyed"), perm("weakest_ally", 1, 1))])
ch.mark3 = ("Mark of the Earnest", "He means well. He always means well.",
            "When you summon another ally, if the enemy has 3+ cards in hand, grant it +1|+1.",
            [ab("ally_summoned", perm("event_unit", 1, 1), cond=[OTHER, cmp(N("enemy_hand"), ">=", 3)])])
ch.mark6 = ("Mark of the Bus Shelter", "He said sorry afterwards. The bus shelter did not accept.",
            "When the enemy plays a unit, deal 1 to it.",
            [ab("enemy_plays", dmg("event_unit", 1), cond=cond("event_card_type", card_type="unit"))])
ch.item = dict(slug="graphic_tee", name="Rage-Proof Tee", rarity="rare", slots=["unit"],
               text="+1|+1. When the enemy plays a card: Grant me +1|+0 this round.", power=1, health=1,
               abilities=[ab("enemy_plays", temp("self", 1, 0))],
               look="a stretchy black graphic tee with an original dice print, torn at one seam", arch="empower")
ch.level_items = level_items(("board_game_buddy", "Board Game Buddies", WHET), ("character_sheet", "Character "
                                                                                                    "Sheets", INSIGHT),
                             ("convention_cosplayer", "Convention Cosplayers", VEST), ("rage_quit", "Rage Quits", THRIFT),
                             ("loyal_best_mate", "Loyal Best Mates", PULSE))
ch.story = [("Game Night", "Game night is ruined: something from {adventure} stole the dice. Tamlin will politely ask "
                           "for them back.",
             "He asked politely twice. The third time, Grimlin asked. They got the dice back."),
            ("Helping Hand", "Tamlin offered to help everyone in {adventure} at once. He may have offered too much.",
             "He helped everyone, snapped twice and apologised to a lamp post. A good day, all things considered."),
            ("The Limit", "Something in {adventure} keeps pushing Tamlin's buttons, on purpose.",
             "It found the last button. It will not be pushing any more buttons."),
            ("At Peace", "Tamlin wants to stop being afraid of the angry half of himself. The answer is in {adventure}.",
             "He stopped fighting it and sat down with it instead. Both halves came home together.")]
ch.look = ("a kind nerdy young man with short ash-brown hair, a black graphic tee with an original dice print and "
           "jeans, a sheepish grin", "a cosy bedroom crammed with comics and board games, rain on the window")
ch.final_look = "a calm young man sitting beside a small friendly red rage spirit, both smiling"
ch.star_motif = "a twenty-sided die split half blue and half red"
ch.relic_look = "a worn cloth dice bag spilling bright dice, one die glowing red"

# =====================================================================================================================
# 3. Tad and Evander Hearthwell: Tad builds Gizmos, Evander paints Designs on them; at level 2 they merge.
# =====================================================================================================================
ROCKET, TANK, BOT = X + "bottle_rocket", X + "cardboard_tank", X + "windup_bot"
BUILD = [op("choose_random", options=[[summon(ROCKET)], [summon(TANK)], [summon(BOT)]]), ctr("gizmos")]


def design(t="event_unit"):
    """Paint a random Design on the target (a card-item-like look in words: stats + a keyword)."""
    return [op("choose_random", options=[
        [perm(t, 2, 0), grant(t, "quick_attack")],
        [perm(t, 0, 3), grant(t, "tough")],
        [perm(t, 1, 1), grant(t, "spellshield")],
        [perm(t, 1, 0), grant(t, "scout")],
        [perm(t, 1, 1), grant(t, "fury")],
    ]), ctr("designs")]


PAINT = ab("ally_summoned", *design(), cond=sub_is("gizmo"))
# Tad, level 2: Evander joins him every time (2026-12-10 buff: he used to join only if already on the board, 1% of battles).
FUSE = op("fuse", host=[X + "tad_2"], partner=X + "evander")
JOIN = [FUSE, when(summon(X + "evander"), cond("champion_on_board", card=X + "tad_2")), FUSE]
ch = B.champion("tad", "Tad Hearthwell", "The Workshop Brothers", FO, "a garage workshop full of spare parts",
                "Tad is the younger brother and he builds things: rockets out of bottles, tanks out of boxes, robots "
                "out of anything with a spring in it. His big brother Evander paints them so they look amazing. "
                "Together, one weekend, they built something nobody in the street will ever forget.",
                "midrange", ["swarm", "growth"], "intermediate", ["swarm", "empower"], "household", "gear")
ch.short = "Tad"
B.form("tad", "Tad Hearthwell", 2, 2, 3, [],
       "When summoned and Round Start: Build a random Gizmo. Level up: You've built 4 Gizmos.",
       [ab("on_summon", *BUILD), rs(*BUILD)],
       "a young fair-haired boy inventor drawn in storybook style, big goggles on his head, a spanner in his hand, "
       "a little cardboard robot at his feet",
       level_up=lu("gizmos", 4, "tad_2"))
B.form("tad_2", "Tad, Chief Engineer", 2, 3, 4, [],
       "When I arrive (summoned or levelled up) and Round Start: Build 2 random Gizmos. Then Evander joins me "
       "(summoned if he's not here). Level up: Evander joins me.",
       [ab("on_summon", *BUILD, *BUILD, *JOIN), rs(*BUILD, *BUILD, *JOIN),
        ab("champion_levels_up", *BUILD, *BUILD, *JOIN, cond=cond("event_card_is", card=X + "tad_2"))],
       "the young fair-haired boy inventor in storybook style on a stepladder, goggles down, welding sparks flying, a "
       "row of homemade robots waiting",
       level_up=lu("fused", 1, "megabuild"))
B.form("megabuild", "The Hearthwell Megabuild", 2, 6, 6, ["overwhelm"],
       "Round Start: Build 2 random Gizmos. When you summon a Gizmo, paint a random Design on it and grant your "
       "Gizmos +1|+1.",
       [rs(*BUILD, *BUILD),
        ab("ally_summoned", *design(), perm("all_allies", 1, 1, with_subtype="gizmo"), cond=sub_is("gizmo"))],
       "a huge homemade mecha of cardboard, scrap metal and duct tape covered in bright hand-painted designs, two "
       "boys waving from its cockpit, storybook style")
B.unit("evander", "Evander Hearthwell", 3, 3, 3, [],
       "When you summon a Gizmo, paint a random Design on it. When Tad levels up, I grow into Evander, Art Director.",
       [PAINT, ab("champion_levels_up", op("transform", target="self", card=X + "evander_2", keep=True))], "epic",
       "an older fair-haired boy artist drawn in storybook style, paint-smeared sleeves, a sketchbook under his arm "
       "and a brush behind his ear", subtypes=HOUSE)
B.unit("evander_2", "Evander, Art Director", 3, 4, 4, [],
       "When you summon a Gizmo, paint 2 random Designs on it.", [ab("ally_summoned", *design(), *design(),
                                                                     cond=sub_is("gizmo"))], "epic",
       "the older fair-haired boy artist in storybook style painting a giant mural on a garage door, colours "
       "swirling off his brush", subtypes=HOUSE, token=True)
B.unit("bottle_rocket", "Bottle Rocket", 1, 3, 1, ["quick_attack"], "", [], "common",
       "a homemade rocket built from a fizzy drink bottle with cardboard fins", subtypes=GIZMO, token=True)
B.unit("cardboard_tank", "Cardboard Tank", 2, 2, 4, ["tough"], "", [], "common",
       "a cardboard box tank with bottle-cap wheels and a kitchen-roll cannon", subtypes=GIZMO, token=True)
B.unit("windup_bot", "Wind-Up Bot", 1, 1, 2, [], "Round End: Grant me +1|+1.", [re_(perm("self", 1, 1))], "common",
       "a tin wind-up robot with a big key in its back", subtypes=GIZMO, token=True)
B.spell("spare_parts_box", "Spare Parts Box", 1, "burst", "Build a random Gizmo.", BUILD, "common",
        "a shoebox overflowing with springs, bottle caps and wires")
B.spell("sketchbook", "Sketchbook", 2, "burst", "Paint 2 random Designs on an ally.",
        design("chosen") + design("chosen"), "common", "an open sketchbook full of robot designs in felt-tip pen",
        target="ally_unit")
B.spell("duct_tape", "Duct Tape", 1, "burst", "Grant an ally +1|+2 and Tough.",
        [perm("chosen", 1, 2), grant("chosen", "tough")], "common",
        "a roll of silver duct tape wrapped round a wobbly cardboard robot arm", target="ally_unit")
B.landmark("garage_workshop", "Garage Workshop", 3, "When you summon a Gizmo, grant it +1|+1.",
           [ab("ally_summoned", perm("event_unit", 1, 1), cond=sub_is("gizmo"))], "rare",
           "a cluttered garage workshop with a workbench, a desk lamp and half-built robots")
B.spell("remote_control", "Remote Control", 2, "fast", "Grant your Gizmos +2|+1 this round.",
        [temp("all_allies", 2, 1, with_subtype="gizmo")], "common",
        "a battered handheld remote control with a long antenna, sparks at its tip")
B.unit("science_fair_kid", "Science Fair Kid", 2, 2, 3, [], "When summoned: Build a random Gizmo.",
       [ab("on_summon", *BUILD)], "common", "a kid proudly standing beside a science fair volcano", subtypes=KIN)
B.champion_spell("weekend_project", "Weekend Project", 4, "slow", "Build 2 random Gizmos. Grant your Gizmos +1|+1.",
                 BUILD + BUILD + [perm("all_allies", 1, 1, with_subtype="gizmo")],
                 "two boys in a garage on a sunny weekend surrounded by homemade machines, one painting, one building")
# support (8)
B.unit("scrap_collector", "Scrap Collector", 1, 1, 2, [], "When summoned: Build a random Gizmo.",
       [ab("on_summon", *BUILD)], "common", "a kid pulling a wagon full of scrap metal down the street",
       subtypes=KIN, support=True)
B.spell("glue_gun", "Glue Gun", 1, "burst", "Grant your Gizmos +0|+2.", [perm("all_allies", 0, 2, with_subtype="gizmo")],
        "common", "a hot glue gun dripping a string of glue onto a cardboard robot", support=True)
B.unit("model_maker", "Model Maker", 3, 3, 3, [], "When you summon a Gizmo, grant it +1|+0.",
       [ab("ally_summoned", perm("event_unit", 1, 0), cond=sub_is("gizmo"))], "common",
       "a teenager painting a tiny model robot under a magnifying lamp", subtypes=KIN, support=True)
B.spell("instruction_manual", "Instruction Manual", 2, "burst", "Draw 1. Build a random Gizmo.",
        [draw(1)] + BUILD, "common", "a crumpled instruction manual with crossed-out steps and doodles", support=True)
B.unit("tin_robot", "Tin Robot", 3, 3, 4, [], "Round End: Grant your Gizmos +1|+0.",
       [re_(perm("all_allies", 1, 0, with_subtype="gizmo"))], "common",
       "a clanking tin robot with a light-bulb head", subtypes=GIZMO, support=True)
B.spell("paint_splatter", "Paint Splatter", 2, "fast", "Paint a random Design on an ally. Deal 1 to all enemies.",
        design("chosen") + [dmg("all_enemies", 1)], "common", "a burst of bright paint splattering across a wall",
        target="ally_unit", support=True)
B.unit("big_brother_helper", "Big Kid Helper", 4, 4, 5, [], "When summoned: Build 2 random Gizmos.",
       [ab("on_summon", *BUILD, *BUILD)], "rare", "a tall teenager carrying a box of tools and two small robots",
       subtypes=KIN, support=True)
B.spell("prototype", "Prototype", 3, "slow", "Build a random Gizmo and paint 2 random Designs on your Gizmos.",
        BUILD + design("all_allies") + design("all_allies"), "rare",
        "a half-finished robot on a workbench with a big PROTOTYPE label", support=True)
for c in B.cards:   # the Designs on "all_allies" should only reach Gizmos
    if c["id"] == X + "prototype":
        for e in c["effects"]:
            for opt in e.get("options", []):
                for x in opt:
                    if x.get("op") != "summon":   # BUILD's summons are shared dicts: never touch them
                        x["with_subtype"] = "gizmo"
ch.deck = {X + "tad": 2, X + "weekend_project": 2, X + "evander": 2, X + "spare_parts_box": 2, X + "sketchbook": 2,
           X + "duct_tape": 2, X + "science_fair_kid": 2, X + "remote_control": 2, X + "scrap_collector": 2,
           X + "glue_gun": 2}
ch.reward_cards = [X + "garage_workshop", X + "big_brother_helper", X + "prototype"]
ch.stars = {
    1: S("Blueprints", "Game Start: Add 1 Gizmo toward my level-up. Round End: Grant your Gizmos +0|+1.",
         gs(ctr("gizmos")), re_(perm("all_allies", 0, 1, with_subtype="gizmo"))),
    2: S("Pocket Money", "Game Start: Gain 1 mana gem and create a Spare Parts Box in hand.",
         gs(gem(), create(X + "spare_parts_box"))),
    3: S("Brothers' Paint Pots", "When you summon a Gizmo, paint a random Design on it.",
         ab("ally_summoned", *design(), cond=sub_is("gizmo"))),
    4: S("Never Throw Anything Away", "When a Gizmo dies, build a random Gizmo.",
         ab("ally_dies", *BUILD, cond=sub_is("gizmo"))),
    5: S("Show and Tell", "Round Start: Grant your allies +1|+0 for each Gizmo you have, up to 3, this round.",
         rs(temp("all_allies", {"min": [{"subtype_count": "gizmo"}, 3]}, 0))),
    6: S("Built to Last", "Your Gizmos have Overwhelm. Round End: Grant your Gizmos +1|+1.",
         rs(grant("all_allies", "overwhelm", with_subtype="gizmo")),
         re_(perm("all_allies", 1, 1, with_subtype="gizmo"))),
}
ch.sig = ("Lucky Goggles", 2, 1, ["quick_attack", "fury"])
ch.relic = ("Brothers' Toolbox", "Game Start: Build a random Gizmo. When you summon a Gizmo, grant it +0|+1.",
            [gs(*BUILD), ab("ally_summoned", perm("event_unit", 0, 1), cond=sub_is("gizmo"))])
ch.mark3 = ("Mark of the Workshop", "Measure once. Tape twice.",
            "When you've built 3 Gizmos this game, draw 2 (once a game).",
            [ab("ally_summoned", draw(2), cond=[sub_is("gizmo"), cmp(C("gizmos"), ">=", 3)], per_game=1)])
ch.mark6 = ("Mark of the Megabuild", "Two brothers, one very big robot.",
            "When a Gizmo attacks, grant it +1|+1.",
            [ab("ally_attacks", perm("event_unit", 1, 1), cond=sub_is("gizmo"))])
ch.item = dict(slug="felt_tip_pens", name="Felt-Tip Pens", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Build a random Gizmo.", power=1, health=1,
               abilities=[ab("on_summon", *BUILD)],
               look="a bundle of bright felt-tip pens held together with an elastic band", arch="swarm")
ch.level_items = level_items(("science_fair_kid", "Science Fair Kids", WHET), ("spare_parts_box", "Spare Parts Boxes",
                                                                               INSIGHT),
                             ("evander", "Evanders", VEST), ("sketchbook", "Sketchbooks", THRIFT),
                             ("scrap_collector", "Scrap Collectors", PULSE))
ch.story = [("Science Fair", "The science fair is tomorrow and the best spare parts are in {adventure}.",
             "They came back with a wagon full of parts and a robot that may have followed them home."),
            ("Paint Job", "Evander wants to paint a mural, but the only wall big enough is in {adventure}.",
             "The mural was huge. The monsters who saw it all agreed it was very good."),
            ("Runaway Robot", "One of Tad's Gizmos wandered off into {adventure}. It was the one with the rocket.",
             "They found it, fixed it and gave it racing stripes. It hasn't run away since."),
            ("The Megabuild", "The brothers have a plan for something enormous. All the parts are in {adventure}.",
             "Nobody believed two boys could build it. Everyone in the street believes it now.")]
ch.look = ("two fair-haired brothers drawn as storybook young inventors: the younger with goggles and a spanner, the "
           "older with paint-smeared sleeves and a sketchbook", "a cluttered garage workshop at night under a desk lamp")
ch.final_look = "a huge homemade cardboard-and-scrap mecha covered in bright hand-painted designs, two boys waving"
ch.star_motif = "a spanner crossed with a paintbrush over a cog"
ch.relic_look = "a dented red metal toolbox covered in stickers and paint splatters"

# =====================================================================================================================
# 4. Jalena Goldcrest: Insisted. Her point lands sooner or later; she loves Luxuries and Holidays.
# =====================================================================================================================
POINT = lambda n, k=1: [dmg("strongest_enemy", n), stacks("strongest_enemy", INSIST, k)]
# 2026-12-10 buff: her point lands on the enemy Nexus too.
LANDED = ab("enemy_dies", ctr("insists"), dmg("enemy_nexus", 2), cond=cond("event_unit_has_stacks", keyword=INSIST, value=1))
ch = B.champion("jalena", "Jalena Goldcrest", "The Unshakeable", FO, "a tidy flat full of shopping bags",
                "Jalena never takes no for an answer. She makes her point, and if you don't listen, she makes it "
                "again, and again, until you do. She also has very expensive taste, and she has earned every bit of "
                "it, thank you very much.",
                "control", ["removal", "equipment"], "intermediate", ["removal", "equipment"], "household", "crown")
B.form("jalena", "Jalena Goldcrest", 3, 5, 6, [],
       "When summoned and Round Start: Deal 2 to the strongest enemy and give it 1 Insisted. When an Insisted enemy "
       "dies, deal 2 to the enemy Nexus. Level up: 2 Insisted enemies died.",
       [ab("on_summon", *POINT(2), cond=HAS_ENEMY), rs(*POINT(2), cond=HAS_ENEMY), LANDED],
       "a determined young woman with long black hair with a plum sheen, a black cardigan, gold jewellery and a "
       "designer handbag, one finger raised to make her point",
       level_up=lu("insists", 2, "jalena_2"))
B.form("jalena_2", "Jalena, Unshakeable", 3, 7, 8, [],
       "When summoned and Round Start: Deal 3 to the strongest enemy and give it 1 Insisted. Your Luxuries cost 1 "
       "less. When an Insisted enemy dies, deal 2 to the enemy Nexus. Level up: 4 Insisted enemies died.",
       [ab("on_summon", *POINT(3), cond=HAS_ENEMY), rs(*POINT(3), cond=HAS_ENEMY),
        rs(op("reduce_cost", cards="hand_subtype:luxury", amount=1)), LANDED],
       "the determined young woman with plum-black hair striding through a rainy street, gold jewellery glinting, "
       "an umbrella like a sceptre, nobody standing in her way",
       level_up=lu("insists", 4, "jalena_3"))
B.form("jalena_3", "Jalena, First Class", 3, 8, 8, ["spellshield", "overwhelm"],
       "Round Start: Give every enemy 1 Insisted and deal 3 to the strongest. Your Luxuries cost 1 less. When an "
       "Insisted enemy dies, grant me +1|+1 and deal 2 to the enemy Nexus.",
       [rs(stacks("all_enemies", INSIST, 1), dmg("strongest_enemy", 3), cond=HAS_ENEMY),
        rs(op("reduce_cost", cards="hand_subtype:luxury", amount=1)),
        ab("enemy_dies", perm("self", 1, 1), ctr("insists"), dmg("enemy_nexus", 2),
           cond=cond("event_unit_has_stacks", keyword=INSIST, value=1))],
       "the young woman with plum-black hair relaxing in a first-class seat above the clouds, gold everywhere, a glass "
       "of something sparkling, utterly unbothered")
B.equipment("designer_handbag", "Designer Handbag", 3, 3, 2, [],
            "When equipped: Give the strongest enemy 2 Insisted.",
            [ab("on_equip", stacks("strongest_enemy", INSIST, 2), cond=HAS_ENEMY)], "rare",
            "a gleaming black designer handbag with a gold clasp, on a velvet stand", subtypes=LUX)
B.equipment("silk_scarf", "Silk Scarf", 1, 1, 1, ["spellshield"], "", [], "common",
            "a flowing plum silk scarf with a gold pattern", subtypes=LUX)
B.equipment("statement_heels", "Statement Heels", 2, 2, 1, ["quick_attack"], "", [], "common",
            "a pair of glittering gold statement heels on a marble floor", subtypes=LUX)
B.equipment("diamond_earrings", "Diamond Earrings", 2, 1, 2, [], "When equipped: Draw 1.",
            [ab("on_equip", draw(1))], "common", "a pair of sparkling diamond drop earrings in a velvet box",
            subtypes=LUX)
B.landmark("holiday", "Holiday", 3, "Countdown 2: Heal your allies 5 and grant them +2|+2.",
           [ab("on_countdown", heal("all_allies", 5), perm("all_allies", 2, 2))], "rare",
           "a sunny beach resort with a sun lounger, a cocktail and a pile of designer luggage", countdown=2)
B.spell("make_a_point", "Make a Point", 2, "fast", "Deal 2 to an enemy and give it 2 Insisted.",
        [dmg("chosen", 2), stacks("chosen", INSIST, 2)], "common",
        "a manicured finger pointing firmly, a ripple of force in the air", target="enemy_unit")
B.unit("personal_shopper", "Personal Shopper", 2, 3, 3, [], "When summoned: Your Luxuries in hand cost 1 less.",
       [ab("on_summon", op("reduce_cost", cards="hand_subtype:luxury", amount=1))], "common",
       "a personal shopper carrying a stack of glossy shopping bags", subtypes=KIN)
B.champion_spell("final_word", "Final Word", 3, "fast", "Stun an enemy and give it 2 Insisted. Draw 1.",
                 [stun("chosen"), stacks("chosen", INSIST, 2), draw(1)],
                 "a determined woman with plum-black hair having the last word, a gold ring of force freezing a "
                 "monster mid-step", target="enemy_unit")
# support (8)
B.unit("stubborn_neighbour", "Stubborn Neighbour", 2, 3, 3, [],
       "When summoned: Give the strongest enemy 1 Insisted.",
       [ab("on_summon", stacks("strongest_enemy", INSIST, 1), cond=HAS_ENEMY)], "common",
       "a stubborn neighbour with arms folded at a garden fence", subtypes=KIN, support=True)
B.spell("strongly_worded_letter", "Strongly Worded Letter", 1, "burst", "Give an enemy 2 Insisted. Draw 1.",
        [stacks("chosen", INSIST, 2), draw(1)], "common", "a crisp letter with underlined words and a gold wax seal",
        target="enemy_unit", support=True)
B.equipment("gold_watch", "Gold Watch", 2, 1, 1, [], "When equipped: Gain 2 spell mana.",
            [ab("on_equip", op("gain_spell_mana", amount=2))], "common",
            "a heavy gold wristwatch with a diamond-ringed face", subtypes=LUX, support=True)
B.unit("concierge", "Concierge", 3, 3, 4, [], "When summoned: Draw a Luxury.",
       [ab("on_summon", op("draw", amount=1, subtype="luxury"))], "common",
       "a hotel concierge in a gold-trimmed uniform with a silver bell", subtypes=KIN, support=True)
B.spell("speak_to_the_manager", "Speak to the Manager", 3, "fast",
        "Deal 3 to an enemy. If it survives, give it 2 Insisted.",
        [dmg("chosen", 3), stacks("chosen", INSIST, 2)], "common",
        "a firm woman at a service desk, a startled monster manager behind it", target="enemy_unit", support=True)
B.unit("travel_agent", "Travel Agent", 2, 2, 3, [],
       "When summoned: Give the strongest enemy 1 Insisted. Advance your landmarks' Countdowns by 1.",
       [ab("on_summon", stacks("strongest_enemy", INSIST, 1), cond=HAS_ENEMY),
        ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=1))], "common",
       "a travel agent spinning a globe with brochures fanned out", subtypes=KIN, support=True)
B.unit("lady_who_lunches", "Lady Who Lunches", 4, 4, 5, [], "When summoned: Grant your equipped allies +1|+1.",
       [ab("on_summon", perm("all_equipped_allies", 1, 1))], "rare",
       "an elegant woman at a garden café table with shopping bags and sunglasses", subtypes=KIN, support=True)
B.equipment("pearl_necklace", "Pearl Necklace", 3, 2, 3, [], "When equipped: Heal your allies 2.",
            [ab("on_equip", heal("all_allies", 2))], "rare", "a long string of glowing pearls on a velvet bust",
            subtypes=LUX, support=True)
ch.deck = {X + "jalena": 2, X + "final_word": 2, X + "make_a_point": 2, X + "designer_handbag": 2,
           X + "lady_who_lunches": 2, X + "concierge": 2, X + "personal_shopper": 2, X + "diamond_earrings": 2,
           X + "stubborn_neighbour": 2, X + "strongly_worded_letter": 2}
ch.reward_cards = [X + "holiday", X + "speak_to_the_manager", X + "pearl_necklace", X + "statement_heels", X + "silk_scarf"]
ch.stars = {
    1: S("Second Opinion", "Game Start: Add 1 Insist toward my level-up. When you equip an ally, give the strongest "
                           "enemy 1 Insisted.",
         gs(ctr("insists")), ab("ally_equipped", stacks("strongest_enemy", INSIST, 1), cond=HAS_ENEMY)),
    2: S("Store Card", "Game Start: Gain 1 mana gem and create a Silk Scarf in hand.",
         gs(gem(), create(X + "silk_scarf"))),
    3: S("Point Proven", "When an Insisted enemy dies, draw 1 and grant your champions +1|+1.",
         ab("enemy_dies", draw(1), perm("ally_champions", 1, 1),
            cond=cond("event_unit_has_stacks", keyword=INSIST, value=1))),
    4: S("Not Taking No", "Round Start: Give every enemy 1 Insisted.",
         rs(stacks("all_enemies", INSIST, 1), cond=HAS_ENEMY)),
    5: S("Treat Yourself", "When you equip an ally, grant it +1|+1 and your other allies +1|+0.",
         ab("ally_equipped", perm("event_unit", 1, 1), perm("other_allies", 1, 0))),
    6: S("The Last Word", "Insisted enemies have Vulnerable. When an Insisted enemy dies, Rally.",
         rs(grant("all_enemies", "vulnerable", "round", with_keyword=INSIST)),
         ab("enemy_dies", rally(), cond=cond("event_unit_has_stacks", keyword=INSIST, value=1))),
}
ch.sig = ("Gold Signet Ring", 2, 2, ["spellshield", "tough"])
ch.relic = ("Platinum Loyalty Card", "When you play a Luxury, give the strongest enemy 1 Insisted and draw 1 "
                                     "(once a round).",
            [ab("card_played", stacks("strongest_enemy", INSIST, 1), draw(1), cond=[sub_is("luxury"), HAS_ENEMY],
                per_round=1)])
ch.mark3 = ("Mark of the Unshakeable", "She said it once. She'll say it again.",
            "Round End: Deal 1 to every Insisted enemy.",
            [re_(dmg("all_enemies", 1, with_keyword=INSIST))])
ch.mark6 = ("Mark of First Class", "Only the best. Always.",
            "When you equip your champion, grant it Barrier this round and +1|+1.",
            [ab("ally_equipped", grant("event_unit", "barrier", "round"), perm("event_unit", 1, 1),
                cond=cond("event_unit_is_champion"))])
ch.item = dict(slug="gold_bangle", name="Gold Bangle", rarity="rare", slots=["unit"],
               text="+1|+1. When summoned: Deal 1 to the strongest enemy and make it Insisted 2.", power=1, health=1,
               abilities=[ab("on_summon", dmg("strongest_enemy", 1), stacks("strongest_enemy", INSIST, 2), cond=HAS_ENEMY)],
               look="a heavy gold bangle with a plum stone, glinting", arch="removal")
ch.level_items = level_items(("personal_shopper", "Personal Shoppers", WHET), ("make_a_point", "Make a Points",
                                                                               INSIGHT),
                             ("stubborn_neighbour", "Stubborn Neighbours", VEST), ("designer_handbag",
                                                                                   "Designer Handbags", THRIFT),
                             ("lady_who_lunches", "Ladies Who Lunch", PULSE))
ch.story = [("Refund", "A shop in {adventure} won't give Jalena her refund. That was a mistake.",
             "She got the refund, a voucher and a written apology from the shop's resident monster."),
            ("Holiday Plans", "Jalena has a holiday booked, and something in {adventure} is in the way of the airport.",
             "She made her flight. The thing in the way did not make it."),
            ("Never Wrong", "Everyone in {adventure} says Jalena is wrong. She has never been wrong.",
             "She was right, and she made sure everyone heard it twice."),
            ("First Class", "Only one seat is left in first class, and the ticket is somewhere in {adventure}.",
             "She found the ticket. The view from first class was every bit as good as she knew it would be.")]
ch.look = ("a determined young woman with long black hair with a plum sheen, a black cardigan, gold jewellery and a "
           "designer handbag", "a rainy modern high street with glowing shop windows")
ch.final_look = "a young woman with plum-black hair in a gold-lit first-class seat above the clouds"
ch.star_motif = "a gold ring around a pointing finger"
ch.relic_look = "a sleek platinum loyalty card with a gold crest"

# =====================================================================================================================
# General reward cards (reward_pool), two per champion.
# =====================================================================================================================
B.use("emberlyn")
B.unit("corgi_next_door", "Corgi Next Door", 2, 3, 2, [], "When summoned: Give me 1 Devoted.",
       [ab("on_summon", stacks("self", DEVOTED, 1))], "common", "a happy corgi peeking through a garden fence",
       subtypes=DOG, general=True)
B.spell("cup_of_tea", "Cup of Tea", 1, "burst", "Heal an ally 3 and grant it +1|+1.",
        [heal("chosen", 3), perm("chosen", 1, 1)], "common", "a steaming mug of tea on a windowsill in the rain",
        target="ally_unit", general=True)
B.use("tamlin")
B.unit("comic_collector", "Comic Collector", 3, 3, 3, [], "When the enemy plays a spell: Grant me +1|+1.",
       [ab("enemy_plays", perm("self", 1, 1), cond=cond("event_card_type", card_type="spell"))], "common",
       "a collector in a cardigan holding a comic in a plastic sleeve", subtypes=KIN, general=True)
B.spell("dice_roll", "Dice Roll", 2, "fast", "Deal 1 to 3 damage to an enemy, then 2 more.",
        [dmg("chosen", {"random": [1, 3]}), dmg("chosen", 2)], "common", "three bright dice tumbling across a table",
        target="enemy_unit", general=True)
B.use("tad")
B.unit("cardboard_knight", "Cardboard Knight", 2, 2, 3, ["tough"], "", [], "common",
       "a kid's cardboard box knight with a kitchen-foil sword", subtypes=GIZMO, general=True)
B.spell("weekend_tinkering", "Weekend Tinkering", 2, "burst", "Build a random Gizmo. Draw 1.", BUILD + [draw(1)],
        "common", "a workbench in morning light with a half-built robot and a mug of cocoa", general=True)
B.use("jalena")
B.equipment("costume_jewellery", "Costume Jewellery", 1, 1, 1, [], "When equipped: Grant the wielder +0|+1.",
            [ab("on_equip", perm("event_unit", 0, 1))], "common", "a tangle of sparkly costume jewellery on a dresser",
            subtypes=LUX, general=True)
B.spell("insist_politely", "Insist Politely", 2, "burst", "Deal 1 to an enemy and give it 2 Insisted. Draw 1.",
        [dmg("chosen", 1), stacks("chosen", INSIST, 2), draw(1)], "common", "a polite smile and a raised eyebrow across a counter",
        target="enemy_unit", general=True)

# Everyone in the region is Kin.
for c in B.cards:
    if c["type"] == "unit":
        subs = c.setdefault("subtypes", [])
        if "kin" not in subs:
            subs.insert(0, "kin")
