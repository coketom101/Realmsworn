extends "res://tests/suite.gd"
# Thomas's 2.2 playtest: no way to abandon a run in the game, a full board's attack animation stopped half way
# (the enemy's next move rebuilt the screen before it finished), and plays went by too fast to follow at 1x.
# Abandon asks first (main.ask_abandon_run, src/ui/confirm_panel.gd) from the map, the battle menu and home;
# the enemy waits for the animations (main.enemy_wait); 1x holds longer and marks affected cards (BattleFx.focus_steps).
const BattleFx = preload("res://src/ui/battle_fx.gd")
const ADV = "base:adv_ashen_road"

func _named(n, name) -> Variant:
	if n.is_queued_for_deletion():
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func _find(steps, anim, key = "", value = null) -> Variant:
	for s in steps:
		if s["anim"] == anim and (key == "" or s.get(key) == value):
			return s
	return null

func test_abandon_from_the_map_asks_first():
	var ui = make_ui(61)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:starter_veyra", 61)
	ui.show_run()
	var ab = _named(ui.screen_root, "MapAbandonRun")
	check(ab != null, "the map has an Abandon run button")
	if ab != null:
		ab.pressed.emit()
	var panel = _named(ui.screen_root, "AbandonConfirm")
	check(panel != null, "it asks first")
	check(ui.run != null and ui.saves.load_run(ui.PROFILE) != null, "nothing is lost before you answer")
	var no = _named(ui.screen_root, "AbandonConfirmNo")
	check(no != null and no.has_meta("back"), "Keep playing is the back button")
	if no != null:
		no.pressed.emit()
	check(ui.run != null and ui.saves.load_run(ui.PROFILE) != null, "Keep playing keeps the run")
	ui.ask_abandon_run()
	var yes = _named(ui.screen_root, "AbandonConfirmYes")
	check(yes != null, "asked again")
	if yes != null:
		yes.pressed.emit()
	check(ui.run == null and ui.saves.load_run(ui.PROFILE) == null, "Abandon run ends it")
	ui.free()
	completed = true

func test_abandon_from_the_battle_menu_and_home():
	var ui = make_ui(62)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:starter_veyra", 62)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.start_run_battle()
	ui.toggle_battle_menu()
	var ab = _named(ui.screen_root, "BattleAbandonRun")
	check(ab != null, "the battle menu of a run has Abandon run")
	if ab != null:
		ab.pressed.emit()
	check(not ui.battle_menu_open and _named(ui.screen_root, "AbandonConfirm") != null, "the menu closes and the question opens")
	check(ui.run != null, "the run is still there while it asks")
	var no = _named(ui.screen_root, "AbandonConfirmNo")
	if no != null:
		no.pressed.emit()
	# home: the old link now asks too
	ui.show_menu()
	var home = _named(ui.screen_root, "AbandonRun")
	check(home != null, "home still offers it")
	if home != null:
		home.pressed.emit()
	check(_named(ui.screen_root, "AbandonConfirm") != null and ui.saves.load_run(ui.PROFILE) != null, "and asks first")
	var yes = _named(ui.screen_root, "AbandonConfirmYes")
	if yes != null:
		yes.pressed.emit()
	check(ui.saves.load_run(ui.PROFILE) == null, "then ends the run")
	# a battle outside a run has no Abandon run
	ui.start_config(ui.battle_config)
	ui.toggle_battle_menu()
	check(_named(ui.screen_root, "BattleAbandonRun") == null, "no Abandon run outside an adventure")
	ui.free()
	completed = true

func test_enemy_waits_for_the_animations():
	var ui = make_ui(63)
	# outside the scene tree nothing waits (tests and tools run at once)
	ui.fx_end_ms = Time.get_ticks_msec() + 3000
	check(ui.fx_left() == 0.0, "no waiting outside the scene tree")
	check(is_equal_approx(ui.enemy_wait(), ui.playback_delay()), "the enemy's pace alone")
	ui.free()
	completed = true

func test_readable_pacing_and_focus_marks():
	var keep = BattleFx.readable
	var g = make_game()
	var ally = runner.put(g, 0, "base:recruit")
	runner.put(g, 1, "base:troll")
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	runner.give(g, "base:tempering_call")
	g.priority = 0
	check(runner.play_on(g, ally["uid"]), "buff spell played")
	BattleFx.readable = true
	var slow = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var slow_len = BattleFx.duration(slow)
	BattleFx.readable = false
	var quick = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var quick_len = BattleFx.duration(quick)
	BattleFx.readable = keep
	var b_slow = _find(slow, "buff", "uid", ally["uid"])
	var b_quick = _find(quick, "buff", "uid", ally["uid"])
	check(b_slow != null and b_quick != null and b_slow["at"] > b_quick["at"], "at 1x the effect lands later, once the card has been read")
	check(slow_len > quick_len, "and the move lasts longer (%.2f, %.2f)" % [slow_len, quick_len])
	var bolt = _find(slow, "bolt", "uid", ally["uid"])
	check(bolt != null and is_equal_approx(bolt["at"] + 0.2, b_slow["at"]), "the bolt arrives as the effect lands")
	var f = _find(slow, "focus", "uid", ally["uid"])
	check(f != null and f["kind"] == "buff", "the buffed unit is marked")
	check(f != null and f["at"] < b_slow["at"] and f["at"] + f["hold"] > b_slow["at"], "the mark shows before the effect lands and stays after")
	check(_find(quick, "focus", "uid", ally["uid"]) != null, "2x and 3x mark it too")
	var red = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "reduced")
	check(_find(red, "focus") == null, "reduced effects: no marks")
	completed = true

func test_combat_blows_are_not_marked_but_spaced():
	var steps = [{"anim": "hit", "at": 0.5, "uid": 3}, {"anim": "hit", "at": 0.9, "uid": 4}, {"anim": "zap", "at": 0.2, "uid": 5, "src": 7, "kind": "hurt"}]
	var marks = BattleFx.focus_steps(steps, {3: 0.5})
	check(not marks.any(func(m): return m["uid"] == 3), "a combat blow is not marked")
	check(marks.any(func(m): return m["uid"] == 4 and m["kind"] == "hurt"), "an ability hit is marked red")
	check(marks.any(func(m): return m["uid"] == 5 and is_equal_approx(m["at"], max(0.0, 0.2 + BattleFx.zap_flight() - BattleFx.FOCUS_LEAD))), "a bolt's target is marked before it lands")
	check(marks.any(func(m): return m["uid"] == 7 and m["kind"] == "source"), "the unit that sent it glows as the source")
	var keep = BattleFx.readable
	BattleFx.readable = true
	check(BattleFx.strike_gap() > BattleFx.STRIKE_GAP, "blows are further apart at 1x")
	BattleFx.readable = false
	check(BattleFx.strike_gap() == BattleFx.STRIKE_GAP, "and as before at 2x and 3x")
	BattleFx.readable = keep
	completed = true
