"""Neon Verge set extras: general reward cards, set adventure powers, set relics, subtype items, foes, the set's
adventure, its Journey pictures, its music and its codex lore. Everything lands on neon.SET; the shared tools read it
through tools/worlds2/build.py (set_field, table) so no shared file holds Neon Verge rows of its own."""
from worlds2.build import k, ab
from worlds2.neon import (SET as W, HACKED, BACKDOOR, OVERCLOCK, SYNC, INSTALL, PATCH, LAUNCH, UPLINK, GETAWAY, HYPE,
                          SENTRY, VIRUS, PAYLOAD, hack, install, infect, hype_allies, sync_all, ENEMY_UP, UNIT, SPELL)
from star_rewrite import (A, GS, RS, RE, dmg, heal, buff, temp, kw, tkw, draw, summon, create, op, N, cmp, card_sub,
                          has_kw)


def kw_syn(keyword, n=2):
    return {"deck": keyword, "at_least": n, "times": 3}


def sub_syn(sub, n=3):
    return {"deck": sub, "at_least": n, "times": 3}


DRONES = {"subtype_count": "drone"}

# ============================================================================================ general reward cards
W.g_unit("neon_hustler", "Neon Hustler", 1, 2, 1, [GETAWAY], "", [], "common", ["cyborg"],
         "a grinning street hustler in a glowing jacket sprinting away through a crowded neon market with a stolen chip")
W.g_unit("data_thief", "Data Thief", 2, 2, 2, [BACKDOOR], "", [], "common", ["netrunner"],
         "a hooded girl jacked into a corporate wall socket by a cable, streams of stolen data spilling into her visor")
W.g_unit("corp_enforcer", "Corp Enforcer", 3, 3, 4, [OVERCLOCK], "", [], "common", ["cyborg"],
         "a corporate security enforcer with a chrome jaw and glowing red arm pistons stepping out of an armoured van")
W.g_unit("android_bartender", "Android Bartender", 2, 1, 3, [SYNC], "When summoned: Grant your other Sync allies +1|+1.",
         [ab("on_summon", [buff("other_allies", 1, 1, with_keyword=SYNC)])], "common", ["synth"],
         "a calm android bartender with a porcelain face polishing a glass behind a neon-lit bar counter")
W.g_unit("ripperdoc", "Back-Alley Ripperdoc", 3, 2, 4, [INSTALL], "", [], "rare", ["cyborg"],
         "a ripperdoc with six mechanical arms and a magnifying monocle working on a patient in a cramped neon clinic")
W.g_unit("vending_bot", "Vending Bot", 1, 1, 2, [], "When summoned: Create a Black Market Ware in hand.",
         [ab("on_summon", [create(k("black_market_ware"))])], "common", ["construct"],
         "a battered vending machine on little treads rolling down an alley, its screen flashing a sale price")
W.g_unit("camera_drone", "Camera Drone", 1, 1, 2, [UPLINK], "When summoned: Grant your other Drones +1|+0.",
         [ab("on_summon", [buff("other_allies", 1, 0, with_subtype="drone")])], "common", ["drone"],
         "a small camera drone with a big glass eye hovering over a rainy street, its red record light blinking")
W.g_unit("holo_streamer", "Holo Streamer", 2, 2, 2, [HYPE], "When summoned: Give your other allies with Hype 1 Hype.",
         [ab("on_summon", [hype_allies(1)])], "common", ["synth"],
         "a cheerful synthetic streamer surrounded by floating hologram chat windows and heart emojis on a rooftop stage")
W.g_unit("sentry_gun", "Sentry Gun", 2, 1, 4, [SENTRY], "", [], "common", ["construct"],
         "a squat tripod sentry gun with a glowing red sensor eye guarding a corporate loading dock")
W.g_unit("virus_courier", "Virus Courier", 3, 3, 3, [PAYLOAD], "", [], "rare", ["netrunner"],
         "a nervous courier with a glowing green data shard taped to her wrist, a hazard symbol flickering on it")
W.g_unit("arcology_warmech", "Arcology War-Mech", 6, 6, 7, [OVERCLOCK, "tough"], "When summoned: Hack all enemies.",
         [ab("on_summon", hack("all_enemies", N("enemies")), cond=ENEMY_UP)], "epic", ["construct"],
         "a towering corporate war mech with the company logo on its chest stomping through a neon plaza at night")
