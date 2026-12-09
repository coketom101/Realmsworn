"""The Final Revelation, four new champions (designs 40-43 of the 63; Thomas's Astralab pack, in the game only): the
Unburdened (Unburden), Null (Unmake), Orvanne (Recur) and Kethra (Equivalence). Every piece of each kit lives in its
champion's block below (see core.py); helpers in astra_extras.py."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)
from champions63.astra_extras import boost_deck, lu as _lu, gs, rs, re_, gem, kill, with_kw, with_sub, has_kw, sub_is

B = Batch("astra_rev", "astra_rev")
V = "astra_rev:"
FR = "The Final Revelation"


def lu(counter, n, into):
    return _lu(V, counter, n, into)


# =====================================================================================================================
# 40. The Unburdened: Unburden. Cards that wait in hand get cheaper each round; free cards fuel the champion.
# =====================================================================================================================
B.keyword("unburden", "Unburden", "Round Start: While I'm in your hand, I cost 1 less.",
          glyph="an open hand releasing a falling stone that turns into light", look="runes", ai_value=0.3)
B.keywords[-1]["hand_growth"] = {"cost": -1, "counter": "unburdened"}
UB = V + "unburden"
FREE = cmp({"event_cost": True}, "==", 0)
ch = B.champion("unburdened", "The Unburdened", "Unburdened", FR, "the Weightless Stair",
                "The Unburdened was once a king who carried a crown, a kingdom and a grudge. At the end of the world he "
                "set them down one by one, and found he could fly.",
                "combo", ["engine", "growth"], "expert", ["engine", "giants"], "herald", "spiral")
ch.short = "Unburdened"
B.form("unburdened", "The Unburdened", 4, 3, 4, [UB],
       "When you play a card that costs 0, grant me +1|+1. Level up: Your cards have been Unburdened 8 times.",
       [ab("card_played", perm("self", 1, 1), cond=FREE)],
       "a barefoot old king in plain white robes floating a hand's width above a stone stair, a crown lying at his feet",
       level_up=lu("unburdened", 8, "unburdened_2"))
B.form("unburdened_2", "The Unburdened, Rising", 4, 4, 5, [UB],
       "When you play a card that costs 0, grant all allies +1|+0. Level up: Your cards have been Unburdened 18 times.",
       [ab("card_played", perm("all_allies", 1, 0), cond=FREE)],
       "rising through a starry void as chains, coins and a broken crown fall away from him",
       level_up=lu("unburdened", 18, "unburdened_3"))
B.form("unburdened_3", "The Unburdened, Weightless", 4, 6, 7, [UB],
       "When you play a card that costs 0, grant all allies +1|+0 and deal 1 to the enemy Nexus. Round Start: The "
       "costliest card in your hand costs 1 less.",
       [ab("card_played", perm("all_allies", 1, 0), dmg("enemy_nexus", 1), cond=FREE),
        rs(op("reduce_cost", cards="costliest_hand_card", amount=1))],
       "floating weightless at the heart of a slow cosmic storm, robes and hair drifting, eyes full of starlight")
B.unit("ash_pilgrim", "Ash Pilgrim", 2, 2, 3, [UB], "", [], "common",
       "a pilgrim in grey ash-dusted robes setting down a heavy pack by the road")
B.unit("weightless_monk", "Weightless Monk", 3, 3, 3, [UB], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "common", "a monk sitting cross-legged in the air above a cliff, eyes closed")
B.spell("laid_down", "Laid Down", 4, "burst", "Draw 2.", [draw(2)], "common",
        "a sword, a shield and a crown laid down on a stone altar under the stars", kw=[UB])
B.spell("featherfall", "Featherfall", 2, "burst", "Grant an ally +2|+2.", [perm("chosen", 2, 2)], "common",
        "a warrior drifting gently down from a great height, wrapped in pale light", target="ally_unit", kw=[UB])
B.unit("empty_vessel", "Empty Vessel", 6, 6, 6, [UB], "When summoned: Grant all allies +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1))], "rare", "a towering hollow statue of light with nothing inside its chest")
B.landmark("open_hands", "Open Hands", 1, "Round Start: The costliest card in your hand costs 1 less.",
           [rs(op("reduce_cost", cards="costliest_hand_card", amount=1))], "rare",
           "two great stone hands open toward the sky on a mountain top")
B.unit("star_shedder", "Star Shedder", 5, 5, 4, [UB, "overwhelm"], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 2), cond=HAS_ENEMY)], "epic",
       "a giant shedding a skin of burning stars as it steps forward")
B.champion_spell("let_it_fall", "Let It Fall", 3, "fast", "The cards in your hand cost 1 less. Draw 2.",
                 [op("reduce_cost", cards="hand", amount=1), draw(2)],
                 "the old king opening his hands as every burden he held turns into falling light",
                 kw=[UB])
B.unit("unbound_novice", "Unbound Novice", 1, 1, 2, [UB], "", [], "common",
       "a young novice cutting the straps of a heavy backpack", support=True)
B.spell("shed_the_weight", "Shed the Weight", 1, "burst", "The costliest card in your hand costs 2 less. Draw 1.",
        [op("reduce_cost", cards="costliest_hand_card", amount=2), draw(1)], "common",
        "a heavy iron chain falling from a pair of wrists into the dark", support=True)
B.unit("hollow_ascetic", "Hollow Ascetic", 3, 2, 4, [], "When you play a card that costs 0, draw 1 (once a round).",
       [ab("card_played", draw(1), cond=FREE, per_round=1)], "rare", "a gaunt ascetic sitting before an empty bowl",
       support=True)
B.unit("drifting_sage", "Drifting Sage", 2, 2, 2, [UB], "When summoned: Grant me +1|+1 for each card in your hand.",
       [ab("on_summon", perm("self", {"min": [N("hand"), 4]}, {"min": [N("hand"), 4]}))], "rare",
       "a sage floating on a raft of clouds reading a blank book", support=True)
B.spell("nothing_held", "Nothing Held", 3, "fast", "Grant all allies +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "common", "an empty open palm with a single star resting in it",
        kw=[UB], support=True)
B.unit("weightless_titan", "Weightless Titan", 8, 8, 8, [UB, "overwhelm"], "", [], "epic",
       "a titan of pale light walking on clouds without leaving a footprint", support=True)
B.landmark("stair_of_release", "Stair of Release", 1, "When played: Draw 1. When you play a card that costs 0, heal your Nexus 1 and grant your strongest ally +1|+0.",
           [ab("on_play", draw(1)), ab("card_played", heal("own_nexus", 1), perm("strongest_ally", 1, 0), cond=FREE)], "common", "a white stone stair rising into the stars",
           support=True)
B.unit("final_penitent", "Final Penitent", 4, 4, 5, [UB], "When summoned: The cards in your hand cost 1 less.",
       [ab("on_summon", op("reduce_cost", cards="hand", amount=1))], "rare",
       "a penitent who has set down every chain kneeling in starlight", support=True)
B.unit("patient_hermit", "Patient Hermit", 2, 1, 4, [], "Round Start: Grant me +1|+0.", [rs(perm("self", 1, 0))],
       "common", "a hermit waiting at the mouth of a cave as the stars turn overhead", general=True)
B.spell("long_wait", "The Long Wait", 2, "burst", "Draw 1. Your costliest card in hand costs 2 less.",
        [draw(1), op("reduce_cost", cards="costliest_hand_card", amount=2)], "common",
        "an hourglass with sand falling upward", general=True)
ch.deck = {V + "unburdened": 2, V + "let_it_fall": 2, V + "ash_pilgrim": 2, V + "weightless_monk": 2,
           V + "laid_down": 2, V + "featherfall": 2, V + "empty_vessel": 2, V + "open_hands": 2,
           V + "unbound_novice": 2, V + "shed_the_weight": 2}
ch.reward_cards = [V + "star_shedder", V + "hollow_ascetic", V + "final_penitent"]
ch.stars = {
    1: S("Lighter Steps", "Game Start: Add 2 Unburdens toward my level-up. When you play a card that costs 0, grant your "
                          "strongest ally +1|+0.",
         gs(ctr("unburdened", 2)), ab("card_played", perm("strongest_ally", 1, 0), cond=FREE)),
    2: S("Nothing to Carry", "Game Start: Gain 1 mana gem and create a Shed the Weight in hand.",
         gs(gem(), create(V + "shed_the_weight"))),
    3: S("Lighter Steps III", "Game Start: Add 4 Unburdens toward my level-up. When you play a card that costs 0, grant "
                              "your strongest ally +1|+1.",
         gs(ctr("unburdened", 4)), ab("card_played", perm("strongest_ally", 1, 1), cond=FREE)),
    4: S("All Weight Falls", "Round Start: The cards in your hand cost 1 less.",
         rs(op("reduce_cost", cards="hand", amount=1))),
    5: S("Heralds Unbound", "When you summon a Herald, the costliest card in your hand costs 1 less.",
         ab("ally_summoned", op("reduce_cost", cards="costliest_hand_card", amount=1), cond=sub_is("herald"))),
    6: S("Weightless World", "When you play a card that costs 0, deal 1 to all enemies.",
         ab("card_played", dmg("all_enemies", 1), cond=FREE)),
}
ch.sig = ("The Discarded Crown", 1, 1, ["spellshield"])
ch.relic = ("Crown Laid Down", "When you play a card that costs 0, grant your champions +1|+0.",
            [ab("card_played", perm("ally_champions", 1, 0), cond=FREE)])
ch.mark3 = ("Mark of the Open Hand", "What you let go of cannot be taken.",
            "When you summon an ally that costs 0, grant it +2|+2.",
            [ab("ally_summoned", perm("event_unit", 2, 2), cond=FREE)])
ch.mark6 = ("Mark of the Weightless Stair", "At the top of the stair there is nothing left to carry.",
            "Round Start: The two costliest cards in your hand cost 1 less.",
            [rs(op("reduce_cost", cards="costliest_hand_card", amount=1),
                op("reduce_cost", cards="costliest_hand_card", amount=1))])
ch.item = dict(slug="cut_straps", name="Cut Straps", rarity="rare", slots=["unit"],
               text="+1|+0. When summoned: The costliest card in your hand costs 1 less.",
               look="two cut leather pack straps tied in a knot", arch="engine", power=1,
               abilities=[ab("on_summon", op("reduce_cost", cards="costliest_hand_card", amount=1))])
ch.level_items = [(V + "ash_pilgrim", "base:item_padded_vest", "Your Ash Pilgrims start with Padded Vest (+0|+3)"),
                  (V + "featherfall", "base:item_insight_rune", "Your Featherfalls start with Insight Rune (also draw 1)"),
                  (V + "weightless_monk", "base:item_whetstone", "Your Weightless Monks start with Whetstone (+2|+0)"),
                  (V + "laid_down", "base:item_thrift_rune", "Your Laid Downs start with Thrift Rune (cost 1 less)"),
                  (V + "empty_vessel", "base:item_giants_pulse", "Your Empty Vessels start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Heavy Crown", "The crown the Unburdened set down was picked up by a warlord in {adventure}.",
             "The warlord set it down too, after a while. It was heavier than he expected."),
            ("A Burdened Village", "A village in {adventure} carries a debt so heavy it cannot stand up straight.",
             "The debt is gone. Nobody can quite remember who it was owed to."),
            ("The Grudge", "The last thing the Unburdened ever carried was a grudge. Its owner waits in {adventure}.",
             "He forgave. The other king did not, and is still carrying it."),
            ("The Last Stair", "The Weightless Stair rises from {adventure} to the end of the world.",
             "At the top there was nothing at all. The Unburdened says it was perfect.")]
ch.look = ("the Unburdened, a serene old king with a long white beard and bare feet, wearing simple undyed white robes, "
           "pale blue starlight in his eyes, an empty circlet mark on his brow where a crown once sat",
           "a white stone stair rising into a starry cosmic void")
ch.final_look = "weightless at the heart of a slow cosmic storm, robes drifting, eyes full of starlight"
ch.star_motif = "an open hand letting a stone fall that turns into a star"
ch.relic_look = "a simple gold crown lying abandoned on a white stone step, starlight on it"

# =====================================================================================================================
# 41. Null, the Unmaker: Unmake. Obliterate enemies outright (no Last Breath, no revival); every card unmade adds a Void
# Shard (counter "void"). The Unmaking (level 1, rework 2026-12-09, Thomas): every 3 Void Shards, enemies everywhere get
# -1|-0, so more of them fall under Unmake's Power limits. Every Void payoff counts in steps of 3.
# =====================================================================================================================
B.keyword("unmake", "Unmake", "Unmade cards are obliterated: no Last Breath, no revival. Each adds a Void Shard.",
          glyph="a black circle swallowing a fading card", look="hush", ai_value=0.6)
UM = V + "unmake"
VOID = C("void")


def unmake(t, void=1, **kw):
    return [op("obliterate", target=t, **kw), ctr("void", void), ctr("unmade")]


SMALL = lambda n: cmp({"stat": "power", "of": "weakest_enemy_follower"}, "<=", n)
# How many steps of 3 Void Shards a counter_added event passed (0 for other counters).
STEPS = {"counter_steps": "void", "every": 3}
STEPPED = cmp(STEPS, ">=", 1)
PER3 = {"div": [VOID, 3]}


def shrink(p, h):
    """Enemies everywhere (board, hand, deck, later summons) lose p|h per 3 Void Shards just gathered."""
    return op("buff", target="all_enemies", power={"mul": [STEPS, -p]} if p else 0,
              health={"mul": [STEPS, -h]} if h else 0, duration="permanent", everywhere=True)


ch = B.champion("null", "Null, the Unmaker", "Unmaker", FR, "the Space Between Stars",
                "Null is the silence after the last word of the last prophecy. It does not destroy things. It makes it so "
                "they never were, and keeps the empty places they leave behind.",
                "control", ["removal", "alt_win"], "intermediate", ["removal"], "voidborn", "eye")
ch.short = "Null"
B.form("null", "Null", 4, 3, 5, [UM],
       "When summoned: Unmake the weakest enemy follower if it has 3 or less Power. Level up: You've Unmade 4 cards.",
       [ab("on_summon", unmake("weakest_enemy_follower"), cond=SMALL(3))],
       "a tall robed figure whose face is a perfect black void, one hand erasing a star from the sky",
       level_up=lu("unmade", 4, "null_2"))
B.form("null_2", "Null, the Widening Dark", 4, 4, 6, [UM],
       "Round Start: Unmake the weakest enemy follower if it has 3 or less Power. Grant me +1|+1 for each 3 Void Shards. "
       "Level up: You've Unmade 9 cards.",
       [rs(unmake("weakest_enemy_follower"), cond=SMALL(3)), rs(perm("self", PER3, PER3))],
       "floating in a cathedral whose walls are dissolving into black nothing, motes of light vanishing around it",
       level_up=lu("unmade", 9, "null_3"))
B.form("null_3", "Null, the Last Silence", 4, 7, 8, [UM],
       "Round Start: Unmake the weakest enemy follower if it has 4 or less Power. Your Voidborn have +1|+1 for each 3 Void "
       "Shards.",
       [rs(unmake("weakest_enemy_follower"), cond=SMALL(4)),
        rs(with_sub(temp("all_allies", PER3, PER3), "voidborn"))],
       "a vast void-shaped silhouette swallowing a galaxy, a single pale eye opening in the black")
B.unit("void_mote", "Void Mote", 1, 1, 2, [], "When summoned: Add 1 Void Shard.", [ab("on_summon", ctr("void"))], "common",
       "a small floating sphere of perfect black with a pale rim of light")
B.spell("into_nothing", "Into Nothing", 3, "fast", "Unmake an enemy follower with 3 or less Power.",
        [op("obliterate", target="chosen", max_power=3), ctr("void", 2), ctr("unmade")],
        "common", "a soldier dissolving into black dust from the feet up", target="enemy_unit", kw=[UM])
B.unit("voidspawn", "Voidspawn", 3, 2, 2, [], "When summoned: Grant me +1|+1 for each 3 Void Shards.",
       [ab("on_summon", perm("self", PER3, PER3))], "common",
       "a crawling thing of black glass and starlight hatching from an empty space")
B.spell("unwrite", "Unwrite", 2, "burst", "Unmake the top card of the enemy deck. Draw 1.",
        [op("mill", amount=1, side="enemy"), ctr("void"), ctr("unmade"), draw(1)], "common",
        "a page of a prophecy book going blank as the ink lifts off it", kw=[UM])
B.unit("hollow_star", "Hollow Star", 5, 4, 6, [UM], "When summoned: Unmake the weakest enemy follower with 4 or less Power.",
       [ab("on_summon", unmake("weakest_enemy_follower"), cond=SMALL(4))], "rare",
       "a dead star with a black hole where its heart should be")
B.landmark("edge_of_creation", "Edge of Creation", 2, "Round Start: Add 1 Void Shard and grant your strongest ally +1|+0.",
           [rs(ctr("void"), perm("strongest_ally", 1, 0))], "rare",
           "the edge of the world where the stars simply stop and black nothing begins")
B.spell("erasure", "Erasure", 6, "slow", "Unmake every enemy follower with 3 or less Power.",
        [op("obliterate", target="all_enemies", max_power=3), ctr("void", 3), ctr("unmade", 2)], "epic",
        "a wave of black silence sweeping across a battlefield, leaving no trace of the soldiers", kw=[UM])
B.champion_spell("unmaking_word", "Unmaking Word", 4, "slow", "Unmake an enemy follower. Add 1 more Void Shard.",
                 unmake("chosen", 2),
                 "the void-faced figure speaking a single word as a knight unravels into nothing",
                 target="enemy_unit", kw=[UM])
B.unit("silence_acolyte", "Silence Acolyte", 2, 2, 2, [], "When summoned: Add 1 Void Shard. Grant me +1|+1 if you have 3 Void Shards.",
       [ab("on_summon", ctr("void")), ab("on_summon", perm("self", 1, 1), cond=at_least("void", 3))], "common",
       "a hooded acolyte with sewn-shut lips holding a candle with a black flame", support=True)
B.spell("fade", "Fade", 1, "burst", "Grant an enemy -3|-0 this round. Add 1 Void Shard.", [temp("chosen", -3, 0), ctr("void")],
        "common", "a soldier's outline flickering and growing transparent", target="enemy_unit", support=True)
B.unit("event_horizon", "Event Horizon", 4, 3, 5, [], "When an enemy dies, add 1 Void Shard.",
       [ab("enemy_dies", ctr("void"))], "rare", "a swirling ring of light around a perfect black centre", support=True)
B.unit("null_knight", "Null Knight", 4, 4, 4, ["spellshield"], "When summoned: Grant me +1|+1 for each 3 Void Shards.",
       [ab("on_summon", perm("self", PER3, PER3))], "common",
       "a knight in armour of black glass with nothing inside the helm", support=True)
B.spell("gone_without_trace", "Gone Without Trace", 4, "fast", "Unmake an enemy follower with 4 or less Power.",
        [op("obliterate", target="chosen", max_power=4), ctr("void", 2), ctr("unmade")], "rare",
        "an empty suit of armour clattering to the ground", target="enemy_unit", kw=[UM], support=True)
B.landmark("void_well", "Void Well", 2, "Round Start: Add 1 Void Shard. Draw 1 if you have 6 Void Shards.",
           [rs(ctr("void")), rs(draw(1), cond=at_least("void", 6))], "rare",
           "a stone well with no bottom and no reflection", support=True)
B.unit("abyssal_maw", "Abyssal Maw", 6, 6, 6, [UM], "When summoned: Unmake the weakest enemy follower.",
       [ab("on_summon", unmake("weakest_enemy_follower"), cond=HAS_ENEMY)], "epic",
       "a huge circular mouth opening in empty space, ringed with pale teeth", support=True)
B.unit("quiet_one", "The Quiet One", 3, 3, 3, ["elusive"], "When I strike the enemy Nexus: Add 2 Void Shards.",
       [ab("on_nexus_strike", ctr("void", 2))], "common", "a faceless figure walking silently through a wall",
       support=True)
B.unit("void_gazer", "Void Gazer", 2, 2, 3, [], "When summoned: Grant your strongest ally +1|+0.",
       [ab("on_summon", perm("strongest_ally", 1, 0))], "common", "a scholar staring into a black mirror", general=True)
B.spell("unravel", "Unravel", 2, "fast", "Deal 3 to an enemy follower.", [dmg("chosen", 3)], "common",
        "a creature unravelling like a knitted thread pulled by an unseen hand", target="enemy_unit", general=True)
ch.deck = {V + "null": 2, V + "unmaking_word": 2, V + "void_mote": 2, V + "into_nothing": 2, V + "voidspawn": 2,
           V + "unwrite": 2, V + "hollow_star": 2, V + "edge_of_creation": 2, V + "silence_acolyte": 2, V + "fade": 2}
ch.reward_cards = [V + "erasure", V + "event_horizon", V + "abyssal_maw"]
ch.innate = [{"id": V + "power_the_unmaking", "name": "The Unmaking", "rarity": "rare",
              "text": "For every 3 Void Shards you gather, give enemies Everywhere -1|-0.",
              "abilities": [ab("counter_added", shrink(1, 0), cond=STEPPED)]}]
ch.stars = {
    1: S("Empty Places", "Game Start: Add 1 Unmade toward my level-up and 2 Void Shards. Round Start: Add 1 Void Shard.",
         gs(ctr("unmade", 1), ctr("void", 2)), rs(ctr("void"))),
    2: S("A Quiet Start", "Game Start: Gain 1 mana gem and create a Fade in hand.", gs(gem(), create(V + "fade"))),
    3: S("Empty Places III", "Game Start: Add 2 Unmade toward my level-up and 4 Void Shards. Round Start: Add 1 Void "
                             "Shard and grant your allies +1|+0.",
         gs(ctr("unmade", 2), ctr("void", 4)), rs(ctr("void"), perm("all_allies", 1, 0))),
    4: S("Nothing Returns", "When an enemy dies, add 1 Void Shard and grant your champions +1|+0.",
         ab("enemy_dies", ctr("void"), perm("ally_champions", 1, 0))),
    5: S("Children of the Void", "When you summon a Voidborn, grant it +1|+1 for each 3 Void Shards.",
         ab("ally_summoned", perm("event_unit", PER3, PER3), cond=sub_is("voidborn"))),
    6: S("The Last Silence", "The Unmaking takes Health too: for every 3 Void Shards you gather, also give enemies "
                             "Everywhere -0|-1.",
         ab("counter_added", shrink(0, 1), cond=STEPPED)),
}
ch.sig = ("Null's Black Mirror", 1, 2, ["spellshield"])
ch.relic = ("Shard of Nothing", "For every 3 Void Shards you gather, grant your champions Everywhere +1|+1.",
            [ab("counter_added", perm("ally_champions", STEPS, STEPS, everywhere=True), cond=STEPPED)])
ch.mark3 = ("Mark of the Space Between", "Look long enough, and the stars go out.",
            "When you summon an ally, add 1 Void Shard.", [ab("ally_summoned", ctr("void"))])
ch.mark6 = ("Mark of the Unmaker", "It was never here. You only thought it was.",
            "Round Start: Deal 1 to the strongest enemy follower for each 3 Void Shards.",
            [rs(dmg("strongest_enemy_follower", PER3), cond=at_least("void", 3))])
ch.item = dict(slug="shard_of_unmaking", name="Shard of Unmaking", rarity="rare", slots=["unit"],
               text="When summoned: Add 2 Void Shards.", look="a shard of black glass that reflects nothing", arch="removal",
               abilities=[ab("on_summon", ctr("void", 2))])
ch.level_items = [(V + "void_mote", "base:item_padded_vest", "Your Void Motes start with Padded Vest (+0|+3)"),
                  (V + "unwrite", "base:item_thrift_rune", "Your Unwrites start with Thrift Rune (cost 1 less)"),
                  (V + "voidspawn", "base:item_whetstone", "Your Voidspawns start with Whetstone (+2|+0)"),
                  (V + "into_nothing", "base:item_insight_rune", "Your Into Nothings start with Insight Rune (also draw 1)"),
                  (V + "hollow_star", "base:item_giants_pulse", "Your Hollow Stars start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Missing Star", "A star has gone out over {adventure}. Null knows exactly where it went.",
             "The star is still gone. Null keeps the empty place it left, and visits."),
            ("The Unwritten Name", "A prophet in {adventure} keeps writing a name that Null unmade.",
             "The prophet has forgotten the name now. So has everyone else."),
            ("Something Remains", "In {adventure}, something Null unmade has come back.",
             "It is gone again, more thoroughly this time."),
            ("The Last Word", "The final prophecy will be read aloud in {adventure}. Null intends to be the silence after.",
             "The prophecy was read. Then there was silence, and the silence was very large.")]
ch.look = ("Null, a tall thin robed figure in layered black and deep blue robes edged with pale starlight, its face a "
           "perfect empty black void with no features, long pale hands",
           "a cathedral of stars dissolving into black nothing")
ch.final_look = "a vast void-shaped silhouette swallowing a galaxy, a single pale eye opening in the black"
ch.star_motif = "a perfect black circle with a thin rim of pale light"
ch.relic_look = "a jagged shard of black glass that swallows the light around it"

# =====================================================================================================================
# 42. Orvanne, the Last Echo: Recur. Fallen allies go back on top of the deck and come straight back when drawn.
# =====================================================================================================================
B.keyword("recur", "Recur", "When I die, I go on top of your deck. When you draw me, I'm summoned at once.",
          glyph="a curved arrow looping back on itself inside an echoing ring", look="runes", ai_value=0.8)
B.keywords[-1]["recur"] = True
RC = V + "recur"
ch = B.champion("orvanne", "Orvanne, the Last Echo", "Last Echo", FR, "the Hall of Echoes",
                "When the world ends, something has to remember it. Orvanne is that memory: every soldier who falls "
                "beside her echoes back, and the echo marches again.",
                "midrange", ["death", "swarm"], "intermediate", ["death", "engine"], "herald", "spiral")
ch.short = "Orvanne"
B.form("orvanne", "Orvanne", 3, 2, 4, [],
       "When an ally Recurs, grant it +1|+1. Level up: Allies have Recurred 4 times.",
       [ab("ally_recurs", perm("event_unit", 1, 1))],
       "a pale woman in silver-grey robes whose outline repeats behind her in fading echoes, a hand raised to listen",
       level_up=lu("recurs", 4, "orvanne_2"))
B.form("orvanne_2", "Orvanne, Voice of Echoes", 3, 3, 5, [],
       "When an ally Recurs, grant it +1|+1 and draw 1 (once a round). Level up: Allies have Recurred 9 times.",
       [ab("ally_recurs", perm("event_unit", 1, 1)), ab("ally_recurs", draw(1), per_round=1)],
       "standing in a hall of grey stone where ghostly copies of fallen soldiers rise from the floor and stand again",
       level_up=lu("recurs", 9, "orvanne_3"))
B.form("orvanne_3", "Orvanne, the Echo Eternal", 3, 5, 6, ["tough"],
       "When an ally Recurs, grant it +2|+2 and draw 1 (once a round). When an ally with Recur dies, deal 1 to the enemy Nexus.",
       [ab("ally_recurs", perm("event_unit", 2, 2)), ab("ally_recurs", draw(1), per_round=1),
        ab("ally_dies", dmg("enemy_nexus", 1), cond=has_kw(RC))],
       "floating at the centre of endless echoing rings of light, an army of silver echoes marching out of them")
B.unit("echo_sentinel", "Echo Sentinel", 2, 2, 3, [RC], "", [], "common",
       "a translucent silver soldier with a faint double outline, spear raised")
B.unit("returning_pilgrim", "Returning Pilgrim", 1, 1, 1, [RC], "When summoned: Grant your strongest ally +1|+0.",
       [ab("on_summon", perm("strongest_ally", 1, 0))], "common",
       "a hooded pilgrim walking out of a ring of light, footprints glowing behind her")
B.unit("unending_choir", "Unending Choir", 4, 3, 4, [RC], "When summoned: Grant your other allies +1|+0 this round.",
       [ab("on_summon", temp("other_allies", 1, 0))], "rare", "a choir of grey echo-singers whose voices overlap in rings")
B.spell("last_light", "Last Light", 1, "fast", "Kill an ally. Draw 2.", [kill("chosen"), draw(2)], "common",
        "a dying soldier's last breath turning into a ring of silver light", target="ally_unit")
B.landmark("hall_of_echoes", "Hall of Echoes", 1, "When played: Draw 1. When an ally Recurs, deal 1 to the enemy Nexus.",
           [ab("ally_recurs", dmg("enemy_nexus", 1)), ab("on_play", draw(1))], "rare",
           "a vast grey hall whose every sound repeats a hundred times")
B.unit("echo_of_the_vanguard", "Echo of the Vanguard", 3, 3, 3, [RC, "quick_attack"], "", [], "common",
       "a charging silver knight leaving a trail of afterimages")
B.unit("twice_fallen_giant", "Twice-Fallen Giant", 6, 6, 6, [RC], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 2), cond=HAS_ENEMY)], "epic",
       "a huge grey giant with the faint shape of a second giant behind it")
B.champion_spell("call_the_echoes", "Call the Echoes", 3, "fast", "Draw 2. Grant your allies with Recur +1|+1.",
                 [draw(2), with_kw(perm("all_allies", 1, 1), RC)],
                 "the echo woman raising both arms as rings of silver light pour out over her soldiers")
B.unit("echo_squire", "Echo Squire", 1, 2, 1, [RC], "", [], "common", "a young squire flickering like a candle flame",
       support=True)
B.spell("remember_me", "Remember Me", 1, "burst", "Grant an ally Recur and +1|+1.", [grant("chosen", RC), perm("chosen", 1, 1)], "common",
        "a hand pressing a glowing silver ring onto a soldier's chest", target="ally_unit", support=True)
B.unit("echo_warden", "Echo Warden", 3, 3, 4, [RC, "tough"], "", [], "common",
       "a heavy silver-grey warden whose shield shows a hundred faint reflections", support=True)
B.unit("memory_keeper", "Memory Keeper", 2, 2, 3, [], "When an ally Recurs, grant it +1|+0.",
       [ab("ally_recurs", perm("event_unit", 1, 0))], "common", "an old librarian writing names in a glowing book",
       support=True)
B.spell("echoing_charge", "Echoing Charge", 3, "fast", "Grant all allies +1|+0 this round. Allies with Recur get +2|+1 instead.",
        [with_kw(temp("all_allies", 2, 1), RC), op("buff", target="all_allies", power=1, health=0, duration="round", without_keyword=RC)],
        "rare", "a line of soldiers charging alongside their own silver echoes", support=True)
B.landmark("ring_of_return", "Ring of Return", 1, "When played: Draw 1. When an ally with Recur dies, grant your champions +1|+0.",
           [ab("ally_dies", perm("ally_champions", 1, 0), cond=has_kw(RC)), ab("on_play", draw(1))], "rare",
           "a standing ring of grey stones humming with silver light", support=True)
B.unit("final_echo", "Final Echo", 5, 5, 5, [RC], "When summoned: Grant your other allies with Recur +1|+1.",
       [ab("on_summon", with_kw(perm("other_allies", 1, 1), RC))], "epic",
       "a towering silver echo of a hero, stepping out of a mirror", support=True)
B.spell("once_more", "Once More", 2, "burst", "Draw 1. Grant your strongest ally Recur.", [draw(1), grant("strongest_ally", RC)],
        "rare", "an hourglass turning over in a ghostly hand", support=True)
B.unit("grey_mourner", "Grey Mourner", 2, 2, 2, ["last_breath"], "Last Breath: Draw 1.", [ab("on_death", draw(1))],
       "common", "a mourner in grey veils laying a ring of flowers", general=True)
B.spell("echo_strike", "Echo Strike", 1, "fast", "Deal 1 to an enemy twice and 1 to the enemy Nexus.", [dmg("chosen", 1), dmg("chosen", 1), dmg("enemy_nexus", 1)],
        "common", "a silver blade striking with a ghostly second blade a moment behind it", target="enemy_unit",
        general=True)
ch.deck = {V + "orvanne": 2, V + "call_the_echoes": 2, V + "echo_sentinel": 2, V + "returning_pilgrim": 2,
           V + "unending_choir": 2, V + "last_light": 2, V + "echo_of_the_vanguard": 2, V + "twice_fallen_giant": 2,
           V + "echo_squire": 2, V + "remember_me": 2}
ch.reward_cards = [V + "hall_of_echoes", V + "memory_keeper", V + "final_echo"]
ch.stars = {
    1: S("Faint Echo", "Game Start: Add 1 Recur toward my level-up. When an ally Recurs, grant it +1|+0.",
         gs(ctr("recurs", 1)), ab("ally_recurs", perm("event_unit", 1, 0))),
    2: S("Remembered", "Game Start: Gain 1 mana gem and create a Remember Me in hand.", gs(gem(), create(V + "remember_me"))),
    3: S("Faint Echo III", "Game Start: Add 2 Recurs toward my level-up. When an ally Recurs, grant it +1|+1.",
         gs(ctr("recurs", 2)), ab("ally_recurs", perm("event_unit", 1, 1))),
    4: S("Nothing Is Forgotten", "When you summon a follower, grant it Recur.",
         ab("ally_summoned", grant("event_unit", RC), cond=NOT(cond("event_unit_is_champion")))),
    5: S("Heralds of the Echo", "When a Herald ally Recurs, Rally.",
         ab("ally_recurs", rally(), cond=sub_is("herald"))),
    6: S("The Echo Eternal", "When an ally Recurs, grant all allies +1|+0 and deal 1 to the enemy Nexus.",
         ab("ally_recurs", perm("all_allies", 1, 0), dmg("enemy_nexus", 1))),
}
ch.sig = ("Orvanne's Silver Ring", 1, 1, ["tough"])
ch.relic = ("Bell of Return", "When an ally Recurs, grant your champions +1|+1.",
            [ab("ally_recurs", perm("ally_champions", 1, 1))])
ch.mark3 = ("Mark of the Hall of Echoes", "Every footstep in the hall is answered.",
            "When an ally with Recur dies, grant your strongest ally +1|+0.",
            [ab("ally_dies", perm("strongest_ally", 1, 0), cond=has_kw(RC))])
ch.mark6 = ("Mark of the Last Echo", "The world ended. The echo did not.",
            "When an ally Recurs, grant it Barrier this round and +1|+0.",
            [ab("ally_recurs", grant("event_unit", "barrier", "round"), perm("event_unit", 1, 0))])
ch.item = dict(slug="echo_charm", name="Echo Charm", rarity="rare", slots=["unit"],
               text="Last Breath: Draw 1.", look="a silver charm shaped like rings within rings", arch="death",
               keywords=["last_breath"], abilities=[ab("on_death", draw(1))])
ch.level_items = [(V + "echo_sentinel", "base:item_padded_vest", "Your Echo Sentinels start with Padded Vest (+0|+3)"),
                  (V + "last_light", "base:item_thrift_rune", "Your Last Lights start with Thrift Rune (cost 1 less)"),
                  (V + "returning_pilgrim", "base:item_whetstone", "Your Returning Pilgrims start with Whetstone (+2|+0)"),
                  (V + "call_the_echoes", "base:item_thrift_rune", "Your Call the Echoes start with Thrift Rune (cost 1 less)"),
                  (V + "unending_choir", "base:item_giants_pulse", "Your Unending Choirs start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Silent Hall", "The Hall of Echoes has gone quiet. The last sound it heard came from {adventure}.",
             "The hall echoes again. Orvanne brought home the sound in a jar."),
            ("The Forgotten Soldier", "A soldier no one remembers is said to haunt {adventure}.",
             "Orvanne remembered him. He marches with her echoes now and seems happier."),
            ("Echo Thieves", "Someone in {adventure} steals echoes and sells them as ghosts.",
             "The thief's own echo now follows him everywhere, repeating everything he says."),
            ("After the End", "The prophecy says nothing survives the end. Orvanne goes to {adventure} to argue.",
             "Something survived. It was an echo, and it was singing.")]
ch.look = ("Orvanne, a pale ageless woman with long silver-white hair and grey eyes ringed with light, wearing layered "
           "silver-grey robes, her outline repeating faintly behind her like an echo",
           "a vast grey stone hall where every sound repeats as rings of light")
ch.final_look = "at the centre of endless echoing rings of light, an army of silver echoes marching out of them"
ch.star_motif = "a curved silver arrow looping back into an echoing ring"
ch.relic_look = "a small silver bell whose ring is visible as circles of light"

# =====================================================================================================================
# 43. Kethra, the Final Scale: Equivalence. At Round End the bigger side loses its weakest units until both are even.
# =====================================================================================================================
EVEN_UP = [op("repeat", times={"sub": [N("enemies"), N("allies")]},
              effects=[kill("weakest_enemy"), ctr("weighed")]),
           op("repeat", times={"sub": [N("allies"), N("enemies")]}, effects=[kill("weakest_ally")])]
B.keyword("equivalence", "Equivalence", "Round End: The side with more units loses its weakest units until both sides "
                                       "are even.",
          [re_(EVEN_UP)], glyph="a set of golden scales hanging perfectly level", look="runes", ai_value=0.5)
EQV = V + "equivalence"
FEWER = cmp(N("allies"), "<", N("enemies"))
ch = B.champion("kethra", "Kethra, the Final Scale", "Final Scale", FR, "the Court of Last Weighing",
                "At the end of all things, every side gets the same. Kethra holds the scale, and she does not cheat, "
                "even for her friends. The army with fewer soldiers simply never stays smaller for long.",
                "control", ["removal", "defence"], "expert", ["removal", "bulwark"], "herald", "eye")
ch.short = "Kethra"
B.form("kethra", "Kethra", 4, 3, 5, [EQV],
       "Round Start: If you have fewer units than the enemy, draw 1. Level up: 4 enemies weighed away.",
       [rs(draw(1), cond=FEWER)],
       "a tall blindfolded judge in silver and midnight blue holding a great golden scale, starlight pouring from its pans",
       level_up=lu("weighed", 4, "kethra_2"))
B.form("kethra_2", "Kethra, the Even Hand", 4, 4, 6, [EQV, "tough"],
       "Round Start: If you have fewer units than the enemy, draw 1 and grant all allies +1|+1. Level up: 9 enemies weighed away.",
       [rs(draw(1), perm("all_allies", 1, 1), cond=FEWER)],
       "the blindfolded judge lowering her scale over a battlefield as soldiers on one side fade into starlight",
       level_up=lu("weighed", 9, "kethra_3"))
B.form("kethra_3", "Kethra, the Last Judgement", 4, 6, 8, [EQV, "tough"],
       "Round Start: The bigger side loses its weakest units until both are even. If you have fewer units, draw 1 and "
       "grant all allies +2|+2.",
       [rs(EVEN_UP), rs(draw(1), perm("all_allies", 2, 2), cond=FEWER)],
       "towering over the end of the world, her golden scale weighing two whole armies of stars")
B.unit("scalebearer", "Scalebearer", 2, 2, 3, [], "When summoned: If you have fewer units than the enemy, draw 1.",
       [ab("on_summon", draw(1), cond=cmp(N("allies"), "<=", N("enemies")))], "common",
       "a young herald carrying a small silver scale on a chain")
B.unit("counterweight", "Counterweight", 3, 4, 4, ["tough"], "", [], "common",
       "a heavy armoured guardian shaped like a great bronze weight")
B.spell("tip_the_scale", "Tip the Scale", 2, "fast", "Deal 1 to an enemy for each unit the enemy has more than you, plus 1.",
        [dmg("chosen", {"add": [1, {"max": [0, {"sub": [N("enemies"), N("allies")]}]}]})], "common",
        "a golden scale tipping hard, a bolt of light flying from the heavy pan", target="enemy_unit")
B.unit("silent_arbiter", "Silent Arbiter", 5, 6, 6, [], "When summoned: If you have fewer units than the enemy, grant me Tough and +1|+1.",
       [ab("on_summon", grant("self", "tough"), perm("self", 1, 1), cond=cmp(N("allies"), "<=", N("enemies")))], "rare",
       "a robed arbiter with a featureless silver mask holding a gavel of light")
B.landmark("final_scale", "The Final Scale", 4, "Round End: The side with more units loses its weakest units until "
                                                "both sides are even.",
           [re_(EVEN_UP)], "epic", "a colossal golden scale standing alone on a plain of stars")
B.spell("weigh_the_soul", "Weigh the Soul", 3, "slow", "Kill an enemy with less Power than your strongest ally.",
        [kill("chosen", max_power={"sub": [{"stat": "power", "of": "strongest_ally"}, 1]})], "rare", "a ghostly heart placed on a scale against a single feather",
        target="enemy_unit")
B.unit("star_warden", "Star Warden", 4, 3, 7, ["tough"], "", [], "common",
       "a tall sentinel in star-patterned armour leaning on a halberd")
B.champion_spell("equal_measure", "Equal Measure", 3, "slow",
                 "The side with more units loses its weakest units until both sides are even. Draw 1.",
                 EVEN_UP + [draw(1)], "the blindfolded judge's scale swinging level as half an army fades away")
B.unit("herald_of_balance", "Herald of Balance", 1, 1, 3, ["tough"], "When summoned: If you have fewer units than the enemy, grant me +2|+0.",
       [ab("on_summon", perm("self", 2, 0), cond=cmp(N("allies"), "<", N("enemies")))], "common",
       "a herald holding up a staff topped with a tiny golden scale", support=True)
B.spell("even_footing", "Even Footing", 2, "burst", "Grant an ally +1|+1 for each unit the enemy has more than you, plus 1.",
        [perm("chosen", {"add": [1, {"max": [0, {"sub": [N("enemies"), N("allies")]}]}]},
              {"add": [1, {"max": [0, {"sub": [N("enemies"), N("allies")]}]}]})], "common",
        "a soldier planting his feet on level stone as a golden ray steadies him", target="ally_unit", support=True)
B.unit("lone_judge", "Lone Judge", 4, 5, 5, ["tough"], "Round Start: If you have fewer units than the enemy, grant me +2|+2.",
       [rs(perm("self", 2, 2), cond=FEWER)], "rare", "a single robed judge standing on a high stone bench", support=True)
B.spell("measured_strike", "Measured Strike", 3, "fast", "Deal 3 to an enemy. If you have fewer units, draw 1.",
        [dmg("chosen", 3), when(draw(1), FEWER)], "common", "a precise blade of light striking from a balanced scale",
        target="enemy_unit", support=True)
B.unit("bronze_colossus", "Bronze Colossus", 7, 8, 9, ["tough"], "", [], "epic",
       "a colossus of bronze holding up a scale the size of a city", support=True)
B.landmark("court_of_weighing", "Court of Weighing", 2, "When played: Draw 1. Round Start: If you have fewer units than the enemy, heal your Nexus 2.",
           [rs(heal("own_nexus", 2), cond=FEWER), ab("on_play", draw(1))], "rare",
           "an open-air court of white marble under the stars, a golden scale at its centre", support=True)
B.unit("feather_of_truth", "Feather of Truth", 2, 1, 4, ["spellshield"], "", [], "common",
       "a sentinel with feathered wings folded like a cloak", support=True)
B.spell("verdict_of_stars", "Verdict of Stars", 5, "slow", "Kill the strongest enemy follower if the enemy has more units than you.",
        [when(kill("strongest_enemy_follower"), cmp(N("allies"), "<", N("enemies"))), draw(1)], "epic",
        "a beam of starlight striking down from a judge's raised hand", support=True)
B.unit("dusk_magistrate", "Dusk Magistrate", 3, 3, 4, [], "When summoned: Grant your strongest ally +1|+1.",
       [ab("on_summon", perm("strongest_ally", 1, 1))], "common", "a magistrate in a long blue robe reading a verdict",
       general=True)
B.spell("weight_of_stars", "Weight of Stars", 4, "slow", "Deal 2 to all enemies with less Power than your strongest ally.",
        [dmg("all_enemies", 2, max_power={"sub": [{"stat": "power", "of": "strongest_ally"}, 1]})], "common",
        "a shower of falling stars crushing a line of soldiers", general=True)
ch.deck = {V + "kethra": 2, V + "equal_measure": 2, V + "scalebearer": 2, V + "counterweight": 2, V + "tip_the_scale": 2,
           V + "silent_arbiter": 2, V + "star_warden": 2, V + "weigh_the_soul": 2, V + "herald_of_balance": 2,
           V + "even_footing": 2}
ch.reward_cards = [V + "final_scale", V + "lone_judge", V + "verdict_of_stars"]
ch.stars = {
    1: S("Level Pans", "Game Start: Add 1 weighed toward my level-up. Round Start: If you have fewer units than the enemy, "
                       "grant your strongest ally +1|+1.",
         gs(ctr("weighed", 1)), rs(perm("strongest_ally", 1, 1), cond=FEWER)),
    2: S("Even Odds", "Game Start: Gain 1 mana gem and create an Even Footing in hand.", gs(gem(), create(V + "even_footing"))),
    3: S("Level Pans III", "Game Start: Add 2 weighed toward my level-up. Round Start: If you have fewer units than the "
                           "enemy, grant all allies +1|+1.",
         gs(ctr("weighed", 2)), rs(perm("all_allies", 1, 1), cond=FEWER)),
    4: S("A Thumb on the Scale", "Round End: Kill the weakest enemy if the sides are even.",
         re_(kill("weakest_enemy"), ctr("weighed"), cond=[cmp(N("allies"), "==", N("enemies")), HAS_ENEMY])),
    5: S("Heralds of Judgement", "When you summon a Herald, grant it +1|+1 if you have fewer units than the enemy.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=[sub_is("herald"), cmp(N("allies"), "<=", N("enemies"))])),
    6: S("The Scale Never Lies", "Round Start: Kill the weakest enemy for each unit the enemy has more than you.",
         rs(op("repeat", times={"sub": [N("enemies"), N("allies")]}, effects=[kill("weakest_enemy"), ctr("weighed")]))),
}
ch.sig = ("Kethra's Blindfold", 1, 2, ["tough"])
ch.relic = ("Golden Pan", "When an enemy dies, grant your champions +1|+0.",
            [ab("enemy_dies", perm("ally_champions", 1, 0))])
ch.mark3 = ("Mark of the Last Weighing", "Weigh yourself first. Then weigh the rest.",
            "When you summon an ally while you have fewer units than the enemy, grant it +1|+1.",
            [ab("ally_summoned", perm("event_unit", 1, 1), cond=cmp(N("allies"), "<=", N("enemies")))])
ch.mark6 = ("Mark of the Final Scale", "In the end, everything is equal.",
            "Round Start: If you have fewer units than the enemy, grant all allies +2|+1.",
            [rs(perm("all_allies", 2, 1), cond=FEWER)])
ch.item = dict(slug="balance_weight", name="Balance Weight", rarity="rare", slots=["unit"],
               text="Tough. +0|+2.", look="a small bronze weight stamped with a star", arch="bulwark",
               keywords=["tough"], health=2)
ch.level_items = [(V + "scalebearer", "base:item_padded_vest", "Your Scalebearers start with Padded Vest (+0|+3)"),
                  (V + "tip_the_scale", "base:item_thrift_rune", "Your Tip the Scales start with Thrift Rune (cost 1 less)"),
                  (V + "counterweight", "base:item_whetstone", "Your Counterweights start with Whetstone (+2|+0)"),
                  (V + "weigh_the_soul", "base:item_insight_rune", "Your Weigh the Souls start with Insight Rune (also draw 1)"),
                  (V + "silent_arbiter", "base:item_giants_pulse", "Your Silent Arbiters start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("An Uneven Fight", "An army in {adventure} outnumbers its enemy ten to one. Kethra does not approve.",
             "The fight was even by sundown. Neither side thanked her."),
            ("The Crooked Scale", "Someone in {adventure} has been selling weights that lie.",
             "The merchant has been weighed. He was found wanting."),
            ("A Fair Trial", "A prisoner in {adventure} was condemned without a trial.",
             "Kethra held the trial herself. It was fair, which surprised everyone, including the prisoner."),
            ("The Last Weighing", "At the end of the world every soul must be weighed. The court gathers in {adventure}.",
             "Everything was weighed. Everything came out even. Kethra put down her scale, and rested.")]
ch.look = ("Kethra, a tall serene woman with dark skin and a silver blindfold over her eyes, long braided white hair, "
           "wearing midnight-blue robes embroidered with silver stars, holding a great golden scale",
           "a white marble court open to a sky full of stars")
ch.final_look = "towering over the end of the world, her golden scale weighing two whole armies of stars"
ch.star_motif = "a pair of golden scales hanging perfectly level"
ch.relic_look = "a single golden scale pan engraved with stars, glowing softly"

# Sim tuning (2026-12-07, tools/champion_matchups.gd games=4 vs the 40 base champions): the weakest starting decks get
# bigger followers (key: (Power, Health, champion's first form too)).
TUNING = {"kethra": (1, 2, False), "orvanne": (1, 0, False)}
for _c in B.champions:
    if _c.key in TUNING:
        boost_deck(B, _c, *TUNING[_c.key])
