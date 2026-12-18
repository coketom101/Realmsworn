extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.egional cards
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const CardLibrary = preload("res://src/content/card_library.gd")
const REGION_NAMES = ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald", "Thornwild"]

func test_regional_cards_and_champion_regions():
	var per_region = {}
	for id in db.content_card_ids():
		var c = db.cards[id]
		if c.has("region"):
			check(REGION_NAMES.has(c["region"]), "%s: known region %s" % [id, c["region"]])
			if not c.get("token", false):
				per_region[c["region"]] = per_region.get(c["region"], 0) + 1
				check(c.get("text", "") != "" or not c.get("keywords", []).is_empty(), "%s has text or keywords (no vanilla filler)" % id)
	for r in REGION_NAMES:
		check(per_region.get(r, 0) >= 20, "%s has at least 20 regional cards (%d)" % [r, per_region.get(r, 0)])
	for cid in db.champions:
		if cid.begins_with("base:"):
			var ch = db.champions[cid]
			check(REGION_NAMES.has(ch.get("region", "")) and str(ch.get("homeland", "")) != "", "%s: region %s, homeland kept" % [cid, ch.get("region", "")])
	for aid in db.adventures:
		if aid.begins_with("base:"):
			check(db.adventures[aid]["pools"]["cards"].has("base:veincut_initiate"), "%s offers regional cards" % aid)
	var lib = CardLibrary.new(db)
	check(lib.region_of("base:veyra") == "Crimson Reach", "champion cards take their champion's region")
	check(lib.region_of("base:rime_totem") == "Frostmere", "regional cards show their own region")
	completed = true

func test_card_offers_favour_the_champions_region():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 5)
	check(run.run_regions() == ["Crimson Reach"], "the run's region comes from its champion")
	for i in range(20):
		var offer = run._roll_choices("card", 3, "")
		var home = offer.filter(func(id): return run.region_of(id) == "Crimson Reach").size()
		check(offer.size() == 3 and home >= 2, "offer %d: 2 of 3 cards from Crimson Reach (%s)" % [i, str(offer)])
	# A deck run (no champion) offers from the whole pool
	var plain = runner.new_run()
	check(plain.run_regions().is_empty(), "no champion: no favoured region")
	check(plain._roll_choices("card", 3, "").size() == 3, "still offers 3 cards")
	completed = true

func test_regional_card_rules():
	# Vein-Cut Initiate wounds itself and grows when it survives
	var g = make_game()
	g.players[0]["hand"] = ["base:veincut_initiate"]
	g.priority = 0
	check(runner.play_on(g), "Vein-Cut Initiate played")
	var vein = g.players[0]["board"][0]
	check(g.power_of(vein) == 2 and vein["damage"] == 1, "deals 1 to itself, survives, +1|+0")
	# Rime Totem Frostbites the strongest enemy at Round Start
	var g2 = make_game()
	runner.put(g2, 0, "base:rime_totem")
	var foe = runner.put(g2, 1, "base:colossus")
	runner.end_round(g2)
	check(g2.power_of(foe) == 0, "Rime Totem: strongest enemy Frostbitten at Round Start")
	# Grand Marshal fills the board with Legion Soldiers
	var g3 = make_game()
	runner.put(g3, 0, "base:recruit")
	g3.players[0]["hand"] = ["base:grand_marshal"]
	g3.players[0]["mana"] = 10
	g3.priority = 0
	check(runner.play_on(g3), "Grand Marshal played")
	check(g3.players[0]["board"].size() == 6, "board filled to 6")
	# Glacier Shield: the wearer strikes with its Health
	var g4 = make_game()
	var ox = runner.put(g4, 0, "base:shieldbearer")
	g4.equip(ox, "base:glacier_shield")
	check(g4.has_kw(ox, "formidable"), "Glacier Shield grants Formidable")
	# Hammerfall deals the strongest ally's Power
	var g5 = make_game()
	runner.put(g5, 0, "base:colossus")
	var target = runner.put(g5, 1, "base:troll")
	g5.players[0]["hand"] = ["base:hammerfall"]
	g5.players[0]["mana"] = 10
	g5.priority = 0
	runner.play_on(g5, target["uid"])
	g5.apply({"type": "pass", "player": 1})
	check(g5.find_unit(target["uid"]) == null, "Hammerfall: 7 damage kills a 3|5")
	completed = true
