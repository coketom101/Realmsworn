"""Deck Bonds (2026-12-10, Thomas: small run-wide bonuses for building a deck around one keyword or subtype).

Writes content/base/deck_bonds.json (content kind "deck_bonds", read by src/content/deck_bonds.gd). A bond counts
the cards of your run deck (copies count, items' keywords count) that carry its keyword, or for the Kinship bond
the cards of each subtype, and turns on a tier at 4, 8 and 12 cards (Kinship at 12, 18 and 24: starting decks
already hold about ten cards of their champion's kind, so Kinship rewards picking more of them). Every tier whose count is met is on, like
relic sets. Tiers hold their abilities inline: the game builds a power for each tier on demand
("<bond id>=<tier>" and, for Kinship, "<bond id>=<tier>=<subtype>"), so they need no picture, never show in power
lists or offers, and the Kinship tiers work for every subtype of every pack.

Placeholders in the Kinship bond: {subtype} (id), {name}, {plural}, {a_name} ("a Beast" / "an Elemental").

Run: python tools/deck_bonds.py           (writes the file)
     python tools/deck_bonds.py --check   (exit 1 when the file differs from this script)
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "content", "base", "deck_bonds.json")
COUNTS = [4, 8, 12]
KIN_COUNTS = [12, 18, 24]


def group_buff(keyword, power, health, trigger="game_start", everywhere=False):
    eff = {"op": "buff", "target": "all_allies", "power": power, "health": health, "duration": "permanent", "with_keyword": keyword}
    if everywhere:
        eff["everywhere"] = True
    return {"trigger": trigger, "effects": [eff]}


def on_unit(trigger, keyword, effects, once=False):
    a = {"trigger": trigger, "conditions": [{"type": "event_unit_has_keyword", "keyword": keyword}], "effects": effects}
    if once:
        a["restriction"] = {"per_round": 1}
    return a


# keyword id, name, tier I stats, tier II (text, ability)
KEYWORDS = [
    ("tough", "Tough", (0, 2), ("When a Tough ally survives damage, grant it +1|+0.",
        on_unit("ally_survives_damage", "tough", [{"op": "buff", "target": "event_unit", "power": 1, "health": 0, "duration": "permanent"}]))),
    ("elusive", "Elusive", (1, 0), ("Once a round, when an Elusive ally strikes the enemy Nexus, draw 1.",
        on_unit("ally_strikes_nexus", "elusive", [{"op": "draw", "amount": 1}], once=True))),
    ("overwhelm", "Overwhelm", (1, 0), ("When an Overwhelm ally attacks, grant it +2|+0 this round.",
        on_unit("ally_attacks", "overwhelm", [{"op": "buff", "target": "event_unit", "power": 2, "health": 0, "duration": "round"}]))),
    ("challenger", "Challenger", (1, 1), ("Once a round, when a Challenger ally attacks, grant it Barrier this round.",
        on_unit("ally_attacks", "challenger", [{"op": "grant_keyword", "target": "event_unit", "keyword": "barrier", "duration": "round"}], once=True))),
    ("quick_attack", "Quick Attack", (1, 0), ("When a Quick Attack ally strikes the enemy Nexus, deal 1 to the enemy Nexus.",
        on_unit("ally_strikes_nexus", "quick_attack", [{"op": "damage", "target": "enemy_nexus", "amount": 1}]))),
    ("fearsome", "Fearsome", (1, 0), ("Once a round, when a Fearsome ally attacks, give the strongest enemy -2|-0 this round.",
        on_unit("ally_attacks", "fearsome", [{"op": "buff", "target": "strongest_enemy", "power": -2, "health": 0, "duration": "round"}], once=True))),
    ("lifesteal", "Lifesteal", (1, 0), ("When a Lifesteal ally strikes the enemy Nexus, grant it +1|+1.",
        on_unit("ally_strikes_nexus", "lifesteal", [{"op": "buff", "target": "event_unit", "power": 1, "health": 1, "duration": "permanent"}]))),
    ("regeneration", "Regeneration", (0, 2), ("When a Regeneration ally blocks, grant it +1|+1.",
        on_unit("ally_blocks", "regeneration", [{"op": "buff", "target": "event_unit", "power": 1, "health": 1, "duration": "permanent"}]))),
    ("barrier", "Barrier", (1, 1), ("Round Start: Grant your weakest ally Barrier this round.",
        {"trigger": "round_start", "effects": [{"op": "grant_keyword", "target": "weakest_ally", "keyword": "barrier", "duration": "round"}]})),
    ("scout", "Scout", (1, 0), ("Once a round, when a Scout ally attacks, draw 1.",
        on_unit("ally_attacks", "scout", [{"op": "draw", "amount": 1}], once=True))),
]


def stats_text(p, h):
    return "+%d|+%d" % (p, h)


def keyword_bond(kw, name, first, second):
    return {
        "id": "base:bond_" + kw, "name": name + " Bond", "keyword": kw,
        "text": "Build your deck around %s cards." % name,
        "tiers": [
            {"count": COUNTS[0], "text": "Your %s allies have Everywhere %s." % (name, stats_text(*first)),
             "abilities": [group_buff(kw, first[0], first[1], everywhere=True)]},
            {"count": COUNTS[1], "text": second[0], "abilities": [second[1]]},
            {"count": COUNTS[2], "text": "Round Start: Grant your %s allies +1|+1." % name,
             "abilities": [group_buff(kw, 1, 1, trigger="round_start")]},
        ],
    }


def kin_buff(power, health, trigger="game_start", everywhere=False):
    eff = {"op": "buff", "target": "all_allies", "power": power, "health": health, "duration": "permanent", "with_subtype": "{subtype}"}
    if everywhere:
        eff["everywhere"] = True
    return {"trigger": trigger, "effects": [eff]}


KINSHIP = {
    "id": "base:bond_kin", "name": "Kinship", "subtype": "*",
    "text": "Build your deck around one kind of unit (any subtype).",
    "tiers": [
        {"count": KIN_COUNTS[0], "text": "Your {plural} have Everywhere +1|+0.", "abilities": [kin_buff(1, 0, everywhere=True)]},
        {"count": KIN_COUNTS[1], "text": "When you summon {a_name}, grant it +1|+1.",
         "abilities": [{"trigger": "ally_summoned", "conditions": [{"type": "event_card_subtype", "subtype": "{subtype}"}],
                        "effects": [{"op": "buff", "target": "event_unit", "power": 1, "health": 1, "duration": "permanent"}]}]},
        {"count": KIN_COUNTS[2], "text": "Round Start: Grant your {plural} +1|+1.", "abilities": [kin_buff(1, 1, trigger="round_start")]},
    ],
}


def build():
    bonds = [keyword_bond(*row) for row in KEYWORDS] + [KINSHIP]
    return {"schema_version": 1, "deck_bonds": bonds}


def dump(doc):
    return json.dumps(doc, indent=1, ensure_ascii=False) + "\n"


def main():
    text = dump(build())
    if "--check" in sys.argv:
        have = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if have != text:
            print("content/base/deck_bonds.json differs from tools/deck_bonds.py: run python tools/deck_bonds.py")
            sys.exit(1)
        print("deck bonds up to date")
        return
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("wrote %s (%d bonds)" % (os.path.relpath(OUT, ROOT), len(build()["deck_bonds"])))


if __name__ == "__main__":
    main()
