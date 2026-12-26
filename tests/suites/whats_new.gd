extends "res://tests/suite.gd"

# The picture tour after an update (src/update/tours.gd, src/ui/whats_new.gd).

const Tours = preload("res://src/update/tours.gd")
const WhatsNew = preload("res://src/ui/whats_new.gd")
const Updater = preload("res://src/update/updater.gd")
const RunStory = preload("res://src/progression/run_story.gd")

const STATE = "user://test_whats_new_state.json"

func _page(id, version, more := {}) -> Dictionary:
	return {"id": id, "version": version, "title": "Title " + id, "text": "Words about it.", "shot": "star_sets", "go": "quests", "try": "TRY " + id}.merged(more, true)

# Three made-up versions and the pages to come, and a state file of this suite's own.
func _begin():
	Tours._tours = {
		"9.1": {"version": "9.1", "title": "One", "pages": [_page("a", "9.1")]},
		"9.10": {"version": "9.10", "title": "Ten", "pages": [_page("d", "9.10"), _page("e", "9.10", {"go": "settings:display"}), _page("f", "9.10")]},
		"9.2": {"version": "9.2", "title": "Two", "pages": [_page("b", "9.2"), _page("c", "9.2")]},
		"next": {"version": "next", "title": "", "pages": [_page("z", "next")]}}
	Updater.state_path = STATE
	Updater.save_state({"seen_version": "9.2", "last_check": 5})

func _end():
	Tours._tours = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(STATE))
	Updater.state_path = "user://update_state.json"

func _ids(pages) -> Array:
	return pages.map(func(p): return p["id"])

# The home screen of a player with this many versions behind. VERSION is a constant, so the made-up versions count
# as older than the game.
func _home():
	for v in ["9.1", "9.2", "9.10"]:
		var t = Tours._tours[v]
		Tours._tours.erase(v)
		t["version"] = "0." + v
		for p in t["pages"]:
			p["version"] = "0." + v
		Tours._tours["0." + v] = t
	var ui = make_ui(3)
	ui.saves.delete_run(ui.PROFILE)
	ui.whats_new_live = true
	ui.profile["tutorial_prompted"] = true
	ui.profile["settings"]["feature_cards"] = true
	return ui

func _find(ui, name):
	var all = []   # (outside the scene tree the pages before this one are still there, waiting to be freed)
	for c in ui.screen_root.get_children():
		if not c.is_queued_for_deletion():
			all.append_array(([c] if c.name == name else []) + c.find_children(name, "", true, false))
	all = all.filter(func(n): return not n.is_queued_for_deletion())
	return all.back() if not all.is_empty() else null

func _panel(ui):
	var p = _find(ui, "WhatsNew")
	return p if p != null and p.visible else null

func test_which_pages_a_player_gets():
	_begin()
	check(Tours.versions("9.10") == ["9.10", "9.2", "9.1"], "the versions by number, newest first, without the pages to come")
	check(Tours.versions("9.2") == ["9.2", "9.1"], "nothing newer than the game")
	check(_ids(Tours.pages_since("9.1", "9.10")) == ["d", "e", "f", "b", "c"], "every version since, the newest first")
	check(Tours.pages_since("9.10", "9.10").is_empty(), "nothing after the same version")
	check(Tours.updated("", "9.10").is_empty(), "a new device has no news")
	check(Tours.updated("9.10", "9.10").is_empty(), "nor has a plain start")
	check(Tours.updated("9.11", "9.10").is_empty(), "nor an older copy")
	var t = Tours.updated("9.2", "9.10")
	check(t["from"] == "9.2" and int(t["page"]) == 0 and not t["later"], "an update has")
	check(Updater.load_state()["last_check"] == 5, "the updater's own state stays")
	Tours.keep({"from": "9.1", "page": 1, "later": true})
	check(Tours.updated("9.2", "9.10")["from"] == "9.1", "a tour that was not finished is not lost with the next update")
	check(Tours.updated("9.10", "9.10")["from"] == "9.1", "nor with a restart")
	Tours.keep({})
	check(Tours.updated("9.2", "9.2.1").is_empty() and Tours.pending().is_empty(), "a small fix without pages shows nothing")
	_end()
	completed = true

func test_the_tour_opens_once_and_ends():
	_begin()
	var ui = _home()
	ui.menus.show_menu()
	check(_panel(ui) == null, "nothing without an update")
	Tours.keep({"from": "0.9.2", "page": 0, "later": false})
	ui.menus.show_menu()
	check(_panel(ui) != null and _find(ui, "WhatsNewTitle").text == "Title d", "the home screen opens it on the first page")
	check(_find(ui, "WhatsNewHeading").text == "WHAT'S NEW IN 0.9.10", "and says which version")
	check(_find(ui, "WhatsNewBack").disabled, "no page before the first")
	_find(ui, "WhatsNewNext").pressed.emit()
	check(_find(ui, "WhatsNewTitle").text == "Title e" and int(Tours.pending()["page"]) == 1, "NEXT turns the page and remembers it")
	ui.menus.show_menu()
	check(_panel(ui) != null and _find(ui, "WhatsNewTitle").text == "Title e", "a home screen that redraws keeps it open on that page")
	ui.whats_new().turn(-1)
	check(_find(ui, "WhatsNewTitle").text == "Title d", "a swipe goes back")
	ui.whats_new().turn(1)
	ui.whats_new().turn(1)
	check(_find(ui, "WhatsNewNext").text == "DONE", "the last page ends it")
	_find(ui, "WhatsNewNext").pressed.emit()
	check(_panel(ui) == null and Tours.pending().is_empty(), "DONE closes it for good")
	ui.menus.show_menu()
	check(_panel(ui) == null and _find(ui, "WhatsNewNotice") == null, "it does not come back")
	ui.free()
	_end()
	completed = true

