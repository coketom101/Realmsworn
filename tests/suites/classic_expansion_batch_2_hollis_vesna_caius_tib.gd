extends "res://tests/suite.gd"
# E. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.xpansion batch 2: Hollis, Vesna, Caius, Tibbet

func test_batch6_roster_is_complete():
	for key in ["hollis", "vesna", "caius", "tibbet"]:
		var champ = db.champions.get("base:champ_" + key, {})
		check(not champ.is_empty(), "champion " + key)
		check(db.decks.has(champ.get("starter_deck", "")) and db.relics.has(champ.get("signature_relic", "")), key + " has a starter deck and relic")
		var total = 0
		for id in db.decks[champ["starter_deck"]]["cards"]:
			total += db.decks[champ["starter_deck"]]["cards"][id]
		check(total >= 18 and total <= 23, key + " starter deck has about 20 cards: %d" % total)
		var card = db.cards[champ["card"]]
		check(db.cards.has(card["level_up"]["into"]) and card.has("art"), key + " levels up and has art")
		for adv in db.adventures.values():
			check(adv["champions"].has(champ["id"]), key + " can start " + adv["id"])
		var stars = db.powers.values().filter(func(p): return p.get("kind", "") == "star_power" and not p.has("star_set") and p.get("champion", "") == champ["id"])
		check(stars.size() == 6, key + " has 6 star powers")
		check(db.constellations.has("base:const_" + key), key + " has a constellation")
	completed = true

func test_copy_to_hand_copies_the_event_card():
	var gm = make_game()
	runner.put(gm, 0, "base:caius")
	var foe = runner.put(gm, 1, "base:troll")
	# a cheaper hand copy of Glint Dart: the copy comes back plain
	gm.players[0]["hand"] = [gm.db.with_mods("base:glint_dart", -1)]
	gm.priority = 0
	check(runner.play_on(gm, foe["uid"]), "Glint Dart cast")
	check(gm.players[0]["hand"] == ["base:glint_dart"], "Caius: a plain copy comes back to hand: " + str(gm.players[0]["hand"]))
	check(gm.players[0]["counters"].get("refractions", 0) == 1, "1 Refraction")
	gm.priority = 0
	check(runner.play_on(gm, foe["uid"]), "the copy is cast")
	check(gm.players[0]["hand"].is_empty(), "once per round: no second copy")
	# items stay on the copy
	var g2 = make_game()
	runner.put(g2, 0, "base:glassblower")
	var with_item = g2.db.with_item("base:study", "base:item_spark_rune")
	check(with_item != "", "Study takes a Spark Rune")
	g2.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	g2.players[0]["hand"] = [with_item]
	g2.priority = 0
	runner.play_on(g2)
	check(g2.players[0]["hand"].has(with_item), "the copy keeps its items: " + str(g2.players[0]["hand"]))
	# Glassblower: once per battle
	var g3 = make_game()
	runner.put(g3, 0, "base:glassblower")
	var t = runner.put(g3, 1, "base:troll")
	var sizes = []
	for i in range(2):
		g3.players[0]["hand"] = ["base:glint_dart"]
		g3.priority = 0
		runner.play_on(g3, t["uid"])
		sizes.append(g3.players[0]["hand"].size())
	check(sizes == [1, 0], "Glassblower copies once per battle: " + str(sizes))
	completed = true

func test_caius_levels_and_discounts_copies():
	var gm = make_game()
	var caius = runner.put(gm, 0, "base:caius")
	var foe = runner.put(gm, 1, "base:colossus")
	gm.players[0]["counters"]["refractions"] = 2
	gm.players[0]["hand"] = ["base:glint_dart"]
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	check(caius["card"] == "base:caius_2", "Caius levels at 3 Refractions")
	runner.end_round(gm)
	gm.priority = 0
	gm.players[0]["mana"] = 10
	gm.players[0]["hand"] = ["base:spark"]
	runner.play_on(gm, foe["uid"])
	check(gm.players[0]["hand"].size() == 1 and gm.card(gm.players[0]["hand"][0])["cost"] == 0, "levelled: the copy costs 1 less: " + str(gm.players[0]["hand"]))
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	check(gm.players[0]["hand"].size() == 1, "twice per round")
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	check(gm.players[0]["hand"].is_empty(), "not three times")
	completed = true

