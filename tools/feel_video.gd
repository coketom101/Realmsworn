extends SceneTree
# Dev tool: a short video of the 0.40 phone playtest fixes, with Godot's movie writer:
#   xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/feel_video.gd -- [width height] [touch] [frames=<dir>]
# frames=<dir> saves every frame as a JPEG at half size (ffmpeg -framerate 30 -i <dir>/f%04d.jpg out.mp4); the movie
# writer (--write-movie) records only the project's 1280x800 window, so it cuts a phone-shaped layout.
# 1. the hand at rest (names on the cards), a card lifted, a tap opening the full card, PLAY;
# 2. a finishing blow with a double kill and a flawless win, ending on the result screen;
# 3. the adventure map: tapping an open stop goes straight there.
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var view = Vector2i(1280, 800)
var mid = 0
var frames_dir = ""

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 1 and args[0].is_valid_int():
		view = Vector2i(int(args[0]), int(args[1]))
	var touch = "touch" in args
	for a in args:
		if a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(frames_dir)
	TouchInput.force = touch
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _hand():
	ui.profile["settings"]["auto_pass"] = false
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.profile["settings"]["effects"] = "full"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	var hand = []
	for id in ["base:spark", "base:knight_errant", "base:bolt", "base:clockwork_colossus", "base:iron_edge", "base:troll", "base:study"]:
		if ui.db.cards.has(id):
			hand.append(id)
	gm.players[0]["hand"] = hand
	gm.players[0]["mana"] = 10
	gm.players[0]["gems"] = 10
	gm.phase = "main"
	gm.priority = 0
	ui._refresh()

func _process(_delta):
	frames += 1
	if frames_dir != "" and frames > 3:
		var img = root.get_texture().get_image()
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f%04d.jpg" % [frames_dir, frames - 4], 0.88)
	match frames:
		2:
			_hand()
		50:
			mid = int(ui.hand_widgets.size() / 2)
			var w = ui.hand_widgets[mid]
			root.warp_mouse(w.get_global_rect().get_center() + Vector2(0, 20))
			w.mouse_entered.emit()
		120:
			ui._on_hand(mid)
		200:
			var go = ui.card_zoom.find_child("ZoomAction", true, false) if ui.card_zoom != null else null
			if go != null:
				go.pressed.emit()
		250:
			root.warp_mouse(Vector2(5, 5))
			ui.screenshot_setup("fx_juice")
		275:
			ui.fx_demo_step(10)
		300:
			ui.fx_demo_step(11)
		470:
			ui.screenshot_setup("map")
		510, 600:
			# a fresh road opens on a power stop: take it, then tap a battle stop (it starts without a box)
			var open = ui.run.available_nodes()
			var pick = open[0] if not open.is_empty() else ""
			for id in open:
				if ui.run.node(id)["type"] in ["encounter", "elite"]:
					pick = id
			if pick != "":
				ui.adventure_ui._on_stop(pick)
		560:
			if ui.run.state["status"] == "reward":
				ui.adventure_ui._on_reward(0)
				ui.show_run()
		720:
			quit()
	return false
