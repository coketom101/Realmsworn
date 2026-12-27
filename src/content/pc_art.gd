extends RefCounted
# PC pictures as a separate download with small updates (2026-12-08, Thomas chose "Art download + small art updates").
# The Windows zip carries only the keyword icons; every other picture is in realmsworn-<version>-pc-art.zip on the
# release page (tools/windows/pc_art_pack.py). The build holds two files about it:
#   res://pc_art.json        {"art_id", "version", "file", "url", "sha256", "bytes", "count", "picture_bytes"}
#   res://pc_art_index.json  {"art_id", "files": {"<kind>/<file>": [offset of its bytes in the zip, size, sha256]}}
# Installed pictures go in the "art" folder beside the .exe (ArtFolder's first folder; in-game updates leave files
# they don't ship), or in user://art_pack when the game folder can't be written. user://pc_art_record.json says what
# is there: {"art_id", "dir", "files": {"<kind>/<file>": sha256}}. Only files named in the record are ever replaced
# or removed, so pictures the player dropped in stay.
#   * no record and no pictures there: "missing" (the main menu offers the 870 MB download)
#   * no record but pictures there (an older version had them in its zip, or the player unzipped the download
#     beside the game): "unchecked": src/ui/pc_art_download.gd hashes them once, then fetches what differs
#   * record of another art_id: "outdated": an update brought new pictures; only the new or changed ones are fetched,
#     as byte ranges of the release's zip (fetch_plan), or the whole zip when most of it changed
#   * "ready"; "inside" for builds without res://pc_art.json (phones, the editor, tools, older versions) and for
#     Microsoft Store copies, which carry every picture in the package.
# This file is rules and file work only (tested); the downloads are in src/ui/pc_art_download.gd.
const MANIFEST = "res://pc_art.json"
const INDEX = "res://pc_art_index.json"
const RECORD = "pc_art_record.json"
const FALLBACK_DIR = "user://art_pack"
const WHAT = "card art"
const FULL_SHARE = 0.5      # fetch the whole zip when the changed pictures are more than this share of its bytes
const FULL_COUNT = 2500     # or more than this many pictures

static var manifest_path = MANIFEST   # tests point these elsewhere
static var index_path = INDEX
static var folder = "user://"         # where the record lives
static var dir_override = ""          # where pictures go ("" = beside the .exe, else user://art_pack)
static var store_override = null      # tests: true/false instead of looking for a Store build
static var _manifest = null
static var _index = null
static var _record = null

static func reread():
	_manifest = null
	_index = null
	_record = null
	_short = null

static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = _read_json(manifest_path)
	return _manifest

# {"<kind>/<file>": [offset, size, sha256]} for this build (read on first use: about 1 MB).
static func index_files() -> Dictionary:
	if _index == null:
		var data = _read_json(index_path)
		_index = data.get("files", {}) if data.get("art_id", "") == manifest().get("art_id", "") else {}
	return _index

static func _read_json(path) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

static func _store_build() -> bool:
	if store_override != null:
		return bool(store_override)
	return load("res://src/update/updater.gd").install_kind() == "store"

static func split() -> bool:
	return not manifest().is_empty() and not _store_build()

# ---------- where the pictures are, and the record of them ----------
static func target_dir() -> String:
	if dir_override != "":
		return dir_override
	var rec_dir = str(record().get("dir", ""))
	if rec_dir != "":
		return rec_dir
	if OS.has_feature("template"):
		var beside = OS.get_executable_path().get_base_dir()
		if load("res://src/update/updater.gd").folder_writable(beside):
			return beside.path_join("art")
	return FALLBACK_DIR

static func record_path() -> String:
	return folder.path_join(RECORD)

static func record() -> Dictionary:
	if _record == null:
		_record = _read_json(record_path())
	return _record

static func save_record(rec: Dictionary) -> void:
	_record = rec
	var f = FileAccess.open(record_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rec))
		f.close()

# ---------- pictures that came with the game ----------
# A build with its pictures beside the .exe knows how many of each kind there should be (res://art_count.json, written
# by tools/windows/pc_art_count.py). What is missing there: {"<kind>": how many}, {} when all is well or when this
# build has no such list (phones, the editor, tools). A game started while the zip is still being unpacked (the card
# pictures come out last), an unzip that stopped half way or an .exe moved away from its "art" folder leaves cards
# without pictures, and the game had nothing to say about it (Thomas's 3.3 had none, 27 Dec 2026).
const COUNTS = "res://art_count.json"
static var counts_path = COUNTS   # tests point it elsewhere
static var _short = null

static func recount() -> void:
	_short = null

