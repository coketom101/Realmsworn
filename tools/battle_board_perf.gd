extends SceneTree
# Dev tool: the battle board's cost on a real renderer (run under xvfb; compare two builds on the same machine).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/battle_board_perf.gd -- [WxH] [phone] [scenario=combat]
# scenario=adventure_combat opens the battle from an adventure's map, as a run does.
# Prints the idle frame time on the battle table (300 frames), the time of one redraw of the table, and memory
# (video, static). Added with the PoC-layout board (2026-12-08, Thomas: "performance is king").
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var stamps = []
var redraws = []

func _initialize():
	var view = Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	if OS.get_cmdline_user_args().has("phone"):
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	DisplayServer.window_set_size(view)
	root.size = view
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://perf_board_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 3:
		var scenario = "combat"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("scenario="):
				scenario = a.get_slice("=", 1)
		ui.screenshot_setup(scenario)
	if frames > 60 and frames <= 360:
		stamps.append(Time.get_ticks_usec())
	if frames > 360 and frames <= 380:
		var t = Time.get_ticks_usec()
		ui._refresh()
		redraws.append((Time.get_ticks_usec() - t) / 1000.0)
	if frames == 400:
		var gaps = []
		for i in range(1, stamps.size()):
			gaps.append((stamps[i] - stamps[i - 1]) / 1000.0)
		gaps.sort()
		redraws.sort()
		var avg = 0.0
		for g in gaps:
			avg += g
		avg /= max(1, gaps.size())
		print("idle frame        avg %6.2f ms  median %6.2f ms  90th %6.2f ms" % [avg, gaps[gaps.size() / 2], gaps[int(gaps.size() * 0.9)]])
		print("table redraw      median %6.2f ms  max %6.2f ms" % [redraws[redraws.size() / 2], redraws[-1]])
		print("video memory      %6.1f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
		print("static memory     %6.1f MB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
		print("nodes             %d" % get_node_count())
		quit()
	return false
