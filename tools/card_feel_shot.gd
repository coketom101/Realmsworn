extends SceneTree
# Dev tool: pictures of the 3D card feel (card_widget.gd tilt, aim_layer.gd drag swing).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/card_feel_shot.gd -- <out dir>
# Writes tilt_left.png and tilt_right.png (a lifted hand card leaning towards the pointer, its picture and foil
# following it, a shadow under it) and drag.png (a dragged card swinging the way it is pulled).
var ui
var frames = 0
var out = "user://card_feel"
var w = null

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(1280, 800)
	root.add_child(ui)

func _shot(name):
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.screenshot_setup("fx_combat")
		ui.game.players[0]["hand"] = ["base:barrowback_titan", "base:gorebull", "base:wisp", "base:spark", "base:frost_colossus"]
		ui.game.players[0]["mana"] = 10
		ui.game.priority = 0
		ui._refresh()
	if frames == 30:
		w = ui.hand_widgets[1]
		w._hover(true)
		w._tilt_at = Vector2(0.05, 0.3)
	if frames == 62:
		_shot("tilt_left")
		print("hand widgets valid: ", is_instance_valid(w), " pos ", w.position if is_instance_valid(w) else Vector2.ZERO)
		w._tilt_at = Vector2(0.95, 0.3)
	if frames == 95:
		_shot("tilt_right")
		w._hover(false)
	if frames == 110:
		var d = ui.hand_widgets[0]
		var at = d.get_global_rect().get_center()
		ui.aim.press(0, d, at)
		for i in range(1, 9):
			ui.aim.motion(at + Vector2(i * 22, -i * 30))
	if frames == 116:
		_shot("drag")
	if frames == 118:
		quit()
	return false
