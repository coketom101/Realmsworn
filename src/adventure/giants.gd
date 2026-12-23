extends RefCounted
# Giant bosses on the road (2026-12-22, Thomas). In about NUMBERS chance percent of runs on 2-star roads and harder one
# of the mid-bosses is a giant: a huge boss made of parts that break one by one and take their power with them. The
# battle rules are in src/engine/giant.gd, the battle's look in src/ui/giant_ui.gd; the giants, their parts and the
# shared numbers in assets/giants/giants.json (tools/giants_batch1.py).
# A giant takes over a mid-boss stop of the run's own map: the stop keeps its place, Nexus, deck, fighting style and
# reward, and gets the giant's name, words and part powers in place of the old boss's (enemy "giant": <id>). Which
# stop and which giant come from the run seed, a giant of the road's region first. An adventure opts out with
# "giants": false, a stop with enemy "giant": "none" or "fixed" (a grudge foe is fixed), and either can name one.
# A run gets one only when main turned it on (AdventureRun.set_giants, setting "giant_bosses", the real game or
# main.giants_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd `giants`).
const PATH = "res://assets/giants/giants.json"
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Portents = preload("res://src/adventure/portents.gd")
const Rng = preload("res://src/engine/rng.gd")
const NONE = "none"
const REGION_SHARE = 80   # percent of the giants that are one of the road's own, when its region has any

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"numbers": {}, "giants": []}
	return _data

static func numbers() -> Dictionary:
	return data().get("numbers", {})

static func giant(id) -> Dictionary:
	for g in data().get("giants", []):
		if g["id"] == str(id):
			return g
	return {}

# The giant a stop's enemy is, {} for any other enemy.
static func of_enemy(enemy) -> Dictionary:
	return giant(enemy["giant"]) if typeof(enemy) == TYPE_DICTIONARY and enemy.has("giant") else {}

static func powers_of(g: Dictionary) -> Array:
	return g.get("parts", []).map(func(part): return str(part["power"]))

# A side's battle config "giant" (src/engine/giant.gd): the giant and today's numbers, so a saved battle keeps them.
static func config(g: Dictionary) -> Dictionary:
	if g.is_empty():
		return {}
	var out = {"id": g["id"], "name": g["name"], "parts": g["parts"].duplicate(true)}
	for k in ["tear", "wear", "gold"]:
		out[k] = int(numbers().get(k, 0))
	return out

# ---------- which one, and where ----------
static func on_road(run) -> bool:
	var adv = run.adventure()
	if run.state.has("guided") or not adv.get("giants", true) or int(adv.get("difficulty", 1)) < int(numbers().get("difficulty", 2)):
		return false
	return IntroFeatures.open_in(run.state, "giants")   # a new player's first roads stay simple

static func _roll(run):
	var key = "giant|%d|%d|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	return roll

# The mid-boss stops a giant can take over, in road order.
static func spots(adv) -> Array:
	return RunPacing.midbosses(adv).filter(func(n):
		var e = n.get("enemy", {})
		return typeof(e) == TYPE_DICTIONARY and not e.get("fixed", false) and str(e.get("giant", "")) != NONE)

static func pool(region: String, roll) -> Array:
	var all = data().get("giants", [])
	var own = all.filter(func(g): return g["regions"].has(region))
	if not own.is_empty() and roll.next_int(100) < REGION_SHARE:
		return own
	return all.filter(func(g): return g["regions"].is_empty())

# Puts the run's giant on its map (called at the start of a run, a floor and a chapter). Returns the stop id or "".
# sure: no roll for whether there is one (sims).
static func place(run, sure = false) -> String:
	if not bool(run.state.get("giants", false)) or not on_road(run):
		return ""
	var adv = run.adventure()
	var free = spots(adv)
	var roll = _roll(run)
	var hit = roll.next_int(100) < int(numbers().get("chance", 0))
	if free.is_empty() or not (hit or sure):
		return ""
	var from = pool(Portents.region_of(adv), roll)
	var stop = free[roll.next_int(free.size())]
	var g = from[roll.next_int(from.size())] if not from.is_empty() else {}
	if g.is_empty() or not powers_of(g).all(func(pw): return run.db.powers.has(pw)):
		return ""
	var copy = adv.get("nodes", []).duplicate(true)
	for n in copy:
		if n["id"] == stop["id"]:
			become(n, g)
	if run.state.has("generated"):
		var gen = run.state["generated"].duplicate(false)
		gen["nodes"] = copy
		run.state["generated"] = gen
	else:
		run.state["map_nodes"] = copy
	return str(stop["id"])

# The stop `n` with the giant standing on it.
static func become(n: Dictionary, g: Dictionary):
	var enemy = n["enemy"].duplicate(true)
	enemy["giant"] = g["id"]
	enemy["powers"] = powers_of(g)
	n["enemy"] = enemy
	n["name"] = g["name"]
	n["description"] = "Giant. %s Break its parts to take its powers away." % g["about"]
