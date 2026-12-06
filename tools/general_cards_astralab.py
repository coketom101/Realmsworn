"""General cards for Thomas's three Astralab packs (gameplay overhaul Phase 2): 20 new reward cards in each of
Reign of Torment, Order of the Eternal Light and The Final Revelation, built on each pack's own keywords and
subtypes. Original designs; they live in the game only (no .astrapack export, Thomas 2026-12-06).

    python tools/general_cards_astralab.py     writes content/packs/astra_*/cards/general_overhaul1.json

Picture subjects go into tools/art/themed_looks/astra_*.json. The JSON is the source of truth after tuning; delete
the fragments and re-run to rebuild. These are fragment files, so tools/import_astralab.gd and
tools/balance_astralab.py leave them alone.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon, temp,
                            when, wording_problems)

OTHER = cond("event_is_other")


def enemy_discards(n=1):
    return op("discard", amount=n, side="enemy", pick="random")


# ================================================================================================ Reign of Torment
T = Batch("astra_torment", "general_overhaul1").at("Reign of Torment", motif="maw")
TK = "astra_torment:"
T.unit("whisper_tormentor", "Whisper Tormentor", 1, 2, 2, [TK + "spite"], "", [], "common", ["tormentor"],
       "a gaunt tormentor whispering into a chained prisoner's ear, red smoke curling from his lips")
T.unit("rack_keeper", "Rack Keeper", 2, 2, 3, [TK + "despair"], "", [], "common", ["tormentor"],
       "a hooded jailer turning the wheel of a torture rack in a crimson-lit dungeon")
T.unit("marionette_mistress", "Marionette Mistress", 3, 3, 3, [TK + "strings"], "", [], "rare", ["tormentor"],
       "a masked woman pulling glowing red strings tied to the limbs of a puppet-like soldier")
T.unit("hex_weaver", "Hex Weaver", 3, 2, 4, [TK + "hexcraft"], "", [], "rare", ["tormentor"],
       "a witch weaving cursed red sigils into a deck of floating cards")
T.unit("headsman", "Crimson Headsman", 4, 4, 4, [TK + "execute"], "", [], "rare", ["tormentor"],
       "a giant executioner with a crimson hood resting a huge axe on a stone block")
T.unit("gloating_jester", "Gloating Jester", 2, 3, 2, [],
       "When summoned: Your opponent discards their cheapest card.",
       [ab("on_summon", [op("discard", amount=1, side="enemy", pick="cheapest")])], "common", ["tormentor"],
       "a cruel jester in red and black motley cackling as he tears up a letter")
T.unit("shackle_master", "Shackle Master", 3, 3, 4, [],
       "When summoned: Stun the strongest enemy.",
       [ab("on_summon", [op("stun", target="strongest_enemy")])], "common", ["tormentor"],
       "an armoured warden hurling a barbed chain that wraps around a charging knight")
T.unit("sorrow_eater", "Sorrow Eater", 4, 4, 5, [],
       "When your opponent discards a card, grant me +1|+1.",
       [ab("enemy_discards", [perm("self", 1, 1)])], "rare", ["tormentor"],
       "a bloated shadow creature feeding on wisps of grey sorrow rising from crying prisoners")
T.unit("thorned_inquisitor", "Thorned Inquisitor", 5, 5, 5, [TK + "spite"],
       "When summoned: Your opponent discards 1 at random.",
       [ab("on_summon", [enemy_discards(1)])], "rare", ["tormentor"],
       "an inquisitor in thorned crimson armour holding a burning ledger of sins")
T.unit("dread_carousel", "Dread Carousel", 6, 6, 6, [TK + "execute"],
       "When summoned: Your opponent discards 2 at random.",
       [ab("on_summon", [enemy_discards(2)])], "epic", ["tormentor"],
       "a nightmarish carousel of chained horses spinning in red fog, a giant ringmaster of bone at its centre")
T.unit("pain_herald", "Pain Herald", 2, 3, 3, [],
       "When your Nexus takes damage, grant me +1|+0.",
       [ab("nexus_damaged", [perm("self", 1, 0)])], "common", ["tormentor"],
       "a herald with a cracked trumpet and bleeding red banners announcing a cruel decree")
T.unit("cage_hound", "Cage Hound", 1, 2, 1, [],
       "Last Breath: Your opponent discards 1 at random.",
       [ab("on_death", [enemy_discards(1)])], "common", ["beast"],
       "a starved black hound with red eyes pacing inside an iron cage")
T.spell("cruel_game", "Cruel Game", 2, "slow", "Your opponent discards 1 at random. Draw 1.",
        [enemy_discards(1), draw(1)], "common",
        "two shadowy hands playing a game of cards over a table stained red, one hand trembling")
T.spell("lash_of_spite", "Lash of Spite", 3, "fast", "Deal 3 to an enemy or the enemy Nexus. Deal 1 to your Nexus.",
        [dmg("chosen", 3), dmg("own_nexus", 1)], "common",
        "a crimson whip of light lashing across a battlefield, sparks of red flying", target="enemy_unit",
        kw=["siege"])
T.spell("puppet_dance", "Puppet Dance", 3, "fast", "Take the strongest enemy follower until Round End. Grant it +2|+0.",
        [perm("strongest_enemy_follower", 2, 0), op("steal_unit", target="strongest_enemy_follower", until="round_end")], "rare",
        "an enemy soldier jerked into a dance by glowing red strings from above")
T.spell("public_humiliation", "Public Humiliation", 1, "burst", "Give an enemy -2|-0 this round. Your opponent discards their cheapest card.",
        [temp("chosen", -2, 0), op("discard", amount=1, side="enemy", pick="cheapest")], "common",
        "a disgraced knight in the stocks in a town square, a jeering crowd throwing rotten fruit",
        target="enemy_unit")
T.spell("final_verdict_torment", "Sentence of Agony", 5, "slow", "Kill the strongest enemy follower. Your opponent discards 1 at random.",
        [op("kill", target="strongest_enemy_follower"), enemy_discards(1)], "rare",
        "a black-robed judge bringing down a gavel of crimson light as a prisoner screams")
T.landmark("torture_garden", "The Torture Garden", 3, "Round Start: Deal 1 to the enemy Nexus and 1 to the weakest enemy.",
           [ab("round_start", [dmg("enemy_nexus", 1), dmg("weakest_enemy", 1)])], "rare",
           "a garden of thorned black roses and iron cages under a blood-red sky")
T.landmark("hall_of_mirrors", "Hall of Cruel Mirrors", 1, "Round Start: Deal 1 to the enemy Nexus. When your opponent discards a card, deal 1 to the enemy Nexus.",
           [ab("round_start", [dmg("enemy_nexus", 1)]), ab("enemy_discards", [dmg("enemy_nexus", 1)])], "common",
           "a long hall of cracked mirrors each showing a screaming reflection")
T.equipment("barbed_collar", "Barbed Collar", 2, 2, 2, [TK + "spite"], "", [], "common",
            "a spiked iron collar glowing with red runes lying on a dungeon floor")

# ================================================================================================ Eternal Light
L = Batch("astra_elight", "general_overhaul1").at("Order of the Eternal Light", motif="sun")
LK = "astra_elight:"
L.unit("road_pilgrim", "Road Pilgrim", 1, 1, 3, [LK + "blessed_keyword"], "", [], "common", ["pilgrim"],
       "a barefoot pilgrim with a walking staff on a sunlit road, a small halo of light above her head")
L.unit("oath_squire", "Oathbound Squire", 2, 2, 3, [LK + "conviction_keyword"], "", [], "common", ["templar"],
       "a young squire in white and gold armour raising a short sword toward the rising sun")
L.unit("shield_of_dawn", "Shield of Dawn", 3, 2, 4, ["barrier", LK + "aegis"], "", [], "rare", ["templar"],
       "a templar behind a great round shield blazing with golden light as arrows break against it")
L.unit("vow_keeper", "Vow Keeper", 3, 3, 3, [LK + "vow"],
       "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "common", ["templar"],
       "a kneeling knight with a vow scroll tied to her sword, candles burning around her")
L.unit("anointing_priest", "Anointing Priest", 2, 2, 2, [LK + "anoint"],
       "When summoned: Heal your Nexus 2.",
       [ab("on_summon", [heal("own_nexus", 2)])], "common", ["pilgrim"],
       "a priest pouring golden oil from a flask onto a kneeling warrior's brow")
L.unit("lightbringer", "Lightbringer", 4, 4, 4, [LK + "judgement_keyword"],
       "When summoned: Grant your Templars +1|+0.",
       [ab("on_summon", [perm("all_allies", 1, 0, with_subtype="templar")])], "rare", ["templar"],
       "a templar captain carrying a lantern of holy fire at the head of a marching column")
L.unit("valiant_lancer", "Valiant Lancer", 4, 4, 3, [LK + "valor"], "", [], "rare", ["templar"],
       "a mounted knight in gold-trimmed plate charging with a shining lance")
L.unit("radiant_chorister", "Radiant Chorister", 3, 2, 4, [LK + "radiance"],
       "Round Start: Heal your Nexus 1.",
       [ab("round_start", [heal("own_nexus", 1)])], "rare", ["pilgrim"],
       "a choir singer in white robes whose song shines as golden light in a cathedral")
L.unit("cathedral_warden", "Cathedral Warden", 5, 4, 7, ["tough"],
       "When summoned: Grant your allies Barrier.",
       [ab("on_summon", [grant("all_allies", "barrier", "round")])], "epic", ["templar"],
       "a giant templar guardian standing in the doors of a sunlit cathedral, shield planted")
L.unit("alms_giver", "Alms Giver", 1, 2, 2, [],
       "When you heal your Nexus past full, draw 1.",
       [ab("nexus_overheals", [draw(1)], per_round=1)], "common", ["pilgrim"],
       "a kind pilgrim handing loaves of glowing bread to a crowd at a temple gate")
L.unit("dawn_paladin", "Dawn Paladin", 6, 6, 6, [LK + "valor", "lifesteal"], "", [], "epic", ["templar"],
       "a radiant paladin with wings of light lifting a greatsword above a dark battlefield")
L.unit("candle_acolyte", "Candle Acolyte", 2, 3, 3, [],
       "When I attack: Heal your Nexus 1.",
       [ab("on_attack", [heal("own_nexus", 1)])], "common", ["pilgrim"],
       "a young acolyte carrying a tall candle into battle, the flame never flickering")
L.spell("blessing_of_dawn", "Blessing of Dawn", 2, "burst", "Grant an ally Barrier and +1|+1.",
        [grant("chosen", "barrier", "round"), perm("chosen", 1, 1)], "common",
        "a beam of dawn light falling on a kneeling knight through a cathedral window", target="ally_unit")
L.spell("smite", "Holy Smite", 3, "fast", "Deal 3 to an enemy or the enemy Nexus. Heal your Nexus 2.",
        [dmg("chosen", 3), heal("own_nexus", 2)], "common",
        "a column of golden fire smiting down from a cloud onto a dark creature", target="enemy_unit",
        kw=["siege"])
L.spell("crusade", "Call to Crusade", 4, "slow", "Grant your Templars +2|+1. Draw 1.",
        [perm("all_allies", 2, 1, with_subtype="templar"), draw(1)], "rare",
        "banners of white and gold raised over a vast army of knights at sunrise")
L.spell("sanctuary", "Sanctuary", 2, "fast", "Heal your allies and your Nexus 3.",
        [heal("all_allies", 3), heal("own_nexus", 3)], "common",
        "a dome of soft golden light shielding wounded soldiers inside a ruined chapel")
L.spell("judgement_day", "Day of Judgement", 6, "slow", "Deal 3 to all enemies. Heal your Nexus 3.",
        [dmg("all_enemies", 3), heal("own_nexus", 3)], "epic",
        "a sky split open by a great golden eye as beams of light strike the battlefield")
L.landmark("pilgrims_road", "The Pilgrims' Road", 2, "Round Start: Heal your Nexus 1. Grant your weakest ally +1|+1.",
           [ab("round_start", [heal("own_nexus", 1), perm("weakest_ally", 1, 1)])],
           "common", "a long white road lined with shrines winding toward a distant golden cathedral")
L.landmark("eternal_flame", "The Eternal Flame", 3, "Round Start: Grant your strongest ally +1|+1.",
           [ab("round_start", [perm("strongest_ally", 1, 1)])], "rare",
           "a great golden brazier burning on an altar, never going out, templars kneeling around it")
L.equipment("sunsteel_blade", "Sunsteel Blade", 3, 3, 1, [LK + "judgement_keyword"], "", [], "rare",
            "a gleaming sword of white-gold steel glowing with inner sunlight on an altar")

# ================================================================================================ The Final Revelation
R = Batch("astra_rev", "general_overhaul1").at("The Final Revelation", motif="spiral")
RK = "astra_rev:"
R.unit("void_grub", "Void Grub", 1, 1, 2, [RK + "gestate"], "", [], "common", ["voidborn"],
       "a glowing violet larva curled in a cracked shell full of stars")
R.unit("ashen_prophet", "Ashen Prophet", 3, 2, 4, [RK + "petrify"], "", [], "rare", ["herald"],
       "a prophet covered in grey ash pointing at a soldier who turns to stone")
R.unit("doomcaller", "Doomcaller", 3, 3, 3, [RK + "doom"], "", [], "common", ["herald"],
       "a robed herald ringing a huge black bell under a sky of falling stars")
R.unit("upturned_star", "Upturned Star", 2, 1, 3, [RK + "upturned"], "", [], "common", ["voidborn"],
       "a strange creature of starlight hanging upside down from a crack in the sky")
R.unit("mirror_seer", "Mirror Seer", 3, 2, 4, [RK + "invert"],
       "When summoned: Foresee 2.",
       [ab("on_summon", [op("foresee", amount=2)])], "common", ["herald"],
       "a blindfolded seer holding a mirror that shows the world upside down")
R.unit("star_wyrm_hatchling", "Star-Wyrm Hatchling", 2, 2, 2, [RK + "gestate"],
       "When summoned: Grant your other Voidborn +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="voidborn")])], "rare", ["voidborn"],
       "a small serpent of starlight and void hatching from a black egg")
R.unit("end_warden", "Warden of the End", 5, 4, 6, [RK + "endure", "tough"],
       "When summoned: Turn the weakest enemy follower into an Ash Statue.",
       [ab("on_summon", [op("transform", target="weakest_enemy_follower", card="astra_rev:ash_statue")])],
       "rare", ["herald"],
       "a towering armoured warden with a sword of grey ash standing at the edge of the world")
R.unit("collapsing_star", "Collapsing Star", 4, 5, 3, [],
       "Last Breath: Deal 2 to all enemies.",
       [ab("on_death", [dmg("all_enemies", 2)])], "rare", ["voidborn"],
       "a dying star folding in on itself into a burning violet core")
R.unit("revelation_scribe", "Revelation Scribe", 2, 2, 3, [],
       "When summoned: Draw 1 if it's round 4 or later.",
       [ab("on_summon", [when(draw(1), cond("round_at_least", value=4))])], "common", ["herald"],
       "a scribe writing the last prophecy in a glowing book as the stars go out")
R.unit("void_titan", "Void Titan", 8, 8, 8, ["overwhelm", RK + "doom"],
       "When summoned: Deal 2 to all enemies.",
       [ab("on_summon", [dmg("all_enemies", 2)])], "epic", ["voidborn"],
       "a colossal titan of void and starlight stepping out of a rift in the night sky")
R.unit("hourless_monk", "Hourless Monk", 3, 3, 3, [],
       "Round Start: Grant me +1|+1 if it's round 3 or later.",
       [ab("round_start", [when(perm("self", 1, 1), cond("round_at_least", value=3))])], "common", ["herald"],
       "a monk meditating on a floating rock while broken clocks drift around him")
R.unit("starfall_shepherd", "Starfall Shepherd", 4, 3, 5, [],
       "Round End: Grant your weakest ally +1|+1.",
       [ab("round_end", [perm("weakest_ally", 1, 1)])], "common", ["herald"],
       "a shepherd with a crook of starlight guiding falling stars like sheep")
R.spell("inversion", "Inversion", 1, "burst", "Swap an enemy's Power and Health.",
        [op("swap_stats", target="chosen")], "common",
        "a warrior flipping upside down in a swirl of violet light, his strength draining", target="enemy_unit")
R.spell("rain_of_stars", "Rain of Stars", 4, "slow", "Deal 2 to all enemies and the enemy Nexus.",
        [dmg("all_enemies", 2), dmg("enemy_nexus", 2)], "rare",
        "a rain of burning violet stars falling onto a battlefield at night")
R.spell("last_prophecy", "Last Prophecy", 2, "slow", "Foresee 3. Draw 1.",
        [op("foresee", amount=3), draw(1)], "common",
        "a burning prophecy scroll unrolling in the air with glowing script")
R.spell("void_lance", "Void Lance", 3, "fast", "Deal 3 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 3), draw(1)], "rare",
        "a black lance of void energy tearing through the sky toward a target", target="enemy_unit",
        kw=["siege"])
R.spell("turn_to_ash", "Turn to Ash", 4, "slow", "Turn the strongest enemy follower into an Ash Statue. Draw 1.",
        [op("transform", target="strongest_enemy_follower", card="astra_rev:ash_statue"), draw(1)], "common",
        "a knight crumbling into grey ash from his feet upward as violet light washes over him")
R.landmark("broken_observatory", "The Broken Observatory", 3, "Round Start: Foresee 1. Grant your weakest ally +1|+1.",
           [ab("round_start", [op("foresee", amount=1), perm("weakest_ally", 1, 1)])], "rare",
           "a shattered observatory dome open to a sky full of falling stars")
R.landmark("rift_of_ending", "Rift of Ending", 4, "Countdown 3: Deal 4 to all enemies.",
           [ab("on_countdown", [dmg("all_enemies", 4)])], "epic",
           "a jagged violet rift tearing open in the ground, stars spilling out of it", countdown=3)
R.equipment("hourglass_of_end", "Hourglass of the End", 2, 1, 3, [RK + "endure"], "", [], "common",
            "a black hourglass with violet sand flowing upward hanging from a chain")

if __name__ == "__main__":
    for b in (T, L, R):
        print(b.write())
        b.report()
    bad = wording_problems([c["id"] for b in (T, L, R) for c in b.cards])
    if bad:
        print("wording:", bad)
        sys.exit(1)
