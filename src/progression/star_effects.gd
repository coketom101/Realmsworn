extends RefCounted
# Bonus-star effects that shape a whole adventure (Thomas, 2026-12-06: bonus stars should change how a champion
# plays, not just add Nexus, gold and healing). They sit beside the older star/level reward keys (max_nexus,
# start_gold, heal_bonus, relic_slots, revives, rerolls, powers, cards, relics, items) and are added up by
# Progression.combine_bonuses, copied into the run by AdventureRun.start and used by the run:
#
#   acquire_items  [{"bucket": synergy id, "item": item id}, ...]  cards of that synergy bucket you gain during the
#                  adventure (rewards, shops, events, draft) arrive with the item, when the item fits the card type
#   support_items  [item id, ...]  every support champion that joins you: its champion card copies get these items
#   perks          {name: number}  run rules (PERKS below): more reward options, cheaper shops, better supports
#
# tools/bonus_stars_pass.py writes these onto the five bonus stars of every constellation.
const Synergies = preload("res://src/content/synergies.gd")

const KEYS = ["acquire_items", "support_items", "perks"]

# perk -> [min, max, text with %d]
const PERKS = {
	"card_options": [1, 3, "Card rewards offer %d more card(s)."],
	"power_options": [1, 3, "Power rewards offer %d more power(s)."],
	"item_options": [1, 3, "Item rewards offer %d more item(s)."],
	"support_options": [1, 3, "Support champion offers show %d more champion(s)."],
	"support_item_bonus": [1, 3, "Support champions arrive with %d more item(s) on their cards."],
	"shop_discount": [5, 50, "Shop prices are %d%% lower."],
}

# Adds `effect`'s keys into the running total `b` (Progression.combine_bonuses).
static func merge(b, effect):
	for e in effect.get("acquire_items", []):
		if typeof(e) == TYPE_DICTIONARY and not b["acquire_items"].has(e):
			b["acquire_items"].append(e.duplicate())
	for id in effect.get("support_items", []):
		if not b["support_items"].has(id):
			b["support_items"].append(id)
	var perks = effect.get("perks", {})
	if typeof(perks) == TYPE_DICTIONARY:
		for k in perks:
			b["perks"][k] = int(b["perks"].get(k, 0)) + int(perks[k])

# The perk total, capped at its maximum (0 when absent).
static func perk(perks, name) -> int:
	if typeof(perks) != TYPE_DICTIONARY or not PERKS.has(name):
		return 0
	return clampi(int(perks.get(name, 0)), 0, int(PERKS[name][1]))

# The card a gained card becomes: each acquire entry whose bucket the card fits adds its item (if it fits).
static func on_acquire(db, card_id, entries) -> String:
	var id = card_id
	if entries.is_empty() or db.cards.get(db.base_of(card_id), {}).get("champion", false):
		return id
	for e in entries:
		var item = str(e.get("item", ""))
		var bucket = str(e.get("bucket", ""))
		if item == "" or (bucket != "" and not Synergies.fits(db, db.base_of(id), [bucket])):
			continue
		if db.why_no_item(id, item) == "":
			var with = db.with_item(id, item)
			if with != "":
				id = with
	return id

# Readable lines for the star map, the Stars tab and the studio (one per effect part).
static func describe(db, effect) -> Array:
	var lines = []
	var names = {"max_nexus": "+%d starting Nexus health", "start_gold": "+%d starting gold", "heal_bonus": "Healers restore %d more",
		"regen": "Regen %d: heal after every battle won",
		"vision": "+%d map sight: see stops further ahead",
		"relic_slots": "+%d relic slot", "rerolls": "+%d reroll", "revives": "+%d revive"}
	for key in names:
		if int(effect.get(key, 0)) > 0:
			lines.append(names[key] % int(effect[key]))
	for pw in effect.get("powers", []):
		var src = db.ability_source(pw)
		if src != null:
			lines.append("Power: %s - %s" % [src.get("name", pw), src.get("text", "")])
	for cid in effect.get("cards", []):
		if db.cards.has(cid):
			lines.append("Adds %s to the starting deck" % db.cards[cid]["name"])
	for pair in effect.get("items", []):
		if typeof(pair) == TYPE_DICTIONARY and db.cards.has(pair.get("card", "")) and db.items.has(pair.get("item", "")):
			var it = db.items[pair["item"]]
			lines.append("Your %s cards start with %s (%s)" % [db.cards[pair["card"]]["name"], it["name"], it.get("text", "")])
	for e in effect.get("acquire_items", []):
		if typeof(e) == TYPE_DICTIONARY and db.items.has(e.get("item", "")):
			var it = db.items[e["item"]]
			var what = _slots_text(it.get("applies_to", []))
			var bucket = db.synergies.get(e.get("bucket", ""), {}).get("name", "")
			lines.append("%s %s you gain in adventures arrive with %s (%s)" % [bucket if bucket != "" else "All", what, it["name"], it.get("text", "")])
	for id in effect.get("support_items", []):
		if db.items.has(id):
			lines.append("Support champions that join you gain %s (%s)" % [db.items[id]["name"], db.items[id].get("text", "")])
	var perks = effect.get("perks", {})
	if typeof(perks) == TYPE_DICTIONARY:
		for k in PERKS:
			if int(perks.get(k, 0)) > 0:
				lines.append(PERKS[k][2] % int(perks[k]))
	return lines

static func _slots_text(slots) -> String:
	var words = {"unit": "units", "champion": "champions", "spell": "spells", "equipment": "equipment", "landmark": "landmarks"}
	var out = []
	for s in slots:
		if s != "champion":
			out.append(words.get(s, s))
	return "cards" if out.is_empty() else " and ".join(PackedStringArray(out))

# The picture source of a star: its first power, else the first item it gives. [kind, id] or [] (ArtFolder kinds).
static func picture_source(effect) -> Array:
	var out = []
	for pw in effect.get("powers", []):
		out.append(["powers", pw])
	for pair in effect.get("items", []):
		if typeof(pair) == TYPE_DICTIONARY:
			out.append(["items", pair.get("item", "")])
	for e in effect.get("acquire_items", []):
		if typeof(e) == TYPE_DICTIONARY:
			out.append(["items", e.get("item", "")])
	for id in effect.get("support_items", []):
		out.append(["items", id])
	return out
