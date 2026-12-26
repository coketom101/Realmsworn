extends RefCounted
# The bosses you can play as (2026-12-25, Thomas: "Can these bosses have op powers and star sets and will be own
# section choose from"). This file knows the bosses and what a profile has done with them; a run in their lair is
# src/adventure/lair_run.gd, the pages src/ui/lair_ui.gd.
#
# Everything about a boss comes from assets/lairs/lairs.json, written by tools/lair_bosses.py from the plain designs in
# tools/lair_designs (never edit the JSON by hand). Its powers and cards are not content: install() puts them into a
# card database when a lair is opened, with ids "lair:...", weight 0 and token, so nothing else ever offers or lists
# them. Their pictures are ones the game already has (picture(), asked by ArtFolder.find).
#
# profile["lairs"] = {boss id: {"stars": [n, n, n] (lit stars of each set, the first is always lit), "set": 1..3 (the one
#   you play), "dread": what stars are bought with, "runs", "won", "best" (heroes beaten in one run), "rank" (the highest
#   siege open to you, 1..5), "seen": true once you looked at it}}
const PATH = "res://assets/lairs/lairs.json"
const PREFIX = "lair:"
const KEY = "lairs"
const SETS = 3
const STARS = 6
const FIGHTS = 6
const RANKS = ["I", "II", "III", "IV", "V"]
# What the next star of a set costs, by its number (the first is yours from the start).
const STAR_COST = [0, 0, 2, 3, 4, 5, 6]
# The first win with each boss, then what every hero beaten and every win pays.
const FIRST_WIN = {"stardust": 500, "gemstones": 100}
const PER_HERO = {"stardust": 15}
const WIN_DREAD = 4

static var _data = {}
static var _by_id = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = _ints(JSON.parse_string(FileAccess.get_file_as_string(PATH)))
		for b in _data["bosses"]:
			_by_id[b["id"]] = b
	return _data

# JSON numbers are floats: whole ones back to ints, as the content loader does.
static func _ints(v) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floor(v) else v
		TYPE_ARRAY:
			return v.map(func(x): return _ints(x))
		TYPE_DICTIONARY:
			var out = {}
			for k in v:
				out[k] = _ints(v[k])
			return out
	return v

static func all() -> Array:
	return data()["bosses"]

static func boss(id) -> Dictionary:
	data()
	return _by_id.get(str(id), {})

static func upgrade(id) -> Dictionary:
	for u in data()["upgrades"]:
		if u["id"] == id:
			return u
	return {}

# The picture a lair's card or power wears ("" when it isn't one of these).
static func picture(kind: String, id: String) -> String:
	var worn = str(data()["art"].get(kind, {}).get(id, ""))
	if worn == "":
		return ""
	var file = load("res://src/content/art_folder.gd").find(kind, worn)
	return file if file != "" or kind != "powers" else load("res://src/content/art_folder.gd").find("cards", worn)

# The card whose painting is its face: its true form once its second phase has come.
static func face(id: String, turned: bool) -> String:
	return str(boss(id)["true_card" if turned else "card"])

# Puts the bosses' powers and cards into this database (once).
static func install(db):
	if db.powers.has(all()[0]["signature"]):
		return
	for p in data()["powers"]:
		db.powers[p["id"]] = p.duplicate(true)
	for c in data()["cards"]:
		db.cards[c["id"]] = c.duplicate(true)
	for i in data()["items"]:
		db.items[i["id"]] = i.duplicate(true)

# ---------- what a profile has done ----------
static func record(profile, id: String) -> Dictionary:
	var kept = profile.get(KEY, {})
	var r = kept.get(id, {}) if typeof(kept) == TYPE_DICTIONARY else {}
	var out = {"stars": [1, 1, 1], "set": 1, "dread": 0, "runs": 0, "won": 0, "best": 0, "rank": 1}
	if typeof(r) != TYPE_DICTIONARY:
		return out
	for k in out:
		if k != "stars" and typeof(r.get(k)) in [TYPE_INT, TYPE_FLOAT]:
			out[k] = max(0, int(r[k]))
	if typeof(r.get("stars")) == TYPE_ARRAY:
		for i in range(min(SETS, r["stars"].size())):
			out["stars"][i] = clamp(int(r["stars"][i]) if typeof(r["stars"][i]) in [TYPE_INT, TYPE_FLOAT] else 1, 1, STARS)
	out["set"] = clamp(out["set"], 1, SETS)
	out["rank"] = clamp(out["rank"], 1, RANKS.size())
	if profile.get("sandbox", false):
		out["stars"] = [STARS, STARS, STARS]
		out["rank"] = RANKS.size()
	return out

