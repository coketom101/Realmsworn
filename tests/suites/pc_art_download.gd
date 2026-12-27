extends "res://tests/suite.gd"
# PC card art as a separate download with small updates (2026-12-08, src/content/pc_art.gd + src/ui/pc_art_download.gd,
# built by tools/windows/pc_art_pack.py). These tests write a tiny manifest and index for three or four "pictures"
# (a few bytes each), never touch the network, and keep every file under ROOT.
const PcArt = preload("res://src/content/pc_art.gd")
const PcArtDownload = preload("res://src/ui/pc_art_download.gd")
const ArtPack = preload("res://src/content/art_pack.gd")

const ROOT = "user://pc_art_download_test"

func _setup(name) -> String:
	var dir = ROOT.path_join(name)
	DirAccess.make_dir_recursive_absolute(dir.path_join("store"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("art"))
	PcArt.folder = dir.path_join("store")
	PcArt.manifest_path = dir.path_join("pc_art.json")
	PcArt.index_path = dir.path_join("pc_art_index.json")
	PcArt.dir_override = dir.path_join("art")
	PcArt.store_override = false
	PcArt.reread()
	return dir

func _teardown():
	PcArt.folder = "user://"
	PcArt.manifest_path = PcArt.MANIFEST
	PcArt.index_path = PcArt.INDEX
	PcArt.dir_override = ""
	PcArt.store_override = null
	PcArt.reread()
	_remove_tree(ROOT)

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

func _bytes(text) -> PackedByteArray:
	return str(text).to_utf8_buffer()

# Writes the manifest and index of a "zip" whose pictures are laid end to end from offset 100: {rel: text}.
# Returns {"want": index files, "blob": the bytes from offset 0 to the end, as a range answer would cut them}.
func _write_build(dir, pictures: Dictionary, art_id) -> Dictionary:
	var files = {}
	var blob = PackedByteArray()
	blob.resize(100)
	var names = pictures.keys()
	names.sort()
	for rel in names:
		var data = _bytes(pictures[rel])
		files[rel] = [blob.size(), data.size(), PcArt.sha256_bytes(data)]
		blob.append_array(data)
		blob.append_array(_bytes("--gap--"))
	_save(PcArt.manifest_path, {"art_id": art_id, "version": "9.9", "file": "realmsworn-9.9-pc-art.zip",
		"url": "https://example.invalid/realmsworn-9.9-pc-art.zip", "sha256": "x", "bytes": blob.size(), "count": files.size()})
	_save(PcArt.index_path, {"art_id": art_id, "files": files})
	PcArt.reread()
	return {"want": files, "blob": blob}

func _save(path, data):
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func _put(dir, rel, text):
	var path = dir.path_join("art").path_join(rel)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(_bytes(text))
	f.close()

func test_status_follows_the_pictures_and_the_record():
	var dir = _setup("status")
	PcArt.manifest_path = dir.path_join("none.json")
	PcArt.reread()
	check(PcArt.status() == "inside" and not PcArt.split(), "no manifest (phones, tools, the editor): inside")
	var b = _write_build(dir, {"cards/a.webp": "card a", "relics/r.webp": "relic r"}, "art1")
	check(PcArt.split() and PcArt.status() == "missing", "manifest and nothing there: missing")
	PcArt.store_override = true
	check(PcArt.status() == "inside", "Microsoft Store copies carry every picture")
	PcArt.store_override = false
	_put(dir, "cards/a.webp", "card a")
	check(PcArt.status() == "unchecked", "pictures there but no record: unchecked")
	var have = PcArt.scan(PcArt.target_dir(), b["want"])
	check(have.keys() == ["cards/a.webp"], "the scan finds the matching picture only: %s" % str(have.keys()))
	check(not PcArt.finish(PcArt.target_dir(), have, b["want"]), "one picture is still missing")
	check(PcArt.status() == "outdated", "a partial record reads as outdated (the next start fetches the rest)")
	_put(dir, "relics/r.webp", "relic r")
	have["relics/r.webp"] = b["want"]["relics/r.webp"][2]
	check(PcArt.finish(PcArt.target_dir(), have, b["want"]) and PcArt.status() == "ready", "everything there: ready")
	PcArt.reread()
	check(PcArt.status() == "ready", "the record is saved")
	_teardown()
	completed = true

func test_an_update_fetches_only_new_and_changed_pictures():
	var dir = _setup("plan")
	var b1 = _write_build(dir, {"cards/a.webp": "card a", "cards/b.webp": "card b", "relics/r.webp": "relic r"}, "art1")
	for rel in b1["want"]:
		_put(dir, rel, {"cards/a.webp": "card a", "cards/b.webp": "card b", "relics/r.webp": "relic r"}[rel])
	PcArt.finish(PcArt.target_dir(), PcArt.scan(PcArt.target_dir(), b1["want"]), b1["want"])
	var b2 = _write_build(dir, {"cards/a.webp": "card a", "cards/b.webp": "card b, painted again", "cards/c.webp": "card c"}, "art2")
	check(PcArt.status() == "outdated", "a new version's art: outdated")
	var plan = PcArt.fetch_plan(PcArt.record()["files"], b2["want"])
	check(plan["fetch"] == ["cards/b.webp", "cards/c.webp"], "only the changed and the new picture: %s" % str(plan["fetch"]))
	check(plan["remove"] == ["relics/r.webp"], "the one this version dropped goes")
	check(not plan["full"] and PcArt.size_bytes() == plan["fetch_bytes"], "the offer names the small size: %d" % PcArt.size_bytes())
	var all_new = PcArt.fetch_plan({}, b2["want"], 60)   # (a real zip is almost all picture bytes)
	check(all_new["full"], "nothing there: the whole zip")
	_teardown()
	completed = true

func test_ranges_join_neighbouring_pictures():
	var want = {"a": [100, 10, ""], "b": [115, 10, ""], "c": [5000, 10, ""], "d": [100000, 10, ""]}
	var r = PcArt.ranges(["a", "b", "c", "d"], want, 4096)
	check(r.size() == 3, "a and b are close, c is near enough, d is far: %s" % str(r))
	check(r[0]["from"] == 100 and r[0]["to"] == 124 and r[0]["files"] == ["a", "b"], "a range covers both, inclusive end")
	var wide = PcArt.ranges(["a", "b", "c", "d"], want, 4096, 1000)
	check(wide.size() == 3 and wide[1]["files"] == ["c"], "the size cap starts a new range")
	completed = true

func test_pictures_are_checked_before_they_are_written():
	var dir = _setup("write")
	var b = _write_build(dir, {"cards/a.webp": "card a"}, "art1")
	var art = PcArt.target_dir()
	check(not PcArt.write_picture(art, "cards/a.webp", _bytes("card A"), b["want"]), "wrong bytes are refused")
	check(not PcArt.write_picture(art, "cards/zz.webp", _bytes("card a"), b["want"]), "a picture the index doesn't name is refused")
	_put(dir, "cards/a.jpg", "an older build's picture")
	check(PcArt.write_picture(art, "cards/a.webp", _bytes("card a"), b["want"]), "the right bytes are written")
	check(FileAccess.file_exists(art.path_join("cards/a.webp")) and not FileAccess.file_exists(art.path_join("cards/a.jpg")),
		"and the old .jpg of the same name goes, so it can't be found first")
	check(not FileAccess.file_exists(art.path_join("cards/a.webp.part")), "no part file left")
	_teardown()
	completed = true

func test_the_art_zip_installs_from_a_file():
	var dir = _setup("zip")
	var pics = {"cards/a.webp": "card a", "powers/p.webp": "power p"}
	var b = _write_build(dir, pics, "art1")
	var zip_path = dir.path_join("art.zip")
	var zp = ZIPPacker.new()
	zp.open(zip_path)
	for rel in pics:
		zp.start_file("art/" + rel)
		zp.write_file(_bytes(pics[rel]))
		zp.close_file()
	zp.start_file("art/cards/stray.webp")   # not in the index: left out
	zp.write_file(_bytes("stray"))
	zp.close_file()
	zp.close()
	var done = PcArt.install_zip(zip_path, PcArt.target_dir(), b["want"])
	check(done["ok"] and done["files"].size() == 2, "both pictures installed: %s" % str(done))
	check(not FileAccess.file_exists(PcArt.target_dir().path_join("cards/stray.webp")), "the stray entry is not")
	check(PcArt.finish(PcArt.target_dir(), done["files"], b["want"]) and PcArt.status() == "ready", "ready after the install")
	var other = dir.path_join("other.zip")
	zp = ZIPPacker.new()
	zp.open(other)
	zp.start_file("art/cards/a.webp")
	zp.write_file(_bytes("another version's card a"))
	zp.close_file()
	zp.close()
	var bad = PcArt.install_zip(other, PcArt.target_dir(), b["want"])
	check(not bad["ok"] and "9.9" in str(bad["error"]), "another version's zip says which one to get: %s" % str(bad["error"]))
	check(not PcArt.install_zip(dir.path_join("pc_art.json"), PcArt.target_dir(), b["want"])["ok"], "a file that isn't a zip")
	_teardown()
	completed = true

func test_the_download_writes_the_ranges_it_gets():
	var dir = _setup("ranges")
	var old = {"cards/a.webp": "card a", "cards/b.webp": "card b", "relics/r.webp": "relic r"}
	var b1 = _write_build(dir, old, "art1")
	for rel in old:
		_put(dir, rel, old[rel])
	PcArt.finish(PcArt.target_dir(), PcArt.scan(PcArt.target_dir(), b1["want"]), b1["want"])
	var b2 = _write_build(dir, {"cards/a.webp": "card a", "cards/b.webp": "card b, painted again", "cards/c.webp": "card c"}, "art2")
	var dl = PcArtDownload.new()
	dl.sync = true
	var said = []
	dl.finished.connect(func(ok, text): said.append([ok, text]))
	check(dl.start() and dl.busy and dl.phase == "ranges", "an outdated install asks for ranges")
	var queue = dl._queue.duplicate(true)
	check(queue.size() == 1 and queue[0]["files"] == ["cards/b.webp", "cards/c.webp"], "the two pictures sit side by side: one request %s" % str(queue))
	# a damaged answer is retried, not written
	var r = queue[0]
	dl._queue.clear()
	dl.took_range(HTTPRequest.RESULT_SUCCESS, 206, _bytes("short"), r)
	check(dl._queue.size() == 1 and said.is_empty(), "a short answer goes back in the queue")
	dl._queue.clear()
	dl.took_range(HTTPRequest.RESULT_SUCCESS, 206, b2["blob"].slice(r["from"], r["to"] + 1), r)
	dl._done()
	check(said == [[true, "Card art installed."]], "finished: %s" % str(said))
	check(PcArt.status() == "ready", "ready")
	var art = PcArt.target_dir()
	check(FileAccess.get_file_as_string(art.path_join("cards/b.webp")) == "card b, painted again"
		and FileAccess.get_file_as_string(art.path_join("cards/c.webp")) == "card c", "the changed and new pictures are in")
	check(not FileAccess.file_exists(art.path_join("relics/r.webp")), "the dropped picture is gone")
	check(FileAccess.get_file_as_string(art.path_join("cards/a.webp")) == "card a", "the unchanged one stayed")
	dl.free()
	_teardown()
	completed = true

func test_a_server_without_ranges_falls_back_to_the_whole_zip():
	var dir = _setup("fallback")
	var b1 = _write_build(dir, {"cards/a.webp": "card a"}, "art1")
	_put(dir, "cards/a.webp", "card a")
	PcArt.finish(PcArt.target_dir(), PcArt.scan(PcArt.target_dir(), b1["want"]), b1["want"])
	_write_build(dir, {"cards/a.webp": "card a again"}, "art2")
	var dl = PcArtDownload.new()
	dl.sync = true
	check(dl.start() and dl.phase == "ranges", "ranges first")
	var r = dl._queue.pop_front()
	dl.took_range(HTTPRequest.RESULT_SUCCESS, 200, PackedByteArray(), r)
	check(dl._fell_back, "a 200 answer (the whole file) switches to the zip download")
	check(not dl.busy and dl.last_error != "", "outside the scene tree the zip can't start; it says so: %s" % dl.last_error)
	dl.free()
	_teardown()
	completed = true

func test_unchecked_pictures_are_hashed_once_then_recorded():
	var dir = _setup("unchecked")
	var pics = {"cards/a.webp": "card a", "cards/b.webp": "card b"}
	_write_build(dir, pics, "art1")
	for rel in pics:
		_put(dir, rel, pics[rel])
	check(PcArt.status() == "unchecked", "an older version's pictures: unchecked")
	var dl = PcArtDownload.new()
	dl.sync = true
	var said = []
	dl.finished.connect(func(ok, text): said.append(ok))
	dl.start()
	check(said == [true] and PcArt.status() == "ready", "every picture matched: nothing to download, recorded as ready")
	dl.free()
	_teardown()
	completed = true

func test_main_menu_offers_the_pc_art_download():
	var dir = _setup("menu")
	_write_build(dir, {"cards/a.webp": "card a"}, "art1")
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_pc_art_menu"
	ui.packs_root = "user://test_pc_art_menu_packs"
	ui._ready()
	check(ui.art_pack() == PcArt, "a Windows zip build offers the PC art, not the phone pack")
	ui.show_menu()
	var offer = _find(ui.screen_root, "ArtOffer")
	check(offer != null, "the main menu offers the card art")
	var words = []
	if offer != null:
		for l in offer.find_children("*", "Label", true, false):
			words.append(l.text)
	check(words.any(func(w): return "game download stays small" in w), "PC words: %s" % str(words))
	check(ui.menus._pack_words("art").get("ext", "") == "*.zip", "install from file takes the art zip")
	ui.free()
	_teardown()
	_remove_tree("user://test_pc_art_menu")
	_remove_tree("user://test_pc_art_menu_packs")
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

# A build with its pictures inside says so when the folder beside the .exe lacks some, and takes them in when they
# arrive (a game started while Windows is still unpacking).
func test_missing_pictures_are_reported_on_the_home_screen():
	var dir = _setup("short")
	PcArt.counts_path = dir.path_join("art_count.json")
	PcArt.reread()
	check(PcArt.short_of().is_empty(), "a build without the list (phones, tools) never complains")
	_save(PcArt.counts_path, {"cards": 2, "relics": 1})
	DirAccess.make_dir_recursive_absolute(dir.path_join("art/cards"))
	for f in ["a.webp", "a.webp.import", "b.webp.import"]:
		FileAccess.open(dir.path_join("art/cards").path_join(f), FileAccess.WRITE).store_string("x")
	PcArt.reread()
	check(PcArt.short_of() == {"cards": 1, "relics": 1}, "one card and the relic are missing: %s" % PcArt.short_of())
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_pc_art_menu"
	ui.packs_root = "user://test_pc_art_menu_packs"
	ui._ready()
	ui.show_menu()
	var panel = _find(ui.screen_root, "ArtMissing")
	check(panel != null, "the home screen says that pictures are missing")
	if panel != null:
		var words = panel.find_children("*", "Label", true, false).map(func(l): return l.text)
		check(words.any(func(w): return w.begins_with("2 pictures")), "and how many: %s" % str(words))
		FileAccess.open(dir.path_join("art/cards/b.webp"), FileAccess.WRITE).store_string("x")
		_find(panel, "ArtMissingTimer").timeout.emit()
		words = panel.find_children("*", "Label", true, false).map(func(l): return l.text)
		check(words.any(func(w): return w.begins_with("1 pictures")), "it counts again: %s" % str(words))
		_find(panel, "ArtMissingLater").pressed.emit()
		check(_find(ui.screen_root, "ArtMissing") == null, "Later puts it away")
		ui.art_offer_hidden = false
		ui.show_menu()
		DirAccess.make_dir_recursive_absolute(dir.path_join("art/relics"))
		FileAccess.open(dir.path_join("art/relics/c.webp"), FileAccess.WRITE).store_string("x")
		_find(_find(ui.screen_root, "ArtMissing"), "ArtMissingTimer").timeout.emit()
		check(PcArt.short_of().is_empty() and _find(ui.screen_root, "ArtMissing") == null, "all there: the notice goes")
	ui.free()
	PcArt.counts_path = PcArt.COUNTS
	_teardown()
	_remove_tree("user://test_pc_art_menu")
	_remove_tree("user://test_pc_art_menu_packs")
	completed = true
