extends "res://tests/suite.gd"
# The champion showroom (src/ui/champion_showroom.gd) and the remade constellation (src/ui/star_chart.gd): Thomas,
# 2026-12-22, "your champion fills the screen, with their stars, relics and story around them" and "star powers light
# up and burst when you unlock them".
const Showroom = preload("res://src/ui/champion_showroom.gd")
const StarChart = preload("res://src/ui/star_chart.gd")
const VEYRA = "base:champ_veyra"

func _named(from, called):
	return from.find_child(called, true, false)

func _fresh(called):
	var ui = make_ui(12)
	ui.saves.save(called, ui.saves.new_profile(called))
	ui.use_profile(called)
	ui.saves.delete_run(ui.PROFILE)
	return ui

func test_the_champion_page_opens_on_the_showroom():
	var ui = _fresh("showroom")
	ui.menus.pick_champion(VEYRA)
	check(ui.menus.champion_tab == "showroom", "a champion opens on its showroom: " + ui.menus.champion_tab)
	for called in ["ChampionPicture", "ChampionCard", "ChampionName", "ShowroomQuote", "ShowroomStoryOpen", "ShowroomStars", "ShowroomShelf",
			"SocketSignature", "SocketRelic0", "SocketRelic2", "SocketMark3", "SocketMark6", "ShowroomConstellation", "ChampionAdventure", "SwapChampion"]:
		check(_named(ui.screen_root, called) != null, "it shows " + called)
	check(_named(ui.screen_root, "ChampionName").text == "VEYRA" and _named(ui.screen_root, "ChampionEpithet").text == "THE RED VOW",
		"the name, and under it what she is called")
	for i in range(1, 7):
		check(_named(ui.screen_root, "ShowroomStar_s%d" % i) != null, "star %d is on the arc" % i)
	ui.menus.step_champion(1)
	check(ui.menus.champion_tab == "showroom", "the next champion keeps the section")
	completed = true

func test_every_piece_is_a_way_into_its_section():
	var ui = _fresh("showroom_ways")
	for way in [["ShowroomStoryOpen", "journey"], ["SocketSignature", "relics"], ["SocketRelic1", "relics"], ["SocketMark3", "marks"]]:
		ui.menus.champion_tab = "showroom"
		ui.menus.show_champions(VEYRA)
		_named(ui.screen_root, way[0]).pressed.emit()
		check(ui.menus.champion_tab == way[1], "%s opens %s: %s" % [way[0], way[1], ui.menus.champion_tab])
	ui.menus.champion_tab = "showroom"
	ui.menus.show_champions(VEYRA)
	_named(ui.screen_root, "ShowroomStar_s4").pressed.emit()
	check(ui.screen == "constellation" and ui.menus.star_selected[VEYRA] == "s4", "a star opens the constellation on that star")
	completed = true

func test_the_arc_tells_lit_ready_and_locked_stars():
	var ui = _fresh("showroom_arc")
	var con = ui.progression.active_constellation(VEYRA)
	ui.progression.add_currency(ui.progression.currency_key(VEYRA, "fragments"), 25)
	ui.progression.unlock_node(con, "s1")
	var rows = ui.menus.showroom().star_rows(VEYRA)
	var states = rows["stars"].map(func(s): return s["state"])
	check(states[0] == "done" and states[2] == "locked" and states[5] == "locked", "lit first, later ones locked: %s" % [states])
	check(rows["bonus"] == 5 and rows["bonus_lit"] == 0, "five bonus stars, none lit")
	check(rows["stars"].map(func(s): return s["star"]) == [1, 2, 3, 4, 5, 6], "in order")
	completed = true

func test_the_forms_change_the_painting_in_place():
	var ui = _fresh("showroom_forms")
	ui.menus.champion_tab = "showroom"
	ui.menus.show_champions(VEYRA)
	var room = ui.menus.showroom()
	var forms = room.forms(VEYRA)
	check(forms.size() == 3, "Veyra has three forms: %d" % forms.size())
	var before = room.stage.path
	var drawn = ui.render_count
	room.pick_form(VEYRA, 2)
	check(room.form == 2 and room.stage.path == db.art_file(forms[2][0]) and room.stage.path != before, "the third form's painting stands there")
	check(ui.render_count == drawn, "the page was not built again")
	room.pick_form(VEYRA, 9)
	check(room.form == 2, "no such form: nothing changes")
	ui.menus.step_champion(1)
	check(room.form == 0, "another champion starts at its first form")
	completed = true