func test_try_it_and_go_on_later():
	_begin()
	var ui = _home()
	Tours.keep({"from": "0.9.2", "page": 0, "later": false})
	ui.menus.show_menu()
	_find(ui, "WhatsNewTry").pressed.emit()
	check(ui.screen == "quests" and _panel(ui) == null, "TRY goes to the thing")
	ui.menus.show_menu()
	check(_panel(ui) == null and _find(ui, "WhatsNewNotice") != null, "the pages left wait as a notice")
	_find(ui, "WhatsNewGoOn").pressed.emit()
	check(_panel(ui) != null and _find(ui, "WhatsNewTitle").text == "Title e", "which goes on with the next page")
	_find(ui, "WhatsNewTry").pressed.emit()
	check(ui.screen == "settings" and ui.menus.settings_screen.tab == "display", "a page can lead to one tab")
	ui.menus.show_menu()
	_find(ui, "WhatsNewDismiss").pressed.emit()
	check(Tours.pending().is_empty() and _find(ui, "WhatsNewNotice") == null, "No thanks ends it")
	Tours.keep({"from": "0.9.2", "page": 2, "later": false})
	ui.menus.show_menu()
	_find(ui, "WhatsNewTry").pressed.emit()
	check(Tours.pending().is_empty(), "nothing is left after the last page's TRY")
	Tours.keep({"from": "0.9.2", "page": 0, "later": false})
	ui.menus.show_menu()
	_find(ui, "WhatsNewClose").pressed.emit()
	check(Tours.pending().is_empty(), "Close ends it")
	ui.profile["settings"]["feature_cards"] = false
	Tours.keep({"from": "0.9.2", "page": 0, "later": false})
	ui.menus.show_menu()
	check(_panel(ui) == null and _find(ui, "WhatsNewNotice") != null, "a player who wants no tips gets the notice only")
	ui.profile["settings"]["feature_cards"] = true
	ui.whats_new_live = null
	ui.menus.show_menu()
	check(_panel(ui) == null, "tests and tools never see it by themselves")
	ui.free()
	_end()
	completed = true

func test_reading_it_again():
	_begin()
	var ui = _home()
	ui.menus.show_field_guide()
	check(_find(ui, "Guide_news").get_child_count() == 3 and _find(ui, "Guide_news").get_child(0).title == "Version 0.9.10: Ten", "the Guide lists the last versions, newest first")
	_find(ui, "Tour_0_9_2").pressed.emit()
	check(_panel(ui) != null and _find(ui, "WhatsNewTitle").text == "Title b", "a press reads that version's pages")
	_find(ui, "WhatsNewNext").pressed.emit()
	check(Tours.pending().is_empty(), "reading again leaves nothing to go on with")
	_find(ui, "WhatsNewNext").pressed.emit()
	check(_panel(ui) == null and ui.screen == "field_guide", "and ends on the Guide")
	ui.free()
	_end()
	completed = true

func test_a_page_about_something_still_closed():
	_begin()
	var ui = _home()
	ui.profile["intro"] = {}
	ui.profile["unlock_ladder"] = "on"
	ui.profile["adventures"]["won"] = 0
	ui.whats_new().open([_page("g", "0.9.10", {"feature": "echoes"})], 0, "NEW", true)
	check(not _find(ui, "WhatsNewTry").visible and _find(ui, "WhatsNewText").text.contains("Opens after"), "a new player reads when it opens instead of trying it")
	ui.profile["intro"] = {"all": true}
	ui.whats_new().open([_page("g", "0.9.10", {"feature": "echoes"})], 0, "NEW", true)
	check(_find(ui, "WhatsNewTry").visible, "everybody else can try it")
	ui.free()
	_end()
	completed = true

func test_every_real_page_and_every_way():
	Tours._tours = null
	var ui = make_ui(3)
	ui.saves.delete_run(ui.PROFILE)
	for v in Tours.all():
		for p in Tours.all()[v]["pages"]:
			check(Tours.shot(p, false) != "" or RunStory.picture(ui.db, str(p.get("pic", ""))) != "", "%s/%s has a picture" % [v, p["id"]])
			check(WhatsNew.GO.has(str(p.get("go", "quests")).get_slice(":", 0)), "%s/%s leads somewhere" % [v, p["id"]])
	var screens = {"star_sets": "constellation", "ratings": "champions", "champions": "champions", "champion": "champion", "bosses": "bosses", "world_map": "world_map", "surprise": "champions", "modes": "modes",
		"quests": "quests", "expeditions": "expeditions", "guide": "field_guide", "team_moves": "team_moves", "settings": "settings"}
	for word in WhatsNew.GO:
		ui.menus.show_menu()
		ui.whats_new()._go(word, "")
		check(screens.has(word) and ui.screen == screens.get(word, ""), "%s opens its page (%s)" % [word, ui.screen])
		if word == "star_sets":
			check(_find(ui, "StarSetPanel") != null, "with the sets side by side")
		if word == "ratings":
			check(ui.menus.champion_sort == "power", "the strongest first")
	ui.progression.profile["adventures"]["started"] = 1
	ui.whats_new()._go("surprise", "")
	check(ui.screen == "menu" and _find(ui, "SurprisePanel") != null, "Surprise me opens once there is something to pick from")
	ui.whats_new()._go("guide", "echoes")
	check(_find(ui, "FeatureCard") != null, "a feature's own card")
	ui.free()
	completed = true
