extends "res://tests/suite.gd"
# G. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ame feel: held numbers, impacts, level-ups, round banners, drag and aim
const BattleFx = preload("res://src/ui/battle_fx.gd")
const HudWidgetsT = preload("res://src/ui/hud_widgets.gd")
const CardWidgetT = preload("res://src/ui/card_widget.gd")

func test_feel_plans_hold_numbers_and_punch():
	# a big unblocked hit: the Nexus number is held, the screen shakes and the action freezes for a moment
	var gm = make_game()
	var a = runner.put(gm, 0, "base:recruit")
	a["power"] = 5
	var before = BattleFx.snapshot(gm)
	var start = gm.fx.size()
	runner.fight(gm, a)
	var steps = BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(start), "full")
	var hit = runner._fx_find(steps, "nexus_hit", "side", 1)
	check(hit != null and hit["from"] == 20 and hit["to"] == 15, "the Nexus hit knows the number before and after")
	check(hit["quake"] > 0.0 and hit["stop"], "5 Nexus damage shakes the screen and freezes the action")
	var red = runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(start), "reduced"), "nexus_hit", "side", 1)
	check(red["quake"] == 0.0 and not red["stop"], "reduced effects: no shake, no freeze")
	check(BattleFx.quake_for(1) < BattleFx.quake_for(6) and BattleFx.quake_for(99) <= 16.0, "bigger hits shake harder, up to a cap")
	# a unit hit: health before and after, a freeze only for big hits
	gm = make_game()
	var foe = runner.put(gm, 1, "base:recruit")
	foe["health"] = 9
	before = BattleFx.snapshot(gm)
	start = gm.fx.size()
	runner.give(gm, "base:spark")
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	steps = BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(start), "full")
	var h = runner._fx_find(steps, "hit", "uid", foe["uid"])
	check(h != null and h["from"] == 9 and h["to"] == 8 and not h["stop"], "a 1-damage hit is held and does not freeze")
	# hold() puts the old numbers on the new widgets until the hits land
	var w = CardWidgetT.new()
	w.setup({"name": "X", "power": 1, "health": 8}, "none", true)
	var orb = HudWidgetsT.nexus(15, 20, true)
	var arriving = CardWidgetT.new()
	arriving.setup({"name": "Y", "power": 1, "health": 1}, "none", true)
	BattleFx.hold([{"anim": "hit", "uid": 5, "from": 9, "to": 8}, {"anim": "nexus_hit", "side": 1, "from": 20, "to": 15},
		{"anim": "summon", "uid": 6}], {5: w, 6: arriving}, [null, orb])
	check(w.info["health"] == 9 and orb.value == 20, "the widgets show the old numbers until the hit")
	check(arriving.modulate.a == 0.0, "an arriving unit stays hidden until it flies in")
	w.free()
	orb.free()
	arriving.free()
	completed = true

func test_feel_level_up_and_round_banner_plans():
	var gm = make_game()
	var u = runner.put(gm, 0, "base:kael")
	var before = BattleFx.snapshot(gm)
	var start = gm.fx.size()
	gm._level_up(u, "base:kael_2")
	var steps = BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(start), "full")
	var lv = runner._fx_find(steps, "level_up", "uid", u["uid"])
	check(lv != null and lv["big"], "a champion levelling up gets its moment")
	check(runner._fx_find(steps, "round") == null, "no round banner mid-round")
	# a new round: the banner says whose attack it is
	before = BattleFx.snapshot(gm)
	runner.end_round(gm)
	var after = BattleFx.snapshot(gm)
	var r = runner._fx_find(BattleFx.plan(before, after, [], "full"), "round")
	check(r != null and r["round"] == gm.round_num, "a new round shows a banner")
	var holder = 0 if gm.players[0]["attack_token"] else 1
	check(r["side"] == holder, "the banner names the attack token holder")
	check(runner._fx_find(BattleFx.plan(after, BattleFx.snapshot(gm), [], "full"), "round") == null, "no banner without a new round")
	check(BattleFx.duration([r]) >= BattleFx.ROUND_BANNER, "the plan lasts as long as the banner")
	# a summon carries its card, so a card played from the hand can fly from there
	before = BattleFx.snapshot(gm)
	var fresh = runner.put(gm, 0, "base:recruit")
	check(runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(gm), [], "full"), "summon", "uid", fresh["uid"])["card"] == "base:recruit", "summon names its card")
	completed = true

func test_feel_drag_to_play_and_aim():
	var ui = runner.make_studio_ui("feel")
	ui.start_game("base:enc_hours", 7)
	ui._on_confirm_mulligan()
	ui.game.players[0]["mana"] = 10
	ui.game.players[0]["hand"] = ["base:recruit", "base:spark"]
	ui.game.priority = 0
	var foe = ui.game.summon(1, "base:recruit")
	ui._refresh()
	check(ui.hand_widgets.size() == 2 and ui.hand_widgets[0].lift_home != null, "hand cards know where they rest")
	check(ui.aim != null and ui.target_widgets.has(foe["uid"]), "the aim layer and target widgets are built")
	var plain = ui.drag_plan(0)
	check(not plain.is_empty() and not plain["targeted"], "a unit is dragged onto the board")
	var aimed = ui.drag_plan(1)
	check(aimed["targeted"] and aimed["valid"].call(foe["uid"]), "a spell is dragged onto a valid target")
	ui.game.players[0]["mana"] = 0
	ui.game.players[0]["spell_mana"] = 0
	check(ui.drag_plan(0).is_empty(), "a card you can't afford can't be dragged")
	ui.game.players[0]["mana"] = 10
	check(ui.aim_source().is_empty(), "no arrow with nothing chosen")
	ui._on_hand(1)
	var src = ui.aim_source()
	check(not src.is_empty() and src["from"] == ui.hand_widgets[1] and src["valid"].call(foe["uid"]), "a chosen spell aims from its card at valid targets")
	ui._on_clear()
	# dropping: below the hand line the card goes back, above it the card is played
	var al = ui.aim
	al.dragging = true
	al.drag_targeted = false
	al.drag_i = 0
	al.drag_w = ui.hand_widgets[0]
	check(al.release(Vector2(10, ui.hand_top() + 200)).is_empty(), "dropped back on the hand: not played")
	al.dragging = true
	var act = al.release(Vector2(10, ui.hand_top() - 100))
	check(act.get("type") == "play" and act.get("index") == 0 and not act.has("target"), "dropped above the hand: played")
	al.dragging = true
	al.drag_targeted = true
	al.drag_i = 1
	al.drag_valid = aimed["valid"]
	check(al.release(Vector2(-5000, -5000)).is_empty(), "a spell dropped on nothing is not cast")
	# the played card is remembered so it can fly from the hand
	var n = ui.game.players[0]["board"].size()
	ui._do(act)
	check(ui.game.players[0]["board"].size() == n + 1, "the dropped unit is played")
	check(ui.play_origin.get("card") == "base:recruit" and ui.play_origin.has("rect"), "its hand position is kept for the play arc")
	completed = true
