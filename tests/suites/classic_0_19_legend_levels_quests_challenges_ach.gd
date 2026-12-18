extends "res://tests/suite.gd"
# 0.19: legend levels, quests, challenges, achievements. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const ADV = "base:adv_ashen_road"
const Validator = preload("res://src/content/validator.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const StudioModel = preload("res://src/studio/studio_model.gd")
const Goals = preload("res://src/progression/goals.gd")
const DAY = 86400
const T0 = 1796342400   # 2026-12-04 00:00 UTC, a Friday

func test_quest_rotation_and_periods():
	var gq = runner._fresh_goals()
	check(Goals.period_key("daily", T0) == "2026-12-04" and Goals.period_key("monthly", T0) == "2026-12", "period keys")
	check(Goals.period_key("weekly", T0) == Goals.period_key("weekly", T0 + 2 * DAY), "Friday to Sunday is one week")
	check(Goals.period_key("weekly", T0) != Goals.period_key("weekly", T0 + 3 * DAY), "a new week on Monday")
	check(Goals.seconds_left("daily", T0 + 3600) == DAY - 3600, "daily reset at midnight")
	check(Goals.seconds_left("weekly", T0) == 3 * DAY, "weekly reset on Monday")
	check(Goals.seconds_left("monthly", T0) == 28 * DAY, "monthly reset on the 1st")
	check(gq.refresh(T0), "first refresh picks quests")
	check(gq.active("daily").size() == 3 and gq.active("weekly").size() == 3 and gq.active("monthly").size() == 2, "rotation sizes from legend.json")
	for period in ["daily", "weekly", "monthly"]:
		for id in gq.active(period):
			check(db.quests[id]["period"] == period, id + " belongs to " + period)
	var same = runner._fresh_goals("tg2")
	same.refresh(T0 + 5000)
	check(same.active("daily") == gq.active("daily"), "same day, same quests on any profile")
	check(not gq.refresh(T0 + 7000), "nothing changes later the same day")
	var days = {}
	for i in range(6):
		gq.refresh(T0 + i * DAY)
		days[str(gq.active("daily"))] = true
	check(days.size() > 1, "daily quests change between days")
	# Champion quests only appear for unlocked champions.
	var achievements = gq.achievements()
	check(achievements.size() >= 33, "achievements loaded: %d" % achievements.size())
	completed = true

func test_quest_progress_claim_and_legend():
	var gq = runner._fresh_goals("tg3")
	gq.refresh(T0)
	var slot = gq.goals()["periods"]["daily"]
	slot["quests"] = ["base:q_d_battles3", "base:q_d_support", "base:q_d_boss"]
	gq.goals()["periods"]["monthly"]["quests"] = ["base:q_m_nightmare", "base:q_m_adv10"]
	check(not gq.can_claim("base:q_d_battles3") and gq.claim("base:q_d_battles3").is_empty(), "nothing to claim yet")
	var out = gq.record_run(runner._fake_run("base:champ_veyra"), 2, T0 + 100)
	check(gq.progress("base:q_d_battles3") == 3 and gq.is_done("base:q_d_battles3"), "battle quest done (capped at target)")
	check(gq.is_done("base:q_d_support") and gq.is_done("base:q_d_boss"), "support and boss quests done")
	check(out["quests_done"].has("base:q_d_battles3") and out["quests_done"].has("base:q_a_first"), "newly done quests and achievements listed: " + str(out["quests_done"]))
	check(not gq.is_done("base:q_m_nightmare"), "the Ashen Road is not a Nightmare")
	check(gq.progress("base:q_m_adv10") == 1, "monthly challenge counts the win")
	check(out["legend_xp"] == 150 + 40, "legend XP from the win and 4 battles: %d" % out["legend_xp"])
	var gems = gq.prog.currency("gemstones")
	var xp_before = gq.goals()["legend_xp"]
	check(gq.claim("base:q_d_battles3").size() >= 0 and gq.is_claimed("base:q_d_battles3"), "claimed")
	check(gq.prog.currency("gemstones") == gems + 20 and gq.goals()["legend_xp"] == xp_before + 60, "reward paid")
	check(not gq.can_claim("base:q_d_battles3"), "a quest pays once")
	# Achievements use lifetime totals and pay once; champion achievements need that champion.
	check(gq.is_done("base:q_a_first") and gq.claim("base:q_a_first") != null and gq.is_claimed("base:q_a_first"), "achievement claimed")
	gq.record_run(runner._fake_run("base:champ_veyra"), 0, T0 + 200)
	gq.record_run(runner._fake_run("base:champ_orla"), 0, T0 + 300)
	check(gq.progress("base:q_champ_veyra") == 2 and gq.progress("base:q_champ_orla") == 1, "champion achievements count per champion")
	gq.record_run(runner._fake_run("base:champ_veyra", false, 1), 0, T0 + 400)
	check(gq.progress("base:q_champ_veyra") == 2, "a loss does not count as a win")
	gq.record_run(runner._fake_run("base:champ_veyra"), 0, T0 + 500)
	var frag = gq.prog.currency("fragments:base:champ_veyra")
	gq.claim("base:q_champ_veyra")
	check(gq.prog.currency("fragments:base:champ_veyra") == frag + 15, "champion fragments go to that champion")
	# Next day: daily progress resets, unclaimed quests from yesterday are gone.
	gq.refresh(T0 + DAY)
	check(gq.goals()["periods"]["daily"]["progress"].is_empty() and gq.goals()["periods"]["daily"]["key"] == "2026-12-05", "daily reset")
	check(not gq.can_claim("base:q_d_support") or gq.active("daily").has("base:q_d_support"), "yesterday's quest can't be claimed")
	check(gq.goals()["periods"]["monthly"]["progress"].get("base:q_m_adv10", 0) == 4, "the month keeps going")
	# Legend levels pay their rewards.
	var g2 = runner._fresh_goals("tg4")
	var wild = g2.prog.currency("wild_fragments")
	var stones = g2.prog.currency("gemstones")
	var reached = g2.add_legend_xp(300 + 340)
	check(reached == [2, 3] and g2.legend_level() == 3, "legend levels reached: " + str(reached))
	check(g2.prog.currency("wild_fragments") == wild + 5 and g2.prog.currency("gemstones") == stones + 40, "legend rewards paid")
	check(g2.legend_progress() == [0, 380], "progress into level 3: " + str(g2.legend_progress()))
	g2.add_legend_xp(10000000)
	check(g2.legend_level() == 50 and g2.legend_progress() == [0, 0], "legend max level")
	completed = true

func test_quests_validation_and_packs():
	var v = Validator.new(db)
	for id in db.quests:
		check(v.validate("quests", db.quests[id]).is_empty(), id + " validates: " + str(v.validate("quests", db.quests[id])))
	var bad = {"id": "x:q", "name": "Bad", "text": "", "period": "hourly", "stat": "hats_worn", "target": 0, "champion": "base:nobody",
		"reward": {"legend_xp": -5, "rubies": 3, "relics": ["base:nope"]}, "colour": "red"}
	var errs = v.validate("quests", bad)
	check(errs.size() >= 7, "bad period, stat, target, champion, legend XP, currency, relic and field refused: " + str(errs))
	check(Vocab.GOAL_STATS.size() >= 13 and Vocab.QUEST_PERIODS.has("achievement"), "vocabulary")
	check(db.legend.has("base:legend") and db.legend["base:legend"]["xp_to_next"].size() == 49, "legend table loaded")
	# The studio makes a valid quest from its template.
	var t = StudioModel.template("quests")
	t["id"] = "custom:q_test"
	check(v.validate("quests", t).is_empty(), "studio template validates: " + str(v.validate("quests", t)))
	completed = true

func test_ui_quests_screen_and_run_end():
	var ui = runner.make_studio_ui("v019")
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.profile["goals"] = {}
	ui.goals = Goals.new(ui.db, ui.profile, ui.progression)
	ui.clock_override = T0
	var before = ui.render_count
	ui.menus.show_quests()
	check(ui.screen == "quests" and ui.render_count == before + 1, "quests screen draws")
	ui.goals.goals()["periods"]["daily"]["quests"] = ["base:q_d_battles3", "base:q_d_play", "base:q_d_gold"]
	ui.start_adventure(ADV, "base:champ_veyra", 5)
	ui.run.state["status"] = "won"
	ui.run.state["stats"]["wins"] = 5
	ui.run.state["completed"] = ["a1", "c1", "f1"]
	ui.show_run()
	var result = ui.run.state["result"]
	check(result["legend_xp"] == 200 and result["quests_done"].has("base:q_d_battles3"), "run end records quests and legend XP: " + str(result))
	check(ui.goals.goals()["lifetime"].get("bosses_won", 0) == 1, "boss counted from the completed stops")
	ui.end_run()
	ui.menus.show_quests()
	ui.menus._on_claim("base:q_d_battles3")
	check(ui.goals.is_claimed("base:q_d_battles3") and ui.message.begins_with("Claimed"), "claim from the screen")
	ui.menus._on_quest_filter("all")
	check(ui.screen == "quests", "achievement filter")
	ui.show_menu()
	check(ui.screen == "menu", "menu shows the quests entry")
	var reloaded = ui.saves.load_profile(ui.PROFILE)
	check(reloaded["goals"]["periods"]["daily"]["claimed"].has("base:q_d_battles3"), "claims are saved on the profile")
	ui.clock_override = -1
	completed = true
