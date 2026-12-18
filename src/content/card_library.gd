extends RefCounted
# The card library's rules (no UI): what region, rarity, set and kind each card shows as, filtering and grouping.
# Used by the Cards screen (src/ui/cards_screen.gd) and tested on its own.

const CardDB = preload("res://src/engine/card_db.gd")
const CardRefs = preload("res://src/ui/card_refs.gd")
const KINDS = ["champion", "unit", "spell", "landmark", "equipment"]
const KIND_NAMES = {"champion": "Champions", "unit": "Units", "spell": "Spells", "landmark": "Landmarks", "equipment": "Equipment"}
const RARITY_ORDER = ["common", "rare", "epic", "legendary", "champion"]
const NEUTRAL = "Neutral"

var db
var _regions = {}    # card id -> region name, built once per database
var _sorted = []     # all_ids(), made once (a library is made for one database)
var _hay = {}        # card id -> its search text (lower case), made on first search
var _kw_of = {}      # card id -> keyword ids it prints or grants, made on first keyword filter

# One library per database, shared by every screen that filters cards (building one reads every champion and sorts
# every card: the deckbuilder made a new one on each tap before 2026-12-10).
static var _shared = null

static func shared(card_db):
	if _shared == null or not is_same(_shared.db, card_db) or _shared._size != card_db.cards.size():
		_shared = new(card_db)
	return _shared

var _size = 0

# An empty filter set: every key the library and the filter bar (src/ui/filter_bar.gd) read.
static func blank() -> Dictionary:
	return {"text": "", "costs": [], "regions": [], "kinds": [], "rarities": [], "sets": [], "keywords": [], "keyword": "", "collectible": "all"}

func _init(card_db):
	db = card_db
	_size = card_db.cards.size()
	_build_regions()

# A champion's region is given as "Placeholder: Crimson Reach" in the base game; the library shows "Crimson Reach".
static func clean_region(r):
	var s = str(r).strip_edges()
	if s.begins_with("Placeholder:"):
		s = s.substr(12).strip_edges()
	return s

# Cards take the region of the champion that owns them: its champion card, every form it levels into,
# its starter deck and its level reward cards. A card that several regions share is Neutral.
func _build_regions():
	var seen = {}
	var ids = db.champions.keys()
	ids.sort()
	for cid in ids:
		var ch = db.champions[cid]
		var region = clean_region(ch.get("region", ""))
		if region == "":
			continue
		var owned = []
		var todo = [str(ch.get("card", ""))]
		for form in ch.get("forms", []):
			todo.append(str(form))
		var guard = 0
		# Every form, including each branch of a level_paths champion.
		while not todo.is_empty() and guard < 20:
			var card = str(todo.pop_front())
			guard += 1
			if card == "" or not db.cards.has(card) or owned.has(card):
				continue
			owned.append(card)
			todo.append_array(CardDB.level_forms(db.cards[card]))
		if str(ch.get("champion_spell", "")) != "":
			owned.append(str(ch["champion_spell"]))
		var deck = db.decks.get(ch.get("starter_deck", ""), {})
		for entry in deck.get("cards", {}):
			owned.append(str(entry))
		for r in ch.get("level_rewards", []):
			for c in r.get("reward", {}).get("cards", []):
				owned.append(str(c))
		for id in owned:
			if not seen.has(id):
				seen[id] = {}
			seen[id][region] = true
	for id in seen:
		_regions[id] = seen[id].keys()[0] if seen[id].size() == 1 else NEUTRAL

func region_of(id):
	var c = db.cards.get(id, {})
	if str(c.get("region", "")).strip_edges() != "":
		return str(c["region"]).strip_edges()
	return _regions.get(id, _regions.get(CardDB.base_of(id), NEUTRAL))

func kind_of(id):
	var c = db.cards.get(id, {})
	return "champion" if c.get("champion", false) else str(c.get("type", "unit"))

func rarity_of(id):
	var c = db.cards.get(id, {})
	if c.get("champion", false):
		return "champion"
	return str(c.get("rarity", "common"))

# The set is the pack a card comes from: the part of its id before ":".
func set_of(id):
	return str(id).get_slice(":", 0)

func cost_bucket(id):
	return min(int(db.cards.get(id, {}).get("cost", 0)), 7)

