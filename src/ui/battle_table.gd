extends Control
# The framed battle table (PoC layout, 2026-12-08, Thomas: "everything needs to adapt from Path of Champions"):
# the battle sits on a table drawn over the region's painting. The two back rows are stone shelves, the field
# between them (both attack lanes) is slate inside a bronze and gold frame with corner pieces, and the gold
# centre bar runs on past the frame to both edges of the screen, through the Nexus gems on the left and the dial
# on the right. Everything is drawn here in code, under the battle's own controls; it never takes input and never
# moves anything (the rows, lanes and cards keep their places). Our own design: no picture, frame or icon from
# any other game.
const UITheme = preload("res://src/ui/ui_theme.gd")

var parts = {}      # "foe_back", "foe_lane", "my_lane", "my_back", "line": the table's controls (main._build_table)
var phone = false
var turn_glow = 0.0   # 0..1: your back row glows while it is your move
var slot = Vector2.ZERO   # a back-row tile's size (main.BOARD_CARD), for the empty rows' card places

const BRONZE = Color("#7a5a2c")
const BRONZE_DARK = Color("#2a1d0d")
const GOLD = Color("#d9ad5c")
const GOLD_LIGHT = Color("#ffe3a6")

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

func _draw():
	if size.x <= 0:
		return
	var field = field_rect()
	if field.size.x <= 0:
		return
	var line = rect_of("line")
	var cy = line.get_center().y if line.size.x > 0 else field.get_center().y
	# the gold bar beyond the frame, out to both screen edges
	_bar(Vector2(0, cy), Vector2(field.position.x, cy))
	_bar(Vector2(field.end.x, cy), Vector2(size.x, cy))
	for key in ["foe_back", "my_back"]:
		var r = rect_of(key)
		if r.size.x > 0:
			_shelf(r, key == "my_back")
	_field(field)
	_frame(field, cy)

# The gold centre bar: a dark groove with a gold rod and a bright line along its top.
func _bar(a: Vector2, b: Vector2):
	if b.x - a.x < 2:
		return
	var w = 3.0 if phone else 4.0
	draw_line(a, b, Color(BRONZE_DARK, 0.9), w + 4)
	draw_line(a, b, GOLD.darkened(0.15), w)
	draw_line(a + Vector2(0, -w * 0.3), b + Vector2(0, -w * 0.3), Color(GOLD_LIGHT, 0.55), 1.0)

# A back row (UI review 2026-12-11, "arena" look): a tinted pane of dark glass over the region's painting rather than
# an opaque stone shelf, with a thin bronze-and-gold rim, a shade along its inner edge and, on your move, a soft
# blue glow. One rounded box and a few lines: as cheap as the stone it replaced.
func _shelf(r: Rect2, mine: bool):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.035, 0.045, 0.085, 0.62)
	box.set_corner_radius_all(8)
	var own = parts.get("my_back" if mine else "foe_back")
	var rim = BRONZE
	if own != null and is_instance_valid(own) and "tint" in own:
		rim = BRONZE.lerp(own.tint, 0.65 if UITheme.sweetheart else 0.18)   # the board look you wear tints the rim (Girlfriend mode: pink)
	box.border_color = Color(rim.lightened(0.15), 0.9)
	box.set_border_width_all(2)
	draw_style_box(box, r)
	# the side that faces away from the centre line is darker (depth), and a thin gold line runs inside the rim
	var far_y = r.end.y if mine else r.position.y
	var dir = -1.0 if mine else 1.0
	for i in range(10):
		var y = far_y + dir * (3 + i * 2)
		draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6, y), Color(0, 0, 0, 0.12 - i * 0.012), 2.0)
	draw_rect(r.grow(-4), Color(GOLD, 0.16), false, 1.0)
	if _row_empty(own):
		_ghost_slots(r)
	if mine and turn_glow > 0.0:
		var glow = StyleBoxFlat.new()
		glow.bg_color = Color(0.3, 0.55, 1.0, 0.07 * turn_glow)
		glow.set_corner_radius_all(8)
		glow.border_color = Color(0.45, 0.7, 1.0, 0.55 * turn_glow)
		glow.set_border_width_all(2)
		draw_style_box(glow, r.grow(-3))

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
	box.border_color = Color(GOLD, 0.16)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	for i in range(n):
		draw_style_box(box, Rect2(x0 + i * (w + gap), y0, w, h))

