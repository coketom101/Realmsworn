extends "res://tests/suite.gd"
# 0.17: adventures 2-5 and Nightmare. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")

func test_nexus_half_boss_phase():
	db.powers["test:phase"] = {"id": "test:phase", "name": "Phase", "abilities": [
		{"trigger": "nexus_half", "effects": [{"op": "add_counter", "counter": "phase", "amount": 1}, {"op": "summon", "card": "base:wisp"}]}]}
	var g = make_game()
	g.players[1]["powers"] = ["test:phase"]
	g.players[1]["nexus"] = 20
	g.players[1]["max_nexus"] = 20
	g.damage_nexus(1, 9)
	g._resolve_events()
	check(g.players[1]["counters"].get("phase", 0) == 0, "not yet at half")
	g.damage_nexus(1, 1)
	g._resolve_events()
	check(g.players[1]["counters"].get("phase", 0) == 1 and g.players[1]["board"].size() == 1, "fires at half and summons")
	g.damage_nexus(1, 3)
	g._resolve_events()
	check(g.players[1]["counters"].get("phase", 0) == 1, "only once per battle")
	db.powers.erase("test:phase")
	completed = true

func test_encounter_setup_and_mutators_reach_the_battle():
	var run = AdventureRun.new(db)
	run.start("base:adv_rift_below", "base:champ_veyra", 3)
	run.state["status"] = "combat"
	run.state["node"] = "i1"
	run.state["combat"] = {"seed": 5, "history": []}
	var cfg = run.encounter_config()
	check(cfg["enemy"]["board"] == ["base:bone_wisp"] and cfg["enemy"]["gems"] == 3, "boss starting board and mana: " + str(cfg["enemy"]))
	var g = Combat.new(db, 5)
	g.setup(cfg)
	check(g.players[1]["board"].size() == 1 and g.players[1]["gems"] == 2, "the boss starts with its board (gems count up at Round 1)")
	# The Ashen Road boss's card items reach the battle now.
	var ash = AdventureRun.new(db)
	ash.start("base:adv_ashen_road", "base:champ_veyra", 3)
	ash.state["status"] = "combat"
	ash.state["node"] = "f1"
	var acfg = ash.encounter_config()
	check(acfg["enemy"]["items"].size() == 2, "boss items passed to the battle")
	var g2 = Combat.new(db, 5)
	g2.setup(acfg)
	check(g2.players[1]["deck"].any(func(x): return x == "base:duelist@base:item_padded_vest"), "boss deck holds its items")
	# Nightmare mutators.
	var nm = AdventureRun.new(db)
	nm.start("base:adv_nightmare_crown", "base:champ_veyra", 3)
	nm.state["status"] = "combat"
	nm.state["node"] = "a1"
	var ncfg = nm.encounter_config()
	var plain = db.adventures["base:adv_crown_of_ash"]["nodes"][1]["enemy"]["nexus"]
	check(ncfg["enemy"]["nexus"] == nm.enemy_base_nexus(nm.node("a1")) and ncfg["enemy"]["nexus"] > plain + 6, "Nightmare adds enemy Nexus (on top of the stop-type multiplier)")
	check(ncfg["enemy"]["powers"].has("base:nightmare_vigor") and ncfg["enemy"]["powers"].has("base:nightmare_dread"), "Nightmare powers")
	check(ncfg["enemy"]["items"].has({"card": "base:recruit", "item": "base:item_whetstone"}), "Nightmare enemy items")
	completed = true

func test_adventure_unlocks_and_picker():
	var ui = runner.make_studio_ui("adventures")
	var pr = ui.progression
	ui.profile["adventures"]["won"] = 0
	ui.profile["adventures"]["completed"] = {}
	check(pr.why_adventure_locked("base:adv_frostmere") == "", "Frostmere is open from the start")
	check(pr.why_adventure_locked("base:adv_undercity").contains("Win 1"), "Undercity needs a win")
	check(pr.why_adventure_locked("base:adv_nightmare_crown").contains("Crown of Ash"), "Nightmare needs its adventure finished")
	ui.profile["adventures"]["won"] = 5
	ui.profile["adventures"]["completed"] = {"base:adv_ashen_road": 1}
	check(pr.why_adventure_locked("base:adv_crown_of_ash") == "" and pr.why_adventure_locked("base:adv_nightmare_ashen_road") == "", "unlocked by wins and completions")
	ui.profile["adventures"]["won"] = 0
	ui.profile["adventures"]["completed"] = {}
	var order = ui.menus.adventure_order()
	check(order[0] == "base:adv_ashen_road" and order.size() == ui.db.adventures.size(), "easiest first: " + str(order))
	check(db.adventures[order.back()].get("nightmare", false), "Nightmares last")
	var before = ui.render_count
	ui.menus.show_adventures()
	ui.menus.show_adventure_champions("base:adv_frostmere")
	check(ui.render_count == before + 2 and ui.screen == "adventure_champions", "list and champion picker draw")
	ui.start_adventure("base:adv_undercity", "base:champ_veyra", 4)
	check(ui.run == null and ui.message.contains("Win 1"), "a locked adventure can't start")
	completed = true

func test_validator_adventure_unlocks_mutators_and_enemy_setup():
	var v = Validator.new(db)
	var adv = db.adventures["base:adv_frostmere"].duplicate(true)
	adv["id"] = "x:adv"
	check(v.validate("adventures", adv).is_empty(), "Frostmere copy validates: " + str(v.validate("adventures", adv)))
	adv["unlock"] = {"completed": ["base:nowhere"]}
	adv["mutators"] = {"enemy_powers": ["base:not_a_power"], "enemy_nexus": 500}
	adv["nodes"][1]["enemy"]["board"] = ["base:not_a_card"]
	adv["nodes"][1]["enemy"]["gems"] = 40
	var errs = v.validate("adventures", adv)
	check(errs.size() >= 5, "bad unlock, mutator power, mutator Nexus, board card and gems refused: " + str(errs))
	completed = true

func test_new_adventures_play_through():
	for aid in ["base:adv_frostmere", "base:adv_undercity", "base:adv_rift_below", "base:adv_crown_of_ash", "base:adv_nightmare_ashen_road", "base:adv_nightmare_crown"]:
		var run = AdventureRun.new(db)
		run.start(aid, "base:champ_rhoswen", 11)
		var guard = 0
		while not run.is_over() and guard < 200:
			guard += 1
			match run.state["status"]:
				"map":
					var opts = run.available_nodes()
					run.enter(opts[0])
				"combat":
					var g = runner.play_run_battle(run)
					run.finish_combat(g.winner, g.players[0]["nexus"])
				"reward":
					run.choose_reward(0)
				"shop", "healer", "removal":
					if run.state["status"] == "healer":
						run.use_healer()
					else:
						run.leave()
				"event":
					run.pick_event(run.event_options().size() - 1)
				"defeated":
					# a lost battle with a revive token left waits for a choice
					if not run.use_revive():
						run.give_up()
		check(run.is_over(), aid + " reaches an end: " + run.state["status"])
	completed = true
