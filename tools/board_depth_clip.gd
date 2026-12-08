extends SceneTree
# Dev tool: the light 3D board concepts A and B (src/ui/board_depth.gd) in motion and their cost.
#   xvfb-run -a godot --path . --audio-driver Dummy [--fixed-fps 30] -s tools/board_depth_clip.gd -- board=<flat|lit|tilted|tilted_lit> [width height] [touch phone] [frames=<dir>] [perf]
# A battle with two fights set up; FIGHT is pressed after a second, so the clash, hits and deaths play on the
# board. frames=<dir> saves every frame as a JPEG (run with --fixed-fps 30). perf times 240 frames without saving
# and prints the average and 90th-percentile frame time, draw calls and video memory (compare the styles with each
# other on the same machine: the cloud machine draws on its processor, so only the differences mean anything).
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var view = Vector2i(1920, 1080)
var frames_dir = ""
var board = "flat"
var phone = false
var perf = false
var times = []
var draws = []
var last_us = 0
const FIGHT_AT = 40
const LENGTH = 200

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 1 and args[0].is_valid_int():
		view = Vector2i(int(args[0]), int(args[1]))
	for a in args:
		if a.begins_with("board="):
			board = a.get_slice("=", 1)
		elif a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(frames_dir)
	phone = "phone" in args
	perf = "perf" in args
	var touch = "touch" in args
	TouchInput.force = touch
	Engine.max_fps = 0
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _setup():
	ui.profile["settings"]["auto_pass"] = false
	ui.profile["settings"]["board_style"] = board
	if phone:
		ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	for p in range(2):
		gm.players[p]["board"] = []
		gm.players[p]["hand"] = gm.players[p]["hand"].slice(0, 4)
	var mine = []
	var theirs = []
	for id in ["base:rhoswen_2", "base:knight_errant", "base:veyra_3", "base:kael", "base:clockwork_colossus"]:
		mine.append(gm.summon(0, id))
	for id in ["base:varek_3", "base:troll", "base:prototype_seven", "base:brute"]:
		theirs.append(gm.summon(1, id))
	gm.events.clear()
	gm.phase = "main"
	gm.stack.clear()
	gm.priority = 0
	gm.attacking_player = -1
	gm.players[0]["attack_token"] = true
	gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": mine[0]["uid"]}, {"attacker": mine[1]["uid"]}, {"attacker": mine[2]["uid"]}]})
	gm.apply({"type": "block", "player": 1, "blocks": {mine[0]["uid"]: theirs[1]["uid"], mine[2]["uid"]: theirs[3]["uid"]}})
	ui._refresh()

func _process(_delta):
	frames += 1
	if frames == 2:
		_setup()
	if frames == FIGHT_AT:
		ui._do({"type": "pass", "player": ui.ME})   # FIGHT!
	if frames > 12 and frames_dir != "":
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [frames_dir, frames - 12], 0.9)
	if perf and frames > 12:
		var now = Time.get_ticks_usec()
		if last_us > 0:
			times.append((now - last_us) / 1000.0)
			draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		last_us = now
	if frames >= (12 + 240 if perf else LENGTH):
		if perf:
			_report()
		quit()
	return false

func _report():
	var s = times.duplicate()
	s.sort()
	var avg = 0.0
	for x in s:
		avg += x
	avg /= max(1, s.size())
	var d = draws.duplicate()
	d.sort()
	print("PERF board=%s view=%dx%d phone=%s avg %.2f ms  p90 %.2f ms  draw calls median %d max %d  video mem %.1f MB" % [board,
		view.x, view.y, phone, avg, s[int(s.size() * 0.9)], d[d.size() / 2], d[-1],
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
