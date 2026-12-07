"""Batch 3a of the 63 new champions: Gearhaven (Ambrel, Pell, Vosk). Every piece of each kit lives in its champion's
block below (see core.py). Engine words: counter different_cards (Exhibit) and op iterate (Prototype)
(tests/suites/champions63_engine3.gd)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b4")
X = "expansion1:"
GH = "Gearhaven"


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


def conjure(max_cost=None, card_type=None):
    kw = {}
    if card_type:
        kw["card_type"] = card_type
    if max_cost is not None:
        kw["max_cost"] = max_cost
    return op("conjure", **kw)


def has_kw(k):
    return cond("event_unit_has_keyword", keyword=k)


# =====================================================================================================================
# 19. Curator Ambrel Quist (Gearhaven): Exhibit, counts the different cards you played this battle. WIN at 12.
# =====================================================================================================================
DC = C("different_cards")
B.keyword("exhibit", "Exhibit", "When summoned: Grant me +1|+1 for every 4 different cards you have played.",
          [ab("on_summon", perm("self", {"div": [DC, 4]}, {"div": [DC, 4]}))],
          glyph="a small brass display case with a glowing curio inside", look="gilded", ai_value=0.6)
EX = X + "exhibit"
WIN_EX = ab("card_played", op("win_game", reason="Ambrel's collection is complete"), cond=cmp(DC, ">=", 12))
ch = B.champion("ambrel", "Curator Ambrel Quist", "Curator", GH, "the Clockwork Museum",
                "Ambrel keeps the Clockwork Museum of Gearhaven, where no two exhibits are alike. She wants one of "
                "everything, and she has a very long list.",
                "combo", ["engine", "alt_win"], "expert", ["engine", "spells"], "inventor", "gear")
B.form("ambrel", "Curator Ambrel Quist", 3, 2, 4, [EX],
       "Round Start: Conjure a card that costs 2 or less. Level up: Play 6 different cards.",
       [rs(conjure(2))],
       "a neat older woman in a brass-buttoned coat holding a magnifying lens up to a ticking curio",
       level_up=lu("different_cards", 6, "ambrel_2"))
B.form("ambrel_2", "Ambrel, Keeper of Wonders", 3, 3, 5, [EX],
       "Round Start: Conjure a card that costs 3 or less. When you play a card: If you have played 12 different "
       "cards, you win. Level up: Play 9 different cards.",
       [rs(conjure(3)), WIN_EX],
       "the curator walking a gallery of glass cases, each holding a different glowing wonder",
       level_up=lu("different_cards", 9, "ambrel_3"))
B.form("ambrel_3", "Ambrel, the Grand Collection", 4, 4, 6, [EX],
       "Round Start: Conjure 2 cards that cost 3 or less. When you play a card: If you have played 12 different cards, "
       "you win.",
       [rs(conjure(3), conjure(3)), WIN_EX],
       "the curator at the centre of a vast domed museum, thousands of curios floating around her")
B.unit("curio_seeker", "Curio Seeker", 1, 1, 2, [], "When summoned: Conjure a card that costs 1.",
       [ab("on_summon", conjure(1))], "common", "a small boy with a satchel full of odd brass trinkets",
       subtypes=["inventor"])
B.unit("clockwork_docent", "Clockwork Docent", 2, 2, 3, [EX], "", [], "common",
       "a polite clockwork guide pointing at a museum display", subtypes=["construct"])
B.spell("catalogue", "Catalogue", 1, "burst", "Conjure a spell that costs 2 or less.", [conjure(2, "spell")], "common",
        "an index card drawer sliding open with a soft glow")
B.unit("gallery_guard", "Gallery Guard", 3, 2, 5, ["tough"], "When summoned: Draw 1 if you have played 4 or more "
       "different cards.", [ab("on_summon", draw(1), cond=cmp(DC, ">=", 4))], "common",
       "a stout guard in a brass helmet standing before a velvet rope", subtypes=["soldier"])
B.spell("travelling_exhibit", "Travelling Exhibit", 3, "slow", "Conjure 2 cards that cost 3 or less.",
        [conjure(3), conjure(3)], "rare", "a wagon of glass cases rolling into a town square")
B.unit("museum_automaton", "Museum Automaton", 4, 3, 4, [EX], "When summoned: Conjure a unit that costs 3 or less.",
       [ab("on_summon", conjure(3, "unit"))], "rare", "a tall brass automaton carrying a display case on its back",
       subtypes=["construct"])
B.unit("curator_golem", "Curator Golem", 6, 5, 6, [EX], "When summoned: Draw 2.",
       [ab("on_summon", draw(2))], "epic", "a huge golem whose chest is a glass cabinet of wonders",
       subtypes=["construct"])
B.spell("grand_exhibition", "Grand Exhibition", 6, "slow", "Conjure 3 cards that cost 4 or less. Draw 1.",
        [conjure(4), conjure(4), conjure(4), draw(1)], "epic", "a grand hall opening its doors to a crowd")
B.champion_spell("acquisition", "Acquisition", 2, "burst", "Conjure 2 cards that cost 2 or less.",
                 [conjure(2), conjure(2)], "the curator's gloved hand lifting a new curio from a crate")
B.unit("velvet_rope_usher", "Velvet Rope Usher", 2, 1, 4, [], "When summoned: Conjure a spell that costs 1.",
       [ab("on_summon", conjure(1, "spell"))], "common", "an usher unhooking a velvet rope with a bow", support=True)
B.spell("appraisal", "Appraisal", 2, "burst", "Draw 1. Conjure a card that costs 2 or less.",
        [draw(1), conjure(2)], "common", "a jeweller's loupe over a strange glowing gear", support=True)
B.unit("restorer", "Restorer", 3, 3, 3, [EX], "When summoned: Conjure a card that costs 2 or less.",
       [ab("on_summon", conjure(2))], "rare", "a restorer polishing an old automaton's face", support=True,
       subtypes=["inventor"])
B.spell("private_collection", "Private Collection", 4, "slow", "Conjure 3 cards that cost 3 or less.",
        [conjure(3), conjure(3), conjure(3)], "rare", "a hidden room full of rare curios behind a bookshelf",
        support=True)
ch.deck = {X + "ambrel": 2, X + "acquisition": 2, X + "curio_seeker": 2, X + "clockwork_docent": 2,
           X + "catalogue": 2, X + "gallery_guard": 2, X + "travelling_exhibit": 2, X + "museum_automaton": 2,
           X + "velvet_rope_usher": 2, X + "appraisal": 2}
ch.reward_cards = [X + "curator_golem", X + "grand_exhibition", X + "private_collection"]
ch.stars = {
    1: S("First Acquisitions", "Game Start: Add 2 different cards toward my level-up. Conjure a card that costs 2 or less.",
         gs(ctr("different_cards", 2), conjure(2))),
    2: S("Museum Pass", "Game Start: Gain 1 mana gem and conjure a spell that costs 1.",
         gs(gem(), conjure(1, "spell"))),
    3: S("Founding Donors", "Game Start: Add 4 different cards toward my level-up. Conjure 2 cards that cost 2 or less.",
         gs(ctr("different_cards", 4), conjure(2), conjure(2))),
    4: S("Hall of Curiosities", "When you play a card: If you have played 6 or more different cards, grant your "
         "champions +1|+0.",
         ab("card_played", perm("ally_champions", 1, 0), cond=cmp(DC, ">=", 6))),
    5: S("Patrons of the Museum", "When you summon an ally with Exhibit, grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=has_kw(EX))),
    6: S("One of Everything", "When you play a card: If you have played 10 different cards, you win.",
         ab("card_played", op("win_game", reason="One of Everything"), cond=cmp(DC, ">=", 10))),
}
ch.sig = ("Curator's Lens", 1, 1, ["spellshield"])
ch.relic = ("Catalogue of Wonders", "When you play your 5th different card, draw 2.",
            [ab("card_played", draw(2), cond=cmp(DC, "==", 5))])
ch.mark3 = ("Mark of the Curator", "She labels everything, even the guards.",
            "Round End: If you played 3 or more different cards this game, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(DC, ">=", 3))])
ch.mark6 = ("Mark of the Grand Collection", "No two exhibits alike, ever.",
            "When summoned: Your Exhibit allies get +1|+1 for every 4 different cards you have played.",
            [ab("ally_summoned", perm("event_unit", {"div": [DC, 4]}, {"div": [DC, 4]}), cond=has_kw(EX))])
ch.item = dict(slug="gilded_placard", name="Gilded Placard", rarity="rare", slots=["unit"],
               text="When summoned: Conjure a card that costs 2 or less.",
               look="a small gilded museum placard with an engraved number", arch="engine",
               abilities=[ab("on_summon", conjure(2))])
ch.level_items = [(X + "catalogue", "base:item_insight_rune", "Your Catalogues start with Insight Rune"),
                  (X + "curio_seeker", "base:item_padded_vest", "Your Curio Seekers start with Padded Vest (+0|+3)"),
                  (X + "travelling_exhibit", "base:item_thrift_rune", "Your Travelling Exhibits start with Thrift Rune (cost 1 less)"),
                  (X + "gallery_guard", "base:item_whetstone", "Your Gallery Guards start with Whetstone (+2|+0)"),
                  (X + "museum_automaton", "base:item_lean_build", "Your Museum Automatons start with Lean Build (cost 1 less)")]
ch.story = [("The Missing Exhibit", "A clockwork bird has gone missing from Ambrel's museum, and it was seen in {adventure}.",
             "The bird had built a nest of stolen gears. Ambrel put the whole nest on display."),
            ("The Forger", "Someone in {adventure} is selling fake curios with Ambrel's seal on them.",
             "The fakes were very good. She bought one of each for the museum anyway."),
            ("The Rival Curator", "A rival museum in {adventure} claims to own one of everything.",
             "It owned two of most things. Ambrel pointed this out, politely, in front of everyone."),
            ("The Last Wonder", "The one wonder Ambrel has never seen is kept in {adventure}.",
             "She found it, labelled it and gave it its own room. The list is shorter by one.")]
ch.look = ("a neat older woman curator with silver hair in a bun, round spectacles and a brass-buttoned coat, holding a "
           "magnifying lens", "a domed clockwork museum full of glass cases and floating curios")
ch.final_look = "the curator at the centre of a vast domed museum, thousands of curios floating around her"
ch.star_motif = "a magnifying lens over a brass gear"
ch.relic_look = "a thick catalogue book with brass corners and gear-shaped bookmarks"

# =====================================================================================================================
# 20. Pell Ratchet, Tinker (Gearhaven): Prototype units improve in your hand and deck every time you play one.
# =====================================================================================================================
B.keyword("prototype", "Prototype", "When played: Every Prototype in your hand and deck gets +1|+1.",
          [ab("on_play", op("iterate", keyword=X + "prototype", power=1, health=1))],
          glyph="a half-built brass robot with a wrench beside it", look="sparks", ai_value=0.8)
PT = X + "prototype"


def iterate(p=1, h=1):
    return op("iterate", keyword=PT, power=p, health=h)


PT_PLAYED = [has_kw(PT), OTHER]
ch = B.champion("pell", "Pell Ratchet, Tinker", "Tinker", GH, "the Ratchet Workshop",
                "Pell never finishes a machine. He builds it, watches it work, then builds a better one. Every robot "
                "in his workshop is the newest model for about a week.",
                "ramp", ["growth", "engine"], "intermediate", ["empower", "engine"], "inventor", "anvil")
B.form("pell", "Pell Ratchet", 2, 2, 3, [PT],
       "When you play another Prototype: Grant me +1|+1. Level up: Iterate 5 times.",
       [ab("card_played", perm("self", 1, 1), cond=PT_PLAYED)],
       "a young tinker with goggles and a huge wrench, a small boxy robot at his side",
       level_up=lu("iterations", 5, "pell_2"))
B.form("pell_2", "Pell, Model Two", 3, 3, 4, [PT],
       "When you play another Prototype: Grant me +1|+1 and Iterate again. Level up: Iterate 12 times.",
       [ab("card_played", perm("self", 1, 1), iterate(), cond=PT_PLAYED)],
       "the tinker riding on the shoulder of a bigger, better robot",
       level_up=lu("iterations", 12, "pell_3"))
B.form("pell_3", "Pell, the Final Model", 5, 5, 6, [PT, "overwhelm"],
       "When you play another Prototype: Iterate twice and grant your Prototype allies +1|+1.",
       [ab("card_played", iterate(), iterate(), perm("all_allies", 1, 1, with_keyword=PT), cond=PT_PLAYED)],
       "the tinker in the cockpit of a gleaming giant robot, blueprints flying around him")
B.unit("sprocket_mk1", "Sprocket Mk I", 1, 1, 2, [PT], "", [], "common", "a tiny wind-up robot with a single wheel",
       subtypes=["construct"])
B.unit("gear_hound", "Gear Hound", 2, 2, 2, [PT], "", [], "common", "a robot dog made of gears and springs",
       subtypes=["construct"])
B.unit("steam_walker", "Steam Walker", 3, 3, 3, [PT], "", [], "common", "a two-legged steam robot puffing smoke",
       subtypes=["construct"])
B.unit("iron_tinker", "Iron Tinker", 2, 1, 3, [], "When summoned: Iterate (your Prototypes get +1|+1).",
       [ab("on_summon", iterate())], "common", "a tinker in a leather apron tightening bolts on a robot",
       subtypes=["inventor"])
B.spell("blueprint", "Blueprint", 1, "burst", "Iterate (your Prototypes get +1|+1). Draw 1.", [iterate(), draw(1)],
        "common", "a glowing blueprint of a robot unrolling on a table")
B.spell("test_run", "Test Run", 2, "fast", "Grant an ally +2|+1. Iterate.", [perm("chosen", 2, 1), iterate()],
        "common", "a robot taking its first wobbly steps across a workshop", target="ally_unit")
B.unit("titan_prototype", "Titan Prototype", 7, 6, 6, [PT, "overwhelm"], "", [], "epic",
       "a towering unfinished robot with scaffolding still around it", subtypes=["construct"])
B.spell("grand_unveiling", "Grand Unveiling", 5, "slow", "Iterate 3 times. Draw 2.",
        [iterate(), iterate(), iterate(), draw(2)], "epic", "a sheet pulled off a huge new machine before a crowd")
B.champion_spell("pells_workbench", "Pell's Workbench", 3, "burst", "Iterate twice. Draw 1.",
                 [iterate(), iterate(), draw(1)], "a cluttered workbench with half-built robots and sparks flying")
B.unit("cog_squire", "Cog Squire", 1, 1, 1, [PT], "When summoned: Draw 1.", [ab("on_summon", draw(1))], "common",
       "a little robot carrying a tray of cogs", support=True, subtypes=["construct"])
B.unit("scrap_collector", "Scrap Collector", 3, 2, 4, [], "When summoned: Iterate.", [ab("on_summon", iterate())],
       "common", "a tinker pulling a cart of scrap metal", support=True, subtypes=["inventor"])
B.spell("overhaul", "Overhaul", 3, "fast", "Grant an ally +2|+2. Iterate.", [perm("chosen", 2, 2), iterate()], "rare",
        "a robot being stripped down and rebuilt in a shower of sparks", target="ally_unit", support=True)
B.unit("heavy_prototype", "Heavy Prototype", 5, 5, 5, [PT, "tough"], "", [], "rare",
       "a squat armoured robot with riveted plates", support=True, subtypes=["construct"])
ch.deck = {X + "pell": 2, X + "pells_workbench": 2, X + "sprocket_mk1": 2, X + "gear_hound": 2, X + "steam_walker": 2,
           X + "iron_tinker": 2, X + "blueprint": 2, X + "test_run": 2, X + "cog_squire": 2, X + "scrap_collector": 2}
ch.reward_cards = [X + "titan_prototype", X + "grand_unveiling", X + "heavy_prototype"]
ch.stars = {
    1: S("Spare Parts", "Game Start: Add 2 Iterations toward my level-up. Iterate.", gs(ctr("iterations", 2), iterate())),
    2: S("Tool Belt", "Game Start: Gain 1 mana gem. Your Prototypes in hand and deck get +0|+1.",
         gs(gem(), iterate(0, 1))),
    3: S("Production Line", "Game Start: Add 3 Iterations toward my level-up. Iterate twice.",
         gs(ctr("iterations", 3), iterate(), iterate())),
    4: S("Rapid Prototyping", "When you play a Prototype, Iterate once more.",
         ab("card_played", iterate(), cond=has_kw(PT))),
    5: S("Field Upgrades", "When you summon a Prototype ally, grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=has_kw(PT))),
    6: S("Version Infinity", "Round Start: Iterate twice. Grant your Prototype allies Overwhelm.",
         rs(iterate(), iterate(), grant("all_allies", "overwhelm", with_keyword=PT))),
}
ch.sig = ("Pell's Goggles", 1, 2, ["tough"])
ch.relic = ("Patent Ledger", "When you play a Prototype that costs 3 or more, Iterate.",
            [ab("card_played", iterate(), cond=[has_kw(PT), cmp({"event_cost": True}, ">=", 3)])])
ch.mark3 = ("Mark of the Tinker", "Never the same robot twice.",
            "Round Start: If you have Iterated 4 or more times, grant your champions +1|+1.",
            [rs(perm("ally_champions", 1, 1), cond=cmp(C("iterations"), ">=", 4))])
ch.mark6 = ("Mark of the Final Model", "Every model is the best yet.",
            "Round End: Your Prototypes in hand and deck get +1|+0.",
            [re_(iterate(1, 0))])
ch.item = dict(slug="spare_cog", name="Spare Cog", rarity="rare", slots=["unit"],
               text="When summoned: Iterate (your Prototypes get +1|+1).", look="a shiny brass cog with a tag on a string",
               arch="empower", abilities=[ab("on_summon", iterate())])
ch.level_items = [(X + "sprocket_mk1", "base:item_padded_vest", "Your Sprocket Mk Is start with Padded Vest (+0|+3)"),
                  (X + "blueprint", "base:item_insight_rune", "Your Blueprints start with Insight Rune"),
                  (X + "gear_hound", "base:item_whetstone", "Your Gear Hounds start with Whetstone (+2|+0)"),
                  (X + "steam_walker", "base:item_lean_build", "Your Steam Walkers start with Lean Build (cost 1 less)"),
                  (X + "test_run", "base:item_thrift_rune", "Your Test Runs start with Thrift Rune (cost 1 less)")]
ch.story = [("The Stolen Blueprints", "Pell's newest blueprints were stolen and sold in {adventure}.",
             "The buyer could not read them. Pell could barely read them either, but he got them back."),
            ("The Runaway Robot", "One of Pell's robots walked out of the workshop and ended up in {adventure}.",
             "It was looking for him to show him an improvement. It was a good improvement."),
            ("The Inventors' Fair", "Every tinker in Gearhaven is showing a machine at the fair in {adventure}.",
             "Pell's machine fell apart on stage. Then it put itself back together, better. He won."),
            ("The Last Model", "Pell has drawn a robot so big that only {adventure} has room to build it.",
             "He finished it, and for once he did not want to build a better one. For a week.")]
ch.look = ("a young tinker with brass goggles on his forehead, oil-stained gloves and a huge wrench over his shoulder",
           "a cluttered workshop of half-built robots, sparks and hanging chains")
ch.final_look = "the tinker in the cockpit of a gleaming giant robot, blueprints flying around him"
ch.star_motif = "a wrench crossed over a robot head"
ch.relic_look = "a leather ledger stuffed with patents and blueprints"

# =====================================================================================================================
# 21. Vosk the Overclocker (Gearhaven): Redline, double Power this round; Stunned next Round Start unless it killed.
# =====================================================================================================================
RL = X + "redline"
B.keyword("redline", "Redline",
          "Round Start: I'm Stunned, then Redline ends. It ends early if I kill a unit.",
          [ab("round_start", stun("self"), op("remove_keyword", target="self", keyword=RL)),
           ab("on_kill", op("remove_keyword", target="self", keyword=RL))],
          glyph="a pressure gauge with its needle in the red", look="heat", ai_value=-0.5, harmful=True)


def oc(t="chosen"):
    """Overclock: double the target's Power this round, then it gets Redline."""
    return [temp(t, 0, 0) | {"power": {"stat": "power", "of": t}}, grant(t, RL), ctr("overclocks")]


