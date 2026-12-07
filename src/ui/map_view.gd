extends Control
# Draws the route lines of an adventure map or constellation. Node buttons are added as children by the caller.
# lines: [from: Vector2, to: Vector2, color: Color, width: float, (bend)]; wide lines glow, thin ones are dashed.
# With a bend (0 = the road runs left to right, 1 = bottom to top) the line is a soft S-curve along that direction.
var lines = []

func _draw():
	for l in lines:
		var pts = PackedVector2Array([l[0], l[1]])
		if l.size() > 4 and l[4] != null:
			pts = curve(l[0], l[1], int(l[4]))
		if l[3] >= 2.5:
			draw_polyline(pts, Color(l[2], 0.18), l[3] * 4, true)
			draw_polyline(pts, l[2], l[3], true)
		else:
			for i in range(pts.size() - 1):
				draw_dashed_line(pts[i], pts[i + 1], l[2], l[3], 7.0, true, true)

# A cubic S-curve from a to b that leaves and arrives along the road's direction (axis 0 = x, 1 = y).
static func curve(a: Vector2, b: Vector2, axis: int, steps = 18) -> PackedVector2Array:
	var d = b - a
	var c1 = a + (Vector2(d.x * 0.5, 0) if axis == 0 else Vector2(0, d.y * 0.5))
	var c2 = b - (Vector2(d.x * 0.5, 0) if axis == 0 else Vector2(0, d.y * 0.5))
	var pts = PackedVector2Array()
	for i in range(steps + 1):
		var t = float(i) / steps
		var u = 1.0 - t
		pts.append(a * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + b * t * t * t)
	return pts
