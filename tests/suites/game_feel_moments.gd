extends "res://tests/suite.gd"
# Game feel round 6 (2026-12-12, thread "Raise game feel to a 10", ideas from the UI thread): a ring fills round a
# finger held for a long-press (press_ring.gd), a first tap on a reward eases the others down (RewardFeel.mark_pick),
# the map's stop cards ease in (AdventureFeel.ease_in) and a hub section that keeps its screen fades its content in
# (MenuScreens.hub_page). The motion runs only in the scene tree; these check the rules and that nothing moves
# outside it (tests and tools see the end state at once). tools/touch_check.gd checks the ring with a real finger.
const PressRing = preload("res://src/ui/press_ring.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")

func test_the_press_ring_fills_over_the_press_time():
	check(PressRing.fill(0.05, 0.45, 0.12) == 0.0, "nothing shows before the ring's delay (a plain tap never flashes it)")
	check(is_equal_approx(PressRing.fill(0.285, 0.45, 0.12), 0.5), "half way between the delay and the press time: half full")
	check(PressRing.fill(0.6, 0.45, 0.12) == 1.0, "full when the long-press fires")
	check(PressRing.fill(0.2, 0.1, 0.12) == 1.0, "a press time shorter than the delay is full at once")
	var ring = PressRing.new()
	ring.set_progress(0.4)
	check(is_equal_approx(ring.progress, 0.4), "the ring takes its progress")
	ring.centre_on(Vector2(300, 200))
	check((ring.position + ring.size * 0.5).distance_to(Vector2(300, 200)) < 0.01, "the ring is centred on the finger")
	ring.pop()
	check(ring.is_queued_for_deletion(), "a popped ring outside the tree is freed at once")
	ring.set_progress(0.1)
	check(ring.progress == 1.0, "an ending ring keeps its last look")
	var other = PressRing.new()
	other.drop()
	check(other.is_queued_for_deletion(), "a dropped ring is freed")
	var touch = TouchInput.new()
	touch.drop_ring()
	check(touch.ring == null, "dropping with no ring shown does nothing")
	touch.free()
	completed = true

func test_a_reward_pick_dims_the_others():
	var faces = []
	for i in range(3):
		faces.append(Control.new())
	RewardFeel.mark_pick(faces, 1)
	check(faces[1].modulate == Color.WHITE, "the chosen reward stays lit")
	check(faces[0].modulate == RewardFeel.DIM and faces[2].modulate == RewardFeel.DIM, "the others are dimmed")
	RewardFeel.mark_pick(faces, 2)
	check(faces[2].modulate == Color.WHITE and faces[1].modulate == RewardFeel.DIM, "a new pick moves the light")
	RewardFeel.mark_pick([null], 0)   # a freed face is skipped
	for f in faces:
		f.free()
	completed = true

func test_stop_cards_end_where_their_layout_put_them():
	var veil = Control.new()
	var panel = PanelContainer.new()
	veil.add_child(panel)
	panel.offset_left = -470
	panel.offset_top = 0
	AdventureFeel.ease_in(null, veil, panel, "slide")
	check(panel.offset_left == -470 and panel.offset_top == 0 and veil.modulate.a == 1.0, "outside the tree nothing moves")
	AdventureFeel.ease_in(null, veil, panel, "pop")
	check(panel.scale == Vector2.ONE, "a popup outside the tree keeps its size")
	veil.free()
	completed = true

func test_hub_sections_remember_the_last_one_drawn():
	var ui = make_ui(5)
	var content = ui.menus.hub_page("Battles", "battles", "history")
	check(ui.menus.hub_key == "battles/history/", "the hub page notes its section")
	check(content.modulate.a == 1.0, "outside the running game the content shows at once")
	ui.menus.hub_page("Battles", "battles", "runs")
	check(ui.menus.hub_key == "battles/runs/", "a new section replaces it")
	completed = true
