extends RefCounted
# The look of each Spot and Rug (The Forgotten One; Thomas, 2026-12-10: "can it be replaced with a special effect that is
# more fitting"). Every mark keyword gets a small code-drawn scene of what it is, drawn inside its board tile
# (spot_marks.gd SpotTile) and tinting the glow under a unit that stands on it (SpotGlow):
#   Wet Floor   a puddle with spreading ripples and a little yellow warning sign
#   Bleach      a pale splash with bubbles rising off it
#   Polish      a gleaming floor: a shine sweeps across it and stars twinkle
#   Dust Sheet  a draped grey sheet with dust drifting over it
#   Tidy Away   a swirl that sweeps crumbs into the middle
#   Underlay    a quilted pad          Thick Pile  a shaggy rug whose tufts sway
#   Doormat     a bristly coir mat     Hearth Rug  a red rug with an ornate border and embers rising
# draw() takes a looping phase t (0..1): the tile tweens it while effects are on, else it stays still. A mark without
# a look of its own (a new keyword) gets the plain puddle or rug of its kind.
# Painted (Thomas chose painted art too, 2026-12-10): each look also has a small top-down painting on black,
# assets/vfx/elements/spotp_<look>.webp (prompts tools/art/vfx_art.py SPOT_PAINTINGS). With `painted` the tile draws
# that picture first and this script adds only the moving parts on top (ripples, bubbles, gleam, dust, crumbs, embers,
# the WELCOME and the warning sign); without the picture it draws the whole scene itself.
const PaintedFx = preload("res://src/ui/vfx/painted_fx.gd")

static var _painted = false

# The painting of a look (null when the game has none).
static func painting(style) -> Variant:
	var id = "spotp_" + str(style)
	return PaintedFx.texture(id) if style != "" and PaintedFx.painted(id) else null
const STYLES = {"wet_floor": "water", "bleach": "bleach", "polish": "shine", "dust_sheet": "sheet",
	"tidy_away": "sweep", "underlay": "quilt", "thick_pile": "shag", "doormat": "mat", "hearth_rug": "hearth"}
const COLOURS = {"water": Color("#4fc3ff"), "bleach": Color("#b8f5d0"), "shine": Color("#fff0a8"),
	"sheet": Color("#c9cfdf"), "sweep": Color("#d6a8ff"), "quilt": Color("#ead2a0"), "shag": Color("#d79a62"),
	"mat": Color("#b9813f"), "hearth": Color("#ff6a3d")}
const MOVING = ["water", "bleach", "shine", "sheet", "sweep", "shag", "hearth"]   # the looks that need a running phase

static func style_of(kw) -> String:
	var id = str(kw)
	return STYLES.get(id.get_slice(":", 1) if ":" in id else id, "")

static func colour_of(style, fallback) -> Color:
	return COLOURS.get(style, fallback)

static func moves(style) -> bool:
	return MOVING.has(style)

# Draws the look of `style` filling rect r of canvas item ci at phase t (0..1).
static func draw(ci: CanvasItem, r: Rect2, style: String, col: Color, t: float, font = null, painted = false):
	_painted = painted
	match style:
		"water": _water(ci, r, col, t)
		"bleach": _bleach(ci, r, col, t)
		"shine": _shine(ci, r, col, t)
		"sheet": _sheet(ci, r, col, t)
		"sweep": _sweep(ci, r, col, t)
		"quilt": _quilt(ci, r, col, t)
		"shag": _shag(ci, r, col, t)
		"mat": _mat(ci, r, col, t, font)
		"hearth": _hearth(ci, r, col, t)

static func _blob(c: Vector2, rx: float, ry: float, seed: float, n = 22) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(n):
		var a = TAU * i / float(n)
		var wob = 1.0 + 0.11 * sin(a * 3.0 + seed) + 0.06 * sin(a * 5.0 + seed * 2.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * wob)
	return pts

