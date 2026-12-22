extends RefCounted
# Faction card borders (The Void War, 2026-12-10, Thomas: "faction card borders"): a card whose subtypes name a
# faction gets that faction's trim drawn over its normal astral frame, in code (no pictures):
#   industrial (Iron Covenant)  rivets down both sides and hazard chevrons on the top corners, gunmetal and amber
#   crystal    (Ascendancy)     faceted crystal shards growing over the four corners and a thin glowing inner line
#   organic    (Abyssal Brood)  veins creeping up from the bottom corners with small swollen nodes
# Since 2026-12-22 the factions have frames of their own (card_frame.gd, tools/art/card_frames.py ACCENT_FRAMES); this trim
# is drawn only while a frame's picture is not in.
# A new faction look: add its subtype to FACTIONS and a _draw_<look> function. Tests: tests/suites/voidwar_engine.gd.

const FACTIONS = {"covenant": "industrial", "ascendant": "crystal", "brood": "organic"}
const COLOURS = {
	"industrial": [Color("#3a3f4a"), Color("#f0a030")],
	"crystal": [Color("#cfe8ff"), Color("#8fd8ff")],
	"organic": [Color("#5a1030"), Color("#d04070")],
}

# The look for a card's data (or "" for none).
static func look_of(data: Dictionary) -> String:
	for sub in data.get("subtypes", []):
		var key = str(sub).get_slice(":", str(sub).get_slice_count(":") - 1)
		if FACTIONS.has(key):
			return FACTIONS[key]
	return ""

# Draws the look on `ci` over a card frame `rect`; s is the card's scale (CardWidget.k()).
static func draw(ci: CanvasItem, look: String, rect: Rect2, s: float):
	match look:
		"industrial":
			_draw_industrial(ci, rect, s)
		"crystal":
			_draw_crystal(ci, rect, s)
		"organic":
			_draw_organic(ci, rect, s)

static func _draw_industrial(ci: CanvasItem, r: Rect2, s: float):
	var metal: Color = COLOURS["industrial"][0]
	var amber: Color = COLOURS["industrial"][1]
	var rr = max(1.6, 2.2 * s)
	var x_l = r.position.x + 2.0 * s
	var x_r = r.end.x - 2.0 * s
	for i in range(5):
		var y = r.position.y + r.size.y * (0.22 + 0.13 * i)
		for x in [x_l, x_r]:
			ci.draw_circle(Vector2(x, y), rr + 0.8 * s, Color(0, 0, 0, 0.7))
			ci.draw_circle(Vector2(x, y), rr, metal.lightened(0.35))
			ci.draw_circle(Vector2(x - rr * 0.3, y - rr * 0.3), rr * 0.4, Color(1, 1, 1, 0.55))
	# hazard chevrons on the two top corners
	var band = 5.0 * s
	var size = r.size.x * 0.2
	for side in [0, 1]:
		var cx = r.position.x if side == 0 else r.end.x
		var dir = 1.0 if side == 0 else -1.0
		for i in range(3):
			var o = 3.0 * s + i * band * 1.6
			var col = amber if i % 2 == 0 else Color(0.06, 0.06, 0.07, 0.9)
			var a = Vector2(cx + dir * o, r.position.y)
			var b = Vector2(cx + dir * (o + band), r.position.y)
			var c = Vector2(cx, r.position.y + o + band)
			var d = Vector2(cx, r.position.y + o)
			if o + band > size:
				break
			ci.draw_colored_polygon(PackedVector2Array([a, b, c, d]), Color(col, 0.9))

static func _shard(ci: CanvasItem, base: Vector2, dir: Vector2, length: float, width: float, col: Color, glow: Color):
	var n = Vector2(-dir.y, dir.x)
	var tip = base + dir * length
	var l = base + n * width
	var rt = base - n * width
	ci.draw_colored_polygon(PackedVector2Array([l, tip, rt]), Color(col, 0.85))
	ci.draw_colored_polygon(PackedVector2Array([base, tip, l]), Color(glow, 0.55))
	ci.draw_polyline(PackedVector2Array([l, tip, rt]), Color(1, 1, 1, 0.7), 1.0, true)

static func _draw_crystal(ci: CanvasItem, r: Rect2, s: float):
	var col: Color = COLOURS["crystal"][0]
	var glow: Color = COLOURS["crystal"][1]
	var corners = [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
		[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]
	for c in corners:
		var p: Vector2 = c[0]
		var d: Vector2 = c[1]
		_shard(ci, p + Vector2(d.x * 2, d.y * 2) * s, Vector2(d.x, d.y * 0.35).normalized(), 16.0 * s, 3.2 * s, col, glow)
		_shard(ci, p + Vector2(d.x * 2, d.y * 2) * s, Vector2(d.x * 0.35, d.y).normalized(), 16.0 * s, 3.2 * s, col, glow)
		_shard(ci, p + Vector2(d.x * 3, d.y * 3) * s, d.normalized(), 11.0 * s, 2.6 * s, col, glow)
	var inner = r.grow(-6.0 * s)
	ci.draw_rect(inner, Color(glow, 0.35), false, max(1.0, 0.8 * s))

static func _draw_organic(ci: CanvasItem, r: Rect2, s: float):
	var dark: Color = COLOURS["organic"][0]
	var vein: Color = COLOURS["organic"][1]
	for side in [0, 1]:
		var x0 = r.position.x + 2.5 * s if side == 0 else r.end.x - 2.5 * s
		var inward = 1.0 if side == 0 else -1.0
		var pts = PackedVector2Array()
		var steps = 14
		for i in range(steps + 1):
			var t = float(i) / steps
			var y = r.end.y - 3.0 * s - t * r.size.y * 0.62
			var x = x0 + inward * (sin(t * 9.0 + side) * 2.2 * s + t * 2.0 * s)
			pts.append(Vector2(x, y))
		ci.draw_polyline(pts, Color(dark, 0.95), max(2.0, 3.0 * s), true)
		ci.draw_polyline(pts, Color(vein, 0.85), max(1.0, 1.4 * s), true)
		# a side branch and swollen nodes
		var b0 = pts[5]
		ci.draw_polyline(PackedVector2Array([b0, b0 + Vector2(inward * 7.0, -5.0) * s, b0 + Vector2(inward * 10.0, -12.0) * s]),
			Color(vein, 0.7), max(1.0, 1.1 * s), true)
		for i in [3, 8, 12]:
			ci.draw_circle(pts[i], 2.4 * s, Color(dark, 0.95))
			ci.draw_circle(pts[i], 1.5 * s, Color(vein.lightened(0.2), 0.9))
	# the bottom edge: a thin membrane between the two veins
	var y = r.end.y - 2.0 * s
	ci.draw_line(Vector2(r.position.x + 6.0 * s, y), Vector2(r.end.x - 6.0 * s, y), Color(vein, 0.5), max(1.0, 1.2 * s), true)
