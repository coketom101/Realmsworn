extends "res://tests/suite.gd"
# In-game updates (src/update/updater.gd rules and file work, update_service.gd, the menu/settings panels).
# No network here: releases are fed in as GitHub's JSON, files are made on disk.
const Updater = preload("res://src/update/updater.gd")
const UpdateService = preload("res://src/update/update_service.gd")

const ROOT = "user://test_updater"

func _fresh() -> String:
	Updater.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ROOT)
	Updater.state_path = ROOT.path_join("update_state.json")
	return ROOT

func _done():
	Updater.remove_tree(ROOT)
	Updater.state_path = "user://update_state.json"

func _write(path, text):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _read(path) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "<missing>"

func _sha(text) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode()

func _github_release(version, extra = {}) -> Dictionary:
	var rel = {"tag_name": "v" + version, "name": "Realmsworn " + version, "draft": false, "prerelease": false,
		"html_url": "https://github.com/coketom101/Realmsworn/releases/tag/v" + version, "body": "## New\n- **Updater** [docs](http://x)\n- More",
		"assets": [
			{"name": "realmsworn-%s-windows.zip" % version, "browser_download_url": "https://example.invalid/w.zip", "size": 500000000},
			{"name": "realmsworn-%s-android.apk" % version, "browser_download_url": "https://example.invalid/a.apk", "size": 55000000},
			{"name": "SHA256SUMS.txt", "browser_download_url": "https://example.invalid/sums", "size": 300}]}
	rel.merge(extra, true)
	return rel

func test_versions_compare_numerically():
	check(Updater.compare_versions("0.38", "0.39") == -1, "0.38 < 0.39")
	check(Updater.compare_versions("v0.39", "0.39") == 0, "a v-tag equals its version")
	check(Updater.compare_versions("0.38.1", "0.38") == 1, "0.38.1 > 0.38")
	check(Updater.compare_versions("0.100", "0.99") == 1, "numbers, not text: 0.100 > 0.99")
	check(Updater.compare_versions("1.0", "0.99") == 1, "1.0 > 0.99")
	check(Updater.is_newer("0.39", "0.38") and not Updater.is_newer("0.38", "0.38") and not Updater.is_newer("0.37", "0.38"), "is_newer")
	completed = true

func test_install_kind_per_build():
	check(Updater.install_kind("C:/Games/Realmsworn/Realmsworn.exe", "Windows", false, false) == "windows_zip", "zip build")
	check(Updater.install_kind("C:/Program Files/WindowsApps/LastBitOfCola.Realmsworn_1.38.0.0_x64__abc/Realmsworn.exe", "Windows", false, false) == "store", "Store install path")
	check(Updater.install_kind("D:/Games/Realmsworn/Realmsworn.exe", "Windows", false, true) == "store", "Store marker file")
	check(Updater.install_kind("/data/app/x/base.apk", "Android", false, false) == "android", "Android")
	check(Updater.install_kind("C:/x/Godot.exe", "Windows", true, false) == "none", "editor never updates")
	check(Updater.install_kind("/home/x/realmsworn.x86_64", "Linux", false, false) == "none", "Linux has no build to update to")
	check(Updater.can_install("windows_zip") and Updater.can_install("android") and not Updater.can_install("store") and not Updater.can_install("none"), "can_install")
	completed = true

