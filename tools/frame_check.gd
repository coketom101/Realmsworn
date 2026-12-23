extends SceneTree
# Dev tool: what each screen costs per frame while it sits still, drawn by the real renderer at a phone's real size.
#   xvfb-run -a -s "-screen 0 2400x1080x24" godot --path . --audio-driver Dummy --rendering-method mobile \
#       --rendering-driver vulkan -s tools/frame_check.gd -- [width height] [phone] [frames=N] [top=N] [csv=<file>] [scenario ...]
# Android draws with the Mobile renderer (Vulkan). In the cloud there is no GPU, but Mesa's lavapipe is a Vulkan
# driver that draws on the CPU: export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json first. Without it Godot falls
# back to the Compatibility renderer (OpenGL on llvmpipe). Either way the times are a CPU rasteriser's, so they say
# which screens and nodes cost more than others, not how many frames a real phone draws.
# For each screen (scenario names as tools/scroll_check.gd, default a phone walk: home, menus, map, battle):
#  - frame: wall time per frame (median and 95th percentile), and the renderer's own CPU and "GPU" time;
#  - draws: draw calls and objects the renderer reports per frame;
#  - redraw: canvas items whose `draw` signal fired on (nearly) every sampled frame, i.e. drawn again each frame;
#  - process: nodes with _process on; time: visible items whose shader reads TIME (the screen never stops changing);
#    screen: items whose shader reads the screen (a screen copy each frame);
#  - textures: pictures shown much smaller than they were loaded (memory and bandwidth spent for nothing).
# shots=<dir> saves a picture of each screen. off=<script or node name>,...: hides every such node while sampling, to see what one element costs.
# The summary at the end lists every screen's median frame time and the worst per-frame offenders.
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const PHONE_WALK = ["menu", "champions", "roster", "constellation", "cards", "adventures", "adventure_setup", "map", "heavy_map", "shop", "reward", "mulligan", "combat", "codex", "settings"]

var ui
var view = Vector2i(2400, 1080)
var layout = Vector2i(1778, 800)
var list = []
var at = 0
var frames = 0
var sample = 90
var top = 6
var csv = ""
var rows = []
var phase = ""        # "", "settle", "sample"
var until = 0
var last_usec = 0
var frame_ms = []
var draw_calls = []
var objects = []
var cpu_ms = []
var gpu_ms = []
var proc_ms = []
var draws = {}         # CanvasItem -> times its draw signal fired while sampling
var watched = []
var shots = ""         # shots=<dir>: a picture of each screen after sampling
var off = []           # shots=<dir> saves a picture of each screen. off=<script>,...: hide every node of these scripts while sampling (what does it cost?)

func _initialize():
	var nums = []
	var rest = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "phone":
			TouchInput.force_phone = true
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		elif a.begins_with("frames="):
			sample = int(a.substr(7))
		elif a.begins_with("top="):
			top = int(a.substr(4))
		elif a.begins_with("csv="):
			csv = a.substr(4)
		elif a.begins_with("shots="):
			shots = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots)
		elif a.begins_with("off="):
			off = Array(a.substr(4).split(","))
		else:
			rest.append(a)
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	list = rest if not rest.is_empty() else PHONE_WALK
	TouchInput.force = true
	if TouchInput.force_phone == null:
		TouchInput.force_phone = false
	CardWidget.art_budget_usec = 0
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	layout = TouchInput.layout_size(view)
	DisplayServer.window_set_size(view)   # the phone's real pixels: the renderer fills every one of them
	root.size = view
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = layout
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://frame_check_profiles"
	root.add_child(ui)
	print("FRAME CHECK %dx%d (layout %dx%d) renderer %s / %s" % [view.x, view.y, layout.x, layout.y,
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])

func _all(n, out):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _label(n) -> String:
	var s = n.get_script()
	var script = s.resource_path.get_file().get_basename() if s != null and s.resource_path != "" else ""
	if script == "" and s != null:   # inner classes: name the file they live in
		script = "inner"
	return "%s(%s%s)" % [n.name, n.get_class(), (":" + script) if script != "" else ""]

func _on_draw(item):
	draws[item] = draws.get(item, 0) + 1

func _hide_off():
	if off.is_empty():
		return
	for n in _all(root, []):
		var s = n.get_script()
		if n is CanvasItem and (off.has(str(n.name)) or (s != null and off.has(s.resource_path.get_file().get_basename()))):
			n.visible = false

func _watch():
	_hide_off()
	draws.clear()
	watched.clear()
	for n in _all(root, []):
		if n is CanvasItem and not n.draw.is_connected(_on_draw):
			n.draw.connect(_on_draw.bind(n))
			watched.append(n)

func _unwatch():
	for n in watched:
		if is_instance_valid(n) and n.draw.is_connected(_on_draw):
			n.draw.disconnect(_on_draw)
	watched.clear()

static func _median(a) -> float:
	if a.is_empty():
		return 0.0
	var s = a.duplicate()
	s.sort()
	return s[s.size() / 2]

static func _pct(a, p) -> float:
	if a.is_empty():
		return 0.0
	var s = a.duplicate()
	s.sort()
	return s[min(s.size() - 1, int(s.size() * p))]

func _shader_code(n) -> String:
	if n.material is ShaderMaterial and n.material.shader != null:
		return n.material.shader.code
	return ""

