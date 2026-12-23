extends "res://tests/suite.gd"
# Memory use (2026-12-09, Thomas: "the amount of ram usage is too high"; measured with tools/memory_walk.gd): the card
# picture cache and the painted effect cache stay under a memory budget, the display font's letter sheets are trimmed
# on a new screen, and a PC build that carries its pictures and audio inside lets an older version's downloads go.
const CardWidget = preload("res://src/ui/card_widget.gd")
const PaintedFx = preload("res://src/ui/vfx/painted_fx.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const PcArt = preload("res://src/content/pc_art.gd")
const MusicPack = preload("res://src/content/music_pack.gd")

const ROOT = "user://memory_caps_test"

func _pics(n):
	var out = []
	for id in db.cards:
		var f = db.art_file(id)
		if f != "" and not out.has(f) and f.ends_with(".jpg"):
			out.append(f)
		if out.size() >= n:
			break
	return out

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

func _write(path, text = "x"):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func test_card_pictures_stay_under_the_memory_budget():
	CardWidget.clear_art_cache()
	var keep = CardWidget.art_cache_mb
	CardWidget.art_cache_mb = 1.0   # a thumbnail (224 px wide) is ~0.25 MB
	var pics = _pics(8)
	for f in pics:
		CardWidget.card_texture(f, 100)
	check(CardWidget.art_cache_used_mb() <= 1.0, "cache holds %.2f MB" % CardWidget.art_cache_used_mb())
	check(CardWidget.art_cache_used_mb() > 0.0, "the newest pictures stay")
	var loads = CardWidget.art_loads
	CardWidget.card_texture(pics[-1], 100)
	check(CardWidget.art_loads == loads, "the most recent picture is still cached")
	CardWidget.card_texture(pics[0], 100)
	check(CardWidget.art_loads == loads + 1, "the oldest picture was let go")
	CardWidget.art_cache_mb = keep
	CardWidget.clear_art_cache()
	check(CardWidget.art_cache_used_mb() == 0.0, "clearing the cache resets its size")
	completed = true

func test_budget_matches_the_device():
	check(CardWidget.PHONE_ART_CACHE_MB < CardWidget.PC_ART_CACHE_MB, "phones keep fewer pictures")
	check(PaintedFx.PHONE_CACHE_MB < PaintedFx.PC_CACHE_MB, "phones keep fewer effect paintings")
	completed = true

func test_effect_paintings_stay_under_the_memory_budget():
	var keep = PaintedFx.cache_mb
	PaintedFx._tex.clear()
	PaintedFx._tex_bytes = 0
	PaintedFx.cache_mb = 2.5   # a 512 px painting is 1 MB
	var ids = ["impact_burst", "orb_shatter", "flame_wisp", "smoke_puff"]
	for id in ids:
		check(PaintedFx.painted(id), "%s is a painting" % id)
		check(PaintedFx.texture(id) != null, "%s draws" % id)
	check(PaintedFx.cache_used_mb() <= 2.5, "cache holds %.2f MB" % PaintedFx.cache_used_mb())
	check(PaintedFx._tex.has(ids[-1]), "the newest painting stays")
	check(not PaintedFx._tex.has(ids[0]), "the oldest painting was let go")
	# the code-made stand-ins are kept apart, made once and never let go (game feel: remaking one cost 70 ms mid-fight)
	PaintedFx.cache_mb = 0.0
	for id in PaintedFx.BUILTINS:
		check(PaintedFx.texture(id) != null, "%s draws" % id)
		check(not PaintedFx._tex.has(id), "%s stays out of the paintings' cache" % id)
		check(is_same(PaintedFx.texture(id), PaintedFx.texture(id)), "%s is made once" % id)
	PaintedFx._tex.clear()
	PaintedFx._tex_bytes = 0
	PaintedFx.cache_mb = keep
	completed = true

# The limit is for all faces together: sheets of the interface font count too (they once had a limit each).
func test_the_letter_sheet_limit_counts_every_face():
	var ui_font = UITheme.ui_font(600, 1)
	var base = UITheme._fonts.get("ui_base_600")
	if not base is FontFile or not UITheme._base_font() is FontFile:
		completed = true
		return
	UITheme.trim_font_cache(0)
	for size in range(8, 28):
		UITheme._base_font().get_string_size("Every face", HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		ui_font.get_string_size("Every face", HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var a = UITheme._sheets(UITheme._base_font())
	var b = UITheme._sheets(base)
	check(a >= 20 and b >= 20, "both faces have sheets (%d and %d)" % [a, b])
	check(UITheme.trim_font_cache(a + b - 1), "together they are over a limit that neither reaches alone")
	check(UITheme._sheets(base) == 0 and UITheme._sheets(UITheme._base_font()) == 0, "and both are let go")
	completed = true

func test_font_letter_sheets_are_trimmed():
	var f = UITheme._base_font()
	if not f is FontFile:
		completed = true   # no display font in this run
		return
	for size in range(8, 40):
		f.get_string_size("Realmsworn", HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var n = 0
	for c in range(f.get_cache_count()):
		n += f.get_size_cache_list(c).size()
	check(n >= 32, "%d letter sizes cached" % n)
	check(not UITheme.trim_font_cache(1000), "under the limit nothing is trimmed")
	check(UITheme.trim_font_cache(10), "over the limit the sheets are let go")
	var left = 0
	for c in range(f.get_cache_count()):
		left += f.get_size_cache_list(c).size()
	check(left < n, "%d sizes left of %d" % [left, n])
	check(f.get_string_size("Realmsworn", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 0, "text still measures after a trim")
	completed = true

func test_pictures_inside_let_an_old_download_go():
	var dir = ROOT.path_join("art_inside")
	_remove_tree(dir)
	PcArt.folder = dir
	PcArt.manifest_path = dir.path_join("no_pc_art.json")   # this build has no download: the pictures are inside
	PcArt.store_override = false
	PcArt.reread()
	var art = dir.path_join("game/art")
	_write(art.path_join("cards/base--a.jpg"))    # downloaded, and the build now ships base--a.webp
	_write(art.path_join("cards/base--a.webp"))
	_write(art.path_join("cards/base--b.jpg"))    # downloaded, no new twin: kept
	_write(art.path_join("cards/base--mine.png"))  # the player's own picture: never touched
	PcArt.save_record({"art_id": "old", "dir": art, "files": {"cards/base--a.jpg": "x", "cards/base--b.jpg": "y"}})
	check(PcArt.status() == "inside", "the build carries its pictures")
	check(PcArt.drop_download() == 1, "one old picture removed")
	check(not FileAccess.file_exists(art.path_join("cards/base--a.jpg")), "the .jpg that would hide the new .webp is gone")
	check(FileAccess.file_exists(art.path_join("cards/base--a.webp")), "the build's picture stays")
	check(FileAccess.file_exists(art.path_join("cards/base--b.jpg")), "a picture with no new twin stays")
	check(FileAccess.file_exists(art.path_join("cards/base--mine.png")), "the player's picture stays")
	check(not FileAccess.file_exists(PcArt.record_path()), "the record is gone")
	check(PcArt.drop_download() == 0, "nothing more to do next time")
	PcArt.folder = "user://"
	PcArt.manifest_path = PcArt.MANIFEST
	PcArt.store_override = null
	PcArt.reread()
	_remove_tree(dir)
	completed = true

func test_split_builds_keep_their_download():
	var dir = ROOT.path_join("art_split")
	_remove_tree(dir)
	PcArt.folder = dir
	PcArt.manifest_path = dir.path_join("pc_art.json")
	PcArt.store_override = false
	_write(PcArt.manifest_path, JSON.stringify({"art_id": "new", "file": "realmsworn-9.9-pc-art.zip"}))
	PcArt.reread()
	var art = dir.path_join("game/art")
	_write(art.path_join("cards/base--a.jpg"))
	_write(art.path_join("cards/base--a.webp"))
	PcArt.save_record({"art_id": "old", "dir": art, "files": {"cards/base--a.jpg": "x"}})
	check(PcArt.drop_download() == 0, "a build with an art download leaves it alone")
	check(FileAccess.file_exists(art.path_join("cards/base--a.jpg")), "picture kept")
	PcArt.folder = "user://"
	PcArt.manifest_path = PcArt.MANIFEST
	PcArt.store_override = null
	PcArt.reread()
	_remove_tree(dir)
	completed = true

func test_audio_inside_lets_an_old_pack_go():
	var dir = ROOT.path_join("audio_inside")
	_remove_tree(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	MusicPack.folder = dir
	MusicPack.manifest_path = dir.path_join("no_music_pack.json")
	MusicPack.reread()
	_write(dir.path_join("realmsworn-music-abc.pck"))
	_write(MusicPack.record_path(), JSON.stringify({"music_id": "old", "file": "realmsworn-music-abc.pck"}))
	check(not MusicPack.mount_installed(), "nothing is mounted over the build's own music")
	check(not FileAccess.file_exists(dir.path_join("realmsworn-music-abc.pck")), "the old pack file is removed")
	check(not FileAccess.file_exists(MusicPack.record_path()), "and its record")
	MusicPack.folder = "user://"
	MusicPack.manifest_path = MusicPack.MANIFEST
	MusicPack.mounted = ""
	MusicPack.reread()
	_remove_tree(ROOT)
	completed = true
