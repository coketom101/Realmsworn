#!/usr/bin/env python3
"""Picture looks for the enemy powers of the foes (tools/foes_batch1.py, tools/foes_packs.py) and the new enemy
effects (content/base/powers/node_effects3.json), so make_art_list.py builds icon prompts for them.

Base and Expansion 1 powers get a look in tools/art/foe_power_looks.json (read by make_art_list.py like
power_looks.json). Worlds Beyond and Astralab foe powers get a "powers" entry in their set's themed_looks file, so they
are painted in that set's style. Every look is built from the foe's archetype (or set) motif, what the power does and
the power's name, with a sinister cue so enemy icons read as enemy ones.

Run after the foe scripts: python tools/art/foe_power_looks.py, then python tools/art/make_art_list.py and
tools/art/openai_batch.py --only powers --ids-file <the ids> --quality low.
"""
import glob
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "foe_power_looks.json")

ARCH_MOTIF = {
    "horde": "a swarm of small ragged creatures pouring out under a tattered banner",
    "frost": "jagged ice crystals gripped in a frozen claw",
    "pyre": "a roaring iron brazier spitting embers",
    "giants": "a huge stone fist cracking the ground",
    "raiders": "crossed cutlasses over a torn black sail",
    "arcane": "runes orbiting a glowing star over an open grimoire",
    "grave": "a cracked tombstone with pale spirits rising",
    "blood": "a goblet overflowing with dark crimson",
    "bastion": "an iron tower shield with a glowing rim",
    "clockwork": "brass gears around a ticking dial",
    "forge": "a glowing anvil under a raised hammer",
    "wild": "thorned antlers wrapped in living vines",
    "legion": "a wall of spears behind a war standard",
    "hex": "a torn spellbook burned with a witch's sigil",
    "hunters": "a hound skull pierced by hunting arrows",
}
OP_CUE = {
    "summon": "figures stepping out of a dark circle", "buff": "surging with menacing power",
    "grant_keyword": "a hostile sigil hovering above", "damage": "a bolt of hostile magic striking out",
    "frostbite": "creeping frost", "stun": "a thunderclap ring", "draw": "pages torn from a book swirling",
    "heal": "a sickly green mending glow", "drain": "red life energy pulled away", "gain_gem": "a dark mana crystal",
    "gain_spell_mana": "a dark mana crystal", "add_stacks": "rising hostile sparks", "mill": "a burning library",
    "discard": "torn cards scattering into flame", "silence": "a chain binding a mouth", "revive": "a corpse rising in pale light",
    "rally": "a war horn sounding", "advance_countdown": "a clock hand spinning", "give_item": "a weapon handed over in shadow",
    "copy_spell": "a spell mirrored twice", "tax": "gold coins locked in chains", "execute": "an executioner's axe",
    "transform": "flesh turning to grey stone", "forge": "a blade glowing on an anvil",
}
SINISTER = "an enemy war sigil, sinister and menacing"


def ops(x, out):
    if isinstance(x, dict):
        if "op" in x:
            out.append(x["op"])
        for v in x.values():
            ops(v, out)
    elif isinstance(x, list):
        for v in x:
            ops(v, out)
    return out


def subject(p, motif):
    cue = next((OP_CUE[o] for o in ops(p.get("abilities", []), []) if o in OP_CUE), "")
    parts = [motif, cue, "evoking %s" % p["name"].lower(), SINISTER]
    return ", ".join(x for x in parts if x)


def load(pattern, kind):
    out = []
    for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
        with open(path, encoding="utf-8") as f:
            out += json.load(f).get(kind, [])
    return out


def main():
    looks = {}
    for p in load("content/base/powers/foe_powers1.json", "powers") + load("content/packs/expansion1/powers/foe_powers1.json", "powers"):
        looks[p["id"]] = subject(p, ARCH_MOTIF[p["archetype"].replace("foe_", "")])
    for p in load("content/base/powers/node_effects3.json", "powers"):
        looks[p["id"]] = subject(p, "a battle omen banner on a cursed field" if p["node_effect"].get("only") != "nightmare"
                                 else "a nightmare omen banner under a blood-red moon")
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(looks, f, indent=1, ensure_ascii=False)
        f.write("\n")
    # Pack sets: into the set's themed_looks file, keyed by the id without the pack prefix.
    foes = {}
    for f in load("content/packs/*/foes/*.json", "foes"):
        for pw in f["powers"]:
            foes.setdefault(pw, f)
    themed = {}
    for path in sorted(glob.glob(os.path.join(HERE, "themed_looks", "*.json"))):
        with open(path, encoding="utf-8") as fh:
            d = json.load(fh)
        if "region" in d:
            themed[(d.get("prefix", "beyond:"), d["region"])] = (path, d)
    n_set = 0
    for pack in ("beyond", "astra_elight", "astra_rev", "astra_torment", "hellbreak"):
        for p in load("content/packs/%s/powers/foe_powers1.json" % pack, "powers"):
            foe = foes[p["id"]]   # the first foe listing a power is its owner (elites list it second)
            region = foe.get("regions", [""])[0]
            path, d = themed[(pack + ":", region)]
            # The set's own look leads (its object_theme is added by make_art_list when the file has one).
            motif = "an emblem of %s" % p["name"].lower()
            if not d.get("object_theme"):
                motif += ", " + d.get("theme", "")
            d.setdefault("powers", {})[p["id"].split(":", 1)[1]] = subject(p, motif).replace(", evoking %s" % p["name"].lower(), "")
            n_set += 1
    for path, d in themed.values():
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(d, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
    print("foe power looks: %d in %s, %d in themed set files" % (len(looks), os.path.relpath(OUT, ROOT), n_set))


if __name__ == "__main__":
    main()
