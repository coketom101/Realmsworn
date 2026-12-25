extends RefCounted
# A champion's face in a round medallion (the Ultimate button, a partner's ring, the cards that explain them).
const CardWidget = preload("res://src/ui/card_widget.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")

# Drawn by `on` in its own _draw: the head of the painting at `path`, `r` round `c`, in `light`. No picture, no face.
static func draw(on: Control, path: String, c: Vector2, r: float, light: Color):
	var tex = CardWidget.texture_for(on, path, r * 2.6) if path != "" else null
	if tex == null:
		return
	var ts = tex.get_size()
	var span = min(ts.x, ts.y) * 0.62
	var from = Vector2((ts.x - span) * 0.5, min(HeroPanel.face_top(path, tex), ts.y - span))
	var pts = PackedVector2Array()
	var uvs = PackedVector2Array()
	for i in range(32):
		var d = Vector2.from_angle(TAU * i / 32.0)
		pts.append(c + d * r)
		uvs.append((from + Vector2(span, span) * (Vector2(0.5, 0.5) + d * 0.5)) / ts)
	on.draw_colored_polygon(pts, light, uvs, tex)
