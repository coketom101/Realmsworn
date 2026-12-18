extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eywords content 3 (Dain, Vessa, Hallam, Ebba; with_keyword targets)
const ADV = "base:adv_ashen_road"
const Effects = preload("res://src/engine/effects.gd")
const Describe = preload("res://src/content/describe.gd")

func test_kwc3_expansion_champions():
	var d = runner.bundled_db()
	for key in ["dain", "vessa", "hallam", "ebba"]:
		var cid = "expansion1:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		check(d.adventure_champions(d.adventures[ADV]).has(cid), key + " can take base adventures")
		var deck = d.deck_list(d.champions[cid]["starter_deck"])
		check(deck.size() >= 18 and deck.size() <= 23 and deck.all(func(id): return d.cards.has(id)), key + " starter deck: " + str(deck.size()))
		check(d.relics.has(d.champions[cid]["signature_relic"]), key + " signature relic")
		var gm = Combat.new(d, 21)
		gm.setup({"player": {"deck": "expansion1:starter_" + key}, "enemy": {"deck": "base:starter_oren"}})
		var bots = [AIPlayer.new("aggressive", "normal"), AIPlayer.new("midrange", "normal")]
		var steps = 0
		while gm.phase != "over" and steps < 3000 and gm.error == "":
			var p = gm.choices[0]["player"] if not gm.choices.is_empty() else (gm.priority if gm.phase != "mulligan" else (0 if not gm.players[0]["mulligan_done"] else 1))
			if not gm.apply(bots[p].choose(gm, p)):
				break
			gm._settle()
			steps += 1
		check(gm.error == "" and gm.phase == "over", key + " bot game ends cleanly (%s, %d steps)" % [gm.error, steps])
	completed = true

func test_kwc3_level_ups_and_filters():
	var d = runner.bundled_db()
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	# with_keyword: only the targets with that keyword are buffed
	var gm = Combat.new(d, 5)
	gm.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var page = gm.summon(0, "base:oathsworn_page")
	var plain = gm.summon(0, "base:recruit")
	gm.events.clear()
	Effects.run(gm, {"op": "buff", "target": "all_allies", "power": 1, "health": 1, "duration": "permanent", "with_keyword": "legacy"}, {"player": 0, "source": -1})
	check(gm.power_of(page) == d.cards["base:oathsworn_page"]["power"] + 1 and gm.power_of(plain) == d.cards["base:recruit"]["power"], "with_keyword: Legacy page +1, plain Recruit unchanged")
	check(Describe.effect(d, {"op": "buff", "target": "all_allies", "power": 1, "health": 1, "with_keyword": "legacy"}).contains("all allies with Legacy"), "described with the keyword")
	# Granting Rivalry marks a Rival straight away
	var foe = gm.summon(1, "base:troll")
	gm.events.clear()
	Effects.run(gm, {"op": "grant_keyword", "target": "chosen", "keyword": "rivalry"}, {"player": 0, "source": -1, "target": plain["uid"]})
	check(gm.rival_of(plain) == foe, "granted Rivalry marks the strongest enemy")
	# Hallam: attacks buff Oathbound allies and count Oaths; 3 Oaths level him
	var hallam = gm.summon(0, "expansion1:hallam")
	gm.events.clear()
	var before = gm.power_of(page)
	gm._queue_unit(hallam, "on_attack", {})
	gm._resolve_events()
	check(gm.power_of(page) == before + 1 and gm.players[0]["counters"].get("oaths", 0) == 1, "Hallam: Oathbound +1|+1, 1 Oath")
	gm.players[0]["counters"]["oaths"] = 3
	gm._settle()
	check(hallam["card"] == "expansion1:hallam_2", "Hallam levels after 3 Oaths")
	# Vessa: Broodlings count; 5 level her; levelled, a dying Broodling hits the enemy Nexus
	var g2 = Combat.new(d, 5)
	g2.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var vessa = g2.summon(0, "expansion1:vessa")
	g2._settle()
	check(g2.players[0]["counters"].get("broodlings", 0) == 1 and vessa["card"] == "expansion1:vessa", "Vessa hatches a Broodling when summoned")
	for i in range(3):
		g2.summon(0, "base:broodling")
	g2._settle()
	check(g2.players[0]["counters"].get("broodlings", 0) == 4 and vessa["card"] == "expansion1:vessa_2", "Vessa levels after 4 Broodlings")
	var nexus = g2.players[1]["nexus"]
	for u in g2.players[0]["board"]:
		if u["card"] == "base:broodling":
			u["doomed"] = true
			break
	g2._check_deaths()
	g2._settle()
	check(g2.players[1]["nexus"] == nexus - 1, "a dying Broodling deals 1 to the enemy Nexus")
	# Ebba: 4 recruits level her
	var g3 = Combat.new(d, 5)
	g3.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var ebba = g3.summon(0, "expansion1:ebba")
	g3.summon(0, "base:drill_yard_sergeant")
	g3._settle()
	check(g3.players[0]["counters"].get("recruited", 0) == 1 and g3.players[0]["board"].size() == 3, "Muster recruits a Recruit from the deck")
	g3.players[0]["counters"]["recruited"] = 5
	g3._settle()
	check(ebba["card"] == "expansion1:ebba_2", "Ebba levels after 5 recruits")
	# Dain: 2 Rivals defeated
	var g4 = Combat.new(d, 5)
	g4.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var dain = g4.summon(0, "expansion1:dain")
	g4.players[0]["counters"]["rivals_defeated"] = 3
	g4._settle()
	check(dain["card"] == "expansion1:dain_2", "Dain levels after 3 Rivals")
	for id in ["base:call_out", "base:hatching_swarm", "base:banner_of_oaths", "base:muster_horn"]:
		check(db.adventures[ADV]["pools"]["cards"].has(id), id + " in the card pool")
	for id in ["base:relic_duelists_tally", "base:relic_recruiting_drum"]:
		check(db.adventures[ADV]["pools"]["relics"].has(id), id + " in the relic pool")
	completed = true
