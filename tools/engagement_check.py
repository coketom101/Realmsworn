"""Measures how engaging battles are across a player's journey (Thomas, 2026-12-12: "engagement out of 10").

python tools/engagement_check.py [only=<scenario,...>] [sample=N] [jobs=4] [report=<file.md>] [any simulate_adventure.gd args]

Plays the scenarios in tools/engagement_targets.json with tools/simulate_adventure.gd ("rounds engage"), split over
several Godot processes like tools/balance_sweep.py, and prints per scenario and stop type:
  won %            adventures won
  round            average round battles ended (won or lost)
  low %            your Nexus low point in a battle, as a share of what you started it with (100 = never touched)
  <50 % / <25 %    battles that took you under half / under a quarter of your Nexus (close calls)
  hit %            Nexus damage taken in a battle (gross, before any healing back), as a share of the start
  choices          priority steps per battle with two or more different cards you could play
  powers/overflow  powers held and enemy pressure overflow (src/adventure/run_pressure.gd) at those battles
  entry            the run's Nexus when the battle started, as a share of its maximum (does damage carry over?)
Then checks each number against the scenario's target range ("OFF" lines) and exits 1 while any is off.
The defaults play the game's default settings (Power Fantasy dials, easy enemy AI, Deck Bonds, a carried treasure).
"""
import json
import os
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_sweep  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def run(adv, runs, extra, jobs, sample):
    parts = jobs * max(1, sample)
    with ThreadPoolExecutor(jobs) as pool:
        outs = list(pool.map(lambda p: balance_sweep.run_part(adv, runs, extra + ["engage"], p, parts), range(1, jobs + 1)))
    return collect(outs)


def collect(outs):
    """(runs won, runs played, {stop type: raw sums}) from the "engage" lines of simulate_adventure.gd outputs."""
    won = played = 0
    kinds = {}
    for out in outs:
        for line in out.splitlines():
            m = balance_sweep.CHAMP.match(line)
            if m:
                won += int(m.group(2))
                played += int(m.group(3))
            if line.startswith("engage "):
                f = line.split()
                k = kinds.setdefault(f[1], {"n": 0, "low": 0.0, "u50": 0, "u25": 0, "hit": 0.0, "choices": 0, "steps": 0, "rounds": 0, "over": 0.0, "powers": 0})
                k["n"] += int(f[2])
                k["low"] += float(f[3])
                k["u50"] += int(f[4])
                k["u25"] += int(f[5])
                k["hit"] += float(f[6])
                k["choices"] += int(f[7])
                k["steps"] += int(f[8])
                k["rounds"] += int(f[9])
                if len(f) > 11:
                    k["over"] += float(f[10])
                    k["powers"] += int(f[11])
                if len(f) > 12:
                    k["entry"] = k.get("entry", 0.0) + float(f[12])
                if len(f) > 18:   # opening rounds: battles reaching round 1/2, with nothing playable, with nothing played
                    for i, name in enumerate(["open1", "idle1", "pass1", "open2", "idle2", "pass2"]):
                        k[name] = k.get(name, 0) + int(f[13 + i])
                if len(f) > 22:   # the enemy played nothing / neither side played (a dead round)
                    for i, name in enumerate(["foe1", "dead1", "foe2", "dead2"]):
                        k[name] = k.get(name, 0) + int(f[19 + i])
    return won, played, kinds


def numbers(k):
    n = max(1, k["n"])
    return {"battles": k["n"], "round": k["rounds"] / n, "low": 100.0 * k["low"] / n, "under50": 100.0 * k["u50"] / n,
            "under25": 100.0 * k["u25"] / n, "hit": 100.0 * k["hit"] / n, "choices": k["choices"] / n,
            "over": k.get("over", 0.0) / n, "powers": k.get("powers", 0) / n, "entry": 100.0 * k.get("entry", 0.0) / n,
            "idle1": 100.0 * k.get("idle1", 0) / max(1, k.get("open1", 0)), "pass1": 100.0 * k.get("pass1", 0) / max(1, k.get("open1", 0)),
            "idle2": 100.0 * k.get("idle2", 0) / max(1, k.get("open2", 0)), "pass2": 100.0 * k.get("pass2", 0) / max(1, k.get("open2", 0)),
            "foe1": 100.0 * k.get("foe1", 0) / max(1, k.get("open1", 0)), "dead1": 100.0 * k.get("dead1", 0) / max(1, k.get("open1", 0)),
            "foe2": 100.0 * k.get("foe2", 0) / max(1, k.get("open2", 0)), "dead2": 100.0 * k.get("dead2", 0) / max(1, k.get("open2", 0))}


