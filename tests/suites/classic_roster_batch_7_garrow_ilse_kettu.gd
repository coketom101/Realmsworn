extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 7: Garrow, Ilse, Kettu

func test_batch7_roster_is_complete():
	var sizes = {"garrow": 30, "ilse": 27, "kettu": 27}
	for key in sizes:
		var champ = db.champions.get("base:champ_" + key, {})
		check(not champ.is_empty(), "champion " + key)
		check(db.decks.has(champ.get("starter_deck", "")) and db.relics.has(champ.get("signature_relic", "")), key + " has a starter deck and relic")
		var total = 0
		for id in db.decks[champ["starter_deck"]]["cards"]:
			total += db.decks[champ["starter_deck"]]["cards"][id]
		check(total >= 18 and total <= 23, "%s starter deck has about 20 cards: %d" % [key, total])
		var card = db.cards[champ["card"]]
		check(db.cards.has(card["level_up"]["into"]) and card.has("art"), key + " levels up and has art")
		for adv in db.adventures.values():
			check(adv["champions"].has(champ["id"]), key + " can start " + adv["id"])
		var stars = db.powers.values().filter(func(p): return p.get("kind", "") == "star_power" and not p.has("star_set") and p.get("champion", "") == champ["id"])
		check(stars.size() == 6, key + " has 6 star powers")
		var cons = db.constellations.get("base:const_" + key, {})
		var s4 = cons.get("nodes", []).filter(func(n): return n["id"] == "s4")
		check(s4.size() == 1 and s4[0]["effect"].has("items"), key + ": star 4 gives the champion an item")
		var l20 = champ["level_rewards"].filter(func(r): return r["level"] == 20)
		check(l20.size() == 1 and db.cards.has(l20[0]["reward"]["items"][0]["card"]), key + ": level 20 puts an item on a unique card")
	completed = true

func test_garrow_grows_while_alone():
	var gm = make_game()
	var garrow = runner.put(gm, 0, "base:garrow")
	runner.end_round(gm)
	check(gm.power_of(garrow) == 6 and gm.health_of(garrow) == 8, "alone at Round Start: +1|+1")
	check(gm.players[0]["counters"].get("vigil", 0) == 1, "1 Vigil")
	var mate = runner.put(gm, 0, "base:recruit")
	runner.end_round(gm)
	check(gm.power_of(garrow) == 6 and gm.players[0]["counters"].get("vigil", 0) == 1, "not alone: nothing")
	gm.players[0]["board"].erase(mate)
	gm.players[0]["counters"]["vigil"] = 2
	runner.end_round(gm)
	check(garrow["card"] == "base:garrow_2", "Garrow levels at 3 Vigil")
	runner.end_round(gm)
	check(gm.has_kw(garrow, "barrier") and gm.has_kw(garrow, "overwhelm"), "levelled and alone: Barrier this round, Overwhelm")
	# Cairn Oath: permanent only while alone
	var g2 = make_game()
	var lone = runner.put(g2, 0, "base:garrow")
	g2.players[0]["hand"] = ["base:cairn_oath"]
	g2.priority = 0
	check(runner.play_on(g2, lone["uid"]), "Cairn Oath on a lone Garrow")
	var other = runner.put(g2, 0, "base:recruit")
	g2.players[0]["hand"] = ["base:cairn_oath"]
	g2.priority = 0
	runner.play_on(g2, other["uid"])
	check(g2.power_of(lone) == 7 and g2.power_of(other) == 4, "both +2 this round")
	g2.players[0]["board"].erase(other)
	runner.end_round(g2)
	check(g2.power_of(lone) == 8, "the lone one keeps it (+2, then +1 at Round Start): " + str(g2.power_of(lone)))
	# Pass Collapse: 3 with no other ally, 2 with company
	var g3 = make_game()
	var foe = runner.put(g3, 1, "base:troll")
	g3.players[0]["hand"] = ["base:pass_collapse"]
	g3.priority = 0
	runner.play_on(g3)
	g3.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 3, "no allies: 3 damage")
	runner.put(g3, 0, "base:recruit")
	runner.put(g3, 0, "base:recruit")
	g3.players[0]["hand"] = ["base:pass_collapse"]
	g3.priority = 0
	runner.play_on(g3)
	g3.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 5 or g3.find_unit(foe["uid"]) == null, "two allies: 2 more")
	# Summit Horn draws Garrow from the deck
	var g4 = make_game()
	g4.players[0]["deck"].append("base:garrow")
	g4.players[0]["hand"] = ["base:summit_horn"]
	g4.priority = 0
	runner.play_on(g4)
	check(g4.players[0]["hand"] == ["base:garrow"], "Summit Horn draws Garrow: " + str(g4.players[0]["hand"]))
	completed = true

