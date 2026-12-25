extends RefCounted
# The codex (no UI): every card, champion, keyword, relic, power, boss and region in the loaded content, base
# and packs alike, with a short piece of original lore and where each one turns up. src/ui/codex_screen.gd draws it.
#
# Entries are plain dictionaries: {id, kind, name, caption, text, set, region, rarity, search}. detail(kind, id)
# adds {lore, where (lines), related ([kind, id, label])}. "Where" comes from one reverse index of references:
# every champion, deck, card, power, relic, item, constellation, relic set, adventure stop and the economy is
# scanned once for the ids it names, so content from packs and the studio is covered without extra data.
# Lore: a card's own "flavor", a champion's description, else a line from content/base/codex/lore.json picked
# by the card's region and type (stable per id); bosses use their stop and adventure descriptions.

const CardLibrary = preload("res://src/content/card_library.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Giants = preload("res://src/adventure/giants.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const LORE_PATH = "res://content/base/codex/lore.json"
const KINDS = ["cards", "champions", "keywords", "relics", "powers", "bosses", "regions"]
const KIND_NAMES = {"cards": "Cards", "champions": "Champions", "keywords": "Keywords", "relics": "Relics",
	"powers": "Powers", "bosses": "Bosses", "regions": "Regions"}
const BOSS_TYPES = ["boss"]
const MAX_WHERE = 10
const MAX_NAMES = 4

var db
var lib
var lore = {}
var _entries = {}     # kind -> [entry]
var _refs = {}        # id -> [source]; a source is {kind, id, field} (adventure stops: kind "node", adv, node)
var _packed = {}      # id -> sources as "kind\tid\tfield\tnode" lines, read from the saved index (refs() unpacks them)
var _deck_users = {}  # deck id -> [source] of the adventure stops that field it
var _kw_cards = null  # keyword id -> card ids that print it, made on first use
var _bosses = {}      # boss entry id ("<adventure id>/<stop id>") -> [adventure, stop]
var _all = []         # every content card id, sorted (CardLibrary.all_ids)
var _owner = {}       # champion card or levelled form -> champion id

func _init(card_db, lore_path = LORE_PATH):
	db = card_db
	lib = CardLibrary.new(db)
	_all = lib.all_ids()
	for cid in db.champions:
		var todo = [str(db.champions[cid].get("card", ""))]
		while not todo.is_empty() and _owner.size() < 100000:
			var card = str(todo.pop_front())
			if card == "" or not db.cards.has(card) or _owner.has(card):
				continue
			_owner[card] = cid
			todo.append_array(CardDB.level_forms(db.cards[card]))
	lore = _read_json(lore_path)
	if not _load_index():
		_index()
		_save_index()

# The same content under another table: an index built from a snapshot reads the live one from then on.
func use_db(card_db):
	db = card_db
	lib.db = card_db

static func _read_json(path) -> Dictionary:
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}

# Which pack an id comes from: the part before ":" ("base", "expansion1", "custom"...); bare ids are base.
static func set_of(id) -> String:
	var s = str(id)
	return s.get_slice(":", 0) if s.contains(":") else "base"

# ---------- entries ----------
func entries(kind) -> Array:
	if not _entries.has(kind):
		_entries[kind] = _build(kind)
	return _entries[kind]

func entry(kind, id) -> Dictionary:
	for e in entries(kind):
		if e["id"] == id:
			return e
	return {}

# The tab counts, without building every tab's entries when the Codex opens.
func count(kind) -> int:
	if _entries.has(kind):
		return _entries[kind].size()
	match kind:
		"cards":
			return _all.size()
		"champions":
			return db.champions.size()
		"keywords":
			return db.keywords.size()
		"relics":
			return db.relics.keys().filter(func(id): return not str(id).contains("+") and not RelicForge.is_forged(id)).size()
		"powers":
			return db.powers.keys().filter(func(id): return not db.powers[id].get("token", false) and not str(id).contains("^")).size()
	return entries(kind).size()

# filters: {text, sets: [], regions: [], rarities: [], keywords: []}; every word of the text must appear somewhere;
# keywords: the entry prints or grants one of them (entry_keywords).
func filtered(kind, filters = {}) -> Array:
	var words = str(filters.get("text", "")).to_lower().split(" ", false)
	var kws = filters.get("keywords", [])
	var out = []
	for e in entries(kind):
		if not kws.is_empty():
			var own = entry_keywords(kind, e["id"])
			if not kws.any(func(k): return own.has(k)):
				continue
		if not filters.get("sets", []).is_empty() and not filters["sets"].has(e["set"]):
			continue
		if not filters.get("regions", []).is_empty() and not filters["regions"].has(e["region"]):
			continue
		if not filters.get("rarities", []).is_empty() and not filters["rarities"].has(e["rarity"]):
			continue
		var ok = true
		for w in words:
			if not e["search"].contains(w):
				ok = false
				break
		if ok:
			out.append(e)
	return out

