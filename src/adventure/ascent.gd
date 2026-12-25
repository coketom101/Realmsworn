extends RefCounted
# The Ascent (2026-12-10, Thomas): a ladder of difficulty levels on top of curses. Winning a run at your highest
# Ascent unlocks the next one; each level adds one more enemy or road rule, the rules add up (a level can replace an
# earlier, smaller version of itself), and the first clear of every level pays a reward. No UI here.
#
# Levels are curses with an "ascent" number (content/base/curses/ascent.json; packs may add more): heat, mutators,
# start and run changes work exactly as a curse's, so the run's heat raises its rewards and every battle, shop and
# healer reads them through the curse rules. Extra fields:
#   "ascent": n            the level (1..)
#   "replaces": curse id   an earlier level this one supersedes (Iron Ranks +10 Nexus replaces Stubborn Ranks +5)
#   "first_clear": {currency: amount}   paid once per profile, the first time a run at this level is won
# Ascent levels never show in the curse picker, and a picked curse that repeats an Ascent rule (the same enemy
# power, or Hard AI) is refused (RunExtras.why_not_curse).
#
# Profile record profile["ascent"] = {"unlocked": n (highest level you may choose; 0 = none yet), "chosen": n (the
# level new runs take), "cleared": [levels won at least once], "champions": {champion id: best level won}}.
# A run's level is run.state["ascent"]; its level curses are in run.state["curses"] with any picked curses.
# Only normal adventures (Journey legs and prestige runs too) climb: game modes ignore the Ascent.

# A win unlocks the next level only on an adventure of at least this many stars (or any Nightmare), so the ladder
# can't be climbed on the shortest roads.
const MIN_DIFFICULTY = 3
# Higher levels need harder roads (balance pass 2026-12-11: a max-star champion won 3-star roads ~98% of the time from
# Ascent 0 to 19, so the climb meant nothing there). [highest level, stars needed]; 0 stars = a Nightmare only.
# A win at Ascent n counts for the climb only on a road that meets the row of n.
const ROADS = [[5, MIN_DIFFICULTY], [10, 5], [15, 7], [999, 0]]
# Ascent heat pays less gold per battle won than picked curses (a 20-level climb would otherwise buy its way up):
# gold per win = picked curses' heat x the economy's gold_per_win_per_heat + Ascent level x this.
const GOLD_PER_LEVEL = 1

# ---------- levels ----------
static func is_level(db, id) -> bool:
	return db.curses.has(id) and int(db.curses[id].get("ascent", 0)) > 0

# {level: curse id} for every loaded level (the first id wins when two packs name the same level).
static func by_level(db) -> Dictionary:
	var out = {}
	var ids = db.curses.keys()
	ids.sort()
	for id in ids:
		var n = int(db.curses[id].get("ascent", 0))
		if n > 0 and not out.has(n):
			out[n] = id
	return out

# The highest level loaded; levels must run 1, 2, 3... without gaps (a gap ends the ladder there).
static func max_level(db) -> int:
	var levels = by_level(db)
	var n = 0
	while levels.has(n + 1):
		n += 1
	return n

static func level_id(db, n) -> String:
	return str(by_level(db).get(int(n), ""))

# The level curses a run at `level` carries: every level up to it, minus the ones a later level replaces.
static func curses_for(db, level) -> Array:
	var levels = by_level(db)
	var out = []
	for n in range(1, min(int(level), max_level(db)) + 1):
		var id = levels[n]
		var gone = str(db.curses[id].get("replaces", ""))
		if gone != "":
			out.erase(gone)
		out.append(id)
	return out

# The level that a list of curse ids holds (the highest level among them; 0 for none).
static func level_of(db, ids) -> int:
	var best = 0
	for id in ids:
		if is_level(db, id):
			best = max(best, int(db.curses[id]["ascent"]))
	return best

# Splits curse ids into [Ascent level, the other (picked) curses].
static func split(db, ids) -> Array:
	var others = []
	for id in ids:
		if not is_level(db, id):
			others.append(id)
	return [level_of(db, ids), others]

# The curses a run code carries for a run: the picked ones plus only the top level's curse (the rest follow from it).
static func code_curses(db, state) -> Array:
	var parts = split(db, state.get("curses", []))
	var out = parts[1].duplicate()
	if parts[0] > 0:
		out.append(level_id(db, parts[0]))
	return out

# Heat from the level curses of a list.
static func heat_of(db, ids) -> int:
	var n = 0
	for id in ids:
		if is_level(db, id):
			n += max(0, int(db.curses[id].get("heat", 1)))
	return n

# One line per rule in force at `level`, lowest first (for the setup page and the run viewer).
static func rules_text(db, level) -> Array:
	var out = []
	for id in curses_for(db, level):
		out.append([int(db.curses[id]["ascent"]), str(db.curses[id].get("text", ""))])
	return out

# The level's own name without the "Ascent n:" prefix.
static func short_name(db, n) -> String:
	var id = level_id(db, n)
	if id == "":
		return ""
	var name = str(db.curses[id].get("name", id))
	var colon = name.find(": ")
	return name.substr(colon + 2) if colon >= 0 else name

static func first_clear(db, n) -> Dictionary:
	var id = level_id(db, n)
	var fc = db.curses[id].get("first_clear", {}) if id != "" else {}
	return fc if typeof(fc) == TYPE_DICTIONARY else {}

