extends SceneTree
# Dev tool: frames of a card you can't afford saying no (src/ui/refuse_fx.gd), for checking the look.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/refuse_shot.gd -- <out dir> [WxH] [phone]
var ui
var frames = 0
var out = "user://refuse_shot"
var phone = false

func _initialize():
	var args = OS.get_cmdline_user_args()
	var view = Vector2i(1920, 1080)
	if args.size() > 0:
		out = args[0]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	phone = args.has("phone")
	DirAccess.make_dir_recursive_absolute(out)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_size = view
	if phone:
		var TouchInput = load("res://src/ui/touch_input.gd")
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _process(_d):
	frames += 1
	if frames == 3:
		ui.profile["settings"]["ui_layout"] = "phone" if phone else "pc"
		ui.profile["settings"]["touch_layout"] = "on" if phone else "off"
		ui.profile["settings"]["auto_pass"] = false
		ui.apply_settings()
		ui.start_game("base:enc_hours", 21)
		ui._on_confirm_mulligan()
		var g = ui.game
		g.players[0]["hand"] = ["base:spark", "base:troll", "base:clockwork_colossus", "base:recruit"]
		g.players[0]["mana"] = 2
		g.players[0]["gems"] = 2
		g.phase = "main"
		g.priority = 0
		ui._refresh()
	if frames == 150:
		ui.use_hand_card(2)
	if frames in [153, 156, 162, 175, 200]:
		root.get_texture().get_image().save_png("%s/refuse_%03d.png" % [out, frames])
	if frames == 205:
		quit()
	return false
