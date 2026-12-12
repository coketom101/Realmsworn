extends "res://tests/suite.gd"
# Game feel round 15 (2026-12-12): drags that start while a redraw is held (main.tap_refresh) and the release that
# ends a drop. The real pointer path is checked by tools/hold_drag_check.gd and tools/drag_check.gd (touch).

func _battle(seed):
	var ui = make_ui(seed)
	ui._on_confirm_mulligan()
	var gm = ui.game
	gm.phase = "main"
	gm.priority = ui.ME
	gm.players[ui.ME]["attack_token"] = true
	gm.players[ui.ME]["board"].clear()
	gm.summon(ui.ME, "base:recruit")
	gm.summon(ui.ME, "base:recruit")
	gm.summon(ui.FOE, "base:recruit")
	gm.events.clear()
	ui._refresh()
	return ui

func _mouse(pressed, at):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	e.global_position = at
	return e

func _motion(at):
	var e = InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = at
	e.global_position = at
	return e

func test_a_drag_during_a_held_redraw_draws_the_board_at_once():
	var ui = _battle(51)
	var board = ui._board_part()
	var uid = ui.game.players[ui.ME]["board"][1]["uid"]
	var old = ui.unit_widgets[uid]
	ui.refresh_held = true   # as tap_refresh leaves it while the board finishes
	ui._hold_serial = 3
	var renders = ui.render_count
	board._on_unit_input(_mouse(true, Vector2(100, 100)), uid, ui.ME, old)
	check(ui.refresh_held and ui.render_count == renders, "a press alone waits: it may still be a tap")
	board._on_unit_input(_motion(Vector2(104, 100)), uid, ui.ME, old)
	check(ui.refresh_held, "a small wobble is not a drag yet")
	board._on_unit_input(_motion(Vector2(100, 70)), uid, ui.ME, old)
	check(not ui.refresh_held and ui.render_count == renders + 1, "moving far enough draws the held board at once")
	check(old.disabled and not old.visible, "the old widget lets go without a click")
	check(board._held_press.is_empty(), "the held press is handed on")
	ui.free()
	completed = true

func test_a_handed_press_is_fed_until_it_is_let_go():
	var ui = _battle(52)
	var board = ui._board_part()
	check(not board.feed_handed(_motion(Vector2(10, 10))), "nothing handed over: the pointer goes to the GUI")
	var uid = ui.game.players[ui.ME]["board"][0]["uid"]
	board._handed = {"kind": "unit", "key": uid, "w": ui.unit_widgets[uid]}
	check(board.feed_handed(_mouse(true, Vector2(10, 10))), "the press goes to the unit on the new board")
	check(ui.unit_drag.get("uid", -1) == uid, "and starts its drag")
	check(board.feed_handed(_mouse(false, Vector2(10, 10))), "the release goes there too")
	check(board._handed.is_empty() and ui.unit_drag.is_empty(), "and ends it")
	board._handed = {"kind": "unit", "key": uid, "w": ui.unit_widgets[uid]}
	ui._refresh()   # the board redrew again: that widget is going
	check(not board.feed_handed(_motion(Vector2(10, 10))) and board._handed.is_empty(), "a handed press on a widget that went is dropped")
	ui.free()
	completed = true

func test_the_release_that_ends_a_drop_is_not_also_a_tap():
	var ui = _battle(53)
	var board = ui._board_part()
	var uid = ui.game.players[ui.ME]["board"][0]["uid"]
	board._drop_frame = Engine.get_process_frames()   # as _note_drop leaves it in the running game
	ui.attack_group = {uid: -1}
	ui.selected_unit = -1
	board._on_unit(uid, ui.ME)
	check(ui.attack_group.has(uid) and ui.selected_unit == -1, "the dropped unit stays in the attack (touch toggled it out)")
	board._drop_frame = -1
	board._on_unit(uid, ui.ME)
	check(not ui.attack_group.has(uid) or ui.selected_unit == uid, "a real tap later still acts")
	ui.free()
	completed = true

func test_a_second_press_plays_the_waiting_move_at_once():
	var ui = _battle(54)
	var steps = ui.game.history.size()
	ui._move_serial = 9
	ui.held_move = {"action": {"type": "pass", "player": ui.ME}, "game": ui.game, "step": steps, "serial": 9}
	ui._do({"type": "pass", "player": ui.ME})
	check(ui.held_move.is_empty(), "the waiting move went")
	check(_mine(ui, steps) == 1, "only that one: the second press was aimed at the old board (%d)" % _mine(ui, steps))
	var after = ui.game.history.size()
	ui._play_held_move(9)
	check(ui.game.history.size() == after, "the wait's own timer then finds nothing to play")
	ui.free()
	completed = true

func _mine(ui, from):
	var n = 0
	for i in range(from, ui.game.history.size()):
		var a = ui.game.history[i]
		if a is Dictionary and int(a.get("player", -1)) == ui.ME:
			n += 1
	return n

func test_the_enemy_passes_early_only_when_it_can_do_nothing_else():
	var ui = _battle(55)
	var gm = ui.game
	gm.priority = ui.FOE
	gm.players[ui.FOE]["hand"] = []
	gm.players[ui.FOE]["attack_token"] = false
	check(ui.enemy_can_only_pass(), "an empty hand and no attack: only a pass")
	gm.players[ui.FOE]["hand"] = ["base:recruit"]
	gm.players[ui.FOE]["mana"] = 10
	check(not ui.enemy_can_only_pass(), "a card it can play: it thinks as before")
	gm.players[ui.FOE]["mana"] = 0
	gm.players[ui.FOE]["spell_mana"] = 0
	check(ui.enemy_can_only_pass(), "a card it can't pay for: only a pass")
	gm.players[ui.FOE]["attack_token"] = true
	check(not ui.enemy_can_only_pass(), "a unit that can attack: it thinks as before")
	gm.priority = ui.ME
	check(not ui.enemy_can_only_pass(), "not its move: nothing to pass")
	ui.free()
	completed = true
