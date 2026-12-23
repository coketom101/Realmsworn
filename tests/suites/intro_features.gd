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
	check(IntroFeatures.opened(1, 2) == ["trials"] and IntroFeatures.opened(2, 3) == ["oaths"] and IntroFeatures.opened(3, 4) == ["bounties"] and IntroFeatures.opened(4, 5).is_empty(), "each feature opens once")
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
	check(res.get("features", []) == ["trials"], "the second win opens battle trials (%s)" % str(res.get("features", [])))
	check(prog.apply_run(st.duplicate(true)).get("features", []) == ["oaths"], "the third win names Oaths only")
	check(prog.apply_run(st.duplicate(true)).get("features", []) == ["bounties"], "the fourth win opens the bounty board")
	check(not prog.apply_run(st.duplicate(true)).has("features"), "the fifth win names nothing")
	prog.profile["unlock_ladder"] = "old"
	check(prog.intro_wins() == -1, "older profiles have every feature")
	completed = true
