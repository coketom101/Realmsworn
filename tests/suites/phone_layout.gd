extends "res://tests/suite.gd"
# The phone layout (Thomas, 2026-12-07: "one for PC and other for android"): Settings > Display "Layout" picks it
# (Automatic = phones), pages are laid out on a 600 px canvas with bigger letters and buttons, the home screen has
# its own phone version, and battles use the phone board (main.PHONE_TABLE on the same 600 canvas). tools/phone_audit.gd measures it in dp/sp; the real layout
# of every screen is checked by tools/scroll_check.gd -- 2400 1080 touch phone heavy.
const SettingsModel = preload("res://src/ui/settings_model.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func _phone(ui, on):
	ui.profile["settings"]["ui_layout"] = "phone" if on else "pc"
	ui.apply_settings()

# The newest node of that name: outside the scene tree a redrawn page is only queued for freeing, so the old one is
# still there.
func _last(ui, name) -> Variant:
	var found = ui.screen_root.find_children(name, "", true, false)
	return found[-1] if not found.is_empty() else null

func _page(ui) -> Variant:
	var kids = ui.screen_root.get_children().filter(func(c): return not c.is_queued_for_deletion())
	return kids[-1] if not kids.is_empty() else null

func _reset(ui):
	_phone(ui, false)
	ui.profile["settings"].erase("ui_layout")
	TouchInput.base_height = 800

func test_the_layout_setting():
	check(SettingsModel.value({}, "ui_layout") == "auto", "Automatic by default")
	check(SettingsModel.phone_on({}, true) and not SettingsModel.phone_on({}, false), "Automatic: the phone layout on phones only")
	check(SettingsModel.phone_on({"ui_layout": "phone"}, false), "Phone forces it on a PC")
	check(not SettingsModel.phone_on({"ui_layout": "pc"}, true), "PC forces the PC layout on a phone")
	check(SettingsModel.TAB_KEYS["display"].has("ui_layout"), "it is on the Display tab")
	check(UITheme.PHONE_TEXT == SettingsModel.PHONE_TEXT, "one phone letter size")
	completed = true

func test_the_phone_canvas_is_smaller_so_everything_shows_bigger():
	check(TouchInput.layout_size(Vector2i(2400, 1080)) == Vector2i(1778, 800), "the PC layout on a 20:9 phone")
	check(TouchInput.layout_size(Vector2i(2400, 1080), SettingsModel.PHONE_HEIGHT) == Vector2i(1333, 600), "the phone canvas on the same phone")
	check(TouchInput.layout_size(Vector2i(1600, 1200), SettingsModel.PHONE_HEIGHT) == Vector2i(1280, 960), "a 4:3 tablet keeps the page width (1280)")
	check(TouchInput.layout_size(Vector2i(1920, 1080), SettingsModel.PHONE_HEIGHT) == Vector2i(1280, 720), "a 16:9 phone keeps the page width (1280), a taller canvas")
	completed = true

func test_phone_letters_are_bigger_and_small_print_is_lifted():
	var was = UITheme.phone_pages
	UITheme.phone_pages = false
	var pc = [UITheme.fs(12), UITheme.fs(25)]
	UITheme.phone_pages = true
	var phone = [UITheme.fs(12), UITheme.fs(25)]
	UITheme.phone_pages = was
	check(pc == [12, 25], "the PC sizes are unchanged")
	check(phone[1] == 28, "letters are 12% bigger on phones")
	check(phone[0] == 15, "small print is lifted to the phone floor")
	completed = true

func test_the_phone_home_screen():
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	check(UITheme.phone and UITheme.phone_pages, "the phone layout is on")
	check(TouchInput.min_button_h == SettingsModel.PHONE_BUTTON_H, "buttons are finger sized")
	ui.menus.show_menu()
	# one home for PC and phone since 2026-12-08 (PoC layout): a rail of icon buttons, pills along the top
	var rail = _last(ui, "HomeRail")
	check(rail != null, "the phone home has its rail")
	if rail != null:
		for n in ["Menu_home", "Menu_play", "HomeTileChampions", "HomeTileQuests", "Menu_collection", "Menu_battles", "Menu_create", "Menu_settings", "Menu_exit"]:
			check(rail.find_child(n, true, false) is Button, "the rail holds " + n)
	var pills = _last(ui, "HomePills")
	check(pills != null and pills.find_child("Menu_tutorial", true, false) != null, "Tutorial is a pill on Home")
	ui.menus.toggle_menu_group("collection")
	pills = _last(ui, "HomePills")
	var names2 = pills.get_children().map(func(b): return str(b.name)) if pills != null else []
	check(names2.has("Menu_cards") and names2.has("Menu_codex") and names2.has("Menu_cache"), "a group opens in the pills")
	ui.menus.toggle_menu_group("collection")
	_reset(ui)
	ui.menus.show_menu()
	check(_page(ui) != null and _page(ui).find_child("HomeRail", true, false) != null, "the PC home has the same rail")
	check(UITheme.fs(25) == 25 and TouchInput.min_button_h == TouchInput.MIN_BUTTON_H, "and the PC sizes are back")
	ui.free()
	completed = true

func test_battles_get_the_phone_board():
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	check(UITheme.phone_pages, "pages use the phone sizes")
	ui.start_game("base:enc_hours", 7)
	check(ui.screen == "combat", "a battle")
	check(UITheme.phone_battle and not UITheme.phone_pages, "the phone board, not a page")
	check(TouchInput.base_height == SettingsModel.PHONE_HEIGHT, "on the 600 phone canvas")
	check(ui.BACK_H == ui.PHONE_TABLE["back"] and ui.LANE_H == ui.PHONE_TABLE["lane"] and ui.BOARD_CARD == ui.PHONE_TABLE["board_card"], "with the phone board's slimmer bands")
	check(ui.CENTRE_Y == ui.ENEMY_HAND_H + ui.BACK_H + ui.BAND_GAP + ui.LANE_H + 1, "the centre line still sits between the lanes")
	check(UITheme.fs(25) == 25 and UITheme.fs(10) > 10, "battle letters at their own sizes (small print lifted)")
	ui.menus.show_menu()
	check(UITheme.phone_pages and not UITheme.phone_battle and TouchInput.base_height == SettingsModel.PHONE_HEIGHT, "back on a page: the phone sizes again")
	_phone(ui, false)
	ui.start_game("base:enc_hours", 7)
	check(not UITheme.phone_battle and TouchInput.base_height == 800 and ui.BACK_H == ui.PC_TABLE["back"] and ui.BOARD_CARD == ui.PC_TABLE["board_card"], "the PC layout keeps the PC table")
	_reset(ui)
	ui.free()
	completed = true

# The phone board's hand, opening hand, top icons and auto pass. tools/battle_fit_check.gd -- 2400 1080 touch phone
# [edge=<space>] checks it fits the screen; tools/drag_check.gd / touch_check.gd ... phone drive it with real input.
func test_phone_board_hand_icons_and_auto_pass():
	var BattleMenu = load("res://src/ui/battle_menu.gd")
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	ui.start_game("base:enc_hours", 7)
	var sizes = ui.hand_widgets.filter(func(w): return is_instance_valid(w)).map(func(w): return w.custom_minimum_size)
	check(not sizes.is_empty() and sizes.all(func(v): return v == ui.PHONE_MULLIGAN_CARD), "opening hand cards at the phone size: %s" % [sizes])
	var icons = ui.screen_root.find_children("*", "Button", true, false).filter(func(b): return b.get_script() != null and b.custom_minimum_size == BattleMenu.PHONE_ICON)
	check(not icons.is_empty(), "the top icons are the phone board's")
	ui.ai_enabled = true
	ui._on_confirm_mulligan()
	ui._refresh()
	var bar = _last(ui, "BattleBar")
	check(bar != null and bar.find_children("AutoPass", "", true, false).size() == 1, "AUTO PASS sits in the top bar")
	sizes = ui.hand_widgets.filter(func(w): return is_instance_valid(w)).map(func(w): return w.custom_minimum_size)
	check(not sizes.is_empty() and sizes.all(func(v): return v == ui.PHONE_HAND_CARD), "hand cards at the phone size")
	# With no fight on, the lanes fold and the hand strip takes their height (whole cards show at rest).
	var strip = ui.PHONE_HAND_STRIP + (2.0 * (ui.PHONE_TABLE["lane"] - ui.PHONE_FOLDED_LANE) if ui.lanes_folded else 0.0)
	check(ui.lanes_folded and ui.LANE_H == ui.PHONE_FOLDED_LANE, "the lanes fold while no fight is on")
	check(ui._hand_lift() >= ui.PHONE_HAND_CARD.y - strip, "a lifted hand card rises far enough to show whole")
	_phone(ui, false)
	ui.start_game("base:enc_hours", 7)
	ui._on_confirm_mulligan()
	ui._refresh()
	bar = _last(ui, "BattleBar")
	check(bar != null and bar.find_children("AutoPass", "", true, false).is_empty(), "the PC table keeps AUTO PASS in the right column")
	sizes = ui.hand_widgets.filter(func(w): return is_instance_valid(w)).map(func(w): return w.custom_minimum_size)
	check(not sizes.has(ui.PHONE_HAND_CARD), "and its own card sizes")
	_reset(ui)
	ui.free()
	completed = true

func test_phone_rewards_leave_room_for_their_bigger_buttons():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 41)
	var pc = ui.adventure_ui.reward_room()
	_phone(ui, true)
	var phone = ui.adventure_ui.reward_room()
	# (a sideways phone page has no run panel or map hint, so its own sum is used: UI pass 2026-12-11)
	check(pc.y > 0 and phone.y <= 800.0 - 236.0, "a phone reward page keeps room for its title, prompt and bigger footer buttons: %s" % phone)
	ui.run.state["status"] = "map"
	ui.show_run()
	var tog = _last(ui, "RunPanelToggle")
	check(tog != null and tog.text == "DECK", "the deck button is short on phones")
	_reset(ui)
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	ui.free()
	completed = true

