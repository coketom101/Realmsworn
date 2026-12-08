extends "res://tests/suite.gd"
# PC music and sounds as a separate download (2026-12-08, tools/windows/pc_audio.py): the Windows build's
# res://music_pack.json says "sounds" and "auto_update"; the pack also holds the keyword/region/champion sounds,
# installs itself from a file beside the .exe, and is fetched without asking after an update. The phone side is in
# music_pack.gd; these tests build tiny packs with PCKPacker that remap to a track Godot already imported.
const MusicPack = preload("res://src/content/music_pack.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
const Sound = preload("res://src/ui/sound.gd")

const ROOT = "user://pc_audio_pack_test"
const CORE = "res://assets/music/core/menu_main.ogg"

func _setup(name) -> String:
	var dir = ROOT.path_join(name)
	DirAccess.make_dir_recursive_absolute(dir.path_join("store"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("game"))
	MusicPack.folder = dir.path_join("store")
	MusicPack.manifest_path = dir.path_join("manifest.json")
	MusicPack.beside_dir = dir.path_join("game")
	MusicPack.reread()
	return dir

func _teardown():
	MusicPack.folder = "user://"
	MusicPack.manifest_path = MusicPack.MANIFEST
	MusicPack.beside_dir = ""
	MusicPack.mounted = ""
	MusicPack.reread()
	_remove_tree(ROOT)

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

# A pack holding the .import file of each res:// path in `paths`, remapped to the core menu track's imported stream.
func _make_pack(dir, name, paths) -> String:
	var core_import = FileAccess.get_file_as_string(CORE + ".import").replace('uid="', 'olduid="')
	var out = dir.path_join(name + ".pck")
	var pck = PCKPacker.new()
	pck.pck_start(out)
	var i = 0
	for p in paths:
		var src = dir.path_join("%s_%d.import" % [name, i])
		var f = FileAccess.open(src, FileAccess.WRITE)
		f.store_string(core_import)
		f.close()
		pck.add_file(p + ".import", ProjectSettings.globalize_path(src))
		i += 1
	pck.flush()
	return out

# The manifest tools/windows/pc_audio.py writes for the Windows build.
func _write_manifest(pck, music_id, version = "9.9"):
	var bytes = FileAccess.get_file_as_bytes(pck)
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var name = "realmsworn-%s-pc-audio.pck" % version
	var m = {"music_id": music_id, "sha256": ctx.finish().hex_encode(), "bytes": bytes.size(), "file": name,
		"version": version, "url": "https://example.invalid/v%s/%s" % [version, name], "sounds": true, "auto_update": true}
	var f = FileAccess.open(MusicPack.manifest_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()
	MusicPack.reread()

func _find(node, name) -> Variant:
	if node.is_queued_for_deletion():
		return null
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_pc_fetches_the_pack_itself_only_after_an_update():
	var auto = load("res://src/ui/main.gd")._auto_music_download
	check(auto.call("outdated", true, "2.6", "2.6"), "an update brought newer audio: fetch it")
	check(auto.call("missing", true, "2.5", "2.6"), "coming from a version that had all the audio inside: fetch it")
	check(not auto.call("missing", true, "", "2.6"), "a fresh install is only offered it")
	check(not auto.call("missing", true, "2.6", "2.6"), "the same version again (the player cancelled): only offered")
	check(not auto.call("ready", true, "2.5", "2.6") and not auto.call("inside", true, "2.5", "2.6"), "nothing to fetch")
	check(not auto.call("outdated", false, "2.5", "2.6"), "phones (no auto_update) are only offered newer music")
	completed = true

func test_a_pack_beside_the_game_installs_at_start_up():
	var dir = _setup("beside")
	var pck = _make_pack(dir, "audio1", ["res://assets/music/zz_pc_test/one.ogg"])
	_write_manifest(pck, "pc1")
	check(MusicPack.sounds() and MusicPack.auto_update(), "the PC manifest says sounds and auto_update")
	check(MusicPack.status() == "missing" and MusicPack.beside_file() == "", "nothing beside the game yet")
	# a file of the right name but the wrong size is left alone
	var f = FileAccess.open(MusicPack.beside_dir.path_join(MusicPack.file_name()), FileAccess.WRITE)
	f.store_string("not a pack")
	f.close()
	check(MusicPack.beside_file() == "" and not MusicPack.mount_installed(), "a wrong file is ignored")
	DirAccess.copy_absolute(pck, MusicPack.beside_dir.path_join(MusicPack.file_name()))
	check(MusicPack.beside_file() != "", "the release's pack beside the game is found")
	check(MusicPack.mount_installed(), "and installed and mounted at start-up")
	check(MusicPack.status() == "ready" and ResourceLoader.exists("res://assets/music/zz_pc_test/one.ogg"), "ready: its track loads")
	check(FileAccess.file_exists(MusicPack.installed_file()), "copied into the save folder (the game folder may be read-only)")
	_teardown()
	completed = true

func test_pack_sounds_play_once_the_pack_is_in():
	var dir = _setup("sounds")
	var file = "ai/zz_pc_test_kw.ogg"
	var pck = _make_pack(dir, "audio_sfx", ["res://assets/sfx/" + file])
	_write_manifest(pck, "pc_sfx")
	var sound = Sound.new()
	sound.files_for("click")   # loads the sound lists
	sound._ai_files["kw:zz_pc_test"] = [file]
	var before = sound.stream_for("kw:zz_pc_test")
	check(not (before is AudioStreamOggVorbis), "without the pack the keyword sound is its made-in-code version")
	check(MusicPack.install(pck)["ok"], "the pack installs")
	check(sound.stream_for("kw:zz_pc_test") is AudioStreamOggVorbis, "then the pack's file plays (no stale cache)")
	sound.free()
	_teardown()
	completed = true

func test_main_menu_names_music_and_sounds_on_pc():
	var dir = _setup("menu")
	_write_manifest(_make_pack(dir, "audio_menu", ["res://assets/music/zz_pc_test/menu.ogg"]), "pc_menu")
	ArtPack.manifest_path = dir.path_join("no_art_manifest.json")   # PC builds have their art inside
	ArtPack.reread()
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_pc_audio_menu"
	ui.packs_root = "user://test_pc_audio_menu_packs"
	ui._ready()
	ui.show_menu()
	var offer = _find(ui.screen_root, "MusicOffer")
	check(offer != null, "the main menu offers the pack")
	var words = []
	for l in offer.find_children("*", "Label", true, false):
		words.append(l.text)
	check("MUSIC & SOUNDS" in words, "titled for music and sounds: %s" % str(words))
	check(words.any(func(w): return "keyword, region and champion sounds" in w and "game download" in w), "PC words, not phone words")
	check(_find(offer, "MusicDownload") != null and _find(offer, "MusicFromFile") != null, "download and install from file")
	ui.free()
	ArtPack.manifest_path = ArtPack.MANIFEST
	ArtPack.reread()
	_teardown()
	_remove_tree("user://test_pc_audio_menu")
	_remove_tree("user://test_pc_audio_menu_packs")
	completed = true
