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
	var page: Node = ui
	var layer = Control.new()
	page.add_child(layer)
	var row = Control.new()
	page.add_child(row)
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

# Drawing a champion or a legendary card flares gold as it lands in the hand; every other draw stays quiet.
func test_draw_flare_kinds():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	check(BattleFx.draw_flare_kind({"kind": "champion", "cost": 3}) == "champion", "a champion flares")
	check(BattleFx.draw_flare_kind({"kind": "unit", "rarity": "legendary"}) == "legendary", "a legendary card flares")
	check(BattleFx.draw_flare_kind({"kind": "unit", "rarity": "epic"}) == "", "an epic card draws quietly")
	check(BattleFx.draw_flare_kind({"kind": "spell"}) == "", "a plain spell draws quietly")
	check(BattleFx.draw_flare_kind(null) == "", "no info, no flare")
	# outside the tree the flare does nothing (no tweens, no stray nodes)
	var layer = Control.new()
	var w = load("res://src/ui/card_widget.gd").new()
	w.info = {"kind": "champion", "name": "x", "cost": 3}
	BattleFx._draw_flare(layer, w, 0.5)
	check(layer.get_child_count() == 0, "no flare is built outside the tree")
	w.free()
	layer.free()
	completed = true

# A colossal enemy card is held up in the middle longer than a small one before it lands.
func test_big_enemy_reveal_hangs():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var before = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var events = [{"t": "play", "p": 1, "card": "base:troll", "type": "unit"}]
	var small = BattleFx.plan(before, _after(2, false, 1), events, "full")
	var big = BattleFx.plan(before, _after(8, false, 1), events, "full")
	var r_small = small.filter(func(s): return s["anim"] == "reveal")
	var r_big = big.filter(func(s): return s["anim"] == "reveal")
	check(r_small.size() == 1 and r_small[0]["weight"] == 0, "a 2-mana enemy reveal is light")
	check(r_big.size() == 1 and r_big[0]["weight"] == 3, "an 8-mana enemy reveal is colossal")
	var land_small = small.filter(func(s): return s["anim"] == "summon")[0]["at"]
	var land_big = big.filter(func(s): return s["anim"] == "summon")[0]["at"]
	check(is_equal_approx(land_small, BattleFx.reveal_lead(0)), "a small one lands after the usual lead")
	check(land_big > land_small + 0.3, "a colossal one is held longer before it lands")
	check(BattleFx.duration(big) >= BattleFx.reveal_lead(3) + BattleFx.REVEAL_FLY, "the move waits for the longer hold")
	completed = true

# Picking a card up off the hand leaves a greyed place where it was; letting go takes it away.
class StubHost:
	var preview = {}
	var game = null
	var target_widgets = {}
	func drag_plan(_i):
		return {"targeted": false, "valid": Callable()}
	func _hide_inspect():
		pass
	func hand_top():
		return 500.0
	func check_restored_hover():
		pass

func test_drag_leaves_a_gap():
	var AimLayer = load("res://src/ui/aim_layer.gd")
	var hand = Control.new()
	var w = load("res://src/ui/card_widget.gd").new()
	w.info = {"kind": "unit", "name": "x", "cost": 2}
	w.size = Vector2(100, 140)
	w.position = Vector2(40, 10)
	hand.add_child(w)
	var aim = AimLayer.new()
	aim.host = StubHost.new()
	aim.press(0, w, Vector2(90, 600))
	aim.motion(Vector2(90, 560))
	var gap = hand.get_node_or_null("HandGap")
	check(aim.dragging and gap != null, "a gap is left in the hand")
	check(gap != null and gap.position == Vector2(40, 10) and gap.size == w.size, "where the card was, as big as it")
	check(gap != null and gap.get_index() < w.get_index(), "behind the cards")
	aim.release(Vector2(90, 600))   # back over the hand: the card goes back
	check(not is_instance_valid(aim._gap) or aim._gap == null, "letting go takes the gap away")
	aim.free()
	hand.free()
	completed = true

