extends "res://tests/suite.gd"
# UI pass 56 (2026-12-12, from the engagement thread's review): the results list shows each kind of reward with an
# icon, an unlock sits on a gold plate as a moment, and the Weekly Cache line says how far the next tier is.
const XpResults = preload("res://src/ui/xp_results.gd")

func test_tag_icons_and_moments():
	check(XpResults.tag_icon("WEEKLY CACHE") == "spark", "the cache row has an icon")
	check(XpResults.tag_icon("LEVEL 12") == "level" and XpResults.tag_icon("UNLOCKED") == "lock", "levels and unlocks too")
	check(XpResults.tag_icon("SOMETHING ELSE") == "", "an unknown tag stays plain")
	check(XpResults.moment("UNLOCKED") and not XpResults.moment("NEXT"), "only an unlock is a moment")
	completed = true

func test_cache_line_counts_to_next_tier():
	var ui = make_ui(57)
	var v = ui.vault()
	var lines = ui.adventure_ui.result_lines({"vault": {"points": 3, "tiers": []}}, {}, true)
	var found = ""
	for l in lines:
		if l[0] == "WEEKLY CACHE":
			found = l[1]
	if v.to_next() > 0:
		check(found.contains("more to tier %d" % (v.tier() + 1)), "says how far the next tier is (%s)" % found)
	else:
		check(found.begins_with("+3 embers"), "no next tier: just the embers (%s)" % found)
	ui.free()
	completed = true

# UI pass 57: NEXT UP on the home panel.
const NextGoals = preload("res://src/ui/next_goals.gd")

func test_next_up_plan():
	var ui = make_ui(58)
	var champ = "base:champ_veyra"
	ui.profile["last_champion"] = champ
	var rows = NextGoals.plan(ui, 4)
	var keys = rows.map(func(r): return r["key"])
	check(keys.has("champion"), "the champion's next level is a goal (%s)" % [keys])
	var c = rows.filter(func(r): return r["key"] == "champion")[0]
	check(c["text"].contains("XP to") or c["text"].contains("XP)"), "it says how much XP is left (%s)" % c["text"])
	check(NextGoals.plan(ui, 1).size() == 1, "at most the rows asked for")
	for r in rows:
		check(float(r["frac"]) <= 1.0, "bars never overfill")
	ui.profile["tutorial_prompted"] = true   # a new profile's NEW HERE? offer holds the corner (alone, this test failed)
	ui.menus.show_menu()
	check(ui.screen_root.find_child("NextGoals", true, false) != null, "the home panel shows it")
	check(ui.screen_root.find_child("NextGoal_champion", true, false) != null or keys.find("champion") >= 4, "each row is a button")
	ui.free()
	completed = true
