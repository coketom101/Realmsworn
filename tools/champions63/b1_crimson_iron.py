"""Batch 1 of the 63 new champions: Crimson Reach (Ruska, Vexa, Hrodna) and Iron Dominion (Ottavia, Aldric, Livia,
Hask, Ulfra). Every piece of each kit lives in its champion's block below (see core.py)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("expansion1", "b1")
X = "expansion1:"
CR, ID = "Crimson Reach", "Iron Dominion"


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


def with_sub(effect, sub):
    e = dict(effect)
    e["with_subtype"] = sub
    return e


def with_kw(effect, k):
    e = dict(effect)
    e["with_keyword"] = k
    return e


# =====================================================================================================================
# 1. Ruska Redmane, the Reaver (Crimson Reach): Bloodrush, payoffs once an ally has struck the enemy Nexus this round.
# =====================================================================================================================
BLOOD = cmp(C("nexus_strikes_round"), ">=", 1)
B.keyword("bloodrush", "Bloodrush", "My Bloodrush clause works only once an ally has struck the enemy Nexus this round.",
          glyph="a red hand print smeared across a torn sail", look="bloodglow", ai_value=0.6)
BR = X + "bloodrush"
ch = B.champion("ruska", "Ruska Redmane", "Reaver", CR, "the Red Shore",
                "Ruska leads the longships of the Red Shore. Her raiders land, strike the enemy's gate and are gone before "
                "the bells ring, and every raid that lands makes the next one bolder.",
                "aggro", ["evasion", "growth"], "beginner", ["assault", "evasion"], "bloodsworn", "horns")
B.form("ruska", "Ruska Redmane", 3, 3, 3, ["quick_attack", BR],
       "When I attack: Bloodrush grants me +2|+0 this round. Level up: Allies strike the enemy Nexus 5 times.",
       [ab("on_attack", temp("self", 2, 0), cond=BLOOD)],
       "a red-maned raider queen with a bearded axe leaping from a longship onto a burning shore",
       level_up=lu("nexus_strikes", 5, "ruska_2"))
B.form("ruska_2", "Ruska, Red Tide", 3, 4, 4, ["quick_attack", BR],
       "When I attack: Bloodrush grants all attackers +1|+0 this round. When I strike the enemy Nexus: Draw 1 "
       "(once a round). Level up: Allies strike the enemy Nexus 14 times.",
       [ab("on_attack", temp("attacking_allies", 1, 0), cond=BLOOD), ab("on_nexus_strike", draw(1), per_round=1)],
       "the red-maned raider queen at the head of a charging shield line, war paint fresh",
       level_up=lu("nexus_strikes", 14, "ruska_3"))
B.form("ruska_3", "Ruska, Queen of the Red Shore", 3, 6, 5, ["quick_attack", BR],
       "When I attack: Bloodrush grants all attackers +2|+0 this round. The first time an ally strikes the enemy "
       "Nexus each round, Rally.",
       [ab("on_attack", temp("attacking_allies", 2, 0), cond=BLOOD), ab("ally_strikes_nexus", rally(), per_round=1)],
       "the raider queen crowned with a circlet of red coral, a fleet of burning longships behind her")
B.unit("reaver_whelp", "Reaver Whelp", 1, 2, 1, ["scout", BR], "When summoned: Bloodrush grants me +1|+2.",
       [ab("on_summon", perm("self", 1, 2), cond=BLOOD)], "common",
       "a grinning young raider with a too-big helmet vaulting a shield wall")
B.unit("reaver_outrider", "Reaver Outrider", 3, 3, 2, ["quick_attack", BR], "When I attack: Bloodrush grants me +2|+1 this round.",
       [ab("on_attack", temp("self", 2, 1), cond=BLOOD)], "common", "a raider on a shaggy pony racing along the surf line")
B.unit("bloodied_axemaster", "Bloodied Axemaster", 5, 5, 4, ["overwhelm", BR], "When summoned: Bloodrush Rallies.",
       [ab("on_summon", rally(), cond=BLOOD)], "rare", "a huge scarred raider swinging two axes, blood on the blades")
B.unit("reaver_skald", "Reaver Skald", 2, 2, 3, [BR], "Round End: Bloodrush grants all allies +1|+0.",
       [re_(perm("all_allies", 1, 0), cond=BLOOD)], "rare", "a raider poet beating a shield and roaring a saga")
B.spell("raid_again", "Raid Again", 3, "slow", "Rally. Grant all allies +1|+0 this round. Bloodrush: Also draw 1.",
        [rally(), temp("all_allies", 1, 0), when(draw(1), BLOOD)], "rare", "raiders turning back to the shore with a roar, oars raised")
B.spell("plunder_the_coast", "Plunder the Coast", 1, "burst", "Draw 1. Bloodrush: Draw 2 instead.",
        [when(draw(1), NOT(BLOOD)), when(draw(2), BLOOD)], "common",
        "raiders hauling sacks of silver from a burning coastal hall")
B.landmark("raider_longship", "Raider Longship", 2, "When played: Draw 1. When an ally strikes the enemy Nexus, grant it +1|+1.",
           [ab("on_play", draw(1)), ab("ally_strikes_nexus", perm("event_unit", 1, 1))], "epic",
           "a long dragon-prowed raiding ship beached on red sand")
B.champion_spell("raiders_howl", "Raiders' Howl", 4, "slow",
                 "Grant all allies +1|+0 and Quick Attack this round. Bloodrush: Also Rally.",
                 [temp("all_allies", 1, 0), grant("all_allies", "quick_attack", "round"), when(rally(), BLOOD)],
                 "the red-maned raider queen howling at the sky as her raiders howl with her")
B.unit("red_tide_scout", "Red Tide Scout", 2, 2, 2, ["scout"], "When I strike the enemy Nexus: Grant your champions +1|+1.",
       [ab("on_nexus_strike", perm("ally_champions", 1, 1))], "common",
       "a light raider sprinting up a dune with a horn", support=True)
B.spell("blood_oar", "Blood Oar", 1, "burst", "Grant an ally +2|+0 and Quick Attack this round.",
        [temp("chosen", 2, 0), grant("chosen", "quick_attack", "round")], "common",
        "an oar painted red, swung like a club", target="ally_unit", support=True)
B.unit("longship_captain", "Longship Captain", 4, 4, 3, ["scout"], "When summoned: Grant your other Scouts +1|+1.",
       [ab("on_summon", with_kw(perm("other_allies", 1, 1), "scout"))], "rare",
       "a one-eyed captain at a longship's steering oar", support=True)
B.spell("red_harvest", "Red Harvest", 3, "slow", "Deal 2 to an enemy. Bloodrush: Deal 4 instead.",
        [when(dmg("chosen", 2), NOT(BLOOD)), when(dmg("chosen", 4), BLOOD)], "rare",
        "a raider's axe cleaving through a palisade", target="enemy_unit", support=True)
ch.deck = {X + "ruska": 2, X + "raiders_howl": 2, X + "reaver_whelp": 2, X + "reaver_outrider": 2,
           X + "bloodied_axemaster": 2, X + "reaver_skald": 2, X + "raid_again": 2, X + "plunder_the_coast": 2,
           X + "red_tide_scout": 2, X + "blood_oar": 2}
ch.reward_cards = [X + "raider_longship", X + "longship_captain", X + "red_harvest"]
ch.stars = {
    1: S("Raid Drums", "Game Start: Add 2 Nexus strikes toward my level-up. When an ally strikes the enemy Nexus, grant it +1|+0.",
         gs(ctr("nexus_strikes", 2)), ab("ally_strikes_nexus", perm("event_unit", 1, 0))),
    2: S("Shore Landing", "Game Start: Gain 1 mana gem and create a Reaver Whelp in hand.",
         gs(gem(), create(X + "reaver_whelp"))),
    3: S("Red Tide Rising", "Game Start: Add 4 Nexus strikes toward my level-up. When an ally strikes the enemy Nexus, grant it +1|+1.",
         gs(ctr("nexus_strikes", 4)), ab("ally_strikes_nexus", perm("event_unit", 1, 1))),
    4: S("Endless Raid", "Round Start: Bloodrush is on from the start of the round.",
         rs(ctr("nexus_strikes_round", 1))),
    5: S("Warpaint", "Your Bloodsworn allies have Scout.",
         ab("ally_summoned", grant("event_unit", "scout"), cond=cond("event_card_subtype", subtype="bloodsworn"))),
    6: S("The Red Mane", "When an ally strikes the enemy Nexus, grant all allies +1|+0.",
         ab("ally_strikes_nexus", perm("all_allies", 1, 0))),
}
ch.sig = ("Red Mane Warpaint", 1, 1, ["overwhelm"])
ch.relic = ("Red Mane Torc", "When an ally strikes the enemy Nexus, grant your champions +1|+0.",
            [ab("ally_strikes_nexus", perm("ally_champions", 1, 0))])
ch.mark3 = ("Mark of the Longship", "The tide brings them in. The tide takes them home.",
            "When you summon an ally that costs 2 or less, grant it Scout.",
            [ab("ally_summoned", grant("event_unit", "scout"), cond=cmp({"event_cost": True}, "<=", 2))])
ch.mark6 = ("Mark of the Red Tide", "Every shore is hers for one night.",
            "Round Start: Grant all allies +1|+0 and Quick Attack this round.",
            [rs(temp("all_allies", 1, 0), grant("all_allies", "quick_attack", "round"))])
ch.item = dict(slug="raiders_horn", name="Raider's Horn", rarity="rare", slots=["unit"],
               text="When I strike the enemy Nexus: Grant all allies +1|+0 this round.",
               look="a curved horn bound in red leather", arch="assault",
               abilities=[ab("on_nexus_strike", temp("all_allies", 1, 0))])
ch.level_items = [(X + "reaver_whelp", "base:item_whetstone", "Your Reaver Whelps start with Whetstone (+2|+0)"),
                  (X + "plunder_the_coast", "base:item_thrift_rune", "Your Plunder the Coasts start with Thrift Rune (cost 1 less)"),
                  (X + "reaver_outrider", "base:item_swift_greaves", "Your Reaver Outriders start with Swift Greaves (Quick Attack)"),
                  (X + "raid_again", "base:item_thrift_rune", "Your Raid Agains start with Thrift Rune (cost 1 less)"),
                  (X + "bloodied_axemaster", "base:item_giants_pulse", "Your Bloodied Axemasters start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Red Sails", "Strange sails were seen off {adventure}. Ruska takes the longships out to look.",
             "The sails belonged to raiders who raid raiders. Ruska burned them to the waterline."),
            ("The Gate", "In {adventure} the enemy holds a gate no raid has broken. Ruska wants it.",
             "The gate broke on the third raid. The raiders carved her name into what was left."),
            ("Queen of the Shore", "The longships gather for one last raid on {adventure}.",
             "Every shore of the Reach sends Ruska a share of its silver now. She sends back nothing but her thanks.")]
ch.story.insert(2, ('The Rival Fleet', 'A rival raider claims the Red Shore. Her black sails wait in {adventure}.', 'Ruska rammed the black flagship and took its figurehead home for her own prow.'))
ch.look = ("a fierce red-maned raider queen in fur and ring mail holding a bearded axe, war paint across her eyes",
           "a burning shore at dusk with dragon-prowed longships pulled up on red sand")
ch.final_look = "the red-maned raider queen crowned with red coral before a fleet of burning longships"
ch.star_motif = "a red hand print on a torn longship sail"
ch.relic_look = "a heavy torc of twisted red gold with snarling wolf-head ends"

# =====================================================================================================================
# 2. Domina Vexa Pitcaller (Crimson Reach): Spectacle, Challenger fights raise the Crowd, which pays out.
# =====================================================================================================================
B.keyword("spectacle", "Spectacle", "When I kill an enemy, add 1 Crowd and grant me +1|+0.",
          [ab("on_kill", [ctr("crowd"), perm("self", 1, 0)])],
          glyph="a crowd of raised fists around a sand arena", look="sparks", ai_value=0.7)
SP = X + "spectacle"
CROWD = C("crowd")
ch = B.champion("vexa", "Domina Vexa Pitcaller", "Pitcaller", CR, "the Bloodsand Arena",
                "Vexa runs the Bloodsand Arena. She picks who fights whom, and the crowd loves her for it. Every kill "
                "in a fight she called makes the crowd louder, and a loud crowd makes her fighters fearless.",
                "aggro", ["removal", "growth"], "intermediate", ["assault", "removal"], "gladiator", "horns")
B.form("vexa", "Domina Vexa", 3, 3, 4, ["challenger", SP],
       "When I attack: Grant other attackers Challenger this round. Level up: Crowd 4.",
       [ab("on_attack", grant("attacking_allies", "challenger", "round"))],
       "a sharp-eyed arena mistress in a crimson cloak pointing her whip at the sand below",
       level_up=lu("crowd", 4, "vexa_2"))
B.form("vexa_2", "Vexa, Voice of the Pit", 3, 4, 5, ["challenger", SP],
       "When I attack: Grant attackers Challenger and +1|+0 this round. Round Start: If Crowd is 6+, Rally. "
       "Level up: Crowd 9.",
       [ab("on_attack", grant("attacking_allies", "challenger", "round"), temp("attacking_allies", 1, 0)),
        rs(rally(), cond=at_least("crowd", 6))],
       "the arena mistress on a balcony over a roaring crowd, arms raised",
       level_up=lu("crowd", 9, "vexa_3"))
B.form("vexa_3", "Vexa, Queen of the Bloodsand", 3, 6, 7, ["challenger", SP],
       "When I attack: Grant attackers Challenger and +2|+0 this round. When an ally kills an enemy, add 1 Crowd. "
       "Round Start: Rally.",
       [ab("on_attack", grant("attacking_allies", "challenger", "round"), temp("attacking_allies", 2, 0)),
        ab("ally_kills", ctr("crowd"), cond=OTHER), rs(rally())],
       "the arena mistress crowned in laurels of red iron, the whole arena on its feet")
B.unit("pit_novice", "Pit Novice", 1, 1, 2, ["challenger", SP], "", [], "common",
       "a nervous young gladiator with a net and a dented helmet")
B.unit("net_and_trident", "Netcaster", 2, 2, 3, ["challenger", SP], "When summoned: Grant an enemy Vulnerable this round.",
       [ab("on_summon", grant("strongest_enemy", "vulnerable", "round"), cond=HAS_ENEMY)], "common",
       "a gladiator swinging a weighted net over her head")
B.unit("crowd_favourite", "Crowd Favourite", 3, 3, 3, ["challenger", SP],
       "When summoned: Grant me +1|+1 for each 3 Crowd.",
       [ab("on_summon", perm("self", {"div": [CROWD, 3]}, {"div": [CROWD, 3]}))], "rare",
       "a grinning champion gladiator blowing kisses to the stands")
B.unit("arena_brute", "Arena Brute", 5, 5, 5, ["challenger", SP], "When I kill an enemy: Grant all allies +1|+0 this round.",
       [ab("on_kill", temp("all_allies", 1, 0))], "rare", "a huge gladiator in a bull-horned helm dragging a maul")
B.spell("thumbs_down", "Thumbs Down", 2, "fast", "An ally deals damage equal to its Power to an enemy. Add 1 Crowd.",
        [dmg("chosen2", {"stat": "power", "of": "chosen"}), ctr("crowd")], "common",
        "a crowd of thumbs turned down over the sand", targets=["ally_unit", "enemy_unit"])
B.spell("call_the_bout", "Call the Bout", 1, "burst", "Grant an enemy Vulnerable and an ally Challenger this round.",
        [grant("chosen", "vulnerable", "round"), grant("chosen2", "challenger", "round")], "common",
        "an arena herald calling two names through a bronze horn", targets=["enemy_unit", "ally_unit"])
B.spell("roar_of_the_stands", "Roar of the Stands", 3, "slow", "Grant all allies +1|+1 for each 3 Crowd.",
        [perm("all_allies", {"div": [CROWD, 3]}, {"div": [CROWD, 3]})], "epic",
        "a packed arena on its feet, banners waving, sand flying")
B.champion_spell("pitcallers_verdict", "Pitcaller's Verdict", 3, "fast",
                 "Grant an ally +3|+1 and Challenger this round. Add 2 Crowd.",
                 [temp("chosen", 3, 1), grant("chosen", "challenger", "round"), ctr("crowd", 2)],
                 "the arena mistress pointing her whip at one fighter as the crowd falls silent", target="ally_unit")
B.unit("sand_runner", "Sand Runner", 1, 2, 1, ["challenger"], "When I kill an enemy: Add 1 Crowd.",
       [ab("on_kill", ctr("crowd"))], "common", "a quick gladiator in a light helm skidding across the sand", support=True)
B.spell("blood_and_sand", "Blood and Sand", 2, "burst", "Grant an ally +2|+2 this round. If it has Challenger, +3|+3 instead.",
        [when(temp("chosen", 2, 2), NOT(cond("event_unit_has_keyword", keyword="challenger"))),
         when(temp("chosen", 3, 3), cond("event_unit_has_keyword", keyword="challenger"))], "common",
        "a gladiator wiping blood and sand from her blade", target="ally_unit", support=True)
B.unit("arena_lanista", "Arena Lanista", 4, 3, 5, [], "When an ally kills an enemy, grant it +1|+1.",
       [ab("ally_kills", perm("event_unit", 1, 1))], "rare", "a heavy-set arena trainer counting coins at the gate",
       support=True)
B.landmark("bloodsand_pit", "Bloodsand Pit", 3, "Round Start: Grant your strongest ally Challenger this round.",
           [rs(grant("strongest_ally", "challenger", "round"))], "rare",
           "a round sand pit ringed by iron spikes and torches", support=True)
ch.deck = {X + "vexa": 2, X + "pitcallers_verdict": 2, X + "pit_novice": 2, X + "net_and_trident": 2,
           X + "crowd_favourite": 2, X + "arena_brute": 2, X + "thumbs_down": 2, X + "call_the_bout": 2,
           X + "sand_runner": 2, X + "blood_and_sand": 2}
ch.reward_cards = [X + "roar_of_the_stands", X + "arena_lanista", X + "bloodsand_pit"]
ch.stars = {
    1: S("Warm-Up Bout", "Game Start: Add 1 Crowd. When an ally with Challenger attacks, grant it +1|+0 this round.",
         gs(ctr("crowd")), ab("ally_attacks", temp("event_unit", 1, 0), cond=cond("event_unit_has_keyword", keyword="challenger"))),
    2: S("Full House", "Game Start: Gain 1 mana gem and create a Call the Bout in hand.",
         gs(gem(), create(X + "call_the_bout"))),
    3: S("Main Event", "Game Start: Add 2 Crowd. When an ally with Challenger attacks, grant it +1|+1 this round.",
         gs(ctr("crowd", 2)), ab("ally_attacks", temp("event_unit", 1, 1), cond=cond("event_unit_has_keyword", keyword="challenger"))),
    4: S("Crowd Pleaser", "Every ally has Spectacle: when an ally kills an enemy, add 1 Crowd.",
         ab("ally_kills", ctr("crowd"))),
    5: S("Laurel of the Pit", "Your Gladiators have Challenger.",
         ab("ally_summoned", grant("event_unit", "challenger"), cond=cond("event_card_subtype", subtype="gladiator"))),
    6: S("Thunder of the Stands", "Round Start: Grant all allies +1|+1 for each 5 Crowd.",
         rs(perm("all_allies", {"div": [CROWD, 5]}, {"div": [CROWD, 5]}), cond=at_least("crowd", 5))),
}
ch.sig = ("Pitcaller's Whip", 1, 2, ["quick_attack"])
ch.relic = ("Bloodsand Laurel", "When an ally kills an enemy, grant your champions +1|+0.",
            [ab("ally_kills", perm("ally_champions", 1, 0))])
ch.mark3 = ("Mark of the Pitcaller", "She points. They fight. The crowd decides the rest.",
            "When you summon a follower with 3 or more Power, grant it Challenger.",
            [ab("ally_summoned", grant("event_unit", "challenger"),
                cond=[NOT(cond("event_unit_is_champion")), cmp({"stat": "power", "of": "event_unit"}, ">=", 3)])])
ch.mark6 = ("Mark of the Bloodsand Crown", "Win the crowd and you win the city.",
            "When an ally kills an enemy, grant all allies +1|+0 this round and add 1 Crowd.",
            [ab("ally_kills", temp("all_allies", 1, 0), ctr("crowd"))])
ch.item = dict(slug="crowd_ribbon", name="Crowd Ribbon", rarity="rare", slots=["unit"],
               text="Challenger. When I kill an enemy: Add 1 Crowd.", look="a red ribbon thrown down from the stands",
               arch="assault", keywords=["challenger"], abilities=[ab("on_kill", ctr("crowd"))])
ch.level_items = [(X + "pit_novice", "base:item_whetstone", "Your Pit Novices start with Whetstone (+2|+0)"),
                  (X + "call_the_bout", "base:item_insight_rune", "Your Call the Bouts start with Insight Rune (also draw 1)"),
                  (X + "net_and_trident", "base:item_padded_vest", "Your Netcasters start with Padded Vest (+0|+3)"),
                  (X + "thumbs_down", "base:item_thrift_rune", "Your Thumbs Downs start with Thrift Rune (cost 1 less)"),
                  (X + "arena_brute", "base:item_giants_pulse", "Your Arena Brutes start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Empty Stands", "Nobody comes to the Bloodsand any more. Vexa hears the fighters went to {adventure}.",
             "The fighters had been bought by a rival pit. Vexa bought them back, with interest."),
            ("The Grand Bout", "Vexa calls the grandest bout in years, to be fought in {adventure}.",
             "The bout ran three days. The crowd has never been louder."),
            ("Laurels", "The city wants to crown its champion in {adventure}. Vexa intends to choose who.",
             "Vexa crowned herself. The crowd cheered so loudly the city gates shook.")]
ch.story.insert(2, ('The Undefeated', 'An undefeated fighter from the east challenges the Bloodsand in {adventure}.', 'Vexa matched the fighter against her best. The crowd still argues about who won, which is exactly how she likes it.'))
ch.look = ("a sharp-eyed arena mistress in a crimson cloak and gold arm rings holding a coiled whip",
           "a roaring sand arena under hard sunlight, red banners hanging from the stands")
ch.final_look = "the arena mistress crowned with red iron laurels as the whole arena rises to its feet"
ch.star_motif = "a coiled whip around a laurel wreath"
ch.relic_look = "a laurel wreath of red iron leaves with a single drop of blood on it"

# =====================================================================================================================
# 3. Hrodna Skullbreaker (Crimson Reach): Rampage (base keyword), left-over damage hits the strongest other enemy.
# =====================================================================================================================
ch = B.champion("hrodna", "Hrodna Skullbreaker", "Skullbreaker", CR, "the Bonepit Hills",
                "Hrodna fights with a maul as tall as she is. When she breaks a shield wall she does not stop: the swing "
                "goes on into whoever stands behind it.",
                "aggro", ["growth", "removal"], "beginner", ["giants", "assault"], "gladiator", "claw")
B.form("hrodna", "Hrodna Skullbreaker", 4, 5, 4, ["rampage"],
       "When I attack: Grant me +1|+0 this round for each enemy. Level up: Rampage deals 6 damage.",
       [ab("on_attack", temp("self", N("enemies"), 0))],
       "a towering warrior woman with a stone maul smashing through a shield wall",
       level_up=lu("rampage_damage", 6, "hrodna_2"))
B.form("hrodna_2", "Hrodna, Wall-Breaker", 4, 6, 5, ["rampage", "overwhelm"],
       "When I attack: Grant me +1|+0 this round for each enemy. When an ally with 5+ Power attacks, grant it Rampage this round. "
       "Level up: Rampage deals 16 damage.",
       [ab("on_attack", temp("self", N("enemies"), 0)),
        ab("ally_attacks", grant("event_unit", "rampage", "round"), cond=cmp({"stat": "power", "of": "event_unit"}, ">=", 5))],
       "the maul-swinging warrior woman standing on a heap of broken shields",
       level_up=lu("rampage_damage", 16, "hrodna_3"))
B.form("hrodna_3", "Hrodna, the Last Wall Falls", 4, 8, 7, ["rampage", "overwhelm"],
       "When I attack: Grant all attackers Rampage and +1|+0 this round for each enemy.",
       [ab("on_attack", grant("attacking_allies", "rampage", "round"), temp("attacking_allies", N("enemies"), 0))],
       "the warrior woman bringing her maul down on a fortress gate as it splits")
B.unit("bonepit_brawler", "Bonepit Brawler", 2, 3, 2, ["rampage"], "", [], "common",
       "a scarred brawler with spiked knuckles roaring at the crowd")
B.unit("tusked_charger", "Tusked Charger", 3, 4, 3, ["rampage"], "When I attack: Grant me +1|+0 this round.",
       [ab("on_attack", temp("self", 1, 0))], "common", "a warrior riding a huge war boar with iron tusks")
B.unit("shield_cracker", "Shield Cracker", 4, 4, 4, ["rampage"], "When summoned: Deal 2 to the enemy with the most Health.",
       [ab("on_summon", dmg("strongest_enemy", 2), cond=HAS_ENEMY)], "rare",
       "a warrior with a spiked hammer splitting a tower shield in two")
B.unit("bonepit_ogre", "Bonepit Ogre", 6, 7, 6, ["rampage", "overwhelm"], "", [], "rare",
       "a hulking ogre wearing a necklace of shield bosses")
B.spell("heavy_swing", "Heavy Swing", 2, "burst", "Grant an ally +3|+0 and Rampage this round.",
        [temp("chosen", 3, 0), grant("chosen", "rampage", "round")], "common",
        "a maul in mid-swing, sparks flying from the head", target="ally_unit")
B.spell("break_the_line", "Break the Line", 3, "fast", "Grant all allies +1|+0 this round. Your Rampage allies also get +1|+1.",
        [temp("all_allies", 1, 0), with_kw(temp("all_allies", 1, 1), "rampage")], "common",
        "a shield wall bursting apart as warriors crash through")
B.spell("skull_trophy", "Skull Trophy", 1, "burst", "Grant an ally +1|+1. If it has Rampage, +2|+2 instead.",
        [when(perm("chosen", 1, 1), NOT(cond("event_unit_has_keyword", keyword="rampage"))),
         when(perm("chosen", 2, 2), cond("event_unit_has_keyword", keyword="rampage"))], "rare",
        "a horned skull trophy hung on a warrior's belt", target="ally_unit")
B.champion_spell("skullbreakers_fury", "Skullbreaker's Fury", 4, "slow",
                 "Grant an ally +4|+2 and Rampage. It deals damage equal to its Power to the strongest enemy.",
                 [perm("chosen", 4, 2), grant("chosen", "rampage"), dmg("strongest_enemy", {"stat": "power", "of": "chosen"})],
                 "the warrior woman's maul coming down in a blur of red light", target="ally_unit")
B.unit("hill_berserker", "Hill Berserker", 3, 4, 2, ["rampage", "fury"], "", [], "common",
       "a wild-haired berserker with two hand axes charging downhill", support=True)
B.spell("iron_knuckles", "Iron Knuckles", 2, "burst", "Grant an ally +2|+2 this round. Draw 1 if it has Rampage.",
        [temp("chosen", 2, 2), when(draw(1), cond("event_unit_has_keyword", keyword="rampage"))], "common",
        "spiked iron knuckles on a clenched fist", target="ally_unit", support=True)
B.unit("bonepit_matron", "Bonepit Matron", 5, 5, 6, [], "When summoned: Grant your other allies Rampage.",
       [ab("on_summon", grant("other_allies", "rampage"))], "rare",
       "a grey-braided war matron leaning on a great maul", support=True)
B.landmark("trophy_wall", "Trophy Wall", 1, "When played: Grant all allies +1|+0. When an ally kills an enemy, grant it +1|+1.",
           [ab("on_play", perm("all_allies", 1, 0)), ab("ally_kills", perm("event_unit", 1, 1))], "rare", "a wall hung with broken shields and horned helms",
           support=True)
ch.deck = {X + "hrodna": 2, X + "skullbreakers_fury": 2, X + "bonepit_brawler": 2, X + "tusked_charger": 2,
           X + "shield_cracker": 2, X + "bonepit_ogre": 2, X + "heavy_swing": 2, X + "break_the_line": 2,
           X + "hill_berserker": 2, X + "iron_knuckles": 2}
ch.reward_cards = [X + "skull_trophy", X + "bonepit_matron", X + "trophy_wall"]
ch.stars = {
    1: S("Warpath", "Game Start: Add 2 Rampage damage toward my level-up. When an ally kills an enemy, grant it +1|+0.",
         gs(ctr("rampage_damage", 2)), ab("ally_kills", perm("event_unit", 1, 0))),
    2: S("Heavy Hands", "Game Start: Gain 1 mana gem and create a Heavy Swing in hand.",
         gs(gem(), create(X + "heavy_swing"))),
    3: S("Unstoppable", "Game Start: Add 4 Rampage damage toward my level-up. When an ally kills an enemy, grant it +1|+1.",
         gs(ctr("rampage_damage", 4)), ab("ally_kills", perm("event_unit", 1, 1))),
    4: S("Chain Reaction", "Your allies with Overwhelm also have Rampage.",
         ab("ally_attacks", grant("event_unit", "rampage", "round"), cond=cond("event_unit_has_keyword", keyword="overwhelm"))),
    5: S("Skullbreaker's Maul", "Your Gladiators get +1|+0 and Rampage.",
         ab("ally_summoned", perm("event_unit", 1, 0), grant("event_unit", "rampage"),
            cond=cond("event_card_subtype", subtype="gladiator"))),
    6: S("Nothing Stands", "Your allies have Rampage. When an ally kills an enemy, deal 2 to the strongest other enemy.",
         ab("ally_summoned", grant("event_unit", "rampage")), ab("ally_kills", dmg("strongest_enemy", 2), cond=HAS_ENEMY)),
}
ch.sig = ("Skull Maul", 2, 1, ["overwhelm"])
ch.relic = ("Shieldbreaker Torque", "When an ally with Rampage attacks, grant it +2|+0 this round.",
            [ab("ally_attacks", temp("event_unit", 2, 0), cond=cond("event_unit_has_keyword", keyword="rampage"))])
ch.mark3 = ("Mark of the Bonepit", "Break one wall and the next one falls easier.",
            "Round Start: Grant your strongest ally Rampage.",
            [{'trigger': 'round_start', 'effects': [{'op': 'grant_keyword', 'target': 'strongest_ally', 'keyword': 'rampage', 'duration': 'permanent'}], 'conditions': [{'type': 'compare', 'left': {'count': 'allies'}, 'op': '>=', 'right': 1}]}])
ch.mark6 = ("Mark of the Falling Walls", "No wall was ever built that she could not break.",
            "When an ally attacks, grant it +2|+0 and Rampage this round.",
            [ab("ally_attacks", temp("event_unit", 2, 0), grant("event_unit", "rampage", "round"))])
ch.item = dict(slug="cracked_skull_helm", name="Cracked Skull Helm", rarity="rare", slots=["unit"],
               text="+1|+0 and Rampage.", look="a horned helm with a crack down the middle", arch="assault",
               power=1, keywords=["rampage"])
ch.level_items = [(X + "bonepit_brawler", "base:item_padded_vest", "Your Bonepit Brawlers start with Padded Vest (+0|+3)"),
                  (X + "heavy_swing", "base:item_thrift_rune", "Your Heavy Swings start with Thrift Rune (cost 1 less)"),
                  (X + "tusked_charger", "base:item_whetstone", "Your Tusked Chargers start with Whetstone (+2|+0)"),
                  (X + "break_the_line", "base:item_insight_rune", "Your Break the Lines start with Insight Rune (also draw 1)"),
                  (X + "bonepit_ogre", "base:item_ram_plating", "Your Bonepit Ogres start with Ram Plating (Overwhelm)")]
ch.story = [("The Shield Wall", "A shield wall has stood across the road to {adventure} for a hundred years.",
             "It stood for a hundred years and one morning. Hrodna had a late breakfast."),
            ("Bigger Walls", "Word comes of a fortress in {adventure} that no army has broken.",
             "Hrodna broke the gate, then the wall behind it, then the keep. She kept the gate's hinge as a souvenir."),
            ("The Last Wall", "The Bonepit Hills hold a contest: who can break the oldest wall, in {adventure}.",
             "Hrodna won. The judges asked her to stop breaking things now. She did, mostly.")]
ch.story.insert(2, ('Iron Skin', 'A champion in {adventure} wears armour that has never been dented.', 'Hrodna dented it. Then she dented the champion. She kept the armour as a cooking pot.'))
ch.look = ("a towering warrior woman with braided hair and a stone maul as tall as she is, in hide and iron",
           "rocky red hills scattered with broken shields under a stormy sky")
ch.final_look = "the warrior woman bringing her maul down on a fortress gate as it splits in two"
ch.star_motif = "a cracked shield with a maul head"
ch.relic_look = "a thick iron neck torque shaped like a broken shield rim"

# =====================================================================================================================
# 4. Marshal Ottavia Linewright (Iron Dominion): Flank, allies beside a Flank unit grow; the ends of the line matter.
# =====================================================================================================================
B.keyword("flank", "Flank", "Round Start: Grant the allies beside me +1|+1 this round and add 1 Flank.",
          [rs(temp("neighbours", 1, 1), ctr("flanks"))],
          glyph="three shields in a row, the middle one glowing", look="gilded_thin", ai_value=0.6)
FL = X + "flank"
ch = B.champion("ottavia", "Marshal Ottavia Linewright", "Linewright", ID, "the Ninth Legion",
                "Ottavia has drilled the Ninth Legion for thirty years. She knows that a soldier alone is just a soldier, "
                "but a soldier with a friend on each side is a wall.",
                "midrange", ["growth", "defence"], "expert", ["empower", "bulwark"], "soldier", "banner")
B.form("ottavia", "Marshal Ottavia", 3, 2, 5, [FL],
       "Round Start: Grant the leftmost and rightmost allies Tough this round. Level up: 6 Flank.",
       [rs(grant("leftmost_ally", "tough", "round"), grant("rightmost_ally", "tough", "round"))],
       "a grey-haired legion marshal with a tall shield and a baton, soldiers in line behind her",
       level_up=lu("flanks", 6, "ottavia_2"))
B.form("ottavia_2", "Ottavia, Mistress of the Line", 3, 3, 6, [FL],
       "Round Start: Grant the allies beside me +1|+1 and the ends of the line Tough this round. Level up: 16 Flank.",
       [rs(temp("neighbours", 1, 1)), rs(grant("leftmost_ally", "tough", "round"), grant("rightmost_ally", "tough", "round"))],
       "the legion marshal at the centre of an unbroken shield wall, baton raised",
       level_up=lu("flanks", 16, "ottavia_3"))
B.form("ottavia_3", "Ottavia, the Unbroken Line", 3, 5, 8, [FL],
       "Round Start: Grant the allies beside me +1|+1, the centre ally +2|+2 and the ends of the line Tough this round.",
       [rs(perm("neighbours", 1, 1), perm("centre_ally", 2, 2)),
        rs(grant("leftmost_ally", "tough", "round"), grant("rightmost_ally", "tough", "round"))],
       "the legion marshal before a line of shields that stretches to the horizon, golden eagle standards above")
B.unit("line_recruit", "Line Recruit", 1, 1, 2, [FL], "", [], "common", "a young legionary gripping a big square shield")
B.unit("shieldwall_veteran", "Shieldwall Veteran", 2, 2, 3, [FL, "tough"], "", [], "common",
       "a grizzled legionary locking shields with the soldier beside him")
B.unit("standard_bearer", "Eagle Standard-Bearer", 3, 2, 4, [FL], "When summoned: Grant the allies beside me +1|+1.",
       [ab("on_summon", perm("neighbours", 1, 1))], "rare", "a legionary in a wolf pelt holding a bronze eagle standard")
B.unit("phalanx_captain", "Phalanx Captain", 4, 4, 4, [FL], "When I attack: Grant the allies beside me +2|+0 this round.",
       [ab("on_attack", temp("neighbours", 2, 0))], "rare", "a plumed captain pointing her short sword forward")
B.unit("anchor_of_the_line", "Anchor of the Line", 5, 3, 7, [FL, "formidable"],
       "When summoned: Grant the leftmost and rightmost allies +1|+2.",
       [ab("on_summon", perm("leftmost_ally", 1, 2), perm("rightmost_ally", 1, 2))], "rare",
       "a massive legionary planting a tower shield into the ground")
B.spell("close_ranks", "Close Ranks", 2, "burst", "Grant an ally and the allies beside it +1|+2 this round.",
        [temp("chosen", 1, 2), temp("chosen_neighbours", 1, 2)], "common",
        "a line of legionaries snapping their shields together", target="ally_unit")
B.spell("hold_the_line", "Hold the Line", 3, "fast", "Grant the allies beside an ally +2|+2 and Tough this round.",
        [temp("chosen_neighbours", 2, 2), grant("chosen_neighbours", "tough", "round")], "rare",
        "shields braced against a cavalry charge, spears through the gaps", target="ally_unit")
B.champion_spell("marshals_order", "Marshal's Order", 3, "slow",
                 "Grant an ally +1|+1 and Flank. Grant the allies beside it +1|+1.",
                 [perm("chosen", 1, 1), grant("chosen", FL), perm("chosen_neighbours", 1, 1)],
                 "the legion marshal pointing her baton as the line shifts at her word", target="ally_unit")
B.unit("legion_drummer", "Legion Drummer", 2, 2, 2, [], "Round Start: Grant the centre ally +1|+1 this round.",
       [rs(temp("centre_ally", 1, 1))], "common", "a legion drummer marching with a big round drum", support=True)
B.spell("testudo", "Testudo", 2, "burst", "Grant the leftmost, centre and rightmost allies Barrier this round.",
        [grant("leftmost_ally", "barrier", "round"), grant("centre_ally", "barrier", "round"),
         grant("rightmost_ally", "barrier", "round")], "rare",
        "legionaries locked under a roof of shields as arrows rain down", support=True)
B.unit("flanking_cavalry", "Flanking Cavalry", 4, 4, 3, ["quick_attack"], "When I attack: Grant the rightmost ally +2|+0 this round.",
       [ab("on_attack", temp("rightmost_ally", 2, 0))], "common", "legion riders sweeping around a battle line", support=True)
B.landmark("legion_fort", "Legion Fort", 3, "Round Start: Grant the centre ally +0|+2.",
           [rs(perm("centre_ally", 0, 2))], "rare", "a square stone legion fort with eagle banners", support=True)
ch.deck = {X + "ottavia": 2, X + "marshals_order": 2, X + "line_recruit": 2, X + "shieldwall_veteran": 2,
           X + "standard_bearer": 2, X + "phalanx_captain": 2, X + "anchor_of_the_line": 2, X + "close_ranks": 2,
           X + "legion_drummer": 2, X + "testudo": 2}
ch.reward_cards = [X + "hold_the_line", X + "flanking_cavalry", X + "legion_fort"]
ch.stars = {
    1: S("Dress the Line", "Game Start: Add 2 Flank. Round Start: Grant the centre ally +0|+1.",
         gs(ctr("flanks", 2)), rs(perm("centre_ally", 0, 1))),
    2: S("Drilled Ranks", "Game Start: Gain 1 mana gem and create a Close Ranks in hand.",
         gs(gem(), create(X + "close_ranks"))),
    3: S("Shoulder to Shoulder", "Game Start: Add 4 Flank. Round Start: Grant the centre ally +1|+1.",
         gs(ctr("flanks", 4)), rs(perm("centre_ally", 1, 1))),
    4: S("Every Soldier Flanks", "When you summon an ally, grant the allies beside it +1|+1.",
         ab("ally_summoned", perm("event_neighbours", 1, 1))),
    5: S("Marshal's Baton", "Your Soldiers have Flank.",
         ab("ally_summoned", grant("event_unit", FL), cond=cond("event_card_subtype", subtype="soldier"))),
    6: S("The Wall of the Dominion", "Round Start: Grant all allies +1|+1, and the ends of the line another +1|+1.",
         rs(perm("leftmost_ally", 1, 1), perm("rightmost_ally", 1, 1), perm("all_allies", 1, 1),
            cond=cmp(N("allies"), ">=", 2))),
}
ch.sig = ("Marshal's Baton", 1, 2, ["tough"])
ch.relic = ("Ninth Legion Eagle", "Round Start: Grant the centre ally +1|+0 and add 1 Flank.",
            [rs(perm("centre_ally", 1, 0), ctr("flanks"))])
ch.mark3 = ("Mark of the Linewright", "A soldier alone is a soldier. Three are a wall.",
            "Round Start: Grant the centre ally Tough this round.",
            [rs(grant("centre_ally", "tough", "round"))])
ch.mark6 = ("Mark of the Ninth Legion", "The line held at the river, and at the pass, and at the gate.",
            "Round Start: Grant the leftmost, centre and rightmost allies +1|+1.",
            [rs(perm("leftmost_ally", 1, 1), perm("centre_ally", 1, 1), perm("rightmost_ally", 1, 1))])
ch.item = dict(slug="locked_shield", name="Locked Shield", rarity="rare", slots=["unit"],
               text="When summoned: Grant the allies beside me +0|+2.", look="two square shields hooked together at the rim",
               arch="bulwark", abilities=[ab("on_summon", perm("neighbours", 0, 2))])
ch.level_items = [(X + "line_recruit", "base:item_whetstone", "Your Line Recruits start with Whetstone (+2|+0)"),
                  (X + "close_ranks", "base:item_thrift_rune", "Your Close Ranks start with Thrift Rune (cost 1 less)"),
                  (X + "shieldwall_veteran", "base:item_padded_vest", "Your Shieldwall Veterans start with Padded Vest (+0|+3)"),
                  (X + "testudo", "base:item_insight_rune", "Your Testudos start with Insight Rune (also draw 1)"),
                  (X + "anchor_of_the_line", "base:item_giants_pulse", "Your Anchors of the Line start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("A Gap in the Line", "The border line has a gap at {adventure}, and raiders are pouring through.",
             "Ottavia closed the gap with nine soldiers and one long afternoon."),
            ("The Drill", "New recruits must learn the line. Ottavia marches them to {adventure}.",
             "They came back as a line. The ones who didn't learn came back carried by it."),
            ("The Last Parade", "The Ninth Legion parades through {adventure} for its old marshal.",
             "Ottavia was offered a quiet villa. She asked for a new legion to drill instead.")]
ch.story.insert(2, ('The Broken Legion', 'A rival legion in {adventure} fights in loose ranks and laughs at the Ninth.', 'The Ninth held while the rival legion broke on its shields. They stopped laughing.'))
ch.look = ("a grey-haired older woman legion marshal with a stern weathered face in a red cloak and bronze breastplate with a tall square shield and a baton",
           "a long line of legionaries with locked shields on a dusty plain under eagle standards")
ch.final_look = "the grey-haired woman marshal before a line of shields that stretches to the horizon under golden eagle standards"
ch.star_motif = "three square shields in a row under a bronze eagle"
ch.relic_look = "a small bronze eagle standard on a short pole, wings spread"

# =====================================================================================================================
# 5. Ensign Aldric Banneret (Iron Dominion): Allegiance, Iron Dominion cards played raise the Banner.
# =====================================================================================================================
B.keyword("allegiance", "Allegiance", "My Allegiance clause works if you have 3 or more Iron Dominion allies.",
          glyph="a raised banner with a clenched iron fist on it", look="gilded", ai_value=0.5)
AL = X + "allegiance"
LOYAL3 = cmp({"region_count": ID}, ">=", 3)
PLAYED = "played_iron_dominion"
ch = B.champion("aldric", "Ensign Aldric Banneret", "Banneret", ID, "the Iron Citadel",
                "Aldric carries the banner of the Iron Dominion into every fight. He is young and not much of a swordsman, "
                "but every soldier who sees the banner fights twice as hard to keep it high.",
                "midrange", ["swarm", "growth"], "beginner", ["empower", "swarm"], "soldier", "banner")
B.form("aldric", "Ensign Aldric", 2, 2, 3, [AL],
       "When you play an Iron Dominion card, grant me +1|+0. Round Start: Allegiance grants all allies +1|+0 this round. "
       "Level up: Play 8 Iron Dominion cards.",
       [ab("card_played", perm("self", 1, 0), cond=cond("event_card_region", region=ID)),
        rs(temp("all_allies", 1, 0), cond=LOYAL3)],
       "a young ensign holding up a tattered iron-grey banner with both hands",
       level_up=lu(PLAYED, 8, "aldric_2"))
B.form("aldric_2", "Aldric, Banner High", 2, 3, 4, [AL],
       "When you play an Iron Dominion card, grant all allies +1|+0 this round. Round Start: Allegiance grants all "
       "allies +1|+1 this round. Level up: Play 20 Iron Dominion cards.",
       [ab("card_played", temp("all_allies", 1, 0), cond=cond("event_card_region", region=ID)),
        rs(temp("all_allies", 1, 1), cond=LOYAL3)],
       "the young ensign planting the banner on a captured wall, soldiers cheering",
       level_up=lu(PLAYED, 20, "aldric_3"))
B.form("aldric_3", "Aldric, Lord Banneret", 2, 5, 6, [AL],
       "When you play an Iron Dominion card, grant all allies +1|+0 this round. Round Start: Allegiance grants all "
       "allies +1|+1.",
       [ab("card_played", temp("all_allies", 1, 0), cond=cond("event_card_region", region=ID)),
        rs(perm("all_allies", 1, 1), cond=LOYAL3)],
       "the ensign grown into a lord in black iron armour, the banner now huge and gold-fringed")
B.unit("citadel_squire", "Citadel Squire", 1, 2, 1, [AL], "When summoned: Allegiance grants me +1|+1.",
       [ab("on_summon", perm("self", 1, 1), cond=LOYAL3)], "common", "an eager squire polishing an iron helmet")
B.unit("iron_pikeman", "Iron Pikeman", 2, 2, 3, [AL], "When summoned: Allegiance grants me Tough.",
       [ab("on_summon", grant("self", "tough"), cond=LOYAL3)], "common", "a soldier with a long pike and iron-grey tabard")
B.unit("dominion_sergeant", "Dominion Sergeant", 3, 3, 3, [AL],
       "When summoned: Grant your other Iron Dominion allies +1|+0.",
       [ab("on_summon", perm("other_allies", 1, 0))], "common", "a shouting sergeant with a crested helm and a cudgel")
B.unit("loyal_guard", "Loyal Guard", 4, 4, 4, [AL], "When summoned: Allegiance summons a Line Recruit.",
       [ab("on_summon", summon(X + "line_recruit"), cond=LOYAL3)], "rare",
       "a tall guard in black iron armour standing before a gate")
B.unit("iron_colossus", "Iron Colossus", 6, 6, 6, [AL],
       "When summoned: Grant me +1|+1 for each other Iron Dominion ally.",
       [ab("on_summon", perm("self", {"sub": [{"region_count": ID}, 1]}, {"sub": [{"region_count": ID}, 1]}))], "rare",
       "a giant knight in riveted iron plate leading a column of soldiers")
B.spell("rally_to_the_banner", "Rally to the Banner", 2, "burst",
        "Grant an ally +2|+1 this round. Allegiance: Also grant it +1|+1 for good.",
        [temp("chosen", 2, 1), when(perm("chosen", 1, 1), LOYAL3)], "common",
        "soldiers running toward a banner raised on a hill", target="ally_unit")
B.spell("iron_discipline", "Iron Discipline", 3, "slow", "Grant all allies +1|+1 for each 3 Iron Dominion cards you played.",
        [perm("all_allies", {"div": [C(PLAYED), 3]}, {"div": [C(PLAYED), 3]})], "epic",
        "a parade ground of soldiers standing perfectly still in the rain")
B.champion_spell("banner_of_the_dominion", "Banner of the Dominion", 3, "slow",
                 "Summon two Line Recruits. Allegiance: Grant all allies +1|+1.",
                 [summon(X + "line_recruit", 2), when(perm("all_allies", 1, 1), LOYAL3)],
                 "the young ensign's banner unfurling as soldiers form up beneath it")
B.unit("dominion_herald", "Dominion Herald", 2, 2, 2, [], "When summoned: Allegiance draws 1.",
       [ab("on_summon", draw(1), cond=LOYAL3)], "common", "a herald blowing a long iron trumpet", support=True)
B.spell("for_the_dominion", "For the Dominion", 1, "burst", "Grant an ally +1|+1. Allegiance: +2|+2 instead.",
        [when(perm("chosen", 1, 1), NOT(LOYAL3)), when(perm("chosen", 2, 2), LOYAL3)], "common", "a soldier saluting with a fist to the chest", target="ally_unit", support=True)
B.unit("citadel_marshal", "Citadel Marshal", 4, 4, 5, [], "Round Start: Allegiance grants your weakest ally +2|+2.",
       [rs(perm("weakest_ally", 2, 2), cond=LOYAL3)], "rare", "a stern marshal reviewing troops from horseback",
       support=True)
B.landmark("iron_citadel", "Iron Citadel", 2, "When played: Grant all allies +1|+1. When you play an Iron Dominion card, grant your weakest ally +1|+1.",
           [ab("on_play", perm("all_allies", 1, 1)), ab("card_played", perm("weakest_ally", 1, 1), cond=cond("event_card_region", region=ID))], "rare",
           "a black iron fortress on a crag, banners on every tower", support=True)
ch.deck = {X + "aldric": 2, X + "banner_of_the_dominion": 2, X + "citadel_squire": 2, X + "iron_pikeman": 2,
           X + "dominion_sergeant": 2, X + "loyal_guard": 2, X + "iron_colossus": 2, X + "rally_to_the_banner": 2,
           X + "dominion_herald": 2, X + "for_the_dominion": 2}
ch.reward_cards = [X + "iron_discipline", X + "citadel_marshal", X + "iron_citadel"]
ch.stars = {
    1: S("Sworn In", "Game Start: Add 2 Iron Dominion cards played. When you play an Iron Dominion unit, grant it +1|+0.",
         gs(ctr(PLAYED, 2)), ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_card_region", region=ID))),
    2: S("Muster", "Game Start: Gain 1 mana gem and create a Rally to the Banner in hand.",
         gs(gem(), create(X + "rally_to_the_banner"))),
    3: S("Sworn Brothers", "Game Start: Add 4 Iron Dominion cards played. When you play an Iron Dominion unit, grant it +1|+1.",
         gs(ctr(PLAYED, 4)), ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_region", region=ID))),
    4: S("One Flag", "Allegiance needs only 2 Iron Dominion allies: Round Start, if you have 2, grant all allies +1|+0 this round.",
         rs(temp("all_allies", 1, 0), cond=cmp({"region_count": ID}, "==", 2))),
    5: S("Banneret's Oath", "Your Soldiers get +1|+1.",
         ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_subtype", subtype="soldier"))),
    6: S("Banner Over All", "Round Start: Grant all allies +1|+1 for each 5 Iron Dominion cards you played.",
         rs(perm("all_allies", {"div": [C(PLAYED), 5]}, {"div": [C(PLAYED), 5]}), cond=at_least(PLAYED, 5))),
}
ch.sig = ("Ensign's Banner", 1, 1, ["tough"])
ch.relic = ("Iron Fist Pennant", "When you play an Iron Dominion card, grant your champions +1|+0.",
            [ab("card_played", perm("ally_champions", 1, 0), cond=cond("event_card_region", region=ID))])
ch.mark3 = ("Mark of the Banneret", "Where the banner goes, the Dominion follows.",
            "When you play an Iron Dominion unit, grant it Tough.",
            [ab("ally_summoned", grant("event_unit", "tough"), cond=cond("event_card_region", region=ID))])
ch.mark6 = ("Mark of the Iron Crown", "One banner, one Dominion, one will.",
            "When you play an Iron Dominion card, grant all allies +1|+1 this round.",
            [ab("card_played", temp("all_allies", 1, 1), cond=cond("event_card_region", region=ID))])
ch.item = dict(slug="ensigns_pennant", name="Ensign's Pennant", rarity="rare", slots=["unit"],
               text="When summoned: If you have 3+ Iron Dominion allies, grant your other allies +1|+0.",
               look="a small iron-grey pennant on a spear tip", arch="empower",
               abilities=[ab("on_summon", perm("other_allies", 1, 0), cond=LOYAL3)])
ch.level_items = [(X + "citadel_squire", "base:item_padded_vest", "Your Citadel Squires start with Padded Vest (+0|+3)"),
                  (X + "rally_to_the_banner", "base:item_thrift_rune", "Your Rally to the Banners start with Thrift Rune (cost 1 less)"),
                  (X + "iron_pikeman", "base:item_whetstone", "Your Iron Pikemen start with Whetstone (+2|+0)"),
                  (X + "dominion_herald", "base:item_ward_charm", "Your Dominion Heralds start with Ward Charm (Barrier)"),
                  (X + "iron_colossus", "base:item_lean_build", "Your Iron Colossi start with Lean Build (cost 1 less)")]
ch.story = [("The Lost Banner", "The Ninth's old banner was lost at {adventure}. Aldric wants it back.",
             "Aldric found it under a dead raider's bed. He carried it home himself, and the legion stood a little taller."),
            ("Banner Duty", "Aldric is to carry the banner at the head of the march to {adventure}.",
             "The banner never dipped once. The soldiers say it was the proudest day of their lives. It was his too."),
            ("Lord Banneret", "The Dominion wants to give Aldric lands in {adventure}, if he can hold them.",
             "He held them, and the first thing he built there was a flagpole.")]
ch.story.insert(2, ('The Enemy Standard', 'The enemy carries a banner that frightens soldiers, and it flies over {adventure}.', 'Aldric took the enemy banner and folded it neatly. The soldiers say he was more polite than they would have been.'))
ch.look = ("a young earnest ensign in black iron half-armour holding up an iron-grey banner with a fist sigil",
           "a black iron citadel on a crag with banners on every tower under a grey sky")
ch.final_look = "the young ensign grown into a lord in black armour beneath a huge gold-fringed banner"
ch.star_motif = "an iron fist on a fluttering banner"
ch.relic_look = "a triangular iron-grey pennant with a clenched fist, pinned to a spear tip"

# =====================================================================================================================
# 6. Treasurer Livia Coinwright (Iron Dominion): Levy, unspent mana is banked in the Treasury and spent on big effects.
# =====================================================================================================================
B.keyword("levy", "Levy", "Levy cards use the Treasury. While Livia is on your side, the mana you leave unspent goes into it at Round End.",
          glyph="a stack of iron coins in a locked strongbox", look="gilded_thin", ai_value=0.5)
LV = X + "levy"
T = C("treasury")


def bank(cap):
    """Round End: unspent mana into the Treasury, up to cap (Livia's forms)."""
    room = {"min": [N("mana"), {"sub": [cap, C("treasury")]}]}
    return re_(ctr("treasury", room), ctr("banked", room), cond=[cmp(N("mana"), ">=", 1), cmp(C("treasury"), "<", cap)])


def add_t(n):
    return [ctr("treasury", n), ctr("banked", n)]


def spend(n):
    """Spend up to n Treasury (after the effects that used it)."""
    return ctr("treasury", {"mul": [{"min": [T, n]}, -1]})


ch = B.champion("livia", "Treasurer Livia Coinwright", "Coinwright", ID, "the Dominion Treasury",
                "Livia keeps the Dominion's books, and she wastes nothing. Mana you do not spend today goes into her "
                "Treasury, and when the Treasury pays out, it pays out all at once.",
                "control", ["engine", "defence"], "expert", ["giants", "engine"], "soldier", "crown")
B.form("livia", "Treasurer Livia", 3, 2, 4, [LV],
       "Round Start: If the Treasury holds 4+, draw 1 and spend 2. Level up: Bank 8 mana.",
       [bank(10), rs(draw(1), spend(2), cond=at_least("treasury", 4))],
       "a sharp-eyed treasurer in a black velvet coat counting coins into a ledger",
       level_up=lu("banked", 8, "livia_2"))
B.form("livia_2", "Livia, Keeper of the Vault", 3, 3, 5, [LV],
       "Round Start: If the Treasury holds 4+, draw 1, gain 1 mana and spend 3. Level up: Bank 20 mana.",
       [bank(10), rs(draw(1), op("refill_mana", amount=1), spend(3), cond=at_least("treasury", 4))],
       "the treasurer opening a great vault door, gold light spilling out",
       level_up=lu("banked", 20, "livia_3"))
B.form("livia_3", "Livia, Mistress of the Mint", 3, 5, 7, [LV],
       "Round Start: If the Treasury holds 4+, draw 1, gain 2 mana and spend 4. Your Treasury holds up to 20.",
       [bank(20), rs(draw(1), op("refill_mana", amount=2), spend(4), cond=at_least("treasury", 4))],
       "the treasurer seated on a throne of coin chests in a vaulted mint")
B.unit("tax_collector", "Tax Collector", 2, 2, 3, [LV], "When summoned: Add 1 to the Treasury.",
       [ab("on_summon", add_t(1))], "common", "a thin tax collector with an iron lockbox and a quill")
B.unit("vault_guard", "Vault Guard", 3, 2, 5, [LV, "tough"], "", [], "common",
       "a heavily armoured guard standing before a round vault door")
B.unit("dominion_paymaster", "Dominion Paymaster", 4, 3, 5, [LV],
       "When summoned: If the Treasury holds any, grant all allies +1|+1 and spend up to 3.",
       [ab("on_summon", perm("all_allies", 1, 1), spend(3), cond=at_least("treasury", 1))], "rare",
       "a paymaster handing out coin purses to a line of soldiers")
B.unit("hired_iron", "Hired Iron", 5, 4, 4, [LV],
       "When summoned: Spend up to 5 Treasury to grant me +1|+1 for each one spent.",
       [ab("on_summon", perm("self", {"min": [T, 5]}, {"min": [T, 5]}), spend(5))], "rare",
       "a mercenary in black iron plate tossing a gold coin")
B.spell("audit", "Audit", 2, "fast", "Deal 1 to an enemy. Spend up to 4 Treasury to deal that much more.",
        [dmg("chosen", {"add": [1, {"min": [T, 4]}]}), spend(4)], "common",
        "a treasurer slamming a ledger shut with a bang", target="enemy_unit")
B.spell("savings", "Savings", 1, "burst", "Add 2 to the Treasury. Draw 1.", add_t(2) + [draw(1)], "common",
        "a small iron coin box being locked with a key")
B.spell("payday", "Payday", 4, "slow", "Spend the whole Treasury: grant all allies +1|+1 for each 3 spent and draw 1 for each 4 (up to 3).",
        [perm("all_allies", {"div": [T, 3]}, {"div": [T, 3]}), draw({"min": [{"div": [T, 4]}, 3]}),
         ctr("treasury", {"mul": [T, -1]})], "epic", "coins raining down on cheering soldiers in a courtyard")
B.champion_spell("call_the_debts", "Call the Debts", 3, "slow",
                 "Add 3 to the Treasury. Deal damage equal to the Treasury to an enemy, then spend up to 5.",
                 add_t(3) + [dmg("chosen", {"min": [T, 10]}), spend(5)],
                 "the treasurer pointing her quill as a flood of gold coins slams into an enemy", target="enemy_unit")
B.unit("counting_clerk", "Counting Clerk", 1, 1, 3, [], "Round End: If you have unspent mana, draw 1 (once a round).",
       [re_(draw(1), cond=cmp(N("mana"), ">=", 1), per_round=1)], "common",
       "a clerk with an abacus and ink-stained fingers", support=True)
B.spell("strongbox", "Strongbox", 1, "burst", "Add 2 to the Treasury. Gain 1 spell mana and heal your Nexus 2.",
        add_t(2) + [op("gain_spell_mana", amount=1), heal("own_nexus", 2)], "common",
        "an iron strongbox banded and chained shut", support=True)
B.unit("mint_warden", "Mint Warden", 5, 4, 6, ["tough"], "When summoned: Grant your other allies +0|+1 for each 4 Treasury.",
       [ab("on_summon", perm("other_allies", 0, {"div": [T, 4]}))], "rare",
       "a warden in gold-trimmed armour with a key ring at her belt", support=True)
B.landmark("dominion_bank", "Dominion Bank", 1, "Round Start: Add 1 to the Treasury and heal your Nexus 1.",
           [rs(*add_t(1), heal("own_nexus", 1))], "rare", "a columned stone bank with iron doors", support=True)
ch.deck = {X + "livia": 2, X + "call_the_debts": 2, X + "tax_collector": 2, X + "vault_guard": 2,
           X + "dominion_paymaster": 2, X + "hired_iron": 2, X + "audit": 2, X + "savings": 2,
           X + "counting_clerk": 2, X + "strongbox": 2}
ch.reward_cards = [X + "payday", X + "mint_warden", X + "dominion_bank"]
ch.stars = {
    1: S("Opening Balance", "Game Start: Add 2 to the Treasury and 2 banked mana. Round End: Heal your Nexus 1 if you banked mana.",
         gs(ctr("treasury", 2), ctr("banked", 2)), re_(heal("own_nexus", 1), cond=cmp(N("mana"), ">=", 1))),
    2: S("Petty Cash", "Game Start: Gain 1 mana gem and create a Savings in hand.",
         gs(gem(), create(X + "savings"))),
    3: S("Healthy Reserves", "Game Start: Add 4 to the Treasury and 4 banked mana. Round End: Heal your Nexus 2 if you banked mana.",
         gs(ctr("treasury", 4), ctr("banked", 4)), re_(heal("own_nexus", 2), cond=cmp(N("mana"), ">=", 1))),
    4: S("Compound Interest", "Round Start: Add 1 to the Treasury for each 4 it holds.",
         rs(ctr("treasury", {"div": [T, 4]}), cond=at_least("treasury", 4))),
    5: S("Treasurer's Seal", "Your Soldiers get +0|+2.",
         ab("ally_summoned", perm("event_unit", 0, 2), cond=cond("event_card_subtype", subtype="soldier"))),
    6: S("The Dominion Pays", "Round Start: If the Treasury holds 10, grant all allies +2|+2.",
         rs(perm("all_allies", 2, 2), cond=at_least("treasury", 10))),
}
ch.sig = ("Ledger of the Mint", 1, 2, ["spellshield"])
ch.relic = ("Treasury Key", "Round End: If you banked mana, grant your champions +0|+1.",
            [re_(perm("ally_champions", 0, 1), cond=cmp(N("mana"), ">=", 1))])
ch.mark3 = ("Mark of the Coinwright", "Waste nothing. Count everything.",
            "Round End: If you left 2+ mana unspent, grant your weakest ally +1|+1.",
            [re_(perm("weakest_ally", 1, 1), cond=cmp(N("mana"), ">=", 2))])
ch.mark6 = ("Mark of the Golden Vault", "The vault was built to be emptied, once.",
            "Round Start: Gain 1 mana for each 5 Treasury.",
            [rs(op("refill_mana", amount={"div": [T, 5]}), cond=at_least("treasury", 5))])
ch.item = dict(slug="coin_purse", name="Coin Purse", rarity="rare", slots=["unit"],
               text="When summoned: Add 2 to the Treasury.", look="a fat leather coin purse tied with iron wire",
               arch="engine", abilities=[ab("on_summon", add_t(2))])
ch.level_items = [(X + "tax_collector", "base:item_padded_vest", "Your Tax Collectors start with Padded Vest (+0|+3)"),
                  (X + "savings", "base:item_insight_rune", "Your Savings start with Insight Rune (also draw 1)"),
                  (X + "vault_guard", "base:item_whetstone", "Your Vault Guards start with Whetstone (+2|+0)"),
                  (X + "audit", "base:item_thrift_rune", "Your Audits start with Thrift Rune (cost 1 less)"),
                  (X + "hired_iron", "base:item_giants_pulse", "Your Hired Irons start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Missing Coin", "The Treasury is three coins short. The trail leads to {adventure}.",
             "Livia recovered the three coins and the forty thousand the thief had stolen before them."),
            ("Tax Season", "{adventure} has not paid its levy in nine years. Livia goes to collect.",
             "They paid, with interest. Livia wrote them a very polite receipt."),
            ("The Golden Vault", "The Dominion's great vault in {adventure} must be opened for a war.",
             "Livia opened the vault, paid for the war, and closed the books with one coin to spare.")]
ch.story.insert(2, ('The Forger', 'Someone is minting false coin with the Dominion stamp in {adventure}.', 'Livia found the forger and the false mint. She melted the coins down and paid him for the metal.'))
ch.look = ("a sharp-eyed woman treasurer with her dark hair in a tight bun, in a black velvet coat with iron buttons, holding a ledger and a quill",
           "a candle-lit vault full of iron strongboxes and stacked gold coins")
ch.final_look = "the woman treasurer seated on a throne of open coin chests in a vaulted golden mint"
ch.star_motif = "an iron key crossed with a quill over a coin"
ch.relic_look = "a heavy iron key with a coin set into its bow"

# =====================================================================================================================
# 7. Sergeant Hask Drummond (Iron Dominion): Drill, when 3+ allies attack together, Rally once a round.
# =====================================================================================================================
B.keyword("drill", "Drill", "When 3 or more allies attack together, Rally and add 1 Drill (once a round).",
          [ab("on_attack", [rally(), ctr("drills")], cond=cmp(N("attackers"), ">=", 3), per_round=1)],
          glyph="a drum with crossed drumsticks over three marching boots", look="streaks", ai_value=0.7)
DR = X + "drill"
ch = B.champion("hask", "Sergeant Hask Drummond", "Drill Sergeant", ID, "the Drill Yards",
                "Hask has the loudest voice in the Iron Dominion. His squads attack together, wheel around and attack "
                "again before the enemy has worked out what happened.",
                "aggro", ["swarm", "evasion"], "intermediate", ["assault", "swarm"], "soldier", "banner")
B.form("hask", "Sergeant Hask", 2, 2, 3, [DR],
       "When I attack: Grant other attackers +1|+0 this round. Level up: 3 Drills.",
       [ab("on_attack", temp("attacking_allies", 1, 0))],
       "a red-faced drill sergeant with a huge moustache bellowing orders, a drum on his back",
       level_up=lu("drills", 3, "hask_2"))
B.form("hask_2", "Hask, Master of the Yard", 2, 3, 4, [DR],
       "When I attack: Grant attackers +1|+1 this round. Round Start: Summon a Yard Recruit. Level up: 8 Drills.",
       [ab("on_attack", temp("attacking_allies", 1, 1)), rs(summon(X + "yard_recruit"))],
       "the drill sergeant marching at the head of a column, drum beating",
       level_up=lu("drills", 8, "hask_3"))
B.form("hask_3", "Hask, the Endless March", 2, 5, 6, [DR],
       "When I attack: Grant attackers +2|+1 this round. Round Start: Summon two Yard Recruits.",
       [ab("on_attack", temp("attacking_allies", 2, 1)), rs(summon(X + "yard_recruit", 2))],
       "the drill sergeant as a grizzled legend before an endless marching column")
B.unit("yard_recruit", "Yard Recruit", 1, 1, 1, [DR], "", [], "common", "a nervous recruit marching out of step",
       token=True)
B.unit("drill_cadet", "Drill Cadet", 1, 2, 1, [DR], "", [], "common", "a cadet in a too-big helmet marching in step")
B.unit("double_time_runner", "Double-Time Runner", 2, 2, 2, [DR, "quick_attack"], "", [], "common",
       "a soldier sprinting with a spear, pack bouncing")
B.unit("squad_leader", "Squad Leader", 3, 3, 3, [DR], "When summoned: Summon a Yard Recruit.",
       [ab("on_summon", summon(X + "yard_recruit"))], "common", "a corporal waving her squad forward with a short sword")
B.unit("shock_trooper", "Shock Trooper", 4, 4, 3, [DR, "overwhelm"], "When I attack: Grant me +1|+0 this round for each other attacker.",
       [ab("on_attack", temp("self", {"sub": [N("attackers"), 1]}, 0))], "rare",
       "a heavy trooper leading a charge with a battering shield")
B.spell("fall_in", "Fall In!", 2, "burst", "Summon two Yard Recruits.", [summon(X + "yard_recruit", 2)], "common",
        "recruits running to form a line at a sergeant's shout")
B.spell("again_again", "Again! Again!", 3, "slow", "Rally. Grant all allies +1|+0 this round.",
        [rally(), temp("all_allies", 1, 0)], "rare", "a sergeant roaring as his squad wheels round for another charge")
B.spell("forced_march", "Forced March", 3, "slow", "Grant all allies +1|+1. Draw 1.",
        [perm("all_allies", 1, 1), draw(1)], "epic", "a dusty column marching through the night under a big moon")
B.champion_spell("sergeants_bellow", "Sergeant's Bellow", 3, "fast",
                 "Summon a Yard Recruit. Grant all allies +1|+0 and Drill this round.",
                 [summon(X + "yard_recruit"), temp("all_allies", 1, 0), grant("all_allies", DR, "round")],
                 "the drill sergeant bellowing so loudly that the banners shake")
B.unit("yard_drummer", "Yard Drummer", 2, 2, 3, [], "When 3 or more allies attack, grant them +1|+0 this round.",
       [ab("ally_attacks", temp("event_unit", 1, 0), cond=cmp(N("attackers"), ">=", 3))], "common",
       "a young drummer keeping time for a marching squad", support=True)
B.spell("at_the_double", "At the Double", 1, "burst", "Grant an ally Quick Attack and +1|+0 this round.",
        [grant("chosen", "quick_attack", "round"), temp("chosen", 1, 0)], "common",
        "boots kicking up dust at a run", target="ally_unit", support=True)
B.unit("veteran_sergeant", "Veteran Sergeant", 4, 4, 4, [], "When summoned: Summon two Yard Recruits.",
       [ab("on_summon", summon(X + "yard_recruit", 2))], "rare", "an old sergeant with a scarred face and a whistle",
       support=True)
B.landmark("drill_yard", "Drill Yard", 2, "Round Start: Grant your weakest ally +1|+1.",
           [rs(perm("weakest_ally", 1, 1))], "rare", "a dusty square drill yard with straw targets and a flagpole",
           support=True)
ch.deck = {X + "hask": 2, X + "sergeants_bellow": 2, X + "drill_cadet": 2, X + "double_time_runner": 2,
           X + "squad_leader": 2, X + "shock_trooper": 2, X + "fall_in": 2, X + "again_again": 2,
           X + "yard_drummer": 2, X + "at_the_double": 2}
ch.reward_cards = [X + "forced_march", X + "veteran_sergeant", X + "drill_yard"]
ch.stars = {
    1: S("Morning Drill", "Game Start: Add 1 Drill. When you summon a Yard Recruit, grant it +1|+0.",
         gs(ctr("drills")), ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_card_is", card=X + "yard_recruit"))),
    2: S("Kit Inspection", "Game Start: Gain 1 mana gem and create a Fall In! in hand.",
         gs(gem(), create(X + "fall_in"))),
    3: S("Square Bashing", "Game Start: Add 1 Drill. When you summon a Yard Recruit, grant it +1|+1.",
         gs(ctr("drills")), ab("ally_summoned", perm("event_unit", 1, 1), cond=cond("event_card_is", card=X + "yard_recruit"))),
    4: S("By the Pair", "Drill needs only 2 attackers: when 2 allies attack together, Rally (once a round).",
         ab("ally_attacks", rally(), ctr("drills"), cond=cmp(N("attackers"), "==", 2), per_round=1)),
    5: S("Sergeant's Stripes", "Your Soldiers get +1|+0 and Drill.",
         ab("ally_summoned", perm("event_unit", 1, 0), grant("event_unit", DR), cond=cond("event_card_subtype", subtype="soldier"))),
    6: S("Never Stop Marching", "Your allies have Drill. When an ally attacks, grant it +1|+1.",
         ab("ally_summoned", grant("event_unit", DR)), ab("ally_attacks", perm("event_unit", 1, 1))),
}
ch.sig = ("Sergeant's Whistle", 1, 1, ["quick_attack"])
ch.relic = ("Drill Book", "When 3 or more allies attack together, grant your champions +1|+1.",
            [ab("ally_attacks", perm("ally_champions", 1, 1), cond=[cmp(N("attackers"), ">=", 3), cond("event_unit_is_champion")])])
ch.mark3 = ("Mark of the Drill Yard", "Left, right, left, right, and again.",
            "When 3 or more allies attack together, grant each +1|+0 this round.",
            [ab("ally_attacks", temp("event_unit", 1, 0), cond=cmp(N("attackers"), ">=", 3))])
ch.mark6 = ("Mark of the Endless March", "The march ends when the sergeant says it ends.",
            "Round Start: Summon a Yard Recruit. Grant your Drill allies +1|+1.",
            [rs(summon(X + "yard_recruit"), op("buff", target="all_allies", power=1, health=1, duration="permanent",
                                                with_keyword=DR))])
ch.item = dict(slug="marching_boots", name="Marching Boots", rarity="rare", slots=["unit"],
               text="When I attack: If 3 or more allies attack, grant me +2|+0 this round.",
               look="a pair of hobnailed marching boots, polished", arch="assault",
               abilities=[ab("on_attack", temp("self", 2, 0), cond=cmp(N("attackers"), ">=", 3))])
ch.level_items = [(X + "drill_cadet", "base:item_padded_vest", "Your Drill Cadets start with Padded Vest (+0|+3)"),
                  (X + "fall_in", "base:item_thrift_rune", "Your Fall In!s start with Thrift Rune (cost 1 less)"),
                  (X + "double_time_runner", "base:item_whetstone", "Your Double-Time Runners start with Whetstone (+2|+0)"),
                  (X + "again_again", "base:item_thrift_rune", "Your Again! Again!s start with Thrift Rune (cost 1 less)"),
                  (X + "shock_trooper", "base:item_giants_pulse", "Your Shock Troopers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("New Recruits", "A fresh batch of recruits arrives, and the nearest enemy is in {adventure}.",
             "The recruits came home as soldiers. Hask says they are still a disgrace, which means he is proud."),
            ("The Long March", "Hask must march his squads across {adventure} in three days.",
             "They did it in two and a half. Hask made them march the last half day again, for practice."),
            ("Inspection", "The Iron Dominion's generals will inspect Hask's yard in {adventure}.",
             "The generals were so impressed they asked Hask to drill them. He did. They have not recovered.")]
ch.story.insert(2, ('The Lazy Squad', 'A squad in {adventure} has not drilled in a month. Hask has heard.', 'The squad drilled for a week without stopping. Now they are the fastest in the Dominion, and the most tired.'))
ch.look = ("a red-faced drill sergeant with an enormous moustache, iron helmet and a drum on his back, mouth open in a bellow",
           "a dusty drill yard with marching squads and a flagpole under a hot sky")
ch.final_look = "the grizzled drill sergeant before an endless marching column stretching over the hills"
ch.star_motif = "a drum with crossed drumsticks"
ch.relic_look = "a battered leather drill book with a drumstick bookmark"

# =====================================================================================================================
# 8. Warlord Ulfra Gorehelm (Iron Dominion): Mighty, allies with 5+ Power count; Mighty cards scale with them.
# =====================================================================================================================
B.keyword("mighty", "Mighty", "Round End: If I have 5 or more Power, add 1 Might.",
          [re_(ctr("might"), cond=cmp({"stat": "power", "of": "self"}, ">=", 5))],
          glyph="a flexing iron gauntlet over the number five", look="heat", ai_value=0.5)
MI = X + "mighty"
STRONG = N("strong_allies")
ch = B.champion("ulfra", "Warlord Ulfra Gorehelm", "Gorehelm", ID, "the Iron Marches",
                "Ulfra leads only the strongest. In her warband every soldier is a giant, and every giant makes the next "
                "one bigger. She says strength is the only argument that never needs repeating.",
                "midrange", ["growth", "swarm"], "intermediate", ["empower", "giants"], "soldier", "anvil")
B.form("ulfra", "Warlord Ulfra", 4, 4, 5, [MI],
       "Round Start: Grant your weakest ally +1|+0 for each ally with 5+ Power. Level up: 6 Might.",
       [rs(perm("weakest_ally", STRONG, 0), cond=cmp(STRONG, ">=", 1))],
       "a huge warlord in a horned iron helm resting a great axe on her shoulder",
       level_up=lu("might", 6, "ulfra_2"))
B.form("ulfra_2", "Ulfra, Breaker of Hosts", 4, 5, 6, [MI],
       "Round Start: Grant your weakest ally +1|+1 for each ally with 5+ Power. Level up: 16 Might.",
       [rs(perm("weakest_ally", STRONG, STRONG), cond=cmp(STRONG, ">=", 1))],
       "the warlord stepping over a fallen siege tower, axe raised",
       level_up=lu("might", 16, "ulfra_3"))
B.form("ulfra_3", "Ulfra, the Iron Mountain", 4, 8, 8, [MI],
       "Round Start: Grant all allies +1|+0 for each ally with 5+ Power, up to +3.",
       [rs(perm("all_allies", {"min": [STRONG, 3]}, 0), cond=cmp(STRONG, ">=", 1))],
       "the warlord as a giant in black iron standing on a mountain of broken weapons")
B.unit("iron_whelp", "Iron Whelp", 1, 2, 2, [MI], "When summoned: If you have an ally with 5+ Power, grant me +2|+1.",
       [ab("on_summon", perm("self", 2, 1), cond=cmp(STRONG, ">=", 1))], "common", "a scrappy young warrior lifting a heavy anvil")
B.unit("gorehelm_bruiser", "Gorehelm Bruiser", 3, 4, 3, [MI], "When summoned: Grant me +1|+1 for each ally with 5+ Power.",
       [ab("on_summon", perm("self", STRONG, STRONG))], "common", "a broad warrior in a dented horned helm cracking her knuckles")
B.unit("strength_trainer", "Strength Trainer", 2, 2, 3, [MI], "When summoned: Grant an ally +2|+0.",
       [ab("on_summon", perm("strongest_other_ally", 2, 0))], "common",
       "a muscled trainer lifting a stone ball over her head")
B.unit("iron_giant", "Iron Giant", 6, 6, 7, [MI, "overwhelm"], "", [], "rare", "a giant in black iron armour carrying a tree trunk club")
B.unit("warband_champion", "Warband Champion", 5, 5, 5, [MI], "When summoned: If you have 3+ allies with 5+ Power, Rally.",
       [ab("on_summon", rally(), cond=cmp(STRONG, ">=", 3))], "rare", "a champion of the warband holding up a broken enemy banner")
B.spell("test_of_strength", "Test of Strength", 2, "burst", "Grant an ally +3|+0. If it then has 5+ Power, also +0|+2.",
        [perm("chosen", 3, 0), when(perm("chosen", 0, 2), cmp({"stat": "power", "of": "chosen"}, ">=", 5))], "common",
        "two warriors arm-wrestling on an anvil", target="ally_unit")
B.spell("might_makes_right", "Might Makes Right", 4, "slow", "Grant all allies +1|+1. Draw 1 for each ally with 5+ Power, up to 3.",
        [perm("all_allies", 1, 1), draw({"min": [STRONG, 3]})], "epic", "a warband roaring with weapons raised over a captured fort")
B.spell("crushing_blow", "Crushing Blow", 2, "fast", "Your strongest ally strikes an enemy.",
        [dmg("chosen", {"stat": "power", "of": "strongest_ally"})], "rare",
        "an enormous axe swing knocking a knight off his feet", target="enemy_unit")
B.champion_spell("gorehelm_roar", "Gorehelm Roar", 4, "slow", "Grant all allies +2|+1.",
                 [perm("all_allies", 2, 1)],
                 "the warlord roaring from a hilltop as her giants roar back")
B.unit("marches_ogre", "Marches Ogre", 5, 6, 5, [MI], "", [], "common",
       "a grey-skinned ogre in iron scraps holding a huge hammer", support=True)
B.spell("iron_feast", "Iron Feast", 1, "burst", "Grant an ally +2|+2 this round. If it has 5+ Power, draw 1.",
        [temp("chosen", 2, 2), when(draw(1), cmp({"stat": "power", "of": "chosen"}, ">=", 5))], "common",
        "a huge leg of roast meat on a war-camp table", target="ally_unit", support=True)
B.unit("warband_smith", "Warband Smith", 3, 3, 4, [], "When summoned: Grant your strongest ally +2|+2.",
       [ab("on_summon", perm("strongest_ally", 2, 2))], "rare", "a smith hammering an oversized axe head", support=True)
B.landmark("proving_grounds", "Proving Grounds", 3, "Round Start: Grant your weakest ally +2|+0.",
           [rs(perm("weakest_ally", 2, 0))], "rare", "a ring of standing stones used for feats of strength", support=True)
ch.deck = {X + "ulfra": 2, X + "gorehelm_roar": 2, X + "iron_whelp": 2, X + "gorehelm_bruiser": 2,
           X + "strength_trainer": 2, X + "iron_giant": 2, X + "warband_champion": 2, X + "test_of_strength": 2,
           X + "marches_ogre": 2, X + "iron_feast": 2}
ch.reward_cards = [X + "might_makes_right", X + "crushing_blow", X + "warband_smith"]
ch.stars = {
    1: S("Heavy Lifting", "Game Start: Add 2 Might. Round Start: Grant your strongest ally +1|+0.",
         gs(ctr("might", 2)), rs(perm("strongest_ally", 1, 0))),
    2: S("Raw Iron", "Game Start: Gain 1 mana gem and create a Test of Strength in hand.",
         gs(gem(), create(X + "test_of_strength"))),
    3: S("Iron Training", "Game Start: Add 4 Might. Round Start: Grant your strongest ally +1|+1.",
         gs(ctr("might", 4)), rs(perm("strongest_ally", 1, 1))),
    4: S("Might of the Many", "Round End: Add 1 Might for each ally with 5+ Power, Mighty or not.",
         re_(ctr("might", STRONG), cond=cmp(STRONG, ">=", 1))),
    5: S("Gorehelm's Crest", "Your Soldiers get +2|+0.",
         ab("ally_summoned", perm("event_unit", 2, 0), cond=cond("event_card_subtype", subtype="soldier"))),
    6: S("Iron Mountain", "Round Start: If you have 3+ allies with 5+ Power, grant all allies +2|+2.",
         rs(perm("all_allies", 2, 2), cond=cmp(STRONG, ">=", 3))),
}
ch.sig = ("Gorehelm", 2, 2, ["overwhelm"])
ch.relic = ("Giant's Bracer", "Round Start: Grant your champions +1|+0 for each ally with 5+ Power.",
            [rs(perm("ally_champions", STRONG, 0), cond=cmp(STRONG, ">=", 1))])
ch.mark3 = ("Mark of the Gorehelm", "Only the strong march with Ulfra.",
            "When you summon an ally with 5 or more Power, grant it +1|+1.",
            [ab("ally_summoned", perm("event_unit", 1, 1), cond=cmp({"stat": "power", "of": "event_unit"}, ">=", 5))])
ch.mark6 = ("Mark of the Iron Mountain", "A mountain does not move. It waits for you to break on it.",
            "Round Start: If you have an ally with 5+ Power, grant all allies +1|+1.",
            [rs(perm("all_allies", 1, 1), cond=cmp(STRONG, ">=", 1))])
ch.item = dict(slug="iron_bracer", name="Iron Bracer", rarity="rare", slots=["unit"],
               text="+1|+0. When summoned: Add 1 Might. If I have 5+ Power, grant me +0|+2.", look="a thick riveted iron arm bracer",
               arch="empower", power=1,
               abilities=[ab("on_summon", ctr("might")),
                          ab("on_summon", perm("self", 0, 2), cond=cmp({"stat": "power", "of": "self"}, ">=", 5))])
ch.level_items = [(X + "iron_whelp", "base:item_whetstone", "Your Iron Whelps start with Whetstone (+2|+0)"),
                  (X + "test_of_strength", "base:item_thrift_rune", "Your Tests of Strength start with Thrift Rune (cost 1 less)"),
                  (X + "strength_trainer", "base:item_padded_vest", "Your Strength Trainers start with Padded Vest (+0|+3)"),
                  (X + "marches_ogre", "base:item_lean_build", "Your Marches Ogres start with Lean Build (cost 1 less)"),
                  (X + "iron_giant", "base:item_giants_pulse", "Your Iron Giants start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("The Weakest Link", "Ulfra hears her warband has a weak spot. The test is in {adventure}.",
             "There was no weak spot by the end. There were only bigger soldiers."),
            ("Giants' Muster", "Every giant of the Iron Marches is called to {adventure}.",
             "Ulfra arm-wrestled every one of them. She lost to none and won their loyalty."),
            ("The Iron Mountain", "An army has come to {adventure} to end the warband for good.",
             "The army broke on Ulfra's line like water on a mountain. Its general asked to join.")]
ch.story.insert(2, ('The Bigger Giant', 'A giant in {adventure} claims to be the strongest in the Marches.', 'The giant was strong. Ulfra was stronger. The giant now carries her banner.'))
ch.look = ("a huge broad-shouldered warlord in a horned iron helm and black plate with a great axe on her shoulder",
           "an iron-grey mountain pass full of marching giants and smoking forges")
ch.final_look = "the warlord as a giant in black iron standing on a mountain of broken weapons"
ch.star_motif = "a horned iron helm over a great axe"
ch.relic_look = "a giant iron bracer studded with rivets, big enough for a giant"

# =====================================================================================================================
# General reward cards (reward_pool: every adventure's card pool), two per champion, in each champion's theme.
# =====================================================================================================================
B.use("ruska")
B.unit("shoreline_raider", "Shoreline Raider", 2, 3, 2, [BR], "When summoned: Bloodrush grants me +1|+1.",
       [ab("on_summon", perm("self", 1, 1), cond=BLOOD)], "common", "a raider wading ashore with a round shield",
       general=True)
B.spell("hit_and_run", "Hit and Run", 2, "fast", "Grant an ally +2|+0 and Elusive this round.",
        [temp("chosen", 2, 0), grant("chosen", "elusive", "round")], "common",
        "a raider vaulting over a palisade with a stolen chest", target="ally_unit", general=True)
B.use("vexa")
B.unit("arena_challenger", "Arena Challenger", 3, 3, 3, ["challenger"], "When I kill an enemy: Grant me +1|+1.",
       [ab("on_kill", perm("self", 1, 1))], "common", "a gladiator saluting the stands with a short sword",
       general=True)
B.spell("trial_by_combat", "Trial by Combat", 3, "fast",
        "An ally deals damage equal to its Power to an enemy, then the enemy deals its Power back.",
        [dmg("chosen2", {"stat": "power", "of": "chosen"}), dmg("chosen", {"stat": "power", "of": "chosen2"})], "rare",
        "two fighters clashing blades in the centre of a sand arena", targets=["ally_unit", "enemy_unit"], general=True)
B.use("hrodna")
B.unit("hill_smasher", "Hill Smasher", 4, 5, 4, ["rampage"], "", [], "common",
       "a hulking hill warrior raising a spiked club", general=True)
B.spell("brute_force", "Brute Force", 1, "burst", "Grant an ally +2|+0 and Rampage this round.",
        [temp("chosen", 2, 0), grant("chosen", "rampage", "round")], "common",
        "a fist smashing through a wooden shield", target="ally_unit", general=True)
B.use("ottavia")
B.unit("legion_shieldbearer", "Legion Shieldbearer", 2, 1, 4, [FL], "", [], "common",
       "a legionary crouched behind a big red square shield", general=True)
B.spell("shield_wall", "Shield Wall", 2, "fast", "Grant an ally and the allies beside it +0|+3 this round.",
        [temp("chosen", 0, 3), temp("chosen_neighbours", 0, 3)], "common",
        "a row of square shields overlapping like scales", target="ally_unit", general=True)
B.use("aldric")
B.unit("dominion_conscript", "Dominion Conscript", 1, 1, 2, [AL], "When summoned: Allegiance grants me +2|+1.",
       [ab("on_summon", perm("self", 2, 1), cond=LOYAL3)], "common", "a nervous conscript in an iron cap",
       general=True)
B.unit("iron_standard", "Iron Standard Guard", 3, 3, 4, [], "When you play an Iron Dominion card, grant me +1|+0.",
       [ab("card_played", perm("self", 1, 0), cond=cond("event_card_region", region=ID))], "rare",
       "a guard holding a tall iron standard topped with a fist", general=True)
B.use("livia")
B.unit("dominion_tithe_taker", "Tithe Taker", 3, 3, 3, [LV], "When summoned: Add 2 to the Treasury.",
       [ab("on_summon", add_t(2))], "common", "a hooded tithe taker shaking a collection box", general=True)
B.spell("cash_in", "Cash In", 2, "slow", "Spend up to 6 Treasury. Draw 1 for each 3 spent, and heal your Nexus that much.",
        [draw({"div": [{"min": [T, 6]}, 3]}), heal("own_nexus", {"min": [T, 6]}), spend(6)], "rare",
        "a pile of iron coins swept off a counting table into a sack", general=True)
B.use("hask")
B.unit("column_runner", "Column Runner", 2, 2, 2, [DR], "When summoned: Summon a Yard Recruit.",
       [ab("on_summon", summon(X + "yard_recruit"))], "common", "a soldier running beside a marching column",
       general=True)
B.spell("charge_again", "Charge Again", 4, "slow", "Rally. Grant all allies +1|+1 this round.",
        [rally(), temp("all_allies", 1, 1)], "rare", "a column of soldiers wheeling round with spears levelled",
        general=True)
B.use("ulfra")
B.unit("marches_giant", "Marches Giant", 7, 8, 8, [MI, "overwhelm"], "", [], "rare",
       "an iron-clad giant wading through a river", general=True)
B.spell("feat_of_strength", "Feat of Strength", 2, "burst", "Grant an ally +3|+3 this round. If it has 5+ Power, draw 1.",
        [temp("chosen", 3, 3), when(draw(1), cmp({"stat": "power", "of": "chosen"}, ">=", 5))], "common",
        "a warrior lifting a boulder over her head", target="ally_unit", general=True)

# =====================================================================================================================
# Support cards 5-8 (Thomas 2026-12-07: eight per champion; the starting deck uses two of them).
# =====================================================================================================================
B.use("ruska")
B.unit("surf_skirmisher", "Surf Skirmisher", 1, 1, 2, ["scout"], "When I strike the enemy Nexus: Grant me +1|+1.",
       [ab("on_nexus_strike", perm("self", 1, 1))], "common", "a barefoot raider splashing through the surf with a spear",
       support=True)
B.spell("war_paint", "War Paint", 2, "burst", "Grant an ally Quick Attack. Bloodrush: Also +2|+2.",
        [grant("chosen", "quick_attack"), when(perm("chosen", 2, 2), BLOOD)], "common",
        "fingers smearing red paint across a raider's face", target="ally_unit", support=True)
B.unit("red_mane_huscarl", "Red Mane Huscarl", 4, 4, 4, [BR, "tough"], "When I attack: Bloodrush grants me +2|+2 this round.",
       [ab("on_attack", temp("self", 2, 2), cond=BLOOD)], "rare", "a heavily armoured raider bodyguard with a round shield",
       support=True)
B.spell("sack_the_town", "Sack the Town", 5, "slow", "Rally. Grant all allies +2|+0 this round. Bloodrush: Draw 2.",
        [rally(), temp("all_allies", 2, 0), when(draw(2), BLOOD)], "epic",
        "raiders pouring through the gate of a burning town", support=True)
B.use("vexa")
B.unit("trident_veteran", "Trident Veteran", 3, 3, 4, ["challenger", SP], "", [], "common",
       "a grizzled gladiator with a trident and a net over one shoulder", support=True)
B.spell("the_crowd_roars", "The Crowd Roars", 1, "burst", "Add 2 Crowd. Grant an ally +2|+2 this round.",
        [ctr("crowd", 2), temp("chosen", 2, 2)], "common", "a wall of cheering faces in the arena stands",
        target="ally_unit", support=True)
B.unit("lion_tamer", "Lion Tamer", 4, 3, 3, ["challenger"], "When summoned: Summon an Arena Lion.",
       [ab("on_summon", summon(X + "arena_lion"))], "rare", "a tamer cracking a whip at a huge maned lion",
       support=True)
B.unit("arena_lion", "Arena Lion", 2, 3, 2, [SP], "", [], "common", "a scarred arena lion roaring on the sand",
       token=True)
B.spell("grand_melee", "Grand Melee", 5, "slow", "Grant all allies Challenger and +1|+1. Add 1 Crowd for each ally.",
        [grant("all_allies", "challenger"), perm("all_allies", 1, 1), ctr("crowd", N("allies"))], "epic",
        "a chaotic arena battle with a dozen gladiators at once", support=True)
B.use("hrodna")
B.unit("boar_rider", "Boar Rider", 3, 4, 2, ["rampage", "quick_attack"], "", [], "common",
       "a warrior on a charging war boar with a lance", support=True)
B.spell("trample_through", "Trample Through", 3, "fast", "Grant an ally +2|+2, Rampage and Overwhelm this round.",
        [temp("chosen", 2, 2), grant("chosen", "rampage", "round"), grant("chosen", "overwhelm", "round")], "rare",
        "a giant boot crushing a broken shield into the mud", target="ally_unit", support=True)
B.unit("skull_collector", "Skull Collector", 2, 2, 3, [], "When an ally with Rampage kills an enemy, grant me +1|+1.",
       [ab("ally_kills", perm("self", 1, 1), cond=cond("event_unit_has_keyword", keyword="rampage"))], "common",
       "a hunched warrior with a necklace of small skulls", support=True)
B.unit("bonepit_titan", "Bonepit Titan", 8, 9, 8, ["rampage", "overwhelm"], "When summoned: Grant your other allies +2|+0.",
       [ab("on_summon", perm("other_allies", 2, 0))], "epic", "a hill giant swinging an uprooted standing stone",
       support=True)
B.use("ottavia")
B.unit("line_sergeant", "Line Sergeant", 3, 3, 3, [FL], "When summoned: Grant the allies beside me Tough.",
       [ab("on_summon", grant("neighbours", "tough"))], "common", "a sergeant shoving soldiers into line", support=True)
B.spell("wheel_the_line", "Wheel the Line", 1, "burst", "Grant the leftmost and rightmost allies +2|+0 this round.",
        [temp("leftmost_ally", 2, 0), temp("rightmost_ally", 2, 0)], "common",
        "a battle line pivoting on its centre like a door", support=True)
B.unit("eagle_tribune", "Eagle Tribune", 5, 4, 6, [FL], "Round Start: Grant the centre ally +1|+1.",
       [rs(perm("centre_ally", 1, 1))], "rare", "a plumed tribune on a white horse beneath an eagle standard",
       support=True)
B.spell("unbreakable", "Unbreakable", 4, "slow", "Grant all allies +1|+2.",
        [perm("all_allies", 1, 2)], "epic", "a shield wall holding firm against a charging host", support=True)
B.use("aldric")
B.unit("citadel_crossbow", "Citadel Crossbow", 2, 2, 2, [AL], "When summoned: Allegiance deals 2 to an enemy.",
       [ab("on_summon", dmg("random_enemy", 2), cond=[LOYAL3, HAS_ENEMY])], "common",
       "a crossbowman on an iron rampart taking aim", support=True)
B.spell("oath_of_iron", "Oath of Iron", 2, "burst", "Grant all allies +1|+1 this round. Allegiance: Also draw 1.",
        [temp("all_allies", 1, 1), when(draw(1), LOYAL3)], "common", "soldiers raising their fists in an oath", support=True)
B.unit("banner_knight", "Banner Knight", 4, 4, 4, [AL], "When summoned: Grant your other allies +1|+0.",
       [ab("on_summon", perm("other_allies", 1, 0))], "rare", "a mounted knight carrying an iron-grey banner",
       support=True)
B.unit("dominion_marshal", "Dominion High Marshal", 6, 6, 6, [AL], "When summoned: Allegiance grants all allies +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1), cond=LOYAL3)], "epic",
       "an old high marshal in black iron on a war horse", support=True)
B.use("livia")
B.unit("ledger_clerk", "Ledger Clerk", 1, 1, 2, [LV], "When summoned: Add 1 to the Treasury.",
       [ab("on_summon", add_t(1))], "common", "a young clerk carrying a ledger taller than she is", support=True)
B.spell("dividend", "Dividend", 2, "slow", "Grant all allies +0|+1 for each 3 Treasury.",
        [perm("all_allies", 0, {"div": [T, 3]})], "common", "coins split into neat piles on a counting table",
        support=True)
B.unit("bailiff_of_coin", "Bailiff of Coin", 4, 4, 4, [LV], "When summoned: Spend up to 4 Treasury to deal that much to an enemy.",
       [ab("on_summon", dmg("strongest_enemy", {"min": [T, 4]}), spend(4), cond=HAS_ENEMY)], "rare",
       "a hulking debt collector cracking his knuckles", support=True)
B.landmark("royal_mint", "Royal Mint", 4, "When played: Add 3 to the Treasury. Round Start: Draw 1 if the Treasury holds 6+.",
           [ab("on_play", add_t(3)), rs(draw(1), cond=at_least("treasury", 6))], "epic",
           "a stone mint with chimneys and coin presses glowing inside", support=True)
B.use("hask")
B.unit("recruit_sergeant", "Recruiting Sergeant", 2, 2, 2, [DR], "When summoned: Summon a Yard Recruit.",
       [ab("on_summon", summon(X + "yard_recruit"))], "common", "a sergeant handing a spear to a farm boy",
       support=True)
B.spell("drill_till_dawn", "Drill Till Dawn", 2, "slow", "Grant your Drill allies +1|+1.",
        [with_kw(perm("all_allies", 1, 1), DR)], "common", "recruits marching on a drill yard at dawn", support=True)
B.unit("flag_runner", "Flag Runner", 3, 3, 2, [DR, "quick_attack"], "When I attack: Grant other attackers +1|+0 this round.",
       [ab("on_attack", temp("attacking_allies", 1, 0))], "rare", "a soldier sprinting ahead with a squad flag",
       support=True)
B.spell("full_muster", "Full Muster", 6, "slow", "Summon four Yard Recruits. Grant all allies +1|+0.",
        [summon(X + "yard_recruit", 4), perm("all_allies", 1, 0)], "epic", "a whole regiment forming up on a parade ground",
        support=True)
B.use("ulfra")
B.unit("iron_cub", "Iron Cub", 1, 1, 1, [MI], "When summoned: Grant me +1|+1 for each ally with 5+ Power.",
       [ab("on_summon", perm("self", STRONG, STRONG))], "common", "a young warrior in a too-big horned helm",
       support=True)
B.spell("raw_strength", "Raw Strength", 3, "slow", "Grant an ally +4|+2.", [perm("chosen", 4, 2)], "common",
        "a warrior bending an iron bar with bare hands", target="ally_unit", support=True)
B.unit("gorehelm_champion", "Gorehelm Champion", 5, 5, 6, [MI], "Round Start: If I have 5+ Power, grant your weakest ally +1|+1.",
       [rs(perm("weakest_ally", 1, 1), cond=cmp({"stat": "power", "of": "self"}, ">=", 5))], "rare",
       "a champion of the warband with a horned helm and a huge axe", support=True)
B.spell("giants_banquet", "Giants' Banquet", 5, "slow", "Grant all allies +2|+2. Draw 1 for each ally with 5+ Power, up to 2.",
        [perm("all_allies", 2, 2), draw({"min": [STRONG, 2]})], "epic", "giants feasting at a long table in a mountain hall",
        support=True)
