"""Kit review: one row per champion to decide keep / deck change / playstyle rework (2026-12-11, Thomas:
"revisit everyone's kit and evaluate if it needs a rework of their playstyle or changes to their starting deck").

python tools/kit_review.py [sims=<balance_sweep dump.json>,...] [csv=<out.csv>] [--twins] [only=<id part>]

Per champion it measures, from content only (tools/kit_audit.py's plan):
  identity   what the kit is built on beyond generic play: its own keywords, counters, subtypes, tokens and the
             non-generic ops/triggers/conditions of its forms and champion spell
  twin       the champion whose identity overlaps most (Jaccard), so near-identical playstyles show up
  deck       share of the starting deck that fits the plan, how many cards it shares with its closest other
             starting deck, its curve (average cost, cards costing 1-2) and the unit share
  loose      kit pieces (stars, Marks) that only fit through a synergy bucket (kit_audit warnings)
With sims= (balance_sweep.py dump files with "forms") it adds win rate and first/second level-up rates.

The verdict column is a first sort, not a ruling: REWORK when the identity is thin or a near twin of another
champion (and the champion is not clearly the older owner of the idea), DECK when the deck fits poorly, shares
most of its cards with another champion's deck or has no early plays, LEVEL when the champion rarely levels,
WEAK/STRONG from sims, else keep.
"""
import csv
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_audit as KA  # noqa: E402

TWIN_LINE = 0.5       # identity Jaccard from which two champions read as the same playstyle
THIN_LINE = 2         # identity items at or below this = a thin, generic kit
DECK_SHARE_LINE = 0.5  # share of a deck's cards (with copies) found in another champion's deck
EARLY_MIN = 4         # cards costing 1-2 in a 20-card deck


def identity(db, champ, plan):
    h = KA.Hooks()
    for cid in plan.forms + plan.spells:
        h.add(KA.hooks_of(db, db.cards[cid], follow_tokens=False))
    out = set()
    out |= {"kw:" + k.split(":")[-1] for k in plan.special_keywords}
    out |= {"counter:" + c for c in plan.hooks.counters}
    home = {(champ.get("region") or "").lower()}
    out |= {"sub:" + s for s in plan.hooks.subtypes if s not in home}
    out |= {"token:" + t.split(":")[-1] for t in plan.tokens}
    out |= {"op:" + o for o in h.ops - KA.GENERIC_OPS}
    out |= {"trig:" + t for t in h.triggers - KA.GENERIC_TRIGGERS}
    out |= {"cond:" + c for c in h.conds - KA.GENERIC_CONDS}
    return out


TARGET_CLASS = {
    "self": "self", "all_allies": "allies", "other_allies": "allies", "attacking_allies": "allies",
    "ally_champions": "champions", "all_equipped_allies": "allies", "all_ally_landmarks": "landmarks",
    "strongest_ally": "ally", "weakest_ally": "ally", "weakest_other_ally": "ally", "strongest_other_ally": "ally",
    "weakest_ally_follower": "ally", "weakest_other_follower": "ally", "random_ally": "ally", "centre_ally": "ally", "leftmost_ally": "ally",
    "rightmost_ally": "ally", "neighbours": "allies", "chosen_neighbours": "allies",
    "all_enemies": "enemies", "frostbitten_enemies": "enemies", "stunned_enemies": "enemies",
    "strongest_enemy": "enemy", "weakest_enemy": "enemy", "random_enemy": "enemy", "weakest_enemy_follower": "enemy",
    "strongest_enemy_follower": "enemy", "random_enemy_follower": "enemy",
    "enemy_nexus": "enemy_nexus", "own_nexus": "own_nexus", "all_units": "units",
}
QUIET_OPS = {"sequence", "choose_random", "repeat", ">=", "<=", "==", "<", ">", "add_counter"}


