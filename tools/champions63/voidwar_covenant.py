"""The Void War, faction 1: the Iron Covenant (own pack `voidwar`, 2026-12-10, Thomas). A human military
civilisation of powered armour, industrial weapons, robotics and tactics. Five wholly original six-star champions:

    Ostrag, the Iron Revenant   Heat       takes hits, stores the heat, pays it back as a Meltdown
    Lyss, Phantom Protocol      Locked On  paints targets; light-made Holograms finish them
    Draxon, the Machine Architect Linked   drones graft themselves into ever bigger war machines
    Kaela, Skybreaker           Airspeed   every spell is a manoeuvre that speeds her up; at top speed she strikes twice
    Orion, the Gravity Warden   Weighted   drags enemies down until they can't move, then the Event Horizon takes them
"""
from champions63.core import (S, ab, op, when, cond, cmp, NOT, C, N, perm, temp, grant, dmg, heal, draw, summon, create,
                              ctr, rally, stun, OTHER)
from champions63.voidwar_extras import (VBatch, X, VW, COVENANT, PACK_SUBTYPES, gs, rs, re_, gem, lu, level_items,
                                        stacks, sub_is, has_sub, stacks_at_least, spell_type, HAS_ENEMY, VEST, WHET,
                                        INSIGHT, THRIFT, PULSE, HEAT, LOCKED, LINKED, MOMENTUM, WEIGHTED)

B = VBatch("voidwar", "voidwar_covenant")
B.pack_subtypes = PACK_SUBTYPES
CHAMP = cond("event_unit_is_champion")

# ------------------------------------------------------------------------------------------------- faction keywords
B.keyword("heat", "Heat", "Heat N: +N|+0. Round End: I lose half my Heat.",
          [re_(stacks("self", HEAT, {"mul": [{"div": [{"stacks": HEAT}, 2]}, -1]}))],
          glyph="a glowing furnace vent with three heat waves rising", look="heat", stacking=True, ai_value=0.8)
B.keywords[-1]["stat_per_stack"] = {"power": 1, "health": 0}
B.keyword("locked_on", "Locked On", "A target your Holograms and snipers hunt first.",
          glyph="a violet crosshair ring closing on a point", look="reticle", harmful=True, ai_value=-0.6)
B.keyword("linked", "Linked", "Round End: I'm grafted into your strongest other ally.",
          [re_(op("graft", target="self"))],
          glyph="two gear teeth joined by a glowing amber cable", look="sparks", ai_value=0.3)
B.keyword("airspeed", "Airspeed", "Airspeed N: +N|+0. Round End: I lose all my Airspeed.",
          [re_(stacks("self", MOMENTUM, {"mul": [{"stacks": MOMENTUM}, -1]}))],
          glyph="a winged arrow with three speed lines", look="wind", stacking=True, ai_value=0.6)
B.keywords[-1]["stat_per_stack"] = {"power": 1, "health": 0}
B.keyword("weighted", "Weighted", "Weighted N: -N|-0. Round Start: With 3+ Weighted, I'm Stunned.",
          [rs(stun("self"), cond=stacks_at_least(WEIGHTED, 3))],
          glyph="an emerald orb pressing down on a cracked floor", look="chains", stacking=True, harmful=True,
          ai_value=-1.0)
B.keywords[-1]["stat_per_stack"] = {"power": -1, "health": 0}

COV = [COVENANT]

def HEAT_UP(t, n):
    """Give Heat and count the Heat given toward Ostrag's level-up (count_as would count targets, not Heat)."""
    return op("sequence", effects=[stacks(t, HEAT, n), ctr("heat_gained", n)])


# =====================================================================================================================
# 1. Ostrag, the Iron Revenant: every hit he takes becomes Heat; he pays it back on whoever struck him.
# =====================================================================================================================
GAIN_HEAT = HEAT_UP("self", {"event_amount": True})
ch = B.champion("ostrag", "Ostrag", "The Iron Revenant", VW, "a scorched forge-ship of the Iron Covenant",
                "Ostrag was buried under a collapsed reactor and walked out three days later, still burning. Now he "
                "wears the reactor. Every blow that lands on his black and crimson armour feeds the furnace inside, "
                "and sooner or later the furnace has to let it out.",
                "midrange", ["defence", "removal"], "beginner", ["bulwark", "removal", "empower"], COVENANT, "anvil")
B.form("ostrag", "Ostrag", 4, 5, 6, ["tough"],
       "Damage I take becomes Heat. When I'm struck: Deal 2 to the striker. Level up: 5 Heat gained.",
       [ab("on_damaged", GAIN_HEAT), ab("on_struck", dmg("event_unit", 2))],
       "a hulking soldier in scorched black and crimson powered armour, bare scarred head, orange heat vents glowing "
       "on the shoulders, a massive barrel cannon on one forearm and an oversized riveted gauntlet on the other",
       level_up=lu("heat_gained", 5, "ostrag_2"))
B.form("ostrag_2", "Ostrag, Thermal Core", 4, 4, 7, ["tough"],
       "Damage I take becomes Heat. When I'm struck: Deal my Heat to the striker. Level up: 20 Heat "
       "gained.",
       [ab("on_damaged", GAIN_HEAT), ab("on_struck", dmg("event_unit", {"stacks": HEAT}))],
       "the hulking black and crimson armoured soldier with his chest plate open on a white-hot reactor core, heat "
       "haze rolling off him, cannon glowing",
       level_up=lu("heat_gained", 20, "ostrag_3"))
B.form("ostrag_3", "Ostrag, Meltdown Protocol", 4, 5, 8, ["tough", "overwhelm"],
       "Damage I take becomes Heat. When struck: Deal my Heat to the striker. Round End: At 8+, deal it to "
       "every enemy.",
       [ab("on_damaged", GAIN_HEAT), ab("on_struck", dmg("event_unit", {"stacks": HEAT})),
        re_(dmg("all_enemies", {"stacks": HEAT}), cond=stacks_at_least(HEAT, 8))],
       "the armoured soldier in the middle of a reactor meltdown, armour plates glowing cherry red and peeling open, "
       "a dome of white fire bursting out around him on a ruined battlefield")
B.spell("coolant_flush", "Coolant Flush", 1, "burst", "Give an ally 3 Heat.",
        [HEAT_UP("chosen", 3)], "common",
        "a jet of blue coolant hissing over a red-hot armour plate", target="ally_unit")
B.spell("provoke_fire", "Draw Their Fire", 1, "fast", "Grant an ally Challenger and +0|+3 this round.",
        [grant("chosen", "challenger", "round"), temp("chosen", 0, 3)], "common",
        "an armoured soldier stepping forward with arms wide as enemy tracer fire streaks towards him",
        target="ally_unit")
B.unit("bulkhead_trooper", "Bulkhead Trooper", 2, 3, 4, [], "When I'm struck: Deal 1 to the striker.",
       [ab("on_struck", dmg("event_unit", 1))], "common",
       "a soldier in thick grey riveted armour bracing behind a tower shield made from a ship's bulkhead")
B.unit("heat_sink_engineer", "Heat Sink Engineer", 3, 3, 4, [], "Round Start: Give your strongest ally 2 Heat.",
       [rs(HEAT_UP("strongest_ally", 2))], "common",
       "an engineer in a heat-proof suit attaching glowing cooling fins to a giant armour suit")
B.spell("thermoplasma_blast", "Thermoplasma Blast", 2, "slow",
        "Deal 3 to an enemy, plus the Heat of your strongest ally.",
        [dmg("chosen", {"add": [3, {"stacks": HEAT, "of": "strongest_ally"}]})], "rare",
        "a beam of orange thermoplasma roaring from an arm cannon across a ruined street", target="enemy_unit")
B.spell("reactive_plating", "Reactive Plating", 2, "burst", "Give an ally 2 Heat and grant it +0|+2.",
        [HEAT_UP("chosen", 2), perm("chosen", 0, 2)], "common",
        "overlapping armour plates snapping into place over a soldier's forearm with a flash of heat",
        target="ally_unit")