func test_release_parsing_assets_and_checksums():
	var rel = Updater.parse_release(_github_release("0.39"))
	check(rel["version"] == "0.39" and rel["tag"] == "v0.39", "version from the tag")
	check(rel["assets"].size() == 3 and rel["assets"]["SHA256SUMS.txt"]["url"] == "https://example.invalid/sums", "assets by name")
	check(Updater.asset_name(rel, "windows_zip") == "realmsworn-0.39-windows.zip", "Windows asset")
	check(Updater.asset_name(rel, "android") == "realmsworn-0.39-android.apk", "Android asset")
	check(Updater.asset_name(rel, "store") == "" and Updater.asset_name(rel, "none") == "", "nothing for Store/none")
	var no_apk = _github_release("0.39")
	no_apk["assets"] = no_apk["assets"].filter(func(a): return not a["name"].ends_with(".apk"))
	check(Updater.asset_name(Updater.parse_release(no_apk), "android") == "", "a release without an APK offers nothing to phones")
	check(Updater.parse_release(_github_release("0.40", {"draft": true})).is_empty(), "drafts are ignored")
	check(Updater.parse_release(_github_release("0.40", {"prerelease": true})).is_empty(), "pre-releases are ignored")
	check(Updater.parse_release(_github_release("0.40", {"tag_name": "nightly"})).is_empty(), "tags must be v<version>")
	check(Updater.parse_release("not json").is_empty(), "junk is ignored")
	var a = "a".repeat(64)
	var sums = Updater.parse_sums("%s  realmsworn-0.39-windows.zip\n%s *realmsworn-0.39-android.apk\n\nbad line\n" % [a, "B".repeat(64)])
	check(sums.size() == 2 and sums["realmsworn-0.39-windows.zip"] == a and sums["realmsworn-0.39-android.apk"] == "b".repeat(64), "sha256sum lines (text and binary mode)")
	var preview = Updater.notes_preview(rel["notes"])
	check(preview == "New\n• Updater docs\n• More", "notes preview tidies Markdown: " + preview)
	# 2.1's notes are wrapped at about 118 characters: wrapped lines join their paragraph or list item
	var wrapped = "# Realmsworn 2.1: new\n\nEighty-three new champions, four new sets, a sound\nfor everything.\n\n## How\n- From 2.0: the menu\n  offers it.\n  - Phone: one more download.\n"
	var joined = Updater.notes_preview(wrapped)
	check(joined == "Realmsworn 2.1: new\nEighty-three new champions, four new sets, a sound for everything.\nHow\n• From 2.0: the menu offers it.\n• Phone: one more download.", "wrapped lines join: " + joined)
	check(Updater.notes_preview(wrapped, 2) == "Realmsworn 2.1: new\nEighty-three new champions, four new sets, a sound for everything.\n…", "cut to two lines with a mark")
	completed = true

func test_offer_skip_and_check_timing():
	_fresh()
	var rel = Updater.parse_release(_github_release("0.39"))
	check(Updater.offer({}, "0.38").is_empty(), "nothing known, nothing offered")
	check(Updater.offer({"latest": rel}, "0.38")["version"] == "0.39", "newer release offered")
	check(Updater.offer({"latest": rel}, "0.39").is_empty() and Updater.offer({"latest": rel}, "0.40").is_empty(), "same or older not offered")
	check(Updater.offer({"latest": rel, "skipped": "0.39"}, "0.38").is_empty(), "a skipped version is not offered")
	check(not Updater.offer({"latest": rel, "skipped": "0.39"}, "0.38", true).is_empty(), "Settings still shows a skipped version")
	check(not Updater.offer({"latest": rel, "skipped": "0.38"}, "0.37").is_empty(), "skipping one version does not hide the next")
	var now = 1_800_000_000
	check(Updater.should_auto_check({}, now, true, "windows_zip"), "first start checks")
	check(not Updater.should_auto_check({"last_check": now - 300}, now, true, "android"), "not again within minutes")
	check(Updater.should_auto_check({"last_check": now - Updater.CHECK_MINUTES * 60}, now, true, "android"), "again after them")
	# 0.39 waited 6 hours: a game started two hours after its last check heard nothing of 0.40
	check(Updater.should_auto_check({"last_check": now - 2 * 3600}, now, true, "android"), "two hours after the last check: asks again")
	check(not Updater.should_auto_check({}, now, false, "windows_zip"), "setting off: never")
	check(not Updater.should_auto_check({}, now, true, "store") and not Updater.should_auto_check({}, now, true, "none"), "Store and editor builds never check")
	Updater.save_state({"skipped": "0.39", "latest": rel})
	check(Updater.load_state()["latest"]["version"] == "0.39", "state survives saving")
	_done()
	completed = true