ch = B.champion("vosk", "Vosk the Overclocker", "Overclocker", GH, "the Boiler Yards",
                "Vosk opens every valve and ties down every safety lever. His machines run twice as hard as anyone "
                "else's, right up until they don't.",
                "aggro", ["growth", "removal"], "intermediate", ["assault", "empower"], "inventor", "flame")
B.form("vosk", "Vosk the Overclocker", 3, 3, 4, [],
       "When I attack: Overclock me (double my Power this round; I get Redline). Level up: Overclock 3 times.",
       [ab("on_attack", oc("self"))],
       "a wild-haired engineer in a scorched apron, steam pouring from a gauntlet on his arm",
       level_up=lu("overclocks", 3, "vosk_2"))
B.form("vosk_2", "Vosk, Full Pressure", 4, 4, 4, ["quick_attack"],
       "When I attack: Overclock me and grant the other attackers +1|+0 this round. Level up: Overclock 8 times.",
       [ab("on_attack", oc("self"), temp("attacking_allies", 1, 0), temp("self", -1, 0))],
       "the engineer with every gauge on his armour pinned in the red, steam screaming from the vents",
       level_up=lu("overclocks", 8, "vosk_3"))
B.form("vosk_3", "Vosk, Meltdown", 6, 6, 6, ["quick_attack", "overwhelm"],
       "When an ally attacks: Overclock it.",
       [ab("ally_attacks", oc("event_unit"))],
       "the engineer glowing white-hot inside a cracked steam suit, the boiler yard exploding behind him")