W.g_landmark("neon_overpass", "Neon Overpass", 2, "Round Start: Grant your Cyborgs +1|+0 this round.",
             [ab("round_start", [temp("all_allies", 1, 0, with_subtype="cyborg")])], "rare",
             "a curving elevated highway glowing with magenta lights high above the rain-soaked megacity")
W.g_spell("firewall", "Firewall", 2, "burst", "Give an ally Barrier this round and +0|+2.",
          [tkw("chosen", "barrier"), buff("chosen", 0, 2)], "common",
          "a wall of glowing blue hexagon code springing up in front of a runner in a dark server room", target="ally_unit")
W.g_spell("neural_jack", "Neural Jack", 1, "fast", "Hack an enemy and give it -1|-0 this round.",
          hack("chosen") + [temp("chosen", -1, 0)], "common",
          "a cable plug sparking as it jacks into the back of a guard's neck in a dim corridor", target="enemy_unit")
W.g_spell("chrome_upgrade", "Chrome Upgrade", 2, "slow", "Install twice. Draw 1.", install() + install() + [draw(1)],
          "rare", "a gleaming new chrome arm being lowered by a robotic crane onto a patient in a clean white clinic")
W.g_spell("citywide_blackout", "Citywide Blackout", 6, "slow", "Hack all enemies. Deal 2 to all enemies.",
          hack("all_enemies", N("enemies")) + [dmg("all_enemies", 2)], "epic",
          "the whole neon skyline of a megacity going dark block by block, one last sign flickering out")

W.g_unit("noodle_cook", "Noodle Stand Cook", 2, 2, 3, [], "When summoned: Heal your Nexus 2 and grant your weakest ally +0|+2.",
         [ab("on_summon", [heal("own_nexus", 2), buff("weakest_ally", 0, 2)])], "common", ["cyborg"],
         "a cook with four chrome arms tossing noodles at a steaming street stall under a neon dragon sign")
W.g_spell("data_heist", "Data Heist", 3, "slow", "Hack all enemies with 3 or less Power. Draw 1.",
          [tkw("all_enemies", "cant_block", max_power=3), tkw("all_enemies", HACKED, max_power=3), draw(1)], "rare",
          "a runner downloading glowing files from a vault of floating data cubes before the alarms go off")

# ============================================================================================ adventure powers
W.power("ghost_in_the_wire", "Ghost in the Wire", "rare", "backdoor", ["lockdown", "assault"],
        "When you summon an ally that costs 2 or less, grant it Backdoor.",
        [ab("ally_summoned", [kw("event_unit", BACKDOOR)], cond=cmp({"stat": "cost", "of": "event_unit"}, "<=", 2))],
        "a pale ghost made of scrolling green code slipping through a wall socket", synergy=kw_syn(BACKDOOR))
W.power("redline_rush", "Redline Rush", "rare", "overclock", ["assault"],
        "When you summon a Cyborg, grant it Overclock.",
        [ab("ally_summoned", [kw("event_unit", OVERCLOCK)], cond=card_sub("cyborg"))],
        "a red-hot chrome piston with a pressure gauge stuck past the red line", synergy=kw_syn(OVERCLOCK))
W.power("mirror_protocol", "Mirror Protocol", "rare", "sync", ["empower"],
        "Round Start: Your Sync allies copy your strongest Sync ally.",
        [ab("round_start", sync_all())], "two android faces facing each other, one a perfect reflection of the other",
        synergy=kw_syn(SYNC))
W.power("black_clinic_deal", "Black Clinic Deal", "common", "install", ["equipment", "empower"],
        "Game Start: Install twice.", [ab("game_start", install() + install())],
        "a stack of cash beside a glowing surgical tray of cyber-implants under a single bulb", synergy=kw_syn(INSTALL))
W.power("early_adopter", "Early Adopter", "common", "launch", ["swarm"],
        "Game Start: Summon a Courier Bot Mk I.", [ab("game_start", [summon(k("courier_bot_1"))])],
        "a delivery robot bursting out of a shiny new box in a shower of packing peanuts")
W.power("hive_signal", "Hive Signal", "rare", "uplink", ["swarm"],
        "When you summon a Drone, grant it Uplink.", [ab("ally_summoned", [kw("event_unit", UPLINK)], cond=card_sub("drone"))],
        "a rooftop dish beaming a bright signal into a cloud of tiny drones", synergy=sub_syn("drone"))
W.power("hot_wheels", "Getaway Driver", "rare", "getaway", ["assault", "evasion"],
        "When you summon an ally that costs 1, grant it Getaway.",
        [ab("ally_summoned", [kw("event_unit", GETAWAY)], cond=cmp({"stat": "cost", "of": "event_unit"}, "==", 1))],
        "a pair of glowing tyre tracks swerving away into the night", synergy=kw_syn(GETAWAY))
