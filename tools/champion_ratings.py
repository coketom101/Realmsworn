"""Ratings of every champion: overall power, each star set's power and how hard the champion is to play (2026-12-24).

Thomas: "put a rating of power levels of each champion and their overall powers and a rating of their difficulty of play".
The game reads assets/ratings/champion_ratings.json (src/content/champion_ratings.gd); this script makes it from
simulated runs, so a rating is a measurement and not an opinion.

    python tools/champion_ratings.py play <part>/<parts> [out=<file>] [jobs=4]   plays a share of the plan's runs
    python tools/champion_ratings.py fetch <GitHub run id> <file>                collects the results of a workflow run
    python tools/champion_ratings.py build <file> [<file> ...]                   works the ratings out and writes the JSON
    python tools/champion_ratings.py build rescale                               the same, and marks everybody afresh
    python tools/champion_ratings.py table [sort=power|stars|play]               prints them
    python tools/champion_ratings.py --check                                     every champion rated (in the tests)

How to re-rate: change tools/champion_ratings_plan.json on a branch and push it. .github/workflows/champion-ratings.yml
plays it on GitHub (about four hours for everybody with all three sets, 12 jobs at a time), then `fetch` and `build`. `only_sets` in
the plan, {"2": [champion ids]}, names other champions for single star sets. `build` keeps the results of earlier files in
tools/champion_ratings_runs.json and replaces only the champions, sets and tests it was given.

A mark is a champion's place on a fixed scale: the roster as it was measured on 24 Dec 2026
(tools/champion_ratings_scale.json). So lifting a few champions raises their marks and moves nobody else's. After a
re-rating of everybody (a balance change of the whole game) `build <files> rescale` takes the new roster as the scale.
"""
import base64
import bisect
import json
import math
import os
import re
import statistics
import subprocess
import sys
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import kit_audit as KA  # noqa: E402

GODOT = os.environ.get("GODOT", "godot")
PLAN = os.path.join(ROOT, "tools", "champion_ratings_plan.json")
RUNS = os.path.join(ROOT, "tools", "champion_ratings_runs.json")
SCALE = os.path.join(ROOT, "tools", "champion_ratings_scale.json")
OUT = os.path.join(ROOT, "assets", "ratings", "champion_ratings.json")
RATE = re.compile(r"^RATE (\S+) (\d+) ([01]) (\d+) (\d+) (\d+)")

# Every test plays the game's own default settings with every feature on; the same champion meets the same maps and
# foes in each of them. Level 30, a fitting treasure and the signature relic. `sets`: only this set needs it (a champion
# without stars and the sloppy player are about the champion, so set 1 speaks for all).
COMMON = ["live", "spread", "rate", "level=30", "treasure=fit", "signature", "enemy_ai=easy", "dials=power_fantasy"]
TESTS = {
    "nightmare": {"adventure": "base:adv_nightmare_ashen_road", "args": ["stars"]},
    "crown": {"adventure": "base:adv_nightmare_crown", "args": ["stars"]},
    "no_stars": {"adventure": "base:adv_nightmare_ashen_road", "args": [], "first_only": True},
    "sloppy": {"adventure": "base:adv_nightmare_ashen_road", "args": ["stars", "ai=easy"], "first_only": True},
}

# Which star set is best to start with: every set as somebody new to the champion plays it (careless, a low level, the
# first star or the first three, no treasure and no relics) on two roads they would be on by then.
EARLY = ["live", "spread", "rate", "enemy_ai=easy", "dials=power_fantasy", "ai=easy"]
START_TESTS = {
    "first_star": {"adventure": "base:adv_undercity", "args": ["level=8", "stars=1"], "common": EARLY},
    "third_star": {"adventure": "base:adv_blood_pits", "args": ["level=14", "stars=3"], "common": EARLY},
}
ALL_TESTS = {**TESTS, **START_TESTS}
# Not ratings: what a champion's personal goal counts in each won battle, near the start of its career and at the end of it.
# A plan with "goals": true plays these instead, and tools/personal_goals.py --log reads the fetched file.
GOAL = re.compile(r"^GOAL (\S+) \d+ (\S+) (\d+) (\d+) (\d+) (\d+) (-?\d+)")
GOAL_COMMON = ["live", "spread", "goallog", "enemy_ai=easy", "dials=power_fantasy"]
GOAL_TESTS = {
    "goals_lo": {"adventure": "base:adv_undercity", "args": ["level=8", "stars=1"], "common": GOAL_COMMON},
    "goals_hi": {"adventure": "base:adv_nightmare_ashen_road", "args": ["level=30", "stars", "treasure=fit", "signature"], "common": GOAL_COMMON},
}


