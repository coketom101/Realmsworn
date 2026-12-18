extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 9: Maren, Anselm, Oswin

func test_batch9_roster_is_complete():
	var sizes = {"maren": 28, "anselm": 24, "oswin": 27}
	for key in sizes:
		var champ = db.champions.get("base:champ_" + key, {})
		check(not champ.is_empty(), "champion " + key)
		check(db.decks.has(champ.get("starter_deck", "")) and db.relics.has(champ.get("signature_relic", "")), key + " has a starter deck and relic")
		var total = 0
		for id in db.decks[champ["starter_deck"]]["cards"]:
			total += db.decks[champ["starter_deck"]]["cards"][id]
		check(total >= 18 and total <= 23, "%s starter deck has about 20 cards: %d" % [key, total])
		check(db.cards.has(db.cards[champ["card"]]["level_up"]["into"]), key + " levels up")
		for adv in db.adventures.values():
			check(adv["champions"].has(champ["id"]), key + " can start " + adv["id"])
	completed = true

func test_maren_mends():
	var gm = make_game()
	var maren = runner.put(gm, 0, "base:maren")
	var hurt = runner.put(gm, 0, "base:troll")
	hurt["damage"] = 3
	gm.players[0]["hand"] = ["base:poultice"]
	gm.priority = 0
	check(runner.play_on(gm, hurt["uid"]), "Poultice on a damaged ally")
	check(hurt["damage"] == 0 and gm.players[0]["counters"].get("mended", 0) == 1, "healed: 1 Mended")
	gm.players[0]["hand"] = ["base:poultice"]
	gm.priority = 0
	runner.play_on(gm, maren["uid"])
	check(gm.players[0]["counters"].get("mended", 0) == 1, "healing an undamaged ally adds nothing")
	hurt["damage"] = 1
	runner.end_round(gm)
	check(hurt["damage"] == 0 and gm.players[0]["counters"]["mended"] == 2, "Round End: heals all allies 1")
	gm.players[0]["counters"]["mended"] = 6
	runner.end_round(gm)
	check(maren["card"] == "base:maren_2", "6 Mended: Maren levels")
	var nexus = gm.players[1]["nexus"]
	hurt["damage"] = 2
	gm.players[0]["hand"] = ["base:poultice"]
	gm.priority = 0
	runner.play_on(gm, hurt["uid"])
	check(gm.players[1]["nexus"] == nexus - 1, "levelled: a heal hits the enemy Nexus")
	completed = true

func test_anselm_brings_them_home():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:anselm"]
	gm.priority = 0
	check(runner.play_on(gm), "Anselm played")
	var anselm = gm.players[0]["board"][0]
	check(gm.players[0]["hand"] == ["base:turning_tide"], "When summoned: a Turning Tide")
	gm.players[0]["hand"] = ["base:tide_pilot"]
	var foe = runner.put(gm, 1, "base:troll")
	gm.priority = 0
	runner.play_on(gm)
	check(foe["damage"] == 2, "Tide-Pilot hits the strongest enemy")
	check(gm.power_of(anselm) == 5, "another ally summoned: Anselm +1|+0 this round")
	var pilot = gm.players[0]["board"].back()
	gm.players[0]["hand"] = ["base:turning_tide"]
	gm.priority = 0
	check(runner.play_on(gm, pilot["uid"]), "Turning Tide on the pilot")
	check(gm.players[0]["board"].size() == 1 and gm.players[0]["counters"].get("returns", 0) == 1, "recalled, 1 Return")
	check(gm.players[0]["hand"].size() == 1 and gm.card(gm.players[0]["hand"][0])["cost"] == 2, "back in hand, 1 cheaper")
	# The AI sees the value of replaying a When summoned unit
	var bot = AIPlayer.new("midrange")
	var g2 = make_game()
	var p2 = runner.put(g2, 0, "base:tide_pilot")
	var plain = runner.put(g2, 0, "base:troll")
	var rec = {"op": "recall", "target": "chosen"}
	check(bot._score_effect(g2, 0, rec, p2["uid"]) > 0, "AI: recalling a Tide-Pilot to replay it is good")
	check(bot._score_effect(g2, 0, rec, plain["uid"]) < 0, "AI: recalling a plain unit is not")
	g2.players[0]["mana"] = 1
	check(bot._score_effect(g2, 0, rec, p2["uid"]) < 0, "AI: not without the mana to replay it")
	# Levelled: allies summoned get +1|+1
	gm.players[0]["counters"]["returns"] = 3
	runner.end_round(gm)
	check(anselm["card"] == "base:anselm_2", "3 Returns: Anselm levels")
	gm.players[0]["hand"] = ["base:salt_cache"]
	gm.priority = 0
	runner.play_on(gm)
	var cache = gm.players[0]["board"].back()
	check(gm.power_of(cache) == db.cards["base:salt_cache"]["power"] + 1 and gm.health_of(cache) == db.cards["base:salt_cache"]["health"] + 1, "levelled: +1|+1 to a summoned ally")
	completed = true

func test_oswin_rings_the_deep():
	var gm = make_game()
	var deck = gm.players[0]["deck"].size()
	gm.players[0]["hand"] = ["base:oswin"]
	gm.priority = 0
	check(runner.play_on(gm), "Oswin played")
	check(gm.players[0]["deck"].size() == deck - 2 and gm.players[0]["counters"].get("cards_tossed", 0) == 2, "When summoned: Toss 2")
	gm.players[0]["deck"].resize(8)
	gm.players[0]["hand"] = ["base:tidecell_novice"]
	gm.priority = 0
	runner.play_on(gm)
	check(gm.players[0]["deck"].size() == 8, "never Tosses at 8 cards or fewer")
	var oswin = gm.players[0]["board"][0]
	gm.players[0]["counters"]["cards_tossed"] = 12
	runner.end_round(gm)
	check(oswin["card"] == "base:oswin_2", "12 Tossed: Oswin levels")
	# Deep payoffs: Sunken Toll and Low Tide Prayer read the deck size
	var g2 = make_game()
	var foe = runner.put(g2, 1, "base:reedback_colossus")
	g2.players[0]["hand"] = ["base:sunken_toll"]
	g2.priority = 0
	runner.play_on(g2, foe["uid"])
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 2, "big deck: 2 damage")
	g2.players[0]["deck"].resize(15)
	g2.players[0]["hand"] = ["base:sunken_toll"]
	g2.priority = 0
	runner.play_on(g2, foe["uid"])
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 6, "15 cards left: 4 damage")
	completed = true
