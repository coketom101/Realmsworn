extends PanelContainer
# One band of the battle table (a back row or an attack lane), drawn as part of a painted table rather than as a
# framed box: the band fades out towards its ends and carries a soft glowing edge on the side that faces the
# centre line, tinted for its owner. No placeholder words: an empty row is simply empty table.

var tint = Color("#7387f2")    # the owner's colour (board look: "mine" / "foe")
var fill = Color("#080d24")    # the band's base colour (board look: "back_bg" / "lane_bg")
var back = true                # back row (bench) or attack lane
var edge_down = false          # the centre line is below this band (the enemy's bands)

func setup(tint_value, fill_value, is_back, centre_below):
	tint = tint_value
	fill = fill_value
	back = is_back
	edge_down = centre_below
	var s = StyleBoxEmpty.new()
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	add_theme_stylebox_override("panel", s)
	return self

func _draw():
	var w = size.x
	var h = size.y
	if w <= 2 or h <= 2:
		return
	# the surface: strongest in the middle, fading out over the last fifth at each end
	var steps = 14
	var fade = w * 0.2
	var a_mid = 0.42 if back else 0.14
	draw_rect(Rect2(fade, 0, w - fade * 2, h), Color(fill, a_mid))
	for i in range(steps):
		var t0 = float(i) / steps
		var a = a_mid * (t0 + 0.5 / steps)
		var x = fade * t0
		var sw = fade / steps + 0.5
		draw_rect(Rect2(x, 0, sw, h), Color(fill, a))
		draw_rect(Rect2(w - x - sw, 0, sw, h), Color(fill, a))
	if not back:
		return
	# a soft inner shade towards the far edge, so the row reads as a recessed bench
	var far_y = 0.0 if edge_down else h
	for i in range(6):
		var band = h * 0.06
		var y = far_y + (i * band if edge_down else -(i + 1) * band)
		draw_rect(Rect2(fade * 0.6, y, w - fade * 1.2, band), Color(0, 0, 0, 0.10 * (1.0 - i / 6.0)))
	# the glowing edge that faces the centre line, brightest in the middle
	var ey = h - 1.0 if edge_down else 1.0
	var segs = 24
	for i in range(segs):
		var t = (i + 0.5) / segs
		var a = sin(t * PI)
		var x0 = w * float(i) / segs
		var x1 = w * float(i + 1) / segs
		draw_line(Vector2(x0, ey), Vector2(x1, ey), Color(tint, 0.55 * a), 1.5)
		draw_line(Vector2(x0, ey + (-3 if edge_down else 3)), Vector2(x1, ey + (-3 if edge_down else 3)), Color(tint, 0.12 * a), 4.0)
