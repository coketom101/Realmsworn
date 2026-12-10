"""The balance loop for the Balanced power setting (power dials phase 5, Thomas 2026-12-09: "constantly rebalanced").

python tools/balance_loop.py [only=<scenario id>,...] [jobs=4] [report=<file.md>] [any extra simulate_adventure.gd args]
python tools/balance_loop.py --check     (checks tools/balance_targets.json only; tests/test_balance_loop.py runs it)

Plays every scenario in tools/balance_targets.json with tools/balance_sweep.py (common_args + the scenario's own args,
`sample` = every N-th champion), works out its numbers and marks each against its target range:
  win_rate    adventures won, percent
  avg_round   the round won battles ended on, on average
  by_round_3  won battles over by round 3, percent
  deck_outs   lost battles that were lost by running out of cards, percent of all battles
Extra arguments go to every scenario (try numbers such as dial_enemies=hard before changing content). report= writes a
Markdown table (docs/balance/). Exit code 1 when any number is outside its range, so the loop can run unattended and
say what still needs work. Power Fantasy is never tuned here: tests/suites/power_dials.gd pins it.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_sweep  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGETS = os.path.join(ROOT, "tools", "balance_targets.json")
METRICS = {
    "win_rate": "Adventures won %",
    "avg_round": "Average winning round",
    "by_round_3": "Won by round 3 %",
    "deck_outs": "Deck-out losses %",
}


def load_targets(path=TARGETS):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def check_targets(data):
    """Problems in a targets file (empty list = fine)."""
    problems = []
    if not isinstance(data.get("common_args", []), list):
        problems.append("common_args must be a list")
    seen = set()
    for s in data.get("scenarios", []):
        sid = s.get("id", "")
        if not sid or sid in seen:
            problems.append("scenario id missing or repeated: %r" % sid)
        seen.add(sid)
        if not str(s.get("adventure", "")).startswith("base:"):
            problems.append("%s: adventure must be a base adventure id" % sid)
        for k in ("runs", "sample"):
            if not isinstance(s.get(k, 1), int) or s.get(k, 1) < 1:
                problems.append("%s: %s must be a whole number from 1" % (sid, k))
        if not isinstance(s.get("args", []), list):
            problems.append("%s: args must be a list" % sid)
        targets = s.get("targets", {})
        if not targets:
            problems.append("%s: no targets" % sid)
        for k, v in targets.items():
            if k not in METRICS:
                problems.append("%s: unknown target %s" % (sid, k))
            elif not (isinstance(v, list) and len(v) == 2 and all(isinstance(x, (int, float)) for x in v) and v[0] <= v[1]):
                problems.append("%s: target %s must be [low, high]" % (sid, k))
    if not data.get("scenarios"):
        problems.append("no scenarios")
    return problems


def metrics(res):
    """The loop's numbers from balance_sweep.add_up's result."""
    won_battles = sum(r["n"] for r in res["rounds"].values())
    rounds = sum(r["rounds"] for r in res["rounds"].values())
    short = sum(r["short"] for r in res["rounds"].values())
    battles = won_battles + res["lost"]
    return {
        "win_rate": 100.0 * res["won"] / max(1, res["played"]),
        "avg_round": rounds / max(1, won_battles),
        "by_round_3": 100.0 * short / max(1, won_battles),
        "deck_outs": 100.0 * res["decked"] / max(1, battles),
        "runs": res["played"],
        "battles": battles,
    }


def judge(numbers, targets):
    """[(metric, value, [low, high], ok)] for every target."""
    out = []
    for k, (lo, hi) in targets.items():
        v = numbers.get(k, 0.0)
        out.append((k, v, [lo, hi], lo <= v <= hi))
    return out


def table(results):
    lines = ["| Scenario | Number | Value | Target | |", "|---|---|---|---|---|"]
    for s, numbers, verdicts in results:
        for k, v, (lo, hi), ok in verdicts:
            lines.append("| %s (%d runs) | %s | %.1f | %g-%g | %s |"
                         % (s.get("name", s["id"]), numbers["runs"], METRICS[k], v, lo, hi, "ok" if ok else "OFF"))
    return "\n".join(lines)


def main():
    args = sys.argv[1:]
    data = load_targets()
    problems = check_targets(data)
    if "--check" in args:
        for p in problems:
            print(p)
        print("%d problems" % len(problems))
        sys.exit(1 if problems else 0)
    if problems:
        print("\n".join(problems))
        sys.exit(1)
    only, jobs, report, extra = None, 4, None, []
    for a in args:
        if a.startswith("only="):
            only = set(a[5:].split(","))
        elif a.startswith("jobs="):
            jobs = int(a[5:])
        elif a.startswith("report="):
            report = a[7:]
        else:
            extra.append(a)
    results = []
    for s in data["scenarios"]:
        if only and s["id"] not in only:
            continue
        sim_args = list(data.get("common_args", [])) + list(s.get("args", [])) + extra
        res = balance_sweep.sweep(s["adventure"], s.get("runs", 1), sim_args, jobs, s.get("sample", 1))
        numbers = metrics(res)
        verdicts = judge(numbers, s["targets"])
        results.append((s, numbers, verdicts))
        print("%s: %s" % (s["id"], ", ".join("%s %.1f%s" % (k, v, "" if ok else " OFF") for k, v, _, ok in verdicts)),
              flush=True)
        fast = sorted(res.get("fast", {}).items(), key=lambda kv: -kv[1][0])[:10]
        if fast:   # who wins early: the champion, early wins, (of them by an alternative win)
            print("  won by round 3: " + ", ".join("%s %d (%d)" % (c.split(":")[-1], v[0], v[1]) for c, v in fast), flush=True)
    text = table(results)
    print(text)
    if report:
        with open(report, "w", encoding="utf-8") as f:
            f.write("Balance loop (%s)\n\n%s\n" % (" ".join(extra) or "content as it is", text))
    sys.exit(0 if all(ok for _, _, vs in results for *_, ok in vs) else 1)


if __name__ == "__main__":
    main()
