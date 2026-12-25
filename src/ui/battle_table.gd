extends Control
# The battle table (2026-12-22, UI overhaul part 4; the framed table of 2026-12-08 before it): one open pane of dark
# glass over the region's painting, with no frames or shelves in it. The two halves lift towards the middle in their
# side's colour (the enemy's ember above, your blue below), a line of light parts them, and your half glows while it
# is your move. Everything is drawn here in code, under the battle's own controls; it never takes input and never
# moves anything (the rows, lanes and cards keep their places). One mesh: no texture, no shader.
const UITheme = preload("res://src/ui/ui_theme.gd")

var parts = {}      # "foe_back", "foe_lane", "my_lane", "my_back", "line": the table's controls (main._build_table)
var phone = false
var clear = false     # a giant boss stands behind the enemy's half (src/ui/giant_ui.gd): the glass there lets it show
var mood = 0.0        # -1 losing .. 1 winning: how the fight lights the glass (drama/mood_light.gd)
var turn_glow = 0.0   # 0..1: your back row glows while it is your move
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

const CORNER = 18.0
const SEAM = 22.0   # how far the middle light reaches

# The whole pane in one layer: every light on it is mixed into the glass's own colour at each height, so a frame pays
# for each pixel of the table once (five see-through layers over each other cost 3 ms a frame on a software renderer).
func _pane(r: Rect2, cy: float, foe: Color, mine: Color):
	var glass = Color(0.014, 0.02, 0.05, 0.66)
	var reach = min(cy - r.position.y, r.end.y - cy) * 0.82
	var rise = min(120.0, (r.end.y - cy) * 0.45) if turn_glow > 0.0 else 0.0
	var edge = r.end.y - CORNER
	var ys = [r.position.y, r.end.y, cy - reach, cy - SEAM, cy, cy + SEAM, cy + reach, edge - rise, edge]
	for i in range(5):   # the rounded corners
		var dy = CORNER * (1.0 - cos(i * PI / 8.0))
		ys.append(r.position.y + dy)
		ys.append(r.end.y - dy)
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
			var d = CORNER - min(y - r.position.y, r.end.y - y)
			var inset = CORNER - sqrt(max(0.0, CORNER * CORNER - d * d)) if d > 0.0 else 0.0
			var n = pts.size()
			pts.append(Vector2(r.position.x + inset, y))
			pts.append(Vector2(r.end.x - inset, y))
			cols.append(c)
			cols.append(c)
			if n >= 2:
				idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	var rim = StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Color(1, 1, 1, 0.07)
	rim.set_border_width_all(1)
	rim.set_corner_radius_all(int(CORNER))
	draw_style_box(rim, r)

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
# It now shows faint card places where units will stand, a row of rounded outlines as wide as the board's tiles,
# so the empty table reads as a board waiting for units. Up to six style boxes: no texture, no shader.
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
	var box = StyleBoxFlat.new()
	box.draw_center = false   # outlines only: a filled place costs fill on a phone's GPU for little look
	box.border_color = Color(1, 1, 1, 0.09)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	for i in range(n):
		draw_style_box(box, Rect2(x0 + i * (w + gap), y0, w, h))
