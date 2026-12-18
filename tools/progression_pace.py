#!/usr/bin/env python3
"""Long-term progression pacing: how many adventures it takes to reach each goal, and where nothing new happens.

A model, not the game: it reads the real content (level track, constellation prices, adventure XP and unlocks, the
economy's run rewards, first wins, Journey legs, Ascent first clears, the Weekly Cache) and plays a fresh profile
through N adventures with a simple player:

- road: the hardest unlocked normal adventure the champion's stars allow (PoC-style: 0-1 stars a 1-2 star road,
  then one road step per star), Nightmares once the champion has 6 stars and level 30 (every other run);
- win chance per run from the whole-roster sweeps of 12 Dec (normal ~0.94, Nightmare ~0.72, -1.2% per Ascent level);
- battles won per run = the average battle stops on a walk through that adventure's map (a lost run wins half);
- stars and bonus stars are bought as soon as they are affordable; the Ascent is climbed when the road counts.

Every run is tagged with the new things it brought ("level reward", "star", "bonus star", "adventure",
"champion", "journey", "ascent", "prestige", "level milestone"). The report lists the runs to each goal and the
dry spells: runs in a row with nothing new. Engagement target (tools/engagement_targets.json "progression"):
no dry spell longer than `max_dry` runs on the first champion's road to level 50.

  python tools/progression_pace.py [runs=120] [players=200] [focus=1|3] [per_week=12] [old] [verbose] [json]

`old` plays the track as it was before engagement round 10 (no currency-only levels, no Mastery ranks);
`no_ladder` opens every pack champion at 2 wins, as before the unlock ladder of round 12.
"""
import glob
import json
import os
import random
import statistics
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BATTLE_TYPES = ("battle", "elite", "boss", "miniboss", "encounter")
WIN_NORMAL = 0.94
WIN_NIGHTMARE = 0.72
ASCENT_STEP = 0.012
ROADS = [[5, 3], [10, 5], [15, 7], [999, 0]]   # src/adventure/ascent.gd ROADS (level up to, min difficulty)
PRESTIGE_STEP = 0.03   # prestige adventures are harder: a little less won per tier (a guess)
PRESTIGE = {"cost_mult": [1.0, 1.5, 2.0, 3.0, 4.0], "reward_mult": [1.0, 1.5, 2.0, 2.5, 3.0],
            "nightmare_nova": [0, 1, 1, 1, 1]}   # src/progression/prestige.gd DEFAULT_RULES
MASTERY_XP = 2000   # src/progression/progression_rewards.gd MASTERY
MASTERY_PAY = {"gemstones": 40, "stardust": 40, "wild_fragments": 4}
MEANINGFUL = ("mastery", "level reward", "star", "bonus star", "adventure", "champion", "journey", "ascent", "prestige",
              "level milestone")


def load(kind, pack="base"):
    out = []
    files = [os.path.join(ROOT, "content", pack, kind + ".json")]
    files += sorted(glob.glob(os.path.join(ROOT, "content", pack, kind, "*.json")))
    for f in files:
        if not os.path.exists(f):
            continue
        try:
            out += json.load(open(f, encoding="utf-8")).get(kind, [])
        except (ValueError, OSError):
            pass
    return out


