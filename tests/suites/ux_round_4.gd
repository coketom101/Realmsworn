extends "res://tests/suite.gd"
# UX round 4 (2026-12-18): the end-of-run reward list ends above the buttons, and a long unlock names three
# adventures, then "and n more".

const XpResults = preload("res://src/ui/xp_results.gd")

func test_reward_list_fits_the_room_the_anchors_give():
	# the columns ask 400 where the anchors give 200: the list gives back what runs into the buttons
	check(XpResults.trimmed(250.0, 400.0, 200.0, 300.0) == XpResults.LIST_TRIM_MIN, "trimmed to the smallest list")
	check(XpResults.trimmed(250.0, 230.0, 200.0, 300.0) == 220.0, "trimmed by the overflow only")
	check(XpResults.trimmed(250.0, 199.8, 200.0, 300.0) == 250.0, "left alone when it just fits")
	# room left under a list cut short before its rows wrapped: it grows back, up to its rows
	check(XpResults.trimmed(60.0, 100.0, 220.0, 90.0) == 90.0, "grows back to its rows (%d)" % int(XpResults.trimmed(60.0, 100.0, 220.0, 90.0)))
	check(XpResults.trimmed(60.0, 100.0, 130.0, 300.0) == 90.0, "grows only into the room left")
	check(XpResults.trimmed(170.0, 100.0, 400.0, 40.0) == 170.0, "a list taller than its rows keeps its size")
	completed = true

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
