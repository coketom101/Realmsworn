#!/usr/bin/env python3
"""Riot curve check (2026-12-10, patch-notes research idea 8): how our unit curve compares with the shape of the
original card game's collectible units, from Riot's public Data Dragon card files.

Patterns only. Riot's card data is never copied into the repo: --fetch downloads the set files into a cache folder
outside it (default ~/.cache/realmsworn/datadragon), and the tool reads them and writes only per-cost aggregates
(medians, counts, shares) to the report. No Riot card name, text or stat line is stored or printed one by one.

What it measures, per mana cost:
  Riot   followers: how many, median Power+Health, share with a keyword, and the "plain" followers (no rules text,
         only keywords our card_curve.KEYWORDS knows) scored with our own card_curve scorer as a ratio of our curve
  ours   player units (card_curve rows: kind card, side player): how many, median Power+Health, share with a keyword,
         median ratio of our curve
The plain-follower ratio says how our curve formula sits against Riot's own baseline (about 1.0 = the same line);
our player units are meant to sit above it (Thomas: player cards "high and strong").

  python tools/riot_curve_check.py --fetch                      (needs dd.b.pvp.net)
  python tools/riot_curve_check.py [--data DIR] [--report docs/balance/riot_curve_check_<date>.md]
"""
import glob
import json
import os
import statistics
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))

CACHE = os.path.join(os.path.expanduser("~"), ".cache", "realmsworn", "datadragon")
HOST = "https://dd.b.pvp.net/latest"
SETS = ["set1", "set2", "set3", "set4", "set5", "set6", "set6cde", "set7", "set7b", "set8", "set9"]
TOP_COST = 8          # costs from here up share one row ("8+")

# Riot keyword refs -> our keyword ids (generic game words only; keywords the scorer values)
KEYWORD_MAP = {
    "Overwhelm": "overwhelm", "Elusive": "elusive", "Fearsome": "fearsome", "QuickStrike": "quick_attack",
    "Challenger": "challenger", "Tough": "tough", "Lifesteal": "lifesteal", "SpellShield": "spellshield",
    "Scout": "scout", "Regeneration": "regeneration", "Barrier": "barrier", "DoubleStrike": "double_attack",
    "Deathless": "deathless", "Fury": "fury", "Impact": "impact", "Ephemeral": "ephemeral", "CantBlock": "cant_block",
    "Vulnerable": "vulnerable", "Immobile": "immobile", "Formidable": "formidable", "Brash": "brash",
    "Hallowed": "hallowed", "Spirit": "spirit", "Augment": "augment", "Evolve": "evolve", "Attune": "attune",
    "Support": "support", "Lurker": "lurk", "Deep": "deep", "LastBreath": "last_breath",
}
NOT_KEYWORDS = {"AuraVisualFakeKeyword", "Imbue", "Attach", "Plunder", "Flow"}


def fetch(dest=CACHE):
    os.makedirs(dest, exist_ok=True)
    for s in SETS:
        url = f"{HOST}/{s}/en_us/data/{s}-en_us.json"
        path = os.path.join(dest, f"{s}.json")
        with urllib.request.urlopen(url, timeout=60) as r, open(path, "wb") as fh:
            fh.write(r.read())
        print("fetched", s)


def riot_units(data_dir):
    """Collectible followers (champions left out, as our rows leave champion cards out) as small dicts."""
    out = []
    for path in sorted(glob.glob(os.path.join(data_dir, "set*.json"))):
        with open(path, encoding="utf-8") as fh:
            for c in json.load(fh):
                if not c.get("collectible") or c.get("type") != "Unit" or c.get("supertype") == "Champion":
                    continue
                kws = [k for k in c.get("keywordRefs", []) if k not in NOT_KEYWORDS]
                out.append({"cost": int(c.get("cost", 0)), "power": int(c.get("attack", 0)),
                            "health": int(c.get("health", 0)), "keywords": kws,
                            "text": (c.get("descriptionRaw") or "").strip()})
    return out


def cost_key(cost):
    return min(int(cost), TOP_COST)


def label(k):
    return f"{k}+" if k == TOP_COST else str(k)


def plain_score(u, curve_fn, keyword_values):
    """Our scorer's value for a follower with no rules text: stats plus our worth of each keyword it prints.
    None when it has text or a keyword we don't map (those need more than stats to read)."""
    # Data Dragon puts reminder text for some keywords into descriptionRaw, so any text counts as rules
    # text here: only units with no text at all are "plain".
    if u["text"]:
        return None
    total = u["power"] + u["health"]
    for k in u["keywords"]:
        ours = KEYWORD_MAP.get(k)
        if ours is None or ours not in keyword_values:
            return None
        total += keyword_values[ours]
    return total / curve_fn({"type": "unit", "cost": u["cost"]})


def riot_rows(units, curve_fn, keyword_values):
    by = {}
    for u in units:
        by.setdefault(cost_key(u["cost"]), []).append(u)
    rows = {}
    for k, us in sorted(by.items()):
        plain = [s for s in (plain_score(u, curve_fn, keyword_values) for u in us) if s is not None]
        rows[k] = {"n": len(us), "stats": statistics.median(u["power"] + u["health"] for u in us),
                   "keyword_share": sum(1 for u in us if u["keywords"]) / len(us),
                   "plain_n": len(plain), "plain_ratio": statistics.median(plain) if plain else None}
    return rows


