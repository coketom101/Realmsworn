extends SceneTree
# Dev tool: a row of real hand-size cards, to compare card wording by eye (tools/card_wording.py).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/card_wording_shot.gd -- <out.png> <card id> [<card id>...]
var ui
var frame = 0
var out = "user://wording.png"
var ids = []

func _initialize():
	var args = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	ids = args.slice(1)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var view = Vector2i(300 + 260 * max(1, ids.size()), 520)
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _process(_delta):
	frame += 1
	if frame == 3:
		var shade = ColorRect.new()
		shade.color = Color(0.05, 0.06, 0.09)
		shade.size = Vector2(root.content_scale_size)
		root.add_child(shade)
		var row = HBoxContainer.new()
		row.position = Vector2(20, 20)
		row.add_theme_constant_override("separation", 20)
		root.add_child(row)
		for id in ids:
			var w = load("res://src/ui/card_widget.gd").new()
			w.custom_minimum_size = Vector2(240, 340)
			row.add_child(w)
			w.setup(ui._card_info(id))
	if frame == 6:
		load("res://src/ui/card_widget.gd").finish_art()
	if frame == 10:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