# The lowest rating of each letter.
TIERS = [["S", 8.5], ["A", 7.0], ["B", 5.5], ["C", 4.0], ["D", 0.0]]


DRY = re.compile(r"^DRY (\S+) (\d+)")


def play_one(test, star_set, runs, shard, only):
    t = GOAL_TESTS.get(test) or ALL_TESTS[test]
    env = dict(os.environ, XDG_DATA_HOME=tempfile.mkdtemp(prefix="rate"))
    cmd = [GODOT, "--headless", "--path", ROOT, "-s", "tools/simulate_adventure.gd", "--", str(runs), t["adventure"]] + t.get("common", COMMON) + t["args"]
    cmd += ["shard=" + shard] + (["set=%d" % star_set] if star_set > 1 else []) + (["only=" + ",".join(only)] if only else [])
    done = subprocess.run(cmd, capture_output=True, text=True, env=env)
    # A battle that was cut short is a bug that spoils a rating (Celandine's first one was 1.0 instead of a good one).
    for line in done.stderr.splitlines():
        if line.startswith(("Chain cut off", "Battle stalled")):
            print(("::warning title=broken battle::" if os.environ.get("GITHUB_ACTIONS") else "") + test + ": " + line, flush=True)
    out, dry = {}, []
    for line in done.stdout.splitlines():
        m = DRY.match(line)
        if m:
            dry.append(" ".join(m.groups()))
        m = RATE.match(line)
        if m:
            out.setdefault(m.group(1), []).append([int(x) for x in m.groups()[2:]])
        m = GOAL.match(line)
        if m:   # [an elite or boss, rounds, deed, clan, board, power]
            out.setdefault(m.group(1), []).append([int(m.group(2) != "encounter")] + [int(x) for x in m.groups()[2:]])
    if dry:   # a champion that keeps drawing its deck empty needs a refill, not more strength (raise_core.py, restock)
        print(("::warning title=broken battle::" if os.environ.get("GITHUB_ACTIONS") else "") + "%s/%d: battles lost by running out of cards: %s" % (test, star_set, ", ".join(dry)), flush=True)
    return {"%s/%d" % (test, star_set): out}


def merge(into, more):
    for test, champs in more.items():
        into.setdefault(test, {}).update(champs)
    return into


def play(part, parts, out, jobs):
    with open(PLAN, encoding="utf-8") as f:
        plan = json.load(f)
    todo = []
    for s in plan["sets"]:
        only = plan.get("only_sets", {}).get(str(s), plan["only"])
        for test, t in (GOAL_TESTS if plan.get("goals") else ALL_TESTS).items():
            if (s == 1 or not t.get("first_only")) and test in (plan.get("tests") or (GOAL_TESTS if plan.get("goals") else ALL_TESTS)):
                for j in range(jobs):
                    todo.append((test, s, plan["runs"], "%d/%d" % ((part - 1) * jobs + j + 1, parts * jobs), only))
    res = {}
    with ThreadPoolExecutor(jobs) as pool:
        for got in pool.map(lambda a: play_one(*a), todo):
            merge(res, got)
    text = json.dumps(res, separators=(",", ":"))
    if out:
        with open(out, "w", encoding="utf-8") as f:
            f.write(text)
    for test, champs in sorted(res.items()):
        runs = [r for rows in champs.values() for r in rows]
        print("%s: %d champions, %d of %d runs won" % (test, len(champs), sum(r[0] for r in runs), len(runs)), flush=True)
    if os.environ.get("GITHUB_ACTIONS"):   # notices can be read back through the API where the artifact store is blocked
        packed = base64.b64encode(zlib.compress(text.encode(), 9)).decode()
        bits = [packed[i:i + 3500] for i in range(0, len(packed), 3500)]
        for i, bit in enumerate(bits):
            print("::notice title=ratings %d-%d-%d::%s" % (part, i + 1, len(bits), bit), flush=True)


