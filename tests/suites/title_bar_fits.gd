extends "res://tests/suite.gd"
# The adventure title bar never asks for more width than the page (0.39 release sweep: late in a run on a 1280-wide
# window the bar's numbers and the DECK & POWERS button made it about 30 px too wide, and the page's right edge,
# the button included, went off the screen). The real layout is checked by tools/scroll_check.gd -- 1280 800 heavy.
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func _run(gold) -> Variant:
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	if ui.profile["settings"].has("ui_layout"):   # the PC layout, whatever an earlier test left in the shared profile
		ui.profile["settings"].erase("ui_layout")
		ui.apply_settings()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 318)
	ui.run.state["gold"] = gold
	ui.run.state["status"] = "map"
	ui.show_run()
	return ui

func _bar(ui) -> Variant:
	var found = ui.screen_root.find_children("TitleBar", "", true, false)
	return found[-1] if not found.is_empty() else null

func _cut(bar) -> Array:
	return bar.find_children("*", "Label", true, false).filter(func(l): return l.clip_text)

func test_the_bar_gives_way_in_steps():
	# the sizes the sweep measured on the late-run map: titles 150 and 80, the rest 989, six chips, eight gaps, room 1228
	check(AdventureScreens.title_bar_step(150, 80, 900, 6, 8, 1228) == 0, "a bar with room keeps its spacing")
	check(AdventureScreens.title_bar_step(150, 80, 1013, 6, 8, 1228) == 1, "31 px too wide: closer spacing is enough")
	check(AdventureScreens.title_bar_step(150, 80, 1035, 6, 8, 1228) == 2, "then closer still")
	check(AdventureScreens.title_bar_step(150, 80, 1100, 6, 8, 1228) == 3, "then slimmer chips")
	check(AdventureScreens.title_bar_step(150, 80, 1180, 6, 8, 1228) == 4, "then the wider title line is cut short")
	check(AdventureScreens.title_bar_step(80, 150, 1180, 6, 8, 1228) == 4, "whichever line that is")
	check(AdventureScreens.title_bar_step(150, 80, 1250, 6, 8, 1228) == 5, "then both")
	check(AdventureScreens.title_bar_step(150, 80, 5000, 6, 8, 1228) == 5, "and it stops there")
	var steps = AdventureScreens.BAR_STEPS
	for i in range(1, steps.size()):
		check(steps[i][0] <= steps[i - 1][0] and steps[i][2] >= steps[i - 1][2], "step %d never takes back what step %d gave" % [i, i - 1])
	completed = true

func test_a_fresh_run_keeps_the_bar_as_designed():
	var ui = _run(40)
	var bar = _bar(ui)
	check(bar != null and ui.adventure_ui.bar_fit == 0, "the bar fits with its normal spacing")
	check(bar.get_child(0).get_theme_constant("separation") == 12 and _cut(bar).is_empty(), "nothing is tightened or cut short")
	completed = true

func test_a_bar_with_huge_numbers_still_fits():
	# far bigger numbers than a run reaches
	var ui = _run(123456789)
	var s = ui.run.state
	for key in ["max_nexus", "nexus", "rerolls", "revives"]:
		s[key] = 1234567890
	# since 2026-12-08 (PoC layout) the map and stop pages show the numbers in the champion chip bottom left;
	# only a finished run's page keeps the chips in its title bar
	var at = ui.run.available_nodes()
	if not at.is_empty():
		s["node"] = at[0]
	s["status"] = "healer"
	ui.show_run()
	check(not ui.screen_root.find_children("RunChampionPortrait", "", true, false).is_empty(), "a stop page shows the champion on the run bar")
	s["status"] = "lost"
	ui.show_run()
	var screens = ui.adventure_ui
	var bar = _bar(ui)
	var chips = bar.get_child(0).get_children().filter(func(c): return c is PanelContainer)
	check(chips.size() == 6, "a finished run's bar keeps all six chips (%d)" % chips.size())
	var parts = bar.get_child(0).get_combined_minimum_size().x
	check(parts <= ui._content_w() + 1, "and still fits the page (%d of %d, step %d)" % [parts, ui._content_w(), screens.bar_fit])
	var cut = _cut(bar)
	check(cut.all(func(l): return l.tooltip_text == l.text and l.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS), "any title cut short ends in \"...\" and says the rest when held")
	completed = true

func test_the_deck_button_keeps_its_width_when_the_drawer_opens_and_closes():
	# 2.2 sweep: the bar was fitted while the button said HIDE DECK; closing the drawer swapped in the longer
	# DECK & POWERS without fitting the bar again, and the page ran 61 px past a 1280-wide window
	var ui = _run(40)
	var screens = ui.adventure_ui
	for opened in [false, true]:
		if screens.drawer_open != opened:
			screens.toggle_drawer()
		ui.show_run()
		var tog = ui.screen_root.find_children("RunPanelToggle", "", true, false)
		check(not tog.is_empty(), "the map has its DECK & POWERS button")
		if tog.is_empty():
			break
		var b = tog[-1]
		var wide = AdventureScreens.button_text_w(b, "DECK & POWERS")
		check(wide > 110, "the longer text is measured (%d)" % wide)
		check(b.custom_minimum_size.x >= wide and b.custom_minimum_size.x >= AdventureScreens.button_text_w(b, "HIDE DECK"),
				"built with the drawer %s, the button already has room for both texts (%d, needs %d)" % ["open" if opened else "closed", b.custom_minimum_size.x, wide])
	completed = true
