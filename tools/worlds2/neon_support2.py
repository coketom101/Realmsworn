"""Neon Verge support cards, second four per champion (Thomas, 2026-12-07: eight support cards for every champion).
Each card names something of its champion's plan (keyword, subtype, token or counter) so tools/kit_audit.py sees it fit."""
from worlds2.build import k, ab
from worlds2.neon import (SET as W, support, HACKED, BACKDOOR, OVERCLOCK, SYNC, INSTALL, LAUNCH, PATCH, UPLINK, GETAWAY,
                          HYPE, SENTRY, PAYLOAD, hack, install, infect, hype_allies, sync_all, ENEMY_UP)
from star_rewrite import dmg, heal, buff, temp, kw, tkw, draw, summon, stun, N

# ---------------------------------------------------------------------------------------------------- Juno (Backdoor)
B = support("juno")
B.unit("signal_jammer", "Signal Jammer", 1, 1, 2, [BACKDOOR], "When summoned: Hack the weakest enemy.",
       [ab("on_summon", hack("weakest_enemy"), cond=ENEMY_UP)], "common", ["netrunner"],
       "a teenage netrunner holding a home-made jamming box with a bent antenna on a crowded subway platform")
B.spell("ghost_login", "Ghost Login", 2, "burst", "Hack the strongest enemy. Draw 1.",
        hack("strongest_enemy") + [draw(1)], "common",
        "a login screen flickering green as a ghost-shaped cursor slips past the password box")
B.unit("rooftop_rigger", "Rooftop Rigger", 3, 3, 3, [], "Round Start: Hack the strongest enemy.",
       [ab("round_start", hack("strongest_enemy"), cond=ENEMY_UP)], "rare", ["netrunner"],
       "a netrunner rigging a satellite dish on a rain-swept rooftop, cables running down into the dark")
B.landmark("abandoned_server", "Abandoned Server Room", 2, "Round Start: Grant your Netrunners +1|+0 this round.",
           [ab("round_start", [temp("all_allies", 1, 0, with_subtype="netrunner")])], "rare",
           "a flooded basement server room where a few forgotten racks still blink blue in the water")

# ---------------------------------------------------------------------------------------------------- Brakka (Overclock)
B = support("brakka")
B.unit("cage_scrapper", "Cage Scrapper", 2, 3, 2, [OVERCLOCK], "", [], "common", ["cyborg"],
       "a scrappy cyborg brawler with mismatched chrome fists bouncing on her toes in a fight pit")
B.spell("adrenal_shot", "Adrenal Shot", 1, "burst", "Grant an ally +2|+0 and Regeneration this round.",
        [temp("chosen", 2, 0), tkw("chosen", "regeneration")], "common",
        "a glowing red auto-injector jabbed into a chrome shoulder port, steam hissing out", target="ally_unit")
B.unit("pit_headliner", "Pit Headliner", 4, 4, 5, [OVERCLOCK, "regeneration"],
       "When summoned: Grant your other Cyborgs +1|+0.",
       [ab("on_summon", [buff("other_allies", 1, 0, with_subtype="cyborg")])], "rare", ["cyborg"],
       "a grinning chrome-armed fighter raising both fists to a roaring crowd under pit floodlights")
B.spell("piston_overload", "Piston Overload", 2, "fast", "Grant your allies with Overclock +2|+1 this round.",
        [temp("all_allies", 2, 1, with_keyword=OVERCLOCK)], "rare",
        "chrome pistons glowing red hot and venting jets of white steam in a dark garage")

# ---------------------------------------------------------------------------------------------------- Nyx (Sync)
B = support("nyx")
B.unit("mirror_doll", "Mirror Doll", 1, 1, 1, [SYNC], "When summoned: Grant your other Sync allies +0|+1.",
       [ab("on_summon", [buff("other_allies", 0, 1, with_keyword=SYNC)])], "common", ["synth"],
       "a small porcelain android doll with mirrored eyes sitting on a factory conveyor belt")
B.spell("handshake_protocol", "Handshake Protocol", 1, "burst", "Your Sync allies copy your strongest Sync ally. Draw 1.",
        sync_all() + [draw(1)], "common", "two android hands touching fingertips as violet light passes between them")
B.unit("shell_android", "Shell Android", 4, 3, 6, [SYNC, "tough"], "", [], "rare", ["synth"],
       "a tall android with a hollow translucent shell body standing in a row of empty charging pods")
