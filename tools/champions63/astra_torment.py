"""Reign of Torment, four new champions (designs 32-35 of the 63; Thomas's Astralab pack, in the game only): Warden Vexis
(Shackle), Hollowmaw (Offering), Seratha (Contagion) and Dreadmaw (Terror). Every piece of each kit lives in its
champion's block below (see core.py); helpers in astra_extras.py."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)
from champions63.astra_extras import boost_deck, lu as _lu, gs, rs, re_, gem, kill, with_kw, with_sub, has_kw, sub_is, harmful

B = Batch("astra_torment", "astra_torment")
T = "astra_torment:"
RT = "Reign of Torment"


def lu(counter, n, into):
    return _lu(T, counter, n, into)


# =====================================================================================================================
# 32. Warden Vexis of the Chains: Shackle. A Shackled enemy can't block, and every hit it takes bleeds into its Nexus.
# =====================================================================================================================
B.keyword("shackle", "Shackle", "I can't block. When I take damage, my Nexus takes the same.",
          [ab("on_damaged", dmg("own_nexus", {"event_amount": True}))],
          glyph="a heavy iron manacle with a broken chain link", look="chains", ai_value=-1.2)
harmful(B)
SH = T + "shackle"


def shackle(t, **kw):
    """Shackle: can't block, and its Nexus takes what it takes."""
    return [grant(t, "cant_block", **kw), grant(t, SH, **kw), ctr("shackled")]


def bleed(n):
    return dmg("all_enemies", n, with_keyword=SH)


ch = B.champion("vexis", "Warden Vexis of the Chains", "Chain Warden", RT, "the Oubliette under the Throne",
                "Vexis keeps the keys to every cell beneath the throne. She never kills a prisoner. She chains them, and "
                "lets every blow they take ring all the way up to the throne of whoever sent them.",
                "control", ["removal", "sacrifice"], "intermediate", ["lockdown", "removal"], "tormentor", "crown")
B.form("vexis", "Warden Vexis", 3, 3, 4, [],
       "When summoned: Shackle the strongest enemy follower. When I attack: Deal 1 to each Shackled enemy. "
       "Level up: You've Shackled 4 times.",
       [ab("on_summon", shackle("strongest_enemy_follower"), cond=HAS_ENEMY), ab("on_attack", bleed(1))],
       "standing in a torchlit dungeon passage, a ring of black iron keys at her belt and a glowing violet chain in her fist",
       level_up=lu("shackled", 4, "vexis_2"))
B.form("vexis_2", "Vexis, Keeper of Keys", 3, 4, 5, ["tough"],
       "Round Start: Shackle the strongest enemy. When I attack: Deal 1 to each Shackled enemy. Level up: You've "
       "Shackled 9 times.",
       [rs(shackle("strongest_enemy"), cond=HAS_ENEMY), ab("on_attack", bleed(1))],
       "dragging a chained ogre prisoner up a spiral stair, violet sparks running along every link",
       level_up=lu("shackled", 9, "vexis_3"))
B.form("vexis_3", "Vexis, Lady of the Oubliette", 3, 6, 6, ["tough"],
       "Round Start: Shackle the strongest enemy and a random enemy. When I attack: Deal 2 to each Shackled enemy.",
       [rs(shackle("strongest_enemy"), shackle("random_enemy"), cond=HAS_ENEMY), ab("on_attack", bleed(2))],
       "enthroned above a vast pit of hanging cages, a hundred violet chains rising from the dark into her hands")
