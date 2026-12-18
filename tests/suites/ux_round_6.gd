extends "res://tests/suite.gd"
# UX round 6 (2026-12-18): the home page's card fan stays above the boxes in the panel's lower right (NEW HERE?,
# the download offers, NEXT UP), which covered the lower half of its cards on PC and phones.

func _live(ui, node_name) -> Variant:
	for n in ui.screen_root.find_children(node_name, "", true, false):
		var gone = false
		var at = n
		while at != null and at != ui.screen_root:
			gone = gone or at.is_queued_for_deletion()
			at = at.get_parent()
		if not gone:
			return n
	return null

func test_home_fan_keeps_above_the_new_here_box():
	var ui = make_ui(86)
	ui.profile.erase("tutorial_prompted")
	ui.profile["tutorials"] = {}
	ui.profile.get("adventures", {})["started"] = 0
	check(ui.menus.wants_tutorial_offer(), "the profile wants the offer (%s)" % ui.PROFILE)
	ui.menus.show_menu()
	var fan = _live(ui, "CardFan")
	var offer = _live(ui, "TutorialOffer")
	check(offer != null, "a new profile is offered the tutorial")
	if fan != null and offer != null:
		check(fan.notices.has(offer.get_parent()), "the fan keeps above the box that holds NEW HERE?")
	var goals = _live(ui, "NextGoals")
	if fan != null and goals != null:
		check(fan.notices.has(goals), "and above NEXT UP")
	ui.free()
	completed = true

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
