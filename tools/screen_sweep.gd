extends SceneTree
# Dev tool: opens every screen of the game once (and the slow ones a second time) and times each opening: the call
# plus the two frames after it (layout, freeing the old page). Prints one line per screen, then the slowest ones.
#   godot --headless --path . --audio-driver Dummy -s tools/screen_sweep.gd -- [phone] [only=part,part] [over=<ms>] [fail=<ms>] [out=<file>] [warm]
# warm: let the game's script warm-up (src/ui/script_warmup.gd, on in the real game only) finish before timing, as a
# player who waits a second on the menu gets it.
# Headless = CPU only, the cloud machine; a phone is several times slower, so anything over ~150 ms here is a stall
# there. `over` (default 250) marks lines with "SLOW". out=<file> writes {label: ms} as JSON (tools/perf_compare.py).
# fail=<ms>: the run ends with exit code 1 when any screen took longer (CI's "Screen open times" job; it runs the
# sweep once first, so saved caches such as the Codex index exist, as they do for a player after the first visit).
# Opening a screen the first time can include loading its script (rarely opened screens load() on first use):
# the "again" lines show the cost without that.
const CardWidget = preload("res://src/ui/card_widget.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var only = []
var over = 250.0
var out_file = ""
var fail_ms = 0.0
var results = {}
var warm = false

func _initialize():
	var view = Vector2i(1280, 800)
	for a in OS.get_cmdline_user_args():
		if a == "phone":
			view = Vector2i(2400, 1080)
			TouchInput.force = true
			TouchInput.force_phone = true   # Settings > Display "Layout": Phone
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("over="):
			over = float(a.substr(5))
		elif a.begins_with("out="):
			out_file = a.substr(4)
		elif a == "warm":
			warm = true
		elif a.begins_with("fail="):
			fail_ms = float(a.substr(5))
	DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_size = view
	_wipe("user://sweep_profiles")
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://sweep_profiles"
	if warm:
		ui.warmup_live = true
	ui.size = Vector2(view)
	root.add_child(ui)
	_run.call_deferred()

static func _wipe(dir):
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))

func want(label):
	if only.is_empty():
		return true
	for o in only:
		if label.begins_with(o):
			return true
	return false

func opened(label, f):
	if not want(label):
		return
	var s = Time.get_ticks_usec()
	f.call()
	var call_ms = (Time.get_ticks_usec() - s) / 1000.0
	await process_frame
	await process_frame
	var ms = (Time.get_ticks_usec() - s) / 1000.0
	results[label] = snappedf(ms, 0.1)
	print("%-46s %8.1f ms  (call %7.1f)  nodes %6d %s" % [label, ms, call_ms, get_node_count(), "SLOW" if ms > over else ""])
	for i in range(6):
		await process_frame
	CardWidget.finish_art()
	await process_frame

func _run():
	for i in range(5):
		await process_frame
	var t0 = Time.get_ticks_msec()
	while warm and (ui.warmup == null or not ui.warmup.done):
		await process_frame
	if warm:
		print("warm-up done after %d ms" % (Time.get_ticks_msec() - t0))
	var ids = ui.db.champions.keys()
	var champ = ids[min(40, ids.size() - 1)]
	var adv = ui.db.adventures.keys()[0]
	var M = ui.menus
	var steps = []
	steps.append(["home", func(): ui.show_menu()])
	steps.append(["create", func(): M.show_create()])
	steps.append(["adventures", func(): M.show_adventures()])
	steps.append(["adventure champions", func(): M.show_adventure_champions(adv)])
	steps.append(["modes", func(): M.show_modes()])
	steps.append(["champions", func(): M.show_champions()])
	steps.append(["champions: pick one", func(): M.show_champions(champ)])
	for t in ["showroom", "gameplan", "relics", "rewards", "deck", "journey", "marks", "record"]:
		steps.append(["champion tab " + t, func(): M._on_champion_tab(champ, t)])
	steps.append(["constellation", func(): M.show_constellation(champ)])
	steps.append(["constellation again", func(): M.show_constellation(ids[3])])
	steps.append(["setup page", func(): M.adventure_setup().open_champion(champ)])
	for t in ["champion", "adventure", "options", "relics"]:
		steps.append(["setup tab " + t, func(): M.adventure_setup().set_tab(t)])
	steps.append(["setup: adventure picker", func(): M.adventure_setup().open_picker()])
	steps.append(["quests", func(): M.show_quests()])
	steps.append(["cosmetics", func(): M.show_cosmetics()])
	steps.append(["pets", func(): M.show_pets()])
	steps.append(["weekly cache", func(): M.show_cache()])
	steps.append(["tutorials", func(): M.show_tutorials()])
	for t in ["local", "sim", "tournament", "history", "runs", "set"]:
		steps.append(["battles " + t, func():
			M.battles_tab = t
			M.show_battles()])
	steps.append(["cards library", func(): ui.show_cards()])
	steps.append(["cards library again", func(): ui.show_cards()])
	steps.append(["deckbuilder", func(): ui.cards_ui.set_tab("decks")])
	steps.append(["codex", func(): M.show_codex()])
	for k in ["cards", "champions", "keywords", "relics", "powers", "bosses", "regions"]:
		steps.append(["codex " + k, func(): M.codex_screen.set_kind(k)])
	steps.append(["codex again", func(): M.show_codex()])
	steps.append(["settings", func(): M.show_settings()])
	for t in ["gameplay", "display", "sound", "accessibility", "controls", "updates", "saves"]:
		steps.append(["settings " + t, func(): M.settings_screen.set_tab(t)])
	steps.append(["settings gameplay advanced", func(): M.settings_screen.open_advanced("gameplay")])
	steps.append(["credits", func(): M.show_credits()])
	steps.append(["packs", func(): ui.show_packs()])
	steps.append(["sandbox", func(): ui.show_sandbox()])
	steps.append(["studio", func(): ui.show_studio()])
	for k in ["cards", "items", "powers", "relics", "decks", "encounters", "champions", "constellations", "adventures", "economy", "quests", "curses", "duos", "keywords"]:
		steps.append(["studio " + k, func(): ui.studio.select_kind(k)])
	steps.append(["home again", func(): ui.show_menu()])
	steps.append(["champions again", func(): M.show_champions()])
	steps.append(["start run", func(): M.adventure_setup().open(adv, "", ids[0]); M.adventure_setup().embark()])
	steps.append(["run viewer deck", func(): ui.open_run_viewer("deck")])
	for t in ["champion", "powers", "items"]:
		steps.append(["run viewer " + t, func(): ui.open_run_viewer(t)])
	for sh in steps:
		await opened(sh[0], sh[1])
	var keys = results.keys()
	keys.sort_custom(func(a, b): return results[a] > results[b])
	print("--- slowest ---")
	for k in keys.slice(0, 15):
		print("%-46s %8.1f ms" % [k, results[k]])
	if out_file != "":
		var f = FileAccess.open(out_file, FileAccess.WRITE)
		f.store_string(JSON.stringify(results, "  "))
	var slow = keys.filter(func(k): return results[k] > over)
	var too_slow = keys.filter(func(k): return fail_ms > 0 and results[k] > fail_ms)
	print("screens: %d timed, %d over %d ms, worst %s %.1f ms" % [results.size(), slow.size(), int(over),
		keys[0] if not keys.is_empty() else "-", results[keys[0]] if not keys.is_empty() else 0.0])
	for k in too_slow:
		print("SCREEN TOO SLOW: %s %.1f ms (limit %d ms)" % [k, results[k], int(fail_ms)])
	quit(1 if not too_slow.is_empty() else 0)
