"""Cosimo Marl (Gallowmere, Expansion 1, 2026-12-22): the magistrate everybody pays. Bribe N (card field bribe): when the
card is played and your purse holds N gold, you pay it and the Bribe effect happens (condition bribed; counters bribes,
bribe_gold). In an adventure the purse is your run's gold (spent only when you win), elsewhere 25."""
from champions63.small_extras import *

B = Batch("expansion1", "cosimo")
BRI = B.keyword("bribe", "Bribe",
                "Bribe N: When you play me, you pay N gold from your purse, if you have it, and my Bribe effect happens too.",
                glyph="a hand passing a small pouch of coins behind a back", look="gilded_thin", ai_value=0.0)
PAID = cond("bribed")


def purse(n):
    return op("fill_purse", amount=n)


def deal(*e, **k):
    """Whenever you play a card and its Bribe is paid."""
    return ab("card_played", *e, cond=PAID, **k)


def crook(key, name, cost, p, h, kw, bribe, text, effects, rarity, look, **k):
    return B.unit(key, name, cost, p, h, [BRI] + kw, "Bribe %d: When summoned, %s" % (bribe, text),
                  [ab("on_summon", *effects, cond=PAID)], rarity, look, bribe=bribe, **k)


ch = B.champion("cosimo", "Cosimo Marl", "The Obliging Magistrate", "Gallowmere", "the Assize Court of Gallowmere",
                "Justice in Gallowmere is blind, but it has an excellent sense of touch. Magistrate Marl has never taken a "
                "bribe he did not honour, which makes him the most trusted man in the city.",
                "control", ["removal", "engine"], "intermediate", ["removal", "thievery"], "pirate", "eye")
B.form("cosimo", "Cosimo Marl", 4, 6, 7, [BRI],
       "Bribe 6: When summoned, stun the strongest enemy and draw 1. Level up: Pay 3 Bribes.",
       [ab("on_summon", stun("strongest_enemy"), draw(1), cond=PAID)],
       "a plump smiling magistrate in black robes and a powdered wig, one gloved palm held open behind his back, candlelit "
       "courtroom", level_up=lu("bribes", 3, "cosimo_2"))
B.form("cosimo_2", "Cosimo, a Friend to Everyone", 4, 8, 9, [BRI],
       "Bribe 6: When summoned, stun the strongest enemy. When you pay a Bribe: Grant all allies +1|+1. Level up: Pay 7.",
       [ab("on_summon", stun("strongest_enemy"), cond=PAID), deal(perm("all_allies", 1, 1))],
       "the smiling magistrate shaking hands with judges, thieves and guards at once at a banquet table",
       level_up=lu("bribes", 7, "cosimo_3"))
B.form("cosimo_3", "Cosimo, Who Owns the City", 4, 11, 11, [BRI, "spellshield"],
       "When you pay a Bribe: Grant all allies +1|+1, deal 2 to all enemies and put 2 gold back in your purse.",
       [ab("on_summon", stun("strongest_enemy"), cond=PAID), deal(perm("all_allies", 1, 1), dmg("all_enemies", 2), purse(2))],
       "the magistrate on a throne of ledgers above a whole moonlit city, strings of gold thread running from his fingers "
       "to every window")
on_forms(B, "cosimo", "cosimo_2", "cosimo_3", bribe=6)

crook("alley_witness", "Alley Witness", 1, 4, 5, [], 2, "gain +2|+1.", [perm("self", 2, 1)], "common",
      "a shifty man in a doorway holding out a hand, his hat pulled low")
crook("bought_watchman", "Bought Watchman", 2, 5, 5, [], 3, "stun the weakest enemy.", [stun("weakest_enemy")], "common",
      "a city watchman looking the other way while pocketing a coin")
crook("court_clerk", "Court Clerk", 2, 4, 5, [], 3, "draw 1.", [draw(1)], "common",
      "a thin clerk sliding a document out from the bottom of a tall stack")
B.spell("sealed_envelope", "Sealed Envelope", 1, "burst", "Draw 1. Bribe 3: Draw 1 more.", [draw(1), when(draw(1), PAID)],
        "common", "a wax-sealed envelope sliding across a dark table", kw=[BRI], bribe=3)
B.spell("case_dismissed", "Case Dismissed", 3, "fast", "Deal 3 to an enemy. Bribe 6: Kill it instead.",
        [when(dmg("chosen", 3), NOT(PAID)), when(op("kill", target="chosen"), PAID)], "rare",
        "a gavel coming down on a cracked nameplate", target="enemy_unit", kw=[BRI], bribe=6)
