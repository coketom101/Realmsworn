extends "res://tests/suite.gd"
# E. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.quipment

func test_equipment_grants_stats_and_keywords():
	var g = make_game()
	var u = runner.put(g, 0, "base:recruit")
	runner.give(g, "base:fang")
	check(runner.play_on(g, u["uid"]), "equip accepted")
	check(g.power_of(u) == 4 and g.health_of(u) == 2, "stats added")
	check(g.has_kw(u, "quick_attack"), "keyword added")
	check(g.players[0]["hand"].is_empty() and g.priority == 1, "card used and priority passed")
	completed = true

func test_equipment_may_use_spell_mana_but_landmarks_may_not():
	var g = make_game()
	var u = runner.put(g, 0, "base:recruit")
	runner.give(g, "base:oath_plate", 0)
	g.players[0]["spell_mana"] = 2
	check(runner.play_on(g, u["uid"]) and g.players[0]["spell_mana"] == 0, "equipment uses spell mana")
	g.priority = 0
	runner.give(g, "base:pyre", 0)
	g.players[0]["spell_mana"] = 3
	check(not g.can_play(0, 0), "landmark cannot")
	completed = true

func test_equipment_needs_an_ally_and_a_quiet_board():
	var g = make_game()
	runner.put(g, 1, "base:recruit")
	runner.give(g, "base:iron_edge")
	check(not g.can_play(0, 0) and g.why_not_playable(0, 0).contains("target"), "no ally to equip")
	var u = runner.put(g, 0, "base:recruit")
	check(g.can_play(0, 0), "playable with an ally")
	g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": u["uid"]}]})
	g.apply({"type": "block", "player": 1, "blocks": {}})
	check(g.phase == "combat_response" and not g.can_play(0, 0), "not during combat")
	completed = true

func test_equipment_returns_and_is_limited_to_once_per_round():
	var g = make_game()
	var u = runner.put(g, 0, "base:recruit")
	runner.give(g, "base:iron_edge")
	runner.play_on(g, u["uid"])
	g.apply({"type": "pass", "player": 1})
	runner.give(g, "base:spark")
	check(runner.play_on(g, u["uid"]), "spark accepted")
	check(g.find_unit(u["uid"]) == null and g.players[0]["hand"] == ["base:iron_edge"], "returned to hand")
	var v = runner.put(g, 0, "base:recruit")
	check(g.why_not_playable(0, 0).contains("already"), "locked this round")
	runner.end_round(g)
	g.priority = 0
	g.players[0]["mana"] = 10
	var index = g.players[0]["hand"].find("base:iron_edge")
	check(g.apply({"type": "play", "player": 0, "index": index, "target": v["uid"]}), "playable next round")
	completed = true

func test_equipment_replacement():
	var g = make_game()
	var u = runner.put(g, 0, "base:troll")
	runner.give(g, "base:oath_plate")
	runner.play_on(g, u["uid"])
	u["damage"] = 6
	g.priority = 0
	runner.give(g, "base:iron_edge")
	check(runner.play_on(g, u["uid"]), "swap accepted")
	check(u["equip"] == "base:iron_edge" and g.players[0]["hand"] == ["base:oath_plate"], "old one returned")
	check(g.find_unit(u["uid"]) != null and g.health_of(u) == 1, "swap never kills")
	check(g.power_of(u) == 5 and not g.has_kw(u, "tough"), "old bonuses removed")
	completed = true

func test_on_equip_and_tempered_steel():
	var g = make_game(["base:power_tempered_steel"])
	var u = runner.put(g, 0, "base:recruit")
	runner.give(g, "base:satchel")
	runner.play_on(g, u["uid"])
	check(g.players[0]["hand"].size() == 1, "satchel draws")
	check(g.power_of(u) == 4 and g.health_of(u) == 4, "satchel plus power bonus")
	completed = true

func test_orla_levels_up_by_equipping():
	var g = make_game()
	var o = runner.put(g, 0, "base:orla")
	g.players[0]["counters"]["allies_equipped"] = 2
	runner.give(g, "base:iron_edge")
	runner.play_on(g, o["uid"])
	check(o["card"] == "base:orla_2", "levelled")
	check(g.power_of(o) == 6 and g.health_of(o) == 6, "levelled stats keep equipment")
	completed = true
