"""Hilde Gantry (Gearhaven, Expansion 1; design-space champion 2026-12-08): crewed siege engines. An engine comes in
Unmanned (Immobile) with Crew stacks; each ally you summon after it takes 1 Crew off, and at 0 it is crewed and can
fight (stacking keyword with add_stacks -1 and on_stacks_gone). Shoulder N (card field shoulder): 1 cheaper per ally on
your board, up to N (Combat.play_cost). Engine: tests/suites/mechanics_batch2.gd, design_space_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "hilde")
GH = "Gearhaven"
OTHER = cond("event_is_other")


def uncrew(target="all_allies", n=1):
    return op("add_stacks", target=target, keyword=X + "crew", amount=-n)


CREW = B.keyword("crew", "Crew",
                 "Crew N: I'm a siege engine and can't attack or block yet. Each ally you summon after me takes 1 "
                 "Crew off. With no Crew left, I'm crewed: I lose Immobile and can fight.",
                 abilities=[ab("ally_summoned", uncrew("self"), cond=OTHER),
                            ab("on_stacks_gone", op("remove_keyword", target="self", keyword="immobile"),
                               ctr("crewed"))],
                 glyph="a ship's wheel bolted to an iron siege wheel", look="gilded", stacking=True, ai_value=-0.3)
SHOULDER = B.keyword("shoulder", "Shoulder",
                     "Shoulder N: I cost 1 less for each ally on your board, up to N less. Many hands make light "
                     "work.", glyph="three hands pushing one great iron wheel together", look="bulwark", ai_value=0.0)


def engine(key, name, cost, p, h, kw, crew, text, abilities, rarity, look, shoulder=None, **k):
    extra = {"shoulder": shoulder} if shoulder else {}
    kws = ["immobile", CREW] + list(kw) + ([SHOULDER] if shoulder else [])
    return B.unit(key, name, cost, p, h, kws, text, abilities, rarity, look, stacks={CREW: crew},
                  subtypes=["construct"], **extra, **k)


ch = B.champion("hilde", "Hilde Gantry", "Siege-Mistress", GH, "the gantry yards of Lower Cogsworth",
                "Hilde builds siege engines too big for one person to work, and she never works alone. Her crews "
                "know the drill: every new pair of hands frees a wheel, a winch or a firing arm.",
                "midrange", ["growth", "defence"], "intermediate", ["swarm", "empower"], "inventor", "gear")
B.form("hilde", "Hilde Gantry", 3, 2, 4, [],
       "When summoned: Summon an Unmanned Ballista and take 1 Crew off your allies. Level up: 2 siege engines have "
       "been crewed.",
       [ab("on_summon", summon(X + "unmanned_ballista"), uncrew())],
       "a grey-haired older woman siege-master in a dented steel helmet and long blue-grey greatcoat, raising a red signal flag on the deck of a wheeled siege tower",
       level_up=lu("crewed", 2, "hilde_2"))
B.form("hilde_2", "Hilde, Yard Boss", 3, 3, 5, [],
       "When summoned and Round Start: Take 1 Crew off your allies. Round Start: Grant your constructs +1|+1. Level "
       "up: 4 siege engines have been crewed.",
       [ab("on_summon", uncrew()), rs(uncrew(), perm("all_allies", 1, 1, with_subtype="construct"))],
       "the helmeted siege-master in her blue-grey greatcoat waving her red flag as a crew winches a giant catapult arm back",
       level_up=lu("crewed", 4, "hilde_3"))
B.form("hilde_3", "Hilde, Mistress of the Siege", 3, 5, 7, ["tough"],
       "Round Start: Summon an Unmanned Ballista, take 1 Crew off your allies and grant your constructs +2|+2.",
       [rs(summon(X + "unmanned_ballista"), uncrew(), perm("all_allies", 2, 2, with_subtype="construct"))],
       "the helmeted grey-haired siege-master standing on the roof of a colossal rolling siege fortress, red flag streaming, a column of war engines behind")

# siege engines
engine("unmanned_ballista", "Unmanned Ballista", 3, 5, 4, [], 1, "", [], "common",
       "a heavy wooden ballista on iron wheels with no crew yet, bolt loaded")
engine("siege_tower", "Siege Tower", 5, 6, 7, ["tough"], 2, "", [], "rare",
       "a tall iron-plated siege tower on great wheels, ladders folded on its sides", shoulder=2)
engine("stonethrower", "Stonethrower", 4, 5, 4, [], 2, "When crewed: Deal 2 to all enemies.",
       [ab("on_stacks_gone", dmg("all_enemies", 2))], "rare",
       "a big catapult of oak and brass with a boulder in its sling")
engine("iron_juggernaut", "Iron Juggernaut", 7, 9, 9, ["overwhelm"], 3, "", [], "epic",
       "a colossal walking siege engine of iron plates and pistons, smoke pouring from its stacks", shoulder=3)
engine("battering_ram", "Battering Ram", 2, 4, 2, ["quick_attack"], 1, "", [], "common",
       "a roofed battering ram with a bronze ram's head, waiting for its crew")

# own cards
B.unit("deck_crewman", "Deck Crewman", 1, 2, 2, [], "When summoned: Take 1 more Crew off your allies.",
       [ab("on_summon", uncrew())], "common", "a young crewman in a cap running with a coil of rope",
       subtypes=["soldier"])
B.unit("gantry_rigger", "Gantry Rigger", 2, 2, 3, [], "Round Start: If you have a construct, grant it +1|+0.",
       [rs(perm("strongest_ally", 1, 0, with_subtype="construct"))], "common",
       "a rigger hanging from a gantry chain, tightening a giant bolt")
B.spell("all_hands", "All Hands!", 2, "burst", "Take 2 Crew off your allies. Grant your constructs +1|+1.",
        [uncrew(n=2), perm("all_allies", 1, 1, with_subtype="construct")], "common",
        "a whole crew rushing to the wheels and winches of a siege engine at once", kw=[CREW])
B.spell("oiled_gears", "Oiled Gears", 1, "burst", "Grant your constructs +2|+1.",
        [perm("all_allies", 2, 1, with_subtype="construct")], "common",
        "a can of oil pouring over a giant gear wheel that starts to turn")
B.landmark("siege_yard", "Siege Yard", 3, "Round Start: Take 1 Crew off your allies.", [rs(uncrew())], "rare",
           "a busy siege yard full of half-built engines, cranes and sparks")
B.unit("winch_team", "Winch Team", 3, 2, 2, [], "When summoned: Summon a Deck Crewman.",
       [ab("on_summon", summon(X + "deck_crewman"))], "common",
       "two burly workers turning a huge winch together", subtypes=["soldier"])
B.champion_spell("raise_the_engines", "Raise the Engines", 3, "slow",
                 "Summon an Unmanned Ballista. Take 2 Crew off your allies.",
                 [summon(X + "unmanned_ballista"), uncrew(n=2)],
                 "an engineer pulling a lever as three siege engines rise on chains out of a pit")

# support cards (8)
B.unit("apprentice_wright", "Apprentice Wright", 1, 1, 2, [], "When summoned: Grant your constructs +1|+0.",
       [ab("on_summon", perm("all_allies", 1, 0, with_subtype="construct"))], "common",
       "an apprentice with a toolbelt bigger than she is", support=True, subtypes=["inventor"])
B.unit("shield_crew", "Shield Crew", 2, 1, 4, ["tough"], "", [], "common",
       "soldiers holding big shields over the crew of a siege engine", support=True, subtypes=["soldier"])
B.spell("heave", "Heave!", 1, "burst", "Take 1 Crew off your allies. Draw 1.", [uncrew(), draw(1)], "common",
        "a dozen hands heaving on a rope to haul a siege engine forward", support=True, kw=[CREW])
B.landmark("crane_derrick", "Crane Derrick", 2, "Round Start: Grant your strongest construct +1|+1.",
           [rs(perm("strongest_ally", 1, 1, with_subtype="construct"))], "common",
           "a tall wooden crane lifting an iron plate into place", support=True)
engine("trebuchet", "Trebuchet", 4, 5, 5, [], 2, "When crewed: Deal 3 to the strongest enemy.",
       [ab("on_stacks_gone", dmg("strongest_enemy", 3))], "rare",
       "a towering trebuchet with a huge counterweight, arm drawn back", support=True)
B.unit("yard_foreman", "Yard Foreman", 4, 4, 4, [SHOULDER], "When summoned: Take 1 Crew off your allies. Draw 1.",
       [ab("on_summon", uncrew(), draw(1))], "rare", "a foreman with a whistle and a clipboard on a scaffold",
       support=True, shoulder=2)
B.spell("full_assault", "Full Assault", 4, "slow", "Grant all allies +1|+1. Take all Crew off your allies.",
        [perm("all_allies", 1, 1), uncrew(n=9)], "rare",
        "siege engines rolling forward together in a line toward a castle wall", support=True)
engine("war_wagon", "War Wagon", 6, 7, 8, ["challenger"], 2, "", [], "epic",
       "an armoured war wagon with a battering ram and rows of shields", support=True, shoulder=3)

ch.deck = {X + "hilde": 2, X + "raise_the_engines": 2, X + "unmanned_ballista": 2, X + "battering_ram": 2,
           X + "deck_crewman": 2, X + "gantry_rigger": 2, X + "all_hands": 2, X + "oiled_gears": 2,
           X + "apprentice_wright": 2, X + "shield_crew": 2}
ch.reward_cards = [X + "siege_tower", X + "stonethrower", X + "siege_yard"]

ch.stars = {
    1: S("Blueprints", "Game Start: Create a Raise the Engines in hand and count 1 crewed engine toward Hilde's "
         "level-up.", gs(create(X + "raise_the_engines"), ctr("crewed", 1))),
    2: S("Toolbox", "Game Start: Gain 1 mana gem and create a Deck Crewman in hand.",
         gs(gem(), create(X + "deck_crewman"))),
    3: S("Drilled Crews", "When you summon a construct: Take 1 Crew off it and grant it +1|+1.",
         ab("ally_summoned", uncrew("event_unit"), perm("event_unit", 1, 1),
            cond=cond("event_card_subtype", subtype="construct"))),
    4: S("Every Hand Counts", "Round Start: Take 1 Crew off your allies.", rs(uncrew())),
    5: S("Siege Train", "When you summon an ally: Grant your constructs +1|+0.",
         ab("ally_summoned", perm("all_allies", 1, 0, with_subtype="construct"))),
    6: S("The Great Siege", "Round Start: Summon a Siege Tower and take all Crew off your allies.",
         rs(summon(X + "siege_tower"), uncrew(n=9))),
}
ch.alone3 = True
ch.sig = ("Gantry Wrench", 2, 2, ["tough"])
ch.sig_text = "+2|+2 and Tough. When I attack: Take 1 Crew off your allies and grant your constructs +1|+0."
ch.sig_abilities = [ab("on_attack", uncrew(), perm("all_allies", 1, 0, with_subtype="construct"))]
ch.relic = ("Master's Blueprint", "Game Start: Summon an Unmanned Ballista.", [gs(summon(X + "unmanned_ballista"))])
ch.mark3 = ("Mark of the Siege-Mistress", "Nobody works the big engines alone. Not even her.",
            "When you summon a construct: Grant your champions +1|+1.",
            [ab("ally_summoned", perm("ally_champions", 1, 1), cond=cond("event_card_subtype", subtype="construct"))])
ch.mark6 = ("Mark of the Rolling Siege", "Walls are only slow engines that forgot how to move.",
            "Round Start: Grant your constructs +1|+1 and take 1 Crew off your allies.",
            [rs(perm("all_allies", 1, 1, with_subtype="construct"), uncrew())])
ch.item = dict(slug="brass_crew_whistle", name="Brass Crew Whistle", rarity="rare", slots=["unit"],
               text="When summoned: Take 1 Crew off your allies.", look="a brass whistle on a chain stamped with a gear",
               arch="swarm", abilities=[ab("on_summon", uncrew())])
ch.level_items = level_items(("deck_crewman", "Deck Crewman", VEST), ("battering_ram", "Battering Ram", WHET),
                             ("gantry_rigger", "Gantry Rigger", VEST), ("all_hands", "All Hands!", INSIGHT),
                             ("unmanned_ballista", "Unmanned Ballista", WHET))
ch.story = [("The Stuck Gate", "The gate of {adventure} has been stuck shut for a hundred years.",
             "Hilde brought one ram and forty friends. The gate is open now. So is most of the wall."),
            ("The Missing Crew", "Hilde's crew went to {adventure} for parts and never came back.",
             "She went after them with a ballista and no crew. She came back with both."),
            ("The Rival Yard", "A rival engineer in {adventure} claims his engines need no crew at all.",
             "His engines did not need a crew. They did not need to work either, it turned out."),
            ("The Great Siege", "An iron fortress in {adventure} has never fallen.",
             "Hilde built an engine taller than its walls. It fell by lunchtime.")]
ch.look = ("a grey-haired older woman siege-master in a dented steel helmet and long blue-grey greatcoat",
           "a smoky gantry yard full of half-built siege engines, cranes and chains")
ch.final_look = "the helmeted grey-haired siege-master standing on the roof of a colossal rolling siege fortress, red flag streaming, a column of war engines behind"
ch.star_motif = "a gear wheel inside a siege wheel"
ch.relic_look = "a rolled-up blueprint of a siege engine held with brass clips, glowing lines on it"

# general reward cards
engine("rolling_mantlet", "Rolling Mantlet", 2, 2, 5, ["tough"], 1, "", [], "common",
       "a wheeled wooden shield-wall pushed toward a castle", general=True)
B.unit("hired_hands", "Hired Hands", 2, 2, 2, [], "When summoned: Summon a Deck Crewman.",
       [ab("on_summon", summon(X + "deck_crewman"))], "common", "two cheerful labourers with shovels and rope",
       general=True, subtypes=["soldier"])
