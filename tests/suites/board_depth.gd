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

func test_3d_cards_keep_what_animations_put_on_them():
	var B3 = load("res://src/ui/board3d.gd")
	var w = Control.new()
	var peek = Control.new()
	peek.name = "HandPeek"
	w.add_child(peek)
	var number = Control.new()   # a damage number, buff chevrons, ice...
	w.add_child(number)
	B3.hide_2d(w)
	check(w.visibility_layer == B3.HIDE_LAYER and peek.visibility_layer == B3.HIDE_LAYER, "the card and its face parts are hidden")
	check(number.visibility_layer == 1, "an animation on the card stays")
	check(number.z_index == B3.OVERLAY_Z and not number.z_as_relative, "and is drawn over the 3D card")
	B3.hide_2d(w, false)
	check(w.visibility_layer == 1 and peek.visibility_layer == 1, "shown again when the 3D card lands")
	check(number.z_index == 0 and number.z_as_relative, "the animation goes back to its own layer")
	w.free()
	completed = true

func test_only_lunges_and_lifts_raise_a_unit_into_3d():
	var B3 = load("res://src/ui/board3d.gd")
	var w = Control.new()
	check(B3._lift_of(w) == 0.0, "a unit at rest stays flat")
	w.position = Vector2(40, 0)
	check(B3._lift_of(w) == 0.0, "a row sliding aside to make room stays flat")
	w.position = Vector2(0, -60)
	check(B3._lift_of(w) > 0.0, "a lunge up the table rises")
	w.position = Vector2.ZERO
	w.scale = Vector2(1.3, 1.3)
	check(B3._lift_of(w) > 0.0, "a landing (scaled up) rises")
	w.free()
	completed = true

func test_layers_over_the_battle_stay_in_front_of_the_tilt():
	var ui = make_ui(22)
	var page: Node = ui
	var veil = Control.new()
	veil.z_index = 50   # the VS intro's place
	page.add_child(veil)
	BoardDepth._lift_front(ui, true)
	check(veil.z_index >= 60, "the VS intro is drawn flat in front of the tilted table")
	BoardDepth._lift_front(ui, false)
	check(veil.z_index == 50, "and goes back when the board is flat again")
	completed = true

func test_the_upright_hand_meets_the_tilted_table_where_it_shows():
	var r = Rect2(100, 50, 800, 500)
	var mid = r.position + r.size * Vector2(0.5, 0.6)
	check(BoardDepth.shown_point(r, mid).distance_to(BoardDepth.screen_point(r, mid)) < 0.5, "on the table: where the camera shows it")
	var hand = Vector2(500, r.end.y + r.size.y * 0.3)
	check(BoardDepth.shown_point(r, hand) == hand, "in your hand, below the tilt: where it is")
	var side = Vector2(40, 300)
	check(BoardDepth.shown_point(r, side) == side, "beside the table: where it is")
	var B3 = load("res://src/ui/board3d.gd")
	var w = Control.new()
	check(B3.flight_turn(w) == -1.0, "a unit not played from your hand is not turning")
	w.set_meta("hand_flight", [0.4, Engine.get_process_frames()])
	check(is_equal_approx(B3.flight_turn(w), 0.4), "a unit flying from your hand reports how far it has turned")
	w.set_meta("hand_flight", [1.0, Engine.get_process_frames() - B3.FLIGHT_STALE - 5])
	check(B3.flight_turn(w) == -1.0, "a report left behind by a tween that has gone no longer counts")
	w.free()
	completed = true
