extends "res://tests/suite.gd"
# UX round 6 (2026-12-18).

# The page tour's box moves up off the page's own ways on (EMBARK on the sideways phone Adventure page).
func test_tour_box_clears_the_footer_buttons():
	var Tour = load("res://src/ui/page_tour.gd")
	var size = Vector2(380, 140)
	var embark = Rect2(Vector2(0, 520), Vector2(400, 56))
	var at = Tour.clear_of(Vector2(24, 440), size, [embark], 24.0)
	check(not Rect2(at, size).intersects(embark), "the box no longer covers EMBARK (%s)" % at)
	check(at.x == 24.0, "it only moves up")
	var free_at = Tour.clear_of(Vector2(24, 100), size, [embark], 24.0)
	check(free_at == Vector2(24, 100), "a box clear of the buttons stays where it was")
	# two buttons stacked: moving off the lower one lands on the upper one, which moves it again
	var upper = Rect2(Vector2(0, 380), Vector2(400, 50))
	var both = Tour.clear_of(Vector2(24, 440), size, [upper, embark], 24.0)
	check(not Rect2(both, size).intersects(upper) and not Rect2(both, size).intersects(embark), "clear of both (%s)" % both)
	check(Tour.clear_of(Vector2(24, 440), size, [Rect2(0, 100, 400, 400)], 24.0).y == 24.0, "never above the margin")
	completed = true
