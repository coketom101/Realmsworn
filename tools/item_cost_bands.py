"""Item cost-band check (2026-12-10, patch-notes research idea 5).

For each cost band of the cards a player can hold (starting decks, reward pools, support cards), how many offerable
card items can go on a unit or a spell there, and how many were made for that band (`min_cost`/`max_cost`, see
CardDB._item_fit). Before the big-card items no item cared about cost, so a 7-cost unit got the same small items
as a 1-cost one. `--check` fails when a band has too few items (MIN_ANY) or the 6+ band has too few of its own
(MIN_BIG). Every bundled pack is read; items held back from offers (ITEM_NOT_OFFERED archetypes, weight 0,
champion-only) are left out.
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BANDS = [(0, 2), (3, 4), (5, 5), (6, 99)]
NOT_OFFERED = {"upgrade", "burden", "bonus_star", "star_signature"}
MIN_ANY = {"unit": 40, "spell": 12}   # spells have few general items (most spell items need a target or damage)
MIN_BIG = 8


def _load(kind):
    out = []
    for pack in ["content/base"] + sorted(glob.glob(os.path.join(ROOT, "content/packs/*"))):
        base = os.path.join(ROOT, pack)
        files = [os.path.join(base, kind + ".json")] + sorted(glob.glob(os.path.join(base, kind, "*.json")))
        for f in files:
            if os.path.exists(f):
                out += json.load(open(f, encoding="utf-8")).get(kind, [])
    return out


def player_cards(cards, champions, decks):
    by_id = {c["id"]: c for c in cards}
    ids = set()
    for c in cards:
        if c.get("reward_pool") or c.get("support_of"):
            ids.add(c["id"])
    starters = {ch.get("starter_deck") for ch in champions}
    for d in decks:
        if d.get("id") in starters:
            ids.update(e["card"] if isinstance(e, dict) else e for e in d.get("cards", []))
    for ch in champions:
        ids.update(ch.get("reward_cards", []))
    return [by_id[i] for i in ids if i in by_id and not by_id[i].get("champion")]


def offerable(items):
    return [i for i in items if i.get("archetype", "") not in NOT_OFFERED and i.get("weight", 1) != 0 and not i.get("champion")]


def fits_band(item, kind, lo, hi):
    if kind not in item.get("applies_to", []) or item.get("subtypes") or item.get("fits"):
        return False
    return item.get("min_cost", 0) <= hi and item.get("max_cost", 99) >= lo


def report():
    cards = _load("cards")
    items = offerable(_load("items"))
    held = player_cards(cards, _load("champions"), _load("decks"))
    rows = []
    for lo, hi in BANDS:
        for kind in ("unit", "spell"):
            n_cards = sum(1 for c in held if c.get("type") == kind and lo <= int(c.get("cost", 0)) <= hi)
            any_fit = [i for i in items if fits_band(i, kind, lo, hi)]
            own = [i for i in any_fit if "min_cost" in i or "max_cost" in i]
            rows.append({"band": f"{lo}-{hi}" if hi < 99 else f"{lo}+", "kind": kind, "cards": n_cards,
                         "items": len(any_fit), "own": len(own)})
    return rows


def main():
    rows = report()
    print(f"{'band':6} {'kind':6} {'cards':>6} {'items':>6} {'made for it':>12}")
    problems = []
    for r in rows:
        print(f"{r['band']:6} {r['kind']:6} {r['cards']:6} {r['items']:6} {r['own']:12}")
        if r["cards"] > 0 and r["items"] < MIN_ANY[r["kind"]]:
            problems.append(f"{r['band']} {r['kind']}: only {r['items']} items fit")
        if r["band"] == "6+" and r["cards"] > 0 and r["own"] < MIN_BIG // 2 and r["kind"] == "spell":
            problems.append(f"6+ spells: only {r['own']} items made for them")
        if r["band"] == "6+" and r["cards"] > 0 and r["own"] < MIN_BIG and r["kind"] == "unit":
            problems.append(f"6+ units: only {r['own']} items made for them")
    # Plain stat items (stats, no abilities or keywords) with no cost band: PoC held these to mid-cost cards so a
    # +stats item can't make a 1-cost unit free value or a 9-cost unit absurd. Listed for the Balanced dial, not failed.
    items = offerable(_load("items"))
    plain = [i for i in items if (i.get("power", 0) or i.get("health", 0)) and not i.get("abilities") and not i.get("keywords")
             and "min_cost" not in i and "max_cost" not in i]
    print(f"\nplain stat items with no cost band: {len(plain)} of {len(items)} offerable items")
    for i in sorted(plain, key=lambda i: -(i.get("power", 0) + i.get("health", 0)))[:8]:
        print(f"  {i['id']}  +{i.get('power', 0)}|+{i.get('health', 0)}")
    for p in problems:
        print("PROBLEM:", p)
    if "--check" in sys.argv:
        return 1 if problems else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