B.spell("overclock_lever", "Redline Lever", 1, "burst", "Double an ally's Power this round. It gets Redline.", oc(), "common",
        "a hand shoving a lever past the red line on a gauge", target="ally_unit", kw=[RL])
B.unit("spark_jockey", "Spark Jockey", 2, 3, 2, ["quick_attack"], "When I attack: Overclock me.",
       [ab("on_attack", oc("self"))], "common", "a goblin-sized rider on a sparking steam bike",
       subtypes=["inventor"])
B.unit("boiler_brute", "Boiler Brute", 4, 4, 5, ["tough"], "When I kill a unit: Grant me +1|+1.",
       [ab("on_kill", perm("self", 1, 1))], "common", "a hulking worker with a boiler strapped to his back",
       subtypes=["construct"])
B.spell("emergency_valve", "Emergency Valve", 2, "fast", "Remove Redline from all allies. Grant them +0|+2 this round.",
        [op("remove_keyword", target="all_allies", keyword=RL), temp("all_allies", 0, 2)], "common",
        "a big red valve spinning open with a blast of steam")
B.unit("pressure_gauge", "Pressure Gauge", 1, 1, 3, [], "When an ally kills a unit: Grant it +1|+0.",
       [ab("ally_kills", perm("event_unit", 1, 0))], "common", "a little robot whose face is a pressure gauge",
       subtypes=["construct"])
