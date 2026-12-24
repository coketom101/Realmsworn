extends SceneTree
# Dev tool: perfect timing (src/ui/timing_ui.gd) in the running game, with real presses sent at set moments.
#   xvfb-run -a godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/timing_check.gd -- [WxH] [phone] [shots=<dir>] [part=1/2] [only=<name>]
# Plays the same two fights (yours, then the enemy's) with different taps: on the beat, late, too early, none and
# drumming, by mouse, touch and Space, and checks what each blow did. Prints ok/FAIL lines and "timing check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")
const TimingUI = preload("res://src/ui/timing_ui.gd")

var ui
var failures = 0
var size = Vector2i(1422, 800)
var shots = ""
var only = ""      # only=<part of a play's name>
var part = [1, 1]   # part=1/2: every second play, so two can run side by side

# name, scenario, how (mouse/touch/key), seconds from each beat (null = no tap), results wanted, setting
const PLAYS = [
	["on the beat", "timing", "mouse", [0.0, 0.0, 0.0], [2, 2, 2], "on"],
	["a little late", "timing", "touch", [0.13, 0.13, 0.13], [1, 1, 1], "on"],
	["too early, none, on the beat", "timing", "key", [-0.25, null, 0.0], [0, 0, 2], "on"],
	["easier", "timing", "mouse", [-0.2, 0.06, null], [1, 2, 0], "easy"],
	["guarding", "timing_guard", "touch", [0.0, null, 0.0], [2, 0, 2], "on"],
	["too late", "timing", "touch", [0.3, 0.0, 0.0], [0, 2, 2], "on"],
	["drumming", "timing", "drum", [], [], "on"],
	["skip", "timing_guard", "skip", [], [0, 0, 0], "on"],
	["a giant's part", "timing_giant", "mouse", [0.0, 0.0, 0.0], [2, 2, 2], "on"],
	["off", "timing", "none", [], null, "off"],
]

func _initialize():
	var args = OS.get_cmdline_user_args()
	var phone = args.has("phone")
	for a in args:
		if a.begins_with("shots="):
			shots = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots)
		elif a.begins_with("only="):
			only = a.substr(5)
		elif a.begins_with("part="):
			part = [int(a.substr(5).get_slice("/", 0)), int(a.get_slice("/", 1))]
		elif a.contains("x") and a.split("x")[0].is_valid_int():
			size = Vector2i(int(a.split("x")[0]), int(a.split("x")[1]))
	DisplayServer.window_set_size(size)
	root.size = size
	if phone:
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(size)
	else:
		root.content_scale_size = size
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://timing_check_profiles_%d" % part[0]
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	_run.call_deferred()

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func press(how):
	for down in [true, false]:
		var e
		if how == "key":
			e = InputEventKey.new()
			e.keycode = KEY_SPACE
			e.physical_keycode = KEY_SPACE
		elif how == "touch":
			e = InputEventScreenTouch.new()
			e.position = Vector2(size) * 0.5
		else:
			e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = Vector2(size) * 0.5
			e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)

func shot(name):
	if shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])

func _run():
	for i in range(5):
		await process_frame
	for i in range(PLAYS.size()):
		if i % part[1] == part[0] - 1 and (only == "" or PLAYS[i][0].contains(only)):
			await _play(PLAYS[i])
	print("timing check: %d failures" % failures)
	quit(1 if failures > 0 else 0)

func _play(play):
	var how = play[2]
	ui.profile["settings"]["perfect_timing"] = play[5]
	ui.screenshot_setup(play[1])
	var g = ui.game
	var before = g.history.size()
	for i in range(170):   # the round banner of the set-up goes first
		await process_frame
	if play[1] != "timing_guard":
		ui._on_pass()
	else:
		ui._advance()   # the enemy's turn: its pass starts the fight
	var waited = 0
	while ui.timing_rings == null and waited < 240 and g.history.size() == before:
		await process_frame
		waited += 1
	if play[4] == null:
		check(ui.timing_rings == null and g.history.size() > before and not g.history[before].has("timing"), "%s: the fight plays by itself" % play[0])
		return
	if ui.timing_rings == null:
		print(g.history.slice(before), " phase ", g.phase, " priority ", g.priority, " ai_busy ", ui.ai_busy, " paced ", ui._paced())
	check(ui.timing_rings != null, "%s: rings close over the fight" % play[0])
	if ui.timing_rings == null:
		return
	var r = ui.timing_rings
	var n = 0
	var last = -1.0
	var snapped = 0
	while is_instance_valid(r) and not r.over:
		if how == "drum":
			if r.t - last > 0.09:
				last = r.t
				press("mouse")
		elif how == "skip":
			if r.t > 0.4:
				ui.skip()
				break
		elif n < play[3].size() and n < r.beats.size():
			if play[3][n] == null:
				n += 1
			elif r.t >= r.beats[n]["at"] + r.lag + play[3][n] - 0.008:
				press(how)
				n += 1
		await process_frame
		if is_instance_valid(r) and not r.over and snapped < 40 and int(r.t * 7.0) >= snapped:
			snapped = int(r.t * 7.0) + 1
			await shot("%s_%02d" % [play[0].replace(" ", "_").replace(",", ""), snapped])
	for i in range(4):
		await process_frame
	await shot("%s_end" % play[0].replace(" ", "_").replace(",", ""))
	check(g.history.size() > before and g.history[before].has("timing"), "%s: the fight went in" % play[0])
	if g.history.size() > before:
		var got = g.history[before].get("timing", [])
		if how == "drum":
			check(got.count(2) + got.count(1) <= 1, "drumming does not pay: %s" % [got])
		else:
			check(got.map(func(x): return int(x)) == play[4], "%s: %s (wanted %s)" % [play[0], got, play[4]])
	await create_timer(1.2).timeout
	await shot("%s_after" % play[0].replace(" ", "_").replace(",", ""))
	ui.profile.erase("timing_quiet")
	ui.profile.erase("timing_taps")   # every play starts with a device it does not know