func test_verify_checks_size_and_hash():
	var root = _fresh()
	var path = root.path_join("realmsworn-0.39-android.apk")
	_write(path, "the new game")
	var sums = {"realmsworn-0.39-android.apk": _sha("the new game")}
	check(Updater.sha256_file(path) == _sha("the new game"), "file hash")
	check(Updater.verify(path, "realmsworn-0.39-android.apk", sums, 12)["ok"], "matching file passes")
	check(not Updater.verify(path, "realmsworn-0.39-android.apk", sums, 99)["ok"], "wrong size fails")
	check(not Updater.verify(path, "realmsworn-0.39-android.apk", {"realmsworn-0.39-android.apk": _sha("something else")})["ok"], "wrong hash fails")
	check(not Updater.verify(path, "realmsworn-0.39-android.apk", {})["ok"], "no listed checksum fails")
	check(not Updater.verify(root.path_join("nope"), "nope", {"nope": "0".repeat(64)})["ok"], "missing file fails")
	_done()
	completed = true

func test_zip_unpacks_safely():
	var root = _fresh()
	var zip_path = root.path_join("update.zip")
	var z = ZIPPacker.new()
	check(z.open(zip_path) == OK, "zip made")
	for entry in [["realmsworn-0.39-windows/Realmsworn.exe", "exe 0.39"], ["realmsworn-0.39-windows/Realmsworn.pck", "pck 0.39"],
			["realmsworn-0.39-windows/art/cards/a.jpg", "art a 0.39"], ["realmsworn-0.39-windows/HOW TO RUN.txt", "how"],
			["realmsworn-0.39-windows/../evil.txt", "escaped"]]:
		z.start_file(entry[0])
		z.write_file(entry[1].to_utf8_buffer())
		z.close_file()
	z.close()
	check(Updater.entry_path("top/a/b.txt", "top") == "a/b.txt", "top folder stripped")
	check(Updater.entry_path("top/../x", "top") == "" and Updater.entry_path("/abs", "") == "" and Updater.entry_path("C:/x", "") == "", "escapes refused")
	var seen = []
	var done = Updater.extract_zip(zip_path, root.path_join("new"), func(p): seen.append(p))
	check(done["ok"], "unpacked: " + str(done["error"]))
	check(done["files"].size() == 4 and not done["files"].has("../evil.txt"), "the escaping entry is skipped: " + str(done["files"]))
	check(not FileAccess.file_exists(root.path_join("evil.txt")) and not FileAccess.file_exists("user://evil.txt"), "nothing written outside")
	check(_read(root.path_join("new/art/cards/a.jpg")) == "art a 0.39", "files land without the top folder")
	check(seen.size() > 0 and seen[-1] == 1.0, "progress reaches 1")
	check(Updater.game_exe(done["files"]) == "Realmsworn.exe" and Updater.check_unpacked(done["files"]) == "", "a whole game")
	check(Updater.check_unpacked(["Realmsworn.exe", "art/x.jpg"]) != "", "no pck = not a game")
	check(Updater.check_unpacked(["Realmsworn.console.exe", "Realmsworn.pck"]) != "", "the console wrapper is not the game")
	_done()
	completed = true

# 3.3 (2026-12-26): Godot's ZIPReader looks for each file from the start of the list, half an hour for a whole update.
func test_zip_index_reads_what_the_zip_holds():
	var root = _fresh()
	var zip_path = root.path_join("many.zip")
	var z = ZIPPacker.new()
	z.open(zip_path)
	for i in 300:
		z.start_file("top/art/f%d.bin" % i)
		z.write_file(("file %d " % i).repeat(i).to_utf8_buffer())   # the first one is empty
		z.close_file()
	z.close()
	var quick = Updater.ZipIndex.new()
	check(quick.open(zip_path) and quick.names.size() == 301, "every file and the folder listed")
	var slow = ZIPReader.new()
	slow.open(zip_path)
	var same = true
	for name in slow.get_files():
		same = same and quick.read(name) == slow.read_file(name)
	slow.close()
	check(same, "every file reads as with Godot's own reader")
	check(quick.read("top/nope") == null, "an unknown file is null")
	quick.close()
	# A comment after the list, as some zip tools write it.
	var bytes = FileAccess.get_file_as_bytes(zip_path)
	var told = bytes.duplicate()
	told.encode_u16(told.size() - 2, 5)
	told.append_array("hello".to_utf8_buffer())
	_write_bytes(root.path_join("told.zip"), told)
	check(Updater.ZipIndex.new().open(root.path_join("told.zip")), "a zip with a comment opens")
	_write_bytes(root.path_join("text.zip"), "no zip at all, only some words that are long enough".to_utf8_buffer())
	check(not Updater.ZipIndex.new().open(root.path_join("text.zip")), "something else does not")
	check(not Updater.extract_zip(root.path_join("text.zip"), root.path_join("out"))["ok"], "and is not unpacked")
	bytes.encode_u32(quick._at["top/art/f150.bin"][4], 0)   # one file's own header is broken
	_write_bytes(root.path_join("broken.zip"), bytes)
	var done = Updater.extract_zip(root.path_join("broken.zip"), root.path_join("out"))
	check(not done["ok"] and str(done["error"]).contains("damaged"), "a damaged file stops the update: " + str(done["error"]))
	_done()
	completed = true