static func _keep(profile, id: String, r: Dictionary):
	if typeof(profile.get(KEY)) != TYPE_DICTIONARY:
		profile[KEY] = {}
	profile[KEY][id] = r

# Beaten in an adventure (any champion won one of the roads it ends), or everything on the testing profile.
static func unlocked(profile, id: String) -> bool:
	if profile.get("sandbox", false):
		return true
	var roads = boss(id).get("unlock", [])
	for champ in profile.get("champions", {}):
		var done = profile["champions"][champ].get("adventures", {}) if typeof(profile["champions"][champ]) == TYPE_DICTIONARY else {}
		for road in roads:
			if typeof(done.get(road)) == TYPE_DICTIONARY and int(done[road].get("won", 0)) > 0:
				return true
	return false

# The bosses that can be played now.
static func unlocked_ids(profile) -> Array:
	return all().map(func(b): return str(b["id"])).filter(func(id): return unlocked(profile, id))

# How many different bosses have held their lair against all six.
static func held(profile) -> int:
	return all().filter(func(b): return int(record(profile, b["id"])["won"]) > 0).size()

# What to do to play as it: "Win The Ashen Road to play as the Iron Warden."
static func how_to_unlock(db, id: String) -> String:
	var b = boss(id)
	var names = b["unlock"].map(func(a): return str(db.adventures.get(a, {}).get("name", a)))
	return "Beat it at the end of %s." % names[0]

static func pick_set(profile, id: String, set: int):
	var r = record(profile, id)
	r["set"] = clamp(set, 1, SETS)
	_keep(profile, id, r)

# The number of the next star of a set (0 = all lit), what it costs, and whether you can pay.
static func next_star(profile, id: String, set: int) -> int:
	var n = int(record(profile, id)["stars"][set - 1])
	return n + 1 if n < STARS else 0

static func star_cost(star: int) -> int:
	return STAR_COST[star]

static func can_light(profile, id: String, set: int) -> bool:
	var n = next_star(profile, id, set)
	return n > 0 and int(record(profile, id)["dread"]) >= STAR_COST[n]

static func light(profile, id: String, set: int) -> bool:
	if not can_light(profile, id, set):
		return false
	var r = record(profile, id)
	r["dread"] -= STAR_COST[next_star(profile, id, set)]
	r["stars"][set - 1] += 1
	_keep(profile, id, r)
	return true

# A finished run: the record, the Dread it brings and the first win's reward. {"dread", "first", "currencies", "rank_up"}
static func settle(profile, state) -> Dictionary:
	var lair = state["lair"]
	var id = str(lair["boss"])
	var r = record(profile, id)
	var beaten = int(lair["beaten"])
	var won = str(state.get("status", "")) == "won"
	var out = {"dread": dread_for(beaten, won, int(lair["rank"])), "first": won and int(r["won"]) == 0, "currencies": {}, "rank_up": 0,
		"best": beaten > int(r["best"])}
	r["runs"] += 1
	r["won"] += 1 if won else 0
	r["best"] = max(int(r["best"]), beaten)
	r["dread"] += out["dread"]
	if won and int(lair["rank"]) >= int(r["rank"]) and int(r["rank"]) < RANKS.size():
		r["rank"] = int(lair["rank"]) + 1
		out["rank_up"] = r["rank"]
	for k in PER_HERO:
		out["currencies"][k] = PER_HERO[k] * beaten
	if out["first"]:
		for k in FIRST_WIN:
			out["currencies"][k] = int(out["currencies"].get(k, 0)) + FIRST_WIN[k]
	_keep(profile, id, r)
	return out

static func dread_for(beaten: int, won: bool, rank: int) -> int:
	return beaten + (WIN_DREAD + 2 * (rank - 1) if won else 0)