B.spell("full_throttle", "Full Throttle", 3, "slow", "Grant all allies +2|+0 this round and Redline.",
        [temp("all_allies", 2, 0), grant("all_allies", RL)], "rare", "a row of machines charging forward in steam",
        kw=[RL])
B.unit("piston_titan", "Piston Titan", 6, 6, 6, ["overwhelm"], "When I attack: Overclock me.",
       [ab("on_attack", oc("self"))], "epic", "a giant robot with pistons for arms pounding the ground",
       subtypes=["construct"])
B.spell("meltdown", "Meltdown", 5, "slow", "Overclock an ally, then it deals damage equal to its Power to an enemy.",
        oc() + [dmg("chosen2", {"stat": "power", "of": "chosen"})], "epic",
        "a robot's core going white-hot and blasting a beam at a monster", targets=["ally_unit", "enemy_unit"], kw=[RL])
B.champion_spell("overdrive", "Overdrive", 2, "fast", "Overclock an ally. Draw 1.", oc() + [draw(1)],
                 "the engineer yanking a chain as an engine roars to life", target="ally_unit")
B.unit("steam_runner", "Steam Runner", 2, 3, 1, ["quick_attack"], "When I kill a unit: Draw 1.",
       [ab("on_kill", draw(1))], "common", "a thin fast robot with steam jets on its heels", support=True,
       subtypes=["construct"])