func _write_bytes(path, bytes):
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

# The old game folder, with a picture the player dropped into art/ themselves.
func _old_install(root) -> String:
	var install = root.path_join("game")
	_write(install.path_join("Realmsworn.exe"), "exe 0.38")
	_write(install.path_join("Realmsworn.pck"), "pck 0.38")
	_write(install.path_join("art/cards/a.jpg"), "art a 0.38")
	_write(install.path_join("art/cards/mine.jpg"), "my own picture")
	return install

func _new_stage(install) -> String:
	var stage = Updater.stage_root(install).path_join("new")
	_write(stage.path_join("Realmsworn.exe"), "exe 0.39")
	_write(stage.path_join("Realmsworn.pck"), "pck 0.39")
	_write(stage.path_join("art/cards/a.jpg"), "art a 0.39")
	_write(stage.path_join("art/cards/b.jpg"), "art b 0.39")
	return stage

func test_apply_moves_new_files_in_and_keeps_player_files():
	var root = _fresh()
	var install = _old_install(root)
	var stage = _new_stage(install)
	var backup = Updater.stage_root(install).path_join("previous")
	var done = Updater.apply_files(stage, install, backup, ["Realmsworn.exe", "Realmsworn.pck"])
	check(done["ok"] and done["moved"] == 4, "applied: " + str(done))
	check(_read(install.path_join("Realmsworn.exe")) == "exe 0.39" and _read(install.path_join("Realmsworn.pck")) == "pck 0.39", "program replaced")
	check(_read(install.path_join("art/cards/a.jpg")) == "art a 0.39" and _read(install.path_join("art/cards/b.jpg")) == "art b 0.39", "art replaced and added")
	check(_read(install.path_join("art/cards/mine.jpg")) == "my own picture", "the player's own picture stays")
	check(_read(backup.path_join("Realmsworn.exe")) == "exe 0.38" and _read(backup.path_join("art/cards/a.jpg")) == "art a 0.38", "old files kept aside")
	check(FileAccess.file_exists(stage.path_join("Realmsworn.exe")), "the running applier's exe is copied, not moved")
	check(not FileAccess.file_exists(stage.path_join("art/cards/a.jpg")), "other files are moved (instant on one disk)")
	_done()
	completed = true

# Builds after 2.3 ship the pictures as .webp: the old .jpg of the same name goes aside (else ArtFolder would still pick it),
# while the player's own pictures and a .jpg the update itself ships stay.
func test_apply_drops_old_jpg_art_replaced_by_webp():
	var root = _fresh()
	var install = _old_install(root)
	_write(install.path_join("art/powers/p.jpeg"), "power p 0.38")
	_write(install.path_join("art/cards/c.jpg"), "art c 0.38")
	var stage = Updater.stage_root(install).path_join("new")
	_write(stage.path_join("Realmsworn.exe"), "exe 2.4")
	_write(stage.path_join("Realmsworn.pck"), "pck 2.4")
	_write(stage.path_join("art/cards/a.webp"), "art a 2.4")
	_write(stage.path_join("art/powers/p.webp"), "power p 2.4")
	_write(stage.path_join("art/cards/c.webp"), "art c 2.4")
	_write(stage.path_join("art/cards/c.jpg"), "art c jpg 2.4")
	var backup = Updater.stage_root(install).path_join("previous")
	var done = Updater.apply_files(stage, install, backup, ["Realmsworn.exe", "Realmsworn.pck"])
	check(done["ok"] and done["dropped"] == 2, "two old pictures set aside: " + str(done))
	check(not FileAccess.file_exists(install.path_join("art/cards/a.jpg")) and _read(install.path_join("art/cards/a.webp")) == "art a 2.4", "a.jpg gone, a.webp in")
	check(not FileAccess.file_exists(install.path_join("art/powers/p.jpeg")) and _read(backup.path_join("art/powers/p.jpeg")) == "power p 0.38", "p.jpeg kept aside with the backup")
	check(_read(install.path_join("art/cards/c.jpg")) == "art c jpg 2.4", "a .jpg the update ships stays")
	check(_read(install.path_join("art/cards/mine.jpg")) == "my own picture", "the player's own picture stays")
	_done()
	completed = true

