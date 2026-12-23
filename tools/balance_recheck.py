"""How hard is the game right now, with every feature on? One command for both power settings (2026-12-22).

python tools/balance_recheck.py [set=power_fantasy|balanced|all] [only=<scenario>,...] [sample=N] [jobs=4]
        [cases=<name>:<args joined with +>,...] [out=<folder>] [report=<file.md>] [any simulate_adventure.gd args]

Plays the scenarios of tools/engagement_targets.json (Power Fantasy, the default setting) and tools/balance_targets.json
(Balanced) with simulate_adventure.gd's `live` flag: every feature the real game has on by default (its LIVE list: a new
feature adds its flag there). A scenario of a new player names its own list ("live" in the JSON): the features that
assets/intro/features.json has opened by then. Everything takes about two hours on four cores, `sample=3` about 45 minutes. All scenarios share one queue of small
parts, so no core waits. The whole roster plays each scenario once (sample=N: every N-th champion, same champions in every
case and whatever `jobs` is).

cases compares set-ups in one go; the first is the one the others are measured against:
    cases=before:-live,now:,try:heroics_power=8+heroics_nexus=10
"-live" leaves `live` out (the game before the 22 Dec overhaul). For every other case the table shows the change in
runs won and its standard error over the same champions and maps, so a change smaller than about twice that is noise.
out= keeps every part's raw output and reuses it, so a stopped run goes on where it was (use a new folder after a
code or content change). Exit code 1 when a win rate of the last case is outside its target.
"""
import hashlib
import json
import math
import os
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_loop  # noqa: E402
import balance_sweep  # noqa: E402
import engagement_check  # noqa: E402

PARTS = 24   # parts a whole-roster scenario is split into
FILES = {"power_fantasy": "engagement_targets.json", "balanced": "balance_targets.json"}


def scenarios(which="all"):
    out = []
    for name, file in FILES.items():
        if which not in ("all", name):
            continue
        with open(os.path.join(balance_sweep.ROOT, "tools", file), encoding="utf-8") as f:
            data = json.load(f)
        for s in data["scenarios"]:
            targets = s["targets"].get("all", s["targets"])
            out.append({"id": s["id"], "set": name, "name": s["name"], "adventure": s["adventure"],
                        "args": data["common_args"] + s.get("args", []), "target": targets["win_rate"],
                        "live": s.get("live", ["live"])})
    return out


def parse_cases(text):
    """[(name, live on?, [args])] from "name:arg+arg,name:-live"."""
    out = []
    for bit in text.split(","):
        name, _, rest = bit.partition(":")
        args = [a for a in rest.split("+") if a]
        out.append((name, "-live" not in args, [a for a in args if a != "-live"]))
    return out


def part_output(scenario, args, part, parts, folder):
    path = ""
    if folder:
        key = "%s %s %s %d/%d" % (scenario["set"], scenario["id"], " ".join(args), part, parts)
        path = os.path.join(folder, "%s_%s_%d.txt" % (scenario["id"], hashlib.md5(key.encode()).hexdigest()[:10], part))
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                return f.read()
    text = balance_sweep.run_part(scenario["adventure"], 1, args + ["engage"], part, parts)
    if path and "battles lost" in text:   # finished
        with open(path + ".tmp", "w", encoding="utf-8") as f:
            f.write(text)
        os.replace(path + ".tmp", path)
    return text


def change(base, new):
    """(change in runs won, its standard error), in points, over the champions both played."""
    diffs = [new[c] - base[c] for c in new if c in base]
    n = len(diffs)
    if n < 2:
        return 0.0, 0.0
    mean = sum(diffs) / n
    var = sum((d - mean) ** 2 for d in diffs) / (n - 1)
    return 100.0 * mean, 100.0 * math.sqrt(var / n)


def main():
    which, only, sample, jobs, folder, report, extra = "all", None, 1, 4, "", "", []
    cases = [("now", True, [])]
    for a in sys.argv[1:]:
        k, eq, v = a.partition("=")
        if a.startswith("set="):
            which = v
        elif a.startswith("only="):
            only = v.split(",")
        elif a.startswith("sample="):
            sample = max(1, int(v))
        elif a.startswith("jobs="):
            jobs = int(v)
        elif a.startswith("cases="):
            cases = parse_cases(v)
        elif a.startswith("out="):
            folder = v
            os.makedirs(folder, exist_ok=True)
        elif a.startswith("report="):
            report = v
        else:
            extra.append(a)
    todo = [s for s in scenarios(which) if not only or s["id"] in only]
    parts = max(1, PARTS // sample)
    lines = ["| Setting | Scenario | Case | Runs won | Target | Change | Boss low / under half | Boss rounds | Rounds | Deck-outs |",
             "|---|---|---|---|---|---|---|---|---|---|"]
    print("\n".join(lines), flush=True)
    off = 0
    with ThreadPoolExecutor(jobs) as pool:
        waiting = []
        for s in todo:
            for name, live, args in cases:
                full = s["args"] + (s["live"] if live else []) + args + extra
                waiting.append((s, name, [pool.submit(part_output, s, full, p, parts * sample, folder) for p in range(1, parts + 1)]))
        base = {}
        for s, name, futures in waiting:
            outs = [f.result() for f in futures]
            res = balance_sweep.add_up(outs)
            won = {c[2]: c[0] / c[1] for c in res["champs"]}
            rate = 100.0 * res["won"] / max(1, res["played"])
            kinds = engagement_check.collect(outs)[2]
            boss = engagement_check.numbers(kinds.get("boss", engagement_check.total({})))
            every = engagement_check.numbers(engagement_check.total(kinds))
            lo, hi = s["target"]
            ok = lo <= rate <= hi
            if name == cases[0][0]:
                base[s["set"], s["id"]] = won
                diff = ""
            else:
                diff = "%+.1f (se %.1f)" % change(base[s["set"], s["id"]], won)
            if name == cases[-1][0] and not ok:
                off += 1
            line = "| %s | %s | %s | %.1f%% of %d | %g-%g%s | %s | %.0f%% / %.0f%% | %.1f | %.1f | %.1f%% |" % (
                s["set"], s["name"], name, rate, res["played"], lo, hi, "" if ok else " OFF", diff, boss["low"], boss["under50"],
                boss["round"], every["round"], balance_loop.metrics(res)["deck_outs"])
            lines.append(line)
            print(line, flush=True)
    if report:
        with open(report, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
    sys.exit(1 if off else 0)


if __name__ == "__main__":
    main()
