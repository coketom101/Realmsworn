extends "res://tests/suite.gd"
# UI pass 47 (2026-12-12): past the last level the champion page shows a Mastery tile (rank, bar, what the next rank
# pays) and the experience page's bar fills Mastery ranks instead of sitting full at MAX LEVEL.
const CHAMP = "base:champ_veyra"
const XpResults = preload("res://src/ui/xp_results.gd")

func _find(node, name) -> Variant:
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func _fresh(ui):   # test profiles are saved between tests: start the champion from nothing
	var r = ui.progression.record(CHAMP)
	r["xp"] = 0
	r["mastery"] = 0
	r["mastery_xp"] = 0

func _last(ui, name) -> Variant:   # pages redrawn outside the tree linger until freed: take the newest
	var all = ui.screen_root.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func _to_max(ui):
	var p = ui.progression
	var cap = int(p.total_xp_for_level(CHAMP, p.max_level(CHAMP)))
	p.add_xp(CHAMP, max(0, cap - int(p.record(CHAMP)["xp"])))

func test_mastery_tile_on_the_level_page():
	var ui = make_ui(5)
	_fresh(ui)
	ui.menus.champion_tab = "rewards"
	ui.menus.show_champions(CHAMP)
	check(_last(ui, "MasteryTile") == null, "no Mastery tile below the last level")
	_to_max(ui)
	ui.progression.add_xp(CHAMP, 2500)
	ui.menus.show_champions(CHAMP)
	var tile = _last(ui, "MasteryTile")
	check(tile != null, "a Mastery tile at the last level")
	var bar = _last(ui, "MasteryBar")
	var mp = ui.progression.mastery_progress(CHAMP)
	check(bar != null and int(bar.value) == int(mp[0]) and int(bar.max_value) == int(mp[1]), "the bar shows XP into the next rank")
	var pays = _last(ui, "MasteryPays")
	check(pays != null and pays.text.contains("Rank %d" % (ui.progression.mastery(CHAMP) + 1)), "it says what the next rank pays")
	ui.free()
	completed = true

func test_mastery_bar_counts_only_xp_past_the_cap():
	var ui = make_ui(5)
	_fresh(ui)
	_to_max(ui)
	var p = ui.progression
	p.add_xp(CHAMP, 2500)   # rank 1, 500 into rank 2
	var m = XpResults.mastery_bar(p, CHAMP, 2500)
	check(int(m["rank"]) == 1 and int(m["into"]) == 500, "rank 1, 500 into the next (%s)" % str(m))
	check(int(m["before"]) == 0 and int(m["now"]) == 2500, "the run's XP moved it from 0 to 2500")
	var segs = RewardFeelSegs.call(m)
	check(segs.size() == 2 and segs[0]["up"] and int(segs[-1]["level"]) == 2, "one rank up, ends at rank 1 (level 2 of the totals)")
	_fresh(ui)
	check(XpResults.mastery_bar(p, CHAMP, 100).is_empty(), "no Mastery bar below the last level")
	ui.free()
	completed = true

var RewardFeelSegs = func(m): return preload("res://src/ui/reward_feel.gd").xp_segments(m["before"], m["now"], m["totals"])
