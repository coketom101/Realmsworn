extends RefCounted
# Rule seasons (2026-12-10, idea 4 of the patch-notes research): every two weeks by the local clock a new run-wide
# rule turns on for normal adventures: a power for you, a power for every enemy and sometimes a run rule (gold,
# prices, healing, reward options; the same "run" keys as a power's). The list lives in assets/seasons/seasons.json
# (in order, starting at "anchor", each "days" long, then round again). The setting "rule_seasons" turns them off.
# A run keeps the season it started in (state["season"]), so a run that crosses into the next season is not changed.
# Season powers fire like pet perks (AdventureRun.season_powers) and never count as powers held, so they never make
# the enemy scaling ("per_power") harder. Guided runs, game modes and sandbox runs never get one.
const PATH = "res://assets/seasons/seasons.json"
const DAY = 86400

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var f = FileAccess.open(PATH, FileAccess.READ)
		_data = JSON.parse_string(f.get_as_text()) if f != null else {}
		if typeof(_data) != TYPE_DICTIONARY:
			_data = {}
	return _data

static func length() -> int:
	return max(1, int(data().get("days", 14))) * DAY

# Which season `now` (local seconds) falls in, counting from the anchor (0 before it).
static func index_at(now) -> int:
	var list = data().get("seasons", [])
	if list.is_empty():
		return -1
	var n = int(floor(float(int(now) - int(data().get("anchor", 0))) / length()))
	return posmod(n, list.size())

# The season of `now` as a run carries it: only powers that are loaded; {} when there are none.
static func current(db, now) -> Dictionary:
	return at(db, index_at(now))

# The season at place `i` in the list as a run carries it ({} when there is none; run codes name seasons this way).
static func at(db, i) -> Dictionary:
	var list = data().get("seasons", [])
	if i < 0 or i >= list.size():
		return {}
	var s = list[i]
	var out = {"id": str(s.get("id", "")), "name": str(s.get("name", "")), "text": str(s.get("text", "")),
		"player_powers": s.get("player_powers", []).filter(func(p): return db.powers.has(p)),
		"enemy_powers": s.get("enemy_powers", []).filter(func(p): return db.powers.has(p)),
		"run": s.get("run", {}).duplicate()}
	if out["player_powers"].is_empty() and out["enemy_powers"].is_empty() and out["run"].is_empty():
		return {}
	return out

static func seconds_left(now) -> int:
	var t = int(now) - int(data().get("anchor", 0))
	return length() - posmod(t, length())

static func days_left(now) -> int:
	return int(ceil(seconds_left(now) / float(DAY)))

# The next season's name (for "next: ..." lines).
static func next_name(now) -> String:
	var list = data().get("seasons", [])
	if list.is_empty():
		return ""
	return str(list[posmod(index_at(now) + 1, list.size())].get("name", ""))

# Puts the season on a run that just started (nothing when the season is empty).
static func apply(run, season):
	if typeof(season) != TYPE_DICTIONARY or season.is_empty():
		return
	run.state["season"] = season.duplicate(true)
	run._log("%s: %s" % [season["name"], season["text"]])
