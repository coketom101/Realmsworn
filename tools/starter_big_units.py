"""A big unit in every starting deck (2026-12-10, Thomas: "Can at least one of the large minions be added to starting
decks that works with the champion please").

For every champion whose starting deck has no follower costing 6+ that fits its plan, this puts one copy of the
best-fitting big unit (cost 6-8, a player reward card) in the deck and takes one card copy out, so the deck stays at
20 cards. The cut card goes to the champion's `reward_cards` when its last copy leaves, so it can still be found in
that champion's runs.

Which big unit: a card without a region or from the champion's own region (a pack champion with no such fit may take
one from another region; base champions never do). tools/kit_audit.Plan.fit decides the fit ("tied" to the plan beats "bucket"; a misfit is never
picked). Then the champion's own region, then the champion's own support cards and the big unit batches
(tools/big_units_batch1.py, batch2), then the card_curve ratio. A unit already picked for many decks loses a little,
so the same few cards don't land everywhere. A card may come from base content or the champion's own pack only
(packs can be turned off one at a time).

Which card leaves: never a champion copy, a champion spell, or a card the champion's own cards or entry name
(the same "fixed" rule as tools/smaller_decks.py), except that a named card with spare copies may give up one.
Never a landmark or equipment card, nor the last copy of a card enemies also play, while another card can go. First a card nobody names, then a copy of the card with the most copies, a misfit before
a fitting card, a card many decks share before the champion's own, then the weakest by card_curve ratio.

    python tools/starter_big_units.py           edit the deck and champion files in place (each file keeps its layout)
    python tools/starter_big_units.py --check   list decks still without a fitting big unit, exit 1 if any can get one

Re-run it after tools/smaller_decks.py and tools/deck_filler_pass.py, then tools/card_power_pass.py (the enemies'
foe_starter copies follow the starting decks).
"""
import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import card_curve  # noqa: E402
import kit_audit  # noqa: E402
import smaller_decks  # noqa: E402

BIG = (6, 8)
FIT_RANK = {"tied": 2, "bucket": 1, "MISFIT": 0}
BATCH_FILES = ("big_units1.json", "big_units2.json", "big_units3.json")


def pack_of(card_id):
    return card_id.split(":", 1)[0]


def is_big(c):
    return c.get("type") == "unit" and BIG[0] <= int(c.get("cost", 0)) <= BIG[1] and not c.get("champion") \
        and not c.get("token")


def candidates(cc_db, ka_db):
    """Big player units anyone can be given: reward-pool cards and champions' support cards."""
    out = {}
    for row in card_curve.rows(cc_db):
        if row["kind"] != "card" or row["side"] != "player" or row["unrated"] or row["flag"]:
            continue
        c = ka_db.cards.get(row["id"])
        if not c or not is_big(c):
            continue
        if not (c.get("reward_pool") or c.get("support_of")):
            continue
        out[row["id"]] = {"ratio": row["ratio"], "batch": os.path.basename(row["file"]) in BATCH_FILES,
                          "region": c.get("region"), "support_of": c.get("support_of")}
    return out


def _best(ka_db, p, cands, ch, forms, own_pack, used, any_region):
    """(key, card id, verdict, why) of the best-fitting big unit, or None. any_region: also cards of other regions."""
    best = None
    for cid, info in cands.items():
        if pack_of(cid) not in ("base", own_pack):
            continue
        if info["support_of"] and info["support_of"] not in forms and info["support_of"] != ch["id"]:
            continue
        if not any_region and info["region"] and info["region"] != ch.get("region"):
            continue   # a regional card only joins a champion of that region (tests: starter decks use their region)
        verdict, why = p.fit(kit_audit.hooks_of(ka_db, ka_db.cards[cid]))
        if verdict == "MISFIT":
            continue
        key = (FIT_RANK[verdict], info["region"] == ch.get("region"), bool(info["support_of"]) or info["batch"],
               round(info["ratio"] - 0.04 * used[cid], 3), cid)
        if best is None or key > best[0]:
            best = (key, cid, verdict, why)
    return best


