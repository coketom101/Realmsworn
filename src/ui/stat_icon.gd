extends Control
# Small icons drawn in code (no picture files), for the Champions page and anywhere a number or a short
# label reads better with a symbol: StatIcon.make("heart", 18). Every kind has a colour of its own.
#   heart (Nexus), coin (gold), heal, gem (relic slot), shard (fragments), star, sword (playstyle),
#   spark (theme), level (level up), skill, relic, card, unit, spell, reroll, revive, power, item, lock, shield, fuse, stone, moon, sun,
#   bell (alarm), sack (a heist's bag)
const COLOURS = {
	"heart": Color("#e0605a"), "coin": Color("#e8c060"), "heal": Color("#7fd08a"), "gem": Color("#b48cff"),
	"shard": Color("#8fc8ff"), "star": Color("#f0d070"), "sword": Color("#e2b85a"), "spark": Color("#9fb8e8"),
	"level": Color("#f0c860"), "skill": Color("#7fd08a"), "relic": Color("#d8a8ff"), "card": Color("#a8c4ff"),
	"unit": Color("#e0a070"), "spell": Color("#80c8ff"), "reroll": Color("#c0d0f0"), "revive": Color("#f08ab8"),
	"power": Color("#d8a8ff"), "item": Color("#e0b070"), "fuse": Color("#ffb054"), "lock": Color("#8890a8"), "shield": Color("#ffc24a"),
	"bell": Color("#f0913c"), "sack": Color("#d9b36a"),
	"stone": Color("#b9c0d0"),
	"moon": Color("#c9d3ff"), "sun": Color("#ffcf7a"),
}

var kind = "star"
var colour = Color.WHITE

static func make(k, side = 18, tint = null) -> Control:
	var s = new()
	s.kind = str(k)
	s.colour = tint if tint != null else COLOURS.get(s.kind, Color.WHITE)
	s.custom_minimum_size = Vector2(side, side)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s

static func kinds() -> Array:
	return COLOURS.keys()

# A heart's outline round `c` (also the favourites' heart, src/ui/fav_heart.gd).
static func heart_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(48):
		var t = TAU * i / 48.0
		var x = 16 * pow(sin(t), 3)
		var y = -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		pts.append(c + Vector2(x, y) * r / 17.0)
	return pts

# A crescent moon round `c` (also the night sky's, src/ui/night_ui.gd), open to the upper right.
static func crescent(on: CanvasItem, c: Vector2, r: float, tone: Color):
	var pts = PackedVector2Array()
	for i in range(25):   # the full edge, from the upper tip round the left side to the lower one
		pts.append(c + Vector2.from_angle(lerpf(-1.75, -1.75 - 4.05, i / 24.0)) * r)
	var inner = c + Vector2.from_angle(-0.63) * r * 0.55   # the bite: a circle through both tips
	var a = (pts[24] - inner).angle()
	var b = (pts[0] - inner).angle()
	var span = fposmod(b - a, TAU)
	var ir = (pts[0] - inner).length()
	for i in range(1, 24):
		pts.append(inner + Vector2.from_angle(a + span * i / 24.0) * ir)
	on.draw_colored_polygon(pts, tone)

