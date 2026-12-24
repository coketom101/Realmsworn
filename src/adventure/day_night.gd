extends RefCounted
# Day and night on the road (2026-12-22, Thomas: "the road moves from day to night. Nights are harder, pay better and
# bring out different foes"). The time goes by the road's own columns, so every stop has its time from the start and
# the map can show it: each run sets out by day, night falls after FIRST_DAY stops (from the run seed), lasts NIGHT
# stops, and then day (DAY) and night take turns. Dawn always breaks before the last boss.
# At night a battle stop
#   - gives its enemy one more effect, a night one (powers with node_effect "only": "night", by the road's difficulty)
#     and a bigger Nexus (HARDER);
#   - often has a night foe in place of the day's (content foes with "night": true; Foes.pool never rolls them);
#   - pays more: GOLD by stop type and one more option on its first reward choice.
# Resting at a camp at night sleeps until dawn: the next stop is morning and a whole day lies ahead, so the nights
# further on move too (training, scouting and fusing keep the clock as it is).
# A stop off the map (the Hunter, the rival's duel) and an event's fight have no time of day. Named and fixed enemies,
# grudge foes, giants and secret stops keep their enemy at night and only get the rest.
# A run has it only when main turned it on (AdventureRun.set_day_night, setting "day_night", the real game or
# main.night_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd `night`). Never
# in guided runs, on roads shorter than SHORTEST stops, in the champion ladder or with adventure "night": false.
# state["night"] = {"from": column the day starts at, "day": its length, "last": column of the last boss,
#   "at": {stop id: column}}. A stop that met a night foe keeps its day enemy in node "by_day".
const Rng = preload("res://src/engine/rng.gd")
const Foes = preload("res://src/adventure/foes.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")

const FIRST_DAY = [4, 6]   # stops before the first night
const NIGHT = 3
const DAY = 5
const SHORTEST = 8
const BATTLES = ["encounter", "elite", "boss"]
const GOLD = {"encounter": 15, "elite": 25, "boss": 40}
const MORE_OPTIONS = 1
const ONLY = "night"
# Static vars so the sims can try numbers. FOE_CHANCE: percent of the night's encounters and elites with a night foe.
static var FOE_CHANCE = {"encounter": 70, "elite": 50}
# What a night battle adds to the enemy, in percent. On boosted power (RunPressure.boosted: Power Fantasy, the default,
# and above) it is Nexus only, because enemy strength costs far more wins there.
static var HARDER = {"boosted": {"nexus": 15, "power": 0}, "balanced": {"nexus": 10, "power": 3}}

# ---------- the clock ----------
static func on(state) -> bool:
	return typeof(state.get("night")) == TYPE_DICTIONARY and not state["night"].is_empty()

static func fits(run) -> bool:
	var adv = run.adventure()
	return not run.state.has("guided") and adv.get("night", true) and not adv.has("ladder") and IntroFeatures.open_in(run.state, "day_night")

# {stop id: column}: how many stops a walk from the start has passed before it (the longest way there).
static func columns(adv) -> Dictionary:
	var by_id = {}
	for n in adv.get("nodes", []):
		by_id[str(n["id"])] = n
	var out = {}
	var todo = []
	for id in adv.get("start", {}).get("nodes", []):
		todo.append([str(id), 0])
	var guard = 0
	while not todo.is_empty() and guard < 20000:
		guard += 1
		var step = todo.pop_front()
		if not by_id.has(step[0]) or int(out.get(step[0], -1)) >= step[1]:
			continue
		out[step[0]] = step[1]
		if step[1] < by_id.size():   # (a road never loops; this only guards against a broken one)
			for nxt in by_id[step[0]].get("next", []):
				todo.append([str(nxt), step[1] + 1])
	return out

