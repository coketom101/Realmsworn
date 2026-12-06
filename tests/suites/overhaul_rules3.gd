extends "res://tests/suite.gd"
# Overhaul Phase 1, part 3 (2026-12-06): keyword rules. Relics, powers and items twist how keywords work for one side
# with the op keyword_rule ({"keyword", "rule", "amount", "on": "allies"|"enemies"}); the engine-run keywords read it.
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")

func _card(id, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": 2, "power": 2, "health": 3, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func _rule(g, p, kw, rule, amount, on = "allies"):
	Effects.run_list(g, [{"op": "keyword_rule", "keyword": kw, "rule": rule, "amount": amount, "on": on}], {"player": p, "source": -1})

func test_corrupted_hurts_more_for_the_side_with_the_rule():
	var g = make_game()
	var foe = runner.put(g, 1, _card("t:big", {"health": 9, "keywords": ["corrupted"]}))
	_rule(g, 0, "corrupted", "damage", 1, "enemies")
	g._start_round()
	check(foe["damage"] == 2, "Corrupted enemy took 2 at Round Start: " + str(foe["damage"]))
	var mine = runner.put(g, 0, _card("t:big2", {"health": 9, "keywords": ["corrupted"]}))
	g._start_round()
	check(mine["damage"] == 1, "my own Corrupted unit still takes 1 (the rule is on enemies)")
	completed = true

func test_impact_tough_fury_lifesteal_gloom():
	var g = make_game()
	_rule(g, 0, "impact", "damage", 2)
	_rule(g, 0, "fury", "power", 1)
	_rule(g, 0, "lifesteal", "extra", 1)
	_rule(g, 0, "gloom", "threshold", 5)
	_rule(g, 0, "gloom", "power", 1)
	_rule(g, 1, "tough", "amount", 1)
	var gl = runner.put(g, 0, _card("t:gloomy", {"keywords": ["gloom"]}))
	g.players[0]["nexus"] = 14
	check(g.power_of(gl) == 2 + 3, "Gloom works at 15 or less and gives +3: " + str(g.power_of(gl)))
	g.players[0]["nexus"] = 16
	check(g.power_of(gl) == 2, "not above 15")
	var tough = runner.put(g, 1, _card("t:tough", {"health": 5, "keywords": ["tough"]}))
	g.damage_unit(tough, 3, true)
	check(tough["damage"] == 1, "the enemy's Tough rule takes 2 off: " + str(tough["damage"]))
	var before = g.players[0]["nexus"]
	g._lifesteal(_card_unit(g, "t:leech", ["lifesteal"]), 2)
	check(g.players[0]["nexus"] == before + 3, "Lifesteal heals 1 more")
	completed = true

func _card_unit(g, id, kws):
	return runner.put(g, 0, _card(id, {"keywords": kws}))

func test_impact_rule_hits_the_nexus_harder():
	var g = make_game()
	_rule(g, 0, "impact", "damage", 2)
	var a = runner.put(g, 0, _card("t:impactor", {"power": 1, "keywords": ["impact"]}))
	g.players[0]["attack_token"] = true
	var before = g.players[1]["nexus"]
	runner.fight(g, a)
	check(g.players[1]["nexus"] == before - 1 - 3, "1 strike + Impact 1+2: %d -> %d" % [before, g.players[1]["nexus"]])
	completed = true

func test_stacks_and_spells():
	var g = make_game()
	_rule(g, 0, "wither", "stacks", 1, "enemies")
	var foe = runner.put(g, 1, _card("t:target", {"power": 5, "health": 9}))
	g.add_stacks(foe, "wither", 1)
	check(g.stacks_of(foe, "wither") == 2, "each Wither given to an enemy brings one more")
	_rule(g, 0, "spells", "damage", 1)
	var bolt = _card("t:bolt", {"type": "spell", "speed": "burst", "cost": 0, "target": "enemy_unit", "effects": [{"op": "damage", "target": "chosen", "amount": 2}]})
	g.players[0]["hand"] = [bolt]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "cast")
	check(foe["damage"] == 3, "your spells deal 1 more: " + str(foe["damage"]))
	completed = true

func test_frostbite_and_stun_rules():
	var g = make_game()
	_rule(g, 0, "frostbite", "damage", 2, "enemies")
	var foe = runner.put(g, 1, _card("t:chilled", {"health": 9}))
	Effects.run_list(g, [{"op": "frostbite", "target": "all_enemies"}], {"player": 0, "source": -1})
	check(foe["frozen"] and foe["damage"] == 2, "Frostbite also deals 2")
	completed = true

func test_validator_checks_rule_names():
	var v = Validator.new(db)
	var relic_like = {"id": "t:c", "name": "C", "type": "spell", "speed": "burst", "cost": 0, "text": "",
		"effects": [{"op": "keyword_rule", "keyword": "corrupted", "rule": "damage", "amount": 1, "on": "enemies"}]}
	check(v.validate("cards", relic_like).is_empty(), "a known rule is fine: " + str(v.validate("cards", relic_like)))
	relic_like["effects"][0]["rule"] = "explode"
	check(not v.validate("cards", relic_like).is_empty(), "an unknown rule is refused")
	relic_like["effects"][0]["keyword"] = "wither"
	relic_like["effects"][0]["rule"] = "stacks"
	check(v.validate("cards", relic_like).is_empty(), "any keyword takes stacks")
	completed = true
