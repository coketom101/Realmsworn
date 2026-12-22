extends RefCounted
# How a card fused at the camp looks (src/engine/fusion.gd): the pictures of both cards side by side, cut along a
# slanting seam of molten gold. Drawn in code from the two cards' own pictures, so fused cards need no art of their own.
# CardWidget calls it for full cards, board tiles and the round pictures of spells, equipment and landmarks.

const LEFT = 0.58    # the seam's top end, a share of the picture's width; its bottom end is 1 - LEFT
const GLOW = Color("#ff9d3c")
const CORE = Color("#fff2c4")

# Both pictures in `art`. Each is cut for its own half, so both faces sit in the middle of their side. `pan` slides
# them and `zoom` gives them room for it (the full card view's parallax).
static func split(ci: CanvasItem, art: Rect2, first, second, focus_a: float, focus_b: float, s: float, pan = Vector2.ZERO, zoom = 1.0):
	var w = art.size.x * LEFT
	var top = Vector2(art.position.x + w, art.position.y)
	var foot = Vector2(art.end.x - w, art.end.y)
	var left = Rect2(art.position, Vector2(w, art.size.y))
	var right = Rect2(Vector2(foot.x, art.position.y), Vector2(w, art.size.y))
	_part(ci, PackedVector2Array([art.position, top, foot, Vector2(art.position.x, art.end.y)]), left, first, focus_a, pan, zoom)
	_part(ci, PackedVector2Array([top, Vector2(art.end.x, art.position.y), art.end, foot]), right, second, focus_b, pan, zoom)
	seam(ci, top, foot, s)

# The second picture over the right side of a round one.
static func split_round(ci: CanvasItem, c: Vector2, r: float, second, s: float):
	var a0 = -PI * 0.42   # the seam's ends on the circle
	var a1 = PI * 0.58
	var pts = PackedVector2Array()
	for i in range(33):
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, i / 32.0)) * r)
	_part(ci, pts, Rect2(c.x - r * 0.35, c.y - r, r * 1.5, r * 2.0), second, 0.2, Vector2.ZERO, 1.0)
	seam(ci, pts[0], pts[32], s)

static func seam(ci: CanvasItem, from: Vector2, to: Vector2, s: float):
	for step in [[9.0, 0.12], [5.5, 0.25], [3.0, 0.6]]:
		ci.draw_line(from, to, Color(GLOW, step[1]), max(1.0, step[0] * s), true)
	ci.draw_line(from, to, CORE, max(1.0, 1.3 * s), true)

# `pts` filled with the picture as it covers `area`.
static func _part(ci: CanvasItem, pts: PackedVector2Array, area: Rect2, tex, focus: float, pan: Vector2, zoom: float):
	var ts = Vector2(tex.get_size())
	var by = max(area.size.x / ts.x, area.size.y / ts.y) * zoom
	var src = area.size / by
	var room = ts - src
	var at = Vector2(clampf(room.x * (0.5 + pan.x * 0.5), 0.0, room.x), clampf(room.y * (focus + pan.y * 0.5), 0.0, room.y))
	var uvs = PackedVector2Array()
	for p in pts:
		uvs.append((at + (p - area.position) / area.size * src) / ts)
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