func _draw():
	var r = min(size.x, size.y) / 2.0
	var c = size / 2.0
	match kind:
		"heart":
			draw_colored_polygon(heart_points(c, r), colour)
		"coin":
			draw_circle(c, r * 0.92, colour.darkened(0.35))
			draw_circle(c, r * 0.74, colour)
			draw_rect(Rect2(c + Vector2(-r * 0.12, -r * 0.42), Vector2(r * 0.24, r * 0.84)), colour.darkened(0.4))
		"shield":
			var pts = PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, -r * 0.8), c + Vector2(r * 0.8, r * 0.05),
				c + Vector2(0, r * 0.95), c + Vector2(-r * 0.8, r * 0.05)])
			draw_colored_polygon(pts, colour)
			draw_colored_polygon(PackedVector2Array([pts[0], c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.95), pts[4]]), colour.lightened(0.3))
		"stone":   # two cut blocks, one on the other
			for b in [Rect2(-0.92, -0.02, 1.84, 0.82), Rect2(-0.6, -0.8, 1.2, 0.7)]:
				var q = Rect2(c + b.position * r, b.size * r)
				draw_rect(q, colour.darkened(0.35))
				draw_rect(Rect2(q.position, Vector2(q.size.x, q.size.y * 0.34)), colour.lightened(0.15))
		"moon":
			crescent(self, c, r * 0.92, colour)
		"sun":
			draw_circle(c, r * 0.5, colour)
			for i in range(8):
				var way = Vector2.from_angle(TAU * i / 8.0)
				draw_line(c + way * r * 0.66, c + way * r * 0.96, colour, max(1.4, r * 0.17), true)
		"heal":
			var w = r * 0.5
			draw_rect(Rect2(c + Vector2(-w / 2, -r * 0.85), Vector2(w, r * 1.7)), colour)
			draw_rect(Rect2(c + Vector2(-r * 0.85, -w / 2), Vector2(r * 1.7, w)), colour)
		"gem", "relic":
			var pts = PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.8, -r * 0.2), c + Vector2(0, r * 0.95),
				c + Vector2(-r * 0.8, -r * 0.2)])
			draw_colored_polygon(pts, colour)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.8, -r * 0.2), c + Vector2(0, -r * 0.05)]),
				colour.lightened(0.35))
			if kind == "relic":
				draw_arc(c + Vector2(0, -r * 0.9), r * 0.25, PI, TAU, 10, colour.lightened(0.2), 1.5)
		"shard":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.95), c + Vector2(r * 0.55, -r * 0.1),
				c + Vector2(r * 0.1, r * 0.95), c + Vector2(-r * 0.6, r * 0.2)]), colour)
			draw_line(c + Vector2(-r * 0.2, -r * 0.95), c + Vector2(r * 0.1, r * 0.95), colour.lightened(0.4), 1.2)
		"star", "level", "skill":
			if kind == "level":
				for k in range(2):
					var y = r * (0.25 - k * 0.7)
					draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, y + r * 0.45), c + Vector2(0, y - r * 0.3),
						c + Vector2(r * 0.8, y + r * 0.45)]), colour, max(2.0, r * 0.3))
			elif kind == "skill":
				draw_arc(c + Vector2(0, r * 0.3), r * 0.85, PI, TAU, 18, colour.darkened(0.4), max(2.0, r * 0.28))
				draw_arc(c + Vector2(0, r * 0.3), r * 0.85, PI, PI * 1.6, 12, colour, max(2.0, r * 0.28))
				draw_line(c + Vector2(0, r * 0.3), c + Vector2(r * 0.45, -r * 0.3), colour, max(1.5, r * 0.16))
			else:
				var pts = PackedVector2Array()
				for i in range(10):
					var a = -PI / 2 + PI * i / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * (r * 0.95 if i % 2 == 0 else r * 0.42))
				draw_colored_polygon(pts, colour)
		"sword":
			draw_line(c + Vector2(-r * 0.75, r * 0.75), c + Vector2(r * 0.8, -r * 0.8), colour, max(2.0, r * 0.28))
			draw_line(c + Vector2(-r * 0.6, r * 0.1), c + Vector2(-r * 0.1, r * 0.6), colour.darkened(0.2), max(2.0, r * 0.24))
		"spark", "spell":
			var pts = PackedVector2Array([c + Vector2(r * 0.2, -r * 0.95), c + Vector2(-r * 0.55, r * 0.1), c + Vector2(-r * 0.02, r * 0.1),
				c + Vector2(-r * 0.25, r * 0.95), c + Vector2(r * 0.6, -r * 0.15), c + Vector2(r * 0.05, -r * 0.15)])
			draw_colored_polygon(pts, colour)
		"card", "unit", "item":
			var rect = Rect2(c - Vector2(r * 0.62, r * 0.9), Vector2(r * 1.24, r * 1.8))
			draw_rect(rect, colour.darkened(0.45))
			draw_rect(rect.grow(-max(1.0, r * 0.14)), colour)
			if kind == "unit":
				draw_circle(c + Vector2(0, -r * 0.2), r * 0.28, colour.darkened(0.5))
				draw_rect(Rect2(c + Vector2(-r * 0.38, r * 0.15), Vector2(r * 0.76, r * 0.45)), colour.darkened(0.5))
			elif kind == "item":
				draw_circle(c, r * 0.3, colour.darkened(0.5))
		"fuse":   # two cards leaning into one another, a glowing seam between them
			for side in [-1.0, 1.0]:
				var card = PackedVector2Array()
				for p in [Vector2(-0.42, -0.62), Vector2(0.42, -0.62), Vector2(0.42, 0.62), Vector2(-0.42, 0.62)]:
					card.append(c + (p * r).rotated(side * 0.22) + Vector2(side * r * 0.4, 0))
				draw_colored_polygon(card, colour.darkened(0.45 if side < 0 else 0.2))
				card.append(card[0])
				draw_polyline(card, colour.lightened(0.25), max(1.0, r * 0.1), true)
			draw_line(c + Vector2(r * 0.12, -r * 0.95), c + Vector2(-r * 0.12, r * 0.95), Color("#fff2c4"), max(2.0, r * 0.18), true)
		"reroll", "revive":
			draw_arc(c, r * 0.7, -PI * 0.2, PI * 1.45, 20, colour, max(2.0, r * 0.24))
			var tip = c + Vector2(cos(-PI * 0.2), sin(-PI * 0.2)) * r * 0.7
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-r * 0.4, -r * 0.1), tip + Vector2(r * 0.35, -r * 0.25),
				tip + Vector2(r * 0.05, r * 0.42)]), colour)
			if kind == "revive":
				draw_circle(c, r * 0.22, colour)
		"power":
			draw_circle(c, r * 0.9, colour.darkened(0.5))
			var pts = PackedVector2Array()
			for i in range(8):
				var a = -PI / 2 + PI * i / 4.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r * 0.8 if i % 2 == 0 else r * 0.3))
			draw_colored_polygon(pts, colour)
		"bell":
			draw_bell(self, c, r, colour)
		"sack":
			draw_sack(self, c, r, colour)
		"lock":
			draw_arc(c + Vector2(0, -r * 0.15), r * 0.42, PI, TAU, 12, colour, max(2.0, r * 0.2))
			draw_rect(Rect2(c + Vector2(-r * 0.65, -r * 0.15), Vector2(r * 1.3, r * 1.0)), colour)
		_:
			draw_circle(c, r * 0.6, colour)

