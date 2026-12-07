extends SceneTree
# Dev tool: the battle page must fit the window with every prompt and button set of the right column (0.40: on
# the phone layout, choosing attackers put Select all, Pass instead and Clear on three rows and the page grew
# 21 px taller than the screen; 46 px while picking a Challenger target).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/battle_fit_check.gd -- <width> <height> [touch] [phone] [edge=<space>] [shots=<dir>]
# Ends with "battle fit check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var state = 0
var failures = 0
const STATES = ["your turn", "attackers chosen", "picking a Challenger target", "a long message"]

func _initialize():
	var args = OS.get_cmdline_user_args()
	var view = Vector2i(int(args[0]), int(args[1]))
	var touch = args.has("touch")
	TouchInput.force = touch
	if args.has("phone"):   # the phone layout (Settings > Display "Layout": Phone); battles keep the 800 canvas
		TouchInput.force_phone = true
	DisplayServer.window_set_size(view)
	root.size = view
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://probe_profiles"
	root.add_child(ui)

func _put(i):
	ui.message = ""
	ui.attack_group = {}
	ui.selected_unit = -1
	if i >= 1:
		ui._on_select_all()
	if i == 2:
		ui.message = ui.CHALLENGE_HINT
	if i == 3:
		ui.message = "That card needs a target, and there is nothing it can aim at on the board right now. Play it later."
	ui.ai_enabled = true   # as in an adventure: the AUTO PASS switch is part of the column
	ui._refresh()

func _measure(i):
	var page = ui.screen_root
	var window = ui.get_global_rect()
	var ok = page.size.y <= window.size.y + 1
	if not ok:
		failures += 1
	var buttons = []
	for b in page.find_children("*", "Button", true, false):
		if b.text in ["Select all", "Pass instead", "Clear"] and b.is_visible_in_tree():
			buttons.append(b.text)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			DirAccess.make_dir_recursive_absolute(arg.substr(6))
			root.get_texture().get_image().save_png(arg.substr(6).path_join("battle_fit_%d.png" % i))
	print("%s  %s: the page is %d tall in a window of %d (asks for %d); attackers %d, buttons %s" % ["ok  " if ok else "FAIL", STATES[i], page.size.y, window.size.y, page.get_combined_minimum_size().y, ui.attack_group.size(), buttons])

func _process(_d):
	frames += 1
	if frames == 3:
		ui.profile["settings"]["enemy_pace"] = "instant"
		ui.profile["settings"]["effects"] = "off"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("edge="):   # Settings > Display "Screen edge space" (none, small, medium, large)
				ui.profile["settings"]["edge_margin"] = arg.substr(5)
				ui.apply_settings()
		ui.screenshot_setup("astra_battle")
		if ui.attack_group.is_empty() and not ui.game.can_attack(ui.ME):
			print("FAIL  the set-up battle cannot attack: nothing to check")
			failures += 1
		_put(0)
	elif frames > 3 and (frames - 3) % 4 == 0:
		_measure(state)
		state += 1
		if state >= STATES.size():
			print("battle fit check: %d failures" % failures)
			quit(1 if failures > 0 else 0)
			return false
		_put(state)
	return false