static func _ellipse(ci, c, rx, ry, col, width):
	ci.draw_set_transform(c, 0.0, Vector2(1.0, ry / max(rx, 0.01)))
	ci.draw_arc(Vector2.ZERO, rx, 0, TAU, 32, col, width / max(ry / max(rx, 0.01), 0.3), true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _water(ci, r, col, t):
	var c = r.get_center() + Vector2(-r.size.x * 0.06, r.size.y * 0.06)
	var rx = r.size.x * 0.40
	var ry = r.size.y * 0.30
	if not _painted:
		var puddle = _blob(c, rx, ry, 0.7)
		ci.draw_colored_polygon(puddle, Color(col.darkened(0.35), 0.55))
		ci.draw_colored_polygon(_blob(c + Vector2(-rx * 0.15, -ry * 0.2), rx * 0.55, ry * 0.4, 2.1, 16), Color(col, 0.22))
		puddle.append(puddle[0])
		ci.draw_polyline(puddle, Color(col.lightened(0.3), 0.75), 1.5, true)
	for i in range(3):
		var p = fposmod(t + i / 3.0, 1.0)
		_ellipse(ci, c, rx * (0.12 + 0.78 * p), ry * (0.12 + 0.78 * p), Color(col.lightened(0.45), 0.75 * (1.0 - p)), 1.5)
	# the little yellow warning sign standing in the puddle
	var h = r.size.y * 0.42
	var base = Vector2(r.end.x - r.size.x * 0.16, c.y + ry * 0.35)
	var tri = PackedVector2Array([base + Vector2(0, -h), base + Vector2(h * 0.42, 0), base + Vector2(-h * 0.42, 0)])
	ci.draw_colored_polygon(tri, Color("#ffd23f"))
	tri.append(tri[0])
	ci.draw_polyline(tri, Color(0.1, 0.08, 0.02), 1.5, true)
	ci.draw_line(base + Vector2(0, -h * 0.68), base + Vector2(0, -h * 0.32), Color(0.1, 0.08, 0.02), 2.0)
	ci.draw_circle(base + Vector2(0, -h * 0.17), 1.3, Color(0.1, 0.08, 0.02))

static func _bleach(ci, r, col, t):
	var c = r.get_center() + Vector2(0, r.size.y * 0.14)
	if not _painted:
		var splash = _blob(c, r.size.x * 0.38, r.size.y * 0.24, 1.9, 26)
		ci.draw_colored_polygon(splash, Color(col, 0.30))
		splash.append(splash[0])
		ci.draw_polyline(splash, Color(col, 0.7), 1.5, true)
		for i in range(3):   # droplets thrown out round the splash
			var a = 0.4 + i * 2.1
			ci.draw_circle(c + Vector2(cos(a) * r.size.x * 0.44, sin(a) * r.size.y * 0.3), 1.8, Color(col, 0.6))
	for i in range(7):
		var p = fposmod(t + i * 0.143, 1.0)
		var x = c.x + (fposmod(i * 0.37, 1.0) - 0.5) * r.size.x * 0.6 + sin((t + i) * TAU) * 2.0
		var y = c.y - p * r.size.y * 0.62
		var rad = 1.5 + fposmod(i * 0.61, 1.0) * 2.5
		ci.draw_arc(Vector2(x, y), rad, 0, TAU, 12, Color(col.lightened(0.4), 0.85 * (1.0 - p)), 1.2, true)

static func _shine(ci, r, col, t):
	var floor_r = r.grow_individual(-r.size.x * 0.08, -r.size.y * 0.10, -r.size.x * 0.08, -r.size.y * 0.04)
	if not _painted:
		ci.draw_rect(floor_r, Color(col.darkened(0.55), 0.55))
		for i in range(1, 4):   # polished floorboards
			var y = floor_r.position.y + floor_r.size.y * i / 4.0
			ci.draw_line(Vector2(floor_r.position.x, y), Vector2(floor_r.end.x, y), Color(col.darkened(0.7), 0.8), 1.0)
			var seam = floor_r.position.x + floor_r.size.x * fposmod(0.3 + i * 0.37, 1.0)
			ci.draw_line(Vector2(seam, y - floor_r.size.y / 4.0), Vector2(seam, y), Color(col.darkened(0.7), 0.8), 1.0)
		ci.draw_rect(floor_r, Color(col, 0.6), false, 1.0)
	# a gleam sweeping across: slanted strokes, brightest where the sweep stands
	var sweep = lerp(floor_r.position.x - floor_r.size.x * 0.2, floor_r.end.x + floor_r.size.x * 0.2, t)
	var n = 16
	for i in range(n):
		var x = floor_r.position.x + floor_r.size.x * (i + 0.5) / n
		var a = clamp(1.0 - abs(x - sweep) / (floor_r.size.x * 0.25), 0.0, 1.0)
		if a <= 0.02:
			continue
		var dx = floor_r.size.y * 0.35
		var top = Vector2(clamp(x + dx * 0.5, floor_r.position.x, floor_r.end.x), floor_r.position.y + 2)
		var bottom = Vector2(clamp(x - dx * 0.5, floor_r.position.x, floor_r.end.x), floor_r.end.y - 2)
		ci.draw_line(top, bottom, Color(1, 1, 0.9, 0.7 * a), 2.5, true)
	for i in range(4):
		var p = Vector2(floor_r.position.x + floor_r.size.x * (0.14 + 0.24 * i), floor_r.position.y + floor_r.size.y * (0.28 + 0.38 * (i % 2)))
		var s = (2.5 + 5.0 * max(0.0, sin((t * 2.0 + i * 0.29) * TAU))) * min(1.2, r.size.y / 60.0)
		_star(ci, p, s, Color(col.lightened(0.6), 1.0))

static func _star(ci, p, s, col):
	if s < 0.5:
		return
	var pts = PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.25, -s * 0.25), p + Vector2(s, 0), p + Vector2(s * 0.25, s * 0.25),
		p + Vector2(0, s), p + Vector2(-s * 0.25, s * 0.25), p + Vector2(-s, 0), p + Vector2(-s * 0.25, -s * 0.25)])
	ci.draw_colored_polygon(pts, col)

