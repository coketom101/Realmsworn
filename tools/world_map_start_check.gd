extends SceneTree
# Dev tool: from the home page into every open adventure on the painted world map, with real taps (touch) or clicks
# (2.6 playtest, Thomas: choosing an adventure should go into the adventure). Home -> PLAY -> world map -> each pin
# -> START, then back to the map for the next one. Every map (Regions, Worlds Beyond, Astralab) is tried.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/world_map_start_check.gd -- [w h] [touch] [phone] [shots=<dir>] [max=N]
# Prints one "ok"/"FAIL" line per check and "world map start check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1920, 1080)
var touch = false
var shots = ""
var frame = 0
var wait_until = 0
var failures = 0
var step = 0
var pins = []      # [map id, pin name]
var at = 0
var most = 99

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
		elif a == "phone":
			TouchInput.force_phone = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots)
		elif a.begins_with("max="):
			most = int(a.substr(4))
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	TouchInput.force = touch
	DisplayServer.window_set_size(view)
	root.size = view
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://world_map_start_check"
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _all(n, out = []):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func find(name) -> Variant:
	var found = null
	for n in _all(ui):
		if n is Control and n.name == name and n.is_visible_in_tree() and not n.is_queued_for_deletion():
			found = n
	return found

func tap(name) -> bool:
	var c = find(name)
	if c == null:
		check(false, "%s is on screen" % name)
		return false
	var p = c.get_global_rect().get_center()
	var screen = ui.get_viewport().get_visible_rect()
	var pan = find("WorldMapPan")
	if pan != null and str(name).begins_with("Pin_") and pan.content != null and not pan.get_global_rect().has_point(p):
		# upright: the map is wider than the screen; bring the pin into view first, as a player's drag would
		pan.focus_on(pan.content.get_global_transform().affine_inverse() * p)
		p = c.get_global_rect().get_center()
	check(screen.has_point(p), "%s is inside the screen" % name)
	var cp = root.get_final_transform() * (ui.get_viewport().get_canvas_transform() * p)
	if touch:
		for pressed in [true, false]:
			var e = InputEventScreenTouch.new()
			e.position = cp
			e.pressed = pressed
			Input.parse_input_event(e)
	else:
		var mv = InputEventMouseMotion.new()
		mv.position = cp
		Input.parse_input_event(mv)
		for pressed in [true, false]:
			var e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = cp
			e.pressed = pressed
			Input.parse_input_event(e)
	return true

func shot(name):
	if shots != "":
		root.get_texture().get_image().save_png(shots.path_join(name + ".png"))

func _process(_delta):
	frame += 1
	if frame < wait_until:
		return false
	wait_until = frame + 12
	match step:
		0:
			if TouchInput.force_phone:
				ui.profile["settings"]["ui_layout"] = "phone"
				ui.profile["settings"]["touch_layout"] = "on"
				ui.apply_settings()
			# a champion that has played a little, with every adventure open, as after many runs
			ui.saves.delete_run(ui.PROFILE)
			ui.profile["adventures"]["won"] = 40
			ui.progression.add_xp("base:champ_veyra", 2500)
			ui.profile["last_champion"] = "base:champ_veyra"
			ui.show_menu()
		1:
			shot("0_home")
			tap("HomeTilePlay" if find("HomeTilePlay") != null else "Menu_play")
		2:
			check(ui.screen == "world_map", "PLAY opens the world map (%s)" % ui.screen)
			shot("1_world_map")
			var wm = ui.menus.world_map()
			for mid in wm.maps_shown():
				wm.set_map(mid)
				for n in _all(ui):
					if n is Control and str(n.name).begins_with("Pin_") and n.is_visible_in_tree() and not n.is_queued_for_deletion():
						pins.append([mid, str(n.name)])
			wm.set_map(wm.maps_shown()[0])
			check(not pins.is_empty(), "the maps have pins (%d)" % pins.size())
		3:
			if at >= pins.size() or at >= most:
				print("world map start check: %d failures" % failures)
				quit(1 if failures > 0 else 0)
				return false
			var wm = ui.menus.world_map()
			if ui.screen != "world_map":
				ui.menus.show_champion_first()
				return false
			if wm.map_id != pins[at][0]:
				tap("MapTab_" + pins[at][0])
				return false
			tap(pins[at][1])
		4:
			var label = "%s %s" % pins[at]
			check(ui.screen == "world_map" and find("WorldMapPanel") != null, "%s: the pin opens its side panel (%s)" % [label, ui.screen])
			var go = find("StartAdventure")
			if go == null or go.disabled:
				print("skip %s: START is not open (%s)" % [label, go.tooltip_text if go != null else "none"])
				at += 1
				step = 3
				return false
			shot("2_panel_%d" % at)
			tap("StartAdventure")
		5:
			var label = "%s %s" % pins[at]
			shot("3_after_start_%d" % at)
			check(ui.run != null and ui.screen == "adventure", "%s: START goes into the adventure (screen %s, message '%s')" % [label, ui.screen, ui.message])
			if ui.run != null:
				ui.abandon_run() if ui.has_method("abandon_run") else null
			ui.run = null
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.show_champion_first()
			at += 1
			step = 3
			return false
	step += 1
	return false
