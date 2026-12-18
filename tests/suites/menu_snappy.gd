extends "res://tests/suite.gd"
# Game feel 2026-12-18 (thread "Raise game feel to a full 10"): menus answer the first tap at once. The screens a
# player opens next compile on a worker thread while the menu is up (src/ui/script_warmup.gd), the menu no longer
# compiles the battle screen just to ask for the page width (main._content_w), and the map keeps each stop type's
# enemy effect pool (AdventureRun.node_effect_pool). tools/screen_sweep.gd `warm` times the screens with the warm-up.
const ScriptWarmup = preload("res://src/ui/script_warmup.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func test_warmup_loads_every_screen_script():
	for p in ScriptWarmup.PATHS:
		check(ResourceLoader.exists(p), "warm-up path exists: %s" % p)
	var w = ScriptWarmup.new()
	w._ready()
	w.wait = 0.0
	var guard = 0
	while not w.done and guard < 6000:
		w._process(0.016)
		OS.delay_msec(2)
		guard += 1
	check(w.done, "the warm-up finishes")
	check(w.kept.size() == ScriptWarmup.PATHS.size(), "it holds every script: %d of %d" % [w.kept.size(), ScriptWarmup.PATHS.size()])
	for s in w.kept:
		check(s is GDScript and s.can_instantiate(), "a compiled script: %s" % s)
	check(load(ScriptWarmup.PATHS[0]) == w.kept[0], "a later load() gets the warmed script from the cache")
	w.free()
	completed = true

func test_warmup_only_in_the_running_game():
	var ui = make_ui(5)
	ui._start_warmup()
	check(ui.warmup == null, "tests and tools build the game without the warm-up")
	completed = true

func test_page_width_needs_no_battle_screen():
	var ui = make_ui(6)
	var w = ui._content_w()
	check(w > 0.0, "a page width: %s" % w)
	check(is_equal_approx(w, ui._screen_part()._content_w()), "the battle screen asks main for the same width")
	completed = true

func test_effect_pool_is_kept_and_unchanged():
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 11)
	var first = run.node_effect_pool("encounter")
	var fresh = run._node_effect_pool("encounter", run.adventure().get("node_effect_pool", []))
	check(first == fresh and not first.is_empty(), "the kept pool is the pool: %d" % first.size())
	first.clear()
	check(run.node_effect_pool("encounter") == fresh, "changing a returned pool leaves the kept one alone")
	check(run.node_effect_pool("elite") == run._node_effect_pool("elite", run.adventure().get("node_effect_pool", [])), "each stop type has its own")
	completed = true

# Battle: a landmark sits in its own slot like a unit, so the settle can glide it when its row changes (it popped).
func test_landmarks_sit_in_slots():
	var ui = make_ui(7)
	ui._on_confirm_mulligan()
	var gm = ui.game
	gm.place_landmark(ui.ME, "base:obelisk")
	gm.events.clear()
	runner.put(gm, ui.ME, "base:recruit")
	ui._refresh()
	var lands = []
	for uid in gm.landmark_ids(ui.ME):
		lands.append(ui.target_widgets[uid])
	check(lands.size() == 1, "one landmark on the board: %d" % lands.size())
	for w in lands:
		var slot = w.get_parent()
		check(slot != ui.board_rows[ui.ME] and slot.get_parent() == ui.board_rows[ui.ME], "it sits in a slot in its row")
		check(slot.custom_minimum_size == w.size, "the slot holds the card's place")
	completed = true

# A new landmark lands like a summoned unit: an enemy's once its reveal has flown to it, yours at once.
func test_new_landmarks_land_after_their_reveal():
	const BattleFx = preload("res://src/ui/battle_fx.gd")
	const CardWeight = preload("res://src/ui/card_weight.gd")
	var steps = [{"anim": "reveal", "at": 0.0, "card": "base:obelisk", "side": 1, "weight": 1}, {"anim": "settle", "at": 0.7}]
	var foe = {"side": 1, "card": "base:obelisk", "weight": 1}
	var mine = {"side": 0, "card": "base:obelisk", "weight": 1}
	var at = BattleFx.landmark_at(steps, foe)
	check(is_equal_approx(at, BattleFx.reveal_lead(1) + BattleFx.REVEAL_FLY * 0.5), "the enemy's lands as its reveal arrives: %s" % at)
	check(BattleFx.landmark_at(steps, mine) == 0.0, "yours lands at once")
	check(BattleFx.landmark_at([], foe) == 0.0, "no reveal (effects reduced): at once")
	var end = BattleFx.landmarks_end(steps, {5: foe, 6: mine})
	check(is_equal_approx(end, at + CardWeight.land_time(1)), "the game waits for the last landing: %s" % end)
	check(BattleFx.landmarks_end(steps, {}) == 0.0, "nothing new: no wait")
	completed = true
