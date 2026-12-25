extends RefCounted
# What helps choose between a champion's star sets (Thomas, 2026-12-25): one plain sentence on how each set plays and
# which of the three is best to start with. No UI here (src/ui/star_set_picker.gd shows it; tests/suites/star_set_guide.gd).
#   line    written by hand in assets/star_sets/how_they_play.json, a champion's sets 1, 2, 3
#   start   measured: tools/champion_ratings.py plays every set as somebody new to the champion would, with few stars
#           and at a low level, and writes the best one beside the ratings (assets/ratings/champion_ratings.json)
# A champion the files don't know (one made in the studio) has neither, and nothing is shown for it.
const StarSets = preload("res://src/progression/star_sets.gd")
const Ratings = preload("res://src/content/champion_ratings.gd")
const LINES_PATH = "res://assets/star_sets/how_they_play.json"

static var _lines = null

static func lines() -> Dictionary:
	if _lines == null:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH)) if FileAccess.file_exists(LINES_PATH) else null
		_lines = parsed["champions"] if typeof(parsed) == TYPE_DICTIONARY else {}
	return _lines

# "Freeze enemies every round, then shatter them with damage."; "" for a constellation that is none of the three sets.
static func line(db, const_id) -> String:
	var n = StarSets.number(db, const_id)
	var own = lines().get(str(db.constellations.get(const_id, {}).get("champion", "")), [])
	return str(own[n - 1]) if n > 0 and n <= own.size() else ""

# {"set": its number, "won": {set number: percent of a newcomer's runs won}} of the set to start with, {} when unknown.
static func start(champ_id) -> Dictionary:
	return Ratings.data()["champions"].get(champ_id, {}).get("start", {})

static func is_start(db, champ_id, const_id) -> bool:
	return StarSets.number(db, const_id) == int(start(champ_id).get("set", -1))

# What was measured, in a sentence: "As a newcomer plays it (few stars, a low level) it won 58% of its test runs; ..."
static func why(champ_id) -> String:
	var s = start(champ_id)
	if s.is_empty():
		return ""
	var best = str(int(s["set"]))
	var others = ["1", "2", "3"].filter(func(n): return n != best and s["won"].has(n)).map(func(n): return "set %s won %d%%" % [n, int(s["won"][n])])
	var out = "Played as a newcomer would, with few stars and at a low level, it won %d%% of its test runs (%s)." % [int(s["won"][best]), " and ".join(others)]
	if s["won"].values().any(func(w): return w > s["won"][best]):
		out += " How strong a set grows with all its stars counts too."
	return out
