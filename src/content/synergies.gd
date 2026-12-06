extends RefCounted
# Synergy buckets (content kind "synergies", content/base/synergies.json): playstyle groups such as Swarm,
# Spellcraft or Equipment. Every champion names 1 to 3 of them in its "synergies" field (main one first;
# tools/synergy_buckets.py writes them for bundled champions). A card fits a bucket when one of the bucket's
# "rules" matches it; inside a rule every field given must match:
#   types, subtypes, min_cost, max_cost, keywords (printed or granted by grant_keyword), triggers, ops (+ targets).
# AdventureRun uses this to favour fitting cards in card rewards and shops, and fitting support champions.
# tools/synergy_buckets.py holds the same matcher in Python for the content checks.

const RULE_KEYS = ["types", "subtypes", "min_cost", "max_cost", "keywords", "triggers", "ops", "targets"]
const MAX_BUCKETS = 3
const CACHE = "synergy_cache"

# Every bucket id, in load order.
static func ids(db) -> Array:
	return db.synergies.keys()

static func name_of(db, sid) -> String:
	return str(db.synergies.get(sid, {}).get("name", sid))

# The champion's buckets: its own "synergies" (known ids only), or for a champion without them (an older
# custom one) the two buckets most of its starting deck fits.
static func of_champion(db, champ_id) -> Array:
	var c = db.champions.get(champ_id, {})
	var own = c.get("synergies", null)
	if typeof(own) == TYPE_ARRAY:
		var out = []
		for sid in own:
			if db.synergies.has(sid) and not out.has(sid):
				out.append(sid)
		if not out.is_empty():
			return out.slice(0, MAX_BUCKETS)
	return _guess(db, c)

static func _guess(db, champ) -> Array:
	var counts = {}
	var deck = db.decks.get(champ.get("starter_deck", ""), {}).get("cards", {})
	for cid in deck:
		for sid in of_card(db, cid):
			counts[sid] = counts.get(sid, 0) + int(deck[cid])
	var order = counts.keys()
	order.sort_custom(func(a, b): return counts[a] > counts[b] or (counts[a] == counts[b] and str(a) < str(b)))
	return order.slice(0, 2)

# The buckets a card fits (items and hand changes are ignored: the base card decides).
static func of_card(db, card_id) -> Array:
	var id = db.base_of(card_id)
	var card = db.cards.get(id, null)
	if card == null:
		return []
	var cache = db.get_meta(CACHE) if db.has_meta(CACHE) else {}
	var hit = cache.get(id, null)
	if hit != null and is_same(hit[0], card):
		return hit[1]
	var f = features(card)
	var out = []
	for sid in db.synergies:
		for rule in db.synergies[sid].get("rules", []):
			if typeof(rule) == TYPE_DICTIONARY and rule_matches(rule, card, f):
				out.append(sid)
				break
	cache[id] = [card, out]
	db.set_meta(CACHE, cache)
	return out

static func fits(db, card_id, buckets: Array) -> bool:
	if buckets.is_empty():
		return false
	for sid in of_card(db, card_id):
		if buckets.has(sid):
			return true
	return false

# Buckets two champions share.
static func shared(db, a, b) -> Array:
	var theirs = of_champion(db, b)
	return of_champion(db, a).filter(func(s): return theirs.has(s))

# Keywords (printed or granted), effect ops with their targets, and ability triggers of a card.
static func features(card) -> Dictionary:
	var f = {"keywords": {}, "ops": [], "triggers": {}}
	for k in card.get("keywords", []):
		f["keywords"][k] = true
	_walk(card.get("abilities", []), f)
	_walk(card.get("effects", []), f)
	return f

static func _walk(x, f):
	if typeof(x) == TYPE_DICTIONARY:
		if typeof(x.get("op")) == TYPE_STRING:
			var t = x.get("target", "")
			f["ops"].append([x["op"], t if typeof(t) == TYPE_STRING else ""])
			if x["op"] == "grant_keyword" and typeof(x.get("keyword")) == TYPE_STRING:
				f["keywords"][x["keyword"]] = true
		if typeof(x.get("trigger")) == TYPE_STRING:
			f["triggers"][x["trigger"]] = true
		for v in x.values():
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_walk(v, f)
	elif typeof(x) == TYPE_ARRAY:
		for v in x:
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_walk(v, f)

static func rule_matches(rule: Dictionary, card: Dictionary, f: Dictionary) -> bool:
	if rule.has("types") and not rule["types"].has(card.get("type", "")):
		return false
	if rule.has("subtypes") and not card.get("subtypes", []).any(func(s): return rule["subtypes"].has(s)):
		return false
	if rule.has("min_cost") and int(card.get("cost", 0)) < int(rule["min_cost"]):
		return false
	if rule.has("max_cost") and int(card.get("cost", 0)) > int(rule["max_cost"]):
		return false
	if rule.has("keywords") and not rule["keywords"].any(func(k): return f["keywords"].has(k)):
		return false
	if rule.has("triggers") and not rule["triggers"].any(func(t): return f["triggers"].has(t)):
		return false
	if rule.has("ops"):
		var found = false
		for pair in f["ops"]:
			if rule["ops"].has(pair[0]) and (not rule.has("targets") or rule["targets"].has(pair[1])):
				found = true
				break
		if not found:
			return false
	return true

# Problems with a bucket definition (used by the content validator for packs).
static func problems(entry: Dictionary) -> Array:
	var out = []
	if typeof(entry.get("description")) != TYPE_STRING:
		out.append("needs a description")
	var rules = entry.get("rules")
	if typeof(rules) != TYPE_ARRAY or rules.is_empty():
		return out + ["needs at least one rule"]
	for r in rules:
		if typeof(r) != TYPE_DICTIONARY or r.is_empty():
			out.append("each rule must be an object")
			continue
		for k in r:
			if not RULE_KEYS.has(k):
				out.append("unknown rule field " + str(k))
			elif k in ["min_cost", "max_cost"]:
				if typeof(r[k]) != TYPE_INT or r[k] < 0 or r[k] > 30:
					out.append(k + " must be 0 to 30")
			elif typeof(r[k]) != TYPE_ARRAY or r[k].any(func(v): return typeof(v) != TYPE_STRING):
				out.append(k + " must be a list of names")
		if r.has("targets") and not r.has("ops"):
			out.append("targets goes with ops")
	return out
