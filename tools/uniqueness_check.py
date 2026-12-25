"""Repeat checker: finds star powers, relics, card items and Champion Marks that read like another one.

Thomas (2026-12-07): "each of the star powers [and relics and items] unique to the champion and very powerful ...
reduce the amount of repeats as possible". This tool compares every entry of those pools with every other one, across
pools and packs (a relic may not read like another champion's star either), and reports the pairs that are repeats.

Two entries are a repeat when, with numbers, champion names and the "<Name> only." prefix taken out, their texts share
at least THRESHOLD of their word pairs (Jaccard over word bigrams), or, for items that only add stats and keywords,
when they add exactly the same stats and keywords. "+2|+0" against "+0|+2" is not a repeat; "+2|+0" against "+2|+0" is.

Pools:
  star     the six main star powers of every champion's default constellation (bonus stars are left out)
  relic    every relic (signature relics included)
  item     every card item except shop upgrade versions and burdens (their whole point is to be alike)
  mark     the power of every Champion Mark
  power    every adventure power a player can be offered (not stars, Marks, enemy powers, set/duo bonuses or tier
           versions)

Pairs that existed when the checker came in and are still waiting for their rewrite are listed in
tools/uniqueness_baseline.json; the test (tests/test_uniqueness.py) fails on any repeat that is not listed there, so
new content cannot add repeats, and on any listed pair that is gone, so the list only shrinks.

    python tools/uniqueness_check.py               # list every repeat, exit 1 on ones not in the baseline
    python tools/uniqueness_check.py --all         # also print the baseline pairs
    python tools/uniqueness_check.py --baseline    # rewrite the baseline to today's pairs (only when shrinking it)
    python tools/uniqueness_check.py --near ID     # the ten entries that read most like ID

Openers (uniqueness step 2, 2026-12-08): every 1-star and 3-star, with its "Game Start: ... toward my level-up" head
start taken out, must stay under OPENER_THRESHOLD against every star of another champion (no baseline: none left).
"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import uncap_pass  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
CONTENT = os.path.join(ROOT, "content")
BASELINE = os.path.join(ROOT, "tools", "uniqueness_baseline.json")
THRESHOLD = 0.75  # 0.8 until uniqueness step 3 (2026-12-08) rewrote every pair down to it
# Openers (step 2): a 1-star or 3-star, with its level-up head start taken out, may not share this much with any star
# of another champion (tools/star_openers.py gives each one an engine of its own).
OPENER_THRESHOLD = 0.6
HEAD_START = re.compile(r"^Game Start: [^.]*toward my level-up[^.]*\.\s*")
SKIP_ITEMS = ("upgrade_", "item_burden_")
# Fields that name, place or offer an item without changing what it does on the card.
ITEM_LABEL_FIELDS = {"id", "name", "text", "rarity", "archetype", "champion", "champions", "requires", "synergy", "weight", "look",
                     "image", "flavor"}


def _files(kind):
    out = []
    for pack in [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*"))):
        if os.path.exists(os.path.join(pack, kind + ".json")):
            out.append(os.path.join(pack, kind + ".json"))
        out += sorted(glob.glob(os.path.join(pack, kind, "*.json")))
    return out


def load(kind):
    out = {}
    for f in _files(kind):
        with open(f, encoding="utf-8") as fh:
            for e in json.load(fh).get(kind, []):
                out[e["id"]] = e
    return out


def _name_words(champions):
    words = set()
    for c in champions.values():
        for w in re.split(r"[^A-Za-z']+", c.get("name", "")):
            if len(w) > 3:
                words.add(w.lower())
    return words


def normalise(text, names=()):
    t = re.sub(r"^[^.]{1,40} only\.\s*", "", text or "")
    t = t.lower()
    t = re.sub(r"[+-]?\d+", " n ", t)
    t = re.sub(r"[^a-z| ]", " ", t)
    return [w for w in t.split() if w not in names]


def grams(words):
    if len(words) < 2:
        return frozenset(words)
    return frozenset(zip(words, words[1:]))


def entries():
    """[(pool, id, label, text, stat_key or None)]"""
    champs = load("champions")
    names = _name_words(champs)
    powers = load("powers")
    out = []
    for con in load("constellations").values():
        if not con.get("default", True) or con.get("champion") not in champs:
            continue
        cname = champs[con["champion"]]["name"]
        for node in con.get("nodes", []):
            if node.get("kind") != "star":
                continue
            for pid in node.get("effect", {}).get("powers", []):
                p = powers.get(pid)
                if p:
                    out.append(("star", pid, "%s %d-star" % (cname, node.get("star", 0)), p.get("text", ""), None))
    for r in load("relics").values():
        out.append(("relic", r["id"], r.get("name", ""), r.get("text", ""), None))
    for it in load("items").values():
        if any(s in it["id"] for s in SKIP_ITEMS):
            continue
        key = None
        if it.get("ladder"):
            continue  # Outfit/Hone ladders (Gilda): each rung repeats the one before on purpose
        if not it.get("abilities") and not it.get("effects"):
            key = json.dumps({k: v for k, v in it.items() if k not in ITEM_LABEL_FIELDS}, sort_keys=True)
        out.append(("item", it["id"], it.get("name", ""), it.get("text", ""), key))
    offered = offered_powers(powers)
    for m in load("marks").values():
        p = powers.get(m.get("power"))
        if p and m.get("power") not in offered:  # the 12 old shared Marks use an adventure power: checked as one
            out.append(("mark", m["id"], m.get("name", ""), p.get("text", ""), None))
    for pid in sorted(offered):
        p = powers[pid]
        out.append(("power", pid, p.get("name", ""), p.get("text", ""), None))
    return [(pool, eid, label, text, key, grams(normalise(text, names))) for pool, eid, label, text, key in out]


def offered_powers(powers):
    """Ids of the adventure powers a player can be offered: universal ones, champion powers and every power an
    adventure's pools name (AdventureRun._pool); never stars, Marks, enemy powers or prestige tier versions."""
    ids = {i for i, p in powers.items() if p.get("universal") or p.get("champion") or p.get("champions")}
    for a in load("adventures").values():
        for k, v in a.get("pools", {}).items():
            if "power" in k:
                ids.update(v)
    gifts = {i for i, p in powers.items() if p.get("gift")}   # what a champion gives for its personal goal (tools/personal_goals.py)
    return gifts | {i for i in ids if i in powers and not powers[i].get("kind") and "^" not in i and powers[i].get("weight") != 0
            and not powers[i]["id"].split(":", 1)[-1].startswith(uncap_pass.ENEMY_PREFIXES)
            and not str(powers[i].get("text", "")).startswith(uncap_pass.ENEMY_TEXT)}