static func _sheet(ci, r, col, t):
	var top = r.position.y + r.size.y * 0.12
	var bottom = r.end.y - r.size.y * 0.04
	var left = r.position.x + r.size.x * 0.1
	var right = r.end.x - r.size.x * 0.1
	if not _painted:
		var pts = PackedVector2Array([Vector2(left + 6, top), Vector2(right - 6, top), Vector2(right, top + 8)])
		var hem = 7
		for i in range(hem + 1):   # a wavy hem along the bottom
			var x = lerp(right, left, i / float(hem))
			pts.append(Vector2(x, bottom - (4.0 if i % 2 == 0 else 0.0)))
		pts.append(Vector2(left, top + 8))
		ci.draw_colored_polygon(pts, Color(col.darkened(0.15), 0.8))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(col.lightened(0.2), 0.95), 1.5, true)
		for i in range(3):   # folds
			var x = lerp(left, right, 0.25 + 0.25 * i)
			ci.draw_line(Vector2(x + 3, top + 6), Vector2(x - 3, bottom - 5), Color(col.darkened(0.5), 0.6), 1.5, true)
	for i in range(9):   # dust drifting over it
		var p = fposmod(t + i * 0.111, 1.0)
		var x = left + fposmod(i * 0.43 + p * 0.3, 1.0) * (right - left)
		var y = top + (bottom - top) * (0.15 + 0.7 * fposmod(i * 0.29, 1.0)) - p * 10.0 + sin((p + i) * TAU) * 2.0
		ci.draw_circle(Vector2(x, y), 1.1, Color(1, 1, 1, 0.5 * sin(p * PI)))

static func _sweep(ci, r, col, t):
	var c = r.get_center() + Vector2(0, r.size.y * 0.05)
	var big = min(r.size.x * 0.42, r.size.y * 0.42)
	var spin = t * TAU
	for arm in range(2):   # a two-armed swirl turning
		var pts = PackedVector2Array()
		for i in range(24):
			var f = i / 23.0
			var a = spin + arm * PI + f * TAU * 0.9
			pts.append(c + Vector2(cos(a), sin(a) * 0.7) * big * (0.12 + 0.88 * f))
		ci.draw_polyline(pts, Color(col, 0.35 if _painted else 0.9), 1.5 if _painted else 2.5, true)
	for i in range(6):   # crumbs swept into the middle
		var p = fposmod(t * 1.5 + i / 6.0, 1.0)
		var a = spin * 1.3 + i * 1.05 + p * 2.5
		var rad = big * (1.0 - p)
		ci.draw_circle(c + Vector2(cos(a), sin(a) * 0.7) * rad, 2.2, Color(col.lightened(0.3), 0.95 * (1.0 - p * 0.6)))
	ci.draw_circle(c, 3.0, Color(col.lightened(0.5), 0.95))
	# a little broom sweeping at the swirl's edge
	var ang = -0.5 + 0.35 * sin(t * TAU)
	var foot = c + Vector2(big * 0.95, big * 0.25)
	var dir = Vector2(cos(ang - PI / 2), sin(ang - PI / 2))
	ci.draw_line(foot, foot + dir * big * 0.9, Color("#c9a26b"), 2.0, true)
	var side = dir.orthogonal() * big * 0.22
	ci.draw_colored_polygon(PackedVector2Array([foot + side * 0.5, foot - side * 0.5, foot - side - dir * big * 0.3, foot + side - dir * big * 0.3]), Color("#e8cf86"))

static func _rug_rect(r) -> Rect2:
	var rug = r.grow_individual(-r.size.x * 0.12, -r.size.y * 0.14, -r.size.x * 0.12, -r.size.y * 0.08)
	return rug

static func _quilt(ci, r, col, t):
	if _painted:
		return   # the painting is the whole look; the tile breathes
	var rug = _rug_rect(r)
	var box = StyleBoxFlat.new()
	box.bg_color = Color(col.darkened(0.45), 0.6)
	box.border_color = Color(col, 0.8)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	ci.draw_style_box(box, rug)
	var step = rug.size.y / 3.0
	var line = Color(col, 0.45 + 0.15 * sin(t * TAU))
	var x = rug.position.x - rug.size.y
	while x < rug.end.x:   # diamond stitching, kept inside the pad
		for dir in [1.0, -1.0]:
			var a = Vector2(x, rug.position.y if dir > 0 else rug.end.y)
			var b = a + Vector2(rug.size.y, rug.size.y * dir)
			var ca = _clip_x(a, b, rug.position.x, rug.end.x)
			if ca.size() == 2:
				ci.draw_dashed_line(ca[0], ca[1], line, 1.0, 3.0, true)
		x += step

