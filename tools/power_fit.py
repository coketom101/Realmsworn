#!/usr/bin/env python3
"""Which universal adventure powers fit each champion's own plan (Thomas, 2026-12-07: "put them in categories
designed around each champion ... but still have a random chance of rubbish ones").

A power fits a champion's plan when kit_audit.Plan.fit calls it "tied": it names the champion's tokens, deck cards,
counters, subtypes, special keywords, triggers, ops or conditions. Bucket-only fits are left out: those come from
the power's own "synergies" in AdventureRun (the second offer slot).

Writes assets/power_fit.json {"schema_version": 1, "plan": {champion id: [power ids]}}; AdventureRun reads it for
the first offer slot (setting power_offers). Champions missing from it (studio champions) fall back to buckets.
Re-run after content batches that add powers or champions; `--check` fails when the file is out of date.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_audit as K  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "power_fit.json")


def offered_powers(db):
    """Universal powers any champion can be offered (champion powers are offered in their own runs anyway)."""
    return sorted(p["id"] for p in db.powers.values()
                  if p.get("universal") and not p.get("champion") and not p.get("champions"))


# A hook that more than this share of the offered powers carry (ally_summoned, round_start...) says nothing about a
# plan: matching on it alone would call a third of all powers a fit.
COMMON_SHARE = 0.08


def plan_fit(pl, h, common):
    """kit_audit.Plan.fit's "tied" test without the hooks most powers share."""
    if h.cards & (pl.tokens | pl.kit_cards):
        return True
    if (h.counters & pl.hooks.counters) - common["counters"]:
        return True
    if (h.subtypes & pl.hooks.subtypes) - common["subtypes"]:
        return True
    kws = (h.keywords & pl.special_keywords) | (h.keywords & pl.hooks.keywords & K.GENERIC_KEYWORDS)
    if kws - common["keywords"]:
        return True
    if ((h.triggers - K.GENERIC_TRIGGERS) & pl.hooks.triggers) - common["triggers"]:
        return True
    if ((h.ops - K.GENERIC_OPS) & pl.hooks.ops) - common["ops"]:
        return True
    if ((h.conds - K.GENERIC_CONDS) & pl.hooks.conds) - common["conds"]:
        return True
    return False


def build():
    db = K.Db()
    ids = offered_powers(db)
    hooks = {i: K.hooks_of(db, db.powers[i]) for i in ids}
    common = {}
    for kind in ("counters", "subtypes", "keywords", "triggers", "ops", "conds"):
        counts = {}
        for h in hooks.values():
            for x in getattr(h, kind):
                counts[x] = counts.get(x, 0) + 1
        common[kind] = {x for x, n in counts.items() if n > COMMON_SHARE * len(ids)}
    plan = {}
    for cid in sorted(db.champions):
        pl = K.Plan(db, db.champions[cid])
        plan[cid] = [i for i in ids if plan_fit(pl, hooks[i], common)]
    return {"schema_version": 1, "plan": plan, "common": {k: sorted(v) for k, v in common.items()}}


def text(data):
    # one champion per line keeps diffs readable
    lines = ['{"schema_version": 1, "plan": {']
    keys = list(data["plan"])
    for n, k in enumerate(keys):
        lines.append("  %s: %s%s" % (json.dumps(k), json.dumps(data["plan"][k]), "," if n < len(keys) - 1 else ""))
    lines.append("}}")
    print("common hooks left out: %s" % data.get("common"), file=sys.stderr) if "--verbose" in sys.argv else None
    return "\n".join(lines) + "\n"


def main(argv):
    data = build()
    new = text(data)
    if "--check" in argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != new:
            print("assets/power_fit.json is out of date: run python tools/power_fit.py")
            return 1
        return 0
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(new)
    sizes = sorted(len(v) for v in data["plan"].values())
    print("%d champions; plan powers per champion: min %d, median %d, max %d; %d with none"
          % (len(sizes), sizes[0], sizes[len(sizes) // 2], sizes[-1], sizes.count(0)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
