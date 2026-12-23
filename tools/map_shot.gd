extends SceneTree
# Dev tool: a picture of an adventure's whole map, zoomed out (for checking long maps, tools/adventure_length.py).
# xvfb-run -a godot --path . -s tools/map_shot.gd -- <adventure id> <out.png> [zoom=0.5] [WxH]
# The living map's lands (src/ui/map_land.gd): several ids with commas between them make one picture each (<out>_<n>.png);
# at=0.4 stands you that far along the road, slug=<land> shows another land's paintings.
var ui
var frames = 0
var out = "user://map_shot.png"
var adv = "base:adv_nightmare_crown"
var zoom = 0.5
var at = 0.0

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
		elif a.begins_with("at="):
			at = float(a.get_slice("=", 1))
		elif a.begins_with("slug="):
			load("res://src/ui/map_land.gd").only = a.get_slice("=", 1)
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
	var ids = adv.split(",")
	var n = (frames - 2) / 40
	if frames < 2:
		return false
	if (frames - 2) % 40 == 0:
		if n >= ids.size():
			quit()
			return false
		ui.saves.delete_run(ui.PROFILE)
		ui.profile["sandbox"] = true
		ui.map_zoom = zoom
		ui.start_adventure(ids[n], "base:champ_veyra", 42)
		var stops = ui.run.adventure()["nodes"]
		if at > 0.0:
			var far = 0
			for s in stops:
				far = maxi(far, int(s.get("x", 0)))
			for s in stops:
				if int(s.get("x", 0)) == roundi(far * at):
					ui.run.state["position"] = s["id"]
		if at > 0.0:
			ui.run.state["status"] = "map"
			ui.show_run()
	if (frames - 2) % 40 == 38:
		root.get_texture().get_image().save_png(out if ids.size() == 1 else "%s_%d.png" % [out.trim_suffix(".png"), n])
	return false
