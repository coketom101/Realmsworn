extends RefCounted
# How strong each champion is, how strong its star powers are and how hard it is to play (Thomas, 2026-12-24). The
# numbers are measured, not opinions: tools/champion_ratings.py works them out from thousands of simulated runs and writes
# assets/ratings/champion_ratings.json. No UI here (src/ui/rating_parts.gd draws them; tests/suites/champion_ratings.gd).
#
#   power  0-10, how well it does on the hardest roads with everything it can have, as a tier letter too (S to D)
#   stars  0-10, how much its six star powers and bonus stars add to it
#   play   1-10, how hard it is to play well: 1-3 beginner, 4-7 intermediate, 8-10 expert
# Power and stars are kept per star set ("1" is the champion's own constellation). A champion the file doesn't know (one
# made in the studio, or a star set that hasn't been measured) has no rating, and nothing is shown for it.
const DATA_PATH = "res://assets/ratings/champion_ratings.json"

# The roster's orders: [id, label, tooltip].
const SORTS = [
	["", "Sort: by name", "Unlocked champions first, then by name"],
	["power", "Sort: strongest", "The highest power rating first"],
	["stars", "Sort: best star powers", "The champions whose stars add the most first"],
	["easy", "Sort: easiest to play", "The lowest difficulty first"],
	["hard", "Sort: hardest to play", "The highest difficulty first"],
]

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"tiers": [], "champions": {}}
	return _data

# The star set a constellation is: "1" the champion's own, "2" and "3" its spare sets, "" for any other variant.
static func set_key(db, const_id) -> String:
	var c = db.constellations.get(const_id, {})
	return str(int(c["set"])) if c.has("set") else ("1" if c.get("default", false) else "")

# {"power", "tier", "stars", "stars_tier", "play"} of a champion with this constellation; {} when it was never measured.
static func of(db, champ_id, const_id) -> Dictionary:
	var row = data()["champions"].get(champ_id, {})
	var key = set_key(db, const_id)
	if row.is_empty() or not row["power"].has(key):
		return {}
	return {"power": float(row["power"][key]), "tier": tier(row["power"][key]), "stars": float(row["stars"][key]),
		"stars_tier": tier(row["stars"][key]), "play": int(row["play"]), "facts": row["facts"].get(key, {})}

# The letter of a score: the first tier whose lowest score it reaches.
static func tier(score) -> String:
	for t in data()["tiers"]:
		if float(score) >= float(t[1]):
			return str(t[0])
	return ""

# What the test runs behind each rating said, in one sentence.
static func why(kind: String, r: Dictionary) -> String:
	var f = r["facts"]
	match kind:
		"power":
			return "Won %d%% of its test runs on two Nightmare roads (The Ashen Road and Crown of Ash), at level 30 with every star." % int(f["won"])
		"stars":
			return "On Nightmare: The Ashen Road it won %d%% of runs with all its stars and %d%% with none." % [int(f["nightmare"]), int(f["no_stars"])]
	return "Played well it won %d%% of the Ashen Road's Nightmare runs, played carelessly %d%%. How many rules it asks you to follow counts too." % [int(f["nightmare"]), int(f["sloppy"])]

# `ids` in one of the SORTS orders ("" keeps them as they are). `const_of`: Callable(champ_id) -> the constellation it plays.
# Champions without a rating go last.
static func sorted(db, ids: Array, by: String, const_of: Callable) -> Array:
	if by == "":
		return ids
	var score = {}
	for id in ids:
		var r = of(db, id, const_of.call(id))
		if r.is_empty():
			score[id] = 1000.0
		elif by == "easy" or by == "hard":   # as hard as each other: the stronger one first
			score[id] = (r["play"] if by == "easy" else -r["play"]) - r["power"] / 100.0
		else:
			score[id] = -r[by]
	var out = ids.duplicate()
	out.sort_custom(func(a, b): return [score[a], str(db.champions[a]["name"])] < [score[b], str(db.champions[b]["name"])])
	return out
