"""Aurenne the Uncrowned (Iron Dominion, Expansion 1; design-space champion 2026-12-08): the Regalia, a crown that
belongs to one player at a time (Combat.regalia). Its holder draws an extra card at Round Start; a unit that strikes
the holder's Nexus takes it. Fealty cards count your Iron Dominion allies (value region_count). Engine:
tests/suites/mechanics_batch1.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, NOT, C, perm, temp, grant, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, HOLD, ENEMY_HOLDS, NOBODY_HOLDS, level_items, VEST, WHET, \
    INSIGHT, THRIFT

B = Batch("expansion1", "aurenne")
ID = "Iron Dominion"
CLAIM = op("regalia")
FEALTY_N = {"region_count": ID}

REGALIA = B.keyword("regalia", "Regalia",
                    "The Regalia is a crown that belongs to one player at a time. Its holder draws 1 more card at "
                    "Round Start. A unit that strikes the holder's Nexus takes the Regalia for its side.",
                    glyph="a simple iron crown set with one red stone", look="halo", ai_value=0.5)
FEALTY = B.keyword("fealty", "Fealty",
                   "Fealty cards grow with your Iron Dominion allies: they count every ally on your board that is "
                   "from the Iron Dominion, champions included.",
                   glyph="a kneeling knight's gauntlet holding up a banner pole", look="runes", ai_value=0.3)

ch = B.champion("aurenne", "Aurenne the Uncrowned", "Uncrowned Queen", ID, "the old throne-city of Varrow",
                "Aurenne was born to a crown that was stolen before she could wear it. She has followed it across the "
                "Iron Dominion ever since, and every hand that holds it learns that the rightful queen is coming.",
                "aggro", ["growth", "evasion"], "intermediate", ["assault", "empower"], "knight", "crown")
B.form("aurenne", "Aurenne the Uncrowned", 4, 4, 6, [REGALIA],
       "When summoned: Claim the Regalia. Round Start: If you hold the Regalia, grant me +1|+1. Level up: You have "
       "held the Regalia at 3 Round Starts.",
       [ab("on_summon", CLAIM), rs(perm("self", 1, 1), cond=HOLD)],
       "a young queen in plain iron armour without a crown, a torn royal banner on her back, eyes fixed ahead",
       level_up=lu("regalia_rounds", 3, "aurenne_2"))
B.form("aurenne_2", "Aurenne, Crowned in Iron", 4, 5, 7, [REGALIA, FEALTY],
       "When summoned: Claim the Regalia. Round Start: If you hold it, grant all allies +1|+0 per 2 Iron Dominion "
       "allies. Level up: Allies struck the enemy Nexus 5 times.",
       [ab("on_summon", CLAIM),
        rs(perm("all_allies", {"max": [1, {"div": [FEALTY_N, 2]}]}, 0), cond=HOLD)],
       "the young queen wearing an iron crown set with a red stone, raising her sword before kneeling soldiers",
       level_up=lu("nexus_strikes", 5, "aurenne_3"))
B.form("aurenne_3", "Aurenne, Queen of the Iron Throne", 4, 7, 9, [REGALIA, FEALTY, "overwhelm"],
       "When summoned: Claim the Regalia. Round Start: If you hold it, draw 1 and grant all allies +1|+1. When I "
       "attack: Attackers get +1|+0 per Iron Dominion ally (up to +5).",
       [ab("on_summon", CLAIM), rs(draw(1), perm("all_allies", 1, 1), cond=HOLD),
        ab("on_attack", temp("attacking_allies", {"min": [FEALTY_N, 5]}, 0))],
       "the queen on a great iron throne, crowned, a sea of banners and spears saluting her")

# own cards
B.unit("pretenders_page", "Pretender's Page", 1, 2, 3, [REGALIA],
       "When summoned: If nobody holds the Regalia, claim it. Otherwise grant me +1|+1.",
       [ab("on_summon", when(CLAIM, *NOBODY_HOLDS), when(perm("self", 1, 1), cond("any", conditions=[HOLD, ENEMY_HOLDS])))],
       "common", "a nervous page boy carrying a velvet cushion with no crown on it", subtypes=["soldier"])
B.unit("iron_courtier", "Iron Courtier", 2, 3, 4, [FEALTY],
       "When summoned: Grant me +1|+0 for each other Iron Dominion ally.",
       [ab("on_summon", perm("self", {"sub": [FEALTY_N, 1]}, 0))], "common",
       "a courtier in an iron-grey doublet bowing low, a dagger hidden in his sleeve", subtypes=["soldier"])
B.unit("crownguard", "Crownguard", 3, 3, 6, ["tough"],
       "Round Start: If you hold the Regalia, grant your weakest ally +2|+2.",
       [rs(perm("weakest_ally", 2, 2), cond=HOLD)], "common",
       "a towering guard in a full iron helm standing before an empty throne")
B.spell("usurpers_cut", "Usurper's Cut", 2, "fast",
        "Grant an ally +2|+0 and Elusive this round. If the enemy holds the Regalia, draw 1.",
        [temp("chosen", 2, 0), grant("chosen", "elusive", duration="round"), when(draw(1), ENEMY_HOLDS)], "common",
        "a cloaked knight slipping past a wall of pikes toward a distant throne room", target="ally_unit")
B.spell("coronation", "Coronation", 4, "slow", "Claim the Regalia. Grant all allies +1|+1.",
        [CLAIM, perm("all_allies", 1, 1)], "rare",
        "a crown being lowered onto a kneeling queen's head in a cathedral of iron")
B.unit("throne_herald", "Throne Herald", 4, 4, 5, [REGALIA],
       "When summoned: Claim the Regalia. Draw 1.", [ab("on_summon", CLAIM, draw(1))], "rare",
       "a young page in iron-grey livery ringing a great bronze hand bell from a palace balcony")
B.landmark("royal_procession", "Royal Procession", 3,
           "Round Start: If you hold the Regalia, summon a Royal Guard.",
           [rs(summon(X + "royal_guard"), cond=HOLD)], "rare",
           "a long procession of iron-clad guards marching behind a crown carried on a litter")
B.unit("royal_guard", "Royal Guard", 2, 3, 3, ["challenger"], "", [], "common",
       "a royal guard in a full-face iron visor and long dark-grey surcoat behind a tall pavise shield", token=True, subtypes=["soldier"])
B.unit("throne_knight", "Throne Knight", 5, 5, 6, [FEALTY],
       "When I attack: If you hold the Regalia, grant other attacking allies +1|+1 this round.",
       [ab("on_attack", temp("attacking_allies", 1, 1), cond=HOLD)], "epic",
       "a knight on an armoured warhorse charging under a crowned banner")
B.spell("iron_oath", "Iron Oath", 1, "burst", "Grant an ally +1|+1 for each Iron Dominion ally (up to +3|+3).",
        [perm("chosen", {"min": [FEALTY_N, 3]}, {"min": [FEALTY_N, 3]})], "common",
        "a soldier swearing an oath on an iron sword, hand on the blade", target="ally_unit", kw=[FEALTY])
B.champion_spell("seize_the_crown", "Seize the Crown", 3, "fast",
                 "Claim the Regalia. Grant your strongest ally +2|+2.",
                 [CLAIM, perm("strongest_ally", 2, 2)],
                 "a gauntleted hand snatching a red-stoned iron crown off a toppled throne")

# support cards (8)
B.unit("crown_squire", "Crown Squire", 1, 2, 3, [],
       "When summoned: If you hold the Regalia, grant me +1|+1.", [ab("on_summon", perm("self", 1, 1), cond=HOLD)],
       "common", "an eager squire sharpening a sword on a turning whetstone wheel, tongue out in concentration", support=True, subtypes=["soldier"])
B.spell("banner_of_fealty", "Banner of Fealty", 2, "slow",
        "Grant all allies +1|+0. If you hold the Regalia, grant them +1|+1 instead.",
        [when(perm("all_allies", 1, 0), NOT(HOLD)), when(perm("all_allies", 1, 1), HOLD)], "common",
        "a great iron-grey banner unfurled over a line of kneeling soldiers", support=True)
B.unit("gilded_shieldman", "Gilded Shieldman", 3, 3, 5, ["tough"],
       "When summoned: If you hold the Regalia, grant me Barrier.",
       [ab("on_summon", grant("self", "barrier"), cond=HOLD)], "common",
       "a shieldman with a gilded tower shield bearing a crown", support=True, subtypes=["soldier"])
B.unit("court_spy", "Court Spy", 2, 3, 2, ["elusive"], "When I strike the enemy Nexus: Draw 1.",
       [ab("on_nexus_strike", draw(1))], "common",
       "a masked spy in a dark court gown listening at a keyhole", support=True)
B.spell("kingmakers_decree", "Kingmaker's Decree", 5, "slow", "Claim the Regalia. Draw 2.",
        [CLAIM, draw(2)], "rare", "a wax-sealed decree with a crown stamp nailed to a palace door", support=True)
B.unit("iron_marshal", "Iron Marshal", 4, 4, 5, [FEALTY],
       "When summoned: Grant other allies +1|+1.",
       [ab("on_summon", perm("other_allies", 1, 1))], "rare",
       "an old one-armed marshal in iron plate leaning over a war map table, pinning the map with a dagger", support=True)
B.landmark("crown_vault", "Crown Vault", 2, "Round Start: If you hold the Regalia, grant your weakest ally +1|+1.",
           [rs(perm("weakest_ally", 1, 1), cond=HOLD)], "rare",
           "an iron vault door standing open on an empty velvet crown stand", support=True)
B.spell("royal_charge", "Royal Charge", 3, "fast",
        "Grant all allies +1|+1 this round. If you hold the Regalia, they also get Quick Attack this round.",
        [temp("all_allies", 1, 1), when(grant("all_allies", "quick_attack", duration="round"), HOLD)], "epic",
        "a line of iron cavalry charging with lances lowered under a royal standard", support=True)

ch.deck = {X + "aurenne": 2, X + "seize_the_crown": 2, X + "pretenders_page": 2, X + "iron_courtier": 2,
           X + "crownguard": 2, X + "usurpers_cut": 2, X + "throne_herald": 2, X + "iron_oath": 2,
           X + "crown_squire": 2, X + "court_spy": 2}
ch.reward_cards = [X + "coronation", X + "royal_procession", X + "throne_knight"]

ch.stars = {
    1: S("Rightful Heir", "Game Start: Create a Seize the Crown in hand and count 1 Round Start with the Regalia "
         "toward Aurenne's level-up.", gs(create(X + "seize_the_crown"), ctr("regalia_rounds", 1))),
    2: S("Heir's Purse", "Game Start: Gain 1 mana gem and create a Pretender's Page in hand.",
         gs(gem(), create(X + "pretenders_page"))),
    3: S("Crown of Iron", "When you claim the Regalia: Grant all allies +1|+1.",
         ab("regalia_claimed", perm("all_allies", 1, 1))),
    4: S("Heavy Is the Head", "Round Start: If you hold the Regalia, draw 1 more.",
         rs(draw(1), cond=HOLD)),
    5: S("Sworn Banners", "When you summon an Iron Dominion ally: Grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_region", region=ID))),
    6: S("Long Live the Queen", "Round Start: If you hold the Regalia and have held it at 6 Round Starts, you win.",
         rs(op("win_game", reason="the Uncrowned is crowned"), cond=[HOLD, cmp(C("regalia_rounds"), ">=", 6)])),
}
ch.alone3 = True
ch.sig = ("Red-Stone Circlet", 1, 2, ["tough"])
ch.sig_text = "+1|+2 and Tough. When I strike the enemy Nexus: Claim the Regalia and draw 1."
ch.sig_abilities = [ab("on_nexus_strike", CLAIM, draw(1))]
ch.relic = ("Crown of the Uncrowned", "When you claim the Regalia: Draw 1.", [ab("regalia_claimed", draw(1))])
ch.mark3 = ("Mark of the Uncrowned", "She has never worn it. She has never stopped chasing it.",
            "When an ally strikes the enemy Nexus while you hold the Regalia: Grant it +1|+1.",
            [ab("ally_strikes_nexus", perm("event_unit", 1, 1), cond=HOLD)])
ch.mark6 = ("Mark of the Red-Stone Crown", "The throne is iron so that it outlasts every queen. Except one.",
            "Round Start: If you hold the Regalia, grant your champions +2|+2.",
            [rs(perm("ally_champions", 2, 2), cond=HOLD)])
ch.item = dict(slug="signet_of_fealty", name="Signet of Fealty", rarity="rare", slots=["unit"],
               text="When summoned: If you hold the Regalia, grant me +2|+2.",
               look="a heavy iron signet ring stamped with a crown", arch="empower",
               abilities=[ab("on_summon", perm("self", 2, 2), cond=HOLD)])
ch.level_items = level_items(("crownguard", "Crownguard", VEST), ("iron_courtier", "Iron Courtier", WHET),
                             ("pretenders_page", "Pretender's Page", VEST), ("usurpers_cut", "Usurper's Cut", THRIFT),
                             ("court_spy", "Court Spy", WHET))
ch.story = [("The Crown on the Road", "The stolen crown was seen in {adventure}, on the head of a bandit chief.",
             "Aurenne knocked him off his horse. She did not put the crown on. Not yet."),
            ("The False Court", "A lord in {adventure} has crowned himself and built a court of liars.",
             "Aurenne walked into his hall alone. His court knelt to her before he could stand."),
            ("The Kingmakers", "The old kingmakers meet in {adventure} to choose a new ruler.",
             "They argued for a week. Aurenne waited outside. On the eighth day they came out and bowed."),
            ("The Iron Throne", "The throne of Varrow stands empty in {adventure}, and every pretender wants it.",
             "Aurenne climbed the steps with the crown in her hand. Nobody tried to stop her.")]
ch.look = ("a young queen in plain iron armour without a crown, a torn royal banner on her back",
           "a ruined throne hall of iron and red banners under a grey sky")
ch.final_look = "the queen on a great iron throne, crowned, a sea of banners and spears saluting her"
ch.star_motif = "an iron crown with a single red stone"
ch.relic_look = "a dented iron crown with a single red stone on a torn velvet cushion"

# general reward cards
B.unit("crownless_wanderer", "Crownless Wanderer", 3, 3, 3, [REGALIA],
       "When summoned: If the enemy holds the Regalia, draw 1.", [ab("on_summon", draw(1), cond=ENEMY_HOLDS)],
       "common", "a tired knight walking a muddy road with a broken crown tied to his pack", general=True)
B.spell("pretenders_claim", "Pretender's Claim", 2, "slow", "Claim the Regalia. Grant an ally +1|+1.",
        [CLAIM, perm("chosen", 1, 1)], "rare", "a hand planting a crowned banner on a captured wall",
        target="ally_unit", general=True)
