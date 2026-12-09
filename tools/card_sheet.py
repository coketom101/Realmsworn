"""Balanced card sheet (power dials phase 3, 2026-12-09).

Thomas wants a Balanced way to play beside today's power fantasy. The Cards dial cannot do that with one multiplier
(a 2|2 follower at x0.8 is still 2|2), so this tool writes exact Balanced numbers per player card from the card power
curve (tools/card_curve.py) into content/base/power_dials/balanced_cards.json:

    {"id": "base:sheet_balanced_cards", "name": ..., "target": 1.05, "sheet": {card id: {"power", "health", "effects"}}}

A card scored above TARGET x its curve is pulled down toward it; cards at or under the line keep their numbers.
- Units lose Power/Health first (never more than MAX_STAT_CUT of their stats, Health stays at least 1, a unit with
  Power keeps at least 1), then what is left over scales their abilities' damage, healing and buffs ("effects",
  never under MIN_UNIT_EFFECTS).
- Spells, landmarks and equipment scale their effect numbers ("effects", never under MIN_EFFECTS).
Champion cards, levelled forms, tokens, treasures and the card_curve.ALLOW list are left alone (the Champions dial and
the treasure rules own those). A dial step names the sheet with "card_sheet" and how far to apply it with
"sheet_weight" (1 = the sheet's numbers, 0.5 = halfway between printed and sheet); Combat.base_stat and
Combat.effect_amount read it. The Power Fantasy step names no sheet, so nothing changes there.

Usage: python tools/card_sheet.py            write the sheet
       python tools/card_sheet.py --check    fail when the sheet is out of date with the cards
       python tools/card_sheet.py --report   counts and the biggest cuts
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import card_curve as cc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "content", "base", "power_dials", "balanced_cards.json")
SHEET_ID = "base:sheet_balanced_cards"
TARGET = 1.05          # Balanced pulls player cards down to this ratio of the curve (median today ~1.17)
MAX_STAT_CUT = 0.3     # a unit keeps at least 70% of its Power + Health
MIN_UNIT_EFFECTS = 0.7
MIN_EFFECTS = 0.6


def _cut_stats(power, health, cut):
    """Takes `cut` points off Power/Health, from the bigger one first; Health >= 1, Power >= 1 when it had any."""
    p, h = power, health
    for _ in range(cut):
        can_p = p > 1
        can_h = h > 1
        if not can_p and not can_h:
            break
        if can_p and (p >= h or not can_h):
            p -= 1
        else:
            h -= 1
    return p, h


def build():
    db = cc.Db()
    sc = cc.Scorer(db)
    sheet = {}
    for cid in sorted(db.cards):
        c = db.cards[cid]
        if db.side(cid) != "player" or cid in db.champion_cards or cid in db.forms or c.get("token") \
                or c.get("loot") or cid in cc.ALLOW or c.get("champion"):
            continue
        score, notes = sc.score(c)
        if any(n.startswith(("unrated", "unknown")) for n in notes):
            continue
        line = TARGET * cc.curve(c)
        if score <= line + 0.5:
            continue
        excess = score - line
        entry = {}
        if c.get("type") == "unit":
            power, health = max(0, int(c.get("power", 0))), max(1, int(c.get("health", 1)))
            room = int((power + health) * MAX_STAT_CUT)
            p, h = _cut_stats(power, health, min(room, int(round(excess))))
            if (p, h) != (power, health):
                entry["power"], entry["health"] = p, h
            left = excess - ((power + health) - (p + h))
            if left > 0.5 and c.get("abilities"):
                rest = score - ((power + health) - (p + h))
                m = max(MIN_UNIT_EFFECTS, min(1.0, (rest - left) / rest)) if rest > 0 else 1.0
                if m < 0.99:
                    entry["effects"] = round(m, 2)
        else:
            m = max(MIN_EFFECTS, min(1.0, line / score))
            if m < 0.99:
                entry["effects"] = round(m, 2)
        if entry:
            sheet[cid] = entry
    return {"schema_version": 1, "power_dials": [{
        "id": SHEET_ID, "name": "Balanced card sheet",
        "description": "Balanced numbers per player card, written by tools/card_sheet.py from the card power curve "
                       "(ratio %.2f). Read by the Cards dial (card_sheet, sheet_weight)." % TARGET,
        "target": TARGET, "sheet": sheet}]}


def text(data):
    return json.dumps(data, indent=1, sort_keys=False) + "\n"


def main():
    data = build()
    if "--check" in sys.argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text(data):
            print("card sheet out of date: run python tools/card_sheet.py")
            sys.exit(1)
        print("card sheet up to date (%d cards)" % len(data["power_dials"][0]["sheet"]))
        return
    sheet = data["power_dials"][0]["sheet"]
    if "--report" in sys.argv:
        stats = sum(1 for e in sheet.values() if "power" in e)
        eff = sum(1 for e in sheet.values() if "effects" in e)
        print("%d cards on the sheet: %d with lower stats, %d with smaller effects" % (len(sheet), stats, eff))
        return
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text(data))
    print("wrote %s (%d cards)" % (os.path.relpath(OUT, ROOT), len(sheet)))


if __name__ == "__main__":
    main()
