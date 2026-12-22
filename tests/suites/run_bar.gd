extends "res://tests/suite.gd"
# The run bar (src/ui/run_bar.gd, UI overhaul part 3): the same bar on every page of a run in progress.
const SaveSystem = preload("res://src/save/save_system.gd")
const RunBar = preload("res://src/ui/run_bar.gd")

func _run() -> Variant:
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	if ui.profile["settings"].has("ui_layout"):
		ui.profile["settings"].erase("ui_layout")
		ui.apply_settings()
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 318)
	ui.run.state["status"] = "map"
	ui.show_run()
	return ui

func _find(ui, name) -> Variant:
	var found = ui.screen_root.find_children(name, "", true, false)
	return found[-1] if not found.is_empty() else null

func test_every_page_of_a_run_has_the_bar():
	var ui = _run()
	var s = ui.run.state
	for n in ui.run.adventure()["nodes"]:
		if n["type"] in ["healer", "removal", "event"]:
			s["node"] = n["id"]
			s["status"] = n["type"]
			ui.show_run()
			for part in ["RunChampionPortrait", "NexusBar", "RunStat_Gold", "RunStat_Deck", "RunRoad"]:
				check(_find(ui, part) != null, "%s page has %s" % [n["type"], part])
	s["status"] = "map"
	ui.show_run()
	check(_find(ui, "RunRoad") != null and _find(ui, "RunRoad").words.contains("ASHEN ROAD"), "the map names the adventure on it")
	check(_find(ui, "RunStat_Rerolls") == null or int(s.get("rerolls", 0)) > 0, "nothing is shown for a count of zero")
	completed = true

func test_a_finished_run_keeps_its_number_chips():
	var ui = _run()
	ui.run.state["status"] = "lost"
	ui.run.state["xp_seen"] = true
	ui.show_run()
	var bar = _find(ui, "TitleBar")   # the newest one: the map page before it is still waiting to be freed
	check(bar.find_child("RunRoad", true, false) == null and bar.find_child("EndRunBack", true, false) != null, "a finished run has its Back and no road")
	completed = true

func test_the_road_marks_bosses_and_where_you_are():
	var ui = _run()
	var steps = RunBar.steps_of(ui.adventure_ui)
	check(steps.size() > 5, "a step per column: %d" % steps.size())
	check(steps.filter(func(st): return st["kind"] == "final").size() == 1 and steps[-1]["kind"] == "final", "the last step is the final boss")
	check(not steps.any(func(st): return st["here"] and st["kind"] == "final"), "you are not there yet")
	var node = ui.run.available_nodes()[0]
	ui.run.state["node"] = node
	ui.run.state["status"] = "healer"
	steps = RunBar.steps_of(ui.adventure_ui)
	check(steps.filter(func(st): return st["here"]).size() == 1, "one step is where you are")
	completed = true

func test_what_changed_counts_from_the_last_page():
	var ui = _run()
	ui.run.state["gold"] = 100
	ui.show_run()
	check(int(RunBar.last["gold"]) == 100, "the bar remembers what it showed")
	ui.run.state["gold"] = 160
	ui.show_run()
	var n = _find(ui, "RunStat_Gold").get_child(1)
	check(n.text == "160" and n.tree_entered.get_connections().size() > 0, "160, and it will count up from 100")
	ui.show_run()
	n = _find(ui, "RunStat_Gold").get_child(1)
	check(n.tree_entered.get_connections().is_empty(), "no counting when nothing changed")
	completed = true