func test_apply_rolls_back_on_failure():
	var root = _fresh()
	var install = _old_install(root)
	var stage = _new_stage(install)
	# "zz_blocked" is a folder in the game and a file in the update: it can't be put in place, after the others.
	DirAccess.make_dir_recursive_absolute(install.path_join("zz_blocked/inside"))
	_write(stage.path_join("zz_blocked"), "a file where a folder is")
	var done = Updater.apply_files(stage, install, Updater.stage_root(install).path_join("previous"), ["Realmsworn.exe"])
	check(not done["ok"] and done["error"] != "", "failure reported: " + str(done["error"]))
	check(_read(install.path_join("Realmsworn.exe")) == "exe 0.38" and _read(install.path_join("Realmsworn.pck")) == "pck 0.38", "program put back")
	check(_read(install.path_join("art/cards/a.jpg")) == "art a 0.38" and not FileAccess.file_exists(install.path_join("art/cards/b.jpg")), "art put back")
	check(_read(install.path_join("art/cards/mine.jpg")) == "my own picture", "player's picture untouched")
	check(_read(stage.path_join("art/cards/a.jpg")) == "art a 0.39", "the update is back in its folder")
	_done()
	completed = true

func test_run_apply_records_the_outcome():
	var root = _fresh()
	var install = _old_install(root)
	var stage = _new_stage(install)
	check(Updater.apply_wanted(["--apply-update", install, "0"]) and not Updater.apply_wanted(["--smoke-test"]), "argument spotted")
	var args = Array(Updater.apply_args(install, 1234))
	check(args == ["--headless", "--", Updater.APPLY_ARG, install, "1234"], "the old game starts the new one with these: " + str(args))
	var code = Updater.run_apply(args.slice(2), "0.39", stage.path_join("Realmsworn.exe"), false)
	check(code == 0, "applier exit code 0")
	check(_read(install.path_join("Realmsworn.exe")) == "exe 0.39", "game folder updated")
	var st = Updater.load_state()
	check(st.get("result", "") == "Updated to Realmsworn 0.39." and st.get("result_ok", false), "outcome saved for the next start: " + str(st))
	check(Updater.run_apply(["--smoke-test"], "0.39", "", false) == 2, "no target folder: nothing done")
	_done()
	completed = true

func _service(kind, latest_version = "0.39") -> Node:
	_fresh()
	var u = UpdateService.new("0.38", kind)
	if latest_version != "":
		Updater.save_state({"latest": Updater.parse_release(_github_release(latest_version)), "last_check": 0})
	return u

func test_service_skip_store_and_no_release():
	var u = _service("windows_zip")
	check(u.offer()["version"] == "0.39", "offer from saved state")
	u.skip("0.39")
	check(u.offer().is_empty() and not u.offer(true).is_empty(), "skipped")
	u.free()
	var store = _service("store")
	check(not store.check(true) and store.message.contains("Microsoft Store"), "Store builds never check")
	check(not store.download(), "nor download")
	store.free()
	var none = _service("windows_zip", "")
	check(not none.download() and none.phase == "error", "no release, no download")
	none.free()
	_done()
	completed = true

