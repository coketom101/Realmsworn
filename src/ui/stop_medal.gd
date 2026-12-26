extends RefCounted
# The look of a stop on the map and of a star in a constellation (design overhaul part 5, 2026-12-26): a cast medal, a
# metal band lit from above round a sunk face, and a solid sign on it. NodeButton draws them; what a stop's colours mean
# (its kind, open, done, where you stand) stays there.
# Everything here is a small mesh, built once for its size and colours and drawn with one call: a map of thirty stops
# builds a handful and stays as cheap as plain circles were (the first version drew each edge and line by itself: 300
# more draw calls on the map).

const SIDES = 48
const KEEP_MOST = 160
static var _kept = {}     # what was asked for (sizes, colours) -> its mesh

# The band is `band` wide and stays inside `r`. `ringed`: a boss's second ring, a thin one outside with four studs on it.
static func draw(on: CanvasItem, c: Vector2, r: float, band: float, rim: Color, face: Color, ringed = false):
	var at = [snappedf(r, 0.25), snappedf(band, 0.25), rim.to_rgba32(), face.to_rgba32(), ringed]
	_put(on, c, at, func(pen):
		pen.disc(Vector2(0, r * 0.10), r * 1.07, Color(0, 0, 0, 0.42))
		_build(pen, at[0], at[1], rim, face)
		if ringed:
			pen.ring(Vector2.ZERO, r + 4.5, 3.5, Color(0, 0, 0, 0.5))
			pen.ring(Vector2.ZERO, r + 4.5, 1.4, Color(rim, 0.75))
			for k in range(4):
				pen.solid(Vector2.from_angle(PI / 4.0 + PI / 2.0 * k) * (r + 4.5), 4.6, [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)], rim))

# Draws the sign of `kind`, `s` = half its size. False for a kind it does not know.
static func sign(on: CanvasItem, kind: String, c: Vector2, s: float, ink: Color) -> bool:
	if not SIGNS.has(kind):
		return false
	var size = snappedf(s, 0.25)
	_put(on, c, [kind, size, ink.to_rgba32()], func(pen): _sign(pen, kind, Vector2.ZERO, size, ink))
	return true

static func _put(on: CanvasItem, c: Vector2, key: Array, build: Callable):
	if not _kept.has(key):
		if _kept.size() >= KEEP_MOST:
			_kept.clear()
		var pen = Pen.new()
		build.call(pen)
		_kept[key] = pen.mesh()
	var mesh = _kept[key]
	# the one who draws it keeps it: a mesh dropped from `_kept` must not vanish from the screen
	var held = on.get_meta("medal_meshes", [])
	held.erase(mesh)
	held.append(mesh)
	if held.size() > 12:
		held.pop_front()
	on.set_meta("medal_meshes", held)
	on.draw_mesh(mesh, null, Transform2D(0.0, c))

# How bright the metal is where its edge points to `d`: full on the upper left, dark at the foot.
static func _light(d: Vector2) -> float:
	return 0.5 + 0.5 * d.dot(Vector2(-0.42, -0.907))

static func _metal(rim: Color, lit: float) -> Color:
	var col = rim.darkened(0.62).lerp(rim, clampf(lit * 1.6, 0.0, 1.0)).lerp(rim.lightened(0.55), clampf(lit * 2.2 - 1.2, 0.0, 1.0))
	col.a = rim.a
	return col

