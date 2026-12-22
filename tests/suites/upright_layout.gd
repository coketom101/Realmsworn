extends "res://tests/suite.gd"
# The upright phone layout (2026-12-10, Thomas: play one-handed): Settings > Display "Screen" (Sideways / Upright /
# Turn with the phone) turns an Android phone, and a screen taller than wide with the phone layout on gets a canvas
# 600 wide and as tall as the screen's shape (UITheme.upright). Battles get the upright board (main._build_upright,
# main.UPRIGHT_TABLE), pages their own arrangement (menus.upright_pages()). The real fit of every screen is checked by
# tools/scroll_check.gd -- 1080 2400 touch phone ... and tools/battle_fit_check.gd -- 1080 2400 touch phone.
const SettingsModel = preload("res://src/ui/settings_model.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const SideNav = preload("res://src/ui/side_nav.gd")

func _phone(ui, on):
	ui.profile["settings"]["ui_layout"] = "phone" if on else "pc"
	ui.apply_settings()

func _reset(ui):
	UITheme.upright = false
	_phone(ui, false)
	ui.profile["settings"].erase("ui_layout")
	TouchInput.base_height = 800
	TouchInput.upright_ok = false

# The newest node of that name on the page that shows (outside the scene tree a redrawn page is only queued for
# freeing, so the old one is still there).
func _last(ui, name) -> Variant:
	var found = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not _on_old_page(ui, n))
	return found[-1] if not found.is_empty() else null

func _on_old_page(ui, n) -> bool:
	while n != null and n.get_parent() != ui.screen_root:
		n = n.get_parent()
	return n == null or n.is_queued_for_deletion()

func test_the_screen_setting():
	check(SettingsModel.value({}, "screen_turn") == "sideways", "phones stay sideways unless asked")
	var keys = SettingsModel.CHOICES["screen_turn"].map(func(c): return c[0])
	check(keys == ["sideways", "upright", "turn"], "Sideways, Upright, Turn with the phone: %s" % [keys])
	check(SettingsModel.TAB_KEYS["display"].has("screen_turn"), "it is on the Display tab")
	check(SettingsModel.screen_orientation({"screen_turn": "upright"}, true) == "upright", "the phone layout turns upright when asked")
	check(SettingsModel.screen_orientation({"screen_turn": "upright"}, false) == "sideways", "the PC layout never turns the phone")
	completed = true

func test_the_upright_canvas_is_600_wide():
	var was = TouchInput.upright_ok
	TouchInput.upright_ok = true
	var tall = SettingsModel.PHONE_HEIGHT
	check(TouchInput.layout_size(Vector2i(1080, 2400), tall) == Vector2i(600, 1333), "a 20:9 phone held upright: %s" % [TouchInput.layout_size(Vector2i(1080, 2400), tall)])
	check(TouchInput.layout_size(Vector2i(1080, 1920), tall) == Vector2i(600, 1067), "a 16:9 phone held upright")
	check(TouchInput.layout_size(Vector2i(2400, 1080), tall) == Vector2i(1333, 600), "the same phone sideways is unchanged")
	check(not TouchInput.upright_canvas(Vector2i(1080, 2400), 800), "the PC canvas (studio, packs) keeps its old fit")
	TouchInput.upright_ok = false
	check(not TouchInput.upright_canvas(Vector2i(1080, 2400), tall) or TouchInput.force_phone == true, "without the phone layout a tall window is not upright")
	TouchInput.upright_ok = was
	completed = true

func test_the_upright_battle_board():
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	ui.start_game("base:enc_hours", 7)
	UITheme.upright = true
	ui.ai_enabled = true
	ui._on_confirm_mulligan()
	ui._refresh()
	# with no fight on, the lanes fold: the hand cards grow and the back rows take part of the height (UI pass 11)
	var t = ui.UPRIGHT_TABLE
	var hand_gain = ui.PHONE_HAND_CARD.y * (ui.UPRIGHT_FOLD_HAND - 1.0)
	check(ui.lanes_folded and ui.BACK_H > t["back"] and ui.LANE_H < t["lane"] and ui.LANE_H >= ui.PHONE_FOLDED_LANE, "the upright table's bands fold: %d / %d" % [ui.BACK_H, ui.LANE_H])
	check(abs(2.0 * (ui.BACK_H + ui.LANE_H) + hand_gain - 2.0 * (t["back"] + t["lane"])) <= 2.0, "and the page keeps its height")
	check(ui._board_part().phone_hand_card() == (ui.PHONE_HAND_CARD * ui.UPRIGHT_FOLD_HAND).round(), "the hand cards grow")
	for n in ["UprightFoe", "UprightTable", "UprightMine"]:
		check(_last(ui, n) != null, "the upright board has " + n)
	var mine = _last(ui, "UprightMine")
	check(mine != null and is_instance_valid(ui.pass_ring_widget) and mine.is_ancestor_of(ui.pass_ring_widget), "the PASS dial sits under your hand, by your thumb")
	check(ui._side_lift() == 0, "no edge lift: the table has the whole width")
	check(ui._hand_lift() == ui.UPRIGHT_HAND_LIFT, "a lifted hand card stays inside the hand strip")
	UITheme.upright = false
	ui._refresh()
	check(_last(ui, "UprightMine") == null and ui.BACK_H == ui.PHONE_TABLE["back"], "sideways again: the phone board as before")
	_reset(ui)
	ui.free()
	completed = true

func test_upright_pages():
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	UITheme.upright = true
	ui.menus.show_menu()
	check(_last(ui, "HomeColumn") != null and ui.shell.built_for.begins_with("bar"), "the home page: one column over the tab bar")
	ui.menus.show_quests()
	var nav = _last(ui, "SideNavScroll")
	check(nav != null and nav.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "a hub's sections are a strip across the top")
	if nav != null:
		var rows = nav.find_children("Section_*", "Button", true, false)
		check(not rows.is_empty() and rows.all(func(b): return b.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING), "strip buttons never trim their words")
	var champ = ui.db.champions.keys()[0]
	ui.menus.show_champions(champ)
	check(_last(ui, "ChampionNav") != null and _last(ui, "ChampionCard") != null, "the champion page: card on top, sections in a strip")
	check(_last(ui, "ChampionSection_stars") != null or _last(ui, "ChampionSection_gameplan") != null, "with the same section names")
	UITheme.upright = false
	ui.menus.show_quests()
	nav = _last(ui, "SideNavScroll")
	check(nav != null and nav.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "sideways: the section list down the left again")
	_reset(ui)
	ui.free()
	completed = true