# Only the current screen counts: rebuilt pages are queue_free()d, which needs a frame that tests don't run.
func _live(node, name) -> Variant:
	for n in node.find_children(name, "", true, false):
		var gone = false
		var p = n
		while p != null and p != node:
			if p.is_queued_for_deletion():
				gone = true
				break
			p = p.get_parent()
		if not gone:
			return n
	return null

func _has(node, name) -> bool:
	return _live(node, name) != null

func test_menu_and_settings_show_the_update():
	var ui = make_ui(5)
	ui.show_menu()
	check(not _has(ui, "UpdateOffer"), "tests have no updater: no panel")
	ui.updater = _service("windows_zip")   # not in the tree: nothing here needs frames
	ui.show_menu()
	check(_has(ui, "UpdateOffer") and _has(ui, "UpdateNow") and _has(ui, "UpdateLater") and _has(ui, "UpdateSkip"), "main menu offers 0.39")
	# the menu panel stays short so it sits under the card fan; Settings shows the notes
	check(_live(ui, "UpdateNotes") == null, "no release notes on the menu")
	_live(ui, "UpdateLater").pressed.emit()
	check(not _has(ui, "UpdateOffer"), "Later hides it until the next start")
	ui.menus.settings_screen = null
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("updates")
	check(_has(ui, "UpdateNow") and _has(ui, "UpdateCheck") and _has(ui, "UpdateReleases"), "Settings > Updates offers it too, with Check now")
	var notes = _live(ui, "UpdateNotes")
	check(notes != null and notes.text.contains("Updater"), "release notes shown in Settings")
	ui.updater.skip("0.39")
	ui.update_offer_hidden = false
	ui.show_menu()
	check(not _has(ui, "UpdateOffer"), "a skipped version is not offered on the menu")
	ui.updater.notice = "Updated to Realmsworn 0.39."
	ui.show_menu()
	check(_has(ui, "UpdateOffer") and _has(ui, "UpdateNoticeOk"), "the outcome of an update shows once")
	_live(ui, "UpdateNoticeOk").pressed.emit()
	check(ui.updater.notice == "" and not _has(ui, "UpdateOffer"), "OK dismisses it")
	ui.updater.phase = "ready"
	ui.updater.file_path = "user://nowhere/Realmsworn.exe"
	ui.show_menu()
	check(_has(ui, "UpdateInstall"), "a ready update offers the restart")
	ui.updater.phase = "idle"
	ui.updater.kind = "store"
	ui.menus.show_settings()
	check(not _has(ui, "UpdateNow") and not _has(ui, "UpdateCheck"), "Store copies: no update buttons")
	ui.updater.free()
	ui.free()
	_done()
	completed = true

func test_update_check_setting_defaults_on():
	var SettingsModel = load("res://src/ui/settings_model.gd")
	check(SettingsModel.value({}, "update_check") == true, "on by default")
	check(SettingsModel.TAB_KEYS["updates"].has("update_check"), "Restore defaults on Updates resets it")
	completed = true

func test_one_home_notice_at_a_time():
	# The phone art offer (src/content/art_pack.gd) and the update offer share the space under the home list.
	var ui = make_ui(6)
	var ArtPack = ui.ArtPack
	var mf = FileAccess.open("user://test_updater_art_manifest.json", FileAccess.WRITE)
	mf.store_string(JSON.stringify({"art_id": "abc", "sha256": "00", "bytes": 40700000, "file": "x.pck", "url": "x", "version": "0.39"}))
	mf.close()
	var old_path = ArtPack.manifest_path
	var old_folder = ArtPack.folder
	ArtPack.manifest_path = "user://test_updater_art_manifest.json"
	ArtPack.folder = "user://test_updater_art"
	DirAccess.make_dir_recursive_absolute(ArtPack.folder)
	ArtPack.reread()
	ui.show_menu()
	check(_has(ui, "ArtOffer") and not _has(ui, "UpdateOffer"), "art offer alone")
	var col = _live(ui, "ArtOffer").get_parent()
	check(col.name == "CornerOffers", "it sits in the notice column")
	# the column hangs from the bottom edge and grows upwards, so its buttons never go below the screen
	# (2.0/2.1 put it under the home list and Update now ended 60 px below an 800 px page)
	check(col.anchor_top == 1.0 and col.anchor_bottom == 1.0 and col.grow_vertical == Control.GROW_DIRECTION_BEGIN and col.offset_bottom < 0,
		"the notice column is pinned above the bottom edge")
	ui.updater = _service("android")
	ui.show_menu()
	check(_has(ui, "UpdateOffer") and not _has(ui, "ArtOffer"), "a new version is offered first (it brings its own art)")
	_live(ui, "UpdateLater").pressed.emit()
	check(_has(ui, "ArtOffer") and not _has(ui, "UpdateOffer"), "after Later, the art offer is back")
	ArtPack.manifest_path = old_path
	ArtPack.folder = old_folder
	ArtPack.reread()
	DirAccess.remove_absolute("user://test_updater_art_manifest.json")
	Updater.remove_tree("user://test_updater_art")
	ui.updater.free()
	ui.free()
	_done()
	completed = true

