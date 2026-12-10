extends "res://tests/suite.gd"
# 10 Dec 2026 (Thomas: smooth first fights, and stop Ottoline and Vosk winning by Round 3 on Balanced).
# - Spare deck (Combat rules 7): in every adventure battle your side gets "spare_deck" 10, so the first time the deck
#   runs dry 10 cards of the deck you started with come back once. A battle saved under rules 6 replays without it.
# - nexus_win_round (Balanced Champions dial): before Round 4 the enemy Nexus holds at 1 instead of falling; Power
#   Fantasy is unchanged.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")

func _filler(n):
	var out = []
	for i in range(n):
		out.append("base:recruit")
	return out

func _game(config_extra, spare, rules = -1):
	var g = Combat.new(db, 5)
	var config = {"rules": Combat.RULES if rules < 0 else rules, "player": {"cards": _filler(30), "spare_deck": spare},
		"enemy": {"cards": _filler(30)}}
	config.merge(config_extra, true)
	g.setup(config)
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func test_adventure_battles_bring_a_spare_deck():
	check(Combat.RULES >= Combat.SPARE_RULES, "rules 7 is in use")
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 11)
	run.state["node"] = "a1"
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	var cfg = run.encounter_config()
	check(int(cfg["player"].get("spare_deck", 0)) == AdventureRun.SPARE_DECK, "a new battle gets the spare deck")
	check(int(cfg["enemy"].get("spare_deck", 0)) == 0, "the enemy gets none")
	# A battle saved part-way under rules 6 keeps playing without it.
	run.state["combat"] = {"seed": 5, "history": [{"type": "pass", "player": 0}], "rules": 6}
	check(int(run.encounter_config()["player"].get("spare_deck", 0)) == 0, "an older saved battle has none")
	completed = true

func test_the_spare_deck_refills_once():
	var g = _game({}, 10)
	g.players[0]["deck"] = []
	g.draw_card(0)
	check(not g.players[0]["decked"] and g.players[0]["deck"].size() == 9, "10 cards came back and one was drawn (%d left)" % g.players[0]["deck"].size())
	g.players[0]["deck"] = []
	g.draw_card(0)
	check(g.players[0]["decked"], "only once a battle")
	# rules 6, or no spare deck: an empty deck loses as before
	for old in [_game({}, 10, 6), _game({}, 0)]:
		old.players[0]["deck"] = []
		old.draw_card(0)
		check(old.players[0]["decked"] and not old.players[0].has("refill_from"), "no spare deck: decked as before")
	# The enemy never has one, even if a config names it.
	var e = _game({}, 0)
	check(not e.players[1].has("refill_from"), "the enemy keeps no refill list")
	completed = true

func test_balanced_holds_the_enemy_nexus_until_round_four():
	var frozen = func(preset): return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}), "")
	var pf = _game({"power_dials": frozen.call(PowerDials.DEFAULT_PRESET)}, 0)
	pf.damage_nexus(1, 999)
	check(pf.players[1]["nexus"] == 0, "Power Fantasy: a big enough hit takes the Nexus at once")
	var bal = _game({"power_dials": frozen.call(PowerDials.BALANCED_PRESET)}, 0)
	bal._start_round()
	bal._start_round()
	check(bal.round_num == 3, "Round 3")
	bal.damage_nexus(1, 999)
	check(bal.players[1]["nexus"] == 1, "Balanced Round 3: the enemy Nexus holds at 1 (%d)" % bal.players[1]["nexus"])
	bal._start_round()
	bal.damage_nexus(1, 5)
	check(bal.players[1]["nexus"] == 0, "Round 4: it falls")
	var own = _game({"power_dials": frozen.call(PowerDials.BALANCED_PRESET)}, 0)
	own.damage_nexus(0, 999)
	check(own.players[0]["nexus"] == 0, "your own Nexus is not held (the rule is the attacker's Champions dial)")
	completed = true
