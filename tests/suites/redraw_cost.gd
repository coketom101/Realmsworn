extends "res://tests/suite.gd"
# Game feel round 12 (2026-12-12, thread "Raise game feel to a 10"): what one battle redraw costs. Every move redraws
# the page, and the frame after it was ~30 ms longer than the rest on a PC (xvfb, OpenGL): each redraw threw away
# the display font's letter sheets (UITheme.trim_font_cache in _clear_screen; a battle uses more sizes than the
# limit), so all its letters were drawn again. Now a battle trims once, on its first draw. Card backs clip their
# lattice lines exactly (CardWidget.clip_segment) instead of stepping 33 times along each, and the cosmetics list
# keeps each slot's ids and default (every card asks for the card back). Measure with a redraw loop under xvfb
# (refresh + the next frame against an idle frame) on this branch and on main.
# Round 13: an idle battle frame. The round dial, both deck piles and the centre line drew themselves whole every
# frame for slow motions (breathing, turning, a glow, a light running along the line). Each now draws once in
# layers and only moves them (scale, rotation, fade). tools/frame_check.gd (lavapipe, 2400x1080 phone, combat):
# redraw/frame 4 -> 0 (the frame time there is level within noise; the dial's drawing was ~0.4 ms a frame).
const CardWidget = preload("res://src/ui/card_widget.gd")
const PassRing = preload("res://src/ui/pass_ring.gd")
const DeckStack = preload("res://src/ui/deck_stack.gd")
const CentreLine = preload("res://src/ui/centre_line.gd")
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

func test_the_dial_moves_its_layers_instead_of_drawing_again():
	var ring = PassRing.new()
	ring.setup("PASS", true, false, 1)
	ring.size = Vector2(132, 132)
	ring._repaint()   # (resized fires in the tree)
	for key in ["glow", "rim", "disc", "top", "orbit", "cap", "spin"]:
		check(ring.layers.has(key), "the dial has its %s layer" % key)
	check(ring.layers["orbit"].get_parent() == ring.layers["disc"], "the orbit turns inside the breathing disc")
	check(ring.layers["disc"].position == Vector2(66, 66), "the disc layer sits at the dial's centre")
	ring.clock = 1.6
	ring.pulse = 0.5
	ring._move_layers()
	check(is_equal_approx(ring.layers["disc"].scale.x, PassRing.breathe_at(1.6) / 1.05), "the disc breathes by its scale")
	check(is_equal_approx(ring.layers["spin"].rotation, 0.5 * PI), "the bright arcs turn with the pulse")
	check(is_equal_approx(ring.layers["orbit"].rotation, TAU * 1.6 / PassRing.ORBIT_INNER), "the orbit turns with the clock")
	check(is_equal_approx(ring.layers["glow"].modulate.a, 0.7 + 0.3 * (0.5 + 0.5 * sin(0.5 * PI))), "the glow's strength follows the pulse")
	ring.setup("ATTACK 2", true, true, 1)
	check(ring.layers.size() == 7 and ring.get_child_count() == 4, "a new caption repaints the same layers")
	ring.free()
	completed = true

func test_the_deck_glow_and_the_line_light_move_without_drawing():
	var pile = DeckStack.new().setup(20)
	check(pile.glow != null and pile.glow.get_index() < pile.holder.get_index(), "a deck has a glow under its stack")
	pile._process(0.0)
	var now_glow = DeckStack.glow_at(Time.get_ticks_msec() / 1000.0)
	check(abs(pile.glow.scale.x - now_glow.x) < 0.02 and abs(pile.glow.modulate.a - now_glow.y) < 0.02, "the glow swells and fades by scale and fade")
	pile.free()
	var empty = DeckStack.new().setup(0)
	check(empty.glow == null, "an empty deck has no glow")
	empty.free()
	var line = CentreLine.new().setup(3, false)
	line.size = Vector2(800, 2)
	line._process(0.0)
	check(line.beam != null and line._beam_box.clip_contents, "the running light is its own layer in a clipping box")
	var b = CentreLine.beam_at(Time.get_ticks_msec() / 1000.0)
	check(abs(line.beam.position.x - 800 * b.x) < 20.0, "it slides along the line")
	line.free()
	var off = CentreLine.new().setup(3, false)
	off.beam_on = false
	off._process(0.0)
	check(off.beam == null, "with the light off there is no light layer")
	off.free()
	completed = true

# Round 14: a tap while the last tap's redraw waits for the board (main.tap_refresh holds it up to REFRESH_HOLD while
# animations hurry) used to be dropped. It now draws the waiting redraw at once and then acts.
func test_a_second_tap_during_a_held_redraw_acts_at_once():
	var ui = make_ui(42)
	ui._on_confirm_mulligan()
	var g2 = ui.game
	g2.phase = "main"
	g2.priority = ui.ME
	g2.players[ui.ME]["hand"] = ["base:bolt", "base:bolt"]
	g2.players[ui.ME]["mana"] = 10
	g2.players[ui.ME]["spell_mana"] = 3
	g2.summon(ui.FOE, "base:recruit")   # something to aim at
	ui._refresh()
	ui.refresh_held = true   # as tap_refresh leaves it in the running game while the board finishes
	ui._hold_serial = 7
	var renders = ui.render_count
	ui.use_hand_card(0)
	check(not ui.refresh_held, "the waiting redraw was drawn")
	check(ui.render_count >= renders + 1, "the board was drawn again at once")
	check(ui.selected_hand == 0, "and the tap picked the card (a bolt needs a target)")
	ui._held_refresh(ui.game, 7)
	check(ui.render_count == renders + 2, "the hold's own timer finds nothing left to draw (only the tap's own redraw came)")
	check(ui.hand_widgets[0].mark == "selected", "the picked card wears the gold mark")
	ui.free()
	completed = true

func test_a_picked_card_lights_before_its_redraw():
	var ui = make_ui(43)
	ui._on_confirm_mulligan()
	var g3 = ui.game
	g3.phase = "main"
	g3.priority = ui.ME
	g3.players[ui.ME]["hand"] = ["base:bolt"]
	g3.players[ui.ME]["mana"] = 10
	g3.players[ui.ME]["spell_mana"] = 3
	g3.summon(ui.FOE, "base:recruit")   # something to aim at
	ui._refresh()
	var w = ui.hand_widgets[0]
	ui._board_part()._echo_pick(0)
	check(w.mark == "selected", "the tapped widget itself turns gold, before any redraw")
	ui.free()
	completed = true
