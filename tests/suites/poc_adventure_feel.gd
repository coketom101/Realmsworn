extends "res://tests/suite.gd"
# PoC look and feel, part 4 (2026-12-06): the run panel as a drawer behind DECK & POWERS on the map, rewards, events
# and healers; your champion's token on the map; a battle stop's preview with its go button.
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

# The newest node of that name (outside the scene tree freed screens linger, hidden).
func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func _map_ui():
	var ui = make_ui(71)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.show_run()
	return ui

func test_pure_rules():
	check(AdventureFeel.previews({"type": "encounter"}) and AdventureFeel.previews({"type": "boss"}), "battles preview")
	check(not AdventureFeel.previews({"type": "shop"}) and not AdventureFeel.previews({}), "other stops are entered at once")
	var nodes = [{"id": "a"}, {"id": "b"}]
	check(AdventureFeel.token_stop({"position": "b"}, nodes) == "b", "the token stands where you are")
	check(AdventureFeel.token_stop({}, nodes) == "a", "a fresh run starts at the first stop")
	check(AdventureFeel.token_stop({}, []) == "", "no stops, no token")
	check(AdventureFeel.go_text({"type": "boss"}) == "FACE THE BOSS" and AdventureFeel.go_text({"type": "encounter"}) == "FIGHT", "go words")
	completed = true

func test_map_keeps_the_run_panel_in_a_drawer():
	var ui = _map_ui()
	var a = ui.adventure_ui
	check(ui.run.state["status"] == "map", "on the map")
	check(a.drawer_mode and a.run_panel_room() == 0.0, "the map has the whole width")
	var panel = _newest(ui, "RunPanel")
	var tog = _newest(ui, "RunPanelToggle")
	check(panel != null and not panel.visible, "the run panel starts put away")
	check(panel != null and not (panel.get_parent() is HBoxContainer) and panel.get_parent().z_index > 0, "it lives in the drawer, not beside the page")
	check(tog != null and tog.text == "DECK & POWERS", "the title bar has a DECK & POWERS button")
	a.toggle_drawer()
	check(panel.visible and tog.text == "HIDE DECK", "the button opens it")
	check(_newest(ui, "DeckRows") != null, "with the deck in it")
	a.toggle_drawer()
	check(not panel.visible, "and closes it")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_guided_runs_and_the_shop_keep_the_panel_beside():
	var ui = _map_ui()
	var a = ui.adventure_ui
	ui.run.state["guided"] = {}
	a.show_map()
	check(not a.drawer_mode and a.run_panel_room() > 0.0, "a guided run keeps its coach panel beside the map")
	ui.run.state.erase("guided")
	ui.screenshot_setup("shop")
	check(ui.adventure_ui.drawer_mode, "the shop keeps its deck in the drawer too (part 6)")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_champion_token_on_the_map():
	var ui = _map_ui()
	var token = _newest(ui, "ChampionToken")
	check(token != null, "your champion stands on the map")
	check(token != null and token.art_file != "", "with its portrait")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_battle_stop_preview():
	var ui = _map_ui()
	var a = ui.adventure_ui
	var open = ui.run.available_nodes()
	var battle = ""
	for id in open:
		if AdventureFeel.previews(ui.run.node(id)):
			battle = id
	var locked = ""
	for n in ui.run.adventure()["nodes"]:
		if AdventureFeel.previews(n) and not open.has(n["id"]) and not ui.run.is_hidden(n):
			locked = n["id"]
	# a stop ahead: you can look, not go
	check(locked != "", "the road has a battle further on")
	a._on_stop(locked)
	var pv = a.stop_preview
	check(pv != null and pv.name == "StopPreview", "pressing a battle stop shows its preview")
	check(ui.run.state["status"] == "map", "without going there")
	check(pv.find_child("StopGo", true, false) == null, "a stop that is not open has no go button")
	check(str(pv.find_child("StopDetails", true, false).text).contains("Enemy:"), "it says who waits there")
	var close = pv.find_child("StopClose", true, false)
	check(close != null and TouchInput.back_button(ui.screen_root) == close, "the back gesture closes it")
	close.pressed.emit()
	check(a.stop_preview == null, "Close closes it")
	# the map's NodeButtons open the preview too
	var stop_buttons = _newest(ui, "MapPan").content.get_children().filter(func(c): return c is NodeButton)
	check(not stop_buttons.is_empty(), "the map has stop buttons")
	if battle == "":
		# a fresh road starts with a non-battle stop: go there first
		a._on_node(open[0])
		if ui.run.state["status"] == "reward":
			a._on_reward(0)
		ui.show_run()
		for id in ui.run.available_nodes():
			if AdventureFeel.previews(ui.run.node(id)):
				battle = id
	if battle != "" and ui.run.state["status"] == "map":
		# Settings > Gameplay "Battle details before going in" (on by default again since 2.6: PoC's enemy panel)
		ui.profile["settings"]["stop_preview"] = true
		a._on_stop(battle)
		var go = a.stop_preview.find_child("StopGo", true, false) if a.stop_preview != null else null
		check(go != null, "with battle details on, an open battle shows its preview with a go button")
		if go != null:
			go.pressed.emit()
		check(ui.run.state["status"] == "combat" and a.stop_preview == null, "and it starts the battle (%s)" % ui.run.state["status"])
		ui.profile["settings"].erase("stop_preview")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
