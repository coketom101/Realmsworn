extends RefCounted
# How prestige tiers look (2026-12-07, Thomas: "reuse the star power icons but put a border colour or shine around
# them to show the level of power"; badges reuse the region crest recoloured). Everything is drawn in code: no art.
# Bronze is a copper rim, Silver a bright rim with a glint, Gold a doubled gold rim with a shine arc, Diamond a pale
# ice-blue faceted rim with sparkles. draw_ring() works on any CanvasItem (star chart, star rows, portraits).
const Prestige = preload("res://src/progression/prestige.gd")

const COLOURS = [Color("#e2b85a"), Color("#c27a3e"), Color("#dfe5ee"), Color("#ffd24a"), Color("#a8ecff")]
const GLOWS = [Color(0, 0, 0, 0), Color("#7a4418"), Color("#8a97ad"), Color("#c98a12"), Color("#4fb8ff")]

static func colour(tier) -> Color:
	return COLOURS[clamp(int(tier), 0, COLOURS.size() - 1)]

static func glow(tier) -> Color:
	return GLOWS[clamp(int(tier), 0, GLOWS.size() - 1)]

static func label(tier) -> String:
	return "" if int(tier) <= 0 else Prestige.tier_name(tier).to_upper()

# A tier ring around a circle of radius r at c. Nothing for Normal.
static func draw_ring(ci: CanvasItem, c: Vector2, r: float, tier: int) -> void:
	if tier <= 0:
		return
	var col = colour(tier)
	var g = glow(tier)
	for i in range(4):   # soft glow under the rim
		ci.draw_arc(c, r + 2.0 + i * 1.6, 0.0, TAU, 48, Color(g, 0.18 - i * 0.04), 3.0, true)
	if tier >= 4:
		_facets(ci, c, r + 1.5, col)
	else:
		ci.draw_arc(c, r, 0.0, TAU, 48, col, 3.0 if tier >= 2 else 2.4, true)
	if tier >= 3:   # Gold: a second, thinner rim and a bright shine arc
		ci.draw_arc(c, r + 4.5, 0.0, TAU, 48, Color(col, 0.7), 1.2, true)
		ci.draw_arc(c, r + 0.5, -PI * 0.85, -PI * 0.55, 12, Color(1, 1, 1, 0.85), 2.2, true)
	elif tier == 2:   # Silver: a small glint
		ci.draw_arc(c, r, -PI * 0.8, -PI * 0.62, 8, Color(1, 1, 1, 0.9), 2.4, true)
	if tier >= 4:   # Diamond: four sparkles on the rim
		for k in range(4):
			var a = -PI * 0.75 + k * PI / 2.0
			_sparkle(ci, c + Vector2(cos(a), sin(a)) * (r + 4.0), 5.0, Color(1, 1, 1, 0.95))

static func _facets(ci, c, r, col):
	var pts = PackedVector2Array()
	for k in range(13):
		var a = TAU * k / 12.0
		var rr = r + (2.2 if k % 2 == 0 else -0.6)
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_polyline(pts, col, 2.8, true)
	for k in range(0, 12, 2):   # inner facet lines
		var a = TAU * k / 12.0
		ci.draw_line(c + Vector2(cos(a), sin(a)) * (r - 3.0), c + Vector2(cos(a), sin(a)) * (r + 2.0), Color(col, 0.6), 1.0, true)

static func _sparkle(ci, at, s, col):
	ci.draw_line(at - Vector2(s, 0), at + Vector2(s, 0), col, 1.4, true)
	ci.draw_line(at - Vector2(0, s), at + Vector2(0, s), col, 1.4, true)
	ci.draw_line(at - Vector2(s, s) * 0.45, at + Vector2(s, s) * 0.45, Color(col, 0.6), 1.0, true)
	ci.draw_line(at - Vector2(s, -s) * 0.45, at + Vector2(s, -s) * 0.45, Color(col, 0.6), 1.0, true)

# A five-point star polygon (star rows and pips).
static func star_points(c: Vector2, outer: float, inner_share = 0.45) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for k in range(11):
		var rad = outer if k % 2 == 0 else outer * inner_share
		var ang = -PI / 2 + TAU * k / 10.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	return pts