def profile(db, plan):
    """A weighted bag of what the champion's cards do: 'trigger>op>target' plus 'op>target' and win-condition
    marks, from its forms and champion spell (weight 1), the keywords they carry or grant (1) and the cards they
    make (0.5). Two champions with a high cosine between profiles play alike, whatever their words are called."""
    bag = {}

    def add(k, w):
        bag[k] = bag.get(k, 0.0) + w

    def effects(trig, effs, w):
        for e in effs or []:
            if not isinstance(e, dict):
                continue
            op = e.get("op")
            if not isinstance(op, str):
                continue
            for k in ("effects", "then", "options", "else"):
                if isinstance(e.get(k), list):
                    effects(trig, e[k], w)
            if op in QUIET_OPS:
                if op == "add_counter":
                    add("counts>" + trig, w * 0.5)
                continue
            tc = TARGET_CLASS.get(str(e.get("target")), "unit" if e.get("target") else "-")
            if op == "buff" and (KA._negative(e.get("power")) or KA._negative(e.get("health"))):
                op = "debuff"
            add(op + ">" + tc, w)
            add(trig + ">" + op, w)
            if op in ("damage", "drain") and tc == "enemy_nexus":
                add("WIN:burn", w * 2)
            if op == "win_game":
                add("WIN:alt", w * 3)
            if op in ("mill",):
                add("WIN:mill", w * 2)
            if e.get("with_subtype") or e.get("subtype"):
                add("TRIBE", w)

    def card(c, w, seen):
        if c["id"] in seen:
            return
        seen.add(c["id"])
        for a in c.get("abilities", []) or []:
            if isinstance(a, dict):
                t = a.get("trigger") or "-"
                for cond in a.get("conditions", []) or []:
                    if isinstance(cond, dict) and (cond.get("with_subtype") or cond.get("subtype")):
                        add("TRIBE", w)
                effects(t, a.get("effects"), w)
        if c.get("effects"):
            effects("cast", c["effects"], w)
        for k in c.get("keywords", []) or []:
            add("kw:" + k.split(":")[-1], w * 0.5)
            kd = db.keywords.get(k)
            if kd and kd.get("abilities") and k not in seen:
                seen.add(k)
                card({"id": k, "abilities": kd["abilities"]}, w, seen)

    seen = set()
    for cid in plan.forms + plan.spells:
        card(db.cards[cid], 1.0, seen)
    for t in plan.tokens:
        if t in db.cards:
            card(db.cards[t], 0.5, seen)
    if plan.champ.get("playstyle"):
        add("style:" + plan.champ["playstyle"], 1.0)
    return bag


def cosine(a, b):
    num = sum(v * b.get(k, 0.0) for k, v in a.items())
    da = sum(v * v for v in a.values()) ** 0.5
    db_ = sum(v * v for v in b.values()) ** 0.5
    return num / (da * db_) if da and db_ else 0.0


def win_con(bag):
    """Main way the kit wins: alt (a win_game), burn (direct Nexus damage), mill, else board."""
    for k in ("WIN:alt", "WIN:mill"):
        if bag.get(k):
            return k[4:]
    return "burn" if bag.get("WIN:burn", 0) >= 4 else "board"


def core(ident):
    """The part of an identity that names mechanics (keywords, counters, ops, triggers, conditions), without
    the champion's own token ids and subtypes, which are always unique by name."""
    return {x for x in ident if not x.startswith(("token:", "sub:", "counter:"))}


def deck_of(db, champ, plan):
    out = {}
    for cid, n in KA.deck_cards(db, champ).items():
        if cid in plan.own_cards:
            continue
        c = db.cards.get(cid)
        if not c or c.get("champion"):
            continue
        out[cid] = out.get(cid, 0) + n
    return out


def shared(a, b):
    total = sum(a.values())
    if not total:
        return 0.0
    return sum(min(n, b.get(c, 0)) for c, n in a.items()) / total


def load_sims(paths):
    out = {}
    for path in paths:
        tag = os.path.splitext(os.path.basename(path))[0]
        with open(path) as f:
            data = json.load(f)
        champs = data.get("champions", data)
        forms = data.get("forms", {})
        for cid, v in champs.items():
            row = out.setdefault(cid, {})
            if isinstance(v, dict):
                won, runs = v.get("won", 0), v.get("runs", v.get("played", 0))
            else:
                won, runs = v[0], v[1]
            row[tag + "_win"] = round(won / runs, 2) if runs else None
        for card, v in forms.items():
            out.setdefault("card:" + card, {})[tag] = v
    return out


