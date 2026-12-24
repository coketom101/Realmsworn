extends "res://tests/suite.gd"
# The 3.0 features at phone size (2026-12-24): Ultimates, tips on a tap, the stronghold's list and the map's light.
# Tap timing's own part is in perfect_timing.gd.
const BattleScreen = preload("res://src/ui/battle_screen.gd")
const DeckStack = preload("res://src/ui/deck_stack.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const MapLand = preload("res://src/ui/map_land.gd")
const MapPan = preload("res://src/ui/map_pan.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func phone(ui, on: bool):
	TouchInput.force = true if on else null
	ui.profile["settings"]["ui_layout"] = "phone" if on else "pc"
	ui.apply_settings()
	if not on:
		ui.profile["settings"].erase("ui_layout")
		TouchInput.base_height = 800

func test_the_first_tap_on_an_ultimate_tells_what_it_does():
	var ui = make_ui(5)
	phone(ui, true)
	ui.screenshot_setup("heroics_ready")
	var moves = ui.game.history.size()
	var meter = ui.screen_root.find_child("Ultimate%d" % ui.ME, true, false)
	check(meter != null, "your Ultimate is on the page")
	if meter != null:
		meter.pressed.emit()
		check(ui.game.history.size() == moves, "the first tap spends nothing")
		var whole: Node = ui
		var card = whole.find_child("UltimateCard", true, false)
		check(card != null, "it opens the card")
		var go = card.find_child("UltimateGo", true, false) if card != null else null
		check(go != null, "with a button to unleash it")
		if go != null:
			go.pressed.emit()
			check(ui.game.history.size() > moves and ui.game.history[moves]["type"] == "ultimate", "which does")
	phone(ui, false)
	completed = true

func test_a_decks_row_is_counted_at_its_real_height():
	var col = VBoxContainer.new()
	for fs in [28, 11]:
		var l = Label.new()
		l.text = "deck"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", fs)
		col.add_child(l)
	var h = BattleScreen.pile_height(col)
	check(h < 90.0, "two lines beside the pile: %s" % h)
	var pile = DeckStack.new().setup(20, Vector2(48, BattleScreen.PILE_H))
	check(h >= pile.custom_minimum_size.y, "never less than the pile itself asks for: %s of %s" % [h, pile.custom_minimum_size.y])
	pile.free()
	col.free()
	completed = true

func test_a_tap_reads_what_is_only_there_to_be_read():
	var t = TouchInput.new()
	var box = Control.new()
	var inner = Control.new()
	box.add_child(inner)
	box.tooltip_text = "Stone builds your keep."
	check(not t.tap_tip(inner, Vector2.ZERO), "a plain tooltip still waits for a long press")
	box.set_meta("tap_tip", true)
	check(t.tap_tip(inner, Vector2.ZERO), "a chip that says it is for reading answers a tap")
	check(not t.tap_tip(null, Vector2.ZERO), "nothing there, nothing said")
	t.free()
	box.free()
	completed = true

func test_the_keep_on_a_phone_shows_what_to_build_next():
	var ui = make_ui(5)
	ui.profile["stronghold"] = {"stone": 9999, "seen": true}
	var id = Stronghold.rooms()[0]
	for i in range(3):
		Stronghold.build(ui.profile, id)
	phone(ui, true)
	var keep = load("res://src/ui/stronghold_screen.gd").new(ui, ui.menus)
	keep.show(id)
	var page = ui.screen_root.get_child(ui.screen_root.get_child_count() - 1)
	check(page.find_child("LevelStory", true, false) == null, "what stands takes one line, its story a tap away")
	var row = page.find_child("Level_1", true, false)
	check(row != null and row.has_meta("tap_tip") and row.tooltip_text != "", "and the tap has it")
	keep.build()
	page = ui.screen_root.get_child(ui.screen_root.get_child_count() - 1)
	check(Stronghold.level(ui.profile, id) == 4 and page.find_child("LevelStory", true, false) != null, "a level tells its story when it is built")
	phone(ui, false)
	completed = true

func test_dark_grounds_are_lit_and_the_map_goes_on_behind_its_notes():
	var img = Image.create(64, 64, true, Image.FORMAT_RGB8)
	img.fill(Color(0.02, 0.02, 0.02))
	check(MapLand.lift_of(img) == MapLand.LIFT_MAX, "nearly black: as far as it goes")
	img.fill(Color(0.18, 0.18, 0.18))
	var some = MapLand.lift_of(img)
	check(some > 1.0 and some < MapLand.LIFT_MAX, "dark: up to the light it should have: %s" % some)
	img.fill(Color(0.6, 0.6, 0.6))
	check(MapLand.lift_of(img) == 1.0, "a light one stays as painted")
	var pan = MapPan.new()
	check(pan.show_over == 0.0, "the plain map keeps its window")
	pan.free()
	completed = true

# The page can be redrawn while an effect waits for it (test bots, 2026-12-24).
func test_an_effect_whose_page_is_gone_does_nothing():
	var c = Control.new()
	c.free()
	MenuFx.pop(c)
	MenuFx.pop(null)
	check(true, "a freed control is left alone")
	completed = true
