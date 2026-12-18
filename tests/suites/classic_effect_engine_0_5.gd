extends "res://tests/suite.gd"
# E. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ffect engine 0.5
const Effects = preload("res://src/engine/effects.gd")

func test_value_expressions():
	var g = make_game()
	runner.put(g, 0, "base:recruit")
	runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:troll")
	var ctx = {"player": 0, "source": -1, "target": foe["uid"]}
	check(Effects.value(g, 4, ctx) == 4, "plain number")
	check(Effects.value(g, {"count": "allies"}, ctx) == 2, "count allies")
	check(Effects.value(g, {"stat": "health", "of": "chosen"}, ctx) == 5, "stat of target")
	check(Effects.value(g, {"add": [1, {"mul": [{"count": "allies"}, 3]}]}, ctx) == 7, "nested arithmetic")
	check(Effects.value(g, {"max": [1, {"div": [{"stat": "health", "of": "chosen"}, 2]}]}, ctx) == 2, "div and max")
	g._count(0, "test_counter", 3)
	check(Effects.value(g, {"counter": "test_counter"}, ctx) == 3, "counter")
	var r = Effects.value(g, {"random": [2, 4]}, ctx)
	check(r >= 2 and r <= 4, "random in range")
	check(g.error == "", "no engine errors")
	Effects.value(g, {"bogus": 1}, ctx)
	check(g.error.contains("Unknown value"), "bad expression reported")
	completed = true

func test_scaled_damage_and_conditions():
	var g = make_game()
	runner.put(g, 0, "base:recruit")
	runner.put(g, 0, "base:recruit")
	runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:colossus")
	runner.run_effect(g, {"op": "damage", "target": "strongest_enemy", "amount": {"count": "allies"}})
	check(foe["damage"] == 2, "3 damage scaled by allies, minus Tough")
	runner.run_effect(g, {"op": "draw", "amount": 1, "conditions": [{"type": "compare", "left": {"count": "allies"}, "op": ">", "right": 5}]})
	check(g.players[0]["hand"].is_empty(), "condition blocked effect")
	runner.run_effect(g, {"op": "draw", "amount": 1, "conditions": [{"type": "not", "condition": {"type": "round_at_least", "value": 5}}]})
	check(g.players[0]["hand"].size() == 1, "not-condition passed")
	completed = true

func test_nested_and_random_effects_are_bounded():
	var g = make_game()
	runner.run_effect(g, {"op": "repeat", "times": 3, "effects": [{"op": "summon", "card": "base:recruit"}]})
	check(g.players[0]["board"].size() == 3, "repeat 3")
	runner.run_effect(g, {"op": "repeat", "times": 1000, "effects": [{"op": "draw", "amount": 0}]})
	check(g.error == "", "repeat is capped quietly")
	runner.run_effect(g, {"op": "choose_random", "options": [[{"op": "gain_spell_mana", "amount": 1}], [{"op": "gain_spell_mana", "amount": 2}]]})
	check(g.players[0]["spell_mana"] in [1, 2], "one random branch ran")
	completed = true

func test_silence_recall_transform_revive_obliterate():
	var g = make_game()
	var m = runner.put(g, 1, "base:mourner")
	runner.run_effect(g, {"op": "silence", "target": "chosen"}, {"target": m["uid"]})
	m["doomed"] = true
	g._check_deaths()
	g._resolve_events()
	check(g.players[1]["board"].is_empty(), "silenced Mourner summoned nothing")
	check(g.players[1]["dead"] == ["base:mourner"], "death recorded")
	var u = runner.put(g, 0, "base:recruit")
	u["power"] += 2
	runner.run_effect(g, {"op": "transform", "target": "chosen", "card": "base:brute"}, {"target": u["uid"]})
	check(u["card"] == "base:brute" and g.power_of(u) == 6 and g.has_kw(u, "overwhelm"), "transform keeps buffs")
	runner.run_effect(g, {"op": "recall", "target": "chosen"}, {"target": u["uid"]})
	check(g.players[0]["board"].is_empty() and g.players[0]["hand"] == ["base:brute"], "recalled")
	var v = runner.put(g, 0, "base:mourner")
	runner.run_effect(g, {"op": "obliterate", "target": "chosen"}, {"target": v["uid"]})
	check(g.players[0]["board"].is_empty() and g.players[0]["dead"].is_empty(), "obliterate skips death")
	g.players[0]["dead"] = ["base:troll", "base:leech"]
	runner.run_effect(g, {"op": "revive", "count": 1})
	check(g.players[0]["board"].size() == 1 and g.players[0]["board"][0]["card"] == "base:leech", "revived newest")
	completed = true

