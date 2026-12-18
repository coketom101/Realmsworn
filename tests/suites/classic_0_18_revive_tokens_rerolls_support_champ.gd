extends "res://tests/suite.gd"
# 0.18: revive tokens, rerolls, support champions, saved relic builds. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Progression = preload("res://src/progression/progression.gd")
const Validator = preload("res://src/content/validator.gd")

func test_revive_tokens():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 5, {"revives": 1})
	check(run.state["revives"] == 1, "revive from start bonuses")
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	var nexus = run.state["nexus"]
	var first_seed = run.state["combat"]["seed"]
	run.finish_combat(1, 0)
	check(run.state["status"] == "defeated" and not run.is_over(), "a loss with a revive waits: " + run.state["status"])
	check(run.state["nexus"] == nexus, "Nexus as before the battle")
	check(run.use_revive(), "revive used")
	check(run.state["status"] == "combat" and run.state["revives"] == 0 and run.state["combat"]["history"].is_empty(), "battle restarts")
	check(run.state["combat"]["seed"] != first_seed, "new shuffle")
	check(run.state["stats"]["revives_used"] == 1, "revive counted")
	check(not run.use_revive(), "no revive outside a defeat")
	run.finish_combat(1, 0)
	check(run.state["status"] == "lost", "second loss without revives ends the run")
	var run2 = AdventureRun.new(db)
	run2.start(ADV, "base:champ_veyra", 5, {"revives": 2})
	runner.skip_stop(run2, "boon0")
	run2.enter("a1")
	run2.finish_combat(1, 0)
	check(run2.give_up() and run2.state["status"] == "lost" and run2.state["revives"] == 2, "giving up keeps the tokens unused")
	var run3 = AdventureRun.new(db)
	run3.start(ADV, "base:champ_veyra", 5)
	runner.skip_stop(run3, "boon0")
	run3.enter("a1")
	run3.finish_combat(1, 0)
	check(run3.state["status"] == "lost", "no revives: the run ends at once")
	var saved = AdventureRun.new(db)
	saved.start(ADV, "base:champ_veyra", 5, {"revives": 1})
	runner.skip_stop(saved, "boon0")
	saved.enter("a1")
	saved.finish_combat(1, 0)
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(saved.state)))
	check(back.state["status"] == "defeated" and back.use_revive(), "a defeat survives save and load")
	var prog = Progression.new(db, SaveSystem.new().new_profile("t18"))
	prog.record("base:champ_veyra")["xp"] = prog.total_xp_for_level("base:champ_veyra", 7)
	var b = prog.start_bonuses("base:champ_veyra")
	check(b["revives"] == 1 and b["rerolls"] == 1, "level 7 gives a revive and a reroll: " + str(b))
	prog.record("base:champ_veyra")["xp"] = prog.total_xp_for_level("base:champ_veyra", 50)
	b = prog.start_bonuses("base:champ_veyra")
	check(b["revives"] == 2 and b["rerolls"] == 3, "level 50 totals")
	completed = true

func test_rerolls():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 8, {"rerolls": 2})
	check(run.why_cannot_reroll() != "" and not run.reroll(), "nothing to reroll on the map")
	runner._won_first_battle(run)
	check(run.state["status"] == "reward" and run.state["offer"]["kind"] == "card", "card reward after the battle")
	var old = run.state["offer"]["options"].duplicate()
	check(run.reroll(), "reroll")
	var fresh = run.state["offer"]["options"]
	check(fresh.size() == old.size(), "same number of options")
	var shared = fresh.filter(func(x): return old.has(x))
	check(shared.is_empty(), "new options: %s vs %s" % [str(old), str(fresh)])
	check(run.state["rerolls"] == 1 and run.state["stats"]["rerolls_used"] == 1, "reroll spent")
	check(run.reroll() and run.state["rerolls"] == 0, "second reroll")
	check(not run.reroll() and run.why_cannot_reroll() == "No rerolls left.", "out of rerolls")
	check(run.choose_reward(0) and run.state["status"] == "map", "a rerolled option can be taken")
	# Power, relic and item offers reroll too.
	var run2 = AdventureRun.new(db)
	run2.start(ADV, "base:champ_veyra", 8, {"rerolls": 3})
	run2.enter("boon0")
	check(run2.state["offer"]["kind"] == "power", "power reward")
	var before = run2.state["offer"]["options"].duplicate()
	check(run2.reroll() and run2.state["offer"]["options"] != before, "power offer rerolled")
	completed = true

