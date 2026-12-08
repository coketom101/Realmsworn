extends SceneTree
# Dev tool: one performance report for the whole game (start-up, content load, menus, long lists and scrolling, a battle
# with hover tilt and card motion, a long adventure, saves, audio and memory). Prints one line per measurement and, with
# out=<file>, writes them as JSON so two runs (before and after a change) can be compared with tools/perf_compare.py.
#   godot --headless --path . --audio-driver Dummy -s tools/perf_report.gd -- [phone] [out=<file>] [only=a,b]
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/perf_report.gd -- ...   (draws frames: adds draw calls)
# Headless runs time the CPU only (no drawing). "phone" lays the game out at 1778x800 with touch input. To act like a
# weak phone, pin the run to one core: taskset -c 0 godot ...
# Sections: startup, menus, flow (the adventure start pages), lists, battle, adventure, audio, memory (all by default).
const CardWidget = preload("res://src/ui/card_widget.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
var ui
var results = {}
var out_file = ""
var only = []
var frame_times = []
var last = 0
var t_init = 0
var headless = false

func _initialize():
	t_init = Time.get_ticks_usec()
	headless = DisplayServer.get_name() == "headless"
	var view = Vector2i(1280, 800)
	for a in OS.get_cmdline_user_args():
		if a == "phone":
			view = Vector2i(1778, 800)
			TouchInput.force = true
		elif a.begins_with("out="):
			out_file = a.substr(4)
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_size = view
	_wipe("user://perf_profiles")
	var t = Time.get_ticks_usec()
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://perf_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)
	note("startup: main._ready (content, profile, menu)", (Time.get_ticks_usec() - t) / 1000.0)
	process_frame.connect(_tick)
	_run.call_deferred()

static func _wipe(dir):
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))

func want(section):
	return only.is_empty() or only.has(section)

func note(label, ms, extra = ""):
	results[label] = snappedf(ms, 0.1)
	print("%-58s %9.1f ms %s" % [label, ms, extra])

func _tick():
	var now = Time.get_ticks_usec()
	if last != 0:
		frame_times.append((now - last) / 1000.0)
	last = now

func timed(label, f):
	var s = Time.get_ticks_usec()
	f.call()
	note(label, (Time.get_ticks_usec() - s) / 1000.0)

# Opens a screen: the call itself plus its first frame (layout, freeing the old screen, first drawing).
func opened(label, f):
	var s = Time.get_ticks_usec()
	f.call()
	var call_ms = (Time.get_ticks_usec() - s) / 1000.0
	await process_frame
	await process_frame
	note(label, (Time.get_ticks_usec() - s) / 1000.0, "(call %.1f)" % call_ms)
	await frames(20)
	CardWidget.finish_art()   # pictures still decoding belong to this screen, not to the next one measured
	await frames(2)
	frame_times.clear()

func frames(n, step = null):
	for i in range(n):
		if step != null:
			step.call(i)
		await process_frame

func frame_stats(label, keep = true):
	var ft = frame_times.duplicate()
	frame_times.clear()
	if ft.is_empty():
		return
	ft.sort()
	var sum = 0.0
	for f in ft:
		sum += f
	note(label + " avg frame", sum / ft.size(), "(%d frames, worst %.1f, over 33 ms: %d)" % [ft.size(), ft[-1], ft.filter(func(f): return f > 33.0).size()])
	if keep:
		results[label + " worst frame"] = snappedf(ft[-1], 0.1)
		results[label + " 95th frame"] = snappedf(ft[int(ft.size() * 0.95)], 0.1)
	if not headless:
		results[label + " draw calls"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)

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

