extends SceneTree
# Dev tool: a short video of the battle board, from the opening hand to the XP results page:
#   xvfb-run -a -s "-screen 0 2400x1080x24" godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/board_video.gd -- <frames dir> <W>x<H> [phone] [end=<scenario>]
# Saves every frame as a JPEG 1280 wide (ffmpeg -framerate 30 -i <dir>/f%04d.jpg out.mp4). The window is laid out as
# the real game does (main.tscn, Settings > Display "Layout" pc or phone), as tools/pet_place_shot.gd does.
# 1. the opening hand: two cards marked to swap, then the dial;
# 2. a fight in the lanes, a spell and a unit landing (main.fx_demo_step 1-3 on "fx_combat");
# 3. a finishing blow and the victory screen ("fx_juice", steps 10-11);
# 4. the run's results page (end=xp_results by default; adventure_end for builds without it).
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var view = Vector2i(1920, 1080)
var dir = "user://board_video"
var phone = false
var end_scenario = "xp_results"

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
		if a.begins_with("end="):
			end_scenario = a.get_slice("=", 1)
	phone = args.has("phone")
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_size(view)
	root.size = view
	if phone:
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://board_video_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames > 3:
		var img = root.get_texture().get_image()
		img.resize(1280, int(1280.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f%04d.jpg" % [dir, frames - 4], 0.88)
	match frames:
		2:
			ui.profile["settings"]["ui_layout"] = "phone" if phone else "pc"
			ui.profile["settings"]["touch_layout"] = "on" if phone else "off"
			ui.profile["settings"]["auto_pass"] = false
			ui.profile["settings"]["effects"] = "full"
			ui.apply_settings()
			ui.start_game("base:enc_hours", 21)
			_normal_battle()
		45:
			ui.use_hand_card(0)
		80:
			ui.use_hand_card(2)
		130:
			ui._on_confirm_mulligan()
		175:
			ui.screenshot_setup("fx_combat")
			_normal_battle()
		215:
			ui.fx_demo_step(1)
		320:
			ui.fx_demo_step(2)
		400:
			ui.fx_demo_step(3)
		490:
			ui.screenshot_setup("fx_juice")
			_normal_battle()
		525:
			ui.fx_demo_step(10)
		560:
			ui.fx_demo_step(11)
		760:
			ui.screenshot_setup(end_scenario)
		960:
			quit()
	return false

# A normal battle's board (no sandbox tools; the phone board on phones), as tools/anim_frames.gd sets it up.
func _normal_battle():
	if ui.game == null:
		return
	ui.game.sandbox = false
	ui.show_tools = false
	ui.fit_canvas()
	ui._refresh()