func test_support_champions():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 9)
	runner._won_first_battle(run)
	run.choose_reward(-1)
	check(run.available_nodes() == ["ally0"], "a support champion stop always follows the first battle")
	var size = run.state["deck"].size()
	check(run.enter("ally0") and run.state["status"] == "reward", "support stop opens a choice")
	var offer = run.state["offer"]
	check(offer["kind"] == "champion" and offer["options"].size() == 3, "three champions offered")
	check(not offer["options"].has("base:champ_veyra"), "your own champion is never offered")
	var pick = offer["options"][0]
	var champ = db.champions[pick]
	check(run.choose_reward(0), "support champion chosen")
	var deck = run.state["deck"]
	check(deck.count(champ["card"]) == 2, "two copies of the champion card")
	for id in champ["support_cards"]:
		check(deck.any(func(x): return db.base_of(x) == id and x.contains("@")), "support card added with an item: " + id)
	check(deck.size() == size + 2 + champ["support_cards"].size(), "deck grew by champion and support cards")
	check(run.state["supports"] == [pick], "support recorded")
	check(not run._support_candidates("").has(pick), "a champion already in the deck is not offered again")
	# A pool limits the offer; copies set how many champion cards join.
	var adv = db.adventures[ADV].duplicate(true)
	adv["id"] = "test:adv_support"
	adv["pools"]["champions"] = ["base:champ_veyra", "base:champ_orla", "base:champ_kael"]
	for n in adv["nodes"]:
		if n["id"] == "ally0":
			n["reward"] = {"choose": "champion", "count": 3, "copies": 1, "support_items": 0}
	db.adventures[adv["id"]] = adv
	var run2 = AdventureRun.new(db)
	run2.start(adv["id"], "base:champ_veyra", 9)
	runner._won_first_battle(run2)
	run2.choose_reward(-1)
	run2.enter("ally0")
	var opts = run2.state["offer"]["options"].duplicate()
	opts.sort()
	check(opts == ["base:champ_kael", "base:champ_orla"], "pool minus your champion: " + str(opts))
	var chosen = run2.state["offer"]["options"][0]
	run2.choose_reward(0)
	check(run2.state["deck"].count(db.champions[chosen]["card"]) == 1, "copies 1")
	for id in db.champions[chosen]["support_cards"]:
		check(run2.state["deck"].has(id), "support_items 0: plain support card " + id)
	# The support champion plays and levels like any champion in battle.
	runner.skip_stop(run2, "b3")
	run2.enter("c1")
	var g = Combat.new(db, 3)
	g.setup(run2.encounter_config())
	check(g.players[0]["deck"].size() + g.players[0]["hand"].size() == run2.state["deck"].size(), "battle deck includes support cards")
	db.adventures.erase(adv["id"])
	# Validation.
	var v = Validator.new(db)
	var bad = db.adventures[ADV].duplicate(true)
	bad["id"] = "x:adv"
	check(v.validate("adventures", bad).is_empty(), "Ashen Road copy with a support stop validates: " + str(v.validate("adventures", bad)))
	bad["pools"]["champions"] = ["base:nobody"]
	bad["nodes"][0]["reward"] = {"choose": "champion", "copies": 9}
	bad["nodes"][2]["reward"] = {"choose": "item", "target": "everyone", "then": {"choose": "nothing"}}
	var errs = v.validate("adventures", bad)
	check(errs.size() >= 2, "unknown pool champion and bad copies refused: " + str(errs))
	check(errs.any(func(e): return e.contains("target")) and errs.any(func(e): return e.contains("then") and e.contains("choose")), "bad target and chained reward refused: " + str(errs))
	var ch = db.champions["base:champ_orla"].duplicate(true)
	ch["id"] = "x:champ"
	ch["support_cards"] = ["base:not_a_card"]
	check(not v.validate("champions", ch).is_empty(), "unknown support card refused")
	for cid in db.champions:
		check(db.champions[cid].get("support_cards", []).size() == 2, cid + " has two support cards")
	completed = true

