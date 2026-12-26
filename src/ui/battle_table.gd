extends Control
# The battle table (2026-12-22, UI overhaul part 4; the framed table of 2026-12-08 before it): one open pane of dark
# glass over the region's painting, with no frames or shelves in it. The two halves lift towards the middle in their
# side's colour (the enemy's ember above, your blue below), a line of light parts them, and your half glows while it
# is your move. Everything is drawn here in code, under the battle's own controls; it never takes input and never
# moves anything (the rows, lanes and cards keep their places). One mesh: no texture, no shader.
# Since the better version of the design (2026-12-25) it is an arena, not a bare pane: cut corners in a metal rim with
# a bracket at each, a great ring let into the floor round the crest of the land you fight in, and carved places in an
# empty back row. All of that is thin lines in one more mesh, kept between redraws, so it costs next to no fill.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Plate = preload("res://src/ui/plate.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")

var parts = {}      # "foe_back", "foe_lane", "my_lane", "my_back", "line": the table's controls (main._build_table)
var phone = false
var clear = false     # a giant boss stands behind the enemy's half (src/ui/giant_ui.gd): the glass there lets it show
var mood = 0.0        # -1 losing .. 1 winning: how the fight lights the glass (drama/mood_light.gd)
var turn_glow = 0.0   # 0..1: your back row glows while it is your move
var land = ""         # the region whose crest lies in the middle of the floor ("" none)
var slot = Vector2.ZERO   # a back-row tile's size (main.BOARD_CARD), for the empty rows' card places

const LIGHT = Color("#ffe3a6")
const EMBER = Color("#c8402e")
const BLUE = Color("#2f6fe0")

func setup(table_parts: Dictionary, is_phone: bool, my_turn: bool):
	parts = table_parts
	phone = is_phone
	turn_glow = 1.0 if my_turn else 0.0
	name = "BattleTable"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in parts:
		var c = parts[k]
		if is_instance_valid(c):
			c.item_rect_changed.connect(queue_redraw)
	return self

# A part's rectangle in this control's own coordinates (Rect2() while it is missing or not laid out).
func rect_of(key) -> Rect2:
	var c = parts.get(key)
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or c.size.x <= 0:
		return Rect2()
	var inv = get_global_transform().affine_inverse()
	var r = c.get_global_rect()
	return Rect2(inv * r.position, r.size)

# The framed field: from the top of the enemy lane to the bottom of yours, across the table's width.
func field_rect() -> Rect2:
	var a = rect_of("foe_lane")
	var b = rect_of("my_lane")
	if a.size.x <= 0 or b.size.x <= 0:
		return Rect2()
	return Rect2(a.position, Vector2(a.size.x, b.end.y - a.position.y))

# The whole table: both back rows and the lanes between them.
func table_rect() -> Rect2:
	var a = rect_of("foe_back")
	var b = rect_of("my_back")
	if a.size.x <= 0 or b.size.x <= 0:
		return field_rect()
	return Rect2(a.position, Vector2(a.size.x, b.end.y - a.position.y))

func _draw():
	if size.x <= 0:
		return
	var r = table_rect()
	if r.size.x <= 0:
		return
	var line = rect_of("line")
	var cy = line.get_center().y if line.size.x > 0 else r.get_center().y
	# each half lifts towards the middle in its side's colour (the board look you wear tints them), a light parts the
	# two sides, and on your move light rises from your edge
	var foe = EMBER.lerp(_tint_of("foe_back", EMBER), 0.35)
	var mine = BLUE.lerp(_tint_of("my_back", BLUE), 0.8 if UITheme.sweetheart else 0.35)
	if mood > 0.0:     # you have the upper hand: your half turns to gold, theirs dims
		mine = mine.lerp(Color("#ff9d1c"), 0.85 * mood)
		foe = foe.lerp(Color("#2a1512"), 0.5 * mood)
	elif mood < 0.0:   # it slips away: the enemy's red comes over the line
		mine = mine.lerp(Color("#8c1420"), -0.8 * mood)
		foe = foe.lerp(Color("#ff2a14"), -0.6 * mood)
	_pane(r, cy, foe, mine)
	if not clear:
		_floor(r, cy)
	# where the lanes begin: a hairline that fades out at both ends
	for key in ["foe_lane", "my_lane"]:
		var l = rect_of(key)
		if l.size.x > 0:
			_hair(l.position.x, l.end.x, l.position.y - 2.0 if key == "foe_lane" else l.end.y + 2.0, Color(1, 1, 1, 0.13))
	for key in ["foe_back", "my_back"]:
		if rect_of(key).size.x > 0 and _row_empty(parts.get(key)):
			_ghost_slots(rect_of(key))
	if turn_glow > 0.0:
		_hair(r.position.x, r.end.x, r.end.y - 1.5, Color(0.55, 0.8, 1.0, 0.95 * turn_glow), 3.0)

