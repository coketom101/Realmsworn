extends "res://tests/suite.gd"
# A better version of the design, part 4 (2026-12-26): the battle table as an arena, the slim plates of small buttons,
# cards that fill a phone's library, power rewards beside each other on a sideways phone.
const ArtTile = preload("res://src/ui/art_tile.gd")
const BattleTable = preload("res://src/ui/battle_table.gd")
const CardsScreen = preload("res://src/ui/cards_screen.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const Plate = preload("res://src/ui/plate.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

func test_the_carving_is_built_once_for_a_table():
	var t = BattleTable.new()
	var built = [0]
	var build = func(m):
		built[0] += 1
		t._build_floor(m, Vector2(600, 300), 200.0)
	var a = t._kept("a test floor", build)
	var b = BattleTable.new()
	check(b._kept("a test floor", build) == a and built[0] == 1, "the next redraw's table takes the same mesh")
	check(a[0].size() == a[1].size() and a[2].size() % 3 == 0, "a colour for every point, whole triangles")
	check(Array(a[2]).max() < a[0].size(), "no corner points past the mesh")
	for p in a[0]:
		check(p.distance_to(Vector2(600, 300)) <= 205.0, "the ring keeps to its size")
	BattleTable._meshes.erase("a test floor")
	t.free()
	b.free()
	completed = true

func test_rim_and_places_stay_inside_the_table():
	var t = BattleTable.new()
	var m = [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	var r = Rect2(100, 50, 900, 500)
	t._build_rim(m, r)
	check(Array(m[0]).all(func(p): return r.grow(4.0).has_point(p)), "the rim runs along the table's edge")
	m = [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	t._build_places(m, 5, Rect2(120, 70, 150, 110), 160.0)
	check(Array(m[0]).all(func(p): return Rect2(120, 70, 160.0 * 4 + 150, 110).grow(3.0).has_point(p)), "five places beside each other")
	t.free()
	completed = true

func test_library_cards_fill_a_phones_row():
	check(CardsScreen.filled_w(200, 560) == 273.0, "two a row share the width: %s" % CardsScreen.filled_w(200, 560))
	for room in [300.0, 560.0, 1150.0]:
		for least in [160.0, 200.0, 240.0, 300.0]:
			var w = CardsScreen.filled_w(least, room)
			var n = floor((room + 14.0) / (w + 14.0))
			check(w >= least and (n < 1.0 or n * (w + 14.0) - 14.0 <= room), "%d in %d: %d" % [int(least), int(room), int(w)])
	completed = true

func test_small_buttons_are_plates():
	for on in [true, false]:
		var b = Button.new()
		UITheme.chip(b, on)
		for st in ["normal", "hover", "pressed"]:
			check(b.get_theme_stylebox(st) is Plate, "%s, chosen %s" % [st, on])
		check(b.get_theme_stylebox("normal").top != b.get_theme_stylebox("hover").top, "it answers the pointer")
		b.free()
	completed = true

func test_a_hero_panel_has_cut_corners():
	var h = HeroPanel.new()
	var pts = h._outline(Rect2(0, 0, 130, 240), HeroPanel.CUT)
	check(pts.size() == 8 and not pts.has(Vector2.ZERO) and pts.has(Vector2(HeroPanel.CUT, 0)), "eight points, no square corner")
	h.free()
	completed = true

func test_a_picture_tile_has_the_shape_of_a_plate():
	var t = ArtTile.new()
	t.size = Vector2(300, 180)
	var cut = t._shape(0.0)
	check(not Vector2.ZERO in cut and not Vector2(300, 180) in cut, "all four corners are cut")
	t.crown = true
	var crown = t._shape(0.0)
	check(not Vector2.ZERO in crown and Vector2(300, 180) in crown and Vector2(0, 180) in crown, "the head of a plate is square at its foot")
	check(crown.size() == cut.size(), "and has as many points")
	t.free()
	completed = true

func test_a_modes_painting_opens_it():
	var ui = runner.make_adventure_ui()
	ui.menus.show_modes()
	var tile = null
	for id in ui.modes.order():
		if ui.modes.why_locked(id, ui.local_now()) == "":
			tile = ui.screen_root.find_child("Mode_" + id.replace(":", "_"), true, false)
			break
	check(tile != null, "a mode is open")
	if tile != null:
		var art = tile.find_child("ModeArt", true, false)
		check(art.crown and art.title != "" and art.stars > 0, "its name and stars are on the painting")
		art.pressed.emit()
		check(ui.screen == "adventure_champions", "a press on the painting is a press on Choose champion: %s" % ui.screen)
	completed = true
