extends "res://tests/suite.gd"
# Phone music as a separate download (src/content/music_pack.gd, shared logic src/content/phone_pack.gd, the main
# menu's music panel). Real packs come from tools/android/make_art_pack.gd with the music root; these tests build a
# tiny one with PCKPacker that holds one track's .import file, pointing at a track Godot already imported.
const MusicPack = preload("res://src/content/music_pack.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")

const ROOT = "user://music_pack_test"
const CORE = "res://assets/music/core/menu_main.ogg"

func _setup(name) -> Dictionary:
	var dir = ROOT.path_join(name)
	DirAccess.make_dir_recursive_absolute(dir.path_join("store"))
	MusicPack.folder = dir.path_join("store")
	MusicPack.manifest_path = dir.path_join("manifest.json")
	MusicPack.reread()
	return {"dir": dir}

func _teardown():
	MusicPack.folder = "user://"
	MusicPack.manifest_path = MusicPack.MANIFEST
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

# A pack holding res://assets/music/zz_pack_test/<name>.ogg (its .import file, remapped to the core menu track's
# imported stream, which is all an exported game needs). Returns the pack's path.
func _make_pack(dir, name) -> String:
	var core_import = FileAccess.get_file_as_string(CORE + ".import")
	var src = dir.path_join(name + ".ogg.import")
	var f = FileAccess.open(src, FileAccess.WRITE)
	f.store_string(core_import.replace('uid="', 'olduid="'))
	f.close()
	var out = dir.path_join(name + ".pck")
	var pck = PCKPacker.new()
	pck.pck_start(out)
	pck.add_file("res://assets/music/zz_pack_test/%s.ogg.import" % name, ProjectSettings.globalize_path(src))
	pck.flush()
	return out

