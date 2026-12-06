extends RefCounted
# Phone card art as a separate download (2026-12-06). The APK had reached about 96 MB with the art inside and phones
# must stay under 100 MB, so Android builds ship the pictures (art/cards, relics, powers, items, adventures,
# backgrounds, scenes; keyword icons stay in the APK) in their own Godot resource pack,
# realmsworn-<version>-phone-art.pck, published beside the APK on the GitHub release page.
#
# tools/android/build_apk.sh writes res://art_pack.json into the APK: {"art_id", "sha256", "bytes", "file", "url",
# "version"}. art_id names the pictures (it only changes when the art or the phone sizes change), sha256 is the exact
# .pck that was built with this APK. A pack is only installed when its SHA-256 matches, so a downloaded or picked
# file can never replace game files with anything but our own build. The installed pack lives in user://
# (realmsworn-art-<art id>.pck, described by user://art_pack.json) and is mounted at start-up with
# ProjectSettings.load_resource_pack, after which res://art/... pictures are imported textures exactly as when they
# were inside the APK (ArtFolder.is_imported). After an update whose art_id differs, the old pack is still used (old
# pictures beat none) and the main menu offers the new one. Desktop builds have no res://art_pack.json: status
# "inside" and nothing here does anything. The game runs without the pack (code-drawn art).
const ArtFolder = preload("res://src/content/art_folder.gd")

const MANIFEST = "res://art_pack.json"
const PREFIX = "realmsworn-art-"
const CHUNK = 1 << 20

static var manifest_path = MANIFEST   # tests point these elsewhere
static var folder = "user://"
static var mounted = ""               # the pack file mounted in this session ("" = none)
static var _manifest = null

static func record_path() -> String:
	return folder.path_join("art_pack.json")

# What this build expects, or {} when the art is inside the build (desktop, or an APK built with ART=inside).
static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = _read_json(manifest_path)
	return _manifest

static func reread():   # (not "reload": that is Script.reload, which resets every static var)
	_manifest = null

# What is installed: {"art_id", "sha256", "file", "bytes", "version"} or {}.
static func record() -> Dictionary:
	return _read_json(record_path())

static func split() -> bool:
	return not manifest().is_empty()

# "inside" (nothing to download), "missing", "outdated" (an older pack is installed and used) or "ready".
static func status() -> String:
	if not split():
		return "inside"
	var rec = record()
	if rec.is_empty() or not FileAccess.file_exists(installed_file()):
		return "missing"
	return "ready" if str(rec.get("art_id", "")) == str(manifest().get("art_id", "")) else "outdated"

static func installed_file() -> String:
	var f = str(record().get("file", ""))
	return folder.path_join(f) if f != "" else ""

static func url() -> String:
	return str(manifest().get("url", ""))

static func file_name() -> String:
	return str(manifest().get("file", "realmsworn-phone-art.pck"))

static func size_bytes() -> int:
	return int(manifest().get("bytes", 0))

static func size_text(bytes = -1) -> String:
	var b = size_bytes() if bytes < 0 else bytes
	return "%d MB" % max(1, int(round(b / 1000000.0)))

# Start-up: mount the installed pack (if any) and clear away leftovers (an older pack, a half-finished download).
static func mount_installed() -> bool:
	var keep = str(record().get("file", ""))
	for f in DirAccess.get_files_at(folder):
		if f.begins_with(PREFIX) and f != keep and (f.ends_with(".pck") or f.ends_with(".part")):
			DirAccess.remove_absolute(folder.path_join(f))
	if keep == "" or not FileAccess.file_exists(folder.path_join(keep)):
		return false
	return _mount(folder.path_join(keep))

static func _mount(path) -> bool:
	if mounted == path:
		return true
	if not ProjectSettings.load_resource_pack(path, true):
		return false
	mounted = path
	ArtFolder.reset()
	return true

# Checks a pack file (a finished download, or one the player picked) against this build's SHA-256, copies it into
# user:// and mounts it. Returns {"ok": bool, "error": text}. `move` deletes the source afterwards (downloads).
static func install(src_path, move = false) -> Dictionary:
	if not split():
		return {"ok": false, "error": "This version has its card art built in."}
	var want = manifest()
	var src = FileAccess.open(src_path, FileAccess.READ)
	if src == null:
		return {"ok": false, "error": "Could not open that file."}
	var wrong = "That file is not the card art for Realmsworn %s. Get %s from the same release page as this app." % [
		str(want.get("version", "")), file_name()]
	if int(want.get("bytes", 0)) > 0 and src.get_length() != int(want["bytes"]):
		src.close()
		return {"ok": false, "error": wrong}
	var name = PREFIX + str(want.get("art_id", "pack")).left(16) + ".pck"
	if folder.path_join(name) == mounted:
		name = PREFIX + str(want.get("sha256", "pack")).left(16) + ".pck"   # never overwrite the mounted file
	var part = folder.path_join(name + ".part")
	var out = FileAccess.open(part, FileAccess.WRITE)
	if out == null:
		src.close()
		return {"ok": false, "error": "Could not write to the game's storage (is the phone full?)."}
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while src.get_position() < src.get_length():
		var chunk = src.get_buffer(min(CHUNK, src.get_length() - src.get_position()))
		if chunk.is_empty():
			break
		ctx.update(chunk)
		out.store_buffer(chunk)
	src.close()
	out.close()
	var sha = ctx.finish().hex_encode()
	if sha != str(want.get("sha256", "")).to_lower():
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": wrong}
	var dest = folder.path_join(name)
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(dest)
	if DirAccess.rename_absolute(part, dest) != OK:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": "Could not save the card art."}
	if move:
		DirAccess.remove_absolute(src_path)
	if not _mount(dest):
		DirAccess.remove_absolute(dest)
		return {"ok": false, "error": "The card art file could not be opened."}
	var rec = {"art_id": want.get("art_id", ""), "sha256": sha, "file": name, "bytes": want.get("bytes", 0),
		"version": want.get("version", "")}
	var f = FileAccess.open(record_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rec, "\t"))
		f.close()
	return {"ok": true, "error": ""}

# The stamp for saved thumbnails of imported pictures: changes when another pack is installed.
static func stamp() -> String:
	return str(record().get("art_id", "")).left(12) if split() else ""

static func _read_json(path) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}
