#!/usr/bin/env python3
"""Rarity check for adventure powers (2026-12-10, from the patch-notes research: Riot's balance patches move a
power's rarity before they change its numbers, so a strong common turns up less often and a weak epic more often).

Reads the per-power rows of tools/power_sim.gd (csv=, one file per shard), ranks every universal power inside its
rarity by its win-rate change, and moves the clear outliers one rarity up or down:

  up    when its change is at least the median of the rarity above AND at least MARGIN over its own rarity's median
  down  when its change is at most the median of the rarity below AND at least MARGIN under its own rarity's median

The moves are written as a power dials rarity sheet (content/base/power_dials/balanced_rarity.json), which only the
lower steps of the Adventure powers dial read (rule "rarity_sheet", AdventureRun.power_rarity). Power Fantasy offers
keep every printed rarity. A report goes to docs/balance/.

  godot --headless --path . -s tools/power_sim.gd -- universal dials=balanced shard=1/3 csv=/tmp/bal_1.csv  (x3)
  python tools/rarity_check.py /tmp/bal_*.csv [--report docs/balance/rarity_check_2026-12-10.md] [--compare pf_*.csv]
  python tools/rarity_check.py --check      (the sheet names only universal powers, rarities are valid; in tests)
"""
import csv
import glob
import json
import os
import statistics
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, "content", "base", "power_dials", "balanced_rarity.json")
SHEET_ID = "base:sheet_balanced_rarity"
RANKS = ["common", "rare", "epic", "legendary"]
MARGIN = 6.0          # win-rate points away from its own rarity's median before a power moves (sim noise: 48 paired games)
MIN_GROUP = 5         # a rarity needs this many measured powers to have a median


def load_powers():
    out = {}
    files = [os.path.join(ROOT, "content", "base", "powers.json")]
    files += sorted(glob.glob(os.path.join(ROOT, "content", "base", "powers", "*.json")))
    for f in files:
        if not os.path.exists(f):
            continue
        with open(f, encoding="utf-8") as fh:
            for p in json.load(fh).get("powers", []):
                out[p["id"]] = p
    return out


def read_rows(paths):
    rows = {}
    for pattern in paths:
        for path in sorted(glob.glob(pattern)):
            with open(path, encoding="utf-8") as fh:
                for r in csv.DictReader(fh):
                    rows[r["id"]] = {"id": r["id"], "rarity": r["rarity"], "win": float(r["win"]),
                                     "delta": float(r["delta"]), "rounds": float(r["rounds"]), "errors": int(r["errors"])}
    return rows


def medians(rows):
    by = {k: [r["delta"] for r in rows.values() if r["rarity"] == k] for k in RANKS}
    return {k: (statistics.median(v) if len(v) >= MIN_GROUP else None) for k, v in by.items()}, by


# Legendaries bend a rule and come mostly after bosses (their offer weight has its own lever, legendary_weight), so
# nothing moves into or out of legendary: epics that beat the legendary median are listed in the report instead.
MOVABLE = ["common", "rare", "epic"]


def fits_a_plan(p):
    """A power that asks for a deck or leans on a synergy was measured mostly on champions it does not fit (the sim
    plays the same eight for every power), so a low score says little: such powers only ever move up."""
    return bool(p.get("requires") or p.get("synergy") or p.get("synergies"))


def moves(rows, powers=None):
    med, _ = medians(rows)
    powers = powers or {}
    out = {}
    for r in rows.values():
        k = r["rarity"]
        if k not in MOVABLE or med[k] is None or r["errors"] > 0:
            continue
        i = MOVABLE.index(k)
        up = MOVABLE[i + 1] if i + 1 < len(MOVABLE) else None
        down = MOVABLE[i - 1] if i > 0 else None
        if up and med[up] is not None and r["delta"] >= med[up] and r["delta"] >= med[k] + MARGIN:
            out[r["id"]] = up
        elif down and med[down] is not None and r["delta"] <= med[down] and r["delta"] <= med[k] - MARGIN \
                and not fits_a_plan(powers.get(r["id"], {})):
            out[r["id"]] = down
    return out, med


def strong_epics(rows, med):
    if med.get("legendary") is None:
        return []
    return sorted([r for r in rows.values() if r["rarity"] == "epic" and r["delta"] >= med["legendary"] and r["errors"] == 0],
                  key=lambda r: -r["delta"])


def write_sheet(moved):
    entry = {
        "id": SHEET_ID,
        "name": "Balanced power rarities",
        "description": "Universal adventure powers offered at another rarity on the lower steps of the Adventure "
                       "powers dial (rule rarity_sheet). Written by tools/rarity_check.py from tools/power_sim.gd "
                       "at the Balanced dials; Power Fantasy keeps every printed rarity.",
        "rarities": dict(sorted(moved.items())),
    }
    os.makedirs(os.path.dirname(SHEET), exist_ok=True)
    with open(SHEET, "w", encoding="utf-8") as fh:
        json.dump({"schema_version": 1, "power_dials": [entry]}, fh, indent=1, ensure_ascii=False)
        fh.write("\n")


