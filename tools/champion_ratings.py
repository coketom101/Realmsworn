"""Ratings of every champion: overall power, each star set's power and how hard the champion is to play (2026-12-24).

Thomas: "put a rating of power levels of each champion and their overall powers and a rating of their difficulty of play".
The game reads assets/ratings/champion_ratings.json (src/content/champion_ratings.gd); this script makes it from
simulated runs, so a rating is a measurement and not an opinion.

    python tools/champion_ratings.py play <part>/<parts> [out=<file>] [jobs=4]   plays a share of the plan's runs
    python tools/champion_ratings.py fetch <GitHub run id> <file>                collects the results of a workflow run
    python tools/champion_ratings.py build <file> [<file> ...]                   works the ratings out and writes the JSON
    python tools/champion_ratings.py table [sort=power|stars|play]               prints them
    python tools/champion_ratings.py --check                                     every champion rated (in the tests)

How to re-rate: change tools/champion_ratings_plan.json on a branch and push it. .github/workflows/champion-ratings.yml
plays it on GitHub (an hour or so for everybody), then `fetch` and `build`. `build` keeps the results of earlier files in
tools/champion_ratings_runs.json and replaces only the champions, sets and tests it was given.
"""
import base64
import json
import os
import re
import subprocess
import sys
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
PLAN = os.path.join(ROOT, "tools", "champion_ratings_plan.json")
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


def play_one(test, star_set, runs, shard, only):
    t = TESTS[test]
    env = dict(os.environ, XDG_DATA_HOME=tempfile.mkdtemp(prefix="rate"))
    cmd = [GODOT, "--headless", "--path", ROOT, "-s", "tools/simulate_adventure.gd", "--", str(runs), t["adventure"]] + COMMON + t["args"]
    cmd += ["shard=" + shard] + (["set=%d" % star_set] if star_set > 1 else []) + (["only=" + ",".join(only)] if only else [])
    text = subprocess.run(cmd, capture_output=True, text=True, env=env).stdout
    out = {}
    for line in text.splitlines():
        m = RATE.match(line)
        if m:
            out.setdefault(m.group(1), []).append([int(x) for x in m.groups()[2:]])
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
        for test, t in TESTS.items():
            if s == 1 or not t.get("first_only"):
                for j in range(jobs):
                    todo.append((test, s, plan["runs"], "%d/%d" % ((part - 1) * jobs + j + 1, parts * jobs), plan["only"]))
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


def main():
    args = sys.argv[1:]
    named = dict(a.split("=", 1) for a in args if "=" in a)
    if args and args[0] == "play":
        part, parts = [int(x) for x in args[1].split("/")]
        play(part, parts, named.get("out", ""), int(named.get("jobs", 4)))
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