W.power("crowd_surge", "Crowd Surge", "rare", "hype", ["empower"],
        "When you play a spell, give your allies with Hype 1 Hype.", [ab("card_played", [hype_allies(1)], cond=SPELL)],
        "a roaring concert crowd lit by neon lasers, hands raised", synergy=kw_syn(HYPE))
W.power("perimeter_alarm", "Perimeter Alarm", "rare", "sentry", ["removal", "bulwark"],
        "When you summon a Construct, grant it Sentry.",
        [ab("ally_summoned", [kw("event_unit", SENTRY)], cond=card_sub("construct"))],
        "a flashing red alarm light on a chain-link fence topped with cameras", synergy=sub_syn("construct"))
W.power("zero_patient", "Patient Zero", "epic", "virus", ["removal", "lockdown"],
        "Round Start: Give the strongest enemy Virus.", [ab("round_start", infect("strongest_enemy"), cond=ENEMY_UP)],
        "a single glowing green virus particle hovering over a dark city map", synergy=kw_syn(PAYLOAD))
W.power("street_samurai", "Street Samurai", "epic", "neon", ["assault", "empower"],
        "When you summon a Cyborg, grant it +1|+1 and Quick Attack.",
        [ab("ally_summoned", [buff("event_unit", 1, 1), kw("event_unit", "quick_attack")], cond=card_sub("cyborg"))],
        "a chrome katana with a glowing magenta edge planted in a rain puddle", synergy=sub_syn("cyborg"))
W.power("netrunner_crew", "Netrunner Crew", "rare", "neon", ["lockdown", "engine"],
        "When you summon a Netrunner, Hack the strongest enemy.",
        [ab("ally_summoned", hack("strongest_enemy"), cond=[card_sub("netrunner"), ENEMY_UP])],
        "three cyberdecks wired together on a table in a dark room, screens glowing", synergy=sub_syn("netrunner"))
W.power("synth_union", "Synth Union", "rare", "neon", ["empower", "bulwark"],
        "Round Start: Grant your Synths +1|+1.", [ab("round_start", [buff("all_allies", 1, 1, with_subtype="synth")])],
        "a row of identical android hands clasped in a chain, glowing at the wrists", synergy=sub_syn("synth"))
W.power("overnight_shipping", "Overnight Shipping", "rare", "patch", ["swarm", "empower"],
        "Round End: Grant your allies with Patch +1|+1.",
        [ab("round_end", [buff("all_allies", 1, 1, with_keyword=PATCH)])],
        "a stack of glowing delivery crates on a midnight loading dock", synergy=kw_syn(PATCH))
W.power("night_market", "Night Market", "common", "neon", ["engine"],
        "Game Start: Create a Black Market Ware in hand.", [ab("game_start", [create(k("black_market_ware"))])],
        "a crowded night market stall glowing with cyber-implants for sale under paper lanterns")
W.power("rain_city_runner", "Rain City Runner", "rare", "getaway", ["evasion", "assault"],
        "When an ally strikes the enemy Nexus, grant your other allies +1|+0 this round.",
        [ab("ally_strikes_nexus", [temp("other_allies", 1, 0)])],
        "boot prints splashing across a wet neon rooftop, a figure leaping the gap")
W.power("total_blackout", "Total Blackout", "legendary", "neon", ["lockdown", "assault"],
        "Round Start: Hack all enemies. Your allies get +1|+0 this round.",
        [ab("round_start", hack("all_enemies", N("enemies")) + [temp("all_allies", 1, 0)], cond=ENEMY_UP)],
        "a whole megacity skyline plunged into darkness under a single glowing moon")
W.power("chrome_ascension", "Chrome Ascension", "legendary", "neon", ["empower", "equipment"],
        "Round Start: Install. Your units in hand cost 1 less.",
        [ab("round_start", install() + [op("reduce_cost", cards="hand_units", amount=1)])],
        "a gleaming chrome mask floating in a pillar of white light above a neon city")

# ============================================================================================ relics
W.relic("neon_sign", "Flickering Neon Sign", "common", "Round Start: Grant your strongest ally +1|+0 this round.",
        [ab("round_start", [temp("strongest_ally", 1, 0)])],
        "a small buzzing neon sign in the shape of a winking eye, one letter flickering", arch="assault")