func test_ilse_first_light():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:ilse"]
	gm.priority = 0
	check(runner.play_on(gm), "Ilse played first")
	var ilse = gm.players[0]["board"][0]
	check(gm.power_of(ilse) == 4 and gm.players[0]["counters"].get("dawns", 0) == 1, "her own play is the first card: +1|+0 and a Dawn")
	gm.players[0]["hand"] = ["base:matins_novice"]
	gm.priority = 0
	runner.play_on(gm)
	var novice = gm.players[0]["board"][1]
	check(gm.players[0]["counters"].get("dawns", 0) == 1 and gm.power_of(novice) == 2, "second card: no First Light")
	runner.end_round(gm)
	gm.players[0]["hand"] = ["base:matins_novice"]
	gm.priority = 0
	runner.play_on(gm)
	var novice2 = gm.players[0]["board"][2]
	check(gm.power_of(novice2) == 3 and gm.health_of(novice2) == 4, "Matins Novice as the first card: +1|+1")
	check(gm.players[0]["counters"].get("dawns", 0) == 2, "2 Dawns")
	# Sunrise Charge: 4 as the first card, 2 otherwise
	runner.end_round(gm)
	var foe = runner.put(gm, 1, "base:reedback_colossus")
	gm.players[0]["counters"]["dawns"] = 3
	gm.players[0]["hand"] = ["base:sunrise_charge", "base:sunrise_charge"]
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 4, "first: 4 damage, got " + str(foe["damage"]))
	check(ilse["card"] == "base:ilse_2", "Ilse levels at 4 Dawns")
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 6, "second: 2 damage")
	# levelled: the first card each round grants allies +1|+1 this round and draws 1
	runner.end_round(gm)
	var hand_before = gm.players[0]["hand"].size()
	gm.players[0]["hand"].append("base:recruit")
	var idx = gm.players[0]["hand"].size() - 1
	var p_before = gm.power_of(novice)
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": idx, "target": -1}), "a recruit first")
	check(gm.power_of(novice) == p_before + 1 and gm.players[0]["hand"].size() == hand_before + 1, "allies +1|+0 this round and draw 1")
	completed = true

func test_kettu_ramps_into_giants():
	var gm = make_game()
	gm.players[0]["gems"] = 5
	gm.players[0]["mana"] = 5
	gm.players[0]["hand"] = ["base:kettu"]
	gm.priority = 0
	check(runner.play_on(gm), "Kettu played")
	var kettu = gm.players[0]["board"][0]
	check(gm.players[0]["gems"] == 6, "When summoned: +1 gem")
	runner.end_round(gm)
	check(kettu["card"] == "base:kettu", "7 gems: no level-up")
	runner.end_round(gm)
	check(kettu["card"] == "base:kettu", "8 gems: no level-up")
	runner.end_round(gm)
	check(gm.players[0]["gems"] == 9 and kettu["card"] == "base:kettu_2", "9 gems at Round Start: Kettu levels")
	gm.players[0]["hand"] = ["base:colossus", "base:spark"]
	runner.end_round(gm)
	var costs = gm.players[0]["hand"].map(func(id): return gm.card(id)["cost"])
	check(costs.has(6), "levelled: the costliest card costs 1 less: " + str(costs))
	# Deep Rains: a gem and a card
	var g2 = make_game()
	g2.players[0]["gems"] = 4
	g2.players[0]["mana"] = 4
	g2.players[0]["hand"] = ["base:deep_rains"]
	g2.priority = 0
	runner.play_on(g2)
	g2.apply({"type": "pass", "player": 1})
	check(g2.players[0]["gems"] == 5 and g2.players[0]["hand"].size() == 1, "Deep Rains: +1 gem, draw 1")
	# Barrowback Titan and Quake Stride
	var g3 = make_game()
	var foe = runner.put(g3, 1, "base:reedback_colossus")
	g3.players[0]["hand"] = ["base:barrowback_titan"]
	g3.priority = 0
	runner.play_on(g3)
	check(foe["damage"] == 2, "the Titan deals 2 to all enemies")
	g3.players[0]["mana"] = 10
	g3.players[0]["hand"] = ["base:quake_stride"]
	g3.priority = 0
	runner.play_on(g3)
	g3.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 6, "Quake Stride: half of 9 Power = 4")
	completed = true
