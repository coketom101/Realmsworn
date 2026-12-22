"""Averil Nightsend (Cinderforge, Expansion 1, 2026-12-22): a smith who feeds her own years to the forge. Everburn: her
Ultimate never burns out (op overcharge {toll}: every use after the first costs that much Nexus health) and her cards
charge it (op charge_ultimate, percent of a full charge). Counter ultimates; trigger ultimate_used."""
from champions63.small_extras import *

B = Batch("expansion1", "averil")
EVB = B.keyword("everburn", "Everburn",
                "Everburn N: Your Ultimate never burns out. It charges again, and every use after the first costs N Nexus "
                "health.", glyph="a candle burning at both ends", look="embers", ai_value=0.0)


def charge(n):
    return op("charge_ultimate", amount=n)


def burn(toll):
    return op("overcharge", toll=toll)


def used(*e, **k):
    return ab("ultimate_used", *e, **k)


ch = B.champion("averil", "Averil Nightsend", "Burning at Both Ends", "Cinderforge", "the night forge below Cinder Hill",
                "The best steel in Cinderforge takes a year to temper. Averil found out whose year. She is twenty-six, her "
                "hair is white, and there is always one more blade to finish before morning.",
                "midrange", ["sacrifice", "growth"], "intermediate", ["empower", "healing"], "smith", "flame")
B.form("averil", "Averil Nightsend", 4, 6, 7, [EVB],
       "Everburn 4. When summoned: Charge your Ultimate 40%. Level up: Use your Ultimate once.",
       [ab("on_summon", burn(4), charge(40))],
       "a young smith with long white hair and soot on her cheeks, hammering a glowing blade that burns with pale fire, a "
       "candle at each elbow", level_up=lu("ultimates", 1, "averil_2"))
B.form("averil_2", "Averil, One More Hour", 4, 8, 9, [EVB],
       "Everburn 3. Round Start: Charge your Ultimate 30%. When you use it: Grant all allies +1|+1. Level up: Use it 3.",
       [ab("on_summon", burn(3)), rs(burn(3), charge(30)), used(perm("all_allies", 1, 1))],
       "the white-haired young smith with fire running down both arms, sparks swirling around her anvil at midnight",
       level_up=lu("ultimates", 3, "averil_3"))
B.form("averil_3", "Averil, the Last Candle", 4, 10, 11, [EVB, "overwhelm"],
       "Everburn 2. Round Start: Charge your Ultimate 50%. When you use it: Grant all allies +2|+2 and heal your Nexus 3.",
       [ab("on_summon", burn(2)), rs(burn(2), charge(50)), used(perm("all_allies", 2, 2), heal("own_nexus", 3))],
       "a serene young woman made half of flame, white hair rising like a candle fire, holding a finished star-bright sword")

B.unit("wick_apprentice", "Wick Apprentice", 1, 4, 5, [], "When summoned: Charge your Ultimate 10%.",
       [ab("on_summon", charge(10))], "common", "a small apprentice lighting a row of forge candles with a taper")
B.unit("night_bellows", "Night Bellows", 2, 5, 5, [], "When summoned: Charge your Ultimate 15%.",
       [ab("on_summon", charge(15))], "common", "a burly woman leaning her whole weight on a huge leather bellows at night")
B.spell("a_year_of_mine", "A Year of Mine", 1, "burst", "Deal 2 to your Nexus. Charge your Ultimate 35%.",
        [dmg("own_nexus", 2), charge(35)], "common", "a lock of dark hair turning white as it falls into a forge fire")
B.unit("grey_at_thirty", "Grey at Thirty", 3, 6, 7, [], "When you use your Ultimate: I get +2|+2.",
       [used(perm("self", 2, 2))], "common", "a young guardsman with prematurely grey hair and a freshly forged halberd",
       subtypes=["soldier"])
B.equipment("nightsteel_blade", "Nightsteel Blade", 2, 3, 1, ["quick_attack"], "Quick Attack. Attack: Charge your Ultimate 10%.",
            [ab("on_attack", charge(10))], "rare", "a dark steel longsword with a thin line of white fire along its edge")
B.landmark("midnight_oil", "Midnight Oil", 2, "Round Start: Charge your Ultimate 15%.", [rs(charge(15))], "rare",
           "an oil lamp burning alone in a dark smithy window")
