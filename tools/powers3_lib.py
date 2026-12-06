"""Shared helpers for adventure powers batch 3 (tools/powers_batch3.py and tools/powers_batch3_packs.py).

Overhaul Phase 2 (Thomas, 2026-12-06): 300 more player powers, Path of Champions as the design direction (patterns only:
rarity ladder, keyword givers and twists, build-arounds, run-shaping, chains, game-breaking legendaries offered mostly
after boss fights). Every name, number and line of text is our own.

Power fields used here (src/adventure/adventure_run.gd "power rules"): universal, rarity, archetype, synergies (bucket
ids, content/base/synergies.json), requires, synergy, stack, on_gain, after_win, after_elite, after_boss, run,
boss_offer. Draw triggers keep a once-a-round limit (Thomas, 2026-12-06); nothing else is capped or round-gated
(tools/uncap_pass.py --check).
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SYN = {k: "base:syn_" + k for k in ("swarm", "empower", "giants", "spells", "equipment", "healing", "bulwark", "assault",
                                    "evasion", "removal", "lockdown", "death", "engine", "discard", "landmarks", "thievery")}


def ab(trigger, effects, conditions=None, restriction=None):
    a = {"trigger": trigger, "effects": effects}
    if conditions:
        a["conditions"] = conditions
    if restriction:
        a["restriction"] = restriction
    return a


def once_round():
    return {"per_round": 1}


def per_game(n=1):
    return {"per_game": n}


def perm(target, p=0, h=0, **f):
    e = {"op": "buff", "target": target, "power": p, "health": h, "duration": "permanent"}
    e.update(f)
    return e


def temp(target, p=0, h=0, **f):
    e = {"op": "buff", "target": target, "power": p, "health": h, "duration": "round"}
    e.update(f)
    return e


def kw(target, k, duration="permanent", **f):
    e = {"op": "grant_keyword", "target": target, "keyword": k, "duration": duration}
    e.update(f)
    return e


def stacks(target, k, n=1, **f):
    e = {"op": "add_stacks", "target": target, "keyword": k, "amount": n}
    e.update(f)
    return e


def rule(k, r, n, on="allies"):
    e = {"op": "keyword_rule", "keyword": k, "rule": r, "amount": n}
    if on != "allies":
        e["on"] = on
    return e


def dmg(target, n, **f):
    e = {"op": "damage", "target": target, "amount": n}
    e.update(f)
    return e


def heal(target, n, **f):
    e = {"op": "heal", "target": target, "amount": n}
    e.update(f)
    return e


def draw(n=1, **f):
    e = {"op": "draw", "amount": n}
    e.update(f)
    return e


def create(card, n=1, fleeting=False):
    e = {"op": "create", "card": card}
    if n != 1:
        e["count"] = n
    if fleeting:
        e["fleeting"] = True
    return e


def summon(card, n=1):
    e = {"op": "summon", "card": card}
    if n != 1:
        e["count"] = n
    return e


def op(name, **f):
    e = {"op": name}
    e.update(f)
    return e


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def has_kw(k):
    return {"type": "event_unit_has_keyword", "keyword": k}


def sub_is(s):
    return {"type": "event_card_subtype", "subtype": s}


def card_is(c):
    return {"type": "event_card_is", "card": c}


def card_type(t):
    return {"type": "event_card_type", "card_type": t}


def is_champ():
    return {"type": "event_unit_is_champion"}


def not_(c):
    return {"type": "not", "condition": c}


def stat(s, of="event_unit"):
    return {"stat": s, "of": of}


def count(what):
    return {"count": what}


def counter(name):
    return {"counter": name}


def deck(tag, n=2):
    return {"deck": tag, "at_least": n}


class Batch:
    """Collects powers for one fragment file. prefix "base:" or "<pack>:", key -> id "<prefix>power_<key>"."""

    def __init__(self, prefix, out_path):
        self.prefix = prefix
        self.out_path = out_path
        self.powers = []
        self.looks = {}

    def add(self, key, name, rarity, archetype, synergies, text, abilities, look, **rules):
        pid = self.prefix + "power_" + key
        assert not any(p["id"] == pid for p in self.powers), pid
        p = {"id": pid, "name": name, "rarity": rarity, "archetype": archetype, "universal": True,
             "synergies": [SYN[s] if s in SYN else s for s in synergies], "text": text, "abilities": abilities}
        if rarity == "legendary" and rules.pop("boss", True):
            p["boss_offer"] = True
        p.update(rules)
        assert len(text) <= 120, (pid, len(text), text)
        self.powers.append(p)
        self.looks[pid] = look
        return pid

    def write(self):
        path = os.path.join(ROOT, self.out_path)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"schema_version": 1, "powers": self.powers}, f, indent=1, ensure_ascii=False)
            f.write("\n")
        return len(self.powers)


def write_json(path, data):
    path = os.path.join(ROOT, path)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")


def existing_power_ids(exclude_path=None):
    import glob
    out = set()
    for f in glob.glob(os.path.join(ROOT, "content", "**", "*.json"), recursive=True):
        if exclude_path and os.path.abspath(f) == os.path.abspath(os.path.join(ROOT, exclude_path)):
            continue
        if os.sep + "powers" not in f:
            continue
        try:
            d = json.load(open(f, encoding="utf-8"))
        except Exception:
            continue
        for p in d.get("powers", []):
            out.add(p["id"])
    return out