crook("hired_blades", "Hired Blades", 3, 6, 6, [], 5, "gain +2|+2 and Quick Attack.", [perm("self", 2, 2),
      grant("self", "quick_attack")], "common", "three masked swordsmen counting coins on a rooftop")
B.landmark("the_back_room", "The Back Room", 2, "Round Start: Put 2 gold in your purse. When you pay a Bribe: Draw 1.",
           [rs(purse(2)), deal(draw(1))], "rare", "a smoky back room with a round table and one shaded lamp")
crook("turncoat_captain", "Turncoat Captain", 4, 6, 8, [], 8, "seize the weakest enemy.",
      [op("steal_unit", target="weakest_enemy")], "epic", "a guard captain tearing the badge off his coat with a smirk",
      subtypes=["soldier"])
B.champion_spell("name_your_price", "Name Your Price", 2, "fast", "Stun an enemy. Bribe 5: Deal 4 to it.",
                 [stun("chosen"), when(dmg("chosen", 4), PAID)], "a gloved hand sliding a tower of coins across a courtroom bench",
                 target="enemy_unit", kw=[BRI], bribe=5)

B.unit("purse_carrier", "Purse Carrier", 1, 4, 4, [], "When summoned: Put 4 gold in your purse.", [ab("on_summon", purse(4))],
       "common", "a barefoot page hugging a heavy leather purse and running", support=True)
crook("quiet_neighbour", "Quiet Neighbour", 2, 4, 6, [], 3, "grant all allies +0|+1.", [perm("all_allies", 0, 1)], "common",
      "an old lady drawing her curtains shut with a wink", support=True)
B.spell("lost_evidence", "Lost Evidence", 2, "fast", "Silence an enemy. Bribe 4: Stun it too.",
        [op("silence", target="chosen"), when(stun("chosen"), PAID)], "common", "papers burning in an ashtray",
        target="enemy_unit", support=True, kw=[BRI], bribe=4)
B.unit("the_go_between", "The Go-Between", 3, 5, 7, [], "When you pay a Bribe: I get +2|+1.", [deal(perm("self", 2, 1))],
       "rare", "a tall figure in a grey coat standing under a bridge with a lantern", support=True)
B.spell("fines_and_fees", "Fines and Fees", 2, "slow", "Deal 1 to all enemies. Put 5 gold in your purse.",
        [dmg("all_enemies", 1), purse(5)], "common", "a long queue of citizens dropping coins into an iron box", support=True)
crook("chief_gaoler", "Chief Gaoler", 5, 7, 8, ["tough"], 7, "capture the strongest enemy.",
      [op("capture", target="strongest_enemy", holder="self")], "epic",
      "a massive gaoler with a ring of keys, one cell door open behind him", support=True)
B.landmark("the_poor_box", "The Poor Box", 1, "Round Start: Put 3 gold in your purse and grant your weakest ally +1|+1.",
           [rs(purse(3), perm("weakest_ally", 1, 1))], "common",
           "a dented iron donation box with a false bottom", support=True)
crook("honest_mistake", "Honest Sergeant", 3, 6, 6, [], 5, "deal 2 to all enemies.", [dmg("all_enemies", 2)], "rare",
      "a square-jawed sergeant reluctantly accepting a tiny velvet pouch", support=True, subtypes=["soldier"])
big(B, "the_grand_jury", "The Grand Jury", 7, 9, 11, [BRI], "Bribe 12: When summoned, kill the 2 strongest enemies.",
    [ab("on_summon", op("kill", target="strongest_enemy"), op("kill", target="strongest_enemy"), cond=PAID)], "epic",
    "twelve robed jurors with identical smiles fused into one towering many-handed figure", bribe=12)

ch.innate = [innate("friends_of_the_court", "Friends of the Court", "cosimo", "Game Start: Put 15 gold in your purse.",
                    gs(purse(15)))]
ch.deck = {X + "cosimo": 2, X + "name_your_price": 2, X + "alley_witness": 2, X + "bought_watchman": 2, X + "court_clerk": 2,
           X + "sealed_envelope": 1, X + "case_dismissed": 2, X + "hired_blades": 2, X + "purse_carrier": 2,
           X + "quiet_neighbour": 2, X + "the_grand_jury": 1}