func test_hollis_builds_with_landmarks():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:hollis"]
	gm.priority = 0
	check(runner.play_on(gm), "Hollis played")
	var hollis = gm.players[0]["board"][0]
	check(gm.players[0]["hand"] == ["base:waymarker_stone"], "When summoned: a Waymarker Stone in hand")
	gm.priority = 0
	check(runner.play_on(gm), "Waymarker Stone played")
	check(gm.players[0]["counters"].get("cornerstones", 0) == 1, "a landmark adds 1 Cornerstone")
	var mate = runner.put(gm, 0, "base:recruit")
	gm.players[0]["hand"] = ["base:foundation_rite"]
	gm.priority = 0
	check(runner.play_on(gm, mate["uid"]), "Foundation Rite")
	check(gm.power_of(mate) == 3 and gm.health_of(mate) == 2, "+1|+1 for the one landmark")
	for id in ["base:beacon_spire", "base:shrine"]:
		gm.players[0]["mana"] = 10
		gm.players[0]["hand"] = [id]
		gm.priority = 0
		runner.play_on(gm)
	check(hollis["card"] == "base:hollis_2", "Hollis levels at 3 Cornerstones")
	var before = gm.power_of(mate)
	gm.players[0]["mana"] = 10
	gm.players[0]["hand"] = ["base:waymarker_stone"]
	gm.priority = 0
	runner.play_on(gm)
	check(gm.power_of(mate) == before + 1, "levelled: a landmark grants all allies +1|+1")
	var marks = gm.players[0]["landmarks"].size() if gm.players[0].has("landmarks") else 4
	var nexus = gm.players[1]["nexus"]
	runner.end_round(gm)
	# Round End: 1 per landmark (Hollis) and 2 from the Beacon Spire
	check(gm.players[1]["nexus"] == nexus - marks - 2, "Round End burns the enemy Nexus by the landmark count: %d -> %d (%d landmarks)" % [nexus, gm.players[1]["nexus"], marks])
	# Mason's Apprentice grows only with a landmark
	var g2 = make_game()
	g2.players[0]["hand"] = ["base:masons_apprentice"]
	g2.priority = 0
	runner.play_on(g2)
	check(g2.power_of(g2.players[0]["board"][0]) == 2, "no landmark: 2|3")
	completed = true

func test_vesna_burns_what_she_discards():
	var gm = make_game()
	var vesna = runner.put(gm, 0, "base:vesna")
	var small = runner.put(gm, 1, "base:recruit")
	var big = runner.put(gm, 1, "base:troll")
	gm.players[0]["hand"] = ["base:burn_the_notes", "base:spark"]
	gm.priority = 0
	check(runner.play_on(gm, big["uid"]), "Burn the Notes")
	gm.apply({"type": "pass", "player": 1})
	check(gm.players[0]["hand"].is_empty() and gm.players[0]["counters"].get("cards_discarded", 0) == 1, "it discards the cheapest card")
	check(gm.find_unit(small["uid"]) == null, "Vesna: the discard deals 1 to the weakest enemy")
	check(big["damage"] == 4, "and the spell deals 4: " + str(big) + str(gm.log_lines.slice(-5)))
	# no card to discard: no damage
	var troll2 = runner.put(gm, 1, "base:troll")
	gm.players[0]["hand"] = ["base:burn_the_notes"]
	gm.priority = 0
	runner.play_on(gm, troll2["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(troll2["damage"] == 0, "nothing to discard: nothing happens")
	# Feed the Flame refills mana and levels Vesna at 5 discards
	gm.players[0]["counters"]["cards_discarded"] = 4
	gm.players[0]["mana"] = 1
	gm.players[0]["hand"] = ["base:feed_the_flame", "base:colossus", "base:spark"]
	gm.priority = 0
	check(runner.play_on(gm), "Feed the Flame")
	check(gm.players[0]["hand"] == ["base:colossus"] and gm.players[0]["mana"] == 3, "discards the cheapest other card, refills 2 mana")
	check(vesna["card"] == "base:vesna_2", "Vesna levels at 5 discards")
	# Kindled Script scales with discards, at most 3
	var g2 = make_game()
	var foe = runner.put(g2, 1, "base:reedback_colossus")
	g2.players[0]["counters"]["cards_discarded"] = 3
	g2.players[0]["hand"] = ["base:kindled_script"]
	g2.priority = 0
	runner.play_on(g2)
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 2, "3 discards: 2 damage")
	g2.players[0]["counters"]["cards_discarded"] = 30
	g2.players[0]["hand"] = ["base:kindled_script"]
	g2.priority = 0
	runner.play_on(g2)
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 5, "at most 3")
	completed = true

func test_tibbet_calls_the_thistlings():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:tibbet"]
	gm.priority = 0
	check(runner.play_on(gm), "Tibbet played")
	var tibbet = gm.players[0]["board"][0]
	var thistles = func(): return gm.players[0]["board"].filter(func(u): return u["card"] == "base:thistling").size()
	check(thistles.call() == 1 and gm.players[0]["counters"].get("thistlings_called", 0) == 1, "When summoned: a Thistling")
	runner.end_round(gm)
	check(thistles.call() == 2, "Round Start: another")
	gm.players[0]["counters"]["thistlings_called"] = 4
	gm.players[0]["hand"] = ["base:whistle_up"]
	gm.players[0]["mana"] = 10
	gm.priority = 0
	runner.play_on(gm)
	gm.apply({"type": "pass", "player": 1})
	check(thistles.call() == 4 and tibbet["card"] == "base:tibbet_2", "Whistle Up: 2 more, Tibbet levels at 6 called")
	# Swarming Bite: damage equal to your allies
	var foe = runner.put(gm, 1, "base:reedback_colossus")
	gm.players[0]["hand"] = ["base:swarming_bite"]
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 5, "Swarming Bite deals 5 with 5 allies")
	# levelled Tibbet: attacking pumps the others
	var g2 = make_game()
	var t2 = runner.put(g2, 0, "base:tibbet_2")
	var mate = runner.put(g2, 0, "base:thistling")
	check(g2.apply({"type": "attack", "player": 0, "attackers": [{"attacker": t2["uid"]}]}), "Tibbet attacks")
	check(g2.power_of(mate) == 2 and g2.health_of(mate) == 2, "other allies get +1|+1 this round")
	completed = true
