extends "res://tests/suite.gd"
# Card weight in the hand (card_weight.gd HOLD, aim_layer.gd, card_widget.gd): a dear card is heaved up, trails
# behind the pointer, swings wider, settles slower, is held lower and drops back without a bounce.
const Weight = preload("res://src/ui/card_weight.gd")
const Sound = preload("res://src/ui/sound.gd")

class StubHost extends RefCounted:
	var target_widgets = {}
	var preview = {}
	var game = null
	var played = []
	func drag_plan(_i):
		return {"targeted": false, "valid": func(_uid): return false}
	func _hide_inspect():
		pass
	func hand_top():
		return 500.0
	func check_restored_hover():
		pass
	func sfx(name):
		played.append(name)

func _hand_card(cost, kind = "unit"):
	var hand = Control.new()
	var w = load("res://src/ui/card_widget.gd").new()
	w.info = {"kind": kind, "name": "x", "cost": cost}
	w.size = Vector2(100, 140)
	w.position = Vector2(40, 10)
	w.lift_home = Vector2(40, 10)
	hand.add_child(w)
	return [hand, w]

func test_heavier_cards_hold_heavier():
	var n = Weight.HOLD.size()
	check(n == Weight.PROFILES.size(), "one hold feel per landing tier")
	for t in range(1, n):
		var a = Weight.hold(t - 1)
		var b = Weight.hold(t)
		check(b["follow"] < a["follow"], "tier %d trails the pointer more than tier %d" % [t, t - 1])
		check(b["settle"] < a["settle"] and b["turn"] < a["turn"], "tier %d swings on longer" % t)
		check(b["max"] >= a["max"], "tier %d may lean at least as far" % t)
		check(b["pick"] > a["pick"] and b["dip"] <= a["dip"] and b["pick_time"] > a["pick_time"], "tier %d is heaved up" % t)
		check(b["shadow"] < a["shadow"], "tier %d is held lower over the table" % t)
		check(b["back"] > a["back"] and b["hover"] > a["hover"], "tier %d moves slower in the hand" % t)
	check(Weight.hold(0)["hover"] <= 0.24 and Weight.hold(3)["hover"] <= 0.32, "hover rises stay quick (astralab 0.24 s)")
	check(Weight.hold(0)["shadow"] == 1.0 and Weight.hold(0)["dip"] == 1.0, "a cheap card picks up as before")
	check(Weight.hold(99) == Weight.hold(3) and Weight.hold(-1) == Weight.hold(0), "tiers are clamped")
	completed = true

func test_tier_of_hand_info():
	check(Weight.tier_of_info({"cost": 1, "kind": "unit"}) == 0, "1 mana is light")
	check(Weight.tier_of_info({"cost": 8, "kind": "spell"}) == 3, "8 mana is colossal")
	check(Weight.tier_of_info({"cost": 3, "kind": "champion"}) == 2, "champions are at least heavy")
	check(Weight.tier_of_info({"cost": 9, "back": true}) == 0, "a face-down card shows no weight")
	check(Weight.tier_of_info(null) == 0, "no info is light")
	completed = true

func test_follow_trails_by_weight():
	var goal = Vector2(300, 0)
	var light = Weight.follow(Vector2.ZERO, goal, 0.05, 0)
	var big = Weight.follow(Vector2.ZERO, goal, 0.05, 3)
	check(light.x > 280.0, "a cheap card stays under the pointer (%.0f of 300 px in 50 ms)" % light.x)
	check(big.x > 100.0 and big.x < 180.0, "a colossal card trails behind (%.0f of 300 px in 50 ms)" % big.x)
	var two = Weight.follow(Weight.follow(Vector2.ZERO, goal, 0.025, 2), goal, 0.025, 2)
	var one = Weight.follow(Vector2.ZERO, goal, 0.05, 2)
	check(two.distance_to(one) < 0.01, "the same however many frames it is split into")
	check(Weight.follow(Vector2.ZERO, goal, 3.0, 3).distance_to(goal) < 0.5, "it always catches up")
	check(Weight.follow(Vector2(5, 5), goal, -1.0, 3) == Vector2(5, 5), "no time, no move")
	completed = true