ch.reward_cards = [X + "turncoat_captain", X + "case_dismissed", X + "the_back_room"]
ch.stars = {
    1: S("A Little Something", "Game Start: Put 10 gold in your purse. When you pay a Bribe: Grant your weakest ally +1|+2.",
         gs(purse(10)), deal(perm("weakest_ally", 1, 2))),
    2: S("Court Fees", "Game Start: Gain 1 mana gem and create a Sealed Envelope in hand.",
         gs(gem(), create(X + "sealed_envelope"))),
    3: S("Everyone Has One", "When you pay a Bribe: Deal 2 to the strongest enemy.", deal(dmg("strongest_enemy", 2))),
    4: S("Interest", "Round Start: Put 5 gold in your purse. With 30 or more in it, draw 1.",
         rs(purse(5), when(draw(1), cmp({"purse": True}, ">=", 30)))),
    5: S("The Velvet Robe", "When you pay a Bribe: Grant your champions +1|+2.", deal(perm("ally_champions", 1, 2))),
    6: S("The Whole City", "Round End: If you've paid a Bribe this battle, seize the weakest enemy.",
         re_(when(op("steal_unit", target="weakest_enemy"), at_least("bribes", 1)))),
}
ch.alone3 = True
ch.sig = ("Signet of Good Conduct", 2, 3, ["spellshield"])
ch.sig_text = "+2|+3 and SpellShield. When you pay a Bribe: Heal your Nexus 2."
ch.sig_abilities = [deal(heal("own_nexus", 2))]
ch.relic = ("The White Silk Glove", "Game Start: Put 12 gold in your purse. When you pay a Bribe: Put 1 gold back.",
            [gs(purse(12)), deal(purse(1))])
ch.mark3 = ("Mark of the Obliging Magistrate", "It is not corruption if everybody is happy.",
            "When you pay a Bribe: Grant your strongest ally +1|+1 and stun the weakest enemy.",
            [deal(perm("strongest_ally", 1, 1), stun("weakest_enemy"))])
ch.mark6 = ("Mark of the Silent Bench", "The court will now hear nothing.",
            "When you pay a Bribe: Silence the weakest enemy and give it -2|-0.",
            [deal(op("silence", target="weakest_enemy"), perm("weakest_enemy", -2, 0))])
ch.item = dict(slug="false_bottom_purse", name="False-Bottom Purse", rarity="rare", slots=["unit"],
               text="When summoned: Put 3 gold in your purse.", look="a leather purse with a secret compartment showing gold",
               arch="thievery", abilities=[ab("on_summon", purse(3))])
ch.level_items = level_items(("alley_witness", "Alley Witness", VEST), ("bought_watchman", "Bought Watchman", WHET),
                             ("court_clerk", "Court Clerk", VEST), ("sealed_envelope", "Sealed Envelope", INSIGHT),
                             ("hired_blades", "Hired Blade", WHET))
ch.story = [("The Usual Arrangement", "Somebody in {adventure} has stopped paying the magistrate. This has never happened.",
             "Cosimo went to ask why. They had run out of money. He lent them some."),
            ("The Honest Judge", "A new judge has come to {adventure}, and she cannot be bought.",
             "Everyone has a price, said Cosimo. Hers was a fair trial. It cost him dearly."),
            ("A City on Credit", "The ledgers of {adventure} do not balance. They have not balanced for two hundred years.",
             "He read them all in one night and quietly burned the last page."),
            ("The Verdict", "The whole of {adventure} has come to court, and Cosimo is in the dock.",
             "The jury found him not guilty. They were very comfortable chairs.")]
ch.look = ("a plump smiling magistrate in black robes and a powdered wig, one gloved palm held open behind his back",
           "a candlelit courtroom with tall dark windows and gallows outside in the fog")
ch.final_look = "the magistrate on a throne of ledgers above a moonlit city, gold threads running from his fingers to every window"
ch.star_motif = "an open gloved palm with a coin on it"
ch.relic_look = "a white silk glove, palm up, with a single gold coin resting on it"

crook("tavern_informer", "Tavern Informer", 2, 3, 3, [], 3, "gain +1|+1 and draw 1.", [perm("self", 1, 1), draw(1)], "common",
      "a man in a tavern booth leaning in to whisper behind his hand", general=True)
B.spell("grease_the_wheels", "Grease the Wheels", 2, "slow", "Grant an ally +2|+2. Bribe 4: And another random ally.",
        [perm("chosen", 2, 2), when(perm("random_ally", 2, 2), PAID)], "common",
        "a coin dropped into the axle of a stuck carriage wheel", target="ally_unit", general=True, kw=[BRI], bribe=4)
