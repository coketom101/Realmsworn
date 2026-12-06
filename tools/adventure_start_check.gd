extends SceneTree
# Dev tool: starts an adventure the way a player does, with real taps (touch) or clicks (mouse) on the running game,
# and checks that each tap does what it should: adventure list -> adventure tile -> champion -> EMBARK -> the map.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/adventure_start_check.gd -- [w h] [touch] [shots=<dir>]
# Prints one "ok"/"FAIL" line per check and "adventure start check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1280, 800)
var touch = false
var shots = ""
var frame = 0
var wait_until = 0
var step = 0
var failures = 0
var chosen = ""

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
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
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://adventure_start_check"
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

# The newest visible control with this name (old screens are freed at the end of the frame).
func find(name) -> Variant:
	var found = null
	for n in _all(ui):
		if n is Control and n.name == name and n.is_visible_in_tree() and not n.is_queued_for_deletion():
			found = n
	return found

# Taps (or clicks) the middle of a control, as the player would, after checking it is on screen.
func tap(name) -> bool:
	var c = find(name)
	if c == null:
		check(false, "%s is on screen" % name)
		return false
	var rect = c.get_global_rect()
	var screen = ui.get_viewport().get_visible_rect()
	var p = rect.get_center()
	check(screen.has_point(p), "%s is inside the screen (%s in %s)" % [name, str(rect), str(screen.size)])
	if c is BaseButton:
		check(not c.disabled, "%s is enabled%s" % [name, ("" if not c.disabled else ": " + c.tooltip_text)])
	var cp = root.get_final_transform() * (ui.get_viewport().get_canvas_transform() * p)   # window pixels (the game may be stretched)
	if touch:
		for pressed in [true, false]:
			var e = InputEventScreenTouch.new()
			e.index = 0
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
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.show_adventures()
		1:
			shot("1_adventures")
			tap("Adventure_base_adv_ashen_road")
		2:
			check(ui.screen == "adventure_champions", "the tile opens the champion choice (%s)" % ui.screen)
			shot("2_champions")
			# the first unlocked champion fully on screen
			var screen = ui.get_viewport().get_visible_rect()
			var pick = ""
			for n in _all(ui):
				if n is Control and str(n.name).begins_with("Portrait_") and n.is_visible_in_tree() and not n.locked and screen.encloses(n.get_global_rect()):
					pick = str(n.name)
					break
			check(pick != "", "an unlocked champion is on screen")
			tap(pick)
		3:
			check(ui.screen == "adventure_setup", "the champion opens the setup page (%s)" % ui.screen)
			shot("3_setup")
			tap("Embark")
		4:
			shot("4_after_embark")
			check(ui.run != null, "EMBARK starts the run (screen %s, message '%s')" % [ui.screen, ui.message])
			check(ui.screen == "adventure", "and shows the adventure (%s)" % ui.screen)
		5:
			# champion first, the way Play goes: the champion list, a champion, its Adventure tab, an adventure, EMBARK
			ui.abandon_run()
			ui.show_menu()
		6:
			tap("HomeTilePlay")
		7:
			check(ui.screen == "journey_champions", "Play opens the champion-first list (%s)" % ui.screen)
			shot("5_champion_first")
			var screen = ui.get_viewport().get_visible_rect()
			var pick = ""
			for n in _all(ui):
				if n is Control and str(n.name).begins_with("JourneyPick_") and n.is_visible_in_tree() and not n.locked and screen.encloses(n.get_global_rect()):
					pick = str(n.name)
					break
			check(pick != "", "an unlocked champion is on screen")
			tap(pick)
		8:
			check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "adventure", "the champion opens on its Adventure tab (%s)" % ui.screen)
			shot("6_adventure_tab")
			var row = null
			for n in _all(ui):
				if n is Button and str(n.name).begins_with("ChooseAdv_") and n.is_visible_in_tree():
					row = n
					break
			check(row != null, "the Adventure tab lists adventures to choose")
			if row != null:
				ui.menus.setup.body_scroll.ensure_control_visible(row)
				wait_until = frame + 6
				chosen = str(row.name)
		9:
			if chosen != "":
				tap(chosen)
		10:
			var want = ""
			for aid in ui.db.adventures:
				if "ChooseAdv_" + aid.replace(":", "_") == chosen:
					want = aid
			check(chosen == "" or ui.menus.setup != null and ui.menus.setup.plan["adventure"] == want, "the tap chooses that adventure (%s)" % want)
			tap("Embark")
		11:
			shot("7_after_embark")
			check(ui.run != null and ui.screen == "adventure", "EMBARK starts the run champion first (screen %s, message '%s')" % [ui.screen, ui.message])
			# the end of a run: its buttons are on screen
			if ui.run != null:
				ui.run.state["status"] = "won"
				ui.run.state["combat"] = {}
				ui.show_run()
		12:
			shot("8_run_end")
			tap("EndRunAdventures")
		13:
			check(ui.run == null and ui.screen == "journey_champions", "Start a new adventure goes to the champion-first list (%s)" % ui.screen)
			print("adventure start check: %d failures" % failures)
			quit(1 if failures > 0 else 0)
	step += 1
	return false
