extends "res://tests/suite.gd"
# 0.20: random maps and game modes. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")
const DAY = 86400
const T0 = 1796342400   # 2026-12-04 00:00 UTC, a Friday
const MapGenerator = preload("res://src/adventure/map_generator.gd")
const Modes = preload("res://src/adventure/modes.gd")

func test_map_generator_makes_valid_maps():
	var v = Validator.new(db)
	var gen = MapGenerator.new(db)
	var problems = []
	var types = {}
	for difficulty in range(1, 6):
		for s in range(1, 13):
			for rush in [false, true]:
				var adv = gen.generate(s * 31 + difficulty, {"id": "gen:test", "difficulty": difficulty, "columns": 5 + s % 8, "boss_rush": rush})
				var errs = v.validate("adventures", adv)
				if not errs.is_empty():
					problems.append([difficulty, s, rush, errs.slice(0, 2)])
				for n in adv["nodes"]:
					types[n["type"]] = true
				var last = adv["nodes"].filter(func(n): return n["next"].is_empty() and not n.has("secret"))   # a secret boss is an extra ending
				check(last.size() == 1 and last[0]["type"] == "boss", "one final boss")
				if rush:
					check(adv["nodes"].filter(func(n): return n["type"] in ["encounter", "elite"]).is_empty(), "boss rush has only bosses")
	check(problems.is_empty(), "every generated map validates: " + str(problems.slice(0, 3)))
	for t in ["encounter", "elite", "boss", "shop", "healer", "event", "champion"]:
		check(types.has(t), "generator uses " + t)
	var a = gen.generate(77, {"id": "gen:a"})
	var b = MapGenerator.new(db).generate(77, {"id": "gen:a"})
	check(JSON.stringify(a) == JSON.stringify(b), "same seed, same map")
	check(JSON.stringify(a) != JSON.stringify(gen.generate(78, {"id": "gen:a"})), "another seed, another map")
	completed = true

func test_random_map_runs_save_and_play():
	var gen = MapGenerator.new(db)
	var adv = gen.generate(5, {"id": "gen:play", "difficulty": 2, "columns": 6})
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_rhoswen", 9)
	check(run.state["generated"]["id"] == "gen:play" and run.adventure()["name"] == adv["name"], "run keeps its generated map")
	runner.to_first_battle(run)
	runner.play_run_battle(run)
	run.finish_combat(0, 12)   # the battle is played to its end above; the walk below needs the run alive
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(back.adventure()["nodes"].size() == adv["nodes"].size(), "generated map survives save and load")
	runner._walk(back)
	check(back.is_over() and back.state["status"] == "won", "a generated run reaches its end: " + back.state["status"])
	var gq = runner._fresh_goals("tg5")
	var stats = gq.run_stats(back.state, 0)
	var bosses = back.state["completed"].filter(func(id): return back.node(id)["type"] == "boss").size()
	check(bosses == 2 and stats["bosses_won"] == bosses and stats["adventures_won"] == 1, "quests count bosses (mid-boss and boss) on generated maps")
	completed = true

func test_endless_floors():
	var gen = MapGenerator.new(db)
	var opts = {"id": "mode:endless", "name": "Endless Road", "difficulty": 1, "columns": 5}
	var run = AdventureRun.new(db)
	run.start(gen.generate(3, opts), "base:champ_veyra", 3, {}, [], "endless", opts)
	check(run.state["mode"] == "endless" and run.state["floor"] == 1, "endless run starts on floor 1")
	var first_boss = 0
	for n in run.adventure()["nodes"]:
		if n["type"] == "boss":
			first_boss = int(n["enemy"]["nexus"])
	var guard = 0
	while run.state["floor"] == 1 and guard < 60:
		guard += 1
		runner._walk(run, 1)
	check(run.state["floor"] == 2 and run.state["status"] == "map" and not run.is_over(), "the boss opens floor 2")
	check(run.state["position"] == "" and run.state["completed"].is_empty() and run.adventure()["name"].ends_with("Floor 2"), "a fresh map")
	var second_boss = 0
	for n in run.adventure()["nodes"]:
		if n["type"] == "boss":
			second_boss = int(n["enemy"]["nexus"])
	check(second_boss >= 2, "floor 2 boss has Nexus: %d (floor 1: %d)" % [second_boss, first_boss])
	runner._walk(run, 200, false)
	check(run.state["status"] == "lost" and run.state["floor"] == 2, "a loss ends the endless run on its floor")
	completed = true

