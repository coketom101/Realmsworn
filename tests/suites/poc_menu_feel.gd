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
