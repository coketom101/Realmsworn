extends "res://tests/suite.gd"
# Light 3D battle board prototypes (2026-12-08, Thomas: "show me some concepts and looks"): Settings > Display
# "Battle board" (board_style). Flat (2D) stays the default; the tilted table maps taps back through its camera.
const SettingsModel = preload("res://src/ui/settings_model.gd")
const BoardDepth = preload("res://src/ui/board_depth.gd")

func test_flat_is_the_default_and_every_style_is_offered():
	check(SettingsModel.value({}, "board_style") == "flat", "the 2D board by default")
	var offered = SettingsModel.CHOICES["board_style"].map(func(c): return c[0])
	check(offered == BoardDepth.STYLES, "every style is a choice")
	check(SettingsModel.TAB_KEYS["display"].has("board_style"), "it is on the Display tab")
	completed = true

func test_the_tilt_camera_and_its_inverse_agree():
	var cam = BoardDepth.camera()
	var inv = BoardDepth.uncamera()
	# your edge stays where the flat table had it (spread a little), the far edge pulls in and drops
	var bl = BoardDepth.apply3(cam, Vector2(0, 1))
	var tl = BoardDepth.apply3(cam, Vector2(0, 0))
	check(bl.distance_to(Vector2(-BoardDepth.TILT_SPREAD, 1)) < 0.0001, "near left corner")
	check(tl.distance_to(Vector2(BoardDepth.TILT_INSET, BoardDepth.TILT_DROP)) < 0.0001, "far left corner")
	for p in [Vector2(0.5, 0.5), Vector2(0.1, 0.9), Vector2(0.9, 0.2), Vector2(0.33, 0.05)]:
		var back = BoardDepth.apply3(inv, BoardDepth.apply3(cam, p))
		check(back.distance_to(p) < 0.0001, "round trip %s" % p)
	# far rows are drawn smaller than near ones (perspective)
	var far_w = BoardDepth.apply3(cam, Vector2(1, 0.1)).x - BoardDepth.apply3(cam, Vector2(0, 0.1)).x
	var near_w = BoardDepth.apply3(cam, Vector2(1, 0.9)).x - BoardDepth.apply3(cam, Vector2(0, 0.9)).x
	check(far_w < near_w, "the far side is narrower")
	completed = true

func test_a_tap_lands_on_the_flat_spot_under_it():
	var region = Rect2(200, 50, 800, 500)
	var flat = Vector2(600, 180)
	var shown = BoardDepth.screen_point(region, flat)
	check(shown != flat, "the tilt moves the far half of the table")
	var back = BoardDepth.flat_point(region, shown)
	check(back != null and back.distance_to(flat) < 0.01, "the tap maps back to the flat table")
	check(BoardDepth.flat_point(region, Vector2(202, 52)) == null, "a tap on the dark beyond the far corner hits nothing")
	completed = true

func test_flat_adds_nothing_to_a_battle():
	var ui = make_ui(21)
	BoardDepth.style = "flat"
	BoardDepth.dress(ui)
	var page: Node = ui
	var extra = page.get_children().filter(func(c): return str(c.name).begins_with("BoardTilt") or str(c.name).begins_with("BoardLamp"))
	check(extra.is_empty(), "no tilt or lamp layer on the flat board")
	var ev = InputEventMouseButton.new()
	ev.position = Vector2(400, 300)
	check(not BoardDepth.remap_input(ui, ev), "input passes straight through")
	completed = true