static func short_of() -> Dictionary:
	if _short == null:
		_short = {}
		var want = _read_json(counts_path)
		var art = dir_override if dir_override != "" else OS.get_executable_path().get_base_dir().path_join("art")
		for kind in want:
			var have = 0
			for f in (DirAccess.get_files_at(art.path_join(kind)) if DirAccess.dir_exists_absolute(art.path_join(kind)) else []):
				if f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
					have += 1
			if have < int(want[kind]):
				_short[kind] = int(want[kind]) - have
	return _short

# ---------- status ----------
static func status() -> String:
	if not split():
		return "inside"
	var rec = record()
	if rec.is_empty():
		return "unchecked" if has_pictures(target_dir()) else "missing"
	return "ready" if str(rec.get("art_id", "")) == str(manifest().get("art_id", "")) else "outdated"

# Back to pictures inside the Windows zip (2026-12-09, Thomas: "i want the art to be allready in the game ... it
# should not be a 1 gig to download images"): a build without res://pc_art.json carries every picture beside the
# .exe, so a download an older version installed is let go at start-up. In user://art_pack it would come first
# (ArtFolder.roots) and keep showing old pictures, and it is ~1.35 GB of disk: the folder is removed. Beside the .exe
# only downloaded pictures that the build now ships under another name (a .jpg next to the new .webp, which
# ArtFolder would pick first) are removed; the in-game updater already moves those aside, this covers a zip
# unpacked by hand. Pictures the player dropped in are never touched (only the record's files). Returns how many
# pictures were removed.
static func drop_download() -> int:
	if split() or _store_build():
		return 0
	var rec = record()
	if rec.is_empty():
		return 0
	var dir = str(rec.get("dir", ""))
	var n = 0
	for rel in rec.get("files", {}):
		var path = dir.path_join(str(rel))
		if not FileAccess.file_exists(path):
			continue
		if dir == FALLBACK_DIR or _has_twin(path):
			if DirAccess.remove_absolute(path) == OK:
				n += 1
	if dir == FALLBACK_DIR:
		_remove_empty_dirs(FALLBACK_DIR)
	DirAccess.remove_absolute(record_path())
	_record = {}
	return n

static func _has_twin(path) -> bool:
	var stem = str(path).get_basename()
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var other = stem + "." + ext
		if other != str(path) and FileAccess.file_exists(other):
			return true
	return false

static func _remove_empty_dirs(dir) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_remove_empty_dirs(str(dir).path_join(sub))
	if DirAccess.get_files_at(dir).is_empty() and DirAccess.get_directories_at(dir).is_empty():
		DirAccess.remove_absolute(dir)

# Whether a folder already holds pictures of the kinds the download carries (not just keyword icons).
static func has_pictures(dir) -> bool:
	for kind in ["cards", "powers", "relics"]:
		var sub = str(dir).path_join(kind)
		if DirAccess.dir_exists_absolute(sub) and DirAccess.get_files_at(sub).size() > 0:
			return true
	return false

# What an update has to do: {"fetch": [rel paths], "fetch_bytes", "remove": [rel paths], "full": bool}.
# `have` is {rel: sha256} of the pictures there now, `want` the build's index.
static func fetch_plan(have: Dictionary, want: Dictionary, total_bytes = -1) -> Dictionary:
	var fetch = []
	var bytes = 0
	for rel in want:
		if str(have.get(rel, "")) != str(want[rel][2]):
			fetch.append(rel)
			bytes += int(want[rel][1])
	fetch.sort_custom(func(a, b): return int(want[a][0]) < int(want[b][0]))
	var remove = []
	for rel in have:
		if not want.has(rel):
			remove.append(rel)
	var total = total_bytes if total_bytes >= 0 else int(manifest().get("bytes", 0))
	var full = fetch.size() > FULL_COUNT or (total > 0 and bytes > total * FULL_SHARE)
	return {"fetch": fetch, "fetch_bytes": bytes, "remove": remove, "full": full}

# Byte ranges to ask for: neighbouring pictures in the zip go in one request when the gap between them is small.
# [{"from", "to" (inclusive), "files": [rel...]}], in zip order.
static func ranges(files: Array, want: Dictionary, gap = 4096, cap = 8 << 20) -> Array:
	var out = []
	for rel in files:
		var off = int(want[rel][0])
		var end = off + int(want[rel][1]) - 1
		if not out.is_empty():
			var last = out[-1]
			if off - last["to"] - 1 <= gap and off >= last["from"] and end - last["from"] < cap:
				last["to"] = max(last["to"], end)
				last["files"].append(rel)
				continue
		out.append({"from": off, "to": end, "files": [rel]})
	return out

