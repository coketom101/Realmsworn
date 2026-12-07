"""Batch 3c of the 63 new champions: Thornwild (Rowanne, Fen and Bramble, Morel). Every piece of each kit lives in its
champion's block below (see core.py). Engine words: gain_gem overflow into Rings (counter rings) and gems_gained
(tests/suites/champions63_engine3.gd); Companion uses adventure-scope counters (op add_counter scope adventure)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b6")
X = "expansion1:"
TW = "Thornwild"


def lu(counter, n, into):
    return {"counter": counter, "at_least": n, "into": X + into}


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def has_kw(k):
    return cond("event_unit_has_keyword", keyword=k)


# =====================================================================================================================
# 25. Rowanne of the World-Root (Thornwild): Rings, mana gems past 10 become Rings. WIN at 5 Rings.
# =====================================================================================================================
B.keyword("rings", "Rings", "Mana gems you gain past 10 become Rings.",
          glyph="the cross-section of a tree trunk with many growth rings", look="regrowth", ai_value=0.4)
RG = X + "rings"
RINGS = C("rings")
GEMS = N("gems")


def ring_win(n=5, reason="the World-Root has grown its last ring"):
    w = op("win_game", reason=reason)
    return [re_(w, cond=cmp(RINGS, ">=", n)), ab("card_played", w, cond=cmp(RINGS, ">=", n))]


ch = B.champion("grenna", "Rowanne of the World-Root", "World-Root", TW, "the World-Root",
                "Rowanne tends the World-Root, the oldest tree in the Thornwild, whose roots hold the whole forest "
                "together. Every year it grows another ring, and so does she.",
                "ramp", ["growth", "alt_win"], "intermediate", ["giants", "empower"], "treant", "sun")
B.form("grenna", "Rowanne of the World-Root", 4, 3, 5, [RG],
       "When summoned: Gain 1 mana gem. With 5 Rings, you win. Level up: Gain 3 mana gems.",
       [ab("on_summon", gem())] + ring_win(),
       "an old druid woman with bark-like skin and roots growing from her staff into the ground",
       level_up=lu("gems_gained", 3, "grenna_2"))
B.form("grenna_2", "Rowanne, Root-Mother", 4, 4, 6, [RG],
       "Round Start: Gain 1 mana gem. With 5 Rings, you win. Level up: Have 2 Rings.",
       [rs(gem())] + ring_win(),
       "the druid with branches growing from her shoulders, standing in a ring of standing trees",
       level_up=lu("rings", 2, "grenna_3"))
B.form("grenna_3", "Rowanne, the World-Root", 6, 6, 8, [RG, "regeneration"],
       "Round Start: Gain 2 mana gems. When you play a card that costs 7 or more: Gain 1 mana gem. With 5 Rings, "
       "you win.",
       [rs(gem(2)), ab("card_played", gem(), cond=cmp({"event_cost": True}, ">=", 7))] + ring_win(),
       "the druid grown into a living tree as tall as a tower, its roots spreading through the whole forest")
B.unit("root_tender", "Root Tender", 3, 2, 3, [], "When summoned: Gain 1 mana gem.", [ab("on_summon", gem())],
       "common", "a gardener kneeling to bandage a huge tree root", subtypes=["treant"])
B.unit("seedling_druid", "Seedling Druid", 1, 1, 2, [], "When summoned: Refill 1 mana.",
       [ab("on_summon", op("refill_mana", amount=1))], "common", "a young druid planting a glowing seed")
B.spell("world_root_shoot", "World-Root Shoot", 3, "slow", "Gain 1 mana gem. Draw 1.", [gem(), draw(1)], "common",
        "a green shoot breaking through stone, glowing at the tip")
B.unit("ancient_oak", "Ancient Oak", 6, 5, 7, ["regeneration"], "When summoned: Gain 1 mana gem.",
       [ab("on_summon", gem())], "rare", "a huge old oak with a face in its bark", subtypes=["treant"])
B.spell("bark_wall", "Bark Wall", 2, "fast", "Grant an ally +1|+3.", [perm("chosen", 1, 3)], "common",
        "a wall of thick bark rising around a warrior", target="ally_unit")
B.unit("ringwood_ent", "Ringwood Ent", 8, 8, 8, ["overwhelm"], "When summoned: Grant me +2|+2 for each Ring.",
       [ab("on_summon", perm("self", {"mul": [RINGS, 2]}, {"mul": [RINGS, 2]}))], "rare",
       "a giant walking tree whose trunk shows hundreds of rings", subtypes=["treant"])
B.unit("heartwood_titan", "Heartwood Titan", 10, 10, 10, ["overwhelm", "regeneration"], "", [], "epic",
       "a mountain-sized tree giant with a glowing heart of amber", subtypes=["treant"])
B.spell("grove_awakening", "Grove Awakening", 5, "slow", "Gain 2 mana gems. Refill 2 mana.",
        [gem(2), op("refill_mana", amount=2)], "epic", "a whole grove of trees opening their eyes at dawn")
B.champion_spell("root_song", "Root Song", 3, "slow", "Gain 1 mana gem. Grant an ally +2|+2.",
                 [gem(), perm("chosen", 2, 2)], "the druid singing as roots rise from the earth around her",
                 target="ally_unit")
B.unit("sprout", "Sprout", 1, 1, 2, [], "When summoned: Draw 1 if you have 8 or more mana gems.",
       [ab("on_summon", draw(1), cond=cmp(GEMS, ">=", 8))], "common", "a tiny walking sprout with two leaves",
       support=True, subtypes=["treant"])
B.unit("thorn_ring_druid", "Thorn-Ring Druid", 3, 2, 4, [], "When summoned: Refill 2 mana.",
       [ab("on_summon", op("refill_mana", amount=2))], "common", "a druid with a crown of thorns and berries",
       support=True)
B.spell("deep_roots", "Deep Roots", 4, "slow", "Gain 1 mana gem. Grant all allies +0|+2.",
        [gem(), perm("all_allies", 0, 2)], "rare", "roots wrapping around the feet of a line of warriors",
        support=True)
B.unit("moss_giant", "Moss Giant", 7, 7, 7, [], "When summoned: Gain 1 mana gem.", [ab("on_summon", gem())],
       "rare", "a giant covered in thick green moss and mushrooms", support=True, subtypes=["giant"])
ch.deck = {X + "grenna": 2, X + "root_song": 2, X + "root_tender": 2, X + "seedling_druid": 2,
           X + "world_root_shoot": 2, X + "ancient_oak": 2, X + "bark_wall": 2, X + "ringwood_ent": 2,
           X + "sprout": 2, X + "thorn_ring_druid": 2}
ch.reward_cards = [X + "heartwood_titan", X + "grove_awakening", X + "moss_giant"]
ch.stars = {
    1: S("Seed of the Root", "Game Start: Add 1 mana gem toward my level-up. Create a World-Root Shoot in hand.",
         gs(ctr("gems_gained", 1), create(X + "world_root_shoot"))),
    2: S("Rich Soil", "Game Start: Gain 1 mana gem and create a Bark Wall in hand.",
         gs(gem(), create(X + "bark_wall"))),
    3: S("Ancient Growth", "Game Start: Add 2 mana gems toward my level-up. Create 2 World-Root Shoots in hand.",
         gs(ctr("gems_gained", 2), create(X + "world_root_shoot", 2))),
    4: S("Year Upon Year", "Round Start: If you have 10 mana gems, gain a Ring.",
         rs(gem(), cond=cmp(GEMS, ">=", 10))),
    5: S("Shade of the Root", "Round Start: If you have 10 mana gems, grant all allies +1|+1.",
         rs(perm("all_allies", 1, 1), cond=cmp(GEMS, ">=", 10))),
    6: S("Three Rings", "With 3 Rings, you win.", *ring_win(3, "Three Rings")),
}
ch.sig = ("Root-Mother's Staff", 0, 3, ["regeneration"])
ch.relic = ("Amber Seed", "When you play a card that costs 6 or more, gain 1 mana gem.",
            [ab("card_played", gem(), cond=cmp({"event_cost": True}, ">=", 6))])
ch.mark3 = ("Mark of the World-Root", "Every ring is a year, and every year is a victory.",
            "Round End: If you have 8 or more mana gems, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(GEMS, ">=", 8))])
ch.mark6 = ("Mark of the Last Ring", "The forest remembers every year.",
            "When summoned: Your allies get +1|+1 for each Ring.",
            [ab("ally_summoned", perm("event_unit", RINGS, RINGS))])
ch.item = dict(slug="root_knot", name="Root Knot", rarity="rare", slots=["unit"],
               text="When summoned: Refill 1 mana.", look="a twisted knot of living root bound with green thread",
               arch="engine", abilities=[ab("on_summon", op("refill_mana", amount=1))])
ch.level_items = [(X + "root_tender", "base:item_padded_vest", "Your Root Tenders start with Padded Vest (+0|+3)"),
                  (X + "world_root_shoot", "base:item_insight_rune", "Your World-Root Shoots start with Insight Rune"),
                  (X + "ancient_oak", "base:item_lean_build", "Your Ancient Oaks start with Lean Build (cost 1 less)"),
                  (X + "seedling_druid", "base:item_whetstone", "Your Seedling Druids start with Whetstone (+2|+0)"),
                  (X + "ringwood_ent", "base:item_lean_build", "Your Ringwood Ents start with Lean Build (cost 1 less)")]
ch.story = [("The Rotten Root", "One root of the World-Root has rotted, and the rot runs through {adventure}.",
             "Rowanne cut it away and planted a seed. The root grew back in a single night."),
            ("The Woodcutters", "Woodcutters in {adventure} have started cutting the oldest trees.",
             "Rowanne asked them to stop. The trees asked less politely."),
            ("The Dry Year", "No rain has fallen over {adventure} all year, and the forest is thirsty.",
             "Rowanne sent the roots deeper. They found a river under the mountains."),
            ("The Last Ring", "The World-Root's last ring will grow in {adventure}, they say, at the end of the world.",
             "Rowanne found the place and planted a sapling there. The world can wait a while longer.")]
ch.look = ("an old druid woman with bark-like skin, mossy grey hair and a long staff that roots into the ground",
           "a gigantic ancient tree whose roots cover a whole valley")
ch.final_look = "the druid grown into a living tree as tall as a tower, its roots spreading through the whole forest"
ch.star_motif = "tree rings around a small green sprout"
ch.relic_look = "a seed of golden amber with a tiny tree inside it"

# =====================================================================================================================
# 26. Fen Barrowby and Bramble (Thornwild): Companion, Bramble the badger keeps his growth for the whole adventure.
# =====================================================================================================================
GROWTH = C("bramble_growth", "adventure")
B.keyword("companion", "Companion", "When summoned: Grant me +1|+1 for each time Bramble has been fed this adventure.",
          [ab("on_summon", perm("self", GROWTH, GROWTH))],
          glyph="a badger's paw print beside a boot print", look="regrowth", ai_value=0.8)
CP = X + "companion"


def feed(n=1):
    """Feed Bramble: your Companions grow now, and the growth is remembered for the rest of the adventure."""
    return [perm("all_allies", n, n, with_keyword=CP), ctr("bramble_growth", n, scope="adventure"),
            ctr("bramble_fed", n)]


ch = B.champion("fen", "Fen Barrowby and Bramble", "Barrowby", TW, "Barrowby Hedge",
                "Fen is a hedge-warden of the Thornwild, and Bramble is his badger. Fen is small and Bramble is not, "
                "and Bramble gets a little bigger after every adventure.",
                "midrange", ["growth", "engine"], "beginner", ["empower", "swarm"], "hunter", "claw")
B.form("fen", "Fen Barrowby", 2, 1, 3, [],
       "When summoned: Summon Bramble. Level up: Feed Bramble 3 times.",
       [ab("on_summon", summon(X + "bramble"))],
       "a small hedge-warden boy with a walking stick, a big grey badger at his side",
       level_up=lu("bramble_fed", 3, "fen_2"))
B.form("fen_2", "Fen, Hedge-Warden", 2, 2, 4, [],
       "When summoned: Summon Bramble. Round End: Feed Bramble (your Companions get +1|+1, kept for the adventure). "
       "Level up: Feed Bramble 7 times.",
       [ab("on_summon", summon(X + "bramble")), re_(feed())],
       "the hedge-warden riding on the back of the badger through a thorny hedge",
       level_up=lu("bramble_fed", 7, "fen_3"))
B.form("fen_3", "Fen and Bramble, Wardens of the Hedge", 4, 4, 5, ["challenger"],
       "When summoned: Summon Bramble. Round End: Feed Bramble twice. Your Companions have Overwhelm.",
       [ab("on_summon", summon(X + "bramble")), re_(feed(2)),
        rs(grant("all_allies", "overwhelm", with_keyword=CP))],
       "the hedge-warden and a huge badger standing back to back in a ring of thorns")
B.unit("bramble", "Bramble", 2, 2, 2, [CP, "tough"], "", [], "common",
       "a big grey badger with a scar across its nose and a leaf stuck to its ear", token=True, subtypes=["beast"])
B.spell("badger_treat", "Badger Treat", 1, "burst", "Feed Bramble (your Companions get +1|+1, kept for the "
        "adventure). Draw 1.", feed() + [draw(1)], "common", "a juicy beetle on a leaf held out to a badger", kw=[CP])
B.unit("hedge_hare", "Hedge Hare", 1, 2, 1, [], "When summoned: Feed Bramble.", [ab("on_summon", feed())], "common",
       "a quick brown hare darting out of a hedge", subtypes=["beast"])
B.spell("honeycomb", "Honeycomb", 2, "fast", "Feed Bramble twice.", feed(2), "common",
        "a dripping honeycomb stolen from a wild hive", kw=[CP])
B.unit("village_dog", "Village Dog", 3, 3, 3, [], "When summoned: Grant an ally with Companion +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1, with_keyword=CP))], "common",
       "a scruffy village dog wagging its tail", subtypes=["beast"])
B.unit("thicket_guard", "Thicket Guard", 4, 3, 6, ["tough"], "", [], "common",
       "a hedge-warden in a cloak of woven thorns", subtypes=["hunter"])
B.spell("hedge_path", "Hedge Path", 2, "burst", "Grant an ally +1|+1. Draw 1.", [perm("chosen", 1, 1), draw(1)],
        "common", "a secret path through a thorny hedge", target="ally_unit")
B.unit("old_brock", "Old Brock", 5, 4, 5, [CP], "When summoned: Feed Bramble.", [ab("on_summon", feed())], "epic",
       "an ancient white-faced badger, the grandfather of all badgers", subtypes=["beast"])
B.spell("feast_of_acorns", "Feast of Acorns", 4, "slow", "Feed Bramble 3 times.", feed(3), "epic",
        "a huge pile of acorns spilling from a sack", kw=[CP])
B.champion_spell("fens_satchel", "Fen's Satchel", 2, "burst", "Feed Bramble. Draw 1. Grant an ally +0|+2.",
                 feed() + [draw(1), perm("chosen", 0, 2)], "a battered leather satchel full of treats and string",
                 target="ally_unit")
B.unit("burrow_kit", "Burrow Kit", 1, 1, 2, [CP], "", [], "common", "a young badger poking out of a burrow",
       support=True, subtypes=["beast"])
B.spell("acorn_cache", "Acorn Cache", 1, "burst", "Feed Bramble. Refill 1 mana.", feed() + [op("refill_mana", amount=1)],
        "common", "a hollow log stuffed with acorns", kw=[CP], support=True)
B.unit("hedge_warden", "Hedge Warden", 3, 3, 3, [], "When summoned: Feed Bramble.", [ab("on_summon", feed())], "rare",
       "a warden trimming a hedge with a big curved knife", support=True, subtypes=["hunter"])
B.spell("protect_the_den", "Protect the Den", 3, "fast", "Grant all allies +0|+2. Grant your Companions Tough.",
        [perm("all_allies", 0, 2), grant("all_allies", "tough", with_keyword=CP)], "rare",
        "a badger standing guard in front of its den", support=True)
ch.deck = {X + "fen": 2, X + "fens_satchel": 2, X + "badger_treat": 2, X + "hedge_hare": 2, X + "honeycomb": 2,
           X + "village_dog": 2, X + "thicket_guard": 2, X + "hedge_path": 2, X + "burrow_kit": 2,
           X + "acorn_cache": 2}
ch.reward_cards = [X + "old_brock", X + "feast_of_acorns", X + "hedge_warden"]
ch.stars = {
    1: S("Pocket Snacks", "Game Start: Add 1 feeding toward my level-up. Create a Badger Treat in hand.",
         gs(ctr("bramble_fed", 1), create(X + "badger_treat"))),
    2: S("Well Fed", "Game Start: Gain 1 mana gem and create a Honeycomb in hand.",
         gs(gem(), create(X + "honeycomb"))),
    3: S("Picnic Basket", "Game Start: Add 2 feedings toward my level-up. Create 2 Badger Treats in hand.",
         gs(ctr("bramble_fed", 2), create(X + "badger_treat", 2))),
    4: S("Dig In", "When an ally with Companion attacks, Feed Bramble.",
         ab("ally_attacks", feed(), cond=has_kw(CP))),
    5: S("Old Friends", "Round Start: Grant all allies +1|+1 this round for every 5 times Bramble was fed this "
         "adventure.", rs(temp("all_allies", {"div": [GROWTH, 5]}, {"div": [GROWTH, 5]}))),
    6: S("Best Friends Forever", "When you summon an ally with Companion, it gets its Companion growth again, and "
         "Overwhelm.", ab("ally_summoned", perm("event_unit", GROWTH, GROWTH), grant("event_unit", "overwhelm"),
                          cond=has_kw(CP))),
}
ch.sig = ("Fen's Walking Stick", 1, 1, ["challenger"])
ch.relic = ("Bramble's Collar", "When you summon an ally with Companion, grant it Tough.",
            [ab("ally_summoned", grant("event_unit", "tough"), cond=has_kw(CP))])
ch.mark3 = ("Mark of the Hedge", "Every hedge in the Thornwild knows his whistle.",
            "Round End: If you fed Bramble this battle, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(C("bramble_fed"), ">=", 1))])
ch.mark6 = ("Mark of the Badger", "Bramble always gets the biggest share.",
            "Round Start: Feed Bramble.", [rs(feed())])
ch.item = dict(slug="badger_bell", name="Badger Bell", rarity="rare", slots=["unit"],
               text="When summoned: Feed Bramble (your Companions get +1|+1, kept for the adventure).",
               look="a little brass bell on a leather badger collar", arch="empower",
               abilities=[ab("on_summon", feed())])
ch.level_items = [(X + "hedge_hare", "base:item_padded_vest", "Your Hedge Hares start with Padded Vest (+0|+3)"),
                  (X + "badger_treat", "base:item_insight_rune", "Your Badger Treats start with Insight Rune"),
                  (X + "village_dog", "base:item_whetstone", "Your Village Dogs start with Whetstone (+2|+0)"),
                  (X + "honeycomb", "base:item_thrift_rune", "Your Honeycombs start with Thrift Rune (cost 1 less)"),
                  (X + "thicket_guard", "base:item_whetstone", "Your Thicket Guards start with Whetstone (+2|+0)")]
ch.story = [("The Lost Badger", "Bramble chased a fox into {adventure} and has not come back.",
             "Fen found him asleep in the fox's den. The fox was asleep on top of him."),
            ("The Honey Thieves", "Someone in {adventure} is stealing honey from the hedge hives.",
             "It was Bramble. Fen paid the beekeepers back, one jar at a time."),
            ("The Badger Fair", "The biggest badger in the Thornwild is chosen at the fair in {adventure}.",
             "Bramble won. He ate the prize ribbon on the way home."),
            ("The Great Hedge", "The Great Hedge that guards the Thornwild has a gap in {adventure}.",
             "Fen planted it shut. Bramble dug a small tunnel under it, just for the two of them.")]
ch.look = ("a small cheerful hedge-warden boy with a green hood and a walking stick, beside a very large grey badger",
           "a thick thorny hedge with a hidden badger den among the roots")
ch.final_look = "the hedge-warden and a huge badger standing back to back in a ring of thorns"
ch.star_motif = "a badger paw print in a ring of thorns"
ch.relic_look = "a worn leather badger collar with a little brass bell"

# =====================================================================================================================
# 27. Mother Morel (Thornwild): Sporeburst, units that split into Spores when they die.
# =====================================================================================================================
SPORE = X + "spore"
B.keyword("sporeburst", "Sporeburst", "When I die: Summon 2 Spores.",
          [ab("on_death", summon(SPORE, 2), ctr("spores", 2))],
          glyph="a mushroom cap bursting into a cloud of spores", look="decay", ai_value=1.0)
SB = X + "sporeburst"
IS_SPORE = cond("event_card_is", card=SPORE)
ch = B.champion("morel", "Mother Morel", "Mother", TW, "the Rotwood",
                "Mother Morel lives where the Thornwild rots, and she likes it there. Nothing that dies in the "
                "Rotwood stays dead. It comes back as mushrooms, which is better.",
                "midrange", ["death", "swarm"], "intermediate", ["death", "swarm"], "witch", "maw")
B.form("morel", "Mother Morel", 3, 3, 3, [SB],
       "When another ally dies: Grant me +1|+1. Level up: 5 Spores.",
       [ab("ally_dies", perm("self", 1, 1), cond=OTHER)],
       "a hunched old woman with a mushroom-cap hat, spores drifting from her basket",
       level_up=lu("spores", 5, "morel_2"))
B.form("morel_2", "Morel, Mother of Spores", 3, 3, 4, [SB],
       "When you summon a Spore: Grant it +1|+1. Level up: 12 Spores.",
       [ab("ally_summoned", perm("event_unit", 1, 1), cond=IS_SPORE)],
       "the old woman with glowing mushrooms growing all over her cloak",
       level_up=lu("spores", 12, "morel_3"))
B.form("morel_3", "Morel, the Rotwood", 5, 5, 6, [SB],
       "When you summon a Spore: Grant it +2|+2. Round End: Summon a Spore.",
       [ab("ally_summoned", perm("event_unit", 2, 2), cond=IS_SPORE), re_(summon(SPORE), ctr("spores"))],
       "the old woman sitting on a throne of giant glowing mushrooms in a rotting forest")
B.unit("spore", "Spore", 1, 2, 2, [], "", [], "common", "a little round glowing spore with tiny legs", token=True,
       subtypes=["vermin"])
B.unit("puffball", "Puffball", 1, 1, 2, [SB], "", [], "common", "a round white puffball mushroom with a grumpy face",
       subtypes=["treant"])
B.unit("mycelium_crawler", "Mycelium Crawler", 2, 3, 2, [SB], "", [], "common",
       "a creeping beetle covered in white fungal threads", subtypes=["vermin"])
B.unit("toadstool_guard", "Toadstool Guard", 3, 3, 4, [SB], "", [], "common",
       "a guard with a red spotted toadstool for a shield", subtypes=["treant"])
B.unit("rot_feeder", "Rot Feeder", 2, 2, 3, [], "When another ally dies: Grant me +1|+1.",
       [ab("ally_dies", perm("self", 1, 1), cond=OTHER)], "common", "a beetle the size of a dog chewing rotten wood",
       subtypes=["vermin"])
B.spell("spore_cloud", "Spore Cloud", 2, "fast", "Summon 2 Spores.", [summon(SPORE, 2), ctr("spores", 2)], "common",
        "a cloud of glowing spores drifting over a battlefield")
B.spell("decompose", "Decompose", 3, "slow", "Kill an ally. Draw 2 and summon 2 Spores.",
        [op("kill", target="chosen"), draw(2), summon(SPORE, 2), ctr("spores", 2)], "rare",
        "a fallen warrior sinking into a bed of mushrooms", target="ally_unit")
B.unit("great_fungus", "Great Fungus", 6, 5, 6, [SB], "When summoned: Summon 2 Spores.",
       [ab("on_summon", summon(SPORE, 2), ctr("spores", 2))], "epic", "a huge mushroom with a cave of spores under it",
       subtypes=["treant"])
B.spell("bloom_of_rot", "Bloom of Rot", 5, "slow", "Grant all allies Sporeburst and +1|+1.",
        [grant("all_allies", SB), perm("all_allies", 1, 1)], "epic", "a whole army sprouting glowing mushrooms")
B.champion_spell("morels_blessing", "Morel's Blessing", 2, "burst", "Grant an ally Sporeburst. Summon a Spore.",
                 [grant("chosen", SB), summon(SPORE), ctr("spores")],
                 "the old woman blowing a cloud of spores over a warrior", target="ally_unit")
B.unit("gloom_cap", "Gloom Cap", 2, 1, 3, [SB], "When summoned: Summon a Spore.",
       [ab("on_summon", summon(SPORE), ctr("spores"))], "common", "a dark purple mushroom glowing faintly",
       support=True, subtypes=["treant"])
B.spell("rich_compost", "Rich Compost", 1, "burst", "Grant an ally +1|+1 and Sporeburst.",
        [perm("chosen", 1, 1), grant("chosen", SB)], "common",
        "a steaming heap of compost with mushrooms sprouting", target="ally_unit", support=True)
B.unit("shelf_fungus_knight", "Shelf Fungus Knight", 4, 3, 5, [SB, "tough"], "", [], "rare",
       "a knight whose armour is made of layered shelf fungus", support=True, subtypes=["knight"])
B.spell("rot_and_return", "Rot and Return", 4, "fast", "Deal 3 to an enemy. Summon 2 Spores.",
        [dmg("chosen", 3), summon(SPORE, 2), ctr("spores", 2)], "rare",
        "mushrooms erupting under a monster's feet", target="enemy_unit", support=True)
ch.deck = {X + "morel": 2, X + "morels_blessing": 2, X + "puffball": 2, X + "mycelium_crawler": 2,
           X + "toadstool_guard": 2, X + "rot_feeder": 2, X + "spore_cloud": 2, X + "shelf_fungus_knight": 2,
           X + "gloom_cap": 2, X + "rich_compost": 2}
ch.reward_cards = [X + "great_fungus", X + "bloom_of_rot", X + "decompose"]
ch.stars = {
    1: S("Damp Earth", "Game Start: Add 2 Spores toward my level-up. Create a Spore Cloud in hand.",
         gs(ctr("spores", 2), create(X + "spore_cloud"))),
    2: S("Mushroom Basket", "Game Start: Gain 1 mana gem and create a Puffball in hand.",
         gs(gem(), create(X + "puffball"))),
    3: S("Fairy Ring", "Game Start: Add 3 Spores toward my level-up. Create 2 Spore Clouds in hand.",
         gs(ctr("spores", 3), create(X + "spore_cloud", 2))),
    4: S("Nothing Wasted", "When an ally dies, grant a random ally +1|+1.",
         ab("ally_dies", perm("random_ally", 1, 1))),
    5: S("Spore Swarm", "When you summon a Spore, grant all allies +1|+0 this round.",
         ab("ally_summoned", temp("all_allies", 1, 0), cond=IS_SPORE)),
    6: S("The Rotwood Rises", "Round Start: Grant all allies Sporeburst. When you summon an ally, grant it Sporeburst.",
         rs(grant("all_allies", SB)), ab("ally_summoned", grant("event_unit", SB))),
}
ch.sig = ("Mushroom Cap Hat", 1, 2, ["regeneration"])
ch.relic = ("Spore Lantern", "When an ally with Sporeburst is summoned, summon a Spore.",
            [ab("ally_summoned", summon(SPORE), ctr("spores"), cond=has_kw(SB))])
ch.mark3 = ("Mark of the Rotwood", "Nothing in the Rotwood stays dead.",
            "When an ally dies, summon a Spore.",
            [{'trigger': 'ally_dies', 'effects': [{'op': 'summon', 'card': 'expansion1:spore', 'count': 1}]}])
ch.mark6 = ("Mark of the Fairy Ring", "The ring grows wider every night.",
            "Round End: Summon 2 Spores.", [re_(summon(SPORE, 2), ctr("spores", 2))])
ch.item = dict(slug="spore_pouch", name="Spore Pouch", rarity="rare", slots=["unit"],
               text="When I die: Summon a Spore.", look="a little cloth pouch leaking glowing spores",
               arch="engine", abilities=[ab("on_death", summon(SPORE), ctr("spores"))])
ch.level_items = [(X + "puffball", "base:item_padded_vest", "Your Puffballs start with Padded Vest (+0|+3)"),
                  (X + "spore_cloud", "base:item_insight_rune", "Your Spore Clouds start with Insight Rune"),
                  (X + "mycelium_crawler", "base:item_whetstone", "Your Mycelium Crawlers start with Whetstone (+2|+0)"),
                  (X + "decompose", "base:item_thrift_rune", "Your Decomposes start with Thrift Rune (cost 1 less)"),
                  (X + "toadstool_guard", "base:item_whetstone", "Your Toadstool Guards start with Whetstone (+2|+0)")]
ch.story = [("The Clean Forest", "Someone in {adventure} is burning every mushroom in the forest.",
             "Mother Morel grew them back faster. The burner gave up and became a mushroom farmer."),
            ("The Hungry Village", "A village in {adventure} has nothing left to eat this winter.",
             "Morel left a basket of mushrooms on every doorstep. They were the good kind, mostly."),
            ("The Fungus King", "A fungus in {adventure} has grown so big it calls itself a king.",
             "Morel had a quiet word with it. It is a fungus duke now, and much happier."),
            ("The Great Rot", "The oldest dead tree in the Thornwild has fallen in {adventure}.",
             "Morel sat with it all night. By morning it was a whole forest of mushrooms.")]
ch.look = ("a hunched old woman with a wide mushroom-cap hat, a basket of glowing fungi and spores drifting around her",
           "a rotting forest full of huge glowing mushrooms and drifting spores")
ch.final_look = "the old woman sitting on a throne of giant glowing mushrooms in a rotting forest"
ch.star_motif = "a mushroom bursting into spores"
ch.relic_look = "a small lantern full of glowing drifting spores"

# =====================================================================================================================
# General cards (reward pool) and support cards 5-8.
# =====================================================================================================================
B.use("grenna")
B.unit("acorn_sprite", "Acorn Sprite", 2, 2, 3, [], "When summoned: Refill 1 mana.",
       [ab("on_summon", op("refill_mana", amount=1))], "common", "a tiny sprite wearing an acorn cap", general=True)
B.spell("overgrowth", "Overgrowth", 4, "slow", "Gain 1 mana gem. Grant an ally +2|+2.", [gem(), perm("chosen", 2, 2)],
        "rare", "vines and flowers bursting over a ruined wall", target="ally_unit", general=True)
B.use("fen")
B.unit("hedgehog_scout", "Hedgehog Scout", 1, 1, 2, ["tough"], "", [], "common",
       "a hedgehog with a tiny backpack", general=True, subtypes=["beast"])
B.spell("call_of_the_wild", "Call of the Wild", 3, "fast", "Grant an ally +2|+2. Draw 1 if you have a Beast.",
        [perm("chosen", 2, 2), when(draw(1), cmp({"subtype_count": "beast"}, ">=", 1))], "common",
        "a howl echoing through a moonlit forest", target="ally_unit", general=True)
B.use("morel")
B.unit("fungal_shambler", "Fungal Shambler", 3, 3, 3, [], "When I die: Summon a Spore.",
       [ab("on_death", summon(SPORE))], "common", "a shambling heap of mushrooms and moss", general=True,
       subtypes=["treant"])
B.spell("creeping_mould", "Creeping Mould", 2, "fast", "Grant an enemy -2|-0 this round. Summon a Spore.",
        [temp("chosen", -2, 0), summon(SPORE)], "common", "grey mould creeping over a soldier's armour",
        target="enemy_unit", general=True)

B.use("grenna")
B.unit("bark_skin_elder", "Bark-Skin Elder", 4, 3, 6, [], "When summoned: Gain 1 mana gem if you have 6 or less.",
       [ab("on_summon", gem(), cond=cmp(GEMS, "<=", 6))], "common", "an old druid whose skin has turned to bark",
       support=True)
B.spell("rings_of_age", "Rings of Age", 2, "burst", "Grant an ally +1|+1 for each Ring. Draw 1.",
        [perm("chosen", RINGS, RINGS), draw(1)], "common", "a slice of an ancient tree glowing ring by ring",
        target="ally_unit", support=True)
B.unit("forest_colossus", "Forest Colossus", 9, 9, 9, ["overwhelm"], "When summoned: Gain 1 mana gem.",
       [ab("on_summon", gem())], "rare", "a colossus of trees and rock walking through the canopy", support=True,
       subtypes=["treant"])
B.spell("seasons_turn", "Season's Turn", 6, "slow", "Gain 2 mana gems. Draw 2.", [gem(2), draw(2)], "rare",
        "a forest turning from winter to spring in a single breath", support=True)
B.use("fen")
B.unit("berry_picker", "Berry Picker", 2, 2, 2, [], "When summoned: Feed Bramble.", [ab("on_summon", feed())],
       "common", "a girl with a basket of red berries", support=True)
B.spell("good_boy", "Good Boy", 2, "fast", "Grant an ally with Companion +2|+2 this round. Feed Bramble.",
        [temp("all_allies", 2, 2, with_keyword=CP)] + feed(), "common", "a boy scratching a happy badger behind the ears",
        kw=[CP], support=True)
B.unit("wild_sow", "Wild Sow", 4, 4, 4, [CP], "", [], "rare", "a huge bristly wild pig snorting in the leaves",
       support=True, subtypes=["beast"])
B.spell("hedge_feast", "Hedge Feast", 5, "slow", "Feed Bramble twice. Grant all allies +1|+1.",
        feed(2) + [perm("all_allies", 1, 1)], "rare", "a feast of berries and nuts spread on a mossy log",
        kw=[CP], support=True)
B.use("morel")
B.unit("spore_mother", "Spore Mother", 3, 2, 3, [SB], "When summoned: Grant your Spores +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1, with_subtype="vermin"))], "common",
       "a fat mushroom covered in baby spores", support=True, subtypes=["treant"])
B.spell("spore_burst", "Spore Burst", 1, "burst", "Kill an ally. Draw 2 and summon a Spore.",
        [op("kill", target="chosen"), draw(2), summon(SPORE), ctr("spores")], "common", "a mushroom popping in a puff of spores",
        target="ally_unit", support=True)
B.unit("rotwood_hulk", "Rotwood Hulk", 6, 6, 6, [SB, "overwhelm"], "", [], "rare",
       "a hulking rotten tree trunk walking on mushroom legs", support=True, subtypes=["treant"])
B.spell("mycelial_web", "Mycelial Web", 4, "slow", "Summon 3 Spores. Grant them +1|+0.",
        [summon(SPORE, 3), ctr("spores", 3), perm("all_allies", 1, 0, with_subtype="vermin")], "rare",
        "glowing fungal threads spreading across the forest floor", support=True)