static func _build(pen, r: float, band: float, rim: Color, face: Color):
	var pts = pen.pts
	var cols = pen.cols
	var tris = pen.tris
	# rings from the outside in: soft edge, bright bevel, body, inner bevel (lit the other way round: it is sunk), a dark
	# groove, then the face, lighter towards its top
	var dark = Color(0.02, 0.025, 0.06, 1.0)
	var rings = [[r + 0.8, 0], [r, 1], [r - band * 0.35, 2], [r - band * 0.8, 3], [r - band, 4], [r - band - 1.6, 5], [r - band - 1.6, 6]]
	var from = pts.size()
	for ring in rings:
		for i in range(SIDES):
			var d = Vector2.from_angle(TAU * i / SIDES)
			var lit = _light(d)
			pts.append(d * ring[0])
			match ring[1]:
				0: cols.append(Color(_metal(rim, lit), 0.0))
				1: cols.append(_metal(rim, lit * 0.85))
				2: cols.append(_metal(rim, 0.25 + lit * 0.75))
				3: cols.append(_metal(rim, 0.55 - lit * 0.45))
				4: cols.append(Color(dark, face.a))
				5: cols.append(Color(face.darkened(0.55), face.a))
				6: cols.append(_face(face, d.y))
	for k in range(rings.size() - 1):
		for i in range(SIDES):
			var a = from + k * SIDES + i
			var b = from + k * SIDES + (i + 1) % SIDES
			tris.append_array([a, b, b + SIDES, a, b + SIDES, a + SIDES])
	var last = from + (rings.size() - 1) * SIDES
	pts.append(Vector2(0, -r * 0.25))
	cols.append(Color(face.lightened(0.16), face.a))
	for i in range(SIDES):
		tris.append_array([last + i, last + (i + 1) % SIDES, pts.size() - 1])
	pen.pts = pts
	pen.cols = cols
	pen.tris = tris

static func _face(face: Color, down: float) -> Color:
	return Color(face.lightened(0.05).lerp(face.darkened(0.45), 0.5 + down * 0.5), face.a)

# ---------- the signs ----------
static func _box(a: float, b: float, w: float, h: float) -> Array:
	return [Vector2(a, b), Vector2(a + w, b), Vector2(a + w, b + h), Vector2(a, b + h)]

static func round_pts(at: Vector2, r: float, n = 20, from = 0.0, sweep = TAU) -> Array:
	var out = []
	for i in range(n if sweep >= TAU else n + 1):
		out.append(at + Vector2.from_angle(from + sweep * i / n) * r)
	return out

static func star_pts(points: int, inner: float) -> Array:
	var out = []
	for i in range(points * 2):
		out.append(Vector2.from_angle(-PI / 2.0 + PI * i / points) * (1.0 if i % 2 == 0 else inner))
	return out

const CROWN = [Vector2(-1, 0.6), Vector2(-1, -0.5), Vector2(-0.5, 0.0), Vector2(0, -0.85), Vector2(0.5, 0.0), Vector2(1, -0.5), Vector2(1, 0.6)]
const SIGNS = ["battle", "elite", "boss", "crown", "shop", "healer", "card", "power", "bonus", "relic", "item", "champion", "upgrade", "removal", "treasure", "gold", "star", "leave"]

