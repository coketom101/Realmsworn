extends "res://tests/suite.gd"
# UI pass 37 (2026-12-12): the champion page's Champion Level section shows one tile per reward level (rewards of
# the same level share it), the next level marked NEXT, and a bar of reward levels reached.
const CHAMP = "base:champ_veyra"

func _find(node, name) -> Variant:
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_level_rewards_are_tiles_per_level():
	var ui = make_ui(5)
	ui.progression.add_xp(CHAMP, 600)
	var lvl = ui.menus.prog().level(CHAMP)
	ui.menus.champion_tab = "rewards"
	ui.menus.show_champions(CHAMP)
	var grid = _find(ui.screen_root, "LevelRewards")
	check(grid != null, "the level rewards grid is shown")
	var levels = {}
	for e in ui.menus.prog().all_rewards(CHAMP):
		levels[int(e["level"])] = true
	if grid != null:
		check(grid.get_child_count() == levels.size(), "one tile per reward level (%d of %d)" % [grid.get_child_count(), levels.size()])
	var reached = levels.keys().filter(func(l): return l <= lvl).size()
	var bar = _find(ui.screen_root, "LevelRewardsBar")
	check(bar != null and int(bar.value) == reached and int(bar.max_value) == levels.size(), "the bar counts reward levels reached")
	var ahead = levels.keys().filter(func(l): return l > lvl)
	ahead.sort()
	if not ahead.is_empty():
		var tile = _find(ui.screen_root, "LevelTile%d" % ahead[0])
		var words = []
		if tile != null:
			for lab in tile.find_children("*", "Label", true, false):
				words.append(lab.text)
		check(words.has("NEXT"), "the next reward level is marked NEXT")
	ui.free()
	completed = true
