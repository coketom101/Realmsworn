extends "res://tests/suite.gd"
# The enemy AI reads the mechanics of the 2.1 champions (Expansion 1 regional, Drake Clans, Hollow Carnival,
# Neon Verge, The Worldspine, new Astralab): harmful pack keywords, position picks, keyword When summoned effects,
# effects that read what earlier effects of the same card did, Balloons and pops, Last Breath payoffs, attack
# self-buffs, Slumber, Engulf and Fortunes. Measure with tools/ai/new_champions_ai.gd and tools/ai/card_scores.gd.
const CMath = preload("res://src/ai/ai_combat_math.gd")
const Versus = preload("res://tools/ai/new_champions_ai.gd")

func test_ai_reads_the_new_champions_mechanics():
	var d = runner.bundled_db()
	var g = runner.pack_game(d)
	var ai = AIPlayer.new("midrange", "normal")
	g.priority = 1
	g.players[1]["attack_token"] = true
	g.players[0]["attack_token"] = false
	var foe = runner.put(g, 0, "base:recruit")
	ai._prepare(g, 1)
	# Curses without an ai_value are curses: Hacked, Rime and Virus on an enemy are good, on your own unit bad.
	for kw in ["beyond:hacked", "expansion1:rime", "beyond:virus"]:
		check(CMath.keyword_worth(g, kw) < 0.0, "%s is worth less than nothing on a unit" % kw)
	check(ai._score_effect(g, 1, {"op": "add_stacks", "target": "strongest_enemy", "keyword": "expansion1:rime", "amount": 1}, -1) > 0.0,
		"giving the strongest enemy Rime scores as a gain")
	# Position picks (centre ally) read the board through the engine.
	runner.put(g, 1, "base:recruit")
	runner.put(g, 1, "base:recruit")
	check(ai._score_effect(g, 1, {"op": "buff", "target": "centre_ally", "power": 2, "health": 2, "duration": "permanent"}, -1) > 1.0,
		"+2|+2 for good on the centre ally scores as a gain")
	# A keyword's own When summoned effect (Engulf captures the weakest enemy follower) is scored, with the unit on
	# the board as a stand-in that is gone again afterwards.
	var size = g.players[1]["board"].size()
	var engulf = ai._ability_effects_score(g, 1, g.card("beyond:cave_mouth"), ["on_play", "on_summon"])
	check(engulf > 0.0, "Engulf's capture scores as a gain: %.2f" % engulf)
	check(g.players[1]["board"].size() == size and g.find_unit(ai.STAND_IN) == null, "the stand-in left the board")
	# Effects read what earlier effects of the same card did: Fireproof first, then 2 to every unit without it.
	var counters = g.players[1]["counters"].duplicate()
	var eruption = ai._score_list(g, 1, g.card("expansion1:calderas_eruption")["effects"], -1)
	var blast = ai._score_effect(g, 1, {"op": "damage", "target": "all_units", "amount": 2, "without_keyword": "expansion1:fireproof"}, -1)
	check(eruption > blast + 1.0, "Caldera's Eruption spares its own Fireproof allies: %.2f vs %.2f" % [eruption, blast])
	var debts = ai._score_list(g, 1, g.card("expansion1:call_the_debts")["effects"], foe["uid"])
	check(debts > 0.5, "Call the Debts deals the Treasury it just raised: %.2f" % debts)
	check(g.players[1]["counters"] == counters, "scoring left the counters as they were")
	# Balloons: bodies whose pop does the copied card's When summoned effect again.
	check(ai._score_effect(g, 1, {"op": "balloon", "count": 2}, -1) >= 2.0, "two Balloons score as two bodies")
	# A unit whose death pays out (Eggbound lays an egg) costs less to lose than it is worth.
	var drakeling = runner.put(g, 1, "beyond:clutch_drakeling")
	var worth = ai._value(g, drakeling)
	check(ai._loss(g, drakeling, worth) < worth, "losing an Eggbound unit costs less than its worth")
	# Slumber wants to be Frostbitten; a plain ally does not.
	var bear = runner.put(g, 1, "expansion1:cave_bear")
	var own = g.players[1]["board"][0]
	check(ai._disable_gain(g, 1, bear, "frostbite") > 0.0 and ai._disable_gain(g, 1, own, "frostbite") < 0.0,
		"Frostbite on a Slumber ally scores as a gain, on a plain ally as a loss")
	# The trade predictor sees an attacker's own When I attack buff (Overclock +2|+0).
	var enforcer = runner.put(g, 1, "beyond:corp_enforcer")
	check(ai._attack_buff(g, enforcer) == Vector2i(2, 0), "Overclock's +2|+0 is part of the attack: " + str(ai._attack_buff(g, enforcer)))
	# A Fortune planted near the top of the enemy deck is worth its effect, and making the enemy draw then helps.
	var plant = ai._score_effect(g, 1, {"op": "shuffle_into_deck", "side": "enemy", "card": "beyond:fortune_falling_tent", "within": 3}, -1)
	check(plant > 0.8, "a planted Fortune scores above a plain card: %.2f" % plant)
	check(ai._score_play(g, 1, g.card("beyond:read_the_cards"), -1) > ai._score_effect(g, 1, {"op": "draw", "side": "enemy", "amount": 1}, -1),
		"Read the Cards (plant, then the enemy draws) scores above a plain enemy draw")
	check(g.find_unit(foe["uid"]) != null and g.error == "", "scoring changed nothing in the battle")
	completed = true

func test_ai_plays_a_game_with_each_new_set():
	var d = runner.bundled_db()
	var normal = func(): return AIPlayer.new("auto", "normal")
	var champs = ["expansion1:champ_isveig", "beyond:champ_moxie", "beyond:champ_thorvaxis", "beyond:champ_ommu",
		"beyond:champ_juno", "astra_torment:champ_hollowmaw"]
	for i in range(champs.size()):
		var r = Versus.play(d, d.champions[champs[i]]["starter_deck"], d.champions["base:champ_kael"]["starter_deck"],
			normal, normal, 40 + i, i % 2)
		check(r["illegal"] == 0, "%s: every AI move is legal %s" % [champs[i], r["error"]])
		check(r["rounds"] > 1, "%s: the game was played" % champs[i])
	var hard = func(): return AIPlayer.new("auto", "hard")
	var rh = Versus.play(d, d.champions["beyond:champ_corvo"]["starter_deck"], d.champions["beyond:champ_vashka"]["starter_deck"],
		hard, hard, 77, 0)
	check(rh["illegal"] == 0, "hard AI with Balloons and drakes: every move is legal " + rh["error"])
	completed = true