# The field (both attack lanes): dark glass that lets the painting show, darkest at the frame and lifting towards
# the centre line, where each side's lane takes a faint glow of its colour (the enemy's ember, your blue). Drawn as
# a handful of gradient quads (vertex colours), no textures and no shader.
func _field(r: Rect2):
	var cy = r.get_center().y
	var line = rect_of("line")
	if line.size.x > 0:
		cy = line.get_center().y
	# each half lifts from the frame towards the centre line, where it takes its side's colour (the enemy's ember,
	# your blue): two quads in all, so the field costs no more fill than the slate it replaced
	var edge = Color(0.02, 0.03, 0.06, 0.74)
	var foe_mid = Color(0.13, 0.08, 0.11, 0.48)
	var my_mid = Color(0.06, 0.10, 0.19, 0.48)
	_grad(Rect2(r.position, Vector2(r.size.x, cy - r.position.y)), edge, foe_mid)
	_grad(Rect2(Vector2(r.position.x, cy), Vector2(r.size.x, r.end.y - cy)), my_mid, edge)
	# side shades so the field reads as a sunk arena, not a flat sheet
	var sw = min(r.size.x * 0.1, 120.0)
	_hgrad(Rect2(r.position.x, r.position.y, sw, r.size.y), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.0))
	_hgrad(Rect2(r.end.x - sw, r.position.y, sw, r.size.y), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.3))
	# the centre seam: a soft gold light either side of the bar (the bar itself is drawn by _frame/_bar)
	_grad(Rect2(r.position.x, cy - 14.0, r.size.x, 14.0), Color(GOLD_LIGHT, 0.0), Color(GOLD_LIGHT, 0.16))
	_grad(Rect2(r.position.x, cy, r.size.x, 14.0), Color(GOLD_LIGHT, 0.16), Color(GOLD_LIGHT, 0.0))
	# a faint ring in the middle of the arena (a duelling circle), two arcs only
	var c = Vector2(r.get_center().x, cy)
	var rad = min(r.size.y * 0.42, r.size.x * 0.2)
	draw_arc(c, rad, 0, TAU, 64, Color(GOLD_LIGHT, 0.07), 2.0, true)
	draw_arc(c, rad * 0.72, 0, TAU, 48, Color(GOLD_LIGHT, 0.045), 1.0, true)

# A vertical gradient quad: `top` colour at the top edge, `bottom` at the bottom.
func _grad(r: Rect2, top: Color, bottom: Color):
	if r.size.x <= 0 or r.size.y <= 0:
		return
	var pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))

# A horizontal gradient quad: `left` colour at the left edge, `right` at the right.
func _hgrad(r: Rect2, left: Color, right: Color):
	if r.size.x <= 0 or r.size.y <= 0:
		return
	var pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([left, right, right, left]))

# The frame round the field: a dark outer band, a bronze band with a gold rod in it, a bright inner line, square
# corner pieces and a gold medallion where the centre bar meets each side.
func _frame(r: Rect2, cy: float):
	var t = 5.0 if phone else 7.0
	var o = r.grow(t)
	var bands = [[o, BRONZE_DARK, t], [r.grow(t * 0.6), BRONZE, t * 0.45], [r.grow(t * 0.35), GOLD.darkened(0.1), 2.0], [r.grow(1), Color(GOLD_LIGHT, 0.45), 1.0]]
	for b in bands:
		_rect_line(b[0].grow(-b[2] / 2.0) if b[0] == o else b[0], b[1], b[2])
	var cs = t * 2.2
	for p in [o.position, Vector2(o.end.x, o.position.y), o.end, Vector2(o.position.x, o.end.y)]:
		_corner(p, cs)
	for x in [o.position.x + t / 2.0, o.end.x - t / 2.0]:
		_medallion(Vector2(x, cy), t * 1.25)

func _rect_line(r: Rect2, col: Color, w: float):
	draw_rect(r, col, false, w)

# A square corner piece turned 45 degrees: bronze with a gold edge and a dark gem in it.
func _corner(p: Vector2, s: float):
	var pts = PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
	draw_colored_polygon(pts, BRONZE_DARK)
	var inner = PackedVector2Array()
	for q in pts:
		inner.append(p + (q - p) * 0.78)
	draw_colored_polygon(inner, BRONZE)
	var ring = inner.duplicate()
	ring.append(inner[0])
	draw_polyline(ring, GOLD, 1.5, true)
	draw_circle(p, s * 0.26, Color("#1b2a3a"))
	draw_circle(p + Vector2(-s * 0.08, -s * 0.08), s * 0.09, Color(0.7, 0.85, 1.0, 0.7))

# Where the centre bar meets the frame: a round gold boss.
func _medallion(c: Vector2, r: float):
	draw_circle(c, r + 2, BRONZE_DARK)
	draw_circle(c, r, GOLD.darkened(0.2))
	draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.55, GOLD)
	draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.18, Color(GOLD_LIGHT, 0.9))
	draw_arc(c, r, 0, TAU, 24, Color(GOLD_LIGHT, 0.5), 1.0, true)
