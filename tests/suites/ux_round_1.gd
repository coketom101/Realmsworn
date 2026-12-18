extends "res://tests/suite.gd"
# UX round 1 (2026-12-18, Thomas: raise every section to a 10): stale overlays and messages, the defeat page,
# grouped unlock lines, the constellation's name room, the prestige box words.
const SaveSystem = preload("res://src/save/save_system.gd")
const StarChart = preload("res://src/ui/star_chart.gd")

func _adventure_ui():
	SaveSystem.new("user://test_ux_round_1").delete_run("default")
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_ux_round_1"
	ui._ready()
	return ui

# A node of the page now on screen (pages swapped out wait for queue_free, and tests never see a frame).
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

func test_card_view_closes_when_another_screen_opens():
	var ui = make_ui(71)
	ui.show_cards()
	var view = ui.open_card_zoom(ui._card_info("base:kael"))
	check(view != null and ui.card_zoom != null, "the card view opens on the card library")
	ui.show_cards()
	check(ui.card_zoom != null, "a redraw of the same screen keeps it")
	ui.menus.show_settings()
	check(ui.card_zoom == null, "another screen closes it (it stayed over every later page on upright phones)")
	ui.free()
	completed = true

func test_a_shown_message_does_not_follow_to_the_next_page():
	var ui = make_ui(72)
	ui.message = "Imported the save."
	ui.menus.show_settings()
	check(ui.screen_root.find_child("PageMessage", true, false) != null, "the page shows the message")
	ui.menus.show_quests()
	check(ui.message == "" and _live(ui, "PageMessage") == null, "the next page does not")
	ui.menus.show_settings()
	ui.message = "Saved."   # set for the page about to open: it survives the move
	ui.menus.show_quests()
	check(ui.message == "Saved.", "a message set for the next page waits for it")
	ui.free()
	completed = true

func test_defeat_page_is_a_scene_with_the_run_in_the_drawer():
	var ui = _adventure_ui()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 318)
	ui.run.state["status"] = "defeated"
	ui.run.state["node"] = ui.run.adventure()["start"]["nodes"][0]
	ui.run.state["revives"] = 1
	ui.run.state["stats"] = {"wins": 3}
	ui.show_run()
	check(ui.adventure_ui.drawer_mode, "the run panel waits in the drawer")
	var far = ui.screen_root.find_child("DefeatSoFar", true, false)
	check(far != null and far.text.begins_with("3 battles won"), "it says how far the road came (%s)" % (far.text if far != null else "none"))
	ui.run.state["stats"] = {"wins": 0}
	ui.show_run()
	check(_live(ui, "DefeatSoFar") == null, "no 0 battles line")
	ui.free()
	completed = true

func test_unlock_lines_group_adventures_and_nightmares():
	var ui = _adventure_ui()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 319)
	var nightmares = []
	var plain = []
	for id in ui.db.adventures:
		var n = str(ui.db.adventures[id].get("name", ""))
		if n.begins_with("Nightmare: ") and nightmares.size() < 3:
			nightmares.append(id)
		elif not n.begins_with("Nightmare: ") and plain.size() < 2:
			plain.append(id)
	var a = ui.adventure_ui.adventure_group(nightmares)
	check(a.begins_with("3 Nightmares (") and not a.contains("Nightmare: "), "Nightmares named once (%s)" % a)
	var b = ui.adventure_ui.adventure_group(plain)
	check(b.begins_with("2 adventures (") and not b.contains("the adventure"), "adventures named once (%s)" % b)
	var lines = ui.adventure_ui.result_lines({"unlocked": {"adventures": plain}, "next_unlock": {"wins": 1, "adventures": nightmares}}, ui.run.state, true)
	var texts = {}
	for l in lines:
		texts[l[0]] = l[1]
	check(str(texts.get("UNLOCKED", "")).contains("2 adventures ("), "UNLOCKED uses it (%s)" % texts.get("UNLOCKED", ""))
	check(str(texts.get("NEXT", "")).contains("3 Nightmares ("), "NEXT uses it (%s)" % texts.get("NEXT", ""))
	ui.free()
	completed = true

func test_constellation_name_has_room_between_its_stars():
	var nodes = []
	for i in range(6):
		nodes.append({"id": "s%d" % i, "kind": "star", "star": i + 1})
	var narrow = StarChart.layout(nodes, Vector2(520, 700))
	var wide = StarChart.layout(nodes, Vector2(900, 560))
	check(narrow.has("name_room") and narrow["name_room"] < wide["name_room"], "a narrow chart leaves the name less room (%s < %s)" % [narrow.get("name_room"), wide.get("name_room")])
	check(narrow["name_room"] > 0.0, "but some")
	completed = true