func test_saved_relic_builds():
	var profile = SaveSystem.new().new_profile("t18b")
	var prog = Progression.new(db, profile)
	var who = "base:champ_veyra"
	prog.record(who)["xp"] = prog.total_xp_for_level(who, 10)
	for rid in ["base:relic_whetstone", "base:relic_ember_coal", "base:relic_sturdy_boots", "base:relic_old_tome"]:
		prog.grant_relic(rid)
	check(prog.loadout(who).size() == 3, "three slots at level 10")
	prog.equip_relic(who, 0, "base:relic_whetstone")
	prog.equip_relic(who, 2, "base:relic_ember_coal")
	check(prog.save_relic_build(who, "  Aggro ") == "", "build saved")
	check(prog.relic_builds(who).size() == 1 and prog.relic_builds(who)[0]["name"] == "Aggro", "name trimmed")
	check(prog.save_relic_build(who, "") != "", "a build needs a name")
	prog.equip_relic(who, 0, "base:relic_sturdy_boots")
	prog.equip_relic(who, 2, "")
	prog.equip_relic(who, 1, "base:relic_whetstone")
	prog.save_relic_build(who, "Tank")
	check(prog.relic_builds(who).size() == 2, "second build")
	var problems = prog.apply_relic_build(who, 0)
	check(problems.is_empty(), "build applies: " + str(problems))
	check(prog.loadout(who) == ["base:relic_whetstone", "", "base:relic_ember_coal"], "loadout restored, relics can move slots: " + str(prog.loadout(who)))
	prog.equip_relic(who, 1, "base:relic_old_tome")
	check(prog.save_relic_build(who, "Aggro") == "" and prog.relic_builds(who).size() == 2, "same name replaces")
	check(prog.relic_builds(who)[0]["relics"][1] == "base:relic_old_tome", "replaced build has the new relic")
	# A lower-level champion or a missing relic: what fits is equipped, the rest is reported.
	profile["relics"].erase("base:relic_ember_coal")
	prog.record(who)["xp"] = 0
	problems = prog.apply_relic_build(who, 0)
	check(prog.loadout(who) == ["base:relic_whetstone"], "slot 1 equipped at level 1: " + str(prog.loadout(who)))
	check(problems.size() == 2, "locked slots reported: " + str(problems))
	check(prog.delete_relic_build(who, 0) and prog.relic_builds(who).size() == 1, "build deleted")
	check(not prog.delete_relic_build(who, 5) and prog.apply_relic_build(who, 5).size() == 1, "bad index refused")
	for i in range(10):
		prog.save_relic_build(who, "B%d" % i)
	check(prog.relic_builds(who).size() == Progression.MAX_BUILDS, "build limit")
	var migrated = SaveSystem.new().migrate({"save_version": 3, "name": "old"})
	check(typeof(migrated["relic_builds"]) == TYPE_DICTIONARY, "old saves get relic builds")
	completed = true

func test_ui_revive_reroll_support_and_builds():
	var ui = runner.make_studio_ui("v018")
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:champ_veyra", 21)
	var run = ui.run
	check(run != null, "adventure started")
	run.state["revives"] = 1
	run.state["rerolls"] = 1
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	run.finish_combat(1, 0)
	var before = ui.render_count
	ui.show_run()
	check(ui.render_count == before + 1 and run.state["status"] == "defeated", "defeat screen with a revive")
	ui.adventure_ui._on_revive()
	check(ui.screen == "combat" and run.state["revives"] == 0, "revive restarts the battle on screen")
	run.finish_combat(0, 15)
	ui.show_run()
	var old = run.state["offer"]["options"].duplicate()
	ui.adventure_ui._on_reroll()
	check(run.state["rerolls"] == 0 and run.state["offer"]["options"] != old, "reroll button")
	ui.adventure_ui._on_reward(-1)
	ui.adventure_ui._on_node("ally0")
	check(run.state["offer"]["kind"] == "champion", "support champion screen")
	before = ui.render_count
	ui.show_run()
	check(ui.render_count == before + 1, "support offers draw")
	ui.adventure_ui._on_reward(1)
	check(run.state["supports"].size() == 1 and run.state["status"] == "map", "support chosen from the screen")
	ui.adventure_ui.show_map()
	ui.abandon_run()
	# Relic builds on the champion screen.
	var who = "base:champ_veyra"
	ui.profile["relic_builds"] = {}
	ui.progression.grant_relic("base:relic_whetstone")
	ui.progression.equip_relic(who, 0, "base:relic_whetstone")
	ui.menus.champion_tab = "relics"
	var box = LineEdit.new()
	box.text = "Main"
	ui.menus._on_save_build(who, box)
	check(ui.progression.relic_builds(who).size() == 1 and ui.message == "Build saved.", "save build from the screen")
	ui.progression.equip_relic(who, 0, "")
	ui.menus._on_apply_build(who, 0)
	check(ui.progression.loadout(who)[0] == "base:relic_whetstone" and ui.message == "Build equipped.", "equip build from the screen")
	ui.menus._on_delete_build(who, 0)
	check(ui.progression.relic_builds(who).is_empty(), "delete build from the screen")
	box.free()
	completed = true
