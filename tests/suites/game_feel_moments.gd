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

func test_a_ranked_foe_gets_a_stamp_on_the_vs_intro():
	var VsIntro = load("res://src/ui/vs_intro.gd")
	var ui = make_ui(7)
	var info = {"sides": [{"name": "You", "cards": []}, {"name": "The Ash Tyrant", "cards": [], "kind": "boss"}]}
	var sides = VsIntro.plan(ui.db, info, 0)
	check(sides[1]["rank"] == "boss" and sides[0]["rank"] == "", "the boss's side is ranked, yours is not")
	info["sides"][1]["kind"] = "encounter"
	check(VsIntro.plan(ui.db, info, 0)[1]["rank"] == "", "a plain battle has no rank")
	info["sides"][1]["kind"] = "elite"
	var v = VsIntro.new()
	v.size = Vector2(1280, 800)
	v.setup(ui, info, 0)
	check(v.stamp != null and v.stamp.text == "ELITE", "an elite's half carries the ELITE stamp")
	check(v.veil != null and v.veil.get_index() == 0, "a dark veil sits behind the halves, so the gap between them never shows the pages")
	check(v.stamp.get_global_rect().position.y >= 0.0 and v.stamp.get_parent() == v.halves[1], "the stamp sits on the elite's half, on the screen")
	v.free()
	completed = true

func test_a_boss_phase_slams_and_ducks_the_music():
	var Juice = load("res://src/ui/battle_juice.gd")
	var out = Juice.sound_times([{"anim": "nexus_hit", "at": 0.4, "side": 1}, {"anim": "phase", "at": 0.6, "side": 1}])
	var names = out.map(func(o): return o[1])
	check(names.has("land_3") and names.has("vs_impact"), "the phase has its slam and its gong: %s" % str(names))
	for o in out:
		if o[1] == "vs_impact":
			check(is_equal_approx(o[0], 0.95), "the gong lands with the SECOND PHASE banner")
	var MusicPlayer = load("res://src/ui/music_player.gd")
	var m = MusicPlayer.new()
	m.duck()
	check(m.ducks == 1, "a duck outside the running game is counted and changes nothing")
	m.free()
	var ui = make_ui(9)
	var before = ui.music.ducks
	ui._screen_part()._duck_for_phase([{"anim": "phase", "at": 0.0, "side": 1}])
	check(ui.music.ducks == before + 1, "a phase step at once ducks the music at once")
	ui._screen_part()._duck_for_phase([{"anim": "nexus_hit", "at": 0.0, "side": 1}])
	check(ui.music.ducks == before + 1, "no phase, no duck")
	completed = true

func _win_plan(round_num) -> Array:
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var g = make_game()
	g.round_num = round_num
	var a = runner.put(g, 0, "base:recruit")
	g.players[1]["nexus"] = 1
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	runner.fight(g, a)
	check(g.phase == "over" and g.winner == 0, "the strike wins in round %d" % round_num)
	return BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")

func test_an_early_win_is_a_swift_victory():
	var steps = _win_plan(2)
	var swift = null
	var fin = null
	for st in steps:
		if st["anim"] == "swift":
			swift = st
		if st["anim"] == "finisher":
			fin = st
	check(swift != null and swift["round"] == 2, "a win in round 2 is a SWIFT VICTORY")
	check(fin != null and swift["at"] > fin["at"], "it comes after the finishing blow (and after FLAWLESS when both)")
	var late = _win_plan(6)
	check(late.filter(func(st): return st["anim"] == "swift").is_empty(), "a win in round 6 is not")
	completed = true

func test_the_xp_bar_tells_the_page_each_level_it_crosses():
	var bar = RewardFeel.XpFill.new()
	bar.setup([{"level": 4, "from": 0.5, "to": 1.0, "up": true}, {"level": 5, "from": 0.0, "to": 1.0, "up": true}, {"level": 6, "from": 0.0, "to": 0.3, "up": false}], 300, true)
	var seen = []
	var done = [0]
	bar.on_level = func(l): seen.append(l)
	bar.on_done = func(): done[0] += 1
	for i in range(200):
		bar._process(0.05)
	check(seen == [5, 6], "the page hears each level as the bar crosses it: %s" % str(seen))
	check(done[0] == 1 and bar.level == 6, "and once when the fill ends")
	bar.free()
	completed = true

