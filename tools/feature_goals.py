#!/usr/bin/env python3
"""Quests, achievements and looks for the newer features (2026-12-23).

Writes content/base/quests/new_features.json and the cosmetics they unlock (assets/cosmetics/cosmetics.json, entries
whose achievement starts with base:q_f_). Change the tables here and run it again; `--check` only compares.

A row's `feature` is an id of assets/intro/features.json: the quest is offered, and the achievement shown, only while
that feature is open to the player and switched on (Goals.feature_on). A feature needs at least one achievement
(tests/test_feature_goals.py). What the stats count: src/progression/feature_stats.gd.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUESTS = ROOT / "content/base/quests/new_features.json"
COSMETICS = ROOT / "assets/cosmetics/cosmetics.json"
FEATURES = json.loads((ROOT / "assets/intro/features.json").read_text())["features"]
PREFIX = "base:q_f_"
ORDER = 400

FIRST = {"legend_xp": 100, "gemstones": 30}
MORE = {"legend_xp": 300, "star_crystals": 3}
BIG = {"legend_xp": 800, "nova_crystals": 1}
GRAND = {"legend_xp": 1500, "nova_crystals": 3}

# feature, stat, [(target, name, text, reward)]
ACHIEVEMENTS = [
    ("heroics", "ultimates", [(10, "Unleashed", "Use your Ultimate 10 times.", FIRST), (100, "Force of Nature", "Use your Ultimate 100 times.", BIG)]),
    ("heroics", "guards_broken", [(5, "Wide Open", "Break a boss's guard 5 times.", FIRST), (50, "Guardbreaker", "Break a boss's guard 50 times.", BIG)]),
    ("team_ults", "team_ultimates", [(1, "Better Together", "Use a Team Ultimate.", FIRST), (40, "Inseparable", "Use 40 Team Ultimates.", BIG)]),
    ("team_ults", "team_moves", [(5, "Chemistry", "Find 5 different Team Ultimates.", MORE), (21, "Everybody's Partner", "Find all 21 Team Ultimates.", GRAND)]),
    ("plans", "plans_stopped", [(3, "Not On My Watch", "Stop 3 enemy plans.", FIRST), (40, "One Step Ahead", "Stop 40 enemy plans.", BIG)]),
    ("last_stand", "last_stands_won", [(1, "Not Today", "Win a last stand.", FIRST), (10, "Down to the Wire", "Win 10 last stands.", BIG)]),
    ("tide", "tides_turned", [(1, "Not Done Yet", "Turn the tide: do a comeback goal.", FIRST), (25, "Against the Current", "Turn the tide 25 times.", BIG)]),
    ("day_night", "night_wins", [(5, "Night Owl", "Win 5 battles at night.", FIRST), (60, "Walks in the Dark", "Win 60 battles at night.", BIG)]),
    ("stronghold", "stronghold_levels", [(1, "A Roof Again", "Build the first level of a room in your stronghold.", FIRST),
                                         (8, "Half a Castle", "Build 8 room levels in your stronghold.", MORE), (15, "The Fires Are Lit", "Build every room of your stronghold to the top.", GRAND)]),
    ("heists", "heists_won", [(1, "In and Out", "Get out of a heist with loot in the bag.", FIRST), (15, "Nobody Saw a Thing", "Get out of 15 heists with loot in the bag.", BIG)]),
    ("trials", "trials_won", [(3, "Asking for It", "Win 3 battle trials.", FIRST), (40, "The Hard Way", "Win 40 battle trials.", BIG)]),
    ("personal_goals", "goals_reached", [(1, "Asked and Answered", "Reach a personal goal.", FIRST), (30, "Everybody's Favourite", "Reach 30 personal goals.", BIG)]),
    ("grudges", "grudges_settled", [(1, "Settled", "Beat a foe that came back with a grudge.", FIRST), (10, "I Never Forget", "Beat 10 foes that came back with a grudge.", BIG)]),
    ("oaths", "oaths_kept", [(1, "True to Your Word", "Keep an Oath.", FIRST), (15, "Oathkeeper", "Keep 15 Oaths.", BIG)]),
    ("bonds", "bond_wins", [(10, "Birds of a Feather", "Win 10 adventure battles with a Deck Bond at work.", FIRST), (100, "One Banner", "Win 100 adventure battles with a Deck Bond at work.", MORE)]),
    ("forge", "relics_forged", [(1, "First Sparks", "Forge a relic of your own.", FIRST), (12, "Master Smith", "Forge 12 relics.", BIG)]),
    ("play_as_bosses", "lair_heroes", [(3, "Evil Laugh", "Beat 3 heroes in your lair.", FIRST), (100, "Hero Trouble", "Beat 100 heroes in your lair.", BIG)]),
    ("play_as_bosses", "heroes_corrupted", [(10, "Better Offer", "Corrupt 10 beaten heroes.", MORE)]),
    ("play_as_bosses", "bosses_held", [(1, "My House", "Hold a boss's lair against all six heroes.", MORE), (10, "Villain of the Year", "Hold the lair of 10 different bosses.", GRAND)]),
    ("fusion", "cards_fused", [(1, "Two Become One", "Fuse two cards at a camp.", FIRST), (20, "Crucible", "Fuse cards 20 times.", BIG)]),
    ("portents", "portent_wins", [(5, "Read the Signs", "Win 5 battles under a Portent.", FIRST), (60, "Under Any Sky", "Win 60 battles under a Portent.", BIG)]),
    ("bounties", "bounty_clues", [(4, "On the Scent", "Find 4 clues about monsters of the bounty board.", FIRST)]),
    ("bounties", "bounties_slain", [(1, "Paid in Full", "Slay a monster of the bounty board.", MORE), (10, "Monster Hunter", "Slay 10 monsters of the bounty board.", GRAND)]),
    ("giants", "giants_felled", [(1, "The Bigger They Are", "Fell a giant.", FIRST), (12, "Giantslayer", "Fell 12 giants.", GRAND)]),
    ("giants", "giant_parts", [(20, "Piece by Piece", "Break 20 parts off giants you beat.", MORE)]),
    ("expeditions", "expeditions_home", [(1, "Safe Return", "Welcome champions home from an expedition.", FIRST), (40, "Far and Wide", "Welcome 40 expeditions home.", BIG)]),
    ("expeditions", "keepsakes_found", [(10, "Mantelpiece", "Find 10 keepsakes.", MORE), (60, "Curator", "Find 60 keepsakes.", GRAND)]),
    ("gilded", "gilded_cards", [(5, "Something Shiny", "Keep 5 different Gilded cards.", FIRST), (50, "Gold Standard", "Keep 50 different Gilded cards.", BIG)]),
    ("gilded", "golden_foes", [(1, "Caught Red-Handed", "Beat a golden foe before it flees.", FIRST), (10, "Gold Rush", "Beat 10 golden foes.", BIG)]),
    ("echoes", "echoes_beaten", [(1, "Know Yourself", "Beat an Echo of a deck you won with.", FIRST), (12, "Better Than Yesterday", "Beat 12 Echoes of decks you won with.", GRAND)]),
    ("boss_choice", "challengers_beaten", [(1, "Not the One They Sent", "Choose the final boss from another road, and beat it.", FIRST), (15, "Pick on Someone Else", "Choose the final boss from another road and beat it 15 times.", BIG)]),
    ("pairs", "pair_wins", [(1, "Double Act", "Win an adventure with two champions.", FIRST), (25, "Thick and Thin", "Win 25 adventures with two champions.", BIG)]),
    ("missions", "missions_done", [(3, "By Other Means", "Win 3 battles by doing their mission.", FIRST), (40, "Mission Accomplished", "Win 40 battles by doing their mission.", BIG)]),
    ("recruits", "enemies_recruited", [(1, "Change of Heart", "Have a beaten elite's captain join you.", FIRST), (20, "An Army of Enemies", "Have 20 captains join you.", BIG)]),
    ("risk", "risks_won", [(1, "Double or Nothing", "Risk a reward and win it twice.", FIRST), (30, "The House Always Loses", "Risk a reward and win it twice 30 times.", BIG)]),
    ("rival", "rivals_beaten", [(1, "Second Place Is Yours", "Beat a rival who raced you.", FIRST), (15, "Undisputed", "Beat 15 rivals who raced you.", GRAND)]),
    ("ground", "ground_wins", [(5, "Watch Your Step", "Win 5 battles on living ground.", FIRST), (50, "Fire, Ice and Water", "Win 50 battles on living ground.", BIG)]),
    ("monsters", "monsters_slain", [(1, "Finders Keepers", "Land the last hit on a wild monster.", FIRST), (25, "King of the Wilds", "Land the last hit on 25 wild monsters.", BIG)]),
    ("hunter", "hunters_beaten", [(1, "Turned Around", "Beat a Hunter that followed your trail.", FIRST), (12, "The Hunter Hunted", "Beat 12 Hunters.", BIG)]),
    ("seasons", "season_wins", [(3, "In Season", "Win 3 adventures during a rule season.", FIRST), (30, "All Year Round", "Win 30 adventures during a rule season.", MORE)]),
    ("dark", "places_freed", [(1, "First Morning", "Free a place from the Dark.", FIRST), (10, "Dawnbringer", "Free places from the Dark 10 times.", BIG)]),
    ("dark", "hearts_broken", [(1, "Heartbreaker", "Break the Heart of the Dark.", GRAND)]),
    ("", "features_met", [(10, "Well Informed", "Meet 10 of the features in the Guide (Settings).", MORE), (len(FEATURES), "Seen It All", "Meet every feature in the Guide (Settings).", GRAND)]),
]

DAILY = {"legend_xp": 60, "gemstones": 20}
WEEKLY = {"legend_xp": 200, "star_crystals": 2, "gemstones": 40}
MONTHLY = {"legend_xp": 500, "nova_crystals": 1, "star_crystals": 4}
# period, feature, stat, target, name, text
QUESTS_ROW = [
    ("daily", "heroics", "ultimates", 2, "Big Finish", "Use your Ultimate twice."),
    ("daily", "heroics", "guards_broken", 1, "Crack the Shell", "Break a boss's guard."),
    ("daily", "day_night", "night_wins", 2, "Night Shift", "Win 2 battles at night."),
    ("daily", "trials", "trials_won", 1, "Harder, Please", "Win a battle trial."),
    ("daily", "fusion", "cards_fused", 1, "Camp Alchemy", "Fuse two cards at a camp."),
    ("daily", "recruits", "enemies_recruited", 1, "Fresh Recruit", "Have a beaten elite's captain join you."),
    ("daily", "risk", "risks_won", 1, "Feeling Lucky", "Risk a reward and win it twice."),
    ("daily", "expeditions", "expeditions_home", 1, "Word From the Road", "Welcome an expedition home."),
    ("weekly", "play_as_bosses", "lair_heroes", 6, "Bad Week for Heroes", "Beat 6 heroes in your lair."),
    ("weekly", "day_night", "night_wins", 8, "Long Nights", "Win 8 battles at night."),
    ("weekly", "plans", "plans_stopped", 3, "Spoil the Surprise", "Stop 3 enemy plans."),
    ("weekly", "tide", "tides_turned", 2, "Swim Upstream", "Turn the tide twice."),
    ("weekly", "team_ults", "team_ultimates", 3, "Dynamic Duo", "Use 3 Team Ultimates."),
    ("weekly", "personal_goals", "goals_reached", 2, "Personal Best", "Reach 2 personal goals."),
    ("weekly", "oaths", "oaths_kept", 2, "Good as Your Word", "Keep 2 Oaths."),
    ("weekly", "portents", "portent_wins", 4, "Signs and Wonders", "Win 4 battles under a Portent."),
    ("weekly", "bounties", "bounty_clues", 3, "Follow the Tracks", "Find 3 clues about a monster of the bounty board."),
    ("weekly", "giants", "giants_felled", 1, "Something Big", "Fell a giant."),
    ("weekly", "missions", "missions_done", 3, "On a Mission", "Win 3 battles by doing their mission."),
    ("weekly", "rival", "rivals_beaten", 1, "Photo Finish", "Beat a rival who races you."),
    ("weekly", "boss_choice", "challengers_beaten", 1, "Change of Plans", "Choose the final boss from another road, and beat it."),
    ("weekly", "echoes", "echoes_beaten", 1, "Mirror Match", "Beat an Echo of a deck you won with."),
    ("weekly", "ground", "ground_wins", 3, "Uneven Ground", "Win 3 battles on living ground."),
    ("weekly", "heists", "heists_won", 1, "One Last Job", "Get out of a heist with loot in the bag."),
    ("weekly", "monsters", "monsters_slain", 2, "Last Hit Wins", "Land the last hit on 2 wild monsters."),
    ("weekly", "expeditions", "expeditions_home", 6, "Open Doors", "Welcome 6 expeditions home."),
    ("monthly", "giants", "giants_felled", 4, "Monthly Challenge: Giantfall", "Fell 4 giants."),
    ("monthly", "bounties", "bounties_slain", 1, "Monthly Challenge: Trophy Hunter", "Slay a monster of the bounty board."),
    ("monthly", "rival", "rivals_beaten", 2, "Monthly Challenge: Front Runner", "Beat 2 rivals who race you."),
    ("monthly", "hunter", "hunters_beaten", 2, "Monthly Challenge: Nobody's Prey", "Beat 2 Hunters."),
    ("monthly", "play_as_bosses", "lairs_held", 1, "Monthly Challenge: Nobody Gets Past", "Hold a boss's lair against all six heroes."),
    ("monthly", "dark", "places_freed", 2, "Monthly Challenge: Bring Back the Light", "Free 2 places from the Dark."),
]

# achievement (stat, target), id, slot, name, text, look
LOOKS = [
    (("giants_felled", 12), "back_giantfall", "card_back", "Giantfall", "Cracked slate under a watching eye: you felled twelve giants.",
     {"body": "#15120f", "glow": "#5a4634", "frame": "#e0b48a", "sigil": "eye", "lattice": "grid"}),
    (("places_freed", 10), "back_dawn", "card_back", "Dawnbringer", "The night parts for a rising sun: you freed ten places from the Dark.",
     {"body": "#1b1034", "glow": "#a8542c", "frame": "#ffd98a", "sigil": "sun", "lattice": "rings"}),
    (("bounties_slain", 10), "back_trophy", "card_back", "Trophy Wall", "Green dusk under a watching eye: ten monsters of the bounty board are slain.",
     {"body": "#0b1a10", "glow": "#3f7a34", "frame": "#cfe8a0", "sigil": "eye", "lattice": "dots"}),
    (("rivals_beaten", 15), "back_pennant", "card_back", "Winner's Pennant", "Racing blue under a bright star: fifteen rivals came second.",
     {"body": "#071a2e", "glow": "#2a6ab0", "frame": "#d9e8ff", "sigil": "star", "lattice": "diagonal"}),
    (("relics_forged", 12), "back_anvil", "card_back", "Smith's Mark", "Soot, embers and a maker's rune: you forged twelve relics.",
     {"body": "#140a06", "glow": "#8a3a10", "frame": "#ffb054", "sigil": "rune", "lattice": "dots"}),
    (("night_wins", 60), "board_dusk", "board", "Midnight Road", "A table under a clear moon: you won sixty battles at night.",
     {"back_bg": "#0d1230", "lane_bg": "#060920", "mine": "#c9d3ff", "foe": "#8a6ac0", "line": "#f0f2ff"}),
    (("ground_wins", 50), "board_elements", "board", "Restless Earth", "Banked fire on one side, deep water on the other: you won fifty battles on living ground.",
     {"back_bg": "#1c120c", "lane_bg": "#0c0f14", "mine": "#6fd0d8", "foe": "#ff8a4a", "line": "#ffe0c0"}),
    (("last_stands_won", 10), "nexus_ember_last", "nexus", "Last Ember", "A red spark that will not go out: you won ten last stands.", {"tint": "#ff6a50", "shape": "ring"}),
    (("heists_won", 15), "back_vault", "card_back", "Vault Door", "Midnight steel with gold in the lock: you got out of fifteen heists with the loot.",
     {"body": "#0c0f16", "glow": "#3b4a6a", "frame": "#f2c14e", "sigil": "moon", "lattice": "grid"}),
    (("monsters_slain", 25), "nexus_wilds", "nexus", "Heart of the Wilds", "A green heart taken from the wild: the last hit on twenty-five wild monsters was yours.", {"tint": "#9be86a", "shape": "star"}),
    (("stronghold_levels", 15), "nexus_beacon", "nexus", "Beacon Fire", "The light over your own walls: every room of your stronghold is built.", {"tint": "#ffc46a", "shape": "sun"}),
    (("team_moves", 21), "back_partners", "card_back", "Partners", "Two flames in one ring: you found every Team Ultimate.",
     {"body": "#1a0f22", "glow": "#7a3a6a", "frame": "#ffd76a", "sigil": "sun", "lattice": "diagonal"}),
    (("bosses_held", 10), "back_throne", "card_back", "The Throne", "Violet dusk under a watching eye: ten bosses held their lairs, and all of them were you.",
     {"body": "#140a24", "glow": "#5a2a8a", "frame": "#d8b4ff", "sigil": "eye", "lattice": "rings"}),
    (("features_met", len(FEATURES)), "back_wayfinder", "card_back", "Wayfinder", "Sea green with a compass star: you have seen everything the roads can hold.",
     {"body": "#06201e", "glow": "#1f7a68", "frame": "#e8f0c8", "sigil": "star", "lattice": "rings"}),
]


def ach_id(stat, target):
    return f"{PREFIX}{stat}_{target}"


def quests():
    out, n = [], ORDER
    for period, feature, stat, target, name, text in QUESTS_ROW:
        pay = {"daily": DAILY, "weekly": WEEKLY, "monthly": MONTHLY}[period]
        out.append({"id": f"{PREFIX}{period[0]}_{stat}", "name": name, "text": text, "period": period, "stat": stat, "target": target, "feature": feature, "reward": dict(pay)})
    for feature, stat, tiers in ACHIEVEMENTS:
        for target, name, text, pay in tiers:
            q = {"id": ach_id(stat, target), "name": name, "text": text, "period": "achievement", "stat": stat, "target": target, "group": "features"}
            if feature:
                q["feature"] = feature
            q.update({"reward": dict(pay), "order": n})
            out.append(q)
            n += 1
    return out


def looks():
    return [{"id": lid, "slot": slot, "name": name, "text": text, "unlock": {"achievement": ach_id(*of)}, "look": look} for of, lid, slot, name, text, look in LOOKS]


def quest_text():
    rows = ",\n".join("  " + json.dumps(q, ensure_ascii=False) for q in quests())
    return '{"schema_version": 1, "quests": [\n' + rows + "\n]}\n"


def cosmetic_text():
    """The cosmetics file with this script's entries in place, before the pets (pets_batch2.py writes those)."""
    lines, keep, skip = COSMETICS.read_text().split("\n"), [], False
    for line in lines:
        if line.startswith('    {"id"'):
            skip = f'"achievement": "{PREFIX}' in line
        if not skip:
            keep.append(line)
    at = next(i for i, line in enumerate(keep) if '"slot": "pet"' in line)
    keep[at:at] = ["    " + json.dumps(c, ensure_ascii=False) + "," for c in looks()]
    return "\n".join(keep)


def main():
    want = [(QUESTS, quest_text()), (COSMETICS, cosmetic_text())]
    if "--check" in sys.argv:
        bad = [p.name for p, text in want if not p.exists() or p.read_text() != text]
        print("out of date: " + ", ".join(bad) + " (run tools/feature_goals.py)" if bad else "feature goals are up to date")
        return 1 if bad else 0
    for p, text in want:
        p.write_text(text)
    print(f"{len(quests())} quests and achievements, {len(looks())} looks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
