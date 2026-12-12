extends "res://tests/suite.gd"
# UI pass 67 (2026-12-12): the run results page (after the guided tutorial and on a finished run's reload) uses the
# whole width: the run panel in its drawer, the stat tiles in even rows with icons, reward chips filling their lines.
const UITheme = preload("res://src/ui/ui_theme.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func test_stat_columns():
	check(AdventureScreens.stat_columns(6, false) == 6, "six tiles: one row")
	check(AdventureScreens.stat_columns(10, false) == 5, "ten tiles: two rows of five")
	check(AdventureScreens.stat_columns(10, true) == 3, "upright: three a row")
	check(AdventureScreens.stat_columns(2, true) == 2, "upright, two tiles: two columns")
	check(AdventureScreens.stat_columns(0, false) == 1, "no tiles: one column")
	completed = true

func test_results_page_parts():
	var ui = make_ui(67)
	ui.screenshot_setup("adventure_end")
	var grids = ui.screen_root.find_children("ResultsStatGrid", "GridContainer", true, false).filter(func(n): return not n.is_queued_for_deletion())
	check(grids.size() == 1, "the stat tiles sit in one grid")
	if grids.size() == 1:
		check(grids[0].columns == AdventureScreens.stat_columns(grids[0].get_child_count(), false), "the grid's columns follow stat_columns")
		var tile = grids[0].get_child(0)
		check(tile.size_flags_horizontal & Control.SIZE_EXPAND != 0, "tiles share their row")
		check(not tile.find_children("*", "Control", true, false).filter(func(n): return n.get_script() == AdventureScreens.StatIcon).is_empty(), "the first tile wears an icon")
	check(not ui.screen_root.find_children("ResultsFlow", "", true, false).is_empty(), "reward chips sit in a results flow")
	check(ui.adventure_ui.drawer_mode, "the run panel is in its drawer on PC")
	var bars = ui.screen_root.find_children("TitleBar", "", true, false)
	check(not bars.is_empty() and bars[-1].find_children("RunPanelToggle", "", true, false).is_empty(), "a finished run's bar keeps its room for the number chips")
	var tog = ui.screen_root.find_children("RunPanelToggle", "", true, false)
	check(not tog.is_empty() and tog[-1].get_parent().get_child(-1).name == "EndRunAdventures", "its DECK & POWERS button sits in the footer, beside the end buttons")
	ui.free()
	completed = true
