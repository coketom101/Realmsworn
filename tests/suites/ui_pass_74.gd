extends "res://tests/suite.gd"
# UI pass 74 (2026-12-12): a 16:9 phone held upright. The home card fan stays in the band between NEXT UP and the
# words under it (CardFan.keep_clear), and a reward upgrade with two versions is one panel: the card at the left and
# a tappable plate per version beside it (AdventureScreens._upgrade_rows).
const UITheme = preload("res://src/ui/ui_theme.gd")
const MenuScreens = preload("res://src/ui/menu_screens.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func test_fan_keeps_clear():
	var fan = MenuScreens.CardFan.new()
	fan.size = Vector2(560, 760)
	var above = Control.new()
	above.position = Vector2(0, 16)
	above.size = Vector2(560, 220)
	var below = Control.new()
	below.position = Vector2(0, 500)
	below.size = Vector2(560, 240)
	var card = Control.new()
	card.set_meta("fan_slot", 0.0)
	fan.add_child(card)
	fan.centre_y = 0.36
	fan.tall = 0.62
	fan.wide = 0.30
	fan.keep_clear(above, below)
	check(card.position.y >= 246.0 - 0.5, "the card starts under NEXT UP: %d" % card.position.y)
	check(card.position.y + card.size.y <= 492.0 + 0.5, "and ends above the words: %d" % (card.position.y + card.size.y))
	for n in [fan, above, below]:
		n.free()
	completed = true

func test_upright_upgrade_rows():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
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
	ui.run._grant({"choose": "upgrade", "count": 3})
	ui.show_run()
	var offer = ui.run.state.get("offer", {})
	check(offer.get("kind", "") == "upgrade", "an upgrade choice")
	var multi = offer.get("options", []).filter(func(o): return ui.adventure_ui.AdventureRunScript.upgrade_versions(o).size() > 1)
	check(not multi.is_empty(), "with versions to pick")
	var rows = ui.screen_root.find_children("UpgradeRow", "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	check(rows.size() == multi.size(), "one panel a card with versions: %d of %d" % [rows.size(), multi.size()])
	if not rows.is_empty():
		var taps = rows[0].find_children("ItemPlateTap", "Button", true, false)
		check(taps.size() >= 2, "a tappable plate per version")
		var before = ui.run.state.get("status", "")
		taps[0].pressed.emit()
		check(ui.run.state.get("status", "") != "reward" or before != "reward", "a tap on a version takes it")
	UITheme.upright = false
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.save_profile()   # (the run saved the profile with the phone layout: later tests read it)
	TouchInput.base_height = 800
	TouchInput.upright_ok = false
	ui.free()
	completed = true