W.relic("burner_phone", "Burner Phone", "common", "Game Start: Create a Zero-Day in hand.",
        [ab("game_start", [create(k("zero_day"))])], "a cheap cracked flip phone with a glowing green screen and a taped battery",
        arch="lockdown")
W.relic("spare_chrome", "Spare Chrome", "common", "When you summon a champion, grant it +1|+1.",
        [ab("ally_summoned", [buff("event_unit", 1, 1)], cond={"type": "event_card_is_champion"})],
        "a spare chrome finger joint and a handful of glowing screws in an oily rag", arch="empower")
W.relic("cyberdeck", "Battered Cyberdeck", "rare", "Round Start: Hack the weakest enemy and deal 1 to it.",
        [ab("round_start", hack("weakest_enemy") + [dmg("weakest_enemy", 1)], cond=ENEMY_UP)],
        "a battered portable cyberdeck covered in stickers with a cracked glowing keyboard", arch="lockdown",
        req=(BACKDOOR, 2))
W.relic("coolant_flask", "Coolant Flask", "rare", "When an ally with Overclock attacks, heal it 1.",
        [ab("ally_attacks", [heal("event_unit", 1)], cond=has_kw(OVERCLOCK))],
        "a hip flask of glowing blue coolant with frost on the glass", arch="assault", req=(OVERCLOCK, 2))
W.relic("drone_remote_pro", "Pro Drone Controller", "rare", "Round Start: If you have 2 or more Drones, summon a Scout Drone.",
        [ab("round_start", [summon(k("scout_drone"))], cond=cmp(DRONES, ">=", 2))],
        "a gold-trimmed drone controller with twin antennas and a holographic radar screen", arch="swarm",
        syn=("drone", 3))
W.relic("fan_lightstick", "Fan Lightstick", "rare", "Round Start: Give your allies with Hype 1 Hype.",
        [ab("round_start", [hype_allies(1)])], "a glowing pink concert lightstick with a little star on top",
        arch="empower", req=(HYPE, 2))
W.relic("factory_warranty", "Factory Warranty", "rare", "When an ally with Patch dies, summon a Courier Bot Mk I.",
        [ab("ally_dies", [summon(k("courier_bot_1"))], cond=has_kw(PATCH))],
        "a laminated warranty card with a holographic seal and a tiny robot logo", arch="swarm", req=(PATCH, 2))
W.relic("quarantine_seal", "Quarantine Seal", "rare", "Round End: Enemies with Virus get -1|-0 for good.",
        [ab("round_end", [buff("all_enemies", -1, 0, with_keyword=VIRUS)])],
        "a yellow hazard seal tape with a glowing green biohazard symbol", arch="removal", req=(PAYLOAD, 2))
W.relic("corporate_badge", "Corporate Badge", "epic", "When you summon a Construct, grant it +1|+1 and Tough.",
        [ab("ally_summoned", [buff("event_unit", 1, 1), kw("event_unit", "tough")], cond=card_sub("construct"))],
        "a polished corporate ID badge on a lanyard with a glowing executive clearance stripe", arch="bulwark",
        syn=("construct", 3))
W.relic("ghost_protocol", "Ghost Protocol", "epic", "When you summon a Netrunner, grant it Elusive and +1|+0.",
        [ab("ally_summoned", [kw("event_unit", "elusive"), buff("event_unit", 1, 0)], cond=card_sub("netrunner"))],
        "a black data chip with a white ghost icon, glowing faintly in the dark", arch="evasion",
        syn=("netrunner", 3))
W.relic("vending_token", "Vending Token", "common", "Game Start: Summon a Patrol Bot.",
        [ab("game_start", [summon(k("patrol_bot"))])], "a worn brass arcade token stamped with a little robot face",
        arch="bulwark")
W.relic("neon_tattoo", "Neon Tattoo", "common", "When you summon a champion, grant it Quick Attack.",
        [ab("ally_summoned", [kw("event_unit", "quick_attack")], cond={"type": "event_card_is_champion"})],
        "a glowing magenta tattoo of a lightning dragon coiled on a forearm", arch="assault")
W.relic("overclock_chip", "Overclock Chip", "rare", "When you summon an ally with Overclock, grant it +1|+1.",
        [ab("ally_summoned", [buff("event_unit", 1, 1)], cond=has_kw(OVERCLOCK))],
        "a small red processor chip glowing white-hot in a cracked heat sink", arch="assault", req=(OVERCLOCK, 2))
