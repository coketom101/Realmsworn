extends "res://tests/suite.gd"
# Phone card art as a separate download (src/content/art_pack.gd, src/ui/art_download.gd, the main menu's card art
# panel). Real packs come from tools/android/make_art_pack.gd; these tests build a tiny one with PCKPacker.
const ArtPack = preload("res://src/content/art_pack.gd")
const ArtDownload = preload("res://src/ui/art_download.gd")

const ROOT = "user://art_pack_test"

func _setup(name) -> Dictionary:
	var dir = ROOT.path_join(name)
	DirAccess.make_dir_recursive_absolute(dir.path_join("store"))
	ArtPack.folder = dir.path_join("store")
	ArtPack.manifest_path = dir.path_join("manifest.json")
	ArtPack.reread()
	return {"dir": dir}

func _teardown():
	ArtPack.folder = "user://"
	ArtPack.manifest_path = ArtPack.MANIFEST
	ArtPack.reread()
	_remove_tree(ROOT)

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

# A pack holding res://art_pack_test/<name>.txt; returns its path.
func _make_pack(dir, name, text) -> String:
	var src = dir.path_join(name + ".txt")
	var f = FileAccess.open(src, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var out = dir.path_join(name + ".pck")
	var pck = PCKPacker.new()
	pck.pck_start(out)
	pck.add_file("res://art_pack_test/%s.txt" % name, ProjectSettings.globalize_path(src))
	pck.flush()
	return out

func _write_manifest(path, pck, art_id):
	var bytes = FileAccess.get_file_as_bytes(pck)
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var m = {"art_id": art_id, "sha256": ctx.finish().hex_encode(), "bytes": bytes.size(), "file": "realmsworn-9.9-phone-art.pck",
		"version": "9.9", "url": "https://example.invalid/v9.9/realmsworn-9.9-phone-art.pck"}
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()
	ArtPack.reread()

func test_desktop_builds_have_the_art_inside():
	_setup("inside")
	check(ArtPack.status() == "inside" and not ArtPack.split(), "no manifest: the art is in the build")
	check(not ArtPack.mount_installed(), "nothing to mount")
	check(ArtPack.stamp() == "", "thumbnails keep their old names")
	var dl = ArtDownload.new()
	check(not dl.start() and dl.last_error != "", "no download address: the download says so instead of starting")
	dl.free()
	_teardown()
	completed = true

func test_only_the_matching_pack_installs_and_mounts():
	var t = _setup("install")
	var good = _make_pack(t["dir"], "good", "pictures")
	var other = _make_pack(t["dir"], "other", "something else entirely")
	_write_manifest(ArtPack.manifest_path, good, "art1")
	check(ArtPack.split() and ArtPack.status() == "missing", "a split build without the pack: missing")
	check(ArtPack.size_text() == "1 MB", "a tiny pack still reads as 1 MB")
	var bad = ArtPack.install(other)
	check(not bad["ok"] and "9.9" in bad["error"], "a different file is refused: " + str(bad["error"]))
	check(ArtPack.status() == "missing", "and nothing was installed")
	check(DirAccess.get_files_at(ArtPack.folder).is_empty(), "no half-written file is left behind")
	check(not ArtPack.install(t["dir"].path_join("nope.pck"))["ok"], "a missing file is refused")
	var done = ArtPack.install(good)
	check(done["ok"], "the build's own pack installs: " + str(done["error"]))
	check(ArtPack.status() == "ready", "ready after installing")
	check(FileAccess.file_exists(good), "installing from a file keeps that file")
	check(FileAccess.get_file_as_string("res://art_pack_test/good.txt") == "pictures", "the pack's files are under res://")
	check(ArtPack.record().get("art_id", "") == "art1" and ArtPack.stamp() == "art1", "the record names the art")
	_teardown()
	completed = true

func test_an_update_keeps_the_old_pack_and_offers_the_new_one():
	var t = _setup("update")
	var first = _make_pack(t["dir"], "first", "old pictures")
	_write_manifest(ArtPack.manifest_path, first, "art_old")
	check(ArtPack.install(first)["ok"], "the first pack installs")
	var old_file = ArtPack.installed_file()
	# the next APK expects other art
	var second = _make_pack(t["dir"], "second", "new pictures")
	_write_manifest(ArtPack.manifest_path, second, "art_new")
	check(ArtPack.status() == "outdated", "an older pack is outdated")
	# start-up keeps using it and throws away leftovers
	var junk = ArtPack.folder.path_join(ArtPack.PREFIX + "download.part")
	var f = FileAccess.open(junk, FileAccess.WRITE)
	f.store_string("half a download")
	f.close()
	ArtPack.mounted = ""
	check(ArtPack.mount_installed(), "the old pack is still mounted at start-up")
	check(not FileAccess.file_exists(junk), "a half-finished download is cleared away")
	check(FileAccess.file_exists(old_file), "the old pack stays until the new one is in")
	# the downloader installs a finished download and removes it
	var dl_file = ArtPack.folder.path_join(ArtPack.PREFIX + "download.part")
	DirAccess.copy_absolute(second, dl_file)
	var done = ArtPack.install(dl_file, true)
	check(done["ok"], "the new pack installs: " + str(done["error"]))
	check(not FileAccess.file_exists(dl_file), "the finished download is moved, not copied")
	check(ArtPack.status() == "ready" and ArtPack.installed_file() != old_file, "the new pack is in its own file")
	check(FileAccess.get_file_as_string("res://art_pack_test/second.txt") == "new pictures", "its files are readable")
	ArtPack.mounted = ""
	ArtPack.mount_installed()
	check(not FileAccess.file_exists(old_file), "the old pack is removed at the next start")
	_teardown()
	completed = true

func test_a_stopped_download_goes_on():
	var t = _setup("resume")
	var whole = _make_pack(t["dir"], "whole", "all of it")
	_write_manifest(ArtPack.manifest_path, whole, "art_whole")
	var bytes = FileAccess.get_file_as_bytes(whole)
	var dl = ArtDownload.new()
	var put = func(path, part):
		var f = FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(part)
		f.close()
	check(dl.gather() == 0, "nothing yet")
	put.call(dl.temp_file(), bytes.slice(0, 40))
	ArtPack.mounted = ""
	ArtPack.mount_installed()
	check(FileAccess.file_exists(dl.temp_file()), "a stopped download of this pack stays at start-up")
	put.call(dl.temp_file(40), bytes.slice(40, 90))
	put.call(dl.temp_file(7), bytes.slice(0, 5))
	check(dl.gather() == 90, "the next piece is added")
	check(dl._pieces().size() == 1 and dl.gather() == 90, "one piece is left, asking again changes nothing")
	put.call(dl.temp_file(90), bytes.slice(90))
	check(dl.gather() == bytes.size(), "whole")
	var done = ArtPack.install(dl.temp_file(), true)
	check(done["ok"] and ArtPack.status() == "ready", "and it is the right pack: " + str(done["error"]))
	put.call(dl.temp_file(), bytes.slice(0, 40))
	_write_manifest(ArtPack.manifest_path, _make_pack(t["dir"], "later", "another pack"), "art_later")
	ArtPack.mounted = ""
	ArtPack.mount_installed()
	check(dl._pieces().is_empty() and DirAccess.get_files_at(ArtPack.folder).size() == Array(DirAccess.get_files_at(ArtPack.folder)).filter(func(f): return not f.ends_with(".part")).size(), "pieces of another version's pack go")
	dl.free()
	_teardown()
	completed = true

func test_download_errors_are_explained():
	check("internet" in ArtDownload._why(HTTPRequest.RESULT_CANT_CONNECT, 0), "offline")
	check("file" in ArtDownload._why(HTTPRequest.RESULT_SUCCESS, 404), "not on the release page")
	check("full" in ArtDownload._why(HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR, 0), "storage full")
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

func test_main_menu_offers_the_art_until_later():
	var t = _setup("menu")
	var pck = _make_pack(t["dir"], "menu", "x")
	_write_manifest(ArtPack.manifest_path, pck, "art_menu")
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_art_pack_menu"
	ui.packs_root = "user://test_art_pack_menu_packs"
	ui._ready()
	ui.show_menu()
	var offer = _find(ui.screen_root, "ArtOffer")
	check(offer != null, "a phone without the art is offered it on the main menu")
	check(_find(offer, "ArtDownload") != null and _find(offer, "ArtFromFile") != null, "download and install-from-file")
	var dl = _find(offer, "ArtDownload")
	check(dl != null and "1 MB" in dl.text, "the button names the size")
	ui.install_art_file(pck)
	check(ArtPack.status() == "ready" and _find(ui.screen_root, "ArtOffer") == null, "installing from a file closes the offer")
	check(ui.message == "Card art installed.", "and says so")
	_write_manifest(ArtPack.manifest_path, _make_pack(t["dir"], "menu2", "y"), "art_menu2")
	ui.show_menu()
	check(_find(ui.screen_root, "ArtOffer") != null, "a newer pack is offered again")
	_find(ui.screen_root, "ArtLater").pressed.emit()
	check(_find(ui.screen_root, "ArtOffer") == null, "Later hides it")
	ui.free()
	_teardown()
	_remove_tree("user://test_art_pack_menu")
	_remove_tree("user://test_art_pack_menu_packs")
	completed = true
