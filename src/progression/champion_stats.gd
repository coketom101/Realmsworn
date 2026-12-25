extends RefCounted
# A champion's own record for the champion page's Record tab (gap list #7, 2026-12-06; no UI, tested in
# tests/suites/champion_stats.gd). Wins and losses per adventure come from the profile's champion record
# (Progression.record(id)["adventures"], kept for good since the first save); the battle numbers come from the run
# history (RunHistory, the last MAX_RUNS runs of every champion), so they say "recent".

# summary(db, adventures, runs):
#   adventures: Progression.record(id)["adventures"] ({adventure id: {won, lost}}); runs: RunHistory.filtered(id).
# Returns {won, lost, played, win_rate (0-100), nightmare_clears, cleared (distinct adventures won),
#   best: {} or a row, rows: [{id, name, difficulty, nightmare, won, lost}] hardest first,
#   recent: {runs, battles_won, dealt, best_hit, fastest_win (rounds, 0 none), last: ["won"|"lost"|"abandoned", ...]}}.
static func summary(db, adventures, runs) -> Dictionary:
	var out = {"won": 0, "lost": 0, "played": 0, "win_rate": 0, "nightmare_clears": 0, "cleared": 0, "best": {}, "rows": [],
		"recent": recent(runs)}
	if typeof(adventures) != TYPE_DICTIONARY:
		adventures = {}
	var names = {}
	for r in runs:
		names[str(r.get("adventure", ""))] = str(r.get("adventure_name", ""))
	for id in adventures:
		var h = adventures[id]
		if typeof(h) != TYPE_DICTIONARY:
			continue
		var won = int(h.get("won", 0)) + int(h.get("quick", 0))   # quick wins are kept apart (src/adventure/short_road.gd)
		var lost = int(h.get("lost", 0))
		out["won"] += won
		out["lost"] += lost
		var adv = db.adventures.get(id, {}) if db != null else {}
		var row = {"id": str(id), "name": str(adv.get("name", names.get(str(id), ""))), "difficulty": int(adv.get("difficulty", 0)),
			"nightmare": bool(adv.get("nightmare", false)), "won": won, "lost": lost}
		if row["name"] == "":
			row["name"] = "Other adventures"   # a mode or an adventure from a pack that is switched off
		if won > 0:
			out["cleared"] += 1
			if row["nightmare"]:
				out["nightmare_clears"] += won
		out["rows"].append(row)
	out["rows"].sort_custom(func(a, b): return rank(a) > rank(b) or (rank(a) == rank(b) and a["name"] < b["name"]))
	for row in out["rows"]:
		if row["won"] > 0 and row["name"] != "Other adventures":
			out["best"] = row
			break
	out["played"] = out["won"] + out["lost"]
	if out["played"] > 0:
		out["win_rate"] = int(round(100.0 * out["won"] / out["played"]))
	return out

# How hard an adventure row is: Nightmares above every normal adventure, then by difficulty.
static func rank(row) -> int:
	return (100 if row.get("nightmare", false) else 0) + int(row.get("difficulty", 0))

# The run history's numbers for these runs (newest first): battles won, damage dealt, biggest hit, fastest_win (the
# fewest rounds a won run took over all its battles) and the last eight results.
static func recent(runs) -> Dictionary:
	var out = {"runs": runs.size(), "battles_won": 0, "dealt": 0, "best_hit": 0, "fastest_win": 0, "last": []}
	for r in runs:
		out["battles_won"] += int(r.get("stats", {}).get("wins", 0))
		out["dealt"] += int(r.get("totals", {}).get("dealt", 0))
		out["best_hit"] = max(out["best_hit"], int(r.get("totals", {}).get("best_hit", 0)))
		if str(r.get("status", "")) == "won":
			var rounds = 0
			for b in r.get("battles", []):
				rounds += int(b.get("rounds", 0))
			if rounds > 0 and (out["fastest_win"] == 0 or rounds < out["fastest_win"]):
				out["fastest_win"] = rounds
		if out["last"].size() < 8:
			out["last"].append(str(r.get("status", "")))
	return out

# The champion page's one-line record ("" before the first adventure): "3 wins, 1 loss".
static func short_text(s) -> String:
	if int(s.get("played", 0)) == 0:
		return ""
	var w = int(s["won"])
	var l = int(s["lost"])
	return "%d win%s, %d loss%s" % [w, "" if w == 1 else "s", l, "" if l == 1 else "es"]