B.unit("chain_gaoler", "Chain Gaoler", 2, 2, 3, [], "When summoned: Shackle the weakest enemy.",
       [ab("on_summon", shackle("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a hunched gaoler in a leather mask swinging a short length of chain")
B.unit("manacle_hound", "Manacle Hound", 1, 2, 1, [], "When I attack: Deal 1 to each Shackled enemy.",
       [ab("on_attack", bleed(1))], "common", "a lean black hound wearing a spiked iron collar with a broken chain")
B.spell("rusted_fetters", "Rusted Fetters", 1, "burst", "Shackle an enemy.", shackle("chosen"), "common",
        "rusted iron fetters snapping shut around an armoured ankle", target="enemy_unit")
B.unit("dungeon_inquisitor", "Dungeon Inquisitor", 4, 3, 5, [], "Round Start: Shackle a random enemy.",
       [rs(shackle("random_enemy"), cond=HAS_ENEMY)], "rare",
       "a tall inquisitor in black robes holding a lantern up to a chained prisoner's face")
B.spell("drag_below", "Drag Below", 4, "slow", "Shackle every enemy with 3 or less Power. Draw 1.",
        [grant("all_enemies", "cant_block", max_power=3), grant("all_enemies", SH, max_power=3), ctr("shackled"), draw(1)],
        "rare", "violet chains erupting from cracks in the floor to drag soldiers down")
B.landmark("iron_oubliette", "Iron Oubliette", 3, "Round Start: Deal 1 to each Shackled enemy.",
           [rs(bleed(1))], "rare", "a round iron grate over a bottomless pit, chains vanishing into the dark")
B.unit("gibbet_keeper", "Gibbet Keeper", 5, 5, 5, [], "When summoned: Shackle every enemy with 2 or less Power.",
       [ab("on_summon", grant("all_enemies", "cant_block", max_power=2), grant("all_enemies", SH, max_power=2), ctr("shackled"))],
       "epic", "a giant hooded executioner carrying an iron gibbet cage on his back")
B.champion_spell("tighten_the_chains", "Tighten the Chains", 3, "fast",
                 "Shackle an enemy. Deal 1 to each Shackled enemy.", shackle("chosen") + [bleed(1)],
                 "the chain warden hauling on a violet chain as every prisoner in the hall is pulled to their knees",
                 target="enemy_unit")
B.unit("turnkey", "Turnkey", 1, 1, 2, [], "When summoned: Shackle the weakest enemy follower.",
       [ab("on_summon", shackle("weakest_enemy_follower"), cond=HAS_ENEMY)], "common",
       "a skinny boy turnkey with an enormous key on a string round his neck", support=True)
B.spell("heavy_irons", "Heavy Irons", 2, "fast", "Shackle an enemy and Stun it.", shackle("chosen") + [stun("chosen")],
        "common", "a ball and chain slamming down onto a soldier's boot", target="enemy_unit", support=True)
B.unit("gaol_warder", "Gaol Warder", 3, 3, 4, ["tough"], "When a Shackled enemy dies, draw 1 (once a round).",
       [ab("enemy_dies", draw(1), cond=has_kw(SH), per_round=1)], "rare",
       "a broad gaol warder in a studded jerkin counting cells on a slate", support=True)
B.equipment("chain_whip", "Chain Whip", 2, 1, 1, [], "When I attack: Deal 1 to each Shackled enemy.",
            [ab("on_attack", bleed(1))], "common", "a whip of fine black chain with hooked barbs", support=True)
B.landmark("penitents_rack", "Penitent's Rack", 2, "Round Start: Shackle the strongest enemy follower.",
           [rs(shackle("strongest_enemy_follower"), cond=HAS_ENEMY)], "rare",
           "a wooden rack in a stone cell, chains hanging from both ends", support=True)
B.unit("lockjaw_mastiff", "Lockjaw Mastiff", 3, 3, 2, ["quick_attack"], "When summoned: Deal 1 to each Shackled enemy.",
       [ab("on_summon", bleed(1))], "common", "a scarred mastiff with an iron muzzle straining at its leash",
       support=True)
B.spell("hanging_cages", "Hanging Cages", 5, "slow", "Shackle all enemies.",
        [grant("all_enemies", "cant_block"), grant("all_enemies", SH), ctr("shackled")], "epic",
        "iron cages dropping from a vaulted ceiling over a row of startled knights", support=True)
B.unit("keymaster_of_dolour", "Keymaster of Dolour", 4, 4, 4, [], "When summoned: Shackle and Stun the strongest enemy.",
       [ab("on_summon", shackle("strongest_enemy") + [stun("strongest_enemy")], cond=HAS_ENEMY)], "rare",
       "a pale keymaster in violet robes holding up a glowing black key", support=True)
B.unit("bound_confessor", "Bound Confessor", 2, 1, 4, [], "Round End: Shackle the weakest enemy.",
       [re_(shackle("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a chained monk murmuring confessions, his chains wrapped round an enemy's wrist", general=True)
B.spell("weight_of_iron", "Weight of Iron", 1, "fast", "Grant an enemy Vulnerable and Can't Block this round.",
        [grant("chosen", "vulnerable", "round"), grant("chosen", "cant_block", "round")], "common",
        "an iron yoke settling across a knight's shoulders", target="enemy_unit", general=True)
ch.deck = {T + "vexis": 2, T + "tighten_the_chains": 2, T + "chain_gaoler": 2, T + "manacle_hound": 2,
           T + "rusted_fetters": 2, T + "dungeon_inquisitor": 2, T + "drag_below": 2, T + "iron_oubliette": 2,
           T + "turnkey": 2, T + "heavy_irons": 2}
ch.reward_cards = [T + "gibbet_keeper", T + "gaol_warder", T + "keymaster_of_dolour"]
ch.stars = {
    1: S("Iron Collar", "Game Start: Add 1 Shackle toward my level-up. Round Start: Shackle the weakest enemy.",
         gs(ctr("shackled", 1)), rs(shackle("weakest_enemy"), cond=HAS_ENEMY)),
    2: S("Cell Rounds", "Game Start: Gain 1 mana gem and create a Rusted Fetters in hand.",
         gs(gem(), create(T + "rusted_fetters"))),
    3: S("Iron Collar III", "Game Start: Add 2 Shackles toward my level-up. Round Start: Shackle the weakest and the "
                            "strongest enemy.",
         gs(ctr("shackled", 2)), rs(shackle("weakest_enemy"), shackle("strongest_enemy"), cond=HAS_ENEMY)),
    4: S("No Mercy in the Cells", "Round Start: Your Shackled enemies are Vulnerable this round.",
         rs(grant("all_enemies", "vulnerable", "round", with_keyword=SH))),
    5: S("Wardens of the Deep", "When a Tormentor ally attacks, Shackle the weakest enemy.",
         ab("ally_attacks", shackle("weakest_enemy"), cond=[sub_is("tormentor"), HAS_ENEMY])),
    6: S("The Chain Never Breaks", "When a Shackled enemy dies, Shackle the strongest enemy and deal 2 to the enemy Nexus.",
         ab("enemy_dies", shackle("strongest_enemy") + [dmg("enemy_nexus", 2)], cond=has_kw(SH))),
}
ch.sig = ("Warden's Keyring", 1, 2, ["tough"])
ch.relic = ("Black Iron Keyring", "When one of your champions attacks, Shackle the weakest enemy follower.",
            [ab("ally_attacks", shackle("weakest_enemy_follower"), cond=[cond("event_unit_is_champion"), HAS_ENEMY])])
ch.mark3 = ("Mark of the Gaoler", "Every cell has a number. Every number has a name.",
            "When you summon a Tormentor, deal 1 to each Shackled enemy.",
            [ab("ally_summoned", bleed(1), cond=sub_is("tormentor"))])
ch.mark6 = ("Mark of the Oubliette", "Down here, even kings wear iron.",
            "Round Start: Shackle the strongest enemy and the strongest enemy follower.",
            [rs(shackle("strongest_enemy"), shackle("strongest_enemy_follower"), cond=HAS_ENEMY)])
ch.item = dict(slug="gaolers_chain", name="Gaoler's Chain", rarity="rare", slots=["unit"],
               text="When I attack: Shackle the strongest enemy follower.", look="a coil of black iron chain with a violet lock",
               arch="lockdown", abilities=[ab("on_attack", shackle("strongest_enemy_follower"), cond=HAS_ENEMY)])
ch.level_items = [(T + "manacle_hound", "base:item_whetstone", "Your Manacle Hounds start with Whetstone (+2|+0)"),
                  (T + "rusted_fetters", "base:item_insight_rune", "Your Rusted Fetters start with Insight Rune (also draw 1)"),
                  (T + "chain_gaoler", "base:item_padded_vest", "Your Chain Gaolers start with Padded Vest (+0|+3)"),
                  (T + "drag_below", "base:item_thrift_rune", "Your Drag Belows start with Thrift Rune (cost 1 less)"),
                  (T + "dungeon_inquisitor", "base:item_giants_pulse", "Your Dungeon Inquisitors start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Empty Cell", "A prisoner has slipped the chains and fled into {adventure}. Vexis goes to fetch him.",
             "The prisoner came back in heavier chains. He says the road was worse than the cell."),
            ("Keys of the Court", "Someone has copied the keys of the throne's dungeon. The copies were sold in {adventure}.",
             "Vexis melted every copy into one more link of her chain."),
            ("The Rebel Lord", "A lord who would not kneel holds out in {adventure}. The throne wants him in irons.",
             "The lord kneels now. The chain does not give him a choice."),
            ("The Last Prisoner", "The oldest prisoner in the Oubliette was taken in {adventure}, long ago. Vexis wants to know why.",
             "The answer was a name. Vexis has written it on an empty cell, and is waiting.")]
ch.look = ("Warden Vexis, a stern woman in her fifties with cropped iron-grey hair and pale violet eyes, wearing black "
           "plate over a dark violet gaoler's coat, a ring of black keys at her hip and chains wound round her forearms",
           "a torchlit dungeon of iron cells under a tyrant's throne")
ch.final_look = "enthroned above a vast pit of hanging cages, a hundred violet chains rising into her hands"
ch.star_motif = "a black iron manacle closed round a violet flame"
ch.relic_look = "a ring of black iron keys of every size, one key glowing violet"

# =====================================================================================================================
# 33. Hollowmaw, the Offering Priest: Offering. Spend your own allies on purpose; Last Breath allies pay you back.
# =====================================================================================================================
B.keyword("offering", "Offering", "To play me, you Offer one of your allies: it dies, and my effect grows from it.",
          glyph="a stone altar bowl with a single drop of blood falling into it", look="bloodglow", ai_value=0.3)
OF = T + "offering"


def offer(t):
    """Offer: kill your own ally on purpose (counts toward Hollowmaw's level-up)."""
    return [kill(t), ctr("offerings")]


LB = has_kw("last_breath")
MANY = cmp(N("allies"), ">=", 2)
ch = B.champion("hollowmaw", "Hollowmaw, the Offering Priest", "Offering Priest", RT, "the Bone Chapel",
                "Hollowmaw keeps the altar in the chapel no one else will enter. The court sends him its unwanted, and "
                "the altar sends back power. He says the dead don't mind. He has asked them.",
                "combo", ["sacrifice", "death"], "expert", ["death", "engine"], "acolyte", "maw")
ch.short = "Hollowmaw"
B.form("hollowmaw", "Hollowmaw", 3, 2, 4, [OF],
       "When summoned: Offer your weakest other follower and draw 2. Level up: You've made 4 Offerings.",
       [ab("on_summon", offer("weakest_ally_follower") + [draw(2)], cond=MANY)],
       "a gaunt hooded priest with a jaw of bare bone, laying a candle on a blood-dark altar",
       level_up=lu("offerings", 4, "hollowmaw_2"))
B.form("hollowmaw_2", "Hollowmaw, Mouth of the Altar", 3, 4, 5, [OF],
       "When an ally dies, grant me +1|+0 and draw 1 (once a round). Level up: You've made 9 Offerings.",
       [ab("ally_dies", perm("self", 1, 0)), ab("ally_dies", draw(1), per_round=1)],
       "raising a bone knife over a hollow altar as violet smoke pours from the cracks in the floor",
       level_up=lu("offerings", 9, "hollowmaw_3"))
B.form("hollowmaw_3", "Hollowmaw, the Altar Opened", 3, 6, 7, [OF],
       "When an ally dies, grant me +1|+1 and deal 1 to the enemy Nexus. Draw 1 (once a round).",
       [ab("ally_dies", perm("self", 1, 1), dmg("enemy_nexus", 1)), ab("ally_dies", draw(1), per_round=1)],
       "standing in the open jaws of a colossal stone altar-beast, the ghosts of the offered kneeling around him")
B.unit("lamb_of_the_altar", "Lamb of the Altar", 1, 1, 2, ["last_breath"], "Last Breath: Draw 1.",
       [ab("on_death", draw(1))], "common", "a frightened young novice in a white shift holding a candle")
B.unit("votive_bearer", "Votive Bearer", 2, 2, 2, ["last_breath"], "Last Breath: Summon a Lamb of the Altar.",
       [ab("on_death", summon(T + "lamb_of_the_altar"))], "common",
       "a robed acolyte carrying a tray of votive candles and small bone charms")
B.spell("blood_offering", "Blood Offering", 1, "burst",
        "Offer an ally: deal damage equal to its Power to an enemy.",
        [dmg("chosen2", {"stat": "power", "of": "chosen"})] + offer("chosen"), "common",
        "a bowl of blood tipped onto an altar, a crimson bolt leaping from it",
        targets=["ally_unit", "enemy_unit"], keywords=[OF])
B.spell("rite_of_exchange", "Rite of Exchange", 2, "fast", "Offer an ally: draw 2.", offer("chosen") + [draw(2)],
        "common", "a skeletal hand trading a coin for a beating heart over a candlelit altar",
        target="ally_unit", keywords=[OF])
B.unit("altar_butcher", "Altar Butcher", 3, 3, 3, [OF], "When summoned: Offer your weakest other follower to grant me +3|+3.",
       [ab("on_summon", perm("self", 3, 3), offer("weakest_ally_follower"), cond=MANY)], "rare",
       "a hulking butcher-priest in a blood-stained apron sharpening a cleaver on an altar stone")
B.landmark("hungering_altar", "The Hungering Altar", 3, "Round Start: Grant your Last Breath allies +1|+1.",
           [rs(with_kw(perm("all_allies", 1, 1), "last_breath"))], "rare",
           "a black stone altar with a mouth of carved teeth, candles burning in its eyes")
B.unit("hollow_choir", "Hollow Choir", 5, 4, 6, [], "When an ally dies, deal 1 to the enemy Nexus.",
       [ab("ally_dies", dmg("enemy_nexus", 1))], "epic",
       "a choir of hollow-eyed singers in bone masks, their song visible as violet smoke")
B.champion_spell("unholy_communion", "Unholy Communion", 3, "fast",
                 "Offer an ally: deal damage equal to its Power to the strongest enemy, then draw 1.",
                 [dmg("strongest_enemy", {"stat": "power", "of": "chosen"})] + offer("chosen") + [draw(1)],
                 "the bone-jawed priest holding a glowing cup over a kneeling figure as a violet beam lances out",
                 target="ally_unit", keywords=[OF])
B.unit("ashen_novice", "Ashen Novice", 1, 2, 1, ["last_breath"], "Last Breath: Grant your strongest ally +1|+1.",
       [ab("on_death", perm("strongest_ally", 1, 1))], "common",
       "a young novice dusted in grey ash, eyes closed in prayer", support=True)
B.spell("knife_of_the_rite", "Knife of the Rite", 1, "burst", "Offer an ally: refill 2 mana.",
        offer("chosen") + [op("refill_mana", amount=2)], "common",
        "a curved bone knife lying on a red altar cloth", target="ally_unit", keywords=[OF], support=True)
B.unit("reliquary_bearer", "Bone Bearer", 3, 2, 4, [], "When an ally dies, grant me +1|+1.",
       [ab("ally_dies", perm("self", 1, 1))], "common",
       "an acolyte with a reliquary of bones strapped to his back", support=True)
B.unit("martyr_of_the_maw", "Martyr of the Maw", 2, 2, 3, ["last_breath"], "Last Breath: Deal 2 to the enemy Nexus.",
       [ab("on_death", dmg("enemy_nexus", 2))], "common", "a smiling martyr walking calmly toward a smoking altar",
       support=True)
B.unit("candle_keeper", "Candle Keeper", 2, 1, 3, [], "When an ally with Last Breath dies, draw 1 (once a round).",
       [ab("ally_dies", draw(1), cond=LB, per_round=1)], "rare",
       "an old keeper lighting one black candle from another in a crypt", support=True)
B.spell("tithe_of_flesh", "Tithe of Flesh", 3, "slow", "Offer an ally: grant all your other allies +2|+1.",
        [perm("all_allies", 2, 1)] + offer("chosen"), "rare",
        "a line of acolytes kneeling as red light rises from the altar into them", target="ally_unit", keywords=[OF],
        support=True)
B.landmark("ossuary_door", "Ossuary Door", 1, "When played: Draw 1. When an ally dies, grant your champions +1|+0.",
           [ab("on_play", draw(1)), ab("ally_dies", perm("ally_champions", 1, 0))], "rare",
           "a heavy door studded with skulls, light leaking round its edge", support=True)
B.unit("feaster_of_names", "Feaster of Names", 4, 4, 4, [OF],
       "When summoned: Offer your weakest follower of another name, then revive it. I get +1|+1.",
       [ab("on_summon", perm("self", 1, 1), offer("weakest_other_follower"), op("revive", count=1), cond=MANY)],
       "epic", "a tall thin priest unrolling a scroll of names that writhe like worms", support=True)
B.unit("grave_candle", "Grave Candle", 1, 1, 2, ["last_breath"], "Last Breath: Heal your Nexus 3.",
       [ab("on_death", heal("own_nexus", 3))], "common", "a fat black candle on a gravestone, its flame burning violet",
       general=True)
B.spell("final_tithe", "Final Tithe", 2, "fast", "Kill an ally. Draw 2.", [kill("chosen"), draw(2)], "common",
        "a coin dropped into an open grave", target="ally_unit", general=True)
ch.deck = {T + "hollowmaw": 2, T + "unholy_communion": 2, T + "lamb_of_the_altar": 2, T + "votive_bearer": 2,
           T + "reliquary_bearer": 2, T + "rite_of_exchange": 2, T + "altar_butcher": 2, T + "hollow_choir": 2,
           T + "ashen_novice": 2, T + "martyr_of_the_maw": 2}
ch.reward_cards = [T + "blood_offering", T + "tithe_of_flesh", T + "hungering_altar"]
ch.stars = {
    1: S("First Candle", "Game Start: Add 1 Offering toward my level-up. Last Breath allies you summon get +1|+0.",
         gs(ctr("offerings", 1)), ab("ally_summoned", perm("event_unit", 1, 0), cond=LB)),
    2: S("Altar Stone", "Game Start: Gain 1 mana gem and create a Blood Offering in hand.",
         gs(gem(), create(T + "blood_offering"))),
    3: S("First Candle III", "Game Start: Add 2 Offerings toward my level-up. Last Breath allies you summon get +1|+1.",
         gs(ctr("offerings", 2)), ab("ally_summoned", perm("event_unit", 1, 1), cond=LB)),
    4: S("The Lambs Return", "When an ally with Last Breath dies, summon a Lamb of the Altar.",
         ab("ally_dies", summon(T + "lamb_of_the_altar"), cond=[LB, NOT(cond("event_card_is", card=T + "lamb_of_the_altar"))])),
    5: S("Acolytes of the Maw", "When an Acolyte ally dies, deal 1 to the enemy Nexus.",
         ab("ally_dies", dmg("enemy_nexus", 1), cond=sub_is("acolyte"))),
    6: S("The Altar Answers Twice", "Your Last Breath effects go off twice.",
         gs(op("echo", trigger="on_death", amount=1))),
}
ch.sig = ("Hollowmaw's Bone Knife", 1, 1, ["last_breath"])
ch.sig_text = "+1|+1. Last Breath: Draw 1."
ch.sig_abilities = [ab("on_death", draw(1))]
ch.relic = ("Censer of Ash", "When an ally dies, grant your champions +1|+0.",
            [ab("ally_dies", perm("ally_champions", 1, 0))])
ch.mark3 = ("Mark of the Bone Chapel", "The altar remembers every name it was given.",
            "When an ally with Last Breath dies, grant your strongest ally +1|+1.",
            [ab("ally_dies", perm("strongest_ally", 1, 1), cond=LB)])
ch.mark6 = ("Mark of the Opened Altar", "What is given is never lost. Only lent.",
            "Round Start: Revive your two most recently dead allies as Ephemeral.",
            [rs(op("revive", count=2, ephemeral=True))])
ch.item = dict(slug="sacrificial_knife", name="Sacrificial Knife", rarity="rare", slots=["unit"],
               text="Last Breath: Grant your champions +2|+2.", look="a curved bone knife with a violet gem in the pommel",
               arch="death", keywords=["last_breath"], abilities=[ab("on_death", perm("ally_champions", 2, 2))])
ch.level_items = [(T + "lamb_of_the_altar", "base:item_padded_vest", "Your Lambs of the Altar start with Padded Vest (+0|+3)"),
                  (T + "rite_of_exchange", "base:item_thrift_rune", "Your Rites of Exchange start with Thrift Rune (cost 1 less)"),
                  (T + "votive_bearer", "base:item_whetstone", "Your Votive Bearers start with Whetstone (+2|+0)"),
                  (T + "blood_offering", "base:item_insight_rune", "Your Blood Offerings start with Insight Rune (also draw 1)"),
                  (T + "altar_butcher", "base:item_giants_pulse", "Your Altar Butchers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Cold Altar", "The altar has gone cold, and the court is restless. Hollowmaw seeks fresh offerings in {adventure}.",
             "The altar burns again. Hollowmaw did not say what he put on it."),
            ("A God's Appetite", "Something in {adventure} has been eating the offerings meant for the throne.",
             "It was a hungry god, and now it is a hungry ghost. Hollowmaw keeps it in a jar."),
            ("The Unwilling", "The offerings have started running away. They hide in {adventure}.",
             "They came back of their own accord. Hollowmaw says the altar called them."),
            ("The Great Rite", "The court asks for one great offering to bless its reign. It must be made in {adventure}.",
             "The rite is done. The throne is stronger, and the chapel is very quiet.")]
ch.look = ("Hollowmaw, a gaunt hooded priest with a lower jaw of bare grey bone, sunken violet eyes and long spidery "
           "hands, wearing layered black and blood-red vestments hung with small bone charms",
           "a candlelit bone chapel with a black stone altar")
ch.final_look = "standing in the open jaws of a colossal stone altar-beast, ghosts of the offered kneeling around him"
ch.star_motif = "a stone altar bowl with a violet flame rising from blood"
ch.relic_look = "a black iron censer shaped like a skull, grey ash smoke curling from its eyes"

# =====================================================================================================================
# 34. Seratha, Plague Mother: Contagion. The sickness spreads along the enemy's line each Round Start.
# =====================================================================================================================
B.keyword("contagion", "Contagion", "Round Start: I take 1, and the units beside me catch Contagion.",
          [rs(dmg("self", 1), grant("neighbours", T + "contagion"), ctr("contagion", 1, side="enemy"))],
          glyph="a cracked green-violet blister with three spores drifting out", look="bloodglow", ai_value=-1.0)
harmful(B)
CT = T + "contagion"


def infect(t, **kw):
    return [grant(t, CT, **kw), ctr("contagion")]


SICK = has_kw(CT)
ch = B.champion("seratha", "Seratha, Plague Mother", "Plague Mother", RT, "the Sickhouse Wing",
                "When the tyrant needs a city emptied, he does not send soldiers. He sends Seratha and her children: "
                "rats, flies and fevers, all of whom love her dearly.",
                "control", ["removal", "defence"], "intermediate", ["lockdown", "removal"], "witch", "skull")
ch.short = "Seratha"
B.form("seratha", "Seratha", 3, 2, 4, [],
       "When summoned: Give the strongest enemy Contagion. When an enemy with Contagion dies, grant me +1|+1. "
       "Level up: Contagion has spread 6 times.",
       [ab("on_summon", infect("strongest_enemy"), cond=HAS_ENEMY), ab("enemy_dies", perm("self", 1, 1), cond=SICK)],
       "cradling a glass flask of green fever-light as rats swarm around the hem of her robe",
       level_up=lu("contagion", 6, "seratha_2"))
B.form("seratha_2", "Seratha, Mother of Fevers", 3, 3, 5, [],
       "Round Start: Give a random enemy Contagion. When an enemy with Contagion dies, grant all allies +1|+0. "
       "Level up: Contagion has spread 14 times.",
       [rs(infect("random_enemy"), cond=HAS_ENEMY), ab("enemy_dies", perm("all_allies", 1, 0), cond=SICK)],
       "walking through a deserted plague street wrapped in a swarm of violet flies",
       level_up=lu("contagion", 14, "seratha_3"))
B.form("seratha_3", "Seratha, the Pale Mother", 3, 5, 6, [],
       "Round Start: Give the strongest enemy and a random enemy Contagion. When an enemy with Contagion dies, grant all "
       "allies +1|+1 and deal 1 to the enemy Nexus.",
       [rs(infect("strongest_enemy"), infect("random_enemy"), cond=HAS_ENEMY),
        ab("enemy_dies", perm("all_allies", 1, 1), dmg("enemy_nexus", 1), cond=SICK)],
       "rising over a city of green-lit windows, a vast cloak of plague mist spreading from her arms")
B.unit("rat_herald", "Rat Herald", 1, 1, 2, [], "When summoned: Give a random enemy Contagion.",
       [ab("on_summon", infect("random_enemy"), cond=HAS_ENEMY)], "common",
       "a giant rat in a tiny herald's tabard blowing a cracked horn", subtypes=["tormentor", "vermin"])
B.unit("fever_nurse", "Fever Nurse", 2, 2, 3, [], "When an enemy with Contagion dies, heal your Nexus 2.",
       [ab("enemy_dies", heal("own_nexus", 2), cond=SICK)], "common",
       "a masked plague nurse carrying a basin of green-glowing water")
B.landmark("pox_censer", "Pox Censer", 2, "Round Start: Give the weakest enemy Contagion.",
           [rs(infect("weakest_enemy"), cond=HAS_ENEMY)], "common",
           "a hanging censer leaking green smoke over a city wall")
B.spell("miasma", "Miasma", 2, "burst", "Deal 1 to each enemy with Contagion. Draw 1.", [dmg("all_enemies", 1, with_keyword=CT), draw(1)],
        "common", "a rolling wave of green miasma pouring through a soldiers' camp")
B.unit("blight_brood", "Blight Brood", 3, 3, 2, [], "When summoned: Give every enemy with 2 or less Power Contagion.",
       [ab("on_summon", infect("all_enemies", max_power=2))], "rare",
       "a writhing heap of plague grubs with a single violet eye", subtypes=["tormentor", "vermin"])
B.unit("carrion_priest", "Carrion Priest", 4, 3, 5, [], "When an enemy with Contagion dies, summon a Rat Herald.",
       [ab("enemy_dies", summon(T + "rat_herald"), cond=SICK)], "rare",
       "a crow-masked priest scattering seed for the rats at his feet")
B.spell("epidemic", "Epidemic", 6, "slow", "Give all enemies Contagion. Deal 1 to all enemies.",
        infect("all_enemies") + [dmg("all_enemies", 1)], "epic",
        "a whole army doubled over as a green fog rolls across the battlefield")
B.champion_spell("plague_bloom", "Plague Bloom", 3, "fast", "Give an enemy and the units beside it Contagion. Deal 1 to them.",
                 infect("chosen") + [grant("chosen_neighbours", CT), dmg("chosen", 1), dmg("chosen_neighbours", 1)],
                 "the plague mother breathing a bloom of green spores over a line of soldiers", target="enemy_unit")
B.unit("fever_leech", "Fever Leech", 1, 1, 1, ["lifesteal"], "When summoned: Give the weakest enemy Contagion.",
       [ab("on_summon", infect("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a swollen violet leech on a wet stone", support=True, subtypes=["tormentor", "vermin"])
B.spell("bad_air", "Bad Air", 1, "burst", "Give an enemy Contagion and deal 1 to it.", infect("chosen") + [dmg("chosen", 1)], "common",
        "a puff of sick yellow air from a sewer grate", target="enemy_unit", support=True)
B.unit("sickhouse_matron", "Sickhouse Matron", 3, 2, 5, [], "Round End: Deal 1 to each enemy with Contagion.",
       [re_(dmg("all_enemies", 1, with_keyword=CT))], "rare",
       "a stout matron with a ring of keys and a plague mask pushed up on her forehead", support=True)
B.unit("plague_rat_swarm", "Plague Rat Swarm", 2, 2, 2, ["scout"], "When I attack: Give the strongest enemy Contagion.",
       [ab("on_attack", infect("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a carpet of rats pouring over a city wall", support=True, subtypes=["tormentor", "vermin"])
B.spell("quarantine", "Quarantine", 2, "fast", "Stun an enemy and the units beside it. Give them Contagion.",
        [stun("chosen"), stun("chosen_neighbours")] + infect("chosen") + [grant("chosen_neighbours", CT)], "rare",
        "soldiers boarding up a house door marked with a violet cross", target="enemy_unit", support=True)
B.landmark("plague_pit", "Plague Pit", 2, "When played: Give all enemies Contagion. When an enemy with Contagion dies, grant your strongest ally +1|+1.",
           [ab("on_play", infect("all_enemies")), ab("enemy_dies", perm("strongest_ally", 1, 1), cond=SICK)], "rare",
           "a lime-covered pit outside a city wall, crows on its rim", support=True)
B.unit("bubo_hulk", "Bubo Hulk", 5, 5, 6, [], "When I'm dealt damage, give the strongest enemy Contagion.",
       [ab("on_damaged", infect("strongest_enemy"), cond=HAS_ENEMY)], "rare",
       "a massive diseased brute covered in glowing violet boils", support=True)
B.unit("rot_physician", "Rot Physician", 4, 3, 4, [], "When summoned: Deal 1 to each enemy with Contagion twice.",
       [ab("on_summon", dmg("all_enemies", 1, with_keyword=CT), dmg("all_enemies", 1, with_keyword=CT))], "epic",
       "a plague doctor with a long beak mask holding up a pair of bone saws", support=True)
B.unit("sewer_whisperer", "Sewer Whisperer", 2, 2, 2, [], "When summoned: Summon a Plague Rat.",
       [ab("on_summon", summon(T + "plague_rat"))], "common",
       "a ragged girl crouching at a sewer mouth, rats climbing onto her shoulders", general=True)
B.unit("plague_rat", "Plague Rat", 1, 1, 1, [], "", [], None, "a mangy rat with glowing violet eyes", token=True,
       subtypes=["vermin"])
B.spell("fester", "Fester", 3, "slow", "Deal 1 to all enemies, then 2 more to the weakest enemy.",
        [dmg("all_enemies", 1), dmg("weakest_enemy", 2)], "common", "a battlefield of wilting grass and sick soldiers",
        general=True)
ch.deck = {T + "seratha": 2, T + "plague_bloom": 2, T + "rat_herald": 2, T + "fever_nurse": 2, T + "pox_censer": 2,
           T + "miasma": 2, T + "blight_brood": 2, T + "carrion_priest": 2, T + "fever_leech": 2, T + "bad_air": 2}
ch.reward_cards = [T + "epidemic", T + "sickhouse_matron", T + "rot_physician"]
ch.stars = {
    1: S("First Fever", "Game Start: Add 2 Contagion toward my level-up. Round Start: Give the weakest enemy Contagion.",
         gs(ctr("contagion", 2)), rs(infect("weakest_enemy"), cond=HAS_ENEMY)),
    2: S("Sick Wind", "Game Start: Gain 1 mana gem and create a Miasma in hand.", gs(gem(), create(T + "miasma"))),
    3: S("First Fever III", "Game Start: Add 4 Contagion toward my level-up. Round Start: Give the weakest enemy and a "
                            "random enemy Contagion.",
         gs(ctr("contagion", 4)), rs(infect("weakest_enemy"), infect("random_enemy"), cond=HAS_ENEMY)),
    4: S("Burning Fever", "Round Start: Deal 1 more to each enemy with Contagion.",
         rs(dmg("all_enemies", 1, with_keyword=CT))),
    5: S("Mother's Children", "When a Vermin ally attacks, give the strongest enemy Contagion.",
         ab("ally_attacks", infect("strongest_enemy"), cond=[sub_is("vermin"), HAS_ENEMY])),
    6: S("The Pale Death", "When an enemy with Contagion dies, every enemy catches Contagion.",
         ab("enemy_dies", infect("all_enemies"), cond=SICK)),
}
ch.sig = ("Seratha's Fever Flask", 1, 1, ["lifesteal"])
ch.relic = ("Flask of First Fever", "When an enemy with Contagion dies, grant your champions +1|+1.",
            [ab("enemy_dies", perm("ally_champions", 1, 1), cond=SICK)])
ch.mark3 = ("Mark of the Sickhouse", "She knows every cough in the city by name.",
            "When you summon an ally that costs 2 or less, give a random enemy Contagion.",
            [ab("ally_summoned", infect("random_enemy"), cond=[cmp({"event_cost": True}, "<=", 2), HAS_ENEMY])])
ch.mark6 = ("Mark of the Pale Mother", "Every child of hers is a gift. Most are fevers.",
            "Round End: Deal 1 to each enemy with Contagion and heal your Nexus 1.",
            [re_(dmg("all_enemies", 1, with_keyword=CT), heal("own_nexus", 1))])
ch.item = dict(slug="plague_mask", name="Plague Mask", rarity="rare", slots=["unit"],
               text="When I attack: Give the strongest enemy Contagion.", look="a long-beaked plague mask with violet glass eyes",
               arch="lockdown", abilities=[ab("on_attack", infect("strongest_enemy"), cond=HAS_ENEMY)])
ch.level_items = [(T + "rat_herald", "base:item_padded_vest", "Your Rat Heralds start with Padded Vest (+0|+3)"),
                  (T + "miasma", "base:item_thrift_rune", "Your Miasmas start with Thrift Rune (cost 1 less)"),
                  (T + "fever_nurse", "base:item_whetstone", "Your Fever Nurses start with Whetstone (+2|+0)"),
                  (T + "bad_air", "base:item_insight_rune", "Your Bad Airs start with Insight Rune (also draw 1)"),
                  (T + "carrion_priest", "base:item_giants_pulse", "Your Carrion Priests start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Healthy Town", "A town in {adventure} has never once been sick. The tyrant finds that suspicious.",
             "It has been sick once now. Seratha says it will build character."),
            ("The Cure", "A healer in {adventure} claims to have a cure for every fever. Seratha would like to meet her.",
             "The cure worked on everything except Seratha's newest fever. She has named it after the healer."),
            ("Lost Children", "Seratha's rats have stopped coming home. The last ones were seen in {adventure}.",
             "A rival had been feeding them. They came home fatter, and the rival did not come home at all."),
            ("The Pale Season", "The tyrant asks for a plague season to break the rebels hiding in {adventure}.",
             "The season passed. The rebels remember it, and Seratha remembers each of them.")]
ch.look = ("Seratha, a pale elegant woman in a high-collared black and violet gown, half her face hidden by a delicate "
           "silver plague mask, sickly green light in her eyes, rats and violet flies gathered around her",
           "a deserted plague street in a gothic city at night")
ch.final_look = "rising over a city of green-lit windows, a cloak of plague mist spreading from her arms"
ch.star_motif = "a cracked violet blister releasing three glowing spores"
ch.relic_look = "a small round glass flask of swirling green fever-light, stoppered with a silver skull"

# =====================================================================================================================
# 35. Dreadmaw: Terror. Big nightmare beasts that the small can't stand in front of.
# =====================================================================================================================
TERROR_BELOW = {"sub": [{"stat": "power", "of": "self"}, 1]}
B.keyword("terror", "Terror", "When I attack: Enemies with less Power than me can't block this round.",
          [ab("on_attack", grant("all_enemies", "cant_block", "round", max_power=TERROR_BELOW))],
          glyph="a pair of huge glowing eyes in a black shadow", look="shadow", ai_value=1.0)
TR = T + "terror"
ch = B.champion("dreadmaw", "Dreadmaw", "Nightmare Beast", RT, "the Night Kennels",
                "Dreadmaw is what the tyrant's children dream of when they have been bad. Some nights it does not stay "
                "in the dream. It grows on fear, and the court is very afraid.",
                "aggro", ["growth", "evasion"], "beginner", ["giants", "assault"], "beast", "maw")
B.form("dreadmaw", "Dreadmaw", 4, 4, 4, [TR],
       "Round Start: Grant me +1|+0. Level up: Allies have struck the enemy Nexus 4 times.",
       [rs(perm("self", 1, 0))],
       "a huge wolf-like nightmare beast of black smoke and violet eyes crouching in a moonlit throne room",
       level_up=lu("nexus_strikes", 4, "dreadmaw_2"))
B.form("dreadmaw_2", "Dreadmaw, Night Terror", 4, 6, 6, [TR],
       "Round Start: Grant all allies +1|+0. When I strike the enemy Nexus: Grant your Terror allies +1|+1. "
       "Level up: Allies have struck the enemy Nexus 10 times.",
       [rs(perm("all_allies", 1, 0)), ab("on_nexus_strike", with_kw(perm("all_allies", 1, 1), TR))],
       "the nightmare beast bursting through a bedroom wall, its shadow filling the whole castle",
       level_up=lu("nexus_strikes", 10, "dreadmaw_3"))
B.form("dreadmaw_3", "Dreadmaw, Devourer of Dreams", 4, 9, 8, [TR, "overwhelm"],
       "Round Start: Grant all allies +2|+0. When you summon an ally, grant it Terror.",
       [rs(perm("all_allies", 2, 0)), ab("ally_summoned", grant("event_unit", TR))],
       "a colossal shadow beast swallowing the moon over the tyrant's castle")
B.unit("shadow_jackal", "Shadow Jackal", 1, 2, 1, [TR], "", [], "common",
       "a thin black jackal made of smoke with violet eyes", subtypes=["beast"])
B.unit("nightmare_stalker", "Nightmare Stalker", 3, 4, 2, [TR], "When I attack: Grant me +1|+0 this round.",
       [ab("on_attack", temp("self", 1, 0))], "common",
       "a long-limbed shadow cat stalking along castle battlements", subtypes=["beast"])
B.unit("dread_packleader", "Dread Packleader", 4, 4, 4, [TR], "When summoned: Grant your other Beasts +1|+0.",
       [ab("on_summon", with_sub(perm("other_allies", 1, 0), "beast"))], "rare",
       "a scarred shadow wolf howling as smaller wolves gather behind it", subtypes=["beast"])
B.spell("feast_of_fear", "Feast of Fear", 2, "burst", "Grant an ally +2|+1. If it has Terror, also draw 1.",
        [perm("chosen", 2, 1), when(draw(1), has_kw(TR))], "common",
        "a shadow beast devouring a ghostly scream that pours from a fleeing soldier", target="ally_unit")
B.spell("bad_dream", "Bad Dream", 1, "fast", "Grant an enemy -2|-0 this round. Draw 1.", [temp("chosen", -2, 0), draw(1)], "common",
        "a sleeping knight twisting in bed as shadow claws reach from under it", target="enemy_unit")
B.landmark("night_kennels", "The Night Kennels", 3, "Round Start: Grant your strongest ally +2|+0.",
           [rs(perm("strongest_ally", 2, 0))], "rare", "a row of iron kennels under the castle, violet eyes glowing in each")
B.unit("mire_horror", "Horror of the Mire", 7, 8, 8, [TR, "overwhelm"], "", [], "epic",
       "an enormous many-eyed shadow rising out of a black bog", subtypes=["beast"])
B.champion_spell("nightmare_roar", "Nightmare Roar", 3, "fast", "Grant an ally +3|+2 and Terror. Draw 1.",
                 [perm("chosen", 3, 2), grant("chosen", TR), draw(1)],
                 "the nightmare beast roaring as a shockwave of violet shadow blows out every torch", target="ally_unit")
B.unit("whimpering_cur", "Gloom Cur", 1, 1, 2, [], "When summoned: Grant your strongest ally +1|+0.",
       [ab("on_summon", perm("strongest_ally", 1, 0))], "common", "a small shadow dog with too many teeth",
       support=True, subtypes=["beast"])
B.spell("dread_hunt", "Dread Hunt", 2, "fast", "Grant an ally +2|+2 this round. If it has Terror, Rally.",
        [temp("chosen", 2, 2), when(rally(), has_kw(TR))], "rare", "shadow beasts loping after a fleeing rider",
        target="ally_unit", support=True)
B.unit("gorged_terror", "Gorged Terror", 5, 6, 5, [TR], "When I strike the enemy Nexus: Grant me +2|+2.",
       [ab("on_nexus_strike", perm("self", 2, 2))], "rare", "a bloated shadow beast with a belly full of violet light",
       support=True, subtypes=["beast"])
B.unit("night_mare", "Night Mare", 3, 3, 3, ["quick_attack"], "When summoned: Grant your Terror allies +1|+0.",
       [ab("on_summon", with_kw(perm("all_allies", 1, 0), TR))], "common", "a black horse of smoke with violet flame hooves",
       support=True, subtypes=["beast"])
B.spell("sudden_fright", "Sudden Fright", 1, "burst", "Stun an enemy with 3 or less Power.", [stun("chosen", max_power=3)],
        "common", "a soldier frozen in terror at the sight of glowing eyes in the dark", target="enemy_unit",
        support=True)
B.equipment("fang_collar", "Fang Collar", 2, 2, 1, [], "When I attack: Grant me +1|+0 this round for each enemy.",
            [ab("on_attack", temp("self", N("enemies"), 0))], "common", "a spiked collar of black fangs",
            support=True)
B.landmark("moonless_night", "Moonless Night", 2, "Round Start: Grant your Terror allies +1|+0.",
           [rs(with_kw(perm("all_allies", 1, 0), TR))], "rare", "a black sky with no moon over a silent castle",
           support=True)
B.unit("dream_eater", "Dream Eater", 6, 7, 6, [TR], "When summoned: Grant all allies +1|+0.",
       [ab("on_summon", perm("all_allies", 1, 0))], "epic", "a tapir-like shadow beast inhaling a stream of glowing dreams",
       support=True, subtypes=["beast"])
B.unit("fear_hound", "Fear Hound", 2, 3, 2, [], "When I attack: Grant me +1|+0 this round.",
       [ab("on_attack", temp("self", 1, 0))], "common", "a grey hound with bared teeth and raised hackles",
       general=True, subtypes=["beast"])
B.spell("loom_large", "Loom Large", 2, "fast", "Grant an ally +3|+3 this round.", [temp("chosen", 3, 3)], "common",
        "a beast's shadow stretching enormous up a castle wall", target="ally_unit", general=True)
ch.deck = {T + "dreadmaw": 2, T + "nightmare_roar": 2, T + "shadow_jackal": 2, T + "nightmare_stalker": 2,
           T + "dread_packleader": 2, T + "feast_of_fear": 2, T + "bad_dream": 2, T + "mire_horror": 2,
           T + "whimpering_cur": 2, T + "night_mare": 2}
ch.reward_cards = [T + "night_kennels", T + "gorged_terror", T + "dream_eater"]
ch.stars = {
    1: S("Things Under the Bed", "Game Start: Add 1 Nexus strike toward my level-up. When an ally with Terror attacks, "
                                 "grant it +1|+0 this round.",
         gs(ctr("nexus_strikes", 1)), ab("ally_attacks", temp("event_unit", 1, 0), cond=has_kw(TR))),
    2: S("Night Howl", "Game Start: Gain 1 mana gem and create a Shadow Jackal in hand.", gs(gem(), create(T + "shadow_jackal"))),
    3: S("Things Under the Bed III", "Game Start: Add 2 Nexus strikes toward my level-up. When an ally with Terror "
                                     "attacks, grant it +2|+0 this round.",
         gs(ctr("nexus_strikes", 2)), ab("ally_attacks", temp("event_unit", 2, 0), cond=has_kw(TR))),
    4: S("Nowhere to Hide", "When an ally with Terror attacks, enemies with Power equal to its own can't block this round either.",
         ab("ally_attacks", grant("all_enemies", "cant_block", "round", max_power={"stat": "power", "of": "event_unit"}),
            cond=has_kw(TR))),
    5: S("The Pack Hunts", "Your Beasts have Terror.", ab("ally_summoned", grant("event_unit", TR), cond=sub_is("beast"))),
    6: S("Endless Night", "Your allies have Terror. The first time an ally strikes the enemy Nexus each round, Rally.",
         ab("ally_summoned", grant("event_unit", TR)), ab("ally_strikes_nexus", rally(), per_round=1)),
}
ch.sig = ("Dreadmaw's Black Fang", 2, 1, ["overwhelm"])
ch.relic = ("Collar of Bad Dreams", "Round Start: Grant your champions +1|+0 and your strongest ally Terror this round.",
            [rs(perm("ally_champions", 1, 0), grant("strongest_ally", TR, "round"))])
ch.mark3 = ("Mark of the Night Kennels", "Feed it fear, and it never stops growing.",
            "Round Start: Grant your strongest ally Terror and +1|+1.",
            [{'trigger': 'round_start', 'effects': [{'op': 'grant_keyword', 'target': 'strongest_ally', 'keyword': 'astra_torment:terror', 'duration': 'permanent'}, {'op': 'buff', 'target': 'strongest_ally', 'power': 1, 'health': 1, 'duration': 'permanent'}], 'conditions': [{'type': 'compare', 'left': {'count': 'allies'}, 'op': '>=', 'right': 1}]}])
ch.mark6 = ("Mark of the Devourer", "The dream ends when it is done eating.",
            "When an ally strikes the enemy Nexus, grant all allies Terror this round.",
            [{'trigger': 'ally_strikes_nexus', 'effects': [{'op': 'grant_keyword', 'target': 'all_allies', 'keyword': 'astra_torment:terror', 'duration': 'round'}]}])
ch.item = dict(slug="nightmare_fang", name="Nightmare Fang", rarity="rare", slots=["unit"],
               text="+2|+0. When I strike the enemy Nexus: Grant your strongest ally +1|+1.",
               look="a long black fang wrapped in violet thread", arch="assault", power=2,
               abilities=[ab("on_nexus_strike", perm("strongest_ally", 1, 1))])
ch.level_items = [(T + "shadow_jackal", "base:item_whetstone", "Your Shadow Jackals start with Whetstone (+2|+0)"),
                  (T + "feast_of_fear", "base:item_thrift_rune", "Your Feasts of Fear start with Thrift Rune (cost 1 less)"),
                  (T + "nightmare_stalker", "base:item_padded_vest", "Your Nightmare Stalkers start with Padded Vest (+0|+3)"),
                  (T + "bad_dream", "base:item_insight_rune", "Your Bad Dreams start with Insight Rune (also draw 1)"),
                  (T + "dread_packleader", "base:item_giants_pulse", "Your Dread Packleaders start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Sweet Dreams", "The people of {adventure} have stopped having nightmares. Dreadmaw is hungry.",
             "They dream of Dreadmaw now. It is very well fed."),
            ("The Dream Hunter", "A hunter of nightmares has come to {adventure} with silver nets.",
             "The hunter has nightmares of his own now. One of them is very large."),
            ("The Brave Child", "In {adventure} lives a child who is afraid of nothing at all.",
             "The child is still afraid of nothing. Dreadmaw has decided it likes her, and visits."),
            ("The Long Night", "The tyrant asks Dreadmaw to make one night in {adventure} last forever.",
             "The night ended in the end. Nobody in that land sleeps with the lamp off now.")]
ch.look = ("Dreadmaw, a huge wolf-like nightmare beast made of black smoke and shadow fur, a crown of curling horns, "
           "rows of pale teeth and many glowing violet eyes",
           "a moonlit throne room with tall stained-glass windows")
ch.final_look = "a colossal shadow beast swallowing the moon over the tyrant's castle"
ch.star_motif = "a pair of huge glowing violet eyes in black smoke"
ch.relic_look = "a heavy spiked collar of black iron with a violet gem that looks like an eye"

# Sim tuning (2026-12-07, tools/champion_matchups.gd games=4 vs the 40 base champions): the weakest starting decks get
# bigger followers (key: (Power, Health, champion's first form too)).
TUNING = {"hollowmaw": (2, 2, True), "seratha": (1, 1, False)}
for _c in B.champions:
    if _c.key in TUNING:
        boost_deck(B, _c, *TUNING[_c.key])
