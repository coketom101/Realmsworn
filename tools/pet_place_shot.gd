extends SceneTree
# Dev tool: where your pet stands on the screens it shows on (battle, map), to check it covers nothing.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_place_shot.gd -- <combat|map|...> <out.png> [WxH] [phone]
#   [pet=<kind>] [gf]   (gf: Girlfriend mode on, so Posy shows too)
# Prints PET <rect> and every visible control it overlaps (OVERLAP <name> <rect>) on the shot frame.
var ui
var frames = 0
var scenario = "combat"
var out = "user://pet_place.png"
var kind = "pebble"

func _initialize():
	var args = OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "combat"
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1280, 800)
	for a in args:
		if a.begins_with("pet="):
			kind = a.substr(4)
	if args.size() > 2 and "x" in args[2]:
		view = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	var TouchInput = load("res://src/ui/touch_input.gd")
	DisplayServer.window_set_size(view)
	root.size = view
	if args.has("phone"):
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://pet_place_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	var args = OS.get_cmdline_user_args()
	if frames == 2:
		ui.profile["settings"]["girlfriend_mode"] = args.has("gf")
		ui.profile["settings"]["ui_layout"] = "phone" if args.has("phone") else "pc"
		ui.profile["settings"]["touch_layout"] = "on" if args.has("phone") else "off"
		ui.apply_settings()
		var cos = ui.cosmetics()
		if cos != null:
			cos.equip("pet_" + kind)
		ui.screenshot_setup(scenario)
	if frames == 30:
		_report()
		root.get_texture().get_image().save_png(out)
		quit()
	return false

func _report():
	for n in ["BattlePet", "MapPet", "Cheerleader"]:
		var found = ui.find_child(n, true, false)
		if found != null and found.is_visible_in_tree():
			var pr = found.get_global_rect()
			print("PET %s %s" % [found.name, pr])
			var hits = []
			_walk(ui.screen_root, pr.grow(-4), found, hits)
			for h in hits:
				print("OVERLAP %s %s" % h)

func _walk(n, pr, pet, hits):
	if n == null or n == pet:
		return
	if n is Control and n.is_visible_in_tree() and n.get_child_count() == 0 and n.size.x > 4 and n.size.y > 4:
		var r = n.get_global_rect()
		if r.intersects(pr) and r.size.x < 900:
			hits.append([n.name, r])
	for c in n.get_children():
		_walk(c, pr, pet, hits)
