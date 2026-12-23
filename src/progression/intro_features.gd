extends RefCounted
# The newer features one at a time (engagement round 34; every feature since 2026-12-23, Thomas's "anything else to
# add"). assets/intro/features.json lists them in the order a new player meets them, each with the adventures won
# before it opens (two defeats count as one win, so nobody is stuck), the words of its explanation card and a picture.
#  - Who is held back: only a profile on the new-player ladder (Progression profile "unlock_ladder" == "on"). Older
#    saves, the sandbox, shared run codes, tests and sims have everything (Progression.intro_wins() is -1, and a run
#    carries no "intro_wins").
#  - Where it is asked: main.feature_open(id) inside the main.<feature>_on() functions and by the pages that belong to a
#    feature; open_in(run.state, id) for what a run decides by itself.
#  - profile["intro"]: "met" = features whose card was read (they stay open), "kept" = features this save had before
#    they were held back, "all" = "Open everything now" was pressed.
#  - The results page names what a win opens (Progression.apply_run result "features"), the card explains it the first
#    time it is in front of the player (src/ui/feature_cards.gd), the Field Guide keeps them all (feature_guide.gd).
const PATH = "res://assets/intro/features.json"
# What a save from before 2026-12-23 already played with, whatever its wins.
const HAD_BEFORE = ["bonds", "seasons"]

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {}
	return _data

static func all() -> Array:
	return data().get("features", [])

static func ids() -> Array:
	return all().map(func(f): return f["id"])

# {} for an unknown feature.
static func entry(id: String) -> Dictionary:
	for f in all():
		if f["id"] == id:
			return f
	return {}

static func wins_for(id: String) -> int:
	return int(entry(id).get("wins", 0))

# Adventures won, with every two defeats counted as one more.
static func wins_of(adventures: Dictionary) -> int:
	return int(adventures.get("won", 0)) + int(adventures.get("lost", 0)) / max(1, int(data().get("losses_per_win", 2)))

# Is it open for this profile? `wins` is Progression.intro_wins(), `battles` the battles won in the run being played.
static func is_open(profile: Dictionary, wins: int, id: String, battles := 0) -> bool:
	var f = entry(id)
	if wins < 0 or f.is_empty() or wins >= int(f["wins"]):
		return true
	if f.has("battles") and battles >= int(f["battles"]):
		return true
	return met(profile).has(id) or profile.get("intro", {}).get("kept", []).has(id)

# Inside a run: its own count, so nothing changes half way.
static func open_in(state: Dictionary, id: String) -> bool:
	return not state.has("intro_wins") or int(state["intro_wins"]) >= wins_for(id)

# The features a profile's count passing from `before` to `after` opens, in order. One that opened inside a run
# ("battles") has shown itself already.
static func opened(before: int, after: int, profile := {}) -> Array:
	return ids().filter(func(id): return before < wins_for(id) and after >= wins_for(id) and not entry(id).has("battles") and is_open(profile, after, id) and not is_open(profile, before, id))

# Not turned off in Settings (features without a switch are always on).
static func switched_on(profile: Dictionary, id: String) -> bool:
	var v = profile.get("settings", {}).get(str(entry(id).get("setting", "")), true)
	return v != "off" if typeof(v) == TYPE_STRING else bool(v)

# ---------- the profile ----------
static func met(profile: Dictionary) -> Array:
	return profile.get("intro", {}).get("met", [])

# Met, by its card or by a story of its own (the keep's and the Dark's).
static func seen(profile: Dictionary, id: String) -> bool:
	match id:
		"stronghold": return bool(profile.get("stronghold", {}).get("seen", false))
		"dark": return profile.has("dark")
	return met(profile).has(id)

static func _own(profile: Dictionary) -> Dictionary:
	if typeof(profile.get("intro")) != TYPE_DICTIONARY:
		profile["intro"] = {}
	return profile["intro"]

static func meet(profile: Dictionary, id: String) -> void:
	var own = _own(profile)
	if not own.has("met"):
		own["met"] = []
	if not own["met"].has(id):
		own["met"].append(id)

# The first load with this file: a save already on its way keeps what it had.
static func begin(profile: Dictionary) -> void:
	if profile.has("intro"):
		return
	_own(profile)
	if int(profile.get("adventures", {}).get("started", 0)) > 0:
		profile["intro"]["kept"] = HAD_BEFORE.duplicate()

# A feature that opened during a run ("battles") stays open in the next one.
static func keep_open(profile: Dictionary, wins: int, id: String) -> void:
	if wins >= 0 and wins < wins_for(id) and not is_open(profile, wins, id):
		var own = _own(profile)
		own["kept"] = own.get("kept", []) + [id]

static func open_all(profile: Dictionary) -> void:
	_own(profile)["all"] = true

# Adventures still to win before a feature that lives outside runs opens (a page, a game mode); 0 = open.
static func wins_missing(profile: Dictionary, id: String) -> int:
	if profile.get("sandbox", false) or str(profile.get("unlock_ladder", "on")) == "old" or profile.get("intro", {}).get("all", false) or met(profile).has(id):
		return 0
	return max(0, wins_for(id) - wins_of(profile.get("adventures", {})))

# When a held-back feature opens, in words ("" when it is open).
static func opens_text(profile: Dictionary, wins: int, id: String) -> String:
	if is_open(profile, wins, id):
		return ""
	var f = entry(id)
	if f.has("battles"):
		return "Opens in your first adventure, after %d battles won." % int(f["battles"])
	var left = int(f["wins"]) - wins
	return "Opens after %d more adventure%s won." % [left, "" if left == 1 else "s"]