func test_modes_daily_weekly_and_records():
	var profile = SaveSystem.new().new_profile("tm")
	var m = Modes.new(db, profile)
	check(m.order()[0] == "base:mode_quick" and m.order()[1] == "base:mode_random" and m.order().size() >= 7, "modes in order (Quick Road first since 2026-12-08)")
	check(m.why_locked("base:mode_random", T0) == "", "random maps are open")
	check(m.why_locked("base:mode_daily", T0).contains("Win 1"), "daily needs a win")
	profile["adventures"]["won"] = 3
	var d1 = m.build("base:mode_daily", T0 + 100, 5)
	var d2 = m.build("base:mode_daily", T0 + 5000, 999)
	check(JSON.stringify(d1["adventure"]) == JSON.stringify(d2["adventure"]) and d1["seed"] == d2["seed"], "same day, same daily map and seed")
	var d3 = m.build("base:mode_daily", T0 + DAY, 5)
	check(JSON.stringify(d1["adventure"]) != JSON.stringify(d3["adventure"]), "next day, new map")
	check(d1["adventure"]["start"].get("powers", []).size() == 1, "daily blessing power")
	var w = m.build("base:mode_weekly", T0, 1)
	check(w["adventure"].get("mutators", {}).get("enemy_powers", []).size() == 1, "weekly enemy twist")
	check(JSON.stringify(w["adventure"]) == JSON.stringify(m.build("base:mode_weekly", T0 + 2 * DAY, 2)["adventure"]), "same week, same weekly map")
	var r1 = m.build("base:mode_random", T0, 11)
	var r2 = m.build("base:mode_random", T0, 12)
	check(JSON.stringify(r1["adventure"]) != JSON.stringify(r2["adventure"]), "random maps differ by run")
	var rush = m.build("base:mode_boss_rush", T0, 4)["adventure"]
	check(rush["nodes"].filter(func(n): return n["type"] == "boss").size() >= 3, "boss rush has several bosses")
	m.start_attempt("base:mode_daily", T0)
	check(m.why_locked("base:mode_daily", T0 + 60).contains("No attempts"), "one daily attempt")
	check(m.why_locked("base:mode_daily", T0 + DAY) == "", "a new attempt tomorrow")
	var fake = {"mode_id": "base:mode_endless", "status": "lost", "floor": 4, "stats": {"wins": 9}, "champion_id": "base:champ_orla"}
	var res = m.finish(fake)
	check(res["new_best"] and profile["modes"]["base:mode_endless"]["best"]["floor"] == 4, "endless best floor kept")
	fake["floor"] = 2
	check(not m.finish(fake).get("new_best", false) and profile["modes"]["base:mode_endless"]["best"]["floor"] == 4, "a worse run keeps the best")
	var v = Validator.new(db)
	for id in m.order():
		check(v.validate("adventures", m.build(id, T0, 3)["adventure"]).is_empty(), id + " builds a valid map")
	completed = true

func test_ui_modes_screen_and_mode_runs():
	var ui = runner.make_studio_ui("v020")
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.clock_override = T0
	ui.profile["adventures"]["won"] = 3
	ui.profile["modes"] = {}
	var before = ui.render_count
	ui.menus.show_modes()
	check(ui.screen == "modes" and ui.render_count == before + 1, "modes screen draws")
	ui.menus.show_adventure_champions("", "base:mode_endless")
	check(ui.screen == "adventure_champions", "champion picker for a mode")
	ui.start_mode("base:mode_endless", "base:champ_veyra", 8)
	check(ui.run != null and ui.run.state["mode_id"] == "base:mode_endless" and ui.screen == "adventure", "mode run starts on its map")
	check(ui.saves.load_run(ui.PROFILE)["generated"]["nodes"].size() > 0, "the generated map is saved")
	var resumed = ui.saves.load_run(ui.PROFILE)
	check(ui.missing_content(resumed).is_empty(), "a mode save needs no adventure from content")
	ui.run.state["floor"] = 3
	ui.run.state["status"] = "lost"
	ui.show_run()
	check(ui.run.state["result"]["mode"]["floor"] == 3 and ui.profile["modes"]["base:mode_endless"]["best"]["floor"] == 3, "endless result recorded")
	ui.end_run()
	ui.start_mode("base:mode_daily", "base:champ_veyra")
	ui.abandon_run()
	ui.start_mode("base:mode_daily", "base:champ_veyra")
	check(ui.run == null and ui.message.contains("No attempts"), "daily allows one attempt")
	ui.show_menu()
	ui.clock_override = -1
	completed = true
