extends "res://tests/suite.gd"
# The weakest champions' own stars (tools/star_dynamic/lifts.py, 2026-12-25): their boards fill, their decks last.

func _battle(powers):
	var g = Combat.new(runner.bundled_db(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}, "rules": Combat.RULES})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["board"].clear()
	return g

func fire(g, p, trigger, info = {}):
	g._fire_powers(p, trigger, info)
	g._resolve_events()
	g._check_deaths()
	g._settle()

func _draw_fortune(g):
	g.players[1]["deck"].insert(0, "beyond:fortune_empty_chair")
	g.draw_card(1)
	g._resolve_events()
	g._settle()

func test_zells_fortunes_never_burn_her_own_deck():
	var g = _battle([])
	var me = g.players[0]
	me["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	me["hand"] = ["base:recruit"]
	_draw_fortune(g)
	check(me["hand"].size() == 2 and me["deck"].size() == 2, "with room in hand the Empty Chair draws 1")
	me["hand"].clear()
	for i in range(10):
		me["hand"].append("base:recruit")
	_draw_fortune(g)
	check(me["hand"].size() == 10 and me["deck"].size() == 2, "with a full hand it leaves the deck alone")
	completed = true

func test_zell_deals_again_when_her_deck_runs_low():
	var g = _battle(["beyond:star_zell_3"])
	var me = g.players[0]
	me["hand"] = []
	me["deck"] = []
	for i in range(20):
		me["deck"].append("base:recruit")
	_draw_fortune(g)
	check(me["deck"].count("beyond:veiled_seer") == 0, "a full deck is left as it is")
	me["deck"] = me["deck"].slice(0, 6)
	_draw_fortune(g)
	check(me["deck"].count("beyond:veiled_seer") + me["hand"].count("beyond:veiled_seer") == 6, "a low one gets 6 Veiled Seers")
	completed = true

func test_quennas_deck_refills_at_round_end():
	var g = _battle(["expansion1:star_quenna_3"])
	var me = g.players[0]
	me["deck"] = ["base:recruit"]
	fire(g, 0, "round_end")
	check(me["deck"].count("expansion1:tracker_hound") == 5, "5 Tracker Hounds join a deck of 8 or fewer")
	var full = me["deck"].duplicate()
	for i in range(9):
		me["deck"].append("base:recruit")
	fire(g, 0, "round_end")
	check(me["deck"].size() == full.size() + 9, "and none a bigger one")
	completed = true

func test_ulla_is_not_alone_for_long():
	var g = _battle(["expansion1:star_ulla_1"])
	fire(g, 0, "round_start")
	var cubs = g.players[0]["board"].filter(func(u): return g.db.base_of(u["card"]) == "expansion1:barrow_cub").size()
	check(cubs == 1, "a Barrow Cub joins each round (%d)" % cubs)
	completed = true

func test_garrow_punishes_a_crowd():
	for crowd in [1, 3]:
		var g = _battle(["base:star_garrow_1"])
		runner.put(g, 0, "base:garrow")
		var foe = null
		for i in range(crowd):
			foe = runner.put(g, 1, "base:recruit")
		foe["power"] = 5
		foe["health"] = 9
		foe["max_health"] = 9
		var before = [g.power_of(foe), foe["health"] - foe.get("damage", 0)]
		fire(g, 0, "enemy_attacks", {"event_unit": foe["uid"]})
		var after = [g.power_of(foe), foe["health"] - foe.get("damage", 0)]
		if crowd == 1:
			check(before == after, "one against one nothing happens: %s %s" % [before, after])
		else:
			check(after[0] == before[0] - 3 and after[1] == before[1] - 3, "outnumbered, an attacker loses 3 Power and 3 Health: %s %s" % [before, after])
	completed = true
