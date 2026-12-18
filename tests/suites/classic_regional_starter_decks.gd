extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.egional starter decks

func test_starter_decks_use_their_region():
	# tools/starter_decks_regional.py swaps generic filler in every base starter for cards of the champion's region.
	var reworked = 0
	for cid in db.champions:
		if not cid.begins_with("base:"):
			continue
		var ch = db.champions[cid]
		var cards = db.decks[ch["starter_deck"]]["cards"]
		var own = 0
		for id in cards:
			var r = str(db.cards[id].get("region", ""))
			check(r == "" or r == ch["region"], "%s starter: %s is from its own region" % [cid, id])
			if r == ch["region"]:
				own += int(cards[id])
		if own >= 2:
			reworked += 1
	check(reworked >= 38, "starter decks with regional cards: %d" % reworked)
	check(db.decks["base:starter_veyra"]["cards"].get("base:veincut_initiate", 0) == 3, "Veyra's starter plays Vein-Cut Initiates")
	check(not db.decks["base:starter_veyra"]["cards"].has("base:recruit"), "and no longer plays Ashen Recruits")
	completed = true
