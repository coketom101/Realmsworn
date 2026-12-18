extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eward profiles and settings
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Progression = preload("res://src/progression/progression.gd")
const Validator = preload("res://src/content/validator.gd")

func test_reward_profiles_studio_settings_and_payout():
	var ui = runner.make_studio_ui("eco")
	ui.show_studio()
	var s = ui.studio
	s.select_kind("economy")
	s.on_new()
	var id = s.selected
	check(id.begins_with("custom:") and s.model.validate_entry("economy", s.model.get_entry("economy", id)).is_empty(), "new reward profile is valid")
	s.working["multiplier"] = 3
	s.working["default_rewards"]["win"]["relics"] = ["base:relic_whetstone"]
	s.working["adventure_rewards"][ADV] = {"win": {"stardust": 40}, "loss": {"fragments": 1}}
	s.commit()
	check(s.model.validate_entry("economy", s.model.get_entry("economy", id)).is_empty(), "edited profile valid: " + str(s.model.validate_entry("economy", s.model.get_entry("economy", id))))
	s.on_save()
	check(ui.db.economy.has(id), "saved profile is loaded by the game")
	ui.menus.show_settings()
	check(ui.screen == "settings", "settings screen opens")
	ui.menus.set_economy(id)
	check(ui.profile["settings"]["economy"] == id and ui.progression.economy()["id"] == id, "reward profile chosen in settings")
	ui.menus.set_setting("speed", "fast")
	check(ui.step_delay < 0.4, "replay pace setting applies")
	ui.menus.set_setting("speed", "normal")
	# Payout with the custom profile: adventure table, multiplier, relic on a win.
	var run = AdventureRun.new(ui.db)
	run.start(ADV, "base:champ_veyra", 3)
	run.state["status"] = "won"
	run.state["stats"]["wins"] = 0
	var before = ui.progression.currency("stardust")
	var result = ui.progression.apply_run(run.state)
	check(ui.progression.currency("stardust") == before + 120, "adventure table x3: %d" % (ui.progression.currency("stardust") - before))
	ui.menus.set_economy("base:economy_normal")
	# Default table (relic) applies to adventures without their own table.
	var eco = ui.db.economy[id].duplicate(true)
	eco["adventure_rewards"] = {}
	var prof = runner.fresh_profile()
	var pr = Progression.new(ui.db, prof)
	ui.db.economy[id] = eco
	prof["settings"]["economy"] = id
	var res2 = pr.apply_run(run.state)
	check(res2.get("relics", []).has("base:relic_whetstone") and int(prof["relics"].get("base:relic_whetstone", 0)) > 0, "relic paid on a win")
	# Validation.
	var v = Validator.new(ui.db)
	var bad = eco.duplicate(true)
	bad["id"] = "custom:bad"
	bad["default_rewards"]["loss"] = {"relics": ["base:relic_whetstone"], "gold_bars": 3}
	bad["adventure_rewards"] = {"base:nowhere": {}}
	var errs = v.validate("economy", bad)
	check(errs.size() >= 3, "relics on a loss, unknown currency and unknown adventure refused: " + str(errs))
	completed = true