class Content:
    def __init__(self, old=False, ladder=True):
        self.old = old   # the track before round 10: no currency-only levels, no Mastery
        self.track = {p["id"]: p for p in load("progression")}["base:default_levels"]
        self.steps = [int(x) for x in self.track["xp_to_next"]]
        self.rewards = {}
        for r in self.track.get("rewards", []):
            if old and set(r.get("reward", {})) == {"currencies"}:
                continue
            self.rewards.setdefault(int(r["level"]), []).append(r.get("reward", {}))
        self.advs = {a["id"]: a for a in load("adventures") if a.get("nodes")}
        self.eco = load("economy")[0]
        self.champs = load("champions")
        # Bundled pack champions open by wins too: all at 2 wins before round 12, one region or set a win on the
        # unlock ladder (assets/unlocks/unlock_ladder.json, Progression.unlock_wins).
        lad = json.load(open(os.path.join(ROOT, "assets", "unlocks", "unlock_ladder.json")))["ladder"] if ladder else {}
        for pack_dir in sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*"))):
            for ch in load("champions", os.path.join("packs", os.path.basename(pack_dir))):
                self.champs.append(ch)
        for ch in self.champs:
            req = ch.get("unlock") or {}
            wins = int(req.get("adventures_won", 0))
            if list(req) == ["adventures_won"] and ":" in ch["id"]:
                pack = ch["id"].split(":")[0]
                step = lad.get("%s|%s" % (pack, ch.get("region", "")), lad.get(pack + "|*", -1))
                if step >= 0:
                    wins = max(wins, step)
            ch["_wins"] = wins
        consts = load("constellations")
        self.const = next(c for c in consts if c.get("champion") == "base:champ_veyra")
        self.journey = next(j for j in load("journeys") if j.get("default"))
        self.ascent = sorted((c for c in load("curses") if int(c.get("ascent", 0)) > 0), key=lambda c: c["ascent"])
        rng = random.Random(1)
        self.battles = {a: self._walk(self.advs[a], rng) for a in self.advs}

    @staticmethod
    def _walk(adv, rng):
        nodes = {n["id"]: n for n in adv["nodes"]}
        start = adv["nodes"][0]["id"]
        total = 0
        for _ in range(200):
            cur, steps = start, 0
            while cur and steps < 300:
                n = nodes[cur]
                steps += 1
                total += 1 if n.get("type") in BATTLE_TYPES else 0
                nxt = [x for x in n.get("next", []) if x in nodes and not nodes[x].get("hidden")]
                cur = rng.choice(nxt) if nxt else None
        return total / 200.0

    def level_for(self, xp):
        lvl, need = 1, 0
        for s in self.steps:
            need += s
            if xp < need:
                break
            lvl += 1
        return min(lvl, int(self.track.get("max_level", 50)))


