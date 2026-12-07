extends "res://tests/suite.gd"
# Engine words for the 63 new champions (2026-12-07): base keyword Rampage, position targets (neighbours,
# event_neighbours, chosen_neighbours, leftmost/rightmost/centre ally), count strong_allies, condition
# event_card_region, value region_count, counters played_<region> and nexus_strikes_round.
const Effects = preload("res://src/engine/effects.gd")

func _game(rules = 4):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _row(g, n):
	var ids = []
	for i in range(n):
		ids.append(runner.put(g, 0, "base:recruit")["uid"])
	return ids

func test_position_targets():
	var g = _game()
	var ids = _row(g, 5)
	var ctx = {"player": 0, "source": ids[2]}
	check(Effects.targets(g, "neighbours", ctx) == [ids[1], ids[3]], "neighbours are the units either side")
	check(Effects.targets(g, "neighbours", {"player": 0, "source": ids[0]}) == [ids[1]], "the leftmost unit has one neighbour")
	check(Effects.targets(g, "event_neighbours", {"player": 0, "event_unit": ids[4]}) == [ids[3]], "event_neighbours")
	check(Effects.targets(g, "chosen_neighbours", {"player": 0, "target": ids[1]}) == [ids[0], ids[2]], "chosen_neighbours")
	check(Effects.targets(g, "leftmost_ally", ctx) == [ids[0]], "leftmost ally")
	check(Effects.targets(g, "rightmost_ally", ctx) == [ids[4]], "rightmost ally")
	check(Effects.targets(g, "centre_ally", ctx) == [ids[2]], "centre ally of five")
	check(Effects.targets(g, "centre_ally", {"player": 1}).is_empty(), "no centre on an empty board")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_strong_allies_and_region_count():
	var g = _game()
	var ids = _row(g, 3)
	check(Effects.count(g, "strong_allies", 0) == 0, "no strong allies yet")
	g.find_unit(ids[0])["power"] = 6
	check(Effects.count(g, "strong_allies", 0) == 1, "a 6-Power ally counts")
	var region = ""
	for id in db.content_card_ids():
		var card = db.cards[id]
		if card.get("type", "") == "unit" and str(card.get("region", "")) != "":
			region = str(card["region"])
			runner.put(g, 0, id)
			g.players[0]["hand"] = [id, id]
			break
	check(region != "", "found a unit that prints a region")
	check(Effects.value(g, {"region_count": region}, {"player": 0}) >= 1, "region_count on the board")
	check(Effects.value(g, {"region_count": region, "in": "hand"}, {"player": 0}) == 2, "region_count in hand")
	completed = true

func test_event_card_region_and_played_counter():
	var g = _game()
	var rid = ""
	for id in db.content_card_ids():
		var card = db.cards[id]
		if card.get("type", "") == "unit" and int(card.get("cost", 9)) <= 3 and str(card.get("region", "")) != "" and card.get("abilities", []).is_empty():
			rid = id
			break
	check(rid != "", "found a cheap regional unit")
	var region = str(db.cards[rid]["region"])
	check(Effects.condition(g, {"type": "event_card_region", "region": region}, {"player": 0, "event_card": rid}), "the event card prints the region")
	check(not Effects.condition(g, {"type": "event_card_region", "region": "Nowhere"}, {"player": 0, "event_card": rid}), "another region does not match")
	g.players[0]["hand"] = [rid]
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played the regional unit")
	var key = Combat.region_counter(region)
	check(int(g.players[0]["counters"].get(key, 0)) == 1, "played_<region> counted: %s" % key)
	completed = true

func test_rampage_spills_to_strongest_other_enemy():
	var g = _game()
	var att = runner.put(g, 0, "base:recruit")
	att["power"] = 8
	att["keywords"] = att.get("keywords", []) + ["rampage"]
	var blocker = runner.put(g, 1, "base:recruit")
	blocker["health"] = 2
	var small = runner.put(g, 1, "base:recruit")
	small["health"] = 9
	small["power"] = 1
	var big = runner.put(g, 1, "base:recruit")
	big["health"] = 3
	big["power"] = 5
	var nexus = g.players[1]["nexus"]
	g.priority = 0
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": att["uid"]}]}), "attack")
	check(g.apply({"type": "block", "player": 1, "blocks": {str(att["uid"]): blocker["uid"]}}), "block")
	if g.phase == "combat_response":
		g.apply({"type": "pass", "player": 0})
	check(g.find_unit(blocker["uid"]) == null, "the blocker died")
	check(g.find_unit(big["uid"]) == null, "the strongest other enemy took the spill and died")
	check(g.find_unit(small["uid"]) != null and int(small.get("damage", 0)) == 0, "the weaker enemy was untouched")
	check(g.players[1]["nexus"] == nexus, "without Overwhelm nothing reaches the Nexus")
	check(int(g.players[0]["counters"].get("rampage_damage", 0)) == 3, "rampage_damage counted the spill: %s" % g.players[0]["counters"].get("rampage_damage", 0))
	completed = true

func test_nexus_strikes_round_resets():
	var g = _game()
	var a = runner.put(g, 0, "base:recruit")
	g.priority = 0
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}]}), "attack")
	check(g.apply({"type": "block", "player": 1, "blocks": {}}), "no block")
	if g.phase == "combat_response":
		g.apply({"type": "pass", "player": 0})
	check(int(g.players[0]["counters"].get("nexus_strikes_round", 0)) == 1, "a Nexus strike this round")
	g._start_round()
	check(int(g.players[0]["counters"].get("nexus_strikes_round", 0)) == 0, "reset at Round Start")
	completed = true