def jaccard(a, b):
    if not a or not b:
        return 0.0
    return len(a & b) / len(a | b)


def repeats(ents=None, threshold=THRESHOLD):
    """Sorted list of (score, id_a, id_b), id_a < id_b."""
    ents = ents if ents is not None else entries()
    out = []
    # an inverted index over word pairs keeps this to pairs that share something
    index = {}
    for i, e in enumerate(ents):
        for g in e[5]:
            index.setdefault(g, []).append(i)
    seen = set()
    for i, e in enumerate(ents):
        if e[4] is not None:
            continue
        cands = set()
        for g in e[5]:
            cands.update(index[g])
        for j in cands:
            if j <= i or ents[j][4] is not None:
                continue
            s = jaccard(e[5], ents[j][5])
            if s >= threshold:
                a, b = sorted([e[1], ents[j][1]])
                if a != b and (a, b) not in seen:  # a constellation may list one power twice
                    seen.add((a, b))
                    out.append((round(s, 2), a, b))
    stat_items = {}
    for e in ents:
        if e[4] is not None:
            stat_items.setdefault(e[4], []).append(e[1])
    for key, ids in stat_items.items():
        ids = sorted(ids)
        for x in range(len(ids)):
            for y in range(x + 1, len(ids)):
                out.append((1.0, ids[x], ids[y]))
    return sorted(out, key=lambda r: (-r[0], r[1], r[2]))


