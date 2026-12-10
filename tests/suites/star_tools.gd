extends "res://tests/suite.gd"
# 2-star tools (uniqueness report direction 4, 2026-12-10; tools/star_tools.py): a 2-star that made one card at Game
# Start now makes it every Round Start, and when you already hold it (or have it on the board) that copy gets better
# instead of a second one arriving. Engine: create/summon improve_cost, improve_power, improve_health.
const Effects = preload("res://src/engine/effects.gd")


func _game(powers = [], seed_value = 7):
	var d = runner.bundled_db()
	var g = Combat.new(d, seed_value)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _held(g, card):
	var out = []
	for id in g.players[0]["hand"]:
		if g.db.base_of(id) == card:
			out.append(id)
	return out

func test_create_improves_the_held_spell():
	var g = _game()
	var eff = {"op": "create", "card": "base:rummage", "improve_cost": -1}
	var size = g.players[0]["hand"].size()
	Effects.run(g, eff, {"player": 0, "source": -1})
	check(_held(g, "base:rummage").size() == 1, "the first time makes the card")
	var cost = int(g.card(_held(g, "base:rummage")[0])["cost"])
	Effects.run(g, eff, {"player": 0, "source": -1})
	check(_held(g, "base:rummage").size() == 1 and g.players[0]["hand"].size() == size + 1, "no second copy arrives")
	var now = int(g.card(_held(g, "base:rummage")[0])["cost"])
	check(now == max(0, cost - 1), "the held copy costs 1 less (%d -> %d)" % [cost, now])
	for i in range(cost + 2):
		Effects.run(g, eff, {"player": 0, "source": -1})
	check(int(g.card(_held(g, "base:rummage")[0])["cost"]) == 0, "the cost stops at 0")
	check(_held(g, "base:rummage").size() == 1, "still one copy")
	completed = true

func test_create_grows_a_held_unit():
	var g = _game()
	var eff = {"op": "create", "card": "base:recruit", "improve_power": 1, "improve_health": 1}
	g.players[0]["hand"].clear()
	Effects.run(g, eff, {"player": 0, "source": -1})
	var before = g.card(g.players[0]["hand"][0])
	Effects.run(g, eff, {"player": 0, "source": -1})
	check(g.players[0]["hand"].size() == 1, "one Recruit in hand")
	var after = g.card(g.players[0]["hand"][0])
	check(int(after["power"]) == int(before["power"]) + 1 and int(after["health"]) == int(before["health"]) + 1,
		"the held unit gets +1|+1")
	completed = true

func test_plain_create_still_stacks():
	var g = _game()
	g.players[0]["hand"].clear()
	for i in range(2):
		Effects.run(g, {"op": "create", "card": "base:rummage"}, {"player": 0, "source": -1})
	check(_held(g, "base:rummage").size() == 2, "without improve_* every create adds a copy")
	completed = true

func test_summon_grows_the_one_on_the_board():
	var g = _game()
	var eff = {"op": "summon", "card": "base:lab_drone", "improve_power": 1, "improve_health": 1}
	Effects.run(g, eff, {"player": 0, "source": -1})
	var drones = g.players[0]["board"].filter(func(u): return g.db.base_of(u["card"]) == "base:lab_drone")
	check(drones.size() == 1, "the first time summons it")
	var p0 = g.power_of(drones[0])
	Effects.run(g, eff, {"player": 0, "source": -1})
	drones = g.players[0]["board"].filter(func(u): return g.db.base_of(u["card"]) == "base:lab_drone")
	check(drones.size() == 1, "no second one is summoned")
	check(g.power_of(drones[0]) == p0 + 1, "the one on the board gets +1|+0 power (%d -> %d)" % [p0, g.power_of(drones[0])])
	completed = true

func test_star_2s_use_the_tools():
	# Every rewritten 2-star keeps its mana gem and makes its card at Round Start with an improvement.
	var d = runner.bundled_db()
	var tools = 0
	for pid in ["base:star_skarn_2", "base:star_hessa_2", "base:star_specimen_v_2", "base:star_tova_2"]:
		var p = d.powers.get(pid, {})
		check(not p.is_empty(), pid + " exists")
		var gem = false
		var made = false
		for a in p.get("abilities", []):
			for e in a.get("effects", []):
				if e.get("op") == "gain_gem" and a.get("trigger") == "game_start":
					gem = true
				if e.get("op") in ["create", "summon"] and a.get("trigger") == "round_start" and \
						(e.has("improve_cost") or e.has("improve_power")):
					made = true
		check(gem and made, pid + ": Game Start gem, Round Start tool")
		if made:
			tools += 1
	check(tools == 4, "four sample 2-stars are tools")
	completed = true
