extends "res://tests/suite.gd"
# UI pass 72 (2026-12-12): on an upright phone each item reward is a row: its card on the left and the item on a
# plate that fills the rest of the row (picture, rarity, name, words); a tap on the plate chooses like the card.
const UITheme = preload("res://src/ui/ui_theme.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func _last_all(ui, name) -> Array:
	return ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion() and not _old(ui, n))

func _old(ui, n) -> bool:
	while n != null and n.get_parent() != ui.screen_root:
		n = n.get_parent()
	return n == null or n.is_queued_for_deletion()

func ui_saves_clear():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")

func test_upright_item_reward_plates():
	ui_saves_clear()
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	UITheme.upright = true
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 42)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.run.finish_combat(0, 15)
	ui.run.choose_reward(0)
	ui.run.state["node"] = "e2"
	ui.run._grant({"choose": "item"})
	ui.show_run()
	var offer = ui.run.state.get("offer", {})
	var n = offer.get("options", []).size()
	check(offer.get("kind", "") == "item" and n >= 2, "an item reward with choices: %s" % [offer.get("kind", "")])
	var plates = _last_all(ui, "ItemOfferPlate")
	check(plates.size() == n, "one plate a choice: %d of %d" % [plates.size(), n])
	if not plates.is_empty():
		check(plates[0].custom_minimum_size.x > AdventureScreens.ITEM_WORDS_W, "the plate is wider than the old words column: %d" % plates[0].custom_minimum_size.x)
		check(plates[0].custom_minimum_size.x <= AdventureScreens.ITEM_PLATE_MAX, "and no wider than its most")
	var taps = _last_all(ui, "ItemPlateTap")
	check(taps.size() == n, "every plate takes a tap")
	if taps.size() >= 2:
		taps[1].pressed.emit()
		check(ui.adventure_ui.reward_select != null and not ui.adventure_ui.reward_select.disabled, "a tap on the second plate chooses it (SELECT is on)")
	UITheme.upright = false
	ui.show_run()
	check(_last_all(ui, "ItemOfferPlate").size() == n, "sideways: a plate beside each card too (2026-12-25)")
	UITheme.upright = false
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.save_profile()   # (the run saved the profile with the phone layout: later tests read it)
	TouchInput.base_height = 800
	TouchInput.upright_ok = false
	ui.free()
	completed = true