# ---------- the profile's record ----------
static func record(profile) -> Dictionary:
	if typeof(profile.get("ascent")) != TYPE_DICTIONARY:
		profile["ascent"] = {}
	var r = profile["ascent"]
	for k in ["unlocked", "chosen"]:
		if typeof(r.get(k)) != TYPE_INT and typeof(r.get(k)) != TYPE_FLOAT:
			r[k] = 0
	if typeof(r.get("cleared")) != TYPE_ARRAY:
		r["cleared"] = []
	if typeof(r.get("champions")) != TYPE_DICTIONARY:
		r["champions"] = {}
	return r

# The highest level this profile may choose (the testing profile may choose every level).
static func unlocked(db, profile) -> int:
	if profile.get("sandbox", false):
		return max_level(db)
	return clamp(int(record(profile)["unlocked"]), 0, max_level(db))

# The level new runs take (never above what is unlocked).
static func chosen(db, profile) -> int:
	return clamp(int(record(profile)["chosen"]), 0, unlocked(db, profile))

static func choose(db, profile, level) -> int:
	record(profile)["chosen"] = clamp(int(level), 0, unlocked(db, profile))
	return int(record(profile)["chosen"])

# The highest level ever won (0 for none).
static func best_cleared(profile) -> int:
	var best = 0
	for n in record(profile)["cleared"]:
		best = max(best, int(n))
	return best

static func champion_best(profile, champ) -> int:
	return int(record(profile)["champions"].get(champ, 0))

# Why a run at `level` can't start on this profile ("" = it can).
static func why_not(db, profile, level) -> String:
	if int(level) <= 0:
		return ""
	if int(level) > max_level(db):
		return "That Ascent level is not loaded."
	if int(level) > unlocked(db, profile):
		return "Ascent %d is locked: win %s at Ascent %d first." % [int(level), road_words(int(level) - 1), int(level) - 1]
	return ""

# Stars a road needs for a win at `level` to count (0 = only a Nightmare counts).
static func road_stars(level: int) -> int:
	for row in ROADS:
		if level <= int(row[0]):
			return int(row[1])
	return 0

# "an adventure of 5 stars or more (or any Nightmare)" / "a Nightmare"
static func road_words(level: int) -> String:
	var need = road_stars(level)
	return "a Nightmare" if need <= 0 else "an adventure of %d stars or more (or any Nightmare)" % need

# Whether a road (an adventure entry) counts for a win at `level`.
static func road_counts(adv: Dictionary, level: int) -> bool:
	if adv.is_empty():
		return false
	if bool(adv.get("nightmare", false)):
		return true
	var need = road_stars(level)
	return need > 0 and int(adv.get("difficulty", 1)) >= need

# Whether a won run counts for the climb: a normal adventure (not a game mode or generated map) that meets the ROADS
# row of the run's level (3 stars or more at first, a Nightmare at the top), or any Nightmare.
static func counts(db, run_state) -> bool:
	if run_state.has("generated") or str(run_state.get("mode_id", "")) != "" or run_state.has("guided") or run_state.has("short"):
		return false
	var adv = db.adventures.get(str(run_state.get("adventure", "")), {})
	return road_counts(adv, int(run_state.get("ascent", 0)))

# What to say about how the next level opens.
static func unlock_hint(db, profile) -> String:
	var u = unlocked(db, profile)
	if u >= max_level(db):
		return "Every Ascent level is open."
	if u == 0:
		return "Win %s to open Ascent 1." % road_words(0)
	return "Win %s at Ascent %d to open Ascent %d." % [road_words(u), u, u + 1]

# Notes a finished run (Progression.apply_run calls it before paying). Returns what happened, for the results page:
# {} when nothing, else {"level", "cleared_first" (bool), "unlocked" (the new top level or 0), "rewards" {currency: n}
# (to be paid by the caller)}.
static func note_run(db, profile, run_state, won) -> Dictionary:
	var level = int(run_state.get("ascent", 0))
	if not won or not counts(db, run_state):
		return {}
	var r = record(profile)
	var out = {"level": level, "cleared_first": false, "unlocked": 0, "rewards": {}}
	if level > 0:
		if not r["cleared"].has(level):
			r["cleared"].append(level)
			r["cleared"].sort()
			out["cleared_first"] = true
			out["rewards"] = first_clear(db, level).duplicate()
		var champ = str(run_state.get("champion_id", ""))
		if champ != "":
			r["champions"][champ] = max(int(r["champions"].get(champ, 0)), level)
	if level >= int(r["unlocked"]) and level < max_level(db):
		r["unlocked"] = level + 1
		out["unlocked"] = level + 1
		if int(r["chosen"]) == level and level > 0:
			r["chosen"] = level + 1   # keep climbing: the next run takes the new level (the setup page can lower it)
	if level <= 0 and out["unlocked"] == 0:
		return {}
	return out

# The results page line: "" when there is nothing to say.
static func result_text(db, res: Dictionary) -> String:
	if res.is_empty():
		return ""
	var bits = []
	if int(res.get("level", 0)) > 0:
		bits.append(("Ascent %d cleared for the first time" if res.get("cleared_first", false) else "Ascent %d cleared") % int(res["level"]))
	if int(res.get("unlocked", 0)) > 0:
		bits.append("Ascent %d (%s) is now open" % [int(res["unlocked"]), short_name(db, int(res["unlocked"]))])
	return ". ".join(PackedStringArray(bits)) + "."
