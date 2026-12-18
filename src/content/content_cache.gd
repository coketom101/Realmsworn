extends RefCounted
# Faster start-up (perf thread, 2026-12-07). The base content and the bundled packs are the same on every start of a
# given build, yet loading them means parsing about 11 MB of JSON, turning its numbers into ints and validating every
# pack entry: about 1.1 s on a desktop and several seconds on a phone, on every start and every content reload. The
# first load does that work as before and keeps the result in one compressed file under user://content_cache; later
# loads read that file instead (about a quarter of the time). The file is named after a hash of every content file it
# was made from (paths and bytes, pack manifests included), the game version and the loader's own scripts where they
# can be read, so a change to any of them makes a new file. Player packs (user://packs) are never cached: they load
# and validate as before, after the bundled ones. Only the bundled packs at the head of the load order are cached.
const CardDB = preload("res://src/engine/card_db.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const FORMAT = 1
const MAGIC = "RWCC"
const KEEP = 3   # cache files kept
# The scripts whose rules decide what loads (in an exported game they cannot be read; the version stands in for them).
const LOADER_SCRIPTS = ["res://src/engine/card_db.gd", "res://src/content/validator.gd", "res://src/content/validator_rules.gd",
	"res://src/content/validator_adventure.gd", "res://src/content/vocabulary.gd",
	"res://src/packs/pack_manager.gd", "res://src/content/content_cache.gd"]

static var enabled = true
static var dir = "user://content_cache"   # tests point it elsewhere
static var last = ""   # "hit", "miss" or "off": what the last load did (tests, tools)
static var last_key = ""   # the hash the last load_base used ("" when the cache was off)

# Loads `base_dir` and the bundled packs at the head of the pack load order into `db`, from the cache when it can.
# Returns {"ok": the base content loaded, "packs": how many packs of the load order are in, "problems": theirs}
# (problems are worded as PackManager.load_into words them; it loads the rest of the order).
static func load_base(db, packs, base_dir = "res://content/base") -> Dictionary:
	var head = []
	if packs != null:
		for id in packs.load_order():
			if not packs.is_bundled(id):
				break
			head.append(id)
	if not enabled:
		last = "off"
		last_key = ""
		return _load(db, packs, base_dir, head)
	var key = _key(packs, base_dir, head)
	last_key = key
	var path = dir.path_join("content_%s.bin" % key)
	var done = _restore(db, packs, path, head)
	if not done.is_empty():
		last = "hit"
		return done
	last = "miss"
	done = _load(db, packs, base_dir, head)
	if done["ok"]:
		_save(db, packs, path, done, head)
	return done

# The plain way: what main.reload_content and PackManager.load_into did before the cache.
static func _load(db, packs, base_dir, head) -> Dictionary:
	if not db.load_pack(base_dir):
		return {"ok": false, "packs": 0, "problems": []}
	var problems = []
	for id in head:
		for p in db.load_user_pack(packs.pack_dir(id), id + ":"):
			problems.append("[%s] %s" % [packs.manifest(id)["name"], p])
	return {"ok": true, "packs": head.size(), "problems": problems}

static func _key(packs, base_dir, head) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(("%d|%s|%s|%s" % [FORMAT, str(ProjectSettings.get_setting("application/config/version", "")), base_dir,
		",".join(PackedStringArray(head))]).to_utf8_buffer())
	for s in LOADER_SCRIPTS:
		if FileAccess.file_exists(s):
			ctx.update(FileAccess.get_file_as_bytes(s))
	var files = []
	for kind in CardDB.PACK_KINDS:
		files.append_array(CardDB.content_files(base_dir, kind))
	for id in head:
		var pdir = packs.pack_dir(id)
		files.append("%s/pack.json" % pdir)
		for kind in CardDB.USER_KINDS:
			files.append_array(CardDB.content_files(pdir, kind))
	for f in files:
		ctx.update(("\n%s\n" % f).to_utf8_buffer())
		ctx.update(FileAccess.get_file_as_bytes(f))
	return ctx.finish().hex_encode()

# A cheap signature of packs that are not cached (player packs, the studio's own): every file's path, size and
# modified time, so a change to any of them changes it. Used with last_key to name the whole loaded content.
static func pack_signature(packs, ids) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(("%d" % ids.size()).to_utf8_buffer())
	for id in ids:
		var pdir = packs.pack_dir(id)
		var files = ["%s/pack.json" % pdir, "%s/overrides.json" % pdir]
		for kind in CardDB.USER_KINDS:
			files.append_array(CardDB.content_files(pdir, kind))
		for f in files:
			var size = -1
			if FileAccess.file_exists(f):
				var h = FileAccess.open(f, FileAccess.READ)
				size = h.get_length() if h != null else -1
			ctx.update(("\n%s|%s|%d|%d" % [id, f, size, FileAccess.get_modified_time(f) if size >= 0 else 0]).to_utf8_buffer())
	return ctx.finish().hex_encode()

# The pack pictures (relics, powers, items, keywords) that loading the head packs registered with ArtFolder.
static func _pictures(db, packs, head) -> Array:
	var out = []
	for id in head:
		var pdir = packs.pack_dir(id)
		for kind in ArtFolder.PACK_PICTURE_KINDS:
			var table = db.get(kind)
			for eid in table:
				if not str(eid).begins_with(id + ":"):
					continue
				var image = table[eid].get("image")
				out.append([kind, eid, "%s/%s" % [pdir, image] if typeof(image) == TYPE_STRING else ""])
	return out

static func _save(db, packs, path, done, head):
	var tables = {}
	for kind in CardDB.PACK_KINDS:
		tables[kind] = db.get(kind)
	var data = {"format": FORMAT, "tables": tables, "art_files": db.art_files, "music_files": db.music_files,
		"problems": done["problems"], "packs": done["packs"], "pictures": _pictures(db, packs, head)}
	var raw = var_to_bytes(data)
	var packed = raw.compress(FileAccess.COMPRESSION_ZSTD)
	DirAccess.make_dir_recursive_absolute(dir)
	# written beside, then renamed: a start that reads it never sees half a file (tests run several games at once)
	var tmp = "%s.%d_%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_32(raw.size())
	f.store_buffer(_md5(raw))
	f.store_buffer(packed)
	f.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return
	# a few files are enough (a game with some bundled packs turned off has its own): older ones go
	var kept = []
	for name in DirAccess.get_files_at(dir):
		if name.begins_with("content_") and name.ends_with(".bin"):
			kept.append([FileAccess.get_modified_time(dir.path_join(name)), name])
	kept.sort()
	for i in range(kept.size() - KEEP):
		if dir.path_join(kept[i][1]) != path:
			DirAccess.remove_absolute(dir.path_join(kept[i][1]))

static func _md5(bytes: PackedByteArray) -> PackedByteArray:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(bytes)
	return ctx.finish()

static func _restore(db, packs, path, head) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var bytes = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 24 or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {}
	var size = bytes.decode_u32(4)
	var sum = bytes.slice(8, 24)
	var raw = bytes.slice(24).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size or _md5(raw) != sum:
		return {}
	var data = bytes_to_var(raw)
	if typeof(data) != TYPE_DICTIONARY or int(data.get("format", 0)) != FORMAT or int(data.get("packs", -1)) != head.size():
		return {}
	var tables = data.get("tables", {})
	for kind in CardDB.PACK_KINDS:
		if typeof(tables.get(kind)) != typeof(db.get(kind)):
			return {}
	db.invalidate_champion_index()
	for kind in CardDB.PACK_KINDS:
		db.set(kind, tables[kind])
	db.art_files = data["art_files"]
	db.music_files = data["music_files"]
	for p in data["pictures"]:
		if p[2] != "":
			ArtFolder.add_pack_picture(p[0], p[1], p[2])
		else:
			ArtFolder.remove_pack_picture(p[0], p[1])
	return {"ok": true, "packs": head.size(), "problems": data["problems"]}

# Removes every cache file (tests; the Packs screen could offer it).
static func clear():
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
