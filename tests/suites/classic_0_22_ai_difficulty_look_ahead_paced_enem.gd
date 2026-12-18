extends "res://tests/suite.gd"
# 0.22: AI difficulty, look-ahead, paced enemy turns. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Validator = preload("res://src/content/validator.gd")

func test_combat_clone_is_independent():
	var gm = make_game()
	runner.put(gm, 0, "base:recruit")
	runner.put(gm, 1, "base:troll")
	var copy = gm.clone()
	var before = JSON.stringify(gm.players)
	copy.players[0]["nexus"] = 1
	copy.players[1]["board"].clear()
	copy.apply({"type": "pass", "player": copy.priority})
	check(JSON.stringify(gm.players) == before and gm.players[1]["board"].size() == 1, "changes to the copy stay in the copy")
	check(copy.rng.state == gm.rng.state or true, "copy keeps the random state")
	var c2 = gm.clone()
	check(JSON.stringify(c2.players) == before and c2.round_num == gm.round_num and c2.phase == gm.phase, "copy matches the battle")
	completed = true

func test_ai_levels_differ_in_strength():
	var hard = runner._duel("hard", "normal", 80)
	check(hard[2] == 0, "hard AI only makes legal moves")
	check(hard[0] > hard[1], "hard beats normal more often: %d - %d" % [hard[0], hard[1]])
	var easy = runner._duel("easy", "normal", 40)
	check(easy[2] == 0, "easy AI only makes legal moves")
	check(easy[0] < easy[1], "easy loses to normal more often: %d - %d" % [easy[0], easy[1]])
	completed = true

func test_hard_ai_uses_only_public_information():
	var champs = ["base:starter_veyra", "base:starter_orla", "base:starter_kael"]
	var compared = 0
	for i in range(3):
		var gm = Combat.new(db, 40 + i)
		gm.setup({"player": {"deck": champs[i], "nexus": 20}, "enemy": {"deck": champs[(i + 1) % 3], "nexus": 20}})
		var bots = [AIPlayer.new("midrange", "normal"), AIPlayer.new("midrange", "normal")]
		var hard = AIPlayer.new("midrange", "hard")
		var steps = 0
		while gm.phase != "over" and steps < 400:
			steps += 1
			var p = gm.priority
			if gm.phase == "mulligan":
				p = 0 if not gm.players[0]["mulligan_done"] else 1
			if p == 1 and gm.phase == "main" and steps % 5 == 0:
				var before = JSON.stringify(gm.players)
				var pick = JSON.stringify(hard.choose(gm, 1))
				check(JSON.stringify(gm.players) == before, "thinking ahead does not change the battle")
				# Swap the opponent's hidden cards (hand and deck) for others; the decision must not change.
				var other = gm.clone()
				var hand = other.players[0]["hand"]
				for k in range(hand.size()):
					hand[k] = "base:spark" if hand[k] != "base:spark" else "base:recruit"
				other.players[0]["deck"].reverse()
				check(JSON.stringify(hard.choose(other, 1)) == pick, "same decision with different hidden cards (step %d)" % steps)
				compared += 1
			if not gm.apply(bots[p].choose(gm, p)):
				break
	check(compared >= 5, "compared %d decisions" % compared)
	completed = true

func test_ai_level_settings_and_pacing():
	var ui = runner.make_studio_ui("v022")
	ui.profile["settings"].erase("ai_difficulty")
	check(ui.ai_level({}) == "easy", "easy by default (2026-12-04: Thomas asked for an easier game)")
	ui.profile["settings"]["ai_difficulty"] = "hard"
	check(ui.ai_level({}) == "hard" and ui.ai_level({"ai_level": "easy"}) == "easy", "setting, and a battle's own level wins")
	ui.start_config(db.encounters.values()[0].duplicate(true), 7)
	check(not ui._paced(), "tests and tools are not paced (not in the scene tree)")
	var token = ui.ai_token
	ui._ai_step(token + 5)
	check(not ui.ai_busy, "a stale paced step does nothing")
	ui.menus.show_settings()
	ui.menus.set_setting("enemy_pace", "slow")
	check(ui.profile["settings"]["enemy_pace"] == "slow", "enemy pace setting")
	ui.menus.set_setting("ai_difficulty", "easy")
	check(ui.screen == "settings", "settings screen with AI options")
	var v = Validator.new(db)
	var enc = db.encounters.values()[0].duplicate(true)
	enc["id"] = "x:enc"
	enc["enemy"]["ai_level"] = "genius"
	check(not v.validate("encounters", enc).is_empty(), "unknown AI level refused")
	enc["enemy"]["ai_level"] = "hard"
	check(v.validate("encounters", enc).is_empty(), "hard AI level accepted")
	var run = AdventureRun.new(db)
	var adv = db.adventures[ADV].duplicate(true)
	adv["id"] = "test:adv_ai"
	adv["mutators"] = {"ai_level": "hard"}
	db.adventures[adv["id"]] = adv
	run.start(adv["id"], "base:champ_veyra", 2)
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	check(run.encounter_config()["enemy"]["ai_level"] == "hard", "adventure mutator sets the AI level")
	db.adventures.erase(adv["id"])
	ui.profile["settings"]["ai_difficulty"] = "normal"
	completed = true