static func _sign(pen, kind: String, c: Vector2, s: float, ink: Color):
	match kind:
		"battle", "elite":
			for turn in [PI / 4.0, -PI / 4.0]:
				pen.solid(c, s, [Vector2(-0.07, 0.6), Vector2(0.07, 0.6), Vector2(0.10, 1.12), Vector2(-0.10, 1.12)], ink.darkened(0.25), turn)
				pen.solid(c, s, [Vector2(-0.14, 0.5), Vector2(-0.14, -0.98), Vector2(0, -1.28), Vector2(0.14, -0.98), Vector2(0.14, 0.5)], ink, turn)
				pen.solid(c, s, [Vector2(-0.44, 0.44), Vector2(0.44, 0.44), Vector2(0.38, 0.64), Vector2(-0.38, 0.64)], ink, turn)
		"boss":
			pen.solid(c + Vector2(0, s * 0.1), s * 1.1, CROWN, ink)
		"crown":
			pen.solid(c, s, CROWN, ink)
		"shop":   # a purse, tied at the neck
			var sack = [Vector2(-0.24, -0.42), Vector2(0.24, -0.42)]
			sack.append_array(round_pts(Vector2(0, 0.28), 0.82, 16, -PI * 0.30, PI * 1.60))
			pen.solid(c, s, sack, ink)
			pen.solid(c, s, [Vector2(-0.52, -1.05), Vector2(-0.16, -0.82), Vector2(0, -1.08), Vector2(0.16, -0.82), Vector2(0.52, -1.05), Vector2(0.26, -0.55), Vector2(-0.26, -0.55)], ink)
			pen.line(c + Vector2(-0.34, -0.48) * s, c + Vector2(0.34, -0.48) * s, Color(0, 0, 0, 0.6), maxf(1.5, s * 0.16))
			pen.ring(c + Vector2(0, 0.32) * s, s * 0.34, maxf(1.2, s * 0.12), Color(0, 0, 0, 0.45))
		"healer":
			pen.solid(c, s, [Vector2(-0.3, -0.95), Vector2(0.3, -0.95), Vector2(0.3, -0.3), Vector2(0.95, -0.3), Vector2(0.95, 0.3), Vector2(0.3, 0.3),
				Vector2(0.3, 0.95), Vector2(-0.3, 0.95), Vector2(-0.3, 0.3), Vector2(-0.95, 0.3), Vector2(-0.95, -0.3), Vector2(-0.3, -0.3)], ink)
		"card":
			pen.solid(c + Vector2(0.18, 0) * s, s, _box(-0.55, -0.8, 1.1, 1.6), ink.darkened(0.4), 0.22)
			pen.solid(c + Vector2(-0.12, 0) * s, s, _box(-0.58, -0.85, 1.16, 1.7), ink, -0.08)
			pen.solid(c + Vector2(-0.12, -0.05) * s, s * 0.34, star_pts(4, 0.35), Color(0.05, 0.06, 0.14, 0.85))
		"power", "bonus":
			var k = 1.12 if kind == "power" else 0.85
			pen.solid(c, s * k, star_pts(4, 0.30), ink)
			pen.solid(c, s * k * 0.52, star_pts(4, 0.5), ink.lightened(0.35), PI / 4.0)
		"relic":
			pen.solid(c, s, [Vector2(0, -1.05), Vector2(0.8, -0.2), Vector2(0, 1.05), Vector2(-0.8, -0.2)], ink)
			_facets(pen, c, s, [[Vector2(-0.8, -0.2), Vector2(0.8, -0.2)], [Vector2(0, -1.05), Vector2(-0.28, -0.2)], [Vector2(0, -1.05), Vector2(0.28, -0.2)],
				[Vector2(-0.28, -0.2), Vector2(0, 1.05)], [Vector2(0.28, -0.2), Vector2(0, 1.05)]])
		"item":   # a cut gem
			pen.solid(c, s, [Vector2(-0.55, -0.65), Vector2(0.55, -0.65), Vector2(1.0, -0.12), Vector2(0, 0.95), Vector2(-1.0, -0.12)], ink)
			_facets(pen, c, s, [[Vector2(-1.0, -0.12), Vector2(1.0, -0.12)], [Vector2(-0.55, -0.65), Vector2(-0.3, -0.12)], [Vector2(0, -0.65), Vector2(-0.3, -0.12)],
				[Vector2(0, -0.65), Vector2(0.3, -0.12)], [Vector2(0.55, -0.65), Vector2(0.3, -0.12)], [Vector2(-0.3, -0.12), Vector2(0, 0.95)], [Vector2(0.3, -0.12), Vector2(0, 0.95)]])
		"champion":   # two allies, one behind the other
			pen.solid(c, s, round_pts(Vector2(0.42, -0.42), 0.27, 16), ink.darkened(0.4))
			pen.solid(c, s, round_pts(Vector2(0.45, 0.72), 0.55, 12, PI, PI), ink.darkened(0.4))
			pen.solid(c, s, round_pts(Vector2(-0.18, -0.42), 0.38, 18), ink)
			pen.solid(c, s, round_pts(Vector2(-0.18, 0.85), 0.78, 16, PI, PI), ink)
		"upgrade":   # an arrow rising from an anvil
			pen.solid(c, s, [Vector2(-0.95, 0.35), Vector2(0.95, 0.35), Vector2(0.5, 0.65), Vector2(0.4, 0.95), Vector2(-0.4, 0.95), Vector2(-0.5, 0.65)], ink.darkened(0.25))
			pen.solid(c, s, [Vector2(0, -1.05), Vector2(0.6, -0.4), Vector2(0.22, -0.4), Vector2(0.22, 0.2), Vector2(-0.22, 0.2), Vector2(-0.22, -0.4), Vector2(-0.6, -0.4)], ink)
		"removal":   # a card struck through
			pen.solid(c, s, _box(-0.58, -0.85, 1.16, 1.7), ink.darkened(0.15))
			pen.solid(c, s, _box(-1.2, -0.13, 2.4, 0.26), Color("#ff8a78"), -PI / 4.0)
		"treasure":   # a chest
			var lid = [Vector2(0.92, -0.12), Vector2(-0.92, -0.12)]
			lid.append_array(round_pts(Vector2(0, -0.12), 0.92, 14, PI, PI).map(func(p): return Vector2(p.x, -0.12 + (p.y + 0.12) * 0.72)).slice(1, -1))
			pen.solid(c, s, lid, ink)
			pen.solid(c, s, _box(-0.92, -0.05, 1.84, 0.85), ink.darkened(0.2))
			pen.solid(c, s, _box(-0.18, -0.25, 0.36, 0.5), ink.lightened(0.4))
		"gold":
			pen.solid(c, s, round_pts(Vector2.ZERO, 0.95, 28), ink)
			pen.ring(c, s * 0.68, maxf(1.0, s * 0.1), Color(0, 0, 0, 0.45))
			pen.solid(c, s * 0.42, star_pts(4, 0.4), ink.lightened(0.35))
		"star":
			pen.solid(c, s * 1.05, star_pts(5, 0.45), ink)
		"leave":   # an arrow onwards
			pen.solid(c, s, [Vector2(-0.9, -0.24), Vector2(0.1, -0.24), Vector2(0.1, -0.75), Vector2(0.95, 0), Vector2(0.1, 0.75), Vector2(0.1, 0.24), Vector2(-0.9, 0.24)], ink)

