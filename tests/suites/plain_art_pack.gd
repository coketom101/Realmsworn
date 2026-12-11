extends "res://tests/suite.gd"
# Plain WebP pictures in the phone art pack (2026-12-11): tools/android/stage_project.py --split-art writes the pack's
# pictures as plain .webp files (no Godot import) and tools/android/make_art_pack.gd packs them as they are. Inside a
# mounted .pck the game must find them by id and read them through FileAccess, like the PC build's art folder.
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const SRC = "user://plain_art_pack_test"
const ROOT = "res://plain_art_pack_test"   # where the pack puts its pictures

func _remove_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

func test_plain_webp_pictures_load_from_a_mounted_pack():
	DirAccess.make_dir_recursive_absolute(SRC)
	var img = Image.create(184, 237, false, Image.FORMAT_RGB8)
	img.fill(Color(0.6, 0.2, 0.1))
	var webp = SRC.path_join("base--plain_test.webp")
	check(img.save_webp(webp, true, 0.5) == OK, "a lossy WebP picture is written")
	var pck_path = SRC.path_join("art.pck")
	var pck = PCKPacker.new()
	pck.pck_start(pck_path)
	pck.add_file(ROOT + "/cards/base--plain_test.webp", ProjectSettings.globalize_path(webp))
	pck.flush()
	check(ProjectSettings.load_resource_pack(pck_path), "the pack mounts")
	ArtFolder.roots_override = [ROOT]
	ArtFolder.reset()
	var path = ArtFolder.find("cards", "base:plain_test")
	check(path == ROOT + "/cards/base--plain_test.webp", "the picture is found by its id: " + path)
	check(not ArtFolder.is_imported(path), "a plain file, not an imported texture")
	check(ArtFolder.picture_files(ROOT + "/cards") == ["base--plain_test.webp"], "and counted once")
	var back = ArtFolder.load_image(path)
	check(back is Image and back.get_width() == 184 and back.get_height() == 237, "it reads back at its own size")
	CardWidget.clear_art_cache()
	var tex = CardWidget.card_texture(path, 120)
	check(tex is Texture2D and tex.get_width() > 0, "a card draws it")
	CardWidget.clear_art_cache()
	ArtFolder.roots_override = []
	ArtFolder.reset()
	_remove_tree(SRC)
	completed = true
