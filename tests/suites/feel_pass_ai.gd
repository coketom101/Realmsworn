extends "res://tests/suite.gd"
# Feel pass (2026-12-08): the enemy AI reads the newest champions' tricks. Everywhere buffs count the matching cards
# still in hand and deck, Melt on a sleeper counts the wake-up it brings closer, a Hellbreak equipment throw reads
# its thrower and its target and knows Homing gear flies back, and a rider with nothing to reach ("advance your
# landmarks" with none in play) no longer sinks the card it rides on. Measure with tools/ai/play_rates.gd,
# tools/ai/probe_card.gd and tools/ai/new_champions_ai.gd (only=<champions> ai=... vs=<frozen copy>).

func _board(d, hand = [], deck = []):
	var g = runner.pack_game(d, deck)
	g.round_num = 5
	for p in range(2):
		g.players[p]["hand"] = []
		g.players[p]["gems"] = 6
		g.players[p]["mana"] = 6
		g.players[p]["attack_token"] = p == 0
	g.players[0]["hand"] = hand.duplicate()
	g.priority = 0
	return g

func test_everywhere_buffs_count_cards_in_hand_and_deck():
	var d = runner.bundled_db()
	var g = _board(d, ["beyond:ember_whelp", "beyond:brood_guard"])
	runner.put(g, 0, "base:recruit")
	runner.put(g, 1, "base:recruit")
	var ai = AIPlayer.new("auto", "normal")
	ai._prepare(g, 0)
	var roar = g.card("beyond:elders_roar")["effects"][0]
	var with_drakes = ai._score_effect(g, 0, roar, -1)
	check(with_drakes > 0.5, "Everywhere +2|+2 for drakes with two drakes in hand scores as a gain: %.2f" % with_drakes)
	g.players[0]["hand"] = []
	var none = ai._score_effect(g, 0, roar, -1)
	check(none < with_drakes and none <= 0.0, "with no drake anywhere it is worth nothing: %.2f" % none)
	completed = true

func test_melt_counts_the_sleeper_it_wakes():
	var d = runner.bundled_db()
	var g = _board(d)
	var jarl = runner.put(g, 0, "expansion1:icelocked_jarl")
	runner.put(g, 1, "base:recruit")
	runner.put(g, 1, "base:recruit")
	var ai = AIPlayer.new("auto", "normal")
	ai._prepare(g, 0)
	var melt = {"op": "add_stacks", "target": "all_allies", "keyword": "expansion1:thaw", "amount": -1, "with_keyword": "expansion1:thaw"}
	var far = ai._score_effect(g, 0, melt, -1)
	g.add_stacks(jarl, "expansion1:thaw", 1 - g.stacks_of(jarl, "expansion1:thaw"))
	var near = ai._score_effect(g, 0, melt, -1)
	check(far > 0.4, "Melt 1 on a sleeper with Thaw left scores more than the Thaw alone: %.2f" % far)
	check(near > far + 1.0, "Melt that wakes it now scores its wake-up: %.2f vs %.2f" % [near, far])
	check(g.find_unit(jarl["uid"])["card"] == "expansion1:icelocked_jarl", "scoring woke nothing")
	# A sleeper card in hand is worth part of what it wakes into.
	check(ai._card_unit_value(g, 0, "expansion1:icelocked_jarl") > 0.9 * 0 + 0.8 * 6 + 0.5,
		"Icelocked Jarl in hand is worth more than a 0|6 wall")
	completed = true

func test_equipment_throw_reads_thrower_and_target():
	var d = runner.bundled_db()
	var g = _board(d)
	var thrower = runner.put(g, 0, "base:recruit")
	thrower["equip"] = "hellbreak:stormbrand"
	runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	var ai = AIPlayer.new("auto", "normal")
	ai._prepare(g, 0)
	var info = g.card("hellbreak:lightning_toss")
	var s = ai._score_play(g, 0, info, thrower["uid"], [thrower["uid"], foe["uid"]])
	check(s > 0.0, "Lightning Toss with Homing gear at a unit it kills scores as a gain: %.2f" % s)
	var bolt = ai._score_play(g, 0, g.card("hellbreak:bolt_from_the_blue"), -1)
	check(bolt > 0.0, "Bolt from the Blue with one equipped ally scores as a gain: %.2f" % bolt)
	check(g.find_unit(foe["uid"]) != null and thrower["equip"] == "hellbreak:stormbrand", "scoring changed nothing")
	completed = true

func test_a_rider_with_nothing_to_reach_costs_nothing():
	var d = runner.bundled_db()
	var g = _board(d)
	runner.put(g, 0, "base:recruit")
	runner.put(g, 1, "base:recruit")
	runner.put(g, 1, "base:recruit")
	var ai = AIPlayer.new("auto", "normal")
	ai._prepare(g, 0)
	var fx = g.card("expansion1:avalanche_hymn")["effects"]
	var whole = ai._score_list(g, 0, fx, -1)
	var frost = ai._score_effect(g, 0, fx[0], -1)
	check(g.landmark_ids(0).is_empty(), "no landmark in play")
	check(whole >= frost - 0.01, "Avalanche Hymn scores at least its Frostbite: %.2f vs %.2f" % [whole, frost])
	completed = true

func test_the_ai_plays_the_newest_champions_legally():
	var d = runner.bundled_db()
	var Versus = load("res://tools/ai/new_champions_ai.gd")
	var normal = func(): return AIPlayer.new("auto", "normal")
	var champs = ["hellbreak:champ_rhea", "expansion1:champ_thyra", "beyond:champ_hinako", "expansion1:champ_celandine"]
	for i in range(champs.size()):
		var r = Versus.play(d, d.champions[champs[i]]["starter_deck"], d.champions["base:champ_kael"]["starter_deck"],
			normal, normal, 60 + i, i % 2)
		check(r["illegal"] == 0, "%s: every AI move is legal %s" % [champs[i], r["error"]])
		check(r["rounds"] > 1, "%s: the game was played" % champs[i])
	completed = true
