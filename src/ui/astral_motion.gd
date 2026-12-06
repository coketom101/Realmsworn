extends RefCounted
# Realmsworn 2.0 motion helpers: the easing curves and timings we measured on astralab.win (Web Animations,
# docs/designs/astralab_ui_research.md), as our own code. Godot tweens have no cubic-bezier easing, so
# `curve_at(t, curve)` solves one, and `prop()` runs a property along it with tween_method.

# Curves as [x1, y1, x2, y2] (CSS cubic-bezier numbers).
const SLIDE_IN = [0.2, 0.8, 0.3, 1.0]       # VS halves, page parts arriving
const OVERSHOOT = [0.3, 1.6, 0.6, 1.0]      # VS diamond, cards popping in
const SLIDE_OUT = [0.6, 0.0, 0.8, 0.4]      # VS halves leaving
const FLIGHT = [0.4, 0.0, 0.2, 1.0]         # a card flying from the deck
const HOVER = [0.2, 0.8, 0.2, 1.0]          # hand card lifting under the pointer
const SWAY = [0.45, 0.0, 0.55, 1.0]         # sparks and back-and-forth moves
const CHOICE = [0.34, 1.56, 0.64, 1.0]      # choice and mulligan cards rising in

# y for x = t on the cubic bezier from (0,0) to (1,1) through (x1,y1) and (x2,y2).
static func curve_at(t: float, curve: Array) -> float:
	t = clamp(t, 0.0, 1.0)
	if t <= 0.0 or t >= 1.0:
		return t
	var x1 = float(curve[0])
	var y1 = float(curve[1])
	var x2 = float(curve[2])
	var y2 = float(curve[3])
	# find s with x(s) = t (x is increasing because x1 and x2 are in 0..1): a few Newton steps, then halving
	var s = t
	for i in range(8):
		var x = _bez(s, x1, x2) - t
		if abs(x) < 0.0001:
			return _bez(s, y1, y2)
		var d = _bez_d(s, x1, x2)
		if abs(d) < 0.000001:
			break
		s -= x / d
	var lo = 0.0
	var hi = 1.0
	s = t
	for i in range(30):
		var x = _bez(s, x1, x2)
		if abs(x - t) < 0.0001:
			break
		if x < t:
			lo = s
		else:
			hi = s
		s = (lo + hi) / 2.0
	return _bez(s, y1, y2)

static func _bez(s, p1, p2) -> float:
	var u = 1.0 - s
	return 3.0 * u * u * s * p1 + 3.0 * u * s * s * p2 + s * s * s

static func _bez_d(s, p1, p2) -> float:
	var u = 1.0 - s
	return 3.0 * u * u * p1 + 6.0 * u * s * (p2 - p1) + 3.0 * s * s * (1.0 - p2)

# Move obj.prop from `from` to `to` over `dur` seconds along `curve`, starting after `delay`, in parallel with
# whatever else the tween runs (the tween must be set_parallel(true)).
static func prop(tween: Tween, obj: Object, property: String, from, to, dur: float, curve: Array, delay: float = 0.0):
	obj.set(property, from)
	var step = func(t):
		if is_instance_valid(obj):
			obj.set(property, from + (to - from) * curve_at(t, curve))
	tween.tween_method(step, 0.0, 1.0, dur).set_delay(delay)