# ---------- from runs to ratings ----------

def gh(path):
    return json.loads(subprocess.run(["gh", "api", path], capture_output=True, text=True, check=True).stdout)


def fetch(run_id, out):
    """The results of a workflow run, read back from the notices its jobs left."""
    repo = "repos/coketom101/realmsworn"
    jobs = [j for p in (1, 2) for j in gh("%s/actions/runs/%s/jobs?per_page=100&page=%d" % (repo, run_id, p))["jobs"]]
    res, missing = {}, []
    for j in jobs:
        bits = {}
        total = 0
        if j["status"] == "completed":
            for a in gh("%s/check-runs/%d/annotations?per_page=100" % (repo, j["id"])):
                if a.get("title") == "broken battle":
                    print(a["message"])
                m = re.match(r"ratings \d+-(\d+)-(\d+)$", a.get("title") or "")
                if m:
                    bits[int(m.group(1))] = a["message"]
                    total = int(m.group(2))
        if not total or len(bits) != total:
            missing.append(j["name"])
            continue
        merge(res, json.loads(zlib.decompress(base64.b64decode("".join(bits[i] for i in sorted(bits))))))
    with open(out, "w", encoding="utf-8") as f:
        json.dump(res, f, separators=(",", ":"))
    for test, champs in sorted(res.items()):
        print("%s: %d champions" % (test, len(champs)))
    if missing:
        print("nothing yet from: " + ", ".join(missing))


def run_score(row, longest):
    """One run as 0 to 1: how far it came, and for a won run how healthy its Nexus stayed. A plain won or lost is too
    coarse for a dozen runs; the way there says much more about a champion."""
    won, battles, _lost, nexus = row
    return 0.6 + 0.4 * nexus / 100.0 if won else 0.6 * min(1.0, battles / longest)


def averages(runs, fixed=None):
    """{champion: average score} of one test, drawn towards everybody's average by as much as chance blurs it.
    fixed: the test's measures from the scale file, so one champion's new runs move nobody else."""
    if fixed:
        means = {c: sum(run_score(r, fixed["longest"]) for r in rows) / len(rows) for c, rows in runs.items()}
        return {c: fixed["mid"] + fixed["keep"] * (m - fixed["mid"]) for c, m in means.items()}, fixed["keep"]
    longest, mid, keep = measures(runs)
    means = {c: sum(run_score(r, longest) for r in rows) / len(rows) for c, rows in runs.items()}
    return {c: mid + keep * (m - mid) for c, m in means.items()}, keep


def measures(runs):
    """(longest road, everybody's average score, how much of the differences is the champion and not luck) of one test."""
    longest = max([r[1] for rows in runs.values() for r in rows] + [1])
    scores = {c: [run_score(r, longest) for r in rows] for c, rows in runs.items()}
    means = {c: sum(v) / len(v) for c, v in scores.items()}
    mid = sum(means.values()) / len(means)
    noise = sum(sum((x - means[c]) ** 2 for x in v) / max(1, len(v) - 1) / len(v) for c, v in scores.items()) / len(scores)
    spread = sum((m - mid) ** 2 for m in means.values()) / max(1, len(means) - 1)
    return longest, mid, max(0.0, 1.0 - noise / spread) if spread > 0 else 0.0


def percent(rows):
    return round(100.0 * sum(r[0] for r in rows) / len(rows))


