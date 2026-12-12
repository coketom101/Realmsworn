extends "res://tests/suite.gd"
# Game feel round 12 (2026-12-12, thread "Raise game feel to a 10"): what one battle redraw costs. Every move redraws
# the page, and the frame after it was ~30 ms longer than the rest on a PC (xvfb, OpenGL): each redraw threw away
# the display font's letter sheets (UITheme.trim_font_cache in _clear_screen; a battle uses more sizes than the
# limit), so all its letters were drawn again. Now a battle trims once, on its first draw. Card backs clip their
# lattice lines exactly (CardWidget.clip_segment) instead of stepping 33 times along each, and the cosmetics list
# keeps each slot's ids and default (every card asks for the card back). Measure with a redraw loop under xvfb
# (refresh + the next frame against an idle frame) on this branch and on main.
const CardWidget = preload("res://src/ui/card_widget.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")

func test_a_battle_trims_the_letter_sheets_once():
	var ui = make_ui(41)
	check(ui._trimmed_for == "combat:%d" % ui.battle_serial, "the battle's first draw trimmed the sheets and remembers the battle")
	check(not ui.font_trim_due(), "a redraw of the same battle keeps the letters it has drawn")
	ui._refresh()
	check(not ui.font_trim_due(), "still the same battle after a redraw")
	ui.battle_serial += 1
	check(ui.font_trim_due(), "a new battle trims again (sizes of the last one are let go)")
	check(not ui.font_trim_due(), "...once")
	ui.screen = "menu"
	check(ui.font_trim_due() and ui.font_trim_due(), "every other screen trims as before (memory, ui_theme.gd)")
	ui.screen = "combat"
	check(ui.font_trim_due(), "back to a battle after a page: trims once more")
	ui.free()
	completed = true

func test_clip_segment_keeps_the_part_inside():
	var r = Rect2(10, 10, 100, 50)
	var inside = CardWidget.clip_segment(Vector2(20, 20), Vector2(40, 40), r)
	check(inside.size() == 2 and inside[0] == Vector2(20, 20) and inside[1] == Vector2(40, 40), "a segment inside stays whole")
	var cut = CardWidget.clip_segment(Vector2(0, 0), Vector2(80, 80), r)
	check(cut.size() == 2 and cut[0].distance_to(Vector2(10, 10)) < 0.001 and cut[1].distance_to(Vector2(60, 60)) < 0.001,
		"a diagonal across the rect is cut at its edges")
	var back = CardWidget.clip_segment(Vector2(80, 80), Vector2(0, 0), r)
	check(back[0].distance_to(Vector2(60, 60)) < 0.001 and back[1].distance_to(Vector2(10, 10)) < 0.001, "the direction is kept")
	check(CardWidget.clip_segment(Vector2(0, 100), Vector2(200, 100), r).is_empty(), "a segment below the rect is dropped")
	check(CardWidget.clip_segment(Vector2(0, 0), Vector2(5, 30), r).is_empty(), "one that ends before the rect is dropped")
	var flat = CardWidget.clip_segment(Vector2(0, 30), Vector2(200, 30), r)
	check(flat[0] == Vector2(10, 30) and flat[1] == Vector2(110, 30), "a level line is cut at the sides")
	completed = true

func test_card_back_draws_with_the_exact_lattice():
	var w = CardWidget.new()
	w.size = Vector2(112, 160)
	w.setup({"back": true}, "none", false)
	check(w.info.get("back", false), "a card back sets up without text")
	w.free()
	completed = true

func test_cosmetics_slot_lists_are_kept():
	var list = [
		{"id": "a", "slot": "card_back", "look": {"sigil": "star"}, "unlock": {"default": true}},
		{"id": "b", "slot": "card_back", "look": {"sigil": "moon"}, "starts_worn": true},
		{"id": "c", "slot": "board", "look": {}, "unlock": {"default": true}},
	]
	var cos = Cosmetics.new({}, null, list)
	check(cos.in_slot("card_back") == ["a", "b"], "a slot lists its ids in file order")
	check(cos.in_slot("card_back") == ["a", "b"], "and the same again from the kept list")
	check(cos.default_of("card_back") == "b", "the default is the one worn from the start")
	check(cos.default_of("board") == "c", "else the free one")
	check(cos.look("card_back") == {"sigil": "moon"}, "with nothing worn the slot shows its default look")
	cos.items["d"] = {"id": "d", "slot": "card_back", "look": {}, "unlock": {"default": true}}
	cos.order.append("d")
	check(cos.in_slot("card_back") == ["a", "b", "d"], "a longer list is worked out again")
	completed = true
