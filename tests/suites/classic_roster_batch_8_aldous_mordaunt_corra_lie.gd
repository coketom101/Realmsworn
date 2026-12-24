extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 8: Aldous, Mordaunt, Corra, Liesl

func test_batch8_roster_is_complete():
	var sizes = {"aldous": 26, "mordaunt": 27, "corra": 29, "liesl": 27}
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
	completed = true

func test_aldous_pays_toll():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:aldous"]
	gm.priority = 0
	check(runner.play_on(gm), "Aldous played")
	check(gm.players[0]["nexus"] == 18 and gm.players[0]["counters"].get("toll", 0) == 2, "pays 2 from the Nexus as Toll")
	check(gm.players[0]["hand"].size() == 1, "and draws 1")
	# Paying never kills you: at 2 health a Fare of 2 only pays 1
	gm.players[0]["nexus"] = 2
	gm.players[0]["hand"] = ["base:ferry_fare"]
	gm.priority = 0
	runner.play_on(gm)
	check(gm.players[0]["nexus"] == 1 and gm.players[0]["counters"]["toll"] == 3, "Toll stops at 1 health")
	var aldous = gm.players[0]["board"][0]
	gm.players[0]["counters"]["toll"] = 8
	runner.end_round(gm)
	check(aldous["card"] == "base:aldous_2", "8 Toll: Aldous levels")
	# Ledger of Years and Duskmarrow Collector
	var g2 = make_game()
	var foe = runner.put(g2, 1, "base:reedback_colossus")
	g2.players[0]["counters"]["toll"] = 9
	g2.players[0]["hand"] = ["base:ledger_of_years"]
	g2.priority = 0
	runner.play_on(g2, foe["uid"])
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 6, "Ledger: Toll damage, at most 6")
	g2.players[0]["nexus"] = 10
	g2.players[0]["hand"] = ["base:duskmarrow_collector"]
	g2.priority = 0
	runner.play_on(g2)
	var col = g2.players[0]["board"].back()
	check(g2.power_of(col) == 6 and g2.has_kw(col, "lifesteal"), "Collector at 10 health: +2|+2 and Lifesteal")
	completed = true

func test_mordaunt_herds_nightmares():
	var gm = make_game()
	var big = runner.put(gm, 1, "base:troll")
	var small = runner.put(gm, 1, "base:recruit")
	gm.players[0]["hand"] = ["base:mordaunt"]
	gm.priority = 0
	check(runner.play_on(gm), "Mordaunt played")
	check(big["stunned"] and not small["stunned"], "stuns the strongest enemy")
	check(gm.players[0]["counters"].get("dread", 0) == 1, "1 Dread")
	gm.players[0]["hand"] = ["base:fog_lamb"]
	gm.priority = 0
	runner.play_on(gm)
	check(small["stunned"], "Fog Lamb stuns the weakest enemy")
	# A Fearsome ally striking the Nexus adds Dread
	var g2 = make_game()
	var mord = runner.put(g2, 0, "base:mordaunt")
	var hound = runner.put(g2, 0, "base:moor_hound")
	g2.players[0]["counters"]["dread"] = 1
	var nexus = g2.players[1]["nexus"]
	runner.fight(g2, hound)
	check(g2.players[1]["nexus"] == nexus - db.cards["base:moor_hound"]["power"], "the hound hits the Nexus")
	check(g2.players[0]["counters"]["dread"] == 2, "Dread from a Fearsome Nexus strike")
	check(g2.players[0]["hand"].has("base:fog_lullaby"), "Moor Hound creates a Fog Lullaby")
	g2.players[0]["counters"]["dread"] = 3
	runner.end_round(g2)
	check(mord["card"] == "base:mordaunt_2", "3 Dread: Mordaunt levels")
	# Shepherd's Crook: Fearsome and a stun
	var g3 = make_game()
	var u = runner.put(g3, 0, "base:recruit")
	var foe = runner.put(g3, 1, "base:recruit")
	g3.players[0]["hand"] = ["base:shepherds_crook"]
	g3.priority = 0
	runner.play_on(g3, u["uid"])
	check(g3.has_kw(u, "fearsome") and foe["stunned"], "Crook: Fearsome, stuns the weakest enemy")
	completed = true

func test_corra_hoards_cards():
	var gm = make_game()
	var corra = runner.put(gm, 0, "base:corra")
	gm.players[0]["hand"] = ["base:spark", "base:spark", "base:spark", "base:spark", "base:spark", "base:spark"]
	runner.end_round(gm)
	check(gm.players[0]["counters"].get("hoard", 0) == 1, "Round End with 6 cards: 1 Hoard")
	var hand = gm.players[0]["hand"].size()
	check(gm.power_of(corra) == 4 + hand / 2 and gm.health_of(corra) == 5 + hand / 2, "Round Start: +1|+0 per 2 cards in hand: %d" % gm.power_of(corra))
	gm.players[0]["counters"]["hoard"] = 3
	runner.end_round(gm)
	check(corra["card"] == "base:corra_2", "3 Hoard: Corra levels")
	# Heap of Heirlooms: Power = hand size
	var g2 = make_game()
	var heap = runner.put(g2, 0, "base:heap_of_heirlooms")
	g2.players[0]["hand"] = ["base:spark", "base:spark", "base:spark", "base:spark"]
	runner.end_round(g2)
	check(g2.power_of(heap) == g2.players[0]["hand"].size(), "Heap: Power = cards in hand")
	# Interest Due: half the hand
	var g3 = make_game()
	var foe = runner.put(g3, 1, "base:reedback_colossus")
	g3.players[0]["hand"] = ["base:interest_due", "base:spark", "base:spark", "base:spark", "base:spark", "base:spark", "base:spark", "base:spark"]
	g3.priority = 0
	runner.play_on(g3, foe["uid"])
	g3.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 3, "Interest Due: 7 cards left, 3 damage: %d" % foe["damage"])
	completed = true

func test_liesl_weaves_cards():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:liesl"]
	gm.priority = 0
	check(runner.play_on(gm), "Liesl played")
	var liesl = gm.players[0]["board"][0]
	check(not gm.choices.is_empty(), "When summoned: Conjure a spell")
	check(gm.apply({"type": "choose", "player": 0, "index": 0}), "pick one")
	check(gm.players[0]["hand"].size() == 1, "the conjured spell is in hand")
	gm.players[0]["hand"] = ["base:tapestry_golem"]
	gm.priority = 0
	var before = gm.power_of(liesl)
	runner.play_on(gm)
	check(gm.players[0]["hand"].count("base:loose_thread") == 1, "Tapestry Golem creates a Loose Thread")
	check(gm.power_of(liesl) == before + 1, "Augment: +1 per created card")
	gm.players[0]["counters"]["cards_created"] = 7
	runner.end_round(gm)
	check(liesl["card"] == "base:liesl_2", "7 cards created: Liesl levels")
	# Fray the Edges counts created cards, at most 5
	var g2 = make_game()
	var foe = runner.put(g2, 1, "base:reedback_colossus")
	g2.players[0]["counters"]["cards_created"] = 9
	g2.players[0]["hand"] = ["base:fray_the_edges"]
	g2.priority = 0
	runner.play_on(g2, foe["uid"])
	g2.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 5, "Fray the Edges: at most 5")
	completed = true
