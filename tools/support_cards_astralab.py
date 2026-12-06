"""Champion support cards for the 18 champions of Thomas's three Astralab packs (gameplay overhaul Phase 2): four
new cards each, built on that champion's own keyword (Despair, Strings, Spite, Hexcraft, Execute, Anoint, Aegis, Vow,
Radiance, Valor, Gestate, Petrify, Doom, Invert, Endure, Awakening). Original designs; they live in the game only
(no .astrapack export, Thomas 2026-12-06).

    python tools/support_cards_astralab.py     writes content/packs/astra_*/cards/support_overhaul1.json

Each card prints "support_of": <champion id> (AdventureRun._pool: only that champion's runs). Picture subjects go
to tools/art/themed_looks/astra_*.json (low quality art). These are fragment files, so tools/import_astralab.gd and
tools/balance_astralab.py leave them alone. The JSON is the source of truth after tuning.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon, temp,
                            when, wording_problems)

OTHER = cond("event_is_other")
ENEMY = cmp({"count": "enemies"}, ">=", 1)


def ctr(name, n=1):
    return op("add_counter", counter=name, amount=n)


def enemy_discards(n=1):
    return op("discard", amount=n, side="enemy", pick="random")


def awaken(n):
    return op("reduce_cost", card="astra_rev:rev_eternus", cards="hand", deck=True, amount=n)


# ================================================================================================ Reign of Torment
T = Batch("astra_torment", "support_overhaul1", general=False)
TK = "astra_torment:"
REGION_T = "Reign of Torment"

T.at(REGION_T, TK + "champ_torment_king", "maw")
T.unit("dread_tithe_taker", "Dread Tithe-Taker", 2, 2, 3, [],
       "When summoned: Your opponent draws 1. Grant me +1|+1.",
       [ab("on_summon", [op("draw", amount=1, side="enemy"), perm("self", 1, 1)])], "common", ["tormentor"],
       "a hooded collector pressing a cursed card into a trembling hand")
T.spell("unwanted_visions", "Unwanted Visions", 2, "fast", "Your opponent draws 2. Deal 1 to the enemy Nexus.",
        [op("draw", amount=2, side="enemy"), dmg("enemy_nexus", 1)], "common",
        "red visions swirling around a sleeping king's head")
T.unit("throne_warden", "Throne Warden", 4, 4, 5, ["tough"],
       "When your opponent plays a card, grant me +1|+0.",
       [ab("enemy_plays", [perm("self", 1, 0)])], "rare", ["tormentor"],
       "an armoured giant standing guard before a throne of black iron")
T.spell("reign_of_agony", "Reign of Agony", 4, "slow", "Your opponent draws 2. Deal 2 to all enemies.",
        [op("draw", amount=2, side="enemy"), dmg("all_enemies", 2)], "rare",
        "a dark king raising a red sceptre as lightning crackles over his court")

T.at(REGION_T, TK + "champ_sorrowyn", "maw")
T.unit("grief_maid", "Grief Maid", 2, 2, 3, [TK + "despair"], "", [], "common", ["tormentor"],
       "a pale maid in a black veil holding a lace handkerchief")
T.spell("hollow_hands", "Hollow Hands", 2, "fast", "Your opponent discards 1 at random. Draw 1.",
        [enemy_discards(1), draw(1)], "common", "two empty hands reaching from mist toward falling cards")
T.unit("lament_widow", "Lament Widow", 4, 3, 5, [TK + "despair"],
       "When your opponent discards a card, deal 1 to the enemy Nexus.",
       [ab("enemy_discards", [dmg("enemy_nexus", 1)])], "rare", ["tormentor"],
       "a weeping widow in a candlelit hall of mirrors")
T.spell("drowning_grief", "Drowning Grief", 4, "slow", "Your opponent discards 2 at random. Draw 1.",
        [enemy_discards(2), draw(1)], "rare", "a flood of silver tears sweeping cards from a table")

T.at(REGION_T, TK + "champ_casimir", "maw")
T.unit("string_puller", "String Puller", 3, 2, 3, [TK + "strings"], "", [], "common", ["tormentor"],
       "a masked puppeteer pulling glowing red strings")
T.spell("little_dance", "Little Dance", 2, "fast", "Give an enemy -2|-0 this round. Draw 1.",
        [temp("chosen", -2, 0), draw(1)], "common",
        "a soldier jerked about by glowing red strings like a marionette", target="enemy_unit")
T.unit("theatre_owner", "Theatre Owner", 4, 4, 5, [],
       "When summoned: Grant your other allies +1|+0.",
       [ab("on_summon", [perm("other_allies", 1, 0)])], "rare", ["tormentor"],
       "a grinning theatre owner in a red velvet coat before a dark stage")
T.spell("grand_performance", "Grand Performance", 3, "slow",
        "Take the strongest enemy follower until Round End. Grant it +1|+1.",
        [perm("strongest_enemy_follower", 1, 1), op("steal_unit", target="strongest_enemy_follower", until="round_end")],
        "rare", "a puppet army bowing on a stage under a single red spotlight")

T.at(REGION_T, TK + "champ_ysgarde", "maw")
T.unit("grudge_squire", "Grudge Squire", 2, 2, 4, [TK + "spite"], "", [], "common", ["tormentor", "knight"],
       "a sullen squire in thorned armour gripping a notched sword")
T.spell("bitter_oath", "Bitter Oath", 1, "burst", "Deal 1 to your Nexus and 2 to the enemy Nexus. Draw 1.",
        [dmg("own_nexus", 1), dmg("enemy_nexus", 2), draw(1)], "common",
        "a knight swearing an oath on a cracked crown")
T.unit("vengeance_knight", "Vengeance Knight", 4, 4, 5, [TK + "spite", "tough"],
       "When your Nexus takes damage, grant me +1|+0.",
       [ab("nexus_damaged", [perm("self", 1, 0)])], "rare", ["tormentor", "knight"],
       "a dark knight with a burning thorned crown")
T.spell("open_wounds", "Old Grudges", 2, "fast", "Deal 1 to all units and both Nexuses. Draw 2.",
        [dmg("all_units", 1), dmg("own_nexus", 1), dmg("enemy_nexus", 1), draw(2)], "rare",
        "a hall of grievances hung with torn banners")

T.at(REGION_T, TK + "champ_grizelda", "maw")
T.unit("cauldron_stirrer", "Cauldron Stirrer", 2, 2, 3, [TK + "hexcraft"], "", [], "common", ["witch"],
       "a hunched hag stirring a bubbling green cauldron")
T.spell("evil_omen", "Evil Omen", 2, "fast", "Deal 2 to the enemy Nexus. Draw 1.",
        [dmg("enemy_nexus", 2), draw(1)], "common", "a black crow perched on a skull under a red moon")
T.unit("coven_elder", "Coven Elder", 4, 3, 5, [TK + "hexcraft"],
       "Round Start: Deal 1 to the enemy Nexus.",
       [ab("round_start", [dmg("enemy_nexus", 1)])], "rare", ["witch"],
       "an ancient witch with a staff of bones in a ring of candles")
T.spell("witch_curse", "Witch's Curse", 3, "slow", "Deal 3 to an enemy and 2 to the enemy Nexus.",
        [dmg("chosen", 3), dmg("enemy_nexus", 2)], "rare",
        "a green curse spiralling from a witch's finger", target="enemy_unit")

T.at(REGION_T, TK + "champ_brask", "maw")
T.unit("block_apprentice", "Block Apprentice", 2, 3, 2, [TK + "execute"], "", [], "common", ["tormentor"],
       "a young executioner sharpening a heavy axe")
T.spell("sentencing", "Sentencing", 2, "fast", "Deal 2 to an enemy. Draw 1.",
        [dmg("chosen", 2), draw(1)], "common", "a judge's gavel striking down in a dark court", target="enemy_unit")
T.unit("grim_headsman", "Grim Headsman", 5, 5, 6, [TK + "execute"],
       "When summoned: Deal 2 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 2)], [ENEMY])], "rare", ["tormentor"],
       "a towering hooded headsman on a scaffold")
T.spell("public_execution", "Gallows Day", 3, "slow", "Deal 1 to all enemies. Kill the weakest enemy.",
        [dmg("all_enemies", 1), op("kill", target="weakest_enemy")], "rare",
        "a crowd gathered before a scaffold at dawn")

# ================================================================================================ Eternal Light
L = Batch("astra_elight", "support_overhaul1", general=False)
LK = "astra_elight:"
REGION_L = "Order of the Eternal Light"

L.at(REGION_L, LK + "champ_elight_aurelian", "sun")
L.unit("dawn_cleric", "Dawn Cleric", 2, 2, 3, [],
       "When summoned: Heal your Nexus 2. Draw 1.",
       [ab("on_summon", [heal("own_nexus", 2), draw(1)])], "common", ["templar"],
       "a young cleric holding a lantern of golden light")
L.spell("light_of_judgement", "Light of Judgement", 2, "fast", "Deal 3 to an enemy. Heal your Nexus 2.",
        [dmg("chosen", 3), heal("own_nexus", 2)], "common",
        "a beam of holy light striking down from a cathedral window", target="enemy_unit")
L.unit("high_arbiter", "High Arbiter", 4, 4, 5, [LK + "judgement_keyword"],
       "When you draw a card, heal your Nexus 1.",
       [ab("card_drawn", [heal("own_nexus", 1)])], "rare", ["templar"],
       "a radiant judge on a golden throne holding scales of light")
L.spell("eternal_verdict", "Eternal Verdict", 3, "slow", "Draw 2. Heal your Nexus 3.",
        [draw(2), heal("own_nexus", 3)], "rare", "an open holy book glowing with golden script")

L.at(REGION_L, LK + "champ_celestine", "sun")
L.unit("oil_bearer", "Oil Bearer", 1, 1, 3, [LK + "anoint"], "", [], "common", ["templar"],
       "an acolyte carrying a silver flask of holy oil")
L.spell("anointing", "Anointing", 1, "burst", "Your units in hand get +1|+1. Draw 1.",
        [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)], "common",
        "golden oil dripping onto a kneeling knight's brow")
L.unit("reliquary_keeper", "Reliquary Keeper", 4, 3, 5, [LK + "anoint"],
       "Round Start: Your units in hand get +1|+0.",
       [ab("round_start", [op("buff_hand", cards="hand_units", power=1, health=0)])], "rare", ["templar"],
       "an old keeper among shelves of glowing reliquaries")
L.spell("sacred_chrism", "Sacred Chrism", 3, "slow", "Your units in hand get +2|+2.",
        [op("buff_hand", cards="hand_units", power=2, health=2)], "rare",
        "a golden chalice of glowing oil on an altar")

L.at(REGION_L, LK + "champ_aldwin", "sun")
L.unit("shield_novice", "Shield Novice", 2, 2, 3, ["barrier"], "", [], "common", ["templar", "knight"],
       "a young knight raising a shining kite shield")
L.spell("blessed_ward", "Blessed Ward", 1, "burst", "Grant an ally Barrier. Draw 1.",
        [grant("chosen", "barrier", "round"), draw(1)], "common",
        "a dome of golden light forming over a soldier", target="ally_unit")
L.unit("aegis_captain", "Aegis Captain", 4, 4, 4, [LK + "aegis", "barrier"],
       "When summoned: Grant your other allies Barrier.",
       [ab("on_summon", [grant("other_allies", "barrier", "round")])], "rare", ["templar", "knight"],
       "a knight captain lifting a great tower shield glowing with runes")
L.spell("wall_of_light", "Wall of Light", 3, "fast", "Grant your allies Barrier and Aegis.",
        [grant("all_allies", "barrier", "round"), grant("all_allies", LK + "aegis")], "rare",
        "a line of shields glowing with holy light")

L.at(REGION_L, LK + "champ_mirabel", "sun")
L.unit("wandering_novice", "Wandering Novice", 1, 2, 2, [LK + "vow"], "", [], "common", ["pilgrim"],
       "a barefoot novice walking a dusty pilgrim road")
L.spell("give_alms", "Give Alms", 1, "burst", "Discard your cheapest card. Grant your allies +1|+1.",
        [op("discard", amount=1, side="own", pick="cheapest"), perm("all_allies", 1, 1)], "common",
        "a pilgrim giving bread to a beggar")
L.unit("hermit_saint", "Hermit Saint", 4, 3, 6, [LK + "vow"],
       "Round Start: If your hand has 2 or fewer cards, draw 1.",
       [ab("round_start", [draw(1)], [cmp({"count": "hand"}, "<=", 2)])], "rare", ["pilgrim"],
       "an old saint meditating in a mountain cave")
L.spell("pilgrimage", "Pilgrimage", 3, "slow", "Grant your allies Vow and +1|+1.",
        [grant("all_allies", LK + "vow"), perm("all_allies", 1, 1)], "rare",
        "a line of pilgrims walking toward a distant shining temple")

L.at(REGION_L, LK + "champ_seraphine", "sun")
L.unit("holy_font_keeper", "Keeper of the Spring", 2, 2, 3, [],
       "When summoned: Heal your Nexus 3.",
       [ab("on_summon", [heal("own_nexus", 3)])], "common", ["celestial"],
       "an angelic keeper beside a font of glowing water")
L.spell("overflowing_grace", "Overflowing Grace", 2, "burst", "Heal your Nexus 4. Draw 1.",
        [heal("own_nexus", 4), draw(1)], "common", "golden light spilling over the rim of a chalice")
L.unit("seraph_singer", "Seraph Singer", 4, 3, 5, [],
       "When you heal your Nexus, deal 1 to the weakest enemy.",
       [ab("you_heal", [dmg("weakest_enemy", 1)], [ENEMY])], "rare", ["celestial"],
       "a winged singer hovering in a beam of light")
L.spell("radiant_burst", "Radiant Burst", 4, "slow", "Deal 2 to all enemies. Heal your Nexus 3.",
        [dmg("all_enemies", 2), heal("own_nexus", 3)], "rare", "a burst of holy light from an angel's open wings")

L.at(REGION_L, LK + "champ_halvard", "sun")
L.unit("standard_page", "Standard Page", 1, 2, 2, [LK + "valor"], "", [], "common", ["templar"],
       "a young page holding a tall battle banner")
L.spell("stand_your_ground", "Stand Your Ground", 2, "fast", "Grant an ally +2|+2 this round. Draw 1.",
        [temp("chosen", 2, 2), draw(1)], "common",
        "soldiers locking shields in a muddy trench", target="ally_unit")
L.unit("old_siege_veteran", "Grey Veteran", 4, 5, 4, [LK + "valor"],
       "When I attack: Grant attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "rare", ["templar"],
       "a scarred veteran charging with a broken banner")
L.spell("unbroken", "Unbroken", 3, "slow", "Grant your allies Valor and +1|+1.",
        [grant("all_allies", LK + "valor"), perm("all_allies", 1, 1)], "rare",
        "a battered banner still standing on a hill at dawn")

# ================================================================================================ The Final Revelation
R = Batch("astra_rev", "support_overhaul1", general=False)
RK = "astra_rev:"
REGION_R = "The Final Revelation"

R.at(REGION_R, RK + "champ_rev_eternus", "spiral")
R.unit("seal_watcher", "Seal Watcher", 2, 2, 3, [],
       "When summoned: Awakening 4. Heal your Nexus 1.",
       [ab("on_summon", [awaken(4), heal("own_nexus", 1)])], "common", ["herald"],
       "a robed watcher before a giant glowing stone seal")
R.spell("break_a_seal", "Break a Seal", 2, "burst", "Awakening 6. Draw 1.",
        [awaken(6), draw(1)], "common", "a cracked glowing seal splitting in two")
R.unit("chosen_herald", "Chosen Herald", 4, 4, 5, [RK + "rev_meditation"],
       "When summoned: Awakening 8.",
       [ab("on_summon", [awaken(8)])], "rare", ["herald"],
       "a herald with a golden trumpet announcing the end of days")
R.spell("dawn_of_the_absolute", "Dawn of the Absolute", 5, "slow", "Awakening 16. Heal your Nexus 3.",
        [awaken(16), heal("own_nexus", 3)], "rare", "a blinding giant figure rising behind the clouds")

R.at(REGION_R, RK + "champ_ilyth", "spiral")
R.unit("star_larva", "Star Larva", 1, 1, 2, [RK + "gestate"], "", [], "common", ["voidborn"],
       "a glowing larva curled in a nebula")
R.spell("nursery_of_stars", "Nursery of Stars", 2, "burst", "Your units in hand get +1|+1. Draw 1.",
        [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)], "common",
        "a swirling nebula full of glowing eggs")
R.unit("void_matriarch", "Void Matriarch", 5, 5, 6, [RK + "gestate"],
       "When summoned: Your units in hand get +1|+1.",
       [ab("on_summon", [op("buff_hand", cards="hand_units", power=1, health=1)])], "rare", ["voidborn"],
       "a vast cosmic mother creature cradling stars")
R.spell("long_gestation", "Long Gestation", 3, "slow", "Your units in hand get +2|+2.",
        [op("buff_hand", cards="hand_units", power=2, health=2)], "rare",
        "a cocoon of starlight pulsing in the void")

R.at(REGION_R, RK + "champ_azrakel", "spiral")
R.unit("ash_acolyte", "Ash Acolyte", 3, 2, 4, [RK + "petrify"], "", [], "common", ["herald"],
       "a grey acolyte scattering ash from an urn")
R.spell("grey_gaze", "Grey Gaze", 2, "fast", "Stun an enemy. Draw 1.",
        [op("stun", target="chosen"), draw(1)], "common",
        "a warrior turning to grey stone under a herald's stare", target="enemy_unit")
R.unit("statue_giant", "Statue Giant", 6, 6, 7, [RK + "petrify"], "", [], "rare", ["herald"],
       "a colossal statue of ash coming to life in a ruined hall")
R.spell("ash_storm", "Ash Storm", 4, "slow", "Deal 2 to all enemies. Stun the strongest enemy.",
        [dmg("all_enemies", 2), op("stun", target="strongest_enemy")], "rare",
        "a storm of grey ash blowing across a battlefield")

R.at(REGION_R, RK + "champ_vaeth", "spiral")
R.unit("hour_seer", "Hour Seer", 2, 2, 4, [RK + "doom"], "", [], "common", ["herald"],
       "a blindfolded seer holding an hourglass")
R.spell("toll_of_hours", "Toll of Hours", 2, "fast", "Grant your allies +0|+2. Draw 1.",
        [perm("all_allies", 0, 2), draw(1)], "common", "a great bronze bell tolling at dusk")
R.unit("end_titan", "End-Times Titan", 6, 6, 8, [RK + "doom", "tough"], "", [], "rare", ["herald"],
       "a gigantic armoured titan standing against a red apocalyptic sky")
R.spell("late_hour", "The Late Hour", 3, "slow", "Grant your allies +1|+1 for every 3 rounds that have passed, up to 3. Draw 1.",
        [perm("all_allies", {"min": [3, {"div": [{"round": True}, 3]}]}, {"min": [3, {"div": [{"round": True}, 3]}]}),
         draw(1)], "rare", "a clock with one hand left, pointing near midnight")

R.at(REGION_R, RK + "champ_thessilune", "spiral")
R.unit("mirror_wisp", "Mirror Wisp", 1, 1, 3, [RK + "invert"], "", [], "common", ["voidborn"],
       "a wisp of light floating upside down over a lake")
R.spell("flip_fate", "Flip Fate", 2, "fast", "Grant an ally +0|+3. Draw 1.",
        [perm("chosen", 0, 3), draw(1)], "common",
        "a warrior's reflection in a mirror pool moving on its own", target="ally_unit")
R.unit("sky_anchor_keeper", "Sky Keeper", 4, 2, 7, [RK + "invert"],
       "Round Start: Grant your allies +0|+1.",
       [ab("round_start", [perm("all_allies", 0, 1)])], "rare", ["voidborn"],
       "a calm guardian holding a floating island by a chain")
R.spell("world_turned", "World Turned Over", 3, "slow", "Grant your allies Invert and +0|+2.",
        [grant("all_allies", RK + "invert"), perm("all_allies", 0, 2)], "rare",
        "an upside-down castle hanging from a starry sky")

R.at(REGION_R, RK + "champ_morvath", "spiral")
R.unit("still_monk", "Still Monk", 2, 2, 4, [RK + "endure"], "", [], "common", ["voidborn"],
       "a void monk sitting perfectly still in an empty hall")
R.spell("entropy_touch", "Touch of Entropy", 2, "fast", "Give an enemy -2|-2.",
        [perm("chosen", -2, -2)], "common", "a hand of shadow withering a flower", target="enemy_unit")
R.unit("monolith_guard", "Monolith Guard", 5, 4, 7, [RK + "endure", "tough"],
       "Round End: Give all enemies -1|-0.",
       [ab("round_end", [perm("all_enemies", -1, 0)])], "rare", ["voidborn"],
       "a towering black monolith with a single glowing eye")
R.spell("cold_stars", "Cold Stars", 4, "slow", "Give all enemies -1|-1. Grant your allies Endure.",
        [perm("all_enemies", -1, -1), grant("all_allies", RK + "endure")], "rare",
        "dying stars fading out one by one in a black sky")


if __name__ == "__main__":
    for b in (T, L, R):
        print(b.write())
        b.report()
