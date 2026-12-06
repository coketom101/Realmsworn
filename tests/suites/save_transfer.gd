extends "res://tests/suite.gd"
# Moving progress between PC and phone (Settings > Saves): export a whole profile as a file or code, import it
# as untrusted data, back up before replacing, undo. src/save/save_transfer.gd + src/ui/saves_tab.gd.
const SaveSystem = preload("res://src/save/save_system.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const Updater = preload("res://src/update/updater.gd")

func _fresh(root) -> Object:
	Updater.remove_tree(root)
	return SaveSystem.new(root)

# A played profile on "device A": champions, currencies, settings, an adventure and both histories.
func _device_a():
	var a = _fresh("user://test_transfer_a")
	var p = a.new_profile("default")
	p["champions"] = {"base:kael": {"xp": 1200, "level": 7, "stars": 2}}
	p["currencies"] = {"stardust": 340, "gemstones": 25}
	p["wins"] = 9
	p["settings"] = {"window_mode": "windowed", "master_volume": 30, "enemy_strength": "normal", "auto_pass": false}
	p["treasury"] = ["base:recruit"]
	a.save("default", p)
	a.save_run("default", {"save_version": 1, "adventure": "base:adv_1", "status": "map", "deck": ["base:recruit"],
		"powers": [], "relics": [], "gold": 12})
	a.save("default_matches", {"save_version": 1, "matches": [{"seed": 4, "winner": 0}]})
	a.save("default_runs", {"save_version": 1, "runs": [{"adventure": "base:adv_1", "result": "won"}]})
	return a

# "Device B" already has its own, smaller profile, a phone-style display setting and its own adventure.
func _device_b():
	var b = _fresh("user://test_transfer_b")
	var p = b.new_profile("default")
	p["champions"] = {"base:tamsin": {"xp": 10}}
	p["settings"] = {"window_mode": "fullscreen", "master_volume": 80, "enemy_strength": "weaker", "touch_layout": "on"}
	b.save("default", p)
	b.save_run("default", {"save_version": 1, "adventure": "base:adv_2", "status": "shop", "deck": []})
	return b

func test_file_round_trip_moves_everything_and_keeps_device_settings():
	var a = _device_a()
	var bundle = SaveTransfer.bundle(a, "default", "0.41", ["beyond"], 1765000000)
	check(bundle["run"] != null and bundle["matches"] != null and bundle["runs"] != null, "export holds the run and both histories")
	var r = SaveTransfer.read(SaveTransfer.to_text(bundle))
	check(r["ok"], "its own export reads back: %s" % r.get("error", ""))
	var b = _device_b()
	var done = SaveTransfer.apply(b, "default", r["bundle"], true, 1765000100)
	check(done["ok"], "import applies")
	var p = b.load_profile("default")
	check(p["champions"].has("base:kael") and not p["champions"].has("base:tamsin"), "champions came over")
	check(int(p["champions"]["base:kael"]["level"]) == 7 and int(p["champions"]["base:kael"]["xp"]) == 1200, "champion levels came over")
	check(p["currencies"]["stardust"] == 340 and p["wins"] == 9 and p["treasury"] == ["base:recruit"], "currencies, wins and treasury came over")
	check(p["settings"]["window_mode"] == "fullscreen" and p["settings"]["master_volume"] == 80 and p["settings"]["touch_layout"] == "on",
		"display, sound and control settings stay this device's own: %s" % str(p["settings"]))
	check(p["settings"]["enemy_strength"] == "normal" and p["settings"]["auto_pass"] == false, "gameplay settings came with the save")
	check(p.get("imported", {}).get("from_version") == "0.41", "the profile notes where it came from")
	var sum = SaveTransfer.summary(r["bundle"])
	check(sum["champions"] == 1 and sum["wins"] == 9 and sum["run"] == "base:adv_1" and sum["packs"] == ["beyond"], "the summary shown before import: %s" % str(sum))
	var run = b.load_run("default")
	check(run != null and run["adventure"] == "base:adv_1" and run["gold"] == 12, "the adventure in progress came over")
	check(b._read(b._path("default_matches"))["matches"].size() == 1, "match history came over")
	check(b._read(b._path("default_runs"))["runs"].size() == 1, "run history came over")
	var backup = done["backup"]
	check(FileAccess.file_exists(backup.path_join("default.json")) and FileAccess.file_exists(backup.path_join("default_run.json")),
		"this device's files were backed up first")
	check(SaveTransfer.backup_time(backup, "default") == 1765000100, "the backup folder knows when it was made")
	# without keep_device_settings the other device's display settings come too
	var c = _device_b()
	SaveTransfer.apply(c, "default", r["bundle"], false, 1765000200)
	check(c.load_profile("default")["settings"]["window_mode"] == "windowed", "settings can come over whole")
	completed = true

func test_undo_puts_the_old_progress_back():
	var a = _device_a()
	var b = _device_b()
	var r = SaveTransfer.read(SaveTransfer.to_text(SaveTransfer.bundle(a, "default", "0.41")))
	SaveTransfer.apply(b, "default", r["bundle"], true, 1765000100)
	var all = SaveTransfer.backups(b, "default")
	check(all.size() == 1, "one backup listed")
	check(SaveTransfer.restore(b, "default", all[0]), "restore works")
	var p = b.load_profile("default")
	check(p["champions"].has("base:tamsin") and not p["champions"].has("base:kael"), "old champions are back")
	check(b.load_run("default")["adventure"] == "base:adv_2", "old adventure is back")
	check(not FileAccess.file_exists(b._path("default_matches")), "files the old device did not have are gone again")
	check(SaveTransfer.backups(b, "default").is_empty(), "the used backup is removed")
	completed = true

func test_import_without_a_run_ends_the_local_run_and_backups_are_capped():
	var a = _fresh("user://test_transfer_a")
	a.save("default", a.new_profile("default"))
	var r = SaveTransfer.read(SaveTransfer.to_text(SaveTransfer.bundle(a, "default", "0.41")))
	check(r["ok"] and r["bundle"]["run"] == null and r["bundle"]["matches"] == null, "a profile without a run or history exports")
	var b = _device_b()
	for i in range(SaveTransfer.KEEP_BACKUPS + 2):
		check(SaveTransfer.apply(b, "default", r["bundle"], true, 1765000000 + i)["ok"], "import %d" % i)
	check(b.load_run("default") == null, "the local adventure is replaced by none")
	var all = SaveTransfer.backups(b, "default")
	check(all.size() == SaveTransfer.KEEP_BACKUPS, "only the newest %d backups are kept (%d)" % [SaveTransfer.KEEP_BACKUPS, all.size()])
	check(SaveTransfer.backup_time(all[0], "default") == 1765000000 + SaveTransfer.KEEP_BACKUPS + 1, "newest first")
	completed = true

func test_codes_round_trip_even_when_wrapped():
	var a = _device_a()
	var code = SaveTransfer.to_code(SaveTransfer.bundle(a, "default", "0.41"))
	check(code.begins_with(SaveTransfer.CODE_PREFIX), "codes carry their prefix")
	var r = SaveTransfer.read(code)
	check(r["ok"] and r["bundle"]["profile"]["currencies"]["stardust"] == 340, "a code reads back")
	var wrapped = ""
	for i in range(0, code.length(), 60):
		wrapped += code.substr(i, 60) + "\n "
	check(SaveTransfer.read("  " + wrapped)["ok"], "a code broken over lines by a chat app still reads")
	var cut = SaveTransfer.read(code.substr(0, code.length() / 2))
	check(not cut["ok"] and cut["error"].contains("incomplete"), "half a code is refused: " + cut.get("error", ""))
	completed = true

func test_bad_and_newer_saves_are_refused():
	var a = _device_a()
	var good = SaveTransfer.bundle(a, "default", "0.41")
	check(not SaveTransfer.read("")["ok"], "empty")
	check(not SaveTransfer.read("hello")["ok"], "not JSON")
	check(not SaveTransfer.read("[1, 2]")["ok"], "not a save")
	check(not SaveTransfer.read(JSON.stringify({"format": "something-else"}))["ok"], "another format")
	check(not SaveTransfer.read(SaveTransfer.to_text(good).substr(0, 300))["ok"], "a file cut short")
	var cases = {
		"newer format": func(b): b["format_version"] = SaveTransfer.FORMAT_VERSION + 1,
		"newer profile": func(b): b["profile"]["save_version"] = SaveSystem.VERSION + 1,
		"no profile": func(b): b.erase("profile"),
		"champions not a dict": func(b): b["profile"]["champions"] = "lots",
		"a champion not a dict": func(b): b["profile"]["champions"]["base:kael"] = 5,
		"currency not a number": func(b): b["profile"]["currencies"]["stardust"] = "many",
		"wins not a number": func(b): b["profile"]["wins"] = [],
		"treasury not a list": func(b): b["profile"]["treasury"] = {},
		"adventure records broken": func(b): b["profile"]["adventures"] = {"completed": "x"},
		"run of unknown status": func(b): b["run"]["status"] = "teleported",
		"run deck not ids": func(b): b["run"]["deck"] = [1, 2],
		"run from a newer game": func(b): b["run"]["save_version"] = SaveSystem.RUN_VERSION + 1,
		"run not a dict": func(b): b["run"] = "x",
		"history entries broken": func(b): b["matches"]["matches"] = [3],
		"history not a list": func(b): b["runs"]["runs"] = {},
	}
	for label in cases:
		var b = good.duplicate(true)
		cases[label].call(b)
		var r = SaveTransfer.read(JSON.stringify(b))
		check(not r["ok"] and r.get("error", "") != "", "refused: %s" % label)
	var newer = good.duplicate(true)
	newer["profile"]["save_version"] = SaveSystem.VERSION + 1
	newer["game_version"] = "9.9"
	check(SaveTransfer.read(JSON.stringify(newer))["error"].contains("Update this copy"), "newer saves ask for an update")
	completed = true

func test_old_saves_are_migrated_and_sandbox_saves_stay_in_the_sandbox():
	var old = {"format": "realmsworn-save", "format_version": 1, "profile": {"save_version": 2, "name": "default", "wins": 3.0}}
	var r = SaveTransfer.read(JSON.stringify(old))
	check(r["ok"], "an old profile version imports")
	var p = r["bundle"]["profile"]
	check(p["save_version"] == SaveSystem.VERSION and typeof(p["currencies"]) == TYPE_DICTIONARY and p["wins"] == 3,
		"it is migrated to this game's save version")
	var sand = old.duplicate(true)
	sand["sandbox"] = true
	var b = _device_b()
	var s = SaveTransfer.read(JSON.stringify(sand))
	check(s["ok"] and s["bundle"]["sandbox"], "sandbox saves read")
	var refused = SaveTransfer.apply(b, "default", s["bundle"])
	check(not refused["ok"] and SaveTransfer.backups(b, "default").is_empty(), "a sandbox save never replaces normal progress")
	check(b.load_profile("default")["champions"].has("base:tamsin"), "normal progress untouched")
	check(SaveTransfer.apply(b, "sandbox", s["bundle"], true, 1765000000)["ok"] and b.load_profile("sandbox")["sandbox"], "it imports into the sandbox")
	check(SaveTransfer.missing_packs({"packs": ["beyond", "astra_x"]}, ["beyond"]) == ["astra_x"], "packs the save needs are listed")
	completed = true

func test_settings_saves_tab_exports_imports_and_undoes():
	var ui = make_ui(5)
	ui.show_menu()
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("saves")
	check(ui.screen == "settings", "the Saves tab opens")
	var st = ui.menus.settings_screen
	var tab = st.saves_tab()
	check(ui.screen_root.find_child("SaveExportFile", true, false) != null and ui.screen_root.find_child("SaveImportCode", true, false) != null, "export and import buttons show")
	DirAccess.make_dir_recursive_absolute("user://test_transfer_ui")
	var path = "user://test_transfer_ui/save.json"
	ui.profile["currencies"]["stardust"] = 777
	check(tab.export_to(path), "export to a file: " + tab.note)
	ui.profile["currencies"]["stardust"] = 1
	ui.save_profile()
	check(tab.import_file(path), "the file is offered for import: " + tab.note)
	st.show()
	check(ui.screen_root.find_child("ImportConfirm", true, false) != null, "it asks before replacing anything")
	check(ui.profile["currencies"]["stardust"] == 1, "nothing changes until the player says yes")
	check(tab.confirm_import(), "import: " + tab.note)
	check(ui.profile["currencies"]["stardust"] == 777, "the imported profile is the one in use")
	check(ui.screen_root.find_child("SaveUndoImport", true, false) != null, "Undo last import shows")
	check(tab.undo_import(), "undo: " + tab.note)
	check(ui.profile["currencies"]["stardust"] == 1, "undo puts the old profile back in use")
	tab.paste_code("RWSAVE1.not-a-real-code")
	check(tab.pending == null and tab.note_bad, "a broken code is refused with a message")
	var code = tab.copy_code()
	tab.paste_code(code)
	check(tab.pending != null, "a copied code is offered for import")
	tab.cancel_import()
	check(tab.pending == null and ui.profile["currencies"]["stardust"] == 1, "cancel changes nothing")
	for b in SaveTransfer.backups(ui.saves, ui.PROFILE):
		Updater.remove_tree(b)
	Updater.remove_tree("user://test_transfer_ui")
	ui.free()
	completed = true
