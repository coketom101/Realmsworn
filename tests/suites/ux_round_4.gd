extends "res://tests/suite.gd"
# UX round 4 (2026-12-18): a long unlock names three adventures, then "and n more". (The end-of-run reward list now
# fills the room its column has, checked in tests/suites/run_story_page.gd.)

func test_long_adventure_groups_name_three():
	var ui = make_ui(82)
	var ids = []
	for id in ui.db.adventures:
		if not str(ui.db.adventures[id].get("name", "")).begins_with("Nightmare: ") and ids.size() < 7:
			ids.append(id)
	var text = ui.adventure_ui.adventure_group(ids)
	check(text.begins_with("7 adventures (") and text.ends_with(" and 4 more)"), "three names then the rest counted (%s)" % text)
	var few = ui.adventure_ui.adventure_group(ids.slice(0, 3))
	check(not few.contains("more"), "three or fewer: all named (%s)" % few)
	ui.free()
	completed = true