B.spell("factory_line", "Factory Line", 3, "slow", "Grant your Synths +1|+1.",
        [buff("all_allies", 1, 1, with_subtype="synth")], "rare",
        "a long assembly line of identical android bodies waking up one after another under white lights")

# ---------------------------------------------------------------------------------------------------- Ines (Install)
B = support("ines")
B.unit("nurse_unit", "Nurse Unit", 2, 1, 4, [INSTALL], "", [], "common", ["cyborg"],
       "a calm cyborg nurse with a chrome arm holding a tray of glowing implants in a cramped clinic")
B.spell("spare_parts_kit", "Spare Parts Kit", 1, "burst", "Install. Heal an ally 3.", install() + [heal("chosen", 3)],
        "common", "an open toolbox of spare chrome fingers, glowing chips and bandages on a clinic table",
        target="ally_unit")
B.unit("chrome_surgeon", "Chrome Surgeon", 4, 3, 5, [INSTALL], "When summoned: Install again.",
       [ab("on_summon", install())], "rare", ["cyborg"],
       "a masked surgeon with six thin mechanical arms working by the light of a single surgical lamp")
B.landmark("recovery_ward", "Recovery Ward", 3, "Round Start: Heal all allies 1. Install.",
           [ab("round_start", [heal("all_allies", 1)] + install())], "rare",
           "a quiet hospital ward of capsule beds glowing soft cyan, patients asleep with new chrome limbs")

# ---------------------------------------------------------------------------------------------------- Halden (Patch, Launch)
B = support("halden")
B.unit("assembly_arm", "Assembly Arm", 2, 1, 3, [LAUNCH], "", [], "common", ["construct"],
       "a yellow robotic assembly arm on wheels holding a half-built delivery robot")
B.spell("firmware_update", "Firmware Update", 2, "burst", "Grant your allies with Patch +1|+1.",
        [buff("all_allies", 1, 1, with_keyword=PATCH)], "common",
        "a progress bar glowing over a row of little robots standing still while their eyes blink green")
B.unit("quality_inspector", "Quality Inspector", 3, 3, 3, [], "Round Start: Grant your Constructs +1|+0 this round.",
       [ab("round_start", [temp("all_allies", 1, 0, with_subtype="construct")])], "rare", ["construct"],
       "a boxy inspection robot with a clipboard screen scanning a line of new mechs with a red laser")
B.spell("mass_production", "Mass Production", 5, "slow", "Summon three Courier Bots Mk I.",
        [summon(k("courier_bot_1"), 3)], "epic",
        "a factory floor where hundreds of identical delivery robots roll out of a glowing gate")

# ---------------------------------------------------------------------------------------------------- Ozzie (Uplink)
B = support("ozzie")
B.unit("nano_drone", "Nano Drone", 1, 1, 1, [UPLINK], "When summoned: Grant your other Drones +0|+1.",
       [ab("on_summon", [buff("other_allies", 0, 1, with_subtype="drone")])], "common", ["drone"],
       "a drone no bigger than a bee hovering over a fingertip, its tiny rotor blurred")
B.spell("formation_flight", "Formation Flight", 2, "burst", "Grant your Drones +2|+1 this round.",
        [temp("all_allies", 2, 1, with_subtype="drone")], "common",
        "a cloud of drones snapping into a tight arrow formation above a neon street")
B.unit("relay_drone", "Relay Drone", 3, 2, 3, [UPLINK], "When summoned: Summon a Scout Drone.",
       [ab("on_summon", [summon(k("scout_drone"))])], "rare", ["drone"],
       "a wide drone with a dish on its back carrying a smaller drone tucked underneath")
B.landmark("rooftop_launchpad", "Rooftop Launchpad", 3, "Round Start: Summon a Scout Drone.",
           [ab("round_start", [summon(k("scout_drone"))])], "rare",
           "a painted launch pad on a skyscraper roof with drones lifting off into the rain")

# ---------------------------------------------------------------------------------------------------- Kaz (Getaway)
B = support("kaz")
B.unit("lookout_kid", "Lookout Kid", 1, 2, 1, [GETAWAY], "", [], "common", ["cyborg"],
       "a kid with a chrome eye on a hoverboard keeping watch at the end of a neon alley")