# The full phone check (tools/scroll_check.gd ... phone) found these pages taller than a 600 px page; each has its
# own phone arrangement.
func test_phone_pages_that_needed_their_own_arrangement():
	var ui = runner.make_adventure_ui()
	_phone(ui, true)
	ui.menus.battles_tab = "local"
	ui.menus.show_battles()
	var start = _last(ui, "StartLocal")
	check(start != null and _last(ui, "LocalToggles") != null, "Play local: Start and the toggles share the top panel")
	check(start != null and start.get_parent().get_parent().get_parent() is PanelContainer, "Start sits in the top row, no bottom bar")
	ui.menus.battles_tab = "sim"
	ui.menus.show_battles()
	check(_last(ui, "SimScroll") != null, "Simulation scrolls as one page")
	ui.menus.battles_tab = "tournament"
	ui.menus.show_battles()
	check(_last(ui, "TournamentScroll") != null, "the tournament set-up scrolls")
	ui.menus.battles_tab = "local"
	ui.menus.show_tutorials()
	check(_last(ui, "LessonScroll") != null, "the lessons scroll")
	ui.menus.show_codex()
	check(_last(ui, "CodexDrawer") == null, "Codex: the filters fold away")
	check(_last(ui, "CodexToggle") != null, "behind a Filters button")
	_reset(ui)
	# The tutorial page scrolls on PC too since the redo (lessons plus page tours), so check the Codex instead.
	ui.menus.show_codex()
	check(_page(ui).find_child("CodexSearch", true, false) != null, "the PC Codex has its search box")
	ui.free()
	completed = true

# Support champions on a phone: the champion card big, its support cards as rows that open the card with its items.
func test_phone_support_champion_panels():
	var ui = runner.make_adventure_ui()
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 91)
	var run = ui.run
	var a = ui.adventure_ui
	run.enter("boon0")
	if run.state["status"] == "reward":
		run.choose_reward(-1)
	run.enter("a1")
	run.finish_combat(0, 18)
	run.choose_reward(-1)
	_phone(ui, true)
	a._on_node("ally0")
	var offer = run.state["offer"]
	check(a.last_support_panels.size() == offer["options"].size(), "one panel per champion")
	var lists = ui.screen_root.find_children("SupportCards", "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	check(lists.size() == offer["options"].size(), "each panel lists its support cards")
	if not lists.is_empty() and not a.last_support_panels.is_empty():
		var rows = lists[0].find_children("SupportCard_*", "Button", true, false)
		check(rows.size() == a.last_support_panels[0]["cards"].size(), "a row per support card")
		check(rows.all(func(r): return r.has_meta("zoom_card")), "each row opens its card")
	_reset(ui)
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
