"""Giant bosses batch 1 (2026-12-22, Thomas: "a huge boss with separate parts, such as arms, armour and a core. Each
part you destroy takes away one of its powers").

Twelve giants, one per base region and three for any road. A giant stands in for a mid-boss of a run
(src/adventure/giants.gd) and brings three parts; each part has its own health and one power, which is gone once the
part breaks (src/engine/giant.gd has the rules).

Writes
  assets/giants/giants.json          the giants, their parts and the numbers every giant shares
  content/base/powers/giants.json    the part powers, base:giant_<giant>_<part> ("giant_part", weight 0: never offered)
Pictures: art/giants/<giant>.jpg (the painting) and art/powers/base--giant_<giant>_<part>.jpg (cut out of it), made by
tools/art/giant_art.py. A new giant needs a row here and its painting there. `--check` compares the files (tests).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "art"))
from giant_art import SPOTS  # noqa: E402  (where each part sits in the painting)
from powers3_lib import ab, dmg, heal, kw, op, perm, summon, temp, ROOT, write_json  # noqa: E402

GIANTS_FILE = "assets/giants/giants.json"
POWERS_FILE = "content/base/powers/giants.json"

# Shared numbers: tear = percent of a broken part's health the core loses with it, wear = guard pips it takes,
# gold = paid per broken part after a win, chance = percent of fitting runs that meet a giant, difficulty = the
# easiest road that has them, wins = the battles a new player has won first.
NUMBERS = {"tear": 50, "wear": 2, "gold": 15, "chance": 70, "difficulty": 2, "wins": 2}


LOWEST = 0.5   # a part's aim mark stands no lower in the painting: your half of the table starts there


def later(n):
    return [{"type": "round_at_least", "value": n}]


# key, name, regions ([] = any road), what the stop says, lines, parts:
#   (key, name, share % of its Nexus, plating, text, abilities)
GIANTS = [
    ("karghul", "Karghul, the Walking Siege", ["Crimson Reach", "The Hellbreak", "Reign of Torment"],
     "A war beast as tall as a keep, with a siege tower chained to its back.",
     [("ram", "The Ram Horn", 22, 0, "Round End: Deal 2 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 2)])]),
      ("tower", "The Chained Tower", 26, 2, "Round Start from Round 2: Summon a Shieldwall Recruit.",
       [ab("round_start", [summon("base:shieldwall_recruit")], later(2))]),
      ("drums", "The Thunder Drums", 20, 0, "When an ally attacks, grant it +1|+0 this round.", [ab("ally_attacks", [temp("event_unit", 1, 0)])])]),
    ("ninth_wall", "The Ninth Wall", ["Iron Dominion", "The Void War", "Order of the Eternal Light"],
     "A fortress that got up and marched. Its garrison never climbed down.",
     [("gate", "The Iron Gate", 28, 3, "Round Start: Grant your weakest ally +0|+2.", [ab("round_start", [perm("weakest_ally", 0, 2)])]),
      ("ballista", "The Great Ballista", 20, 0, "Round Start: Deal 2 to the strongest enemy.", [ab("round_start", [dmg("strongest_enemy", 2)])]),
      ("barracks", "The Barracks", 22, 0, "Round Start from Round 2: Summon a Shieldwall Recruit.",
       [ab("round_start", [summon("base:shieldwall_recruit")], later(2))])]),
    ("hrimnar", "Hrimnar, the Walking Glacier", ["Frostmere"],
     "A mountain of old ice that has started to move south.",
     [("mantle", "The Ice Mantle", 28, 3, "Round Start: Give your strongest ally Barrier this round.",
       [ab("round_start", [kw("strongest_ally", "barrier", "round")])]),
      ("fist", "The Frozen Fist", 22, 0, "Round Start: Frostbite the strongest enemy.", [ab("round_start", [op("frostbite", target="strongest_enemy")])]),
      ("crown", "The Blizzard Crown", 20, 0, "Round End from Round 3: Deal 1 to all enemies.", [ab("round_end", [dmg("all_enemies", 1)], later(3))])]),
    ("thunderworks", "Old Thunderworks", ["Gearhaven", "Neon Verge", "The Ashfall Frontier"],
     "The first engine ever built in Gearhaven. Nobody remembers how to turn it off.",
     [("piston", "The Piston Arm", 24, 0, "Round End: Deal 2 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 2)])]),
      ("boiler", "The Boiler", 20, 0, "Round Start: Give all allies +1|+0 this round.", [ab("round_start", [temp("all_allies", 1, 0)])]),
      ("line", "The Endless Belt", 24, 0, "Round Start from Round 2: Summon a Gear Sprite.", [ab("round_start", [summon("base:gear_sprite")], later(2))])]),
    ("cindermaw", "Cindermaw, the Hungry Peak", ["Cinderholt", "The Drake Clans"],
     "A volcano with arms, and it is hungry.",
     [("jaw", "The Molten Jaw", 24, 0, "Round End from Round 2: Deal 3 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 3)], later(2))]),
      ("hide", "The Obsidian Hide", 28, 3, "When an ally survives damage, grant it +1|+0.", [ab("ally_survives_damage", [perm("event_unit", 1, 0)])]),
      ("embers", "The Ember Vents", 18, 0, "Round Start: Deal 1 to a random enemy, twice.", [ab("round_start", [dmg("random_enemy", 1), dmg("random_enemy", 1)])])]),
    ("mirefather", "Old Mirefather", ["Hollowfen", "The Gaslit Veil", "The Hollow Carnival"],
     "The bog stood up. Everything it ever swallowed is still inside.",
     [("hand", "The Root Hand", 22, 0, "Round Start: Stun the weakest enemy.", [ab("round_start", [op("stun", target="weakest_enemy")])]),
      ("lantern", "The Lantern Eye", 20, 0, "Round End: Drain 2 from the enemy Nexus.", [ab("round_end", [op("drain", target="enemy_nexus", amount=2)])]),
      ("belly", "The Bog Belly", 26, 2, "Round Start from Round 3: Revive your last dead ally.", [ab("round_start", [op("revive", count=1)], later(3))])]),
    ("reef", "The Reef That Walks", ["Saltspire", "The Moonward Isles"],
     "Sailors charted it as an island for three hundred years.",
     [("claw", "The Crusher Claw", 22, 0, "Round Start from Round 2: Deal 3 to the weakest enemy.", [ab("round_start", [dmg("weakest_enemy", 3)], later(2))]),
      ("shell", "The Coral Shell", 30, 4, "Round End: Heal all allies 2.", [ab("round_end", [heal("all_allies", 2)])]),
      ("siphon", "The Tide Siphon", 20, 0, "Round End from Round 3: Recall the weakest enemy.", [ab("round_end", [op("recall", target="weakest_enemy")], later(3))])]),
    ("oromel", "Oromel, Who Holds the Sky", ["Starweald", "The Starfall"],
     "He has held the sky up since the first night. Today he lets go with one hand.",
     [("hand", "The Raised Hand", 24, 0, "Round Start: Grant your strongest ally +1|+1.", [ab("round_start", [perm("strongest_ally", 1, 1)])]),
      ("mantle", "The Star Mantle", 26, 2, "When you summon an ally, grant it SpellShield.", [ab("ally_summoned", [kw("event_unit", "spellshield")])]),
      ("sky", "The Falling Sky", 20, 0, "Round End from Round 3: Deal 4 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 4)], later(3))])]),
    ("briar", "Grandfather Briar", ["Thornwild", "The Worldspine"],
     "The oldest tree in the Thornwild. It has never lost an argument with an axe.",
     [("arms", "The Thorn Arms", 22, 0, "When you summon an ally, deal 1 to the enemy Nexus.", [ab("ally_summoned", [dmg("enemy_nexus", 1)])]),
      ("bark", "The Old Bark", 28, 3, "Round End: Heal your Nexus 2.", [ab("round_end", [heal("own_nexus", 2)])]),
      ("seeds", "The Seed Crown", 20, 0, "Round Start: Summon a Bramble Shrew.", [ab("round_start", [summon("base:bramble_shrew")])])]),
    ("colossus", "The Buried Colossus", ["The Gilded Necropolis"],
     "Half of it is still under the ground. The other half is looking at you.",
     [("fist", "The Stone Fist", 24, 0, "Round End from Round 2: Deal 3 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 3)], later(2))]),
      ("shield", "The Sunken Shield", 28, 3, "When you summon an ally, grant it Tough.", [ab("ally_summoned", [kw("event_unit", "tough")])]),
      ("eye", "The Burning Eye", 18, 0, "Round Start: Deal 2 to the weakest enemy.", [ab("round_start", [dmg("weakest_enemy", 2)])])]),
    ("marrowgant", "Marrowgant, Heap of Kings", [],
     "Nine buried kings, one body, and no agreement about who rules it.",
     [("hand", "The Grave Hand", 22, 0, "When an ally dies, deal 1 to the enemy Nexus.", [ab("ally_dies", [dmg("enemy_nexus", 1)])]),
      ("cage", "The Rib Cage", 24, 2, "Round Start from Round 2: Summon a Spectral Hound.", [ab("round_start", [summon("base:spectral_hound")], later(2))]),
      ("skull", "The Crowned Skull", 20, 0, "Round Start: Give the strongest enemy -2|-0 this round.", [ab("round_start", [temp("strongest_enemy", -2, 0)])])]),
    ("vorthun", "Vorthun, the Standing Storm", [],
     "A storm that liked the look of legs.",
     [("hand", "The Thunder Hand", 22, 0, "Round Start: Deal 2 to a random enemy.", [ab("round_start", [dmg("random_enemy", 2)])]),
      ("cloak", "The Cloud Cloak", 24, 2, "Round Start: Give your strongest ally Elusive this round.", [ab("round_start", [kw("strongest_ally", "elusive", "round")])]),
      ("eye", "The Storm Eye", 20, 0, "Round End: Deal 2 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 2)])])]),
]


def power_id(giant, part):
    return "base:giant_%s_%s" % (giant, part)


def giants():
    out = []
    for key, name, regions, about, parts in GIANTS:
        out.append({"id": key, "name": name, "regions": regions, "about": about,
                    "parts": [dict([("id", k), ("name", n), ("power", power_id(key, k)), ("share", share), ("spot", [SPOTS[key][k][0], min(LOWEST, SPOTS[key][k][1])])] + ([("plating", plating)] if plating else []))
                              for k, n, share, plating, _t, _a in parts]})
    return {"schema_version": 1, "about": "Giant bosses, written by tools/giants_batch1.py (src/engine/giant.gd, src/adventure/giants.gd).",
            "numbers": NUMBERS, "giants": out}


def powers():
    out = []
    for key, _name, _regions, _about, parts in GIANTS:
        for k, n, _share, _plating, text, abilities in parts:
            out.append({"id": power_id(key, k), "name": n, "rarity": "epic", "text": "Giant part. " + text, "abilities": abilities,
                        "weight": 0, "giant_part": {"giant": key, "part": k}})
    return {"schema_version": 1, "powers": out}


def main():
    keys = [g[0] for g in GIANTS]
    assert len(set(keys)) == len(keys), "duplicate giants"
    if "--check" in sys.argv:
        for path, want in [(GIANTS_FILE, giants()), (POWERS_FILE, powers())]:
            with open(os.path.join(ROOT, path), encoding="utf-8") as f:
                if json.load(f) != want:
                    print("%s is out of date: run python tools/giants_batch1.py" % path)
                    sys.exit(1)
        print("giants ok: %d" % len(GIANTS))
        return
    os.makedirs(os.path.join(ROOT, "assets/giants"), exist_ok=True)
    write_json(GIANTS_FILE, giants())
    write_json(POWERS_FILE, powers())
    print("wrote %d giants, %d part powers" % (len(GIANTS), len(powers()["powers"])))


if __name__ == "__main__":
    main()
