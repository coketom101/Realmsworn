extends "res://tests/suite.gd"
# Phone speed and memory pass (2026-12-10). Settings > Display "Graphics engine" (src/ui/graphics_engine.gd, phone speed and memory pass 2026-12-10): the
# choice lives in a project settings override file that project.godot names, so Godot reads it before it picks the
# renderer; Standard removes the file, Light (OpenGL) asks for the Compatibility renderer on PC and phones.
const GraphicsEngine = preload("res://src/ui/graphics_engine.gd")
const TEST_PATH = "user://graphics_engine_test.cfg"
const CardWidget = preload("res://src/ui/card_widget.gd")
const THUMBS = "user://thumb_trim_test"

func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func test_choice_is_written_where_godot_reads_it():
	check(str(ProjectSettings.get_setting("application/config/project_settings_override", "")) == GraphicsEngine.PATH,
		"project.godot names the override file")
	check(int(ProjectSettings.get_setting("rendering/rendering_device/staging_buffer/max_size_mb", 0)) == 32,
		"the renderer's upload buffer is capped at 32 MB (Godot's default 128 held ~115 MB on a phone screen)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	check(GraphicsEngine.chosen(TEST_PATH) == "auto", "no file: Standard")
	check(GraphicsEngine.choose("opengl", TEST_PATH), "Light (OpenGL) is saved")
	var cfg = ConfigFile.new()
	check(cfg.load(TEST_PATH) == OK, "the file is a config file Godot can read")
	for k in GraphicsEngine.KEYS:
		check(cfg.get_value("rendering", k, "") == "gl_compatibility", "it sets " + k)
	check(GraphicsEngine.chosen(TEST_PATH) == "opengl", "and reads back as Light")
	check(GraphicsEngine.choose("auto", TEST_PATH) and not FileAccess.file_exists(TEST_PATH), "Standard removes the file")
	check("Restart" in GraphicsEngine.note("opengl", "vulkan"), "a waiting change asks for a restart")
	check(not "Restart" in GraphicsEngine.note("opengl", "opengl"), "no restart once it runs")
	check(GraphicsEngine.note("auto", "none") != "", "the note reads without a renderer (headless)")
	completed = true

func test_settings_display_tab_has_the_choice():
	var ui = make_ui(41)
	var had = FileAccess.file_exists(GraphicsEngine.PATH)
	check(not had, "no graphics file left over in the test user folder")
	ui.menus.show_settings()
	ui.menus.settings_screen.open_advanced("display")
	var light = _newest(ui, "GraphicsEngine_opengl")
	var standard = _newest(ui, "GraphicsEngine_auto")
	check(light is Button and standard is Button, "Display shows Standard and Light")
	if light is Button:
		light.pressed.emit()
		check(GraphicsEngine.chosen() == "opengl", "pressing Light saves it for the next start")
	standard = _newest(ui, "GraphicsEngine_auto")
	if standard is Button:
		standard.pressed.emit()
	check(GraphicsEngine.chosen() == "auto" and not FileAccess.file_exists(GraphicsEngine.PATH), "Standard puts it back")
	completed = true

# The saved thumbnails folder (user://art_thumbs) stays within its disk budget: oldest files go first.
func test_saved_thumbnails_are_trimmed_to_their_budget():
	DirAccess.make_dir_recursive_absolute(THUMBS)
	for f in DirAccess.get_files_at(THUMBS):
		DirAccess.remove_absolute(THUMBS.path_join(f))
	var chunk = PackedByteArray()
	chunk.resize(100 * 1024)
	for i in range(20):   # 20 files of 100 KB = ~1.95 MB
		var f = FileAccess.open(THUMBS.path_join("small_%02d.img" % i), FileAccess.WRITE)
		f.store_buffer(chunk)
		f.close()
	FileAccess.open(THUMBS.path_join("keep.txt"), FileAccess.WRITE).store_string("not a thumbnail")
	var r = CardWidget.trim_thumbs(4.0, THUMBS)
	check(r[0] == 0 and DirAccess.get_files_at(THUMBS).size() == 21, "under the budget nothing goes")
	r = CardWidget.trim_thumbs(1.0, THUMBS)
	var left = Array(DirAccess.get_files_at(THUMBS)).filter(func(n): return n.ends_with(".img"))
	check(r[1] <= 1.0 * CardWidget.THUMB_TRIM_TO + 0.001, "over the budget it trims to %.0f%% of it (%.2f MB left)" % [CardWidget.THUMB_TRIM_TO * 100, r[1]])
	check(left.size() == 20 - r[0] and r[0] > 0, "files were removed (%d)" % r[0])
	check(FileAccess.file_exists(THUMBS.path_join("keep.txt")), "only .img thumbnails are touched")
	check(CardWidget.PHONE_THUMB_MB < CardWidget.PC_THUMB_MB, "phones keep a smaller folder")
	for f in DirAccess.get_files_at(THUMBS):
		DirAccess.remove_absolute(THUMBS.path_join(f))
	DirAccess.remove_absolute(THUMBS)
	completed = true
