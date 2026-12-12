extends "res://tests/suite.gd"
# UI pass 40 (2026-12-12): Settings > Power preset buttons carry a face (heading, words, coloured edge) and the one
# in use says CHOSEN.
const PowerDials = preload("res://src/engine/power_dials.gd")

func test_preset_faces_mark_the_chosen_one():
	var ui = make_ui(5)
	PowerDials.set_preset(ui.profile["settings"], "base:preset_balanced")
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("power")
	var grid = ui.screen_root.find_child("PowerPresets", true, false)
	check(grid != null and grid.get_child_count() >= 2, "the preset buttons")
	var chosen = []
	if grid != null:
		for b in grid.get_children():
			check(b.find_child("PresetFace", true, false) != null and b.find_child("PresetEdge", true, false) != null, "%s has a face and an edge" % b.name)
			for lab in b.find_children("*", "Label", true, false):
				if lab.text.contains("CHOSEN"):
					chosen.append(str(b.name))
	check(chosen == ["Preset_preset_balanced"], "only Balanced says CHOSEN (%s)" % str(chosen))
	ui.free()
	completed = true