# The keywords an entry prints or grants: a card's (CardLibrary.keywords_of), a champion's card's, a relic's or a
# power's (CardLibrary.entry_keywords), a keyword itself; made on first use.
var _entry_kw = {}

func entry_keywords(kind, id) -> Array:
	var key = kind + "|" + str(id)
	if not _entry_kw.has(key):
		var out = []
		match kind:
			"cards":
				out = CardLibrary.shared(db).keywords_of(id)   # shared with the Cards screen (main thread only)
			"champions":
				out = CardLibrary.shared(db).keywords_of(str(db.champions.get(id, {}).get("card", "")))
			"keywords":
				out = [id]
			"relics":
				out = CardLibrary.entry_keywords(db, db.relics.get(id, {}))
			"powers":
				out = CardLibrary.entry_keywords(db, db.powers.get(id, {}))
		_entry_kw[key] = out
	return _entry_kw[key]

# [[keyword id, count], ...] over the entries these filters leave (its own keyword pick aside), most first.
func keyword_counts(kind, filters = {}) -> Array:
	if kind in ["bosses", "regions", "keywords"]:
		return []
	var f = filters.duplicate()
	f["keywords"] = []
	var counts = {}
	for e in filtered(kind, f):
		for k in entry_keywords(kind, e["id"]):
			if db.keywords.has(k):
				counts[k] = counts.get(k, 0) + 1
	var out = []
	for k in counts:
		out.append([k, counts[k]])
	out.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else str(db.keywords[a[0]].get("name", a[0])) < str(db.keywords[b[0]].get("name", b[0])))
	return out

# The values each filter can take in this kind, in a stable order: {sets, regions, rarities}.
# Kept per kind (the entries never change for one Codex): every redraw of a tab asks again.
var _facets = {}

func facets(kind) -> Dictionary:
	if not _facets.has(kind):
		_facets[kind] = _make_facets(kind)
	return _facets[kind].duplicate(true)

func _make_facets(kind) -> Dictionary:
	var sets = {}
	var regions = {}
	var rarities = {}
	for e in entries(kind):
		sets[e["set"]] = true
		if e["region"] != "":
			regions[e["region"]] = true
		if e["rarity"] != "":
			rarities[e["rarity"]] = true
	var s = sets.keys()
	s.sort()
	if s.has("base"):
		s.erase("base")
		s.insert(0, "base")
	var r = regions.keys()
	r.sort()
	var order = ["common", "rare", "epic", "legendary", "champion"]
	var q = rarities.keys()
	q.sort_custom(func(a, b): return (order.find(a) if order.has(a) else 99) < (order.find(b) if order.has(b) else 99))
	return {"sets": s, "regions": r, "rarities": q}

func _entry(kind, id, name, caption, text, region = "", rarity = "") -> Dictionary:
	var e = {"id": id, "kind": kind, "name": str(name), "caption": str(caption), "text": str(text),
		"set": set_of(id), "region": str(region), "rarity": str(rarity)}
	e["search"] = ("%s %s %s %s %s" % [e["name"], e["caption"], e["text"], e["region"], e["rarity"]]).to_lower()
	return e

