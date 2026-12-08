"""Sorrel Blackthorn (Hollowfen, Expansion 1; design-space champion 2026-12-08): Bane. Any unit a Bane unit strikes
dies (pack keyword with trigger on_strike_unit: kill event_unit; counter bane_kills). Engine:
tests/suites/mechanics_batch1.gd (on_strike_unit) and tests/suites/design_space_batch1.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "sorrel")
HF = "Hollowfen"

BANE = B.keyword("bane", "Bane", "Any unit I strike dies.",
                 abilities=[ab("on_strike_unit", ctr("bane_kills"), op("kill", target="event_unit"))],
                 glyph="a single black thorn dripping a green drop", look="mist", ai_value=1.4)


def bane(t, duration="permanent"):
    return grant(t, BANE, duration=duration)


ch = B.champion("sorrel", "Sorrel Blackthorn", "Nightshade", HF, "the poison gardens of Gall Mere",
                "Sorrel grows the deadliest garden in the Hollowfen and tends it with gloves she never takes off. "
                "One scratch from her thorns is enough, and she shares her thorns generously.",
                "control", ["removal", "defence"], "intermediate", ["removal", "death"], "witch", "claw")
B.form("sorrel", "Sorrel Blackthorn", 3, 4, 4, [BANE, "quick_attack"],
       "When summoned: Grant your weakest other ally Bane. Level up: Bane has killed 3 units.",
       [ab("on_summon", bane("weakest_other_ally"))],
       "a sharp-featured young poisoner with short silver-white hair, a black lace collar, long black gloves and a wide-brimmed black gardening hat, holding a sprig of nightshade in a glasshouse",
       level_up=lu("bane_kills", 3, "sorrel_2"))
B.form("sorrel_2", "Sorrel, the Nightshade", 3, 5, 5, [BANE, "quick_attack"],
       "Round Start: Grant your weakest ally Bane. Level up: Bane has killed 6 units.",
       [rs(bane("weakest_ally"))],
       "the silver-haired poisoner in her wide-brimmed black hat walking through a glasshouse of black flowers that turn their heads to follow her",
       level_up=lu("bane_kills", 6, "sorrel_3"))
B.form("sorrel_3", "Sorrel, Queen of Poisons", 3, 6, 7, [BANE, "quick_attack", "regeneration"],
       "Round Start: Grant all allies Bane this round. When an ally with Bane kills a unit: Grant it +1|+1.",
       [rs(bane("all_allies", "round")),
        ab("ally_kills", perm("event_unit", 1, 1), cond=cond("event_unit_has_keyword", keyword=BANE))],
       "the silver-haired poisoner in her wide-brimmed black hat seated in a wrought-iron garden chair, her glowing poison garden stretching to the horizon")

# own cards
B.unit("toxic_toad", "Toxic Toad", 1, 3, 2, [BANE], "", [], "common",
       "a tiny bright-green toad with black spots sitting on a lily pad", subtypes=["beast"])
B.unit("thorn_asp", "Thorn Asp", 3, 3, 4, [BANE, "challenger"], "", [], "rare",
       "a thin black snake coiled around a thorny branch, fangs bared", subtypes=["beast"])
B.spell("envenom", "Envenom", 1, "burst", "Grant an ally Bane.", [bane("chosen")], "common",
        "a gloved hand dripping green venom onto a soldier's blade", target="ally_unit", kw=[BANE])
B.spell("nightshade_kiss", "Nightshade Kiss", 2, "fast", "Grant an ally Bane and Quick Attack this round.",
        [bane("chosen", "round"), grant("chosen", "quick_attack", duration="round")], "common",
        "a black flower pressed to a warrior's lips before battle", target="ally_unit", kw=[BANE])
B.landmark("poison_garden", "Poison Garden", 3, "Round Start: Grant your weakest ally Bane.",
           [rs(bane("weakest_ally"))], "rare",
           "a walled garden of black roses and green-glowing mushrooms behind an iron gate")
B.unit("hemlock_hag", "Hemlock Hag", 4, 5, 5, [BANE], "When summoned: Grant your strongest other ally Bane.",
       [ab("on_summon", bane("strongest_other_ally"))], "rare",
       "a hunched old woman in a patchwork shawl grinding hemlock leaves with a stone mortar and pestle on a rotten stump")
B.unit("rot_moth", "Rot Moth", 2, 4, 2, [], "Last Breath: Grant a random ally Bane.",
       [ab("on_death", bane("random_ally"))], "common", "a big grey moth with poisonous green dust on its wings",
       subtypes=["beast"])
B.unit("gallmere_lurker", "Gallmere Lurker", 5, 5, 7, [BANE, "tough"], "", [], "rare",
       "a huge eel-like thing lurking in a black bog, only its eyes above the water", subtypes=["beast"])
B.unit("gall_gardener", "Gall Gardener", 2, 4, 4, [], "When an ally with Bane kills a unit: Draw 1.",
       [ab("ally_kills", draw(1), cond=cond("event_unit_has_keyword", keyword=BANE), per_round=1)], "common",
       "a hunched gardener pruning black thorns with long iron shears")
B.champion_spell("blackthorn_draught", "Blackthorn Draught", 3, "fast", "Grant an ally Bane and Challenger.",
                 [bane("chosen"), grant("chosen", "challenger")],
                 "a witch pouring a black potion with a thorn in it into a warrior's cup", target="ally_unit")

# support cards (8)
B.unit("fen_viper", "Fen Viper", 2, 3, 4, [BANE], "", [], "common",
       "a green fen viper rising from the reeds", support=True, subtypes=["beast"])
B.unit("witchweed_gatherer", "Witchweed Gatherer", 1, 3, 3, [], "When summoned: Create an Envenom.",
       [ab("on_summon", create(X + "envenom"))], "common",
       "a young girl with a basket of strange black weeds", support=True)
B.spell("toxic_spores", "Toxic Spores", 4, "slow", "Grant all allies Bane this round.",
        [bane("all_allies", "round")], "rare",
        "a cloud of green spores drifting over a line of soldiers, their weapons glowing", support=True, kw=[BANE])
B.unit("leech_hag", "Leech Hag", 3, 4, 4, [BANE, "lifesteal"], "", [], "rare",
       "a swamp hag with leeches for hair, smiling", support=True)
B.unit("sap_strangler", "Sap Strangler", 4, 4, 6, [BANE, "challenger"], "", [], "rare",
       "a vine creature with dripping poison sap reaching for its prey", support=True, subtypes=["treant"])
B.landmark("blight_cauldron", "Blight Cauldron", 2, "Round Start: Grant your strongest ally Bane this round.",
           [rs(bane("strongest_ally", "round"))], "common",
           "a cracked iron cauldron leaking green fumes in a ring of mushrooms", support=True)
B.spell("barbed_snare", "Barbed Snare", 2, "fast", "Grant an ally Bane and Tough this round.",
        [bane("chosen", "round"), grant("chosen", "tough", duration="round")], "common",
        "a coil of barbed black vines wrapped around a defender's shield", target="ally_unit", support=True,
        kw=[BANE])
B.unit("bog_hydra", "Bog Hydra", 6, 6, 7, [BANE, "regeneration"], "", [], "epic",
       "a three-headed hydra of black scales rising from a poison bog", support=True, subtypes=["beast"])

ch.deck = {X + "sorrel": 2, X + "blackthorn_draught": 2, X + "toxic_toad": 2, X + "envenom": 2,
           X + "nightshade_kiss": 2, X + "rot_moth": 2, X + "gall_gardener": 2, X + "hemlock_hag": 2,
           X + "fen_viper": 2, X + "witchweed_gatherer": 2}
ch.reward_cards = [X + "thorn_asp", X + "poison_garden", X + "gallmere_lurker"]

ch.stars = {
    1: S("Gloved Hands", "Game Start: Create an Envenom in hand and count 1 Bane kill toward Sorrel's level-up.",
         gs(create(X + "envenom"), ctr("bane_kills", 1))),
    2: S("Seed Packet", "Game Start: Gain 1 mana gem and create a Toxic Toad in hand.",
         gs(gem(), create(X + "toxic_toad"))),
    3: S("Spreading Rot", "When an ally with Bane kills a unit: Grant all allies +1|+0.",
         ab("ally_kills", perm("all_allies", 1, 0), cond=cond("event_unit_has_keyword", keyword=BANE))),
    4: S("Thorns First", "Round Start: Grant your allies with Bane Quick Attack this round.",
         rs(grant("all_allies", "quick_attack", duration="round", with_keyword=BANE))),
    5: S("Garden Welcome", "When you summon an ally that costs 3 or less: Grant it Bane.",
         ab("ally_summoned", bane("event_unit"), cond=cmp({"event_cost": True}, "<=", 3))),
    6: S("Queen of the Garden", "Round Start: Grant all allies Bane.", rs(bane("all_allies"))),
}
ch.alone3 = True
ch.sig = ("Blackthorn Gloves", 1, 2, ["lifesteal"])
ch.sig_text = "+1|+2 and Lifesteal. When I kill a unit: Grant your weakest ally Bane."
ch.sig_abilities = [ab("on_kill", bane("weakest_ally"))]
ch.relic = ("Seed of the Black Rose", "When an ally with Bane kills a unit: Grant your weakest ally Bane.",
            [ab("ally_kills", bane("weakest_ally"), cond=cond("event_unit_has_keyword", keyword=BANE))])
ch.mark3 = ("Mark of the Nightshade", "Beautiful, patient, and never to be touched.",
            "When an ally with Bane kills a unit: Grant your champions +1|+1.",
            [ab("ally_kills", perm("ally_champions", 1, 1), cond=cond("event_unit_has_keyword", keyword=BANE))])
ch.mark6 = ("Mark of the Poison Queen", "Her garden is open to everyone. Once.",
            "Round Start: Grant your two weakest allies Bane.",
            [rs(bane("weakest_ally"), bane("weakest_other_ally"))])
ch.item = dict(slug="thorn_of_gall_mere", name="Thorn of Gall Mere", rarity="rare", slots=["unit"],
               text="When summoned: Grant me Bane.", look="a long black thorn set in a silver hilt like a dagger",
               arch="removal", abilities=[ab("on_summon", bane("self"))])
ch.level_items = level_items(("toxic_toad", "Toxic Toad", VEST), ("fen_viper", "Fen Viper", WHET),
                             ("gall_gardener", "Gall Gardener", VEST), ("rot_moth", "Rot Moth", VEST),
                             ("nightshade_kiss", "Nightshade Kiss", THRIFT))
ch.story = [("The Uninvited Guest", "A knight from {adventure} came to trample Sorrel's garden.",
             "He touched one rose on the way in. He did not make it to the gate."),
            ("The Antidote", "A sickness is spreading through {adventure}, and only one plant cures it.",
             "Sorrel grows that one too. She said it was the least poisonous thing she owns."),
            ("The Rival Garden", "Another witch in {adventure} claims her poisons are deadlier.",
             "They traded gifts. Only Sorrel wore gloves."),
            ("The Black Bloom", "The great black rose of {adventure} blooms once a century.",
             "Sorrel picked it at midnight. Every thorn in the Hollowfen turned to follow her home.")]
ch.look = ("a sharp-featured young poisoner with short silver-white hair and a wide-brimmed black gardening hat",
           "a dark walled garden of black roses and glowing green fungus in a misty fen")
ch.final_look = "the silver-haired poisoner in her wide-brimmed black hat seated in a wrought-iron garden chair, her glowing poison garden stretching to the horizon"
ch.star_motif = "a black thorn with a green drop on its tip"
ch.relic_look = "a single black rose seed glowing faintly green in a gloved palm"

# general reward cards
B.unit("pit_adder", "Pit Adder", 2, 1, 2, [BANE], "", [], "common",
       "a small brown adder coiled in a stony pit", general=True, subtypes=["beast"])
B.spell("deadly_draught", "Deadly Draught", 1, "burst", "Grant an ally Bane this round.",
        [bane("chosen", "round")], "common", "a tiny green vial with a skull stopper", target="ally_unit",
        general=True, kw=[BANE])
