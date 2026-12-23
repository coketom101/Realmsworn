extends RefCounted
# What the phone downloads have in common (2026-12-07): the card art (src/content/art_pack.gd) and the music
# (src/content/music_pack.gd) are each a Godot resource pack published beside the APK. Each build carries a manifest
# (res://<kind>_pack.json: {"<kind>_id", "sha256", "bytes", "file", "url", "version"}) naming the exact .pck that was
# built with it; a pack is only installed when its SHA-256 matches, kept in user:// with a record file beside it, and
# mounted at start-up with ProjectSettings.load_resource_pack. These helpers hold that logic once; each pack script
# keeps its own static state (manifest path, folder, what is mounted) so tests can point them elsewhere.
#
# A spec names one kind of pack: {"folder": "user://", "prefix": "realmsworn-art-", "record": "art_pack.json",
# "id_key": "art_id", "what": "card art", "file": "realmsworn-phone-art.pck"}.
const CHUNK = 1 << 20

static func read_json(path) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

static func record_path(spec) -> String:
	return str(spec["folder"]).path_join(spec["record"])

static func record(spec) -> Dictionary:
	return read_json(record_path(spec))

static func installed_file(spec) -> String:
	var f = str(record(spec).get("file", ""))
	return str(spec["folder"]).path_join(f) if f != "" else ""

# "inside" (nothing to download), "missing", "outdated" (an older pack is installed and used) or "ready".
static func status(spec, want: Dictionary) -> String:
	if want.is_empty():
		return "inside"
	var rec = record(spec)
	if rec.is_empty() or not FileAccess.file_exists(installed_file(spec)):
		return "missing"
	var key = spec["id_key"]
	return "ready" if str(rec.get(key, "")) == str(want.get(key, "")) else "outdated"

static func size_text(bytes) -> String:
	return "%d MB" % max(1, int(round(bytes / 1000000.0)))

# Start-up: removes leftovers of this kind (an older pack, a half-finished download) and returns the installed pack's
# path, or "" when there is none. The pieces of a download that stopped half way stay while they belong to the pack
# this build wants (`want`): the next Download goes on from there (src/ui/art_download.gd).
static func tidy(spec, want = {}) -> String:
	var folder = str(spec["folder"])
	var keep = str(record(spec).get("file", ""))
	for f in DirAccess.get_files_at(folder):
		if f.begins_with(spec["prefix"]) and f != keep and not f.begins_with(piece_prefix(spec["prefix"], want)) and (f.ends_with(".pck") or f.ends_with(".part")):
			DirAccess.remove_absolute(folder.path_join(f))
	if keep == "" or not FileAccess.file_exists(folder.path_join(keep)):
		return ""
	return folder.path_join(keep)

# Pieces of a download are named after the pack they belong to and where in it they start:
# "<prefix>get-<sha>-<first byte>.part". Without a pack to belong to nothing matches.
static func piece_prefix(prefix, want: Dictionary) -> String:
	var sha = str(want.get("sha256", ""))
	return "%sget-%s-" % [prefix, sha.left(16) if sha != "" else "none"]

# A build that carries this kind inside (no manifest): removes an installed pack and its record, so it is never
# mounted over the newer files the build has (PC music and sounds back in the zip, 2026-12-09). Returns true if one
# was there.
static func forget(spec) -> bool:
	var folder = str(spec["folder"])
	var had = false
	for f in DirAccess.get_files_at(folder):
		if f.begins_with(spec["prefix"]) and (f.ends_with(".pck") or f.ends_with(".part")):
			DirAccess.remove_absolute(folder.path_join(f))
			had = true
	if FileAccess.file_exists(record_path(spec)):
		DirAccess.remove_absolute(record_path(spec))
		had = true
	return had

# Checks a pack file (a finished download, or one the player picked) against the build's SHA-256, puts it in the
# folder and mounts it with `mount` (a Callable(path) -> bool). Returns {"ok": bool, "error": text}. `move` moves
# the file instead of copying it (downloads). `mounted` is the pack mounted now, which is never overwritten.
static func install(spec, want: Dictionary, src_path, move, mounted, mount: Callable) -> Dictionary:
	var what = str(spec["what"])
	if want.is_empty():
		return {"ok": false, "error": "This version has its %s built in." % what}
	var folder = str(spec["folder"])
	var src = FileAccess.open(src_path, FileAccess.READ)
	if src == null:
		return {"ok": false, "error": "Could not open that file."}
	var wrong = "That file is not the %s for Realmsworn %s. Get %s from the same release page as this app." % [
		what, str(want.get("version", "")), str(want.get("file", spec.get("file", "")))]
	if int(want.get("bytes", 0)) > 0 and src.get_length() != int(want["bytes"]):
		src.close()
		return {"ok": false, "error": wrong}
	var name = str(spec["prefix"]) + str(want.get(spec["id_key"], "pack")).left(16) + ".pck"
	if folder.path_join(name) == mounted:
		name = str(spec["prefix"]) + str(want.get("sha256", "pack")).left(16) + ".pck"   # never overwrite the mounted file
	var part = folder.path_join(name + ".part")
	# a download is checked where it lies and then renamed, not copied: at 290 MB (3.0.1) a second copy would double
	# the wait and the room it needs
	var out = null if move else FileAccess.open(part, FileAccess.WRITE)
	if out == null and not move:
		src.close()
		return {"ok": false, "error": "Could not write to the game's storage (is the phone full?)."}
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while src.get_position() < src.get_length():
		var chunk = src.get_buffer(min(CHUNK, src.get_length() - src.get_position()))
		if chunk.is_empty():
			break
		ctx.update(chunk)
		if out != null:
			out.store_buffer(chunk)
	src.close()
	if out != null:
		out.close()
	var sha = ctx.finish().hex_encode()
	if sha != str(want.get("sha256", "")).to_lower():
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": wrong}
	var dest = folder.path_join(name)
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(dest)
	if DirAccess.rename_absolute(src_path if move else part, dest) != OK:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": "Could not save the %s." % what}
	if not mount.call(dest):
		DirAccess.remove_absolute(dest)
		return {"ok": false, "error": "The %s file could not be opened." % what}
	var rec = {spec["id_key"]: want.get(spec["id_key"], ""), "sha256": sha, "file": name, "bytes": want.get("bytes", 0),
		"version": want.get("version", "")}
	var f = FileAccess.open(record_path(spec), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rec, "\t"))
		f.close()
	return {"ok": true, "error": ""}
