extends "res://tests/suite.gd"
# 0.16: roster batch 3. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const Effects = preload("res://src/engine/effects.gd")

func test_batch3_hessa_and_mirela():
	var g = make_game()
	var smith = runner.put(g, 0, "base:recruit")
	g.equip(smith, "base:hearthsteel_hammer")
	g._resolve_events()
	check(smith["forge"] == 1, "Hearthsteel Hammer forges its wearer")
	var hessa = g.summon(0, "base:hessa")
	g._resolve_events()
	check(g.players[0]["counters"].get("forges", 0) == 2, "Hessa forges on summon")
	g.players[0]["hand"] = ["base:quench", "base:quench", "base:quench"]
	for i in range(3):
		g.priority = 0
		check(g.apply({"type": "play", "player": 0, "index": 0, "target": smith["uid"]}), "Quench")
	check(hessa["card"] == "base:hessa_2", "Hessa levels after 5 Forges: " + hessa["card"])
	var before = smith["forge"]
	g._start_round()
	check(smith["forge"] == before + 1, "levelled Hessa forges equipped allies at Round Start")
	# Mirela
	var g2 = make_game()
	g2.players[0]["deck"] = ["base:recruit", "base:spark", "base:colossus", "base:recruit", "base:recruit", "base:spark"]
	runner.give(g2, "base:mirela")
	check(runner.play_on(g2), "Mirela played")
	check(g2.choices.size() == 1 and g2.choices[0]["options"].size() == 3, "Mirela foresees 3 on summon")
	g2.apply({"type": "choose", "player": 0, "index": 2})
	check(g2.players[0]["deck"][0] == "base:colossus", "chosen card on top")
	var mirela = g2.players[0]["board"][0]
	g2.players[0]["counters"]["foresees"] = 3
	g2.players[0]["hand"] = ["base:glimpse"]
	g2.priority = 0
	check(g2.apply({"type": "play", "player": 0, "index": 0}), "Glimpse")
	if not g2.choices.is_empty():
		g2.apply({"type": "choose", "player": 0, "index": 0})
	check(mirela["card"] == "base:mirela_2", "Mirela levels at 4 Foresees")
	var hand_before = g2.players[0]["hand"].size()
	g2.players[0]["hand"] = []
	Effects.run_list(g2, [{"op": "foresee", "amount": 2}], {"player": 0, "source": -1})
	g2._resolve_events()
	while not g2.choices.is_empty():
		g2.apply({"type": "choose", "player": 0, "index": 0})
	check(g2.players[0]["hand"].size() == 1, "levelled Mirela draws when you Foresee (hand was %d)" % hand_before)
	completed = true

func test_batch3_lio_rhoswen_tova_skarn():
	var g = make_game()
	var lio = runner.put(g, 0, "base:lio")
	g.players[0]["counters"]["spells_cast"] = 5
	runner.give(g, "base:chant_of_echoes")
	check(runner.play_on(g), "a spell")
	check(lio["card"] == "base:lio_2", "Lio levels at 6 spells")
	var foe = runner.put(g, 1, "base:troll")
	g.priority = 0
	runner.give(g, "base:twin_bolt")
	check(runner.play_on(g, foe["uid"]), "Twin Bolt")
	g.apply({"type": "pass", "player": 1})
	check(g.find_unit(foe["uid"]) == null, "levelled Lio copies Twin Bolt (3 + 3 with 3+ spells cast)")
	# Rhoswen
	var g2 = make_game()
	var rh = runner.put(g2, 1, "base:rhoswen")
	check(g2.has_kw(rh, "deathless"), "Rhoswen is Deathless")
	g2.players[1]["counters"]["blocks"] = 2
	var att = runner.put(g2, 0, "base:recruit")
	var guard = runner.put(g2, 1, "base:shieldbearer")
	runner.fight(g2, att, guard)
	check(rh["card"] == "base:rhoswen_2", "Rhoswen levels at 3 blocks")
	rh["keywords"].erase("deathless")
	g2._start_round()
	check(g2.has_kw(rh, "deathless"), "levelled Rhoswen regains Deathless at Round Start")
	# Tova
	var g3 = make_game()
	var tova = runner.put(g3, 0, "base:tova")
	var mate = runner.put(g3, 0, "base:recruit")
	g3.players[0]["counters"]["command"] = 3
	check(g3.apply({"type": "attack", "player": 0, "attackers": [{"attacker": tova["uid"]}, {"attacker": mate["uid"]}]}), "attack")
	check(g3.power_of(mate) == 4, "Tova's Support grants +2|+0")
	g3.apply({"type": "block", "player": 1, "blocks": {}})
	g3.apply({"type": "pass", "player": 0})
	check(tova["card"] == "base:tova_2", "Tova levels at 4 Command: " + tova["card"])
	# Skarn
	var g4 = make_game()
	g4.players[0]["hand"] = ["base:skarn", "base:spark", "base:colossus"]
	check(runner.play_on(g4), "Skarn played")
	check(not g4.players[0]["hand"].has("base:spark"), "Skarn discards the cheapest card")
	var skarn = g4.players[0]["board"][0]
	g4.players[0]["counters"]["cards_discarded"] = 3
	g4.priority = 0
	g4.players[0]["hand"] = ["base:rummage", "base:recruit"]
	check(runner.play_on(g4), "Rummage")
	check(skarn["card"] == "base:skarn_2", "Skarn levels at 4 discards")
	var nexus = g4.players[1]["nexus"]
	var sp = g4.power_of(skarn)
	g4.players[0]["hand"].append("base:spark")
	g4.discard(0, 1, "cheapest")
	g4._resolve_events()
	check(g4.players[1]["nexus"] == nexus - 1 and g4.power_of(skarn) == sp + 1, "levelled Skarn grows and burns on discard")
	completed = true

func test_batch3_roster_is_complete():
	for key in ["hessa", "mirela", "lio", "rhoswen", "tova", "skarn"]:
		var champ = db.champions.get("base:champ_" + key, {})
		check(not champ.is_empty(), "champion " + key)
		check(db.decks.has(champ.get("starter_deck", "")) and db.relics.has(champ.get("signature_relic", "")), key + " has a starter deck and relic")
		var total = 0
		for id in db.decks[champ["starter_deck"]]["cards"]:
			total += db.decks[champ["starter_deck"]]["cards"][id]
		check(total >= 18 and total <= 23, key + " starter deck has about 20 cards: %d" % total)
		var card = db.cards[champ["card"]]
		check(db.cards.has(card["level_up"]["into"]) and card.has("art"), key + " levels up and has art")
		check(db.adventures["base:adv_ashen_road"]["champions"].has(champ["id"]), key + " can start the adventure")
		var stars = db.powers.values().filter(func(p): return p.get("kind", "") == "star_power" and not p.has("star_set") and p.get("champion", "") == champ["id"])
		check(stars.size() == 6, key + " has 6 star powers")
	completed = true
