extends "res://tests/suite.gd"
# L. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ive board: strike by strike
const BattleFx = preload("res://src/ui/battle_fx.gd")
const HudWidgetsT = preload("res://src/ui/hud_widgets.gd")

func test_strike_by_strike_plans():
	# two unblocked attackers: the Nexus number ticks down once per strike, not all at once
	var gm = make_game()
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 0, "base:recruit")
	var before = BattleFx.snapshot(gm)
	var start = gm.fx.size()
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}, {"attacker": b["uid"]}]}), "two attack")
	gm.apply({"type": "block", "player": 1, "blocks": {}})
	gm.apply({"type": "pass", "player": 0})
	var events = gm.fx.slice(start)
	check(events.filter(func(e): return e.get("t") == "strike" and e.has("nx")).size() == 2, "each Nexus strike records the Nexus after it")
	var hits = BattleFx.plan(before, BattleFx.snapshot(gm), events, "full").filter(func(s): return s["anim"] == "nexus_hit")
	check(hits.size() == 2, "one Nexus hit per strike")
	check(hits[0]["from"] == 20 and hits[0]["to"] == 18 and hits[1]["from"] == 18 and hits[1]["to"] == 16, "each hit starts where the last one left off")
	check(hits[1]["at"] > hits[0]["at"], "the second lands after the first")
	# a blocked fight: the blocker's strike back records the attacker's health after it
	gm = make_game()
	a = runner.put(gm, 0, "base:recruit")
	a["health"] = 5
	var blk = runner.put(gm, 1, "base:recruit")
	before = BattleFx.snapshot(gm)
	start = gm.fx.size()
	runner.fight(gm, a, blk)
	var back = gm.fx.slice(start).filter(func(e): return e.get("t") == "strike" and e.get("dst") == a["uid"])
	check(back.size() == 1 and back[0]["hp"] == gm.health_of(a), "a strike records its target's health after it")
	var ah = runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(start), "full"), "hit", "uid", a["uid"])
	check(ah != null and ah["from"] == 5 and ah["to"] == gm.health_of(a), "the attacker's hit lands its new health")
	# hold() keeps the first value when one widget is hit twice
	var orb = HudWidgetsT.nexus(16, 20, true)
	BattleFx.hold(hits, {}, [null, orb])
	check(orb.value == 20, "held at the value before the first strike")
	orb.free()
	completed = true