func all_ids():
	if _sorted.is_empty():
		# each card's sort key made once (building it inside the comparison made opening the library slow)
		# one string per card, "<key>\t<id>", sorted natively (a sort_custom over 10,000 cards took ~50 ms on a desktop)
		var lines = PackedStringArray()
		for id in db.content_card_ids():
			lines.append(_sort_line(id))
		_sort_lines(lines)
	return _sorted.duplicate()

func _sort_line(id) -> String:
	return "%s\t%s" % [_sort_key(id), id]

func _sort_lines(lines):
	lines.sort()
	_sorted = []
	for line in lines:
		_sorted.append(line.get_slice("\t", 1))

func _sort_key(id):
	var c = db.cards[id]
	return "%03d %s" % [int(c.get("cost", 0)), str(c.get("name", "")).to_lower()]

# filters: {text, costs: [0..7], regions: [], kinds: [], rarities: [], sets: [], keywords: [], keyword, collectible: "all"|"collectible"|"other"}
# Within one filter any picked value matches; different filters must all match. Empty means "any". Every word of
# the text must appear in the card's name, text, subtypes, keywords, region or type. keywords: the card prints or
# grants one of them (keywords_of); keyword (one id, the older single pick) must be printed on the card.
func matches(id, f):
	var c = db.cards.get(id, {})
	var words = str(f.get("text", "")).strip_edges().to_lower().split(" ", false)
	if not words.is_empty():
		var hay = search_text(id)
		for w in words:
			if not hay.contains(w):
				return false
	if not f.get("costs", []).is_empty() and not f["costs"].has(cost_bucket(id)):
		return false
	if not f.get("regions", []).is_empty() and not f["regions"].has(region_of(id)):
		return false
	if not f.get("kinds", []).is_empty() and not f["kinds"].has(kind_of(id)):
		return false
	if not f.get("rarities", []).is_empty() and not f["rarities"].has(rarity_of(id)):
		return false
	if not f.get("sets", []).is_empty() and not f["sets"].has(set_of(id)):
		return false
	var kw_pick = str(f.get("keyword", ""))
	if kw_pick != "" and not c.get("keywords", []).has(kw_pick):
		return false
	if not f.get("keywords", []).is_empty():
		var own = keywords_of(id)
		if not f["keywords"].any(func(k): return own.has(k)):
			return false
	match str(f.get("collectible", "all")):
		"collectible":
			if c.get("token", false):
				return false
		"other":
			if not c.get("token", false):
				return false
	return true

# What a text search looks through, lower case: name, rules text, subtypes, keyword names, region and type.
func search_text(id) -> String:
	if not _hay.has(id):
		var c = db.cards.get(id, {})
		var parts = [str(c.get("name", "")), str(c.get("text", "")), " ".join(PackedStringArray(c.get("subtypes", []))), region_of(id),
			KIND_NAMES.get(kind_of(id), "")]
		for kw in c.get("keywords", []):
			parts.append(str(db.keywords.get(kw, {}).get("name", kw)))
		_hay[id] = " ".join(PackedStringArray(parts)).to_lower()
	return _hay[id]

# The keywords a card prints, then the ones its effects grant or name (a spell that gives Elusive counts as an
# Elusive card, as card games' keyword filters do). Read from the effect data only (CardRefs._keyword_walk).
func keywords_of(id) -> Array:
	if not _kw_of.has(id):
		if _granted == null:
			_load_granted()
		var c = db.cards.get(id, {})
		var out = []
		for k in c.get("keywords", []):
			if not out.has(str(k)):
				out.append(str(k))
		var more = _granted.get(id, null)
		if more == null and not _granted_done:
			more = entry_keywords(db, c).filter(func(k): return not out.has(k))   # a card the saved list does not know
		for k in (more if more != null else []):
			if not out.has(str(k)):
				out.append(str(k))
		_kw_of[id] = out
	return _kw_of[id]

# The keywords cards grant on top of the ones they print, for every content card: walking every card's effects takes
# about 250 ms on a desktop (2026-12-10), so the list is saved under user://card_keywords, named after db.content_key
# like the Codex index, and read back on later opens. Content without a key is never saved (tests).
const GRANTED_FORMAT = 1
static var cache_dir = "user://card_keywords"
static var cache_enabled = true
var _granted = null       # card id -> PackedStringArray of keywords it grants but does not print
var _granted_done = false # _granted covers every content card

