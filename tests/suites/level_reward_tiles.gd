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

func test_history_shows_record_tiles_on_pc():
	# UI pass 38: Battles > History gets number tiles on PC
	var ui = make_ui(5)
	ui.history.matches = [{"kind": "local", "rounds": 7, "winner": 0, "sides": [{"name": "A"}, {"name": "B"}], "seed": 1, "time": 0},
		{"kind": "local", "rounds": 12, "winner": 1, "sides": [{"name": "A"}, {"name": "B"}], "seed": 2, "time": 0}]
	ui.menus.battles_tab = "history"
	ui.menus.show_battles()
	var tiles = _find(ui.screen_root, "HistoryTiles")
	check(tiles != null and tiles.get_child_count() == 6, "six record tiles over the battles")
	if tiles != null:
		var words = []
		for lab in tiles.find_children("*", "Label", true, false):
			words.append(lab.text)
		check(words.has("2") and words.has("9.5") and words.has("12"), "games, average and longest rounds (%s)" % ", ".join(PackedStringArray(words)))
	ui.free()
	completed = true
