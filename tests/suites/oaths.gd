extends "res://tests/suite.gd"
# Oaths (src/adventure/oaths.gd, content/base/powers/oaths.json from tools/oaths_batch1.py): a harmful power sworn
# after an elite or a boss that turns into its Vow after 3 more wins, or stays for good when a battle is lost.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"

func _run(seed_value = 9):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, seed_value)
	return run

func _stop(run, type, last = false):
	for n in run.adventure()["nodes"]:
		if n.get("type", "") == type and n.get("next", []).is_empty() == last:
			return n["id"]
	return ""

# Wins (or loses) the battle at a stop, then skips every reward it offers except an Oath offer (left open).
func _fight(run, node_id, won = true):
	run.state["node"] = node_id
	run.state["status"] = "combat"
	run.finish_combat(0 if won else 1, int(run.state["nexus"]))
	var guard = 0
	while run.state["status"] == "reward" and str(run.state["offer"].get("pool", "")) != Oaths.POOL and guard < 20:
		run.choose_reward(-1)
		guard += 1

func test_oaths_and_vows_come_in_pairs():
	var oaths = Oaths.all_oaths(db)
	check(oaths.size() == 8, "eight Oaths (%d)" % oaths.size())
	var ok = true
	for id in oaths:
		var vow = str(db.powers[id]["oath"]["becomes"])
		if not db.powers.has(vow) or db.powers[vow].get("vow_of", "") != id or db.powers[vow].get("rarity", "") != "legendary":
			ok = false
		if db.powers[id].get("universal", false) or db.powers[vow].get("universal", false):
			ok = false
	check(ok, "every Oath turns into a legendary Vow, and neither joins the open power pool")
	var run = _run()
	var normal = run._pool("power", "")
	check(not normal.any(func(id): return Oaths.is_oath(db, id) or Oaths.is_vow(db, id)), "normal power offers never hold Oaths or Vows")
	completed = true

func test_an_elite_win_offers_an_oath():
	var run = _run()
	var elite = _stop(run, "elite")
	check(elite != "", "the adventure has an elite before the end")
	_fight(run, elite)
	check(run.state["status"] == "reward" and run.state["offer"]["pool"] == Oaths.POOL, "after the elite an Oath is offered")
	var opts = run.state["offer"]["options"]
	check(opts.size() == Oaths.OFFER and opts.all(func(id): return Oaths.is_oath(db, id)), "two Oaths to choose from")
	run.choose_reward(-1)
	check(run.state.get("oaths", {}).is_empty() and not run.state["powers"].any(func(id): return Oaths.is_oath(db, id)), "Oaths can be skipped")
	var last = _stop(run, "boss", true)
	check(last != "" and not Oaths.offer_here(run, run.node(last)), "the final boss offers none")
	run.state["guided"] = "guided"
	check(not Oaths.offer_here(run, run.node(elite)), "guided runs offer none")
	completed = true

func test_three_wins_keep_the_oath():
	var run = _run()
	var elite = _stop(run, "elite")
	var fight = _stop(run, "encounter")
	_fight(run, elite)
	var oath = run.state["offer"]["options"][0]
	var vow = str(db.powers[oath]["oath"]["becomes"])
	run.choose_reward(0)
	check(run.state["powers"].has(oath) and Oaths.active(run) == oath, "the Oath is sworn")
	check(Oaths.progress(run, oath) == "0 of 3 wins", "no wins yet (%s)" % Oaths.progress(run, oath))
	check(Oaths.pool(run).is_empty(), "one Oath at a time")
	_fight(run, fight)
	_fight(run, fight)
	check(Oaths.progress(run, oath) == "2 of 3 wins" and run.state["powers"].has(oath), "two wins: still the Oath")
	_fight(run, fight)
	check(not run.state["powers"].has(oath) and run.state["powers"].has(vow), "the third win turns it into its Vow")
	check(Oaths.progress(run, oath) == "kept" and Oaths.active(run) == "", "the Oath is kept")
	check(not Oaths.pool(run).has(oath) and not Oaths.pool(run).is_empty(), "another Oath may be sworn, not the same one")
	completed = true

func test_a_loss_breaks_the_oath():
	var run = _run()
	run.state["revives"] = 1
	run._add_power("base:oath_empty_purse")
	check(run.run_rule("price_percent") == 50, "the harm works while sworn (prices +50%%: %d)" % run.run_rule("price_percent"))
	var fight = _stop(run, "encounter")
	_fight(run, fight)
	_fight(run, fight, false)
	check(Oaths.progress(run, "base:oath_empty_purse") == "broken", "a lost battle breaks it")
	run.use_revive()
	for i in range(4):
		_fight(run, fight)
	check(run.state["powers"].has("base:oath_empty_purse") and not run.state["powers"].has("base:vow_empty_purse"), "a broken Oath never turns")
	check(run.run_rule("price_percent") == 50, "and its harm stays")
	completed = true

func test_vow_and_oath_in_battle():
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var games = []
	for powers in [[], ["base:oath_embers"]]:
		var c = Combat.new(db, 3)
		c.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
		c.apply({"type": "mulligan", "player": 0, "indices": []})
		c.apply({"type": "mulligan", "player": 1, "indices": []})
		games.append(c)
	check(int(games[1].players[0]["nexus"]) == int(games[0].players[0]["nexus"]) - 4, "Oath of Embers costs 4 Nexus at Game Start")
	var low = Combat.new(db, 3)
	low.setup({"player": {"cards": filler, "powers": ["base:oath_embers"], "nexus": 6}, "enemy": {"cards": filler}})
	low.apply({"type": "mulligan", "player": 0, "indices": []})
	low.apply({"type": "mulligan", "player": 1, "indices": []})
	check(int(low.players[0]["nexus"]) == 6, "a low Nexus is spared")
	var run = _run()
	run._add_power("base:vow_empty_purse")
	check(run.run_rule("price_percent") == -30 and run.run_rule("gold_percent") == 30, "the Golden Vow lowers prices and raises gold")
	completed = true
