extends "res://tests/suite.gd"
# PC window at 1080p and clicks that land where things are drawn in full screen (Thomas, 2026-12-06).
# The drawing itself is checked on a real X screen by tools/fullscreen_click_check.gd.
const SettingsModel = preload("res://src/ui/settings_model.gd")

func test_the_pc_window_is_1080p_by_default():
	check(SettingsModel.value({}, "window_size") == "1920x1080", "a new save's window is 1920x1080")
	check(SettingsModel.value({"window_size": "1600x900"}, "window_size") == "1600x900", "a picked size is kept")
	check(SettingsModel.sizes_for(Vector2i(1920, 1080)).has("1920x1080"), "1920x1080 is offered on a 1080p screen")
	completed = true

func test_window_fits_the_screen_keeping_its_shape():
	var cases = [
		[Vector2i(1920, 1080), Vector2i(2560, 1400), Vector2i(1920, 1080)],   # room to spare: as asked
		[Vector2i(1920, 1080), Vector2i(1920, 1040), Vector2i(1763, 992)],    # 1080p screen with a taskbar and title bar: still 16:9
		[Vector2i(1920, 1080), Vector2i(1366, 728), Vector2i(1208, 680)],     # small laptop
		[Vector2i(1280, 800), Vector2i(1920, 1040), Vector2i(1280, 800)],     # smaller windows stay as they are
	]
	for c in cases:
		var got = SettingsModel.window_fit(c[0], c[1])
		check(got == c[2], "%s on a %s screen is %s (got %s)" % [c[0], c[1], c[2], got])
		check(got.x <= c[1].x and got.y + SettingsModel.TITLE_BAR <= c[1].y, "and fits with its title bar")
		check(abs(float(got.x) / got.y - float(c[0].x) / c[0].y) < 0.01, "and keeps its shape")
	completed = true

func test_layout_change_waits_until_godot_has_finished_resizing():
	# Changing the content scale inside size_changed let the rest of Godot's own window update put the picture back
	# where the old scale had it (squeezed between bars) while clicks used the new one: it must run deferred.
	# The window code lives in src/ui/window_fit.gd since the 2026-12-18 refactor (main.gd forwards to it).
	var text = FileAccess.get_file_as_string("res://src/ui/window_fit.gd")
	check(text.contains("size_changed.connect(ui.fit_window_shape, CONNECT_DEFERRED)"), "the screen-shape fit runs after the resize, not inside it")
	var both = text + FileAccess.get_file_as_string("res://src/ui/main.gd")
	check(not both.contains("size_changed.connect(fit_window_shape)") and not both.contains("size_changed.connect(ui.fit_window_shape)"), "and nowhere inside it")
	completed = true

func test_tools_keep_their_own_window_size():
	var ui = make_ui(72)
	check(not ui.owns_window(), "a test hosts the game")
	ui._apply_window({})   # headless: leaves the window alone and must not fail
	check(ui._window_size_applied == "-", "no window size applied outside the real game")
	completed = true
