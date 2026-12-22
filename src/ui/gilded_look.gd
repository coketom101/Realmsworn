extends RefCounted
# How a Gilded copy looks (src/adventure/gilded.gd): drawn in code over the card's normal frame, no pictures.
#   the frame itself turns gold (CardWidget.frame_color), a bright double rim with corner glints runs round the card,
#   and the shine layer (src/ui/card_shine.gd) sweeps it with a strong gold foil band.
# Board tiles get the rim and glints only. Info key "gilded" (main._card_info, the board tile info).

const FRAME = Color("#f2c44c")
const RIM = Color("#ffe9a0")
const DEEP = Color("#7a5212")

static func is_on(info: Dictionary) -> bool:
	return bool(info.get("gilded", false)) and not info.get("back", false)

# A full card. `open_top`: medallion cards (spells, equipment, landmarks) have open top corners, so the rim starts
# below the medallion there.
static func draw_card(ci: CanvasItem, r: Rect2, s: float, open_top: bool, top_y: float = 0.0, framed = false):
	var radius = 9.0 * s
	var inset = r.grow(-2.5 * s)
	if framed:
		pass   # the card wears the gold frame (card_frame.gd "gilded"): only the glints are added
	elif open_top:
		var y0 = max(r.position.y, top_y)
		var pts = PackedVector2Array([Vector2(inset.position.x, y0), Vector2(inset.position.x, inset.end.y - radius),
			Vector2(inset.position.x + radius, inset.end.y), Vector2(inset.end.x - radius, inset.end.y),
			Vector2(inset.end.x, inset.end.y - radius), Vector2(inset.end.x, y0)])
		ci.draw_polyline(pts, Color(DEEP, 0.9), 4.0 * s, true)
		ci.draw_polyline(pts, RIM, 1.8 * s, true)
	else:
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0)
		box.set_corner_radius_all(int(radius))
		box.set_border_width_all(max(2, int(round(3.5 * s))))
		box.border_color = Color(DEEP, 0.9)
		box.anti_aliasing = true
		ci.draw_style_box(box, inset)
		var thin = box.duplicate()
		thin.set_border_width_all(max(1, int(round(1.6 * s))))
		thin.border_color = RIM
		ci.draw_style_box(thin, inset)
	# glints: a four-point star at two corners
	glint(ci, Vector2(inset.end.x - 9.0 * s, inset.end.y - 9.0 * s), 6.5 * s)
	glint(ci, Vector2(inset.position.x + 9.0 * s, inset.end.y - 9.0 * s), 4.5 * s)

# A board tile (back-row card or wide lane card).
static func draw_tile(ci: CanvasItem, r: Rect2, s: float, radius: float):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.set_corner_radius_all(int(radius))
	box.set_border_width_all(max(1, int(round(2.0 * s))))
	box.border_color = RIM
	box.anti_aliasing = true
	ci.draw_style_box(box, r.grow(-1.0))
	glint(ci, Vector2(r.end.x - 6.0 * s, r.position.y + 6.0 * s), 4.5 * s)

static func glint(ci: CanvasItem, c: Vector2, g: float):
	if g < 1.5:
		return
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g * 0.28, -g * 0.28), c + Vector2(g, 0),
		c + Vector2(g * 0.28, g * 0.28), c + Vector2(0, g), c + Vector2(-g * 0.28, g * 0.28), c + Vector2(-g, 0),
		c + Vector2(-g * 0.28, -g * 0.28)]), Color(1.0, 0.97, 0.82, 0.95))
