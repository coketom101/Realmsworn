extends "res://tests/suite.gd"

# Quests, achievements and looks of the newer features (tools/feature_goals.py, src/progression/feature_stats.gd).

const Goals = preload("res://src/progression/goals.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const NOW = 1796342400

func _goals(wins := -1):
	var prof = SaveSystem.new().new_profile("t")
	prof["unlock_ladder"] = "old" if wins < 0 else "on"
	prof["adventures"]["won"] = max(0, wins)
	return Goals.new(db, prof, Progression.new(db, prof))

func test_every_feature_has_goals_that_count_something():
	var gl = _goals()
	var have = {}
	var stats = FeatureStats.of_run({}).keys() + FeatureStats.STATE + ["relics_forged", "expeditions_home", "lair_heroes", "lairs_held", "heroes_corrupted"]
	for id in gl.achievements("features"):
		var q = gl.quest(id)
		have[str(q.get("feature", ""))] = true
		check(stats.has(q["stat"]) and Vocab.GOAL_STATS.has(q["stat"]), "%s counts something (%s)" % [q["name"], q["stat"]])
	for id in IntroFeatures.ids():
		check(have.has(id), "%s has an achievement" % id)
	for stat in FeatureStats.STORY:
		check(RunStory.KINDS.has(FeatureStats.STORY[stat]), "%s reads a real moment" % stat)
	for id in gl.achievements("account"):
		check(not gl.quest(id).has("group"), "Account keeps its own list")
	completed = true

func test_goals_wait_for_their_feature():
	var gl = _goals(0)
	for period in Goals.PERIODS:
		for id in gl.pool(period):
			var f = str(gl.quest(id).get("feature", ""))
			check(f == "" or IntroFeatures.is_open(gl.profile, 0, f), "%s is not asked of a new player" % id)
	check(not gl.is_visible("base:q_f_giants_felled_1"), "no giants in sight before they open")
	check(gl.visible_achievements("features").size() < gl.achievements("features").size(), "the page hides them")
	gl.record_event({"giants_felled": 1}, NOW)
	check(not gl.can_claim("base:q_f_giants_felled_1"), "nothing to claim yet")
	gl.profile["adventures"]["won"] = 5
	check(gl.can_claim("base:q_f_giants_felled_1"), "what you did counts once they open")
	check(gl.pool("weekly").has("base:q_f_w_giants_felled"), "and the weekly quest can come up")
	gl.profile["settings"]["giant_bosses"] = false
	check(not gl.is_visible("base:q_f_giants_felled_1") and not gl.pool("weekly").has("base:q_f_w_giants_felled"), "switched off: no goals either")
	gl.profile["settings"]["giant_bosses"] = true
	gl.claim("base:q_f_giants_felled_1")
	gl.profile["settings"]["giant_bosses"] = false
	check(gl.is_visible("base:q_f_giants_felled_1"), "a claimed one stays in the list")
	completed = true

func test_a_run_counts_what_happened():
	var st = {"status": "won", "adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "stats": {"wins": 3},
		"result": {"grudge_settled": {"name": "x"}, "dark": {"freed": true, "heart": false}}, "season": {"id": "s"}}
	for kind in ["rival", "hunter", "recruit", "fusion", "fusion", "last_stand", "mission", "golden", "oath_kept", "trial"]:
		RunStory.note(st, kind, {}, "")
	for told in [
		{"won": true, "how": "nexus", "night": true, "ground": "fire", "portent": true, "bond": true, "pic": "giant:x", "parts": 2, "breaks": 1, "ults": 1},
		{"won": true, "how": "fled", "night": true, "ults": 1},
		{"won": false, "night": true, "pic": "giant:x", "parts": 1}]:
		FeatureStats.add_battle(st, told)
	var gl = _goals()
	var s = gl.run_stats(st, 0)
	var want = {"rivals_beaten": 1, "hunters_beaten": 1, "enemies_recruited": 1, "cards_fused": 2, "last_stands_won": 1, "missions_done": 1, "golden_foes": 1,
		"oaths_kept": 1, "trials_won": 1, "giants_felled": 1, "giant_parts": 2, "night_wins": 1, "ground_wins": 1, "portent_wins": 1, "bond_wins": 1,
		"guards_broken": 1, "ultimates": 2, "grudges_settled": 1, "places_freed": 1, "hearts_broken": 0, "season_wins": 1}
	for stat in want:
		check(s[stat] == want[stat], "%s: %d, wanted %d" % [stat, s[stat], want[stat]])
	var done = gl.record_run(st, 0, NOW)["quests_done"]
	check(done.has("base:q_f_rivals_beaten_1") and done.has("base:q_f_giants_felled_1"), "the first ones are done")
	for i in range(RunStory.MAX_NOTES + 5):
		RunStory.note(st, "trial", {}, "")
	check(FeatureStats.of_run(st)["trials_won"] == RunStory.MAX_NOTES + 6, "long runs count past the story's end")
	completed = true

func test_what_the_profile_holds():
	var gl = _goals()
	for stat in FeatureStats.STATE:
		check(FeatureStats.value(gl.profile, stat) == 0, "a new profile: no %s" % stat)
	gl.profile["stronghold"] = {"rooms": {"forge": 3, "library": 5}}
	check(gl.can_claim("base:q_f_stronghold_levels_8") and not gl.is_done("base:q_f_stronghold_levels_15"), "eight room levels")
	for id in IntroFeatures.ids().slice(0, 10):
		IntroFeatures.meet(gl.profile, id)
	gl.profile["stronghold"]["seen"] = true
	check(FeatureStats.value(gl.profile, "features_met") >= 9, "features met")
	completed = true

func test_the_features_page():
	var ui = make_ui(5)
	ui.profile["intro"] = {}
	ui.profile["unlock_ladder"] = "on"
	ui.profile["adventures"]["won"] = 3
	ui.menus._on_achievement_group("features")
	check(ui.screen == "quests" and ui.screen_root.find_child("SectionKid_features", true, false) != null, "the Quests page has a Features list")
	check(ui.screen_root.find_child("HiddenGoals", true, false) != null, "it says that more will come (%d wins)" % ui.progression.intro_wins())
	ui.profile["unlock_ladder"] = "old"
	ui.menus._on_achievement_group("features")
	completed = true
