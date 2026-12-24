extends RefCounted
# A battle keeps the content it started with (2026-12-18, Thomas). A saved battle is its seed plus its moves, and
# resuming plays the moves again. When an update had changed a card, power, item or keyword the battle uses, the
# moves no longer fitted and the battle started again from turn 1 (KNOWN_ISSUES 0.50, 2.4). So when a battle
# starts, run.state["combat"] keeps:
#   "config":  the battle's set-up (AdventureRun.encounter_config) as it was then, saved the way a save file holds
#              it (JSON numbers, whole ones back to ints), so a fresh start and a resume set up the same battle;
#   "content": every content entry that set-up reaches ({kind: {id: entry}} for KINDS), followed through each
#              entry's own ids, so levelled forms, cards a card makes, transforms and keyword abilities come along.
# On resume (main.start_run_battle) content that still matches is used as it is (no copy). When any entry differs,
# the battle plays on battle_db(): a copy of the card database with the battle's own entries laid back over it, and
# main shows that copy while the battle is on screen (main.live_db holds the real one). Derived cards (items, hand
# changes, levels) are left out of both: they are rebuilt on demand from the entries underneath.
# Not covered: picks from a whole pool ("a random 2-cost spell") read the database as it is now, and engine code
# changes are the rules version's job (Combat.RULES).
const CardDB = preload("res://src/engine/card_db.gd")
const Fusion = preload("res://src/engine/fusion.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

const KINDS = ["cards", "items", "powers", "relics", "keywords", "decks"]
# Separators of ids that are built on demand, never content: items "@", hand changes "~", treasure/prestige levels "^",
# cards fused at the camp "fused:" (fusion.gd), relic ranks "+", Deck Bond tiers "=" (card_db.gd, relic_ranks.gd, prestige.gd, deck_bonds.gd).
const DERIVED_SEPS = ["@", "~", "^", "+", "="]

# True for an id that names content, not a card or power built on demand.
static func plain(id) -> bool:
	var s = str(id)
	if s.begins_with(CardDB.KNOT_PREFIX) or Fusion.is_item(s):
		return false
	for sep in DERIVED_SEPS:
		if s.contains(sep):
			return false
	return true

# A value as a save file gives it back (JSON, whole numbers as ints).
static func saved_form(v) -> Variant:
	return SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(v)))

# The set-up and content a battle starts with: {"config": ..., "content": ...}.
static func capture(db, cfg) -> Dictionary:
	var config = saved_form(cfg)
	return {"config": config, "content": saved_form(reach(db, config))}

# Every content entry `root` reaches, directly or through the entries it reaches: {kind: {id: entry}}.
static func reach(db, root) -> Dictionary:
	var out = {}
	for kind in KINDS:
		out[kind] = {}
	var tables = {}
	for kind in KINDS:
		tables[kind] = db.get(kind)
	var tried = {}
	var todo = [root]
	while not todo.is_empty():
		var v = todo.pop_back()
		match typeof(v):
			TYPE_DICTIONARY:
				for k in v:
					todo.append(k)
					todo.append(v[k])
			TYPE_ARRAY:
				todo.append_array(v)
			TYPE_STRING, TYPE_STRING_NAME:
				for id in _ids_in(str(v)):
					if tried.has(id):
						continue
					tried[id] = true
					for kind in KINDS:
						if tables[kind].has(id):
							out[kind][id] = tables[kind][id]
							todo.append(tables[kind][id])
	for kind in KINDS:
		if out[kind].is_empty():
			out.erase(kind)
	return out

# The content ids a string can stand for: itself, or the entries a derived id is built from.
static func _ids_in(s: String) -> Array:
	if s.length() < 2 or s.contains(" "):
		return []
	if plain(s):
		return [s]
	var out = []
	var parts = CardDB.knot_parts(s) if s.begins_with(CardDB.KNOT_PREFIX) else [s]
	for p in parts:
		# a fused card ("a@item@fused:b&item"): both cards and their items
		var bare = CardDB.strip_mods(p).replace("@" + Fusion.PREFIX, "@").trim_prefix(Fusion.PREFIX).replace(Fusion.INNER, "@")
		for piece in bare.split("@"):
			var id = piece.get_slice("^", 0).get_slice("+", 0).get_slice("=", 0)
			if id != "" and not out.has(id):
				out.append(id)
	return out

# The kind:id of every kept entry that the database now holds differently (or no longer holds).
static func differences(db, content) -> Array:
	var out = []
	if typeof(content) != TYPE_DICTIONARY:
		return out
	for kind in content:
		if not KINDS.has(kind) or typeof(content[kind]) != TYPE_DICTIONARY:
			continue
		var table = db.get(kind)
		for id in content[kind]:
			if not table.has(id) or saved_form(table[id]) != content[kind][id]:
				out.append("%s:%s" % [kind, id])
	return out

# A copy of `db` with the battle's own entries laid over it. Tables are shallow copies (entries are shared, never
# changed in place); derived entries are dropped so they rebuild from the kept ones; caches start empty.
# Only entries that differ today (`changed`, from differences()) are laid over: a save file sorts the keys of what it
# holds, and a deck is {card: copies} in the order it is shuffled from, so a kept deck that is still the same must stay
# the database's own (3.1: battles against a deck of the content restarted after every update).
static func battle_db(db, content, changed = null) -> Variant:
	if changed == null:
		changed = differences(db, content)
	var out = CardDB.new()
	for p in db.get_property_list():
		var name = str(p["name"])
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not name.begins_with("_"):
			out.set(name, db.get(name))
	for kind in KINDS:
		var live = db.get(kind)
		var table = {}
		for id in live:
			if plain(id):
				table[id] = live[id]
		var kept = content.get(kind, {})
		if typeof(kept) == TYPE_DICTIONARY:
			for id in kept:
				if plain(id) and typeof(kept[id]) == TYPE_DICTIONARY and changed.has("%s:%s" % [kind, id]):
					table[id] = kept[id]
		out.set(kind, table)
	return out

# The set-up and database a run's battle plays with, keeping (or first taking) its frozen content.
# Returns {"config", "db", "changed": [kind:id...]}; "db" is `db` itself unless kept content differs.
static func prepare(run, db) -> Dictionary:
	var cmb = run.state["combat"]
	if typeof(cmb.get("config")) == TYPE_DICTIONARY and typeof(cmb.get("content")) == TYPE_DICTIONARY:
		var diff = differences(db, cmb["content"])
		var use = db if diff.is_empty() else battle_db(db, cmb["content"], diff)
		return {"config": cmb["config"].duplicate(true), "db": use, "changed": diff}
	return {"config": run.encounter_config(), "db": db, "changed": []}

# Keeps the set-up and content of a run's battle that has none yet (a new battle, or one saved before this).
# Returns the set-up to play with.
static func keep(run, db, cfg) -> Dictionary:
	var cmb = run.state["combat"]
	if cmb.has("config") and cmb.has("content"):
		return cfg
	var got = capture(db, cfg)
	cmb["config"] = got["config"]
	cmb["content"] = got["content"]
	return got["config"].duplicate(true)

# Forgets a battle's kept set-up and content (it restarts on the content of today).
static func forget(run):
	run.state["combat"].erase("config")
	run.state["combat"].erase("content")
