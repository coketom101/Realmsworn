extends "res://tests/suite.gd"
# Goals one more run would finish (engagement round 15, 2026-12-12): Goals.record_run returns "quests_near", the
# quests and achievements the run moved that are now half done or more but not finished (closest first, at most
# Goals.NEAR_MAX); the results page shows them as ALMOST rows.
const Goals = preload("res://src/progression/goals.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const T0 = 1796342400
const ADV = "base:adv_ashen_road"

func _run(champ):
	var done = []
	for n in db.adventures[ADV]["nodes"]:
		done.append(n["id"])
	return {"status": "won", "adventure": ADV, "champion_id": champ, "completed": done, "stats": {"wins": 4, "gold_earned": 70}, "supports": [], "relics_found": []}

func test_runs_name_the_goals_they_brought_close():
	var profile = SaveSystem.new().new_profile("near_q")
	var gq = Goals.new(db, profile, Progression.new(db, profile))
	var seen = 0
	for i in range(8):
		var r = gq.record_run(_run("base:champ_veyra"), 0, T0 + i)
		var near = r.get("quests_near", [])
		check(near.size() <= Goals.NEAR_MAX, "at most %d" % Goals.NEAR_MAX)
		for e in near:
			seen += 1
			check(int(e[1]) < int(e[2]) and int(e[1]) * 2 >= int(e[2]), "%s is half done or more, not finished (%d/%d)" % [e[0], e[1], e[2]])
			check(not r["quests_done"].has(e[0]), "a finished quest is not 'almost'")
		for k in range(near.size() - 1):
			check(float(near[k][1]) / near[k][2] >= float(near[k + 1][1]) / near[k + 1][2], "closest first")
	check(seen > 0, "eight wins bring some goal close (%d)" % seen)
	completed = true

func test_results_page_shows_almost_rows():
	var ui = runner.make_adventure_ui()
	var qid = ui.goals.active("daily")[0]
	var lines = ui.adventure_ui.result_lines({"quests_near": [[qid, 2, 3]]}, {}, true)
	var rows = lines.filter(func(l): return l[0] == "ALMOST")
	check(rows.size() == 1 and rows[0][1].ends_with(": 2 / 3"), "ALMOST row (%s)" % str(rows))
	completed = true
