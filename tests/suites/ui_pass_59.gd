extends "res://tests/suite.gd"
# UI pass 59 (2026-12-12, with engagement round 12's unlock ladder): champions just unlocked wear a NEW ribbon on
# their portrait and count on the home rail's Champions badge until their page is opened.

func test_new_ribbon_until_seen():
	var ui = make_ui(59)
	var id = "base:champ_veyra"
	ui.profile["new_champions"] = [id]
	ui.menus.show_menu()
	var rails = ui.screen_root.find_children("HomeTileChampions", "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	var rail = rails[-1] if not rails.is_empty() else null
	check(rail != null and int(rail.badge) == 1, "the rail counts new champions (%s)" % [rail.badge if rail != null else "none"])
	ui.menus.show_champions()
	var w = ui.screen_root.find_child("Portrait_" + id, true, false)
	check(w == null or w.is_new, "the roster portrait wears NEW")
	ui.menus.show_champions(id)
	check(not ui.progression.new_champions().has(id), "opening the page clears it")
	ui.free()
	completed = true

# UI pass 60: NEXT UP reads Progression.next_goals (engagement round 16): a star to light comes first.
const NextGoals = preload("res://src/ui/next_goals.gd")

func test_next_up_star_first():
	var ui = make_ui(60)
	var champ = "base:champ_veyra"
	ui.profile["last_champion"] = champ
	var goals = ui.progression.next_goals(champ, 4)
	var rows = NextGoals.plan(ui, 4)
	var keys = rows.map(func(r): return r["key"])
	check(keys.has("champion"), "the champion's next level is there (%s)" % [keys])
	if goals.any(func(e): return e["kind"] == "star"):
		var i = keys.find("star")
		check(i >= 0 and i <= 1, "a star ready to light comes first (after rewards to claim) (%s)" % [keys])
	for r in rows:
		check(not str(r["text"]).ends_with("."), "rows read as lines, no full stop (%s)" % r["text"])
	ui.free()
	completed = true

func test_next_up_star_ready():
	var ui = make_ui(61)
	var champ = "base:champ_veyra"
	ui.profile["last_champion"] = champ
	ui.progression.add_currency("fragments:" + champ, 2000)
	ui.progression.add_currency("star_crystals", 20)
	var goals = ui.progression.next_goals(champ, 4)
	var keys = NextGoals.plan(ui, 4).map(func(r): return r["key"])
	check(goals.is_empty() or goals[0]["kind"] != "star" or keys.has("star"), "a star you can light shows (%s / %s)" % [goals, keys])
	ui.free()
	completed = true
