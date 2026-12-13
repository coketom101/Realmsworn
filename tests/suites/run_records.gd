extends "res://tests/suite.gd"
# Run records (2026-12-11, src/progression/run_records.gd): play time per run, fastest clear and fewest rounds per
# adventure, and feats (wins under a self-set limit) that pay once per adventure.
const RunRecords = preload("res://src/progression/run_records.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _won(adv = "base:adv_frostmere", champ = "base:champ_veyra", seconds = 600, rounds = [5, 6]) -> Dictionary:
	var battles = []
	for r in rounds:
		battles.append({"name": "x", "won": true, "rounds": r})
	return {"status": "won", "adventure": adv, "champion_id": champ, "play_ms": seconds * 1000, "start_relics": 0,
		"stats": {"wins": 2, "powers_gained": 2, "revives_used": 0}, "recap": {"battles": battles}, "xp": 0}

func test_play_time_adds_up_and_skips_idle_time():
	var st = {"status": "map"}
	RunRecords.tick(st, 30000)
	RunRecords.tick(st, 10 * 60 * 1000)
	check(RunRecords.play_seconds(st) == 30 + RunRecords.IDLE_CAP, "a long gap counts at most IDLE_CAP (%d)" % RunRecords.play_seconds(st))
	st["status"] = "won"
	RunRecords.tick(st, 5000)
	check(RunRecords.play_seconds(st) == 30 + RunRecords.IDLE_CAP, "a finished run's clock stops")
	check(RunRecords.clock(75) == "1:15" and RunRecords.clock(3725) == "1:02:05", "clock words")
	completed = true

func test_records_keep_the_best_and_feats_pay_once():
	var profile = {}
	var r1 = RunRecords.note_run(profile, _won(), true)
	check(r1["new_fastest"] and r1["new_fewest"], "the first clear sets both records")
	check(r1["new_feats"] == ["bare_handed", "light_pack", "unbroken"], "all three feats are new (%s)" % str(r1["new_feats"]))
	var slow = _won("base:adv_frostmere", "base:champ_veyra", 900, [9, 9])
	slow["start_relics"] = 2
	var r2 = RunRecords.note_run(profile, slow, true)
	check(not r2["new_fastest"] and not r2["new_fewest"], "a slower run keeps the old records")
	check(not r2["feats"].has("bare_handed"), "relics equipped: not Bare-Handed")
	check(r2["new_feats"].is_empty(), "feats already earned here are not new")
	var fast = _won("base:adv_frostmere", "base:champ_veyra", 300, [4])
	check(RunRecords.note_run(profile, fast, true)["new_fastest"], "a faster run sets a new record")
	check(int(profile["run_records"]["base:adv_frostmere"]["fastest"]["seconds"]) == 300, "300 seconds kept")
	check(RunRecords.note_run(profile, _won(), false).is_empty(), "losses keep no records")
	var gen = _won()
	gen["generated"] = {"id": "x"}
	check(RunRecords.note_run(profile, gen, true).is_empty(), "generated maps keep no records")
	check(RunRecords.feat_reward(["unbroken", "light_pack"], 3) == {"gemstones": 30}, "5 gemstones x 3 stars x 2 feats")
	check(RunRecords.summary(db, profile, "base:adv_frostmere").begins_with("Fastest clear 5:00"), "summary line")
	completed = true

func test_apply_run_pays_new_feats():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	var before = prog.currency("gemstones")
	var res = prog.apply_run(_won())
	check(res.has("records"), "the result carries the records")
	check(prog.currency("gemstones") > before, "feat rewards are paid")
	var again = prog.apply_run(_won())
	check(again["records"].get("rewards", {}).is_empty(), "the same feats pay nothing the second time")
	completed = true

func test_a_run_notes_its_starting_relics():
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 5)
	check(int(run.state["start_relics"]) == 0, "no relics")
	completed = true

# Engagement round 33: feats for the risky road and the live list on the run panel.
func test_risky_road_feats_and_the_live_list():
	var st = _won()
	st["stats"]["elites_won"] = 3
	st["stats"]["trials_won"] = 2
	var got = RunRecords.feats_of(st)
	check(got.has("elite_hunter") and got.has("daredevil"), "3 elites and 2 trials earn both (%s)" % str(got))
	st["stats"]["elites_won"] = 2
	check(not RunRecords.feats_of(st).has("elite_hunter"), "2 elites are not enough")
	var run = {"status": "map", "adventure": "base:adv_frostmere", "start_relics": 0,
		"stats": {"powers_gained": 4, "revives_used": 0, "elites_won": 1}}
	var live = RunRecords.live(run)
	var ids = live.map(func(f): return f["id"])
	check(ids == ["bare_handed", "unbroken", "elite_hunter", "daredevil"], "Light Pack is out of reach after 4 powers (%s)" % str(ids))
	check(live[2]["progress"] == "1/3 elites", "elite progress (%s)" % live[2]["progress"])
	run["generated"] = {"id": "x"}
	check(RunRecords.live(run).is_empty(), "generated maps keep no feats")
	completed = true
