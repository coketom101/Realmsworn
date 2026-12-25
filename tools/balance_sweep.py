"""Runs tools/simulate_adventure.gd split over several Godot processes and adds the results up.

python tools/balance_sweep.py <adventure_id> [runs] [jobs=4] [sample=N] [dump=<file.json>] [any simulate_adventure.gd args ...]

sample=N plays every N-th champion only (quicker checks). dump= writes each champion's wins and runs as JSON (for comparing groups of champions); add "forms" to also dump
how often each champion levelled up (battles with a first level-up, battles played, battles with a second).

Prints won/played over all champions, the champions that lost most, and the "rounds" lines summed over every part
(battles won, average round, share of battles over by round 3 and lasting 8+ rounds). Each part gets its own
XDG_DATA_HOME so parallel runs never share user://. Used by the Phase 3 balance pass (docs/balance/).
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
CHAMP = re.compile(r"^(\S+:\S+).*: won (\d+)/(\d+)")
DECKED = re.compile(r"^battles lost (\d+), by running out of cards (\d+)")
FORMS = re.compile(r"^\s+(\S+:\S+) level-ups: first in (\d+) of (\d+) battles, second in (\d+)")
FAST = re.compile(r"^fast wins (\S+) (\d+) (\d+)")
DECKED_AT = re.compile(r"^decked at (\S+) (\d+)")
LOST_KIND = re.compile(r"^lost kind (\S+) (\d+)")
LOST_STOP = re.compile(r"^lost stop (\S+) (\d+)")
BOND_TIER = re.compile(r"^bond tier (\S+) (\d+) (\d+)")
MISSION = re.compile(r"^\s*MISSION (\S+) (\S+) (\d+) (\d) (\S+)")
HUNTER = re.compile(r"^\s+\S+ hunter caught (\d+) early (\d+) escaped (\d+) \(no hunt (\d+)\), caught after ([\d.]+) stops, runs lost to it (\d+)")
STAND = re.compile(r"^LASTSTAND (\S+) \d+ ([01]) (\d+) \d+ (\d+)")
STANDS = re.compile(r"^\s+\S+ last stands (\d+) won (\d+) in (\d+) runs")
RISKS = re.compile(r"^\s+\S+ risks (\d+) won (\d+) in (\d+) runs")
RECRUITS = re.compile(r"^\s+\S+ recruits (\d+) in (\d+) runs, played in (\d+) of (\d+) battles")
GIANT = re.compile(r"^giant (\S+) met (\d+) won (\d+) parts (\d+)")
BOUNTY = re.compile(r"^bounty (\S+) met (\d+) won (\d+) lair (\d+)")
MONSTER = re.compile(r"^monster (\S+) met (\d+) won (\d+) player (\d+) enemy (\d+)")
ROUNDS = re.compile(r"^rounds (\S+)\s+won\s+(\d+) battles: average round ([\d.]+) \(longest (\d+)\), enemy Nexus at start ([\d.]+), by round 3 (\d+), round 8\+ (\d+), Nexus lost (\d+)")


def run_part(adv, runs, extra, part, parts):
    env = dict(os.environ, XDG_DATA_HOME=tempfile.mkdtemp(prefix="sweep"))
    cmd = [GODOT, "--headless", "--path", ROOT, "-s", "tools/simulate_adventure.gd", "--", str(runs), adv, "rounds",
           "shard=%d/%d" % (part, parts)] + extra
    return subprocess.run(cmd, capture_output=True, text=True, env=env).stdout


def sweep(adv, runs, extra, jobs=4, sample=1):
    """Runs the sweep and returns the added-up numbers (used by tools/balance_loop.py).
    sample=N plays every N-th champion only (parts 1..jobs of jobs*N)."""
    parts = jobs * max(1, sample)
    with ThreadPoolExecutor(jobs) as pool:
        outs = list(pool.map(lambda p: run_part(adv, runs, extra, p, parts), range(1, jobs + 1)))
    return add_up(outs)


def main():
    args = sys.argv[1:]
    adv = args[0]
    runs = int(args[1]) if len(args) > 1 and args[1].isdigit() else 2
    jobs = 4
    sample = 1
    dump = None
    extra = []
    for a in args[1:]:
        if a.isdigit() and a == args[1]:
            continue
        if a.startswith("jobs="):
            jobs = int(a[5:])
        elif a.startswith("sample="):
            sample = int(a[7:])
        elif a.startswith("dump="):
            dump = a[5:]
        else:
            extra.append(a)
    r = sweep(adv, runs, extra, jobs, sample)
    report(adv, extra, r, dump)


def add_up(outs):
    won = played = 0
    champs = []
    forms = {}
    rounds = {}
    lost = decked = 0
    fast = {}
    decked_at = {}
    lost_kinds = {}
    lost_stops = {}
    bonds = {}
    giants = {}   # giant id -> [met, won, parts broken]
    bounties = {}   # monster id -> [hunts, slain, lairs reached]
    monsters = {}   # monster id -> [met, battles won, slain by you, slain by the enemy]
    hunts = [0, 0, 0, 0, 0]   # caught, early, escaped, no hunt, runs lost to the Hunter
    stands = [0, 0, 0]   # last stands fought, won, runs
    stand_left = [[], []]   # the enemy Nexus (percent) as each lost / won final round began
    missions = {}
    risks = [0, 0, 0]   # rewards put on the line, won, runs with one
    recruits = [0, 0, 0, 0]   # elites that joined, runs, battles one was played in, battles with one in the deck
    for out in outs:
        for line in out.splitlines():
            m = STAND.match(line)
            if m:
                stand_left[int(m.group(2))].append(round(100 * int(m.group(3)) / max(1, int(m.group(4)))))
                continue
            m = STANDS.match(line)
            if m:
                stands = [a + int(b) for a, b in zip(stands, m.groups())]
                continue
            m = RISKS.match(line)
            if m:
                risks = [a + int(b) for a, b in zip(risks, m.groups())]
            m = RECRUITS.match(line)
            if m:
                recruits = [a + int(b) for a, b in zip(recruits, m.groups())]
            m = HUNTER.match(line)
            if m:
                for i, g in enumerate([1, 2, 3, 4, 6]):
                    hunts[i] += int(m.group(g))
            m = BOUNTY.match(line)
            if m:
                g = bounties.setdefault(m.group(1), [0, 0, 0])
                for i in range(3):
                    g[i] += int(m.group(i + 2))
            m = GIANT.match(line)
            if m:
                g = giants.setdefault(m.group(1), [0, 0, 0])
                for i in range(3):
                    g[i] += int(m.group(i + 2))
            m = MISSION.match(line)
            if m:
                k = missions.setdefault((m.group(1), m.group(2)), {"n": 0, "rounds": 0, "won": 0, "done": 0, "failed": 0, "failed_won": 0})
                k["n"] += 1
                k["rounds"] += int(m.group(3))
                k["won"] += int(m.group(4))
                k["done"] += m.group(5) == "won"
                k["failed"] += m.group(5) == "lost"
                k["failed_won"] += m.group(5) == "lost" and m.group(4) == "1"
            m = MONSTER.match(line)
            if m:
                g = monsters.setdefault(m.group(1), [0, 0, 0, 0])
                for i in range(4):
                    g[i] += int(m.group(i + 2))
            m = LOST_STOP.match(line)
            if m:
                lost_stops[m.group(1)] = lost_stops.get(m.group(1), 0) + int(m.group(2))
            m = LOST_KIND.match(line)
            if m:
                lost_kinds[m.group(1)] = lost_kinds.get(m.group(1), 0) + int(m.group(2))
            m = BOND_TIER.match(line)
            if m:
                k = (m.group(1), int(m.group(2)))
                bonds[k] = bonds.get(k, 0) + int(m.group(3))
            m = FAST.match(line)
            if m:
                fast[m.group(1)] = [int(m.group(2)), int(m.group(3))]
            m = DECKED.match(line)
            if m:
                lost += int(m.group(1))
                decked += int(m.group(2))
            m = DECKED_AT.match(line)
            if m:
                decked_at[m.group(1)] = decked_at.get(m.group(1), 0) + int(m.group(2))
            m = FORMS.match(line)
            if m:
                forms[m.group(1)] = [int(m.group(2)), int(m.group(3)), int(m.group(4))]
            m = CHAMP.match(line)
            if m:
                champs.append((int(m.group(2)), int(m.group(3)), m.group(1)))
                won += int(m.group(2))
                played += int(m.group(3))
            m = ROUNDS.match(line)
            if m:
                k = m.group(1)
                n = int(m.group(2))
                r = rounds.setdefault(k, {"n": 0, "rounds": 0.0, "max": 0, "nexus": 0.0, "short": 0, "long": 0, "lost": 0})
                r["n"] += n
                r["rounds"] += float(m.group(3)) * n
                r["max"] = max(r["max"], int(m.group(4)))
                r["nexus"] += float(m.group(5)) * n
                r["short"] += int(m.group(6))
                r["long"] += int(m.group(7))
                r["lost"] += int(m.group(8))
    return {"missions": missions, "won": won, "played": played, "champs": champs, "forms": forms, "rounds": rounds, "lost": lost,
            "decked": decked, "fast": fast, "decked_at": decked_at,
            "lost_kinds": lost_kinds, "lost_stops": lost_stops, "bonds": bonds, "hunts": hunts, "recruits": recruits, "risks": risks, "giants": giants, "monsters": monsters, "bounties": bounties,
            "stands": stands, "stand_left": stand_left}


def report(adv, extra, res, dump=None):
    won, played, champs, forms, rounds = res["won"], res["played"], res["champs"], res["forms"], res["rounds"]
    lost, decked = res["lost"], res["decked"]
    print("%s %s: won %d/%d (%.1f%%) over %d champions" % (adv, " ".join(extra), won, played, 100.0 * won / max(1, played), len(champs)))
    for k, r in sorted(rounds.items()):
        n = max(1, r["n"])
        print("  %-9s %5d battles won: round %.1f (longest %d), enemy Nexus %.0f, by round 3 %.0f%%, 8+ rounds %.0f%%, your Nexus lost %.1f"
              % (k, r["n"], r["rounds"] / n, r["max"], r["nexus"] / n, 100.0 * r["short"] / n, 100.0 * r["long"] / n, r["lost"] / n))
    print("  battles lost %d, %d of them by running out of cards" % (lost, decked))
    decked_at = res.get("decked_at", {})
    if decked_at:
        print("  out of cards at: " + ", ".join("%s %d" % kv for kv in sorted(decked_at.items(), key=lambda kv: -kv[1])))
    hunts = res.get("hunts", [])
    if sum(hunts):   # "hunter" argument (src/adventure/map_hunter.gd)
        print("  the Hunter caught %d runs, %d turned on it, %d got away, %d had no hunt; %d runs lost to it" % tuple(hunts))
    stands = res.get("stands", [])
    if sum(stands):   # "laststand" argument (src/engine/last_stand.gd)
        print("  %d last stands, %d won, in %d runs" % tuple(stands))
        for i, word in enumerate(["lost", "won"]):
            print("    enemy Nexus left (percent) as the %s ones began: %s" % (word, " ".join(map(str, sorted(res["stand_left"][i]))) or "-"))
    if sum(res.get("risks", [])):   # "risk" argument (src/adventure/risk_it.gd)
        print("  risks: %d fought, %d won (%d runs)" % tuple(res["risks"]))
    recruits = res.get("recruits", [])
    if sum(recruits):   # "recruit" argument (src/adventure/recruits.gd)
        print("  %d elites recruited in %d runs, played in %d of %d battles" % tuple(recruits))
    bounties = res.get("bounties", {})
    if bounties:   # base:mode_hunt (src/progression/bounties.gd)
        met = sum(g[0] for g in bounties.values())
        print("  bounty hunts %d, slain %.1f%%, lair reached %.1f%%: " % (met, 100.0 * sum(g[1] for g in bounties.values()) / met, 100.0 * sum(g[2] for g in bounties.values()) / met)
              + ", ".join("%s %d/%d (lair %d)" % (k, g[1], g[0], g[2]) for k, g in sorted(bounties.items(), key=lambda kv: kv[1][1] / kv[1][0])))
    monsters = res.get("monsters", {})
    if monsters:   # "monsters" argument (src/adventure/monsters.gd)
        t = [sum(g[i] for g in monsters.values()) for i in range(4)]
        print("  wild monsters met %d (%.1f a run), battles won %.1f%%, slain by you %.1f%%, by the enemy %.1f%%: " % (t[0], t[0] / max(1, played), 100.0 * t[1] / t[0], 100.0 * t[2] / t[0], 100.0 * t[3] / t[0])
              + ", ".join("%s %d/%d (%d-%d)" % (k, g[1], g[0], g[2], g[3]) for k, g in sorted(monsters.items(), key=lambda kv: kv[1][1] / kv[1][0])))
    giants = res.get("giants", {})
    if giants:   # "giants" argument (src/adventure/giants.gd)
        met = sum(g[0] for g in giants.values())
        print("  giants met %d, beaten %.1f%%, %.1f of 3 parts broken: " % (met, 100.0 * sum(g[1] for g in giants.values()) / met, sum(g[2] for g in giants.values()) / met)
              + ", ".join("%s %d/%d" % (k, g[1], g[0]) for k, g in sorted(giants.items(), key=lambda kv: kv[1][1] / kv[1][0])))
    for (kind, stop), k in sorted(res.get("missions", {}).items()):   # "missions" argument (src/adventure/missions.gd)
        n = k["n"]
        print("  %-7s %-9s %4d battles, %.0f%% won, round %.1f%s" % ("none" if kind == "-" else kind, stop, n, 100.0 * k["won"] / n, k["rounds"] / n,
              "" if kind == "-" else ": mission done %.0f%%, enemy Nexus broken first %.0f%%, mission failed %.0f%% (%d of %d still won)"
              % (100.0 * k["done"] / n, 100.0 * (k["won"] - k["done"] - k["failed_won"]) / n, 100.0 * k["failed"] / n, k["failed_won"], k["failed"])))
    lost_kinds = res.get("lost_kinds", {})
    if lost_kinds:
        print("  battles lost by stop type: " + ", ".join("%s %d" % kv for kv in sorted(lost_kinds.items(), key=lambda kv: -kv[1])))
    lost_stops = sorted(res.get("lost_stops", {}).items(), key=lambda kv: -kv[1])[:10]
    if lost_stops:
        print("  most battles lost at: " + ", ".join("%s %d" % kv for kv in lost_stops))
    bonds = res.get("bonds", {})
    if bonds:
        # runs that ended with each Deck Bond at each tier ("bonds" argument)
        print("  Deck Bonds at run end (runs): " + ", ".join("%s %s %d" % (b.split(":")[-1].replace("bond_", ""), "I" * t, n)
                                                         for (b, t), n in sorted(bonds.items(), key=lambda kv: -kv[1])))
    champs.sort()
    if dump:
        with open(dump, "w", encoding="utf-8") as f:
            # [wins, runs] plus, with the "forms" argument, [battles with a first level-up, battles, with a second]
            json.dump({c[2]: [c[0], c[1]] + forms.get(c[2], []) for c in champs}, f, indent=1, sort_keys=True)
    fast = sorted(res.get("fast", {}).items(), key=lambda kv: -kv[1][0])[:12]
    if fast:
        print("  won by round 3 (enemy Nexus still up): " + ", ".join("%s %d (%d)" % (c.split(":")[1], v[0], v[1]) for c, v in fast))
    weakest = [c for c in champs if c[0] < c[1]][:8]
    if weakest:
        print("  most losses: " + ", ".join("%s %d/%d" % (c[2].split(":")[1], c[0], c[1]) for c in weakest))


if __name__ == "__main__":
    main()