def points(x, roster):
    """A measurement as 1-10 by its place in the roster (sorted): the middle champion 6, the best and weakest few near
    10 and 1. By place and not by size, because the strongest champions all win nearly everything."""
    below = bisect.bisect_left(roster, x) + 0.5 * (bisect.bisect_right(roster, x) - bisect.bisect_left(roster, x))
    place = min(1.0 - 0.5 / len(roster), max(0.5 / len(roster), below / len(roster)))
    return round(min(10.0, max(1.0, 6.0 + 1.6 * statistics.NormalDist().inv_cdf(place))), 1)


# How much of what a champion manages without stars is taken off when its star powers are rated. All of it would mark
# champions down for being good on their own: who wins half the roads alone can't gain as much as who wins none.
OWN_SHARE = 0.75


def spread_of(values):
    mid = sum(values) / len(values)
    return mid, max(1e-6, math.sqrt(sum((v - mid) ** 2 for v in values) / len(values)))


def demands(db, champ):
    """How much a champion's cards ask you to know and decide, in points: words to learn, targets to pick, rules that
    wait for something, cards that hand you a choice, and what the champion itself needs to level up and win."""
    ids = list(KA.deck_cards(db, champ)) + KA.forms(db, champ["card"])
    seen, keywords, total = set(), set(), 0.0
    for cid in ids:
        if cid in seen or cid not in db.cards:
            continue
        seen.add(cid)
        card = db.cards[cid]
        own = 3.0 if card.get("champion") else 1.0   # the champion's own rules are the ones you play around
        keywords.update(card.get("keywords", []) or [])
        text = json.dumps([card.get("abilities"), card.get("effects")])
        card_asks = 0.25 * len(str(card.get("text", "")).split()) / 10.0
        card_asks += 0.5 * len(re.findall(r'"(?:condition|conditions|counter|per|compare)": ', text))
        card_asks += 0.6 * (card.get("target") is not None) + 0.4 * (card.get("type") in ("equipment", "landmark"))
        card_asks += len(re.findall(r'"op": "(?:choose_one|foresee|conjure|discard|kill|recall|sacrifice|copy[a-z_]*|transform|win_game)"', text))
        total += own * min(5.0, card_asks)   # (one card with a long list of options is still one card)
    pack_words = [k for k in keywords if not k.startswith("base:")]
    return math.log(total + 0.5 * len(keywords) + 0.8 * len(pack_words))


BANDS = {"beginner": (1, 3), "intermediate": (4, 7), "expert": (8, 10)}


def measured(runs, fixed=None):
    """({test: {champion: average}}, {(champion, set): power}, {(champion, set): what the stars add}) of every champion
    with a full set of runs."""
    avg = {t: averages(champs, (fixed or {}).get(t))[0] for t, champs in runs.items() if champs and t.split("/")[0] in TESTS}
    base = [c for c in avg["nightmare/1"] if all(c in avg.get(t + "/1", {}) for t in TESTS)]
    power, gain = {}, {}
    for s in (1, 2, 3):
        for c in base:
            if c in avg.get("nightmare/%d" % s, {}) and c in avg.get("crown/%d" % s, {}):
                power[(c, s)] = (avg["nightmare/%d" % s][c] + avg["crown/%d" % s][c]) / 2.0
                gain[(c, s)] = power[(c, s)] - OWN_SHARE * avg["no_stars/1"][c]
    return avg, power, gain


def scale_of(runs):
    """What the scale file keeps: each test's measures and the marks' roster, every champion's own constellation (every
    set is marked beside those, so a 7 means the same for all three)."""
    _avg, power, gain = measured(runs)
    return {"tests": {t: dict(zip(("longest", "mid", "keep"), measures(champs))) for t, champs in sorted(runs.items()) if champs},
            "power": sorted(v for k, v in power.items() if k[1] == 1),
            "stars": sorted(v for k, v in gain.items() if k[1] == 1)}