B.landmark("forge_bastion", "Forge Bastion", 3, "Round Start: Deal 1 to your champions and give them 2 Heat.",
           [rs(dmg("ally_champions", 1), HEAT_UP("ally_champions", 2))], "rare",
           "a fortified forge bunker with molten metal pouring between armoured walls")
B.unit("siege_walker", "Ironclad Siege Walker", 6, 7, 8, ["tough"], "When I take damage: Gain that much Heat.",
       [ab("on_damaged", stacks("self", HEAT, {"event_amount": True}))], "epic",
       "a towering black two-legged armoured siege walker with glowing furnace vents and a cannon on its back")
B.champion_spell("meltdown_protocol", "Meltdown Protocol", 3, "slow",
                 "Your champions spend their Heat to deal that much to every enemy.",
                 [op("spend_stacks", target="ally_champions", keyword=HEAT,
                     effects=[dmg("all_enemies", {"spent": True})])],
                 "a black and crimson armoured soldier venting a ring of white fire outward across a battlefield")
# support (8)
B.unit("shield_line_recruit", "Shield Line Recruit", 1, 2, 3, [], "When summoned: Give your champions 1 Heat.",
       [ab("on_summon", HEAT_UP("ally_champions", 1))], "common",
       "a nervous young recruit in oversized grey armour gripping a tall tower shield", support=True)
B.unit("field_medic", "Covenant Field Medic", 2, 2, 3, [], "Round End: Heal your champions 2 and give them 1 Heat.",
       [re_(heal("ally_champions", 2), HEAT_UP("ally_champions", 1))], "common",
       "a combat medic in white-striped armour spraying repair foam on a dented chest plate", support=True)
B.spell("overcharge", "Overcharge", 1, "fast", "Double an ally's Heat.",
        [HEAT_UP("chosen", {"stacks": HEAT, "of": "chosen"})], "rare",
        "warning lights flashing red on a reactor gauge as the needle swings past the limit", target="ally_unit",
        support=True)
B.unit("heavy_gunner", "Heavy Gunner", 4, 4, 5, [], "When I'm struck: Deal 2 to the striker.",
       [ab("on_struck", dmg("event_unit", 2))], "common",
       "a heavy gunner in bulky armour firing a rotary cannon from the hip, shell casings flying", support=True)
B.spell("vent_exhaust", "Vent Exhaust", 2, "fast", "An ally spends its Heat to deal that much to an enemy.",
        [op("spend_stacks", target="chosen", keyword=HEAT, effects=[dmg("chosen2", {"spent": True})])], "common",
        "a jet of orange exhaust blasting from shoulder vents into an oncoming enemy",
        targets=["ally_unit", "enemy_unit"], support=True)
B.unit("armour_riveter", "Armour Riveter", 3, 3, 4, [], "When summoned: Grant an ally +0|+3.",
       [ab("on_summon", perm("weakest_ally", 0, 3))], "common",
       "a mechanic riveting a fresh armour plate onto a soldier mid-battle, sparks everywhere", support=True)
B.unit("iron_wall_squad", "Iron Wall Squad", 5, 4, 7, ["tough"], "When summoned: Give your allies 1 Heat.",
       [ab("on_summon", HEAT_UP("all_allies", 1))], "rare",
       "a squad of armoured soldiers locking shields into a glowing steel wall", support=True)
B.spell("brace_for_impact", "Brace for Impact", 1, "burst", "Grant an ally Tough this round and give it 1 Heat.",
        [grant("chosen", "tough", "round"), HEAT_UP("chosen", 1)], "common",
        "an armoured soldier dropping to one knee behind his gauntlet as a shell bursts", target="ally_unit",
        support=True)
ch.deck = {X + "ostrag": 2, X + "meltdown_protocol": 2, X + "siege_walker": 2, X + "iron_wall_squad": 2,
           X + "provoke_fire": 2, X + "bulkhead_trooper": 2, X + "heat_sink_engineer": 2,
           X + "thermoplasma_blast": 2, X + "shield_line_recruit": 2, X + "heavy_gunner": 2}
ch.reward_cards = [X + "forge_bastion", X + "overcharge", X + "brace_for_impact", X + "coolant_flush"]
ch.stars = {
    1: S("Pilot Light", "Game Start: Add 3 Heat toward my level-up. When an enemy attacks, give your champions 1 Heat.",
         gs(ctr("heat_gained", 3)), ab("enemy_attacks", HEAT_UP("ally_champions", 1))),
    2: S("Coolant Reserve", "Game Start: Gain 1 mana gem and create a Coolant Flush in hand.",
         gs(gem(), create(X + "coolant_flush"))),
    3: S("Furnace Heart", "When an ally blocks, your champions gain 2 Heat.",
         ab("ally_blocks", HEAT_UP("ally_champions", 2))),
    4: S("Heat-Hardened", "Round Start: Grant your allies with Heat Tough.",
         rs(grant("all_allies", "tough", with_keyword=HEAT))),
    5: S("Thermal Convoy", "When you summon an ally, give it 2 Heat.",
         ab("ally_summoned", HEAT_UP("event_unit", 2))),
    6: S("Reactor Unbound", "Round End: Your champions spend their Heat to deal that much to every enemy.",
         re_(op("spend_stacks", target="ally_champions", keyword=HEAT, effects=[dmg("all_enemies", {"spent": True})]))),
}
ch.sig = ("Crimson Reactor Gauntlet", 3, 2, ["overwhelm"])
ch.relic = ("Cracked Reactor Core", "When your champion survives damage, give it 2 more Heat.",
            [ab("ally_survives_damage", HEAT_UP("event_unit", 2), cond=CHAMP)])
ch.mark3 = ("Mark of the Revenant", "They buried him in a reactor. He kept it.",
            "When your champion survives damage, draw 1 (once a round).",
            [ab("ally_survives_damage", draw(1), cond=CHAMP, per_round=1)])
ch.mark6 = ("Mark of the Slag Tide", "The ground melts where he has stood.",
            "When your champion attacks, give your other allies 2 Heat.",
            [ab("ally_attacks", HEAT_UP("other_allies", 2), cond=CHAMP)])
ch.item = dict(slug="slag_plating", name="Slag Plating", rarity="rare", slots=["unit"],
               text="+0|+2. When I take damage, gain 1 Heat.", power=0, health=2,
               abilities=[ab("on_damaged", stacks("self", HEAT, 1))],
               look="a thick armour plate of cooled black slag with glowing orange cracks", arch="bulwark")
ch.level_items = level_items(("bulkhead_trooper", "Bulkhead Troopers", VEST), ("coolant_flush", "Coolant Flushes", INSIGHT),
                             ("heat_sink_engineer", "Heat Sink Engineers", WHET),
                             ("thermoplasma_blast", "Thermoplasma Blasts", THRIFT), ("siege_walker", "Siege Walkers", PULSE))
ch.story = [("Still Burning", "A patrol in {adventure} found something glowing under the rubble. It stood up.",
             "Ostrag walked out of {adventure} with the patrol behind him, every one of them alive."),
            ("Draw Their Fire", "The column is pinned down in {adventure}. Somebody has to walk into the guns.",
             "He walked in. The guns stopped. The column moved on."),
            ("Pressure Valve", "The reactor in Ostrag's chest is running too hot. {adventure} is the only place cold "
                               "enough to vent it.", "He vented it on the enemy. The engineers called it a success."),
            ("Meltdown Protocol", "The last fortress of {adventure} has never fallen. Ostrag means to stand at its gate "
                                  "until it does.", "The gate melted first.")]
ch.look = ("a hulking soldier in scorched black and crimson powered armour, bare scarred head, orange heat vents on "
           "the shoulders, a massive barrel cannon on one forearm and an oversized riveted gauntlet on the other",
           "a burning industrial battlefield under a red sky, smoke stacks and wrecked walkers")
ch.final_look = "an armoured soldier at the heart of a white-fire dome, armour glowing cherry red"
ch.star_motif = "a riveted gauntlet clenched around a glowing furnace core"
ch.relic_look = "a cracked fist-sized reactor core leaking orange light through riveted black casing"

