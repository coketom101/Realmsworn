extends RefCounted
# Oaths (2026-12-10, from the Path of Champions patch-notes research): a harmful power you may swear after an elite
# or a boss (not the final stop). Win WINS more battles and it turns into its Vow, a paired power stronger than a
# normal legendary. Lose a battle first and the Oath is broken: the harm stays for the rest of the run.
# No UI here; AdventureRun calls it. Content: tools/oaths_batch1.py -> content/base/powers/oaths.json
# (oath powers carry "oath": {"becomes": <vow id>, "wins": n}, vows carry "vow_of": <oath id>).
#
# state["oaths"] = {oath id: {"wins": n, "state": "sworn" | "kept" | "broken"}} (JSON-safe). One Oath is sworn at a
# time, and an Oath sworn once in a run (kept or broken) is not offered again.
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page
const POOL = "oaths"   # reward pool name ({"choose": "power", "pool": "oaths"})
const OFFER = 2        # Oaths on one offer (you may always skip)

static func is_oath(db, id) -> bool:
	return typeof(db.powers.get(str(id), {}).get("oath")) == TYPE_DICTIONARY

static func is_vow(db, id) -> bool:
	return db.powers.get(str(id), {}).has("vow_of")

# Every Oath in the content (sorted ids).
static func all_oaths(db) -> Array:
	var out = db.powers.keys().filter(func(id): return not str(id).contains("^") and is_oath(db, id))
	out.sort()
	return out

static func enabled(run) -> bool:
	return run.adventure().get("oaths", true) and not run.state.has("guided") and IntroFeatures.open_in(run.state, "oaths")

# The Oath you are working on ("" when none is sworn).
static func active(run) -> String:
	var oaths = run.state.get("oaths", {})
	for id in oaths:
		if oaths[id].get("state", "") == "sworn":
			return id
	return ""

# Oaths this run may still swear (none while one is sworn).
static func pool(run) -> Array:
	if not enabled(run) or active(run) != "":
		return []
	var sworn = run.state.get("oaths", {})
	return all_oaths(run.db).filter(func(id): return not sworn.has(id) and not run.holds_power(id))

# Whether winning this stop offers an Oath: an elite or a boss that is not the last stop of the map.
static func offer_here(run, n) -> bool:
	if n == null or not str(n.get("type", "")) in ["elite", "boss"] or n.get("next", []).is_empty() \
			or run.state.has("heist"):   # (a heist is over before an Oath could turn)
		return false
	return not pool(run).is_empty()

static func swear(run, id):
	if not is_oath(run.db, id):
		return
	var oaths = run.state.get("oaths", {})
	oaths[id] = {"wins": 0, "state": "sworn"}
	run.state["oaths"] = oaths
	run._log("Oath sworn: " + str(run.db.powers[id].get("name", id)))

static func wins_needed(db, id) -> int:
	return max(1, int(db.powers.get(id, {}).get("oath", {}).get("wins", 3)))

# A battle won: the sworn Oath counts it and turns into its Vow at the last win. Returns the Vow gained, or "".
static func on_win(run) -> String:
	var id = active(run)
	if id == "":
		return ""
	var entry = run.state["oaths"][id]
	entry["wins"] = int(entry.get("wins", 0)) + 1
	if entry["wins"] < wins_needed(run.db, id):
		return ""
	entry["state"] = "kept"
	var vow = str(run.db.powers[id]["oath"].get("becomes", ""))
	var at = run.state["powers"].find(id)
	if at >= 0 and run.db.powers.has(vow):
		run.state["powers"][at] = vow
		run._power_bonus(run.db.powers[vow].get("on_gain", {}))
		RunStory.note(run.state, "oath_kept", {"name": str(run.db.powers[id]["name"])}, "power:" + str(id))
		run._log("Oath kept: %s becomes %s" % [run.db.powers[id]["name"], run.db.powers[vow]["name"]])
		return vow
	return ""

# A battle lost: the sworn Oath breaks and its harm stays.
static func on_loss(run):
	var id = active(run)
	if id == "":
		return
	run.state["oaths"][id]["state"] = "broken"
	RunStory.note(run.state, "oath_broken", {"name": str(run.db.powers[id]["name"])}, "power:" + str(id))
	run._log("Oath broken: %s stays for the rest of the adventure" % run.db.powers[id]["name"])

# "1 of 3 wins", "broken" or "" (not an Oath of this run), for the run panel and reward cards.
static func progress(run, id) -> String:
	var entry = run.state.get("oaths", {}).get(str(id), {})
	if entry.is_empty():
		return ""
	match str(entry.get("state", "")):
		"broken":
			return "broken"
		"kept":
			return "kept"
	return "%d of %d wins" % [int(entry.get("wins", 0)), wins_needed(run.db, id)]