def ratings(runs, db, scale=None):
    """{champion: {"power", "stars", "play", "facts"}} of every champion with a full set of runs."""
    scale = scale or scale_of(runs)
    avg, power, gain = measured(runs, scale["tests"])
    p_roster, g_roster = scale["power"], scale["stars"]
    base, out = sorted({c for c, _s in power}), {}
    asks = {c: demands(db, db.champions[c]) for c in base}
    drop = {c: avg["nightmare/1"][c] - avg["sloppy/1"][c] for c in base}
    a_mid, a_spread = spread_of(list(asks.values()))
    d_mid, d_spread = spread_of(list(drop.values()))
    hard = {c: (asks[c] - a_mid) / a_spread + 0.6 * (drop[c] - d_mid) / d_spread for c in base}
    play = {}
    for level, (low, high) in BANDS.items():   # the band is the champion's skill level; its place in it is measured
        group = sorted([c for c in base if db.champions[c].get("difficulty") == level], key=lambda c: (hard[c], c))
        for i, c in enumerate(group):
            play[c] = low + int((high - low + 1) * i / len(group))
    for c in sorted(base):
        sets = [s for s in (1, 2, 3) if (c, s) in power]
        out[c] = {
            "power": {str(s): points(power[(c, s)], p_roster) for s in sets},
            "stars": {str(s): points(gain[(c, s)], g_roster) for s in sets},
            "play": play[c],
            "facts": {str(s): {
                "won": percent(runs["nightmare/%d" % s][c] + runs["crown/%d" % s][c]),
                "nightmare": percent(runs["nightmare/%d" % s][c]),
                "no_stars": percent(runs["no_stars/1"][c]),
                "sloppy": percent(runs["sloppy/1"][c])} for s in sets},
        }
    return out


# How the set to start with is chosen: mostly how a newcomer does with it, partly how good it is in the end. A champion's
# own set is the one everything else about it was made for, so a spare set has to beat it by more than luck.
START_SHARE = 0.7
OWN_LEAD = 0.02
NEAR = 9   # percent: a set that won clearly fewer newcomer runs than the best is never the one to start with


def starts(runs, fixed=None):
    """{champion: {"set", "won"}} of the star set that is best to start with, for champions whose three sets were all played.
    fixed: the tests of the scale file, so one champion's new runs change no other champion's mark."""
    avg = {t: averages(champs, (fixed or {}).get(t))[0] for t, champs in runs.items() if champs}
    need = ["%s/%d" % (t, s) for t in list(START_TESTS) + ["nightmare", "crown"] for s in (1, 2, 3)]
    if any(t not in avg for t in need):
        return {}
    out = {}
    for c in avg["first_star/1"]:
        if all(c in avg[t] for t in need):
            won = {s: percent([r for t in START_TESTS for r in runs["%s/%d" % (t, s)][c]]) for s in (1, 2, 3)}
            score = {}
            for s in (1, 2, 3):
                early = sum(avg["%s/%d" % (t, s)][c] for t in START_TESTS) / len(START_TESTS)
                late = (avg["nightmare/%d" % s][c] + avg["crown/%d" % s][c]) / 2.0
                score[s] = START_SHARE * early + (1.0 - START_SHARE) * late + (OWN_LEAD if s == 1 else 0.0)
            best = max((s for s in score if won[s] >= max(won.values()) - NEAR), key=lambda s: (score[s], -s))
            out[c] = {"set": best, "won": {str(s): won[s] for s in won}}
    return out


def write(res):
    """One champion a line, so a re-rating shows in a diff as the champions that moved."""
    rows = ["  %s: %s" % (json.dumps(c), json.dumps(r, separators=(",", ":"))) for c, r in res.items()]
    text = '{\n "schema_version": 1,\n "tiers": %s,\n "champions": {\n%s\n }\n}\n' % (json.dumps(TIERS), ",\n".join(rows))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def load_runs():
    if not os.path.exists(RUNS):
        return {}
    with open(RUNS, encoding="utf-8") as f:
        return json.load(f)