func _build(kind) -> Array:
	var out = []
	match kind:
		"cards":
			for id in _all:
				var c = db.cards[id]
				var kw = []
				for k in c.get("keywords", []):
					kw.append(str(db.keywords.get(k, {}).get("name", k)))
				var e = _entry(kind, id, c.get("name", id), _card_caption(id), c.get("text", ""), lib.region_of(id), lib.rarity_of(id))
				e["search"] += " " + " ".join(PackedStringArray(kw)).to_lower()
				out.append(e)
		"champions":
			for id in db.champions:
				var ch = db.champions[id]
				out.append(_entry(kind, id, ch.get("name", id), "%s champion" % CardLibrary.clean_region(ch.get("region", "")),
					ch.get("description", ""), CardLibrary.clean_region(ch.get("region", "")), str(ch.get("difficulty", ""))))
		"keywords":
			for id in db.keywords:
				var k = db.keywords[id]
				var n = _keyword_cards(id).size()
				out.append(_entry(kind, id, k.get("name", id), "On %d card%s" % [n, "" if n == 1 else "s"], k.get("text", "")))
		"relics":
			for id in db.relics:
				if str(id).contains("+") or RelicForge.is_forged(id):   # upgraded and forged relics are built on demand, not separate entries
					continue
				var r = db.relics[id]
				out.append(_entry(kind, id, r.get("name", id), "%s relic" % str(r.get("rarity", "common")).capitalize(), r.get("text", ""), "", str(r.get("rarity", ""))))
		"powers":
			for id in db.powers:
				var p = db.powers[id]
				if p.get("token", false) or str(id).contains("^"):   # prestige tier versions ("<id>^<tier>")
					continue
				out.append(_entry(kind, id, p.get("name", id), _power_caption(p), p.get("text", ""), "", str(p.get("rarity", ""))))
		"bosses":
			for aid in db.adventures:
				var adv = db.adventures[aid]
				for n in adv.get("nodes", []):
					if not BOSS_TYPES.has(n.get("type", "")) or typeof(n.get("enemy")) != TYPE_DICTIONARY:
						continue
					var bid = "%s/%s" % [aid, n["id"]]
					_bosses[bid] = [adv, n]
					var e = _entry(kind, bid, n.get("name", n["id"]), "%s  -  %s" % [_boss_kind(n), adv.get("name", aid)],
						n.get("description", ""), CardLibrary.clean_region(adv.get("region", "")))
					e["set"] = set_of(aid)
					e["search"] += " " + str(adv.get("name", "")).to_lower()
					out.append(e)
		"regions":
			var names = {}
			for id in db.champions:
				names[CardLibrary.clean_region(db.champions[id].get("region", ""))] = true
			for id in _all:
				names[lib.region_of(id)] = true
			names.erase("")
			for r in names:
				var champs = _region_champions(r)
				out.append(_entry(kind, r, r, "%d champion%s" % [champs.size(), "" if champs.size() == 1 else "s"],
					_region_lore(r).get("lore", ""), r))
				out[-1]["set"] = _region_set(r)
	out.sort_custom(func(a, b): return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	return out

func _card_caption(id) -> String:
	var c = db.cards[id]
	var kind = {"champion": "Champion", "unit": "Unit", "spell": "Spell", "landmark": "Landmark", "equipment": "Equipment"}.get(lib.kind_of(id), "Card")
	var bits = ["%d mana %s" % [int(c.get("cost", 0)), kind.to_lower() if kind != "Champion" else "champion"]]
	if c.has("power") and lib.kind_of(id) in ["unit", "champion"]:
		bits.append("%d|%d" % [int(c.get("power", 0)), int(c.get("health", 0))])
	if c.get("token", false):
		bits.append("token")
	return "  ".join(PackedStringArray(bits))

func _power_caption(p) -> String:
	var r = str(p.get("rarity", "common")).capitalize()
	if p.get("kind", "") == "star_power":
		return "Star power"
	if p.has("node_effect"):
		return "Enemy effect"
	if p.has("portent"):
		return "Portent"
	if p.has("giant_part"):
		return "Giant part"
	if p.get("dark_curse", false):
		return "Dark curse"
	if p.get("dawn", false):
		return "Dawn perk"
	if p.get("gift", false):
		return "Personal goal gift"
	if p.has("bounty"):
		return "Monster power" if p["bounty"].has("monster") else "Hunting kit"
	if p.has("monster_power"):
		return "Monster power"
	if p.has("set_bonus"):
		return "Relic set bonus"
	if ["Enemy power", "Miniboss power", "Boss power", "Second phase", "Elite power", "Nightmare elite", "Nightmare."].any(func(w): return str(p.get("text", "")).begins_with(w)):
		return "Enemy power"
	return "%s power" % r

func _boss_kind(n) -> String:
	if n.get("secret_boss", false) or n.has("secret"):
		return "Secret boss"
	if str(n.get("description", "")).begins_with("Mid-boss"):
		return "Mid-boss"
	return "Boss"

# ---------- the reverse index ----------
# Building it reads every card, power, relic, item, deck, stop and the economy (about 0.65 s on a desktop and a few
# seconds on a phone, 2026-12-08), so it is saved under user://codex_cache, named after db.content_key (the exact
# content loaded), and read back on later visits and later starts. Content without a key is never saved.
const INDEX_FORMAT = 3
static var cache_dir = "user://codex_cache"   # tests point it elsewhere
static var cache_enabled = true

func _cache_path() -> String:
	if not cache_enabled or str(db.content_key) == "":
		return ""
	return cache_dir.path_join("codex_%s.bin" % str(db.content_key).md5_text())

func _load_index() -> bool:
	var path = _cache_path()
	if path == "" or not FileAccess.file_exists(path):
		return false
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data = f.get_var()
	if typeof(data) != TYPE_DICTIONARY or int(data.get("format", 0)) != INDEX_FORMAT or str(data.get("key", "")) != str(db.content_key):
		return false
	if typeof(data.get("refs")) != TYPE_DICTIONARY or typeof(data.get("deck_users")) != TYPE_DICTIONARY:
		return false
	for id in data["refs"]:
		if typeof(data["refs"][id]) != TYPE_PACKED_STRING_ARRAY:
			return false
		break
	_packed = data["refs"]
	_refs = {}
	_deck_users = data["deck_users"]
	return true

func _save_index():
	var path = _cache_path()
	if path == "":
		return
	DirAccess.make_dir_recursive_absolute(cache_dir)
	# only the newest few: a game that changes packs makes a new one each time
	var old = []
	for name in DirAccess.get_files_at(cache_dir):
		if name.begins_with("codex_") and name.ends_with(".bin"):
			old.append([FileAccess.get_modified_time(cache_dir.path_join(name)), name])
	old.sort()
	for i in range(old.size() - 2):
		DirAccess.remove_absolute(cache_dir.path_join(old[i][1]))
	var tmp = "%s.%d.tmp" % [path, OS.get_process_id()]
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	# each source as one "kind<TAB>id<TAB>field<TAB>node" string: a file of packed strings reads back many times
	# faster than one of 60,000 small dictionaries
	var packed = {}
	for id in _refs:
		var lines = PackedStringArray()
		for src in _refs[id]:
			lines.append("%s\t%s\t%s\t%s" % [src["kind"], src["id"], src["field"], src.get("node", "")])
		packed[id] = lines
	f.store_var({"format": INDEX_FORMAT, "key": str(db.content_key), "refs": packed, "deck_users": _deck_users})
	f.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)