B.spell("borrowed_tomorrow", "Borrowed Tomorrow", 2, "fast", "Heal your Nexus 5 and an ally 5.",
        [heal("own_nexus", 5), heal("chosen", 5)], "common", "two hands cupping a small sunrise like a candle flame",
        target="ally_unit")
B.unit("the_night_shift", "The Night Shift", 4, 6, 8, ["tough"], "When you use your Ultimate: Grant all allies +1|+0.",
       [used(perm("all_allies", 1, 0))], "rare", "a line of tired smiths with lanterns walking to the forge before dawn")
B.champion_spell("both_ends_burning", "Both Ends", 3, "slow", "Charge your Ultimate 50%. Draw 1.", [charge(50), draw(1)],
                 "a candle burning at both ends held over an anvil, wax running like molten steel", kw=[EVB])

B.unit("soot_runner", "Soot Runner", 1, 5, 4, [], "Attack: Charge your Ultimate 5%.", [ab("on_attack", charge(5))],
       "common", "a soot-covered child running through snow with a pan of glowing coals", support=True)
B.unit("temper_sister", "Temper Sister", 2, 4, 6, [], "When you use your Ultimate: Heal your Nexus 4.",
       [used(heal("own_nexus", 4))], "common", "a calm woman quenching a blade in a trough, steam around her", support=True)
B.spell("strike_while_hot", "Strike While Hot", 2, "fast", "Grant an ally +2|+1. Charge your Ultimate 10%.",
        [perm("chosen", 2, 1), charge(10)], "common", "a hammer coming down on white-hot steel in a burst of sparks",
        target="ally_unit", support=True)
B.landmark("the_banked_fire", "The Banked Fire", 2, "When you use your Ultimate: Charge it 30% and draw 1.",
           [used(charge(30), draw(1))], "common", "a forge fire banked under grey ash, glowing red at its heart", support=True)
B.unit("candle_golem", "Candle Golem", 3, 6, 6, [], "Last Breath: Charge your Ultimate 20%.",
       [ab("on_death", charge(20))], "common", "a lumpy friendly golem of melted wax with lit wicks on its shoulders",
       support=True, subtypes=["construct"])
B.spell("quench_the_blade", "Quench the Blade", 3, "fast", "Deal 3 to an enemy. If you've used your Ultimate: Deal 5 instead.",
        [when(dmg("chosen", 3), cmp(C("ultimates"), "<", 1)), when(dmg("chosen", 5), cmp(C("ultimates"), ">=", 1))],
        "rare", "a red-hot blade plunged into black water, an explosion of steam", target="enemy_unit", support=True)
B.unit("forge_midwife", "Forge Midwife", 4, 5, 8, ["lifesteal"], "When summoned: Charge your Ultimate 20%.",
       [ab("on_summon", charge(20))], "rare", "an old woman lifting a newborn sword out of the coals in a blanket", support=True)
B.spell("spend_it_all", "Spend It All", 4, "slow", "Deal 3 to your Nexus. Charge your Ultimate 100%.",
        [dmg("own_nexus", 3), charge(100)], "epic", "a smith throwing an hourglass into the furnace", support=True)
big(B, "cinder_matron", "Matron of the Last Forge", 7, 9, 11, ["overwhelm"],
    "When summoned: Charge your Ultimate 60%. When you use it: I get +4|+4.",
    [ab("on_summon", charge(60)), used(perm("self", 4, 4))], "epic",
    "a towering furnace-woman of black iron with a blazing hearth for a heart and arms like hammers", subtypes=["construct"])

ch.deck = {X + "averil": 2, X + "both_ends_burning": 2, X + "wick_apprentice": 2, X + "night_bellows": 2,
           X + "a_year_of_mine": 2, X + "grey_at_thirty": 2, X + "borrowed_tomorrow": 1, X + "soot_runner": 2,
           X + "temper_sister": 2, X + "strike_while_hot": 2, X + "cinder_matron": 1}
