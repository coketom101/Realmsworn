extends "res://tests/suite.gd"
# Battle trials (AdventureRun.trial_for): some encounter and elite stops offer one more enemy effect for extra gold.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

func _run(seed_value):
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", seed_value)
	return run

# A run whose first open battle stop offers a trial (past the opening power pick): [run, node id].
func _trial_run() -> Array:
	for s in range(1, 80):
		var run = _run(s)
		for id in run.available_nodes():
			run.enter(id)
			if run.state["status"] == "reward":
				run.choose_reward(0)
			break
		for id in run.available_nodes():
			var n = run.node(id)
			if n["type"] in ["encounter", "elite"] and run.trial_for(n) != "":
				return [run, id]
	return []

func test_offers_are_fixed_and_some_stops_have_one():
	var run = _run(11)
	var battles = 0
	var offered = 0
	for n in run.adventure()["nodes"]:
		var t = run.trial_for(n)
		check(t == run.trial_for(n), "the same stop always offers the same trial")
		if n["type"] == "boss":
			check(t == "", "bosses offer no trial")
		if n["type"] in ["encounter", "elite"]:
			battles += 1
			if t != "":
				offered += 1
				check(t != run.node_effect(n), "the trial is not the stop's own enemy effect")
				check(db.ability_source(t) != null, "the trial is a real power")
		elif n["type"] != "boss":
			check(t == "", "stops that are not battles offer none")
	check(battles > 0 and offered > 0 and offered < battles, "some battle stops offer a trial, not all (%d of %d)" % [offered, battles])
	run.state["guided"] = {}
	var none = true
	for n in run.adventure()["nodes"]:
		if run.trial_for(n) != "":
			none = false
	check(none, "guided runs offer no trials")
	completed = true

func test_take_fight_and_win_the_trial():
	var found = _trial_run()
	check(not found.is_empty(), "a seed with a trial on the first battle")
	if found.is_empty():
		completed = true
		return
	var run = found[0]
	var id = found[1]
	var n = run.node(id)
	var pid = run.trial_for(n)
	check(run.take_trial(id), "the trial can be taken")
	check(run.trial_taken(n), "and is taken")
	check(run.stop_enemy_powers(n).any(func(e): return e[0] == pid and e[1] == "trial"), "the stop preview lists it as a trial")
	var saved = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(saved.trial_taken(saved.node(id)), "a taken trial survives a save")
	run.enter(id)
	var cfg = run.encounter_config()
	check(cfg["enemy"]["powers"].has(pid) and cfg["trial"] == pid, "the enemy fights with the trial's effect")
	var gold = int(run.state["gold"])
	run.finish_combat(0, int(run.state["nexus"]))
	check(int(run.state["gold"]) >= gold + run.trial_gold(n), "winning pays the trial's gold")
	check(int(run.state["stats"].get("trials_won", 0)) == 1, "the run counts trials won")
	check(not run.state.has("trial"), "the trial is done after the win")
	completed = true

func test_a_trial_lapses_on_another_stop():
	var found = _trial_run()
	if found.is_empty():
		completed = true
		return
	var run = found[0]
	var id = found[1]
	run.take_trial(id)
	var other = ""
	for o in run.available_nodes():
		if o != id:
			other = o
	if other != "":
		run.enter(other)
		check(not run.state.has("trial"), "going to another stop drops the trial")
	run.drop_trial()
	check(not run.state.has("trial"), "drop_trial clears it")
	completed = true

func test_map_badge_and_preview_toggle():
	var ui = make_ui(71)
	ui.saves.delete_run(ui.PROFILE)
	var id = ""
	for s in range(300, 380):
		ui.start_adventure(ADV, "base:starter_veyra", s)
		for o in ui.run.available_nodes():
			ui.run.enter(o)
			if ui.run.state["status"] == "reward":
				ui.run.choose_reward(0)
			break
		for o in ui.run.available_nodes():
			if ui.run.node(o)["type"] in ["encounter", "elite"] and ui.run.trial_for(ui.run.node(o)) != "":
				id = o
		if id != "":
			break
		ui.saves.delete_run(ui.PROFILE)
	check(id != "", "a run with a trial stop on the road")
	if id != "":
		ui.show_run()
		var badges = ui.screen_root.find_children("TrialBadge_*", "", true, false)
		check(not badges.is_empty(), "the map shows a trial badge on the stop")
		var a = ui.adventure_ui
		a.open_stop_preview(id)
		var toggle = a.stop_preview.find_child("TrialToggle", true, false) if a.stop_preview != null else null
		check(toggle != null and toggle.text == "TAKE THE TRIAL", "the stop preview offers the trial")
		if toggle != null:
			toggle.pressed.emit()
		check(ui.run.trial_taken(ui.run.node(id)), "TAKE THE TRIAL takes it")
		toggle = a.stop_preview.find_child("TrialToggle", true, false) if a.stop_preview != null else null
		check(toggle != null and toggle.text.begins_with("TRIAL TAKEN"), "the preview shows it taken")
		a.close_stop_preview()
		ui.profile["settings"]["stop_preview"] = false
		a._on_stop(id)
		check(ui.run.state["status"] == "combat", "with battle details off, a tap on the stop goes straight in")
		ui._refresh()
		check(ui.screen_root.find_child("TrialChip", true, false) != null, "the battle bar shows the trial")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