const CORNER = 20.0   # how much of each corner is cut away
const SEAM = 22.0   # how far the middle light reaches

# The whole pane in one layer: every light on it is mixed into the glass's own colour at each height, so a frame pays
# for each pixel of the table once (five see-through layers over each other cost 3 ms a frame on a software renderer).
func _pane(r: Rect2, cy: float, foe: Color, mine: Color):
	var glass = Color(0.014, 0.02, 0.05, 0.66)
	var reach = min(cy - r.position.y, r.end.y - cy) * 0.82
	var rise = min(120.0, (r.end.y - cy) * 0.45) if turn_glow > 0.0 else 0.0
	var edge = r.end.y - CORNER
	var ys = [r.position.y, r.end.y, cy - reach, cy - SEAM, cy, cy + SEAM, cy + reach, edge - rise, edge]
	ys.append(r.position.y + CORNER)   # (the lower corners start at `edge`)
	ys.sort()
	var pts = PackedVector2Array()
	var cols = PackedColorArray()
	var idx = PackedInt32Array()
	for y in ys:
		if y < r.position.y or y > r.end.y:
			continue
		for low in ([false, true] if is_equal_approx(y, cy) else [y > cy]):   # the colours change over at the line
			var c = Color(glass, 0.2) if clear and not low else glass
			var near = clampf(1.0 - absf(y - cy) / max(1.0, reach), 0.0, 1.0)
			c = c.blend(Color(mine, (0.26 + 0.14 * absf(mood)) * near) if low else Color(foe, (0.24 + 0.14 * maxf(0.0, -mood)) * near))
			c = c.blend(Color(LIGHT, 0.13 * clampf(1.0 - absf(y - cy) / SEAM, 0.0, 1.0)))
			if rise > 0.0:
				c = c.blend(Color(0.35, 0.62, 1.0, 0.22 * turn_glow * clampf((y - edge + rise) / rise, 0.0, 1.0)))
			var inset = max(0.0, CORNER - min(y - r.position.y, r.end.y - y))
			var n = pts.size()
			pts.append(Vector2(r.position.x + inset, y))
			pts.append(Vector2(r.end.x - inset, y))
			cols.append(c)
			cols.append(c)
			if n >= 2:
				idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	_send(_kept("rim %s" % r, _build_rim.bind(r)))

# ---------- the metal and the carving ----------
# Thin lines as soft strips of one mesh (clear, full, clear across their width, in place of anti-aliasing). A battle
# redraws its page after every move, so what was built is kept by what it was built for.
static var _meshes = {}
func _kept(key: String, build: Callable) -> Array:
	if not _meshes.has(key):
		if _meshes.size() > 24:   # (windows being resized)
			_meshes.clear()
		var m = [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		build.call(m)
		_meshes[key] = m
	return _meshes[key]

func _send(m: Array):
	if not m[2].is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), m[2], m[0], m[1])