def opener_repeats(ents=None, threshold=OPENER_THRESHOLD):
    """[(score, opener id, other star id)]: 1-/3-stars whose engine reads like a star of another champion."""
    ents = ents if ents is not None else entries()
    names = _name_words(load("champions"))
    stars = []
    for e in ents:
        m = re.search(r"^(.*) (\d)-star$", e[2]) if e[0] == "star" else None
        if m:
            stars.append((m.group(1), int(m.group(2)), e[1], grams(normalise(HEAD_START.sub("", e[3]), names))))
    out = set()
    for champ, n, sid, g in stars:
        if n not in (1, 3):
            continue
        for other, m, oid, h in stars:
            if other == champ or m == 5:  # 5-stars are the signature item line
                continue
            s = jaccard(g, h)
            if s >= threshold:
                out.add((round(s, 2), sid, oid))
    return sorted(out, key=lambda r: (-r[0], r[1], r[2]))


def read_baseline():
    if not os.path.exists(BASELINE):
        return set()
    with open(BASELINE, encoding="utf-8") as f:
        return {tuple(p) for p in json.load(f)["pairs"]}


def main():
    args = sys.argv[1:]
    ents = entries()
    by_id = {e[1]: e for e in ents}
    if "--near" in args:
        eid = args[args.index("--near") + 1]
        me = by_id[eid]
        scored = sorted(((jaccard(me[5], e[5]), e) for e in ents if e[1] != eid), key=lambda r: -r[0])[:10]
        for s, e in scored:
            print("%.2f  %-5s %-40s %s" % (s, e[0], e[1], e[3][:100]))
        return
    pairs = repeats(ents)
    openers = opener_repeats(ents)
    for s, a, b in openers:
        print("%.2f opener %s: %s\n     reads like %s: %s" % (s, by_id[a][2], by_id[a][3][:90], by_id[b][2], by_id[b][3][:90]))
    if "--baseline" in args:
        with open(BASELINE, "w", encoding="utf-8") as f:
            json.dump({"note": "Repeats waiting for their rewrite (tools/uniqueness_check.py). Only ever shrink this. Since "
                               "uniqueness step 3 (2026-12-08) only 2-star pairs are left: every 2-star opens with "
                               "'Gain 1 mana gem' by design, and tests/test_uniqueness.py refuses any other pair here.",
                       "pairs": [[a, b] for _, a, b in pairs]}, f, indent=1)
            f.write("\n")
        print("baseline: %d pairs" % len(pairs))
        return
    base = read_baseline()
    new = [p for p in pairs if (p[1], p[2]) not in base]
    gone = sorted(base - {(a, b) for _, a, b in pairs})
    show = pairs if "--all" in args else new
    for s, a, b in show:
        ea, eb = by_id[a], by_id[b]
        print("%.2f %s %s: %s\n     %s %s: %s" % (s, ea[0], ea[2] or a, ea[3][:90], eb[0], eb[2] or b, eb[3][:90]))
    counts = {}
    for _, a, b in pairs:
        k = "%s-%s" % tuple(sorted([by_id[a][0], by_id[b][0]]))
        counts[k] = counts.get(k, 0) + 1
    print("%d repeats (%s); %d new, %d baseline pairs already fixed" % (
        len(pairs), ", ".join("%s %d" % kv for kv in sorted(counts.items())), len(new), len(gone)))
    if gone:
        print("fixed baseline pairs (run --baseline to drop them): %s" % gone[:10])
    print("%d 1-/3-star openers read like another champion's star" % len(openers))
    sys.exit(1 if new or gone or openers else 0)


if __name__ == "__main__":
    main()
