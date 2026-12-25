extends RefCounted
# Which bosses have plans (src/engine/enemy_plans.gd: a big move announced a round ahead, and what stops it), and which.
# Bosses and mid-bosses only. Each has three plans, two of its region's when it has any, dealt from the run seed and
# the stop id, so nothing needs saving; the numbers per road difficulty are in assets/plans/plans.json, written by
# tools/enemy_plans.py. A boss with a twist of its own (a giant, an Echo, the rival, the Hunter) has none, nor has one
# whose battle already carries a portent, living ground or a wild monster: one thing to think about at a time.
# Only in battles that froze them on (run.state.combat "plans", main.start_run_battle, setting "enemy_plans"; sims
# `plans`). An adventure opts out with "plans": false, a stop with enemy "plan": "none"; a plan's id there comes first.
const PATH = "res://assets/plans/plans.json"
const Rng = preload("res://src/engine/rng.gd")
const Missions = preload("res://src/adventure/missions.gd")
const Portents = preload("res://src/adventure/portents.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const NONE = "none"

# What the enemies get for a move you can stop and a boss that is Vulnerable after it: percent more Nexus for a boss
# with plans, by road. Tuned with tools/balance_recheck.py; a static var so the sims can try numbers.
static var ANSWER = {"boosted": {"normal": 0, "nightmare": 0}, "balanced": {"normal": 0, "nightmare": 0}}

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"numbers": {}, "plans": []}
	return _data

static func plan(id) -> Dictionary:
	for p in data()["plans"]:
		if p["id"] == str(id):
			return p
	return {}

static func on(run) -> bool:
	return bool(run.state.get("combat", {}).get("plans", false)) and not run.state.has("guided")

# The plans of a boss stop, in the order it uses them ([] when it has none). Asked by the map as well, so it doesn't
# look at whether they are switched on.
static func for_stop(run, n) -> Array:
	if n == null or str(n.get("type", "")) != "boss" or typeof(n.get("enemy")) != TYPE_DICTIONARY or run.state.has("guided"):
		return []
	var adv = run.adventure()
	var named = str(n["enemy"].get("plan", ""))
	if not adv.get("plans", true) or named == NONE or str(n["enemy"].get("giant", NONE)) != NONE:
		return []
	if ["echo", "hunter", "rival"].any(func(k): return n.has(k)):
		return []
	if run.portent_for(n) != "" or run.battlefield_for(n) != "" or run.monster_for(n) != "":
		return []
	# MD5, not hash(): neighbouring stop names roll alike with it (portents.gd)
	var key = "plans|%d|%d|%s|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", "")), str(n.get("id", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	var region = Portents.region_of(adv)
	var own = data()["plans"].filter(func(p): return p["regions"].has(region))
	var any = data()["plans"].filter(func(p): return p["regions"].is_empty())
	roll.shuffle(own)
	roll.shuffle(any)
	var out = [] if plan(named).is_empty() else [plan(named)]
	for from in [own.slice(0, int(data()["numbers"]["own"])), any]:
		for p in from:
			if out.size() < int(data()["numbers"]["count"]) and not out.any(func(q): return q["move"] == p["move"]):
				out.append(p)
	return out

# The battle config "plans" of the enemy side: today's numbers for this road, so a saved battle keeps them.
static func config(run, n, enemy) -> Dictionary:
	var list = for_stop(run, n)
	if list.is_empty():
		return {}
	var first = data()["numbers"]["first"]
	var out = setup_of(list, Missions.tier(run.adventure()))
	out["first"] = int(first[str(n.get("id", "")).md5_text().substr(0, 5).hex_to_int() % first.size()])
	var waves = {}
	for id in Missions.followers(run.db, enemy):
		waves[id] = true
	out["waves"] = waves.keys()
	out["waves"].sort()
	out["giant"] = Recruits.captain(run.db, enemy)
	return out

# These plans with the numbers of tier `t` (0 easiest .. 3 a Nightmare), the first announced in Round 2.
static func setup_of(list: Array, t: int) -> Dictionary:
	var num = data()["numbers"]
	var out = {"first": 2, "list": []}
	for k in ["every", "vulnerable", "slack"]:
		out[k] = int(num[k])
	for p in list:
		var e = {"id": p["id"], "name": p["name"], "art": p["art"], "move": p["move"], "answers": p["answers"].duplicate(), "asks": {}}
		e.merge(_tiered(num["moves"][p["move"]], t))
		for a in num["answers"]:
			e["asks"][a] = _tiered(num["answers"][a], t)
		out["list"].append(e)
	return out

static func _tiered(row: Dictionary, t: int) -> Dictionary:
	var out = {}
	for k in row:
		out[k] = int(row[k][t])
	return out

# Percent more Nexus for this stop's boss (AdventureRun.encounter_config).
static func harder(run, n) -> int:
	if not on(run) or for_stop(run, n).is_empty():
		return 0
	return int(ANSWER["boosted" if RunPressure.boosted(run) else "balanced"]["nightmare" if run.adventure().get("nightmare", false) else "normal"])
