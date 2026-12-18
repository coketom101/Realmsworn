extends "res://tests/suite.gd"
# S. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.tarting state and sandbox
const Validator = preload("res://src/content/validator.gd")

func test_encounter_starting_state():
	var filler = []
	for i in range(20):
		filler.append("base:recruit")
	var g = Combat.new(db, 3)
	g.setup({"player": {"cards": filler, "hand": ["base:bolt", "base:troll"], "board": ["base:shieldbearer", "base:war_drum"]},
		"enemy": {"cards": filler, "gems": 10, "spell_mana": 2, "board": ["base:troll"]}})
	check(g.players[0]["hand"].slice(0, 2) == ["base:bolt", "base:troll"] and g.players[0]["hand"].size() == 4, "fixed hand, topped up to 4")
	check(g.players[0]["board"].size() == 1 and g.players[0]["landmarks"].size() == 1, "starting unit and landmark")
	check(g.events.is_empty(), "starting board triggers nothing")
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.players[1]["gems"] == 10 and g.players[1]["mana"] == 10, "enemy starts with 10 mana")
	check(g.players[0]["gems"] == 1, "player ramps normally")
	check(g.players[1]["spell_mana"] == 2, "starting spell mana")
	var v = Validator.new(db)
	var enc = db.encounters["base:enc_hours"].duplicate(true)
	enc["enemy"]["gems"] = 11
	enc["player"]["board"] = ["base:bolt"]
	enc["player"]["hand"] = ["base:nope"]
	check(v.validate("encounters", enc).size() == 3, "bad starting state is reported: " + str(v.validate("encounters", enc)))
	completed = true

func test_sandbox_actions_and_replay():
	var filler = []
	for i in range(20):
		filler.append("base:recruit")
	var config = {"sandbox": true, "player": {"cards": filler}, "enemy": {"cards": filler}}
	var g = Combat.new(db, 9)
	g.setup(config)
	check(g.apply({"type": "sandbox", "player": 0, "op": "add_hand", "card": "base:sable"}), "spawn card to hand")
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.apply({"type": "sandbox", "player": 1, "op": "summon", "card": "base:troll"}), "spawn unit for the enemy")
	check(g.apply({"type": "sandbox", "player": 0, "op": "set_mana", "value": 8, "spell": 3}) and g.players[0]["mana"] == 8, "set mana")
	check(g.apply({"type": "sandbox", "player": 1, "op": "set_nexus", "value": 3}) and g.players[1]["nexus"] == 3, "set Nexus")
	check(g.apply({"type": "sandbox", "player": 0, "op": "summon", "card": "base:veyra"}), "summon a champion")
	check(g.apply({"type": "sandbox", "player": 0, "op": "level_up"}), "force level-up")
	var champ = g.players[0]["board"][0]
	check(champ["card"] != "base:veyra", "champion levelled: " + champ["card"])
	var round_before = g.round_num
	check(g.apply({"type": "sandbox", "player": 0, "op": "end_round"}) and g.round_num == round_before + 1, "advance round")
	check(g.apply({"type": "sandbox", "player": 1, "op": "clear_board"}) and g.players[1]["board"].is_empty(), "clear a board")
	# Replay: same seed and history gives the same state.
	var r = Combat.new(db, 9)
	r.setup(config)
	for a in g.history:
		r.apply(a)
	check(JSON.stringify(r.players) == JSON.stringify(g.players) and r.round_num == g.round_num, "sandbox battle replays exactly")
	var normal = Combat.new(db, 9)
	normal.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	check(not normal.apply({"type": "sandbox", "player": 0, "op": "add_hand", "card": "base:sable"}), "tools are refused outside the sandbox")
	completed = true

func test_sandbox_screen_lab_and_hotseat():
	var ui = runner.make_studio_ui("sandbox")
	var wins = ui.profile["wins"]
	ui.show_sandbox()
	var sb = ui.sandbox_ui
	check(ui.screen == "sandbox", "sandbox opens")
	sb.load_encounter("base:enc_hours")
	sb.config["enemy"]["gems"] = 10
	sb.config["player"]["hand"] = ["base:bolt"]
	sb.config["player"]["board"] = ["base:troll"]
	sb.seed_value = 12
	sb.hotseat = true
	sb.show()
	sb.start()
	check(ui.screen == "combat" and ui.game.sandbox and not ui.ai_enabled, "sandbox battle starts in hotseat")
	check(ui.game.players[0]["board"].size() == 1 and ui.game.players[0]["hand"][0] == "base:bolt", "starting board and hand")
	ui._on_confirm_mulligan()
	check(ui.ME == 1, "after my mulligan the screen swaps to the other side")
	ui._on_confirm_mulligan()
	check(ui.game.phase == "main" and ui.ME == ui.game.priority, "the acting side is always at the bottom")
	check(ui.game.players[1]["mana"] == 10, "opponent starts with 10 mana")
	ui.sandbox_do("add_hand", 0, {"card": "base:sable"})
	check(ui.game.players[0]["hand"].has("base:sable"), "spawn a card from the tools")
	ui.sandbox_do("end_round", 0)
	check(ui.game.round_num == 2, "advance the round from the tools")
	check(ui.state_text().contains("Pending triggers"), "state and effect queue can be inspected")
	var hist = ui.game.history.size()
	ui.sandbox_replay()
	while not ui.replay_queue.is_empty():
		ui.replay_step()
	check(ui.game.history.size() == hist and ui.game.round_num == 2, "replay rebuilds the same battle")
	ui.sandbox_reset()
	check(ui.game.history.is_empty() and ui.game.sandbox, "reset starts over")
	var bot = AIPlayer.new("aggressive")
	var steps = 0
	while ui.game.phase != "over" and steps < 3000:
		steps += 1
		var p = ui.game.priority if ui.game.phase != "mulligan" else (0 if not ui.game.players[0]["mulligan_done"] else 1)
		ui._do(bot.choose(ui.game, p))
	check(ui.game.phase == "over", "hotseat battle can be played to the end")
	check(ui.profile["wins"] == wins, "sandbox battles do not change the profile record")
	completed = true

func test_sandbox_profile_is_separate():
	var ui = runner.make_studio_ui("sandbox_profile")
	var normal = ui.profile
	ui.use_profile("sandbox")
	check(ui.profile.get("sandbox", false) and ui.PROFILE == "sandbox", "sandbox profile in use")
	check(ui.progression.is_unlocked("base:champ_kael"), "every champion unlocked")
	check(ui.progression.currency("gemstones") >= 99999, "unlimited currencies")
	check(ui.progression.set_level("base:champ_kael", 30) and ui.progression.level("base:champ_kael") == 30, "levels can be set directly")
	ui.menus.show_champions("base:champ_kael")
	ui.use_profile("default")
	check(not ui.profile.get("sandbox", false) and not ui.progression.set_level("base:champ_kael", 30), "normal profile unchanged and protected")
	check(ui.progression.level("base:champ_kael") != 30 or normal == null, "normal levels untouched")
	completed = true
