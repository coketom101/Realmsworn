extends "res://tests/suite.gd"
# 2.6 playtest (Thomas, phone): a finger on a reward, shop or power card "hovered" it and the big card stayed over
# the page, so nothing could be picked. Off the battle board a plain tap leaves no hover card; a long-press still
# shows it (TouchInput.holding). Real taps: tools/reward_tap_check.gd -- 2400 1080 touch phone.
const UITheme = preload("res://src/ui/ui_theme.gd")

func test_a_tap_off_the_battle_shows_no_hover_card():
	var ui = make_ui(31)
	var was = UITheme.touch
	UITheme.touch = true
	ui.screen = "adventure"
	var info = ui._card_info("base:recruit")
	var w = ui._card_widget(ui.screen_root, info, "playable", Vector2(150, 210), false, func(): pass, "Recruit")
	ui._hide_inspect()
	ui._show_inspect("Recruit", w, info)
	check(not ui.inspect_panel.visible, "a finger landing on a card outside a battle shows no hover card")
	ui.touch_input.holding = true
	ui._show_inspect("Recruit", w, info)
	ui.touch_input.holding = false
	check(ui.inspect_panel.visible, "a long-press still does")
	ui.touch_input.tap_up.call()
	check(not ui.inspect_panel.visible, "and lifting the finger after a plain tap clears it")
	ui.screen = "combat"
	ui._show_inspect("Recruit", w, info)
	check(ui.inspect_panel.visible, "the battle board keeps its tap-to-look")
	UITheme.touch = was
	completed = true
