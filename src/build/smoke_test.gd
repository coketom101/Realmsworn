extends RefCounted
# Checks an exported build from the inside: run the game with `-- --smoke-test` (add --headless to skip the window).
# main._ready builds the menu as usual, then calls run(main), which checks that base content and bundled packs
# loaded from the PCK, art is found, saves and packs can be written to user://, and a short bot battle plays.
# Each check prints "SMOKE <name>: ok|FAIL <detail>"; the last line is "SMOKE RESULT: <n> passed, <m> failed"
# and the exit code is the number of failures. The test files it writes go to user://smoke_test and are removed.
const BatchSim = preload("res://src/sim/batch_sim.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
const PcArt = preload("res://src/content/pc_art.gd")

const ARG = "--smoke-test"
const TEMP = "user://smoke_test"

var lines = []
var failures = 0

static func wanted():
	return Array(OS.get_cmdline_user_args()).has(ARG)

func check(name, ok, detail = ""):
	if not ok:
		failures += 1
	var line = "SMOKE %s: %s%s" % [name, "ok" if ok else "FAIL", (" " + str(detail)) if detail != "" else ""]
	lines.append(line)
	print(line)

func run(main):
	print("SMOKE version %s, Godot %s, %s, exported: %s" % [main.VERSION, Engine.get_version_info()["string"],
		OS.get_name(), not OS.has_feature("editor")])
	print("SMOKE executable: " + OS.get_executable_path())
	print("SMOKE user data: " + OS.get_user_data_dir())
	print("SMOKE update kind: " + load("res://src/update/updater.gd").install_kind())   # windows_zip, store, android or none
	var db = main.db
	check("base content", db != null and db.cards.size() > 100 and db.champions.size() > 10,
		"%d cards, %d champions, %d adventures" % [db.cards.size(), db.champions.size(), db.adventures.size()] if db != null else "no database")
	check("content problems", main.content_problems == null or main.content_problems.is_empty(), str(main.content_problems))
	var bundled = main.packs.bundled_ids() if main.packs != null else []
	var pack_cards = 0
	if db != null:
		for id in db.cards:
			if str(id).begins_with("astra_"):
				pack_cards += 1
	check("bundled packs", bundled.size() >= 3 and pack_cards > 0, "%s, %d cards" % [bundled, pack_cards])
	check("tutorials", Tutorial.lessons().size() > 0, "%d lessons" % Tutorial.lessons().size())
	_check_art(db)
	_check_audio(main)
	_check_saves(main)
	_check_packs(main)
	_check_battle(db)
	_remove_tree(TEMP)
	print("SMOKE RESULT: %d passed, %d failed" % [lines.size() - failures, failures])
	return failures

func _check_art(db):
	ArtFolder.reset()
	# A phone build without its art pack (src/content/art_pack.gd) only has the keyword icons: drawn art is right there.
	if ArtPack.status() == "missing":
		check("art pictures", ArtFolder.keyword_icon("barrier") != "", "phone art pack not installed; keyword icons only")
		return
	# A Windows zip build (src/content/pc_art.gd) ships only the keyword icons and an index of the card art download.
	if PcArt.split():
		var want = PcArt.index_files()
		check("pc art index", want.size() > 300 and want.size() == int(PcArt.manifest().get("count", -1)),
			"%d pictures in the index of %s" % [want.size(), PcArt.file_name()])
		var status = PcArt.status()
		if status == "missing":
			check("art pictures", ArtFolder.keyword_icon("barrier") != "", "PC art not installed; keyword icons only")
			return
		# pictures beside the game (the download unzipped there): every one must match the index byte for byte,
		# or updates would fetch them again
		var have = PcArt.scan(PcArt.target_dir(), want)
		check("pc art matches", have.size() == want.size(), "PC art %s, %d of %d pictures match the index in %s" % [
			status, have.size(), want.size(), PcArt.target_dir()])
	var counts = ArtFolder.count()
	var total = 0
	for k in counts:
		total += counts[k]
	check("art complete", PcArt.short_of().is_empty(), "missing beside the game: %s" % [PcArt.short_of()])
	var path = db.art_file("base:brute") if db != null else ""
	var tex = CardWidget.texture(path)
	check("art pictures", total > 300, "%d found in %s" % [total, ArtFolder.main_folder()])
	check("art loads", tex is Texture2D and tex.get_width() > 0, path)
	var small = CardWidget.card_texture(path, 140)
	check("card picture draws", small != null and small.get_width() > 0, "%s small copy" % path)
	# A bundled pack picture comes through Godot's importer (inside the PCK).
	var pack_tex = null
	if db != null:
		for id in db.art_files:
			if str(id).begins_with("astra_"):
				pack_tex = CardWidget.texture(db.art_files[id])
				break
	check("pack art loads", pack_tex != null)

# Music tracks and sound effects are imported .ogg files inside the PCK. A phone build without its music pack
# (src/content/music_pack.gd) has only the core tracks: those must load and cover the menu.
func _check_audio(main):
	var ids = main.db.music.keys() if main.db != null else []
	if main.music_lib != null:   # tracks another track replaces never play (the Windows build leaves them out)
		ids = ids.filter(func(id): return not main.music_lib.retired.has(id))
	if main.music_lib != null and main.MusicPack.status() == "missing":
		ids = ids.filter(func(id): return main.music_lib.available(id))
		check("core music", main.music_lib.track_for({"slot": "menu"}) != "", "music pack not installed; %d core tracks" % ids.size())
	var loaded = 0
	for id in ids:
		if main.music_lib != null and main.music_lib.stream(id) != null:
			loaded += 1
	check("music loads", ids.size() > 0 and loaded == ids.size(), "%d of %d tracks" % [loaded, ids.size()])
	var files = main.sound.files_for("click") if main.sound != null else []
	var sfx = main.sound.stream_for("click") if main.sound != null else null
	check("sound effects load", files.size() > 0 and sfx is AudioStreamOggVorbis, "%d files for click" % files.size())
	# The PC build (tools/windows/pc_audio.py) keeps the keyword/region/champion sounds in its music pack: they must
	# be missing without it (so the zip really is smaller) and load with it.
	if main.MusicPack.split() and main.MusicPack.sounds() and main.sound != null:
		var status = main.MusicPack.status()
		var named = []
		for f in main.sound.ai_files_for("kw:deep") + main.sound.ai_files_for("theme:frostmere"):
			named.append(ResourceLoader.exists("res://assets/sfx/" + str(f)))
		var want_here = status == "ready"
		check("pack sounds", named.size() > 0 and named.all(func(x): return x == want_here),
			"music pack %s, %d of %d keyword/region sounds here" % [status, named.count(true), named.size()])
	elif not main.MusicPack.split() and main.sound != null:
		# everything inside the build (the PC default since 2026-12-09): the keyword/region sounds are in the .pck
		var named = []
		for f in main.sound.ai_files_for("kw:deep") + main.sound.ai_files_for("theme:frostmere"):
			named.append(ResourceLoader.exists("res://assets/sfx/" + str(f)))
		check("inside sounds", named.size() > 0 and named.all(func(x): return x),
			"%d of %d keyword/region sounds in the build" % [named.count(true), named.size()])

func _check_saves(main):
	var path = ProjectSettings.globalize_path(main.save_root)
	check("profile saved", FileAccess.file_exists("%s/%s.json" % [main.save_root, main.PROFILE.validate_filename()]), path)
	var saves = SaveSystem.new(TEMP + "/profiles")
	var p = saves.new_profile("smoke")
	p["wins"] = 7
	var wrote = saves.save("smoke", p)
	saves.save("smoke", p)
	var back = saves.load_profile("smoke")
	check("save round trip", wrote and back != null and int(back["wins"]) == 7 and FileAccess.file_exists(TEMP + "/profiles/smoke.json.bak"))

func _check_packs(main):
	var bundled = main.packs.bundled_ids() if main.packs != null else []
	if bundled.is_empty():
		check("pack export and import", false, "no bundled pack to copy")
		return
	var mgr = PackManager.new(TEMP + "/packs", main.bundled_packs_root)
	var file = TEMP + "/exports/%s.json" % bundled[0]
	mgr.export_pack(bundled[0], file)
	var other = PackManager.new(TEMP + "/packs_b", "")
	var r = other.import_pack(file)
	check("pack export and import", r["ok"] and other.pack_ids().has(bundled[0]), r["error"])

func _check_battle(db):
	var sim = BatchSim.new(db)
	sim.add_matchup({"deck": "base:deck_veyra", "level": "normal", "style": "aggressive"},
		{"deck": "base:deck_kael", "level": "normal", "style": "midrange"}, 1, 7)
	sim.run_all()
	var r = sim.matchups[0]["results"]
	check("bot battle", r.size() == 1 and int(r[0]["rounds"]) > 0, ("winner %d after %d rounds" % [r[0]["winner"], r[0]["rounds"]]) if r.size() == 1 else "no result")

static func _remove_tree(dir):
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_remove_tree(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
