extends StyleBox
# The game's own surfaces (2026-12-25, Thomas: "even better in current design in every way possible"): cut-corner
# plates with a lit upper edge, a fill that deepens towards the foot and a metal rim that is brightest at its corners,
# the shapes of the card frames, in place of flat boxes with round corners. One mesh a plate (as StyleBoxFlat draws),
# kept until its size changes, so a page of them costs no more than before.
# UITheme makes them (panel_box, glass, primary, the theme's buttons); a caller may change the colours of a copy
# (duplicate()) under StyleBoxFlat's names, bg_color, border_color, shadow_color and shadow_size.
@export var top = Color("#2a3570")          # the fill at the top edge...
@export var foot = Color("#161d42")         # ...and at the foot
@export var rim = Color(1, 1, 1, 0.2)       # the rim along the sides
@export var corner = Color(1, 1, 1, 0.4)    # the rim at the corners
@export var rim_w = 1.0
@export var cut = 8.0                       # how much of each corner is cut away
@export var line = Color(0, 0, 0, 0)        # a hairline inside the rim (none: clear)
@export var line_in = 4.0
@export var shadow_color = Color(0, 0, 0, 0)
@export var shadow_size = 0.0
@export var shadow_offset = Vector2.ZERO
@export var studs = Color(0, 0, 0, 0)       # small diamonds at the middle of the left and right edges (none: clear)

var bg_color: Color:
	get: return top
	set(v):
		top = v
		foot = v.darkened(0.28)
var border_color: Color:
	get: return rim
	set(v):
		rim = v
		corner = v

# (StyleBoxFlat's name for it: callers that dress a copy of the theme's boxes)
func set_border_width_all(w):
	rim_w = w

const FEATHER = 0.75   # the soft edge outside the rim, in place of anti-aliasing
var _for = Vector2(-1, -1)
var _look = []
var _pts = PackedVector2Array()
var _cols = PackedColorArray()
var _tris = PackedInt32Array()

func margins(x: float, y: float) -> StyleBox:
	content_margin_left = x
	content_margin_right = x
	content_margin_top = y
	content_margin_bottom = y
	return self

func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.merge(Rect2(rect.position + shadow_offset, rect.size).grow(shadow_size)) if shadow_color.a > 0.0 else rect.grow(1.0)

func _draw(ci: RID, rect: Rect2):
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var look = [top, foot, rim, corner, rim_w, cut, line, shadow_color, shadow_size, studs]
	if rect.size != _for or look != _look:
		_for = rect.size
		_look = look
		_build(rect.size)
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0.0, rect.position))
	RenderingServer.canvas_item_add_triangle_array(ci, _tris, _pts, _cols)
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)

# The outline, `d` inside the plate's edge (outside when below 0): twelve points clockwise from the top left, the two
# ends of each cut corner and the middle of each side.
static func ring(s: Vector2, c: float, d: float) -> PackedVector2Array:
	var k = max(c - d * 0.586, 0.0)   # (a cut corner keeps the same distance along its slope)
	var a = Vector2(d, d)
	var b = s - a
	return PackedVector2Array([Vector2(a.x, a.y + k), Vector2(a.x + k, a.y), Vector2(s.x / 2.0, a.y), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k),
		Vector2(b.x, s.y / 2.0), Vector2(b.x, b.y - k), Vector2(b.x - k, b.y), Vector2(s.x / 2.0, b.y), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), Vector2(a.x, s.y / 2.0)])
const N = 12
const MIDS = [2, 5, 8, 11]

func _ring(s, c, d, colour: Callable) -> int:
	var at = _pts.size()
	var r = ring(s, c, d)
	for i in range(N):
		_pts.append(r[i])
		_cols.append(colour.call(i, r[i]))
	return at

func _join(a: int, b: int):   # the band between two rings
	for i in range(N):
		var j = (i + 1) % N
		_tris.append_array([a + i, a + j, b + j, a + i, b + j, b + i])

func _build(s: Vector2):
	_pts = PackedVector2Array()
	_cols = PackedColorArray()
	_tris = PackedInt32Array()
	var c = min(cut, min(s.x, s.y) * 0.5)
	if shadow_color.a > 0.0 and shadow_size > 0.0:
		var out = _ring(s, c + shadow_size * 0.6, -shadow_size, func(_i, _p): return Color(shadow_color, 0.0))
		var inn = _ring(s, c, 0.0, func(_i, _p): return shadow_color)
		for i in range(out, _pts.size()):
			_pts[i] += shadow_offset
		_join(out, inn)
	var fill = func(_i, p): return top.lerp(foot, clampf(p.y / s.y, 0.0, 1.0))
	if rim_w > 0.0 and (rim.a > 0.0 or corner.a > 0.0):
		var edge = func(i, p):
			var over = rim if i in MIDS else corner
			return fill.call(i, p).blend(over)
		_join(_ring(s, c, -FEATHER, func(i, p): return Color(edge.call(i, p), 0.0)), _ring(s, c, 0.0, edge))
		var r_in = _ring(s, c, rim_w, edge)
		_join(r_in - N, r_in)
		_ring(s, c, rim_w, fill)
	else:
		_join(_ring(s, c, -FEATHER, func(i, p): return Color(fill.call(i, p), 0.0)), _ring(s, c, 0.0, fill))
	# the fill: strips across between the left and the right points, so the light falls straight down
	var f = _pts.size() - N
	for q in [[1, 2, 0], [2, 3, 4], [2, 4, 0], [0, 4, 5], [0, 5, 11], [11, 5, 6], [11, 6, 10], [10, 6, 8], [10, 8, 9], [8, 6, 7]]:
		_tris.append_array([f + q[0], f + q[1], f + q[2]])
	if line.a > 0.0 and min(s.x, s.y) > line_in * 4.0:
		var a = _ring(s, c, line_in, func(_i, _p): return line)
		_ring(s, c, line_in + 1.0, func(_i, _p): return line)
		_join(a, a + N)
	if studs.a > 0.0 and s.y > 24.0:
		for x in [0.0, s.x]:
			var at = _pts.size()
			for p in [Vector2(-5, 0), Vector2(0, -5), Vector2(5, 0), Vector2(0, 5)]:
				_pts.append(Vector2(x, s.y / 2.0) + p)
				_cols.append(studs.lightened(0.3) if p.y < 0 else studs)
			_tris.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
