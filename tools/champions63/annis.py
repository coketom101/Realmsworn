"""Annis Blackmere, the Drowned Mirror (Hollowfen, Expansion 1; Thomas 2026-12-08: a champion that copies enemy units,
makes them fight each other, and deck units that make twisted, stronger copies of enemy units).

Thomas (2026-12-08 rework): no enemies fighting each other. Distorted copies (op distort with the item Distorted: the
enemy card wears +2|+2 and a random keyword) land on your board or turn one of your followers into the copy, and each
copy attacks its original when it comes into play (duel, target copied_enemy). Annis also copies every enemy that
attacks (trigger enemy_attacks). Engine: tests/suites/annis_discord.gd.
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


def distort(of="strongest_enemy", onto="board", n=1, into=None):
    """Thomas (2026-12-08): copies land on the board, or one of your units becomes the copy; never in hand."""
    # champions are never copied (engine), so aim at followers and never whiff on a champion
    of = {"strongest_enemy": "strongest_enemy_follower", "weakest_enemy": "weakest_enemy_follower",
          "random_enemy": "random_enemy_follower"}.get(of, of)
    kw = {"of": of, "item": DIST}
    if onto != "hand":
        kw["onto"] = onto
    if onto == "board":
        kw["ephemeral"] = True   # Thomas (09:33): summoned copies strike and fade; turned followers stay
    if into:
        kw["into"] = into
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
DISTORTED_KW = B.keyword("distorted", "Distorted",
                         "A Distorted copy is an enemy unit's card with +2|+2 and a random keyword (Overwhelm, Quick "
                         "Attack, Tough, Challenger, Lifesteal, Regeneration or Fearsome). When it comes into play, it "
                         "attacks the enemy it was copied from, striking first. Summoned copies are Ephemeral and fade after they strike; a "
                         "unit that turns into a copy stays. Only followers are copied, and copies never copy.",
                         glyph="a warped reflection of a horned face rippling in a dark pool", look="runes",
                         ai_value=0.6)
DISTORTED_ALLIES = "all_allies"


def to_distorted(eff):
    eff["with_keyword"] = DISTORTED_KW
    return eff


FIGHT = op("duel", target="copied_enemy", fighter="self")
FADES = cond("event_unit_has_keyword", keyword="ephemeral")   # a summoned copy: it fades after its attack
# The item every Distorted copy wears (handed out by op distort only; weight 0 = never offered). A unit that becomes a
# copy (distort onto self/unit) runs its When summoned effects too, so every copy gets its keyword and its fight.
B.items.append({
    "id": DIST, "name": "Distorted", "rarity": "epic", "applies_to": ["unit", "champion"], "archetype": "engine",
    "weight": 0, "power": 2, "health": 2,
    "text": "+2|+2. When summoned: Get a random keyword, attack my original. If Ephemeral, fade: strongest other ally gets +2|+2.",
    "abilities": [ab("on_summon", twist("self"), grant("self", DISTORTED_KW), ctr("annis_distorted"),
                     when(perm("self", 2, 2), on_board("annis_3")), FIGHT,
                     when(FIGHT, cmp(C("annis_mirror_law"), ">=", 1)),
                     # an Ephemeral (summoned) copy fades once it has struck, so it never holds a board slot
                     when(perm("strongest_other_ally", 2, 2), FADES),
                     when(op("kill", target="self"), FADES))],
})

# =====================================================================================================================
# Annis Blackmere, the Drowned Mirror (Hollowfen): Distorted copies of enemy units that attack their originals.
# =====================================================================================================================
ch = B.champion("annis", "Annis Blackmere", "Drowned Mirror", HF, "the black pools under Sallowmoor",
                "Annis keeps a bowl of fen-water that shows people as they could be: crueller, stronger, a little "
                "wrong. When her enemies come at her, their own reflections climb out of the water to meet them.",
                "control", ["removal", "engine"], "intermediate", ["swarm", "empower"], "witch", "mirror")
COPY_ATTACKER = ab("enemy_attacks", distort("event_unit"))
B.form("annis", "Annis Blackmere", 4, 3, 5, [DISTORTED_KW],
       "When summoned: Summon a Distorted copy of the strongest enemy. When an enemy attacks: Summon a Distorted copy "
       "of it. Level up: 3 Distorted copies have come into play.",
       [ab("on_summon", distort()), COPY_ATTACKER],
       "a pale fen-witch in a drowned black gown holding a bowl of dark water that shows a twisted reflection",
       level_up={"counter": "annis_distorted", "at_least": 3, "into": X + "annis_2"})
B.form("annis_2", "Annis, the Crooked Reflection", 4, 4, 6, [DISTORTED_KW],
       "When summoned and at Round End, summon a Distorted copy of the strongest enemy. When an enemy attacks, copy it "
       "too. Level up: Copies have beaten 4 enemies.",
       [ab("on_summon", distort()), COPY_ATTACKER, re_(distort(), cond=HAS_ENEMY)],
       "the fen-witch standing in a still black pool while twisted reflections of her enemies climb out of it",
       level_up={"counter": "duels_won", "at_least": 4, "into": X + "annis_3"})
B.form("annis_3", "Annis, Queen of the Black Mere", 4, 6, 8, [DISTORTED_KW, "fearsome"],
       "When summoned and at Round End, summon a Distorted copy of the strongest enemy. When an enemy attacks, copy it "
       "too. Your copies get +2|+2 more.",
       [ab("on_summon", distort()), COPY_ATTACKER, re_(distort(), cond=HAS_ENEMY)],
       "the fen-witch risen as a queen of the black mere, a crown of reeds, an army of twisted reflections behind her")

# own cards
B.unit("mere_changeling", "Mere Changeling", 3, 2, 2, [],
       "When summoned: I become a Distorted copy of the strongest enemy.",
       [ab("on_summon", distort(onto="self"), cond=HAS_ENEMY)], "rare",
       "a small grey shape rising from a bog pool, its face rippling into a copy of a monster", subtypes=["witch"])
B.unit("bog_mimic", "Bog Mimic", 2, 2, 2, [], "When summoned: I become a Distorted copy of the weakest enemy.",
       [ab("on_summon", distort("weakest_enemy", onto="self"), cond=HAS_ENEMY)], "common",
       "a toad-like creature with a mirror-smooth back that shows someone else's face", subtypes=["beast"])
B.unit("whispering_hag", "Whispering Hag", 2, 2, 3, [], "When summoned: Grant your Distorted allies +1|+1.",
       [ab("on_summon", to_distorted(perm(DISTORTED_ALLIES, 1, 1)))], "common",
       "an old hag whispering into the ear of an armoured soldier who glares at his comrade", subtypes=["witch"])
B.spell("black_water", "Black Water", 1, "burst",
        "Turn an ally follower into a Distorted copy of the strongest enemy.",
        [distort(onto="unit", into="chosen")], "common",
        "a cup of black fen-water spilled across a battlefield, soldiers turning on each other in its reflection",
        target="ally_unit")
B.spell("drowned_double", "Drowned Double", 2, "burst", "Summon a Distorted copy of an enemy.",
        [distort("chosen")], "common",
        "a dripping double of a knight climbing out of a fen pool", target="enemy_unit")
B.unit("twisted_shade", "Twisted Shade", 5, 3, 3, ["elusive"],
       "When summoned: Summon a Distorted copy of the strongest enemy.",
       [ab("on_summon", distort())], "epic",
       "a long-limbed shadow that wears the shape of an enemy warrior, wrong in every joint", subtypes=["wraith"])
B.spell("blood_feud", "Blood Feud", 6, "slow", "Summon a Distorted copy of every enemy.",
        [distort("all_enemies")], "epic",
        "an enemy war camp at night, every soldier fighting the one next to him under a green fen moon")
B.landmark("mirror_pool", "Mirror-Pool", 4, "Round Start: Summon a Distorted copy of a random enemy.",
           [rs(distort("random_enemy"), cond=HAS_ENEMY)], "rare",
           "a perfectly still black pool in the marsh, reflecting monsters that are not there")
B.spell("fen_rumour", "Fen Rumour", 3, "slow", "Grant your Distorted allies +1|+1 and Challenger. Draw 1.",
        [to_distorted(perm(DISTORTED_ALLIES, 1, 1)), to_distorted(grant(DISTORTED_ALLIES, "challenger")), draw(1)],
        "rare", "a rumour passing from mouth to mouth along a line of tents, each face angrier than the last")
B.champion_spell("mirror_hex", "Mirror Hex", 3, "fast",
                 "Summon a Distorted copy of the strongest enemy. Grant your Distorted allies +1|+0.",
                 [distort(), to_distorted(perm(DISTORTED_ALLIES, 1, 0))],
                 "a fen-witch tracing a hex over a black pool as an enemy's warped twin rises from it")

# support cards (8)
B.unit("mire_gossip", "Mire Gossip", 1, 1, 2, [], "Last Breath: Summon a Distorted copy of the weakest enemy.",
       [ab("on_death", distort("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a gossiping marsh crone with a lantern and too many secrets", support=True, subtypes=["witch"])
B.unit("reed_mimic", "Reed Mimic", 3, 2, 3, [], "When summoned: I become a Distorted copy of a random enemy.",
       [ab("on_summon", distort("random_enemy", onto="self"), cond=HAS_ENEMY)], "common",
       "a figure woven from reeds that copies the stance of whoever looks at it", support=True)
B.spell("spite_charm", "Spite Charm", 1, "burst", "Grant an ally +2|+2 and a random keyword.",
        [perm("chosen", 2, 2), twist("chosen")], "common",
        "a twisted charm of bone and black glass hung around a warrior's neck", target="ally_unit", support=True)
B.spell("bitter_feud", "Bitter Feud", 2, "fast",
        "Turn an ally follower into a Distorted copy of the strongest enemy. Draw 1.",
        [distort(onto="unit", into="chosen"), draw(1)], "common",
        "two enemy captains shouting at each other while a witch smiles from the reeds", target="ally_unit",
        support=True)
B.unit("drowned_sister", "Drowned Sister", 4, 3, 5, [],
       "When summoned: Summon a Distorted copy of the strongest enemy.",
       [ab("on_summon", distort())], "rare",
       "a drowned witch with weed in her hair, holding up a dripping hand mirror", support=True, subtypes=["witch"])
B.landmark("mere_cauldron", "Mere Cauldron", 3, "Round Start: Grant your Distorted allies +1|+1.",
           [rs(to_distorted(perm(DISTORTED_ALLIES, 1, 1)))], "rare",
           "an iron cauldron bubbling with black fen-water in a ring of reeds", support=True)
B.unit("crooked_reflection", "Crooked Reflection", 5, 4, 4, ["elusive"],
       "When summoned: Summon a Distorted copy of the weakest enemy.",
       [ab("on_summon", distort("weakest_enemy"))], "epic",
       "a reflection stepping out of a puddle, the wrong way round and grinning", support=True, subtypes=["wraith"])
B.spell("whisper_campaign", "Whisper Campaign", 4, "slow", "Summon 2 Distorted copies of the strongest enemy.",
        [distort(n=2)], "epic", "a fog full of whispering mouths rolling over an enemy army", support=True)

ch.deck = {X + "annis": 2, X + "mirror_hex": 2, X + "mere_changeling": 2, X + "bog_mimic": 2,
           X + "whispering_hag": 2, X + "black_water": 2, X + "drowned_double": 2, X + "fen_rumour": 2,
           X + "mire_gossip": 2, X + "spite_charm": 2}
ch.reward_cards = [X + "twisted_shade", X + "blood_feud", X + "mirror_pool"]

ch.stars = {
    1: S("Black Water Gaze", "Game Start: Create a Mirror Hex in hand and count 1 Distorted copy toward Annis's "
         "level-up.", gs(create(X + "mirror_hex"), ctr("annis_distorted", 1))),
    2: S("Fen Hearth", "Game Start: Gain 1 mana gem and create a Black Water in hand.",
         gs(gem(), create(X + "black_water"))),
    3: S("Changeling Tide", "Round Start: Turn your weakest follower into a Distorted copy of the strongest enemy.",
         rs(distort(onto="unit", into="weakest_ally_follower"), cond=HAS_ENEMY)),
    4: S("Mirror Law", "Game Start: Your Distorted copies attack the enemy they copy twice.",
         gs(ctr("annis_mirror_law", 1))),
    5: S("Crooked Court", "When you summon a Distorted ally: Grant all allies +1|+1 Everywhere.",
         ab("ally_summoned", perm("all_allies", 1, 1, everywhere=True),
            cond=cond("event_unit_has_keyword", keyword=DISTORTED_KW))),
    6: S("The Drowned Court", "Round Start: Summon a Distorted copy of every enemy.",
         rs(distort("all_enemies"), cond=HAS_ENEMY)),
}
ch.alone3 = True
ch.sig = ("Bog-Glass Locket", 1, 2, ["fearsome"])
ch.sig_text = "+1|+2 and Fearsome. When I attack: Summon a Distorted copy of the strongest enemy."
ch.sig_abilities = [ab("on_attack", distort(), cond=HAS_ENEMY)]
ch.relic = ("Scrying Bowl", "When one of your Distorted copies beats the enemy it copies: Grant it +2|+0.",
            [ab("ally_wins_duel", perm("event_unit", 2, 0), cond=cond("event_unit_has_keyword", keyword=DISTORTED_KW))])
ch.mark3 = ("Mark of the Drowned Mirror", "She shows you who you could be. You will not like it.",
            "When one of your allies beats the enemy it fights: Grant your champions +2|+0.",
            [ab("ally_wins_duel", perm("ally_champions", 2, 0))])
ch.mark6 = ("Mark of the Black Mere", "The water remembers every face it has ever shown.",
            "Round Start: Grant your Distorted allies +1|+1.",
            [rs(to_distorted(perm(DISTORTED_ALLIES, 1, 1)))])
ch.item = dict(slug="mere_water_vial", name="Mere-Water Vial", rarity="rare", slots=["unit"],
               text="When summoned: Summon a Distorted copy of the weakest enemy.",
               look="a small stoppered vial of black fen-water with a face in it",
               arch="removal", abilities=[ab("on_summon", distort("weakest_enemy"), cond=HAS_ENEMY)])
ch.level_items = [(X + "bog_mimic", "base:item_padded_vest", "Your Bog Mimics start with Padded Vest (+0|+3)"),
                  (X + "black_water", "base:item_insight_rune", "Your Black Waters start with Insight Rune"),
                  (X + "whispering_hag", "base:item_whetstone", "Your Whispering Hags start with Whetstone (+2|+0)"),
                  (X + "drowned_double", "base:item_thrift_rune", "Your Drowned Doubles start with Thrift Rune (cost 1 less)"),
                  (X + "mere_changeling", "base:item_padded_vest", "Your Mere Changelings start with Padded Vest (+0|+3)")]
ch.story = [("The Two Captains", "Two captains in {adventure} have sworn to fight side by side.",
             "Annis showed each of them his reflection. The reflections won."),
            ("The Copied Beast", "A monster in {adventure} has eaten three villages.",
             "Annis made it a twin, twice as hungry. The twin ate it."),
            ("The Bowl of the Mere", "Somebody has stolen Annis's scrying bowl and taken it to {adventure}.",
             "The thief looked into it once. He brought it back himself, shaking."),
            ("The Drowned Court", "An army is marching through {adventure} toward the fen.",
             "At the water's edge every soldier met himself coming the other way. None of them got past.")]
ch.look = ("a pale fen-witch in a drowned black gown and reed crown, holding a bowl of dark water that shows a "
           "twisted reflection",
           "a misty drowned marsh at dusk with still black pools and dead trees")
ch.final_look = ("the fen-witch risen as a queen of the black mere, a crown of reeds, an army of twisted "
                 "reflections behind her")
ch.star_motif = "a bowl of black water with a crooked reflected face"
ch.relic_look = "a shallow stone scrying bowl full of black water, a warped face looking up out of it"

# general reward cards (any champion)
B.unit("envious_wisp", "Envious Wisp", 2, 2, 2, [], "When summoned: I become a Distorted copy of the weakest enemy.",
       [ab("on_summon", distort("weakest_enemy", onto="self"), cond=HAS_ENEMY)],
       "common", "a green marsh wisp flitting between two enemy soldiers", general=True)
B.spell("murky_reflection", "Murky Reflection", 2, "burst", "Summon a Distorted copy of an enemy.",
        [distort("chosen")], "rare", "a murky puddle showing a stronger, stranger version of a passing enemy",
        target="enemy_unit", general=True)