# =====================================================================================================================
# 2. Lyss, Phantom Protocol: she paints targets; her Holograms find them.
# =====================================================================================================================
DECOY = X + "phantom_decoy"
LOCK = lambda t: grant(t, LOCKED)
ch = B.champion("lyss", "Lyss", "Phantom Protocol", VW, "a silent recon frigate of the Iron Covenant",
                "Lyss is the Covenant's ghost. Nobody sees her violet visor until the target is already marked, and "
                "by then there are five of her: four made of light, one who never misses. She doesn't fight wars. "
                "She ends them, one name at a time.",
                "tempo", ["evasion", "removal"], "intermediate", ["evasion", "removal", "swarm"], COVENANT, "eye")
B.form("lyss", "Lyss", 3, 3, 2, ["elusive"],
       "When summoned: Lock On the strongest enemy. When I strike the enemy Nexus: Summon a Phantom Decoy. "
       "Level up: Summon 5 Holograms.",
       [ab("on_summon", LOCK("strongest_enemy"), cond=HAS_ENEMY), ab("on_nexus_strike", summon(DECOY))],
       "a lean woman in sleek white and obsidian stealth armour, a narrow violet optical visor across her eyes, a "
       "long experimental precision rifle with a glowing violet scope held low",
       level_up=lu("holograms", 5, "lyss_2"))
B.form("lyss_2", "Lyss, Ghost Signal", 3, 4, 3, ["elusive"],
       "Round Start: Lock On the strongest enemy. When I strike the enemy Nexus: Summon 2 Phantom Decoys. Level up: "
       "Summon 12 Holograms.",
       [rs(LOCK("strongest_enemy"), cond=HAS_ENEMY), ab("on_nexus_strike", summon(DECOY, 2))],
       "the white and obsidian armoured sniper crouched on a rooftop antenna, two translucent violet copies of her "
       "aiming the same rifle beside her",
       level_up=lu("holograms", 12, "lyss_3"))
B.form("lyss_3", "Lyss, Phantom Legion", 3, 5, 4, ["elusive", "quick_attack"],
       "Round Start: Lock On the strongest enemy and summon 2 Phantom Decoys. Your Holograms have +1|+0.",
       [rs(LOCK("strongest_enemy"), summon(DECOY, 2), cond=HAS_ENEMY),
        rs(perm("all_allies", 1, 0, with_subtype="hologram"))],
       "a whole firing line of translucent violet copies of the white-armoured sniper stepping out of the dark, "
       "every rifle aimed at one point")
B.unit("phantom_decoy", "Phantom Decoy", 1, 2, 1, ["elusive", "ephemeral"],
       "When summoned: Deal 1 to each Locked On enemy.",
       [ab("on_summon", dmg("all_enemies", 1, with_keyword=LOCKED))], "common",
       "a translucent violet hologram of a stealth soldier flickering with scan lines, rifle raised",
       subtypes=["hologram"], token=True)
B.spell("target_painter", "Target Painter", 1, "burst", "Lock On an enemy. Draw 1.", [LOCK("chosen"), draw(1)],
        "common", "a thin violet laser dot settling on an armoured chest in the dark", target="enemy_unit")
B.unit("optic_recon_drone", "Optic Recon Drone", 2, 2, 2, ["elusive"],
       "When summoned: Lock On the strongest enemy.", [ab("on_summon", LOCK("strongest_enemy"), cond=HAS_ENEMY)],
       "common", "a small white recon drone with a single violet lens hovering silently over a battlefield")
B.spell("precision_shot", "Precision Shot", 3, "fast", "Deal 2 to an enemy and 2 to each Locked On enemy.",
        [dmg("chosen", 2), dmg("all_enemies", 2, with_keyword=LOCKED)], "common",
        "a single violet tracer round crossing a ruined city at night", target="enemy_unit")
B.spell("mirror_cloak", "Mirror Cloak", 2, "burst", "Grant an ally Elusive this round. Summon a Phantom Decoy.",
        [grant("chosen", "elusive", "round"), summon(DECOY)], "common",
        "a stealth soldier dissolving into a shimmer of light while a decoy steps out beside her",
        target="ally_unit")
B.unit("silent_operative", "Silent Operative", 3, 3, 2, ["elusive"],
       "When I strike: Lock On the strongest enemy.", [ab("on_strike", LOCK("strongest_enemy"), cond=HAS_ENEMY)],
       "common", "a masked Covenant operative in charcoal armour sliding a knife back into a wrist sheath")
B.spell("holo_ambush", "Holo Ambush", 4, "slow", "Summon 3 Phantom Decoys.", [summon(DECOY, 3)], "rare",
        "three violet holograms of a soldier springing up around a startled enemy squad")
B.landmark("overwatch_nest", "Overwatch Nest", 2, "Round Start: Lock On a random enemy.",
           [rs(LOCK("random_enemy"), cond=HAS_ENEMY)], "rare",
           "a camouflaged sniper nest high on a radio mast, a violet scope glinting")
B.unit("spectre_gunship", "Spectre Gunship", 6, 6, 5, ["elusive"],
       "When summoned: Deal 3 to each Locked On enemy.", [ab("on_summon", dmg("all_enemies", 3, with_keyword=LOCKED))],
       "epic", "a sleek white stealth gunship banking low over a city, violet targeting beams sweeping below")
B.champion_spell("phantom_legion", "Phantom Legion", 5, "slow",
                 "Lock On the strongest enemy. Summon a Phantom Decoy for each enemy.",
                 [LOCK("strongest_enemy"), op("repeat", times=N("enemies"), effects=[summon(DECOY)])],
                 "a crowd of violet light-copies of a sniper stepping out of a white armoured woman, all aiming")
