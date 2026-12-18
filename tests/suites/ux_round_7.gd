extends "res://tests/suite.gd"
# UX round 7 (2026-12-18): on the sideways phone shop shelf an item ware's words were cut after three lines
# ("Grant your weakes..."); the shelf slides sideways, so they get wider lines instead (more lines would make the
# column taller and every card on the shelf smaller).

const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func test_sideways_shop_item_words_get_wider_lines():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.screenshot_setup("shop")
	check(ui.adventure_ui._stops_part().sideways_phone_shelf(), "a sideways phone shelf")
	var items = ui.run.state.get("offer", {}).get("items", []).filter(func(w): return w["kind"] == "item")
	var widened = 0
	var upgrade_wide = 0
	for l in ui.screen_root.find_children("*", "Label", true, false):
		if l.is_queued_for_deletion() or l.max_lines_visible != AdventureScreens.SHOP_ITEM_LINES or l.tooltip_text == "":
			continue
		var in_upgrade = false
		var at = l.get_parent()
		while at != null and at != ui.screen_root:
			in_upgrade = in_upgrade or at.name == "UpgradeChoice"
			at = at.get_parent()
		if in_upgrade:
			if l.custom_minimum_size.x > AdventureScreens.PHONE_ITEM_TEXT_W:
				upgrade_wide += 1
		elif l.custom_minimum_size.x > AdventureScreens.PHONE_ITEM_TEXT_W:
			widened += 1
	check(not items.is_empty(), "the shop sells an item (%d)" % items.size())
	check(widened == items.size(), "every item ware's words have wider lines (%d of %d)" % [widened, items.size()])
	check(upgrade_wide == 0, "an upgrade's versions keep their width")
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
