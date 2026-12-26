extends "res://tests/suite.gd"
# The pages of the playable bosses in the look of the rest of the game (src/ui/lair_ui.gd).

func test_choices_are_plates_with_a_painting():
	var ui = runner.make_adventure_ui()
	for want in [["lair_spoils", ["LairCorrupt", "LairFeast"]], ["lair_upgrade", []]]:
		ui.screenshot_setup(want[0])
		var plates = ui.screen_root.find_children("Lair*", "Button", true, false).filter(func(b): return b.find_child("ChoicePicture", true, false) != null)
		check(plates.size() >= 2, "%s offers plates (%d)" % [want[0], plates.size()])
		for b in plates:
			var pic = b.find_child("ChoicePicture", true, false)
			check(pic.crown and pic.title != "" and pic.art_file != "", "%s has a named painting for its head" % b.name)
			check(pic.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a press on the painting of %s is a press on the plate" % b.name)
		for n in want[1]:
			check(plates.any(func(b): return str(b.name) == n), n + " is there")
	ui.free()
	completed = true
