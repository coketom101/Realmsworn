extends "res://tests/suite.gd"
# PoC look and feel, part 5 (2026-12-06): picture tiles on the home screen, champion portraits on the adventure
# champion choice, screens sliding in.
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")

func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func test_home_tiles_plan():
	var ui = make_ui(81)
	ui.saves.delete_run(ui.PROFILE)
	var plan = ui.menus.home_tiles_plan()
	check(plan.size() == 3, "three tiles")
	check(plan.map(func(p): return p["name"]) == ["HomeTilePlay", "HomeTileChampions", "HomeTileQuests"], "play, champions, quests")
	check(plan[0]["title"] == "ADVENTURE" and plan[0]["go"] == "adventures", "no saved run: the big tile starts an adventure")
	check(plan[1]["go"] == "champions" and plan[2]["go"] == "quests", "the small tiles open champions and quests")
	for p in plan:
		check(str(p["art"]) != "", "%s has a picture" % p["name"])
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	plan = ui.menus.home_tiles_plan()
	check(plan[0]["title"] == "CONTINUE" and plan[0]["go"] == "continue", "a saved run turns it into CONTINUE")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_home_screen_has_the_tiles():
	var ui = make_ui(82)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_menu()
	for n in ["HomeTilePlay", "HomeTileChampions", "HomeTileQuests"]:
		check(_newest(ui, n) != null, "%s is on the home screen" % n)
	ui.free()
	completed = true

func test_face_rect_stays_inside_the_picture():
	for tex in [Vector2(704, 1000), Vector2(1280, 640), Vector2(512, 512)]:
		var r = ChampionPortrait.face_rect(tex, Vector2(126, 148))
		check(r.position.x >= 0 and r.position.y >= 0 and r.end.x <= tex.x + 0.01 and r.end.y <= tex.y + 0.01, "inside %s" % str(tex))
		check(abs(r.size.x / r.size.y - 126.0 / 148.0) < 0.01, "keeps the box shape for %s" % str(tex))
	completed = true

func test_champion_choice_shows_portraits():
	var ui = make_ui(83)
	ui.menus.show_adventure_champions("base:adv_ashen_road")
	var all = ui.screen_root.find_children("Portrait_*", "", true, false)
	check(not all.is_empty(), "champions are portraits")
	var p = all[-1]
	check(p.has_meta("zoom_card") and ui.db.cards.has(str(p.get_meta("zoom_card"))), "a portrait opens its full card")
	check(p.custom_minimum_size == ChampionPortrait.SIZE, "portrait size")
	var locked = all.filter(func(x): return x.locked)
	var open = all.filter(func(x): return not x.locked)
	check(not open.is_empty(), "the starter champions are open")
	if not locked.is_empty():
		check(locked[0].tooltip_text != "", "a locked one says why")
	ui.free()
	completed = true

# The tidy home list (2026-12-06, Thomas: "main menu does look cluttered ... have a exit button for pc and phones").
func test_home_list_is_short_and_grouped():
	var ui = make_ui(84)
	ui.menus.menu_group = ""
	var plan = ui.menus.menu_plan()
	var keys = plan.map(func(e): return e["key"])
	check(keys == ["collection", "battles", "create", "tutorial", "settings", "exit"], "six entries: %s" % str(keys))
	var kids = []
	for e in plan:
		for k in e.get("kids", []):
			kids.append(k["key"])
	check(kids == ["cards", "pets", "treasures", "codex", "cache", "studio", "sandbox", "packs"], "every old entry is still one tap inside a group (and the Treasure Vault): %s" % str(kids))
	ui.menus.show_menu()
	check(_newest(ui, "Menu_collection") != null and _newest(ui, "Menu_exit") != null, "groups and EXIT are on the list")
	check(_newest(ui, "Menu_codex") == null or not _newest(ui, "Menu_codex").is_visible_in_tree(), "groups start closed")
	ui.menus.toggle_menu_group("collection")
	for k in ["cards", "codex", "cache"]:
		check(_newest(ui, "Menu_" + k) != null, "opening COLLECTION shows %s" % k)
	ui.menus.toggle_menu_group("collection")
	check(ui.menus.menu_group == "", "and pressing it again closes it")
	ui.free()
	completed = true

func test_exit_asks_then_quits():
	var ui = make_ui(85)
	ui.menus.show_menu()
	check(_newest(ui, "Menu_exit").get_meta("back", false), "the back gesture on the home screen asks to leave")
	ui.menus.open_exit_confirm()
	var box = _newest(ui, "ExitConfirm")
	check(box != null, "EXIT asks first")
	var stay = box.find_child("ExitStay", true, false)
	check(stay != null and stay.get_meta("back", false), "STAY is the panel's back button")
	stay.pressed.emit()
	check(not box.visible, "STAY closes it")
	ui.menus.open_exit_confirm()
	_newest(ui, "ExitConfirm").find_child("ExitGame", true, false).pressed.emit()
	check(ui.quit_asked, "EXIT GAME closes the game")
	ui.free()
	completed = true