# A line through `pts`, `w` wide, each point in its own colour; `closed` joins the last to the first.
static func _strip(m: Array, pts: PackedVector2Array, cols: Array, w: float, closed = false):
	var n = pts.size()
	var at = m[0].size()
	for i in range(n):
		var a = pts[(i - 1 + n) % n] if closed or i > 0 else pts[i]
		var b = pts[(i + 1) % n] if closed or i < n - 1 else pts[i]
		var d1 = (pts[i] - a).normalized()
		var d2 = (b - pts[i]).normalized()
		var side = (d1 + d2).normalized().orthogonal() if d1 + d2 != Vector2.ZERO else Vector2.UP
		var reach = (w * 0.5 + 0.7) / max(0.5, absf(side.dot((d1 if d1 != Vector2.ZERO else d2).orthogonal())))
		m[0].append_array([pts[i] - side * reach, pts[i], pts[i] + side * reach])
		m[1].append_array([Color(cols[i], 0.0), cols[i], Color(cols[i], 0.0)])
	for i in range(n if closed else n - 1):
		var p = at + i * 3
		var q = at + ((i + 1) % n) * 3
		m[2].append_array([p, p + 1, q + 1, p, q + 1, q, p + 1, p + 2, q + 2, p + 1, q + 2, q + 1])

static func _diamond(m: Array, c: Vector2, rx: float, ry: float, col: Color):
	var at = m[0].size()
	m[0].append_array([c + Vector2(-rx, 0), c + Vector2(0, -ry), c + Vector2(rx, 0), c + Vector2(0, ry)])
	m[1].append_array([col, col.lightened(0.35), col, col.darkened(0.25)])
	m[2].append_array([at, at + 1, at + 2, at, at + 2, at + 3])

const METAL = Color("#c9a566")
# The rim: metal that is brightest at the cut corners, a hairline inside it and a bracket in each corner.
func _build_rim(m: Array, r: Rect2):
	for step in [[0.5, 0.16, 0.62, 1.6], [6.0, 0.05, 0.20, 1.0]]:
		var ring = Plate.ring(r.size, CORNER, step[0])
		var cols = range(Plate.N).map(func(i): return Color(METAL, step[1] if i in Plate.MIDS else step[2]))
		for i in range(ring.size()):
			ring[i] += r.position
		_strip(m, ring, cols, step[3], true)
	var arm = 46.0 if not phone else 34.0
	for x in [0, 1]:
		for y in [0, 1]:
			var c = r.position + Vector2(r.size.x * x, r.size.y * y)
			var to = Vector2(1 - 2 * x, 1 - 2 * y)
			var pts = PackedVector2Array([Vector2(3, CORNER + arm), Vector2(3, CORNER + 1), Vector2(CORNER + 1, 3), Vector2(CORNER + arm, 3)])
			for i in range(4):
				pts[i] = c + pts[i] * to
			_strip(m, pts, [Color(METAL, 0.0), Color(METAL, 0.85), Color(METAL, 0.85), Color(METAL, 0.0)], 3.0)
			_diamond(m, c + Vector2(CORNER * 0.5 + 4.5, CORNER * 0.5 + 4.5) * to, 3.5, 3.5, Color(METAL, 0.9))

const RING = 0.40        # the floor's ring: its radius in table heights...
const RING_WIDE = 0.34   # ...and no more than this of its width
# The ring in the floor, centred on the line between the sides: the enemy's half in embers, yours in blue, with the
# crest of the land in its middle.
func _floor(r: Rect2, cy: float):
	var radius = min(r.size.y * RING, r.size.x * RING_WIDE)
	var c = Vector2(r.get_center().x, cy)
	_send(_kept("floor %s %s" % [c, radius], _build_floor.bind(c, radius)))
	var crest = RegionIcon.texture(land) if land != "" else null
	if crest != null:
		var s = Vector2.ONE * radius * 0.62
		draw_texture_rect(crest, Rect2(c - s / 2.0, s), false, Color(1, 1, 1, 0.13))