static func _facets(pen, c: Vector2, s: float, lines: Array):
	for l in lines:
		pen.line(c + l[0] * s, c + l[1] * s, Color(0.03, 0.04, 0.10, 0.55), maxf(1.0, s * 0.09))

# Collects shapes with soft edges into one mesh.
class Pen:
	var pts = PackedVector2Array()
	var cols = PackedColorArray()
	var tris = PackedInt32Array()

	func mesh() -> ArrayMesh:
		var a = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pts
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_INDEX] = tris
		var m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	# Closed bands between loops of as many points each: loops = [[points, colour or colours], ...].
	func bands(loops: Array):
		var n = loops[0][0].size()
		var from = pts.size()
		for l in loops:
			pts.append_array(l[0])
			for i in range(n):
				cols.append(l[1])
		for k in range(loops.size() - 1):
			for i in range(n):
				var a = from + k * n + i
				var b = from + k * n + (i + 1) % n
				tris.append_array([a, b, b + n, a, b + n, a + n])

	func _loop(c: Vector2, r: float) -> PackedVector2Array:
		var out = PackedVector2Array()
		for i in range(SIDES):
			out.append(c + Vector2.from_angle(TAU * i / SIDES) * r)
		return out

	func ring(c: Vector2, r: float, w: float, col: Color):
		var h = maxf(0.0, w / 2.0 - 0.4)
		bands([[_loop(c, r + h + 0.8), Color(col, 0.0)], [_loop(c, r + h), col], [_loop(c, r - h), col], [_loop(c, r - h - 0.8), Color(col, 0.0)]])

	func disc(c: Vector2, r: float, col: Color):
		bands([[_loop(c, r + 0.6), Color(col, 0.0)], [_loop(c, r - 0.6), col], [_loop(c, 0.0), col]])

	func line(a: Vector2, b: Vector2, col: Color, w: float):
		var side = (b - a).orthogonal().normalized()
		var h = maxf(0.0, w / 2.0 - 0.4)
		var from = pts.size()
		for d in [-h - 0.8, -h, h, h + 0.8]:
			for p in [a, b]:
				pts.append(p + side * d)
				cols.append(col if absf(d) <= h else Color(col, 0.0))
		for k in range(3):
			var i = from + k * 2
			tris.append_array([i, i + 1, i + 3, i, i + 3, i + 2])

	# One solid shape: `shape` in units of the sign's size, light above and darker at the foot, over a soft dark edge.
	func solid(c: Vector2, s: float, shape: Array, ink: Color, turn = 0.0):
		var p = PackedVector2Array()
		var from = pts.size()
		for q in shape:
			var t = q.rotated(turn)
			p.append(c + t * s)
			cols.append(Color(ink.lightened(0.28).lerp(ink.darkened(0.30), clampf(0.5 + t.y * 0.5, 0.0, 1.0)), ink.a))
		pts.append_array(p)
		for i in Geometry2D.triangulate_polygon(p):
			tris.append(from + i)
		# where each corner goes when the outline grows by one
		var out = PackedVector2Array()
		var way = -1.0 if Geometry2D.is_polygon_clockwise(p) else 1.0
		for i in range(p.size()):
			var n1 = (p[i] - p[i - 1]).orthogonal().normalized() * way
			var n2 = (p[(i + 1) % p.size()] - p[i]).orthogonal().normalized() * way
			var m = (n1 + n2).normalized()
			out.append(m / maxf(0.45, m.dot(n1)))
		var grown = func(d):
			var g = PackedVector2Array()
			for i in range(p.size()):
				g.append(p[i] + out[i] * d)
			return g
		var edge = Color(0, 0, 0, 0.55 * ink.a)
		var w = maxf(1.0, s * 0.14)
		bands([[grown.call(w + 0.8), Color(edge, 0.0)], [grown.call(w), edge], [grown.call(0.35), edge],
			[grown.call(-0.35), Color(ink.lightened(0.15), ink.a * 0.8)], [grown.call(-1.0), Color(ink.lightened(0.15), 0.0)]])

