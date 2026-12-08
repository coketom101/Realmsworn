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

const SLATE = Color(0.25, 0.27, 0.30)
const SHELF = Color(0.15, 0.16, 0.18)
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

# A back row: a stone shelf sunk into the table, a bevelled bronze edge, your own shelf lit faintly blue on your move.
func _shelf(r: Rect2, mine: bool):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(SHELF, 0.86)
	box.set_corner_radius_all(6)
	var own = parts.get("my_back" if mine else "foe_back")
	var rim = BRONZE
	if own != null and is_instance_valid(own) and "tint" in own:
		rim = BRONZE.lerp(own.tint, 0.65 if UITheme.sweetheart else 0.18)   # the board look you wear tints the rim (Girlfriend mode: pink)
	box.border_color = Color(rim, 0.95)
	box.set_border_width_all(2)
	draw_style_box(box, r)
	# inner shade along the top edge (the shelf is sunk) and a light line along the bottom
	for i in range(6):
		draw_line(r.position + Vector2(4, 3 + i), Vector2(r.end.x - 4, r.position.y + 3 + i), Color(0, 0, 0, 0.16 - i * 0.025), 1.0)
	draw_line(Vector2(r.position.x + 6, r.end.y - 3), Vector2(r.end.x - 6, r.end.y - 3), Color(GOLD_LIGHT, 0.12), 1.0)
	_stone(r.grow(-4), 4 if mine else 3, 0.05)
	if mine and turn_glow > 0.0:
		var glow = StyleBoxFlat.new()
		glow.bg_color = Color(0.3, 0.55, 1.0, 0.06 * turn_glow)
		glow.set_corner_radius_all(6)
		glow.border_color = Color(0.4, 0.65, 1.0, 0.45 * turn_glow)
		glow.set_border_width_all(2)
		draw_style_box(glow, r.grow(-3))

# The field's slate: lighter in the middle, cracked flagstones drawn faintly over it.
func _field(r: Rect2):
	draw_rect(r, Color(SLATE, 0.88))
	var c = r.get_center()
	var s = r.size * 0.55
	draw_rect(Rect2(c - s / 2.0, s), Color(0.6, 0.66, 0.75, 0.05))   # one lighter patch in the middle (no stacked layers: fill rate)
	_stone(r, 7, 0.09)

# Faint flagstone joints and a few cracks, the same for a table every time (seeded by its size).
func _stone(r: Rect2, rows: int, alpha: float):
	if r.size.x < 20 or r.size.y < 20:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = int(r.size.x) * 31 + int(r.size.y)
	var row_h = r.size.y / rows
	for j in range(1, rows):
		var y = r.position.y + row_h * j + rng.randf_range(-3, 3)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0, 0, 0, alpha * 1.6), 1.0)
		draw_line(Vector2(r.position.x, y + 1), Vector2(r.end.x, y + 1), Color(1, 1, 1, alpha * 0.5), 1.0)
	for j in range(rows):
		var x = r.position.x + rng.randf_range(20, 120)
		while x < r.end.x - 10:
			var y0 = r.position.y + row_h * j
			draw_line(Vector2(x, y0), Vector2(x, y0 + row_h), Color(0, 0, 0, alpha * 1.4), 1.0)
			x += rng.randf_range(90, 210) * (0.6 if phone else 1.0)
	for k in range(int(r.size.x / 160)):
		var p = r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var dir = Vector2.from_angle(rng.randf() * TAU)
		var pts = PackedVector2Array([p])
		for s in range(4):
			p += dir.rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(8, 22)
			if not r.has_point(p):
				break
			pts.append(p)
		if pts.size() > 1:
			draw_polyline(pts, Color(0, 0, 0, alpha * 2.0), 1.0, true)

# The frame round the field: a dark outer band, a bronze band with a gold rod in it, a bright inner line, square
# corner pieces and a gold medallion where the centre bar meets each side.
func _frame(r: Rect2, cy: float):
	var t = 7.0 if phone else 10.0
	var o = r.grow(t)
	var bands = [[o, BRONZE_DARK, t], [r.grow(t * 0.6), BRONZE, t * 0.45], [r.grow(t * 0.35), GOLD.darkened(0.1), 2.0], [r.grow(1), Color(GOLD_LIGHT, 0.45), 1.0]]
	for b in bands:
		_rect_line(b[0].grow(-b[2] / 2.0) if b[0] == o else b[0], b[1], b[2])
	# inner shadow on the slate along the frame
	for i in range(8):
		var c = Color(0, 0, 0, 0.22 - i * 0.027)
		_rect_line(r.grow(-1 - i), c, 1.0)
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
