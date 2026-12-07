extends "res://tests/suite.gd"
# Card weight (card_weight.gd): a played unit lands as heavily as it costs, with a thud to match.
const Weight = preload("res://src/ui/card_weight.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Sound = preload("res://src/ui/sound.gd")

func _after(cost, champ = false, side = 0):
	return {"units": {7: {"side": side, "card": "base:troll", "health": 5, "power": 5, "max": 5, "slot": 0, "kw": [], "status": [],
		"cost": cost, "champ": champ}}, "nexus": [20, 20], "round": 1, "token": [true, false]}

func test_tiers_by_cost():
	check(Weight.tier(0) == 0 and Weight.tier(2) == 0, "0-2 mana is light")
	check(Weight.tier(3) == 1 and Weight.tier(4) == 1, "3-4 mana is medium")
	check(Weight.tier(5) == 2 and Weight.tier(6) == 2, "5-6 mana is heavy")
	check(Weight.tier(7) == 3 and Weight.tier(12) == 3, "7+ mana is colossal")
	check(Weight.tier(1, true) == 2 and Weight.tier(8, true) == 3, "champions land at least heavy")
	for t in range(1, 4):
		var a = Weight.profile(t - 1)
		var b = Weight.profile(t)
		check(b["lift"] > a["lift"] and b["quake"] > a["quake"] and b["dust"] > a["dust"] and b["chips"] >= a["chips"],
			"tier %d lands harder than tier %d" % [t, t - 1])
		check(Weight.impact_time(t) > Weight.impact_time(t - 1), "a heavier card hangs longer before it lands")
	check(Weight.profile(-3) == Weight.profile(0) and Weight.profile(9) == Weight.profile(3), "out-of-range tiers are clamped")
	completed = true

func test_plan_carries_the_weight():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var before = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var light = BattleFx.plan(before, _after(1), [], "full").filter(func(s): return s["anim"] == "summon")
	var big = BattleFx.plan(before, _after(8), [], "full").filter(func(s): return s["anim"] == "summon")
	var champ = BattleFx.plan(before, _after(2, true), [], "full").filter(func(s): return s["anim"] == "summon")
	check(light.size() == 1 and int(light[0]["weight"]) == 0, "a 1-mana unit is light")
	check(big.size() == 1 and int(big[0]["weight"]) == 3, "an 8-mana unit is colossal")
	check(champ.size() == 1 and int(champ[0]["weight"]) == 2 and champ[0]["champ"], "a cheap champion still lands heavy")
	check(BattleFx.duration(big) > BattleFx.duration(light), "a heavy landing takes longer to play out")
	var old = BattleFx.plan(before, {"units": {7: {"side": 0, "card": "x", "health": 1, "power": 1, "max": 1, "slot": 0, "kw": [], "status": []}},
		"nexus": [20, 20], "round": 1, "token": [true, false]}, [], "full").filter(func(s): return s["anim"] == "summon")
	check(old.size() == 1 and int(old[0]["weight"]) == 0, "a snapshot without costs lands light")
	completed = true

func test_snapshot_has_costs():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var g = make_game()
	g.players[0]["hand"] = ["base:troll"]
	g.players[0]["mana"] = 10
	g.players[0]["gems"] = 10
	g.priority = 0
	if g.phase == "mulligan":
		g.apply({"type": "mulligan", "player": 0, "indices": []})
		g.apply({"type": "mulligan", "player": 1, "indices": []})
	g.players[0]["hand"] = ["base:troll"]
	g.players[0]["mana"] = 10
	g.priority = 0
	g.apply({"type": "play", "player": 0, "index": 0})
	var snap = BattleFx.snapshot(g)
	var found = false
	for uid in snap["units"]:
		var u = snap["units"][uid]
		if u["card"] == "base:troll":
			found = int(u["cost"]) == int(g.card("base:troll")["cost"]) and u["champ"] == false
	check(found, "the snapshot keeps each unit's printed cost")
	completed = true

func test_landing_thuds():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var before = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var steps = BattleFx.plan(before, _after(9), [], "full")
	var times = Juice.sound_times(steps)
	var thud = times.filter(func(x): return x[1] == "land_3")
	check(thud.size() == 1 and is_equal_approx(float(thud[0][0]), Weight.impact_time(3)), "the colossal thud plays as the card hits the table")
	var reduced = Juice.sound_times(BattleFx.plan(before, _after(9), [], "reduced"))
	check(reduced.filter(func(x): return str(x[1]).begins_with("land_")).is_empty(), "no thud without the drop (reduced effects)")
	for t in range(4):
		var data = Sound.samples(Weight.sound_of(t))
		var peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		check(data.size() > 100 and peak > 0.1 and peak <= 1.2, "land_%d is a real sound (peak %.2f)" % [t, peak])
	check(Sound.samples("land_3").size() > Sound.samples("land_0").size(), "the heavier thud rings longer")
	completed = true

# The landing runs on real widgets inside the tree without errors, at every weight.
func test_landing_plays():
	var ui = make_ui(5)
	if ui.game == null:
		completed = true
		return
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var layer = Control.new()
	ui.add_child(layer)
	var row = Control.new()
	ui.add_child(row)
	var ws = []
	for i in range(3):
		var slot = Control.new()
		row.add_child(slot)
		var w = Control.new()
		w.size = Vector2(100, 140)
		slot.add_child(w)
		ws.append(w)
	for t in range(4):
		Weight.land(BattleFx, layer, ws[0], 0, t, 0.0, Rect2(), BattleFx._row_of(ws[0], {1: ws[0], 2: ws[1], 3: ws[2]}), t == 2)
		Weight.land(BattleFx, layer, ws[1], 1, t, 0.0, Rect2(Vector2(10, 600), Vector2(134, 188)))
	check(BattleFx._row_of(ws[0], {1: ws[0], 2: ws[1], 3: ws[2]}).size() == 2, "the neighbours in the row are found")
	check(ws[0].modulate.a == 1.0 and ws[0].position == Vector2.ZERO, "outside the scene tree the card just stays in place")
	layer.queue_free()
	row.queue_free()
	completed = true