# A picture set in a medal, as a control: the star a panel tells about looks as it does on the chart.
class Face extends Control:
	const Medal = preload("res://src/ui/stop_medal.gd")
	var texture = null
	var rim = Color("#e2b85a")
	func setup(tex, px: float, rim_colour: Color):
		texture = tex
		rim = rim_colour
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var r = minf(size.x, size.y) / 2.0 - 3.0
		var c = size / 2.0
		for i in range(5):
			draw_circle(c, r * (1.16 - i * 0.03), Color(rim, 0.035), true, -1.0, true)
		var band = clampf(r * 0.09, 3.0, 8.0)
		Medal.draw(self, c, r, band, rim, Color("#0d1538"))
		if texture == null:
			return
		var pts = PackedVector2Array(Medal.round_pts(c, r - band - 0.5, 56))
		var uvs = PackedVector2Array()
		for p in pts:
			uvs.append(Vector2(0.5, 0.5) + (p - c) / (r - band - 0.5) * 0.5)
		draw_colored_polygon(pts, Color.WHITE, uvs, texture)

# A sign on a big medal, for a page that has nothing to show yet.
class Sign extends Control:
	const Medal = preload("res://src/ui/stop_medal.gd")
	var kind = "star"
	var rim = Color("#e2b85a")
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var r = minf(size.x, size.y) / 2.0 - 4.0
		var c = size / 2.0
		Medal.draw(self, c, r, r * 0.12, rim, Color("#18235c"))
		Medal.sign(self, kind, c, r * 0.44, Color("#f3d48a"))