func test_names_split_and_fit():
	for c in [["Veyra, the Red Vow", "Veyra", "the Red Vow"], ["Queen Isveig of the Long Winter", "Queen Isveig", "of the Long Winter"],
			["Kragmaw the Ruinous", "Kragmaw", "the Ruinous"], ["Old Kettu", "Old Kettu", ""], ["Corwen and Ilka", "Corwen and Ilka", ""]]:
		check(Showroom.name_parts(c[0]) == [c[1], c[2]], "%s -> %s" % [c[0], Showroom.name_parts(c[0])])
	check(Showroom.name_size("BROODMOTHER VASHKA", 46, 330.0) < Showroom.name_size("OXX", 46, 330.0), "a long word gets smaller letters")
	check(Showroom.name_size("OXX", 46, 330.0) == 46, "a short one keeps the big ones")
	var font = ThemeDB.fallback_font
	check(Showroom.ArcStar.two_lines(font, "She Always Comes Back", 90.0, 15) == ["She Always", "Comes Back"], "a long star name breaks near its middle")
	check(Showroom.ArcStar.two_lines(font, "First Bell", 400.0, 15) == ["First Bell"], "a short one stays on a line")
	completed = true

func test_every_champion_has_a_showroom():
	var ui = _fresh("showroom_all")
	var room = ui.menus.showroom()
	for id in db.champions:
		var forms = room.forms(id)
		check(not forms.is_empty() and forms.size() <= Showroom.MAX_FORMS, "%s has forms to show" % id)
		check(room.star_rows(id)["stars"].size() > 0, "%s has stars on its arc" % id)
	completed = true

func test_the_painting_stands_between_the_words_and_the_stars():
	for room in [Vector2(1840, 1020), Vector2(1190, 740), Vector2(1240, 530)]:
		var clear = [420.0, 330.0]
		var r = Showroom.Stage.place(room, clear, false)
		check(absf(r.get_center().x - (clear[0] + (room.x - clear[0] - clear[1]) / 2.0)) < 0.5, "centred in the room left at %s" % room)
		check(r.end.y >= room.y, "down to the foot of the page at %s" % room)
	var up = Showroom.Stage.place(Vector2(600, 1200), [0, 0], true)
	check(up.position.x <= 0.0 and up.end.x >= 600.0, "upright: across the whole width")
	completed = true

# ---------- the constellation ----------

func _chart(lit: Array):
	var nodes = db.constellations["base:const_veyra"]["nodes"]
	var states = {}
	var most = 0
	for n in nodes:
		states[n["id"]] = "done" if lit.has(n["id"]) else "locked"
		if lit.has(n["id"]) and n["kind"] == "star":
			most = max(most, int(n["star"]))
	var chart = StarChart.new().setup(nodes, states, "", "Veyra, the Red Vow", most)
	for n in nodes:
		var b = preload("res://src/ui/node_button.gd").new()
		b.setup("star" if n["kind"] == "star" else "bonus", states[n["id"]], n["name"], "", 32.0)
		chart.add_star(n["id"], b)
	chart._place()
	return chart

func test_the_champion_wakes_with_its_stars():
	var none = _chart([])
	var some = _chart(["s1", "s2", "s3"])
	var all = _chart(["s1", "s2", "s3", "s4", "s5", "s6"])
	check(none.wake < some.wake and some.wake < all.wake and is_equal_approx(all.wake, 1.0), "asleep, waking, awake: %s %s %s" % [none.wake, some.wake, all.wake])
	check(none.figure.modulate.get_luminance() < all.figure.modulate.get_luminance(), "the painting brightens with them")
	all.set_mood(Color.RED, false)
	some.set_mood(Color.RED, false)
	check(all.halo.visible and not some.halo.visible, "all six lit: the halo stands behind the champion")
	check(some.flow._lines.size() == 2, "light runs along the lines between lit stars: %d" % some.flow._lines.size())
	for c in [none, some, all]:
		c.free()
	completed = true

func test_a_star_waits_for_its_burst():
	var chart = _chart(["s1", "s2"])
	chart.buttons["s3"].state = "open"
	chart.set_mood(Color.RED, true)
	check(chart._hold("s2") == ["s1"], "light runs to it from the star it hangs on")
	check(chart.burning == "s2" and not chart._lit("s2") and chart.lit_stars == 1, "unlit while its light gathers")
	check(chart.buttons["s2"].state == "open" and chart.buttons["s3"].state == "locked", "the star it opens waits too")
	chart._release()
	check(chart._lit("s2") and chart.lit_stars == 2 and chart.buttons["s2"].state == "done", "lit at the burst")
	check(chart.buttons["s3"].state == "open", "and the next star opens")
	chart.free()
	completed = true

func test_no_burst_without_effects():
	var chart = _chart(["s1"])
	chart.set_mood(Color.RED, false)   # effects off or reduced motion
	var told = [0]
	chart.ignite("s1", func(): told[0] += 1)
	check(told[0] == 1 and chart.burning == "" and not chart.has_node("Spark"), "the star is simply lit")
	chart.free()
	completed = true

func test_stars_grow_with_the_window():
	check(StarChart.grow_for(StarChart.MIN_SIZE) == 1.0 and StarChart.grow_for(Vector2(520, 360)) == 1.0, "small charts keep the small stars")
	check(StarChart.grow_for(Vector2(1400, 920)) > 1.2 and StarChart.grow_for(Vector2(4000, 3000)) == StarChart.GROW_MAX, "big ones grow, up to a limit")
	completed = true