func _index():
	var ids = {}
	for d in [db.cards, db.powers, db.relics, db.items, db.decks, db.champions]:
		for id in d:
			ids[id] = true
	for id in db.champions:
		var ch = db.champions[id]
		for field in ch:
			_scan(ch[field], {"kind": "champion", "id": id, "field": field}, ids)
	for id in db.decks:
		_scan(db.decks[id].get("cards", {}), {"kind": "deck", "id": id, "field": "cards"}, ids)
	for d in [["card", db.cards], ["power", db.powers], ["relic", db.relics], ["item", db.items]]:
		for id in d[1]:
			if RelicForge.is_forged(id):   # a player's own relics are not content
				continue
			var src = d[1][id]
			for field in src:
				if field in ["id", "name", "text"]:
					continue
				_scan(src[field], {"kind": d[0], "id": id, "field": field}, ids, id)
	for id in db.constellations:
		_scan(db.constellations[id].get("nodes", []), {"kind": "constellation", "id": id, "field": "nodes"}, ids)
		_scan(db.constellations[id].get("deck", {}).get("in", {}), {"kind": "constellation", "id": id, "field": "deck"}, ids)
	for id in db.relic_sets:
		_scan(db.relic_sets[id], {"kind": "relic_set", "id": id, "field": "relics"}, ids)
	for aid in db.adventures:
		var adv = db.adventures[aid]
		for field in ["pools", "enemy_powers", "mutators", "start"]:
			if adv.has(field):
				_scan(adv[field], {"kind": "adventure", "id": aid, "field": field}, ids)
		for n in adv.get("nodes", []):
			for field in ["enemy", "reward", "shop", "event"]:
				if n.has(field):
					var src = {"kind": "node", "id": aid, "node": n["id"], "field": field}
					_scan(n[field], src, ids)
					if field == "enemy" and db.decks.has(n["enemy"].get("deck", "")):
						_add_ref(_deck_users, n["enemy"]["deck"], src)
	for id in db.foes:
		for field in ["cards", "powers"]:
			_scan(db.foes[id].get(field, []), {"kind": "foe", "id": id, "field": field}, ids)
	if typeof(db.economy) == TYPE_DICTIONARY:
		_scan(db.economy, {"kind": "economy", "id": "", "field": ""}, ids)

# Every id of `ids` that `v` names (a string, a dictionary key or a string anywhere inside) adds `src` to its
# sources once. Each call makes a new source, so one set per call is all the de-duplication needed. The value is
# turned into JSON text by the engine and cut at its quotes: every string and key comes out as one piece, which
# is many times faster than walking the data in script (Codex first visit 1.2 s -> 0.5 s, 2026-12-08).
func _scan(v, src, ids, own = ""):
	if typeof(v) == TYPE_STRING or typeof(v) == TYPE_STRING_NAME:
		var s = str(v)
		if s != own and ids.has(s):
			_add_ref(_refs, s, src)
		return
	if typeof(v) != TYPE_DICTIONARY and typeof(v) != TYPE_ARRAY:
		return
	var found = {}
	for piece in JSON.stringify(v).split("\"", false):
		if ids.has(piece) and piece != own:
			found[piece] = true
	for id in found:
		if not _refs.has(id):
			_refs[id] = []
		_refs[id].append(src)

func _add_ref(table, id, src):
	if not table.has(id):
		table[id] = []
	if not table[id].has(src):
		table[id].append(src)

func refs(id) -> Array:
	if not _refs.has(id) and _packed.has(id):
		var out = []
		for line in _packed[id]:
			var p = line.split("\t")
			var src = {"kind": p[0], "id": p[1], "field": p[2]}
			if p[3] != "":
				src["node"] = p[3]
			out.append(src)
		_refs[id] = out
	return _refs.get(id, [])

# ---------- details ----------
func detail(kind, id) -> Dictionary:
	match kind:
		"cards":
			return {"lore": card_lore(id), "where": card_where(id), "related": _card_related(id)}
		"champions":
			return _champion_detail(id)
		"keywords":
			return _keyword_detail(id)
		"relics":
			return {"lore": _pick(lore.get("relic", {}).get(str(db.relics.get(id, {}).get("rarity", "common")), []), id), "where": relic_where(id), "related": _ability_related(db.relics.get(id, {}))}
		"powers":
			return _power_detail(id)
		"bosses":
			return _boss_detail(id)
		"regions":
			return _region_detail(id)
	return {"lore": "", "where": [], "related": []}

