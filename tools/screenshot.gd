extends SceneTree
# Dev tool: godot --path . -s tools/screenshot.gd -- <scenario> <out.png>
# Needs a display (use xvfb-run on Linux). Scenarios: menu, combat, map, reward, shop, reveal_<kind> (with frames=N: a reward page turning over).
# A third argument WxH lays the game out at that size (1733x800 is a 19.5:9 phone, as the game stretches to 800 high).
# Add "fog" to draw map fog as the real game does. Add "pc" to lay the PC game out at exactly WxH (the real window path), or "phone" (with a real phone size such as 2400x1080) for the phone layout, set up as tools/pet_place_shot.gd does.
var ui
var frames = 0
var scenario_name = ""
var out = "user://shot.png"
var shot_at = 10   # the frame the picture is taken on; a "frames=N" argument waits longer (animations that settle)

func _initialize():
	var args = OS.get_cmdline_user_args()
	var scenario = args[0] if args.size() > 0 else "menu"
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1280, 800)
	if args.size() > 2 and "x" in args[2]:
		view = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	if args.has("phone"):
		var TouchInput = load("res://src/ui/touch_input.gd")
		TouchInput.force = true
		TouchInput.force_phone = true
		root.size = view
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	for a in args:
		if a.begins_with("frames="):
			shot_at = max(10, int(a.get_slice("=", 1)))
	load("res://src/ui/card_widget.gd").art_budget_usec = 0   # every picture on the first frame
	load("res://src/ui/card_frame.gd").threaded = false
	if args.has("phone") or args.has("pc"):
		root.size = view
		ui = load("res://src/ui/main.tscn").instantiate()
		ui.save_root = "user://shot_profiles"
	else:
		ui = load("res://src/ui/main.gd").new()
		ui.save_root = "user://shot_profiles"
		ui.size = Vector2(view)
	root.add_child(ui)
	scenario_name = scenario

func _process(_delta):
	frames += 1
	if frames == 2:
		var a = OS.get_cmdline_user_args()
		if a.has("phone") or a.has("pc"):
			ui.profile["settings"]["ui_layout"] = "phone" if a.has("phone") else "pc"
			ui.profile["settings"]["touch_layout"] = "on" if a.has("phone") else "off"
			ui.apply_settings()
		if a.has("fog"):   # map fog as the real game draws it (main.fog_live)
			ui.fog_live = true
		ui.screenshot_setup(scenario_name)
	if frames == shot_at:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