def total(kinds):
    t = {"n": 0, "low": 0.0, "u50": 0, "u25": 0, "hit": 0.0, "choices": 0, "steps": 0, "rounds": 0, "over": 0.0, "powers": 0, "entry": 0.0,
         "open1": 0, "idle1": 0, "pass1": 0, "open2": 0, "idle2": 0, "pass2": 0, "foe1": 0, "dead1": 0, "foe2": 0, "dead2": 0}
    for k in kinds.values():
        for f in t:
            t[f] += k.get(f, 0)
    return t


def main():
    args = sys.argv[1:]
    cfg = json.load(open(os.path.join(ROOT, "tools", "engagement_targets.json")))
    only = None
    jobs = 4
    sample = None
    report = None
    extra = []
    for a in args:
        if a.startswith("only="):
            only = a[5:].split(",")
        elif a.startswith("jobs="):
            jobs = int(a[5:])
        elif a.startswith("sample="):
            sample = int(a[7:])
        elif a.startswith("report="):
            report = a[7:]
        else:
            extra.append(a)
    lines = ["| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |", "|---|---|---|---|---|---|---|---|---|---|"]
    off = []
    for sc in cfg["scenarios"]:
        if only and sc["id"] not in only:
            continue
        won, played, kinds = run(sc["adventure"], sc.get("runs", 1), cfg["common_args"] + sc.get("args", []) + extra, jobs,
                                 sample or sc.get("sample", 4))
        rate = 100.0 * won / max(1, played)
        print("%s (%s): won %d/%d (%.1f%%)" % (sc["name"], sc["adventure"], won, played, rate))
        rows = sorted(kinds.items()) + [("all", total(kinds))]
        for name, k in rows:
            v = numbers(k)
            print("  %-9s %4d battles: round %.1f, low %.0f%%, under half %.0f%%, under a quarter %.0f%%, hit %.0f%%, choices %.1f, powers %.1f, overflow %.2f, entry %.0f%%"
                  % (name, v["battles"], v["round"], v["low"], v["under50"], v["under25"], v["hit"], v["choices"], v["powers"], v["over"], v["entry"]))
            print("  %-9s opening rounds: nothing to play R1 %.0f%% R2 %.0f%%, nothing played R1 %.0f%% R2 %.0f%%"
                  % ("", v["idle1"], v["idle2"], v["pass1"], v["pass2"]))
            print("  %-9s enemy played nothing R1 %.0f%% R2 %.0f%%, dead rounds (neither side played) R1 %.0f%% R2 %.0f%%"
                  % ("", v["foe1"], v["foe2"], v["dead1"], v["dead2"]))
            lines.append("| %s | %s | %d | %s | %.1f | %.0f | %.0f | %.0f | %.0f | %.1f |" % (
                sc["name"], name, v["battles"], ("%.1f" % rate) if name == "all" else "", v["round"], v["low"], v["under50"],
                v["under25"], v["hit"], v["choices"]))
            want = sc.get("targets", {}).get(name, {})
            for key, rng in want.items():
                val = rate if key == "win_rate" else v[key]
                if not (rng[0] <= val <= rng[1]):
                    off.append("%s %s %s %.1f not in %s" % (sc["id"], name, key, val, rng))
    for o in off:
        print("OFF " + o)
    if report:
        with open(report, "w") as f:
            f.write("\n".join(lines) + "\n")
    sys.exit(1 if off else 0)


if __name__ == "__main__":
    main()