# support (8)
B.unit("spotter", "Covenant Spotter", 1, 1, 2, [], "When summoned: Lock On the weakest enemy.",
       [ab("on_summon", LOCK("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a young spotter lying in tall grass peering through a violet rangefinder", support=True)
B.unit("holo_technician", "Holo Technician", 2, 2, 2, [], "When summoned: Summon a Phantom Decoy.",
       [ab("on_summon", summon(DECOY))], "common",
       "a technician adjusting a projector that throws a violet hologram of a soldier", support=True)
B.unit("cloaked_sniper", "Cloaked Sniper", 4, 3, 3, ["elusive"], "Round Start: Deal 1 to each Locked On enemy.",
       [rs(dmg("all_enemies", 1, with_keyword=LOCKED))], "rare",
       "a sniper wrapped in a shimmering light-bending cloak, only the rifle barrel visible", support=True)
B.spell("ghost_protocol", "Ghost Protocol", 3, "fast", "Grant your allies Elusive this round.",
        [grant("all_allies", "elusive", "round")], "rare",
        "a squad of soldiers fading into violet static one by one", support=True)
B.spell("smoke_grenade", "Smoke Grenade", 1, "burst", "Grant an ally Elusive and +1|+0 this round.",
        [grant("chosen", "elusive", "round"), temp("chosen", 1, 0)], "common",
        "a smoke grenade bursting into a thick violet cloud in a corridor", target="ally_unit", support=True)
B.unit("infiltrator", "Infiltrator", 3, 3, 2, ["elusive", "quick_attack"], "", [], "common",
       "an infiltrator in charcoal armour vaulting a wall with a suppressed pistol", support=True)
B.spell("sniper_volley", "Sniper Volley", 4, "slow", "Deal 3 to each Locked On enemy. Draw 1.",
        [dmg("all_enemies", 3, with_keyword=LOCKED), draw(1)], "rare",
        "four violet rifle flashes from four rooftops at once", support=True)
B.spell("mark_for_death", "Mark for Death", 2, "burst", "Lock On an enemy and give it -2|-0 this round.",
        [LOCK("chosen"), temp("chosen", -2, 0)], "common",
        "a violet crosshair burning onto an enemy helmet", target="enemy_unit", support=True)
ch.deck = {X + "lyss": 2, X + "phantom_legion": 2, X + "spectre_gunship": 2, X + "target_painter": 2,
           X + "optic_recon_drone": 2, X + "precision_shot": 2, X + "mirror_cloak": 2, X + "silent_operative": 2,
           X + "spotter": 2, X + "holo_technician": 2}
ch.reward_cards = [X + "holo_ambush", X + "overwatch_nest", X + "cloaked_sniper"]
HOLO_COUNT = ab("ally_summoned", ctr("holograms"), cond=sub_is("hologram"))
ch.innate = [{"id": X + "power_phantom_count", "name": "Phantom Count", "rarity": "rare",
              "text": "When you summon a Hologram, it counts toward Lyss's level-up.", "abilities": [HOLO_COUNT]}]
ch.stars = {
    1: S("Quiet Entry", "Game Start: Add 2 Holograms toward my level-up. When you summon a Hologram, Lock On the "
                        "strongest enemy.",
         gs(ctr("holograms", 2)), ab("ally_summoned", LOCK("strongest_enemy"), cond=[sub_is("hologram"), HAS_ENEMY])),
    2: S("Recon Cache", "Game Start: Gain 1 mana gem and create a Target Painter in hand.",
         gs(gem(), create(X + "target_painter"))),
    3: S("Ghost Duplicate", "When your champion strikes the enemy Nexus, summon 2 Phantom Decoys.",
         ab("ally_strikes_nexus", summon(DECOY, 2), cond=CHAMP)),
    4: S("Signal Relay", "When a Hologram dies, Lock On the strongest enemy and draw 1 if it was your last.",
         ab("ally_dies", LOCK("strongest_enemy"), when(draw(1), cmp({"subtype_count": "hologram"}, "<", 1)),
            cond=[sub_is("hologram"), HAS_ENEMY])),
    5: S("Holo Mesh", "When you summon a Hologram, grant your other allies +1|+0 this round.",
         ab("ally_summoned", temp("other_allies", 1, 0), cond=sub_is("hologram"))),
    6: S("Legion Protocol", "Round Start: Summon 2 Phantom Decoys and grant your Holograms +2|+0 this round.",
         rs(summon(DECOY, 2), temp("all_allies", 2, 0, with_subtype="hologram"))),
}
ch.sig = ("Violet Optic Visor", 2, 1, ["quick_attack"])
ch.relic = ("Phantom Rifle Scope", "Round Start: Lock On the strongest enemy.",
            [rs(LOCK("strongest_enemy"), cond=HAS_ENEMY)])
ch.mark3 = ("Mark of the Phantom", "Five of her. Only one is real. It doesn't matter which.",
            "When you summon a Hologram, draw 1 (once a round).",
            [ab("ally_summoned", draw(1), cond=sub_is("hologram"), per_round=1)])
ch.mark6 = ("Mark of the Silent Name", "The target never hears the shot.",
            "When a Hologram dies, deal 1 to each Locked On enemy.",
            [ab("ally_dies", dmg("all_enemies", 1, with_keyword=LOCKED), cond=sub_is("hologram"))])
ch.item = dict(slug="holo_emitter", name="Holo Emitter", rarity="rare", slots=["unit"],
               text="+1|+0. When summoned: Summon a Phantom Decoy.", power=1, health=0,
               abilities=[ab("on_summon", summon(DECOY))],
               look="a palm-sized white disc projector throwing a small violet hologram of a soldier", arch="swarm")
ch.level_items = level_items(("optic_recon_drone", "Optic Recon Drones", VEST), ("target_painter", "Target Painters", INSIGHT),
                             ("silent_operative", "Silent Operatives", WHET), ("precision_shot", "Precision Shots", THRIFT),
                             ("spectre_gunship", "Spectre Gunships", PULSE))
ch.story = [("Cold Contact", "A warlord in {adventure} has a price on Lyss's head. She would like to discuss it.",
             "The discussion was short. The price was withdrawn."),
            ("Five Shadows", "{adventure} is full of watchers. Lyss needs them to watch the wrong Lyss.",
             "They watched all four wrong ones. The fifth walked straight through."),
            ("Signal Lost", "A Covenant squad went quiet in {adventure}. Lyss goes in alone to find out why.",
             "She brought every one of them back, and left a mark on whoever took them."),
            ("Phantom Legion", "The enemy commander in {adventure} has never been seen. Lyss has seen her now.",
             "One shot. A hundred holograms took the bow.")]
ch.look = ("a lean woman in sleek white and obsidian stealth armour, a narrow violet optical visor, an experimental "
           "precision rifle with a glowing violet scope", "a dark rain-soaked city of steel towers seen from a rooftop")
ch.final_look = "a line of violet light-copies of a white-armoured sniper all aiming at one point in the dark"
ch.star_motif = "a violet crosshair over a narrow visor"
ch.relic_look = "a long rifle scope with a violet lens, light-copies of the scope shimmering around it"

# =====================================================================================================================
# 3. Draxon, the Machine Architect: drones are Linked; at Round End they graft into the strongest machine.
# =====================================================================================================================
DRONE = X + "scrap_drone"
AUTO = [COVENANT, "automaton"]
ch = B.champion("draxon", "Draxon", "The Machine Architect", VW, "an orbital foundry of the Iron Covenant",
                "Draxon hasn't slept in a proper bed in nine years; his exoskeleton rocks him to sleep standing up. "
                "His drones never sleep at all. They fly out, find something useful, and bolt themselves onto "
                "whatever he is building next. Usually that is something enormous.",
                "midrange", ["swarm", "growth"], "intermediate", ["swarm", "empower", "engine"], COVENANT, "gear")
B.form("draxon", "Draxon", 3, 3, 4, [],
       "Round Start: Summon a Scrap Drone. Level up: 5 Grafts.",
       [rs(summon(DRONE))],
       "a stocky engineer in an industrial amber exoskeleton with four slim mechanical arms folded on his back, "
       "welding goggles, a cloud of small modular drones orbiting him",
       level_up=lu("grafts", 5, "draxon_2"))
B.form("draxon_2", "Draxon, Foundry Master", 3, 3, 5, [],
       "Round Start: Summon 2 Scrap Drones. When you Graft, grant the receiver +1|+1. Level up: 16 Grafts.",
       [rs(summon(DRONE, 2)), ab("ally_grafted", perm("event_unit", 1, 1))],
       "the amber-armoured engineer on a gantry, mechanical arms welding a half-built war machine while drones "
       "carry parts in",
       level_up=lu("grafts", 16, "draxon_3"))
B.form("draxon_3", "Draxon, Titan Assembly", 3, 4, 6, ["tough"],
       "Round Start: Summon 2 Scrap Drones. When you Graft, grant the receiver +2|+2 and Overwhelm.",
       [rs(summon(DRONE, 2)), ab("ally_grafted", perm("event_unit", 2, 2), grant("event_unit", "overwhelm"))],
       "the amber-armoured engineer standing in the open palm of a colossal war machine built from hundreds of "
       "drones, its eyes lighting up")
B.unit("scrap_drone", "Scrap Drone", 1, 1, 1, [LINKED], "", [], "common",
       "a small amber drone built from scrap, four rotor blades and a grabbing claw", subtypes=AUTO, token=True)
B.spell("welding_arc", "Welding Arc", 1, "burst", "Grant an ally Linked and +1|+1.",
        [grant("chosen", LINKED), perm("chosen", 1, 1)], "common",
        "a bright blue-white welding arc joining two armour plates", target="ally_unit")
B.unit("assembly_crane", "Assembly Crane", 3, 2, 3, [], "When summoned: Summon 2 Scrap Drones.",
       [ab("on_summon", summon(DRONE, 2))], "common",
       "a walking crane robot with an amber hook, lowering a drone onto a factory line", subtypes=AUTO)
B.unit("servo_hound", "Servo Hound", 2, 2, 2, [LINKED], "When summoned: Grant your strongest other ally +1|+0.",
       [ab("on_summon", perm("strongest_other_ally", 1, 0))], "common",
       "a four-legged robot dog of amber plates and pistons, sensor eye glowing", subtypes=AUTO)
B.spell("spare_part_crate", "Spare Part Crate", 2, "slow", "Summon 2 Scrap Drones. Draw 1.",
        [summon(DRONE, 2), draw(1)], "common", "a military crate bursting open with drone parts and rotor blades")
B.unit("prototype_walker", "Prototype Walker", 4, 3, 5, [], "When you Graft, grant me +1|+0.",
       [ab("ally_grafted", perm("self", 1, 0))], "rare",
       "a half-finished amber bipedal walker with exposed wiring and scaffolding still attached", subtypes=AUTO)
B.spell("rivet_storm", "Rivet Storm", 3, "fast", "Deal damage to an enemy equal to your Automatons.",
        [dmg("chosen", {"subtype_count": "automaton"})], "common",
        "a storm of glowing rivets fired from a dozen drones at once", target="enemy_unit")
B.landmark("drone_bay", "Drone Bay", 2, "Round Start: Summon a Scrap Drone.", [rs(summon(DRONE))], "rare",
           "an open hangar door with amber drones streaming out in a spiral")
B.unit("siege_colossus", "Siege Colossus Mk VII", 7, 7, 7, ["tough"], "When summoned: Summon 2 Scrap Drones.",
       [ab("on_summon", summon(DRONE, 2))], "epic",
       "a colossal amber war machine assembled from interlocking drone parts, smoke stacks on its shoulders",
       subtypes=AUTO)
B.champion_spell("titan_assembly", "Titan Assembly", 5, "slow",
                 "Graft your 3 weakest followers into your strongest ally. Grant it Overwhelm.",
                 [op("repeat", times=3, effects=[op("graft", target="weakest_ally_follower", into="strongest_ally")]),
                  grant("strongest_ally", "overwhelm")],
                 "dozens of drones locking together around a war machine as it grows to titan size")
# support (8)
B.unit("junk_collector", "Junk Collector", 1, 1, 2, ["last_breath"], "Last Breath: Summon a Scrap Drone.",
       [ab("on_death", summon(DRONE))], "common",
       "a scavenger kid in an amber jumpsuit hauling a sack of scrap parts", support=True)
B.unit("calibration_bot", "Calibration Bot", 2, 2, 2, [LINKED], "When summoned: Grant your Automatons +0|+1.",
       [ab("on_summon", perm("all_allies", 0, 1, with_subtype="automaton"))], "common",
       "a small amber robot with a screwdriver arm and tuning-fork antenna", subtypes=AUTO, support=True)
B.unit("field_fabricator", "Field Fabricator", 3, 3, 3, [], "Round End: Summon a Scrap Drone.",
       [re_(summon(DRONE))], "common",
       "a soldier with a backpack 3D printer spitting out a finished drone", support=True)
B.spell("reinforced_chassis", "Reinforced Chassis", 2, "burst", "Grant an ally +2|+3.", [perm("chosen", 2, 3)],
        "common", "heavy amber chassis plates bolting onto a robot frame", target="ally_unit", support=True)
B.spell("magnetic_coupling", "Magnetic Coupling", 1, "burst", "Graft an ally into another ally.",
        [op("graft", target="chosen", into="chosen2")], "common",
        "two machines pulled together by a blue magnetic field, sparks at the seam",
        targets=["ally_unit", "ally_unit"], support=True)
B.landmark("factory_floor", "Factory Floor", 4, "Round Start: Grant your Automatons +1|+1.",
           [rs(perm("all_allies", 1, 1, with_subtype="automaton"))], "rare",
           "a vast amber-lit factory floor of robot arms and conveyor belts", support=True)
B.unit("heavy_loader", "Heavy Loader", 5, 4, 6, [], "When summoned: Grant your Automatons +1|+1.",
       [ab("on_summon", perm("all_allies", 1, 1, with_subtype="automaton"))], "rare",
       "a heavy cargo-loader robot carrying an armour plate the size of a door", subtypes=AUTO, support=True)
B.spell("drone_swarm_order", "Drone Swarm Order", 4, "slow", "Summon 3 Scrap Drones. Grant them +1|+0.",
        [summon(DRONE, 3), perm("all_allies", 1, 0, with_subtype="automaton")], "common",
        "an engineer raising a glowing tablet as a swarm of drones lifts off", support=True)
ch.deck = {X + "draxon": 2, X + "titan_assembly": 2, X + "siege_colossus": 2, X + "welding_arc": 2,
           X + "assembly_crane": 2, X + "servo_hound": 2, X + "spare_part_crate": 2, X + "prototype_walker": 2,
           X + "junk_collector": 2, X + "calibration_bot": 2}
ch.reward_cards = [X + "drone_bay", X + "rivet_storm", X + "field_fabricator"]
ch.stars = {
    1: S("Workshop Ready", "Game Start: Add 2 Grafts toward my level-up. When you summon an Automaton, grant it +0|+1.",
         gs(ctr("grafts", 2)), ab("ally_summoned", perm("event_unit", 0, 1), cond=sub_is("automaton"))),
    2: S("Parts Bin", "Game Start: Gain 1 mana gem and create a Welding Arc in hand.",
         gs(gem(), create(X + "welding_arc"))),
    3: S("Overtime Shift", "Round End: Summon a Scrap Drone.", re_(summon(DRONE))),
    4: S("Load-Bearing Frame", "When you Graft, grant the receiver Tough.",
         ab("ally_grafted", grant("event_unit", "tough"))),
    5: S("Assembly Line", "Round Start: Grant your Automatons +1|+1.",
         rs(perm("all_allies", 1, 1, with_subtype="automaton"))),
    6: S("Titan Protocol", "When you Graft, the receiver deals its Power to the strongest enemy.",
         ab("ally_grafted", dmg("strongest_enemy", {"stat": "power", "of": "event_unit"}), cond=HAS_ENEMY)),
}
ch.sig = ("Amber Servo Rig", 1, 3, ["tough"])
ch.relic = ("Master Blueprint", "When you summon an Automaton, grant it +1|+0.",
            [ab("ally_summoned", perm("event_unit", 1, 0), cond=sub_is("automaton"))])
ch.mark3 = ("Mark of the Architect", "Nothing is finished. Everything is a part.",
            "When you Graft, draw 1 (once a round).", [ab("ally_grafted", draw(1), per_round=1)])
ch.mark6 = ("Mark of the Foundry", "Nine years, and the machine is nearly done.",
            "Round Start: Grant your Linked allies +1|+1.", [rs(perm("all_allies", 1, 1, with_keyword=LINKED))])
ch.item = dict(slug="spare_servo", name="Spare Servo", rarity="rare", slots=["unit"],
               text="+1|+1 and Linked.", power=1, health=1, keywords=[LINKED], abilities=[],
               look="a spare amber servo motor with a coupling cable coiled around it", arch="swarm")
ch.level_items = level_items(("servo_hound", "Servo Hounds", VEST), ("spare_part_crate", "Spare Part Crates", INSIGHT),
                             ("assembly_crane", "Assembly Cranes", WHET), ("welding_arc", "Welding Arcs", THRIFT),
                             ("prototype_walker", "Prototype Walkers", PULSE))
ch.story = [("Salvage Run", "There's a wrecked warship in {adventure}. Draxon wants every bolt of it.",
             "He got every bolt. Some of them are now a very large dog."),
            ("Field Repairs", "The army's walkers are falling apart in {adventure}. Draxon has a better idea.",
             "He rebuilt them mid-battle, out of the enemy's walkers."),
            ("The Big One", "Draxon has drawn something enormous. The only foundry big enough is in {adventure}.",
             "It stood up. Then it kept standing up for quite a while."),
            ("Titan Assembly", "The last stronghold of {adventure} is a mountain of armour. So is Draxon's titan.",
             "Two mountains walked into each other. One walked out.")]
ch.look = ("a stocky engineer in an industrial amber exoskeleton with four slim mechanical arms folded on his back, "
           "welding goggles, modular drones orbiting him", "an orbital foundry of glowing furnaces and gantries")
ch.final_look = "an engineer standing in the palm of a colossal war machine built from hundreds of drones"
ch.star_motif = "an amber gear with a small drone at its centre"
ch.relic_look = "a rolled blueprint glowing with amber machine plans, a small drone perched on it"

# =====================================================================================================================
# 4. Kaela, Skybreaker: every spell is a manoeuvre that gives her Airspeed; at speed she strafes and goes again.
# =====================================================================================================================
SPEED = lambda n=1: stacks("self", MOMENTUM, n)
ch = B.champion("kaela", "Kaela", "Skybreaker", VW, "a carrier deck in the upper atmosphere",
                "Kaela was grounded eleven times for flying too fast. She took that as a list of things to beat. In "
                "cobalt flight armour, two energy pistols on her hips and wings that fold like a knife, she chains "
                "manoeuvre into manoeuvre until the sky itself can't keep up.",
                "tempo", ["spells", "evasion"], "expert", ["spells", "evasion", "assault"], COVENANT, "blade")
B.form("kaela", "Kaela", 3, 2, 3, ["quick_attack"],
       "When you cast a spell: I get 1 Airspeed. Attack: With 3+ Airspeed, deal 1 to every enemy. Level up: "
       "Cast 6 spells.",
       [ab("spell_cast", SPEED()), ab("on_attack", dmg("all_enemies", 1), cond=stacks_at_least(MOMENTUM, 3))],
       "a young woman in lightweight cobalt and silver flight armour with folded propulsion wings, two energy "
       "pistols with cobalt light on her hips, short silver hair whipped by wind",
       level_up=lu("spells_cast", 6, "kaela_2"))
B.form("kaela_2", "Kaela, Afterburner", 3, 3, 4, ["quick_attack", "elusive"],
       "When you cast a spell: I get 1 Airspeed. Attack: Deal 1 to every enemy per 2 Airspeed. Level up: Cast 15 "
       "spells.",
       [ab("spell_cast", SPEED()), ab("on_attack", dmg("all_enemies", {"div": [{"stacks": MOMENTUM}, 2]}))],
       "the cobalt-armoured flier diving through cloud with wings flared and both pistols firing streaks of light",
       level_up=lu("spells_cast", 15, "kaela_3"))
B.form("kaela_3", "Kaela, Atmospheric Collapse", 3, 4, 5, ["quick_attack", "elusive"],
       "When you cast a spell: I get 2 Airspeed. Attack: Deal 1 to every enemy per 2 Airspeed. At 4+, Rally "
       "(once a round).",
       [ab("spell_cast", SPEED(2)), ab("on_attack", dmg("all_enemies", {"div": [{"stacks": MOMENTUM}, 2]})),
        ab("on_attack", rally(), cond=stacks_at_least(MOMENTUM, 4), per_round=1)],
       "the cobalt-armoured flier breaking the sound barrier straight down, a ring of shattered cloud and lightning "
       "behind her, the sky collapsing in her wake")
B.spell("thruster_burst", "Thruster Burst", 1, "burst", "Grant an ally Quick Attack and +1|+0 this round.",
        [grant("chosen", "quick_attack", "round"), temp("chosen", 1, 0)], "common",
        "twin cobalt thrusters igniting on a flier's back", target="ally_unit")
B.spell("barrel_roll", "Barrel Roll", 1, "burst", "Grant an ally Elusive this round. Draw 1.",
        [grant("chosen", "elusive", "round"), draw(1)], "common",
        "a flier corkscrewing through a stream of tracer fire", target="ally_unit")
B.spell("twin_pistols", "Twin Pistol Volley", 2, "fast", "Deal 2 to an enemy and 1 to another enemy.",
        [dmg("chosen", 2), dmg("chosen2", 1)], "common",
        "two cobalt energy pistols firing crossing streaks of light", targets=["enemy_unit", "enemy_unit"])
B.spell("strafing_run", "Strafing Run", 3, "fast", "Deal 1 to every enemy. Grant your allies +1|+0 this round.",
        [dmg("all_enemies", 1), temp("all_allies", 1, 0)], "common",
        "a line of cobalt pistol shots stitching across an enemy trench from above")
B.unit("jet_wing_cadet", "Jet Wing Cadet", 2, 2, 3, [], "When you cast a spell: Grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "common",
       "an eager flight cadet in a cobalt practice suit, wings half open, grinning")
B.unit("sky_lancer", "Sky Lancer", 4, 4, 3, ["elusive"], "When summoned: Create a Thruster Burst in hand.",
       [ab("on_summon", create(X + "thruster_burst"))], "common",
       "a cobalt-armoured flier with a long energy lance, wings spread against the sun")
B.landmark("launch_rail", "Launch Rail", 3, "Round Start: Create a Fleeting Thruster Burst in hand.",
           [rs(create(X + "thruster_burst", fleeting=True))], "rare",
           "a magnetic launch rail on a carrier deck, cobalt lights racing along it")
B.unit("stormwing_interceptor", "Stormwing Interceptor", 6, 5, 5, ["elusive", "quick_attack"],
       "When you cast a spell: Grant me +1|+0 this round.", [ab("spell_cast", temp("self", 1, 0))], "epic",
       "a sleek cobalt interceptor craft with swept wings tearing through a storm cloud")
B.champion_spell("atmospheric_collapse", "Atmospheric Collapse", 5, "slow",
                 "Deal 2 to every enemy. Give your champions 3 Airspeed. Rally.",
                 [dmg("all_enemies", 2), stacks("ally_champions", MOMENTUM, 3), rally()],
                 "a sonic boom ring flattening clouds and soldiers below a diving cobalt flier")
# support (8)
B.unit("flight_mechanic", "Flight Mechanic", 1, 1, 2, [], "When summoned: Create a Barrel Roll in hand.",
       [ab("on_summon", create(X + "barrel_roll"))], "common",
       "a deck mechanic tightening a bolt on a folded flight wing", support=True)
B.spell("afterburn", "Afterburn", 2, "burst", "Grant an ally +2|+0 this round. Draw 1.",
        [temp("chosen", 2, 0), draw(1)], "common", "an afterburner flaring blue-white behind a flier",
        target="ally_unit", support=True)
B.unit("wingmate", "Wingmate", 3, 3, 2, ["elusive"], "When you cast a spell: Grant me +0|+1.",
       [ab("spell_cast", perm("self", 0, 1))], "common",
       "a second flier in silver armour flying tight on a leader's wing", support=True)
B.spell("evasive_loop", "Evasive Loop", 2, "fast", "Grant an ally Barrier and Elusive this round.",
        [grant("chosen", "barrier", "round"), grant("chosen", "elusive", "round")], "common",
        "a flier pulling a tight loop as missiles overshoot", target="ally_unit", support=True)
B.spell("air_superiority", "Air Superiority", 5, "slow", "Grant your allies Elusive and +2|+0 this round.",
        [grant("all_allies", "elusive", "round"), temp("all_allies", 2, 0)], "rare",
        "a squadron of cobalt fliers in formation above burning clouds", support=True)
B.spell("tracer_rounds", "Tracer Rounds", 1, "burst", "Deal 2 to an enemy. Give your champions 1 Airspeed.",
        [dmg("chosen", 2), stacks("ally_champions", MOMENTUM, 1)], "common",
        "a short burst of glowing cobalt tracer rounds", target="enemy_unit", support=True)
B.unit("hangar_crew", "Hangar Crew", 2, 2, 3, [], "Round Start: Create a Fleeting Barrel Roll in hand.",
       [rs(create(X + "barrel_roll", fleeting=True))], "common",
       "a hangar crew waving glowing batons to guide a flier off the deck", support=True)
B.unit("dive_bomber", "Dive Bomber", 4, 4, 3, ["elusive"], "When I attack: Deal 1 to every enemy.",
       [ab("on_attack", dmg("all_enemies", 1))], "rare",
       "a heavy cobalt flier diving with bombs falling from its wing racks", support=True)
ch.deck = {X + "kaela": 2, X + "atmospheric_collapse": 2, X + "stormwing_interceptor": 2, X + "thruster_burst": 2,
           X + "barrel_roll": 2, X + "twin_pistols": 2, X + "jet_wing_cadet": 2, X + "sky_lancer": 2,
           X + "tracer_rounds": 2, X + "flight_mechanic": 2}
ch.reward_cards = [X + "strafing_run", X + "launch_rail", X + "evasive_loop"]
FIRST_SPELL = cmp(C("spells_cast_round"), "==", 1)
ch.stars = {
    1: S("Preflight Check", "Game Start: Add 2 spells toward my level-up. Your first spell each round gives your "
                            "champions 1 Airspeed.",
         gs(ctr("spells_cast", 2)), ab("spell_cast", stacks("ally_champions", MOMENTUM, 1), cond=FIRST_SPELL)),
    2: S("Fuel Pod", "Game Start: Gain 1 mana gem and create a Thruster Burst in hand.",
         gs(gem(), create(X + "thruster_burst"))),
    3: S("Slipstream", "When you cast a spell, give your champions 1 Airspeed.",
         ab("spell_cast", stacks("ally_champions", MOMENTUM, 1))),
    4: S("Sonic Strafe", "When your champion attacks, it deals its Airspeed to the strongest enemy.",
         ab("ally_attacks", dmg("strongest_enemy", {"stacks": MOMENTUM, "of": "event_unit"}), cond=[CHAMP, HAS_ENEMY])),
    5: S("Squadron Tempo", "When you cast a spell, grant your Quick Attack allies +1|+0 this round.",
         ab("spell_cast", temp("all_allies", 1, 0, with_keyword="quick_attack"))),
    6: S("Breaking the Sky", "Round Start: Give your champions 3 Airspeed and Double Attack this round.",
         rs(stacks("ally_champions", MOMENTUM, 3), grant("ally_champions", "double_attack", "round"))),
}
ch.sig = ("Cobalt Propulsion Wings", 1, 1, ["elusive"])
ch.relic = ("Twin Pistol Holster", "When you cast your second spell in a round, give your champions 2 Airspeed.",
            [ab("spell_cast", stacks("ally_champions", MOMENTUM, 2), cond=cmp(C("spells_cast_round"), "==", 2))])
ch.mark3 = ("Mark of the Skybreaker", "Grounded eleven times. Caught never.",
            "When your champion attacks with 3+ Airspeed, draw 1 (once a round).",
            [ab("ally_attacks", draw(1), cond=[CHAMP, cond("event_unit_has_stacks", keyword=MOMENTUM, value=3)],
                per_round=1)])
ch.mark6 = ("Mark of the Sound Barrier", "You hear her after she has gone.",
            "Round Start: Create a Fleeting Thruster Burst in hand.", [rs(create(X + "thruster_burst", fleeting=True))])
ch.item = dict(slug="afterburner_jets", name="Afterburner Jets", rarity="rare", slots=["unit"],
               text="+1|+0. Attack: I get 2 Airspeed.", power=1, health=0,
               abilities=[ab("on_attack", stacks("self", MOMENTUM, 2))],
               look="a pair of compact cobalt jet thrusters with blue flame at the nozzles", arch="spells")
ch.level_items = level_items(("jet_wing_cadet", "Jet Wing Cadets", VEST), ("barrel_roll", "Barrel Rolls", INSIGHT),
                             ("sky_lancer", "Sky Lancers", WHET), ("twin_pistols", "Twin Pistol Volleys", THRIFT),
                             ("stormwing_interceptor", "Stormwing Interceptors", PULSE))
ch.story = [("Twelfth Grounding", "Command grounded Kaela again. The trouble in {adventure} didn't wait for the paperwork.",
             "She was back before the paperwork. Nobody filed it."),
            ("Faster Than Light Fire", "{adventure} has the thickest flak in the war. Kaela wants to see how thick.",
             "Not thick enough."),
            ("Wingmates", "A cadet squadron is lost over {adventure}. Kaela flies in to lead them out.",
             "She led them out at a speed they will be telling their grandchildren about."),
            ("Atmospheric Collapse", "The enemy fortress in {adventure} floats above the storm. Kaela goes over it.",
             "Then she came straight down. The storm came with her.")]
ch.look = ("a young woman in lightweight cobalt and silver flight armour with folded propulsion wings, two energy "
           "pistols with cobalt light, short silver hair", "a carrier deck above a sea of storm clouds at sunrise")
ch.final_look = "a cobalt flier diving straight down through a ring of shattered cloud and lightning"
ch.star_motif = "a cobalt wing crossed with two pistol barrels"
ch.relic_look = "a worn leather double holster with two cobalt energy pistols humming with light"

# =====================================================================================================================
# 5. Orion, the Gravity Warden: Weighted enemies sink, stall and finally fall into the Event Horizon.
# =====================================================================================================================
def WEIGH(t, n=1):
    """Give Weighted; every stack given counts toward Orion's level-up (count_as counts one per unit reached)."""
    one = stacks(t, WEIGHTED, n, count_as="weight_given")
    return one if n == 1 else op("sequence", effects=[one, ctr("weight_given", n - 1)])
ch = B.champion("orion", "Orion", "The Gravity Warden", VW, "a gravity observatory at the edge of a black hole",
                "Orion keeps the Covenant's most dangerous experiment strapped to his arm: a gravity lens that can "
                "make a soldier weigh as much as a battleship. He is calm, patient and very polite. He has to be. "
                "When he loses his temper, the floor goes with it.",
                "control", ["removal", "defence"], "expert", ["lockdown", "removal", "bulwark"], COVENANT, "spiral")
B.form("orion", "Orion", 4, 3, 5, [],
       "Round Start: Give the strongest enemy 1 Weighted. Enemy attackers get 1 Weighted. Level up: Give 8 "
       "Weighted.",
       [rs(WEIGH("strongest_enemy"), cond=HAS_ENEMY), ab("enemy_attacks", WEIGH("event_unit"))],
       "a tall composed man in advanced graphite armour with emerald gravity coils at the joints, a heavy "
       "ring-shaped gravity projector on his right arm bending the light around it",
       level_up=lu("weight_given", 8, "orion_2"))
B.form("orion_2", "Orion, Singularity Keeper", 4, 4, 6, [],
       "Round Start: Give every enemy 1 Weighted. Enemy attackers get 1 Weighted. Level up: Give 20 Weighted.",
       [rs(WEIGH("all_enemies"), cond=HAS_ENEMY), ab("enemy_attacks", WEIGH("event_unit"))],
       "the graphite-armoured warden holding a small emerald singularity above his palm, rubble floating around him",
       level_up=lu("weight_given", 20, "orion_3"))
B.form("orion_3", "Orion, Event Horizon", 4, 5, 7, ["tough"],
       "Round Start: Give every enemy 1 Weighted. Enemy attackers get 1 Weighted. Round End: Kill each enemy "
       "with 0 Power.",
       [rs(WEIGH("all_enemies"), cond=HAS_ENEMY), ab("enemy_attacks", WEIGH("event_unit")),
        re_(op("kill", target="all_enemies", max_power=0))],
       "the graphite-armoured warden standing before a vast emerald-rimmed black sphere that swallows the "
       "battlefield's light, enemies falling into it")
B.spell("grav_anchor", "Grav Anchor", 1, "burst", "Give an enemy 2 Weighted.", [WEIGH("chosen", 2)], "common",
        "a glowing emerald anchor of force slamming down onto an armoured soldier", target="enemy_unit")
B.spell("compression_field", "Compression Field", 3, "slow", "Give every enemy 1 Weighted. Draw 1.",
        [WEIGH("all_enemies"), draw(1)], "rare",
        "an emerald dome of bent space pressing a whole squad to their knees")
B.spell("gravity_lens", "Gravity Lens", 3, "fast", "Give the strongest enemy 2 Weighted. Deal 2 to the weakest enemy.",
        [WEIGH("strongest_enemy", 2), dmg("weakest_enemy", 2)], "rare",
        "a twisting emerald lens of gravity bending two enemy soldiers towards the ground")
B.unit("warden_sentinel", "Warden Sentinel", 3, 2, 5, [], "When summoned: Give the strongest enemy 1 Weighted.",
       [ab("on_summon", WEIGH("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a graphite-armoured guard with an emerald field projector on a tall staff")
B.unit("mass_driver", "Mass Driver", 4, 4, 4, [], "When I strike a unit: Give it 1 Weighted.",
       [ab("on_strike_unit", WEIGH("event_unit"))], "common",
       "a soldier carrying a rail cannon that fires shots wrapped in emerald gravity")
B.landmark("anomaly_well", "Anomaly Well", 3, "Round Start: Give a random enemy 1 Weighted.",
           [rs(WEIGH("random_enemy"), cond=HAS_ENEMY)], "rare",
           "a crater where the air bends inward around a tiny floating emerald point")
B.spell("crushing_pull", "Crushing Pull", 3, "fast", "Give an enemy 1 Weighted, then deal 2 plus 2 per Weighted it has.",
        [WEIGH("chosen"), dmg("chosen", {"add": [2, {"mul": [2, {"stacks": WEIGHTED, "of": "chosen"}]}]})], "common",
        "an armoured enemy crumpling into the floor under an invisible emerald weight", target="enemy_unit")
B.unit("graviton_engine", "Graviton Siege Engine", 7, 6, 8, [], "When summoned: Give every enemy 1 Weighted.",
       [ab("on_summon", WEIGH("all_enemies"))], "epic",
       "a massive graphite siege engine with an emerald ring generator, pulling stones out of the ground")
B.champion_spell("event_horizon", "Event Horizon", 6, "slow",
                 "Give every enemy 2 Weighted. Then kill each enemy with 0 Power.",
                 [WEIGH("all_enemies", 2), op("kill", target="all_enemies", max_power=0)],
                 "a black sphere with an emerald rim opening over a battlefield and swallowing the light")
# support (8)
B.unit("field_surveyor", "Field Surveyor", 1, 1, 2, [], "When summoned: Give the weakest enemy 1 Weighted.",
       [ab("on_summon", WEIGH("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a surveyor with an emerald gravimeter on a tripod", support=True)
B.spell("gravity_grenade", "Gravity Grenade", 2, "burst", "Deal 2 to an enemy and give it 1 Weighted.",
        [dmg("chosen", 2), WEIGH("chosen")], "common", "a small glowing emerald orb bursting into a swirl of bending light",
        target="enemy_unit", support=True)
B.unit("tether_drone", "Tether Drone", 2, 2, 2, [], "Round End: Give the strongest enemy 1 Weighted.",
       [re_(WEIGH("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a small graphite drone trailing an emerald tether beam", support=True)
B.unit("graviton_shieldbearer", "Graviton Shieldbearer", 3, 2, 6, ["tough"], "", [], "common",
       "a soldier with a shield that bends incoming bullets into a ring around it", support=True)
B.spell("inertia_lock", "Inertia Lock", 3, "fast", "Stun an enemy and give it 1 Weighted.",
        [stun("chosen"), WEIGH("chosen")], "rare", "an enemy frozen mid-stride in an emerald field",
        target="enemy_unit", support=True)
B.spell("orbital_survey", "Orbital Survey", 2, "slow", "Draw 1. Give the strongest enemy 1 Weighted.",
        [draw(1), WEIGH("strongest_enemy")], "common", "a satellite mapping a battlefield's gravity in emerald lines",
        support=True)
B.unit("hammer_squad", "Gravity Hammer Squad", 5, 5, 5, [], "When I strike a unit: Give it 2 Weighted.",
       [ab("on_strike_unit", WEIGH("event_unit", 2))], "rare",
       "three soldiers with emerald-glowing war hammers bringing them down together", support=True)
B.spell("collapse_point", "Collapse Point", 5, "slow", "Kill each enemy with 1 or less Power.",
        [op("kill", target="all_enemies", max_power=1)], "rare",
        "the floor of a battlefield caving inward to a single emerald point", support=True)
ch.deck = {X + "orion": 2, X + "event_horizon": 2, X + "graviton_engine": 2, X + "grav_anchor": 2,
           X + "warden_sentinel": 2, X + "mass_driver": 2, X + "crushing_pull": 2, X + "compression_field": 2,
           X + "field_surveyor": 2, X + "gravity_grenade": 2}
ch.reward_cards = [X + "gravity_lens", X + "anomaly_well", X + "collapse_point"]
ch.stars = {
    1: S("Calibrated Lens", "Game Start: Add 3 Weighted toward my level-up. When you summon an ally, give the weakest "
                            "enemy 1 Weighted.",
         gs(ctr("weight_given", 3)), ab("ally_summoned", WEIGH("weakest_enemy"), cond=HAS_ENEMY)),
    2: S("Field Ballast", "Game Start: Gain 1 mana gem and create a Grav Anchor in hand.",
         gs(gem(), create(X + "grav_anchor"))),
    3: S("Pressure Well", "Round End: Give every enemy 1 Weighted.", re_(WEIGH("all_enemies"))),
    4: S("Dead Weight", "Round Start: Stun each enemy with 1 or less Power.",
         rs(stun("all_enemies", max_power=1))),
    5: S("Anchored Line", "When an enemy attacks, grant your allies +0|+1.",
         ab("enemy_attacks", perm("all_allies", 0, 1))),
    6: S("The Horizon Closes", "Round End: Kill each enemy with 0 Power.",
         re_(op("kill", target="all_enemies", max_power=0))),
}
ch.sig = ("Emerald Graviton Lance", 2, 2, ["challenger"])
ch.relic = ("Pocket Singularity", "Round Start: Give the weakest enemy 1 Weighted. Draw 1 if every enemy has some.",
            [rs(WEIGH("weakest_enemy"), cond=HAS_ENEMY)])
ch.mark3 = ("Mark of the Heavy Sky", "He is very polite. The floor is not.",
            "When an enemy attacks, draw 1 (once a round).", [ab("enemy_attacks", draw(1), per_round=1)])
ch.mark6 = ("Mark of the Gravity Warden", "Nothing comes back. Not even the light.",
            "Round Start: Give every enemy 1 Weighted.", [rs(WEIGH("all_enemies"))])
ch.item = dict(slug="graviton_coil", name="Graviton Coil", rarity="rare", slots=["unit"],
               text="+0|+2. When I strike a unit, give it 1 Weighted.", power=0, health=2,
               abilities=[ab("on_strike_unit", WEIGH("event_unit"))],
               look="a coil of graphite wire wrapped around a tiny emerald sphere that bends the light", arch="lockdown")
ch.level_items = level_items(("warden_sentinel", "Warden Sentinels", VEST), ("grav_anchor", "Grav Anchors", INSIGHT),
                             ("mass_driver", "Mass Drivers", WHET), ("crushing_pull", "Crushing Pulls", THRIFT),
                             ("graviton_engine", "Graviton Siege Engines", PULSE))
ch.story = [("Heavy Air", "The enemy charge across {adventure} is too fast to stop. Orion makes it heavier.",
             "The charge became a crawl, and then a very polite surrender."),
            ("Lens Calibration", "Orion's gravity lens is drifting. The anomaly in {adventure} can recalibrate it, or "
                                 "swallow him.", "It recalibrated. He thanked it."),
            ("Weight of Command", "A Covenant general wants Orion's lens for a weapon. The test site is {adventure}.",
             "Orion ran the test himself. The general has asked for a different job."),
            ("Event Horizon", "Something in {adventure} is falling into a black hole. Orion is going in to stop it.",
             "He stopped it at the edge, and let the enemy fall instead.")]
ch.look = ("a tall composed man in advanced graphite armour with emerald gravity coils at the joints, a ring-shaped "
           "gravity projector on his arm bending the light", "an observatory at the edge of a black hole")
ch.final_look = "an armoured warden before a vast emerald-rimmed black sphere swallowing a battlefield's light"
ch.star_motif = "an emerald ring around a black point, light bending into it"
ch.relic_look = "a tiny black singularity held in an emerald glass sphere on a graphite stand"
