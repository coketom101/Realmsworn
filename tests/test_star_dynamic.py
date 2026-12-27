"""Every star power is stronger than it was and many play differently (Thomas, 2026-12-24; tools/star_dynamic)."""
import copy
import json
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import everywhere_pass  # noqa: E402
import star_dynamic  # noqa: E402
import star_rewrite  # noqa: E402

OWN_SIDE = ("own_nexus", "self", "all_allies", "strongest_ally", "weakest_ally", "strongest_other_ally", "ally_champions")


def _walk(o, fn):
    if isinstance(o, dict):
        fn(o)
        for v in o.values():
            _walk(v, fn)
    elif isinstance(o, list):
        for v in o:
            _walk(v, fn)


def _collect(abilities, keep):
    out = []
    _walk(abilities, lambda o: out.append(o) if keep(o) else None)
    return out


def test_every_star_was_reached():
    assert star_dynamic.unchanged() == []


def test_no_star_lost_an_effect_or_costs_you_more():
    before, after = star_rewrite.designs(dynamic=False), star_rewrite.designs()
    pays = lambda o: o.get("op") == "damage" and o.get("target") in OWN_SIDE and isinstance(o.get("amount"), int)
    for cid in before:
        for n in range(1, 7):
            a, b = before[cid].stars[n].abilities, after[cid].stars[n].abilities
            was = sum(o["amount"] for o in _collect(a, pays))
            if was:
                assert sum(o["amount"] for o in _collect(b, pays)) <= was, "%s %d-star hurts you more" % (cid, n)
        for k in ("power", "health"):
            assert after[cid].item[k] > before[cid].item[k], cid


def test_counters_a_star_reads_are_raised_somewhere():
    """A redesigned star that forgets to count reads 0 for ever (Veyra's 6-star did, 2026-12-24)."""
    written, read = set(), {}
    for base, _, files in os.walk(os.path.join(ROOT, "content")):
        for f in files:
            if not f.endswith(".json"):
                continue
            with open(os.path.join(base, f), encoding="utf-8") as fh:
                doc = json.load(fh)
            _walk(doc, lambda o: written.add(o.get("counter")) if o.get("op") == "add_counter" else None)
            for p in doc.get("powers", []) if isinstance(doc, dict) and isinstance(doc.get("powers"), list) else []:
                if p.get("kind") in ("star_power", "bonus_star"):
                    def look(o, pid=p["id"]):
                        for k in ("counter", "counter_steps"):
                            if isinstance(o.get(k), str) and o.get("op") != "add_counter":
                                read.setdefault(o[k], pid)
                    _walk(p.get("abilities", []), look)
    engine = ""
    for f in os.listdir(os.path.join(ROOT, "src", "engine")):
        if f.endswith(".gd"):
            with open(os.path.join(ROOT, "src", "engine", f), encoding="utf-8") as fh:
                engine += fh.read()
    dead = {c: pid for c, pid in read.items() if c not in written and '"%s"' % c not in engine}
    assert not dead, dead


def test_the_weaker_champions_lifts_only_add():
    more = {}  # champion id -> star -> the clauses added to it, in order
    for source in star_dynamic.added():
        for cid, stars in source.items():
            for n, clause in stars.items():
                more.setdefault(cid, {}).setdefault(n, []).append(clause.text)
    lifted = star_rewrite.designs()
    kept = star_dynamic.lift
    star_dynamic.lift = lambda designs: None
    try:
        plain = star_rewrite.designs()
    finally:
        star_dynamic.lift = kept
    for cid, stars in more.items():
        for n in range(1, 7):
            was, now = plain[cid].stars[n], lifted[cid].stars[n]
            if n not in stars:
                assert now.text == was.text and now.abilities == was.abilities, (cid, n)
                continue
            assert now.text == " ".join([was.text] + stars[n]), (cid, n)
            assert now.abilities[:len(was.abilities)] == was.abilities, (cid, n)
            assert len(now.abilities) > len(was.abilities), (cid, n)
            # and what reached cards in hand and deck before still does (27 Dec 2026: eight stars had lost their Everywhere)
            before, after = [everywhere_pass.convert({"id": cid, "kind": "star_power", "text": x.text, "abilities": copy.deepcopy(x.abilities)}, "powers")
                             for x in (was, now)]
            assert [a for a, b in zip(before["abilities"], after["abilities"]) if "everywhere" in json.dumps(a) and a != b] == [], (cid, n)