func test_a_spell_put_on_the_stack_arrives():
	var ui = make_ui(11)
	ui._on_confirm_mulligan()
	var g = ui.game
	var spell = ""
	for id in ui.db.cards:
		var c = ui.db.cards[id]
		if str(c.get("type", "")) == "spell" and str(c.get("speed", "")) in ["fast", "slow"] and int(c.get("cost", 9)) <= 3 and str(c.get("target", "none")) in ["none", ""]:
			spell = id
			break
	check(spell != "", "a cheap untargeted spell to test with")
	g.stack.append({"card": spell, "player": ui.ME})
	ui.fx_game = g
	ui.stack_seen = 0
	ui.play_origin = {"card": spell, "rect": Rect2(100, 600, 134, 188)}
	ui._screen_part()._build_overlays()
	check(ui.stack_view != null and ui.stack_view.arrive.get("mine", false), "a new spell of yours arrives from your hand")
	check(ui.stack_view.arrive.get("from", Rect2()) == Rect2(100, 600, 134, 188), "from where its card left the hand")
	check(ui.stack_seen == 1, "the stack is counted for the next redraw")
	check(ui.stack_view.card_for(spell) != null and ui.stack_view.card_for("base:nothing") == null, "an enemy reveal finds the spell's stack card")
	ui._screen_part()._build_overlays()
	check(ui.stack_view.arrive.is_empty(), "a redraw with the same stack: nothing new arrives")
	completed = true

func test_frozen_frames_count_toward_the_wait():
	var ui = make_ui(31)
	var fx = load("res://src/ui/battle_fx.gd")
	fx.lost_ms = 0.0
	fx._hitch = true
	fx._apply_time()
	check(is_equal_approx(Engine.time_scale, fx.HITCH_SCALE), "the frame after a redraw runs nearly frozen")
	fx._hitch = false
	fx._apply_time()
	check(is_equal_approx(Engine.time_scale, 1.0), "and time runs again after it")
	fx.lost_ms = 250.0
	ui.fx_end_ms = Time.get_ticks_msec() + 1000
	ui._fx_cut()
	check(fx.lost_ms == 0.0 and ui.fx_end_ms <= Time.get_ticks_msec(), "a cut ends the wait, held-back time included")
	completed = true

func test_kept_opening_cards_glide_into_the_hand():
	var ui = make_ui(12)
	var hand = ui.game.players[ui.ME]["hand"].duplicate()
	check(ui.game.phase == "mulligan" and hand.size() >= 3, "a battle at its opening hand")
	check(ui.hand_widgets.size() == hand.size(), "the opening hand is drawn")
	ui.mulligan_pick = [1]
	var kept = [hand[0]] + hand.slice(2)
	ui._board_part()._on_confirm_mulligan()
	check(ui._mulligan_keep.map(func(k): return k["card"]) == kept, "every card you keep is recorded, in order")
	check(ui._mulligan_keep.map(func(k): return k["index"]) == range(kept.size()), "with its place at the front of the new hand")
	check(ui.game.players[ui.ME]["hand"].slice(0, kept.size()) == kept, "where the engine put them")
	completed = true

func test_the_round_banner_is_gone_when_the_wait_ends():
	var fx = load("res://src/ui/battle_fx.gd")
	check(is_equal_approx(fx.ROUND_BANNER * 0.7 + fx.banner_hold() + fx.BANNER_FADE, fx.ROUND_BANNER), "arrival, hold and fade add up to the time the battle counts for it")
	var plan = [{"anim": "round", "at": 0.0, "round": 2, "side": 0}]
	check(is_equal_approx(fx.duration(plan), fx.ROUND_BANNER), "which is what the battle waits for")
	var ui = make_ui(5)
	check(ui.LINGER > 0.0 and ui.LINGER <= ui.LINGER_MAX and not ui._fx_layer_busy(), "an effect that outlives its plan is finished fast; no layer, nothing to wait for")
	completed = true
