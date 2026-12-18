extends "res://tests/suite.gd"
# A. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.dventure
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func test_adventure_starts_on_map():
	var run = runner.new_run()
	var s = run.state
	var size = db.deck_list("base:starter_veyra").size()
	check(s["status"] == "map" and s["deck"].size() == size and s["nexus"] == 20, "start state")
	check(run.available_nodes() == ["a1"], "start node offered")
	check(not run.enter("f1"), "cannot jump to the boss")
	check(run.enter("a1") and s["status"] == "combat", "battle entered")
	check(run.available_nodes().is_empty(), "no moving mid-battle")
	var cfg = run.encounter_config()
	check(cfg["player"]["cards"].size() == size and cfg["enemy"]["nexus"] == run.enemy_base_nexus(run.node("a1")), "battle config uses run deck and enemy stats")
	completed = true

func test_adventure_victory_gives_rewards_and_loss_ends_run():
	var run = runner.new_run()
	run.enter("a1")
	check(run.finish_combat(0, 14), "win recorded")
	check(run.state["nexus"] == 14 and run.state["gold"] == 10, "nexus carries over, gold paid")
	check(run.state["status"] == "reward" and run.state["offer"]["options"].size() == 3, "card choice offered")
	var pick = run.state["offer"]["options"][1]
	check(run.choose_reward(1), "reward chosen")
	check(run.state["deck"].size() == db.deck_list("base:starter_veyra").size() + run.card_copies(pick) and run.state["deck"].filter(func(d): return db.base_of(d) == pick).size() > db.deck_list("base:starter_veyra").count(pick), "card added to deck (2 copies since the balance pass; units wear their reward item)")
	check(run.state["status"] == "map" and run.available_nodes() == ["ally0"], "support champion stop next")
	runner.skip_stop(run, "ally0")
	check(run.state["status"] == "map" and run.available_nodes() == ["b1", "b2", "b3"], "branch offered")
	var lost = runner.new_run()
	lost.enter("a1")
	lost.finish_combat(1, 0)
	check(lost.state["status"] == "lost" and lost.is_over(), "loss ends the run")
	completed = true

func test_adventure_power_choice_is_not_duplicated():
	var run = runner.new_run(5, "base:starter_veyra", true)
	check(run.available_nodes() == ["boon0"], "the run opens with a power")
	run.enter("boon0")
	var options = run.state["offer"]["options"]
	check(run.state["status"] == "reward" and options.size() == 3, "three powers offered")
	var unique = {}
	for o in options:
		unique[o] = true
		check(db.powers.has(o), "offer is a power")
	check(unique.size() == 3, "offers are distinct")
	run.choose_reward(0)
	check(run.state["powers"] == [options[0]], "power gained")
	check(run.state["deck"].size() == db.deck_list("base:starter_veyra").size(), "a power adds no cards")
	run.enter("a1")
	check(run.encounter_config()["player"]["powers"] == [options[0]], "power goes into battles")
	completed = true

func test_adventure_event_costs_and_rewards():
	var run = runner.new_run(6)
	run.enter("a1")
	run.finish_combat(0, 20)
	run.choose_reward(-1)
	runner.skip_stop(run, "ally0")
	run.enter("b2")
	check(run.state["status"] == "event" and run.event_options().size() == 3, "event shown")
	check(run.why_cannot_pick(1).contains("gold"), "cannot afford offering")
	check(run.pick_event(0), "bleed option taken")
	check(run.state["nexus"] == 17 and run.state["status"] == "reward" and run.state["offer"]["kind"] == "power", "cost paid and power offered")
	run.choose_reward(0)
	check(run.available_nodes() == ["c1", "c2"], "event leads on")
	completed = true

func test_adventure_shop_and_healer():
	var run = runner.new_run(7)
	run.state["position"] = "c1"
	run.state["completed"] = ["a1", "b1", "c1"]
	run.state["gold"] = 100
	run.state["nexus"] = 5
	check(run.enter("d1") and run.state["status"] == "shop", "shop entered")
	var items = run.state["offer"]["items"]
	check(items.size() in [5, 6] and items[4]["kind"] == "item" and (items.size() == 5 or items[5]["kind"] == "upgrade"), "3 cards, 1 power, 1 item and an upgrade for sale")
	var price = items[0]["price"]
	check(run.buy(0) and run.state["gold"] == 100 - price, "card bought")
	check(not run.buy(0), "cannot buy twice")
	check(run.why_cannot_remove(run.state["deck"].find("base:veyra")).contains("champion"), "champion protected")
	var size = run.state["deck"].size()
	check(run.remove_card(size - 1) and run.state["deck"].size() == size - 1, "card removed")
	check(not run.remove_card(0), "one removal per shop")
	run.state["gold"] = 0
	check(run.why_cannot_buy(1) == "Not enough gold.", "gold checked")
	check(run.leave() and run.available_nodes() == ["mid1"], "left shop: the mid-boss is next")
	run.state["position"] = "mid1"
	run.state["completed"].append("mid1")
	check(run.available_nodes() == ["e1", "e2"], "past the mid-boss")
	run.enter("e1")
	check(run.use_healer() and run.state["nexus"] == 13, "healer heals 8")
	check(run.available_nodes() == ["ext_0_0", "ext_0_1"], "the long road goes on (tools/adventure_length.py)")
	completed = true

