#!/usr/bin/env python3
"""Your stronghold (src/progression/stronghold.gd): what each room's levels cost and unlock, how stone is earned, and the
words of the page. Writes assets/stronghold/stronghold.json.

    python tools/stronghold.py            writes the file
    python tools/stronghold.py --check    exits 1 when it differs or something is wrong

A level's `bonus` holds level-reward and bonus-star keys (Progression.combine_bonuses: rerolls, revives, regen, vision, perks
...); its `extra` holds the stronghold's own (EXTRA below; read with Stronghold.extra). Levels add up. Perks only ever help
the player: they open choices and pay outside battles, so enemies need no answer to them.
"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "stronghold", "stronghold.json")

COSTS = [10, 20, 35, 55, 80]
STONE = {"won": 10, "lost": 4, "nightmare": 5, "freed": 25, "expedition": {"short": 1, "medium": 2, "long": 4}}
EXTRA = ["champion_xp_percent", "relic_cost_percent", "expedition_hours", "expedition_slots", "dark_runs", "champion_item"]
BONUS = ["rerolls", "revives", "regen", "vision"]
PERKS = ["card_options", "power_options", "item_options", "support_options", "support_item_bonus", "shop_discount"]


def lv(name, text, story, bonus=None, **extra):
    row = {"name": name, "text": text, "story": story}
    if bonus:
        row["bonus"] = bonus
    if extra:
        row["extra"] = extra
    return row


# x, y: where the room's plaque stands on the painting; box: its part of the painting (0-1: left, top, right, bottom).
ROOMS = {
    "forge": {"name": "The Forge", "line": "Better gear on every road.", "x": 0.235, "y": 0.535, "box": [0.0, 0.0, 0.40, 0.53], "levels": [
        lv("A lit furnace", "Item rewards show 1 more item.", "The first fire in forty years. It took three tries and one eyebrow.", {"perks": {"item_options": 1}}),
        lv("Honest scales", "Shop prices are 10% lower.", "Merchants bargain differently with people who own an anvil.", {"perks": {"shop_discount": 10}}),
        lv("The deep anvil", "Levelling up relics costs 20% less.", "Under the rubble stood a second anvil, older than the walls.", relic_cost_percent=20),
        lv("Gifts for guests", "Support champions arrive with 1 more item.", "Nobody leaves the forge with empty hands any more.", {"perks": {"support_item_bonus": 1}}),
        lv("The master's hand", "Your champion starts every adventure with a random rare item.", "Two chimneys, three anvils, and a smith who hums.", champion_item=1),
    ]},
    "library": {"name": "The Library", "line": "More to choose from, and more learned.", "x": 0.487, "y": 0.415, "box": [0.33, 0.0, 0.62, 0.42], "levels": [
        lv("Dry shelves", "Start every adventure with 1 more reroll.", "The roof holds. Half the books forgave the rain.", {"rerolls": 1}),
        lv("The reading table", "Champions earn 10% more XP.", "Somebody carved a rude word in it a century ago. It stays.", champion_xp_percent=10),
        lv("The card index", "Card rewards show 1 more card.", "Nine thousand small drawers, and somebody has read them all.", {"perks": {"card_options": 1}}),
        lv("Night classes", "Champions earn 15% more XP on top.", "The candles burn until morning. So do the arguments.", champion_xp_percent=15),
        lv("The star globe", "Power rewards show 1 more power.", "It turned by itself on the first night, and has not been wrong yet.", {"perks": {"power_options": 1}}),
    ]},
    "war_room": {"name": "The War Room", "line": "See further, send more, come back.", "x": 0.765, "y": 0.555, "box": [0.56, 0.08, 1.0, 0.56], "levels": [
        lv("The watchtower", "You see 2 more steps ahead on adventure maps.", "On a clear night you can count the campfires of three lands.", {"vision": 2}),
        lv("Fresh horses", "A finished adventure brings expeditions 2 hours nearer on top.", "Riders change here now, and complain about the soup.", expedition_hours=2),
        lv("The map table", "One more expedition can be out.", "Little painted figures, one for everybody who is away.", expedition_slots=1),
        lv("Beacon fires", "Heal 2 after every battle won, and the Dark needs one more adventure to spread.", "It can see the light from very far away. Good.", {"regen": 2}, dark_runs=1),
        lv("The last reserve", "Start every adventure with 1 more revive.", "A door at the back, a boat, and someone who always comes.", {"revives": 1}),
    ]},
}
INTRO = {"title": "It was yours all along", "text": "A letter, a rusty key and a bill for forty years of unpaid roof tax. The old keep above the clouds "
         "is a ruin, but it is your ruin. Every adventure you finish brings stone home. The rest is up to you.", "button": "OPEN THE GATE"}
GRAND = "Every window is lit. People far below point up and say: somebody lives there again."
# What people at home are up to: {a} and {b} are champions who are not away (calm ones; they never fight).
HEARTH = [
    "{a} and {b} are playing cards by the fire. Both are cheating.",
    "{a} fell asleep in the good chair. {b} is waiting for it.",
    "{a} is teaching {b} to whistle. The dogs have left.",
    "{b} asked {a} for one story. That was three hours ago.",
    "{a} cooked. {b} is being polite about it.",
    "{a} and {b} have not spoken since the chess game.",
    "{a} is counting the stars from the wall. {b} brought a blanket.",
    "{b} found a hidden door. {a} found that it is a cupboard.",
    "{a} is sharpening everything. {b} has hidden the spoons.",
    "{a} and {b} are arguing about which road is the prettiest.",
    "{a} hung up a lantern for everyone who is still out. {b} keeps it lit.",
    "{b} is winning at arm wrestling. {a} says the table is crooked.",
    "{a} wrote a song about the soup. {b} wrote a second verse.",
    "{a} is mending {b}'s cloak, badly and with great care.",
    "{b} keeps the gate tonight. {a} keeps {b} company.",
    "{a} brought home a cat. {b} says it was the cat's idea.",
]


def build():
    return {"_about": "Written by tools/stronghold.py: change it there.", "costs": COSTS, "stone": STONE, "rooms": ROOMS, "order": list(ROOMS),
            "intro": INTRO, "grand": GRAND, "hearth": HEARTH}


def problems():
    out = []
    for r, room in ROOMS.items():
        if len(room["levels"]) != len(COSTS):
            out.append("%s: %d levels, %d costs" % (r, len(room["levels"]), len(COSTS)))
        for row in room["levels"]:
            what = "%s, %s" % (r, row["name"])
            if len(row["text"]) > 100:
                out.append("%s: text too long" % what)
            if not row.get("bonus") and not row.get("extra"):
                out.append("%s: unlocks nothing" % what)
            out += ["%s: unknown extra %s" % (what, k) for k in row.get("extra", {}) if k not in EXTRA]
            out += ["%s: unknown bonus %s" % (what, k) for k in row.get("bonus", {}) if k not in BONUS + ["perks"]]
            out += ["%s: unknown perk %s" % (what, k) for k in row.get("bonus", {}).get("perks", {}) if k not in PERKS]
    if len(set(HEARTH)) != len(HEARTH):
        out.append("a hearth line twice")
    return out


def main():
    bad = problems()
    text = json.dumps(build(), indent=1, ensure_ascii=False) + "\n"
    if "--check" in sys.argv:
        if not os.path.exists(OUT) or open(OUT, encoding="utf-8").read() != text:
            bad.append("assets/stronghold/stronghold.json differs: run python tools/stronghold.py")
    elif not bad:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        with open(OUT, "w", encoding="utf-8") as f:
            f.write(text)
        print("wrote", os.path.relpath(OUT, ROOT))
    print("\n".join(bad) or "stronghold ok: %d rooms, %d stone for all of it" % (len(ROOMS), sum(COSTS) * len(ROOMS)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
