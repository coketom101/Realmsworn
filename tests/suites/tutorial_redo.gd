extends "res://tests/suite.gd"
# The tutorial redo (2026-12-08): coach words for mouse and touch, the Keywords lesson, rings on map stops and
# rewards, the relic you keep from the guided adventure, the Adventure page tour (src/ui/page_tour.gd) and the
# Tutorial section of Settings > Gameplay. tools/tutorial_check.gd plays it all with real taps.
const Tutorial = preload("res://src/tutorial/tutorial.gd")

func _fresh_ui(name):
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_tutorial_redo_" + name
	ui.packs_root = "user://test_tutorial_redo_packs_" + name
	ui._ready()
	ui.saves.delete_run(ui.PROFILE)
	ui.profile.erase("tutorials")
	ui.profile.erase("tutorial_prompted")
	ui.profile["adventures"]["started"] = 0
	return ui

func _find(node, name) -> Variant:
	var hit = null
	for c in node.find_children(name, "", true, false):
		if not c.is_queued_for_deletion():
			hit = c
	return hit

# Every step that tells you to click or hover says it for fingers too.
func test_coach_words_for_mouse_and_touch():
	var steps = []
	for l in Tutorial.lessons():
		steps.append_array(l["steps"])
	var guide = Tutorial.guided()
	for id in guide["battles"]:
		steps.append_array(guide["battles"][id])
	for key in guide["tips"]:
		steps.append(guide["tips"][key])
	for t in Tutorial.tours():
		check(Tutorial.check_tour(t).is_empty(), "tour %s is complete: %s" % [t.get("id", "?"), Tutorial.check_tour(t)])
		steps.append_array(t["steps"])
	for s in steps:
		var text = Tutorial.text_of(s, false)
		var mouse_words = text.contains("click") or text.contains("Click") or text.contains("Hover") or text.contains("hover")
		if mouse_words:
			var t = Tutorial.text_of(s, true)
			check(t != text and not t.contains("click") and not t.contains("Click") and not t.contains("over over"), "a touch wording for: " + text.left(50))
	check(Tutorial.text_of({"text": "Click it", "touch": "Tap it"}, true) == "Tap it", "touch screens read the touch words")
	check(Tutorial.text_of({"text": "Click it"}, true) == "Click it", "else the one text")
	check(Tutorial.text_of("plain", false) == "plain", "an old plain tip still reads")
	completed = true

func test_lessons_cover_the_basics():
	var ids = Tutorial.lessons().map(func(l): return l["id"])
	for id in ["summoning", "attacking", "blocking", "spells", "keywords", "champions", "first_battle"]:
		check(ids.has(id), "lesson " + id)
	for l in Tutorial.lessons():
		check(Tutorial.check(l, db).is_empty(), "%s: %s" % [l["id"], Tutorial.check(l, db)])
	var kw = Tutorial.find("keywords")
	var hand = kw["battle"]["player"]["hand"] + kw["battle"]["player"]["board"]
	var words = {}
	for id in hand + kw["battle"]["enemy"]["board"]:
		for k in db.cards[id].get("keywords", []):
			words[k] = true
	for k in ["elusive", "challenger", "tough", "quick_attack"]:
		check(words.has(k), "the Keywords lesson shows " + k)
	completed = true

func test_guided_road_has_a_relic_and_rings():
	var guide = Tutorial.guided()
	check(Tutorial.check_guided(guide, db).is_empty(), "guided data: %s" % [Tutorial.check_guided(guide, db)])
	var relic = guide["adventure"]["nodes"].filter(func(n): return n["type"] == "relic")
	check(relic.size() == 1, "one relic stop")
	check(guide.get("keep_relics", false), "its relic is kept")
	var pool = guide["adventure"]["pools"][relic[0]["reward"]["pool"]]
	check(pool.size() >= 3 and pool.all(func(r): return db.relics.has(r)), "three relics to choose from")
	check(str(Tutorial.guided_entry(guide, "map", "").get("point", "")) == "stop:g1", "the first tip rings the first stop")
	check(str(Tutorial.guided_entry(guide, "won", "g5").get("point", "")) == "GuideTour", "the last tip rings the tour button")
	completed = true

