"""Big units made champion-specific (2026-12-11, Thomas: "make most of the big units in the game strong with effects;
there are too many big units with words like 'deal 1 to all enemies' or 'draw 2'. They need to be unique to the
support champion they're in").

The big units of tools/big_units_batch1.py..batch3.py (cost 6-8, reward_pool) were written per region with plain
effects (deal N, draw N, heal all, +N|+N to all). This pass gives most of them a HOME CHAMPION: the card becomes that
champion's own card (`support_of`, so it joins only that champion's runs and its starting deck) and its effect is
rebuilt around that champion's plan: its level-up counter, its tokens, its keywords, its subtypes and triggers.
A few cards in each region stay in the open pool, rebuilt as an archetype engine (a subtype or keyword group) that
several champions share; plain big bodies (keywords only, no text) stay as they are.

Designs live in tools/big_signature/<pack>.py (one module per pack; DESIGNS = [Sig(...)]). This tool writes them into
the content JSON by id, in place, keeping each file's layout, and runs everywhere_pass.convert + card_wording.reword on
every rewritten card so their checks stay in step.

    python tools/big_units_signature.py            apply every design
    python tools/big_units_signature.py --check    exit 1 if a design is not applied (tests/test_big_units_signature.py)
    python tools/big_units_signature.py --list     one line per design: card, home champion, new text

Re-run it after re-running a big_units_batchN.py script (that rewrites the cards from scratch), then
tools/starter_big_units.py (each starting deck takes its champion's own big unit), tools/card_power_pass.py (enemy
foe_starter copies follow the starting decks) and tools/card_sheet.py (the Balanced card sheet).
"""
import copy
import glob
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

PACKS = ("base", "expansion1", "beyond", "astra_elight", "astra_rev", "astra_torment", "hellbreak", "forgotten", "voidwar")


class Sig:
    """One big unit's new design. champ: the home champion entry id (support_of); None keeps it in the open pool.
    kw replaces the printed keywords when given; stats=(power, health) replaces the printed stats when given."""

    def __init__(self, card, champ, text, abilities, kw=None, stats=None, name=None):
        self.card, self.champ, self.text, self.abilities = card, champ, text, abilities
        self.kw, self.stats, self.name = kw, stats, name


def designs():
    out = []
    for pack in PACKS:
        try:
            mod = importlib.import_module("big_signature." + pack)
        except ModuleNotFoundError as e:
            if e.name in ("big_signature." + pack,):
                continue
            raise
        out += list(mod.DESIGNS)
    ids = [d.card for d in out]
    dup = sorted({i for i in ids if ids.count(i) > 1})
    assert not dup, "designed twice: %s" % dup
    return out


def card_files():
    return sorted(glob.glob(os.path.join(ROOT, "content", "base", "cards", "*.json"))
                  + glob.glob(os.path.join(ROOT, "content", "packs", "*", "cards", "*.json")))


def build(card, d):
    """The card as the design wants it (a new dict, same key order where keys stay)."""
    import everywhere_pass
    c = copy.deepcopy(card)
    if d.name:
        c["name"] = d.name
    if d.stats:
        c["power"], c["health"] = d.stats
    if d.kw is not None:
        if d.kw:
            c["keywords"] = list(d.kw)
        else:
            c.pop("keywords", None)
    out = {}
    for k, v in c.items():
        if k == "reward_pool" and d.champ:
            out["support_of"] = d.champ
            continue
        if k == "support_of":
            out["support_of"] = d.champ if d.champ else v
            continue
        if k in ("abilities", "text"):
            continue
        out[k] = v
        if k in ("keywords", "stacks") or (k == "health" and "keywords" not in c and "stacks" not in c):
            out["abilities"] = copy.deepcopy(d.abilities)
            out["text"] = d.text
    if "abilities" not in out:
        out["abilities"] = copy.deepcopy(d.abilities)
        out["text"] = d.text
    if d.champ and "support_of" not in out:
        out["support_of"] = d.champ
    if not d.champ and "support_of" not in out:
        out["reward_pool"] = True
    # Marks the card as its champion's big unit, so counts of a champion's support cards can leave it out.
    if d.champ:
        out["own_big_unit"] = True
    else:
        out.pop("own_big_unit", None)
    everywhere_pass.convert(out, "cards")
    return out


def run(write):
    want = {d.card: d for d in designs()}
    found, todo = set(), []
    for f in card_files():
        raw = open(f, encoding="utf-8").read()
        data = json.loads(raw)
        changed = False
        for i, c in enumerate(data.get("cards", [])):
            d = want.get(c.get("id"))
            if not d:
                continue
            found.add(c["id"])
            new = build(c, d)
            if new != c:
                todo.append(c["id"])
                data["cards"][i] = new
                changed = True
        if changed and write:
            with open(f, "w", encoding="utf-8") as fh:
                json.dump(data, fh, indent=1, ensure_ascii=False)
                fh.write("\n")
    missing = sorted(set(want) - found)
    return todo, missing


def main():
    args = sys.argv[1:]
    if "--list" in args:
        for d in designs():
            print("%-40s %-34s %s" % (d.card, d.champ or "(pool)", d.text))
        return 0
    check = "--check" in args
    todo, missing = run(write=not check)
    for m in missing:
        print("unknown card:", m)
    if check:
        for t in todo:
            print("not applied:", t)
        print("%d designs, %d not applied, %d unknown" % (len(designs()), len(todo), len(missing)))
        return 1 if (todo or missing) else 0
    print("applied %d designs (%d changed), %d unknown" % (len(designs()), len(todo), len(missing)))
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
