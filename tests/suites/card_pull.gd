extends "res://tests/suite.gd"
# A dragged card is pulled to where it goes (src/ui/card_pull.gd, aim_layer.gd, battle_board.landing_place). Real input
# is checked by tools/card_pull_check.gd.
const CardPull = preload("res://src/ui/card_pull.gd")
const AimLayer = preload("res://src/ui/aim_layer.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")

func test_a_near_target_counts():
	var rects = {7: Rect2(100, 100, 100, 100), 9: Rect2(240, 100, 100, 100)}
	check(CardPull.nearest(Vector2(150, 150), rects) == 7, "the target under the pointer")
	check(CardPull.nearest(Vector2(100 - CardPull.REACH + 1, 150), rects) == 7, "one just within reach")
	check(CardPull.nearest(Vector2(100 - CardPull.REACH - 2, 150), rects) == -1, "none further off")
	check(CardPull.nearest(Vector2(100 - CardPull.REACH - 2, 150), rects, 7) == 7, "but it holds on to the one it had a little longer")
	check(CardPull.nearest(Vector2(100 - CardPull.REACH * CardPull.KEEP - 2, 150), rects, 7) == -1, "not for ever")
	check(CardPull.nearest(Vector2(229, 150), rects) == 9 and CardPull.nearest(Vector2(211, 150), rects) == 7, "between two the nearer one")
	check(CardPull.nearest(Vector2(150, 150), {}) == -1, "nothing to aim at")
	completed = true

func test_the_pull_grows_as_it_nears():
	var place = Vector2(500, 300)
	var last = -1.0
	for d in [400.0, 300.0, 200.0, 100.0, 40.0, 0.0]:
		var g = CardPull.grip(d, 300.0)
		check(g >= last and g <= CardPull.GRIP, "%d px away it holds with %.2f" % [d, g])
		last = g
	check(CardPull.grip(300.0, 300.0) == 0.0, "nothing out of reach")
	check(is_equal_approx(CardPull.grip(0.0, 300.0), CardPull.GRIP) and CardPull.GRIP < 1.0, "even at its place it still gives to the pointer")
	var at = Vector2(420, 260)
	check(CardPull.pulled(at, place, 300.0).distance_to(place) < at.distance_to(place), "the card is drawn in")
	check(CardPull.pulled(at, place, 300.0, 0.0) == at, "not while it is still over the hand")
	# never past the place, and moving the pointer closer never moves the card further off
	var far = INF
	for i in range(31):
		var from = CardPull.pulled(place + Vector2(300.0 - i * 10.0, 0), place, 300.0).x - place.x
		check(from >= 0.0 and from <= far + 0.001, "it comes in smoothly (%.1f)" % from)
		far = from
	completed = true

class Host extends RefCounted:
	var target_widgets = {}
	var preview = {}
	var game = null
	var played = []
	var targeted = false
	var where = {}
	var hand_peek_on = true
	func drag_plan(_i):
		return {"targeted": targeted, "valid": func(uid): return uid != 5}
	func _hide_inspect():
		pass
	func aim_source():
		return {}
	func hand_top():
		return 500.0
	func check_restored_hover():
		pass
	func sfx(name):
		played.append(name)
	func landing_place(_i):
		return where
	func set_hand_peek(on):
		hand_peek_on = on

func _drag(host):
	var aim = AimLayer.new()
	aim.host = host
	var hand = Control.new()
	var w = load("res://src/ui/card_widget.gd").new()
	w.info = {"kind": "unit", "name": "x", "cost": 1}
	w.size = Vector2(100, 140)
	w.position = Vector2(300, 520)
	w.lift_home = w.position
	hand.add_child(w)
	aim.press(0, w, Vector2(350, 590))
	aim.motion(Vector2(350, 560))
	return [aim, w, hand]