func _granted_path() -> String:
	if not cache_enabled or str(db.content_key) == "":
		return ""
	return cache_dir.path_join("kw_%s.bin" % str(db.content_key).md5_text())

func _load_granted():
	while not warm_step(1 << 40):
		pass

# Builds the granted-keyword list a slice at a time (budget in microseconds), so the home menu can make it while the
# player looks at the menu (src/ui/script_warmup.gd) instead of the first visit to the cards library paying ~250 ms
# on a desktop (about a second on a phone) after every update. True once the list is complete (and saved).
var _queue = []      # content card ids still to walk
var _walked = 0

func warm_step(budget_usec) -> bool:
	if _granted_done:
		return true
	var start = Time.get_ticks_usec()
	if _granted == null:
		_granted = {}
		if _read_saved():
			return true
		_queue = db.content_card_ids()
		_walked = 0
	while _walked < _queue.size():
		var id = _queue[_walked]
		_walked += 1
		var c = db.cards.get(id, {})
		var printed = c.get("keywords", [])
		var more = PackedStringArray(entry_keywords(db, c).filter(func(k): return not printed.has(k)))
		if not more.is_empty():
			_granted[id] = more
		if Time.get_ticks_usec() - start >= budget_usec and _walked < _queue.size():
			return false
	_granted_done = true
	_queue = []
	_save_granted()
	return true

# After warm_step: the sorted card list and every card's keyword list, which the cards library's first visit made in
# one go (~50 ms on a desktop), a slice at a time. True when done.
var _warm_ids = []
var _warm_lines = PackedStringArray()
var _primed = 0

func warm_keywords(budget_usec) -> bool:
	var start = Time.get_ticks_usec()
	if _sorted.is_empty():
		if _warm_ids.is_empty():
			_warm_ids = db.content_card_ids()
		while _warm_lines.size() < _warm_ids.size():
			_warm_lines.append(_sort_line(_warm_ids[_warm_lines.size()]))
			if Time.get_ticks_usec() - start >= budget_usec:
				return false
		_sort_lines(_warm_lines)
		_warm_ids = []
		_warm_lines = PackedStringArray()
		return false   # the keyword lists from the next frame on
	while _primed < _sorted.size():
		keywords_of(_sorted[_primed])
		_primed += 1
		if Time.get_ticks_usec() - start >= budget_usec and _primed < _sorted.size():
			return false
	return true

func _read_saved() -> bool:
	var path = _granted_path()
	if path == "" or not FileAccess.file_exists(path):
		return false
	var f = FileAccess.open(path, FileAccess.READ)
	var data = f.get_var() if f != null else null
	if typeof(data) == TYPE_DICTIONARY and int(data.get("format", 0)) == GRANTED_FORMAT and str(data.get("key", "")) == str(db.content_key) \
			and typeof(data.get("granted")) == TYPE_DICTIONARY:
		_granted = data["granted"]
		_granted_done = true
		return true
	return false

func _save_granted():
	var path = _granted_path()
	if path == "":
		return
	DirAccess.make_dir_recursive_absolute(cache_dir)
	for name in DirAccess.get_files_at(cache_dir):   # only the newest: a game that changes packs makes a new one each time
		if name.begins_with("kw_") and name.ends_with(".bin"):
			DirAccess.remove_absolute(cache_dir.path_join(name))
	var tmp = "%s.%d.tmp" % [path, OS.get_process_id()]
	var out = FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return
	out.store_var({"format": GRANTED_FORMAT, "key": str(db.content_key), "granted": _granted})
	out.close()
	DirAccess.rename_absolute(tmp, path)

