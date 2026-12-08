extends "res://tests/suite.gd"
# The in-between moments (animation audit, 2026-12-08): flow_fx.gd plans countdown ticks, equipment snapping on and
# Forge, transforms, the opening-hand swap, enemy draws, the attack token crossing and new mana gems from the
# battle's before/after snapshots and its fx list; menu_fx.gd draws the moments outside battle.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const FlowFx = preload("res://src/ui/flow_fx.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const Effects = preload("res://src/engine/effects.gd")

func _find(steps, anim) -> Variant:
	for s in steps:
		if s["anim"] == anim:
			return s
	return null

func _count(steps, anim) -> int:
	return steps.filter(func(s): return s["anim"] == anim).size()

func test_every_flow_step_has_a_duration():
	for anim in FlowFx.STEPS:
		check(FlowFx.DURATION.has(anim), anim + " has a duration")
		check(BattleFx.duration([{"anim": anim, "at": 0.0}]) > 0.0, anim + " counts in the plan's length")
	completed = true

func test_countdown_ticks_then_runs_out():
	var g = make_game()
	var l = g.place_landmark(0, "base:war_drum")
	check(l != null, "a landmark is placed")
	l["countdown"] = 3
	var before = BattleFx.snapshot(g)
	check(before["lands"].has(l["uid"]) and before["lands"][l["uid"]]["countdown"] == 3, "the snapshot holds landmarks and their dials")
	var start = g.fx.size()
	g.advance_countdown(l, 1)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var tick = _find(steps, "tick")
	check(tick != null and tick["uid"] == l["uid"] and tick["left"] == 2, "one notch: the dial ticks to 2: " + str(tick))
	check(_find(steps, "tick_done") == null, "not run out yet")
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	g.advance_countdown(l, 5)
	steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	check(_find(steps, "tick_done") != null and _find(steps, "tick") == null, "run out: the finish, not a tick")
	check(g.find_landmark(l["uid"]) == null, "the landmark is gone")
	completed = true

func test_several_notches_in_one_move_tick_once():
	var out = []
	var events = [{"t": "countdown", "uid": 7, "p": 0, "card": "x", "left": 3}, {"t": "countdown", "uid": 7, "p": 0, "card": "x", "left": 2},
		{"t": "countdown", "uid": 9, "p": 1, "card": "y", "left": 1}]
	FlowFx.extra({}, {}, events, true, out, {})
	check(_count(out, "tick") == 2, "one tick per landmark: " + str(out))
	var seven = out.filter(func(s): return s["uid"] == 7)[0]
	check(seven["left"] == 2, "the latest number shows")
	check(out[1]["at"] > out[0]["at"], "the second landmark ticks after the first")
	completed = true

func test_equip_and_forge():
	var g = make_game()
	var u = runner.put(g, 0, "base:troll")
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	g.equip(u, "base:fang")
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var eq = _find(steps, "equip")
	check(eq != null and eq["uid"] == u["uid"] and eq["card"] == "base:fang", "the gear snaps on: " + str(eq))
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	Effects.run_list(g, [{"op": "forge", "target": "chosen", "amount": 2}], {"player": 0, "source": u["uid"], "target": u["uid"]}, 1)
	g._resolve_events()
	steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var forge = _find(steps, "forge")
	check(forge != null and forge["uid"] == u["uid"] and forge["amount"] >= 1, "a Forge strikes the gear: " + str(forge))
	check(_find(steps, "equip") == null, "Forge is not a new equip")
	completed = true

func test_mulligan_draws_wait_for_the_swap():
	var out = [{"anim": "draw", "at": 0.1}]
	FlowFx.extra({"battle_phase": "mulligan", "hand_n": [4, 4]}, {"battle_phase": "play", "hand_n": [4, 6]}, [], true, out, {})
	check(_find(out, "mulligan") != null, "the swapped cards go back first")
	check(is_equal_approx(float(out[0]["at"]), 0.1 + FlowFx.MULLIGAN_AWAY), "your new cards come in after them")
	check(_find(out, "draw_foe") == null, "the enemy's opening hand is not a draw")
	completed = true