static func _clip_x(a, b, lo, hi) -> Array:
	var d = b - a
	var t0 = 0.0
	var t1 = 1.0
	if abs(d.x) > 0.001:
		var u0 = (lo - a.x) / d.x
		var u1 = (hi - a.x) / d.x
		t0 = max(t0, min(u0, u1))
		t1 = min(t1, max(u0, u1))
	if t0 >= t1:
		return []
	return [a + d * t0, a + d * t1]

static func _shag(ci, r, col, t):
	var rug = _rug_rect(r)
	if _painted:
		rug = rug.grow(-4)
	else:
		var box = StyleBoxFlat.new()
		box.bg_color = Color(col.darkened(0.5), 0.65)
		box.set_corner_radius_all(9)
		ci.draw_style_box(box, rug)
	var cols = int(rug.size.x / 5.0)
	var rows = int(rug.size.y / 6.0)
	for j in range(rows):
		for i in range(cols):
			var x = rug.position.x + (i + 0.5 + (0.5 if j % 2 else 0.0)) * rug.size.x / (cols + 0.5)
			var y = rug.position.y + (j + 1) * rug.size.y / (rows + 0.5)
			var sway = sin((t + i * 0.08 + j * 0.13) * TAU) * 1.8
			if _painted and (i + j) % 3 != 0:
				continue   # over the painted pile only a few light tufts sway
			var shade = Color(col.lightened(0.15 * ((i + j) % 3) + (0.35 if _painted else 0.0)), 0.55 if _painted else 0.9)
			ci.draw_line(Vector2(x, y), Vector2(x + sway, y - 5.0), shade, 1.5, true)

static func _mat(ci, r, col, t, font):
	var rug = _rug_rect(r)
	var inner = rug.grow(-4)
	if not _painted:
		ci.draw_rect(rug, Color(col.darkened(0.35), 0.75))
		var i = 0
		var y = rug.position.y + 2
		while y < rug.end.y - 1:   # coir bristles
			var x = rug.position.x + 2 + (3 if i % 2 else 0)
			while x < rug.end.x - 2:
				ci.draw_line(Vector2(x, y), Vector2(x + 2, y + 2), Color(col.lightened(0.25), 0.55), 1.0)
				x += 6
			y += 4
			i += 1
		ci.draw_rect(inner, Color(col.darkened(0.6), 0.9), false, 2.0)
	if font != null and inner.size.x > 30:
		var fs = int(clamp(inner.size.y * 0.32, 7, 12))
		var word = "WELCOME"
		var w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var a = 0.75 + 0.2 * sin(t * TAU)
		var at = Vector2(inner.get_center().x - w / 2, inner.get_center().y + fs * 0.36)
		ci.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0.12, 0.07, 0.02, 0.8 * a))
		ci.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.lightened(0.45), a))

static func _hearth(ci, r, col, t):
	var rug = _rug_rect(r)
	var c = rug.get_center()
	var s = min(rug.size.x, rug.size.y) * 0.34
	if not _painted:
		ci.draw_rect(rug, Color(col.darkened(0.55), 0.8))
		ci.draw_rect(rug, Color(col.lightened(0.1), 0.9), false, 2.0)
		ci.draw_rect(rug.grow(-4), Color("#f2c46a"), false, 1.0)
		var diamond = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 1.4, 0), c + Vector2(0, s), c + Vector2(-s * 1.4, 0)])
		ci.draw_colored_polygon(diamond, Color(col, 0.55))
		diamond.append(diamond[0])
		ci.draw_polyline(diamond, Color("#f2c46a"), 1.0, true)
		for p in [rug.position, Vector2(rug.end.x, rug.position.y), Vector2(rug.position.x, rug.end.y), rug.end]:
			var q = p + (c - p).normalized() * 6.0
			ci.draw_circle(q, 2.0, Color("#f2c46a"))
	ci.draw_circle(c, s * 0.3, Color("#ffcf6b", (0.25 if _painted else 0.6) + 0.3 * sin(t * TAU)))
	for i in range(6):   # embers rising from the hearth
		var p = fposmod(t + i / 6.0, 1.0)
		var x = rug.position.x + rug.size.x * fposmod(0.15 + i * 0.29, 1.0) + sin((p * 2.0 + i) * TAU) * 2.5
		var y = rug.end.y - p * (rug.size.y + r.size.y * 0.12)
		ci.draw_circle(Vector2(x, y), 1.5 * (1.0 - p * 0.5), Color(1.0, 0.65 - 0.3 * p, 0.2, 0.9 * (1.0 - p)))
