extends "res://tests/suite.gd"

# Engagement round 34: road features a new player meets one at a time (src/progression/intro_features.gd).

const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _trials(run) -> int:
	var n = 0
	for node in run.adventure()["nodes"]:
		if run.trial_for(node) != "":
			n += 1
	return n

func test_features_open_with_wins():
	check(IntroFeatures.open_in({}, "trials"), "runs without intro_wins have every feature")
	check(not IntroFeatures.open_in({"intro_wins": 0}, "trials"), "a brand-new player meets no trials")
	check(IntroFeatures.open_in({"intro_wins": 2}, "trials") and not IntroFeatures.open_in({"intro_wins": 2}, "oaths"), "2 wins open trials, not Oaths")
	check(IntroFeatures.opened(1, 2) == ["team_ults", "plans", "trials", "grudges"] and IntroFeatures.opened(2, 3) == ["oaths", "bonds", "risk", "forge"], "each feature opens once")
	check(IntroFeatures.opened(0, 1) == ["tide", "day_night", "stronghold", "heists"], "the ones that open inside the first run are not named again (%s)" % str(IntroFeatures.opened(0, 1)))
	var last = 0
	for f in IntroFeatures.all():
		last = max(last, int(f["wins"]))
	var named = []
	for w in range(last):
		var now = IntroFeatures.opened(w, w + 1)
		check(now.size() <= 4, "never more than a few at once (win %d: %s)" % [w + 1, str(now)])
		named += now
	check(IntroFeatures.opened(last, last + 1).is_empty(), "nothing is left after win %d" % last)
	check(named.size() == IntroFeatures.all().filter(func(f): return int(f["wins"]) > 0 and not f.has("battles")).size(), "every other feature is named by one win")
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 4)
	var all = _trials(run)
	check(all > 0, "Undercity has trials (%d)" % all)
	check(Oaths.enabled(run), "Oaths are on")
	run.state["intro_wins"] = 0
	check(_trials(run) == 0, "no trials for a new player")
	check(not Oaths.enabled(run), "no Oaths for a new player")
	run.state["intro_wins"] = 3
	check(_trials(run) == all and Oaths.enabled(run), "3 wins: everything is back")
	completed = true

func test_the_results_name_a_feature_once():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	prog.profile["unlock_ladder"] = "on"
	prog.profile["adventures"]["won"] = 1
	check(prog.intro_wins() == 1, "a new player's wins")
	var st = {"status": "won", "adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "stats": {"wins": 3}, "xp": 0}
	var res = prog.apply_run(st)
	check(res.get("features", []) == ["team_ults", "plans", "trials", "grudges"], "the second win opens Team Ultimates, enemy plans, battle trials and grudges (%s)" % str(res.get("features", [])))
	check(prog.apply_run(st.duplicate(true)).get("features", []) == ["oaths", "bonds", "risk", "forge"], "the third win names what it opens only")
	st["status"] = "lost"
	check(not prog.apply_run(st.duplicate(true)).has("features"), "one defeat opens nothing")
	check(prog.apply_run(st.duplicate(true)).get("features", []) == ["fusion", "portents", "bounties", "boss_choice"], "two defeats count as one win")
	prog.profile["unlock_ladder"] = "old"
	check(prog.intro_wins() == -1, "older profiles have every feature")
	completed = true

func test_old_saves_keep_everything():
	var prof = SaveSystem.new().new_profile("t")
	prof["adventures"]["started"] = 12
	var prog = Progression.new(db, prof)
	check(prog.intro_wins() == -1 or IntroFeatures.is_open(prof, prog.intro_wins(), "bonds"), "a save on its way keeps Deck Bonds")
	prof["unlock_ladder"] = "old"
	for id in IntroFeatures.ids():
		check(IntroFeatures.is_open(prof, prog.intro_wins(), id), "older save: %s is open" % id)
	completed = true

func test_open_everything_and_opened_early():
	var prof = SaveSystem.new().new_profile("t")
	var prog = Progression.new(db, prof)
	prof["unlock_ladder"] = "on"
	check(not IntroFeatures.is_open(prof, prog.intro_wins(), "giants"), "a new player has no giants yet")
	check(IntroFeatures.opens_text(prof, prog.intro_wins(), "giants") == "Opens after 5 more adventures won.", IntroFeatures.opens_text(prof, 0, "giants"))
	check(not IntroFeatures.is_open(prof, 0, "heroics", 1) and IntroFeatures.is_open(prof, 0, "heroics", 2), "Ultimates open inside the first adventure")
	IntroFeatures.keep_open(prof, 0, "heroics")
	check(IntroFeatures.is_open(prof, 0, "heroics"), "and stay open in the next one")
	IntroFeatures.open_all(prof)
	check(prog.intro_wins() == -1 and IntroFeatures.is_open(prof, prog.intro_wins(), "giants"), "Open everything now opens everything")
	completed = true