# How many bytes the next download takes (the whole zip when nothing is installed or most of it changed).
static func size_bytes() -> int:
	var st = status()
	if st == "outdated":
		var plan = fetch_plan(record().get("files", {}), index_files())
		return int(manifest().get("bytes", 0)) if plan["full"] else int(plan["fetch_bytes"])
	return int(manifest().get("bytes", 0))

static func size_text(bytes = -1) -> String:
	var b = size_bytes() if bytes < 0 else bytes
	if b >= 1000000000:
		return "%.1f GB" % (b / 1000000000.0)
	return "%d MB" % max(1, int(round(b / 1000000.0)))

static func url() -> String:
	return str(manifest().get("url", ""))

static func file_name() -> String:
	return str(manifest().get("file", "realmsworn-pc-art.zip"))

# ---------- file work ----------
static func sha256_bytes(data: PackedByteArray) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()

static func sha256_file(path) -> String:
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		ctx.update(f.get_buffer(min(1 << 20, f.get_length() - f.get_position())))
	f.close()
	return ctx.finish().hex_encode()

# The pictures already in `dir` that match the index: {rel: sha256}. Hashes every file the index names (a few
# seconds for the whole set: run it on a thread). `progress` gets 0..1.
static func scan(dir, want: Dictionary, progress = Callable()) -> Dictionary:
	var have = {}
	var i = 0
	for rel in want:
		i += 1
		var path = str(dir).path_join(rel)
		if FileAccess.file_exists(path):
			var f = FileAccess.open(path, FileAccess.READ)
			var size = f.get_length() if f != null else -1
			if f != null:
				f.close()
			if size == int(want[rel][1]):
				var sha = sha256_file(path)
				if sha == str(want[rel][2]):
					have[rel] = sha
		if progress.is_valid() and i % 100 == 0:
			progress.call(float(i) / max(1, want.size()))
	return have

# Writes one picture after checking it against the index. The same picture under another extension (an older
# build's .jpg beside a new .webp) is removed, so ArtFolder can't find the old one first.
static func write_picture(dir, rel, data: PackedByteArray, want: Dictionary) -> bool:
	if not want.has(rel) or data.size() != int(want[rel][1]) or sha256_bytes(data) != str(want[rel][2]):
		return false
	var path = str(dir).path_join(rel)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var part = path + ".part"
	var f = FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(part, path) != OK:
		DirAccess.remove_absolute(part)
		return false
	drop_twins(path)
	return true

static func drop_twins(path) -> void:
	var stem = str(path).get_basename()
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var other = stem + "." + ext
		if other != str(path) and FileAccess.file_exists(other):
			DirAccess.remove_absolute(other)

# Removes pictures an older build installed that this one no longer has (only ones the record names).
static func remove_old(dir, rels: Array) -> void:
	for rel in rels:
		var path = str(dir).path_join(rel)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

# Unpacks a whole art zip (a finished download, or one the player picked) into `dir`, keeping only entries the index
# names whose bytes match it. Returns {"ok", "error", "files": {rel: sha}}. Safe on a thread.
static func install_zip(zip_path, dir, want: Dictionary, progress = Callable()) -> Dictionary:
	var zip = ZIPReader.new()
	if zip.open(zip_path) != OK:
		return {"ok": false, "error": "That file could not be opened as a zip.", "files": {}}
	var names = zip.get_files()
	var got = {}
	var i = 0
	for name in names:
		i += 1
		var rel = str(name).trim_prefix("art/")
		if not want.has(rel):
			continue
		if write_picture(dir, rel, zip.read_file(name), want):
			got[rel] = str(want[rel][2])
		if progress.is_valid() and i % 50 == 0:
			progress.call(float(i) / max(1, names.size()))
	zip.close()
	if got.is_empty():
		return {"ok": false, "error": "That file is not the card art for Realmsworn %s. Get %s from the same release page as this game." % [
			str(manifest().get("version", "")), file_name()], "files": {}}
	return {"ok": true, "error": "", "files": got}

# Marks the install finished when every picture of the index is there: removes what the old record had and this
# build doesn't, and writes the record. Returns whether it is complete.
static func finish(dir, have: Dictionary, want: Dictionary) -> bool:
	var plan = fetch_plan(have, want)
	var old = record().get("files", {})
	var gone = []
	for rel in old:
		if not want.has(rel):
			gone.append(rel)
	remove_old(dir, gone)
	var keep = {}
	for rel in have:
		if want.has(rel):
			keep[rel] = have[rel]
	var complete = plan["fetch"].is_empty()
	save_record({"art_id": manifest().get("art_id", "") if complete else str(record().get("art_id", "partial")),
		"dir": str(dir), "files": keep})
	return complete
