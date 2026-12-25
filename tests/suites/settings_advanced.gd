extends "res://tests/suite.gd"
# Short settings pages (Thomas, 2026-12-25): the rarely used settings wait under ADVANCED. Every setting is still
# there, keeps its saved value, and the bar says how many hidden ones were changed.
const SettingsModel = preload("res://src/ui/settings_model.gd")

# Kept in TAB_KEYS for "Restore defaults", but not rows with a control of that name: old saves' keys, the key grid, the
# power dials (their own rows, tests/suites/power_dials.gd) and what only shows on phones or for classic saves.
const NO_ROW = ["fullscreen", "colour_safe", "keys", "power_preset", "power_dials", "power_overrides", "power_tiers",
	"power_fantasy", "enemy_strength", "screen_turn"]

func _rows(ui) -> Array:
	var out = []
	for row in ui.menus.settings_screen.scroll.find_children("*", "HBoxContainer", true, false):
		if row.has_meta("setting"):
			out.append(row.get_meta("setting"))
	return out

func _bar(ui):
	return ui.menus.settings_screen.scroll.find_child("Advanced", true, false)

func _open(ui, tab):
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab(tab)

func test_every_setting_is_still_on_its_page():
	var ui = make_ui(61)
	ui.profile["settings"] = {}
	for tab in SettingsModel.TAB_KEYS:
		_open(ui, tab)
		var short = _rows(ui)
		for key in SettingsModel.advanced_keys(tab):
			check(not short.has(key), "%s: %s waits under ADVANCED" % [tab, key])
		if _bar(ui) != null:
			_bar(ui).pressed.emit()
		var all = _rows(ui)
		for key in SettingsModel.TAB_KEYS[tab]:
			if not NO_ROW.has(key):
				check(all.count(key) == 1, "%s: one row for %s (found %d)" % [tab, key, all.count(key)])
	ui.free()
	completed = true

func test_everyday_settings_are_real_ones():
	for tab in SettingsModel.EVERYDAY:
		for key in SettingsModel.EVERYDAY[tab]:
			check(SettingsModel.TAB_KEYS[tab].has(key), "%s is a setting of %s" % [key, tab])
	completed = true

func test_the_bar_opens_stays_open_and_closes():
	var ui = make_ui(62)
	ui.profile["settings"] = {}
	_open(ui, "gameplay")
	check(not _rows(ui).has("map_fog"), "closed at first")
	_bar(ui).pressed.emit()
	check(_rows(ui).has("map_fog"), "a press opens it")
	ui.menus.set_setting("map_fog", false)
	check(_rows(ui).has("map_fog"), "a change keeps it open")
	ui.menus.settings_screen.set_tab("display")
	check(not _rows(ui).has("vsync"), "each page has its own")
	ui.menus.settings_screen.set_tab("gameplay")
	check(_rows(ui).has("map_fog"), "still open on the way back")
	_bar(ui).pressed.emit()
	check(not _rows(ui).has("map_fog"), "a second press closes it")
	check(ui.profile["settings"].get("map_fog") == false, "a hidden setting keeps its value")
	ui.free()
	completed = true

func test_the_bar_counts_what_was_changed():
	check(SettingsModel.advanced_changed({}, "gameplay") == 0, "nothing changed in a new save")
	check(SettingsModel.advanced_changed({"map_fog": true, "effects": "full", "battle_speed": "3x"}, "gameplay") == 0,
		"default values and everyday settings do not count")
	check(SettingsModel.advanced_changed({"map_fog": false, "effects": "off", "undo_in_runs": true}, "gameplay") == 3, "three changed")
	check(SettingsModel.advanced_changed({"power_preset": "custom", "power_dials": {"a": "b"}, "power_offers": "wild"}, "power") == 2, "a custom mix counts once")
	var ui = make_ui(63)
	ui.profile["settings"] = {}
	_open(ui, "gameplay")
	check(_bar(ui).find_child("AdvancedChanged", true, false) == null, "no number when nothing changed")
	ui.menus.set_setting("map_fog", false)
	var tag = _bar(ui).find_child("AdvancedChanged", true, false)
	check(tag != null and tag.text == "1 changed", "1 changed")
	ui.menus.settings_screen.reset_tab()
	check(not ui.profile["settings"].has("map_fog"), "Restore defaults reaches the hidden ones too")
	ui.free()
	completed = true

func test_the_season_tile_opens_the_switch_it_names():
	var ui = make_ui(64)
	ui.profile["settings"] = {}
	ui.menus.world_map().open_season_settings()
	check(ui.menus.settings_screen.tab == "gameplay" and _rows(ui).has("rule_seasons"), "Rule seasons is on the page")
	ui.free()
	completed = true
