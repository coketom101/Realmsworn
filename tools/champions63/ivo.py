"""Ivo Brassheart (Iron Dominion, Expansion 1; design-space champion 2026-12-08): Surge and Spillover. Surge N (card
field surge): when the card is played, if you can, you pay N more and its Surge effect happens (condition surged;
counter surges). Spill over (op spillover {below, count}): a random non-champion card under that cost leaves your deck
and is played for free (counter spillovers). Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, NOT, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "ivo")
ID = "Iron Dominion"
SURGED = cond("surged")

SURGE = B.keyword("surge", "Surge",
                  "Surge N: When you play me, if you have the mana, you pay N more and my Surge effect happens too.",
                  glyph="a pressure gauge with its needle swinging into the red", look="sparks", ai_value=0.0)
SPILL = B.keyword("spillover", "Spill Over",
                  "Spill over N: A copy of a random card in your deck that costs less than N is played for free. "
                  "Champions never spill.", glyph="a brass cup overflowing with glowing liquid", look="streaks",
                  ai_value=0.0)


def spill(below, n=1):
    e = op("spillover", below=below)
    if n != 1:
        e["count"] = n
    return e


def surge_unit(key, name, cost, p, h, kw, surge, text, abil, rarity, look, **k):
    return B.unit(key, name, cost, p, h, [SURGE] + list(kw), text, abil, rarity, look, surge=surge, **k)


ch = B.champion("ivo", "Ivo Brassheart", "The Overpressure Knight", ID, "the boiler-forts of the Iron March",
                "Ivo's armour runs on a boiler, and Ivo runs it hot. When he pushes past the red line, the pressure "
                "has to go somewhere, and it usually comes out as a second soldier, a third, and a lot of steam.",
                "ramp", ["swarm", "engine"], "intermediate", ["engine", "assault"], "knight", "gear")
B.form("ivo", "Ivo Brassheart", 4, 6, 6, [SURGE, SPILL],
       "Surge 2: When summoned, spill over 4. Level up: You've Surged 2 times.",
       [ab("on_summon", spill(4), cond=SURGED)],
       "a knight in steam-powered brass armour with a boiler on his back, vents hissing, gauntlet raised",
       level_up=lu("surges", 2, "ivo_2"))
B.form("ivo_2", "Ivo, Past the Red Line", 4, 7, 7, [SURGE, SPILL],
       "Surge 2: When summoned, spill over 5. When you play a Surged card: Spill over 3. Level up: You've Surged 4 "
       "times.",
       [ab("on_summon", spill(5), cond=SURGED), ab("card_played", spill(3), cond=SURGED)],
       "the brass knight charging through a wall of steam, his armour glowing red-hot at the seams",
       level_up=lu("surges", 4, "ivo_3"))
B.form("ivo_3", "Ivo, the Boiling Heart", 4, 9, 9, [SURGE, SPILL, "overwhelm"],
       "Surge 2: When summoned, spill over 6 twice. When you play a Surged card: Spill over 4 and grant all allies "
       "+1|+0.",
       [ab("on_summon", spill(6, 2), cond=SURGED), ab("card_played", spill(4), perm("all_allies", 1, 0),
                                                       cond=SURGED)],
       "the brass knight standing in a pillar of white steam as a whole army marches out of the cloud behind him")
for c in B.cards:   # B.form takes no extra fields: every form Surges 2
    if c["id"] in (X + "ivo", X + "ivo_2", X + "ivo_3"):
        c["surge"] = 2

# own cards
surge_unit("steam_recruit", "Steam Recruit", 1, 4, 5, [], 1, "Surge 1: When summoned, gain +2|+1.",
           [ab("on_summon", perm("self", 2, 1), cond=SURGED)], "common",
           "a young soldier in a dented brass helmet with a tiny boiler on her back", subtypes=["soldier"])
surge_unit("boiler_knight", "Boiler Knight", 4, 6, 7, [], 2, "Surge 2: When summoned, spill over 4.",
           [ab("on_summon", spill(4), cond=SURGED)], "rare",
           "a knight in heavy steam armour with a smoking chimney on his helmet", subtypes=["knight"])
surge_unit("pressure_trooper", "Pressure Trooper", 2, 5, 5, [], 1, "Surge 1: When summoned, draw 1.",
           [ab("on_summon", draw(1), cond=SURGED)], "common",
           "a trooper with a pressure gauge on his chest, needle near the red", subtypes=["soldier"])
B.spell("red_line_rush", "Red-Line Rush", 2, "fast", "Grant an ally +2|+2 this round. Surge 2: Make it permanent and grant "
        "Overwhelm.", [temp("chosen", 2, 2), when(perm("chosen", 2, 2), SURGED),
                       when(grant("chosen", "overwhelm"), SURGED)], "common",
        "a soldier's armour venting steam as he surges forward", target="ally_unit", kw=[SURGE], surge=2)
B.spell("vent_the_boilers", "Vent the Boilers", 3, "slow", "Spill over 3. Surge 2: Spill over 3 again.",
        [spill(3), when(spill(3), SURGED)], "rare", "a row of steam vents blowing open on a fortress wall",
        kw=[SURGE, SPILL], surge=2)
B.spell("gauge_check", "Gauge Check", 1, "burst", "Draw 1. Surge 1: Draw 1 more.", [draw(1), when(draw(1), SURGED)],
        "common", "a gloved finger tapping a brass gauge", kw=[SURGE], surge=1)
B.landmark("boiler_fort", "Boiler Fort", 4, "Round Start: Spill over 3.", [rs(spill(3))], "rare",
           "a squat iron fort covered in chimneys and pipes, steam pouring out", kw=[SPILL])
surge_unit("shield_engineer", "Shield Engineer", 3, 5, 7, ["tough"], 1, "Surge 1: When summoned, grant all allies "
           "+0|+1.", [ab("on_summon", perm("all_allies", 0, 1), cond=SURGED)], "common",
           "an engineer bolting a steel plate onto a comrade's shield", subtypes=["soldier"])
B.champion_spell("full_steam", "Full Pressure", 3, "slow", "Spill over 4. Surge 2: Create an Ivo in hand.",
                 [spill(4), when(create(X + "ivo"), SURGED)],
                 "a brass knight bursting out of a cloud of steam at a charge", kw=[SURGE, SPILL], surge=2)

# support cards (8)
surge_unit("valve_page", "Valve Page", 1, 5, 4, [], 1, "Surge 1: When summoned, gain Quick Attack.",
           [ab("on_summon", grant("self", "quick_attack"), cond=SURGED)], "common",
           "a young page turning a big brass valve wheel", support=True, subtypes=["soldier"])
surge_unit("piston_lancer", "Piston Lancer", 3, 6, 6, [], 2, "Surge 2: When summoned, gain +2|+2 and Overwhelm.",
           [ab("on_summon", perm("self", 2, 2), grant("self", "overwhelm"), cond=SURGED)], "common",
           "a lancer with a piston-driven lance, steam shooting out behind", support=True, subtypes=["knight"])
B.spell("stoke", "Stoke the Boiler", 1, "burst", "Gain 1 spell mana. Draw 1.", [op("gain_spell_mana", amount=1), draw(1)],
        "common", "a shovel of coal thrown into a roaring boiler", support=True)
B.spell("pressure_release", "Pressure Release", 2, "fast", "Deal 2 to an enemy. Surge 1: Deal 2 to all enemies "
        "instead.", [when(dmg("chosen", 2), NOT(SURGED)),
                     when(dmg("all_enemies", 2), SURGED)], "common",
        "a brass valve wheel spinning open on a huge boiler, a white plume of steam bursting up into the sky", target="enemy_unit", support=True, kw=[SURGE], surge=1)
B.landmark("steam_works", "Steam Works", 2, "Round Start: Grant your strongest ally +1|+1. When you play a "
           "Surged card: Draw 1.", [rs(perm("strongest_ally", 1, 1)), ab("card_played", draw(1), cond=SURGED, per_round=1)], "common",
           "a busy factory of brass boilers and spinning flywheels", support=True)
surge_unit("steam_colossus", "Steam Colossus", 6, 8, 9, ["tough"], 2, "Surge 2: When summoned, spill over 5 twice.",
           [ab("on_summon", spill(5, 2), cond=SURGED)], "epic",
           "a huge steam-driven iron knight taller than a house", support=True, subtypes=["construct"])
B.unit("stoker_sergeant", "Stoker Sergeant", 2, 4, 5, [], "When summoned: Draw 1.",
       [ab("on_summon", draw(1))], "common", "a sergeant with a coal shovel shouting orders", support=True,
       subtypes=["soldier"])
B.spell("overflow", "Brimming Over", 4, "slow", "Spill over 4 twice.", [spill(4, 2)], "rare",
        "a giant brass vat overflowing with molten metal into moulds shaped like soldiers", support=True, kw=[SPILL])

ch.deck = {X + "ivo": 2, X + "full_steam": 2, X + "steam_recruit": 2, X + "pressure_trooper": 2,
           X + "shield_engineer": 2, X + "red_line_rush": 2, X + "gauge_check": 2, X + "valve_page": 2,
           X + "piston_lancer": 2, X + "stoke": 2}
ch.reward_cards = [X + "boiler_knight", X + "vent_the_boilers", X + "boiler_fort"]

ch.stars = {
    1: S("Pre-Heated", "Game Start: Create a Gauge Check in hand. Ivo counts 1 Surge toward his level-up.",
         gs(create(X + "gauge_check"), ctr("surges", 1))),
    2: S("Coal Ration", "Game Start: Gain 1 mana gem and create a Steam Recruit in hand.",
         gs(gem(), create(X + "steam_recruit"))),
    3: S("Red Line", "When you play a Surged card: Grant your strongest ally +2|+1.",
         ab("card_played", perm("strongest_ally", 2, 1), cond=SURGED)),
    4: S("Extra Boiler", "Round Start: If you have 6 or more mana gems, spill over 4.",
         rs(when(spill(4), cmp({"count": "gems"}, ">=", 6)))),
    5: S("Steam Escort", "When you play a Surged card: Grant your champions +1|+1.",
         ab("card_played", perm("ally_champions", 1, 1), cond=SURGED)),
    6: S("Overpressure", "When you play a Surged card: Spill over 5.",
         ab("card_played", spill(5), cond=SURGED)),
}
ch.alone3 = True
ch.sig = ("Brass Boiler Heart", 2, 2, ["overwhelm"])
ch.sig_text = "+2|+2 and Overwhelm. When I attack: Spill over 3."
ch.sig_abilities = [ab("on_attack", spill(3))]
ch.relic = ("Pressure Gauge", "Game Start: Spill over 3.", [gs(spill(3))])
ch.mark3 = ("Mark of the Overpressure Knight", "Past the red line is where the fun starts.",
            "When you play a Surged card: Grant your champions +1|+0.",
            [ab("card_played", perm("ally_champions", 1, 0), cond=SURGED)])
ch.mark6 = ("Mark of the Boiling Heart", "The pressure always goes somewhere.",
            "Round Start: Spill over 3 and grant your champions +1|+1.",
            [rs(spill(3), perm("ally_champions", 1, 1))])
ch.item = dict(slug="safety_valve", name="Safety Valve", rarity="rare", slots=["unit"],
               text="Last Breath: Spill over 3.", look="a brass safety valve whistling with steam",
               arch="engine", abilities=[ab("on_death", spill(3))])
ch.level_items = level_items(("steam_recruit", "Steam Recruit", VEST), ("pressure_trooper", "Pressure Trooper",
                                                                        WHET),
                             ("shield_engineer", "Shield Engineer", WHET), ("red_line_rush", "Red-Line Rush", INSIGHT),
                             ("valve_page", "Valve Page", VEST))
ch.story = [("The Cold Boiler", "The great boiler-fort of {adventure} has gone cold.",
             "Ivo lit it again and turned it all the way up. It is very warm now."),
            ("The Siege of Steam", "An army is camped around {adventure}, waiting for the walls to fall.",
             "Ivo opened every valve at once. The army left, damp."),
            ("Too Much Pressure", "The engineers of {adventure} say Ivo's armour will burst.",
             "It nearly did. Three soldiers came out of the steam instead."),
            ("The Boiling Heart", "A heart of molten iron beats under {adventure}.",
             "Ivo matched its pressure, beat for beat. Then he went past it.")]
ch.look = ("a knight in steam-powered brass armour with a boiler on his back, vents hissing",
           "an iron fortress of pipes and chimneys under a sky of steam")
ch.final_look = "the brass knight standing in a pillar of white steam as a whole army marches out of the cloud behind him"
ch.star_motif = "a pressure gauge inside a gear"
ch.relic_look = "a round brass pressure gauge with its needle in the red"

# general reward cards
surge_unit("brass_squire", "Brass Squire", 2, 2, 2, [], 1, "Surge 1: When summoned, gain +1|+2.",
           [ab("on_summon", perm("self", 1, 2), cond=SURGED)], "common",
           "a squire in oversized brass armour carrying a steaming kettle", general=True, subtypes=["soldier"])
B.spell("spill_the_ranks", "Spill the Ranks", 3, "slow", "Spill over 3. Draw 1.", [spill(3), draw(1)], "common",
        "soldiers marching out of a cloud of steam in a line", general=True, kw=[SPILL])