class Player:
    def __init__(self, c, rng, focus=1, per_week=12):
        self.c, self.rng, self.focus, self.per_week = c, rng, focus, per_week
        self.cur = {}            # currencies (fragments are per champion: "fragments:<id>")
        self.won = 0
        self.completed = {}
        self.xp = {}
        self.stars = {}          # champ -> set of node ids
        self.legs = {}
        self.ascent = 0
        self.ascent_cleared = 0
        self.week_points = 0
        self.week_tier = 0
        self.runs = 0
        self.prestige = {}
        self.prestige_ok = True
        self.mastery = {}
        self.mastery_xp = {}
        free = [ch["id"] for ch in c.champs if not ch.get("unlock")]
        self.roster = free[:focus]

    # ---- helpers ----
    def add(self, key, n):
        self.cur[key] = self.cur.get(key, 0) + int(n)

    def gain(self, champ, name, n):
        if name == "fragments":
            self.add("fragments:" + champ if self.needs_fragments(champ) else "wild_fragments", n)
        else:
            self.add(name, n)

    def needs_fragments(self, champ):
        return any("fragments" in n.get("cost", {}) and n["id"] not in self.stars.get(champ, set())
                   for n in self.c.const["nodes"])

    def star_count(self, champ):
        return sum(1 for n in self.c.const["nodes"] if n.get("kind") == "star" and n["id"] in self.stars.get(champ, set()))

    def level(self, champ):
        return self.c.level_for(self.xp.get(champ, 0))

    def unlocked_advs(self):
        out = []
        for aid, a in self.c.advs.items():
            req = a.get("unlock") or {}
            if self.won < int(req.get("adventures_won", 0)):
                continue
            if any(self.completed.get(x, 0) <= 0 for x in req.get("completed", [])):
                continue
            out.append(aid)
        return out

    def unlocked_champs(self):
        return [ch["id"] for ch in self.c.champs if not (ch.get("unlock") or {}).get("champion_level") and self.won >= ch["_wins"]]

    # ---- road choice ----
    def pick_road(self, champ):
        stars = 6 if self.prestige.get(champ, 0) > 0 else self.star_count(champ)
        cap = max(2, stars + 1)
        advs = self.unlocked_advs()
        normal = [a for a in advs if not self.c.advs[a].get("nightmare") and int(self.c.advs[a]["difficulty"]) <= cap]
        nightmares = [a for a in advs if self.c.advs[a].get("nightmare")]
        if stars >= 6 and self.level(champ) >= 30 and nightmares and self.runs % 2 == 0:
            return min(nightmares, key=lambda a: self.c.advs[a]["difficulty"]), True
        best = max(int(self.c.advs[a]["difficulty"]) for a in normal)
        # prefer a road not finished yet (first win pays), else any of the hardest ones
        top = [a for a in normal if int(self.c.advs[a]["difficulty"]) == best]
        fresh = [a for a in top if self.completed.get(a, 0) == 0]
        return self.rng.choice(sorted(fresh or top)), False

    # ---- one adventure ----
    def play(self):
        self.runs += 1
        champ = self.roster[(self.runs - 1) % len(self.roster)]
        new = []
        adv_id, nm = self.pick_road(champ)
        adv = self.c.advs[adv_id]
        diff = int(adv["difficulty"])
        climb = self.ascent if self._ascent_counts(diff, nm, self.ascent) else 0
        tier = self.prestige.get(champ, 0)
        p = (WIN_NIGHTMARE if nm else WIN_NORMAL) - ASCENT_STEP * climb - PRESTIGE_STEP * tier
        won = self.rng.random() < p
        battles = self.c.battles[adv_id]
        wins = int(round(battles if won else battles * self.rng.uniform(0.3, 0.7)))
        before = {"advs": set(self.unlocked_advs()), "champs": set(self.unlocked_champs()), "lvl": self.level(champ)}
        xp = int(adv.get("xp", {}).get("per_win", 0)) * wins + (int(adv.get("xp", {}).get("completion", 0)) if won else 0)
        eco = self.c.eco
        table = eco.get("adventure_rewards", {}).get(adv_id, eco.get("default_rewards", {}))
        gains = dict(table.get("win" if won else "loss", {}))
        for name, per in eco.get("per_battle_win", {}).items():
            gains[name] = gains.get(name, 0) + per * wins
        gains.pop("relics", None)
        first = won and self.completed.get(adv_id, 0) == 0
        if won:
            self.won += 1
            self.completed[adv_id] = self.completed.get(adv_id, 0) + 1
        if first:
            fw = eco.get("first_win", {})
            for k, v in fw.get("rewards", {}).items():
                gains[k] = gains.get(k, 0) + v
            for k, v in fw.get("per_difficulty", {}).items():
                gains[k] = gains.get(k, 0) + v * diff
            for k, v in eco.get("reward_slots", {}).get("rewards", {}).items():
                gains[k] = gains.get(k, 0) + v
        mult = PRESTIGE["reward_mult"][tier]
        if won and nm and tier > 0:
            gains["nova_crystals"] = gains.get("nova_crystals", 0) + PRESTIGE["nightmare_nova"][tier]
        for k, v in gains.items():
            self.gain(champ, k, int(round(v * mult)))
        # level rewards
        self.xp[champ] = self.xp.get(champ, 0) + xp
        after = self.level(champ)
        for lvl in range(before["lvl"] + 1, after + 1):
            for rw in self.c.rewards.get(lvl, []):
                new.append(("level reward", lvl))
                for k, v in rw.get("currencies", {}).items():   # currency level rewards (round 10)
                    self.gain(champ, k, v)
            if lvl % 10 == 0:
                new.append(("level milestone", lvl))
        # Mastery ranks past the last level (Progression.MASTERY: every 2000 XP, nova every 5th)
        cap = sum(self.c.steps[:int(self.c.track.get("max_level", 50)) - 1])
        over = max(0, self.xp[champ] - max(cap, self.xp[champ] - xp))
        if over > 0 and not self.c.old:
            pool = self.mastery_xp.get(champ, 0) + over
            while pool >= MASTERY_XP:
                pool -= MASTERY_XP
                self.mastery[champ] = self.mastery.get(champ, 0) + 1
                new.append(("mastery", self.mastery[champ]))
                for k, v in MASTERY_PAY.items():
                    self.gain(champ, k, v)
                if self.mastery[champ] % 5 == 0:
                    self.add("nova_crystals", 1)
            self.mastery_xp[champ] = pool
        # Journey legs (default template: stars needed, difficulty range)
        if won:
            legs = self.c.journey["legs"]
            done = self.legs.setdefault(champ, set())
            for i, leg in enumerate(legs):
                if i in done or (i > 0 and i - 1 not in done):
                    continue
                if self.star_count(champ) >= int(leg.get("stars", 0)) and int(leg.get("min_difficulty", 1)) <= diff <= int(leg.get("max_difficulty", 99)):
                    done.add(i)
                    new.append(("journey", i + 1))
                    for k, v in leg.get("reward", {}).items():
                        if isinstance(v, (int, float)):
                            self.gain(champ, k, v)
                break
        # Ascent: a counted win at the top level opens the next; first clear pays
        if won and self._ascent_counts(diff, nm, self.ascent) and self.ascent < len(self.c.ascent):
            if climb > self.ascent_cleared:
                self.ascent_cleared = climb
                for k, v in self.c.ascent[climb - 1].get("first_clear", {}).items():
                    self.add(k, v)
            self.ascent += 1
            new.append(("ascent", self.ascent))
        # Weekly Cache
        vault = eco.get("vault", {})
        if self.runs % self.per_week == 1:
            self.week_points, self.week_tier = 0, 0
        pts = vault.get("points", {})
        self.week_points += wins * pts.get("battles_won", 0) + (pts.get("adventures_won", 0) if won else 0)
        self.week_points += (pts.get("nightmares_won", 0) if won and nm else 0) + 2 * pts.get("elites_won", 0) * (wins / max(1, battles))
        self.week_points += pts.get("bosses_won", 0) * (2 if won else 0)
        tiers = vault.get("tiers", [])
        while self.week_tier < len(tiers) and self.week_points >= tiers[self.week_tier]["points"]:
            for k, v in tiers[self.week_tier].get("rewards", {}).items():
                self.add(k, v)
            self.week_tier += 1
            new.append(("cache tier", self.week_tier))
        # spend: stars, then bonus stars
        new += self.buy(champ)
        for a in set(self.unlocked_advs()) - before["advs"]:
            new.append(("adventure", a))
        for ch in set(self.unlocked_champs()) - before["champs"]:
            new.append(("champion", ch))
        return {"run": self.runs, "champ": champ, "adv": adv_id, "won": won, "level": after, "stars": self.star_count(champ),
                "new": new}

    def _ascent_counts(self, diff, nm, level):
        if nm:
            return True
        for row in ROADS:
            if level + 1 <= row[0]:
                return row[1] > 0 and diff >= row[1]
        return False

    def buy(self, champ):
        got = []
        owned = self.stars.setdefault(champ, set())
        changed = True
        while changed:
            changed = False
            for n in self.c.const["nodes"]:
                if n["id"] in owned or any(r not in owned for r in n.get("requires", [])):
                    continue
                m = PRESTIGE["cost_mult"][self.prestige.get(champ, 0)]
                cost = {k: int(-(-v * m // 1)) for k, v in n.get("cost", {}).items()}
                if all(self._have(champ, k) >= v for k, v in cost.items()):
                    for k, v in cost.items():
                        self._pay(champ, k, v)
                    owned.add(n["id"])
                    got.append(("star" if n.get("kind") == "star" else "bonus star", n["id"]))
                    changed = True
        if self.prestige_ok and all(n["id"] in owned for n in self.c.const["nodes"] if n.get("kind") in ("star", "bonus")) \
                and self.prestige.get(champ, 0) < 4:
            self.prestige[champ] = self.prestige.get(champ, 0) + 1
            self.stars[champ] = set()
            got.append(("prestige", self.prestige[champ]))
            got += self.buy(champ)
        return got

    def _have(self, champ, k):
        if k == "fragments":
            return self.cur.get("fragments:" + champ, 0) + self.cur.get("wild_fragments", 0)
        return self.cur.get(k, 0)

    def _pay(self, champ, k, v):
        if k == "fragments":
            own = min(v, self.cur.get("fragments:" + champ, 0))
            self.add("fragments:" + champ, -own)
            self.add("wild_fragments", -(v - own))
        else:
            self.add(k, -v)


def simulate(runs=120, players=200, focus=1, per_week=12, seed=7, old=False, ladder=True):
    c = Content(old, ladder)
    out = []
    for i in range(players):
        p = Player(c, random.Random(seed * 1000 + i), focus, per_week)
        out.append([p.play() for _ in range(runs)])
    return c, out


def report(c, games, focus):
    goals = {}
    dry = []
    dry_where = {}
    for log in games:
        seen = {}
        last, longest, where = 0, 0, None
        for r in log:
            for kind, what in r["new"]:
                key = (kind, what if kind in ("star", "level milestone", "journey", "ascent", "prestige") else None)
                seen.setdefault(key, r["run"])
            if any(k in MEANINGFUL for k, _ in r["new"]):
                if r["run"] - last - 1 > longest:
                    longest, where = r["run"] - last - 1, (log[last]["level"] if last else 1, r["level"])
                last = r["run"]
        dry.append(longest)
        if where:
            dry_where[where] = dry_where.get(where, 0) + 1
        for key, run in seen.items():
            goals.setdefault(key, []).append(run)
    n = len(games)
    lines = []
    lines.append("Runs to each goal (median over %d players, %d champion(s) in turn; share that got there):" % (n, focus))
    order = [("star", "s%d" % i) for i in range(1, 7)] + [("level milestone", l) for l in (10, 20, 30, 40, 50)]
    order += [("journey", i) for i in range(1, 5)] + [("ascent", a) for a in (1, 5, 10, 15, 20)]
    order += [("prestige", t) for t in range(1, 5)]
    for key in order:
        runs = goals.get(key, [])
        if runs:
            lines.append("  %-22s run %5.1f   (%3d%%)" % ("%s %s" % key, statistics.median(runs), 100 * len(runs) // n))
        else:
            lines.append("  %-22s never" % ("%s %s" % key))
    bonus = [g for k, g in goals.items() if k[0] == "bonus star"]
    # dry spells
    lines.append("Longest dry spell (runs in a row with nothing new): median %.1f, worst %d" % (statistics.median(dry), max(dry)))
    for w, cnt in sorted(dry_where.items(), key=lambda kv: -kv[1])[:5]:
        lines.append("  between levels %d and %d: %d players" % (w[0], w[1], cnt))
    # level reward gaps on the track
    lvls = sorted(c.rewards)
    gaps = []
    for lv in range(2, int(c.track.get("max_level", 50)) + 1):
        if lv not in c.rewards:
            gaps.append(lv)
    lines.append("Levels with no reward: %d of %d (%s)" % (len(gaps), int(c.track.get("max_level", 50)) - 1, ", ".join(map(str, gaps))))
    return lines, {"dry_median": statistics.median(dry), "dry_worst": max(dry),
                   "goals": {"%s %s" % k: statistics.median(v) for k, v in goals.items() if k[1] is not None}}


def main(argv):
    args = {a.split("=", 1)[0]: (a.split("=", 1)[1] if "=" in a else True) for a in argv}
    runs = int(args.get("runs", 120))
    players = int(args.get("players", 200))
    focus = int(args.get("focus", 1))
    c, games = simulate(runs, players, focus, int(args.get("per_week", 12)), old="old" in args, ladder="no_ladder" not in args)
    lines, data = report(c, games, focus)
    if "verbose" in args:
        for r in games[0]:
            print("run %3d %-30s %s L%-2d %d* %s" % (r["run"], r["adv"].split(":")[-1], "W" if r["won"] else "L", r["level"], r["stars"],
                                                    ", ".join("%s %s" % (k, str(w).split(":")[-1]) for k, w in r["new"] if k in MEANINGFUL)))
    print("\n".join(lines))
    if "json" in args:
        print(json.dumps(data))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
