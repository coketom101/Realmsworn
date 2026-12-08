"""Annis Blackmere, the Drowned Mirror (Hollowfen, Expansion 1; Thomas 2026-12-08: a champion that copies enemy units,
makes them fight each other, and deck units that make twisted, stronger copies of enemy units).

Sow Discord (op discord): the strongest enemy strikes another random enemy, which strikes back if it lives: their free
attack on each other (Thomas: "the copied units fight each other as a free attack"). Distorted copies (op distort with
the item Distorted): the copied enemy card wears +2|+2 and a random keyword, and fights its original when summoned. Engine: tests/suites/annis_discord.gd.
Every piece of the kit lives in this block (see core.py)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, perm, temp, grant, draw, create, ctr)

B = Batch("expansion1", "annis")
X = "expansion1:"
HF = "Hollowfen"
DIST = X + "item_distorted"
FORMS = [X + "annis", X + "annis_2", X + "annis_3"]


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def discord(n=1, fighter=None):
    kw = {"amount": n} if n != 1 else {}
    if fighter:
        kw["fighter"] = fighter
    return op("discord", **kw)


def distort(of="strongest_enemy", onto="hand", n=1):
    kw = {"of": of, "item": DIST}
    if onto != "hand":
        kw["onto"] = onto
    if n != 1:
        kw["count"] = n
    return op("distort", **kw)


def on_board(*forms):
    return cond("any", conditions=[cond("champion_on_board", card=X + f) for f in forms])


HAS_ENEMY = cmp({"count": "enemies"}, ">=", 1)
TWISTS = ["overwhelm", "quick_attack", "tough", "challenger", "lifesteal", "regeneration", "fearsome"]


def twist(target):
    return op("choose_random", options=[[grant(target, k)] for k in TWISTS])


# ------------------------------------------------------------------------------------------- keywords
DISCORD_KW = B.keyword("discord", "Discord",
                       "Sow Discord: The strongest enemy makes a free attack on another random enemy, which strikes "
                       "back if it lives.",
                       glyph="two crooked shadows on black water striking at each other", look="runes", ai_value=0.6)
DISTORTED_KW = B.keyword("distorted", "Distorted",
                         "A Distorted copy is an enemy unit's card with +2|+2 and a random keyword (Overwhelm, Quick "
                         "Attack, Tough, Challenger, Lifesteal, Regeneration or Fearsome). When summoned, it fights "
                         "the enemy it was copied from, striking first. Once Annis has levelled, it also Sows "
                         "Discord.",
                         glyph="a warped reflection of a horned face rippling in a dark pool", look="runes",
                         ai_value=0.6)

# The item every Distorted copy wears (handed out by op distort only; weight 0 = never offered).
B.items.append({
    "id": DIST, "name": "Distorted", "rarity": "epic", "applies_to": ["unit", "champion"], "archetype": "engine",
    "weight": 0, "power": 2, "health": 2,
    "text": "+2|+2. When summoned: I get a random keyword and fight the enemy I was copied from.",
    "abilities": [ab("on_summon", twist("self"), grant("self", DISTORTED_KW), ctr("annis_distorted"),
                     op("duel", target="copied_enemy", fighter="self"),
                     when(discord(), on_board("annis_2", "annis_3")),
                     when(perm("self", 2, 2), on_board("annis_3")))],
})

# =====================================================================================================================
# Annis Blackmere, the Drowned Mirror (Hollowfen): Sow Discord, Distorted copies of enemy units.
# =====================================================================================================================
ch = B.champion("annis", "Annis Blackmere", "Drowned Mirror", HF, "the black pools under Sallowmoor",
                "Annis keeps a bowl of fen-water that shows people as they could be: crueller, stronger, a little "
                "wrong. She lets her enemies look into it. They never trust each other again.",
                "control", ["removal", "engine"], "intermediate", ["removal", "empower"], "witch", "mirror")
B.form("annis", "Annis Blackmere", 4, 3, 5, [DISCORD_KW, DISTORTED_KW],
       "When summoned: Create a Distorted copy of the strongest enemy in hand, then Sow Discord. "
       "Level up: You've played 3 Distorted cards.",
       [ab("on_summon", distort(), discord())],
       "a pale fen-witch in a drowned black gown holding a bowl of dark water that shows a twisted reflection",
       level_up={"counter": "annis_distorted", "at_least": 3, "into": X + "annis_2"})
B.form("annis_2", "Annis, the Crooked Reflection", 4, 4, 6, [DISCORD_KW, DISTORTED_KW],
       "When summoned: Create a Distorted copy of the strongest enemy in hand, then Sow Discord. Round Start: Sow "
       "Discord. Level up: Discord has killed 4 enemies.",
       [ab("on_summon", distort(), discord()), rs(discord())],
       "the fen-witch standing in a still black pool while her enemies' reflections claw at each other",
       level_up={"counter": "discord_kills", "at_least": 4, "into": X + "annis_3"})
B.form("annis_3", "Annis, Queen of the Black Mere", 4, 6, 8, [DISCORD_KW, DISTORTED_KW, "fearsome"],
       "When summoned: Create a Distorted copy of the strongest enemy in hand, then Sow Discord. Round Start: Sow "
       "Discord twice. Your Distorted cards get +2|+2 more.",
       [ab("on_summon", distort(), discord()), rs(discord(2))],
       "the fen-witch risen as a queen of the black mere, a crown of reeds, an army of twisted reflections behind her")

# own cards
B.unit("mere_changeling", "Mere Changeling", 3, 2, 2, [],
       "When summoned: I become a Distorted copy of the strongest enemy and fight it.",
       [ab("on_summon", distort(onto="self"), twist("self"), grant("self", DISTORTED_KW), ctr("annis_distorted"),
           op("duel", target="copied_enemy", fighter="self"), cond=HAS_ENEMY)], "rare",
       "a small grey shape rising from a bog pool, its face rippling into a copy of a monster", subtypes=["witch"])
B.unit("bog_mimic", "Bog Mimic", 2, 2, 2, [], "When summoned: Create a Distorted copy of the weakest enemy in hand.",
       [ab("on_summon", distort("weakest_enemy"))], "common",
       "a toad-like creature with a mirror-smooth back that shows someone else's face", subtypes=["beast"])
B.unit("whispering_hag", "Whispering Hag", 2, 2, 3, [], "When summoned: Sow Discord.",
       [ab("on_summon", discord())], "common",
       "an old hag whispering into the ear of an armoured soldier who glares at his comrade", subtypes=["witch"])
B.spell("black_water", "Black Water", 1, "burst", "Sow Discord.", [discord()], "common",
        "a cup of black fen-water spilled across a battlefield, soldiers turning on each other in its reflection")
B.spell("drowned_double", "Drowned Double", 2, "burst", "Create a Distorted copy of an enemy in hand.",
        [distort("chosen")], "common",
        "a dripping double of a knight climbing out of a fen pool", target="enemy_unit")
B.unit("twisted_shade", "Twisted Shade", 5, 3, 3, ["elusive"],
       "When summoned: Summon a Distorted copy of the strongest enemy.",
       [ab("on_summon", distort(onto="board"))], "epic",
       "a long-limbed shadow that wears the shape of an enemy warrior, wrong in every joint", subtypes=["wraith"])
B.spell("blood_feud", "Blood Feud", 5, "slow", "Every enemy makes a free attack on another random enemy.",
        [discord(fighter="all_enemies")], "epic",
        "an enemy war camp at night, every soldier fighting the one next to him under a green fen moon")
B.landmark("mirror_pool", "Mirror-Pool", 4,
           "Round Start: Create a Distorted copy of a random enemy in hand.",
           [rs(distort("random_enemy"), cond=HAS_ENEMY)], "rare",
           "a perfectly still black pool in the marsh, reflecting monsters that are not there")
B.spell("fen_rumour", "Fen Rumour", 3, "slow", "Sow Discord twice. Draw 1.", [discord(2), draw(1)], "rare",
        "a rumour passing from mouth to mouth along a line of tents, each face angrier than the last")
B.champion_spell("mirror_hex", "Mirror Hex", 3, "fast",
                 "Create a Distorted copy of the strongest enemy in hand. Sow Discord.",
                 [distort(), discord()],
                 "a fen-witch tracing a hex over a black pool as an enemy's warped twin rises from it")

# support cards (8)
B.unit("mire_gossip", "Mire Gossip", 1, 1, 2, [], "Last Breath: Sow Discord.",
       [ab("on_death", discord())], "common",
       "a gossiping marsh crone with a lantern and too many secrets", support=True, subtypes=["witch"])
B.unit("reed_mimic", "Reed Mimic", 3, 2, 3, [], "When summoned: Create a Distorted copy of a random enemy in hand.",
       [ab("on_summon", distort("random_enemy"))], "common",
       "a figure woven from reeds that copies the stance of whoever looks at it", support=True)
B.spell("spite_charm", "Spite Charm", 1, "burst", "Grant an ally +2|+2 and a random keyword.",
        [perm("chosen", 2, 2), twist("chosen")], "common",
        "a twisted charm of bone and black glass hung around a warrior's neck", target="ally_unit", support=True)
B.spell("bitter_feud", "Bitter Feud", 2, "fast", "Sow Discord. Draw 1.", [discord(), draw(1)], "common",
        "two enemy captains shouting at each other while a witch smiles from the reeds", support=True)
B.unit("drowned_sister", "Drowned Sister", 4, 3, 5, [],
       "When summoned: Create a Distorted copy of the strongest enemy in hand.",
       [ab("on_summon", distort())], "rare",
       "a drowned witch with weed in her hair, holding up a dripping hand mirror", support=True, subtypes=["witch"])
B.landmark("mere_cauldron", "Mere Cauldron", 3, "Round Start: Sow Discord.", [rs(discord())], "rare",
           "an iron cauldron bubbling with black fen-water in a ring of reeds", support=True)
B.unit("crooked_reflection", "Crooked Reflection", 5, 4, 4, ["elusive"],
       "When summoned: Summon a Distorted copy of the weakest enemy.",
       [ab("on_summon", distort("weakest_enemy", onto="board"))], "epic",
       "a reflection stepping out of a puddle, the wrong way round and grinning", support=True, subtypes=["wraith"])
B.spell("whisper_campaign", "Whisper Campaign", 3, "slow", "Sow Discord 3 times.", [discord(3)], "epic",
        "a fog full of whispering mouths rolling over an enemy army", support=True)

ch.deck = {X + "annis": 2, X + "mirror_hex": 2, X + "mere_changeling": 2, X + "bog_mimic": 2,
           X + "whispering_hag": 2, X + "black_water": 2, X + "drowned_double": 2, X + "fen_rumour": 2,
           X + "mire_gossip": 2, X + "spite_charm": 2}
ch.reward_cards = [X + "twisted_shade", X + "blood_feud", X + "mirror_pool"]

ch.stars = {
    1: S("Black Water Gaze", "Game Start: Create a Mirror Hex in hand and count 1 Distorted card toward Annis's "
         "level-up.", gs(create(X + "mirror_hex"), ctr("annis_distorted", 1))),
    2: S("Fen Hearth", "Game Start: Gain 1 mana gem and create a Black Water in hand.",
         gs(gem(), create(X + "black_water"))),
    3: S("Spoils of Spite", "When Discord kills an enemy: Create a Distorted copy of it in hand.",
         ab("discord_kill", distort("event_card"))),
    4: S("Mirror Law", "Game Start: In your Discord, the striking enemy strikes twice before the other strikes back.",
         gs(ctr("discord_double", 1))),
    5: S("Crooked Court", "When you summon a Distorted ally: Grant all allies +1|+1 Everywhere.",
         ab("ally_summoned", perm("all_allies", 1, 1, everywhere=True),
            cond=cond("event_unit_has_keyword", keyword=DISTORTED_KW))),
    6: S("The Drowned Court", "Round Start: Every enemy makes a free attack on another random enemy.",
         rs(discord(fighter="all_enemies"))),
}
ch.alone3 = True
ch.sig = ("Bog-Glass Locket", 1, 2, ["fearsome"])
ch.sig_text = "+1|+2 and Fearsome. When I attack: Sow Discord."
ch.sig_abilities = [ab("on_attack", discord())]
ch.relic = ("Scrying Bowl", "Round Start: If you have 3 or fewer cards in hand, create a Distorted copy of the "
            "strongest enemy in hand.",
            [rs(distort(), cond=[HAS_ENEMY, cmp({"count": "hand"}, "<=", 3)])])
ch.mark3 = ("Mark of the Drowned Mirror", "She shows you who you could be. You will not like it.",
            "When Discord kills an enemy: Grant your champions +2|+0.",
            [ab("discord_kill", perm("ally_champions", 2, 0))])
ch.mark6 = ("Mark of the Black Mere", "The water remembers every face it has ever shown.",
            "Round End: Create a Distorted copy of the weakest enemy in hand.",
            [re_(distort("weakest_enemy"), cond=HAS_ENEMY)])
ch.item = dict(slug="mere_water_vial", name="Mere-Water Vial", rarity="rare", slots=["unit"],
               text="When summoned: Sow Discord.", look="a small stoppered vial of black fen-water with a face in it",
               arch="removal", abilities=[ab("on_summon", discord())])
ch.level_items = [(X + "bog_mimic", "base:item_padded_vest", "Your Bog Mimics start with Padded Vest (+0|+3)"),
                  (X + "black_water", "base:item_insight_rune", "Your Black Waters start with Insight Rune"),
                  (X + "whispering_hag", "base:item_whetstone", "Your Whispering Hags start with Whetstone (+2|+0)"),
                  (X + "drowned_double", "base:item_thrift_rune", "Your Drowned Doubles start with Thrift Rune (cost 1 less)"),
                  (X + "mere_changeling", "base:item_padded_vest", "Your Mere Changelings start with Padded Vest (+0|+3)")]
ch.story = [("The Two Captains", "Two captains in {adventure} have sworn to fight side by side.",
             "Annis showed each of them his reflection. They fought each other instead, and the road opened."),
            ("The Copied Beast", "A monster in {adventure} has eaten three villages.",
             "Annis made it a twin, twice as hungry. The twins ate each other."),
            ("The Bowl of the Mere", "Somebody has stolen Annis's scrying bowl and taken it to {adventure}.",
             "The thief looked into it once. He brought it back himself, shaking."),
            ("The Drowned Court", "An army is marching through {adventure} toward the fen.",
             "Annis let the fog speak to them all night. By morning there was no army, only a lot of quarrels.")]
ch.look = ("a pale fen-witch in a drowned black gown and reed crown, holding a bowl of dark water that shows a "
           "twisted reflection",
           "a misty drowned marsh at dusk with still black pools and dead trees")
ch.final_look = ("the fen-witch risen as a queen of the black mere, a crown of reeds, an army of twisted "
                 "reflections behind her")
ch.star_motif = "a bowl of black water with a crooked reflected face"
ch.relic_look = "a shallow stone scrying bowl full of black water, a warped face looking up out of it"

# general reward cards (any champion)
B.unit("envious_wisp", "Envious Wisp", 2, 2, 2, [], "When summoned: Sow Discord.", [ab("on_summon", discord())],
       "common", "a green marsh wisp flitting between two enemy soldiers", general=True)
B.spell("murky_reflection", "Murky Reflection", 2, "burst", "Create a Distorted copy of an enemy in hand.",
        [distort("chosen")], "rare", "a murky puddle showing a stronger, stranger version of a passing enemy",
        target="enemy_unit", general=True)
