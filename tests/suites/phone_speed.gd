extends "res://tests/suite.gd"
# Phone speed pass (2026-12-08): the frame rate limit's "auto" choice, the starfield hidden under an opaque
# painted backdrop, the starfield's small sky picture, and the smaller picture cache on phones.
const SettingsModel = preload("res://src/ui/settings_model.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Starfield = preload("res://src/ui/starfield.gd")

func test_frame_rate_limit_auto():
	check(SettingsModel.value({}, "max_fps") == "auto", "the default is automatic")
	check(SettingsModel.fps_limit({}, true) == SettingsModel.AUTO_PHONE_FPS, "phones draw at most 60 frames a second")
	check(SettingsModel.fps_limit({}, false) == 0, "PCs keep no limit of their own (vsync)")
	var saved = JSON.parse_string(JSON.stringify({"max_fps": 120}))
	check(SettingsModel.fps_limit(saved, true) == 120 and SettingsModel.fps_limit(saved, false) == 120, "a chosen limit is kept on both")
	check(SettingsModel.fps_limit({"max_fps": 0}, true) == 0, "No limit stays no limit on a phone")
	check(SettingsModel.fps_limit({"max_fps": "nonsense"}, true) == SettingsModel.AUTO_PHONE_FPS, "a broken value falls back to automatic")
	completed = true

func test_starfield_hidden_under_a_painting():
	var ui = make_ui(91)
	check(ui.backdrop.behind == ui.background, "the backdrop knows the starfield under it")
	ui.show_menu()
	ui.update_backdrop()
	check(ui.backdrop.current_path == "" and ui.background.visible, "home: the galaxy shows")
	ui.menus.show_champions()
	ui.update_backdrop()
	check(ui.backdrop.current_path != "", "champions: a painting")
	check(not ui.background.visible, "an opaque painting over the whole screen: the starfield is not drawn")
	ui.show_menu()
	ui.update_backdrop()
	check(ui.background.visible, "back home: the starfield is drawn again")
	ui.free()
	completed = true

func test_starfield_sky_picture():
	var sky = Starfield.new()
	sky.size = Vector2(1333, 600)
	var s = sky.sky_size()
	check(s == Vector2i(666, 300), "outside the tree: half the control's size (%s)" % s)
	check(Starfield.SKY_STEP > 0.0 and Starfield.SKY_STEP <= 0.25, "the nebula is redrawn a few times a second")
	check(not Starfield.SHADER.contains("fbm"), "the per-frame shader has no noise layers left")
	check(Starfield.SKY_SHADER.contains("fbm") and not Starfield.SKY_SHADER.contains("TIME"), "the sky shader runs on its own clock")
	sky.free()
	completed = true

func test_phone_picture_cache_is_smaller():
	for tier in CardWidget.PC_ART_CACHE:
		check(CardWidget.PHONE_ART_CACHE[tier] <= CardWidget.PC_ART_CACHE[tier], "phones keep no more %s pictures" % tier)
	completed = true
