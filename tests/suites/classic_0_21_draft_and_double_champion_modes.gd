extends "res://tests/suite.gd"
# 0.21: draft and double-champion modes. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")
const T0 = 1796342400   # 2026-12-04 00:00 UTC, a Friday
const Modes = preload("res://src/adventure/modes.gd")

func test_draft_mode():
	var profile = SaveSystem.new().new_profile("tdraft")
	var m = Modes.new(db, profile)
	var built = m.build("base:mode_draft", T0, 6)
	check(built["opts"]["picks"] == 22 and built["opts"]["champion_copies"] == 3, "draft settings from modes.json")
	var run = AdventureRun.new(db)
	run.start(built["adventure"], "base:champ_orla", built["seed"], {"cards": ["base:spark"]}, [], "draft", built["opts"])
	var champ_card = db.champions["base:champ_orla"]["card"]
	check(run.state["status"] == "draft" and run.state["deck"].count(champ_card) == 3, "draft starts with the champion: " + str(run.state["deck"]))
	check(run.state["deck"].has("base:spark"), "level bonus cards are kept")
	check(run.state["draft"]["options"].size() == 3 and run.available_nodes().is_empty(), "three options; the map waits")
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(back.state["status"] == "draft" and back.state["draft"]["options"] == run.state["draft"]["options"], "draft survives save and load")
	var picks = 0
	while run.state["status"] == "draft" and picks < 40:
		var opts = run.state["draft"]["options"]
		check(opts.size() == 3 or opts.size() == run._draft_pool().size(), "offer size")
		for id in opts:
			check(not db.cards[id].get("champion", false) and not db.cards[id].get("token", false), "no champions or tokens offered")
		run.draft_pick(picks % 3)
		picks += 1
	check(picks == 22 and run.state["status"] == "map", "22 picks, then the map")
	check(run.state["deck"].size() == 3 + 1 + 22, "deck: champion, bonus and picks: %d" % run.state["deck"].size())
	var counts = {}
	for id in run.state["deck"]:
		counts[id] = counts.get(id, 0) + 1
	for id in counts:
		if id != champ_card:
			check(counts[id] <= 3, "at most 3 copies of " + id)
	check(not run.draft_pick(0), "no picks after the draft")
	var v = Validator.new(db)
	check(v.validate("adventures", built["adventure"]).is_empty(), "draft map validates")
	completed = true

func test_double_champion_mode():
	var run = AdventureRun.new(db)
	var built = Modes.new(db, SaveSystem.new().new_profile("tdouble")).build("base:mode_double", T0, 3)
	built["opts"]["second"] = "base:champ_tamsin"
	run.start(built["adventure"], "base:champ_veyra", 3, {}, [], "double", built["opts"])
	var deck = run.state["deck"]
	var size = db.deck_list(db.champions["base:champ_veyra"]["starter_deck"]).size()
	check(deck.size() == size, "deck keeps its size: %d vs %d" % [deck.size(), size])
	check(deck.count(db.champions["base:champ_tamsin"]["card"]) == 3, "three copies of the second champion")
	for id in db.champions["base:champ_tamsin"]["support_cards"]:
		check(deck.count(id) >= 2, "second champion's support card: " + id)
	check(deck.count(db.champions["base:champ_veyra"]["card"]) == db.deck_list(db.champions["base:champ_veyra"]["starter_deck"]).count(db.champions["base:champ_veyra"]["card"]), "first champion's copies kept")
	check(run.state["second_champion"] == "base:champ_tamsin" and run.state["supports"] == ["base:champ_tamsin"], "second champion recorded")
	check(not run._support_candidates("").has("base:champ_tamsin"), "the second champion is not offered as a support")
	runner.to_first_battle(run)
	var g = runner.play_run_battle(run)
	check(g.phase == "over", "a double-champion battle plays")
	var same = AdventureRun.new(db)
	built["opts"]["second"] = "base:champ_veyra"
	same.start(built["adventure"], "base:champ_veyra", 3, {}, [], "double", built["opts"])
	check(same.state["deck"].size() == size and not same.state.has("second_champion"), "the same champion twice changes nothing")
	completed = true

func test_ui_draft_and_double():
	var ui = runner.make_studio_ui("v021")
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.clock_override = T0
	ui.profile["adventures"]["won"] = 3
	ui.menus.show_adventure_champions("", "base:mode_double")
	check(ui.screen == "adventure_champions", "first champion picker")
	ui.menus.show_adventure_champions("", "base:mode_double", "base:champ_veyra")
	check(ui.screen == "partner", "the partner page asks for the second champion: %s" % ui.screen)
	ui.start_mode("base:mode_double", "base:champ_veyra", 4, "base:champ_veyra")
	check(ui.run == null and ui.message.contains("two different"), "two different champions needed")
	ui.start_mode("base:mode_double", "base:champ_veyra", 4, "base:champ_orla")
	check(ui.run != null and ui.run.state["second_champion"] == "base:champ_orla", "double run starts")
	ui.abandon_run()
	ui.start_mode("base:mode_draft", "base:champ_veyra", 4)
	check(ui.run.state["status"] == "draft", "draft run starts in the draft")
	var before = ui.render_count
	ui.show_run()
	check(ui.render_count == before + 1, "draft screen draws")
	var left = ui.run.state["draft"]["left"]
	ui.adventure_ui._on_draft(1)
	check(ui.run.state["draft"]["left"] == left - 1, "pick from the screen")
	ui.abandon_run()
	ui.clock_override = -1
	completed = true
