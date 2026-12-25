extends RefCounted
# The quick length of an adventure (2026-12-25, Thomas: "a quick version with fewer stops, for when you only have a few
# minutes on your phone"). Any normal adventure can be taken at its full length or quick; the full one stays as it is.
#
# A quick road is made of the adventure's own stops, seven or eight instead of 13 to 28:
#   the opening as it is (a power, a battle, an ally), a column to gear up (a champion item, a shop, an event), one battle
#   (a normal one or an elite), on roads of 3 stars and more a mid-boss, a camp (or a power), and the adventure's own
#   final boss. Which of its stops they are is rolled from the run seed, so the same adventure is different every time.
#   The hidden trail, the secret boss, the Hunter, the rival, giants and nightfall need a longer road and stay away.
#
# It pays by its length: SHARE of the finish XP and of the win or loss reward is quick stops / full stops ("share").
# A win counts for unlocks, quests and the Journey; the first-win reward, the reward slots, win marks, records, Ascent
# levels, Echoes and legendary relics are for the full length (Progression.apply_run and the others ask on(state)).
#
# Run state: "short" {"share": 0.45, "stops": 8, "full": 18}. AdventureRun.start makes it from mode_opts "short" (normal
# adventures only), the map is the run's own copy (map_nodes) and dress() gives AdventureRun.adventure() its numbers.
# The last choice is kept on the profile ("quick_length", src/ui/length_choice.gd). Sims take "short".
const Structure = preload("res://src/adventure/adventure_structure.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const Rng = preload("res://src/engine/rng.gd")

const MIDBOSS_STARS = 3
const SHORTEST = 11            # adventures with fewer stops than this have no quick length
const LAST_STOPS = ["power", "relic", "treasure", "item", "upgrade"]   # beside the camp before the final boss, best first
const OFF = ["hunter", "rival", "giants", "night"]                     # an adventure's own switches (MapHunter.fits ...)

# What the enemies of a quick Nightmare get (percent): its enemies grow with the road, and a quick one ends before they
# have: on Balanced max-star champions won 92 of 100 quick runs of the hardest one against 56 full ones, now 71
# (docs/balance/quick_length_2026-12-25.md). Normal roads came out level with their full length.
static var HARDER = {"boosted": {"nexus": 30, "power": 10}, "balanced": {"nexus": 50, "power": 20}}

static func harder(run) -> Dictionary:
	if not on(run.state) or not run.adventure().get("nightmare", false):
		return {"nexus": 0, "power": 0}
	return HARDER["boosted" if RunPressure.boosted(run) else "balanced"]

static func on(state) -> bool:
	return typeof(state.get("short")) == TYPE_DICTIONARY

# The length a profile picked last.
static func wanted(profile) -> bool:
	return bool(profile.get("quick_length", false))

static func want(profile, quick: bool) -> void:
	profile["quick_length"] = quick

# The part of the full reward a run pays: 1.0 at full length.
static func share(state) -> float:
	return clampf(float(state["short"].get("share", 1.0)), 0.0, 1.0) if on(state) else 1.0

static func final_boss(adv) -> Dictionary:
	for n in adv.get("nodes", []):
		if n.get("type", "") == "boss" and n.get("next", []).is_empty() and not n.has("secret"):
			return n
	return {}

# Whether an adventure (a content entry) has a quick length: it opens the standard way, is long enough and ends in a boss.
static func fits(adv) -> bool:
	return typeof(adv) == TYPE_DICTIONARY and not adv.get("generated", false) and adv.get("quick", true) \
		and not Structure.opening(adv).is_empty() and not final_boss(adv).is_empty() and MapHunter.road_length(adv) >= SHORTEST

static func _dice(key: String) -> Rng:   # MD5, not hash(): neighbouring seeds roll alike with that one
	var r = Rng.new(("short|" + key).md5_text().substr(0, 7).hex_to_int() | 1)
	r.next_int(7)
	return r

# The stops of the quick road as columns of content stops, for this seed.
static func plan(adv, seed_value: int) -> Array:
	var by_id = {}
	for n in adv["nodes"]:
		by_id[n["id"]] = n
	var open = Structure.opening(adv)
	var out = [[by_id[open["power"]]], open["battles"].map(func(id): return by_id[id]), [by_id[open["champion"]]]]
	var used = [open["power"], open["champion"]] + open["battles"]
	var rest = adv["nodes"].filter(func(n): return not n.has("secret") and not used.has(n["id"]))
	var dice = _dice("%s|%d" % [str(adv.get("id", "")), seed_value])
	# One stop that `ok` takes, off the list, so no stop is used twice.
	var take = func(ok: Callable) -> Array:
		var from = rest.filter(ok)
		if from.is_empty():
			return []
		var n = from[dice.next_int(from.size())]
		rest.erase(n)
		return [n]
	var kind = func(t): return take.call(func(n): return n["type"] == t)
	var gear = take.call(func(n): return n["type"] == "item" and Structure.reward_offers(n.get("reward", {}), "item", "champion"))
	for t in ["shop", "event"]:
		gear += kind.call(t)
	out.append(gear)
	out.append(kind.call("encounter") + kind.call("elite"))
	if adv.get("nightmare", false) or int(adv.get("difficulty", 1)) >= MIDBOSS_STARS:
		out.append(take.call(func(n): return Structure.is_midboss(n)))
	var camp = kind.call("healer")
	for t in LAST_STOPS:
		if camp.size() < 2:
			camp += kind.call(t)
	out.append(camp)
	out.append([final_boss(adv)])
	return out.filter(func(col): return not col.is_empty())

# The quick map: copies of those stops, placed and joined column by column.
static func nodes(adv, seed_value: int) -> Array:
	var cols = plan(adv, seed_value).map(func(col): return col.map(func(n): return n.duplicate(true)))
	var out = []
	for x in range(cols.size()):
		var a = cols[x].size()
		for i in range(a):
			var n = cols[x][i]
			n["x"] = x
			n["y"] = 1 if a == 1 else (i * 2 if a == 2 else i)
			n["next"] = []
			if x + 1 < cols.size():   # to the stops of the next column whose share of the height overlaps its own
				var b = cols[x + 1].size()
				for j in range(b):
					if j * a < (i + 1) * b and (j + 1) * a > i * b:
						n["next"].append(cols[x + 1][j]["id"])
			out.append(n)
	return out

# What the menus say about it, without rolling a map: {"stops", "battles", "full", "share"}. {} when it has none.
static func summary(adv) -> Dictionary:
	if not fits(adv):
		return {}
	var cols = plan(adv, 1)
	var full = MapHunter.road_length(adv)
	return {"stops": cols.size(), "full": full, "share": snappedf(float(cols.size()) / full, 0.05),
		"battles": cols.filter(func(col): return col.all(func(n): return n["type"] in Structure.COMBAT)).size()}

# Called by AdventureRun.start before anything is cast on the map.
static func cast(run, adv, seed_value: int) -> void:
	var s = summary(adv)
	if s.is_empty():
		return
	run.state["short"] = {"share": s["share"], "stops": s["stops"], "full": s["full"]}
	run.state["map_nodes"] = nodes(adv, seed_value)

# The run's own adventure entry (AdventureRun.adventure, a copy of the content's).
static func dress(adv, state) -> void:
	adv["name"] = str(adv.get("name", "")) + " (Quick)"
	var xp = adv.get("xp", {}).duplicate()
	xp["completion"] = int(round(int(xp.get("completion", 0)) * share(state)))
	adv["xp"] = xp
	for key in OFF:
		adv[key] = false