# 0.40: Thomas opened 0.39 two hours after its first check; 0.40 was out, and the main menu showed nothing until he
# pressed Check now in Settings. The check now runs at start-up and on every menu visit (at most every
# CHECK_MINUTES), without a word, and the menu is only redrawn when the check found something.
func test_menu_visits_check_quietly():
	var u = _service("android", "")
	var now = 1_800_000_000
	check(u.auto_check_due(true, now), "nothing known yet: a check is due")
	check(not u.auto_check_due(false, now), "not with the setting off")
	check(not u.auto_check(true), "outside the game window nothing is asked (tests, tools)")
	u._last_try = now - 20
	check(not u.auto_check_due(true, now), "not again right after a try that failed (offline)")
	check(u.auto_check_due(true, now + 60), "a minute later it may try again")
	u._last_try = -1000000.0
	Updater.save_state({"last_check": now - 2 * 3600})
	check(u.auto_check_due(true, now), "two hours after the last check: due (0.39 waited six)")
	Updater.save_state({"last_check": now - 120})
	check(not u.auto_check_due(true, now), "two minutes after the last check: not yet")
	Updater.save_state({"last_check": 0})
	for busy_phase in ["checking", "downloading", "unpacking", "ready", "error"]:
		u.phase = busy_phase
		check(not u.auto_check_due(true, now), "never while the updater is %s" % busy_phase)
	u.phase = "idle"
	# the quiet check shows nothing on the menu and does not redraw it
	var ui = make_ui(8)
	ui.updater = u
	ui.show_menu()
	check(not _has(ui, "UpdateOffer"), "nothing to offer: no panel")
	var drawn = ui.render_count
	u._manual = false
	u.phase = "checking"
	u.message = "Checking for a new version..."
	check(u.quiet() and not ui.menus.wants_update_offer(), "a quiet check shows no panel")
	ui.menus.refresh_update_box()
	check(ui.render_count == drawn, "and does not redraw the menu")
	u.phase = "idle"
	u.message = ""
	ui.menus.refresh_update_box()
	check(ui.render_count == drawn, "nothing found: still no redraw")
	# it finds 0.39: the menu is redrawn once, with the offer
	Updater.save_state({"latest": Updater.parse_release(_github_release("0.39")), "last_check": now})
	ui.menus.refresh_update_box()
	check(ui.render_count == drawn + 1 and _has(ui, "UpdateOffer") and _has(ui, "UpdateNow"), "a newer version found: the menu shows the offer")
	# a later quiet check keeps the offer as it is
	u.phase = "checking"
	u.message = "Checking for a new version..."
	ui.menus.refresh_update_box()
	check(ui.render_count == drawn + 1, "the offer stays put during the next quiet check")
	ui.show_menu()
	var heading = ""
	for l in _live(ui, "UpdateBox").get_children():
		if l is Label and heading == "":
			heading = l.text
	check(heading == "UPDATE AVAILABLE" and _has(ui, "UpdateNow"), "and still reads UPDATE AVAILABLE (%s)" % heading)
	# a check the player asked for is shown
	u._manual = true
	check(not u.quiet() and ui.menus.wants_update_offer(), "Check now is not quiet")
	u.phase = "idle"
	ui.updater = null
	u.free()
	ui.free()
	_done()
	completed = true