func test_broadcast_triggers_reach_units_and_relics():
	var g = make_game()
	runner.put(g, 0, "base:blood_tithe")
	var t = runner.put(g, 0, "base:troll")
	var enemy_before = g.players[1]["nexus"]
	runner.run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": t["uid"]})
	check(g.players[1]["nexus"] == enemy_before - 1, "unit heard ally_survives_damage")
	check(g.players[0]["persist"]["counters"].get("blood_tithes", 0) == 1, "adventure counter")
	completed = true

func test_alternative_victory_by_kills():
	var g = make_game()
	var sable = runner.put(g, 0, "base:sable")
	sable["power"] = 20
	sable["health"] = 50
	for i in range(4):
		g.phase = "main"
		g.priority = 0
		g.players[0]["attack_token"] = true
		var foe = runner.put(g, 1, "base:recruit")
		runner.fight(g, sable, foe, true)
		if g.phase == "over":
			break
	check(g.phase == "over" and g.winner == 0, "fourth kill wins")
	check(g.players[0]["counters"]["vow_kills"] == 4, "kills counted")
	completed = true

func test_mill_and_deck_out():
	var g = make_game()
	g.players[1]["deck"] = ["base:recruit", "base:recruit"]
	g.players[0]["hand"] = ["base:memory_thief"]
	runner.play_on(g)
	g.apply({"type": "pass", "player": 1})
	check(g.players[1]["deck"].is_empty(), "enemy deck milled")
	runner.end_round(g)
	check(g.phase == "over" and g.winner == 0, "enemy decks out at next draw")
	completed = true

func test_time_shards_scale():
	var g = make_game()
	var before = g.players[1]["nexus"]
	for i in range(3):
		var l = g.place_landmark(0, "base:ticking_shard")
		g.advance_countdown(l, 1)
		g._resolve_events()
	check(before - g.players[1]["nexus"] == 2 + 3 + 4, "each shard hits harder")
	completed = true

func test_new_keywords():
	var g = make_game()
	var deep = runner.put(g, 0, "base:abyss_lurker")
	g.players[0]["deck"] = g.players[0]["deck"].slice(0, 20)
	check(g.power_of(deep) == 3, "no Deep bonus with 20 cards")
	g.players[0]["deck"] = g.players[0]["deck"].slice(0, 15)
	check(g.power_of(deep) == 6 and g.health_of(deep) == 7, "Deep bonus at 15")
	g.players[0]["spell_mana"] = 0
	var novice = g.summon(0, "base:star_novice")
	check(g.players[0]["spell_mana"] == 1, "Attune")
	var guard = runner.put(g, 0, "base:temple_guard")
	guard["doomed"] = true
	g._check_deaths()
	check(novice["power_temp"] == 1, "Hallowed buffs allies")
	g.players[0]["hand"] = ["base:ward", "base:ward"]
	runner.play_on(g, novice["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.power_of(novice) == 3 and novice["health"] == 2, "Fated +1|+1 once")
	g.players[1]["hand"] = []
	var ram = runner.put(g, 0, "base:ram_charger")
	var before = g.players[1]["nexus"]
	g.phase = "main"
	g.priority = 0
	g.players[0]["attack_token"] = true
	runner.fight(g, ram)
	check(before - g.players[1]["nexus"] == 4, "Impact adds 1")
	completed = true

func test_per_adventure_restriction_persists():
	var g = make_game()
	var once = {"id": "t", "abilities": [{"trigger": "round_start", "restriction": {"per_adventure": 1}, "effects": [{"op": "draw", "amount": 1}]}]}
	db.powers["base:test_once"] = once
	g.players[0]["powers"] = ["base:test_once"]
	var hand = g.players[0]["hand"].size()
	runner.end_round(g)
	runner.end_round(g)
	check(g.players[0]["hand"].size() == hand + 2 + 1, "fired once over two rounds (+2 normal draws)")
	var g2 = Combat.new(db, 3)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g2.setup({"player": {"cards": filler, "powers": ["base:test_once"], "persist": g.players[0]["persist"]}, "enemy": {"cards": filler}})
	g2.apply({"type": "mulligan", "player": 0, "indices": []})
	g2.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g2.players[0]["hand"].size() == 5, "not again in the next battle")
	db.powers.erase("base:test_once")
	completed = true

func test_showcase_ai_games_finish():
	var wins = [0, 0, 0]
	for s in range(1, 41):
		var g = runner.simulate(s, "base:enc_showcase")
		check(g.phase == "over" and g.error == "", "showcase seed %d finishes: %s" % [s, g.error])
		if g.phase == "over":
			wins[g.winner] += 1
	print("  showcase AI results (player, enemy, draw): ", wins)
	completed = true
