extends "res://tests/suite.gd"
# Thomas's 2.6 playtest (2026-12-09): the map stop's TRAVEL card opened below the stop, off the screen; pets and
# Posy moved about in battle; two victory pages at the end of a run; the map's secret-stop lines repeated themselves.
# Real-input checks: tools/stop_popup_check.gd (map cards), tools/rider_track.gd (pets and Posy),
# tools/world_map_start_check.gd (into every adventure from the world map).
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")
const XpResults = preload("res://src/ui/xp_results.gd")
const FreeSpot = preload("res://src/ui/free_spot.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

const SCREEN = Rect2(0, 0, 1333, 600)
const CARD = Vector2(330, 270)

func _inside(spot: Vector2) -> bool:
	return SCREEN.grow(-7.9).encloses(Rect2(spot, CARD))

func _covers(spot: Vector2, stop: Rect2) -> bool:
	return Rect2(spot, CARD).intersects(stop)

func test_the_stop_card_is_always_on_the_screen():
	# a stop in the middle: the card goes above it
	var mid = Rect2(600, 330, 120, 92)
	var p = AdventureScreens.popup_spot(mid, CARD, SCREEN)
	check(_inside(p) and p.y + CARD.y <= mid.position.y, "a stop with room above: the card sits above it (%s)" % str(p))
	# a stop near the top (the 2.6 bug: the card went under it and off the bottom of a 600 px phone page)
	var high = Rect2(150, 120, 120, 92)
	p = AdventureScreens.popup_spot(high, CARD, SCREEN)
	check(_inside(p), "a stop near the top: the card is still wholly on the screen (%s)" % str(p))
	check(not _covers(p, high), "and leaves the stop in view")
	# no room above or below: beside it
	var tall = Vector2(330, 420)
	var side = Rect2(400, 200, 120, 92)
	p = AdventureScreens.popup_spot(side, tall, SCREEN)
	check(SCREEN.grow(-7.9).encloses(Rect2(p, tall)) and not Rect2(p, tall).intersects(side), "no room above or below: beside the stop (%s)" % str(p))
	# near the right edge and the bottom
	for stop in [Rect2(1260, 480, 70, 70), Rect2(0, 0, 60, 60), Rect2(-200, 900, 60, 60)]:
		p = AdventureScreens.popup_spot(stop, CARD, SCREEN)
		check(_inside(p), "a stop at %s: the card stays on the screen (%s)" % [str(stop.position), str(p)])
	p = AdventureScreens.popup_spot(Rect2(), CARD, SCREEN)
	check(_inside(p) and absf(p.x + CARD.x / 2 - SCREEN.get_center().x) < 1.0, "no stop on the page: the middle")
	completed = true

func test_the_secret_hints_are_one_line():
	var one = AdventureScreens.secret_hint_line(["win 3 battles"])
	check(one == "A secret stop is hidden on this road. To find it: win 3 battles.", "one hint: %s" % one)
	var two = AdventureScreens.secret_hint_line(["win 3 battles", "hold 60 gold"])
	check(two.count("hidden on this road") == 1 and two.contains("win 3 battles") and two.contains("hold 60 gold"), "two hints share one sentence: %s" % two)
	completed = true

func test_the_secret_hints_show_once_on_the_map():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 261)
	ui.show_run()
	var hints = ui.screen_root.find_children("SecretHint*", "", true, false).filter(_shown)
	check(hints.size() <= 1, "at most one hint line on the map (%d)" % hints.size())
	ui.free()
	completed = true

func test_one_end_page_with_the_rewards_and_the_ways_on():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 262)
	ui.run.state["status"] = "won"
	ui.run.state["xp"] = 900
	ui.run.state["relics_found"] = ["base:relic_old_tome"]
	ui.show_run()
	check(ui.screen_root.find_child("XpResults", true, false) != null, "a won run ends on the experience page")
	check(ui.screen_root.find_child("ResultsHero", true, false) == null, "with no older victory page after it")
	var lines = XpResults.reward_lines(ui, ui.run, true)
	check(lines.any(func(l): return l[0] == "RELIC"), "the relic found is listed")
	check(lines.any(func(l): return l[0] == "REWARDS"), "and what the run paid")
	check(ui.screen_root.find_child("XpRewards", true, false) != null, "in a list of its own on the page")
	var go = ui.screen_root.find_child("EndRunAdventures", true, false)
	check(go != null and ui.screen_root.find_child("EndRunMenu", true, false) != null, "Start a new adventure and Main menu are on it")
	if go != null:
		go.pressed.emit()
	check(ui.run == null and ui.screen == "world_map", "Start a new adventure ends the run and opens the Adventures map (%s)" % ui.screen)
	ui.free()
	completed = true

func test_riders_wait_out_the_opening_hand():
	var ui = make_ui(263)
	if ui.battle_pet != null:
		check(ui.game.phase == "mulligan" and not ui.battle_pet.settled(), "the pet's spot is not taken during the opening hand")
	if ui.cheerleader != null:
		check(not ui.cheerleader.settled(), "nor Posy's")
	check(FreeSpot.reserved(ui).is_empty() or FreeSpot.reserved(ui)[0].size.x > 0, "the hand's strip is kept free once laid out")
	ui.free()
	completed = true

# On the page now: it and every parent are visible (old pages are hidden before they are freed).
func _shown(n) -> bool:
	while n != null:
		if n is CanvasItem and not n.visible:
			return false
		n = n.get_parent()
	return true
