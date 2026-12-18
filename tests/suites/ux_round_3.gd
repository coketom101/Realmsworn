extends "res://tests/suite.gd"
# UX round 3 (2026-12-18): the battle result screen holds the way on; nothing under the ring says it again.

func test_result_screen_is_the_only_way_on():
	var ui = make_ui(81)
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	ui._refresh()
	check(ui._prompt() == "", "no VICTORY! line under the ring (the result screen says it)")
	var outside = []
	for b in ui.screen_root.find_children("*", "Button", true, false):
		if b.is_queued_for_deletion() or str(b.text).to_lower() != "main menu":
			continue
		var at = b
		var in_result = false
		while at != null:
			in_result = in_result or str(at.name) == "ResultScreen"
			at = at.get_parent()
		if not in_result:
			outside.append(b)
	check(outside.is_empty(), "Main menu only on the result screen (%d outside)" % outside.size())
	check(ui.result_banner != null and ui.result_banner.find_child("ResultButtons", true, false) != null, "the result screen has its buttons")
	ui.free()
	completed = true