W.relic("sync_cable", "Sync Cable", "rare", "Round Start: Grant your Sync allies +0|+1. Then they copy your strongest Sync ally.",
        [ab("round_start", [buff("all_allies", 0, 1, with_keyword=SYNC)] + sync_all())],
        "a braided violet data cable with plugs on both ends, light pulsing through it", arch="empower", req=(SYNC, 2))
W.relic("getaway_keys", "Getaway Keys", "epic", "When an ally with Getaway strikes the enemy Nexus, draw 1 (once a round).",
        [ab("ally_strikes_nexus", [draw(1)], cond=has_kw(GETAWAY), per_round=1)],
        "a set of car keys on a glowing neon keyring spinning on one finger", arch="evasion", req=(GETAWAY, 2))
W.relic("heart_of_the_verge", "Heart of the Verge", "legendary",
        "Round Start: Install. When you summon a Cyborg or Synth, grant it +2|+2.",
        [ab("round_start", install()),
         ab("ally_summoned", [buff("event_unit", 2, 2)], cond={"type": "any", "conditions": [card_sub("cyborg"), card_sub("synth")]})],
        "a glowing chrome heart wired into a tangle of neon cables, beating with magenta light", arch="empower")

# ============================================================================================ subtype items
W.item("street_chrome", "Street Chrome", "rare", ["unit"], "When I attack: Grant your other Cyborgs +1|+0 this round.",
       "a chrome forearm plate painted with glowing neon graffiti tags", "subtype", subtypes=["cyborg"], requires=[{"deck": "cyborg", "at_least": 4}],
       abilities=[ab("on_attack", [temp("other_allies", 1, 0, with_subtype="cyborg")])])
W.item("ice_pick_program", "ICE Pick Program", "rare", ["unit"], "When summoned: Hack the strongest enemy.",
       "a glowing data stick shaped like a tiny icepick", "subtype", subtypes=["netrunner"], requires=[{"deck": "netrunner", "at_least": 4}],
       abilities=[ab("on_summon", hack("strongest_enemy"), cond=ENEMY_UP)])
W.item("firmware_chip", "Firmware Chip", "rare", ["unit"], "+1|+1 and Sync.", "a small glowing violet chip in an anti-static bag",
       "subtype", subtypes=["synth"], requires=[{"deck": "synth", "at_least": 4}], power=1, health=1, keywords=[SYNC])
W.item("armour_plating", "Armour Plating", "rare", ["unit"], "+0|+3 and Tough.", "a thick yellow-striped armour plate with bolts",
       "subtype", subtypes=["construct"], requires=[{"deck": "construct", "at_least": 4}], health=3, keywords=["tough"])

# ============================================================================================ foes (tools/foes_packs.py)
W.foes = {
    "pack": "beyond", "region": "Neon Verge", "archetype": "raiders", "personality": "aggressive", "spells": 6,
    "style": "Neon Verge: street gangs, hackers and corporate security in the rain",
    "foes": [
        ("I", "chrome_gang", "Chrome Gang", "Kids with second-hand arms and first-hand grudges.",
         "Cheap Chrome", "common", "When you summon an ally, grant it +1|+0.",
         [{"trigger": "ally_summoned", "effects": [buff("event_unit", 1, 0)]}]),
        ("II", "street_runners", "Street Runners", "They hack the doors, then the guards.",
         "Door Hack", "rare", "Round Start: The strongest enemy can't block this round.",
         [{"trigger": "round_start", "effects": [tkw("strongest_enemy", "cant_block")]}]),
        ("III", "corp_security", "Corp Security", "Armour, drones and lawyers.",
         "Security Sweep", "epic", "Round Start: Grant your allies +1|+1 and deal 1 to the weakest enemy.",
         [{"trigger": "round_start", "effects": [buff("all_allies", 1, 1), dmg("weakest_enemy", 1)]}]),
        ("eII", "drone_swarm_foe", "Rooftop Drone Swarm", "Elite. The sky above the alley is buzzing.",
         "Air Support", "rare", "Round Start: Summon a Scout Drone.",
         [{"trigger": "round_start", "effects": [summon(k("scout_drone"))]}]),
        ("eIII", "black_ice_daemon", "The Black ICE Daemon", "Elite. A security program that learned to hate.",
         "Feedback Loop", "epic", "When the enemy plays a spell, deal 1 to the enemy Nexus.",
         [{"trigger": "enemy_plays", "effects": [dmg("enemy_nexus", 1)], "conditions": [SPELL]}]),
    ]}

