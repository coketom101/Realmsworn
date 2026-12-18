extends "res://tests/suite.gd"
# G. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.raph editors
const Vocab = preload("res://src/content/vocabulary.gd")

func test_studio_constellation_editor():
	var ui = runner.make_studio_ui("const")
	ui.show_studio()
	var s = ui.studio
	s.select_kind("constellations")
	s.on_new()
	var cid = s.selected
	var con = func(): return s.model.get_entry("constellations", cid)
	check(cid.begins_with("custom:") and con.call()["nodes"].size() == 6, "new constellation has six stars")
	check(s.model.validate_entry("constellations", con.call()).is_empty(), "template is valid")
	check(s.canvas != null and s.canvas.buttons.size() == 6, "node canvas drawn")
	runner.click(s.canvas, s.canvas.center_of("s3"))
	check(s.graph_node == "s3", "clicking a star selects it")
	# Drag with the mouse: press on the star, move, release over another cell.
	var press = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = s.canvas.center_of("s3")
	s.canvas._gui_input(press)
	var target = s.canvas.cell_pos(2, 3) + Vector2(60, 28)
	var move = InputEventMouseMotion.new()
	move.position = target
	s.canvas._gui_input(move)
	var up = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = target
	s.canvas._gui_input(up)
	var n3 = s._node(con.call(), "s3")
	check(n3["x"] == 2 and n3["y"] == 3, "dragging moves the star: %s,%s" % [n3["x"], n3["y"]])
	check(not s.canvas.drag_to("s3", 0, 1), "cannot drop onto another star")
	s.add_graph_node(-999, -999)
	var added = s.graph_node
	check(s._node(con.call(), added)["requires"] == ["s3"], "new star needs the selected star")
	s.toggle_link("s1", added)
	check(s._node(con.call(), added)["requires"].has("s1"), "linking adds a prerequisite")
	s.graph_node = "s1"
	s.show()
	runner.click(s.canvas, s.canvas.center_of(added), MOUSE_BUTTON_RIGHT)
	check(not s._node(con.call(), added)["requires"].has("s1"), "right-click link toggles it off again")
	s.toggle_link("s6", "s1")
	check(s.model.validate_entry("constellations", con.call()).any(func(e): return e.contains("loop")), "loop reported")
	s.on_undo()
	check(s.model.validate_entry("constellations", con.call()).is_empty(), "undo removes the loop")
	check(s.rename_graph_node(added, "blessing") and s._node(con.call(), "blessing") != null, "star renamed")
	s._node(s.working, "blessing")["cost"] = {"stardust": 5}
	s._node(s.working, "s3")["replaces"] = "s1"
	s.commit()
	check(s._node(con.call(), "blessing")["cost"]["stardust"] == 5, "cost edited")
	s.delete_graph_node("s2")
	check(s._node(con.call(), "s2") == null and not s._node(con.call(), "s3")["requires"].has("s2"), "delete removes the star and its links")
	var before = s.canvas.custom_minimum_size
	s.canvas.empty_cell.emit(7, 0)
	check(s._node(con.call(), s.graph_node)["x"] == 7, "double-click spot adds a star there")
	check(s.canvas.custom_minimum_size.x > before.x, "canvas grows with the graph")
	s.working["champion"] = "base:champ_veyra"
	s.commit()
	s.on_save()
	check(ui.db.constellations.has(cid), "saved constellation loads: " + str(ui.content_problems))
	check(ui.progression.constellations_for("base:champ_veyra").has(cid), "champion can switch to the new constellation")
	ui.menus.show_constellation("base:champ_veyra")
	completed = true

func test_studio_adventure_map_editor():
	var ui = runner.make_studio_ui("adv")
	ui.use_profile("default")
	ui.show_studio()
	var s = ui.studio
	s.select_kind("adventures")
	s.on_new()
	var aid = s.selected
	var adv = func(): return s.model.get_entry("adventures", aid)
	check(s.model.validate_entry("adventures", adv.call()).is_empty(), "template is valid: " + str(s.model.validate_entry("adventures", adv.call())))
	s.graph_node = "s1"
	s.add_graph_node(-999, -999)
	var shop = s.graph_node
	check(s._node(adv.call(), "s1")["next"].has(shop), "new stop follows the selected one")
	s._node(s.working, shop)["type"] = "shop"
	s.commit()
	s.toggle_link(shop, "s3")
	check(s.model.validate_entry("adventures", adv.call()).is_empty(), "branch to the boss is valid")
	s.toggle_link("s3", "s1")
	check(s.model.validate_entry("adventures", adv.call()).any(func(e): return e.contains("loops")), "route loop reported")
	s.on_undo()
	s.toggle_link("s1", shop)
	check(s.model.validate_entry("adventures", adv.call()).any(func(e): return e.contains("cannot be reached")), "unreachable stop reported")
	s.toggle_link("s1", shop)
	s._node(s.working, "s2")["type"] = "event"
	s.commit()
	s.graph_node = "s2"
	s.show()
	check(s.model.validate_entry("adventures", adv.call()).any(func(e): return e.contains("needs options")), "event without options reported")
	s.working = s.model.get_entry("adventures", aid).duplicate(true)
	s._node(s.working, "s2")["event"] = {"text": "A quiet camp.", "options": [{"label": "Rest", "reward": {"heal": 5}}]}
	s.commit()
	check(s.model.validate_entry("adventures", adv.call()).is_empty(), "event with an option is valid")
	for t in Vocab.MAP_NODE_TYPES:
		s._node(s.working, "s2")["type"] = t
		s.commit()
	s._node(s.working, "s2")["type"] = "healer"
	s.commit()
	check(s.rename_graph_node("s1", "gate") and s.working["start"]["nodes"] == ["gate"], "renaming a start stop keeps it the start")
	s.graph_node = "s3"
	s.on_playtest()
	check(ui.PROFILE == "sandbox" and ui.run != null and ui.run.state["adventure"] == aid, "playtest runs in the sandbox profile")
	check(ui.run.available_nodes().has("s3") and ui.screen == "adventure", "playtest starts at the chosen stop")
	ui.run.enter("s3")
	check(ui.run.state["status"] == "combat", "the chosen stop can be played")
	ui.abandon_run()
	ui.use_profile("default")
	var copy = ui.db.adventures["base:adv_ashen_road"]
	s.select_kind("adventures")
	s.selected = "base:adv_ashen_road"
	s.on_duplicate()
	check(s.model.validate_entry("adventures", s.model.get_entry("adventures", s.selected)).is_empty() and copy != null, "base adventure copied and editable")
	s.show()
	check(s.canvas.buttons.size() == copy["nodes"].size(), "every stop drawn")
	completed = true
