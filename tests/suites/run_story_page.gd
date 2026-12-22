extends "res://tests/suite.gd"
# The run's story on screen (src/ui/story_page.gd): on the end page (xp_results.gd) and in Battles > Runs.
const StoryPage = preload("res://src/ui/story_page.gd")
const XpResults = preload("res://src/ui/xp_results.gd")

func _ui(scenario):
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup(scenario)
	return ui

# By name, on the page that is up (outside the scene tree the pages before it are still there, waiting to be freed).
func _named(root, name) -> Variant:
	for i in range(root.get_child_count() - 1, -1, -1):
		var c = root.get_child(i)
		if c.is_queued_for_deletion():
			continue
		if c.name == name:
			return c
		var hit = c.find_child(name, true, false)
		if hit != null:
			return hit
	return null

func test_rows_hold_every_scene():
	for w in [500.0, 720.0, 960.0, 1500.0]:
		for n in range(0, 9):
			var rows = StoryPage.rows_of(n, w)
			var sum = 0
			for r in rows:
				sum += r
				check(r >= 1 and r <= 4, "a row holds one to four scenes: %s at %d" % [rows, w])
			check(sum == n, "every scene has a place: %s for %d at %d" % [rows, n, w])
	check(StoryPage.rows_of(7, 1000.0) == [3, 4] and StoryPage.rows_of(7, 720.0) == [2, 2, 3] and StoryPage.rows_of(7, 500.0) == [2, 2, 2, 1], "seven scenes on a PC, a phone and an upright phone")
	completed = true

func test_frames_stay_inside_and_apart():
	var kinds = ["start", "power", "best_turn", "support", "toughest", "golden", "end_won"]
	for size in [Vector2(980, 480), Vector2(720, 640), Vector2(540, 860)]:
		var f = StoryPage.frames(kinds, size)
		check(f.size() == kinds.size(), "one frame each")
		for i in range(f.size()):
			for v in f[i]:
				check(Rect2(-0.01, -0.01, size.x + 0.02, size.y + 0.02).has_point(v), "inside the page: %s in %s" % [v, size])
			if i > 0 and is_equal_approx(f[i][0].y, f[i - 1][0].y):   # neighbours lean together: the gutter stays even
				check(is_equal_approx(f[i][0].x - f[i - 1][1].x, StoryPage.GUTTER) and is_equal_approx(f[i][3].x - f[i - 1][2].x, StoryPage.GUTTER), "an even gutter")
	completed = true

func test_won_run_ends_on_its_story():
	var ui = _ui("run_story")
	var page = _named(ui.screen_root, "XpResults")
	check(page != null, "the end page is up")
	check(_named(page, "XpVerdict").text == "VICTORY" and _named(page, "StoryEpithet").text.begins_with("Veyra the "), "the verdict and the name the run earned")
	var comic = _named(page, "StoryComic")
	check(comic.get_child_count() >= 5 and comic.get_child_count() == comic.kinds.size(), "its scenes: " + str(comic.kinds))
	check(comic.kinds.has("best_turn") and comic.kinds.has("toughest"), "with the best turn and the toughest foe")
	check(_named(page, "StoryRoad").stops.size() == ui.run.state["recap"]["battles"].size(), "every battle is on the road")
	var n = 0
	for t in _named(page, "StoryDeck").get_children():
		n += t.copies
	check(n == ui.run.state["deck"].size(), "the final deck is whole (%d of %d)" % [n, ui.run.state["deck"].size()])
	check(_named(page, "XpRewards") != null and _named(page, "XpRewards") is ScrollContainer, "the rewards scroll in the room their column has")
	for b in ["EndRunMenu", "EndRunPlayAgain", "EndRunAdventures"]:
		var w = _named(page, b)
		check(w != null and not _named(page, "StoryScroll").is_ancestor_of(w), "a way out stays outside the lists: " + b)
	ui.free()
	completed = true

func test_lost_run_and_runs_without_xp():
	var ui = _ui("run_story_lost")
	check(_named(ui.screen_root, "XpVerdict").text == "DEFEAT" and _named(ui.screen_root, "StoryComic").kinds[-1] == "end_lost", "a lost run ends where it was stopped")
	ui.run.state["xp_seen"] = false
	ui.run.state["result"]["xp"] = 0
	check(XpResults.wanted(ui.run), "a run that paid no experience still has a story")
	ui.run.state["recap"]["battles"] = []
	check(not XpResults.wanted(ui.run), "but not one that never fought")
	ui.free()
	completed = true

func test_history_opens_with_the_story():
	var ui = _ui("run_story_history")
	var r = ui.run_history.runs[0]
	check(r["story"].size() >= 5 and not r["deck"].is_empty() and r["epithet"] != "", "the history keeps the story")
	check(JSON.parse_string(JSON.stringify(r)) != null, "as plain data")
	check(_named(ui.screen_root, "StoryComic") != null and _named(ui.screen_root, "RunEpithet") != null, "Battles > Runs draws it")
	# a run from before the story opens as it always did
	for k in ["story", "deck", "epithet"]:
		r.erase(k)
	ui.menus.show_battles()
	check(_named(ui.screen_root, "RunRecap") != null and _named(ui.screen_root, "StoryComic") == null, "an older run keeps its plain recap")
	# a card that is gone (its pack turned off) leaves its place out
	r["story"] = [{"k": "best_turn", "tag": "BEST TURN", "title": "9 damage", "text": "Round 2.", "pic": "card:gone:card", "at": 1}, {"k": "unknown", "tag": "", "title": "x", "text": "y", "pic": "", "at": 1}]
	r["deck"] = [{"id": "gone:card", "n": 2, "new": false}, {"id": "base:spark", "n": 1, "new": true}]
	ui.menus.show_battles()
	check(_named(ui.screen_root, "StoryComic").get_child_count() == 2 and _named(ui.screen_root, "StoryDeck").get_child_count() == 1, "missing cards do no harm")
	ui.free()
	completed = true
