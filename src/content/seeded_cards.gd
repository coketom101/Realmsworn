extends RefCounted
# Seeded deck cards (Thomas, 2026-12-08, testing Celandine: "show the number of that said item in the deck"):
# cards that matter while they sit in a deck, because something puts them there or they go off when drawn
# (Chimes, Hexes and Fortunes planted in the enemy deck, Talismans, Armed charges, Glimpses, Sacred Scarabs...).
# The battle's deck piles show how many are left (main._deck_pile).
#   of(db) -> {card base id: {"group": name, "planted": true when it is put into the OTHER side's deck}}
#   counts(db, deck, own) -> [[group, n], ...] most first; own false lists only cards planted there by the viewer
const MAX_GROUPS = 3

static var _cache = {}   # db instance id -> of(db)

static func of(db) -> Dictionary:
	var key = db.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var saved = _load_saved(db)
	if saved != null:
		_cache[key] = saved
		return saved
	var out = _build(db)
	_cache[key] = out
	_save(db, out)
	return out

# Walking every card, power, relic, item and keyword takes ~170 ms on a desktop (more on a phone), and the first
# battle's deck piles asked for it as the battle opened (game feel, 2026-12-18): the answer is saved under
# user://seeded_cache, named after db.content_key (the exact content loaded), like the Codex index. Content without
# a key is never saved.
const SAVE_FORMAT = 1
static var cache_dir = "user://seeded_cache"   # tests point it elsewhere
static var save_enabled = true

static func _saved_path(db) -> String:
	if not save_enabled or str(db.get("content_key")) in ["", "<null>"]:
		return ""
	return cache_dir.path_join("seeded_%s.bin" % str(db.content_key).md5_text())

static func _load_saved(db) -> Variant:
	var path = _saved_path(db)
	if path == "" or not FileAccess.file_exists(path):
		return null
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var data = f.get_var()
	if typeof(data) != TYPE_DICTIONARY or int(data.get("format", 0)) != SAVE_FORMAT or str(data.get("key", "")) != str(db.content_key) \
			or typeof(data.get("cards")) != TYPE_DICTIONARY:
		return null
	return data["cards"]

static func _save(db, out):
	var path = _saved_path(db)
	if path == "":
		return
	DirAccess.make_dir_recursive_absolute(cache_dir)
	for name in DirAccess.get_files_at(cache_dir):   # only the newest: a game that changes packs makes a new one
		if name.begins_with("seeded_") and cache_dir.path_join(name) != path:
			DirAccess.remove_absolute(cache_dir.path_join(name))
	var tmp = "%s.%d.tmp" % [path, OS.get_process_id()]
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"format": SAVE_FORMAT, "key": str(db.content_key), "cards": out})
	f.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)

static func _build(db) -> Dictionary:
	var out = {}
	for id in db.cards:
		var c = db.cards[id]
		if c.get("chime", false) or c.get("hex", false) or c.get("talisman", false):
			out[id] = {"group": group_of(db, id), "planted": c.get("hex", false)}
		else:
			for kw in c.get("keywords", []):
				var k = db.keywords.get(kw, {})
				if typeof(k) == TYPE_DICTIONARY and k.get("plant_when_drawn", false):
					out[id] = {"group": group_of(db, id), "planted": false}
	# whatever an effect shuffles into a deck (side "enemy": planted in the opponent's)
	var found = []
	for kind in ["cards", "powers", "relics", "items", "keywords"]:
		var table = db.get(kind)
		if typeof(table) != TYPE_DICTIONARY:
			continue
		for id in table:
			var here = []
			_walk(table[id], here, 0)
			for f in here:
				if str(f[0]) != str(id):   # a card that only shuffles itself back (Flicker Moth) is an ordinary card
					found.append(f)
	for f in found:
		var cid = str(f[0])
		if not db.cards.has(cid) or db.cards[cid].get("champion", false):
			continue   # champions shuffled in show on the champion tracker's portraits instead
		if not out.has(cid):
			out[cid] = {"group": group_of(db, cid), "planted": f[1]}
		elif f[1]:
			out[cid]["planted"] = true
	return out

static func _walk(x, found, depth):
	if depth > 12:
		return
	if typeof(x) == TYPE_DICTIONARY:
		if str(x.get("op", "")) == "shuffle_into_deck" and x.has("card"):
			found.append([str(x["card"]), str(x.get("side", "own")) == "enemy"])
		for v in x.values():
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_walk(v, found, depth + 1)
	elif typeof(x) == TYPE_ARRAY:
		for v in x:
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_walk(v, found, depth + 1)

# What a seeded card is called on the pile: a family name for the big kinds, else the card's own name.
static func group_of(db, id) -> String:
	var c = db.cards.get(id, {})
	if c.get("chime", false):
		return "Chimes"
	if c.get("talisman", false):
		return "Talismans"
	if "fortune_" in str(id):
		return "Fortunes"
	if c.get("hex", false):
		return "Hexes"
	for kw in c.get("keywords", []):
		var k = db.keywords.get(kw, {})
		if typeof(k) == TYPE_DICTIONARY and k.get("plant_when_drawn", false):
			return "Charges"
	# a plain card's name, short: "Aurelian - The Eternal Judge" -> "Aurelian"
	var name = str(c.get("name", id))
	for cut in [" – ", " - ", ", "]:
		name = name.get_slice(cut, 0)
	return name

static func counts(db, deck, own = true) -> Array:
	var table = of(db)
	var n = {}
	for id in deck:
		var base = db.base_of(db.strip_mods(str(id)))
		if not table.has(base):
			continue
		if not own and not table[base]["planted"]:
			continue   # the enemy's own deck stays hidden: only what you planted there is counted
		var g = table[base]["group"]
		n[g] = int(n.get(g, 0)) + 1
	var out = []
	for g in n:
		out.append([g, n[g]])
	out.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return out

# "4 Chimes  2 Charges": the line under a deck pile ("" when there is nothing seeded).
const ONE = {"Chimes": "Chime", "Talismans": "Talisman", "Fortunes": "Fortune", "Hexes": "Hex", "Charges": "Charge"}

static func parts(db, deck, own = true) -> Array:
	var out = []
	for g in counts(db, deck, own).slice(0, MAX_GROUPS):
		out.append("%d %s" % [g[1], ONE.get(g[0], g[0]) if g[1] == 1 else g[0]])
	return out

static func line(db, deck, own = true) -> String:
	return "  ".join(PackedStringArray(parts(db, deck, own)))
