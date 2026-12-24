extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 1

func test_roster_ysolde_frost_and_countdowns():
	var g = make_game(["base:star_ysolde_1"])
	var cd0 = g.players[0]["counters"].get("countdowns_completed", 0)
	var y = runner.put(g, 0, "base:ysolde")
	var big = runner.put(g, 1, "base:troll")
	runner.put(g, 1, "base:recruit")
	g.players[0]["landmarks"].clear()
	runner.give(g, "base:frost_obelisk")
	runner.play_on(g)
	check(g.players[0]["landmarks"].size() == 1, "obelisk placed")
	runner.end_round(g)
	check(g.power_of(big) == 0, "Round Start: the strongest enemy is frostbitten")
	runner.end_round(g)
	check(g.players[0]["board"].any(func(u): return u["card"] == "base:rime_thrall"), "countdown summons a Rime Thrall")
	check(g.players[0]["counters"].get("countdowns_completed", 0) == cd0 + 1, "countdown counted")
	runner.give(g, "base:frost_obelisk")
	runner.play_on(g)
	runner.end_round(g)
	runner.end_round(g)
	check(y["card"] == "base:ysolde_3", "the 3-star's head start of 2 plus two countdowns: both level-ups")
	completed = true

func test_roster_tamsin_spells():
	var g = make_game(["base:relic_mainspring"])
	var t = runner.put(g, 0, "base:tamsin")
	var sprite = runner.put(g, 0, "base:gear_sprite")
	var nexus = g.players[1]["nexus"]
	for i in range(3):
		runner.give(g, "base:overclock")
		runner.play_on(g, sprite["uid"])
	check(g.players[1]["nexus"] == nexus - 3, "each spell deals 1 to the enemy Nexus")
	check(sprite["power"] >= 4, "Gear Sprite grows with every spell")
	check(t["card"] == "base:tamsin", "not levelled yet")
	runner.give(g, "base:overclock")
	runner.play_on(g, sprite["uid"])
	check(t["card"] == "base:tamsin_2", "levelled after four spells")
	var hand = g.players[0]["hand"].size()
	runner.give(g, "base:overclock")
	runner.play_on(g, sprite["uid"])
	check(g.players[0]["hand"].has("base:ticking_shard"), "levelled Tamsin makes a Ticking Shard")
	completed = true

func test_roster_corvin_deaths_and_revive():
	var g = make_game()
	var c = runner.put(g, 0, "base:corvin")
	for i in range(3):
		var w = runner.put(g, 0, "base:recruit")
		g.priority = 0
		runner.give(g, "base:soul_harvest")
		runner.play_on(g, w["uid"])
		g.apply({"type": "pass", "player": 1})
		check(g.players[0]["board"].filter(func(u): return u["card"] == "base:wisp").size() == 2, "Soul Harvest summons 2 Wisps")
		g.players[0]["board"] = [c]   # make room on the board
	check(g.power_of(c) == db.cards["base:corvin"]["power"] + 3 and c["card"] == "base:corvin", "+1|+0 per fallen ally: %d" % g.power_of(c))
	var b = runner.put(g, 0, "base:bone_wisp")
	b["damage"] = 5
	g._settle()
	check(c["card"] == "base:corvin_2", "levelled after four allies died")
	check(g.players[0]["board"].any(func(u): return u["card"] == "base:wisp"), "Bone Wisp's Last Breath summons a Wisp")
	var count = g.players[0]["board"].size()
	runner.end_round(g)
	check(g.players[0]["board"].any(func(u): return u["card"] == "base:bone_wisp" or u["card"] == "base:recruit"), "Round End revives an ally")
	completed = true

func test_roster_nerra_nexus_strikes():
	var g = make_game(["base:star_nerra_1"])
	var n = runner.put(g, 0, "base:nerra")
	var imp = runner.put(g, 0, "base:powder_imp")
	var nexus = g.players[1]["nexus"]
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": imp["uid"]}]}), "attack")
	g.apply({"type": "block", "player": 1, "blocks": {}})
	g.apply({"type": "pass", "player": 0})
	check(g.players[1]["nexus"] == nexus - 6, "imp strike 2 + imp ability 1 + the star's 3: %d" % (nexus - g.players[1]["nexus"]))
	# the 3-star counts 2 Nexus strikes at Game Start, so the first strike levels Nerra
	check(n["card"] == "base:nerra_2", "levelled after three Nexus strikes (2 from the 3-star)")
	completed = true

func test_roster_champions_are_complete():
	for key in ["ysolde", "tamsin", "corvin", "nerra", "kaito", "varek", "gorm", "sorvane", "specimen_v", "grask", "velzhar"]:
		var ch = db.champions["base:champ_" + key]
		check(db.cards.has(ch["card"]) and not CardDB.level_forms(db.cards[ch["card"]]).is_empty(), key + " has a champion card with a level-up")
		check(db.decks[ch["starter_deck"]]["cards"].has(ch["card"]), key + " starter deck has the champion")
		check(db.relics.has(ch["signature_relic"]), key + " has a signature relic")
		var stars = 0
		for cid in db.constellations:
			if db.constellations[cid]["champion"] == ch["id"] and db.constellations[cid].get("default", false):
				for node in db.constellations[cid]["nodes"]:
					if node["kind"] == "star":
						stars += 1
		check(stars == 6, key + " has six stars")
		check(db.adventures["base:adv_ashen_road"]["champions"].has(ch["id"]), key + " can play The Ashen Road")
	completed = true
