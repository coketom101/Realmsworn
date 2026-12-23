extends RefCounted
# Day and night on screen (2026-12-22; rules in src/adventure/day_night.gd): the night sky over the dark part of the
# map's road, the chip that says when the light changes, the notice when it does, and the words of the stop preview,
# the camp and the battle. The page's painting turns moonlit in src/ui/backdrop.gd (set_night), scenes in
# scene_backdrop.gd. All drawn in code; nothing here moves by itself, so it costs a phone nothing per frame.
const DayNight = preload("res://src/adventure/day_night.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const Rng = preload("res://src/engine/rng.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const MOON = Color("#a9b8ff")
const SUN = Color("#ffcf7a")
const DEEP = Color("#152263")
const DUSK = Color("#7a3f86")
const DAWN = Color("#d98a4e")

static var last = {}   # {"run": key, "dark": bool}: the light of the last map shown

# ---------- the map ----------
# The dark parts of the road along the map's direction: [{"from", "to", "top", "step"}] in map pixels ("from" is where
# night falls; `top`: the highest stop in it; `step`: from one column to the next, negative on roads that climb). nodes: the stops drawn, centers: their places.
static func bands(run, nodes, centers, dir) -> Array:
	var state = run.state
	if not DayNight.on(state):
		return []
	var axis = 1 if dir == "up" else 0
	var sum = {}
	var top = {}
	for n in nodes:
		var c = DayNight.column_of(state, n)
		if c < 0 or not centers.has(n["id"]):
			continue
		var at = centers[n["id"]]
		sum[c] = sum.get(c, Vector2.ZERO) + Vector2(at[axis], 1)
		top[c] = min(top.get(c, INF), at.y)
	var out = []
	var c = 0
	var end = int(state["night"]["last"])
	while c < end:
		if not DayNight.night_at(state, c) or not sum.has(c):
			c += 1
			continue
		var first = c
		while DayNight.night_at(state, c + 1) and sum.has(c + 1):
			c += 1
		var mid = func(k): return sum[k].x / sum[k].y
		var step = 90.0
		if sum.has(first - 1):
			step = abs(mid.call(first) - mid.call(first - 1)) / 2.0
		var way = -1.0 if axis == 1 else 1.0
		var high = INF
		for k in range(first, c + 1):
			high = min(high, top[k])
		out.append({"from": mid.call(first) - step * way, "to": mid.call(c) + step * way, "top": high, "step": step * 2.0 * way})
		c += 1
	return out

# Lays the night over the map's dark stops, behind the roads. Null when the road has none.
static func add_sky(run, pan, nodes, centers, dir) -> Variant:
	var list = bands(run, nodes, centers, dir)
	if list.is_empty():
		return null
	var sky = NightSky.new()
	sky.name = "NightSky"
	sky.bands = list
	sky.up = dir == "up"
	sky.pan = pan
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.add_child(sky)
	pan.move_child(sky, 0)
	pan.under = sky
	return sky

# Bands of night with stars and a crescent moon; dusk colours the edge you walk in by, dawn the one you leave by. It
# fills the map's window (MapPan) and thins out towards the window's edges, so the map never ends in a line; the
# window asks for a new drawing whenever the map moves.
class NightSky extends Control:
	const SOFT = 0.42      # how much of a column dusk and dawn take (on each side of the edge)
	const EDGE = 70.0      # how far in from the window's edges the night is thinner
	var bands = []
	var up = false
	var pan = null
	var origin = Vector2.ZERO   # where the map's window begins in this control (the living map lays the night over the whole page)
	var edge = EDGE

	# along: distance along the road, across: the other way (both in the window)
	func _p(along: float, across: float) -> Vector2:
		return Vector2(across, along) if up else Vector2(along, across)

	# How much of the night shows `at` pixels into a window `wide` pixels wide.
	static func _edge(at: float, wide: float, thin: float) -> float:
		return clampf(min(at, wide - at) / minf(thin, wide / 3.0), 0.0, 1.0) if thin > 0.0 else 1.0

	# One strip of sky from `a` to `b` along the road, cut where the window's edges begin to thin it.
	func _strip(a: float, b: float, ca: Color, cb: Color):
		var long = size.y if up else size.x
		var wide = size.x if up else size.y
		var rows = [0.0, minf(edge, wide / 3.0), wide - minf(edge, wide / 3.0), wide]
		var cuts = [a, b]
		for c in [0.0, minf(edge, long / 3.0), long - minf(edge, long / 3.0), long]:
			if (c - a) * (c - b) < 0.0:
				cuts.append(c)
		cuts.sort()
		for k in range(cuts.size() - 1):
			if cuts[k + 1] <= 0.0 or cuts[k] >= long:
				continue
			var c0 = ca.lerp(cb, (cuts[k] - a) / (b - a))
			var c1 = ca.lerp(cb, (cuts[k + 1] - a) / (b - a))
			c0.a *= _edge(cuts[k], long, edge)
			c1.a *= _edge(cuts[k + 1], long, edge)
			for i in range(3):
				var e0 = _edge(rows[i], wide, edge)
				var e1 = _edge(rows[i + 1], wide, edge)
				draw_polygon(PackedVector2Array([_p(cuts[k], rows[i]), _p(cuts[k + 1], rows[i]), _p(cuts[k + 1], rows[i + 1]), _p(cuts[k], rows[i + 1])]),
					PackedColorArray([Color(c0, c0.a * e0), Color(c1, c1.a * e0), Color(c1, c1.a * e1), Color(c0, c0.a * e1)]))

	func _draw():
		var night = Color(DEEP, 0.6)
		var from = origin + pan.offset + pan.lead()
		var start = from.y if up else from.x
		for band in bands:
			var a = start + band["from"] * pan.zoom
			var b = start + band["to"] * pan.zoom
			var soft = band["step"] * SOFT * pan.zoom
			_strip(a - soft, a, Color(DUSK, 0.0), Color(DUSK, 0.34))
			_strip(a, a + soft, Color(DUSK, 0.34), night)
			_strip(a + soft, b - soft, night, night)
			_strip(b - soft, b, night, Color(DAWN, 0.3))
			_strip(b, b + soft, Color(DAWN, 0.3), Color(DAWN, 0.0))
			var r = Rng.new(int(abs(band["from"])) * 31 + int(abs(band["to"])) + 7)
			var wide = pan.extent.x if up else pan.extent.y
			for i in range(int(abs(band["to"] - band["from"]) / 7.0)):
				var at = from + _p(lerpf(band["from"], band["to"], r.next_int(1000) / 1000.0), wide * r.next_int(1000) / 1000.0) * pan.zoom
				draw_circle(at, 0.7 + r.next_int(100) / 90.0, Color(1, 1, 1, 0.25 + r.next_int(60) / 100.0))
			var mid = (band["from"] + band["to"]) / 2.0
			var moon = from + (Vector2(wide - 60.0, mid) if up else Vector2(mid, band["top"] - 86.0)) * pan.zoom
			if not up:
				moon.y = maxf(moon.y, 40.0)   # a low window (sideways phones) keeps it in sight
			draw_circle(moon, 30.0, Color(MOON, 0.07))
			draw_circle(moon, 22.0, Color(MOON, 0.09))
			StatIcon.crescent(self, moon, 13.0, Color("#eef1ff"))

static func rules_text() -> String:
	return "At night enemies have more Nexus health and one more effect, and night foes come out. A win pays %d to %d more gold and one more reward to choose from. Rest at a camp to sleep until dawn." % [
		DayNight.GOLD["encounter"], DayNight.GOLD["boss"]]

# "NIGHT IN 3 STOPS" with a sun, or "DAWN IN 2 STOPS" with a moon; a tap says what nights do. Null when the light
# never changes again (or the run has no nights).
static func add_chip(host, row) -> Variant:
	var words = DayNight.forecast(host.run()).to_upper()
	if words == "":
		return null
	var dark = DayNight.now(host.run())
	var tone = MOON if dark else SUN
	var ui = host.ui
	var b = HunterUI.chip(host, row, "NightChip", words, "", rules_text(), tone, tone.lightened(0.25), dark, func(): ui.toasts.say(rules_text()) if ui.toasts != null else null)
	for st in ["normal", "pressed", "hover", "hover_pressed"]:
		b.get_theme_stylebox(st).content_margin_left = 32.0
	var icon = StatIcon.make("moon" if dark else "sun", 18, tone.lightened(0.3))
	icon.name = "NightChipIcon"
	icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	icon.offset_left = 9
	icon.offset_right = 27
	icon.offset_top = -9
	icon.offset_bottom = 9
	b.add_child(icon)
	return b

# Says so when the light changed since the last map of this run ("" when it did not).
static func change(run) -> String:
	if not DayNight.on(run.state):
		return ""
	var key = "%s|%s|%s" % [run.state.get("adventure", ""), run.state.get("seed", 0), run.state.get("floor", 1)]
	var dark = DayNight.now(run)
	var before = last
	last = {"run": key, "dark": dark}
	if before.get("run", "") != key or before["dark"] == dark:
		return ""
	return "Night falls. The road ahead is harder, and pays better." if dark else "Dawn breaks. The night foes are gone."

# ---------- stops ----------
# The night's line on a stop's card, "" by day: what it means for a battle, and for a camp.
static func stop_text(run, n) -> String:
	if not DayNight.is_night(run, n):
		return ""
	var t = str(n.get("type", ""))
	if DayNight.BATTLES.has(t):
		return "Night: a stronger enemy, %d more gold%s." % [DayNight.gold(run, n), " and one more reward to choose from" if str(n.get("reward", {}).get("choose", "")) != "" else ""]
	return "Night: rest here and you sleep until dawn." if t == "healer" else ""

# The stop preview's chips for a night battle: [icon, words, colour].
static func stakes(run, n) -> Array:
	if run == null or not DayNight.is_night(run, n):
		return []
	return [["moon", "NIGHT: +%d%% NEXUS" % int(DayNight.harder(run, n)["nexus"]), MOON]]

# What only the night pays, for the same row. `beside` is the gold the stop pays anyway: one chip counts both.
static func pay_stakes(run, n, tone: Color, beside = 0) -> Array:
	if run == null or not DayNight.is_night(run, n):
		return []
	var out = [["coin", ("%d gold at night" % (beside + DayNight.gold(run, n))) if beside > 0 else "+%d gold at night" % DayNight.gold(run, n), tone]]
	if str(n.get("reward", {}).get("choose", "")) != "":
		out.append(["card", "+1 choice", tone])
	return out
