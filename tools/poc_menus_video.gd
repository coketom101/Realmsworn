extends SceneTree
# Dev tool: a walk through the PoC-style menus (2026-12-08) as video frames:
#   xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/poc_menus_video.gd -- frames=<dir> [phone]
#   ffmpeg -framerate 30 -i <dir>/f%04d.jpg -pix_fmt yuv420p out.mp4
# Home (Collection pills), champion page (Relics with the signature slot and treasure, prestige constellation), the
# painted Adventures map and a place's side panel, START, the in-run map with its HUD, a battle stop's enemy panel,
# the TRAVEL card, a reward chosen then SELECTed. PC at 1920x1080; "phone" is the phone layout on a 2400x1080 phone.
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var frames_dir = "user://poc_video"
var phone = false
var steps = []
var at = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
		elif a == "phone":
			phone = true
	DirAccess.make_dir_recursive_absolute(frames_dir)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var view = Vector2i(1920, 1080)
	if phone:
		TouchInput.force = true
		TouchInput.force_phone = true
		TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		var layout = TouchInput.layout_size(Vector2i(2400, 1080))
		DisplayServer.window_set_size(layout)
		root.size = layout
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = layout
	else:
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	# the phone uses the real scene (as tools/phone_audit.gd does), the PC the bare script (as tools/screenshot.gd does)
	ui = load("res://src/ui/main.tscn").instantiate() if phone else load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	if not phone:
		ui.size = Vector2(view)
	root.add_child(ui)
	# [frames to wait before, what to do]
	steps = [
		[2, func(): ui.screenshot_setup("home_fresh")],
		[75, func(): _press("Menu_collection")],
		[50, func(): _press("Menu_home")],
		[30, func(): _press("HomeTileChampions")],
		[45, func(): ui.screenshot_setup("champion_relics")],
		[80, func(): ui.screenshot_setup("champion_prestige")],
		[75, func(): ui.menus.go_home()],
		[30, func(): _press("HomeTilePlay")],
		[55, func(): ui.menus.world_map().open_place("crimson_reach")],
		[75, func(): ui.menus.world_map().set_map("beyond_realms")],
		[50, func(): ui.menus.world_map().set_map("base_world")],
		[25, func(): ui.menus.world_map().open_place("iron_dominion")],
		[60, func(): _press("StartAdventure")],
		[60, func(): _first_stop()],
		[60, func(): _press("StopTravel")],
		[55, func(): ui.adventure_ui._press_reward(0)],
		[40, func(): _press("RewardSelect")],
		[50, func(): _battle_stop()],
		[90, func(): _press("StopGo")],
		[120, func(): ui.screenshot_setup("reward")],
		[60, func(): ui.adventure_ui._press_reward(1)],
		[45, func(): _press("RewardSelect")],
		[60, func(): ui.screenshot_setup("power_reward")],
		[60, func(): ui.adventure_ui._press_reward(0)],
		[55, func(): quit()]]

func _press(n):
	var all = ui.find_children(n, "", true, false).filter(func(x): return x.is_visible_in_tree())
	if all.is_empty():
		print("not found: ", n)
		return
	all[-1].pressed.emit()

func _first_stop():
	var open = ui.run.available_nodes() if ui.run != null else []
	if not open.is_empty():
		ui.adventure_ui._on_stop(open[0])

func _battle_stop():
	if ui.run == null:
		print("no run")
		return
	for id in ui.run.available_nodes():
		if ui.run.node(id)["type"] in ["encounter", "elite", "battle"]:
			ui.adventure_ui._on_stop(id)
			return
	var open = ui.run.available_nodes()
	if not open.is_empty():
		ui.adventure_ui._on_stop(open[0])

func _process(_delta):
	frames += 1
	if at < steps.size():
		steps[at][0] -= 1
		if steps[at][0] <= 0:
			var f = steps[at][1]
			at += 1
			f.call()
	if frames > 3:
		var img = root.get_texture().get_image()
		if img.get_width() > 1600:
			img.resize(img.get_width() * 2 / 3, img.get_height() * 2 / 3, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f%04d.jpg" % [frames_dir, frames - 4], 0.9)
	return false
