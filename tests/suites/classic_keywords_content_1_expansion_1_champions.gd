extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eywords content 1 (Expansion 1 champions, keyword cards and relics)
const ADV = "base:adv_ashen_road"
const Effects = preload("res://src/engine/effects.gd")

func test_kwc1_expansion_champions():
	var d = runner.bundled_db()
	for key in ["tansy", "seren", "brannoc", "oriel"]:
		var cid = "expansion1:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		check(d.adventure_champions(d.adventures[ADV]).has(cid), key + " can take base adventures")
		var deck = d.deck_list(d.champions[cid]["starter_deck"])
		check(deck.size() >= 18 and deck.size() <= 23 and deck.all(func(id): return d.cards.has(id)), key + " starter deck: " + str(deck.size()))
		check(d.relics.has(d.champions[cid]["signature_relic"]), key + " signature relic")
	# each starter deck plays a full bot game without engine errors
	for key in ["tansy", "seren", "brannoc", "oriel"]:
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

func test_kwc1_level_ups():
	var d = runner.bundled_db()
	# Tansy: steals make cards cheaper; 5 stolen cards level her up
	var gm = Combat.new(d, 5)
	var filler = []
	for i in range(30):
		filler.append("base:bolt")
	gm.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	gm.players[0]["hand"] = []
	var tansy = gm.summon(0, "expansion1:tansy")
	gm._resolve_events()
	Effects.run(gm, {"op": "steal_card", "from": "deck", "amount": 1}, {"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.card(gm.players[0]["hand"][0])["cost"] == 2, "a stolen Bolt costs 1 less")
	Effects.run(gm, {"op": "steal_card", "from": "deck", "amount": 3}, {"player": 0, "source": -1})
	gm._settle()
	check(tansy["card"] == "expansion1:tansy", "4 steals are not enough")
	Effects.run(gm, {"op": "steal_card", "from": "deck", "amount": 1}, {"player": 0, "source": -1})
	gm._settle()
	check(tansy["card"] == "expansion1:tansy_2", "Tansy levels after 5 steals")
	# Seren: 8 blades
	var g2 = Combat.new(d, 5)
	g2.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var seren = g2.summon(0, "expansion1:seren")
	g2.players[0]["counters"]["volley_units"] = 8
	g2._settle()
	check(seren["card"] == "expansion1:seren_2", "Seren levels after 8 blades")
	# Brannoc gains Ember at Round Start; Oriel blooms and withers
	var g3 = Combat.new(d, 5)
	g3.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	g3.apply({"type": "mulligan", "player": 0, "indices": []})
	g3.apply({"type": "mulligan", "player": 1, "indices": []})
	var br = g3.summon(0, "expansion1:brannoc")
	var foe = g3.summon(1, "base:troll")
	g3.events.clear()
	var ori = g3.summon(0, "expansion1:oriel")
	g3._resolve_events()
	check(g3.stacks_of(foe, "wither") == 1, "Oriel: Wither on the strongest enemy when summoned")
	g3._end_round()
	check(g3.stacks_of(br, "ember") == 3, "Brannoc: Ember 1 + 2 at Round Start")
	check(g3.stacks_of(ori, "bloom") == 1, "Oriel: Bloom on the weakest ally at Round Start")
	# keyword cards and relics are in base, with the universal relics in the adventure pools
	for id in ["base:light_fingers", "base:glinting_cut", "base:stoke", "base:rot_whisper", "base:verdant_rite", "base:grand_heist"]:
		check(db.cards.has(id) and db.adventures[ADV]["pools"]["cards"].has(id), id + " in base and the card pool")
	for id in ["base:relic_thiefs_glove", "base:relic_rotting_censer", "base:relic_banked_coals"]:
		check(db.relics.has(id) and db.adventures[ADV]["pools"]["relics"].has(id), id + " in the relic pool")
	completed = true
