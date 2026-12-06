"""Keyword buffs (overhaul Phase 3, 2026-12-06): stronger rules text and abilities for the keywords that played far
below what cards pay for them (measured with tools/keyword_sim.gd; report docs/balance/keyword_buffs_2026-12-06.md).

Engine-run keywords (Challenger, Fearsome, Overwhelm, Fated, Lurk, Gloom, Fury ...) change in src/engine/combat.gd
under rules version 4; this script only writes their new text. Keywords whose rules are abilities get new abilities,
and the abilities they had before go in "abilities_before" {"rules": 4, ...} so a battle saved under older rules
replays the same (Combat.keyword_abilities).

Edits keywords.json files of every pack in place by id and keeps each file's layout. Re-run it after any script that
rewrites keyword files (keywords_content*.py, beyond_batchN.py, balance_astralab.py).
    python tools/keyword_buffs.py           apply
    python tools/keyword_buffs.py --check   report keywords that are not buffed yet (exit 1); tests run it
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RULES = 4   # Combat.KW_RULES


def buff(target, power, health, duration="permanent"):
    return {"op": "buff", "target": target, "power": power, "health": health, "duration": duration}


CHAMPION_ATTACKS = [{"type": "event_unit_is_champion"}]

# id -> new text, and (for ability keywords) the new abilities.
BUFFS = {
    # Engine-run (combat.gd, rules 4): text only.
    "challenger": {"text": "When attacking, can choose which enemy must block it, and strikes that enemy first."},
    "fearsome": {"text": "Can only be blocked by units with 4 or more Power."},
    "brash": {"text": "Can only be blocked by units with 4 or more Health."},
    "overwhelm": {"text": "Excess damage dealt to a blocker hits the enemy Nexus. Its hits on the enemy Nexus deal 1 more."},
    "fated": {"text": "Each time you target this with a spell, it gets +1|+1."},
    "hallowed": {"text": "When this dies, your other allies get +1|+0 for good."},
    "lurk": {"text": "While in your hand or deck, gets +1|+0 each time you attack."},
    "gloom": {"text": "Has +2|+0 while your Nexus is at half health or less (or at 10 or less)."},
    "augment": {"text": "Gets +1|+1 each time you create a card."},
    "evolve": {"text": "Gets +2|+2 once your allies, this one included, have 5 or more different keywords."},
    "attune": {"text": "When summoned, gain 2 spell mana."},
    "regeneration": {"text": "Heals fully at Round Start and gets +0|+1."},
    "fury": {"text": "Gets +2|+2 each time it kills a unit."},
    "formidable": {"text": "Strikes with its Health instead of its Power, and gets +0|+1 each time it strikes."},
    "vulnerable": {"text": "Takes 1 more damage. Any attacker can force this unit to block."},
    # Ability keywords.
    "scout": {"text": "When I attack, I get +1|+0 this round. The first all-Scout attack each round keeps your attack token.",
              "abilities": [{"trigger": "on_attack", "effects": [buff("self", 1, 0, "round")]}]},
    "warcry": {"text": "When one of your champions attacks, I get +1|+1.",
               "abilities": [{"trigger": "ally_attacks", "conditions": CHAMPION_ATTACKS, "effects": [buff("self", 1, 1)]}]},
    "oathbound": {"text": "When one of your champions attacks, I join the attack and get +1|+0 this round.",
                  "abilities": [{"trigger": "ally_attacks", "conditions": CHAMPION_ATTACKS, "effects": [buff("self", 1, 0, "round")]}]},
    "mantle": {"text": "When another ally dies, I take its keywords and get +1|+1 (+3|+3 if it was a champion).",
               "abilities": [{"trigger": "ally_dies", "effects": [{"op": "inherit", "target": "self"}, buff("self", 1, 1)]},
                             {"trigger": "ally_dies", "conditions": [{"type": "event_card_is_champion"}], "effects": [buff("self", 2, 2)]}]},
    "martyr": {"text": "When I die, grant your champions in play and in hand +2|+2.",
               "abilities": [{"trigger": "on_death", "effects": [buff("ally_champions", 2, 2),
                                                                 {"op": "buff_hand", "cards": "hand_champions", "power": 2, "health": 2}]}]},
    "inspire": {"text": "When summoned, grant your champions in play and in hand +1|+1.",
                "abilities": [{"trigger": "on_summon", "effects": [buff("ally_champions", 1, 1),
                                                                   {"op": "buff_hand", "cards": "hand_champions", "power": 1, "health": 1}]}]},
    "echo_of_legend": {"text": "When one of your champions levels up, I get +3|+3.",
                       "abilities": [{"trigger": "champion_levels_up", "effects": [buff("self", 3, 3)]}]},
    "spellbound": {"text": "When you cast a spell, I get +1|+1 this round.",
                   "abilities": [{"trigger": "spell_cast", "effects": [buff("self", 1, 1, "round")]}]},
    "grudge": {"text": "When another ally dies, I get +1|+1.",
               "abilities": [{"trigger": "ally_dies", "effects": [buff("self", 1, 1)]}]},
    "momentum": {"text": "When I attack, I get +1|+1 for good.",
                 "abilities": [{"trigger": "on_attack", "effects": [buff("self", 1, 1)]}]},
    "afterimage": {"text": "When I die, summon a copy of me without Afterimage.",
                   "abilities": [{"trigger": "on_death", "effects": [{"op": "summon_copy", "ephemeral": False, "without": "afterimage"}]}]},
    "undertow": {"text": "When I block a follower, return it to its owner's hand.",
                 "abilities": [{"trigger": "on_block", "conditions": [{"type": "not", "condition": {"type": "event_unit_is_champion"}}],
                                "effects": [{"op": "recall", "target": "event_unit"}]}]},
    "pickpocket": {"text": "When I attack, steal the top card of the enemy deck into your hand. It costs 1 less.",
                   "abilities": [{"trigger": "on_attack", "effects": [{"op": "steal_card", "from": "deck", "amount": 1},
                                                                      {"op": "reduce_cost", "cards": "newest_hand_card", "amount": 1}]}]},
    "omen": {"text": "When summoned, Foresee 2, then draw 1.",
             "abilities": [{"trigger": "on_summon", "effects": [{"op": "foresee", "amount": 2}, {"op": "draw", "amount": 1}]}]},
    # Worlds Beyond keywords that played far below their cost.
    "beyond:iai": {"text": "When I block, I draw and cut first: deal 3 to the attacker.",
                   "abilities": [{"trigger": "on_block", "effects": [{"op": "damage", "target": "event_unit", "amount": 3}]}]},
    "beyond:psi": {"text": "When summoned: The strongest enemy gets -3|-0 this round.",
                   "abilities": [{"trigger": "on_summon", "effects": [buff("strongest_enemy", -3, 0, "round"),
                                                                      {"op": "add_counter", "counter": "psi", "amount": 1}]}]},
    "beyond:vigil": {"text": "When I block, I get +2|+2.",
                     "abilities": [{"trigger": "on_block", "effects": [buff("self", 2, 2), {"op": "add_counter", "counter": "vigils", "amount": 1}]}]},
    "beyond:carrion": {"text": "When an enemy dies, I get +2|+0.",
                       "abilities": [{"trigger": "enemy_dies", "effects": [buff("self", 2, 0), {"op": "add_counter", "counter": "feasts", "amount": 1}]}]},
    "beyond:riddle": {"text": "When summoned, Foresee 2, then draw 1.",
                      "abilities": [{"trigger": "on_summon", "effects": [{"op": "foresee", "amount": 2}, {"op": "draw", "amount": 1}]}]},
}


def keyword_files():
    out = []
    for pack in [os.path.join(ROOT, "content", "base")] + sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*"))):
        out += [f for f in [os.path.join(pack, "keywords.json")] + sorted(glob.glob(os.path.join(pack, "keywords", "*.json"))) if os.path.exists(f)]
    return out


def apply_one(entry, want):
    """Returns True when the entry changed."""
    before = json.dumps(entry, sort_keys=True)
    if "abilities" in want and entry.get("abilities") != want["abilities"]:
        if "abilities_before" not in entry:
            entry["abilities_before"] = {"rules": RULES, "abilities": entry.get("abilities", [])}
        entry["abilities"] = want["abilities"]
    entry["text"] = want["text"]
    return json.dumps(entry, sort_keys=True) != before


def pending():
    """Ids whose text or abilities differ from BUFFS, and ids in BUFFS that no file has."""
    found = set()
    out = []
    for f in keyword_files():
        for k in json.load(open(f, encoding="utf-8"))["keywords"]:
            if k["id"] in BUFFS:
                found.add(k["id"])
                want = BUFFS[k["id"]]
                if k.get("text") != want["text"] or ("abilities" in want and (k.get("abilities") != want["abilities"] or "abilities_before" not in k)):
                    out.append(k["id"])
    out += sorted(set(BUFFS) - found)
    return out


def main():
    if "--check" in sys.argv:
        bad = pending()
        if bad:
            print("keyword buffs not applied: " + ", ".join(bad) + " (run python tools/keyword_buffs.py)")
            sys.exit(1)
        print("keyword buffs: all %d applied" % len(BUFFS))
        return
    changed = 0
    for f in keyword_files():
        text = open(f, encoding="utf-8").read()
        data = json.loads(text)
        hit = False
        for k in data["keywords"]:
            if k["id"] in BUFFS and apply_one(k, BUFFS[k["id"]]):
                hit = True
                changed += 1
        if hit:
            indent = 2 if "\n  " in text else None
            with open(f, "w", encoding="utf-8") as out:
                out.write(json.dumps(data, indent=indent, ensure_ascii=False) + ("\n" if text.endswith("\n") else ""))
    print("keyword buffs: %d keywords changed" % changed)


if __name__ == "__main__":
    main()
