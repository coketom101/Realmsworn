"""Filler out of starting decks (overhaul Phase 3, kit audit, 2026-12-06).

After the cut to 20 cards (tools/smaller_decks.py) many starting decks still held the plain engine cards the early
batches padded them with: Recruit, Shieldbearer, Duelist, Troll, Bolt, Skirmisher (kit_audit.FILLER). They are no part
of any champion's plan, and in a 20-card deck they are a quarter of the draws. This pass swaps every filler copy for
an on-plan card of the same champion, and drops the filler from the champion's own reward_cards (they join that
champion's card pool).

Replacement order, one copy at a time and spread out (each candidate gets a copy before any gets a second):
  1. the champion's own support cards (cards with support_of = one of its forms; the support card thread wrote four
     per champion),
  2. its reward_cards and deck cards that fit its plan (kit_audit.Plan.fit is "tied"),
  3. then any of those that fit through a bucket.
No card goes above 3 copies; champion cards and champion spells never gain copies (smaller_decks keeps those).

    python tools/deck_filler_pass.py           edit the deck and champion files in place (layout kept)
    python tools/deck_filler_pass.py --check   list decks and reward lists that still hold filler, exit 1 if any

Run order: tools/smaller_decks.py, then this, then tools/card_power_pass.py (rebuilds the enemy foe_starter copies
of the starting decks), then python tools/validate_content.py (enemy deck line).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit_audit  # noqa: E402
from smaller_decks import kind_files, load, dump  # noqa: E402

MAX_COPIES = 3


def candidates(db, champ, plan):
    deck = kit_audit.deck_cards(db, champ)
    own = set(plan.own_cards)
    forms = set(plan.forms)
    support = []
    for c in db.cards.values():
        owners = set(kit_audit._as_list(c.get("support_of")))
        if owners & (forms | {champ["id"]}) and c["id"] not in support:
            support.append(c["id"])
    support.sort(key=lambda cid: (cid not in deck, cid))   # cards already in the deck first, then by id
    pool = [c for c in list(champ.get("reward_cards", []) or []) + list(deck) if c not in support]
    tied, bucket = [], []
    for cid in pool:
        c = db.cards.get(cid)
        if not c or kit_audit.is_filler(db, plan, cid) or cid in own or c.get("champion") or c.get("champion_spell_of"):
            continue
        if "@" in cid or "~" in cid or c.get("loot"):
            continue
        verdict = plan.fit(kit_audit.hooks_of(db, c))[0]
        if verdict == "tied" and cid not in tied:
            tied.append(cid)
        elif verdict == "bucket" and cid not in bucket:
            bucket.append(cid)
    good = [s for s in support if s in db.cards and not db.cards[s].get("champion")]
    return good + tied + bucket


def plan_swaps(db):
    """{champion id: (deck id, new counts, new reward_cards)} for every champion whose deck or rewards hold filler."""
    out = {}
    for champ in db.champions.values():
        deck_id = champ.get("starter_deck")
        deck = kit_audit.deck_cards(db, champ)
        rewards = list(champ.get("reward_cards", []) or [])
        plan = kit_audit.Plan(db, champ)
        filler = {c for c in set(deck) | set(rewards) if kit_audit.is_filler(db, plan, c)}
        n_filler = sum(n for c, n in deck.items() if c in filler)
        bad_rewards = [c for c in rewards if c in filler]
        if not n_filler and not bad_rewards:
            continue
        new = {c: n for c, n in deck.items() if c not in filler}
        cands = candidates(db, champ, plan)
        left = n_filler
        while left and cands:
            added = False
            for target in range(1, MAX_COPIES + 1):          # every candidate to 1 copy, then 2, then 3
                for cid in cands:
                    if left and new.get(cid, 0) < target:
                        new[cid] = new.get(cid, 0) + 1
                        left -= 1
                        added = True
                if not left:
                    break
            if not added:
                break
        if left:
            raise SystemExit("%s: no on-plan card left for %d filler copies" % (champ["id"], left))
        out[champ["id"]] = (deck_id, new, [c for c in rewards if c not in filler])
    return out


def run(write):
    db = kit_audit.Db()
    p = plan_swaps(db)
    if not write:
        return p
    by_deck = {deck: new for _, (deck, new, _) in p.items()}
    for f in kind_files("decks"):
        raw, doc = load(f)
        dirty = False
        for d in doc.get("decks", []):
            if d["id"] in by_deck:
                old, new = d["cards"], by_deck[d["id"]]
                cards = {k: new[k] for k in old if k in new}       # keep the file's order, new cards at the end
                cards.update({k: v for k, v in new.items() if k not in cards})
                d["cards"] = cards
                dirty = True
        if dirty:
            dump(f, raw, doc)
    for f in kind_files("champions"):
        raw, doc = load(f)
        dirty = False
        for ch in doc.get("champions", []):
            if ch["id"] in p and ch.get("reward_cards") != p[ch["id"]][2]:
                if p[ch["id"]][2]:
                    ch["reward_cards"] = p[ch["id"]][2]
                else:
                    ch.pop("reward_cards", None)
                dirty = True
        if dirty:
            dump(f, raw, doc)
    return p


if __name__ == "__main__":
    check = "--check" in sys.argv
    p = run(not check)
    if check:
        for cid, (deck, new, rewards) in sorted(p.items()):
            print("%s: %s holds filler" % (cid, deck))
        print("%d champions with filler" % len(p))
        sys.exit(1 if p else 0)
    print("%d champions: filler swapped for on-plan cards" % len(p))
