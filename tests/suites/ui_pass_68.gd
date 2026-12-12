extends "res://tests/suite.gd"
# UI pass 68 (2026-12-12): the Sandbox's board and hand zones show their free places as card outlines (the first
# with a +) instead of a box saying "Empty"; a click on one aims the picker at that zone.
const Sandbox = preload("res://src/ui/sandbox_screen.gd")

func test_ghost_count():
	check(Sandbox.ghost_count(0) == Sandbox.ZONE_PLACES, "an empty zone shows every place")
	check(Sandbox.ghost_count(4) == Sandbox.ZONE_PLACES - 4, "places beside the cards")
	check(Sandbox.ghost_count(9) == 0, "a full row shows none")
	completed = true

func test_zone_places_aim_the_picker():
	var ui = make_ui(68)
	ui.show_sandbox()
	var places = ui.screen_root.find_children("ZoneSlot_enemy_hand_*", "", true, false)
	check(places.size() == Sandbox.ZONE_PLACES, "the enemy hand shows its free places (%d)" % places.size())
	if not places.is_empty():
		check(places[0].plus and not places[1].plus, "the first place shows a +")
		places[0].pressed.emit()
		check(ui.sandbox_ui.target == ["enemy", "hand"], "a click on a place aims the picker there (%s)" % [ui.sandbox_ui.target])
	ui.free()
	completed = true
