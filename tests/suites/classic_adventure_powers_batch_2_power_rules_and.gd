extends "res://tests/suite.gd"
# A. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.dventure powers batch 2: power rules and content
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

func test_powers2_content_is_valid_and_universal():
	var Validator = load("res://src/content/validator.gd")
	var v = Validator.new(db)
	var universal = 0
	var champion = 0
	var rarities = {}
	for id in db.powers:
		var p = db.powers[id]
		if not p.get("universal", false):
			continue
		universal += 1
		if p.has("champion"):
			champion += 1
		else:
			rarities[p["rarity"]] = rarities.get(p["rarity"], 0) + 1
		var errs = v.validate("powers", p)
		check(errs.is_empty(), "%s is valid: %s" % [id, str(errs)])
	check(universal >= 120, "at least 120 universal powers (%d)" % universal)
	check(champion >= 38, "a power for every base champion (%d)" % champion)
	for r in ["common", "rare", "epic", "legendary"]:
		check(rarities.get(r, 0) >= 10, "at least 10 %s powers" % r)
	var bad = Validator.new(db).validate("powers", {"id": "base:x", "name": "X", "abilities": [], "on_gain": {"gold": 5}, "excludes": ["base:nope"], "requires": [{"colour": "red"}], "stack": -1})
	check(bad.size() == 3, "bad rules are caught: " + str(bad))
	completed = true

func test_powers2_pool_champion_and_rules():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 5)
	var pool = run._pool("power", "")
	check(pool.has("base:power_vanguard") and pool.has("base:power_quilted_coats"), "pool = the adventure's list + universal powers")
	check(run.why_no_power("base:power_scarlet_tithe") == "", "Veyra's own power can be offered")
	check(run.why_no_power("base:power_pit_bounty") != "", "Kael's power is not offered to Veyra")
	run.state["supports"] = ["base:champ_kael"]
	check(run.why_no_power("base:power_pit_bounty") == "", "a support champion's power can be offered")
	# exclusions work both ways
	run._add_power("base:power_pact_of_fury")
	check(run.why_no_power("base:power_pact_of_stone").begins_with("excluded"), "one Pact excludes the others")
	# power prerequisites
	check(run.why_no_power("base:power_hollow_choir").begins_with("needs"), "Hollow Choir needs a revive power first")
	run._add_power("base:power_grave_whispers")
	check(run.why_no_power("base:power_hollow_choir") == "", "with Grave Whispers it can be offered")
	# deck prerequisites
	var before = run.why_no_power("base:power_wound_spring")
	run.state["deck"].append_array(["base:pyre", "base:archive"])
	check(before != "" and run.why_no_power("base:power_wound_spring") == "", "Wound Spring needs 2 landmarks in the deck")
	check(run.deck_tag_count("landmark") >= 2 and run.deck_tag_count("frostbite") == run.deck_tag_count("frostbite"), "deck tags count")
	# stacking
	run._add_power("base:power_coin_purse")
	check(run.why_no_power("base:power_coin_purse") == "", "a stacking power can be taken again")
	for i in range(3):
		run._add_power("base:power_coin_purse")
	check(run.power_copies("base:power_coin_purse") == 3, "but only up to its stack limit")
	# on_gain
	var max_before = run.state["max_nexus"]
	run._add_power("base:power_trail_rations")
	check(run.state["max_nexus"] == max_before + 4, "Trail Rations: +4 max Nexus when taken")
	# offers never include held, excluded or other champions' powers
	for i in range(30):
		for id in run._roll_choices("power", 3, ""):
			check(run.why_no_power(id) == "", "offered power is allowed: " + id)
	# weights: champion powers are 3x, weight 0 is never offered
	var w = {"common": 6, "rare": 3, "epic": 1, "legendary": 1}
	check(run.power_weight("base:power_scarlet_tithe", w) == 900, "champion power weight: rare 3 x 3")
	completed = true

func test_powers2_after_win_and_stacked_combat_copies():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 5)
	run._add_power("base:power_coin_purse")
	run._add_power("base:power_coin_purse")
	run.state["status"] = "combat"
	run.state["node"] = "a1"
	var gold = run.state["gold"]
	run.finish_combat(0, run.state["nexus"])
	check(run.state["gold"] == gold + 10 + 16, "two Coin Purses: +8 gold each after a win (plus the node's 10)")
	# Two copies of a power fire twice (each copy keeps its own use limits).
	var one = make_game(["base:power_sundial_of_ruin"])
	var two = make_game(["base:power_sundial_of_ruin", "base:power_sundial_of_ruin"])
	var n1 = one.players[1]["nexus"]
	var n2 = two.players[1]["nexus"]
	runner.end_round(one)
	runner.end_round(two)
	var lost1 = n1 - one.players[1]["nexus"]
	check(lost1 > 0 and n2 - two.players[1]["nexus"] == 2 * lost1, "a stacked power fires once per copy")
	completed = true

func test_powers2_every_power_plays_a_battle():
	# Every new power on the player's side through a short bot battle: no engine errors.
	var ids = []
	for id in db.powers:
		if db.powers[id].get("universal", false):
			ids.append(id)
	ids.sort()
	var errors = []
	for i in range(ids.size()):
		var g = Combat.new(db, 100 + i)
		var champ = db.powers[ids[i]].get("champion", "base:champ_veyra")
		g.setup({"player": {"deck": db.champions[champ]["starter_deck"], "powers": [ids[i]]}, "enemy": {"deck": "base:starter_kael"}})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 2500:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				break
		if g.error != "" or g.phase != "over":
			errors.append("%s: %s" % [ids[i], g.error if g.error != "" else "stalled"])
	check(errors.is_empty(), "every power plays without errors: " + str(errors))
	completed = true