# The same for any entry: a card, power, relic or item dictionary (printed "keywords" first).
static func entry_keywords(card_db, src) -> Array:
	var out = []
	for k in src.get("keywords", []):
		if not out.has(str(k)):
			out.append(str(k))
	# Most cards grant nothing: one look at the whole entry as text (native, fast) skips the walk for them, which
	# kept the first open of the library ~300 ms faster (2026-12-10). The words are CardRefs.KEYWORD_KEYS' and the
	# references it follows (powers, items).
	var flat = JSON.stringify(src)
	if not (flat.contains("\"keyword") or flat.contains("\"grant\"") or flat.contains("\"gain\"") or flat.contains("\"with") or flat.contains("\"power\":\"")
			or flat.contains("\"powers\":[") or flat.contains("\"item\":\"") or flat.contains("\"items\":[")):
		return out
	CardRefs._keyword_walk(card_db, src, out, {}, 0, [])
	return out.filter(func(k): return card_db.keywords.has(k))

# [[keyword id, how many of `ids` print or grant it], ...], most first (names break ties).
func keyword_counts(ids) -> Array:
	var counts = {}
	for id in ids:
		for k in keywords_of(id):
			if db.keywords.has(k):
				counts[k] = counts.get(k, 0) + 1
	var out = []
	for k in counts:
		out.append([k, counts[k]])
	out.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else keyword_name(a[0]) < keyword_name(b[0]))
	return out

# keyword_counts over the cards these filters leave, kept like filtered() (the filter bar asks on every redraw).
var _kw_memo = {}

func keyword_counts_for(f) -> Array:
	var key = JSON.stringify(f, "", true)
	if not _kw_memo.has(key):
		if _kw_memo.size() > 30:
			_kw_memo.clear()
		_kw_memo[key] = keyword_counts(filtered(f))
	return _kw_memo[key]

func keyword_name(k) -> String:
	return str(db.keywords.get(k, {}).get("name", k))

# The same filters give the same list for this library (going back to the Cards screen re-asks for it).
var _filter_memo = {}

func filtered(f):
	var key = JSON.stringify(f, "", true)
	if not _filter_memo.has(key):
		if _filter_memo.size() > 50:
			_filter_memo.clear()
		_filter_memo[key] = all_ids().filter(func(id): return matches(id, f))
	return _filter_memo[key].duplicate()

# Groups a list into [[heading, [ids]], ...] by "kind", "region", "cost" or "none".
func grouped(ids, by):
	if by == "none":
		return [["All cards", ids]]
	var groups = {}
	for id in ids:
		var key = ""
		match by:
			"kind":
				key = kind_of(id)
			"region":
				key = region_of(id)
			"cost":
				key = cost_bucket(id)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(id)
	var keys = groups.keys()
	if by == "kind":
		keys.sort_custom(func(a, b): return KINDS.find(a) < KINDS.find(b))
	else:
		keys.sort()
		if by == "region" and keys.has(NEUTRAL):
			keys.erase(NEUTRAL)
			keys.append(NEUTRAL)
	var out = []
	for k in keys:
		var heading = str(k)
		if by == "kind":
			heading = KIND_NAMES.get(k, str(k).capitalize())
		elif by == "cost":
			heading = "%s mana" % ("7+" if int(k) >= 7 else str(k))
		out.append([heading, groups[k]])
	return out

# The choices each filter offers, from the loaded content.
# Both lists are made once per library (one library per database; the Cards screen asks on every redraw).
var _region_names = null
var _set_ids = null

func region_names():
	if _region_names == null:
		_region_names = _make_region_names()
	return _region_names.duplicate()

func _make_region_names():
	var out = {}
	for id in db.content_card_ids():
		out[region_of(id)] = true
	var list = out.keys()
	list.sort()
	if list.has(NEUTRAL):
		list.erase(NEUTRAL)
		list.append(NEUTRAL)
	return list

func set_ids():
	if _set_ids == null:
		_set_ids = _make_set_ids()
	return _set_ids.duplicate()

func _make_set_ids():
	var out = {}
	for id in db.content_card_ids():
		out[set_of(id)] = true
	var list = out.keys()
	list.sort()
	if list.has("base"):
		list.erase("base")
		list.insert(0, "base")
	return list

func keyword_ids():
	var out = {}
	for id in db.content_card_ids():
		for kw in db.cards[id].get("keywords", []):
			out[kw] = true
	var list = out.keys()
	list.sort_custom(func(a, b): return str(db.keywords.get(a, {}).get("name", a)) < str(db.keywords.get(b, {}).get("name", b)))
	return list
