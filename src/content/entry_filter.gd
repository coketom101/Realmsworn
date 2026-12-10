extends RefCounted
# Filters for lists of powers, relics and items (the run viewer's Powers and Items tabs, the champion page's relic
# picker): pure, tested in tests/suites/card_filters.gd. An entry is {id, name, text, rarity, kind} (an item entry has
# "item" and the "card" carrying it). Cards have their own rules in src/content/card_library.gd.
const CardLibrary = preload("res://src/content/card_library.gd")

# The entries that pass these filters: {text, rarities, kinds, keywords}. Every word of the text must appear in the
# name, text, kind or rarity (and for items, the card carrying it); a keyword matches when the power, relic or item
# prints or grants it (CardLibrary.entry_keywords).
static func filter(db, list, f) -> Array:
	var words = Array(str(f.get("text", "")).strip_edges().to_lower().split(" ", false))
	var out = []
	for e in list:
		if not f.get("rarities", []).is_empty() and not f["rarities"].has(str(e.get("rarity", "common"))):
			continue
		var kind = "item" if e.has("item") else str(e.get("kind", "power"))
		if not f.get("kinds", []).is_empty() and not f["kinds"].has(kind):
			continue
		if not f.get("keywords", []).is_empty():
			var own = keyword_ids(db, e)
			if not f["keywords"].any(func(k): return own.has(k)):
				continue
		if not words.is_empty():
			var hay = ("%s %s %s %s %s" % [e.get("name", ""), e.get("text", ""), kind, e.get("rarity", ""),
				db.cards.get(str(e.get("card", "")), {}).get("name", "")]).to_lower()
			if not words.all(func(w): return hay.contains(w)):
				continue
		out.append(e)
	return out

static func keyword_ids(db, e) -> Array:
	var id = str(e.get("item", e.get("id", "")))
	var src = db.items.get(id, {}) if e.has("item") else db.ability_source(id)
	return CardLibrary.entry_keywords(db, src) if src != null else []

# [[keyword id, count], ...] over these entries, most first (the keyword chips of the filter bar).
static func keyword_counts(db, list) -> Array:
	var counts = {}
	for e in list:
		for k in keyword_ids(db, e):
			counts[k] = counts.get(k, 0) + 1
	var out = []
	for k in counts:
		out.append([k, counts[k]])
	out.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else str(a[0]) < str(b[0]))
	return out

# The rarities these entries have, common first (the filter bar's RARITY chips).
static func rarities(list) -> Array:
	var order = ["common", "rare", "epic", "legendary"]
	var out = []
	for e in list:
		var r = str(e.get("rarity", "common"))
		if not out.has(r):
			out.append(r)
	out.sort_custom(func(a, b): return (order.find(a) if order.has(a) else 99) < (order.find(b) if order.has(b) else 99))
	return out
