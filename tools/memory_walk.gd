extends SceneTree
# Dev tool: how much memory the game holds as a player walks through it (2026-12-09, Thomas: "the amount of ram
# usage is too high"). One line per step: the process's resident memory (RSS, Linux /proc; what a task manager shows),
# Godot's own static memory (scripts, content dictionaries, images on the CPU), texture memory on the graphics side,
# objects, nodes and the decoded card pictures held by CardWidget's cache.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy -s tools/memory_walk.gd -- [WxH] [phone] [battles=N] [out=<file>]
# Headless runs (godot --headless ...) have no graphics side: textures cost nothing there, so they show the CPU part only.
# With a CPU Vulkan driver (VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json) textures live in the process's own memory,
# as on a PC with integrated graphics or a phone, so RSS shows the whole cost.
const CardWidget = preload("res://src/ui/card_widget.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
var ui
var rows = []
var out_file = ""
var t0 = 0

func _initialize():
	t0 = Time.get_ticks_msec()
	var view = Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a == "phone":
			# a real phone: phone caches (art, painted effects), phone layout, its pixels (as tools/frame_check.gd)
			view = Vector2i(2400, 1080)
			TouchInput.force = true
			TouchInput.force_phone = true   # phone memory budgets (card art and painted effect caches), as on Android
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		elif a.begins_with("out="):
			out_file = a.substr(4)
		elif "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	DisplayServer.window_set_size(view)
	root.size = view
	if TouchInput.force_phone == true:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	step("engine up (before the game)")
	var exp = OS.get_environment("FONT_EXPERIMENT")
	if exp != "":
		var base = load("res://src/ui/ui_theme.gd")._base_font()
		if exp == "nosub":
			base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		elif exp == "half":
			base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_HALF
		elif exp == "msdf":
			base.multichannel_signed_distance_field = true
		print("font experiment ", exp)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://memory_walk_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)
	_run.call_deferred()

static func rss_mb() -> float:
	var f = FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return -1.0
	while not f.eof_reached():
		var line = f.get_line()
		if line.begins_with("VmRSS:"):
			return float(line.split(":")[1].strip_edges().split(" ")[0]) / 1024.0
	return -1.0

# Bytes of decoded pictures in CardWidget's caches (RGBA on the graphics side).
static func art_mb() -> Array:
	var px = 0
	var n = 0
	for k in CardWidget._art:
		var t = CardWidget._art[k]
		if t != null:
			px += t.get_width() * t.get_height()
			n += 1
	for k in CardWidget._textures:
		var t = CardWidget._textures[k]
		if t != null:
			px += t.get_width() * t.get_height()
			n += 1
	return [n, px * 4.0 / 1048576.0]

func step(label):
	var a = art_mb()
	var row = {"step": label, "rss": snappedf(rss_mb(), 0.1),
		"static": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"texture": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"video": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"art": a[0], "art_mb": snappedf(a[1], 0.1)}
	rows.append(row)
	print("%-36s rss %7.1f  static %7.1f  tex %7.1f  video %7.1f  objects %7d  nodes %6d  art %4d (%6.1f MB)  %5.1fs" % [label, row.rss,
		row.static, row.texture, row.video, row.objects, row.nodes, row.art, row.art_mb, (Time.get_ticks_msec() - t0) / 1000.0])

static func tex_mb(d: Dictionary) -> String:
	var px = 0
	var n = 0
	for k in d:
		var t = d[k]
		if t is Texture2D:
			px += t.get_width() * t.get_height()
			n += 1
	return "%d textures, %.1f MB" % [n, px * 4.0 / 1048576.0]

static func font_mb(ff: FontFile) -> String:
	var bytes = 0
	var sizes = 0
	var glyphs = 0
	var atl = 0
	for c in range(ff.get_cache_count()):
		for sz in ff.get_size_cache_list(c):
			sizes += 1
			glyphs += ff.get_glyph_list(c, sz).size()
			for t in range(ff.get_texture_count(c, sz)):
				atl += 1
				var img = ff.get_texture_image(c, sz, t)
				if img != null:
					bytes += img.get_data().size()
	return "%d variations, %d sizes, %d glyphs, %d atlases, %.1f MB of glyph pictures" % [ff.get_cache_count(), sizes, glyphs, atl, bytes / 1048576.0]

static func audio_mb(d: Dictionary) -> String:
	var bytes = 0
	var n = 0
	for k in d:
		var a = d[k]
		if a is AudioStreamWAV:
			bytes += a.data.size()
			n += 1
		elif a is AudioStreamOggVorbis and a.packet_sequence != null:
			bytes += a.packet_sequence.packet_data.reduce(func(m, p): return m + p.size(), 0) if false else 0
			n += 1
	return "%d streams, %.1f MB PCM" % [n, bytes / 1048576.0]

# Where the memory sits at the end of the walk: the shared picture caches, and one copy of the content database
# (measured by loading a second copy while the first is still held).
func census():
	print("census: card art cache ", tex_mb(CardWidget._art), "  pack pictures ", tex_mb(CardWidget._textures))
	print("census: painted effects ", tex_mb(load("res://src/ui/vfx/painted_fx.gd")._tex))
	print("census: pet sheets ", tex_mb(load("res://src/ui/pet_sprites.gd")._sheets), "  region icons ", tex_mb(load("res://src/ui/region_icon.gd")._textures))
	print("census: card frames ", tex_mb(load("res://src/ui/card_frame.gd")._textures), "  map land ", tex_mb(load("res://src/ui/map_land.gd")._kept))
	for name in ["base", "ui_base_400", "ui_base_500", "ui_base_600", "ui_base_700", "symbols"]:
		var ff = load("res://src/ui/ui_theme.gd")._fonts.get(name)
		if ff is FontFile:
			print("census: font %s %s" % [name, font_mb(ff)])
			if OS.get_environment("FONT_SIZES") != "":
				print(font_sizes(ff))
	var deff = ThemeDB.fallback_font
	if deff is FontFile:
		print("census: default font ", font_mb(deff))
	print("census: sounds made in code %s  sound files %s" % [audio_mb(ui.sound._cache), audio_mb(ui.sound._streams)])
	# the biggest pictures on screen now (TextureRects, sprites, shader pictures): what to shrink next
	var seen = {}
	for n in root.find_children("*", "", true, false):
		for prop in ["texture", "texture_normal", "icon"]:
			if prop in n and n.get(prop) is Texture2D:
				seen[n.get(prop).get_rid()] = [n.get(prop), n.name]
		if n is CanvasItem and n.material is ShaderMaterial:
			for u in n.material.shader.get_shader_uniform_list():
				var t = n.material.get_shader_parameter(u.name)
				if t is Texture2D:
					seen[t.get_rid()] = [t, n.name + "." + u.name]
	var shown = seen.values()
	shown.sort_custom(func(x, y): return x[0].get_width() * x[0].get_height() > y[0].get_width() * y[0].get_height())
	var total = shown.reduce(func(m, x): return m + x[0].get_width() * x[0].get_height() * 4, 0)
	print("census: %d pictures on screen, %.1f MB as RGBA; biggest:" % [shown.size(), total / 1048576.0])
	for x in shown.slice(0, 10):
		print("   %6.1f MB  %dx%d  %s %s" % [x[0].get_width() * x[0].get_height() * 4 / 1048576.0, x[0].get_width(), x[0].get_height(), x[1], x[0].resource_path])
	var before = Performance.get_monitor(Performance.MEMORY_STATIC)
	var old = ui.db
	ui.reload_content()
	print("census: one content database %.1f MB" % ((Performance.get_monitor(Performance.MEMORY_STATIC) - before) / 1048576.0))
	old = null

func frames(n, each = null):
	for i in range(n):
		if each != null:
			each.call(i)
		await process_frame

func settle():
	await frames(20)
	CardWidget.finish_art()
	await frames(10)

func _scroller():
	var best = null
	var best_h = 0.0
	for sc in ui.screen_root.find_children("*", "ScrollContainer", true, false):
		if not sc.is_visible_in_tree():
			continue
		var h = sc.get_v_scroll_bar().max_value - sc.size.y
		if h > best_h:
			best_h = h
			best = sc
	return best

func scroll_all():
	var sc = _scroller()
	if sc == null:
		return
	for i in range(400):
		var before = sc.scroll_vertical
		sc.scroll_vertical += 120
		await frames(2)
		if sc.scroll_vertical == before:
			break
	await settle()

func visit(label, f, scroll = false):
	f.call()
	await settle()
	if scroll:
		await scroll_all()
	step(label)

func _run():
	if "phone" in OS.get_cmdline_user_args():
		ui.profile["settings"]["ui_layout"] = "phone"   # the profile exists once main is ready
		ui.apply_settings()
	await settle()
	step("main menu (start-up)")
	var ids = ui.db.champions.keys()
	await visit("champions list", func(): ui.menus.show_champions())
	await visit("champions list scrolled", func(): pass, true)
	await visit("one champion page", func(): ui.menus.show_champions(ids[40]))
	await visit("constellation", func(): ui.menus.show_constellation(ids[12]))
	await visit("cards library", func(): ui.show_cards())
	await visit("cards library scrolled", func(): pass, true)
	await visit("codex", func(): ui.menus.show_codex())
	await visit("codex cards scrolled", func(): ui.menus.codex_screen.set_kind("cards"), true)
	await visit("quests", func(): ui.menus.show_quests())
	await visit("home again", func(): ui.show_menu())
	# a battle, played by bots through the real UI
	ui.start_game("base:enc_hours", 7)
	await frames(200)
	var bot = AIPlayer.new("midrange")
	var guard = 0
	var t = Time.get_ticks_msec()
	while ui.game != null and ui.game.phase != "over" and guard < 200 and Time.get_ticks_msec() - t < 90000:
		if ui.game.phase == "mulligan" or ui.game.priority == 0:
			ui._do(bot.choose(ui.game, 0))
			guard += 1
		await process_frame
		if guard == 30:
			step("battle (30 moves in)")
	await settle()
	step("battle (end)")
	# battles=N: N more whole battles in a row (2026-12-10, system requirements: peak memory in long play and
	# whether it keeps growing from one battle to the next)
	var more = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("battles="):
			more = int(a.substr(8))
	var encs = ui.db.encounters.keys()
	for b in range(more):
		var enc = "base:enc_hours" if encs.is_empty() else encs[(b * 7) % encs.size()]
		ui.start_game(enc, 100 + b)
		await frames(120)
		var moves = 0
		var tb = Time.get_ticks_msec()
		while ui.game != null and ui.game.phase != "over" and moves < 300 and Time.get_ticks_msec() - tb < 180000:
			if ui.game.phase == "mulligan" or ui.game.priority == 0:
				ui._do(bot.choose(ui.game, 0))
				moves += 1
			await process_frame
		await settle()
		step("battle %d of %d (round %d, %s)" % [b + 2, more + 1, ui.game.round_num if ui.game != null else 0, enc])
	var adv = "base:adv_1" if ui.db.adventures.has("base:adv_1") else ui.db.adventures.keys()[0]
	var champ = ids.filter(func(c): return ui.progression.why_locked(c) == "")[0]
	ui.start_adventure(adv, champ, 5)
	await settle()
	step("adventure map")
	await visit("home at the end", func(): ui.show_menu())
	await frames(60)
	step("home, a second later")
	census()
	var peak = rows.reduce(func(m, r): return max(m, r.rss), 0.0)
	print("PEAK RSS %.1f MB" % peak)
	if out_file != "":
		var f = FileAccess.open(out_file, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, "  "))
	quit()

static func font_sizes(ff: FontFile) -> String:
	var out = []
	for c in range(ff.get_cache_count()):
		var l = []
		for sz in ff.get_size_cache_list(c):
			l.append("%d/%d" % [sz.x, sz.y])
		out.append(str(c) + ": " + " ".join(l))
	return "\n".join(out)
