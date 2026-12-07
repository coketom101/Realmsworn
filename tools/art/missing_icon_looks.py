#!/usr/bin/env python3
"""Picture looks for the powers that had no icon at the 2026-12-07 art audit: enemy effects (node_effects.json,
node_effects2.json), the base adventures' boss and elite powers (encounters_batch3.json), every pack adventure's
final-boss power, curses and duo bonuses (run_extras.json) and relic set bonuses (relic_set_bonuses.json).

Writes tools/art/extra_power_looks.json, read by make_art_list.py like foe_power_looks.json. Enemy icons reuse the
foe icons' hostile cues so they read as enemy ones; duo and set bonuses use the star icons' friendly cues.
Champion Mark icons are built in make_art_list.py (mark_prompt) from each champion's emblem motif.

    python tools/art/missing_icon_looks.py
then python tools/art/make_art_list.py and tools/art/openai_batch.py --only powers --ids-file <ids> --quality low.
"""
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "extra_power_looks.json")
sys.path.insert(0, HERE)
import foe_power_looks as F  # noqa: E402

FRIENDLY = {
    "create": "new magic conjured from glowing motes", "summon": "a summoning circle opening beneath it",
    "draw": "glowing pages swirling out", "heal": "bathed in warm healing light", "buff": "surging with empowering light",
    "damage": "a searing bolt of magic striking outward", "grant_keyword": "a floating magical sigil above it",
    "gain_mana": "a blue mana gem", "gain_gem": "a blue mana gem", "gain_spell_mana": "a blue mana gem",
    "refill_mana": "a fountain of blue mana", "reduce_cost": "coins dissolving into light",
    "advance_countdown": "a clockwork dial spinning", "stun": "a thunderclap ring", "capture": "a cage of light closing",
    "revive": "pale light rising from below", "rally": "a war horn sounding", "drain": "crimson life energy flowing in",
    "frostbite": "creeping frost", "foresee": "a starlit scrying pool", "kill": "a fatal strike of shadow",
    "add_counter": "tally marks of light", "add_stacks": "rising sparks of power",
}
DUO = "two interlocking champion emblems bound together by one glowing ribbon"
CURSE = "a cracked black wax curse seal leaking ember-red smoke"
OMEN = "a battle omen banner on a cursed field"
BOSS = "a dark crowned boss sigil with jagged horns"


def cue(p, table):
    return next((table[o] for o in F.ops(p.get("abilities", []), []) if o in table), "")


def join(*parts):
    return ", ".join(x for x in parts if x)


def load(pattern, kind):
    out = []
    for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
        with open(path, encoding="utf-8") as f:
            out += json.load(f).get(kind, [])
    return out


def set_themes():
    """adventure id -> the set's object theme words (pack adventures of Worlds Beyond and Astralab)."""
    by_region = {}
    for path in sorted(glob.glob(os.path.join(HERE, "themed_looks", "*.json"))):
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        if d.get("region") and d.get("object_theme"):
            by_region.setdefault(d["region"], d["object_theme"])
    return by_region


def main():
    looks = {}
    for p in load("content/base/powers/node_effects.json", "powers") + load("content/base/powers/node_effects2.json", "powers"):
        looks[p["id"]] = join(OMEN, cue(p, F.OP_CUE), "evoking %s" % p["name"].lower(), F.SINISTER)
    for p in load("content/base/powers/encounters_batch3.json", "powers"):
        looks[p["id"]] = join(BOSS, cue(p, F.OP_CUE), "evoking %s" % p["name"].lower(), F.SINISTER)
    themes = set_themes()
    boss_region = {}
    for a in load("content/packs/*/adventures/pack_adventures.json", "adventures"):
        for pw in json.dumps(a).split('"'):
            if ":boss_" in pw:
                boss_region.setdefault(pw, a.get("region", ""))
    for p in load("content/packs/*/powers/pack_adventures.json", "powers"):
        looks[p["id"]] = join(BOSS, cue(p, F.OP_CUE), "evoking %s" % p["name"].lower(),
                              themes.get(boss_region.get(p["id"], ""), ""), F.SINISTER)
    for p in load("content/base/powers/run_extras.json", "powers"):
        name = p["name"].split(":", 1)[-1].strip().lower()
        if p["id"].startswith("base:curse_"):
            looks[p["id"]] = join(CURSE, cue(p, F.OP_CUE), "evoking %s" % name)
        else:
            looks[p["id"]] = join(DUO, cue(p, FRIENDLY), "evoking %s" % name)
    for p in load("content/base/powers/relic_set_bonuses.json", "powers"):
        name, _, n = p["name"].rpartition(" (")
        count = {"2": "two", "3": "three", "4": "four", "5": "five"}.get(n.rstrip(")"), "several")
        looks[p["id"]] = join("%s matched relics of the %s set arranged in a ring and glowing as one" % (count, name.lower()),
                              cue(p, FRIENDLY))
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(looks, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("extra power looks: %d in %s" % (len(looks), os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
