extends RefCounted
# Who walks on the living map (2026-12-23; the land itself is map_land.gd): small figures drawn in code that stride along
# the roads and pace about where they wait. The Hunter with its hound, the road rival with their pennant and sack, foes with
# a grudge, golden foes with their loot, a hunted monster at its lair, a wild one where it joins a battle and what only comes
# out at night. The rules are not here: who is where comes from hunter_ui.gd, rival_ui.gd and the stops themselves.
#   haunts(run, nodes, centers, hidden)   which stops have someone pacing behind them (pure)
#   Figure                                 one walker; its feet stand at its own (0, 0)
const Bounties = preload("res://src/progression/bounties.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const MapView = preload("res://src/ui/map_view.gd")

const RED = Color("#ff5a48")
const GOLD = Color("#ffd267")
const GREEN = Color("#a9e27c")
const PALE = Color("#a9b8ff")
const CYAN = Color("#74e6f0")
const MOST = 6          # figures at stops, at most (the nearest ones: every one is drawn again as it walks)
const STEP = 0.06       # seconds between two drawings of a figure that moves
# [until this part of the round, walks to this part of its span (-1 .. 1)]: what a figure does while it waits
const ROUND = [[0.12, 0.0], [0.34, -1.0], [0.44, -1.0], [0.78, 1.0], [0.86, 1.0], [1.0, 0.0]]

# [{"stop", "kind", "colour"}] of the stops somebody haunts, nearest to where you stand first.
static func haunts(run, nodes: Array, centers: Dictionary, hidden := {}) -> Array:
	var done = run.state.get("completed", [])
	var here = centers.get(str(run.state.get("position", "")), Vector2.ZERO)
	var out = []
	for n in nodes:
		var id = str(n["id"])
		if done.has(n["id"]) or hidden.has(id) or not centers.has(n["id"]) or not n.get("enemy") is Dictionary:
			continue
		if n.get("grudge") is Dictionary:
			out.append({"stop": id, "kind": "brute", "colour": RED})
		elif n.has("echo"):   # your own old deck (src/adventure/echoes.gd)
			out.append({"stop": id, "kind": "shade", "colour": CYAN})
		elif not Bounties.of_enemy(n["enemy"]).is_empty():   # the monster you hunt (src/progression/bounties.gd)
			out.append({"stop": id, "kind": "beast", "colour": GREEN})
		elif Gilded.is_golden(run, n):
			out.append({"stop": id, "kind": "hoarder", "colour": GOLD})
		elif run.monster_for(n) != "":   # a wild monster joins the battle (src/adventure/monsters.gd)
			out.append({"stop": id, "kind": "beast", "colour": GREEN})
		elif n.has("by_day"):   # night has fallen there: another foe holds the stop (src/adventure/day_night.gd)
			out.append({"stop": id, "kind": "shade", "colour": PALE})
	out.sort_custom(func(a, b): return centers[a["stop"]].distance_to(here) < centers[b["stop"]].distance_to(here))
	return out.slice(0, MOST)

# Where a waiting figure is `f` (0..1) through its round: [-1 .. 1 of its span, is it walking, which way it looks].
static func waiting(f: float) -> Array:
	var from = 0.0
	var at = 0.0
	for r in ROUND:
		if f <= r[0]:
			var going = absf(r[1] - at) > 0.01
			return [lerpf(at, r[1], (f - from) / (r[0] - from)), going, (1.0 if r[1] > at else -1.0) if going else (1.0 if at < 0.0 else -1.0)]
		from = r[0]
		at = r[1]
	return [0.0, false, 1.0]

# The point `f` of the way along a road, measured in length (a curve's points lie closer where it bends).
static func along(road: PackedVector2Array, f: float) -> Vector2:
	var whole = 0.0
	for i in range(road.size() - 1):
		whole += road[i].distance_to(road[i + 1])
	var left = whole * clampf(f, 0.0, 1.0)
	for i in range(road.size() - 1):
		var d = road[i].distance_to(road[i + 1])
		if left <= d and d > 0.0:
			return road[i].lerp(road[i + 1], left / d)
		left -= d
	return road[-1]

# A token with a figure strides along the road from `from` to `to` (both its top left corner).
static func stride(token, figure, from: Vector2, to: Vector2, axis: int, wait: float, time: float):
	var road = MapView.curve(from, to, axis, 14)
	token.position = from
	figure.hurry = true
	figure.look = -1.0 if to.x < from.x - 1.0 else 1.0
	var t = token.create_tween()
	if wait > 0.0:
		t.tween_interval(wait)
	t.tween_method(func(f): token.position = along(road, f), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func(): figure.hurry = false)

class Figure extends Control:
	const Movers = preload("res://src/ui/map_movers.gd")
	const MapLand = preload("res://src/ui/map_land.gd")
	const INK = Color(0.035, 0.03, 0.05)
	var kind = "cloak"
	var colour = Color.WHITE
	var tall = 52.0
	var span = 0.0        # how far it paces to either side while it waits (0: it stands)
	var secs = 9.0        # one round of that
	var moving = true
	var hurry = false     # it walks somewhere: its token moves, it only strides
	var look = 1.0
	var home = Vector2.ZERO
	var _t = 0.0
	var _step = 0.0
	var _wait = 0.0
	var _going = false

	func setup(what: String, tone: Color, high: float, at: Vector2, pace := 0.0, began := 0.0):
		kind = what
		colour = tone
		tall = high
		home = at
		position = at
		span = pace
		_t = began
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		name = "MapFigure"
		return self

	func _ready():
		set_process(moving)
		MapLand.boxed(self, Rect2(-60, -90, 120, 110))

	func _process(delta):
		_t += delta
		_wait -= delta
		_going = hurry
		if hurry:
			position = home
		elif span > 0.0:
			var w = Movers.waiting(fmod(_t / secs, 1.0))
			position = home + Vector2(span * w[0], 0)
			_going = w[1]
			look = w[2]
		if _going:
			_step += delta * (13.0 if hurry else 7.0)
		if _wait <= 0.0:
			_wait = Movers.STEP
			queue_redraw()

	func _draw():
		var u = tall / 50.0
		draw_texture_rect(MapLand.puff(), Rect2(-17 * u, -5 * u, 34 * u, 10 * u), false, Color(0, 0, 0, 0.75))
		draw_texture_rect(MapLand.puff(), Rect2(-30 * u, -tall * 1.05, 60 * u, tall * 1.2), false, Color(colour, 0.20))   # so it stands out from the land
		var bob = absf(sin(_step)) * 1.6 if _going else 0.5 + 0.5 * sin(_t * 2.0)
		draw_set_transform(Vector2(0, -bob * 0.5 * u), 0.0, Vector2(u * look, u))
		match kind:
			"hunter":
				_hound()
				_walker(1.0, Color("#3a0d12"), true)
				_spear()
			"cloak":
				_walker(0.94, Color("#39415c").lerp(colour, 0.22), false)
				_pennant()
			"brute":
				_brute()
			"beast":
				_beast()
			"hoarder":
				_hoarder()
			"shade":
				_shade()
		draw_set_transform(Vector2.ZERO)

	func _legs(hip: float, wide: float, stride: float, thick: float):
		var s = sin(_step) * stride if _going else wide * 0.5
		for k in [-1.0, 1.0]:
			var lift = maxf(0.0, cos(_step) * k) * 3.0 if _going else 0.0
			draw_line(Vector2(k * wide * 0.4, hip), Vector2(k * s, -lift), INK, thick)
			draw_line(Vector2(k * s - 1.0, -lift - 0.8), Vector2(k * s + 4.0, -lift - 0.8), INK, thick * 0.8)

	# A shape shaded from above: `light` at its top, dark at its foot.
	func _shaded(pts: PackedVector2Array, light: Color, dark: Color):
		var top = INF
		var foot = -INF
		for p in pts:
			top = minf(top, p.y)
			foot = maxf(foot, p.y)
		var cols = PackedColorArray()
		for p in pts:
			cols.append(light.lerp(dark, clampf((p.y - top) / maxf(1.0, foot - top) * 1.15, 0.0, 1.0)))
		draw_polygon(pts, cols)

	# A cloaked walker with a hood; its cloak blows out behind it.
	func _walker(big: float, cloth: Color, horns: bool):
		_legs(-16, 6, 7.5, 3.4)
		var blow = sin(_t * 3.1) * 1.6 + (5.0 if _going else 1.0)
		var pts = PackedVector2Array([Vector2(4, -39), Vector2(7.5, -32), Vector2(8.5, -20), Vector2(7, -9), Vector2(2, -11), Vector2(-3, -7.5), Vector2(-8 - blow, -8 + sin(_t * 4.0)),
			Vector2(-10 - blow * 0.6, -20), Vector2(-7.5, -33), Vector2(-4, -39)])
		for i in range(pts.size()):
			pts[i] *= big
		draw_colored_polygon(pts, INK)
		var inner = PackedVector2Array()
		for p in pts:
			inner.append(p * Vector2(0.78, 0.9) + Vector2(-0.6, -2.6))
		_shaded(inner, cloth.lightened(0.12), cloth.darkened(0.72))
		for k in [[-1.0, -34.0, -5.0, -12.0], [3.0, -33.0, 3.5, -13.0]]:   # folds
			draw_line(Vector2(k[0], k[1]) * big, Vector2(k[2] - blow * 0.4, k[3]) * big, Color(INK, 0.6), 1.3, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -33) * big, Vector2(-3, -40) * big, Vector2(5, -40) * big, Vector2(9, -32) * big, Vector2(2, -29.5) * big]), cloth.darkened(0.45))   # the mantle
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]), Color(colour, 0.85), 1.2, true)   # lit from in front
		var h = Vector2(1.5, -42) * big
		draw_colored_polygon(PackedVector2Array([h + Vector2(-6.5, 4), h + Vector2(-6.5, -3), h + Vector2(-2, -8.5), h + Vector2(3.5, -7), h + Vector2(6.8, -1), h + Vector2(5, 4.5)]), INK)
		draw_polyline(PackedVector2Array([h + Vector2(-2, -8.5), h + Vector2(3.5, -7), h + Vector2(6.8, -1), h + Vector2(5, 4.5)]), Color(colour, 0.85), 1.2, true)
		if horns:
			for k in [[-2.0, -9.0, -6.0], [2.5, -8.0, 7.0]]:
				var tip = h + Vector2(k[2], -19)
				draw_polyline(PackedVector2Array([h + Vector2(k[0], k[1]), h + Vector2(k[0] + k[2] * 0.6, -13), tip]), INK, 2.2, true)
				draw_line(h + Vector2(k[0] + k[2] * 0.6, -13), h + Vector2(k[0] + k[2] * 1.3, -14.5), INK, 1.8, true)
			_eyes(h + Vector2(2.6, -1.2), 2.6)

	func _eyes(at: Vector2, gap: float):
		var glow = 0.75 + 0.25 * sin(_t * 3.4)
		for k in [-0.5, 0.5]:
			draw_circle(at + Vector2(k * gap * 1.5, 0), 2.6, Color(colour, 0.35 * glow))
			draw_circle(at + Vector2(k * gap * 1.5, 0), 1.25, Color(colour.lightened(0.35), glow))

	func _spear():
		draw_line(Vector2(11, -2), Vector2(8, -56), Color("#7a5a48"), 2.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(5.6, -55), Vector2(7.6, -66), Vector2(10.6, -55.4)]), Color("#b9a9a4"))
		draw_line(Vector2(6.6, -26), Vector2(10, -27), INK, 3.0)

	func _hound():
		var s = sin(_step + 1.3) * 4.0 if _going else 1.0
		var at = Vector2(-22, 0)
		for k in [[-7.0, 1.0], [-5.0, -1.0], [5.0, -1.0], [7.0, 1.0]]:
			draw_line(at + Vector2(k[0], -9), at + Vector2(k[0] + s * k[1], 0), INK, 2.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -13), at + Vector2(-2, -13.5), at + Vector2(6, -16), at + Vector2(9, -13), at + Vector2(7, -7), at + Vector2(-4, -8), at + Vector2(-10, -8)]), INK)
		draw_colored_polygon(PackedVector2Array([at + Vector2(5, -16), at + Vector2(7, -21), at + Vector2(10, -18), at + Vector2(16, -14.5), at + Vector2(15, -12.5), at + Vector2(8, -11.5)]), INK)
		draw_polyline(PackedVector2Array([at + Vector2(-10, -12), at + Vector2(-15, -14 + sin(_t * 5.0) * 1.5), at + Vector2(-18, -18)]), INK, 1.8, true)
		draw_polyline(PackedVector2Array([at + Vector2(-10, -13.4), at + Vector2(-2, -14), at + Vector2(6, -16.4)]), Color(colour, 0.6), 1.0, true)
		draw_circle(at + Vector2(11, -16), 1.1, colour.lightened(0.3))

	# The rival's staff with a pennant in their colour, and the sack with what they took.
	func _pennant():
		draw_circle(Vector2(-10, -27), 6.0, INK)
		draw_circle(Vector2(-10.4, -27.6), 4.8, Color("#4b3826"))
		draw_arc(Vector2(-10.4, -27.6), 3.8, PI, PI * 1.6, 6, Color("#8a6c48"), 1.2, true)
		draw_line(Vector2(11, -1), Vector2(11, -58), Color("#2a1d16"), 2.0, true)
		var wave = sin(_t * 4.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(11, -58), Vector2(-3, -56 + wave), Vector2(1, -51.5 + wave), Vector2(-3, -47 + wave), Vector2(11, -46)]), colour.darkened(0.18))

	# A foe that beat you once: broad, horned, an axe over its shoulder.
	func _brute():
		_legs(-17, 12, 8.0, 5.4)
		var heave = sin(_t * 2.4) * 0.8
		draw_line(Vector2(-14, -22), Vector2(9, -52), Color("#2a1a14"), 2.6, true)
		draw_colored_polygon(PackedVector2Array([Vector2(3, -56), Vector2(13, -61), Vector2(19, -51), Vector2(10, -45)]), Color("#8d8588"))
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -14), Vector2(-15, -30), Vector2(-12, -39 - heave), Vector2(0, -42 - heave), Vector2(12, -38 - heave), Vector2(15, -29), Vector2(9, -14)]), INK)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -16), Vector2(-11, -30), Vector2(-9, -37 - heave), Vector2(0, -39 - heave), Vector2(8, -36 - heave), Vector2(10, -29), Vector2(6, -16)]), Color("#2a1416"))
		for i in range(3):   # plates over its chest
			draw_polyline(PackedVector2Array([Vector2(-7 + i, -33 + i * 5.5 - heave), Vector2(1, -30.5 + i * 5.5 - heave), Vector2(9 - i * 0.6, -33 + i * 5.5 - heave)]), Color("#7c4a44"), 1.5, true)
		_shaded(PackedVector2Array([Vector2(-17, -31), Vector2(-14, -40 - heave), Vector2(-6, -42 - heave), Vector2(-5, -34)]), Color("#8d8588"), Color("#2b2528"))
		_shaded(PackedVector2Array([Vector2(17, -30), Vector2(14, -39 - heave), Vector2(7, -41 - heave), Vector2(6, -33)]), Color("#a39a9c"), Color("#352d30"))
		draw_polyline(PackedVector2Array([Vector2(0, -42 - heave), Vector2(12, -38 - heave), Vector2(15, -29), Vector2(9, -14)]), Color(colour, 0.9), 1.3, true)
		var h = Vector2(5, -43 - heave)
		draw_circle(h, 5.8, INK)
		for k in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([h + Vector2(k * 4.0, -3), h + Vector2(k * 9.5, -5), h + Vector2(k * 10.0, -11)]), Color("#d6c7b2"), 2.0, true)
		_eyes(h + Vector2(1.4, 0), 2.6)

	# A hunted monster: heavy in front, a crest of spikes down its back, a long tail.
	func _beast():
		var s = sin(_step) * 6.0 if _going else 1.5
		for k in [[-15.0, 1.0], [-10.0, -1.0], [9.0, -1.0], [15.0, 1.0]]:
			draw_line(Vector2(k[0], -17), Vector2(k[0] + s * k[1], 0), INK, 5.0)
		draw_polyline(PackedVector2Array([Vector2(-17, -22), Vector2(-26, -20 + sin(_t * 2.0) * 2.0), Vector2(-33, -25 + sin(_t * 2.0) * 4.0)]), INK, 5.0, true)
		_shaded(PackedVector2Array([Vector2(-19, -25), Vector2(-6, -31), Vector2(8, -38), Vector2(19, -33), Vector2(20, -20), Vector2(10, -11), Vector2(-4, -14), Vector2(-17, -13)]), Color("#3c4436"), INK)
		for i in range(6):
			var at = Vector2(-17 + i * 5.4, -26 - i * 2.4)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-2.6, 1.5), at + Vector2(-2.4, -6.5 - i * 0.7), at + Vector2(3.0, -0.5)]), Color("#6f7a5c"))
		draw_colored_polygon(PackedVector2Array([Vector2(14, -36), Vector2(23, -37), Vector2(33, -28), Vector2(32, -24), Vector2(22, -21), Vector2(14, -23)]), INK)
		draw_colored_polygon(PackedVector2Array([Vector2(26, -24), Vector2(28, -19), Vector2(29.5, -24)]), Color("#d6c7b2"))
		draw_polyline(PackedVector2Array([Vector2(8, -38), Vector2(19, -36), Vector2(24, -36), Vector2(33, -28)]), Color(colour, 0.8), 1.3, true)
		_eyes(Vector2(24, -31), 1.6)

	# A golden foe: small, quick, bent under its sack of gold.
	func _hoarder():
		_legs(-10, 6, 6.5, 2.8)
		draw_circle(Vector2(-7, -22), 12.0, INK)
		draw_circle(Vector2(-7.6, -22.8), 10.4, Color("#4a3214"))
		draw_circle(Vector2(-8.8, -25.0), 7.6, Color("#7a5620"))
		for k in [Vector2(-13, -31), Vector2(-7, -34), Vector2(-3, -31)]:   # gold at its mouth
			draw_circle(k, 2.0, colour)
		draw_arc(Vector2(-7.6, -22.8), 9.0, PI * 1.05, PI * 1.6, 8, colour.lightened(0.4), 1.4, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-2, -9), Vector2(-1, -21), Vector2(6, -24), Vector2(9, -18), Vector2(7, -9)]), INK)
		draw_circle(Vector2(9, -25), 4.6, INK)
		draw_colored_polygon(PackedVector2Array([Vector2(6, -27), Vector2(1, -35), Vector2(9, -30)]), INK)
		_eyes(Vector2(10.4, -25.4), 1.7)
		for i in range(3):   # glints
			var g = fmod(_t * 0.7 + i * 0.33, 1.0)
			draw_circle(Vector2(-14 + i * 7, -34 - g * 9), 1.4 * (1.0 - g), Color(colour.lightened(0.4), 1.0 - g))

	# What only comes out at night: a drifting shape without feet.
	func _shade():
		var pts = PackedVector2Array([Vector2(0, -48), Vector2(6, -43), Vector2(8, -34), Vector2(9, -20)])
		for i in range(6):
			pts.append(Vector2(8 - i * 3.4 - (4.0 if _going else 0.0) * i / 5.0, -6 - (5.0 if i % 2 == 0 else 0.0) + sin(_t * 3.0 + i * 1.7) * 2.4))
		pts.append_array(PackedVector2Array([Vector2(-10, -20), Vector2(-8, -34), Vector2(-6, -43)]))
		_shaded(pts, Color(0.30, 0.34, 0.62, 0.9), Color(0.06, 0.07, 0.18, 0.55))
		draw_polyline(pts, Color(colour, 0.75), 1.2, true)
		_eyes(Vector2(2, -40), 2.8)
