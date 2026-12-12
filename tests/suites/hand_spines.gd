extends "res://tests/suite.gd"
# UI pass 25 (2026-12-12): a crowded upright hand shows whole cards, but each card's name lies under the next one,
# so the strip that shows carries the name as a spine (HandPeek spine mode, battle_board._fill_hand). The last card
# shows its own name; a hand with room keeps the plain cards.
const UITheme = preload("res://src/ui/ui_theme.gd")
const HandPeek = preload("res://src/ui/hand_peek.gd")

func _upright_hand(ids):
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 7)
	UITheme.upright = true
	ui._on_confirm_mulligan()
	ui.game.players[ui.ME]["hand"] = ids
	ui.game.phase = "main"
	ui.game.priority = ui.ME
	ui._refresh()
	return ui

func _done(ui):
	UITheme.upright = false
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.free()

func test_crowded_upright_hand_names_run_up_the_spines():
	var ids = ["base:knight_errant", "base:spark", "base:iron_edge", "base:recruit", "base:bolt", "base:knight_errant", "base:spark"]
	var ui = _upright_hand(ids)
	var n = ui.hand_widgets.size()
	check(n == 7, "seven cards in hand")
	var step = ui.hand_widgets[1].position.x - ui.hand_widgets[0].position.x
	var w = ui.hand_widgets[0].size.x
	check(step < w * HandPeek.SPINE_BELOW, "the hand is crowded: step %d of a %d px card" % [step, w])
	var spines = 0
	for i in range(n):
		var p = ui.hand_widgets[i].get_node_or_null("HandPeek")
		if i < n - 1:
			check(p != null and p.spine, "card %d names itself on a spine" % i)
			if p != null:
				var r = p.spine_rect()
				check(r.position.x >= 0.0 and r.end.x <= step + 4.0, "inside the part that shows: %s" % r)
				spines += 1
		else:
			check(p == null, "the last card shows its own name")
	check(spines == n - 1, "a spine on all but the last")
	_done(ui)
	completed = true

func test_a_short_upright_hand_has_no_spines():
	var ui = _upright_hand(["base:knight_errant", "base:spark", "base:iron_edge"])
	for w in ui.hand_widgets:
		var p = w.get_node_or_null("HandPeek")
		check(p == null or not p.spine, "three cards have the room to show their names")
	_done(ui)
	completed = true