def plan():
    """{champion id: {"deck", "add", "cut", "fit", "why"}} plus a list of champions left as they are, with reasons."""
    ka_db = kit_audit.Db()
    cc_db = card_curve.Db()
    sc = card_curve.Scorer(cc_db)
    cands = candidates(cc_db, ka_db)
    shared = collections.Counter()
    for ch in ka_db.champions.values():
        for cid in kit_audit.deck_cards(ka_db, ch):
            shared[cid] += 1
    used = collections.Counter()
    out, skipped = {}, []
    for ch in sorted(ka_db.champions.values(), key=lambda c: c["id"]):
        deck = kit_audit.deck_cards(ka_db, ch)
        if not deck:
            skipped.append((ch["id"], "no starting deck"))
            continue
        p = kit_audit.Plan(ka_db, ch)
        own_pack = pack_of(ch["id"])
        forms = [ch["card"]] + kit_audit.forms(ka_db, ch["card"])
        mine = set(forms) | {ch["id"]}
        # Big units are champion-specific (tools/big_units_signature.py): one that belongs to another champion
        # ("support_of") never stays in this deck, and a champion with big units of its own carries one of them.
        bigs = [cid for cid in deck if cid in ka_db.cards and is_big(ka_db.cards[cid])]
        foreign = [cid for cid in bigs if ka_db.cards[cid].get("support_of") and ka_db.cards[cid]["support_of"] not in mine]
        own_held = [cid for cid in bigs if ka_db.cards[cid].get("support_of") in mine]
        own_cands = {cid: info for cid, info in cands.items() if info["support_of"] in mine}
        has = [cid for cid in bigs if cid not in foreign
               and p.fit(kit_audit.hooks_of(ka_db, ka_db.cards[cid]))[0] != "MISFIT"]
        if own_held or (has and not own_cands):
            skipped.append((ch["id"], "already holds " + ", ".join(own_held or has)))
            continue
        swap = foreign + [cid for cid in bigs if cid not in foreign]
        best = None
        if own_cands:
            best = max(((FIT_RANK.get(p.fit(kit_audit.hooks_of(ka_db, ka_db.cards[cid]))[0], 0),
                         round(info["ratio"], 3), cid), cid, "own", "the champion's own big unit")
                       for cid, info in own_cands.items())
        for any_region in (False, True):
            if best is not None or (any_region and ch["id"].startswith("base:")):
                break
            best = _best(ka_db, p, cands, ch, forms, own_pack, used, any_region)
        if best is None:
            skipped.append((ch["id"], "no big unit fits its plan"))
            continue
        _, add, verdict, why = best
        # the card that leaves
        keep = set()
        for form in forms:
            smaller_decks.ids_in(ka_db.cards.get(form, {}), keep)
        smaller_decks.ids_in({k: v for k, v in ch.items() if k not in ("starter_deck", "support_cards", "reward_cards")},
                             keep)
        fixed = {cid for cid in deck if ka_db.cards.get(cid, {}).get("champion")
                 or ka_db.cards.get(cid, {}).get("champion_spell_of") or cid in keep}
        # a card the champion names may still give up one copy, as long as one stays
        named = {cid for cid in fixed if cid in keep and deck[cid] > 1 and not ka_db.cards.get(cid, {}).get("champion")
                 and not ka_db.cards.get(cid, {}).get("champion_spell_of")}
        open_ = [cid for cid in deck if cid not in fixed or cid in named]
        # landmarks and equipment are a deck's engine pieces (Ottoline's ten charges): only cut them when nothing else goes
        plain = [cid for cid in open_ if ka_db.cards.get(cid, {}).get("type") not in ("landmark", "equipment")]
        open_ = plain or open_
        # a card enemies also play keeps its last copy here (card_curve would count it as enemy-only)
        safe = [cid for cid in open_ if deck[cid] > 1 or cid not in cc_db.enemy]
        open_ = safe or open_
        if not open_ and not swap:
            skipped.append((ch["id"], "every card is fixed"))
            continue

        def weight(cid):
            c = ka_db.cards.get(cid, {})
            misfit = cid in ka_db.cards and p.fit(kit_audit.hooks_of(ka_db, c))[0] == "MISFIT"
            ratio = card_curve.card_ratio(cc_db, sc, cid) if cid in cc_db.cards else 1.0
            return (cid not in named, deck[cid], misfit, shared[cid] > 1, -ratio, cid)

        cut = swap[0] if swap and swap[0] != add else max(open_, key=weight)
        used[add] += 1
        out[ch["id"]] = {"deck": ch["starter_deck"], "add": add, "cut": cut, "fit": verdict, "why": why,
                         "gone": deck[cut] == 1 and cut not in foreign}
    return out, skipped


def run(write):
    p, skipped = plan()
    by_deck = {v["deck"]: v for v in p.values()}
    if write:
        for f in smaller_decks.kind_files("decks"):
            raw, doc = smaller_decks.load(f)
            dirty = False
            for d in doc.get("decks", []):
                v = by_deck.get(d["id"])
                if not v:
                    continue
                cards = dict(d["cards"])
                cards[v["cut"]] -= 1
                new = {}
                for k, n in cards.items():          # keep the file's card order; the big unit goes last
                    if n > 0:
                        new[k] = n
                new[v["add"]] = new.get(v["add"], 0) + 1
                d["cards"] = new
                dirty = True
            if dirty:
                smaller_decks.dump(f, raw, doc)
        for f in smaller_decks.kind_files("champions"):
            raw, doc = smaller_decks.load(f)
            dirty = False
            for ch in doc.get("champions", []):
                v = p.get(ch["id"])
                if v and v["gone"]:
                    rc = list(ch.get("reward_cards", []) or [])
                    if v["cut"] not in rc:
                        ch["reward_cards"] = rc + [v["cut"]]
                        dirty = True
            if dirty:
                smaller_decks.dump(f, raw, doc)
    use = collections.Counter(v["add"] for v in p.values())
    for cid, v in sorted(p.items()):
        print("%-40s + %-40s - %-34s %s (%s)" % (cid, v["add"], v["cut"], v["fit"], v["why"][:60]))
    for cid, why in skipped:
        print("%-40s   left as it is: %s" % (cid, why))
    print("%d decks get a big unit, %d left (%d already hold one); %d different big units, most used %s" % (
        len(p), len(skipped), sum(1 for _, w in skipped if w.startswith("already")), len(use),
        ", ".join("%s x%d" % (c.split(":")[-1], n) for c, n in use.most_common(5))))
    return p, skipped


def main(argv):
    if "--check" in argv:
        p, _ = run(False)
        return 1 if p else 0
    run(True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
