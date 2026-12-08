extends "res://tests/suite.gd"
# Ability damage bolts that can be followed by eye (battle_fx.gd, 2026-12-08): at 1x a bolt flies a little slower
# (READ_ZAP_FLIGHT), bolts from one move leave one after another (ZAP_STAGGER, never more than ZAP_STAGGER_MAX in
# all), each hit still lands when its own bolt arrives, and 2x/3x keep the quick timings.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Effects = preload("res://src/engine/effects.gd")

func _find(steps, anim, key = "", value = null) -> Variant:
	for s in steps:
		if s["anim"] == anim and (key == "" or s.get(key) == value):
			return s
	return null

func _plan(readable):
	var keep = BattleFx.readable
	BattleFx.readable = readable
	var g = make_game()
	var src = runner.put(g, 0, "base:recruit")
	var foes = []
	for i in range(3):
		foes.append(runner.put(g, 1, "base:troll"))
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	Effects.run_list(g, [{"op": "damage", "target": "enemy_nexus", "amount": 2}, {"op": "damage", "target": "all_enemies", "amount": 1}],
		{"player": 0, "source": src["uid"]}, 1)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	BattleFx.readable = keep
	return [steps, foes]

func test_bolts_leave_one_after_another():
	for readable in [true, false]:
		var r = _plan(readable)
		var steps = r[0]
		var foes = r[1]
		var flight = BattleFx.READ_ZAP_FLIGHT if readable else BattleFx.ZAP_FLIGHT
		var zaps = steps.filter(func(s): return s["anim"] == "zap")
		check(zaps.size() == 4, "one bolt to the Nexus and one to each enemy")
		check(zaps.all(func(z): return is_equal_approx(float(z["flight"]), flight)), "each bolt carries its flight time")
		var first = _find(steps, "zap", "nexus", 1)
		check(first != null and is_equal_approx(first["at"], 0.0), "the first bolt leaves at once")
		var times = zaps.map(func(z): return float(z["at"]))
		var ordered = true
		for i in range(1, times.size()):
			ordered = ordered and times[i] > times[i - 1]
		check(ordered, "the others follow one after another: " + str(times))
		check(times.max() <= BattleFx.ZAP_STAGGER_MAX + 0.001, "and all have left within the cap")
		check(is_equal_approx(_find(steps, "nexus_hit", "side", 1)["at"], first["at"] + flight), "the Nexus hit lands as its bolt arrives")
		for f in foes:
			var z = _find(steps, "zap", "uid", f["uid"])
			var hit = _find(steps, "hit", "uid", f["uid"])
			check(z != null and hit != null and is_equal_approx(hit["at"], z["at"] + flight), "each unit is hit when its own bolt arrives")
	check(BattleFx.READ_ZAP_FLIGHT > BattleFx.ZAP_FLIGHT, "1x bolts fly slower than 2x/3x ones")
	completed = true

func test_a_board_wide_burn_stays_quick():
	var keep = BattleFx.readable
	BattleFx.readable = true
	var g = make_game()
	var src = runner.put(g, 0, "base:recruit")
	for i in range(6):
		runner.put(g, 1, "base:troll")
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	Effects.run_list(g, [{"op": "damage", "target": "all_enemies", "amount": 1}], {"player": 0, "source": src["uid"]}, 1)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	BattleFx.readable = keep
	var last = 0.0
	for s in steps:
		if s["anim"] == "zap":
			last = max(last, float(s["at"]) + float(s["flight"]))
	check(last <= BattleFx.ZAP_STAGGER_MAX + BattleFx.READ_ZAP_FLIGHT + 0.001, "every bolt has landed within a moment: " + str(last))
	completed = true