B.spell("coolant_flask", "Coolant Flask", 1, "burst", "Remove Redline from an ally. Grant it +1|+1.",
        [op("remove_keyword", target="chosen", keyword=RL), perm("chosen", 1, 1)], "common",
        "a glass flask of glowing blue coolant", target="ally_unit", support=True)
B.unit("turbine_knight", "Turbine Knight", 3, 3, 3, [], "When I attack: Overclock me.", [ab("on_attack", oc("self"))],
       "rare", "a knight with a spinning turbine on his back", support=True, subtypes=["knight"])
B.spell("overcharge", "Overcharge", 3, "fast", "Overclock an ally. It gets Quick Attack this round.",
        oc() + [grant("chosen", "quick_attack", "round")], "rare", "lightning crackling over a robot's fists",
        target="ally_unit", support=True)
ch.deck = {X + "vosk": 2, X + "overdrive": 2, X + "overclock_lever": 2, X + "spark_jockey": 2, X + "boiler_brute": 2,
           X + "turbine_knight": 2, X + "pressure_gauge": 2, X + "full_throttle": 2, X + "steam_runner": 2,
           X + "coolant_flask": 2}
ch.reward_cards = [X + "piston_titan", X + "meltdown", X + "emergency_valve"]
ch.stars = {
    1: S("Loose Valves", "Game Start: Add 2 Overclocks toward my level-up. Create a Redline Lever in hand.",
         gs(ctr("overclocks", 2), create(X + "overclock_lever"))),
    2: S("Oiled Gears", "Game Start: Gain 1 mana gem and create a Coolant Flask in hand.",
         gs(gem(), create(X + "coolant_flask"))),
    3: S("Tied-Down Safety", "Game Start: Add 3 Overclocks toward my level-up. Create 2 Redline Levers in hand.",
         gs(ctr("overclocks", 3), create(X + "overclock_lever", 2))),
    4: S("Burn It Hot", "Round End: Grant your allies with Redline +1|+1.",
         re_(perm("all_allies", 1, 1, with_keyword=RL))),
    5: S("Hot Streak", "When an ally kills a unit, grant it +1|+0.",
         ab("ally_kills", perm("event_unit", 1, 0))),
    6: S("Everything in the Red", "Round Start: Grant all allies Quick Attack. When an ally attacks, grant it +1|+0 "
         "this round.",
         rs(grant("all_allies", "quick_attack")), ab("ally_attacks", temp("event_unit", 1, 0))),
}
ch.sig = ("Overclock Gauntlet", 2, 0, ["quick_attack"])
ch.relic = ("Cracked Pressure Gauge", "When an ally kills a unit: Draw 1 (once a round).",
            [ab("ally_kills", draw(1), per_round=1)])
