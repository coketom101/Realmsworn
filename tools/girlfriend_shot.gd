extends SceneTree
# Dev tool: Girlfriend mode screens (src/progression/girlfriend_mode.gd, src/ui/cheerleader.gd).
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/girlfriend_shot.gd -- <battle|hint|reward|settings_gameplay> <out.png> [WxH] [phone]
var ui
var frames = 0
var scenario = "battle"
var out = "user://girlfriend.png"

func _initialize():
	var args = OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "battle"
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1280, 800)
	if args.size() > 2 and "x" in args[2]:
		view = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.profile["settings"]["girlfriend_mode"] = not OS.get_cmdline_user_args().has("off")
		if OS.get_cmdline_user_args().has("phone"):
			ui.profile["settings"]["ui_layout"] = "phone"
			ui.profile["settings"]["touch_layout"] = "on"
		ui.apply_settings()
		ui.screenshot_setup("battle" if scenario == "hint" else scenario)
	if frames == 20 and scenario == "hint" and ui.cheerleader != null:
		ui.cheerleader.give_hint()
	if frames == 40:
		root.get_texture().get_image().save_png(out)
		ui.profile["settings"]["girlfriend_mode"] = false
		ui.profile["settings"].erase("ui_layout")
		ui.profile["settings"].erase("touch_layout")
		ui.save_profile()
		quit()
	return false
