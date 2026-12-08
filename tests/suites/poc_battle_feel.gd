extends "res://tests/suite.gd"
# PoC look and feel, part 3 (2026-12-06): the spell stack as cards on the table, a new round refilling gems one by
# one and popping the attack token, the opening hand laid out flat with swap marks, and the result screen.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const StackView = preload("res://src/ui/stack_view.gd")
const TableMoments = preload("res://src/ui/table_moments.gd")
const HudWidgets = preload("res://src/ui/hud_widgets.gd")

func _named(n, name) -> Variant:
	if n is CanvasItem and not n.visible:
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func test_stack_entries_bottom_first():
	var g = make_game()
	g.stack.append({"player": 1, "card": "base:bolt", "target": 7, "targets": [7]})
	g.stack.append({"player": 0, "card": "base:spark", "target": 9, "targets": [9]})
	var e = StackView.entries_of(g, 0)
	check(e.size() == 2, "one entry per spell waiting")
	check(e[0]["card"] == "base:bolt" and not e[0]["mine"] and not e[0]["top"], "the enemy's bolt is underneath")
	check(e[1]["card"] == "base:spark" and e[1]["mine"] and e[1]["top"], "your answer is on top and resolves first")
	check(e[1]["target"] == 9, "each entry keeps its target for the arrow")
	var seen_from_other_side = StackView.entries_of(g, 1)
	check(seen_from_other_side[0]["mine"] and not seen_from_other_side[1]["mine"], "ownership follows the viewer")
	completed = true

func test_stack_view_shows_while_spells_wait():
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	ui.ai_enabled = false
	ui._refresh()
	check(ui.stack_view == null, "no stack view on an empty stack")
	var mine = ui.game.summon(ui.ME, "base:recruit")
	var theirs = ui.game.summon(ui.FOE, "base:recruit")
	ui.game.stack.append({"player": ui.FOE, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
	ui.game.stack.append({"player": ui.ME, "card": "base:spark", "target": theirs["uid"], "targets": [theirs["uid"]]})
	ui._refresh()
	var sv = ui.stack_view
	check(sv != null and _named(ui.screen_root, "StackView") == sv, "the stack shows as cards on the table")
	check(sv != null and sv.cards.size() == 2, "one card per spell")
	check(sv != null and sv.card_point(0) == Vector2.ZERO, "no arrow start before the table is laid out")
	ui.game.stack.clear()
	ui._refresh()
	check(ui.stack_view == null, "it goes when the stack is empty")
	ui.free()
	completed = true

func test_new_round_refills_gems_and_pops_the_token():
	var g = make_game()
	var before = BattleFx.snapshot(g)
	var r0 = g.round_num
	var n0 = g.fx.size()
	var guard = 0
	while g.round_num == r0 and guard < 6 and g.phase != "over":
		guard += 1
		g.apply({"type": "pass", "player": g.priority})
	check(g.round_num == r0 + 1, "both passing starts a new round")
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(n0), "full")
	var mana = steps.filter(func(s): return s["anim"] == "mana")
	check(not mana.is_empty(), "the gems change: %s" % [mana])
	check(mana.all(func(s): return s.get("refill", false) and float(s["at"]) >= 0.35), "a new round refills them one by one once the banner is up")
	var toks = steps.filter(func(s): return s["anim"] == "token")
	var holder = 0 if g.players[0]["attack_token"] else 1
	check(toks.size() == 1 and toks[0]["side"] == holder, "the token pops on the side that holds it: %s" % [toks])
	check(steps.any(func(s): return s["anim"] == "round"), "the round banner still shows")
	var reduced = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(n0), "reduced")
	check(reduced.filter(func(s): return s["anim"] == "mana").all(func(s): return not s.get("refill", false)), "reduced effects refill at once")
	# within one round, mana changes at once as before
	var b2 = BattleFx.snapshot(g)
	g.players[0]["mana"] = max(0, g.players[0]["mana"] - 1)
	var same = BattleFx.plan(b2, BattleFx.snapshot(g), [], "full").filter(func(s): return s["anim"] == "mana")
	check(same.size() == 1 and not same[0].get("refill", false), "spending mana is not a refill")
	completed = true

func test_gems_light_left_to_right():
	check(HudWidgets.gem_t(0.5, 0, false) == 0.5 and HudWidgets.gem_t(0.5, 9, false) == 0.5, "without a ripple every gem moves together")
	check(HudWidgets.gem_t(0.3, 0, true) > HudWidgets.gem_t(0.3, 4, true), "the first gem lights before the fifth")
	check(HudWidgets.gem_t(1.0, 9, true) == 1.0, "every gem is lit by the end")
	check(HudWidgets.gem_t(0.0, 0, true) == 0.0, "none at the start")
	completed = true

func test_opening_hand_lies_flat_with_swap_marks():
	var ui = make_ui(21)
	check(ui.game.phase == "mulligan", "the battle starts with the opening hand")
	ui._on_hand(1)
	var hw = ui.hand_widgets
	check(hw.size() >= 3, "an opening hand")
	check(hw.all(func(w): return is_equal_approx(w.rotation_degrees, 0.0)), "the opening hand is not fanned")
	var apart = true
	for i in range(1, hw.size()):
		if hw[i].position.x - hw[i - 1].position.x < hw[i - 1].size.x:
			apart = false
	check(apart, "the cards lie side by side without overlapping")
	check(_named(hw[1], "SwapMark") != null and _named(hw[0], "SwapMark") == null, "only the picked card carries the swap mark")
	var head = _named(ui.screen_root, "MulliganHeading")
	check(head != null, "a heading says what to do")
	var cap = _named(ui.screen_root, "MulliganCaption")
	check(cap != null and cap.text == TableMoments.mulligan_caption(1), "the caption counts the cards going back")
	check(TableMoments.mulligan_caption(0) == "CHOOSE CARDS TO SWAP" and TableMoments.mulligan_caption(2).begins_with("2 CARDS"), "caption wording")
	ui._on_confirm_mulligan()
	check(_named(ui.screen_root, "MulliganHeading") == null, "the heading goes once the hand is kept")
	ui.free()
	completed = true

func test_result_screen():
	var g = make_game()
	g.phase = "over"
	g.winner = 0
	var r = TableMoments.result_of(g, 0)
	check(r["title"] == "VICTORY" and r["win"] and r["line"].begins_with("Won in round"), "a win: %s" % [r])
	r = TableMoments.result_of(g, 1)
	check(r["title"] == "DEFEAT" and not r["win"] and r["line"].begins_with("Fell in round"), "seen from the loser: %s" % [r])
	g.winner = 2
	r = TableMoments.result_of(g, 0)
	check(r["title"] == "DRAW" and r["draw"], "a draw")
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	ui._refresh()
	var screen = _named(ui.screen_root, "ResultScreen")
	check(screen != null and screen == ui.result_banner, "the result screen covers the table")
	check(screen != null and screen.title == "VICTORY" and screen.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it says VICTORY and never takes clicks")
	ui.free()
	completed = true