func _write_manifest(pck, music_id):
	var bytes = FileAccess.get_file_as_bytes(pck)
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var m = {"music_id": music_id, "sha256": ctx.finish().hex_encode(), "bytes": bytes.size(),
		"file": "realmsworn-9.9-phone-music.pck", "version": "9.9", "url": "https://example.invalid/v9.9/realmsworn-9.9-phone-music.pck"}
	var f = FileAccess.open(MusicPack.manifest_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()
	MusicPack.reread()

func _library(extra_name) -> Variant:
	var fake = CardDB.new()
	fake.music = {
		"t:core": {"id": "t:core", "file": "core/menu_main.ogg", "slots": ["menu", "battle"]},
		"t:extra": {"id": "t:extra", "file": "zz_pack_test/%s.ogg" % extra_name, "slots": ["menu"],
			"regions": ["Frostmere"], "region_slots": ["battle"]},
	}
	return MusicLibrary.new(fake)

func test_desktop_builds_have_all_the_music():
	_setup("inside")
	check(MusicPack.status() == "inside" and not MusicPack.split(), "no manifest: the music is in the build")
	check(not MusicPack.mount_installed(), "nothing to mount")
	var lib = _library("never")
	check(lib.available("t:extra") and lib.pool("menu").size() == 2, "desktop: every track counts, as before")
	_teardown()
	completed = true

func test_core_music_plays_until_the_pack_is_in():
	var t = _setup("phone")
	var pck = _make_pack(t["dir"], "extra1")
	_write_manifest(pck, "music1")
	check(MusicPack.split() and MusicPack.status() == "missing", "a phone build without the pack: missing")
	var lib = _library("extra1")
	check(not ResourceLoader.exists("res://assets/music/zz_pack_test/extra1.ogg"), "the track is not in the build yet")
	check(lib.available("t:core") and not lib.available("t:extra"), "only the core track is here")
	check(lib.pool("menu") == ["t:core"], "the menu pool falls back to the core track")
	check(lib.track_for({"slot": "battle", "region": "Frostmere"}) == "t:core", "region battle music falls back to the core pool")
	check(lib.track_for({"slot": "menu", "node": {"music": "t:extra"}}) == "t:core", "a stop naming a missing track plays its slot")
	check(lib.credits().size() == 1, "credits list what can play")
	var wrong = _make_pack(t["dir"], "other")
	check(not MusicPack.install(wrong)["ok"] and MusicPack.status() == "missing", "another file is refused")
	var done = MusicPack.install(pck)
	check(done["ok"], "the matching pack installs: %s" % done["error"])
	check(MusicPack.status() == "ready" and MusicPack.record().get("music_id", "") == "music1", "ready, and the record names it")
	check(lib.available("t:extra") and lib.pool("menu").size() == 2, "the library sees the new track at once")
	check(lib.stream("t:extra") is AudioStreamOggVorbis, "and it plays from the pack")
	check(lib.track_for({"slot": "battle", "region": "Frostmere"}) == "t:extra", "region battle music is back")
	# an update with new music: the old pack stays in use until the new one is installed
	var pck2 = _make_pack(t["dir"], "extra2")
	_write_manifest(pck2, "music2")
	check(MusicPack.status() == "outdated", "an older pack is outdated")
	var old_file = MusicPack.installed_file()
	MusicPack.mounted = ""
	check(MusicPack.mount_installed(), "the old pack is still mounted at start-up")
	check(MusicPack.install(pck2)["ok"] and MusicPack.status() == "ready", "the new pack installs")
	MusicPack.mounted = ""
	MusicPack.mount_installed()
	check(not FileAccess.file_exists(old_file), "the old pack is removed at the next start")
	_teardown()
	completed = true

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

func test_main_menu_offers_the_music_after_the_art():
	var t = _setup("menu")
	var pck = _make_pack(t["dir"], "menu1")
	_write_manifest(pck, "music_menu")
	# the card art is missing too: it is offered first
	var art_manifest = t["dir"].path_join("art_manifest.json")
	var f = FileAccess.open(art_manifest, FileAccess.WRITE)
	f.store_string(JSON.stringify({"art_id": "a", "sha256": "00", "bytes": 1000, "file": "x.pck", "url": "x", "version": "9.9"}))
	f.close()
	ArtPack.manifest_path = art_manifest
	ArtPack.folder = t["dir"].path_join("store")
	ArtPack.reread()
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_music_pack_menu"
	ui.packs_root = "user://test_music_pack_menu_packs"
	ui._ready()
	ui.show_menu()
	check(_find(ui.screen_root, "ArtOffer") != null and _find(ui.screen_root, "MusicOffer") == null, "card art first, one notice at a time")
	_find(ui.screen_root, "ArtLater").pressed.emit()
	var offer = _find(ui.screen_root, "MusicOffer")
	check(offer != null and _find(ui.screen_root, "ArtOffer") == null, "then the music")
	check(_find(offer, "MusicDownload") != null and "1 MB" in _find(offer, "MusicDownload").text, "a download button with the size")
	check(_find(offer, "MusicFromFile") != null, "and install from file")
	var done = ui.install_music_file(pck)
	check(done["ok"] and MusicPack.status() == "ready", "installing from a file")
	check(ui.message == "Music installed." and _find(ui.screen_root, "MusicOffer") == null, "says so and closes the offer")
	_write_manifest(_make_pack(t["dir"], "menu2"), "music_menu2")
	ui.show_menu()
	check(_find(ui.screen_root, "MusicOffer") != null, "newer music is offered again")
	_find(ui.screen_root, "MusicLater").pressed.emit()
	check(_find(ui.screen_root, "MusicOffer") == null, "Later hides it")
	ui.free()
	ArtPack.folder = "user://"
	ArtPack.manifest_path = ArtPack.MANIFEST
	ArtPack.reread()
	_teardown()
	_remove_tree("user://test_music_pack_menu")
	_remove_tree("user://test_music_pack_menu_packs")
	completed = true

func test_music_download_words():
	var dl = load("res://src/ui/art_download.gd").new()
	dl.pack = MusicPack
	check(dl.temp_file().get_file().begins_with(MusicPack.PREFIX), "its own temporary file")
	check("music" in dl._why(HTTPRequest.RESULT_SUCCESS, 404, MusicPack.WHAT), "names the music when it is not on the page")
	check(dl.installed_text(MusicPack) == "Music installed." and dl.installed_text(ArtPack) == "Card art installed.", "installed messages")
	dl.free()
	completed = true

# Phones without the pack play only assets/music/core (the APK keeps that folder), so it needs a track for every slot.
func test_core_tracks_cover_every_moment():
	var Vocab = load("res://src/content/vocabulary.gd")
	var lib = MusicLibrary.new(db)
	for slot in Vocab.MUSIC_SLOTS:
		var core = lib.pool(slot).filter(func(id): return str(db.music[id].get("file", "")).begins_with("core/"))
		check(not core.is_empty(), "a core track for %s" % slot)
	completed = true
