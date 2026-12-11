"""Two-half signature relics (uniqueness report direction 6; Thomas, 2026-12-10: "do all gameplay one").

Before this, only 1 relic in 653 changed the champion card. A signature relic now has a card half too: an item that
rides on every copy of its champion's card for the whole run (item field `half_of` = the relic id, read by
CardDB.relic_half and put on the cards by AdventureRun.start), beside the power half the relic already had. The
card half uses the champion's own plan (its tokens, subtypes, counters, keywords) and a trigger of the card itself
(summoned, attack, strike, block, kill, survive, death), so it reads like part of the champion, not another buff.

Batch 1: the 40 base champions. The halves show the relic's own picture (copied to art/items/<id>.jpg) and are
never offered at random (archetype relic_half, AdventureRun.ITEM_NOT_OFFERED).

Writes content/base/items/relic_halves.json and the pictures. `--check` reports drift.
"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import everywhere_pass  # noqa: E402  (Everywhere buffs stay converted)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "content/base/items/relic_halves.json")


def ab(trigger, *effects, cond=None, limit=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if limit:
        a["restriction"] = limit
    return a


def buff(t, p, h, dur="permanent", **f):
    return dict({"op": "buff", "target": t, "power": p, "health": h, "duration": dur}, **f)


def kw(t, k, dur="permanent", **f):
    return dict({"op": "grant_keyword", "target": t, "keyword": k, "duration": dur}, **f)


def op(name, **p):
    return dict({"op": name}, **p)


def summon(card, n=1):
    return op("summon", card="base:" + card, count=n)


def create(card, n=1, **f):
    return dict(op("create", card="base:" + card, count=n), **f)


# champion key (base:champ_<key>) -> (text, item fields). Texts follow tools/card_wording.py (short headers).
HALVES = {
    "veyra": ("When I survive damage: Grant your other Bloodsworn allies +1|+0.",
              {"abilities": [ab("on_survive_damage", buff("other_allies", 1, 0, with_subtype="bloodsworn"))]}),
    "orla": ("When equipped: Grant all allies +0|+1.",
             {"abilities": [ab("on_equip", buff("all_allies", 0, 1))]}),
    "kael": ("When I kill a unit: Heal me fully and I get +1|+0.",
             {"abilities": [ab("on_kill", op("heal", target="self", amount=99), buff("self", 1, 0))]}),
    "ysolde": ("When summoned: Frostbite every enemy with 2 Power or less.",
               {"abilities": [ab("on_summon", op("frostbite", target="all_enemies", max_power=2))]}),
    "tamsin": ("Strike: Create a Ticking Shard.",
               {"abilities": [ab("on_strike", create("ticking_shard"))]}),
    "corvin": ("Attack: Summon a Bone Wisp.",
               {"abilities": [ab("on_attack", summon("bone_wisp"))]}),
    "nerra": ("Nexus Strike: Your other Pirate allies get +1|+0.",
              {"abilities": [ab("on_nexus_strike", buff("other_allies", 1, 0, with_subtype="pirate"))]}),
    "kaito": ("When I survive damage: Add 1 Ascension.",
              {"abilities": [ab("on_survive_damage", op("add_counter", counter="ascension", amount=1))]}),
    "varek": ("Attack: Your other Knight allies get Challenger this round.",
              {"abilities": [ab("on_attack", kw("other_allies", "challenger", "round", with_subtype="knight"))]}),
    "gorm": ("When summoned: Summon two Morsels.",
             {"abilities": [ab("on_summon", summon("morsel", 2))]}),
    "sorvane": ("Last Breath: Summon three Legion Soldiers.",
                {"abilities": [ab("on_death", summon("legion_soldier", 3))]}),
    "specimen_v": ("Block: Summon a Lab Drone.",
                   {"abilities": [ab("on_block", summon("lab_drone"))]}),
    "grask": ("+0|+1 and Fury.", {"health": 1, "keywords": ["fury"]}),
    "velzhar": ("Strike: Corrupt the weakest enemy.",
                {"abilities": [ab("on_strike", kw("weakest_enemy", "corrupted"))]}),
    "hessa": ("Round Start: Forge me 1.",
              {"abilities": [ab("round_start", op("forge", target="self", amount=1))]}),
    "mirela": ("Attack: Foresee 1, then your Celestial allies get +1|+0 this round.",
               {"abilities": [ab("on_attack", op("foresee", amount=1), buff("all_allies", 1, 0, "round", with_subtype="celestial"))]}),
    "lio": ("When summoned: Create two Sparks.",
            {"abilities": [ab("on_summon", create("spark", 2))]}),
    "rhoswen": ("Block: Heal me 2 and draw 1.",
                {"abilities": [ab("on_block", op("heal", target="self", amount=2), op("draw", amount=1))]}),
    "tova": ("Attack: Your Soldier allies get +0|+2 this round.",
             {"abilities": [ab("on_attack", buff("all_allies", 0, 2, "round", with_subtype="soldier"))]}),
    "skarn": ("Strike: Discard your cheapest card, then draw 2.",
              {"abilities": [ab("on_strike", op("discard", amount=1, pick="cheapest"), op("draw", amount=2))]}),
    "oren": ("When summoned: I get Scout and +1|+1.",
             {"abilities": [ab("on_summon", kw("self", "scout"), buff("self", 1, 1))]}),
    "brisa": ("When I survive damage: Your Treant allies get +0|+2.",
              {"abilities": [ab("on_survive_damage", buff("all_allies", 0, 2, with_subtype="treant"))]}),
    "idris": ("Nexus Strike: The enemy mills 2 cards from their deck.",
              {"abilities": [ab("on_nexus_strike", op("mill", amount=2, side="enemy"))]}),
    "sefa": ("Last Breath: Revive 2 of your fallen allies.",
             {"abilities": [ab("on_death", op("revive", count=2))]}),
    "hollis": ("When summoned: Create a Waymarker Stone that costs 1 less.",
               {"abilities": [ab("on_summon", create("waymarker_stone", improve_cost=1))]}),
    "vesna": ("Attack: Discard 1, then deal 2 to the strongest enemy.",
              {"abilities": [ab("on_attack", op("discard", amount=1, pick="cheapest"), op("damage", target="strongest_enemy", amount=2))]}),
    "caius": ("When summoned: Create a Glint Dart and gain 1 spell mana.",
              {"abilities": [ab("on_summon", create("glint_dart"), op("gain_spell_mana", amount=1))]}),
    "tibbet": ("Block: Summon two Thistlings.",
               {"abilities": [ab("on_block", summon("thistling", 2))]}),
    "rosalind": ("When summoned: Add 1 Harmony and your Wraith allies get +1|+0.",
                 {"abilities": [ab("on_summon", op("add_counter", counter="harmony", amount=1), buff("all_allies", 1, 0, with_subtype="wraith"))]}),
    "hesper": ("Strike: Add 2 Charge.",
               {"abilities": [ab("on_strike", op("add_counter", counter="charge", amount=2))]}),
    "garrow": ("+0|+2 and SpellShield.", {"health": 2, "keywords": ["spellshield"]}),
    "ilse": ("Attack: Refill 1 mana and I get +1|+0 this round.",
             {"abilities": [ab("on_attack", op("refill_mana", amount=1), buff("self", 1, 0, "round"))]}),
    "kettu": ("Attack: I get Overwhelm and +2|+0 this round.",
              {"abilities": [ab("on_attack", kw("self", "overwhelm", "round"), buff("self", 2, 0, "round"))]}),
    "aldous": ("When I survive damage: Add 1 Toll and heal your Nexus 1.",
               {"abilities": [ab("on_survive_damage", op("add_counter", counter="toll", amount=1), op("heal", target="own_nexus", amount=1))]}),
    "mordaunt": ("Attack: Stun the weakest enemy.",
                 {"abilities": [ab("on_attack", op("stun", target="weakest_enemy"))]}),
    "corra": ("Nexus Strike: Draw 2.",
              {"abilities": [ab("on_nexus_strike", op("draw", amount=2))]}),
    "liesl": ("Strike: Conjure a spell that costs 3 or less.",
              {"abilities": [ab("on_strike", op("conjure", card_type="spell", max_cost=3))]}),
    "maren": ("Round End: Heal me 3 and your Acolyte allies 1.",
              {"abilities": [ab("round_end", op("heal", target="self", amount=3), op("heal", target="all_allies", amount=1, with_subtype="acolyte"))]}),
    "anselm": ("When summoned: Create a Turning Tide that costs 1 less.",
               {"abilities": [ab("on_summon", create("turning_tide", improve_cost=1))]}),
    "oswin": ("Attack: Toss 2 and I get +2|+0 this round.",
              {"abilities": [ab("on_attack", op("toss", amount=2), buff("self", 2, 0, "round"))]}),
}


def _load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def _content(kind):
    out = {}
    base = os.path.join(ROOT, "content/base")
    files = [os.path.join(base, kind + ".json")] if os.path.exists(os.path.join(base, kind + ".json")) else []
    d = os.path.join(base, kind)
    if os.path.isdir(d):
        files += [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.endswith(".json")]
    for f in files:
        for e in _load(f).get(kind, []):
            out[e["id"]] = e
    return out


def build():
    champs, relics = _content("champions"), _content("relics")
    items, pictures = [], {}
    for key, (text, fields) in HALVES.items():
        champ = champs["base:champ_" + key]
        rid = champ["signature_relic"]
        relic = relics[rid]
        iid = "base:half_" + key
        it = {"id": iid, "name": relic["name"], "rarity": relic.get("rarity", "epic"), "applies_to": ["champion"],
              "champion": champ["id"], "archetype": "relic_half", "half_of": rid, "weight": 0, "text": text}
        it.update(fields)
        items.append(everywhere_pass.convert(it, "items"))
        pictures[iid] = rid
    return {"schema_version": 1, "items": items}, pictures


def _art(kind, cid):
    return os.path.join(ROOT, "art", kind, cid.replace(":", "--") + ".jpg")


def main():
    doc, pictures = build()
    text = json.dumps(doc, indent=2, ensure_ascii=False) + "\n"
    missing = [i for i, r in pictures.items() if not os.path.exists(_art("items", i))]
    if "--check" in sys.argv:
        stale = not os.path.exists(OUT) or open(OUT, encoding="utf-8").read() != text
        if stale or missing:
            print("changed: run python tools/relic_halves.py")
            return 1
        print("relic halves up to date")
        return 0
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    for iid, rid in pictures.items():   # the card half shows its relic's own picture
        if os.path.exists(_art("relics", rid)):
            shutil.copyfile(_art("relics", rid), _art("items", iid))
    print("wrote %d card halves" % len(doc["items"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
