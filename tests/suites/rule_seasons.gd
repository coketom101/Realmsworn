extends "res://tests/suite.gd"
# Rule seasons (2026-12-10, src/adventure/seasons.gd): a run-wide rule every two weeks, with an off switch.
const Seasons = preload("res://src/adventure/seasons.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const ADV = "base:adv_ashen_road"
const DAY = 86400

func _start(ui, live = true, on = true):
	ui.seasons_live = live
	ui.profile["settings"]["rule_seasons"] = on   # the saved test profile may hold an earlier test's choice
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:champ_veyra", 81)
	return ui.run

func test_seasons_turn_every_two_weeks():
	var anchor = int(Seasons.data()["anchor"])
	var count = Seasons.data()["seasons"].size()
	check(count >= 8, "eight seasons or more: %d" % count)
	check(Seasons.index_at(anchor) == 0 and Seasons.index_at(anchor + 13 * DAY) == 0, "one season lasts two weeks")
	check(Seasons.index_at(anchor + 14 * DAY) == 1, "then the next")
	check(Seasons.index_at(anchor + 14 * DAY * count) == 0, "and round again")
	check(Seasons.index_at(anchor - DAY) == count - 1, "dates before the anchor still work")
	check(Seasons.days_left(anchor + 4 * DAY) == 10, "days left: %d" % Seasons.days_left(anchor + 4 * DAY))
	check(Seasons.next_name(anchor) == str(Seasons.data()["seasons"][1]["name"]), "the next season is named")
	var ids = {}
	for i in range(count):
		var s = Seasons.current(db, anchor + i * 14 * DAY)
		check(not s.is_empty() and not s["player_powers"].is_empty() and not s["enemy_powers"].is_empty(), "season %d has both sides' powers" % i)
		ids[s["id"]] = true
		for pw in s["player_powers"] + s["enemy_powers"]:
			check(db.powers.has(pw), "power loaded: " + pw)
	check(ids.size() == count, "season ids are different")
	completed = true

func test_a_run_keeps_its_season():
	var ui = runner.make_adventure_ui()
	var anchor = int(Seasons.data()["anchor"])
	ui.clock_override = anchor + 3 * DAY   # the first season: banners
	var run = _start(ui)
	var s = run.state.get("season", {})
	check(s.get("id", "") == "banners", "the run carries this season: " + str(s))
	check(run.season_powers() == ["base:power_warlords_banner"] and not run.state["powers"].has("base:power_warlords_banner"), "the season power is not a held power")
	check(run.run_rule("gold_percent") >= 10, "the season's run rule: %d" % run.run_rule("gold_percent"))
	ui.clock_override = anchor + 20 * DAY   # a new season does not change a run under way
	check(run.state["season"]["id"] == "banners", "the run keeps its season")
	# Into the first battle: both sides' season powers.
	ui.adventure_ui._on_node(run.adventure()["start"]["nodes"][0])
	if run.state["status"] == "reward":
		run.choose_reward(-1)
	run.enter(run.available_nodes()[0])
	check(run.state["status"] == "combat", "first battle")
	var cfg = run.encounter_config()
	check(cfg["enemy"]["powers"].has("base:power_thick_hide"), "enemies have the season's power")
	check(cfg["player"]["powers"].has("base:power_warlords_banner"), "you have the season's power: " + str(cfg["player"]["powers"]))
	check(run.stop_enemy_powers(run.current_node()).any(func(e): return e[0] == "base:power_thick_hide"), "the stop preview shows it")
	ui.saves.delete_run(ui.PROFILE)
	ui.clock_override = -1
	completed = true

func test_seasons_off_switch_and_world_map():
	var ui = runner.make_adventure_ui()
	ui.clock_override = int(Seasons.data()["anchor"]) + DAY
	check(not _start(ui, null).state.has("season"), "tools and tests get no season unless they ask")
	check(not _start(ui, true, false).state.has("season"), "the off switch")
	check(SettingsModel.TAB_KEYS["gameplay"].has("rule_seasons") and SettingsModel.DEFAULTS["rule_seasons"] == true, "a gameplay setting, on by default")
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["settings"]["rule_seasons"] = false
	ui.menus.world_map().open()
	check(ui.screen_root.find_child("SeasonTile", true, false) == null, "no season tile while off")
	ui.profile["settings"]["rule_seasons"] = true
	ui.menus.world_map().open()
	var tile = ui.screen_root.find_child("SeasonTile", true, false)
	check(tile != null and tile.tooltip_text.contains("Season of Banners"), "the world map shows this season")
	tile.pressed.emit()
	check(ui.screen == "settings" and ui.menus.settings_screen.tab == "gameplay", "its tile opens the setting")
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.clock_override = -1
	completed = true
