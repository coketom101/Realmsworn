extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eywords content 2 (cards and relics for the batch 2 keywords)
const ADV = "base:adv_ashen_road"

func test_kwc2_cards_use_their_keywords():
	check(db.cards.has("base:thornback_brute") and db.cards.has("base:heralds_summons"), "content 2 cards are in base")
	var gm = make_game()
	var brute = runner.put(gm, 0, "base:thornback_brute")
	var hog = runner.put(gm, 0, "base:bramble_hog")
	check(gm.stacks_of(brute, "thorns") == 2 and gm.stacks_of(hog, "thorns") == 1, "Thorns 2 and Thorns 1 from the card")
	# Briar Coat adds 2 Thorns to the chosen ally
	gm.players[0]["hand"] = ["base:briar_coat"]
	gm.players[0]["mana"] = 5
	gm.priority = 0
	runner.play_on(gm, hog["uid"])
	check(gm.stacks_of(hog, "thorns") == 4, "Briar Coat: Thorns 1 + 3")
	# Herald's Summons draws the champion first, then one more card
	var g2 = make_game()
	var champ_card = db.champions[db.champions.keys()[0]]["card"]
	g2.players[0]["deck"] = ["base:recruit", "base:recruit", champ_card, "base:recruit"]
	g2.players[0]["hand"] = ["base:heralds_summons"]
	g2.players[0]["mana"] = 5
	g2.priority = 0
	runner.play_on(g2)
	g2._resolve_events()
	if not g2.stack.is_empty():
		g2.apply({"type": "pass", "player": 1})
	check(g2.players[0]["hand"].size() == 2 and g2.players[0]["hand"].has(champ_card), "Herald's Summons: the champion and one more card")
	# Rally Captain: Inspire buffs champions for good, the others this round
	var g3 = make_game()
	var hero = runner.put(g3, 0, champ_card)
	var friend = runner.put(g3, 0, "base:recruit")
	var p0 = g3.power_of(hero)
	var f0 = g3.power_of(friend)
	g3.summon(0, "base:rally_captain")
	g3._resolve_events()
	check(g3.power_of(hero) == p0 + 2 and g3.power_of(friend) == f0 + 1, "Rally Captain: Inspire +1|+1 and +1|+0 this round")
	# Bookwyrm draws when summoned
	var g4 = make_game()
	var before = g4.players[0]["hand"].size()
	g4.summon(0, "base:bookwyrm")
	g4._resolve_events()
	check(g4.players[0]["hand"].size() == before + 1, "Bookwyrm draws 1")
	for id in ["base:road_crier", "base:briar_coat", "base:glyph_knight"]:
		check(db.adventures[ADV]["pools"]["cards"].has(id), id + " in the card pool")
	for id in ["base:relic_heralds_horn", "base:relic_briar_bracer", "base:relic_grief_token"]:
		check(db.relics.has(id) and db.adventures[ADV]["pools"]["relics"].has(id), id + " in the relic pool")
	completed = true

func test_kwc2_relics():
	# Briar Bracer (rewritten in the overhaul): allies with 3+ Health get Thorns 1
	var gm = make_game([])
	gm.players[0]["powers"].append("base:relic_briar_bracer")
	var a = gm.summon(0, "base:troll")
	gm._resolve_events()
	var b = gm.summon(0, "base:recruit")
	gm._resolve_events()
	check(gm.stacks_of(a, "thorns") == 1 and (gm.health_of(b) >= 3) == (gm.stacks_of(b, "thorns") == 1), "Briar Bracer: sturdy allies get Thorns")
	completed = true