static func _pick(lines, id) -> String:
	if typeof(lines) != TYPE_ARRAY or lines.is_empty():
		return ""
	return str(lines[abs(hash(str(id))) % lines.size()])

func _region_lore(r) -> Dictionary:
	var regions = lore.get("regions", {})
	if regions.has(r):
		return regions[r]
	return lore.get("neutral", {})

func card_lore(id) -> String:
	var c = db.cards.get(id, {})
	for k in ["flavor", "flavour", "lore"]:
		if str(c.get(k, "")) != "":
			return str(c[k])
	if c.get("champion", false):
		for cid in db.champions:
			if db.champions[cid].get("card", "") == id:
				return str(db.champions[cid].get("description", ""))
	if c.get("token", false) and not c.get("champion", false):
		return _pick(lore.get("token", []), id)
	var rl = _region_lore(lib.region_of(id))
	var key = "spell" if c.get("type", "") == "spell" else ("unit" if c.get("type", "") == "unit" else "other")
	var lines = rl.get(key, [])
	if lines.is_empty():
		lines = rl.get("unit", []) + rl.get("spell", [])
	if lines.is_empty():
		lines = lore.get("neutral", {}).get(key, lore.get("neutral", {}).get("unit", []))
	return _pick(lines, id)

func _name(kind, id) -> String:
	match kind:
		"card":
			return str(db.cards.get(id, {}).get("name", id))
		"power":
			return str(db.powers.get(id, {}).get("name", id))
		"relic":
			return str(db.relics.get(id, {}).get("name", id))
		"item":
			return str(db.items.get(id, {}).get("name", id))
		"champion":
			return str(db.champions.get(id, {}).get("name", id))
		"deck":
			return str(db.decks.get(id, {}).get("name", id))
		"adventure":
			return str(db.adventures.get(id, {}).get("name", id))
		"relic_set":
			return str(db.relic_sets.get(id, {}).get("name", id))
		"constellation":
			var ch = db.constellations.get(id, {}).get("champion", "")
			return _name("champion", ch) if db.champions.has(ch) else str(db.constellations.get(id, {}).get("name", id))
	return str(id)

func _stop_name(src) -> String:
	var adv = db.adventures.get(src["id"], {})
	for n in adv.get("nodes", []):
		if n["id"] == src["node"]:
			return "%s (%s)" % [n.get("name", n["id"]), adv.get("name", src["id"])]
	return str(src["node"])

# Lines grouped by what they say, each with up to MAX_NAMES names: "Starting deck of: Kael, Veyra and 3 more".
static func _lines(groups) -> Array:
	var out = []
	for head in groups:
		var names = groups[head]
		var shown = names.slice(0, MAX_NAMES)
		var tail = (" and %d more" % (names.size() - shown.size())) if names.size() > shown.size() else ""
		out.append("%s: %s%s" % [head, ", ".join(PackedStringArray(shown)), tail])
		if out.size() >= MAX_WHERE:
			break
	return out

static func _group(groups, head, name):
	if not groups.has(head):
		groups[head] = []
	if not groups[head].has(name):
		groups[head].append(name)

# Where a card, relic or power comes from, from the reverse index. Shared by the three.
func _where_groups(id) -> Dictionary:
	var g = {}
	for src in refs(id):
		match src["kind"]:
			"champion":
				var ch = _name("champion", src["id"])
				match src["field"]:
					"card":
						_group(g, "Champion card of", ch)
					"starter_deck":
						pass
					"signature_relic":
						_group(g, "Signature relic of", ch)
					"support_cards":
						_group(g, "Joins your deck with the support champion", ch)
					"level_rewards":
						_group(g, "Champion level reward for", ch)
					"champion_spell":
						_group(g, "Champion spell of", ch)
					_:
						_group(g, "Part of the kit of", ch)
			"deck":
				var deck = db.decks.get(src["id"], {})
				var owner = ""
				for cid in db.champions:
					if db.champions[cid].get("starter_deck", "") == src["id"]:
						owner = _name("champion", cid)
				if owner != "":
					_group(g, "Starting deck of", owner)
				elif _deck_users.has(src["id"]):
					for u in _deck_users[src["id"]]:
						_group(g, "In the enemy deck at", _stop_name(u))
				elif str(deck.get("format", "")) != "enemy":
					_group(g, "In the prebuilt deck", _name("deck", src["id"]))
			"card":
				var c = db.cards.get(src["id"], {})
				if src["field"] in ["level_up", "level_paths"]:
					_group(g, "Levelled form of", str(c.get("name", src["id"])))
				else:
					_group(g, "Made by the card", str(c.get("name", src["id"])))
			"power":
				_group(g, "Made by the power", _name("power", src["id"]))
			"relic":
				_group(g, "Made by the relic", _name("relic", src["id"]))
			"item":
				_group(g, "Made by the item", _name("item", src["id"]))
			"constellation":
				_group(g, "In a star set's deck of" if src["field"] == "deck" else "Constellation star of", _name("constellation", src["id"]))
			"relic_set":
				_group(g, "Part of the relic set", _name("relic_set", src["id"]))
			"foe":
				_group(g, "Used by the enemy" if src["field"] == "powers" else "In the enemy deck of", str(db.foes.get(src["id"], {}).get("name", src["id"])))
			"adventure":
				match src["field"]:
					"pools":
						_group(g, "Rewards and shops in", _name("adventure", src["id"]))
					"start":
						_group(g, "Given at the start of", _name("adventure", src["id"]))
					_:
						_group(g, "Adventure rule in", _name("adventure", src["id"]))
			"node":
				if src["field"] == "enemy":
					_group(g, "Used by the enemy at", _stop_name(src))
				else:
					_group(g, "Reward at", _stop_name(src))
			"economy":
				_group(g, "Progression rewards", "adventure completion and level-up rewards")
	return g