func _build_floor(m: Array, c: Vector2, radius: float):
	var up = Color("#ff9a78")
	var down = Color("#8fb6ff")
	var tone = func(d: Vector2, a: float): return Color(up.lerp(down, clampf(d.y * 3.0 + 0.5, 0.0, 1.0)), a * (0.45 + 0.55 * absf(d.y)))
	for ring in [[1.0, 0.24, 1.6], [0.955, 0.10, 1.0], [0.52, 0.17, 1.2]]:
		var pts = PackedVector2Array()
		var cols = []
		for i in range(72):
			var d = Vector2.from_angle(TAU * i / 72.0)
			pts.append(c + d * radius * ring[0])
			cols.append(tone.call(d, ring[1]))
		_strip(m, pts, cols, ring[2], true)
	for i in range(24):   # the marks round the edge, a longer one at every quarter's third
		var d = Vector2.from_angle(TAU * (i + 0.5) / 24.0)
		_strip(m, PackedVector2Array([c + d * radius * 0.90, c + d * radius * 0.94]), [tone.call(d, 0.2), tone.call(d, 0.2)], 1.4)
	for k in range(8):   # a star of eight points between the two rings
		var d = Vector2.from_angle(TAU * k / 8.0)
		var long = 0.88 if k % 2 == 0 else 0.74
		var side = d.orthogonal() * radius * (0.045 if k % 2 == 0 else 0.03)
		var foot = c + d * radius * 0.56
		var tip = c + d * radius * long
		_strip(m, PackedVector2Array([foot, foot.lerp(tip, 0.28) + side, tip, foot.lerp(tip, 0.28) - side]), [0, 1, 2, 3].map(func(_i): return tone.call(d, 0.22)), 1.2, true)

func _tint_of(key, other: Color) -> Color:
	var own = parts.get(key)
	return own.tint if own != null and is_instance_valid(own) and "tint" in own else other

# A level line that is brightest in the middle and gone at both ends.
func _hair(x0: float, x1: float, y: float, col: Color, w := 1.5):
	var mid = (x0 + x1) / 2.0
	var none = Color(col, 0.0)
	draw_polyline_colors(PackedVector2Array([Vector2(x0, y), Vector2(mid, y), Vector2(x1, y)]), PackedColorArray([none, col, none]), w)

# True when a back row shows no card at all (its units' row inside the band is empty).
func _row_empty(band) -> bool:
	if band == null or not is_instance_valid(band):
		return false
	for c in band.get_children():
		if c is BoxContainer:
			return c.get_child_count() == 0
	return false

# UI pass 22: an empty back row showed as a bare dark pane (a third of the upright table at the start of a battle).
# It now shows faint card places where units will stand, a row of outlines as wide as the board's tiles,
# so the empty table reads as a board waiting for units.
const GHOST_TILE = 165.0 / 121.0   # a back-row tile's width over its height (main.BOARD_CARD)
func _ghost_slots(r: Rect2):
	if r.size.y < 60.0:   # a phone's folded back row: everyone is in the fight
		return
	var h = min(floor(r.size.y * 0.74), slot.y) if slot.y > 0 else floor(r.size.y * 0.74)
	var w = floor(h * (slot.x / slot.y if slot.y > 0 else GHOST_TILE))
	var gap = 10.0
	var n = clampi(int(floor((r.size.x - 24.0 + gap) / (w + gap))), 1, 6)
	if n < 3:   # a narrow row (upright) shows three smaller places, as the row shrinks its tiles for three units
		n = 3
		var k = ((r.size.x - 24.0 - 2.0 * gap) / 3.0) / w
		w = floor(w * k)
		h = floor(h * k)
	var x0 = r.position.x + (r.size.x - (n * w + (n - 1) * gap)) / 2.0
	var y0 = r.position.y + (r.size.y - h) / 2.0
	_send(_kept("places %s %d %s" % [Vector2(x0, y0), n, Vector2(w, h)], _build_places.bind(n, Rect2(x0, y0, w, h), w + gap)))

# Carved places: a cut-corner outline, brighter at its corners, with a small diamond in the middle (outlines only: a
# filled place costs fill on a phone's GPU for little look).
func _build_places(m: Array, n: int, first: Rect2, step: float):
	for i in range(n):
		var at = first.position + Vector2(i * step, 0)
		var ring = Plate.ring(first.size, 10.0, 0.5)
		for k in range(ring.size()):
			ring[k] += at
		_strip(m, ring, range(Plate.N).map(func(k): return Color(1, 1, 1, 0.05 if k in Plate.MIDS else 0.24)), 1.2, true)
		_diamond(m, at + first.size / 2.0, 5.0, 7.0, Color(1, 1, 1, 0.10))
