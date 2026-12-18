extends "res://tests/suite.gd"
# D. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.raw and mana animations
const BattleFx = preload("res://src/ui/battle_fx.gd")
const HudWidgetsT = preload("res://src/ui/hud_widgets.gd")
const CardWidgetT = preload("res://src/ui/card_widget.gd")

func test_draw_and_mana_animation_plans():
	check(BattleFx.new_hand_cards(["a", "b", "a"], ["a", "a", "b", "c", "a"]) == [3, 4], "new cards are the ones left over")
	check(BattleFx.new_hand_cards(["a", "b"], ["b"]).is_empty(), "a played card is not new")
	var gm = make_game()
	var before = BattleFx.snapshot(gm)
	gm.draw_card(0)
	var steps = BattleFx.plan(before, BattleFx.snapshot(gm), [], "full")
	var d = runner._fx_find(steps, "draw")
	check(d != null and d["index"] == gm.players[0]["hand"].size() - 1 and d["fly"], "a drawn card flies in")
	check(not runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(gm), [], "reduced"), "draw")["fly"], "reduced: it fades in")
	# spending mana
	gm.players[0]["mana"] = 5
	gm.players[0]["gems"] = 5
	before = BattleFx.snapshot(gm)
	runner.give(gm, "base:recruit", 5)
	gm.priority = 0
	runner.play_on(gm)
	var m = runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx, "full"), "mana", "side", 0)
	check(m != null and m["from"][0] == 5 and m["to"][0] == 5 - gm.card("base:recruit")["cost"], "spent mana is animated")
	# hold: the new hand card is hidden and the mana row shows the old values
	var card_w = CardWidgetT.new()
	card_w.setup({"name": "X", "cost": 1}, "none", false)
	var mana_w = HudWidgetsT.mana(3, 5, 0)
	BattleFx.hold([{"anim": "draw", "index": 0, "side": 0}, {"anim": "mana", "side": 0, "from": [5, 5, 0], "to": [3, 5, 0]}],
		{}, [null, null], {"hand": [card_w], "mana": [mana_w, null]})
	check(card_w.modulate.a == 0.0 and mana_w.mana_t == 0.0 and mana_w.mana_from == [5, 5, 0], "held until the animation runs")
	card_w.free()
	mana_w.free()
	completed = true
