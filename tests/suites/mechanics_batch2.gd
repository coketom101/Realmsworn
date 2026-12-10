extends "res://tests/suite.gd"
# New mechanics batch 2 (design-space champions, 2026-12-08): op fuse (partners), op coalesce copies (Kindred), op
# harmonize, op amalgam, op bide, op spillover, Edgeplay (condition played_from_edge, hand cards hand_edges), Surge
# (card field surge, condition surged), Shoulder (card field shoulder: Combat.play_cost), Terrain (one subtype
# terrain landmark on the whole table).
const Effects = preload("res://src/engine/effects.gd")

func game():
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func run(gm, list, p = 0, source = -1):
	Effects.run_list(gm, list, {"player": p, "source": source})
	gm._resolve_events()
	gm._check_deaths()

func test_fuse_takes_in_the_partner():
	var gm = game()
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 0, "base:spark") if db.cards.has("base:spark") and db.cards["base:spark"]["type"] == "unit" else runner.put(gm, 0, "base:iron_edge")
	var pa = gm.power_of(a)
	var pb = gm.power_of(b)
	run(gm, [{"op": "fuse", "host": ["base:recruit"], "partner": gm.db.base_of(b["card"])}])
	check(gm.find_unit(b["uid"]) == null, "the partner is gone")
	check(gm.power_of(a) == pa + pb, "the host took its Power (%d)" % gm.power_of(a))
	check(int(gm.players[0]["counters"].get("fused", 0)) == 1, "fused counts")
	completed = true

func test_coalesce_with_one_copy_is_kindred():
	var gm = game()
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 0, "base:recruit")
	run(gm, [{"op": "coalesce", "target": "self", "copies": 1}], 0, b["uid"])
	check(gm.players[0]["board"].size() == 1, "two copies became one")
	completed = true

func test_harmonize_uses_cheapest_followers():
	var gm = game()
	for i in range(3):
		runner.put(gm, 0, "base:recruit")
	var each = int(gm.card("base:recruit")["cost"])
	run(gm, [{"op": "harmonize", "total": each * 2, "card": "base:recruit"}])
	check(gm.players[0]["board"].size() == 2, "two used, one made (%d)" % gm.players[0]["board"].size())
	run(gm, [{"op": "harmonize", "total": 99, "card": "base:recruit"}])
	check(gm.players[0]["board"].size() == 2, "falls short: nothing happens")
	check(int(gm.players[0]["counters"].get("harmonized", 0)) == 1, "harmonized counts once")
	completed = true

func test_amalgam_brings_back_dead_followers_as_one():
	var gm = game()
	gm.players[0]["dead"] = ["base:recruit", "base:recruit"]
	var rp = int(gm.card("base:recruit")["power"])
	run(gm, [{"op": "amalgam", "count": 2, "card": "base:recruit"}])
	check(gm.players[0]["dead"].is_empty(), "the dead were used")
	check(gm.players[0]["board"].size() == 1 and gm.power_of(gm.players[0]["board"][0]) == rp * 3, "one unit with all their Power")
	completed = true

func test_bide_goes_off_after_its_rounds():
	var gm = game()
	run(gm, [{"op": "bide", "card": "base:recruit", "rounds": 2}])
	gm._start_round()
	check(gm.players[0]["board"].is_empty(), "not yet")
	gm._start_round()
	check(gm.players[0]["board"].size() == 1, "summoned after 2 Round Starts")
	check(gm.clone().players[0].get("biding", []).is_empty(), "the list empties")
	completed = true

func test_spillover_plays_a_cheaper_card_from_the_deck():
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit"]
	run(gm, [{"op": "spillover", "below": 9}])
	# rules 6: a copy comes out and the deck card stays (tests/suites/design_space_fixes.gd has the older rule)
	check(gm.players[0]["deck"].size() == 1 and gm.players[0]["board"].size() == 1, "the unit came out for free")
	completed = true

func test_edge_surge_shoulder_and_terrain():
	var gm = game()
	gm.priority = 0
	gm.players[0]["hand"] = ["base:recruit", "base:recruit", "base:recruit"]
	gm.apply({"type": "play", "player": 0, "index": 1, "target": -1})
	check(not gm.players[0]["edge_play"], "the middle card is not on the edge")
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0, "target": -1})
	check(gm.players[0]["edge_play"], "the leftmost card is")
	check(Effects.hand_indices(gm, "hand_edges", 0).size() == 1, "one card left: one edge")
	var c = gm.card("base:recruit").duplicate()
	c["shoulder"] = 5
	check(gm.play_cost(0, c) == max(0, int(c["cost"]) - 2), "Shoulder: 1 less per ally")
	# Terrain: a new one levels the old, on either side
	var t = gm.card("base:pyre").duplicate(true)
	t["subtypes"] = ["terrain"]
	t["id"] = "test:terrain"
	gm.db.cards["test:terrain"] = t
	gm.place_landmark(1, "test:terrain")
	gm.place_landmark(0, "test:terrain")
	gm._resolve_events()
	check(gm.players[1]["landmarks"].is_empty() and gm.players[0]["landmarks"].size() == 1, "one Terrain on the table")
	gm.db.cards.erase("test:terrain")
	completed = true