ch.mark3 = ("Mark of the Overclocker", "The red line is just a suggestion.",
            "When an ally attacks: If you have Overclocked 3 or more times, grant it +1|+1 this round.",
            [ab("ally_attacks", temp("event_unit", 1, 1), cond=cmp(C("overclocks"), ">=", 3))])
ch.mark6 = ("Mark of the Boiler Yards", "Nothing in the yards runs cool any more.",
            "Round Start: Grant your strongest ally +2|+0 and Redline.",
            [rs(perm("strongest_ally", 2, 0), grant("strongest_ally", RL))])
ch.item = dict(slug="safety_lever", name="Tied Safety Lever", rarity="rare", slots=["unit"],
               text="When I attack: Grant me +2|+0 this round.", look="a red safety lever tied down with wire",
               arch="assault", abilities=[ab("on_attack", temp("self", 2, 0))])
ch.level_items = [(X + "overclock_lever", "base:item_insight_rune", "Your Redline Levers start with Insight Rune"),
                  (X + "spark_jockey", "base:item_padded_vest", "Your Spark Jockeys start with Padded Vest (+0|+3)"),
                  (X + "boiler_brute", "base:item_whetstone", "Your Boiler Brutes start with Whetstone (+2|+0)"),
                  (X + "full_throttle", "base:item_thrift_rune", "Your Full Throttles start with Thrift Rune (cost 1 less)"),
                  (X + "pressure_gauge", "base:item_padded_vest", "Your Pressure Gauges start with Padded Vest (+0|+3)")]