B.spell("smash_and_grab", "Smash and Grab", 1, "fast", "Grant an ally +2|+0 and Getaway this round.",
        [temp("chosen", 2, 0), tkw("chosen", GETAWAY)], "common",
        "a shattered shop window and a gloved hand grabbing a glowing chip from the display", target="ally_unit")
B.unit("getaway_van", "Getaway Van", 4, 4, 4, [GETAWAY, "overwhelm"], "", [], "rare", ["cyborg"],
       "a battered armoured van with neon underglow screeching around a corner in the rain")
B.spell("floor_it", "Floor It", 1, "burst", "Grant your allies with Getaway Quick Attack this round.",
        [tkw("all_allies", "quick_attack", with_keyword=GETAWAY)], "rare",
        "a boot slamming an accelerator pedal, the dashboard needles jumping into the red")

# ---------------------------------------------------------------------------------------------------- Lumen (Hype)
B = support("lumen")
B.unit("glowstick_raver", "Glowstick Raver", 1, 2, 2, [HYPE], "", [], "common", ["synth"],
       "a synthetic raver waving glowing sticks in a crowd under pink and cyan lasers")
B.spell("spotlight_moment", "Spotlight Moment", 1, "burst", "Give your allies with Hype 2 Hype.", [hype_allies(2)],
        "common", "a single white spotlight hitting the centre of a dark stage as the crowd goes quiet")
B.unit("encore_dancer", "Encore Dancer", 3, 3, 3, [HYPE], "When summoned: Give your other allies with Hype 1 Hype.",
       [ab("on_summon", [hype_allies(1)])], "rare", ["synth"],
       "an android dancer leaping mid-spin in a costume of moving light, confetti frozen in the air")
B.landmark("rooftop_rave", "Rooftop Rave", 2, "Round Start: Give your allies with Hype 1 Hype.",
           [ab("round_start", [hype_allies(1)])], "rare",
           "a crowded rooftop party under hologram fireworks with a DJ booth glowing at the edge")

# ---------------------------------------------------------------------------------------------------- Warden-77 (Sentry)
B = support("warden")
B.unit("tripwire_drone", "Tripwire Drone", 1, 1, 3, [SENTRY], "", [], "common", ["construct"],
       "a small security drone stretching a glowing red laser tripwire across a corridor")
B.spell("lockdown_order", "Lockdown Order", 2, "burst", "Stun an enemy. Your Constructs get +0|+2 this round.",
        [stun("chosen"), temp("all_allies", 0, 2, with_subtype="construct")], "common",
        "steel shutters slamming down across a neon shopfront as red warning lights spin", target="enemy_unit")
B.unit("turret_nest", "Turret Nest", 4, 2, 7, [SENTRY, "tough"], "When summoned: Grant your other allies with Sentry +1|+1.",
       [ab("on_summon", [buff("other_allies", 1, 1, with_keyword=SENTRY)])], "rare", ["construct"],
       "a cluster of automated turrets bolted around a concrete pillar, their red eyes all turning at once")
B.landmark("watch_post", "Checkpoint Watch Post", 2, "Round Start: Grant your allies with Sentry +1|+0 this round.",
           [ab("round_start", [temp("all_allies", 1, 0, with_keyword=SENTRY)])], "rare",
           "a corporate checkpoint booth with barrier arms and floodlights cutting through the rain")

# ---------------------------------------------------------------------------------------------------- Sev (Virus, Payload)
B = support("sev")
B.unit("infected_mule", "Infected Mule", 2, 2, 3, [PAYLOAD], "", [], "common", ["netrunner"],
       "a nervous data mule with glowing green veins of code crawling up his neck")
B.spell("zero_hour_exploit", "Zero-Hour Exploit", 1, "burst", "Give an enemy Virus. Draw 1.",
        infect("chosen") + [draw(1)], "common",
        "a green worm of glowing code slipping through a crack in a corporate firewall", target="enemy_unit")
B.unit("zombie_server", "Zombie Server", 4, 4, 4, [PAYLOAD, "tough"], "", [], "rare", ["netrunner"],
       "a hulking server rack on robot legs, its screens all showing the same grinning green skull")
B.spell("pandemic", "Pandemic", 3, "slow", "Give all enemies Virus.", infect("all_enemies", N("enemies")), "epic",
        "a city map glowing green as an infection spreads street by street from a single point")