func test_heft_sounds():
	for t in range(4):
		var name = Weight.heft_sound(t)
		check(Sound.EXTRA_NAMES.has(name), "%s is a known sound" % name)
		var data = Sound.samples(name)
		var land = Sound.samples(Weight.sound_of(t))
		var peak = 0.0
		var land_peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		for v in land:
			land_peak = max(land_peak, abs(v))
		check(data.size() > 100 and peak > 0.03, "%s is a real sound" % name)
		check(peak < land_peak, "%s is quieter than its landing" % name)
		if t > 0:
			check(data.size() > Sound.samples(Weight.heft_sound(t - 1)).size(), "%s lasts longer than the lighter one" % name)
	check(Weight.heft_sound(7) == "heft_3", "clamped")
	completed = true

func test_dragging_a_colossal_card():
	var made = _hand_card(8)
	var hand = made[0]
	var w = made[1]
	var aim = load("res://src/ui/aim_layer.gd").new()
	var host = StubHost.new()
	aim.host = host
	aim.press(0, w, Vector2(90, 600))
	aim.motion(Vector2(90, 560))
	check(aim.dragging and aim._tier == 3, "the drag knows the card is colossal")
	check(host.played == ["heft_3"], "picking it up makes its heft sound")
	check(aim._drag_shadow != null and is_equal_approx(aim._drag_shadow.height, Weight.hold(3)["shadow"]), "it is held low over the table")
	check(aim._place(w) == Vector2(40, 10) and w.top_level, "outside the tree it sits on the pointer, off the hand")
	# one frame of following: it trails behind, then catches up
	aim._goal = Vector2(340, 10)
	aim._swing(1.0 / 60.0)
	var x1 = w.position.x
	check(x1 > 40.0 and x1 < 140.0, "one frame later it has only started to follow (%.0f)" % x1)
	for i in range(120):
		aim._swing(1.0 / 60.0)
	check(w.position.distance_to(Vector2(340, 10)) < 1.0, "two seconds later it is under the pointer")
	aim.release(Vector2(90, 600))
	check(not aim.dragging, "letting go over the hand puts it back")
	aim.free()
	hand.free()
	completed = true

func test_dragging_a_cheap_card():
	var made = _hand_card(1)
	var hand = made[0]
	var w = made[1]
	var aim = load("res://src/ui/aim_layer.gd").new()
	var host = StubHost.new()
	aim.host = host
	aim.press(0, w, Vector2(90, 600))
	aim.motion(Vector2(90, 560))
	check(aim._tier == 0 and host.played == ["heft_0"], "a cheap card is light")
	aim._goal = Vector2(340, 10)
	aim._swing(1.0 / 60.0)
	var light_x = w.position.x
	check(light_x > 150.0, "it keeps up with the pointer far better than a colossal card (%.0f)" % light_x)
	aim.release(Vector2(90, 600))
	aim.free()
	hand.free()
	completed = true

func test_swing_is_wider_and_slower_for_heavy_cards():
	var leans = []
	for cost in [1, 8]:
		var made = _hand_card(cost)
		var aim = load("res://src/ui/aim_layer.gd").new()
		aim.host = StubHost.new()
		aim.press(0, made[1], Vector2(90, 600))
		aim.motion(Vector2(90, 560))
		aim.motion(Vector2(110, 560))   # a small pull to the right
		for i in range(30):              # then the pointer rests for half a second
			aim._swing(1.0 / 60.0)
		leans.append(aim._lean_target)
		aim.release(Vector2(90, 600))
		aim.free()
		made[0].free()
	check(leans[1] > leans[0], "half a second after a pull the heavy card still swings more (%.2f > %.2f)" % [leans[1], leans[0]])
	completed = true

func test_hover_rise_by_weight():
	var cheap = _hand_card(1)
	var dear = _hand_card(8)
	check(cheap[1].hand_hover_time() < dear[1].hand_hover_time(), "a dear card rises a touch slower")
	dear[1].small_lift = true
	check(dear[1].hand_hover_time() == load("res://src/ui/card_widget.gd").HAND_HOVER_TIME, "the opening hand keeps the plain rise")
	cheap[0].free()
	dear[0].free()
	completed = true
