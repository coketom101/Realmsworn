extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.onstellations and currencies
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Progression = preload("res://src/progression/progression.gd")

func test_constellation_unlocks_and_replaces():
	var pr = Progression.new(db, runner.fresh_profile())
	var c = "base:champ_veyra"
	var con = pr.active_constellation(c)
	check(con == "base:const_veyra", "default variant")
	check(pr.why_cannot_unlock(con, "s2").contains("first"), "prerequisite enforced")
	check(pr.why_cannot_unlock(con, "s1").contains("fragments"), "cost enforced")
	pr.add_currency("fragments:" + c, 30)
	check(pr.unlock_node(con, "s1") and pr.currency("fragments:" + c) == 20, "s1 unlocked and paid")
	check(pr.start_bonuses(c)["powers"] == ["base:star_veyra_1"], "1-star power active")
	pr.add_currency("wild_fragments", 100)
	pr.add_currency("star_crystals", 1)
	check(pr.unlock_node(con, "s2"), "s2 with fragments")
	check(pr.currency("fragments:" + c) == 0 and pr.currency("wild_fragments") == 95, "wild fragments cover the shortfall")
	check(pr.unlock_node(con, "s3"), "s3 unlocked")
	var b = pr.start_bonuses(c)
	# Since the uniqueness rewrite (2026-12-07) Veyra's 3-star is a power of its own beside the 1-star.
	check(b["powers"].has("base:star_veyra_3") and b["powers"].has("base:star_veyra_1"), "3-star stands beside the 1-star")
	check(b["powers"].has("base:star_veyra_2"), "2-star power applies")
	check(b["max_nexus"] == 2, "2-star bonus applies")
	check(pr.stars(c) == 3, "3 stars")
	completed = true

func test_constellation_variants_and_sandbox():
	var prof = runner.fresh_profile()
	var pr = Progression.new(db, prof)
	var c = "base:champ_veyra"
	check(pr.constellations_for(c).size() == 4, "her three star sets and the iron variant")
	check(pr.set_active_constellation(c, "base:const_veyra_iron"), "switched")
	prof["settings"]["all_stars"] = true
	var b = pr.start_bonuses(c)
	check(b["powers"].has("base:star_veyra_iron_3") and not b["powers"].has("base:star_veyra_iron_1"), "variant powers")
	check(b["powers"].has("base:star_veyra_6") and b["powers"].has("base:bonus_wonder_bulwark"), "6-star and wonder star")
	check(pr.stars(c) == 6, "all six stars for testing")
	check(not pr.set_active_constellation(c, "base:const_orla"), "cannot use another champion's constellation")
	var run = AdventureRun.new(db)
	run.start(ADV, c, 5, b)
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	var g = Combat.new(db, run.state["combat"]["seed"])
	g.setup(run.encounter_config())
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.error == "" and g.players[0]["board"].size() >= 1, "star power summoned at Game Start")
	completed = true

func test_run_rewards_currencies():
	var pr = Progression.new(db, runner.fresh_profile())
	var run = runner.new_run(8, "base:champ_orla")
	run.state["status"] = "won"
	run.state["stats"]["wins"] = 4
	var result = pr.apply_run(run.state)
	var eco = db.economy["base:economy_normal"]
	var expected = int(eco["adventure_rewards"][ADV]["win"]["fragments"]) + 4 * int(eco["per_battle_win"]["fragments"])
	check(pr.currency("fragments:base:champ_orla") == expected, "champion fragments earned")
	check(pr.currency("gemstones") > 0 and result["currencies"].has("star_crystals"), "other currencies")
	var fast = runner.fresh_profile()
	fast["settings"]["economy"] = "base:economy_fast"
	var pr2 = Progression.new(db, fast)
	pr2.apply_run(run.state)
	check(pr2.currency("fragments:base:champ_orla") == expected * 5, "accelerated economy multiplies")
	completed = true
