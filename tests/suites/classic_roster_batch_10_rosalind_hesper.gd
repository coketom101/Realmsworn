extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 10: Rosalind, Hesper
const BatchCardView = preload("res://src/ui/card_view.gd")

func test_batch10_roster_is_complete():
	var sizes = {"rosalind": 27, "hesper": 27}
	for key in sizes:
		var champ = db.champions.get("base:champ_" + key, {})
		check(not champ.is_empty(), "champion " + key)
		var total = 0
		for id in db.decks[champ["starter_deck"]]["cards"]:
			total += db.decks[champ["starter_deck"]]["cards"][id]
		check(total >= 18 and total <= 23, "%s starter deck has about 20 cards: %d" % [key, total])
		for adv in db.adventures.values():
			check(adv["champions"].has(champ["id"]), key + " can start " + adv["id"])
	var count = 0
	for id in db.champions:
		if str(id).begins_with("base:"):
			count += 1
	check(count == 40, "the base game has 40 champions: %d" % count)
	completed = true

func test_rosalind_swaps_stance():
	var gm = make_game()
	var ros = runner.put(gm, 0, "base:rosalind")
	gm.players[0]["hand"] = ["base:recruit"]
	gm.priority = 0
	runner.play_on(gm)
	var rec = gm.players[0]["board"].back()
	check(gm.power_of(rec) == db.cards["base:recruit"]["power"] + 1 and gm.players[0]["counters"].get("harmony", 0) == 1, "Anthem: a played unit gets +1|+0, 1 Harmony")
	runner.end_round(gm)
	check(ros["card"] == "base:rosalind_dirge", "Round End: swaps to Dirge")
	var foe = runner.put(gm, 1, "base:troll")
	var small = runner.put(gm, 1, "base:recruit")
	gm.players[0]["hand"] = ["base:minor_fall"]
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(gm.find_unit(small["uid"]) == null or small["damage"] == 1, "Dirge: a spell pings the weakest enemy")
	check(gm.players[0]["counters"]["harmony"] == 3, "Minor Fall and Dirge each add Harmony: %d" % gm.players[0]["counters"]["harmony"])
	gm.players[0]["hand"] = ["base:hold_the_note"]
	gm.priority = 0
	runner.play_on(gm)
	runner.end_round(gm)
	check(ros["card"] == "base:rosalind_dirge" and gm.players[0]["counters"]["held"] == 0, "Held: no swap this Round End")
	gm.players[0]["hand"] = ["base:key_change"]
	gm.priority = 0
	runner.play_on(gm)
	check(ros["card"] in ["base:rosalind", "base:rosalind_2"], "Key Change swaps at once (to Anthem; 6 Harmony also levels it): " + ros["card"])
	gm.players[0]["counters"]["harmony"] = 6
	runner.end_round(gm)
	check(ros["card"] == "base:rosalind_dirge_2" or ros["card"] == "base:rosalind_2", "6 Harmony: a levelled stance: " + ros["card"])
	# Items stay on a champion through a stance swap
	var g2 = make_game()
	var id = db.with_item("base:rosalind", "base:item_spellward_charm")
	check(id != "", "Spellward Charm fits Rosalind")
	var r2 = runner.put(g2, 0, id)
	runner.end_round(g2)
	check(db.base_of(r2["card"]) == "base:rosalind_dirge" and db.items_on(r2["card"]).has("base:item_spellward_charm"), "the item survives the swap: " + r2["card"])
	completed = true

func test_hesper_stores_the_storm():
	var gm = make_game()
	var hes = runner.put(gm, 0, "base:hesper")
	runner.end_round(gm)
	check(gm.players[0]["counters"].get("charge", 0) == 1, "Round Start: 1 Charge")
	gm.players[0]["hand"] = ["base:catch_the_bolt"]
	gm.priority = 0
	runner.play_on(gm)
	check(gm.players[0]["counters"]["charge"] == 4, "Catch the Bolt +2, the spell +1: %d" % gm.players[0]["counters"]["charge"])
	check(BatchCardView.details(gm, 0, "base:hesper").contains("4 / 8"), "the card shows your Charge")
	check(BatchCardView.details(gm, 0, "base:lamp_warden").contains("Charge 4"), "other cards show the Charge they use")
	var foe = runner.put(gm, 1, "base:reedback_colossus")
	gm.players[0]["counters"]["charge"] = 7
	var nexus = gm.players[1]["nexus"]
	gm.players[0]["hand"] = ["base:open_the_lamp"]
	gm.priority = 0
	runner.play_on(gm, foe["uid"])
	gm.apply({"type": "pass", "player": 1})
	check(foe["damage"] == 7 and gm.players[1]["nexus"] == nexus - 3, "Open the Lamp: 7 to the unit, 3 to the Nexus")
	check(gm.players[0]["counters"]["charge"] == 1 and gm.players[0]["hand"].size() == 1, "6 or more spent: draw 1; the lamp restarts at 1")
	check(hes["card"] == "base:hesper", "not levelled yet")
	gm.players[0]["counters"]["charge"] = 8
	runner.end_round(gm)
	check(hes["card"] == "base:hesper_2", "8 Charge stored: Hesper levels")
	var target = runner.put(gm, 1, "base:troll")
	gm.players[0]["counters"]["charge"] = 10
	nexus = gm.players[1]["nexus"]
	runner.end_round(gm)
	check(gm.find_unit(target["uid"]) == null or target["damage"] >= 10 or gm.find_unit(foe["uid"]) == null, "levelled: releases on the strongest enemy at Round End")
	check(gm.players[1]["nexus"] == nexus - 5, "and 5 to the Nexus")
	completed = true
