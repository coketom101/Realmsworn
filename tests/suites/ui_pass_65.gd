extends "res://tests/suite.gd"
# UI pass 65 (2026-12-12): the PC adventure map draws its road bigger (it took 78% of the room between the bars).

func test_pc_map_fills_more_height():
	var ui = make_ui(65)
	var a = ui.adventure_ui
	var z = a.auto_map_zoom(Vector2(2050, 408), "right")
	var want = (800.0 - a.MAP_PAGE_REST) * a.MAP_SHARE_PC / 408.0
	check(is_equal_approx(z, clamp(want, 1.0, 1.45)) and z > 1.25, "a 408 px road opens at x%.2f on an 800 px page" % z)
	check(a.auto_map_zoom(Vector2(2050, 900), "right") == 1.0, "a tall road never opens below x1")
	ui.free()
	completed = true
