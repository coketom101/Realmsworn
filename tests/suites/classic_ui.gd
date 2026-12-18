extends "res://tests/suite.gd"
# UI. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.

func test_ui_plays_a_full_match():
	var ui = make_ui(21)
	ui._on_hand(0)
	check(ui.mulligan_pick == [0], "mulligan pick")
	ui._on_hand(0)
	ui._on_confirm_mulligan()
	var bot = AIPlayer.new("midrange")
	var steps = 0
	while ui.game.phase != "over" and steps < 1500 and ui.game.error == "":
		steps += 1
		var before = ui.render_count
		ui._do(bot.choose(ui.game, 0))
		if ui.render_count <= before or ui.message != "":
			check(false, "UI failed at step %d: %s" % [steps, ui.message])
			break
	check(ui.game.phase == "over", "match finishes")
	ui.show_menu()
	check(ui.screen == "menu", "back to menu")
	ui.free()
	completed = true

func test_undo_redo_and_auto_pass():
	var ui = make_ui(31)
	ui.profile["settings"]["auto_pass"] = false
	ui._on_confirm_mulligan()
	var g = ui.game
	check(ui.undo_allowed(), "the mulligan can be undone in a free battle")
	var act = {}
	for a in g.legal_actions(0):
		if a["type"] == "play":
			act = a
			break
	if act.is_empty():
		act = {"type": "pass", "player": 0}
	var before = JSON.stringify(ui.game.players)
	var hist = ui.game.history.duplicate(true)
	ui._do(act)
	check(ui.game.history.size() > hist.size(), "the move was made")
	ui.undo()
	check(ui.game.history == hist, "undo takes back my move and the enemy moves after it")
	check(JSON.stringify(ui.game.players) == before, "undo gives back the same state")
	check(ui.redo_stack.size() == 1, "the undone move can be redone")
	ui.redo()
	check(ui.game.history.size() > hist.size() and ui.game.history[hist.size()] == act, "redo plays it again")
	check(ui.redo_stack.is_empty(), "redo used up")
	ui.undo()
	ui._do({"type": "pass", "player": 0})
	check(ui.redo_stack.is_empty(), "a new move clears redo")
	ui.run = RefCounted.new()
	check(not ui.undo_allowed(), "no undo in adventures by default")
	ui.profile["settings"]["undo_in_runs"] = true
	check(ui.undo_allowed(), "the setting allows undo in adventures")
	ui.profile["settings"]["undo_in_runs"] = false
	ui.run = null
	# Auto pass: with nothing to play and no attackers, my moves are passed for me.
	ui.start_game("base:enc_hours", 32)
	ui._on_confirm_mulligan()
	g = ui.game
	g.players[0]["hand"] = []
	g.players[0]["board"] = []
	g.players[0]["deck"] = []
	check(ui._auto_pass_due() == false, "auto pass does nothing while switched off")
	var n = g.history.size()
	ui.set_auto_pass(true)
	check(ui.game.history.size() > n, "auto pass passed for me")
	check(ui.game.phase == "over" or not ui._auto_pass_due(), "it stops when it is no longer due")
	ui.start_game("base:enc_hours", 33)
	ui._on_confirm_mulligan()
	g = ui.game
	g.phase = "block"
	g.attacking_player = 1
	g.priority = 0
	g.stack = []
	check(not ui._auto_pass_due(), "blocking is never passed for me")
	ui.profile["settings"]["auto_pass"] = false
	ui.save_profile()
	ui.free()
	completed = true

func test_ui_clicks():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	var g = ui.game
	for pl in g.players:
		pl["hand"] = []
		pl["board"] = []
		pl["mana"] = 10
	var kael = g.summon(0, "base:kael")
	var foe = g.summon(1, "base:recruit")
	g.events.clear()
	ui._refresh()
	# Challenger selection
	ui._on_unit(kael["uid"], 0)
	ui._on_unit(foe["uid"], 1)
	check(ui.attack_group.get(kael["uid"], -1) == foe["uid"], "challenge chosen")
	ui._on_clear()
	check(ui.attack_group.is_empty(), "cleared")
	# Equipment targeting
	g.players[0]["hand"] = ["base:iron_edge"]
	ui._refresh()
	ui._on_hand(0)
	check(ui.selected_hand == 0, "waiting for a target")
	ui._on_unit(foe["uid"], 1)
	check(ui.message != "", "enemy is not a valid target")
	ui._on_unit(kael["uid"], 0)
	check(kael["equip"] == "base:iron_edge", "equipped by clicking")
	# Unplayable card explains why
	g.players[0]["hand"] = ["base:colossus"]
	g.players[0]["mana"] = 0
	ui._on_hand(0)
	check(ui.message.contains("mana"), "reason shown")
	# Blocking by clicking
	g.players[0]["hand"] = []
	g.players[1]["hand"] = []
	g.phase = "main"
	g.priority = 1
	g.players[1]["attack_token"] = true
	check(g.apply({"type": "attack", "player": 1, "attackers": [{"attacker": foe["uid"]}]}), "enemy attacks")
	ui._reset_selection()
	ui._refresh()
	ui._on_unit(kael["uid"], 0)
	ui._on_unit(foe["uid"], 1)
	check(ui.blocks.get(foe["uid"], -1) == kael["uid"], "block chosen")
	ui._on_confirm_blocks()
	check(g.find_unit(foe["uid"]) == null, "combat resolved")
	ui.free()
	completed = true