func test_adventure_full_run_is_deterministic():
	var results = []
	for attempt in range(2):
		var run = runner.new_run(1234, "base:starter_orla")
		var guard = 0
		while not run.is_over() and guard < 200:
			guard += 1
			match run.state["status"]:
				"map":
					var opts = run.available_nodes()
					run.enter(opts[opts.size() - 1])
				"combat":
					var g = runner.play_run_battle(run)
					run.finish_combat(g.winner, g.players[0]["nexus"])
				"reward":
					run.choose_reward(0)
				"shop":
					for i in range(run.state["offer"]["items"].size()):
						run.buy(i)
					run.leave()
				"healer":
					run.use_healer()
				"removal", "trader":
					run.leave()
				"event":
					run.pick_event(run.event_options().size() - 1)
		check(run.is_over(), "run reaches an end")
		results.append(JSON.stringify(run.state))
	check(results[0] == results[1], "same seed and choices give the same run")
	completed = true

func test_run_saves_and_resumes_mid_battle():
	var saves = SaveSystem.new("user://test_runs")
	saves.delete_run("t")
	var run = runner.new_run(77)
	run.enter("a1")
	var g = Combat.new(db, run.state["combat"]["seed"])
	g.setup(run.encounter_config())
	var bot = AIPlayer.new("midrange")
	for i in range(25):
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if g.phase == "over" or not g.apply(bot.choose(g, p)):
			break
	run.record_combat(g.history)
	check(saves.save_run("t", run.state), "run saved")
	var loaded = saves.load_run("t")
	check(loaded != null and loaded["status"] == "combat", "run loaded")
	var resumed = AdventureRun.new(db, loaded)
	var g2 = Combat.new(db, resumed.state["combat"]["seed"])
	g2.setup(resumed.encounter_config())
	for a in resumed.state["combat"]["history"]:
		check(g2.apply(a), "replayed action is legal")
	check(JSON.stringify(g2.players) == JSON.stringify(g.players) and g2.round_num == g.round_num, "battle restored exactly")
	saves.delete_run("t")
	check(saves.load_run("t") == null, "run deleted")
	completed = true

func test_profile_migrates_to_current():
	var saves = SaveSystem.new("user://test_profiles_mig")
	var old = saves.migrate({"save_version": 1, "name": "x", "wins": 3.0, "losses": 1})
	check(old["save_version"] == SaveSystem.VERSION and old["wins"] == 3 and old["adventures"]["won"] == 0, "v1 profile upgraded")
	check(old["champions"] == {} and old["relics"] == {} and old["loadouts"] == {}, "v3 fields added")
	check(saves.migrate({"save_version": 9}) == null, "newer saves are refused")
	completed = true

func test_ui_plays_a_whole_adventure_and_resumes():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	var started = ui.profile["adventures"]["started"]
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	check(ui.screen == "adventure" and ui.run.state["status"] == "map", "map shown")
	var before = ui.render_count
	ui.adventure_ui._on_node("f1")
	check(ui.message != "" and ui.run.state["status"] == "map", "unreachable stop refused with a reason")
	check(ui.render_count > before, "map redrawn")
	ui.message = ""
	ui.adventure_ui._on_node("boon0")
	check(ui.run.state["status"] == "reward" and ui.run.state["offer"]["kind"] == "power", "the run opens with a power")
	ui.adventure_ui._on_reward(0)
	ui.adventure_ui._on_node("a1")
	check(ui.screen == "combat" and ui.battle_name == ui.run.node("a1")["name"], "battle opened from map")
	ui._on_confirm_mulligan()
	# Quit mid-battle, then resume in a fresh UI: the battle must come back exactly.
	var bot = AIPlayer.new("midrange")
	for i in range(6):
		if ui.game.phase != "over":
			ui._do(bot.choose(ui.game, 0))
	var snapshot = JSON.stringify(ui.game.players)
	ui.show_menu()
	ui.free()
	ui = runner.make_adventure_ui()
	check(ui.profile["adventures"]["started"] == started + 1, "run start recorded on profile")
	ui.resume_adventure()
	check(ui.screen == "combat" and JSON.stringify(ui.game.players) == snapshot, "battle resumed exactly")
	var guard = 0
	while not ui.run.is_over() and guard < 4000:
		guard += 1
		var s = ui.run.state["status"]
		if ui.screen == "combat":
			if ui.game.phase == "over":
				ui._on_battle_done()
			else:
				var before_step = ui.render_count
				ui._do(bot.choose(ui.game, 0))
				if ui.render_count <= before_step or ui.message != "":
					check(false, "battle UI failed: " + ui.message)
					break
		elif s == "map":
			var opts = ui.run.available_nodes()
			ui.adventure_ui._on_node(opts[0])
		elif s == "reward":
			ui.adventure_ui._on_reward(0)
		elif s == "shop":
			ui.adventure_ui._on_buy(0)
			ui.adventure_ui._on_remove(1)
			ui.adventure_ui._on_leave()
		elif s == "healer":
			ui.adventure_ui._on_heal()
		elif s == "removal":
			ui.adventure_ui._on_leave()
		elif s == "event":
			ui.adventure_ui._on_pick(2)
	check(ui.run.is_over(), "adventure finished through the UI")
	var won = ui.run.state["status"] == "won"
	var rec_before = ui.profile["adventures"]["won"] + ui.profile["adventures"]["lost"]
	check(ui.run.state.get("applied", false), "result applied when the results screen opened")
	ui._apply_run_result()
	ui.end_run()
	check(ui.screen == "menu" and ui.run == null, "back at menu")
	check(ui.profile["adventures"]["won"] + ui.profile["adventures"]["lost"] == rec_before, "result recorded once")
	check(not won or ui.profile["adventures"]["completed"].get("base:adv_ashen_road", 0) > 0, "completion counted")
	check(ui.saves.load_run("default") == null, "finished run removed")
	ui.free()
	completed = true