ch.reward_cards = [X + "the_night_shift", X + "nightsteel_blade", X + "midnight_oil"]
ch.stars = {
    1: S("Lit Before Dawn", "Game Start: Charge your Ultimate 40%. When you use your Ultimate: Grant your strongest ally "
         "+2|+2.", gs(burn(4), charge(40)), used(perm("strongest_ally", 2, 2))),
    2: S("Apprentice's Tithe", "Game Start: Gain 1 mana gem and create A Year of Mine in hand.", gs(gem(),
         create(X + "a_year_of_mine"))),
    3: S("White Hair, Red Steel", "When your Nexus takes damage: Charge your Ultimate 10%.",
         ab("nexus_damaged", charge(10))),
    4: S("The Forge Remembers", "When you use your Ultimate: Rally.", used(rally())),
    5: S("Hands of Pale Fire", "When you use your Ultimate: Grant your champions +2|+2 and heal your Nexus 2.",
         used(perm("ally_champions", 2, 2), heal("own_nexus", 2))),
    6: S("No Candle Lasts Forever", "Your Ultimate costs no Nexus health. Round Start: Charge it 40%.",
         gs(burn(0)), rs(burn(0), charge(40))),
}
ch.alone3 = True
ch.sig = ("Hammer of Spent Years", 3, 2, ["lifesteal"])
ch.sig_text = "+3|+2 and Lifesteal. Attack: Charge your Ultimate 15%."
ch.sig_abilities = [ab("on_attack", charge(15))]
ch.relic = ("The White Lock", "When you use your Ultimate: Heal your Nexus 3 and refill 2 mana.",
            [used(heal("own_nexus", 3), op("refill_mana", amount=2))])
ch.mark3 = ("Mark of the Night Forge", "One more hour. Just one more.",
            "Round End: Charge your Ultimate 10%, or 20% if your Nexus is hurt.",
            [re_(charge(10), when(charge(10), cmp({"nexus": "own"}, "<", {"nexus_max": "own"})))])
ch.mark6 = ("Mark of the Last Candle", "It never went out. She did, for a moment.",
            "When you use your Ultimate: Deal 2 to all enemies.", [used(dmg("all_enemies", 2))])
ch.item = dict(slug="forge_taper", name="Forge Taper", rarity="rare", slots=["unit"],
               text="When summoned: Charge your Ultimate 10%.", look="a long thin candle with an iron tip, both ends lit",
               arch="empower", abilities=[ab("on_summon", charge(10))])
ch.level_items = level_items(("wick_apprentice", "Wick Apprentice", VEST), ("night_bellows", "Night Bellows", WHET),
                             ("grey_at_thirty", "Grey at Thirty", VEST), ("strike_while_hot", "Strike While Hot", INSIGHT),
                             ("soot_runner", "Soot Runner", WHET))
ch.story = [("The Order for Tomorrow", "{adventure} needs a hundred blades by morning. No smith alive can do it.",
             "Averil can. In the morning there were a hundred blades, and one more white hair."),
            ("The Cold Anvil", "The anvil of {adventure} has gone cold and will not take a spark.",
             "She lit it with the only thing she had left to burn: next Tuesday."),
            ("The Year Collector", "Something in {adventure} has been buying years from the desperate.",
             "It tried to buy hers. She sold it one, white hot."),
            ("The Last Candle", "The sun is late over {adventure}. Somebody has to keep the light until it comes.",
             "Averil burned all night. At dawn she put down the hammer, and slept.")]
ch.look = ("a young smith with long white hair and soot on her cheeks, hammering a blade that burns with pale fire",
           "a cavernous night forge lit by hundreds of candles")
ch.final_look = "a serene young woman made half of flame, white hair rising like a candle fire, holding a star-bright sword"
ch.star_motif = "a candle burning at both ends"
ch.relic_look = "a braided lock of white hair tied with an iron ring, one end glowing like an ember"

B.unit("lamp_tender", "Lamp Tender", 2, 3, 4, [], "When summoned: Charge your Ultimate 10%.", [ab("on_summon", charge(10))],
       "common", "a woman on a ladder lighting a street lamp in falling ash", general=True)
B.spell("second_wind", "Bellows Breath", 2, "burst", "Charge your Ultimate 15%. Draw 1.", [charge(15), draw(1)], "common",
        "a blast of hot air from a bellows blowing papers and sparks", general=True)
