extends "res://tests/suite.gd"
# The better look of 25 Dec 2026 (Thomas: "even better in current design in every way possible"): the cut-corner
# plates, the champion on the home screen and at the end of a battle, and a painting behind every menu page.
const Plate = preload("res://src/ui/plate.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Stage = preload("res://src/ui/champion_stage.gd")
const ResultScreen = preload("res://src/ui/result_screen.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")
const TableMoments = preload("res://src/ui/table_moments.gd")

func test_plates():
	var r = Plate.ring(Vector2(200, 60), 10.0, 0.0)
	check(r.size() == Plate.N and r[0] == Vector2(0, 10) and r[1] == Vector2(10, 0), "the corners are cut")
	for p in Plate.ring(Vector2(200, 60), 10.0, 3.0):
		check(Rect2(Vector2(3, 3), Vector2(194, 54)).grow(0.01).has_point(p), "a ring stays inside the one before it: %s" % p)
	var b = UITheme.gold_plate("normal")
	b._build(Vector2(200, 60))
	var n = b._pts.size()
	check(n > Plate.N * 3 and b._cols.size() == n, "one mesh with a colour a point")
	check(b._tris.size() % 3 == 0 and Array(b._tris).max() < n, "its triangles name points it has")
	var c = b.duplicate()
	c.bg_color = Color.RED
	c.set_border_width_all(3)
	check(c.top == Color.RED and c.rim_w == 3 and b.top != Color.RED, "a copy takes StyleBoxFlat's names, the first keeps its look")
	completed = true

func _result(room: Vector2, more = {}):
	var res = {"title": "VICTORY", "line": "Won in round 7 with 30 Nexus health left.", "win": true, "over": "Against The Keeper of Hours",
		"stats": [[12, "ROUNDS"], [240, "NEXUS DAMAGE"], [99, "BEST HIT"], [38, "ENEMIES FELLED"]],
		"feats": [{"text": "FLAWLESS", "sub": "Your Nexus took no damage"}, {"text": "TRIPLE KILL"}], "art": ["a.jpg"]}
	res.merge(more, true)
	return ResultScreen.new().setup(res, Rect2(Vector2.ZERO, room), [["CONTINUE", func(): pass, true], ["WATCH AGAIN", func(): pass, false]])

func test_result_screen_fits_every_window():
	for room in [Vector2(1280, 800), Vector2(1422, 800), Vector2(1333, 600), Vector2(1778, 800), Vector2(600, 1067), Vector2(600, 1333)]:
		var s = _result(room)
		var free = room.y - s.words.offset_top + s.words.offset_bottom
		check(s.words.get_combined_minimum_size().y <= free, "%s: the words fit in %d: %d" % [room, free, s.words.get_combined_minimum_size().y])
		var col = ResultScreen.column(room)
		check(col[0] >= 0 and col[0] + col[1] <= room.x and s.words.get_combined_minimum_size().x <= col[1] + 0.5, "%s: and across" % room)
		if room.x > room.y:
			var spot = Stage.place(room, s.stage.stand, false, true)
			check(spot.get_center().x > col[0] + col[1] and spot.get_center().x < room.x, "%s: the champion stands beside them, not behind (%s)" % [room, spot])
		s.free()
	completed = true

func test_see_the_board_and_back():
	var s = _result(Vector2(1280, 800))
	s.arrive(1.0)
	check(s._tiles[1][0].text == "240", "the numbers end at what the battle came to")
	s.show_board()
	check(not s.stage.visible and not s.words.visible and s._board.visible, "the table shows, with the way back")
	s.show_board()
	check(s.stage.visible and s.words.visible, "and back")
	s.free()
	completed = true

func test_two_champions_share_the_stage():
	var s = _result(Vector2(1333, 600), {"art": ["a.jpg", "b.jpg"]})
	check(s.stage.mate != null and s.stage.mate.art_file == "b.jpg" and s.stage.figure.art_file == "a.jpg", "a run of two shows both")
	for up in [false, true]:
		var room = Vector2(600, 1333) if up else Vector2(1333, 600)
		var two = Stage.place_two(room, [0.0 if up else 560.0, 0.0], up)
		check(two[0].get_center().x < two[1].get_center().x and two[1].get_center().x < room.x, "side by side (%s)" % [two])
	s.free()
	completed = true

func test_battle_numbers():
	var g = make_game()
	var rows = TableMoments.stats_of(g, 0)
	check(rows.size() == 4 and rows[0] == [1, "ROUND"], "rounds, damage, best hit, enemies felled: %s" % [rows])
	g.damage_nexus(1, 6)
	rows = TableMoments.stats_of(g, 0)
	check(rows[1][0] == 6 and rows[2][0] == 6, "your damage is what their Nexus lost (%s)" % [rows])
	completed = true

func test_every_menu_page_has_its_painting():
	var ui = make_ui(77)
	for page in ui.PAGE_PAINTINGS:
		check(ui.ArtFolder.find("backgrounds", ui.PAGE_PAINTINGS[page]) != "", "%s has a painting" % page)
	ui.menus.show_credits()
	ui.update_backdrop()
	check(ui.backdrop.current_path.contains("saltspire") and ui.backdrop.mood == "page", "a page shows it, dimmed")
	ui.free()
	completed = true

func test_home_champion_stands_clear_of_the_words():
	for room in [Vector2(1422, 800), Vector2(1333, 600)]:
		var r = HomeParts.Hero.spot(room, false)
		check(r.get_center().x > room.x * 0.6 and r.end.x < room.x * 1.05, "%s: at the right (%s)" % [room, r])
	check(HomeParts.Hero.spot(Vector2(600, 1333), true).position.y > 90, "upright it starts under the top row")
	completed = true
