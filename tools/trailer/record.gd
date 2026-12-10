extends SceneTree
# Dev tool: records one trailer shot of the real game as numbered JPEG frames at 1920x1080 (or WxH).
#   (add "phone" for the phone layout, e.g. 2400x1080 phone)
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/trailer/record.gd -- <shot> <frames dir> [WxH]
# A shot is a screenshot scenario (main.screenshot_setup) plus main.fx_demo_step triggers at given frames, from SHOTS below.
# --fixed-fps 30 makes every frame 1/30 s of game time however slow the machine is, so the frames play back smoothly.
# tools/trailer/make_trailer.py cuts the frames into the trailer.
const SHOTS = {
	# battles (fx_* scenarios are real Combat states; the steps are the same ones tools/anim_frames.gd records)
	"fight": {"scenario": "fx_combat", "battle": true, "steps": {20: 1, 125: 2, 205: 3}, "last": 300},
	"juice": {"scenario": "fx_juice", "battle": true, "steps": {15: 7, 70: 8, 125: 9, 185: 10, 220: 11}, "last": 360},
	"level_up": {"scenario": "fx_level_up", "battle": true, "steps": {15: 4, 105: 5, 125: 6}, "last": 300},
	"keywords": {"scenario": "fx_juice", "battle": true, "steps": {15: 28, 95: 29, 175: 30}, "last": 280},
	"volley": {"scenario": "fx_juice", "battle": true, "steps": {15: 12, 60: 13, 140: 14}, "last": 240},
	"buffs": {"scenario": "fx_juice", "battle": true, "steps": {15: 31, 110: 32}, "last": 240},
	"heavy": {"scenario": "fx_combat", "battle": true, "steps": {15: 20, 55: 22, 130: 23, 235: 26}, "last": 330},
	"ability": {"scenario": "fx_juice", "battle": true, "steps": {15: 27, 100: 27}, "last": 190},
	"enemy_play": {"scenario": "fx_combat", "battle": true, "steps": {15: 18}, "last": 120},
	"boss": {"scenario": "boss_phase", "last": 240},
	"mythic": {"scenario": "mythic_combat", "battle": true, "last": 120},
	"adventure_combat": {"scenario": "adventure_combat", "last": 120},
	"reward_take": {"scenario": "reward", "steps": {70: 25}, "last": 150},
}
var ui
var frames = 0
var shot = {}
var shot_name = "fight"
var dir = "user://trailer"
var view = Vector2i(1920, 1080)
var phone = false

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		shot_name = args[0]
	if args.size() > 1:
		dir = args[1]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	# any other scenario name is a screen held still for 4 seconds (living cards, starfield and pets still move)
	shot = SHOTS.get(shot_name, {"scenario": shot_name, "last": 150})
	DirAccess.make_dir_recursive_absolute(dir)
	phone = args.has("phone")
	DisplayServer.window_set_size(view)
	root.size = view
	if phone:   # the phone layout (600 px canvas, bigger cards), as tools/board_video.gd sets it up
		var TouchInput = load("res://src/ui/touch_input.gd")
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://trailer_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 2:
		var s = ui.profile["settings"]
		s["ui_layout"] = "phone" if phone else "pc"
		s["touch_layout"] = "on" if phone else "off"
		s["auto_pass"] = false
		s["effects"] = "full"
		s["painted_fx"] = "full"
		ui.apply_settings()
		ui.screenshot_setup(shot["scenario"])
		if shot.get("battle", false) and ui.game != null:
			ui.game.sandbox = false
			ui.show_tools = false
			ui.fit_canvas()
			ui._refresh()
	var steps = shot.get("steps", {})
	if steps.has(frames):
		ui.fx_demo_step(steps[frames])
	if frames >= 6:
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [dir, frames - 6], 0.93)
	if frames >= shot["last"]:
		quit()
	return false
