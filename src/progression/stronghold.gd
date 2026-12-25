extends RefCounted
# Your stronghold (22 Dec 2026, Thomas: "a home base you build up between runs, with a forge, a library and a war room that
# each unlock perks"): a ruined keep on the mountain that you rebuild with stone. Each room has five levels; every level
# unlocks a lasting perk for all champions. The rules only: the page is src/ui/stronghold_screen.gd, the numbers, perks and
# words come from tools/stronghold.py (assets/stronghold/stronghold.json).
#
# Stone comes from finished adventures (won more than lost, a Nightmare or a place freed from the Dark on top) and from
# expeditions that come home. It has no other use and nothing else is spent here.
#
# profile["stronghold"] (made when the first stone comes in or the page is first opened):
#   stone, earned   what you hold, and all you ever had
#   rooms           room -> level (0-5)
#   seen            the opening story was told
#   runs            adventures finished since (picks the champion item and the line by the fire)
#
# Where the perks work: bonuses() are added to every champion's start bonuses (Progression.start_bonuses, so never in trials
# with fixed progress); extra(profile, key) is asked by the XP a run pays, relic level costs, expeditions, the Dark's pace
# and AdventureRun (champion_item, through the start bonus "champion_item").
const ShortRoad = preload("res://src/adventure/short_road.gd")   # the quick length of an adventure
const Heist = preload("res://src/adventure/heist.gd")
const PATH = "res://assets/stronghold/stronghold.json"
const MAX_LEVEL = 5

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f = FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = parsed if parsed is Dictionary else {"costs": [], "stone": {}, "rooms": {}, "order": [], "hearth": []}
	return _data

static func rooms() -> Array:
	return data()["order"]

static func room(id) -> Dictionary:
	return data()["rooms"].get(id, {})

# ---------- the state ----------
# As it is ({} before the first stone), for looking at it; open_state makes it.
static func state(profile) -> Dictionary:
	var s = profile.get("stronghold", {}) if typeof(profile) == TYPE_DICTIONARY else {}
	return s if typeof(s) == TYPE_DICTIONARY else {}

static func open_state(profile) -> Dictionary:
	var s = state(profile)
	for k in ["stone", "earned", "runs"]:
		s[k] = max(0, int(s.get(k, 0))) if typeof(s.get(k, 0)) in [TYPE_INT, TYPE_FLOAT] else 0
	if typeof(s.get("rooms")) != TYPE_DICTIONARY:
		s["rooms"] = {}
	s["seen"] = bool(s.get("seen", false))
	profile["stronghold"] = s
	return s

static func level(profile, id) -> int:
	var r = state(profile).get("rooms", {})
	var n = r.get(id, 0) if typeof(r) == TYPE_DICTIONARY else 0
	return clampi(int(n), 0, MAX_LEVEL) if typeof(n) in [TYPE_INT, TYPE_FLOAT] else 0

static func levels(profile) -> int:
	var n = 0
	for id in rooms():
		n += level(profile, id)
	return n

static func stone(profile) -> int:
	return 9999 if profile.get("sandbox", false) else int(state(profile).get("stone", 0))

# Which painting shows a level: ruin, rebuilt or grand (art/stronghold).
static func look(at) -> String:
	return "ruin" if at <= 0 else "rebuilt" if at < 3 else "grand"

# ---------- building ----------
static func cost(profile, id) -> int:
	var at = level(profile, id)
	return int(data()["costs"][at]) if at < data()["costs"].size() else 0

static func why_not(profile, id) -> String:
	if room(id).is_empty():
		return "There is no such room."
	if level(profile, id) >= MAX_LEVEL:
		return "Finished."
	var short = cost(profile, id) - stone(profile)
	return "%d more stone needed." % short if short > 0 else ""

# Builds the room's next level and returns its row ({} when it can't be built).
static func build(profile, id) -> Dictionary:
	if why_not(profile, id) != "":
		return {}
	var s = open_state(profile)
	if not profile.get("sandbox", false):
		s["stone"] -= cost(profile, id)
	var at = level(profile, id)
	s["rooms"][id] = at + 1
	return room(id)["levels"][at]

# Rooms you could build on right now.
static func ready(profile) -> Array:
	return rooms().filter(func(id): return why_not(profile, id) == "")

# ---------- stone ----------
static func add_stone(profile, n):
	var s = open_state(profile)
	s["stone"] += int(n)
	s["earned"] += int(n)

# A finished adventure: what it brings home. `freed`: it freed a place from the Dark.
static func after_run(profile, run_state, nightmare = false, freed = false) -> int:
	var pay = data()["stone"]
	var won = run_state.get("status", "") == "won"
	var n = int(pay.get("won" if won else "lost", 0))
	if won and nightmare:
		n += int(pay.get("nightmare", 0))
	if won and Heist.on(run_state):   # out of a heist early: a share, as for its XP
		n = max(int(pay.get("lost", 0)), int(ceil(n * Heist.xp_share(run_state))))
	if won and ShortRoad.on(run_state):   # the quick length pays its part
		n = max(int(pay.get("lost", 0)), int(ceil(n * ShortRoad.share(run_state))))
	if freed:
		n += int(pay.get("freed", 0))
	add_stone(profile, n)
	profile["stronghold"]["runs"] += 1
	return n

static func trip_stone(length) -> int:
	return int(data()["stone"].get("expedition", {}).get(length, 0))

# ---------- the perks ----------
static func _built(profile) -> Array:
	var out = []
	if state(profile).is_empty():
		return out
	for id in rooms():
		out.append_array(room(id)["levels"].slice(0, level(profile, id)))
	return out

# The start bonuses of everything built (Progression.combine_bonuses adds them up).
static func bonuses(profile) -> Array:
	return _built(profile).filter(func(l): return l.has("bonus")).map(func(l): return l["bonus"])

static func extra(profile, key) -> int:
	var n = 0
	for l in _built(profile):
		n += int(l.get("extra", {}).get(key, 0))
	return n

# ---------- by the fire ----------
# A line about two champions who are at home: {text, who: [ids]} ({} when fewer than two are). It changes with every
# adventure and every few hours. `name_of(id)` gives the name to call them.
static func hearth(profile, home: Array, now: int, name_of: Callable) -> Dictionary:
	if home.size() < 2:
		return {}
	var h = hash("hearth|%d|%d" % [int(state(profile).get("runs", 0)), now / 14400]) & 0x7fffffff
	var a = home[h % home.size()]
	var rest = home.filter(func(c): return c != a)
	var b = rest[(h / 97) % rest.size()]
	var lines = data()["hearth"]
	return {"who": [a, b], "text": str(lines[(h / 7919) % lines.size()]).format({"a": name_of.call(a), "b": name_of.call(b)})}
