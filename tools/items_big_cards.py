"""Big-card items (2026-12-10, patch-notes research idea 5): card items that only fit cards costing 6 or more.

Few items cared about a card's cost, so the costly units and spells that end decks got the same small items as
1-drops. These use the item fit rule `min_cost` (CardDB._item_fit). Writes content/base/items/big_cards.json and
the icon looks tools/art/big_item_looks.json (read by tools/art/make_art_list.py). `--check` reports drift.
Item offers only show an item when some card in the deck fits it, so these turn up once a deck has a big card.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import card_wording  # noqa: E402  (texts in the words tools/card_wording.py --fix gives them)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "content/base/items/big_cards.json")
LOOKS = os.path.join(ROOT, "tools/art/big_item_looks.json")
BIG = 6


def ab(trigger, *effects):
    return {"trigger": trigger, "effects": list(effects)}


# (key, name, rarity, applies_to, text, extra fields, icon look)
ITEMS = [
    ("quaking_tread", "Quaking Tread", "rare", ["unit", "champion"], "When summoned: Deal 2 to all enemies and grant me +2|+0.",
     {"abilities": [ab("on_summon", {"op": "damage", "target": "all_enemies", "amount": 2}, {"op": "buff", "target": "self", "power": 2, "health": 0, "duration": "permanent"})]},
     "a cracked stone boot print with dust rising from a shaking ground"),
    ("giants_tithe", "Giant's Tithe", "rare", ["unit"], "When summoned: Draw 2 and refill 2 mana.",
     {"abilities": [ab("on_summon", {"op": "draw", "amount": 2}, {"op": "refill_mana", "amount": 2})]},
     "a huge iron offering bowl heaped with sealed scrolls"),
    ("thunder_crown", "Thunder Crown", "epic", ["unit", "champion"], "Overwhelm. When I attack: Stun the strongest enemy.",
     {"keywords": ["overwhelm"], "abilities": [ab("on_attack", {"op": "stun", "target": "strongest_enemy"})]},
     "a jagged bronze crown crackling with forked lightning"),
    ("warhost_bell", "Warhost Bell", "epic", ["unit"], "When summoned: Rally and grant other allies +1|+1.",
     {"abilities": [ab("on_summon", {"op": "rally"}, {"op": "buff", "target": "other_allies", "power": 1, "health": 1, "duration": "permanent"})]},
     "a great war bell hung from a banner pole, ringing"),
    ("mountain_root", "Mountain Root", "rare", ["unit", "champion"], "Tough and Regeneration.",
     {"keywords": ["tough", "regeneration"]},
     "a gnarled root wrapped around a boulder, glowing green at the heart"),
    ("lightened_load", "Lightened Load", "epic", ["unit", "spell"], "Costs 2 less. Only fits cards that cost 7 or more.",
     {"cost": -2, "min_cost": 7},
     "a heavy pack whose straps are being cut, feathers drifting out"),
    ("avalanche_spur", "Avalanche Spur", "rare", ["unit"], "When I strike the enemy Nexus: Refill 3 mana.",
     {"abilities": [ab("on_nexus_strike", {"op": "refill_mana", "amount": 3})]},
     "a spiked iron spur trailing a stream of blue mana snow"),
    ("elder_bulwark", "Elder Bulwark", "rare", ["unit", "champion"], "When I block: Grant me +2|+4 this round.",
     {"abilities": [ab("on_block", {"op": "buff", "target": "self", "power": 2, "health": 4, "duration": "round"})]},
     "an ancient tower shield carved with mountain runes"),
    ("hearth_of_titans", "Hearth of Titans", "epic", ["champion"], "When summoned: Heal your Nexus 4 and draw 1.",
     {"abilities": [ab("on_summon", {"op": "heal", "target": "own_nexus", "amount": 4}, {"op": "draw", "amount": 1})]},
     "a giant stone hearth with a warm golden fire"),
    ("deep_well", "Deep Well Sigil", "rare", ["spell"], "Also refill 3 mana.",
     {"effects": [{"op": "refill_mana", "amount": 3}]},
     "a deep stone well brimming with glowing blue water"),
    ("landslide_rune", "Landslide Rune", "epic", ["spell"], "Also deal 2 to all enemies, then Stun the strongest enemy.",
     {"effects": [{"op": "damage", "target": "all_enemies", "amount": 2}, {"op": "stun", "target": "strongest_enemy"}]},
     "a rune stone splitting as rocks tumble down a slope"),
    ("sages_margin", "Sage's Margin", "rare", ["spell"], "Also draw 2 and grant your allies +1|+0 this round.",
     {"effects": [{"op": "draw", "amount": 2}, {"op": "buff", "target": "all_allies", "power": 1, "health": 0, "duration": "round"}]},
     "an old book with glowing notes written in its margins"),
]


def build():
    items, looks = [], {}
    for key, name, rarity, slots, text, extra, look in ITEMS:
        iid = "base:item_big_" + key
        it = {"id": iid, "name": name, "rarity": rarity, "applies_to": slots, "archetype": "big_cards", "text": text,
              "min_cost": BIG}
        it.update(extra)
        items.append(card_wording.reword(it, "items"))
        looks[iid] = look
    return {"schema_version": 1, "items": items}, looks


def main():
    data, looks = build()
    text = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    ltext = json.dumps(looks, indent=2, ensure_ascii=False) + "\n"
    if "--check" in sys.argv:
        same = os.path.exists(OUT) and open(OUT, encoding="utf-8").read() == text \
            and os.path.exists(LOOKS) and open(LOOKS, encoding="utf-8").read() == ltext
        print("big-card items up to date" if same else "big-card items changed: run python tools/items_big_cards.py")
        return 0 if same else 1
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    with open(LOOKS, "w", encoding="utf-8") as f:
        f.write(ltext)
    print(f"wrote {len(data['items'])} big-card items")
    return 0


if __name__ == "__main__":
    sys.exit(main())