def report(rows, moved, med, powers, compare=None):
    name = lambda i: powers.get(i, {}).get("name", i)
    lines = ["# Rarity check of adventure powers (Balanced dials)", "",
             "From the patch-notes research (idea 6): Riot moves a power's rarity before it touches its numbers. "
             "tools/power_sim.gd played every universal power with and without it at the Balanced dials "
             "(8 champions x 6 battles against the five normal adventures' foes); tools/rarity_check.py ranks each "
             "power inside its rarity by the change in win rate and moves clear outliers one rarity "
             f"(at least the next rarity's median and {MARGIN:g} points from its own).", "",
             "Only the lower steps of the Adventure powers dial read the moves (rule `rarity_sheet`): offer weights, "
             "'rare or better' offers, comeback offers and shop prices. Power Fantasy offers are unchanged.", "",
             "## Medians per rarity", "", "| Rarity | Powers | Median change | Lowest | Highest |", "|---|---|---|---|---|"]
    _, by = medians(rows)
    for k in RANKS:
        v = by[k]
        if v:
            lines.append(f"| {k} | {len(v)} | {med[k]:+.1f} | {min(v):+.1f} | {max(v):+.1f} |" if med[k] is not None
                         else f"| {k} | {len(v)} | - | {min(v):+.1f} | {max(v):+.1f} |")
    lines += ["", f"## Moves ({len(moved)})", "", "| Power | Printed | Balanced | Change | Win % |" + (" Power Fantasy change |" if compare else ""),
              "|---|---|---|---|---|" + ("---|" if compare else "")]
    for i in sorted(moved, key=lambda x: (RANKS.index(rows[x]["rarity"]), -rows[x]["delta"])):
        r = rows[i]
        extra = ""
        if compare:
            c = compare.get(i)
            extra = f" {c['delta']:+.1f} |" if c else " - |"
        arrow = "up" if RANKS.index(moved[i]) > RANKS.index(r["rarity"]) else "down"
        lines.append(f"| {name(i)} | {r['rarity']} | {moved[i]} ({arrow}) | {r['delta']:+.1f} | {r['win']:.1f} |{extra}")
    se = strong_epics(rows, med)
    if se:
        lines += ["", f"## Epics as strong as a legendary (not moved, {len(se)})", "",
                  "Nothing moves into legendary (rule-benders after bosses). These epics score at least the legendary "
                  "median at Balanced; worth a look if Balanced runs still end early.", ""]
        lines += [f"- {name(r['id'])}: {r['delta']:+.1f}" for r in se]
    errs = [r for r in rows.values() if r["errors"] > 0]
    if errs:
        lines += ["", "## Powers with script errors (not moved)", ""] + [f"- {name(r['id'])} ({r['errors']})" for r in errs]
    lines += ["", "## Every power, by rarity then change", ""]
    for k in RANKS:
        rs = sorted([r for r in rows.values() if r["rarity"] == k], key=lambda r: -r["delta"])
        if not rs:
            continue
        lines += [f"### {k.capitalize()}", "", "| Power | Change | Win % | Rounds |", "|---|---|---|---|"]
        for r in rs:
            mark = f" -> {moved[r['id']]}" if r["id"] in moved else ""
            lines.append(f"| {name(r['id'])}{mark} | {r['delta']:+.1f} | {r['win']:.1f} | {r['rounds']:+.2f} |")
        lines.append("")
    return "\n".join(lines) + "\n"


def check():
    powers = load_powers()
    if not os.path.exists(SHEET):
        print("no sheet")
        return 1
    with open(SHEET, encoding="utf-8") as fh:
        entries = json.load(fh)["power_dials"]
    problems = []
    for e in entries:
        for pid, r in e.get("rarities", {}).items():
            p = powers.get(pid)
            if p is None:
                problems.append(f"{pid}: not a base power")
            elif not p.get("universal") or p.get("champion") or p.get("champions"):
                problems.append(f"{pid}: not a general universal power")
            elif r not in RANKS:
                problems.append(f"{pid}: bad rarity {r}")
            elif r not in MOVABLE or p.get("rarity", "common") not in MOVABLE:
                problems.append(f"{pid}: legendary powers never move")
            elif abs(RANKS.index(r) - RANKS.index(p.get("rarity", "common"))) != 1:
                problems.append(f"{pid}: moves {p.get('rarity', 'common')} -> {r}, more or less than one step")
    for p in problems:
        print(p)
    print(f"{len(problems)} problems")
    return 1 if problems else 0


def main(argv):
    if "--check" in argv:
        return check()
    rep = None
    compare_paths = []
    paths = []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--report":
            rep = argv[i + 1]
            i += 2
            continue
        if a == "--compare":
            compare_paths.append(argv[i + 1])
            i += 2
            continue
        paths.append(a)
        i += 1
    rows = read_rows(paths)
    if not rows:
        print("no rows")
        return 1
    powers = load_powers()
    # only the general pool: champion-tied powers are played by one champion only (6 games, too few to move)
    rows = {k: v for k, v in rows.items() if powers.get(k, {}).get("universal") and not powers[k].get("champion") and not powers[k].get("champions")}
    moved, med = moves(rows, powers)
    write_sheet(moved)
    compare = read_rows(compare_paths) if compare_paths else None
    text = report(rows, moved, med, powers, compare)
    if rep:
        with open(rep, "w", encoding="utf-8") as fh:
            fh.write(text)
    ups = sum(1 for k, v in moved.items() if RANKS.index(v) > RANKS.index(rows[k]["rarity"]))
    print(f"{len(rows)} powers, {len(moved)} moved ({ups} up, {len(moved) - ups} down); medians " +
          ", ".join(f"{k} {med[k]:+.1f}" for k in RANKS if med[k] is not None))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