func test_enemy_draw_token_and_gem_on_a_new_round():
	var out = [{"anim": "token", "at": 0.0}]
	var before = {"round": 2, "hand_n": [3, 2], "token": [false, true], "mana": [[2, 2], [2, 2]]}
	var after = {"round": 3, "hand_n": [4, 9], "token": [true, false], "mana": [[3, 3], [3, 3]]}
	FlowFx.extra(before, after, [], true, out, {})
	var draw = _find(out, "draw_foe")
	check(draw != null and draw["n"] == FlowFx.MAX_FOE_DRAWS, "the enemy's draw shows, capped: " + str(draw))
	var coin = _find(out, "token_pass")
	check(coin != null and coin["from"] == 1 and coin["to"] == 0, "the token crosses to you: " + str(coin))
	check(is_equal_approx(float(out[0]["at"]), 0.1 + FlowFx.TOKEN_FLIGHT), "the token pops when the coin lands")
	check(_count(out, "gem") == 2, "a new gem for each side")
	var quiet = []
	FlowFx.extra(before, after, [], false, quiet, {})
	check(_find(quiet, "token_pass") == null, "reduced effects: no flying coin")
	completed = true

func test_menu_moments_are_quiet_outside_the_scene_tree():
	var ui = make_ui(5)
	check(MenuFx.layer(ui) == null, "no overlay outside the tree (tests, tools)")
	MenuFx.star_unlocked(ui, "s1")
	MenuFx.relic_set(ui, 0)
	MenuFx.bought(ui, Rect2(0, 0, 10, 10), "BOUGHT")
	MenuFx.page_arrives(ui, 0.3)
	var page: Node = ui
	check(page.get_node_or_null(MenuFx.LAYER_NAME) == null, "nothing was drawn")
	completed = true

# Thomas (2026-12-08): buffed stats were lost under the effects' light. The badges' places are known for tiles and
# cards, the "+n|+n" plate is drawn above the painted layers, and the badges that changed swell.
func test_stat_changes_are_drawn_above_the_effects():
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const Juice = preload("res://src/ui/battle_juice.gd")
	var cw = CardWidget.new()
	cw.size = Vector2(112, 116)
	cw.tile = true
	runner.root.add_child(cw)
	cw.setup({"name": "Test", "cost": 1, "type": "unit", "kind": "unit", "power": 3, "health": 3, "base_power": 2, "base_health": 3, "keywords": []}, "none", false)
	var spots = cw.stat_spots()
	check(spots["power"].x < spots["health"].x and spots["health"].x <= cw.size.x, "power on the left, health on the right: %s" % str(spots))
	check(Juice.STAT_Z > 6, "above painted layers (z 5-6)")
	var layer = Control.new()
	runner.root.add_child(layer)
	Juice.stat_burst(layer, cw, 1, 0, 0.0, true, "Frostmere")
	var plate = layer.get_child(0)
	check(plate.z_index == Juice.STAT_Z and plate.parts == [["power", 1]], "the plate sits on top and shows only what changed")
	check(plate.region == "Frostmere" and plate.accent == Juice.RegionIcon.colour("Frostmere"), "it wears the region of what gave it")
	check(plate.size.x < 140.0, "the plate fits over a small board tile: %s" % str(plate.size))
	check(layer.get_child_count() == 2, "one ring, for Power only")
	check(cw.buff_tint.is_equal_approx(Juice.RegionIcon.colour("Frostmere").lightened(0.15)), "the badge glows in the region's colour")
	check(Juice.stat_plate(-2, 0, "", Juice.STAT_DOWN).label(-2) == "-2", "a debuff reads -2")
	layer.queue_free()
	cw.queue_free()
	completed = true