func card_where(id) -> Array:
	var c = db.cards.get(id, {})
	var g = _where_groups(id)
	var out = []
	if c.get("loot", false):
		out.append("Treasure: a boss offers it after the fight. It stays in your Treasure Vault for good, levels up to 10, and a champion carries one into each adventure.")
	out.append_array(_lines(g))
	if out.is_empty():
		out.append("Not offered in any adventure yet. Add it to a deck in the Deckbuilder, Play local or the Sandbox.")
	out.append("Pack: " + pack_name(set_of(id)))
	return out

func relic_where(id) -> Array:
	var r = db.relics.get(id, {})
	var out = []
	if db.champions.has(r.get("champion", "")):
		out.append("Only for " + _name("champion", r["champion"]))
	out.append_array(_lines(_where_groups(id)))
	if out.is_empty():
		out.append("Found as an adventure relic reward, then kept in your relic inventory.")
	out.append("Pack: " + pack_name(set_of(id)))
	return out

func _power_detail(id) -> Dictionary:
	var p = db.powers.get(id, {})
	var out = []
	var lore_line = _pick(lore.get("power", {}).get(str(p.get("rarity", "common")), []), id)
	if p.get("kind", "") == "star_power":
		lore_line = _pick(lore.get("star", []), id)
	elif _power_caption(p) in ["Enemy power", "Enemy effect", "Giant part", "Dark curse", "Monster power"]:
		lore_line = _pick(lore.get("enemy_power", []), id)
	if p.has("node_effect"):
		out.append("Enemy effect: can be rolled on %s stops %s." % [", ".join(PackedStringArray(p["node_effect"].get("nodes", ["battle"]))),
			{"nightmare": "in Nightmare adventures only", "night": "at night, on roads with day and night"}.get(str(p["node_effect"].get("only", "")), "in any adventure")])
	if p.has("giant_part"):
		out.append("Part of a giant boss: %s. Break the part and this power is gone." % Giants.giant(p["giant_part"].get("giant", "")).get("name", "a giant"))
	if p.get("dark_curse", false):
		out.append("The Encroaching Dark: enemies have it on the roads of a place the Dark holds.")
	if p.get("dawn", false):
		out.append("The Encroaching Dark: yours for good once you free its place on the world map.")
	if p.get("gift", false):
		out.append("Yours for the rest of an adventure once you reach the personal goal your champion set. A feat gives a stronger version.")
	if p.has("bounty"):
		var hunted = str(Bounties.monster(p["bounty"].get("monster", "")).get("name", ""))
		out.append("Belongs to %s, a monster of the bounty board (Quests)." % hunted if hunted != "" else "Yours while you hunt a monster of the bounty board with this tool.")
	if p.has("monster_power"):
		out.append("Left behind by a wild monster: %s. Whoever lands the last hit on it has this power for the rest of the battle." % Monsters.find(p["monster_power"]).get("name", "a wild monster"))
	if p.has("portent"):
		var regions = p["portent"].get("regions", [])
		out.append("Portent: both sides play under it. Rolled on battle stops %s." % ("on any road" if regions.is_empty() else "of " + ", ".join(PackedStringArray(regions))))
	if p.get("universal", false):
		out.append("Offered at power stops in every adventure.")
	var champs = []
	if db.champions.has(p.get("champion", "")):
		champs.append(p["champion"])
	for c in p.get("champions", []):
		if db.champions.has(c):
			champs.append(c)
	for c in champs:
		out.append(("Star power of " if p.get("kind", "") == "star_power" else "A gift of " if p.get("gift", false) else "Only offered with ") + _name("champion", c))
	out.append_array(_lines(_where_groups(id)))
	if out.is_empty():
		out.append("Used by encounters and other content that names it.")
	out.append("Pack: " + pack_name(set_of(id)))
	return {"lore": lore_line, "where": out, "related": _ability_related(p)}

# Cards an ability source creates or names, so the codex can jump to them.
func _ability_related(src) -> Array:
	var ids = {}
	_collect_cards(src.get("abilities", []), ids)
	_collect_cards(src.get("effects", []), ids)
	var out = []
	for id in ids:
		out.append(["cards", id, str(db.cards[id].get("name", id))])
	return out.slice(0, 12)