def our_rows():
    import card_curve
    db = card_curve.Db()
    by = {}
    for r in card_curve.rows(db):
        if r["type"] != "unit" or r["kind"] != "card" or r["side"] != "player" or r["unrated"]:
            continue
        c = db.cards[r["id"]]
        by.setdefault(cost_key(r["cost"]), []).append((c, r))
    out = {}
    for k, items in sorted(by.items()):
        out[k] = {"n": len(items),
                  "stats": statistics.median(int(c.get("power", 0)) + int(c.get("health", 0)) for c, _ in items),
                  "keyword_share": sum(1 for c, _ in items if c.get("keywords")) / len(items),
                  "ratio": statistics.median(r["ratio"] for _, r in items)}
    return out, card_curve.curve, card_curve.KEYWORDS


def report(riot, ours, total_riot, total_ours):
    lines = ["# Riot curve check (patch-notes research idea 8)", "",
             "Compares the shape of our player units with the original game's collectible followers, from Riot's "
             "public Data Dragon card files (sets 1-9). Only per-cost aggregates are kept; no card, name or text is "
             "copied. Made by `python tools/riot_curve_check.py` (cache outside the repo).", "",
             f"Riot followers: {total_riot}. Our player units: {total_ours}.", "",
             "Plain ratio = Riot followers with no rules text, scored by our own card_curve scorer (stats + our keyword "
             "values) as a share of our curve. Our ratio = the median card_curve ratio of our player units.", "",
             "| Cost | Riot followers | Riot median P+H | Riot with keyword | Riot plain (n) ratio | Our units | Our median P+H | Ours with keyword | Our ratio |",
             "|---|---|---|---|---|---|---|---|---|"]
    for k in sorted(set(riot) | set(ours)):
        r = riot.get(k, {})
        o = ours.get(k, {})
        pr = f"({r['plain_n']}) {r['plain_ratio']:.2f}" if r.get("plain_ratio") is not None else "-"
        lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            label(k), r.get("n", 0), _num(r.get("stats")), _pct(r.get("keyword_share")), pr,
            o.get("n", 0), _num(o.get("stats")), _pct(o.get("keyword_share")), _num(o.get("ratio"), 2)))
    lines += ["", "## Reading", ""] + findings(riot, ours)
    return "\n".join(lines) + "\n"


def findings(riot, ours):
    out = []
    plain = [r["plain_ratio"] for r in riot.values() if r.get("plain_ratio") is not None]
    if plain:
        m = statistics.median(plain)
        out.append(f"- Riot's plain followers sit at a median {m:.2f} of our curve across costs, so our curve line "
                   f"is {'close to' if 0.9 <= m <= 1.1 else ('above' if m < 0.9 else 'below')} the original's own baseline.")
    for k in sorted(set(riot) & set(ours)):
        r, o = riot[k], ours[k]
        if r["stats"] and o["stats"]:
            d = (o["stats"] - r["stats"]) / r["stats"]
            if abs(d) >= 0.25:
                out.append(f"- Cost {label(k)}: our median Power+Health is {o['stats']:g} against {r['stats']:g} "
                           f"({d:+.0%}).")
        if r["keyword_share"] - o["keyword_share"] >= 0.15:
            out.append(f"- Cost {label(k)}: fewer of our units carry a keyword ({o['keyword_share']:.0%} against "
                       f"{r['keyword_share']:.0%}).")
    ours_ratio = [o["ratio"] for o in ours.values() if o.get("ratio") is not None]
    if plain and ours_ratio:
        lift = statistics.median(ours_ratio) / statistics.median(plain) - 1
        out.append(f"- Our player units sit a median {lift:+.0%} over the original's plain baseline (meant: player "
                   f"cards are \"high and strong\"; Power Fantasy is never cut for this).")
    big_r = sum(r["n"] for k, r in riot.items() if k >= 6) / max(1, sum(r["n"] for r in riot.values()))
    big_o = sum(o["n"] for k, o in ours.items() if k >= 6) / max(1, sum(o["n"] for o in ours.values()))
    if big_r - big_o >= 0.05:
        out.append(f"- Cost 6+ is {big_o:.0%} of our units against {big_r:.0%} of the original's followers: "
                   f"big units are rarer in our pools.")
    if not out:
        out.append("- No cost band stands out.")
    return out


def _num(v, nd=1):
    if v is None:
        return "-"
    return f"{v:.{nd}f}" if nd > 1 else f"{v:g}"


def _pct(v):
    return "-" if v is None else f"{v:.0%}"


def main(argv):
    data = CACHE
    rep = None
    i = 0
    while i < len(argv):
        if argv[i] == "--fetch":
            fetch(data)
        elif argv[i] == "--data":
            data = argv[i + 1]
            i += 1
        elif argv[i] == "--report":
            rep = argv[i + 1]
            i += 1
        i += 1
    units = riot_units(data)
    if not units:
        print(f"no Data Dragon files in {data}: run with --fetch (needs dd.b.pvp.net)")
        return 1
    ours, curve_fn, kw = our_rows()
    riot = riot_rows(units, curve_fn, kw)
    text = report(riot, ours, len(units), sum(o["n"] for o in ours.values()))
    if rep:
        with open(rep, "w", encoding="utf-8") as fh:
            fh.write(text)
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
