extends "res://tests/suite.gd"
# A page that slides in or shakes keeps its size (0.39: the slide-in set `position` on the full-screen page, which
# wrote the page's size at that moment into its offsets; after one tall screen every later page stayed that tall
# and EMBARK sat below the screen. The battle shake did the same until 0.40). Both now go through
# BattleFx.shift_page, which only moves the offsets and puts them back. The walk through many screens is checked
# by tools/monkey.gd (MONKEY LAYOUT).
const BattleFx = preload("res://src/ui/battle_fx.gd")
const MainUI = preload("res://src/ui/main.gd")

func _offsets(c):
	return [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom]

func test_slide_and_shake_put_the_page_back():
	var parent = Control.new()
	parent.size = Vector2(1778, 800)
	var page = MarginContainer.new()
	parent.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tall = Control.new()
	tall.custom_minimum_size = Vector2(100, 846)   # a screen that asks for more than the window has
	page.add_child(tall)
	BattleFx.shift_page(page, "slide", Vector2(44, 0))
	check(_offsets(page) == [44.0, 0.0, 44.0, 0.0], "the slide moves the page sideways only")
	BattleFx.shift_page(page, "quake", Vector2(3, -5))
	check(_offsets(page) == [47.0, -5.0, 47.0, -5.0], "a shake during the slide adds to it")
	BattleFx.shift_page(page, "slide", Vector2(10, 0))
	check(_offsets(page) == [13.0, -5.0, 13.0, -5.0], "the slide goes on from its own place")
	BattleFx.shift_page(page, "quake", Vector2.ZERO)
	check(_offsets(page) == [10.0, 0.0, 10.0, 0.0], "the shake ends without taking the slide with it")
	BattleFx.shift_page(page, "slide", Vector2.ZERO)
	check(_offsets(page) == [0.0, 0.0, 0.0, 0.0], "the page ends where its layout put it")
	check(not page.has_meta("page_shifts"), "nothing is left behind on the page")
	# the tall screen goes, a short one comes: the page is the window's size again
	tall.custom_minimum_size = Vector2(100, 300)
	BattleFx.shift_page(page, "quake", Vector2(0, 6))
	BattleFx.shift_page(page, "quake", Vector2.ZERO)
	check(_offsets(page) == [0.0, 0.0, 0.0, 0.0], "a shake after a tall screen leaves no height in the offsets")
	BattleFx.shift_page(null, "quake", Vector2(1, 1))   # a freed page is ignored
	parent.free()
	completed = true

func test_nothing_sets_position_on_the_page():
	# the two places that move the whole page must not write `position`
	var fx = FileAccess.get_file_as_string("res://src/ui/battle_fx.gd")
	var quake = fx.substr(fx.find("static func _quake("), fx.find("static func shift_page(") - fx.find("static func _quake("))
	check(quake.contains("shift_page(target, \"quake\"") and not quake.contains("\"position\"") and not quake.contains(".position ="), "the shake moves offsets")
	var main_src = FileAccess.get_file_as_string("res://src/ui/main.gd")
	var fade = main_src.substr(main_src.find("func _fade_in():"), 1600)
	check(fade.contains("shift_page(root, \"slide\"") and not fade.contains("root.position") and not fade.contains("\"position"), "the slide-in moves offsets")
	completed = true

# The battle prompt keeps to four lines' height: a longer one gets smaller letters, so the right column never
# makes the battle page taller than a phone screen (tools/battle_fit_check.gd measures the real page).
func test_long_battle_prompts_shrink_to_fit():
	var ui = make_ui(7)
	var short = ui._add_label(VBoxContainer.new(), "Your turn: play a green card, or pass.", 13)
	var before = short.get_theme_font_size("font_size")
	check(MainUI.fit_prompt(short, MainUI.RIGHT_W) == before, "a short prompt keeps its size")
	var long = ui._add_label(VBoxContainer.new(), MainUI.CHALLENGE_HINT + " " + MainUI.CHALLENGE_HINT, 13)
	var size = MainUI.fit_prompt(long, MainUI.RIGHT_W)
	check(size < before and size >= 9, "a long prompt gets smaller letters (%d)" % size)
	var font = long.get_theme_font("font")
	var lines = round(font.get_multiline_string_size(long.text, HORIZONTAL_ALIGNMENT_LEFT, MainUI.RIGHT_W, size).y / font.get_height(size))
	check(size == 9 or lines * font.get_height(size) + (lines - 1) * long.get_theme_constant("line_spacing") <= MainUI.PROMPT_H, "and then fits the room for it")
	short.get_parent().free()
	long.get_parent().free()
	completed = true