# Units resting on the board breathe on their own beat, the heavy ones slower and deeper; it stays tiny.
func test_resting_units_breathe():
	var lo = 9.0
	var hi = 0.0
	for i in range(200):
		var k = Weight.breath_at(i * 0.05, 3, 0)
		lo = min(lo, k)
		hi = max(hi, k)
	check(lo >= 1.0 and hi <= 1.0 + Weight.BREATH_DEPTH + 0.0001 and hi > 1.004, "a light unit swells less than 1%")
	var big_hi = 0.0
	for i in range(300):
		big_hi = max(big_hi, Weight.breath_at(i * 0.05, 3, 3))
	check(big_hi > hi and big_hi < 1.03, "a colossal one breathes deeper, still under 3%")
	check(Weight.breath_at(1.0, 3, 0) != Weight.breath_at(1.0, 4, 0), "neighbours do not breathe in step")
	var slot = Control.new()
	Weight.breathe(slot, 1, 2)
	check(slot.scale == Vector2.ONE, "outside the tree nothing moves")
	slot.free()
	completed = true

# A cast spell swells away once it has been seen (full effects): the move lasts long enough for it.
func test_spell_release_time():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var before = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var events = [{"t": "cast", "p": 0, "card": "base:spark", "target": -1}]
	var full = BattleFx.plan(before, before, events, "full")
	var reduced = BattleFx.plan(before, before, events, "reduced")
	check(full[0]["anim"] == "cast" and full[0]["full"], "a full cast step says so")
	check(not reduced[0]["full"], "a reduced one does not swell")
	check(BattleFx.duration(full) >= 0.72 + BattleFx.RELEASE, "the move waits for the release")
	completed = true

# Taking a reward lifts the chosen card off the page only inside the running game; tests take it the plain way.
func test_reward_take_away_outside_tree():
	var RewardFeel = load("res://src/ui/reward_feel.gd")
	var w = Control.new()
	check(RewardFeel.take_away(null, w) == null, "nothing to fly outside the tree")
	w.free()
	completed = true

func test_heavy_deaths_collapse():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var empty = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var deaths = func(cost, champ = false, level = "full"):
		return BattleFx.plan(_after(cost, champ), empty, [], level).filter(func(s): return s["anim"] == "death")
	var light = deaths.call(1)
	var big = deaths.call(8)
	var champ = deaths.call(2, true)
	check(light.size() == 1 and int(light[0]["weight"]) == 0 and not BattleFx._collapses(light[0]), "a cheap unit dies the usual way")
	check(big.size() == 1 and int(big[0]["weight"]) == 3 and BattleFx._collapses(big[0]), "an 8-mana unit collapses")
	check(champ.size() == 1 and BattleFx._collapses(champ[0]), "a champion collapses like a heavy unit")
	var reduced = deaths.call(8, false, "reduced")
	check(reduced.size() == 1 and not BattleFx._collapses(reduced[0]), "reduced effects keep the plain fade")
	check(BattleFx.duration(big) > BattleFx.duration(light), "a collapse takes longer than a light death")
	check(Weight.collapse_hit(3) > Weight.collapse_hit(2) and Weight.collapse_time(3) > Weight.collapse_hit(3),
		"colossal units shudder longer before they hit the table")
	check(Weight.collapse_sound(2) == "land_1" and Weight.collapse_sound(3) == "land_2", "the crash is a tier lighter than the landing")
	var sounds = Juice.sound_times(big).map(func(x): return x[1])
	check("land_2" in sounds, "a colossal death crashes as it hits the table")
	check(not ("land_0" in Juice.sound_times(light).map(func(x): return x[1])), "a light death has no crash")
	var gone = big[0].duplicate()
	gone["how"] = "recall"
	check(not BattleFx._collapses(gone), "a recalled unit leaves its own way, not as a collapse")
	var thrown = big[0].duplicate()
	thrown["thrown"] = true
	check(not BattleFx._collapses(thrown), "an overkilled unit is still thrown")
	completed = true