def review(db, sims=None):
    rows = []
    plans, idents, decks, bags = {}, {}, {}, {}
    for cid, champ in sorted(db.champions.items()):
        plan = KA.Plan(db, champ)
        plans[cid] = plan
        idents[cid] = identity(db, champ, plan)
        decks[cid] = deck_of(db, champ, plan)
        bags[cid] = profile(db, plan)
    for cid, champ in sorted(db.champions.items()):
        plan = plans[cid]
        ident = idents[cid]
        mine = core(ident)
        twin, twin_j = "", 0.0
        for oid, other in idents.items():
            if oid == cid:
                continue
            theirs = core(other)
            u = mine | theirs
            j = len(mine & theirs) / len(u) if u else 0.0
            if j > twin_j:
                twin, twin_j = oid, j
        like, like_c = "", 0.0
        for oid, other in bags.items():
            if oid != cid:
                cs = cosine(bags[cid], other)
                if cs > like_c:
                    like, like_c = oid, cs
        deck = decks[cid]
        best_deck, best_share = "", 0.0
        for oid, other in decks.items():
            if oid == cid:
                continue
            s = shared(deck, other)
            if s > best_share:
                best_deck, best_share = oid, s
        a = KA.audit(db, champ)
        fit = next((r[2] for r in a["rows"] if r[0] == "deck"), "")
        n = sum(deck.values()) or 1
        costs = []
        units = 0
        for c, k in deck.items():
            card = db.cards[c]
            costs += [card.get("cost", 0)] * k
            if card.get("type") == "unit":
                units += k
        early = sum(1 for x in costs if x <= 2)
        row = {
            "id": cid, "name": champ.get("name", ""), "pack": cid.split(":")[0], "region": champ.get("region", ""),
            "playstyle": champ.get("playstyle", ""),
            "buckets": ",".join(b.split(":")[-1] for b in champ.get("synergies", [])),
            "identity": len(ident), "core": len(mine),
            "twin": twin.split(":")[-1], "twin_j": round(twin_j, 2),
            "like": like.split(":")[-1], "like_cos": round(like_c, 2), "win_con": win_con(bags[cid]),
            "tribe": round(bags[cid].get("TRIBE", 0), 1),
            "deck_fit": fit, "deck_cards": sum(deck.values()),
            "deck_twin": best_deck.split(":")[-1], "deck_shared": round(best_share, 2),
            "avg_cost": round(sum(costs) / n, 1), "early": early, "unit_share": round(units / n, 2),
            "loose": len(a["warnings"]),
            "ident_list": " ".join(sorted(ident)),
        }
        if sims:
            s = sims.get(cid, {})
            for k, v in s.items():
                row[k] = v
            for tag in sorted({t for v in sims.values() for t in v if not t.endswith("_win")}):
                pass
            card = champ.get("card")
            f = sims.get("card:" + card, {})
            for tag, v in f.items():
                first, played, second = v if isinstance(v, list) else (v.get("first"), v.get("played"), v.get("second"))
                if played:
                    row[tag + "_lv1"] = round(first / played, 2)
                    row[tag + "_lv2"] = round(second / played, 2)
        row["verdict"] = verdict(row)
        rows.append(row)
    return rows


def verdict(row):
    out = []
    if row["core"] <= THIN_LINE:
        out.append("THIN")
    if row["twin_j"] >= TWIN_LINE:
        out.append("TWIN")
    fit = row["deck_fit"].rstrip("%")
    if (fit.isdigit() and int(fit) < 75) or row["deck_shared"] >= DECK_SHARE_LINE or row["early"] < EARLY_MIN:
        out.append("DECK")
    lv = [v for k, v in row.items() if k.endswith("_lv1") and v is not None]
    if lv and min(lv) < 0.5:
        out.append("LEVEL")
    wins = [v for k, v in row.items() if k.endswith("_win") and v is not None]
    if wins and min(wins) < 0.4:
        out.append("WEAK")
    return " ".join(out) or "keep"


def main(argv):
    sims_paths, out_csv, only = [], None, None
    for a in argv:
        if a.startswith("sims="):
            sims_paths = [p for p in a[5:].split(",") if p]
        elif a.startswith("csv="):
            out_csv = a[4:]
        elif a.startswith("only="):
            only = a[5:]
    db = KA.Db()
    rows = review(db, load_sims(sims_paths) if sims_paths else None)
    if only:
        rows = [r for r in rows if only in r["id"]]
    if out_csv:
        keys = []
        for r in rows:
            keys += [k for k in r if k not in keys]
        with open(out_csv, "w", newline="") as f:
            w = csv.DictWriter(f, keys)
            w.writeheader()
            w.writerows(rows)
    counts = {}
    for r in rows:
        for v in r["verdict"].split():
            counts[v] = counts.get(v, 0) + 1
        if "--quiet" not in argv:
            print("%-28s %-10s %-9s core %2d twin %-16s %.2f deck %4s shared %.2f %-14s early %d  %s" % (
                r["id"], r["pack"][:10], r["playstyle"], r["core"], r["twin"][:16], r["twin_j"], r["deck_fit"],
                r["deck_shared"], r["deck_twin"][:14], r["early"], r["verdict"]))
    print("%d champions; %s" % (len(rows), ", ".join("%s %d" % kv for kv in sorted(counts.items()))))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
