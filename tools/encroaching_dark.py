"""The Encroaching Dark (22 Dec 2026, Thomas picked it from the "spice" list): a slow campaign on the painted world map.
Every few runs the Dark takes one more place; roads in a dark place play under a Dark curse and pay better; three wins
there free it for good loot and a perk its champions keep for good. Rules: src/progression/encroaching_dark.gd.

Writes
  content/base/powers/dark.json   the Dark curses (enemy powers), the dawn perks (one per place of the world map) and
                                  the powers of the Unlit King
  content/base/modes/dark.json    the road to the Heart of the Dark (the mode that ends a chapter)
  assets/dark/dark.json           the campaign's numbers, the curse list and each place's perk and story lines

    python tools/encroaching_dark.py            write the files
    python tools/encroaching_dark.py --check    exit 1 when a file differs from this script, or a place has no row

None of these powers is ever offered or held (weight 0). A dawn perk ("dawn": true) works in every run of its place's
champions beside the pet perk (AdventureRun.season_powers) and never counts for the enemy's growth; its second rank is
the "^1" version that src/progression/prestige.gd builds. Balance goes by enemy power only (Thomas's rule): the curses
are mild, and what makes a dark road harder is the enemy's Nexus ("nexus" below; "nexus_boosted" on Power Fantasy).
A new place on the world map needs a PLACES row here and a painting (tools/art/dark_art.py).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import ab, dmg, heal, kw, op, per_game, once_round, perm, temp, ROOT  # noqa: E402

POWERS = "content/base/powers/dark.json"
MODES = "content/base/modes/dark.json"
DATA = "assets/dark/dark.json"


def rnd(n):
    return {"type": "round_at_least", "value": n}


# ---------- the curses: what every enemy of a dark road has ----------
# key, name, what the player reads, abilities (the enemy's own side is "ally")
CURSES = [
    ("lanterns", "Snuffed Lanterns", "Round Start on Round 4: Frostbite all your units.",
     [ab("round_start", [op("frostbite", target="all_enemies")], [rnd(4)], per_game())]),
    ("drinks", "The Dark Drinks", "Round End: Drain 1 from your Nexus.",
     [ab("round_end", [op("drain", target="enemy_nexus", amount=1)])]),
    ("shadows", "Walking Shadows", "From Round 3, the first follower the enemy plays each round brings an Ephemeral copy.",
     [ab("card_played", [op("summon_copy", ephemeral=True)],
         [{"type": "event_card_type", "card_type": "unit"}, {"type": "not", "condition": {"type": "event_card_is_champion"}}, rnd(3)],
         once_round())]),
    ("graves", "No Grave Holds", "Round Start from Round 4: The enemy revives its last dead ally as Ephemeral.",
     [ab("round_start", [op("revive", count=1, ephemeral=True)], [rnd(4)])]),
    ("creeping", "Creeping Night", "Round Start from Round 5: Enemy units get +1|+0 this round.",
     [ab("round_start", [temp("all_allies", 1, 0)], [rnd(5)])]),
    ("fog", "Black Fog", "Round Start: The weakest enemy unit gets Elusive this round.",
     [ab("round_start", [kw("weakest_ally", "elusive", "round")])]),
    ("starless", "Starless Hour", "Round Start on Round 3: Cards in your hand cost 1 more.",
     [ab("round_start", [op("tax", cards="hand", amount=1)], [rnd(3)], per_game())]),
    ("hunger", "The Hungry Dark", "When one of your units dies, the enemy Nexus heals 2.",
     [ab("enemy_dies", [heal("own_nexus", 2)])]),
]

# ---------- the places ----------
# place id (assets/maps/world_maps.json) -> perk name, perk text, perk abilities, champions ("all" = every champion),
# the line when it falls, the line when it is freed
ALL = "all"
PLACES = {
    "frostmere": ("The Ice Remembers", "Round Start: Frostbite the strongest enemy and grant your weakest ally +1|+1.",
                  [ab("round_start", [op("frostbite", target="strongest_enemy"), perm("weakest_ally", 1, 1)])], None,
                  "The lamps on the lake went out one by one. Now the ice is black all the way down.",
                  "Morning found the ice again. The cairns are warm to the touch."),
    "starweald": ("Stars Come Back", "When you cast a spell, grant your strongest ally +1|+1.",
                  [ab("spell_cast", [perm("strongest_ally", 1, 1)])], None,
                  "The monks counted the stars at dusk and stopped at none.",
                  "One star, then a dozen, then the whole sky at once."),
    "cinderholt": ("Relit Forges", "Round Start: Forge your strongest ally.",
                   [ab("round_start", [op("forge", target="strongest_ally", amount=1)])], None,
                   "The great forges went cold in a single night. Nobody saw who shut the vents.",
                   "The first hammer rang at dawn. By noon the whole mountain was singing."),
    "ashfall_keep": ("The Keep Stands", "When your Nexus first falls to half, heal it 6 and grant all allies +1|+1.",
                     [ab("nexus_half", [heal("own_nexus", 6), perm("all_allies", 1, 1)])], ALL,
                     "Even the tyrant's own watchmen have left the walls. Something else walks them now.",
                     "The five towers stand empty in the sun. The road past them is safe."),
    "thornwild": ("Green Again", "Round End: Grant your weakest ally +1|+2.",
                  [ab("round_end", [perm("weakest_ally", 1, 2)])], None,
                  "The round doors are shut and the hedges have grown over the paths.",
                  "Every hedge in the valley flowered on the same morning."),
    "iron_dominion": ("Banners Raised", "When an ally attacks, grant it +1|+0.",
                      [ab("ally_attacks", [perm("event_unit", 1, 0)])], None,
                      "The column marched into the fog at noon. The drums stopped a minute later.",
                      "The banners are up on every wall, and the whole city turned out to salute you."),
    "gearhaven": ("Engines Running", "When you summon an ally, grant it +1|+0. Round Start: Gain 1 spell mana.",
                  [ab("ally_summoned", [perm("event_unit", 1, 0)]), ab("round_start", [op("gain_spell_mana", amount=1)])], None,
                  "The great wheels turned slower, and slower, and then the city was quiet.",
                  "Somebody found the big lever. The whole city coughed, shook and started."),
    "the_rift": ("The Rift Mended", "The first ally you summon each round gets +2|+2.",
                 [ab("ally_summoned", [perm("event_unit", 2, 2)], None, once_round())], ALL,
                 "It came up out of the crack in the ground, as if it had been waiting there.",
                 "The crack is closed. Grass is growing along the seam."),
    "hollowfen": ("Quiet Graves", "When an ally dies, grant your strongest ally +1|+1.",
                  [ab("ally_dies", [perm("strongest_ally", 1, 1)])], None,
                  "The marsh lights are gone. The dead have stopped answering.",
                  "The lights are back on the water, and they are only lights."),
    "crimson_reach": ("Blood Repaid", "When an ally survives damage, grant it +1|+1.",
                      [ab("ally_survives_damage", [perm("event_unit", 1, 1)])], None,
                      "The pits are silent. No crowd, no drums, only the fog on the sand.",
                      "They held a feast in the biggest pit. You were carried in."),
    "saltspire": ("Lighthouses Lit", "When an ally strikes the enemy Nexus, grant it +1|+1.",
                  [ab("ally_strikes_nexus", [perm("event_unit", 1, 1)])], None,
                  "Every lighthouse on the coast went dark in one evening. Three ships were still out.",
                  "All the lights are burning again. The third ship came home this morning."),
    "starfall": ("Beacons Answered", "When you summon an ally with 3 or less Power, grant it +1|+2.",
                 [ab("ally_summoned", [perm("event_unit", 1, 2, max_power=3)])], None,
                 "The wreck's last beacon blinked twice and stopped.",
                 "The beacon is on, and far away something has begun to answer."),
    "moonward_isles": ("Lanterns on the Water", "Round Start: Grant your strongest ally +1|+1 and Barrier this round.",
                       [ab("round_start", [perm("strongest_ally", 1, 1), kw("strongest_ally", "barrier", "round")])], None,
                       "They set the lanterns afloat as they do each year. The sea took them all.",
                       "A thousand paper lanterns went out on the tide, and every one stayed lit."),
    "hikari_academy": ("First Bell of Morning", "Round Start: Grant your champions Everywhere +1|+1.",
                       [ab("round_start", [perm("ally_champions", 1, 1, everywhere=True)])], None,
                       "The evening bell rang, and the morning bell did not.",
                       "Class starts at eight again. Nobody has ever been so glad to be late."),
    "ashfall_frontier": ("The Noon Train", "Round Start: Deal 2 to the strongest enemy.",
                         [ab("round_start", [dmg("strongest_enemy", 2)])], None,
                         "The noon train never came. Then noon stopped coming too.",
                         "You could hear the whistle from three valleys away. It was right on time."),
    "gaslit_veil": ("Lamps in Every Window", "When an enemy dies, grant your weakest ally +1|+1.",
                    [ab("enemy_dies", [perm("weakest_ally", 1, 1)])], None,
                    "The gas failed on every street at once. The doors were locked from outside.",
                    "There is a lamp in every window tonight, and the curtains are open."),
    "gilded_necropolis": ("The Sun Returns", "Round End: Grant all allies +0|+1 and heal your Nexus 1.",
                          [ab("round_end", [perm("all_allies", 0, 1), heal("own_nexus", 1)])], None,
                          "The tombs were built to face the sunrise. They have been waiting for days.",
                          "The first light went down the long hall and touched every golden face."),
    "drake_clans": ("Sky Reclaimed", "Round Start: Grant your strongest ally +2|+0 and Overwhelm this round.",
                    [ab("round_start", [temp("strongest_ally", 2, 0), kw("strongest_ally", "overwhelm", "round")])], None,
                    "The drakes would not leave their roosts. They know what is in the clouds.",
                    "The whole clan was in the air at sunrise, just to see it."),
    "hollow_carnival": ("One More Show", "Round Start: At random, all allies get +1|+0, or +0|+1, or your Nexus heals 3.",
                        [ab("round_start", [op("choose_random", options=[
                            [perm("all_allies", 1, 0)], [perm("all_allies", 0, 1)], [heal("own_nexus", 3)]])])], None,
                        "The music kept playing after the lights went out. Nobody was at the organ.",
                        "Tickets are free tonight. The wheel is lit from top to bottom."),
    "neon_verge": ("Grid Restored", "When you cast a spell, deal 2 to a random enemy.",
                   [ab("spell_cast", [dmg("random_enemy", 2)])], None,
                   "Forty million lights, and then the hum of nothing at all.",
                   "The city came back one block at a time, all the way to the horizon."),
    "worldspine": ("The Mountain Stirs", "Round Start from Round 4: Grant your strongest ally +2|+2.",
                   [ab("round_start", [perm("strongest_ally", 2, 2)], [rnd(4)])], None,
                   "The giants lay down and pulled the clouds over themselves.",
                   "The mountain opened one eye, looked at you, and moved over to let the sun in."),
    "hellbreak": ("Hellfire Turned", "When an ally kills a unit, deal 1 to all enemies.",
                  [ab("ally_kills", [dmg("all_enemies", 1)])], None,
                  "Even the things under the street are afraid of it.",
                  "The fires went out, the streetlights came on, and somebody started a car."),
    "varrow_marches": ("Roads Reopened", "When you summon an ally, grant your weakest ally +1|+0.",
                       [ab("ally_summoned", [perm("weakest_ally", 1, 0)])], None,
                       "The signposts all point the same way now. Nobody who followed them came back.",
                       "Wagons on every road by evening. Somebody has repainted the signs."),
    "forgotten_one": ("The Porch Light", "Round Start: Heal your Nexus 1, heal all allies 1 and grant your weakest ally +1|+1.",
                      [ab("round_start", [heal("own_nexus", 1), heal("all_allies", 1), perm("weakest_ally", 1, 1)])], None,
                      "The streetlamps went out up to number nine. Then number nine.",
                      "Someone left the porch light on for you."),
    "void_war": ("The Fleet Returns", "Round Start from Round 3: Deal 1 to all enemies.",
                 [ab("round_start", [dmg("all_enemies", 1)], [rnd(3)])], None,
                 "All three fleets reported the same thing: no stars ahead. Then no reports.",
                 "Three enemy fleets, one signal, and for one hour nobody fired."),
    "eternal_light": ("The Choir Answers", "Game Start: Raise your Nexus and its maximum by 8.",
                      [ab("game_start", [op("swell", amount=8)])], None,
                      "The choir reached the last verse, and could not hear itself.",
                      "They sang it again from the first verse, with the doors open."),
    "reign_of_torment": ("The Chains Fall", "Round Start: Give the strongest enemy -1|-1.",
                         [ab("round_start", [perm("strongest_enemy", -1, -1)])], None,
                         "The jailers ran first. They left the keys behind.",
                         "The gates are open and the chains are in the river."),
    "final_revelation": ("The Page Turned", "Round Start on Round 5: Grant all allies +3|+3.",
                         [ab("round_start", [perm("all_allies", 3, 3)], [rnd(5)], per_game())], None,
                         "It was written that the sky would end. It was not written like this.",
                         "The last page was not the last page after all."),
}

# ---------- the campaign's numbers ----------
RULES = {
    "wake_wins": 5,            # adventures won before the Dark wakes
    "wake_places": 2,          # places it takes when it wakes
    "spread_every": 3,         # finished runs between two spreads (a win on a dark road is not counted)
    "max_held": 6,             # places it holds at most; then it only grows darker
    "deepen_every": 2,         # spreads until a held place grows one level darker
    "wins_to_free": 3,         # wins on its roads (a Nightmare counts double)
    "nightmare_wins": 2,
    "safe_runs": 24,           # runs a freed place is safe for
    "ward_runs": 9,            # runs a place is safe for after a win there turned the Dark away
    "heart_after": 5,          # places freed in this chapter that open the road to the Heart
    "rest_runs": 8,            # quiet runs after the Heart is broken
    "chapter_nexus": 5,        # percent more enemy Nexus on dark roads for every chapter after the first...
    "chapter_nexus_max": 20,   # ...at most
    "max_rank": 2,             # a place freed again raises its perk to rank II
    "protected": ["iron_dominion", "thornwild"],   # the first roads of the game always stay in the light
    "levels": [
        {"name": "Dusk", "nexus": 4, "nexus_boosted": 5, "curses": 1, "reward_options": 1, "gold_percent": 20, "pay": 25},
        {"name": "Night", "nexus": 7, "nexus_boosted": 7, "curses": 1, "reward_options": 1, "gold_percent": 30, "pay": 40},
        {"name": "Midnight", "nexus": 10, "nexus_boosted": 10, "curses": 2, "reward_options": 1, "gold_percent": 40, "pay": 60},
    ],
    "free_reward": {"gemstones": 60, "stardust": 200, "wild_fragments": 5},
}

KING = {"name": "The Unlit King", "description": "It wore a crown once, and the crown had candles. Final boss.",
        "enemy": {"deck": "base:foe_starter_mordaunt", "nexus": 20, "powers": ["base:dark_king"], "personality": "control"},
        "reward": {}}

MODE = {"id": "base:mode_dark_heart", "name": "The Heart of the Dark", "kind": "dark_heart", "order": 90,
        "description": "The road to the thing itself: bosses of the lands you freed, bent by the Dark, and the Unlit King at the "
                       "end. Break the Heart and every land goes free at once.",
        "difficulty": 4, "columns": 8,
        "rewards": {"win": {"wild_fragments": 25, "gemstones": 200, "stardust": 400, "star_crystals": 2, "nova_crystals": 1},
                    "loss": {"fragments": 6, "gemstones": 20}}}


def power(pid, name, text, abilities, **rest):
    p = {"id": "base:" + pid, "name": name, "rarity": "rare", "text": text, "abilities": abilities, "weight": 0}
    p.update(rest)
    return p


def build_powers():
    out = [power("dark_" + k, n, "Dark curse. " + t, a, dark_curse=True) for k, n, t, a in CURSES]
    out += [power("dawn_" + pid, r[0], r[1], r[2], rarity="epic", dawn=True) for pid, r in PLACES.items()]
    out.append(power("dark_king", "Crown Without Candles",
                     "Boss power. Round Start: Give the strongest enemy -1|-0 and your strongest ally +1|+0.",
                     [ab("round_start", [perm("strongest_enemy", -1, 0), perm("strongest_ally", 1, 0)])], rarity="legendary"))
    out.append(power("phase_unlit_king", "The Last Candle",
                     "Second phase. Now: Frostbite all enemies. Round Start: Revive your last dead ally as Ephemeral.",
                     [ab("nexus_half", [op("frostbite", target="all_enemies")]),
                      ab("round_start", [op("revive", count=1, ephemeral=True)])],
                     rarity="legendary", phase=2, phase_bosses=[KING["name"]]))
    return out


def build_data():
    places = {}
    for pid, (_n, _t, _a, who, fell, freed) in PLACES.items():
        places[pid] = {"perk": "base:dawn_" + pid, "fell": fell, "freed": freed}
        if who == ALL:
            places[pid]["everyone"] = True
    places["varrow_marches"]["also"] = ["Greywall", "Veilspire", "Thornhollow", "Gallowmere", "Oakhallow", "Cinderforge", "Mirelight Fens"]
    out = {"schema_version": 1}
    out.update(RULES)
    out["curses"] = ["base:dark_" + c[0] for c in CURSES]
    out["mode"] = MODE["id"]
    out["king"] = KING
    out["places"] = places
    return out


def files():
    return {POWERS: {"schema_version": 1, "powers": build_powers()}, MODES: {"schema_version": 1, "modes": [MODE]}, DATA: build_data()}


def map_places():
    with open(os.path.join(ROOT, "assets", "maps", "world_maps.json"), encoding="utf-8") as f:
        return [p["id"] for m in json.load(f)["maps"] for p in m["places"]]


def check():
    bad = ["%s is on the world map but has no PLACES row" % p for p in map_places() if p not in PLACES]
    bad += ["%s has a PLACES row but is not on the world map" % p for p in PLACES if p not in map_places()]
    for path, want in files().items():
        full = os.path.join(ROOT, path)
        have = json.load(open(full, encoding="utf-8")) if os.path.exists(full) else None
        if have != want:
            bad.append("%s is out of date: run python tools/encroaching_dark.py" % path)
    return bad


def main():
    if "--check" in sys.argv:
        bad = check()
        print("\n".join(bad) or "encroaching dark ok: %d curses, %d places" % (len(CURSES), len(PLACES)))
        sys.exit(1 if bad else 0)
    for path, data in files().items():
        full = os.path.join(ROOT, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
            f.write("\n")
        print("wrote", path)


if __name__ == "__main__":
    main()
