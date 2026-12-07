extends "res://tests/suite.gd"
# Champion-fit power offers (2026-12-07, Thomas: powers sorted around each champion with a random chance of
# rubbish ones, and a setting for the odds): slot 1 leans to the champion's plan powers (assets/power_fit.json from
# tools/power_fit.py), slot 2 to its synergy buckets, slot 3 is open. Setting power_offers: wild / mixed / focused.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

# The base champion with the most base plan powers (so the test holds as content grows).
func _best_champion():
	var table = AdventureRun.power_fit_table()
	var best = ""
	var most = -1
	for cid in db.champions:
		var n = table.get(cid, []).filter(func(p): return db.powers.has(p)).size()
		if n > most:
			most = n
			best = cid
	return best

func _plan_share(style, champ, offers = 60):
	var run = AdventureRun.new(db)
	run.offer_style = style
	run.start("base:adv_ashen_road", champ, 7)
	var plan = run.plan_powers()
	var hits = 0
	for i in range(offers):
		var out = run._roll_choices("power", 3, "")
		if not out.is_empty() and plan.has(out[0]):
			hits += 1
	return 100.0 * hits / offers

func test_power_fit_table_covers_every_champion():
	var table = AdventureRun.power_fit_table()
	check(not table.is_empty(), "assets/power_fit.json loads")
	for cid in db.champions:
		check(table.has(cid), "plan powers listed for " + cid)
	completed = true

func test_setting_defaults_to_mixed():
	check(SettingsModel.value({}, "power_offers") == "mixed", "default is the balanced preset")
	check(SettingsModel.value({"power_offers": "focused"}, "power_offers") == "focused", "focused kept")
	check(SettingsModel.value({"power_offers": "silly"}, "power_offers") == "mixed", "unknown values fall back")
	check(SettingsModel.TAB_KEYS["gameplay"].has("power_offers"), "on the Gameplay tab")
	var run = AdventureRun.new(db)
	check(run.offer_style == "mixed", "a run without the setting uses the default")
	completed = true

func test_focused_leans_more_than_wild():
	var champ = _best_champion()
	var wild = _plan_share("wild", champ)
	var mixed = _plan_share("mixed", champ)
	var focused = _plan_share("focused", champ)
	check(focused >= 75.0, "focused: first slot is a plan power most of the time (%.0f%%)" % focused)
	check(mixed >= 40.0 and mixed < focused, "mixed: about half (%.0f%%)" % mixed)
	check(wild < mixed, "wild leans least (%.0f%%)" % wild)
	completed = true

func test_open_slot_still_offers_anything():
	# The third slot is never narrowed: over many offers it shows powers outside the plan and the buckets.
	var champ = _best_champion()
	var run = AdventureRun.new(db)
	run.offer_style = "focused"
	run.start("base:adv_ashen_road", champ, 3)
	var plan = run.plan_powers()
	var outside = 0
	for i in range(40):
		var out = run._roll_choices("power", 3, "")
		if out.size() == 3 and not plan.has(out[2]) and not run.power_fits(out[2], "style"):
			outside += 1
	check(outside >= 5, "the wildcard slot brings off-plan powers (%d of 40)" % outside)
	completed = true

func test_unknown_champion_falls_back_to_buckets():
	# Studio champions are not in power_fit.json: the plan slot takes main-bucket powers and the offer stays full.
	var run = AdventureRun.new(db)
	run.offer_style = "focused"
	run.start("base:adv_ashen_road", _best_champion(), 5)
	run.state["champion_id"] = "custom:nobody"
	var leans = run.power_leans(run._pool("power", ""), 3)
	check(not leans.has("plan"), "no plan list: the plan lean widens or stays open: %s" % [leans])
	var out = run._roll_choices("power", 3, "")
	check(out.size() == 3, "still three powers: %s" % [out])
	completed = true
