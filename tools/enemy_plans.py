"""Enemy plans (2026-12-25, Thomas: a boss announces a big move, you get a round to stop it).

Writes assets/plans/plans.json: the shared numbers and every plan (id, name, move, picture, the regions it belongs to).
What the moves and answers do is in src/engine/enemy_plans.gd, who gets which plans in src/adventure/plans.gd.
Pictures are power pictures the game already has. Never edit the JSON by hand; `--check` compares it (tests).
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = "assets/plans/plans.json"

# first: the rounds the first plan can be announced in (rolled per stop); every: rounds between announcements;
# vulnerable: percent more a Nexus takes once its plan is stopped; own: how many of a boss's three plans are its region's.
# Lists of four are by road: 1-2 stars, 3-5 stars, 6-7 stars, Nightmares. "percent" is a share of what the move reads
# (your units' average Health, the marked unit's Health, your Nexus ...), never less than "least".
NUMBERS = {
    "first": [2, 3], "every": 3, "vulnerable": 50, "count": 3, "own": 2, "slack": 10,
    "moves": {
        "storm": {"percent": [45, 55, 65, 80], "least": [1, 2, 3, 4]},
        "strike": {"percent": [80, 100, 110, 130], "least": [2, 3, 4, 5]},
        "quake": {"percent": [10, 14, 18, 22], "least": [2, 3, 4, 5]},
        "giant": {"percent": [100, 115, 130, 150], "least": [3, 5, 7, 9]},
        "swarm": {"n": [2, 2, 3, 3]},
        "charge": {"percent": [30, 40, 50, 60], "least": [1, 1, 2, 3]},
        "mend": {"percent": [10, 12, 14, 16], "least": [3, 4, 5, 6]},
        "bind": {"n": [1, 2, 2, 3]},
        "frost": {},
        "leak": {"n": [1, 2, 2, 3]},
    },
    "answers": {
        "nexus": {"percent": [8, 10, 12, 14], "least": [3, 4, 5, 6]},
        "kill": {"n": [1, 1, 2, 2]},
        "board": {"n": [4, 4, 5, 5]},
        "cards": {"n": [2, 3, 3, 4]},
    },
}

# move -> its answers, best fitting first ("cards" and "board" are tried after them for every move but the strike)
ANSWERS = {
    "storm": ["nexus", "kill"], "strike": ["mark"], "quake": ["nexus", "shield"], "giant": ["board"],
    "swarm": ["board", "kill"], "charge": ["shield", "kill"], "mend": ["nexus", "kill"], "bind": ["cards"],
    "frost": ["kill", "nexus"], "leak": ["cards"],
}

GROUPS = {
    "blood": ["Crimson Reach", "The Hellbreak", "Reign of Torment"],
    "iron": ["Iron Dominion", "The Void War", "Order of the Eternal Light"],
    "ice": ["Frostmere"],
    "gears": ["Gearhaven", "Neon Verge", "The Ashfall Frontier"],
    "fire": ["Cinderholt", "The Drake Clans"],
    "moor": ["Hollowfen", "The Gaslit Veil", "The Hollow Carnival", "The Forgotten One"],
    "sea": ["Saltspire", "The Moonward Isles"],
    "stars": ["Starweald", "The Starfall", "Hikari Academy"],
    "wild": ["Thornwild", "The Worldspine"],
    "tombs": ["The Gilded Necropolis", "The Final Revelation"],
    "any": [],
}

# group, id, name, move, picture (a power)
PLANS = [
    ("blood", "blood_feast", "Blood Feast", "mend", "base:foe_crimson_tithe"),
    ("blood", "thunder_drums", "Thunder Drums", "charge", "base:giant_karghul_drums"),
    ("blood", "pit_champion", "The Pit's Champion", "giant", "base:boss_crimson_champion"),
    ("iron", "full_muster", "Full Muster", "swarm", "base:foe_iron_legion"),
    ("iron", "ballista_volley", "Ballista Shot", "strike", "base:giant_ninth_wall_ballista"),
    ("iron", "curfew", "Curfew", "bind", "base:phase_martial_law"),
    ("ice", "white_silence", "White Silence", "frost", "base:phase_winter_unending"),
    ("ice", "avalanche", "Avalanche", "storm", "base:giant_hrimnar_crown"),
    ("ice", "glacier_walker", "Glacier Walker", "giant", "base:giant_hrimnar_fist"),
    ("gears", "power_drain", "Power Drain", "leak", "base:foe_grand_mechanism"),
    ("gears", "boiler_burst", "Boiler Burst", "quake", "base:giant_thunderworks_boiler"),
    ("gears", "war_engine", "War Engine", "giant", "beyond:miniboss_unfinished_colossus"),
    ("fire", "firestorm", "Firestorm", "storm", "base:foe_cinder_rain"),
    ("fire", "eruption", "Eruption", "quake", "beyond:phase_mountain_erupts"),
    ("fire", "dragonfire", "Dragonfire", "strike", "beyond:boss_wyrmfire"),
    ("moor", "grasping_roots", "Grasping Roots", "bind", "base:giant_mirefather_hand"),
    ("moor", "open_graves", "Open Graves", "swarm", "base:foe_gravecaller"),
    ("moor", "death_knell", "Death Knell", "strike", "base:phase_bell_tolls_twice"),
    ("sea", "tidal_wave", "Tidal Wave", "storm", "base:portent_flood_moon"),
    ("sea", "undertow", "Undertow", "leak", "base:giant_reef_siphon"),
    ("sea", "boarding_party", "Boarding Party", "swarm", "base:foe_black_sails"),
    ("stars", "falling_star", "Falling Star", "strike", "base:giant_oromel_sky"),
    ("stars", "eclipse", "Eclipse", "leak", "base:phase_pool_darkening_sky"),
    ("stars", "borrowed_light", "Borrowed Light", "mend", "base:foe_starwoven"),
    ("wild", "wild_charge", "Wild Charge", "charge", "beyond:phase_stampede"),
    ("wild", "deep_roots", "Deep Roots", "mend", "base:portent_regrowth"),
    ("wild", "waking_hill", "The Waking Hill", "giant", "beyond:boss_spine_awakens"),
    ("tombs", "tomb_curse", "Tomb Curse", "bind", "beyond:phase_eternal_tithe"),
    ("tombs", "burning_gaze", "Burning Gaze", "storm", "base:giant_colossus_eye"),
    ("tombs", "buried_guard", "Buried Guard", "swarm", "base:foe_restless_bones"),
    ("any", "rain_of_knives", "Rain of Knives", "storm", "base:foe_tide_of_knives"),
    ("any", "marked_prey", "Marked Prey", "strike", "base:foe_apex_stalker"),
    ("any", "siege_ram", "Siege Ram", "quake", "base:giant_karghul_ram"),
    ("any", "hired_giant", "Hired Giant", "giant", "base:foe_titans_stride"),
    ("any", "call_the_guard", "Call the Guard", "swarm", "base:portent_levy_horn"),
    ("any", "horns_of_war", "Horns of War", "charge", "base:foe_warren_horns"),
    ("any", "deep_breath", "Deep Breath", "mend", "base:phase_pool_second_wind"),
    ("any", "heavy_chains", "Heavy Chains", "bind", "base:foe_thrall_keeper"),
    ("any", "killing_frost", "Killing Frost", "frost", "base:foe_biting_wind"),
    ("any", "silent_hour", "Silent Hour", "leak", "base:foe_silence_keeper"),
]


def build():
    plans = []
    for group, pid, name, move, art in PLANS:
        assert move in NUMBERS["moves"] and move in ANSWERS, pid
        assert glob.glob(os.path.join(ROOT, "art/powers", art.replace(":", "--") + ".*")), "no picture: " + art
        plans.append({"id": pid, "name": name, "move": move, "answers": ANSWERS[move], "art": art, "regions": GROUPS[group]})
    assert len({p["id"] for p in plans}) == len({p["name"] for p in plans}) == len(plans)
    return {"schema_version": 1, "about": "Written by tools/enemy_plans.py. Never edit by hand.", "numbers": NUMBERS, "plans": plans}


def main():
    text = json.dumps(build(), indent="\t", ensure_ascii=False) + "\n"
    path = os.path.join(ROOT, OUT)
    if "--check" in sys.argv:
        same = os.path.exists(path) and open(path, encoding="utf-8").read() == text
        print("%s %s" % (OUT, "is up to date" if same else "differs: run python tools/enemy_plans.py"))
        return 0 if same else 1
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("%d plans" % len(PLANS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
