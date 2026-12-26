extends "res://tests/suite.gd"
# A better version of the design, part 3 (2026-12-25): the world map's picture fills its room, the Get ready page on
# the champion's painting, and the end of a run under the champion's face with a plate for everything it paid.
const WorldMapView = preload("res://src/ui/world_map_view.gd")
const XpResults = preload("res://src/ui/xp_results.gd")
const Stage = preload("res://src/ui/champion_stage.gd")
const GoldWord = preload("res://src/ui/gold_word.gd")

func _shown(ui, pattern) -> Array:
	return ui.screen_root.find_children(pattern, "", true, false).filter(func(c): return not c.is_queued_for_deletion() and not c.name.begins_with("@"))

func test_get_ready_stands_on_the_painting():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("adventure_setup")
	var back = _shown(ui, "SetupPicture")
	check(back.size() == 1 and back[0].get_child(0) is Stage, "the champion's painting is behind the page")
	check(back[0].get_child(0).path != "" and back[0].get_index() < back[0].get_parent().get_child_count() - 1, "with its picture, under the page")
	for n in ["SetupChampion", "SetupChampionPage", "SetupAdventureBanner"]:
		check(_shown(ui, n).size() == 1, "one %s" % n)
	var setup = ui.menus.adventure_setup()
	check(setup.left_w() >= 300.0 and setup.right_room() > setup.left_w(), "the panel has more room than the words (%d, %d)" % [setup.left_w(), setup.right_room()])
	ui.free()
	completed = true

func test_champion_tiles_fill_the_room_given():
	var ui = runner.make_adventure_ui()
	for room in [560.0, 700.0, 900.0]:
		var t = ui.menus.roster_tile(room)
		check(t.x >= 120.0 and t.x <= 220.0 and t.y > t.x, "a card's shape in a room of %d: %s" % [room, t])
	ui.free()
	completed = true

func test_end_page_shows_the_champion_and_plates():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story")
	var stage = _shown(ui, "XpStage")
	check(stage.size() == 1 and stage[0].path != "" and stage[0].tone == Color.WHITE, "the champion's painting behind a won run")
	check(_shown(ui, "XpVerdict")[0] is GoldWord, "VICTORY in metal")
	var rows = _shown(ui, "XpRewards")[0].find_children("*", "PanelContainer", true, false).filter(func(r): return r.get_child(0) is HBoxContainer)
	var lines = XpResults.reward_lines(ui, ui.run, true).filter(func(l): return l[0] != "REWARDS")
	check(rows.size() == lines.size() and rows.size() > 0, "a plate for each thing it paid (%d of %d) %s" % [rows.size(), lines.size(), rows.map(func(r): return r.find_children("*", "Label", true, false)[0].text)])
	ui.free()
	ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story_lost")
	check(_shown(ui, "XpStage")[0].tone != Color.WHITE and _shown(ui, "XpVerdict")[0].text == "DEFEAT", "cold after a defeat")
	ui.free()
	check(XpResults.face_room(800.0) > XpResults.face_room(600.0) and XpResults.face_room(500.0) >= 80.0, "the face keeps its room on a low page")
	completed = true

func test_the_rows_have_icons():
	for tag in ["STONE", "BOSS PRIZE", "DARK ROAD", "THE DARK", "DAWN GIFT", "ECHO", "GRUDGE", "RIVAL WON", "TEAM MOVES", "SURPRISE ME", "NEW ON THE ROAD"]:
		check(XpResults.tag_icon(tag) != "", "an icon for " + tag)
	completed = true

func test_world_picture_covers_and_keeps_its_places():
	var view = WorldMapView.new()
	view.size = Vector2(1500, 700)
	view.set_spots([Vector2(0.2, 0.3), Vector2(0.8, 0.7)])
	var r = view.picture_rect(Vector2(1536, 1024))
	check(r.size.x >= 1499.0, "the picture fills the room")
	for p in [Vector2(0.2, 0.3), Vector2(0.8, 0.7)]:
		check(Rect2(Vector2.ZERO, view.size).has_point(r.position + p * r.size), "a place stays in view: %s" % [p])
	view.free()
	completed = true

func test_a_small_tall_frame_comes_closer_to_the_face():
	check(XpResults.face_room(800.0, false, true) < XpResults.face_room(800.0), "two champions leave their cards some of the room")
	var ui = runner.make_adventure_ui()
	ui.menus.world_map().show()
	var chip = ui.screen_root.find_child("ChampionChip", true, false)
	check(chip != null and chip.find_child("ChipSwap", true, false) != null, "the champion's box has its buttons")
	completed = true

func test_a_run_that_pays_a_lot_keeps_its_rewards_readable():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("forge_end")   # eight things paid and five levels won
	var paid = _shown(ui, "XpRewards")
	check(paid.size() == 1 and paid[0].find_children("XpTile*", "", true, false).size() + paid[0].find_children("*", "Label", true, false).size() > 16, "the tiles and the levels share one list")
	ui.free()
	completed = true