# ============================================================================================ adventure (tools/pack_adventures.py)
W.adventure = {
    "id": "beyond:adv_neon_arcology", "pack": "beyond", "region": "Neon Verge", "difficulty": 6, "walk": 22,
    "name": "Climb the Arcology",
    "description": "Above the rain stands the Arcology, a tower that owns half the city. Climb from the street markets to the "
                   "boardroom at the top, where the tower's guardian waits.",
    "art": {"motif": "spiral", "hue": 290}, "unlock": {"adventures_won": 4},
    "boss_power": {"id": "beyond:boss_lockdown_override", "name": "Lockdown Override", "rarity": "legendary",
                   "text": "Boss power. Round Start: Your weakest ally gets +1|+1 and Sentry. At half health: Summon a "
                           "Heavy Sentinel.",
                   "abilities": [{"trigger": "round_start", "effects": [buff("weakest_ally", 1, 1), kw("weakest_ally", SENTRY)]},
                                 {"trigger": "nexus_half", "effects": [summon(k("heavy_sentinel"))]}]},
    "bosses": [("beyond:champ_brakka", "Brakka Holt", "Mid-boss: the pit champion who never stays down."),
               ("beyond:champ_sev", "Sev Arkady", "Mid-boss: the hacker who poisons the whole network."),
               ("beyond:champ_kaz", "Kaz Moreno", "Mid-boss: the getaway driver who hits you and is gone."),
               ("beyond:champ_warden", "Warden-77", "Boss: the security mech that guards the boardroom.")],
    "secret": ({"flawless": 2}, "beyond:champ_nyx", "The Seventh Copy", "Secret boss: Nyx-7 and every copy she has made.",
               "base:secret_glass_choir"),
    "names": {
        "enc": [("Night Market", "Everything is for sale, even you."), ("Rain Alley", "Somebody is following you."),
                ("Ripperdoc Clinic", "The doctor is armed."), ("Noodle Bar", "The cook knows a shortcut."),
                ("Fight Pit", "The crowd wants blood."), ("Maglev Station", "The trains run on time, and so do the gangs."),
                ("Server Floor", "The cooling fans are screaming."), ("Drone Hangar", "They launch at the first alarm."),
                ("Sky Garden", "Plastic trees and real guards.")],
        "elite": [("The Chrome Saints", "Elite: a gang of full conversions."), ("The Red Lens Unit", "Elite: corporate snipers."),
                  ("The Netrunner Coven", "Elite: they hack your thoughts."), ("The Executive Guard", "Elite: the best money can build.")],
        "healer": ["Street Clinic", "Rooftop Garden", "Capsule Hotel"], "shop": ["Black Market", "Vending Row", "Pawn Kiosk"],
        "item": ["Cyberware Stall", "Ripperdoc"], "power": ["Data Vault", "Pirate Server"],
        "treasure": ["Lost Crate", "Executive Safe"], "relic": ["Corporate Archive", "Collector's Penthouse"],
        "upgrade": ["Chop Shop"], "removal": ["Data Shredder"], "gold": ["Crypto Wallet"]}}

# Halden's product line upgrades itself every round: far over the line in an enemy's hands.
W.enemy_skip = {k("crane_tower"), k("beta_test"), k("courier_bot_1"), k("sales_rep"), k("guard_unit_1")}

# ============================================================================================ pictures, music, lore
W.region_art = ("a rain-soaked cyberpunk megacity of an invented future, towering chrome arcologies, elevated highways, "
                "magenta and cyan neon signs, holographic adverts and steam rising from the streets")
W.lore = {"lore": "A megacity that never sleeps and never dries. Corporations own the towers, gangs own the streets, and "
                  "between them runners, ripperdocs and robots sell whatever the night will buy.",
          "unit": ["Upgraded twice, paid for once.", "In Neon Verge, everyone is for hire. The good ones are booked.",
                   "Half chrome, half rent, all attitude."],
          "spell": ["The firewall was never the problem. The password was.",
                    "Somewhere in the Arcology, an alarm goes off and nobody looks up."]}
# CC0 music from OpenGameArt (licence checked on each page, 2026-12-07): (key, region, kind, title, author, page, file, inner)
W.music = [
    ("neon_map", "Neon Verge", "map", "Electric City (part 1)", "Tsorthan Grove", "electric-city",
     "electric_city_-_part_1_loop.flac", None),
    ("neon_battle", "Neon Verge", "battle", "Open Warfare", "Ruskerdax", "open-warfare", "ruskerdax_-_open_warfare.mp3", None),
]
