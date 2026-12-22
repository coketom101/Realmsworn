"""Wild monsters batch 1 (2026-12-22, Thomas: "three-way battles: a wild monster joins some fights, and whoever lands
the last hit takes its power").

Sixteen monsters, at least one per base region and four for any road. A monster joins a battle at Round 2, attacks both
sides every round and leaves its power to whoever lands the last hit (src/engine/monster.gd has the rules,
src/adventure/monsters.gd says which stops have one).

Writes
  assets/monsters/monsters.json       the monsters and the numbers they all share
  content/base/powers/monsters.json   what each leaves behind, base:monster_<key> ("monster_power", weight 0: never offered)
No art of their own: a monster wears the picture of a card the game already has (`card`), and its power's icon is cut out
of that picture around `face`. `--icons` cuts the icons, `--check` compares the files and the icons (tests).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import ab, dmg, draw, heal, kw, op, perm, summon, temp, ROOT, write_json  # noqa: E402

MONSTERS_FILE = "assets/monsters/monsters.json"
POWERS_FILE = "content/base/powers/monsters.json"
PREFIX = "Monster power. "
ICON = 512

# Shared numbers (src/engine/monster.gd): share = its health as a percent of the enemy Nexus, min = at least that much,
# bite = its hits as a percent of the smaller Nexus, arrives = the round it joins, gold = paid for the last hit after a
# win. chance = percent of the battle stops with no other special rule that have one, wins = the battles a new player
# has won first.
NUMBERS = {"share": 35, "min": 8, "bite": 8, "arrives": 2, "gold": 15, "chance": 60, "wins": 3}

# key, name, short name, regions ([] = any road), card whose picture it wears, face (x, y and half its width, all as
# shares of the picture's width and height), what is said about it, attacks (Monster.MOVES, in turn), power:
#   (name, text, abilities)
MONSTERS = [
    ("tyrant", "Redjaw, the Gorge Tyrant", "Redjaw", ["Crimson Reach", "The Hellbreak", "Reign of Torment"],
     "expansion1:gorge_tyrant", (0.74, 0.20, 0.26), "It hunts by sound, and a battle is very loud.", ["maul", "slam"],
     ("Redjaw's Hunger", "Round Start: Give your strongest ally +3|+0 and Overwhelm this round.",
      [ab("round_start", [temp("strongest_ally", 3, 0), kw("strongest_ally", "overwhelm", "round")])])),
    ("yeti", "Grumm, the White Fury", "Grumm", ["Frostmere"],
     "base:tundra_yeti_brute", (0.52, 0.17, 0.28), "You are standing on its roof.", ["chill", "maul"],
     ("Grumm's Fury", "Round Start: Frostbite the strongest enemy.", [ab("round_start", [op("frostbite", target="strongest_enemy")])])),
    ("wyrm", "Isgrael, the First Winter", "Isgrael", ["Frostmere"],
     "base:hoarfrost_wyrm", (0.66, 0.16, 0.28), "It sleeps under the snow until somebody shouts.", ["sweep", "chill"],
     ("Breath of the First Winter", "Round Start: Deal 1 to all enemies.", [ab("round_start", [dmg("all_enemies", 1)])])),
    ("golem", "Number Nine", "Number Nine", ["Gearhaven", "Neon Verge", "Iron Dominion", "The Ashfall Frontier"],
     "base:furnace_golem", (0.56, 0.20, 0.28), "The other eight listened to orders.", ["slam", "maul"],
     ("Number Nine's Furnace", "Round Start: Grant your strongest ally +1|+1.", [ab("round_start", [perm("strongest_ally", 1, 1)])])),
    ("magma", "Burrok, the Walking Fire", "Burrok", ["Cinderholt", "The Drake Clans"],
     "base:magma_colossus", (0.50, 0.17, 0.30), "It wants the whole valley warm.", ["sweep", "slam"],
     ("Burrok's Blood", "Round End: Deal 3 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 3)])])),
    ("hydra", "Many-Throated Ossa", "Ossa", ["Hollowfen", "The Forgotten One"],
     "base:swamp_hydra", (0.52, 0.24, 0.42), "Every head is hungry and none of them share.", ["gulp", "maul"],
     ("Another Head", "When an ally dies, grant your strongest ally +1|+1.", [ab("ally_dies", [perm("strongest_ally", 1, 1)])])),
    ("matron", "Mother Skitter", "Mother Skitter", ["Hollowfen", "The Hollow Carnival"],
     "base:broodheart_matron", (0.50, 0.15, 0.28), "She brought the children.", ["gulp", "sweep"],
     ("Skitter's Children", "Round Start: Summon a Broodling.", [ab("round_start", [summon("base:broodling")])])),
    ("kraken", "Old Barnacle", "Old Barnacle", ["Saltspire", "The Moonward Isles"],
     "base:reefback_kraken", (0.46, 0.22, 0.36), "The tide came in, and it had arms.", ["daze", "slam"],
     ("Barnacle's Grip", "Round Start: Stun the weakest enemy.", [ab("round_start", [op("stun", target="weakest_enemy")])])),
    ("stag", "The Stag That Fell", "The Stag", ["Starweald", "The Starfall", "Hikari Academy"],
     "base:comet_stag", (0.66, 0.20, 0.32), "It lights the field for both armies, then runs them down.", ["slam", "daze"],
     ("Light of the Fallen Stag", "Round Start: Draw 1.", [ab("round_start", [draw(1)])])),
    ("behemoth", "Grandmother Moss", "Grandmother Moss", ["Thornwild", "The Worldspine"],
     "base:thornback_behemoth", (0.76, 0.32, 0.24), "The forest has asked for quiet.", ["maul", "sweep"],
     ("Moss on Every Shoulder", "Round Start: Grant all allies +0|+1.", [ab("round_start", [perm("all_allies", 0, 1)])])),
    ("hound", "The Hound of Harrow Moor", "The Hound", ["The Gaslit Veil"],
     "beyond:moor_hound_alpha", (0.50, 0.22, 0.28), "It was here before the moor had a name.", ["daze", "maul"],
     ("Howl over Harrow Moor", "Round Start: Give all allies Fearsome this round and your strongest ally +2|+0.",
      [ab("round_start", [kw("all_allies", "fearsome", "round"), temp("strongest_ally", 2, 0)])])),
    ("crocodile", "Old Patience", "Old Patience", ["The Gilded Necropolis"],
     "beyond:dune_crocodile", (0.76, 0.38, 0.24), "It has waited four dynasties for lunch.", ["gulp", "maul"],
     ("Patience Rewarded", "Round Start: Deal 3 to the weakest enemy.", [ab("round_start", [dmg("weakest_enemy", 3)])])),
    ("wurm", "The Swallower Below", "The Swallower", [],
     "base:dune_wurm", (0.66, 0.20, 0.32), "The ground was only its ceiling.", ["gulp", "slam"],
     ("The Long Swallow", "Round End: Deal 2 to the weakest enemy and heal your Nexus 2.",
      [ab("round_end", [dmg("weakest_enemy", 2), heal("own_nexus", 2)])])),
    ("roc", "Wide Shadow", "Wide Shadow", [],
     "base:roc_of_the_peaks", (0.68, 0.24, 0.30), "When it got dark, nobody looked up in time.", ["slam", "maul"],
     ("Under Wide Shadow", "Round Start: Give your strongest ally +2|+0 and Elusive this round.",
      [ab("round_start", [temp("strongest_ally", 2, 0), kw("strongest_ally", "elusive", "round")])])),
    ("wyvern", "Queen Sarrith", "Queen Sarrith", [],
     "base:wyvern_matriarch", (0.50, 0.17, 0.30), "You are both too close to the nest.", ["sweep", "slam"],
     ("Sarrith's Clutch", "Round Start: Summon a Spark Whelp.", [ab("round_start", [summon("base:spark_whelp")])])),
    ("eagle", "Skytalon", "Skytalon", [],
     "base:storm_eagle_lord", (0.60, 0.28, 0.36), "The storm has claws.", ["maul", "slam"],
     ("Skytalon's Lightning", "When an ally attacks, deal 1 to a random enemy.", [ab("ally_attacks", [dmg("random_enemy", 1)])])),
]


def power_id(key):
    return "base:monster_" + key


def monsters():
    out = []
    for key, name, short, regions, card, face, about, moves, _power in MONSTERS:
        out.append({"id": key, "name": name, "short": short, "regions": regions, "card": card, "face": [face[0], face[1]],
                    "about": about, "moves": moves, "power": power_id(key)})
    return {"schema_version": 1, "about": "Wild monsters, written by tools/monsters_batch1.py (src/engine/monster.gd, src/adventure/monsters.gd).",
            "numbers": NUMBERS, "monsters": out}


def powers():
    return {"schema_version": 1, "powers": [
        {"id": power_id(m[0]), "name": m[8][0], "rarity": "epic", "text": PREFIX + m[8][1], "abilities": m[8][2], "weight": 0,
         "monster_power": m[0]} for m in MONSTERS]}


def icon_path(key):
    return os.path.join(ROOT, "art", "powers", power_id(key).replace(":", "--") + ".jpg")


def card_path(card):
    return os.path.join(ROOT, "art", "cards", card.replace(":", "--") + ".jpg")


def icons():
    from PIL import Image
    for key, _n, _s, _r, card, (x, y, half), *_rest in MONSTERS:
        im = Image.open(card_path(card)).convert("RGB")
        r = half * im.width
        cx = min(max(x * im.width, r), im.width - r)
        cy = min(max(y * im.height, r), im.height - r)
        im.crop((round(cx - r), round(cy - r), round(cx + r), round(cy + r))).resize((ICON, ICON), Image.LANCZOS).save(icon_path(key), quality=85, optimize=True)
    print("cut %d icons" % len(MONSTERS))


def check():
    bad = []
    for path, want in [(MONSTERS_FILE, monsters()), (POWERS_FILE, powers())]:
        with open(os.path.join(ROOT, path), encoding="utf-8") as f:
            if json.load(f) != want:
                bad.append("%s is out of date: run python tools/monsters_batch1.py" % path)
    for m in MONSTERS:
        for p in (icon_path(m[0]), card_path(m[4])):
            if not os.path.exists(p):
                bad.append("missing picture: " + os.path.relpath(p, ROOT))
    return bad


def main():
    keys = [m[0] for m in MONSTERS]
    assert len(set(keys)) == len(keys), "duplicate monsters"
    if "--check" in sys.argv:
        bad = check()
        print("\n".join(bad) or "monsters ok: %d" % len(MONSTERS))
        sys.exit(1 if bad else 0)
    os.makedirs(os.path.join(ROOT, "assets", "monsters"), exist_ok=True)
    write_json(MONSTERS_FILE, monsters())
    write_json(POWERS_FILE, powers())
    print("wrote %d monsters and their powers" % len(MONSTERS))
    if "--icons" in sys.argv:
        icons()


if __name__ == "__main__":
    main()