func test_a_held_card_is_drawn_to_its_place():
	var host = Host.new()
	var row = Control.new()
	var other = Control.new()
	other.position = Vector2(200, 0)
	row.add_child(other)
	host.where = {"slot": true, "rect": Rect2(400, 250, 100, 80), "reach": 300.0, "col": Color.WHITE, "moves": [[other, -60.0]]}
	var d = _drag(host)
	var aim = d[0]
	check(host.hand_peek_on, "the hand stays up while the card is over it")
	aim.motion(Vector2(430, 340))
	check(not host.hand_peek_on, "it sinks once the card is over the table, so your row can be seen")
	var bare = Vector2(430, 340) - aim.grab + d[1].size / 2.0
	var mid = aim._place(d[1]) + d[1].size / 2.0
	var place = Vector2(450, 290)
	check(mid.distance_to(place) < bare.distance_to(place) - 5.0, "the card leaves the pointer for its place (%.0f of %.0f px)" % [mid.distance_to(place), bare.distance_to(place)])
	check(host.played.count("hover") == 1, "a soft tick as it takes hold (%s)" % [host.played])
	for i in range(40):
		aim._process(0.05)
	check(absf(other.position.x - 140.0) < 0.5, "the row makes room (%.1f)" % other.position.x)
	aim.motion(Vector2(350, 590))
	check(host.hand_peek_on, "back over the hand it rises again")
	var act = aim.release(Vector2(350, 590))
	check(act.is_empty(), "let go there the card goes back")
	for i in range(60):
		aim._process(0.05)
	check(absf(other.position.x - 200.0) < 0.5 and aim.pull.place.is_empty(), "and the row closes again (%.1f)" % other.position.x)
	for n in [aim, d[2], row]:
		n.free()
	completed = true

func test_letting_go_plays_by_the_pointer():
	var host = Host.new()
	host.where = {"slot": true, "rect": Rect2(400, 250, 100, 80), "reach": 300.0, "col": Color.WHITE, "moves": []}
	var d = _drag(host)
	d[0].motion(Vector2(430, 340))
	check(d[0].release(Vector2(430, 340)) == {"type": "play", "player": 0, "index": 0}, "over the table it is played")
	d[0].free()
	d[2].free()
	completed = true

func test_reduced_motion_keeps_the_card_on_the_pointer():
	var UITheme = AimLayer.UITheme
	var before = UITheme.reduced_motion
	UITheme.reduced_motion = true
	var host = Host.new()
	host.where = {"slot": true, "rect": Rect2(400, 250, 100, 80), "reach": 300.0, "col": Color.WHITE, "moves": []}
	var d = _drag(host)
	d[0].motion(Vector2(430, 340))
	check(d[0]._place(d[1]).distance_to(Vector2(430, 340) - d[0].grab) < 0.01, "no pull")
	d[0]._process(0.5)
	check(d[0].pull.near > 0.5, "but its place still lights up")
	UITheme.reduced_motion = before
	d[0].free()
	d[2].free()
	completed = true

func test_a_reaction_and_the_row_keep_apart():
	# a unit that flinches while its row makes room comes back to where it was
	var slot = Control.new()
	slot.size = Vector2(100, 80)
	slot.position = Vector2(50, 10)
	Reactions._pose(slot, "a", Vector2(5, 6))
	Reactions.shift(slot, -30.0)
	check(slot.position == Vector2(25, 16), "both at once (%s)" % slot.position)
	Reactions._pose(slot, "a", Vector2(0, 2))
	Reactions.shift(slot, 30.0)
	Reactions._pose(slot, "a", Vector2.ZERO)
	check(slot.position == Vector2(50, 10), "nothing left over (%s)" % slot.position)
	slot.free()
	completed = true

func test_places_on_the_real_board():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	var g = ui.game
	g.phase = "main"
	g.priority = ui.ME
	g.players[ui.ME]["board"].clear()
	g.players[ui.ME]["landmarks"].clear()
	for i in range(2):
		g.summon(ui.ME, "base:recruit")
	g.players[ui.ME]["hand"] = ["base:recruit", "base:rime_hourglass", "base:bolt"]
	ui._refresh()
	var unit = ui.landing_place(0)
	check(unit["slot"] and unit["moves"].size() == 2, "a unit gets a place in the row, and both units move over")
	check(unit["rect"].size == ui._board_part().board_card_size(3), "as big as a row of three makes it")
	check(ui.landing_place(1)["slot"], "so does a landmark")
	check(not ui.landing_place(2)["slot"], "a spell has none: it goes to the middle of the table")
	check(ui.landing_place(9).is_empty() and ui.landing_place(-1).is_empty(), "nothing for a card that isn't there")
	completed = true