def build(files, rescale=False):
    runs = load_runs()
    for path in files:
        with open(path, encoding="utf-8") as f:
            merge(runs, json.load(f))
    with open(RUNS, "w", encoding="utf-8", newline="\n") as f:
        f.write("{\n%s\n}\n" % ",\n".join('"%s": %s' % (t, json.dumps(dict(sorted(c.items())), separators=(",", ":"))) for t, c in sorted(runs.items())))
    for test, champs in sorted(runs.items()):
        print("%-12s %3d champions, %2d%% won, %d%% of the differences are the champion and not luck" % (
            test, len(champs), percent([r for rows in champs.values() for r in rows]), round(100 * averages(champs)[1])))
    if rescale or not os.path.exists(SCALE):
        with open(SCALE, "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(scale_of(runs), indent=1) + "\n")
    with open(SCALE, encoding="utf-8") as f:
        scale = json.load(f)
    res = ratings(runs, KA.Db(), scale)
    first = starts(runs, scale["tests"])
    for c, s in first.items():
        if c in res:
            res[c]["start"] = s
    write(res)
    print("best to start with: " + ", ".join("set %d for %d champions" % (n, sum(s["set"] == n for s in first.values())) for n in (1, 2, 3)))
    print("%d champions rated" % len(res))


def table(by):
    with open(OUT, encoding="utf-8") as f:
        data = json.load(f)
    db = KA.Db()

    def value(c):
        r = data["champions"][c][by]
        return r["1"] if isinstance(r, dict) else r

    for c in sorted(data["champions"], key=lambda c: (-value(c), c)):
        r = data["champions"][c]
        print("%-34s power %-22s stars %-22s play %2d  %s" % (db.champions[c]["name"][:34], r["power"], r["stars"], r["play"], r["facts"]["1"]))


def check():
    """What is wrong with the ratings the game ships, one line each."""
    with open(OUT, encoding="utf-8") as f:
        data = json.load(f)
    db = KA.Db()
    bad = ["%s has no rating: add it to `only` in tools/champion_ratings_plan.json and push the branch" % c
           for c in sorted(db.champions) if c not in data["champions"]]
    bad += ["%s is rated but is no champion" % c for c in data["champions"] if c not in db.champions]
    for con in db.constellations.values():
        c = con.get("champion")
        if con.get("set") and c in data["champions"] and str(con["set"]) not in data["champions"][c]["power"]:
            bad.append("%s has no rating for star set %s: name it in `sets` and `only` of tools/champion_ratings_plan.json" % (c, con["set"]))
    if any("start" in r for r in data["champions"].values()):   # (none has one before those two tests were played for everybody)
        bad += ["%s has no star set to start with: play first_star and third_star for its three sets (tools/champion_ratings_plan.json)" % c
                for c, r in data["champions"].items() if "start" not in r and sum(con.get("champion") == c and "set" in con for con in db.constellations.values()) == 2]
    for c, r in data["champions"].items():
        low, high = BANDS.get(db.champions.get(c, {}).get("difficulty"), (1, 10))
        if not low <= r["play"] <= high:
            bad.append("%s plays as %d of 10 but its skill level is %s: run build again" % (c, r["play"], db.champions[c]["difficulty"]))
        if any(not 0 <= v <= 10 for v in list(r["power"].values()) + list(r["stars"].values())):
            bad.append("%s has a rating outside 0 to 10" % c)
    return bad


def main():
    args = sys.argv[1:]
    named = dict(a.split("=", 1) for a in args if "=" in a)
    if args and args[0] == "play":
        part, parts = [int(x) for x in args[1].split("/")]
        play(part, parts, named.get("out", ""), int(named.get("jobs", 4)))
    elif args and args[0] == "fetch":
        fetch(args[1], args[2])
    elif args and args[0] == "build":
        build([a for a in args[1:] if a != "rescale"], "rescale" in args)
    elif args and args[0] == "table":
        table(named.get("sort", "power"))
    elif args and args[0] == "--check":
        bad = check()
        print("\n".join(bad) if bad else "every champion is rated")
        return 1 if bad else 0
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