func _collect_cards(v, ids):
	match typeof(v):
		TYPE_STRING, TYPE_STRING_NAME:
			if db.cards.has(str(v)):
				ids[str(v)] = true
		TYPE_DICTIONARY:
			for k in v:
				_collect_cards(v[k], ids)
		TYPE_ARRAY:
			for x in v:
				_collect_cards(x, ids)

# A card's rules in short: its text, then what each of its keywords means.
func card_rules(id) -> String:
	var c = db.cards.get(id, {})
	var lines = []
	if str(c.get("text", "")) != "":
		lines.append(str(c["text"]))
	for k in c.get("keywords", []):
		var kw = db.keywords.get(k, {})
		lines.append("%s: %s" % [kw.get("name", k), kw.get("text", "")])
	if c.get("type", "") == "spell" and str(c.get("speed", "")) != "":
		lines.append("%s spell." % str(c["speed"]).capitalize())
	return "\n".join(PackedStringArray(lines)) if not lines.is_empty() else "No special rules."

func _card_related(id) -> Array:
	var out = []
	var c = db.cards.get(id, {})
	for k in c.get("keywords", []):
		if db.keywords.has(k):
			out.append(["keywords", k, str(db.keywords[k].get("name", k))])
	for form in CardDB.level_forms(c):
		if db.cards.has(form):
			out.append(["cards", form, str(db.cards[form].get("name", form))])
	for r in _ability_related(c):
		if r[1] != id and not out.has(r):
			out.append(r)
	var region = lib.region_of(id)
	if region != CardLibrary.NEUTRAL:
		out.append(["regions", region, region])
	return out

func _keyword_cards(id) -> Array:
	if _kw_cards == null:
		_kw_cards = {}
		for cid in _all:
			for k in db.cards[cid].get("keywords", []):
				if not _kw_cards.has(k):
					_kw_cards[k] = []
				if not _kw_cards[k].has(cid):
					_kw_cards[k].append(cid)
	return _kw_cards.get(id, []).duplicate()

func _keyword_detail(id) -> Dictionary:
	var cards = _keyword_cards(id)
	var champs = []   # champion ids whose card or a levelled form has it
	for c in cards:
		if _owner.has(c) and not champs.has(_owner[c]):
			champs.append(_owner[c])
	var where = []
	if cards.is_empty():
		where.append("Granted by effects rather than printed on cards.")
	else:
		where.append("Printed on %d card%s." % [cards.size(), "" if cards.size() == 1 else "s"])
	if not champs.is_empty():
		var names = champs.map(func(c): return _name("champion", c))
		names.sort()
		where.append_array(_lines({"Champions with it": names}))
	var k = db.keywords.get(id, {})
	if k.get("stacking", false):
		where.append("It stacks: the number beside its icon is how many it has.")
	if k.get("harmful", false):
		where.append("Harmful: it is put on enemies.")
	where.append("Pack: " + pack_name(set_of(id)))
	var related = []
	for c in cards.slice(0, 18):
		related.append(["cards", c, str(db.cards[c].get("name", c))])
	var line = str(k.get("lore", lore.get("keywords", {}).get(id, "")))
	if line == "" and champs.size() == 1:
		line = "Made famous by %s." % _name("champion", champs[0]).get_slice(",", 0)
	if line == "":
		line = _pick(lore.get("keyword_lines", []), id)
	return {"lore": line, "where": where, "related": related}

func _champion_detail(id) -> Dictionary:
	var ch = db.champions.get(id, {})
	var where = []
	var region = CardLibrary.clean_region(ch.get("region", ""))
	where.append("Playable champion from %s%s." % [region, (" (" + str(ch["homeland"]) + ")") if str(ch.get("homeland", "")) != "" and ch["homeland"] != region else ""])
	if typeof(ch.get("unlock")) == TYPE_DICTIONARY and not ch["unlock"].is_empty():
		where.append("Unlock: " + _unlock_text(ch["unlock"]))
	else:
		where.append("Unlocked from the start.")
	var foes = {}
	for src in _deck_users.get(ch.get("starter_deck", ""), []):
		_group(foes, "Fought as an enemy at", _stop_name(src))
	for did in db.decks:
		if db.decks[did].get("champion", "") == ch.get("card", "") and did != ch.get("starter_deck", ""):
			for src in _deck_users.get(did, []):
				_group(foes, "Fought as an enemy at", _stop_name(src))
	where.append_array(_lines(foes))
	where.append("Pack: " + pack_name(set_of(id)))
	var related = []
	if db.cards.has(ch.get("card", "")):
		related.append(["cards", ch["card"], str(db.cards[ch["card"]]["name"])])
		for form in CardDB.level_forms(db.cards[ch["card"]]):
			if db.cards.has(form):
				related.append(["cards", form, str(db.cards[form]["name"])])
	if db.relics.has(ch.get("signature_relic", "")):
		related.append(["relics", ch["signature_relic"], str(db.relics[ch["signature_relic"]]["name"])])
	for c in ch.get("support_cards", []):
		if db.cards.has(c):
			related.append(["cards", c, str(db.cards[c]["name"])])
	if region != "":
		related.append(["regions", region, region])
	return {"lore": str(ch.get("description", "")), "where": where, "related": related}

