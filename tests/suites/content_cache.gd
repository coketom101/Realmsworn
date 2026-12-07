extends "res://tests/suite.gd"
# The content cache (src/content/content_cache.gd): base content and bundled packs load from one saved file when
# nothing changed. Loading from it must give exactly what the plain load gives, and any change must miss it.
const ContentCache = preload("res://src/content/content_cache.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const ROOT = "user://content_cache_test"

func _use(name) -> String:
	var d = ROOT.path_join(name)
	_remove_tree(d)
	DirAccess.make_dir_recursive_absolute(d)
	ContentCache.dir = d.path_join("cache")
	ContentCache.enabled = true
	return d

func _done():
	ContentCache.dir = "user://content_cache"
	ContentCache.enabled = true
	_remove_tree(ROOT)

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

# Everything a load leaves behind, as bytes (types included: an int that came back as a float would differ).
func _load(base_dir, packs_dir, bundled) -> Dictionary:
	var fresh = CardDB.new()
	var packs = PackManager.new(packs_dir, bundled)
	var pics_before = ArtFolder.pack_pictures.duplicate()
	var head = ContentCache.load_base(fresh, packs, base_dir)
	var problems = packs.load_into(fresh, head["packs"], head["problems"]) if head["ok"] else []
	var tables = {}
	for kind in CardDB.PACK_KINDS:
		tables[kind] = fresh.get(kind)
	var pics = ArtFolder.pack_pictures.duplicate()
	ArtFolder.pack_pictures = pics_before
	return {"ok": head["ok"], "how": ContentCache.last, "db": fresh,
		"bytes": var_to_bytes([tables, fresh.art_files, fresh.music_files, problems, pics])}

func test_cached_load_is_the_plain_load():
	var d = _use("same")
	ContentCache.enabled = false
	var plain = _load("res://content/base", d.path_join("packs"), "res://content/packs")
	ContentCache.enabled = true
	var first = _load("res://content/base", d.path_join("packs"), "res://content/packs")
	var again = _load("res://content/base", d.path_join("packs"), "res://content/packs")
	check(plain["how"] == "off" and first["how"] == "miss" and again["how"] == "hit", "plain, then made, then read from the cache")
	check(first["bytes"] == plain["bytes"], "the first (cache-making) load is the plain load")
	check(again["bytes"] == plain["bytes"], "the load from the cache is exactly the plain load (types too)")
	check(again["db"].champions.size() == plain["db"].champions.size() and again["db"].champions.size() > 200, "every champion of base and the bundled packs")
	check(typeof(again["db"].cards.values()[0].get("cost")) == TYPE_INT, "numbers are still ints")
	_done()
	completed = true

func _write(path, text):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _card_file(cost) -> String:
	return JSON.stringify({"schema_version": 1, "cards": [{"id": "base:cache_probe", "name": "Probe", "type": "unit", "cost": cost, "power": 1, "health": 1}]})

func test_a_changed_file_or_a_new_fragment_misses_the_cache():
	var d = _use("change")
	var base = d.path_join("base")
	_write(base.path_join("cards.json"), _card_file(2))
	var a = _load(base, d.path_join("packs"), "")
	var b = _load(base, d.path_join("packs"), "")
	check(a["how"] == "miss" and b["how"] == "hit", "a small base: made, then read")
	check(b["db"].cards["base:cache_probe"]["cost"] == 2, "its card")
	_write(base.path_join("cards.json"), _card_file(3))
	var c = _load(base, d.path_join("packs"), "")
	check(c["how"] == "miss" and c["db"].cards["base:cache_probe"]["cost"] == 3, "a changed file is read again")
	_write(base.path_join("cards/extra.json"), JSON.stringify({"schema_version": 1, "cards": [{"id": "base:cache_extra", "name": "Extra", "type": "unit", "cost": 1, "power": 1, "health": 1}]}))
	var e = _load(base, d.path_join("packs"), "")
	check(e["how"] == "miss" and e["db"].cards.has("base:cache_extra"), "a new fragment file is read")
	_done()
	completed = true

func test_a_broken_cache_file_is_ignored():
	var d = _use("broken")
	var base = d.path_join("base")
	_write(base.path_join("cards.json"), _card_file(4))
	var a = _load(base, d.path_join("packs"), "")
	for name in DirAccess.get_files_at(ContentCache.dir):
		var f = FileAccess.open(ContentCache.dir.path_join(name), FileAccess.READ_WRITE)
		f.seek(40)
		f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]))
		f.close()
	var b = _load(base, d.path_join("packs"), "")
	check(b["how"] == "miss" and b["bytes"] == a["bytes"], "a damaged file is made again, content unchanged")
	var c = _load(base, d.path_join("packs"), "")
	check(c["how"] == "hit" and c["bytes"] == a["bytes"], "and read from the new file next time")
	_done()
	completed = true

func test_broken_base_content_is_never_cached():
	var d = _use("bad")
	var base = d.path_join("base")
	_write(base.path_join("cards.json"), "{not json")
	var a = _load(base, d.path_join("packs"), "")
	var b = _load(base, d.path_join("packs"), "")
	check(not a["ok"] and not b["ok"] and b["how"] == "miss", "a base with errors loads plainly every time")
	_done()
	completed = true