ch.story = [("The Boiler Race", "The fastest steam engines in Gearhaven race through {adventure} once a year.",
             "Vosk's engine crossed the line in two pieces, both of them ahead of everyone else."),
            ("The Safety Inspector", "An inspector in {adventure} wants to seal every valve Vosk has ever opened.",
             "Vosk showed him what the valves were for. The inspector now works for Vosk."),
            ("The Frozen Engine", "An engine in {adventure} has not run for a hundred years.",
             "Vosk got it running in an afternoon. Getting it to stop took the rest of the week."),
            ("Past the Red Line", "There is a gauge in {adventure} that no one has ever pushed past the red.",
             "Vosk pushed it. The needle broke off. He keeps it on a chain round his neck.")]
ch.look = ("a wild-haired engineer with a soot-black face, a scorched apron and a huge steam gauntlet on one arm",
           "a boiler yard full of hissing pipes, red gauges and clouds of steam")
ch.final_look = "the engineer glowing white-hot inside a cracked steam suit, the boiler yard exploding behind him"
ch.star_motif = "a pressure gauge needle in the red"
ch.relic_look = "a cracked brass pressure gauge with the needle bent past the red"

# =====================================================================================================================
# General cards (reward pool) and support cards 5-8.
# =====================================================================================================================
B.use("ambrel")
B.unit("brass_tour_guide", "Brass Tour Guide", 2, 2, 2, [], "When summoned: Conjure a card that costs 2 or less.",
       [ab("on_summon", conjure(2))], "common", "a small brass robot holding a little flag for tourists", general=True,
       subtypes=["construct"])
B.spell("curiosity", "Curiosity", 2, "burst", "Draw 1. Conjure a spell that costs 1.", [draw(1), conjure(1, "spell")],
        "common", "a child pressing her nose to a glass case", general=True)
