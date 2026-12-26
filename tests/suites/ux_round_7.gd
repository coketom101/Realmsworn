extends "res://tests/suite.gd"
# UX round 7 (2026-12-18): on the sideways phone shop shelf an item ware's words were cut after three lines
# ("Grant your weakes..."); the shelf slides sideways, so they get wider lines instead (more lines would make the
# column taller and every card on the shelf smaller).

func test_sideways_shop_item_words_get_wider_lines():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.screenshot_setup("shop")
	check(ui.adventure_ui._stops_part().sideways_phone_shelf(), "a sideways phone shelf")
	# (2026-12-25: the words stand beside the card with room for seven lines, and the cards take the shelf's height)
	var items = ui.run.state.get("offer", {}).get("items", []).filter(func(w): return w["kind"] == "item")
	var seen = 0
	for box in ui.screen_root.find_children("WareWords", "", true, false):
		if box.is_queued_for_deletion() or box.get_parent().get_parent().name != "ItemWare":
			continue
		seen += 1
		check(box.get_parent() is HBoxContainer and box.get_parent().get_child(0) is Button, "the words stand beside the card")
		check(box.custom_minimum_size.x >= 150.0 and box.get_child(1).max_lines_visible >= 7, "with room to say it all")
	check(not items.is_empty() and seen == items.size(), "every item ware has its words (%d of %d)" % [seen, items.size()])
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.save_profile()   # the phone layout must not stay saved for later suites (test_adv_profiles is shared)
	ui.free()
	completed = true

# Upright (600 wide) a level reward of 25+ letters wraps beside the champion card: "Start adventures with Quick Study"
# kept one line and ran the end page 4 px off the screen.
func test_upright_result_chip_wraps_a_level_reward():
	var ui = runner.make_adventure_ui()
	var UT = load("res://src/ui/ui_theme.gd")
	var was = [UT.upright, UT.phone_pages]
	UT.upright = true
	UT.phone_pages = true
	var box = VBoxContainer.new()
	ui.adventure_ui._result_chip(box, "LEVEL 25", "Start adventures with Quick Study", Color.WHITE)
	var words = null
	for l in box.find_children("*", "Label", true, false):
		if l.text.begins_with("Start"):
			words = l
	check(words != null and words.autowrap_mode != TextServer.AUTOWRAP_OFF, "the reward's words wrap upright")
	UT.upright = was[0]
	UT.phone_pages = was[1]
	box.free()
	ui.free()
	completed = true