func _run():
	await frames(3)
	note("startup: script start to first menu frame", (Time.get_ticks_usec() - t_init) / 1000.0)
	await frames(30)
	frame_stats("main menu (idle)")
	if want("startup"):
		timed("content: reload_content (base + 5 bundled packs)", func(): ui.reload_content())
		timed("content: reload_content again", func(): ui.reload_content())
		await opened("menu: home after a content reload", func(): ui.show_menu())
	if want("menus"):
		var ids = ui.db.champions.keys()
		var shots = [["menu: home", func(): ui.show_menu()],
			["menu: adventures", func(): ui.menus.show_adventures()],
			["menu: champions (%d)" % ids.size(), func(): ui.menus.show_champions()],
			["menu: one champion page", func(): ui.menus.show_champions(ids[40])],
			["menu: constellation", func(): ui.menus.show_constellation(ids[12])],
			["menu: quests", func(): ui.menus.show_quests()],
			["menu: battles", func(): ui.menus.show_battles()],
			["menu: modes", func(): ui.menus.show_modes()],
			["menu: settings", func(): ui.menus.show_settings()],
			["menu: cards library", func(): ui.show_cards()],
			["menu: codex", func(): ui.menus.show_codex()],
			["menu: codex cards", func(): ui.menus.codex_screen.set_kind("cards")],
			["menu: sandbox", func(): ui.show_sandbox()],
			["menu: studio cards", func():
				ui.show_studio()
				ui.studio.select_kind("cards")],
			["menu: studio items", func(): ui.studio.select_kind("items")],
			["menu: home again", func(): ui.show_menu()],
			["menu: champions again", func(): ui.menus.show_champions()],
			["menu: cards library again", func(): ui.show_cards()],
			["menu: codex cards again", func():
				ui.menus.show_codex()
				ui.menus.codex_screen.set_kind("cards")]]
		for sh in shots:
			await opened(sh[0], sh[1])
	if want("flow"):
		# the pages Thomas walks to start an adventure (Play -> champion -> setup tabs -> picker), and the champion page
		var champ = ui.db.champions.keys()[3]
		var setup = ui.menus.adventure_setup()
		var shots = [["flow: home", func(): ui.show_menu()],
			["flow: by champion list", func(): ui.menus.show_champion_first()],
			["flow: setup opens (relics)", func(): setup.open_champion(champ)],
			["flow: setup stars tab", func(): setup.set_tab("stars")],
			["flow: setup mark tab", func(): setup.set_tab("marks")],
			["flow: setup stars tab again", func(): setup.set_tab("stars")],
			["flow: setup mark tab again", func(): setup.set_tab("marks")],
			["flow: setup deck tab", func(): setup.set_tab("deck")],
			["flow: setup gameplan tab", func(): setup.set_tab("gameplan")],
			["flow: setup relics tab", func(): setup.set_tab("relics")],
			["flow: picker", func(): setup.open_picker()],
			["flow: setup again", func(): setup.show()],
			["flow: champion page", func(): ui.menus.show_champions(champ)],
			["flow: cosmetics", func(): ui.menus.show_cosmetics()],
			["flow: pets", func(): ui.menus.show_pets()],
			["flow: treasures", func(): ui.menus.show_treasures()],
			["flow: quests", func(): ui.menus.show_quests()]]
		for sh in shots:
			await opened(sh[0], sh[1])
	if want("leaks"):
		# the same walk three times: memory that keeps growing round after round is a leak
		for round in range(3):
			for f in [func(): ui.menus.show_champions(), func(): ui.show_cards(), func(): ui.menus.show_quests(),
					func(): ui.menus.show_adventures(), func(): ui.start_game("base:enc_hours", 3 + round), func(): ui.show_menu()]:
				f.call()
				await frames(40)
			CardWidget.finish_art()
			await frames(10)
			results["leaks: static MB after walk %d" % (round + 1)] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
			results["leaks: objects after walk %d" % (round + 1)] = Performance.get_monitor(Performance.OBJECT_COUNT)
			print("leaks: walk %d  static %.1f MB  objects %d  nodes %d" % [round + 1, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if want("lists"):
		for sh in [["scroll: champions list", func(): ui.menus.show_champions()], ["scroll: cards library", func(): ui.show_cards()]]:
			sh[1].call()
			await frames(30)
			CardWidget.finish_art()
			await frames(5)
			var sc = _scroller()
			if sc == null:
				print("no scroll list for ", sh[0])
				continue
			frame_times.clear()
			await frames(120, func(_i): sc.scroll_vertical += 24)
			frame_stats(sh[0])
	if want("battle"):
		await _battle()
	if want("adventure"):
		await _adventure()
	if want("audio"):
		_audio()
	_memory()
	if out_file != "":
		var f = FileAccess.open(out_file, FileAccess.WRITE)
		f.store_string(JSON.stringify(results, "  "))
	quit()

func _battle():
	await opened("battle: start (vs splash, table)", func(): ui.start_game("base:enc_hours", 7))
	await frames(200)   # the opening splash and the mulligan settle
	var bot = AIPlayer.new("midrange")
	var guard = 0
	while ui.game != null and ui.game.phase == "mulligan" and guard < 50:
		ui._do(bot.choose(ui.game, 0))
		guard += 1
		await frames(5)
	await frames(60)
	frame_times.clear()
	await frames(120)
	frame_stats("battle: idle on your turn")
	# hover over the hand: the card lifts and tilts (3D feel), one card after another
	var hand = ui.hand_widgets.filter(func(w): return is_instance_valid(w) and w.is_visible_in_tree())
	if not hand.is_empty():
		frame_times.clear()
		await frames(120, func(i):
			var w = hand[(i / 20) % hand.size()]
			if not is_instance_valid(w):
				return
			var r = w.get_global_rect()
			var m = InputEventMouseMotion.new()
			m.position = r.get_center() + Vector2(sin(i * 0.3) * r.size.x * 0.3, cos(i * 0.2) * r.size.y * 0.2)
			m.global_position = m.position
			m.relative = Vector2(2, 1)
			root.push_input(m))
		frame_stats("battle: hovering hand cards (tilt)")
	var moves = 0
	var move_ms = []
	var t0 = Time.get_ticks_msec()
	frame_times.clear()
	while ui.game != null and ui.game.phase != "over" and moves < 300 and Time.get_ticks_msec() - t0 < 150000:
		if ui.game.phase == "mulligan" or ui.game.priority == 0:
			var s = Time.get_ticks_usec()
			ui._do(bot.choose(ui.game, 0))
			move_ms.append((Time.get_ticks_usec() - s) / 1000.0)
			moves += 1
		await process_frame
	frame_stats("battle: playing (%s)" % ("moves with animations"))
	move_ms.sort()
	if not move_ms.is_empty():
		note("battle: one move, median (rules + redraw)", move_ms[move_ms.size() / 2], "(%d moves)" % moves)
		note("battle: one move, 90th", move_ms[int(move_ms.size() * 0.9)])
		note("battle: one move, worst", move_ms[-1])
	results["battle: nodes in tree"] = get_node_count()

func _adventure():
	var adv = "base:adv_1" if ui.db.adventures.has("base:adv_1") else ui.db.adventures.keys()[0]
	var champ = ui.db.champions.keys().filter(func(c): return ui.progression.why_locked(c) == "")[0]
	await opened("adventure: start, map shown", func(): ui.start_adventure(adv, champ, 5))
	if ui.run == null:
		print("no adventure started")
		return
	frame_times.clear()
	await frames(90)
	frame_stats("adventure: map idle")
	# a late run: 60 more cards, 20 powers
	var cards = ui.db.content_card_ids().filter(func(id): return ui.db.cards[id].get("type", "") == "unit" and ui.db.cards[id].get("collectible", true))
	for i in range(60):
		ui.run.state["deck"].append(cards[(i * 37) % cards.size()])
	var pw = ui.db.powers.keys()
	for i in range(20):
		ui.run.state.get("powers", []).append(pw[(i * 53) % pw.size()])
	await opened("adventure: map of a late run (80 cards, 20 powers)", func(): ui.adventure_ui.show_map())
	var bytes = JSON.stringify(ui.run.state).length()
	timed("adventure: save the late run (%d KB)" % (bytes / 1024), func(): ui.saves.save_run(ui.PROFILE, ui.run.state))
	timed("adventure: load the late run", func(): ui.saves.load_run(ui.PROFILE))
	timed("save: profile save", func(): ui.saves.save(ui.PROFILE, ui.profile))

func _audio():
	var tracks = ui.db.music.keys()
	var s = Time.get_ticks_usec()
	var n = 0
	for id in tracks.slice(tracks.size() - 5):
		if ui.music_lib.stream(id) != null:
			n += 1
	note("audio: open %d music tracks" % n, (Time.get_ticks_usec() - s) / 1000.0)
	var Synth = load("res://src/ui/sound_synth.gd")
	var SoundMap = load("res://src/ui/sound_map.gd")
	var champ_card = ui.db.champions[ui.db.champions.keys()[0]]["card"]
	var r = SoundMap.recipe("champ:" + champ_card)
	if not r.is_empty():
		timed("audio: make a champion sting (worker thread in game)", func(): Synth.render_bytes(r))
	timed("audio: 12 basic sounds made in code", func():
		for nm in ui.sound.NAMES:
			ui.sound.make(nm))

func _memory():
	results["memory: static MB"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
	results["memory: peak static MB"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0, 0.1)
	results["memory: objects"] = Performance.get_monitor(Performance.OBJECT_COUNT)
	results["memory: nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	results["memory: orphan nodes"] = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	if not headless:
		results["memory: texture MB"] = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1)
		results["memory: video MB"] = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)
	for k in results:
		if str(k).begins_with("memory"):
			print("%-58s %9s" % [k, str(results[k])])
