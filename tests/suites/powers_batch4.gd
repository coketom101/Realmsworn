extends "res://tests/suite.gd"
# Adventure powers batch 4 (2026-12-07, Thomas's power directions 3 and 6; tools/powers_batch4.py): standing rules
# (Game Start Everywhere buffs, keyword rules, arrival triggers) and powers built on chance.


func _game(powers, seed_value = 11):
	var d = runner.bundled_db()
	var g = Combat.new(d, seed_value)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _fire(g, p, trigger, info):
	g._broadcast(p, trigger, info)
	g._resolve_events()

func test_batch_loads():
	var d = runner.bundled_db()
	for id in ["base:power_keen_edges", "base:power_heavy_air", "base:power_wild_gift", "base:power_all_or_nothing",
			"base:power_glass_winter", "base:power_mirror_coin", "base:power_shifting_sands", "base:power_fickle_tailor"]:
		check(d.powers.has(id), "%s loads" % id)
	completed = true

func test_keen_edges_reaches_later_units():
	var g = _game(["base:power_keen_edges"])
	var u = g.summon(0, "base:recruit")
	var plain = g.card("base:recruit")
	check(g.power_of(u) == int(plain["power"]) + 1 and g.health_of(u) == int(plain["health"]) + 1,
		"a unit summoned after Game Start has +1|+1 (%d|%d)" % [g.power_of(u), g.health_of(u)])
	completed = true

func test_heavy_air_weakens_enemy_arrivals():
	var g = _game(["base:power_heavy_air"])
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 5
	var before = g.power_of(foe)
	_fire(g, 0, "enemy_plays", {"event_unit": foe["uid"], "event_card": "base:recruit"})
	check(g.power_of(foe) == before - 1, "an enemy unit arrives with -1 Power")
	completed = true

func test_wild_gift_grants_one_keyword():
	var g = _game(["base:power_wild_gift"])
	var u = g.summon(0, "base:recruit")
	_fire(g, 0, "ally_summoned", {"event_unit": u["uid"], "event_card": u["card"]})
	var got = 0
	for k in ["tough", "elusive", "challenger", "quick_attack", "lifesteal"]:
		if g.has_kw(u, k):
			got += 1
	check(got >= 1, "a summoned ally gains one of the five keywords (%d)" % got)
	completed = true

func test_all_or_nothing_doubles_or_shields():
	var doubled = 0
	var shielded = 0
	for s in range(12):
		var g = _game(["base:power_all_or_nothing"], 100 + s)
		var u = g.summon(0, "base:recruit")
		u["power"] = 4
		_fire(g, 0, "ally_attacks", {"event_unit": u["uid"]})
		if g.power_of(u) == 8:
			doubled += 1
		if g.has_kw(u, "barrier"):
			shielded += 1
	check(doubled > 0 and shielded > 0 and doubled + shielded == 12, "both sides of the coin come up (%d doubled, %d Barrier)" % [doubled, shielded])
	completed = true

func test_glass_winter_shatters_frostbitten():
	var g = _game(["base:power_glass_winter"])
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 9
	foe["frozen"] = true
	g.damage_unit(foe, 1, true)
	g._check_deaths()
	check(not g.players[1]["board"].has(foe), "a Frostbitten enemy dealt 1 damage dies")
	completed = true