func _unlock_text(u) -> String:
	var bits = []
	for k in u:
		bits.append("%s %s" % [str(k).replace("_", " "), str(u[k])])
	return ", ".join(PackedStringArray(bits))

func boss_stop(id) -> Array:
	if _bosses.is_empty():
		entries("bosses")
	return _bosses.get(id, [{}, {}])

func _boss_detail(id) -> Dictionary:
	var pair = boss_stop(id)
	var adv = pair[0]
	var n = pair[1]
	var foe = n.get("enemy", {})
	var where = ["%s, a %d-star adventure%s." % [adv.get("name", "?"), int(adv.get("difficulty", 1)), (" in " + CardLibrary.clean_region(adv["region"])) if str(adv.get("region", "")) != "" else ""]]
	if n.has("secret"):
		where.append("Hidden: the stop only appears once its secret condition is met on the road.")
	where.append("Enemy Nexus %d." % int(foe.get("nexus", 20)))
	var related = []
	var deck = str(foe.get("deck", ""))
	if db.decks.has(deck):
		where.append("Deck: " + _name("deck", deck))
		var champ = str(db.decks[deck].get("champion", ""))
		if db.cards.has(champ):
			related.append(["cards", champ, str(db.cards[champ]["name"])])
	var powers = foe.get("powers", []).duplicate()
	if str(foe.get("effect", "")) not in ["", "none"]:
		powers.append(foe["effect"])
	for pw in powers:
		var src = db.ability_source(pw)
		if src != null:
			where.append("Power: %s. %s" % [src.get("name", pw), src.get("text", "")])
			if db.powers.has(pw):
				related.append(["powers", pw, str(src.get("name", pw))])
	var reward = n.get("reward", {})
	if not reward.is_empty():
		where.append("Reward: " + _reward_text(reward))
	if str(adv.get("region", "")) != "":
		related.append(["regions", CardLibrary.clean_region(adv["region"]), CardLibrary.clean_region(adv["region"])])
	var lore_line = str(n.get("lore", ""))
	if lore_line == "":
		lore_line = _pick(lore.get("boss", []), id)
	return {"lore": lore_line, "where": where, "related": related}

func _reward_text(r) -> String:
	var bits = []
	if int(r.get("gold", 0)) > 0:
		bits.append("%d gold" % int(r["gold"]))
	if r.has("choose"):
		bits.append("a %s%s" % [(str(r["min_rarity"]) + " ") if r.has("min_rarity") else "", str(r["choose"])])
	if typeof(r.get("then")) == TYPE_DICTIONARY:
		bits.append(_reward_text(r["then"]))
	return ", then ".join(PackedStringArray(bits)) if not bits.is_empty() else "none"

func boss_art_card(id) -> String:
	var best = ""
	var foe = boss_stop(id)[1].get("enemy", {})
	var deck = str(foe.get("deck", ""))
	if db.decks.has(deck) and db.cards.has(db.decks[deck].get("champion", "")):
		return str(db.decks[deck]["champion"])
	var list = foe.get("cards", []) if typeof(foe.get("cards")) == TYPE_ARRAY else (db.deck_list(deck) if db.decks.has(deck) else [])
	for c in list:   # else the priciest unit it brings
		if db.cards.has(c) and db.cards[c].get("type", "") == "unit" and (best == "" or int(db.cards[c].get("cost", 0)) > int(db.cards[best].get("cost", 0))):
			best = str(c)
	return best

func _region_champions(r) -> Array:
	var out = []
	for id in db.champions:
		if CardLibrary.clean_region(db.champions[id].get("region", "")) == r:
			out.append(id)
	out.sort()
	return out

func _region_set(r) -> String:
	var champs = _region_champions(r)
	return set_of(champs[0]) if not champs.is_empty() else "base"

func _region_detail(r) -> Dictionary:
	var champs = _region_champions(r)
	var where = []
	var names = champs.map(func(c): return _name("champion", c))
	if not names.is_empty():
		where.append_array(_lines({"Champions": names}))
	var advs = []
	for aid in db.adventures:
		if CardLibrary.clean_region(db.adventures[aid].get("region", "")) == r:
			advs.append(_name("adventure", aid))
	if not advs.is_empty():
		where.append_array(_lines({"Adventures": advs}))
	var cards = _all.filter(func(id): return lib.region_of(id) == r)
	where.append("%d card%s from here." % [cards.size(), "" if cards.size() == 1 else "s"])
	var related = []
	for c in champs:
		related.append(["champions", c, _name("champion", c)])
	return {"lore": str(_region_lore(r).get("lore", "")), "where": where, "related": related}

# ---------- names ----------
var pack_names = {}   # set id -> display name (the screen fills it from the pack manifests)

func pack_name(s) -> String:
	if pack_names.has(s):
		return str(pack_names[s])
	if s == "base":
		return "Base game"
	if s == "custom":
		return "My content (Studio)"
	return str(s).replace("_", " ").capitalize()