func test_map_rings_the_stop_and_won_run_keeps_the_relic():
	var ui = _fresh_ui("relic")
	ui.start_guided_tutorial()
	var ring = _find(ui.screen_root, "GuidePoint")
	check(ring != null and ring.names == ["Stop_g1"], "the map's guide rings Training Yard")
	check(not ring.targets().is_empty() and ring.targets()[0].name == "Stop_g1", "the stop button is found by name")
	var bot = AIPlayer.new("aggressive", "hard")
	var guard = 0
	var chosen = ""
	while not ui.run.is_over() and guard < 60:
		guard += 1
		match ui.run.state["status"]:
			"map":
				var open = ui.run.available_nodes()
				ui.run.enter(open[0])
				ui.show_run()
			"combat":
				var n = 0
				while ui.game.phase != "over" and n < 3000:
					n += 1
					if ui.tutorial.current().get("wait", "") == "continue":
						ui.on_tutorial_continue()
						continue
					ui._do(bot.choose(ui.game, 0))
				ui._refresh()
				ui._on_battle_done()
			"reward":
				if ui.run.state["offer"]["kind"] == "relic":
					check(_find(ui.screen_root, "GuidePoint") != null, "the relic choice is ringed")
					chosen = ui.run.state["offer"]["options"][0]
				ui.run.choose_reward(0)
				ui.show_run()
			"shop":
				ui.run.leave()
				ui.show_run()
			"healer":
				ui.run.use_healer()
				ui.show_run()
			"defeated":
				ui.run.use_revive()
				ui.show_run()
	check(ui.run.state["status"] == "won", "the guided adventure is won")
	check(chosen != "", "a relic was offered")
	check(_find(ui.screen_root, "GuideTour") != null, "the end shows SHOW ME THE ADVENTURE PAGE")
	ui.guided_to_tour()
	check(int(ui.profile["relics"].get(chosen, 0)) >= 1, "the relic is kept")
	check(ui.run == null, "the finished run is closed")
	check(ui.screen == "adventure_setup" and ui.page_tours().active, "the Adventure page opens with its tour")
	check(_find(ui.screen_root, "PageTour") != null, "the tour box is drawn")
	# a second win keeps nothing more
	var before = ui.profile["relics"].duplicate()
	ui.page_tours().finish()
	ui.start_guided_tutorial()
	ui.run.state["relics_found"] = [chosen]
	ui.run.state["status"] = "won"
	ui.end_run()
	check(ui.profile["relics"] == before, "only the first win keeps a relic")
	ui.free()
	completed = true

func test_page_tour_walks_the_tabs():
	var ui = _fresh_ui("tour")
	var pt = ui.page_tours()
	check(pt.wants_auto("adventure_setup"), "a new player is due the tour")
	ui.menus.adventure_setup().open_home()
	check(not pt.active, "outside the running game the page does not start it by itself")
	check(pt.start("adventure_setup", true), "the tour starts")
	var steps = Tutorial.tour("adventure_setup")["steps"]
	var seen_tabs = {}
	var n = 0
	while pt.active and n < 20:
		n += 1
		var s = pt.current()
		check(ui.screen == "adventure_setup", "step %d is on the Adventure page" % n)
		check(_find(ui.screen_root, "PageTour") != null and _find(ui.screen_root, "PageTourRing") != null, "step %d draws its box and ring" % n)
		if s.has("tab"):
			check(ui.menus.adventure_setup().tab == s["tab"], "step %d opens %s" % [n, s["tab"]])
			seen_tabs[s["tab"]] = true
		var ring = _find(ui.screen_root, "PageTourRing")
		check(ring.names == [s["target"]] and not ring.targets().is_empty(), "step %d finds %s" % [n, s["target"]])
		if n == 2:
			pt.back()
			check(pt.step == 0, "Back goes one step back")
			pt.next()
		pt.next()
	check(n == steps.size(), "every step shown once (%d)" % n)
	for t in ["champion", "adventure", "relics", "options"]:
		check(seen_tabs.has(t), "the tour shows the %s section" % t)
	check(ui.profile["tutorials"].has(Tutorial.tour_key("adventure_setup")), "the tour is remembered")
	check(not pt.wants_auto("adventure_setup"), "and not offered by itself again")
	check(_find(ui.screen_root, "PageTour") == null or _find(ui.screen_root, "PageTour").is_queued_for_deletion(), "the box goes away")
	ui.free()
	completed = true

func test_settings_and_tutorial_page_replay():
	var ui = _fresh_ui("settings")
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("gameplay")
	check(_find(ui.screen_root, "GirlfriendMode") != null, "Girlfriend mode is on the Gameplay tab")
	check(_find(ui.screen_root, "TutorialButtons") == null, "the tutorial buttons moved to the Tutorial page (UI review 2026-12-11)")
	ui.menus.show_tutorials()
	for n in ["TutorialButtons", "ResetTutorial", "StartGuided", "Tour_adventure_setup"]:
		check(_find(ui.screen_root, n) != null, "Settings > Tutorial has " + n)
	ui.profile["tutorials"] = {"summoning": true, "tour:adventure_setup": true}
	ui.profile["tutorial_prompted"] = true
	ui.menus.settings_screen._on_reset_tutorial()
	check(not ui.profile.has("tutorials") and not ui.profile.has("tutorial_prompted"), "Start over forgets the tutorial")
	check(ui.menus.wants_tutorial_offer(), "and the main menu offers it again")
	ui.menus.show_tutorials()
	check(_find(ui.screen_root, "Tour_adventure_setup") != null, "the Tutorial page lists the page tour")
	check(_find(ui.screen_root, "LessonScroll") != null, "its lessons scroll")
	ui.free()
	completed = true
