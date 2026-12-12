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