# A bell hanging from `c` + (0, -r): dome, rim and clapper. Drawn on any control (the alarm meter swings it).
static func draw_bell(on: CanvasItem, c: Vector2, r: float, tint: Color):
	on.draw_circle(c + Vector2(0, r * 0.72), r * 0.2, tint.darkened(0.25))
	var pts = PackedVector2Array()
	for i in range(13):
		var a = PI + PI * i / 12.0
		pts.append(c + Vector2(cos(a) * r * 0.52, -r * 0.2 + sin(a) * r * 0.55))
	pts.append(c + Vector2(r * 0.6, r * 0.3))
	pts.append(c + Vector2(r * 0.85, r * 0.58))
	pts.append(c + Vector2(-r * 0.85, r * 0.58))
	pts.append(c + Vector2(-r * 0.6, r * 0.3))
	on.draw_colored_polygon(pts, tint)
	on.draw_circle(c + Vector2(0, -r * 0.82), r * 0.15, tint)
	on.draw_line(c + Vector2(-r * 0.28, -r * 0.35), c + Vector2(-r * 0.36, r * 0.25), tint.lightened(0.5), max(1.0, r * 0.14), true)

# A tied sack.
static func draw_sack(on: CanvasItem, c: Vector2, r: float, tint: Color):
	var pts = PackedVector2Array()
	for i in range(21):
		var a = -PI * 0.36 + (PI * 1.72) * i / 20.0
		pts.append(c + Vector2(cos(a) * r * 0.82, r * 0.24 + sin(a) * r * 0.68))
	on.draw_colored_polygon(pts, tint)
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.4), c + Vector2(-r * 0.46, -r * 0.95), c + Vector2(0, -r * 0.76),
		c + Vector2(r * 0.46, -r * 0.95), c + Vector2(r * 0.2, -r * 0.4)]), tint.lightened(0.15))
	on.draw_line(c + Vector2(-r * 0.3, -r * 0.38), c + Vector2(r * 0.3, -r * 0.38), tint.darkened(0.5), max(1.5, r * 0.18), true)
	on.draw_line(c + Vector2(-r * 0.42, r * 0.02), c + Vector2(-r * 0.5, r * 0.45), tint.lightened(0.45), max(1.0, r * 0.12), true)
