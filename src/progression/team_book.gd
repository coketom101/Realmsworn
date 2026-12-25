extends RefCounted
# The book of Team Ultimates (2026-12-25; no UI here, the page is src/ui/team_screen.gd): which of the moves your pairs
# of champions have unleashed, who did it last and how often. The moves: src/engine/team_ult.gd.
# A battle's moves come from its tale (told["teams"] of src/progression/run_recap.gd), gather in the run
# (state["teams"]) and go into the profile when the run ends, won or lost (Progression.apply_run).
# Save: profile["teams"] = {move id: {"n": times, "lead": card id, "with": card id, "name": as it was called}}.
const TeamUlt = preload("res://src/engine/team_ult.gd")

static func book(profile: Dictionary) -> Dictionary:
	if typeof(profile.get("teams")) != TYPE_DICTIONARY:
		profile["teams"] = {}
	return profile["teams"]

# {} while the move is not found.
static func entry(profile: Dictionary, id: String) -> Dictionary:
	var e = profile.get("teams", {}).get(id, {})
	return e if typeof(e) == TYPE_DICTIONARY else {}

static func found(profile: Dictionary) -> int:
	return moves().filter(func(m): return not entry(profile, m["id"]).is_empty()).size()

static func moves() -> Array:
	return TeamUlt.data()["moves"]

# One finished battle's moves join the run's.
static func add_battle(state: Dictionary, told: Dictionary) -> void:
	if not told.get("teams", []).is_empty():
		state["teams"] = state.get("teams", []) + told["teams"]

# A finished run goes into the book. Returns the names of the moves found for the first time.
static func note_run(profile: Dictionary, state: Dictionary) -> Array:
	var fresh = []
	for t in state.get("teams", []):
		if TeamUlt.move_by_id(str(t["id"])).is_empty():
			continue
		var b = book(profile)
		var e = entry(profile, t["id"])
		if e.is_empty():
			fresh.append(t["name"])
		b[t["id"]] = {"n": int(e.get("n", 0)) + 1, "lead": t["lead"], "with": t["with"], "name": t["name"]}
	return fresh

# The run end page's line ("" when nothing is new).
static func result_text(fresh: Array) -> String:
	if fresh.is_empty():
		return ""
	return "New Team Ultimate%s in your book: %s." % ["" if fresh.size() == 1 else "s", ", ".join(PackedStringArray(fresh))]
