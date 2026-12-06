extends "res://tests/suite.gd"
# Realmsworn 2.0: astralab-style hover boxes beside a lifted hand card; board cards keep their enlarged copy.

func test_board_card_hover_keeps_enlarged_copy():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	ui.game.summon(0, "base:troll")
	ui._refresh()
	var found = null
	for uid in ui.unit_widgets:
		var w = ui.unit_widgets[uid]
		if is_instance_valid(w) and w.info.get("id", "") == "base:troll":
			found = w
	check(found != null, "the troll is on the board")
	if found != null:
		ui._show_inspect(ui.CardView.details(ui.game, 0, "base:troll"), found, found.info)
		var previews = ui._all_card_widgets(ui.inspect_panel)
		check(previews.size() == 1 and previews[0].custom_minimum_size.x >= 200, "a board card's hover shows an enlarged copy")
		ui._hide_inspect()
	ui.free()
	completed = true

func test_lifted_hand_rect_grows_about_bottom_middle():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	ui._refresh()
	check(not ui.hand_widgets.is_empty(), "a hand to hover")
	if not ui.hand_widgets.is_empty():
		var w = ui.hand_widgets[0]
		var r = ui.lifted_hand_rect(w)
		check(is_equal_approx(r.size.x, w.size.x * w.hover_scale()), "the lifted card is drawn at the hover scale")
		var home_mid = w.lift_home.x + w.size.x / 2.0
		var rel_mid = r.position.x + r.size.x / 2.0 - (w.get_parent().global_position.x - ui.screen_root.global_position.x)
		check(abs(rel_mid - home_mid) < 0.5, "it grows about its middle")
	ui.free()
	completed = true

func test_hand_inspect_text_keeps_extras():
	var ui = make_ui(5)
	var face = ui.CardView.face(ui.db, "base:troll")
	check(ui.hand_inspect_text(face + "\n\nLevel up progress: 1 / 2", "base:troll") == "Level up progress: 1 / 2", "only the extras stay")
	check(ui.hand_inspect_text("something else", "base:troll") == "something else", "unknown text stays whole")
	ui.free()
	completed = true

func test_whole_hand_rises_while_pointed_at():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	ui._refresh()
	check(ui.hand_peek_px > 60.0, "the hand has room to rise (%.0f px)" % ui.hand_peek_px)
	ui.set_hand_peek(true)
	check(ui.hand_peek_on and is_equal_approx(ui._hand_rise.position.y, -ui.hand_peek_px), "pointing at the hand raises it whole")
	var w = ui.hand_widgets[0]
	var pk = w.get_node_or_null("HandPeek")
	check(pk == null or not pk.visible, "the name ribbons hide while it is up")
	var r = ui.lifted_hand_rect(w)
	var rest = (ui.HAND_LIFT_TOUCH if ui.UITheme.touch else ui.HAND_LIFT) + ui.hand_turn_offset()
	check(abs((w.lift_home.y - rest + w.size.y) - (r.end.y - (ui.hand_holder.global_position.y - ui.screen_root.global_position.y))) < 0.5, "a lifted card ends where it did before the hand rose")
	ui.set_hand_peek(false)
	check(not ui.hand_peek_on and is_equal_approx(ui._hand_rise.position.y, 0.0), "and it sinks again")
	check(pk == null or pk.visible, "with its ribbons back")
	ui.game.phase = "over"
	ui.set_hand_peek(true)
	check(not ui.hand_peek_on, "not once the battle is over")
	ui.free()
	completed = true
