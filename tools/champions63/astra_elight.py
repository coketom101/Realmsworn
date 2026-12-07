"""Order of the Eternal Light, four new champions (designs 36-39 of the 63; Thomas's Astralab pack, in the game only):
Saint Odile (Bellsong), Brother Benedikt (Reliquary), Lady Ysmeine (Hymn) and Sir Lumen (Lightwatch). Every piece of
each kit lives in its champion's block below (see core.py); helpers in astra_extras.py."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)
from champions63.astra_extras import boost_deck, lu as _lu, gs, rs, re_, gem, kill, with_kw, with_sub, has_kw, sub_is

B = Batch("astra_elight", "astra_elight")
E = "astra_elight:"
OL = "Order of the Eternal Light"
BLESSED = E + "blessed_keyword"
JUDGEMENT = E + "judgement_keyword"


def lu(counter, n, into):
    return _lu(E, counter, n, into)


# =====================================================================================================================
# 36. Saint Odile the Bellwarden: Bellsong. Every Hallowed death rings the bell for the whole line.
# =====================================================================================================================
HAL = has_kw("hallowed")
B.keyword("bellsong", "Bellsong", "When a Hallowed ally dies, the bell tolls: grant all allies +1|+1. Draw 1 (once a round).",
          [ab("ally_dies", perm("all_allies", 1, 1), ctr("tolls"), cond=HAL), ab("ally_dies", draw(1), cond=HAL, per_round=1)],
          glyph="a great bronze bell with a single golden ray ringing out", look="halo", ai_value=0.6)
BS = E + "bellsong"
ch = B.champion("odile", "Saint Odile the Bellwarden", "Bellwarden", OL, "the Dawnspire Belfry",
                "Odile rings the great bell of the Dawnspire for every knight of the order who falls. The bell has never "
                "rung for nothing: each toll calls the fallen one's courage down onto everyone still standing.",
                "midrange", ["death", "growth"], "beginner", ["death", "bulwark"], "templar", "sun")
B.form("odile", "Saint Odile", 3, 2, 4, [BS],
       "When summoned: Grant your other allies Hallowed. Level up: The bell has tolled 3 times.",
       [ab("on_summon", grant("other_allies", "hallowed"))],
       "a young saint in white and gold pulling the rope of a great bronze bell, light spilling from the belfry",
       level_up=lu("tolls", 3, "odile_2"))
B.form("odile_2", "Odile, Voice of the Bell", 3, 3, 5, [BS],
       "Round Start: Grant your weakest ally Hallowed and +1|+1. Level up: The bell has tolled 8 times.",
       [rs(grant("weakest_ally", "hallowed"), perm("weakest_ally", 1, 1))],
       "standing on the belfry ledge at dawn as golden sound rings out over a kneeling army",
       level_up=lu("tolls", 8, "odile_3"))
B.form("odile_3", "Odile, the Dawn Bell", 3, 5, 6, [BS],
       "Round Start: Grant your weakest ally Hallowed and +1|+1. When a Hallowed ally dies, deal 1 to all enemies.",
       [rs(grant("weakest_ally", "hallowed"), perm("weakest_ally", 1, 1)), ab("ally_dies", dmg("all_enemies", 1), cond=HAL)],
       "floating before a colossal golden bell in the sky, rings of light spreading across the battlefield below")
B.unit("bell_novice", "Bell Novice", 1, 1, 2, ["hallowed"], "", [], "common",
       "a young novice in white robes clutching a small handbell")
B.unit("vigil_templar", "Vigil Templar", 2, 2, 3, ["hallowed"], "When summoned: Grant an ally +1|+0.",
       [ab("on_summon", perm("strongest_other_ally", 1, 0))], "common",
       "a templar kneeling in prayer before a chapel candle, sword point down")
B.spell("last_rites", "Last Rites", 1, "burst", "Grant an ally Hallowed and +1|+1.",
        [grant("chosen", "hallowed"), perm("chosen", 1, 1)], "common",
        "a priest's hand tracing a golden sign over a wounded knight's brow", target="ally_unit")
B.unit("knight_of_the_knell", "Knight of the Knell", 4, 4, 4, ["hallowed", "tough"], "", [], "rare",
       "a heavy knight with a bell engraved on his breastplate, standing guard at a belfry door")
B.landmark("dawnspire_belfry", "Dawnspire Belfry", 2, "When played: Grant your allies Hallowed. When a Hallowed ally dies, grant your champions +1|+1.",
           [ab("on_play", grant("all_allies", "hallowed")), ab("ally_dies", perm("ally_champions", 1, 1), cond=HAL)], "rare",
           "a tall white belfry tower with a great bronze bell glowing at sunrise")
B.spell("death_knell", "Death Knell", 2, "fast", "Kill an ally with Hallowed. Deal 3 to an enemy.",
        [kill("chosen"), dmg("chosen2", 3)], "common",
        "a bell tolling as a golden shockwave strikes down an enemy knight", targets=["ally_unit", "enemy_unit"])
B.unit("bell_choir_martyr", "Bell-Choir Martyr", 3, 3, 3, ["hallowed", "last_breath"], "Last Breath: Draw 1.",
       [ab("on_death", draw(1))], "rare", "a choir monk in gold-trimmed robes singing with arms spread wide")
B.champion_spell("toll_the_great_bell", "Toll the Great Bell", 3, "slow",
                 "Grant all allies Hallowed and +0|+1.",
                 [grant("all_allies", "hallowed"), perm("all_allies", 0, 1)],
                 "the bellwarden striking the great bell as golden sound waves wash over kneeling knights")
B.unit("candle_bearer", "Candle Bearer", 1, 2, 1, ["hallowed"], "", [], "common",
       "a smiling acolyte carrying a tall golden candle", support=True)
B.spell("ring_for_the_fallen", "Ring for the Fallen", 2, "burst", "Grant an ally Hallowed. Draw 1.",
        [grant("chosen", "hallowed"), draw(1)], "common", "a single bell rope swinging in an empty chapel",
        target="ally_unit", support=True)
B.unit("belltower_guard", "Belltower Guard", 3, 2, 5, ["hallowed", "tough"], "", [], "common",
       "a stout guard in white plate standing at the foot of a belltower stair", support=True)
B.unit("mourning_sister", "Mourning Sister", 2, 2, 2, [], "When a Hallowed ally dies, grant me +2|+1.",
       [ab("ally_dies", perm("self", 2, 1), cond=HAL)], "common",
       "a sister of the order in a grey veil laying a white rose on a fallen knight", support=True)
B.landmark("chapel_of_echoes", "Chapel of Echoes", 2, "Round Start: Grant your weakest ally Hallowed.",
           [rs(grant("weakest_ally", "hallowed"))], "rare", "a small white chapel whose bell rings by itself",
           support=True)
B.unit("knight_of_the_long_vigil", "Knight of the Long Vigil", 5, 5, 5, ["hallowed"],
       "When summoned: Grant your other allies Hallowed.",
       [ab("on_summon", grant("other_allies", "hallowed"))], "epic",
       "an old knight in gleaming plate holding a lantern on a long night watch", support=True)
B.spell("hymn_of_the_fallen", "Requiem", 3, "fast", "Grant all allies +1|+1 this round. Hallowed allies get +2|+2 instead.",
        [with_kw(temp("all_allies", 2, 2), "hallowed"),
         op("buff", target="all_allies", power=1, health=1, duration="round", without_keyword="hallowed")], "rare",
        "a choir of knights singing over a battlefield as golden light rises from the fallen", support=True)
B.unit("bellringers_hound", "Bellringer's Hound", 2, 3, 1, ["hallowed", "quick_attack"], "", [], "common",
       "a white hound with a small bell on its collar bounding forward", support=True)
B.unit("dawn_acolyte", "Dawn Acolyte", 2, 2, 2, ["hallowed"], "When summoned: Heal your Nexus 2.",
       [ab("on_summon", heal("own_nexus", 2))], "common", "an acolyte raising her hands to a rising sun", general=True)
B.spell("final_blessing", "Final Blessing", 2, "burst", "Grant an ally +2|+2. If it has Hallowed, draw 1.",
        [perm("chosen", 2, 2), when(draw(1), HAL)], "common", "golden light falling on a dying knight's upturned face",
        target="ally_unit", general=True)
ch.deck = {E + "odile": 2, E + "toll_the_great_bell": 2, E + "bell_novice": 2, E + "vigil_templar": 2,
           E + "last_rites": 2, E + "knight_of_the_knell": 2, E + "death_knell": 2, E + "bell_choir_martyr": 2,
           E + "candle_bearer": 2, E + "ring_for_the_fallen": 2}
ch.reward_cards = [E + "dawnspire_belfry", E + "mourning_sister", E + "knight_of_the_long_vigil"]
ch.stars = {
    1: S("First Toll", "Game Start: Add 1 toll toward my level-up. Hallowed allies you summon get +0|+1.",
         gs(ctr("tolls", 1)), ab("ally_summoned", perm("event_unit", 0, 1), cond=HAL)),
    2: S("Morning Bell", "Game Start: Gain 1 mana gem and create a Last Rites in hand.", gs(gem(), create(E + "last_rites"))),
    3: S("First Toll III", "Game Start: Add 2 tolls toward my level-up. Hallowed allies you summon get +1|+1.",
         gs(ctr("tolls", 2)), ab("ally_summoned", perm("event_unit", 1, 1), cond=HAL)),
    4: S("The Bell Rings for All", "When a Hallowed ally dies, the bell also grants all allies +1|+0.",
         ab("ally_dies", perm("all_allies", 1, 0), cond=HAL)),
    5: S("Templars of the Belfry", "Your Templars have Hallowed.",
         ab("ally_summoned", grant("event_unit", "hallowed"), cond=sub_is("templar"))),
    6: S("The Bell Never Stops", "When a Hallowed ally dies, grant your weakest ally Hallowed and +2|+2.",
         ab("ally_dies", grant("weakest_ally", "hallowed"), perm("weakest_ally", 2, 2), cond=HAL)),
}
ch.sig = ("Odile's Bell Rope", 1, 2, ["tough"])
ch.relic = ("Bronze Clapper", "When a Hallowed ally dies, deal 1 to the enemy Nexus.",
            [ab("ally_dies", dmg("enemy_nexus", 1), cond=HAL)])
ch.mark3 = ("Mark of the Belfry", "The bell remembers every name.",
            "Round Start: Grant your weakest ally Hallowed.",
            [{'trigger': 'round_start', 'effects': [{'op': 'grant_keyword', 'target': 'weakest_ally', 'keyword': 'hallowed', 'duration': 'permanent'}], 'conditions': [{'type': 'compare', 'left': {'count': 'allies'}, 'op': '>=', 'right': 1}]}])
ch.mark6 = ("Mark of the Dawn Bell", "When the great bell rings, the dead stand guard.",
            "When a Hallowed ally dies, grant all allies +1|+1.",
            [ab("ally_dies", perm("all_allies", 1, 1), cond=HAL)])
ch.item = dict(slug="little_bell", name="Little Bell", rarity="rare", slots=["unit"],
               text="Hallowed. +0|+2.", look="a small silver bell on a white ribbon", arch="death",
               keywords=["hallowed"], health=2)
ch.level_items = [(E + "bell_novice", "base:item_padded_vest", "Your Bell Novices start with Padded Vest (+0|+3)"),
                  (E + "last_rites", "base:item_insight_rune", "Your Last Rites start with Insight Rune (also draw 1)"),
                  (E + "vigil_templar", "base:item_whetstone", "Your Vigil Templars start with Whetstone (+2|+0)"),
                  (E + "death_knell", "base:item_thrift_rune", "Your Death Knells start with Thrift Rune (cost 1 less)"),
                  (E + "knight_of_the_knell", "base:item_giants_pulse", "Your Knights of the Knell start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Silent Bell", "The bell of a chapel in {adventure} has stopped ringing. Odile goes to hear why.",
             "The bell rings again. Odile found the clapper in a raider's pack and the raider in a hurry."),
            ("A Knight Unmourned", "A knight of the order fell in {adventure} and no bell was rung for him.",
             "Odile rang for him three times. The order says the whole valley heard it."),
            ("The Cracked Bell", "The great bell has cracked. The only bronze to mend it lies in {adventure}.",
             "The bell is whole again, and rings a little deeper than before."),
            ("The Last Toll", "The order fears a battle in {adventure} where too many will fall.",
             "The bell rang all day. When it stopped, the order was still standing.")]
ch.look = ("Saint Odile, a young saint with short golden hair and calm grey eyes, wearing white and gold robes over "
           "light plate, a long bell rope wound around her forearm",
           "a sunlit white belfry above a cathedral city")
ch.final_look = "floating before a colossal golden bell in the sky, rings of light spreading over the battlefield"
ch.star_motif = "a bronze bell ringing out a single golden ray"
ch.relic_look = "a heavy bronze bell clapper wrapped in white silk, glowing faintly gold"

# =====================================================================================================================
# 37. Brother Benedikt of the Lightforge: Reliquary. Equipment outlives its bearer and is handed down to the next.
# =====================================================================================================================
B.keyword("reliquary", "Reliquary", "When I die, my equipment passes to your strongest ally, and that ally gets +1|+1.",
          [ab("on_death", op("pass_equipment", target="strongest_ally", power=1, health=1))],
          glyph="a small golden reliquary box with a hammer engraved on its lid", look="gilded", ai_value=0.4)
RQ = E + "reliquary"
EQ = cmp(N("equipped_allies"), ">=", 1)
ch = B.champion("benedikt", "Brother Benedikt of the Lightforge", "Lightforger", OL, "the Lightforge Abbey",
                "Benedikt forges the order's arms, and he forges them to last longer than the knights who carry them. "
                "When a templar falls, Benedikt's blade is already in the next one's hands, a little heavier with the "
                "memory.",
                "midrange", ["equipment", "death"], "intermediate", ["equipment", "empower"], "smith", "anvil")
B.form("benedikt", "Brother Benedikt", 3, 2, 4, [RQ],
       "When summoned: Create a Lightforged Mace in hand. Level up: Equipment has passed on 3 times.",
       [ab("on_summon", create(E + "lightforged_mace"))],
       "a broad monk-smith in a leather apron over white robes, hammering a glowing golden mace on an anvil",
       level_up=lu("equipment_passed", 3, "benedikt_2"))
B.form("benedikt_2", "Benedikt, Keeper of Relics", 3, 3, 5, [RQ],
       "When you equip an ally, grant it Reliquary and +1|+0. Level up: Equipment has passed on 7 times.",
       [ab("ally_equipped", grant("event_unit", RQ), perm("event_unit", 1, 0))],
       "the monk-smith handing a shining sword to a kneeling young templar in a candlelit armoury",
       level_up=lu("equipment_passed", 7, "benedikt_3"))
B.form("benedikt_3", "Benedikt, Abbot of the Lightforge", 3, 5, 6, [RQ],
       "When you equip an ally, grant it Reliquary and +1|+1. Round Start: Create a Fleeting Lightforged Mace in hand.",
       [ab("ally_equipped", grant("event_unit", RQ), perm("event_unit", 1, 1)),
        rs(create(E + "lightforged_mace", fleeting=True))],
       "standing before a great forge of white fire, a wall of gleaming heirloom weapons rising behind him")
B.equipment("lightforged_mace", "Lightforged Mace", 2, 2, 2, [], "Equip to an ally.", [], "common",
            "a gleaming golden flanged mace with a sun-shaped head")
B.equipment("reliquary_shield", "Reliquary Shield", 3, 1, 3, ["barrier"], "Equip to an ally.", [], "common",
            "a tall white kite shield with a small reliquary set into its boss")
B.equipment("saints_hammer", "Saint's Hammer", 4, 3, 3, ["overwhelm"], "Equip to an ally.", [], "rare",
            "a huge two-handed warhammer engraved with saints, glowing golden runes")
B.unit("forge_novice", "Forge Novice", 1, 1, 2, [RQ], "When equipped: Draw 1.", [ab("on_equip", draw(1))], "common",
       "a young novice in a soot-streaked apron carrying tongs and a bucket")
B.unit("lightforge_templar", "Lightforge Templar", 3, 3, 3, [RQ], "When summoned: Create a Lightforged Mace in hand.",
       [ab("on_summon", create(E + "lightforged_mace"))], "rare",
       "a templar raising a freshly forged golden blade, sparks still falling from it", subtypes=["templar"])
B.spell("blessing_of_the_anvil", "Blessing of the Anvil", 2, "burst", "Grant an equipped ally +2|+2.",
        [perm("chosen", 2, 2)], "common", "a monk's hammer striking a knight's sword in a burst of golden sparks",
        target="ally_equipped_unit")
B.landmark("lightforge_abbey", "Lightforge Abbey", 2, "When played: Create a Lightforged Mace in hand. When you equip an ally, grant it +1|+1.",
           [ab("on_play", create(E + "lightforged_mace")), ab("ally_equipped", perm("event_unit", 1, 1))], "rare",
           "a fortified abbey with a great forge chimney breathing golden smoke")
B.champion_spell("hand_down_the_relic", "Hand Down the Relic", 3, "fast",
                 "Grant an ally +2|+2 and Reliquary. Draw 1.",
                 [perm("chosen", 2, 2), grant("chosen", RQ), draw(1)],
                 "an old templar placing his sword in the hands of a young squire as the monk-smith blesses it",
                 target="ally_unit")
B.unit("abbey_squire", "Abbey Squire", 2, 2, 2, [RQ], "", [], "common", "an eager squire polishing a helmet too big for him",
       support=True)
B.equipment("censer_flail", "Censer Flail", 1, 1, 1, [], "When I attack: Heal your Nexus 2.",
            [ab("on_attack", heal("own_nexus", 2))], "common", "a flail whose head is a smoking golden censer",
            support=True)
B.unit("armourer_of_the_order", "Armourer of the Order", 3, 2, 4, [], "When you equip an ally, draw 1 (once a round).",
       [ab("ally_equipped", draw(1), per_round=1)], "rare", "a grey-bearded armourer fitting a breastplate on a knight",
       support=True)
B.spell("temper_the_blade", "Temper the Blade", 1, "burst", "Grant an ally +1|+1 and your equipped allies +1|+0.",
        [perm("chosen", 1, 1), perm("all_equipped_allies", 1, 0)],
        "common", "a glowing blade plunged hissing into holy water", target="ally_unit", support=True)
B.equipment("heirloom_blade", "Heirloom Blade", 3, 2, 2, [], "When equipped: Grant me +1|+1 for each time equipment has passed on.",
            [ab("on_equip", perm("self", {"min": [C("equipment_passed"), 5]}, {"min": [C("equipment_passed"), 5]}))],
            "rare", "an ancient longsword with a worn leather grip and a golden crossguard", support=True)
B.unit("reliquary_warden", "Reliquary Warden", 4, 4, 4, [RQ, "tough"], "When summoned: Create a Reliquary Shield in hand.",
       [ab("on_summon", create(E + "reliquary_shield"))], "rare", "a heavy templar guarding a golden reliquary chest",
       support=True, subtypes=["templar"])
B.landmark("hall_of_heirlooms", "Hall of Heirlooms", 2, "Round Start: Grant your equipped allies +1|+0.",
           [rs(perm("all_equipped_allies", 1, 0))], "rare", "a long hall of old weapons and banners on the walls",
           support=True)
B.unit("knight_of_the_inheritance", "Knight of Inheritance", 5, 5, 5, [RQ],
       "When summoned: Create a Saint's Hammer in hand. It costs 0.",
       [ab("on_summon", create(E + "saints_hammer"), op("reduce_cost", cards="newest_hand_card", amount=4))],
       "epic", "a knight in shining plate receiving a great hammer from an older knight", support=True,
       subtypes=["templar"])
B.equipment("pilgrims_staff", "Pilgrim's Staff", 1, 0, 2, [], "When equipped: Draw 1.", [ab("on_equip", draw(1))],
            "common", "a plain wooden staff bound in brass with a little sun on top", general=True)
B.unit("forge_acolyte", "Forge Acolyte", 2, 2, 3, [], "When you equip an ally, grant it +1|+0.",
       [ab("ally_equipped", perm("event_unit", 1, 0))], "common", "an acolyte pumping a forge's bellows", general=True)
ch.deck = {E + "benedikt": 2, E + "hand_down_the_relic": 2, E + "lightforged_mace": 2, E + "reliquary_shield": 2,
           E + "forge_novice": 2, E + "lightforge_templar": 2, E + "blessing_of_the_anvil": 2, E + "saints_hammer": 2,
           E + "abbey_squire": 2, E + "temper_the_blade": 2}
ch.reward_cards = [E + "lightforge_abbey", E + "armourer_of_the_order", E + "heirloom_blade"]
ch.stars = {
    1: S("Old Iron", "Game Start: Add 1 pass toward my level-up. When you equip an ally, grant it +1|+1.",
         gs(ctr("equipment_passed", 1)), ab("ally_equipped", perm("event_unit", 1, 1))),
    2: S("Abbey Stores", "Game Start: Gain 1 mana gem and create a Lightforged Mace in hand.",
         gs(gem(), create(E + "lightforged_mace"))),
    3: S("Old Iron III", "Game Start: Add 2 passes toward my level-up. When you equip an ally, grant it +2|+2.",
         gs(ctr("equipment_passed", 2)), ab("ally_equipped", perm("event_unit", 2, 2))),
    4: S("Every Blade an Heirloom", "When you equip an ally, grant it Reliquary and grant your allies +1|+0.",
         ab("ally_equipped", grant("event_unit", RQ), perm("all_allies", 1, 0))),
    5: S("Templars of the Forge", "Your Templars have Reliquary.",
         ab("ally_summoned", grant("event_unit", RQ), cond=sub_is("templar"))),
    6: S("Relics of the Saints", "Round Start: Grant your equipped allies +1|+1 and Barrier this round.",
         rs(perm("all_equipped_allies", 1, 1), grant("all_equipped_allies", "barrier", "round"))),
}
ch.sig = ("Benedikt's Forge Hammer", 1, 1, ["tough"])
ch.relic = ("Anvil of the Saints", "When you equip an ally, grant your champions +1|+0.",
            [ab("ally_equipped", perm("ally_champions", 1, 0))])
ch.mark3 = ("Mark of the Lightforge", "Good iron remembers the hand that held it.",
            "When you summon an ally, if you have an equipped ally, grant the new ally +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=EQ)])
ch.mark6 = ("Mark of the Abbot", "No blade of the order is ever laid in a grave.",
            "When you equip an ally, grant it Barrier this round and +2|+1.",
            [{'trigger': 'ally_equipped', 'effects': [{'op': 'grant_keyword', 'target': 'event_unit', 'keyword': 'barrier', 'duration': 'round'}, {'op': 'buff', 'target': 'event_unit', 'power': 2, 'health': 1, 'duration': 'permanent'}]}])
ch.item = dict(slug="relic_rivets", name="Relic Rivets", rarity="rare", slots=["equipment"],
               text="+1|+1. When my bearer dies, I pass to your strongest ally, and it gets +1|+1.",
               look="a handful of gold rivets stamped with tiny saints", arch="equipment", power=1, health=1,
               abilities=[ab("on_death", op("pass_equipment", target="strongest_ally", power=1, health=1))])
ch.level_items = [(E + "forge_novice", "base:item_padded_vest", "Your Forge Novices start with Padded Vest (+0|+3)"),
                  (E + "blessing_of_the_anvil", "base:item_insight_rune", "Your Blessings of the Anvil start with Insight Rune (also draw 1)"),
                  (E + "lightforge_templar", "base:item_whetstone", "Your Lightforge Templars start with Whetstone (+2|+0)"),
                  (E + "saints_hammer", "base:item_thrift_rune", "Your Saint's Hammers start with Thrift Rune (cost 1 less)"),
                  (E + "lightforge_templar", "base:item_giants_pulse", "Your Lightforge Templars start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Cold Forge", "The Lightforge's fire went out in the night. The coal that lights it comes from {adventure}.",
             "The forge burns again, hotter than before. Benedikt kept a few coals in his pocket, just in case."),
            ("The Lost Sword", "The sword of the order's first knight was lost in {adventure}.",
             "It was found in a troll's den, used as a toothpick. Benedikt has polished it eleven times."),
            ("Too Many Blades", "A forge in {adventure} turns out a thousand cheap swords a day for the enemy.",
             "The forge is quiet now. Benedikt brought home its anvil and is teaching it better habits."),
            ("The Heir", "The order's oldest armour must pass to a new knight, to be chosen in {adventure}.",
             "The armour chose its own heir: a squire who carried it the whole way home without complaint.")]
ch.look = ("Brother Benedikt, a broad bald monk-smith in his sixties with a thick white beard and kind eyes, white "
           "robes rolled to the elbow under a scorched leather apron, a golden forge hammer in his fist",
           "a candlelit abbey forge with white-hot coals and racks of gleaming weapons")
ch.final_look = "before a great forge of white fire, a wall of gleaming heirloom weapons rising behind him"
ch.star_motif = "a golden anvil with a sword laid across it, glowing"
ch.relic_look = "a small golden anvil engraved with praying saints, glowing white-hot at its edges"

# =====================================================================================================================
# 38. Lady Ysmeine, the Choir-Mistress: Hymn. Hymn cards played at the same or a rising cost add Verses (a cheaper one
# starts again); 3 Verses sing a Crescendo for the whole board. (First draft reset the song every round: 9% in sims.)
# =====================================================================================================================
B.keyword("hymn", "Hymn", "When played: If I cost at least as much as the last Hymn card you played, add a Verse "
                         "(a cheaper one starts the song again). Every 3 Verses sing a Crescendo: all allies +1|+1.",
          glyph="three golden musical notes rising like a stair", look="gilded_thin", ai_value=0.3)
HY = E + "hymn"


def hymn(cost, extra=0):
    """The Hymn rules, written into each Hymn card with its printed cost (counters hymn_last, verse).
    extra: Verses added on top (Crescendo). The Endless Hymn (6-star) sets counter endless_hymn."""
    out = []
    if extra:
        out.append(ctr("verse", extra))
    sing = at_least("verse", 3)
    return out + [when(ctr("verse", {"mul": [C("verse"), -1]}), cmp(C("hymn_last"), ">", cost)),
                  ctr("verse", 1),
                  ctr("hymn_last", {"sub": [cost, C("hymn_last")]}),
                  when(perm("all_allies", 1, 1), sing),
                  when(dmg("all_enemies", 2), sing, at_least("endless_hymn", 1)),
                  when(ctr("crescendos", 1), sing),
                  when(ctr("verse", -3), sing)]


def hymn_unit(key, name, cost, p, h, kw, text, abilities, rarity, look, **extra):
    return B.unit(key, name, cost, p, h, [HY] + list(kw), text, [ab("on_play", hymn(cost))] + list(abilities), rarity,
                  look, **extra)


def hymn_spell(key, name, cost, speed, text, effects, rarity, look, **extra):
    return B.spell(key, name, cost, speed, text, hymn(cost) + list(effects), rarity, look, kw=[HY], **extra)


ch = B.champion("ysmeine", "Lady Ysmeine, the Choir-Mistress", "Choir-Mistress", OL, "the Cathedral of Dawn",
                "Ysmeine leads the great choir of the order. She teaches one rule above all others: begin softly, and "
                "rise. A battle line that sings in order fights like one voice.",
                "combo", ["spells", "growth"], "expert", ["empower", "engine"], "pilgrim", "sun")
ch.short = "Ysmeine"
B.form("ysmeine", "Lady Ysmeine", 3, 2, 4, [HY],
       "Round Start: Create a Fleeting Opening Note in hand. Level up: Sing 2 Crescendos.",
       [ab("on_play", hymn(3)), rs(create(E + "opening_note", fleeting=True))],
       "a tall choir-mistress in white and gold robes raising a slender baton as golden notes rise from a choir",
       level_up=lu("crescendos", 2, "ysmeine_2"))
B.form("ysmeine_2", "Ysmeine, Voice of the Choir", 3, 3, 5, [HY],
       "Round Start: Create a Fleeting Opening Note in hand and grant me +1|+1. Level up: Sing 5 Crescendos.",
       [rs(create(E + "opening_note", fleeting=True), perm("self", 1, 1))],
       "singing alone on a cathedral balcony, her voice a visible ribbon of golden light over the army below",
       level_up=lu("crescendos", 5, "ysmeine_3"))
B.form("ysmeine_3", "Ysmeine, the Last Chorus", 3, 5, 6, [HY],
       "Round Start: Create a Fleeting Opening Note and a Fleeting Rising Note in hand.",
       [rs(create(E + "opening_note", fleeting=True), create(E + "rising_note", fleeting=True))],
       "conducting a vast choir of light that fills the sky above the cathedral, rays of song striking the enemy")
hymn_spell("opening_note", "Opening Note", 1, "burst", "Hymn. Grant an ally +1|+0.", [perm("strongest_ally", 1, 0)],
           "common", "a single golden musical note glowing in a dark nave")
hymn_spell("rising_note", "Rising Note", 2, "burst", "Hymn. Draw 1.", [draw(1)], "common",
           "a stair of golden notes rising up a cathedral pillar")
hymn_unit("choir_novice", "Choir Novice", 1, 1, 2, [], "Hymn.", [], "common",
          "a small novice in a white choir robe singing with her eyes closed")
hymn_unit("cantor_of_the_order", "Cantor of the Order", 2, 2, 3, [], "Hymn. When summoned: Grant an ally +1|+0.",
          [ab("on_summon", perm("strongest_other_ally", 1, 0))], "common",
          "a robed cantor holding an open book of hymns lit by a candle")
hymn_unit("chorister_knight", "Chorister Knight", 3, 3, 3, [], "Hymn. When summoned: Grant me Barrier this round.",
          [ab("on_summon", grant("self", "barrier", "round"))], "common",
          "a knight singing as he marches, golden notes swirling around his shield", subtypes=["templar"])
hymn_spell("antiphon", "Antiphon", 3, "fast", "Hymn. Grant all allies +1|+0 this round. Draw 1.",
           [temp("all_allies", 1, 0), draw(1)], "rare", "two choirs facing each other across a nave, light passing between them")
hymn_unit("organ_master", "Organ Master", 4, 4, 4, [], "Hymn. When summoned: Grant all allies +0|+1.",
          [ab("on_summon", perm("all_allies", 0, 1))], "rare", "an old organist at a huge golden pipe organ, pipes glowing")
hymn_spell("gloria", "Gloria", 5, "slow", "Hymn. Grant all allies +2|+2.", [perm("all_allies", 2, 2)], "epic",
           "a burst of golden light and song from a cathedral rose window")
B.champion_spell("crescendo", "Crescendo", 3, "fast", "Hymn. Add a Verse. Grant all allies +1|+0 this round.",
                 hymn(3, extra=1) + [temp("all_allies", 1, 0)],
                 "the choir-mistress sweeping her baton upward as the whole choir hits its highest note", kw=[HY])
hymn_unit("bell_choirboy", "Bell Choirboy", 1, 2, 1, [], "Hymn.", [], "common",
          "a cheeky choirboy ringing a small handbell", support=True)
hymn_spell("psalm_of_steel", "Psalm of Steel", 2, "burst", "Hymn. Grant an ally +2|+2 this round.", [temp("chosen", 2, 2)],
           "common", "a sword raised in a golden ray as a psalm is sung", target="ally_unit", support=True)
hymn_unit("precentor", "Precentor", 3, 2, 4, [], "Hymn. When summoned: Draw 1.", [ab("on_summon", draw(1))], "rare",
          "a stern precentor beating time with a long staff", support=True)
hymn_spell("vespers", "Vespers", 4, "slow", "Hymn. Heal all allies and your Nexus 3.", [heal("all_allies", 3), heal("own_nexus", 3)],
           "rare", "evening light through cathedral windows as monks sing vespers", support=True)
hymn_unit("cathedral_tenor", "Cathedral Tenor", 4, 4, 5, [], "Hymn.", [], "common",
          "a big tenor in gold-trimmed robes singing with his arms spread wide", support=True)
B.landmark("choir_loft", "Choir Loft", 2, "Round Start: Create a Fleeting Rising Note in hand.",
           [rs(create(E + "rising_note", fleeting=True))], "rare", "an empty choir loft with open hymn books on every stand",
           support=True)
hymn_unit("soaring_seraph", "Soaring Seraph", 5, 5, 5, ["elusive"], "Hymn.", [], "epic",
          "a winged seraph singing as it rises through a cathedral dome", support=True)
hymn_spell("canticle", "Canticle", 1, "burst", "Hymn. Grant an ally +1|+1.", [perm("chosen", 1, 1)], "common",
           "a single golden note settling on a soldier's helmet", target="ally_unit", support=True)
B.unit("wandering_minstrel", "Wandering Minstrel", 2, 2, 2, [], "When summoned: Grant an ally +1|+1.",
       [ab("on_summon", perm("strongest_other_ally", 1, 1))], "common", "a barefoot minstrel with a lute on a dusty road",
       general=True, subtypes=["pilgrim"])
B.spell("rising_chorus", "Rising Chorus", 3, "fast", "Grant all allies +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1), draw(1)], "common", "a crowd of pilgrims singing on a hillside at dawn", general=True)
ch.deck = {E + "ysmeine": 2, E + "crescendo": 2, E + "choir_novice": 2, E + "cantor_of_the_order": 2,
           E + "chorister_knight": 2, E + "antiphon": 2, E + "organ_master": 2, E + "rising_note": 2,
           E + "canticle": 2, E + "psalm_of_steel": 2}
ch.reward_cards = [E + "gloria", E + "precentor", E + "choir_loft"]
ch.stars = {
    1: S("Tuning Fork", "Game Start: Add 1 Crescendo toward my level-up. When you summon an ally with Hymn, grant it +1|+0.",
         gs(ctr("crescendos", 1)), ab("ally_summoned", perm("event_unit", 1, 0), cond=has_kw(HY))),
    2: S("Morning Practice", "Game Start: Gain 1 mana gem and create a Canticle in hand.", gs(gem(), create(E + "canticle"))),
    3: S("Tuning Fork III", "Game Start: Add 1 Crescendo toward my level-up. When you summon an ally with Hymn, grant it +2|+1.",
         gs(ctr("crescendos", 1)), ab("ally_summoned", perm("event_unit", 2, 1), cond=has_kw(HY))),
    4: S("Two-Part Harmony", "Round Start: Add a Verse.", rs([ctr("verse", 1)])),
    5: S("Pilgrim Choir", "When you summon a Pilgrim or a Templar, grant it +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("any", conditions=[sub_is("pilgrim"), sub_is("templar")]))),
    6: S("The Endless Hymn", "Your Crescendos also deal 2 to all enemies. Round Start: Grant all allies +1|+0 this round "
                             "for each Crescendo sung (up to 3).",
         gs(ctr("endless_hymn", 1)), rs(temp("all_allies", {"min": [C("crescendos"), 3]}, 0), cond=at_least("crescendos", 1))),
}
ch.sig = ("Ysmeine's Baton", 1, 1, ["barrier"])
ch.relic = ("Golden Tuning Fork", "Round Start: Create a Fleeting Canticle in hand.",
            [rs(create(E + "canticle", fleeting=True))])
ch.mark3 = ("Mark of the Choir", "One voice is a prayer. A hundred is a hymn.",
            "When you summon an ally with Hymn, draw 1 (once a round).",
            [ab("ally_summoned", draw(1), cond=has_kw(HY), per_round=1)])
ch.mark6 = ("Mark of the Last Chorus", "The final note is held until the walls fall.",
            "Round Start: Add a Verse and grant all allies +1|+0.",
            [rs([ctr("verse", 1), perm("all_allies", 1, 0)])])
ch.item = dict(slug="hymnal", name="Gilded Hymnal", rarity="rare", slots=["unit"],
               text="When summoned: Grant all allies +1|+0 this round.", look="a small gilded hymn book with a red ribbon",
               arch="empower", abilities=[ab("on_summon", temp("all_allies", 1, 0))])
ch.level_items = [(E + "choir_novice", "base:item_padded_vest", "Your Choir Novices start with Padded Vest (+0|+3)"),
                  (E + "rising_note", "base:item_thrift_rune", "Your Rising Notes start with Thrift Rune (cost 1 less)"),
                  (E + "cantor_of_the_order", "base:item_whetstone", "Your Cantors of the Order start with Whetstone (+2|+0)"),
                  (E + "antiphon", "base:item_insight_rune", "Your Antiphons start with Insight Rune (also draw 1)"),
                  (E + "organ_master", "base:item_giants_pulse", "Your Organ Masters start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Lost Hymn", "The oldest hymn of the order was copied once, and the copy was taken to {adventure}.",
             "The hymn is sung again. Ysmeine says it was a little flat, and has fixed it."),
            ("The Tone-Deaf Knight", "The order's bravest knight cannot sing a note. Ysmeine takes him to {adventure} to learn.",
             "He still cannot sing, but he can count to three, which turns out to be enough."),
            ("A Rival Choir", "A choir in {adventure} claims to sing louder than the order's.",
             "It was louder. It is now also part of the order's choir."),
            ("The Last Chorus", "The order marches on {adventure}. Ysmeine means them to arrive singing.",
             "They arrived singing, fought singing and won singing. The enemy has asked for some quiet.")]
ch.look = ("Lady Ysmeine, a tall elegant choir-mistress in her forties with braided auburn hair and bright green eyes, "
           "wearing flowing white and gold choir robes with a high golden collar, a slender silver baton in one hand",
           "a vast sunlit cathedral nave filled with singing choirs")
ch.final_look = "conducting a vast choir of light that fills the sky above the cathedral"
ch.star_motif = "three golden musical notes rising like a stair"
ch.relic_look = "a golden tuning fork humming with visible rings of light"

# =====================================================================================================================
# 39. Sir Lumen, the Lantern Knight: Lightwatch. Beacons count down and light; a lit Beacon gives every new ally Barrier.
# =====================================================================================================================
B.keyword("lightwatch", "Lightwatch", "Round Start: Advance your Beacons 1.",
          [rs(op("advance_countdown", target="all_ally_landmarks", amount=1))],
          glyph="a lantern on a tall pole shining a beam into the night", look="ward", ai_value=0.4)
LW = E + "lightwatch"
LIT = at_least("countdowns_completed", 1)
ch = B.champion("lumen", "Sir Lumen, the Lantern Knight", "Lantern Knight", OL, "the Lantern Road",
                "Lumen walks the long road between the order's chapels at night, lighting the beacons as he goes. Where "
                "a beacon burns, the order's soldiers march under a shield of light.",
                "midrange", ["engine", "defence"], "intermediate", ["landmarks", "bulwark"], "knight", "lantern")
ch.short = "Lumen"
B.form("lumen", "Sir Lumen", 3, 3, 3, [LW],
       "When summoned: Play an Unlit Beacon. Level up: You've lit 2 Beacons.",
       [ab("on_summon", summon(E + "unlit_beacon"))],
       "a knight in white plate holding a tall lantern pole, lighting a stone beacon on a dark hillside",
       level_up=lu("countdowns_completed", 2, "lumen_2"))
B.form("lumen_2", "Lumen, Watch of the Road", 3, 4, 4, [LW],
       "When a Beacon is lit, Rally. Round Start: Grant me Barrier. Level up: You've lit 4 Beacons.",
       [ab("ally_countdown_completes", rally(), per_round=1), rs(grant("self", "barrier", "round"))],
       "marching at the head of a column of soldiers along a road lined with burning beacons",
       level_up=lu("countdowns_completed", 4, "lumen_3"))
B.form("lumen_3", "Lumen, the Lantern Everlasting", 3, 6, 6, [LW],
       "When a Beacon is lit, Rally and summon a Lantern Bearer. Round Start: Grant me Barrier.",
       [ab("ally_countdown_completes", rally(), per_round=1), ab("ally_countdown_completes", summon(E + "lantern_bearer")),
        rs(grant("self", "barrier", "round"))],
       "standing on a mountain top as a chain of beacons lights up across the whole land behind him")
B.landmark("unlit_beacon", "Unlit Beacon", 1, "Countdown 3: Play a Lit Beacon.",
           [ab("on_countdown", summon(E + "lit_beacon"))], "common",
           "a cold stone beacon tower on a dark hill, waiting for its fire", countdown=3)
B.landmark("lit_beacon", "Lit Beacon", 3, "When you summon an ally, grant it Barrier. Round Start: Heal your Nexus 1.",
           [ab("ally_summoned", grant("event_unit", "barrier", "round")), rs(heal("own_nexus", 1))], None,
           "a stone beacon tower blazing with golden fire against the night sky", token=True)
B.unit("lantern_bearer", "Lantern Bearer", 1, 1, 2, [LW], "", [], "common",
       "a young squire carrying a lantern on a pole through the dark")
B.unit("beacon_squire", "Beacon Squire", 2, 2, 2, [], "When summoned: Play an Unlit Beacon.",
       [ab("on_summon", summon(E + "unlit_beacon"))], "common", "a squire hauling a bundle of firewood up a hill")
B.spell("kindle", "Kindle", 1, "burst", "Advance your Beacons 1. Draw 1.",
        [op("advance_countdown", target="all_ally_landmarks", amount=1), draw(1)], "common",
        "a gauntleted hand striking a flint over oiled kindling")
B.unit("night_patrol", "Night Patrol", 3, 3, 3, [LW], "When summoned: Grant me Barrier this round.",
       [ab("on_summon", grant("self", "barrier", "round"))], "common", "two knights walking a dark road with lanterns raised",
       subtypes=["knight"])
B.landmark("watchfire_tower", "Watchfire Tower", 4, "Countdown 2: Play a Lit Beacon and summon 2 Lantern Bearers.",
           [ab("on_countdown", summon(E + "lit_beacon"), summon(E + "lantern_bearer", 2))], "rare",
           "a tall watchtower with an iron fire basket on top, smoke rising", countdown=2)
B.spell("light_the_way", "Light the Way", 3, "fast", "Grant all allies +1|+1 this round. If you've lit a Beacon, also Barrier.",
        [temp("all_allies", 1, 1), when(grant("all_allies", "barrier", "round"), LIT)], "rare",
        "a column of soldiers marching through the night under a river of golden light")
B.unit("warden_of_the_road", "Warden of the Road", 5, 5, 5, [LW, "tough"], "When summoned: Advance your Beacons 1.",
       [ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=1))], "epic",
       "an armoured giant of a knight carrying a beacon brazier on his back", subtypes=["knight"])
B.champion_spell("lantern_oath", "Lantern Oath", 2, "fast", "Advance your Beacons 1. Grant an ally Barrier and +1|+1.",
                 [op("advance_countdown", target="all_ally_landmarks", amount=1), grant("chosen", "barrier", "round"),
                  perm("chosen", 1, 1)],
                 "the lantern knight swearing an oath as his lantern flares into a shield of light", target="ally_unit")
B.unit("torch_runner", "Torch Runner", 1, 2, 1, ["quick_attack"], "When summoned: Advance your Beacons 1.",
       [ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=1))], "common",
       "a light-footed runner carrying a torch along a hill road", support=True)
B.spell("oil_and_flint", "Oil and Flint", 2, "burst", "Advance your Beacons 2.",
        [op("advance_countdown", target="all_ally_landmarks", amount=2), draw(1)], "common",
        "a flask of oil and a flint striker on a stone ledge", support=True)
B.unit("lamplighter", "Lamplighter", 2, 2, 3, [], "When a Beacon is lit, draw 1 (once a round).",
       [ab("ally_countdown_completes", draw(1), per_round=1)], "rare", "an old lamplighter with a long brass pole",
       support=True)
B.unit("shieldbearer_of_dawn", "Shieldbearer of Dawn", 3, 2, 5, ["barrier"], "", [], "common",
       "a knight raising a tower shield that glows like the rising sun", support=True, subtypes=["knight"])
B.landmark("waystation", "Waystation", 1, "Countdown 1: Play a Lit Beacon.", [ab("on_countdown", summon(E + "lit_beacon"))],
           "rare", "a small roadside shelter with a cold brazier and a bench", countdown=1, support=True)
B.unit("beacon_keeper", "Beacon Keeper", 4, 3, 5, [LW], "When summoned: Play an Unlit Beacon.",
       [ab("on_summon", summon(E + "unlit_beacon"))], "rare", "a grizzled keeper in a fur cloak tending a beacon fire",
       support=True)
B.spell("lanternlight_ward", "Lanternlight Ward", 3, "fast", "Grant all allies Barrier this round.",
        [grant("all_allies", "barrier", "round")], "rare", "golden shields of light appearing before a battle line",
        support=True)
B.unit("knight_of_the_long_road", "Knight of the Long Road", 5, 5, 6, ["barrier"], "When summoned: Advance your Beacons 2.",
       [ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=2))], "epic",
       "a tall knight on a white horse riding along a road of burning beacons", support=True, subtypes=["knight"])
B.unit("roadside_guard", "Roadside Guard", 2, 2, 3, [], "When summoned: Grant me Barrier this round.",
       [ab("on_summon", grant("self", "barrier", "round"))], "common", "a guard leaning on a spear by a milestone",
       general=True, subtypes=["knight"])
B.landmark("shrine_lamp", "Shrine Lamp", 1, "Round Start: Heal your Nexus 1 and grant your weakest ally +0|+1.",
           [rs(heal("own_nexus", 1), perm("weakest_ally", 0, 1))], "common", "a little shrine with an oil lamp burning",
           general=True)
ch.deck = {E + "lumen": 2, E + "lantern_oath": 2, E + "unlit_beacon": 2, E + "lantern_bearer": 2, E + "beacon_squire": 2,
           E + "kindle": 2, E + "night_patrol": 2, E + "light_the_way": 2, E + "torch_runner": 2, E + "shieldbearer_of_dawn": 2}
ch.reward_cards = [E + "watchfire_tower", E + "lamplighter", E + "warden_of_the_road"]
ch.stars = {
    1: S("First Light", "Game Start: Add 1 Beacon lit toward my level-up. Round Start: Advance your Beacons 1.",
         gs(ctr("countdowns_completed", 1)), rs(op("advance_countdown", target="all_ally_landmarks", amount=1))),
    2: S("Lantern Oil", "Game Start: Gain 1 mana gem and create a Kindle in hand.", gs(gem(), create(E + "kindle"))),
    3: S("First Light III", "Game Start: Play an Unlit Beacon and add 1 Beacon lit toward my level-up. Round Start: "
                            "Advance your Beacons 1.",
         gs(summon(E + "unlit_beacon"), ctr("countdowns_completed", 1)),
         rs(op("advance_countdown", target="all_ally_landmarks", amount=1))),
    4: S("Every Lamp a Shield", "When a Beacon is lit, grant all allies Barrier this round.",
         ab("ally_countdown_completes", grant("all_allies", "barrier", "round"))),
    5: S("Knights of the Lantern", "Your Knights have Lightwatch.",
         ab("ally_summoned", grant("event_unit", LW), cond=sub_is("knight"))),
    6: S("The Long Night Ends", "When a Beacon is lit, grant all allies +1|+1 and play an Unlit Beacon.",
         ab("ally_countdown_completes", perm("all_allies", 1, 1), summon(E + "unlit_beacon"))),
}
ch.sig = ("Lumen's Lantern", 1, 1, ["barrier"])
ch.relic = ("Everburning Wick", "When a Beacon is lit, grant your champions +1|+1.",
            [ab("ally_countdown_completes", perm("ally_champions", 1, 1))])
ch.mark3 = ("Mark of the Lantern Road", "Walk the road at night, and walk it lit.",
            "When you summon a Knight, advance your Beacons 1.",
            [ab("ally_summoned", op("advance_countdown", target="all_ally_landmarks", amount=1), cond=sub_is("knight"))])
ch.mark6 = ("Mark of the Everlasting Lantern", "The last lantern is never put out.",
            "Round Start: Grant all allies Barrier this round if you've lit a Beacon.",
            [rs(grant("all_allies", "barrier", "round"), cond=LIT)])
ch.item = dict(slug="lantern_pole", name="Lantern Pole", rarity="rare", slots=["unit"],
               text="When summoned: Advance your Beacons 1.", look="a tall wooden pole with a brass lantern hanging from it",
               arch="landmarks", abilities=[ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=1))])
ch.level_items = [(E + "lantern_bearer", "base:item_padded_vest", "Your Lantern Bearers start with Padded Vest (+0|+3)"),
                  (E + "kindle", "base:item_insight_rune", "Your Kindles start with Insight Rune (also draw 1)"),
                  (E + "beacon_squire", "base:item_whetstone", "Your Beacon Squires start with Whetstone (+2|+0)"),
                  (E + "light_the_way", "base:item_thrift_rune", "Your Light the Ways start with Thrift Rune (cost 1 less)"),
                  (E + "night_patrol", "base:item_giants_pulse", "Your Night Patrols start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Dark Road", "The beacons along the road through {adventure} have all gone out.",
             "They burn again, every one. Lumen lit the last with his own lantern."),
            ("The Thief of Light", "Something in {adventure} steals the fire from the beacons each night.",
             "It was a lonely moth the size of a horse. It now follows Lumen everywhere."),
            ("The Signal", "A chain of beacons must carry a warning across {adventure} before dawn.",
             "The warning arrived in time, and so did the order's army."),
            ("The Longest Night", "A night that will not end has fallen on {adventure}.",
             "It ended when the last beacon was lit. Lumen says nights are always shorter than they look.")]
ch.look = ("Sir Lumen, a lean knight in his thirties with tousled brown hair and warm amber eyes, wearing white plate "
           "with a golden sun on the breastplate and a long blue cloak, carrying a tall lantern pole",
           "a dark hill road at night lined with stone beacon towers")
ch.final_look = "on a mountain top as a chain of beacons lights up across the whole land behind him"
ch.star_motif = "a lantern shining a golden beam through darkness"
ch.relic_look = "a short white candle wick that burns with a golden flame in a crystal holder"

# Sim tuning (2026-12-07, tools/champion_matchups.gd games=4 vs the 40 base champions): the weakest starting decks get
# bigger followers (key: (Power, Health, champion's first form too)).
TUNING = {"odile": (1, 1, True), "benedikt": (1, 1, True), "ysmeine": (2, 1, True), "lumen": (1, 1, False)}
for _c in B.champions:
    if _c.key in TUNING:
        boost_deck(B, _c, *TUNING[_c.key])