func _report():
	var name = list[at]
	var nodes = _all(root, [])
	var processing = []
	var timed = []
	var screen_read = []
	var oversized = []
	var tex_px = 0
	var scale = float(view.y) / float(root.get_visible_rect().size.y)   # layout px -> real pixels
	for n in nodes:
		if n.is_processing() or n.is_physics_processing():
			processing.append(_label(n))
		if not (n is CanvasItem) or not n.is_visible_in_tree():
			continue
		var code = _shader_code(n)
		if code.contains("TIME"):
			timed.append(_label(n))
		if code.contains("hint_screen_texture") or n is BackBufferCopy:
			screen_read.append(_label(n))
		if n is TextureRect and n.texture != null and n.texture is Texture2D:
			var ts = n.texture.get_size()
			var shown = n.get_global_rect().size * scale
			tex_px += int(ts.x * ts.y)
			if shown.x > 0 and shown.y > 0 and ts.x * ts.y > 4.0 * shown.x * shown.y and ts.x * ts.y > 256 * 256:
				oversized.append("%s %dx%d shown %dx%d" % [_label(n), ts.x, ts.y, shown.x, shown.y])
	var redraw = []
	for item in draws:
		if draws[item] >= int(sample * 0.8) and is_instance_valid(item):
			redraw.append([draws[item], _label(item)])
	redraw.sort_custom(func(a, b): return a[0] > b[0])
	var row = {"screen": name, "frame_ms": _median(frame_ms), "frame_p95": _pct(frame_ms, 0.95), "render_cpu": _median(cpu_ms),
		"render_gpu": _median(gpu_ms), "process_ms": _median(proc_ms), "draw_calls": _median(draw_calls), "objects": _median(objects),
		"nodes": nodes.size(), "processing": processing.size(), "redraw": redraw.size(), "time_shaders": timed.size(),
		"screen_reads": screen_read.size(), "oversized": oversized.size(),
		"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0}
	rows.append(row)
	print("%-16s frame %6.1f ms (p95 %6.1f)  render cpu %5.1f gpu %6.1f  process %5.1f  draws %4d  nodes %5d  processing %3d  redraw/frame %3d  TIME %2d  screen-copy %d  oversized %d  tex %5.0f MB  static %5.0f MB" % [
		name, row.frame_ms, row.frame_p95, row.render_cpu, row.render_gpu, row.process_ms, row.draw_calls, row.nodes, row.processing,
		row.redraw, row.time_shaders, row.screen_reads, row.oversized, row.tex_mb, row.static_mb])
	for r in redraw.slice(0, top):
		print("    redraw  %s" % r[1])
	if redraw.size() > top:
		print("    redraw  ... and %d more" % (redraw.size() - top))
	var counts = {}
	for p in processing:
		var k = p.substr(p.find("("))
		counts[k] = counts.get(k, 0) + 1
	var keys = counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	for k in keys.slice(0, top):
		print("    process %3d x %s" % [counts[k], k])
	for t in timed.slice(0, top):
		print("    TIME    %s" % t)
	for t in screen_read:
		print("    screen  %s" % t)
	for t in oversized.slice(0, top):
		print("    big     %s" % t)

func _finish():
	print("FRAME CHECK SUMMARY (median frame ms, worst first)")
	var s = rows.duplicate()
	s.sort_custom(func(a, b): return a.frame_ms > b.frame_ms)
	for r in s:
		print("  %-16s %6.1f ms  render gpu %6.1f  redraw/frame %3d  processing %3d  TIME %2d" % [r.screen, r.frame_ms, r.render_gpu, r.redraw, r.processing, r.time_shaders])
	var all = rows.map(func(r): return r.frame_ms)
	print("FRAME CHECK median of screens %.1f ms" % _median(all))
	if csv != "":
		var f = FileAccess.open(csv, FileAccess.WRITE)
		f.store_line("screen,frame_ms,frame_p95,render_cpu,render_gpu,process_ms,draw_calls,objects,nodes,processing,redraw,time_shaders,screen_reads,oversized,tex_mb,static_mb")
		for r in rows:
			f.store_line("%s,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%d,%d,%d,%d,%d,%.1f,%.1f" % [r.screen, r.frame_ms, r.frame_p95, r.render_cpu,
				r.render_gpu, r.process_ms, r.draw_calls, r.objects, r.nodes, r.processing, r.redraw, r.time_shaders, r.screen_reads, r.oversized, r.tex_mb, r.static_mb])
	quit()

func _process(_d):
	frames += 1
	var now = Time.get_ticks_usec()
	var dt = (now - last_usec) / 1000.0
	last_usec = now
	if frames < 6:
		return false
	if phase == "sample":
		frame_ms.append(dt)
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		proc_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		if frames >= until:
			if shots != "":
				root.get_texture().get_image().save_png(shots.path_join("%s.png" % list[at]))
			_report()
			_unwatch()
			at += 1
			phase = ""
		return false
	if phase == "settle":
		if frames >= until:   # animations of the opening are over: watch who still draws every frame
			_watch()
			frame_ms.clear(); draw_calls.clear(); objects.clear(); cpu_ms.clear(); gpu_ms.clear(); proc_ms.clear()
			phase = "sample"
			until = frames + sample
		return false
	if at >= list.size():
		_finish()
		return false
	ui.screenshot_setup(list[at])
	CardWidget.finish_art()
	phase = "settle"
	until = frames + 60
	return false
