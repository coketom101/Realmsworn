"""Maelis Fogwater (Saltspire, Expansion 1; design-space champion 2026-12-08): Veiled. A Veiled unit comes in face down
as a 2|2 Veiled Figure (card field veil {cost, as}); the enemy never learns what it is. At Round End, if you have the
unveil cost in unspent mana, it turns face up into the real card (Combat.unveil keeps damage and buffs) and its
"When unveiled" (trigger on_unveil) happens. Op unveil turns them up for free; counters veiled, unveils; trigger
ally_unveils. Engine: tests/suites/mechanics_batch3.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "maelis")
SS = "Saltspire"
UNVEILS = "ally_unveils"

VEILED = B.keyword("veiled", "Veiled",
                   "Veiled N: I come in face down as a 3|3 Veiled Figure. At Round End, if you have N unspent mana, "
                   "you pay it and I turn face up. The enemy never knows what I am until then.",
                   glyph="a hooded figure whose face is only fog", look="mist", ai_value=0.0)
FIGURE = X + "veiled_figure"


def veiled(key, name, cost, unveil, p, h, kw, text, on_unveil, rarity, look, **k):
    abil = [ab("on_unveil", *on_unveil)] if on_unveil else []
    return B.unit(key, name, cost, p, h, [VEILED] + list(kw), "Veiled %d. %s" % (unveil, text) if text else
                  "Veiled %d." % unveil, abil, rarity, look, veil={"cost": unveil, "as": FIGURE}, **k)


def random_veiled():
    return op("choose_random", options=[[create(X + c)] for c in ("hooded_smuggler", "cloaked_cutthroat",
                                                                  "fogbound_duelist")])


ch = B.champion("maelis", "Maelis Fogwater", "Queen of the Fog Fleet", SS, "the smugglers' coves of Greywater",
                "Nobody has seen Maelis's face, and nobody aboard her fleet is who they say they are. The cabin boy "
                "is a duellist, the cook is an admiral, and the fog around her ships hides far worse than either.",
                "tempo", ["evasion", "growth"], "expert", ["evasion", "empower"], "pirate", "moon")
B.form("maelis", "Maelis Fogwater", 3, 4, 4, ["elusive"],
       "When summoned: Create a Hooded Smuggler in hand. Level up: 2 of your allies have unveiled.",
       [ab("on_summon", create(X + "hooded_smuggler"))],
       "a pirate captain in a grey long coat and a fog-grey veil over her face, a lantern in one hand",
       level_up=lu("unveils", 2, "maelis_2"))
B.form("maelis_2", "Maelis, Fog Captain", 3, 5, 5, ["elusive"],
       "Round Start: Create a random Veiled card in hand. When an ally unveils: Grant it +1|+1. Level up: 4 of your "
       "allies have unveiled.", [rs(random_veiled()), ab(UNVEILS, perm("event_unit", 1, 1))],
       "the veiled captain at the wheel of a ship sailing out of a fog bank, shadowy crew behind her",
       level_up=lu("unveils", 4, "maelis_3"))
B.form("maelis_3", "Maelis, Queen of the Fog Fleet", 3, 7, 7, ["elusive"],
       "Round Start: Unveil all your Veiled allies for free. When an ally unveils: Grant it +2|+2 and Quick Attack.",
       [rs(op("unveil", target="all_allies")), ab(UNVEILS, perm("event_unit", 2, 2),
                                                   grant("event_unit", "quick_attack"))],
       "the captain lifting her veil on the deck of a ghostly flagship as a whole fleet bursts from the fog")

B.unit("veiled_figure", "Veiled Figure", 2, 3, 3, [], "Something hides under this hood.", [], "common",
       "a figure in a long grey hooded cloak whose face is only fog", token=True, subtypes=["pirate"])

# Veiled cards
veiled("hooded_smuggler", "Hooded Smuggler", 2, 1, 4, 4, [], "When unveiled: Draw 2.", [draw(2)], "common",
       "a smuggler throwing back her hood on a moonlit dock, crates of contraband behind her", subtypes=["pirate"])
veiled("cloaked_cutthroat", "Cloaked Cutthroat", 2, 2, 5, 4, ["quick_attack"],
       "When unveiled: Deal 2 to the weakest enemy.", [dmg("weakest_enemy", 2)], "common",
       "a cutthroat dropping a cloak to reveal two curved knives", subtypes=["pirate"])
veiled("fogbound_duelist", "Fogbound Duelist", 2, 2, 5, 5, ["challenger"], "When unveiled: Gain Barrier.",
       [grant("self", "barrier")], "common", "a duellist with a rapier stepping out of thick fog", subtypes=["pirate"])
veiled("masked_admiral", "Masked Admiral", 3, 4, 8, 8, ["overwhelm"], "When unveiled: Grant all allies +1|+1.",
       [perm("all_allies", 1, 1)], "epic", "a huge admiral tearing off a cook's apron to reveal a gold-braided coat",
       subtypes=["pirate"])
veiled("shrouded_kraken", "Shrouded Kraken", 3, 5, 10, 10, [], "When unveiled: Deal 3 to all enemies.",
       [dmg("all_enemies", 3)], "epic", "a colossal kraken rising out of a fog bank, tentacles over a ship",
       subtypes=["deepkin"])

# own cards
B.unit("fog_lookout", "Fog Lookout", 1, 2, 3, [], "When an ally unveils: Draw 1.", [ab(UNVEILS, draw(1), per_round=1)],
       "common", "a barefoot ship's boy hanging from the rigging, a hand cupped to his ear, listening into the fog", subtypes=["pirate"])
B.spell("roll_in_the_fog", "Roll in the Fog", 2, "slow", "Create a Cloaked Cutthroat and a Fogbound Duelist in hand.",
        [create(X + "cloaked_cutthroat"), create(X + "fogbound_duelist")], "common",
        "thick fog rolling over a harbour at night, ships vanishing into it")
B.spell("lift_the_veil", "Lift the Veil", 2, "fast", "Unveil an ally for free. Draw 1.",
        [op("unveil", target="chosen"), draw(1)], "common", "a gloved hand pulling a grey veil from a face",
        target="ally_unit")
B.landmark("smugglers_cove", "Fogbound Cove", 3, "Round Start: Create a random Veiled card in hand.",
           [rs(random_veiled())], "rare", "a hidden cove under cliffs with lanterns glowing in caves")
B.unit("deck_impostor", "Deck Impostor", 3, 4, 4, [], "When an ally unveils: Grant me +2|+1.",
       [ab(UNVEILS, perm("self", 2, 1))], "common", "a sailor whose false beard is slipping off",
       subtypes=["pirate"])
B.champion_spell("not_who_you_think", "Not Who You Think", 2, "burst",
                 "Create a Masked Admiral in hand. It costs 1 less.",
                 [create(X + "masked_admiral"), op("reduce_cost", cards="newest_hand_card", amount=1)],
                 "a cloaked figure with a sly smile, a gold admiral's coat showing under the cloak")

# support cards (8)
B.unit("grey_cabin_boy", "Grey Cabin Boy", 1, 3, 2, [], "When summoned: Create a Hooded Smuggler in hand.",
       [ab("on_summon", create(X + "hooded_smuggler"))], "common", "a cheeky cabin boy with a grey scarf over his face",
       support=True, subtypes=["pirate"])
veiled("silent_harpooner", "Silent Harpooner", 2, 2, 5, 3, [], "When unveiled: Deal 3 to the strongest enemy.",
       [dmg("strongest_enemy", 3)], "common", "a harpooner stepping out of fog, harpoon drawn back", support=True,
       subtypes=["pirate"])
B.spell("false_colours", "False Colours", 1, "burst", "Grant an ally +1|+1 and Elusive this round.",
        [perm("chosen", 1, 1), grant("chosen", "elusive", "round")], "common",
        "a ship running up a fake flag in the fog", target="ally_unit", support=True)
B.spell("fog_bank", "Fog Bank", 3, "slow", "Grant all allies Elusive this round. Draw 1.",
        [grant("all_allies", "elusive", "round"), draw(1)], "rare",
        "a grey fog bank creeping into a quiet harbour at night, only ship lanterns showing through", support=True)
B.landmark("lantern_signal", "Lantern Signal", 1, "When an ally unveils: Grant your strongest ally +2|+1.",
           [ab(UNVEILS, perm("strongest_ally", 2, 1))], "common",
           "a hooded lantern flashing a secret signal across dark water", support=True)
veiled("hidden_bosun", "Hidden Bosun", 3, 3, 7, 7, ["tough"], "When unveiled: Grant your other allies +0|+2.",
       [perm("other_allies", 0, 2)], "rare", "a huge bosun disguised as a barrel of fish", support=True,
       subtypes=["pirate"])
B.unit("greywater_spy", "Greywater Spy", 2, 3, 3, ["elusive"], "When summoned: Draw 1.", [ab("on_summon", draw(1))],
       "common", "a spy in a grey cloak listening at a tavern door", support=True, subtypes=["pirate"])
B.unit("mist_corsair", "Mist Corsair", 4, 4, 4, ["elusive"], "When summoned: Create a random Veiled card in hand.",
       [ab("on_summon", random_veiled())], "rare", "a corsair leaping from fog onto a ship's deck, sabre raised",
       support=True, subtypes=["pirate"])

ch.deck = {X + "maelis": 2, X + "not_who_you_think": 2, X + "hooded_smuggler": 2, X + "cloaked_cutthroat": 2,
           X + "fogbound_duelist": 2, X + "fog_lookout": 2, X + "lift_the_veil": 2, X + "grey_cabin_boy": 2,
           X + "silent_harpooner": 2, X + "false_colours": 2}
ch.reward_cards = [X + "shrouded_kraken", X + "smugglers_cove", X + "deck_impostor"]

ch.stars = {
    1: S("Many Faces", "Game Start: Create a Cloaked Cutthroat in hand. Maelis counts 1 unveiling toward her "
         "level-up.", gs(create(X + "cloaked_cutthroat"), ctr("unveils", 1))),
    2: S("Sea Fog", "Game Start: Gain 1 mana gem and create a Fog Lookout in hand.",
         gs(gem(), create(X + "fog_lookout"))),
    3: S("The Reveal", "When an ally unveils: Deal 2 to the strongest enemy and grant your champions +1|+0.",
         ab(UNVEILS, dmg("strongest_enemy", 2), perm("ally_champions", 1, 0))),
    4: S("Everyone in Disguise", "Round End: Unveil your leftmost ally for free if it is Veiled.",
         re_(op("unveil", target="leftmost_ally"))),
    5: S("Loyal Crew", "When an ally unveils: Grant your other allies +1|+0.", ab(UNVEILS, perm("other_allies", 1, 0))),
    6: S("The Fleet Revealed", "Round Start: Summon a Masked Admiral, still Veiled. Your Veiled allies unveil for "
         "free at Round End.", rs(summon(X + "masked_admiral")), re_(op("unveil", target="all_allies"))),
}
ch.alone3 = True
ch.sig = ("Fog-Grey Veil", 2, 2, ["elusive"])
ch.sig_text = "+2|+2 and Elusive. When I attack: Create a random Veiled card in hand."
ch.sig_abilities = [ab("on_attack", random_veiled())]
ch.relic = ("Captain's Fog Lantern", "Game Start: Summon a Hooded Smuggler, Veiled.",
            [gs(summon(X + "hooded_smuggler"))])
ch.mark3 = ("Mark of the Fog Queen", "Nobody aboard is who they say they are.",
            "When an ally unveils: Grant your champions +1|+1.", [ab(UNVEILS, perm("ally_champions", 1, 1))])
ch.mark6 = ("Mark of the Fog Fleet", "The fog hides a whole navy.",
            "Round Start: Create a random Veiled card in hand. When an ally unveils: Draw 1.",
            [rs(random_veiled()), ab(UNVEILS, draw(1), per_round=1)])
ch.item = dict(slug="smugglers_hood", name="Smuggler's Hood", rarity="rare", slots=["unit"],
               text="When summoned: Create a Hooded Smuggler in hand.", look="a grey hood with a fog-thin veil",
               arch="evasion", abilities=[ab("on_summon", create(X + "hooded_smuggler"))])
ch.level_items = level_items(("hooded_smuggler", "Hooded Smuggler", VEST), ("cloaked_cutthroat", "Cloaked Cutthroat",
                                                                           WHET),
                             ("fogbound_duelist", "Fogbound Duelist", VEST), ("fog_lookout", "Fog Lookout", WHET),
                             ("lift_the_veil", "Lift the Veil", THRIFT))
ch.story = [("The Wrong Ship", "The navy of {adventure} has boarded a smuggler's ship.",
             "Every sailor on board turned out to be someone else. The navy left in rowing boats."),
            ("The Masked Ball", "A pirate lord in {adventure} throws a masked ball to catch Maelis.",
             "She came. So did her whole crew. Nobody caught anybody."),
            ("The Face", "A spy in {adventure} has sold a picture of Maelis's face.",
             "It was a picture of someone else's face. It always is."),
            ("Out of the Fog", "A great fleet waits in {adventure} to end the smugglers for good.",
             "Maelis sailed into the fog with one ship. She came out with forty.")]
ch.look = ("a pirate captain in a grey long coat and a fog-grey veil over her face, a lantern in one hand",
           "a foggy smugglers' cove at night with ships' lanterns glowing")
ch.final_look = ("the captain lifting her veil on the deck of a ghostly flagship as a whole fleet bursts from the "
                 "fog")
ch.star_motif = "a veiled face inside a crescent moon"
ch.relic_look = "a ship's lantern full of swirling grey fog instead of flame"

# general reward cards
veiled("veiled_stranger", "Veiled Stranger", 2, 2, 4, 4, [], "When unveiled: Draw 1.", [draw(1)], "common",
       "a hooded stranger at the end of a tavern bar", general=True, subtypes=["pirate"])
B.spell("drop_the_mask", "Drop the Mask", 2, "fast", "Unveil an ally for free. Grant it +1|+1.",
        [op("unveil", target="chosen"), perm("chosen", 1, 1)], "common", "a mask falling to the floor of a ballroom",
        target="ally_unit", general=True)