B.use("pell")
B.unit("windup_trooper", "Wind-Up Trooper", 2, 2, 3, [], "When summoned: Grant me +1|+0 if you have another "
       "Construct.", [ab("on_summon", perm("self", 1, 0), cond=cmp({"subtype_count": "construct"}, ">=", 2))],
       "common", "a toy-like soldier robot with a big key in its back", general=True, subtypes=["construct"])
B.spell("tune_up", "Tune-Up", 1, "burst", "Grant an ally +1|+2.", [perm("chosen", 1, 2)], "common",
        "an oil can dripping on a robot's knee joint", target="ally_unit", general=True)
B.use("vosk")
B.unit("boiler_imp", "Boiler Imp", 1, 2, 1, ["quick_attack"], "", [], "common",
       "a tiny smoking imp living in a boiler", general=True, subtypes=["elemental"])
B.spell("steam_blast", "Steam Blast", 2, "fast", "Deal 3 to an enemy. Grant an ally +1|+0 this round.",
        [dmg("chosen2", 3), temp("chosen", 1, 0)], "common", "a jet of scalding steam blasting from a broken pipe",
        targets=["ally_unit", "enemy_unit"], general=True)

B.use("ambrel")
B.unit("night_watchman", "Night Watchman", 2, 2, 2, [EX], "When summoned: Conjure a unit that costs 1.",
       [ab("on_summon", conjure(1, "unit"))], "common", "a watchman with a lantern walking dark museum halls",
       support=True)
B.spell("replica", "Replica", 3, "fast", "Grant an ally +1|+1 for every 3 different cards you have played.",
        [perm("chosen", {"div": [DC, 3]}, {"div": [DC, 3]})], "common",
        "a perfect copy of a statue being chiselled", target="ally_unit", support=True)
B.unit("antiquarian", "Antiquarian", 4, 3, 5, [], "When summoned: Draw 1. Conjure a spell that costs 3 or less.",
       [ab("on_summon", draw(1), conjure(3, "spell"))], "rare", "a dusty old dealer surrounded by strange antiques",
       support=True, subtypes=["inventor"])
B.spell("hall_of_wonders", "Hall of Wonders", 5, "slow", "Grant all allies +1|+1. Conjure 2 cards that cost 3 or less.",
        [perm("all_allies", 1, 1), conjure(3), conjure(3)], "rare", "a hall of glowing wonders opening its doors",
        support=True)
B.use("pell")
B.unit("ratchet_drone", "Ratchet Drone", 2, 2, 1, [PT, "elusive"], "", [], "common",
       "a little flying robot with propeller blades", support=True, subtypes=["construct"])
B.spell("schematics", "Schematics", 1, "burst", "Iterate (your Prototypes get +1|+1).", [iterate()], "common",
        "a rolled-up sheet of robot schematics glowing blue", support=True)
B.unit("workshop_apprentice", "Workshop Apprentice", 3, 2, 3, [PT], "When summoned: Draw 1.",
       [ab("on_summon", draw(1))], "rare", "an apprentice tinker with a robot arm of her own", support=True,
       subtypes=["inventor"])
B.spell("field_test", "Field Test", 4, "slow", "Summon a Sprocket Mk I. Iterate twice.",
        [summon(X + "sprocket_mk1"), iterate(), iterate()], "rare", "a robot charging across a test field",
        support=True)
B.use("vosk")
B.unit("gauge_tinker", "Gauge Tinker", 2, 1, 3, [], "When an ally kills a unit: Draw 1 (once a round).",
       [ab("ally_kills", draw(1), per_round=1)], "common", "a tinker tapping a gauge with a screwdriver",
       support=True, subtypes=["inventor"])
B.unit("redline_racer", "Redline Racer", 4, 4, 3, ["quick_attack", "overwhelm"], "", [], "rare",
       "a robot racer with flames pouring from its exhausts", support=True, subtypes=["construct"])
B.spell("blowout", "Blowout", 4, "slow", "Deal 2 to all enemies. Grant your allies with Redline +2|+0.",
        [dmg("all_enemies", 2), perm("all_allies", 2, 0, with_keyword=RL)], "rare",
        "a boiler blowing apart in a ring of steam", support=True)
B.unit("furnace_heart", "Furnace Heart", 5, 5, 5, [], "When summoned: Remove Redline from all allies.",
       [ab("on_summon", op("remove_keyword", target="all_allies", keyword=RL))], "rare",
       "a robot with a glowing furnace for a heart", support=True, subtypes=["construct"])
