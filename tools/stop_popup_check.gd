extends SceneTree
# Dev tool: tap stops on the adventure map with real taps (touch) or clicks and check that what opens has its
# button on the screen (2.6 playtest, Thomas: the stop's card opened below the stop, so he had to drag the map up
# to reach TRAVEL / Fight). Every open stop is tried with the map moved so the stop sits near the top, the middle
# and the bottom of the map, and with the map zoomed in and out.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/stop_popup_check.gd -- [w h] [touch] [phone] [shots=<dir>]
# Prints one "ok"/"FAIL" line per check and "stop popup check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1920, 1080)
var touch = false
var shots = ""
var frame = 0
var wait_until = 0
var failures = 0
var plan = []      # [[stop id, where ("top"/"middle"/"bottom"), zoom factor]]
var at = 0
var phase = 0
var started = false
var walked = 0     # how many stops of ROUTE the run has passed
const ROUTE = ["boon0", "a1", "ally0", "ally1"]   # The Ashen Road's first stops: each place opens other kinds of stops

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
	ui.save_root = "user://stop_popup_check"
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

func _press(p: Vector2):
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

func _process(_delta):
	frame += 1
	if frame < wait_until:
		return false
	wait_until = frame + 10
	if not started:
		started = true
		if TouchInput.force_phone:
			ui.profile["settings"]["ui_layout"] = "phone"
			ui.profile["settings"]["touch_layout"] = "on"
			ui.apply_settings()
		ui.profile["settings"]["stop_preview"] = true
		_walk_to(0)
		return false
	if plan.is_empty() and at == 0:
		for id in ui.run.available_nodes():
			for where in ["top", "middle", "bottom"]:
				for z in [1.0, 1.6]:
					plan.append([id, where, z])
		check(not plan.is_empty(), "the map has open stops (%d)" % ui.run.available_nodes().size())
	if at >= plan.size():
		walked += 1
		if walked < ROUTE.size():
			_walk_to(walked)
			plan = []
			at = 0
			return false
		print("stop popup check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
		return false
	var p = plan[at]
	var pan = find("MapPan")
	var b = find("Stop_" + str(p[0]).validate_node_name())
	if pan == null or b == null:
		check(false, "the map and stop %s are on screen" % p[0])
		at += 1
		return false
	match phase:
		0:
			ui.adventure_ui.close_stop_preview()
			pan.zoom = 1.0
			pan.zoom_at(pan.size / 2.0, p[2])
			# move the map so the stop sits at the top, middle or bottom of the map's own view
			var pr = pan.get_global_rect()
			var want_y = {"top": pr.position.y + 50.0, "middle": pr.get_center().y, "bottom": pr.end.y - 50.0}[p[1]]
			var now = b.get_global_rect().get_center()
			pan.pan_by(Vector2(pr.get_center().x - now.x, want_y - now.y))
			phase = 1
		1:
			var r = b.get_global_rect()
			var screen = ui.get_viewport().get_visible_rect()
			var covered = false
			for name in ["RunChampionChip", "MapZoom", "BackToMe"]:
				var n = find(name)
				if n != null and n.get_global_rect().grow(4).has_point(r.get_center()):
					covered = true   # under the champion chip or a map button: a player would move the map first
			if covered or not screen.has_point(r.get_center()) or not pan.get_global_rect().has_point(r.get_center()):
				print("skip %s %s x%.1f: the map can't bring the stop there clear of the map's buttons" % p)
				phase = 0
				at += 1
				return false
			_press(r.get_center())
			phase = 2
		2:
			var label = "%s at the %s, zoom x%.1f" % p
			var go = find("StopTravel")
			if go == null:
				go = find("StopGo")
			var close = find("StopClose")
			if go == null and close == null:
				check(ui.screen != "adventure" or str(ui.run.state.get("status", "")) != "map", "%s: the tap opens the stop or its card" % label)
			else:
				var screen = ui.get_viewport().get_visible_rect()
				var btn = go if go != null else close
				check(screen.encloses(btn.get_global_rect()), "%s: %s is wholly on the screen (%s in %s)" % [label, btn.name, btn.get_global_rect(), screen.size])
				var card = find("StopPopupPanel")
				if card != null:
					check(screen.encloses(card.get_global_rect()), "%s: the TRAVEL card is wholly on the screen (%s)" % [label, card.get_global_rect()])
					check(not card.get_global_rect().grow(-4).has_point(b.get_global_rect().get_center()), "%s: the card leaves the stop itself in view" % label)
				if shots != "":
					root.get_texture().get_image().save_png(shots.path_join("%s_%s_%.1f.png" % [str(p[0]).validate_node_name(), p[1], p[2]]))
			if ui.screen != "adventure" or str(ui.run.state.get("status", "")) != "map":
				ui.run.state["status"] = "map"   # it went in: back to the map for the next try
				ui.show_run()
			ui.adventure_ui.close_stop_preview()
			phase = 0
			at += 1
	return false

# A fresh run of The Ashen Road that has passed the first `n` stops of ROUTE (battles won, first rewards taken).
func _walk_to(n):
	ui.adventure_ui.close_stop_preview()
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
	for stop in ROUTE.slice(0, n):
		if not ui.run.available_nodes().has(stop):
			break
		ui.run.enter(stop)
		if ui.run.state["status"] == "combat":
			ui.run.finish_combat(0, 15)
		var guard = 0
		while ui.run.state["status"] == "reward" and guard < 6:
			ui.run.choose_reward(0)
			guard += 1
	ui.run.state["status"] = "map"
	ui.show_run()
	print("-- open stops: %s" % str(ui.run.available_nodes()))