# Sets the run's clock and brings out the night's foes (at the start of a run, a floor and a chapter).
static func cast(run):
	run.state.erase("night")
	if not fits(run):
		return
	var at = columns(run.adventure())
	var last = -1
	for n in run.adventure().get("nodes", []):
		if n.get("type", "") == "boss" and n.get("next", []).is_empty() and not n.has("secret"):
			last = max(last, int(at.get(str(n["id"]), -1)))
	if last + 1 < SHORTEST:
		return
	var roll = _roll(run, "clock")
	run.state["night"] = {"from": 0, "day": FIRST_DAY[0] + roll.next_int(FIRST_DAY[1] - FIRST_DAY[0] + 1), "last": last, "at": at}
	settle(run)

static func _roll(run, what):   # MD5, not hash(): neighbouring stop names get neighbouring hashes, which roll alike
	var key = "night|%s|%d|%d|%s" % [what, int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	return roll

static func night_at(state, column: int) -> bool:
	if not on(state) or column >= int(state["night"]["last"]):
		return false
	var into = column - int(state["night"]["from"]) - int(state["night"]["day"])
	return into >= 0 and into % (NIGHT + DAY) < NIGHT

static func column_of(state, n) -> int:
	return int(state["night"]["at"].get(str(n.get("id", "")), -1)) if on(state) and n != null else -1

static func is_night(run, n) -> bool:
	if n == null or not on(run.state) or run.is_final_boss(n):
		return false
	var c = column_of(run.state, n)
	return c >= 0 and night_at(run.state, c)

# The time where you are: on the map that of the stops you can travel to, in a stop its own.
static func now(run) -> bool:
	return on(run.state) and night_at(run.state, here(run))

static func here(run) -> int:
	var state = run.state
	if not on(state):
		return -1
	if state.get("status", "") != "map":
		var c = column_of(state, run.current_node())
		if c >= 0:
			return c
	return column_of(state, run.node(state["position"])) + 1 if str(state.get("position", "")) != "" else 0

# How many stops from here until the time changes (0: never again on this road).
static func stops_left(run) -> int:
	if not on(run.state):
		return 0
	var c = here(run)
	var dark = night_at(run.state, c)
	for k in range(1, int(run.state["night"]["last"]) - c + 1):
		if night_at(run.state, c + k) != dark:
			return k
	return 0

# "Night in 2 stops", "Dawn in 3 stops" or "" (the map's chip).
static func forecast(run) -> String:
	var left = stops_left(run)
	if left <= 0:
		return ""
	return "%s in %d stop%s" % ["Dawn" if now(run) else "Night", left, "" if left == 1 else "s"]

# Resting at this camp would bring the dawn.
static func can_sleep(run) -> bool:
	return run.state.get("status", "") == "healer" and is_night(run, run.current_node())

static func sleep(run):
	run.state["night"]["from"] = column_of(run.state, run.current_node()) + 1
	run.state["night"]["day"] = DAY
	settle(run)

# ---------- the night's foes ----------
static func can_meet(run, n) -> bool:
	var e = n.get("enemy")
	if not FOE_CHANCE.has(str(n.get("type", ""))) or typeof(e) != TYPE_DICTIONARY or n.has("secret") or n.has("grudge") or n.has("echo"):
		return false
	return run.adventure().get("foes", true) and not e.get("fixed", false) and (not e.has("foe") or e.get("foe_rolled", false))

static func foe_pool(run, stop_type) -> Array:
	var foes = run.foes()
	var tier = Foes.tier_of(run.adventure())
	var out = run.db.foes.keys().filter(func(id): return run.db.foes[id].get("night", false) and foes.fits(run.db.foes[id], tier, stop_type))
	out.sort()
	return out

# Every stop still ahead gets the enemy of its time of day, in the run's own copy of the map.
static func settle(run):
	var adv = run.adventure()
	var copy = null
	var nodes = adv.get("nodes", [])
	for i in range(nodes.size()):
		var n = nodes[i]
		if run.state.get("completed", []).has(n["id"]) or str(run.state.get("node", "")) == str(n["id"]):
			continue
		var dark = is_night(run, n)
		if dark == n.has("by_day"):
			continue
		var changed = _by_night(run, n) if dark else _by_day(n)
		if changed.is_empty():
			continue
		if copy == null:
			copy = nodes.duplicate(false)
		copy[i] = changed
	if copy == null:
		return
	if run.state.has("generated"):
		var g = run.state["generated"].duplicate(false)
		g["nodes"] = copy
		run.state["generated"] = g
	else:
		run.state["map_nodes"] = copy

static func _by_day(n) -> Dictionary:
	var out = n.duplicate(true)
	out.merge(n["by_day"].duplicate(true), true)
	out.erase("by_day")
	return out

# The stop with a night foe on it ({} when the roll keeps the day's enemy).
static func _by_night(run, n) -> Dictionary:
	if not can_meet(run, n):
		return {}
	var roll = _roll(run, "foe|" + str(n["id"]))
	if roll.next_int(100) >= int(FOE_CHANCE[n["type"]]):
		return {}
	var ids = foe_pool(run, n["type"])
	if ids.is_empty():
		return {}
	var id = ids[roll.next_int(ids.size())]
	var foes = run.foes()
	var day = n["enemy"]
	# the stop's own enemy without what the day's foe brought
	var own = day.get("fallback", day).duplicate(true)
	if day.get("foe_rolled", false) and not day.has("fallback"):
		var brought = run.db.foes.get(str(day["foe"]), {}).get("powers", [])
		own["powers"] = own.get("powers", []).filter(func(pw): return not brought.has(pw))
	var enemy = foes.enemy_with(own, id)
	for k in day:   # what the stop itself says about its battle (a named trial, portent, ground ...)
		if not enemy.has(k) and not Foes.FOE_FIELDS.has(k) and not ["cards", "deck", "fallback"].has(k):
			enemy[k] = day[k]
	var out = n.duplicate(true)
	out["by_day"] = {"enemy": day.duplicate(true), "name": n.get("name", ""), "description": n.get("description", "")}
	out["enemy"] = enemy
	out["name"] = str(run.db.foes[id]["name"])
	out["description"] = str(run.db.foes[id].get("description", ""))
	return out

# ---------- the battle ----------
# The night effect of a battle stop ("" by day): one of the road's difficulty, by the run seed and the stop.
static func effect(run, n) -> String:
	if not is_night(run, n) or not BATTLES.has(str(n.get("type", ""))):
		return ""
	var tier = Foes.tier_of(run.adventure())
	var ids = night_effects(run.db).filter(func(id):
		var t = run.db.powers[id]["node_effect"].get("tiers", [0, 99])
		return int(t[0]) <= tier and tier <= int(t[1]))
	if ids.is_empty():
		return ""
	return ids[_roll(run, "effect|" + str(n["id"])).next_int(ids.size())]

static var _effects = {}   # database instance -> ids (the map asks for every stop on every redraw)
static func night_effects(db) -> Array:
	var key = "%d|%d" % [db.get_instance_id(), db.powers.size()]
	if not _effects.has(key):
		var out = []
		for id in db.powers:
			var ne = db.powers[id].get("node_effect")
			if typeof(ne) == TYPE_DICTIONARY and str(ne.get("only", "")) == ONLY:
				out.append(id)
		out.sort()
		_effects = {key: out}
	return _effects[key]

static func harder(run, n) -> Dictionary:
	if not is_night(run, n):
		return {"nexus": 0, "power": 0}
	return HARDER["boosted" if RunPressure.boosted(run) else "balanced"]

# ---------- the pay ----------
static func gold(run, n) -> int:
	return int(GOLD.get(str(n.get("type", "")), 0)) if is_night(run, n) else 0

# The stop's reward with the night's extra option on its first choice.
static func reward(run, n, plain):
	if not is_night(run, n) or typeof(plain) != TYPE_DICTIONARY or str(plain.get("choose", "")) == "":
		return plain
	var out = plain.duplicate(true)
	out["count"] = int(out.get("count", 3)) + MORE_OPTIONS
	return out
