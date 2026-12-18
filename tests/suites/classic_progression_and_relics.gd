extends "res://tests/suite.gd"
# P. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.rogression and relics
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Progression = preload("res://src/progression/progression.gd")

func test_levels_follow_the_xp_table():
	var pr = Progression.new(db, runner.fresh_profile())
	var c = "base:champ_veyra"
	var steps = db.progression["base:default_levels"]["xp_to_next"]
	check(pr.level(c) == 1, "starts at level 1")
	var reached = pr.add_xp(c, steps[0] - 1)
	check(pr.level(c) == 1 and reached.is_empty(), "one XP short")
	reached = pr.add_xp(c, 1)
	check(pr.level(c) == 2 and reached == [2], "level 2 reached")
	pr.add_xp(c, 10000000)
	check(pr.level(c) == 50, "capped at 50")
	check(pr.xp_progress(c) == [0, 0], "no next level at max")
	completed = true

func test_level_rewards_change_adventure_start():
	var pr = Progression.new(db, runner.fresh_profile())
	var c = "base:champ_veyra"
	var base = pr.start_bonuses(c)
	check(base["relic_slots"] == 1 and base["max_nexus"] == 0, "level 1 bonuses")
	pr.add_xp(c, pr.total_xp_for_level(c, 10))
	var b = pr.start_bonuses(c)
	check(b["relic_slots"] == 3 and b["max_nexus"] > 0 and b["start_gold"] > 0, "level 10 bonuses")
	check(b["cards"].has("base:leech"), "champion-specific level reward")
	check(pr.owned("base:relic_crimson_vial") == 1, "signature relic granted on level-up")
	var run = AdventureRun.new(db)
	run.start(ADV, c, 3, b, ["base:relic_crimson_vial"])
	check(run.state["max_nexus"] == 20 + b["max_nexus"] and run.state["gold"] == b["start_gold"], "bonuses applied to the run")
	check(run.state["deck"].size() == db.deck_list("base:starter_veyra").size() + 1, "bonus card in deck")
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	check(run.encounter_config()["player"]["powers"].has("base:relic_crimson_vial"), "relic active in battle")
	completed = true

func test_relic_loadout_rules():
	var prof = runner.fresh_profile()
	var pr = Progression.new(db, prof)
	var c = "base:champ_orla"
	check(pr.loadout(c) == [""], "one empty slot at level 1")
	check(pr.why_cannot_equip(c, 0, "base:relic_old_tome").contains("own"), "must own relic")
	pr.grant_relic("base:relic_old_tome")
	pr.grant_relic("base:relic_crimson_vial")
	check(pr.why_cannot_equip(c, 0, "base:relic_crimson_vial").contains("Only"), "champion-only relic")
	check(pr.why_cannot_equip(c, 1, "base:relic_old_tome").contains("locked"), "slot 2 locked")
	check(pr.equip_relic(c, 0, "base:relic_old_tome") and pr.equipped_relics(c) == ["base:relic_old_tome"], "equipped")
	pr.add_xp(c, pr.total_xp_for_level(c, 4))
	check(pr.loadout(c).size() == 2, "second slot unlocked")
	check(pr.why_cannot_equip(c, 1, "base:relic_old_tome").contains("already"), "no duplicates")
	completed = true

func test_relic_works_in_combat():
	var g = make_game(["base:relic_ember_coal"])
	var before = g.players[1]["nexus"]
	runner.end_round(g)
	check(g.players[1]["nexus"] == before - 2, "relic dealt 2 at Round Start")
	completed = true

func test_unlock_and_run_result():
	var prof = runner.fresh_profile()
	var pr = Progression.new(db, prof)
	check(pr.why_locked("base:champ_kael") != "", "Kael starts locked")
	var run = runner.new_run(8, "base:champ_veyra")
	run.state["status"] = "won"
	run.state["xp"] = 340
	run.state["relics_found"] = ["base:relic_old_tome"]
	var result = pr.apply_run(run.state)
	check(result["xp"] == 340 and pr.record("base:champ_veyra")["xp"] == 340, "XP added")
	check(result["levels"].size() >= 1, "levelled up")
	check(pr.owned("base:relic_old_tome") == 1, "found relic kept")
	check(pr.is_unlocked("base:champ_kael"), "Kael unlocked by a win")
	check(pr.record("base:champ_veyra")["adventures"][ADV]["won"] == 1, "champion adventure history")
	completed = true

func test_boss_gives_relic_choice_and_xp():
	var run = runner.new_run(9, "base:champ_veyra")
	run.state["position"] = "ext_3_0"   # the rest stop before the boss (tools/adventure_length.py)
	run.state["completed"] = ["a1", "b1", "c1", "d1", "e1", "ext_3_0"]
	run.enter("f1")
	run.finish_combat(0, 10)
	check(run.state["status"] == "reward" and run.state["offer"]["kind"] == "relic", "relic offered by boss")
	var pick = run.state["offer"]["options"][0]
	check(db.relics.has(pick) and not db.relics[pick].has("champion"), "only general relics offered")
	run.choose_reward(0)
	check(run.state["status"] == "reward" and run.state["offer"]["kind"] == "loot", "boss loot follows the relic")
	run.choose_reward(-1)
	check(run.state["status"] == "won" and run.state["relics_found"] == [pick], "relic found")
	var xp = db.adventures[ADV]["xp"]
	check(run.state["xp"] == xp["per_win"] + xp["completion"], "XP for win and completion")
	completed = true
