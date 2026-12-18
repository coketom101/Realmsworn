extends "res://tests/suite.gd"
# L. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.andmarks

func test_landmark_takes_a_slot_and_cannot_fight():
	var g = make_game()
	runner.give(g, "base:pyre")
	check(runner.play_on(g), "landmark played")
	check(g.players[0]["landmarks"].size() == 1 and g.board_ids(0).is_empty(), "not a unit")
	check(g.players[0]["landmarks"][0]["countdown"] == 2 and g.priority == 1, "countdown set")
	g.priority = 0
	check(not g.can_attack(0), "cannot attack")
	for i in range(5):
		runner.put(g, 0, "base:recruit")
	runner.give(g, "base:recruit")
	check(not g.can_play(0, 0) and g.summon(0, "base:recruit") == null, "board full")
	completed = true

func test_countdown_completes_after_two_rounds():
	var g = make_game()
	runner.give(g, "base:pyre")
	runner.play_on(g)
	runner.end_round(g)
	check(g.players[0]["landmarks"][0]["countdown"] == 1, "ticks at round start")
	runner.end_round(g)
	check(g.players[0]["landmarks"].is_empty(), "destroyed")
	check(g.players[0]["board"].size() == 1 and g.players[0]["board"][0]["card"] == "base:brute", "effect happened")
	completed = true

func test_hasten_and_sennet_level_up():
	var g = make_game()
	var s = runner.put(g, 0, "base:sennet")
	g.players[0]["counters"]["countdowns_completed"] = 1
	var l = g.place_landmark(0, "base:pyre")
	g.events.clear()
	runner.give(g, "base:hasten")
	check(runner.play_on(g, l["uid"]), "hasten accepted")
	check(g.players[0]["landmarks"].is_empty() and g.players[0]["board"].size() == 2, "finished early")
	check(s["card"] == "base:sennet_2", "levelled")
	completed = true

func test_demolish_targets_enemy_landmarks_only():
	var g = make_game()
	var mine = g.place_landmark(0, "base:shrine")
	var theirs = g.place_landmark(1, "base:shrine")
	g.events.clear()
	runner.give(g, "base:demolish")
	check(not runner.play_on(g, mine["uid"]), "own landmark rejected")
	check(runner.play_on(g, theirs["uid"]) and g.stack.size() == 1, "fast spell waits")
	g.apply({"type": "pass", "player": 1})
	check(g.players[1]["landmarks"].is_empty() and g.players[0]["landmarks"].size() == 1, "destroyed")
	completed = true

func test_shrine_heals_at_round_end():
	var g = make_game()
	g.place_landmark(0, "base:shrine")
	g.events.clear()
	g.players[0]["nexus"] = 10
	runner.end_round(g)
	check(g.players[0]["nexus"] == 13, "healed")
	completed = true

func test_countdown_power_trigger():
	db.powers["test:bell"] = {"id": "test:bell", "abilities": [{"trigger": "ally_countdown_completes",
		"effects": [{"op": "damage", "target": "enemy_nexus", "amount": 2}]}]}
	var g = make_game(["test:bell"])
	var l = g.place_landmark(0, "base:archive")
	g.advance_countdown(l, 2)
	g.apply({"type": "pass", "player": 0})
	check(g.players[1]["nexus"] == 18 and g.players[0]["hand"].size() == 2, "power and draw")
	db.powers.erase("test:bell")
	completed = true

func test_ai_uses_new_card_types():
	var equips = 0
	var countdowns = 0
	for s in range(1, 51):
		var g = runner.simulate(s, "base:enc_hours")
		check(g.phase == "over" and g.error == "", "seed %d finishes" % s)
		equips += g.players[0]["counters"].get("allies_equipped", 0)
		countdowns += g.players[1]["counters"].get("countdowns_completed", 0)
	check(equips > 0, "AI equips")
	check(countdowns > 0, "AI countdowns finish")
	completed = true
