extends "res://tests/suite.gd"
# The Ascent (2026-12-10, src/adventure/ascent.gd): a ladder of difficulty levels built on curses. Each level adds one
# rule, winning at the highest level opens the next, the first clear of a level pays a reward.
const Ascent = preload("res://src/adventure/ascent.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const WinMarks = preload("res://src/progression/win_marks.gd")
const Goals = preload("res://src/progression/goals.gd")
const Validator = preload("res://src/content/validator.gd")
const CHAMP = "base:champ_veyra"
const HARD_ADV = "base:adv_undercity"   # 3 stars: counts for the climb
const EASY_ADV = "base:adv_ashen_road"  # 1 star: does not

func _named(node, wanted) -> Variant:
	var hit = null
	for c in node.get_children():
		if c.is_queued_for_deletion():
			continue
		var h = _named(c, wanted)
		if h != null:
			hit = h
	if hit == null and node.name == wanted:
		return node
	return hit

func _run(level, extra = [], adv = HARD_ADV):
	var run = AdventureRun.new(db)
	run.start(adv, CHAMP, 11, {}, [], "", {"curses": Ascent.curses_for(db, level) + extra})
	return run

func _won(adv, level, extra = {}):
	var st = {"status": "won", "adventure": adv, "champion_id": CHAMP, "xp": 0, "stats": {"wins": 3}, "ascent": level}
	st.merge(extra, true)
	return st

func test_levels_load_and_add_up():
	check(Ascent.max_level(db) == 20, "twenty levels: %d" % Ascent.max_level(db))
	var v = Validator.new(db)
	var bad = []
	for n in range(1, 21):
		var id = Ascent.level_id(db, n)
		check(id != "" and db.curses[id]["name"].begins_with("Ascent %d:" % n), "level %d is named for its place: %s" % [n, id])
		bad.append_array(v.validate("curses", db.curses[id]))
		var list = Ascent.curses_for(db, n)
		check(RunExtras.heat(db, list) == n, "the heat at Ascent %d is %d" % [n, RunExtras.heat(db, list)])
		check(Ascent.level_of(db, list) == n and RunExtras.valid_curses(db, list) == list, "every level up to %d fits together" % n)
	check(bad.is_empty(), "the in-game validator takes every level: %s" % [bad.slice(0, 3)])
	var at7 = Ascent.curses_for(db, 7)
	check(at7.has("base:ascent_07") and not at7.has("base:ascent_01"), "Iron Ranks replaces Stubborn Ranks")
	check(Ascent.rules_text(db, 20).size() == 17, "three levels replace earlier ones, so 17 rules at the top")
	check(not RunExtras.curse_ids(db).any(func(id): return Ascent.is_level(db, id)), "levels never show in the curse picker")
	var wrong = v.validate("curses", {"id": "custom:a", "name": "A", "text": "t", "heat": 1, "replaces": "base:nope", "mutators": {"elite_effects": 9}, "first_clear": {"gold_bars": 3}})
	check(wrong.size() >= 3, "a broken level is refused: %s" % [wrong])
	completed = true

func test_a_run_carries_the_rules():
	var plain = _run(0)
	var run = _run(13)
	check(run.ascent() == 13 and run.heat() == 13, "the run is at Ascent 13 with heat 13")
	var mut = run.run_mutators()
	check(int(mut.get("enemy_nexus_percent", 0)) == 20 and int(mut.get("enemy_power_percent", 0)) == 10 and int(mut.get("elite_effects", 0)) == 2 and int(mut.get("boss_effects", 0)) == 1 and int(mut.get("encounter_effects", 0)) == 1, "mutators add up: %s" % mut)
	check(mut.get("enemy_powers", []).has("base:curse_iron_skin") and not mut.has("ai_level"), "Iron Skin on, Hard AI not yet")
	check(run.state["max_nexus"] == plain.state["max_nexus"] - 5, "Worn Banner: 5 less Nexus")
	check(is_equal_approx(run.curse_price_factor(), 1.2), "Dear Roads: prices x1.2")
	check(run.curse_gold_per_win() == 13, "Ascent pays 1 gold per level per win, not the curse rate: %d" % run.curse_gold_per_win())
	# Extra enemy effects: every elite, boss and normal battle stop gets its share, fixed for the run.
	var counted = {"encounter": 0, "elite": 0, "boss": 0}
	for n in run.adventure().get("nodes", []):
		var t = str(n.get("type", ""))
		if counted.has(t):
			var extra = run.extra_enemy_effects(n)
			var want = {"encounter": 1, "elite": 2, "boss": 1}[t]
			check(extra.size() == want, "%s %s gets %d extra effects: %s" % [t, n["id"], want, extra])
			check(not extra.has(run.node_effect(n)) and extra == run.extra_enemy_effects(n), "never the stop's own effect, and the same every time")
			check(plain.extra_enemy_effects(n).is_empty(), "none without the Ascent")
			for pw in extra:
				check(run.stop_enemy_powers(n).any(func(e): return e[0] == pw), "the stop preview lists %s" % pw)
			counted[t] += 1
	check(counted["elite"] > 0 and counted["boss"] > 0, "the adventure has elites and bosses: %s" % counted)
	# In a real battle config.
	var guard = 0
	while run.state["status"] != "combat" and guard < 30:
		guard += 1
		match run.state["status"]:
			"map":
				run.enter(run.available_nodes()[0])
			"reward":
				run.choose_reward(0)
			_:
				run.leave()
	if run.state["status"] == "combat":
		var cfg = run.encounter_config()
		for pw in run.extra_enemy_effects(run.current_node()):
			check(cfg["enemy"]["powers"].has(pw), "the battle's enemy has " + pw)
		check(cfg["enemy"]["powers"].has("base:curse_war_paint"), "War Paint rides along")
	var top = _run(20)
	check(top.run_mutators().get("ai_level", "") == "hard" and int(top.run_mutators()["enemy_nexus_percent"]) == 30, "Ascent 20: Hard AI and +30% Nexus")
	# The percent levels reach the battle: the whole enemy Nexus and its strength (balance pass 2026-12-11).
	var low = _to_battle(_run(0))
	var high = _to_battle(_run(17))
	if not low.is_empty() and not high.is_empty():
		check(int(high["enemy"]["nexus"]) >= int(round(int(low["enemy"]["nexus"]) * 1.3)) - 1, "Ascent 17: +30%% enemy Nexus (%d vs %d)" % [high["enemy"]["nexus"], low["enemy"]["nexus"]])
		var pm = high["enemy"].get("power_mult", {})
		var base_pm = low["enemy"].get("power_mult", {})
		check(is_equal_approx(float(pm.get("unit_stats", 0)), float(base_pm.get("unit_stats", 1.0)) * 1.1) and is_equal_approx(float(pm.get("effects", 0)), float(base_pm.get("effects", 1.0)) * 1.1), "Ascent 17: units and effects x1.1: %s" % [pm])
	else:
		check(false, "both runs reach a battle")
	completed = true

func _to_battle(run) -> Dictionary:
	var guard = 0
	while run.state["status"] != "combat" and guard < 30:
		guard += 1
		match run.state["status"]:
			"map":
				run.enter(run.available_nodes()[0])
			"reward":
				run.choose_reward(0)
			_:
				run.leave()
	return run.encounter_config() if run.state["status"] == "combat" else {}

# Ascent 19 (balance pass 2026-12-11): the second extra boss effect goes on the final boss only, so the first
# mid-boss of a Nightmare is not the wall of the climb.
func test_ascent_19_doubles_only_the_final_boss():
	var run = _run(19)
	var mut = run.run_mutators()
	check(int(mut.get("boss_effects", 0)) == 1 and int(mut.get("final_effects", 0)) == 1, "one per boss, one more for the final boss: %s" % mut)
	var finals = 0
	var mids = 0
	for n in run.adventure()["nodes"]:
		if n.get("type", "") != "boss" or n.has("secret"):
			continue
		var extra = run.extra_enemy_effects(n)
		if run.is_final_boss(n):
			finals += 1
			check(extra.size() == 2, "final boss %s gets two: %s" % [n["id"], extra])
		else:
			mids += 1
			check(extra.size() == 1, "mid-boss %s gets one: %s" % [n["id"], extra])
	check(finals >= 1 and mids >= 1, "the road has both: %d final, %d mid" % [finals, mids])
	completed = true

func test_picked_curses_cannot_repeat_a_level():
	var at3 = Ascent.curses_for(db, 3)
	check(RunExtras.why_not_curse(db, "base:curse_quick_hands", at3, 99).contains("Ascent"), "Quick Hands is already in Ascent 3")
	check(RunExtras.why_not_curse(db, "base:curse_cunning_foes", Ascent.curses_for(db, 20), 99) != "", "Hard AI is already in Ascent 20")
	check(RunExtras.why_not_curse(db, "base:curse_iron_walls", at3, 99) == "", "a curse the Ascent doesn't have stacks on top")
	var run = _run(3, ["base:curse_quick_hands", "base:curse_war_paint"])
	check(not run.state["curses"].has("base:curse_quick_hands") and run.state["curses"].has("base:curse_war_paint"), "the repeat is dropped, the rest stays: %s" % [run.state["curses"]])
	check(run.heat() == 5 and run.curse_gold_per_win() == 3 * 2 + 3, "heat 3 + War Paint 2; gold 3 per curse heat plus 1 per level")
	completed = true

func test_climbing_unlocks_and_pays():
	var profile = SaveSystem.new().new_profile("tascent")
	var pr = Progression.new(db, profile)
	check(Ascent.unlocked(db, profile) == 0 and Ascent.why_not(db, profile, 1) != "", "the Ascent starts closed")
	var r = pr.apply_run(_won(EASY_ADV, 0))
	check(not r.has("ascent") and Ascent.unlocked(db, profile) == 0, "a 1-star win does not open it")
	r = pr.apply_run(_won(HARD_ADV, 0))
	check(Ascent.unlocked(db, profile) == 1 and r.get("ascent", {}).get("unlocked", 0) == 1, "a 3-star win opens Ascent 1: %s" % r.get("ascent"))
	check(Ascent.chosen(db, profile) == 0, "but new runs stay off until you choose a level")
	Ascent.choose(db, profile, 5)
	check(Ascent.chosen(db, profile) == 1, "you can't choose past what is open")
	var gems = pr.currency("gemstones")
	r = pr.apply_run(_won(HARD_ADV, 1))
	var climb = r.get("ascent", {})
	check(climb.get("cleared_first", false) and climb.get("unlocked", 0) == 2, "the first clear of Ascent 1 opens Ascent 2: %s" % climb)
	check(int(climb.get("rewards", {}).get("gemstones", 0)) == 25 and pr.currency("gemstones") >= gems + 25, "and pays its reward")
	check(Ascent.chosen(db, profile) == 2, "the next run climbs on")
	check(Ascent.result_text(db, climb).contains("Ascent 2"), "results line: " + Ascent.result_text(db, climb))
	r = pr.apply_run(_won(HARD_ADV, 1))
	check(not r.get("ascent", {}).get("cleared_first", true) and r.get("ascent", {}).get("rewards", {}).is_empty(), "a second clear pays nothing more")
	pr.apply_run({"status": "lost", "adventure": HARD_ADV, "champion_id": CHAMP, "xp": 0, "stats": {}, "ascent": 2})
	check(Ascent.unlocked(db, profile) == 2, "a loss opens nothing")
	pr.apply_run(_won("base:adv_nightmare_ashen_road", 2))
	check(Ascent.unlocked(db, profile) == 3 and Ascent.champion_best(profile, CHAMP) == 2 and Ascent.best_cleared(profile) == 2, "a Nightmare counts; the champion's best is kept")
	pr.apply_run(_won(HARD_ADV, 2, {"mode_id": "base:mode_random", "generated": {}}))
	check(Ascent.unlocked(db, profile) == 3, "game modes don't climb")
	check(WinMarks.seal(profile, CHAMP, "base:adv_nightmare_ashen_road").get("ascent", 0) == 2, "the win seal remembers the level")
	check(WinMarks.best_text(WinMarks.champion_best(db, profile, CHAMP)).contains("Ascent 2"), "and the portrait says so")
	# The achievement counts the highest level won.
	var goals = Goals.new(db, profile, pr)
	check(goals.progress("base:q_a_ascent5") == 2, "Foothills counts the highest Ascent won: %d" % goals.progress("base:q_a_ascent5"))
	profile["ascent"]["cleared"] = [1, 2, 3, 4, 5]
	check(goals.is_done("base:q_a_ascent5") and not goals.is_done("base:q_a_ascent10"), "Ascent 5 done, 10 not yet")
	# The testing profile may choose any level.
	var sandbox = SaveSystem.new().new_profile("tascent_sb")
	sandbox["sandbox"] = true
	check(Ascent.unlocked(db, sandbox) == 20, "the testing profile has every level open")
	completed = true

# Higher levels need harder roads (Ascent.ROADS, balance pass 2026-12-11): 3 stars up to Ascent 5, 5 stars to 10,
# 7 stars to 15, then Nightmares only.
func test_higher_levels_need_harder_roads():
	check(Ascent.road_stars(0) == 3 and Ascent.road_stars(5) == 3 and Ascent.road_stars(6) == 5 and Ascent.road_stars(11) == 7 and Ascent.road_stars(16) == 0, "road table")
	var three = db.adventures[HARD_ADV]
	var five = db.adventures["base:adv_crown_of_ash"]
	var seven = db.adventures["base:adv_blood_pits"]
	var nm = db.adventures["base:adv_nightmare_ashen_road"]
	check(Ascent.road_counts(three, 5) and not Ascent.road_counts(three, 6), "3 stars count up to Ascent 5")
	check(Ascent.road_counts(five, 10) and not Ascent.road_counts(five, 11), "5 stars up to Ascent 10")
	check(Ascent.road_counts(seven, 15) and not Ascent.road_counts(seven, 16), "7 stars up to Ascent 15")
	check(Ascent.road_counts(nm, 20) and Ascent.road_counts(nm, 0), "a Nightmare always counts")
	var profile = SaveSystem.new().new_profile("tascent_roads")
	var pr = Progression.new(db, profile)
	profile["ascent"] = {"unlocked": 6, "chosen": 6, "cleared": [1, 2, 3, 4, 5], "champions": {}}
	pr.apply_run(_won(HARD_ADV, 6))
	check(Ascent.unlocked(db, profile) == 6, "a 3-star win at Ascent 6 opens nothing")
	check(Ascent.unlock_hint(db, profile).contains("5 stars"), "the hint names the road: " + Ascent.unlock_hint(db, profile))
	pr.apply_run(_won("base:adv_crown_of_ash", 6))
	check(Ascent.unlocked(db, profile) == 7, "a 5-star win at Ascent 6 opens Ascent 7")
	completed = true

func test_runs_codes_and_the_setup_page():
	var ui = runner.make_adventure_ui()
	ui.seasons_live = false
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	var rec = Ascent.record(ui.profile)
	var old = rec.duplicate(true)
	var won_before = int(ui.profile["adventures"]["won"])
	ui.profile["adventures"]["won"] = max(won_before, 3)   # Iron Walls opens after two wins
	rec["unlocked"] = 4
	rec["chosen"] = 4
	ui.start_adventure(EASY_ADV, CHAMP, 5150, "", ["base:curse_war_paint", "base:curse_iron_walls"])
	check(ui.run != null and ui.run.ascent() == 4, "a new run takes the chosen level: " + ui.message)
	if ui.run == null:
		ui.profile["ascent"] = old
		ui.profile["adventures"]["won"] = won_before
		completed = true
		return
	check(ui.run.state["curses"].has("base:curse_war_paint") and ui.run.state["curses"].has("base:curse_iron_walls"), "picked curses ride along (War Paint is only Ascent 5): %s" % [ui.run.state["curses"]])
	check(int(ui.run.state["curse_gold"]) == (2 + 2) * 3 + 4, "gold per win: picked heat at the curse rate, the level at 1: %d" % int(ui.run.state["curse_gold"]))
	var code = str(ui.run.state.get("share_code", ""))
	var info = RunCode.read(db, code)
	check(info["error"] == "" and Ascent.level_of(db, info["curses"]) == 4 and info["curses"].size() == 3, "the code carries the top level and the picked curses: %s" % [info.get("curses")])
	check(RunCode.lines(db, info, ui.run_code_setup()).has("Ascent 4"), "the preview names the level")
	var map = JSON.stringify(ui.run.adventure().get("nodes", []))
	var cfg = JSON.stringify(ui.run.state["curse_rules"])
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	rec["chosen"] = 0
	check(ui.start_from_code(code), "the code starts: " + ui.message)
	check(ui.run.ascent() == 4 and JSON.stringify(ui.run.state["curse_rules"]) == cfg and JSON.stringify(ui.run.adventure().get("nodes", [])) == map, "the same Ascent run, whatever level you chose")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	rec["unlocked"] = 2
	check(ui.check_run_code(code)["why"].contains("locked"), "a code above your open levels says why")
	# Game modes ignore the Ascent.
	rec["chosen"] = 2
	ui.start_mode("base:mode_random", CHAMP, 77)
	check(ui.run != null and ui.run.ascent() == 0 and not ui.run.state.get("curses", []).any(func(id): return Ascent.is_level(db, id)), "a game mode run has no Ascent")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	# The Options tab: the level buttons and the rules in force.
	ui.menus.adventure_setup().open(EASY_ADV, "", CHAMP)
	ui.menus.setup.set_tab("options")
	var row = _named(ui.screen_root, "SetupAscent")
	check(row != null and _named(ui.screen_root, "SetupAscent_2") != null and _named(ui.screen_root, "SetupAscent_3") != null, "levels up to the open one, and the next one locked")
	var locked = _named(ui.screen_root, "SetupAscent_3")
	check(locked != null and locked.disabled, "the next level is shown locked")
	check(_named(ui.screen_root, "SetupAscent_4") == null, "levels further up are not listed")
	var rules = _named(ui.screen_root, "SetupAscentRules")
	check(rules != null and rules.get_child_count() == 2, "Ascent 2 lists two rules")
	ui.menus.setup.set_ascent(1)
	check(Ascent.chosen(db, ui.profile) == 1 and ui.menus.setup.summary().contains("Ascent 1"), "choosing a level shows in the summary: " + ui.menus.setup.summary())
	ui.menus.setup.set_ascent(0)
	check(not ui.menus.setup.summary().contains("Ascent"), "Off clears it")
	ui.profile["ascent"] = old
	ui.profile["adventures"]["won"] = won_before
	completed = true
