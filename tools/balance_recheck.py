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

On GitHub instead (about half an hour for the whole roster): put the arguments in tools/balance_recheck_plan.json, push
it on a branch (.github/workflows/balance-recheck.yml plays it, each job one share=<i>/<n> of the parts), then
    python tools/balance_recheck.py fetch=<run id> out=<folder>
which reads the parts out of the jobs' logs into the folder and prints the table of the plan's arguments.
"""
import hashlib
import json
import math
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_loop  # noqa: E402
import balance_sweep  # noqa: E402
import engagement_check  # noqa: E402

PLAN = os.path.join(balance_sweep.ROOT, "tools", "balance_recheck_plan.json")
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


def part_name(scenario, args, part, parts):
    key = "%s %s %s %d/%d" % (scenario["set"], scenario["id"], " ".join(args), part, parts)
    return "%s_%s_%d.txt" % (scenario["id"], hashlib.md5(key.encode()).hexdigest()[:10], part)


def part_output(scenario, args, part, parts, folder, play=True):
    path = ""
    if folder:
        path = os.path.join(folder, part_name(scenario, args, part, parts))
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                return f.read()
    if not play:   # fetched: what the workflow has not finished is left out
        return ""
    text = balance_sweep.run_part(scenario["adventure"], 1, args + ["engage"], part, parts)
    if path and "battles lost" in text:   # finished
        with open(path + ".tmp", "w", encoding="utf-8") as f:
            f.write(text)
        os.replace(path + ".tmp", path)
    return text


def fetch(run_id, folder):
    """The parts a workflow run played, out of its jobs' logs into the folder."""
    repo = "repos/coketom101/realmsworn/actions"
    jobs, page = [], 1
    while page < 5:
        got = json.loads(subprocess.run(["gh", "api", "%s/runs/%s/jobs?per_page=100&page=%d" % (repo, run_id, page)],
                                        capture_output=True, text=True, check=True).stdout)["jobs"]
        jobs += got
        page += 1
        if len(got) < 100:
            break
    for j in jobs:
        if j["conclusion"] != "success":
            print("nothing from %s (%s)" % (j["name"], j["conclusion"] or j["status"]))
            continue
        log = subprocess.run(["gh", "api", "%s/jobs/%d/logs" % (repo, j["id"])], capture_output=True, text=True, check=True).stdout
        name, lines = "", []
        for line in log.splitlines():
            line = re.sub(r"^\S+Z ", "", line)   # the log's own time
            m = re.fullmatch(r"PART (\w+\.txt)", line)
            if m:
                name, lines = m.group(1), []
            elif line == "END PART" and name:
                with open(os.path.join(folder, name), "w", encoding="utf-8") as f:
                    f.write("\n".join(lines) + "\n")
                name = ""
            elif name:
                lines.append(line)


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
    share, run_id, given = None, "", sys.argv[1:]
    if any(a.startswith(("fetch=", "share=")) for a in given):   # what to play is in the plan
        with open(PLAN, encoding="utf-8") as f:
            given = json.load(f)["args"] + given
    for a in given:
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
        elif a.startswith("share="):
            share = [int(x) for x in v.split("/")]
        elif a.startswith("fetch="):
            run_id = v
        else:
            extra.append(a)
    todo = [s for s in scenarios(which) if not only or s["id"] in only]
    parts = max(1, PARTS // sample)
    if share:   # one job of the workflow: its parts, each between two lines that fetch() finds again
        work = [(s, s["args"] + (s["live"] if live else []) + args + extra, p) for s in todo for _, live, args in cases
                for p in range(1, parts + 1)]
        mine = [w for i, w in enumerate(work) if i % share[1] == share[0] - 1]
        with ThreadPoolExecutor(jobs) as pool:
            for w, text in zip(mine, pool.map(lambda w: part_output(w[0], w[1], w[2], parts * sample, ""), mine)):
                if "battles lost" not in text:
                    sys.exit("a part did not finish: %s part %d" % (w[0]["id"], w[2]))
                print("PART %s\n%s\nEND PART" % (part_name(w[0], w[1], w[2], parts * sample), text.strip("\n")), flush=True)
        return
    if run_id:
        fetch(run_id, folder)
    lines = ["| Setting | Scenario | Case | Runs won | Target | Change | Boss low / under half | Boss rounds | Rounds | Deck-outs |",
             "|---|---|---|---|---|---|---|---|---|---|"]
    print("\n".join(lines), flush=True)
    off = 0
    with ThreadPoolExecutor(jobs) as pool:
        waiting = []
        for s in todo:
            for name, live, args in cases:
                full = s["args"] + (s["live"] if live else []) + args + extra
                waiting.append((s, name, [pool.submit(part_output, s, full, p, parts * sample, folder, not run_id) for p in range(1, parts + 1)]))
        base = {}
        for s, name, futures in waiting:
            outs = [f.result() for f in futures]
            if "" in outs:
                print("(%d of %d parts of the next line are missing)" % (outs.count(""), len(outs)))
                outs = [o for o in outs if o]
            if not outs:
                continue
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
