extends SceneTree
# Dev tool: a picture of an adventure's whole map, zoomed out (for checking long maps, tools/adventure_length.py).
# xvfb-run -a godot --path . -s tools/map_shot.gd -- <adventure id> <out.png> [zoom=0.5] [WxH]
var ui
var frames = 0
var out = "user://map_shot.png"
var adv = "base:adv_nightmare_crown"
var zoom = 0.5

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		adv = args[0]
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1280, 800)
	for a in args:
		if a.begins_with("zoom="):
			zoom = float(a.get_slice("=", 1))
		elif "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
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
		ui.saves.delete_run(ui.PROFILE)
		ui.profile["sandbox"] = true
		ui.map_zoom = zoom
		ui.start_adventure(adv, "base:champ_veyra", 42)
	if frames == 30:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
