extends RefCounted
# Keyword sigils: every keyword's own animation, and one for every kind of card effect (Thomas, 2026-12-08: "unique
# animations for all the keywords"). A recipe (assets/keyword_anims.json, written by tools/keyword_anims.py) names a
# motion (how the pieces move around the card), a shape (what the pieces are) and colours; no two keywords share all
# three. Everything is drawn by one small self-drawing Control per moment, so it costs no files and little time.
#   recipe(kw_id) / effect_recipe(op)   the look (derived from the id when the file has none: studio keywords)
#   play(layer, rect, recipe, at, mul, reverse)   draws it over a card (global rect); reverse: the keyword is lost
#   duration()                          how long one runs at 1x (tweens follow the animation and battle speed)
const DATA_PATH = "res://assets/keyword_anims.json"
const Painted = preload("res://src/ui/vfx/painted_fx.gd")   # a painted piece under each sigil (vfx.json keyword_shapes)
const DURATION = 0.62
static var speed = 1.0     # BattleFx.speed
static var flashes = true  # BattleFx.flashes: off keeps the pieces but drops the bright glow
static var _data = {}

const FALLBACK_MOTIONS = ["burst", "implode", "rise", "rain", "orbit", "spiral", "fountain", "ring", "sweep", "pillar",
	"cross", "wave", "pulse", "swarm", "drip", "halo", "zigzag", "bloom"]
const FALLBACK_SHAPES = ["spark", "star", "diamond", "shard", "flame", "drop", "leaf", "petal", "crescent", "bolt",
	"swirl", "coin", "gear", "card", "heart", "chain", "eye", "note", "feather", "blade", "claw", "shield", "crown",
	"rune", "bubble", "hourglass", "wisp", "ray", "fang", "cube"]

static func data() -> Dictionary:
	if _data.is_empty():
		var f = FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
				# each look knows whose it is, so PaintedFx can find that keyword's or effect's own painting
				for k in _data.get("keywords", {}):
					_data["keywords"][k]["id"] = k
				for k in _data.get("effects", {}):
					_data["effects"][k]["fx"] = k
		if _data.is_empty():
			_data = {"keywords": {}, "effects": {}, "effect_of": {}}
	return _data

static func duration() -> float:
	return DURATION

# A keyword's look: from the file, by full id, then by the id without its pack; else made up from the id.
static func recipe(kw) -> Dictionary:
	var id = str(kw)
	var kws = data().get("keywords", {})
	if kws.has(id):
		return kws[id]
	return derived(id)

# A look for an id the file does not know (a studio keyword): stable, from its hash.
static func derived(id) -> Dictionary:
	var h = hash(str(id))
	var hue = float(abs(h) % 360) / 360.0
	var col = Color.from_hsv(hue, 0.6, 1.0)
	var glow = Color.from_hsv(fmod(hue + 0.06, 1.0), 0.4, 1.0)
	return {"motion": FALLBACK_MOTIONS[abs(h) % FALLBACK_MOTIONS.size()],
		"shape": FALLBACK_SHAPES[abs(h >> 5) % FALLBACK_SHAPES.size()],
		"col": [col.r, col.g, col.b], "col2": [glow.r, glow.g, glow.b], "n": 7 + abs(h >> 9) % 6, "dir": 1 if (h >> 3) % 2 == 0 else -1}

# The look of a card's own ability, by the first thing it does (op), e.g. "damage", "draw", "summon".
static func effect_recipe(op) -> Dictionary:
	var d = data()
	var kind = str(d.get("effect_of", {}).get(str(op), "other"))
	return d.get("effects", {}).get(kind, d.get("effects", {}).get("other", derived("effect:" + str(op))))

static func effect_kind(op) -> String:
	return str(data().get("effect_of", {}).get(str(op), "other"))

static func is_bad(kw) -> bool:
	return bool(recipe(kw).get("bad", false))

static func colour(r, key = "col") -> Color:
	var c = r.get(key, [1, 1, 1])
	return Color(float(c[0]), float(c[1]), float(c[2]))

static func _local(layer, global_pos) -> Vector2:
	return global_pos - layer.get_global_rect().position

# Draws a recipe over a card (rect is the card's global rect). mul scales it (a small back-row card, a big lane card).
# shift: off the card's middle, for several at once (side by side instead of on top of each other).
# follow: the card's widget, when it may still be moving into place (a unit landing): the sigil keeps to it.
static func play(layer, rect, r, at, mul = 1.0, reverse = false, follow = null, shift = Vector2.ZERO) -> Variant:
	if not is_instance_valid(layer) or rect.size == Vector2.ZERO or r.is_empty():
		return null
	Painted.keyword_underlay(layer, rect.get_center() + shift, r, max(0.0, at), rect.size.x * clamp(mul, 0.5, 2.0), reverse)
	var s = make(r, rect.size * clamp(mul, 0.5, 2.0), reverse)
	s.position = _local(layer, rect.get_center() + shift) - s.size / 2
	s.follow = follow
	s.shift = shift
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = s.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	t.tween_interval(max(0.0, at))
	t.tween_property(s, "modulate:a", 1.0, 0.04)
	t.tween_property(s, "t", 1.0, DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(s.queue_free)
	return s

# One sigil, not yet placed or moving (tools/keyword_sigil_sheet.gd sets its t by hand).
static func make(r, card, reverse = false) -> Control:
	var s = Sigil.new()
	s.motion = str(r.get("motion", "burst"))
	s.shape = str(r.get("shape", "spark"))
	s.col = colour(r)
	s.col2 = colour(r, "col2")
	s.n = clampi(int(r.get("n", 8)), 4, 14)
	s.dir = 1.0 if int(r.get("dir", 1)) >= 0 else -1.0
	s.reverse = reverse
	s.glow = flashes
	s.card = card
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = card * 2.2 + Vector2(40, 40)
	s.z_index = 5
	return s

class Sigil extends Control:
	var motion = "burst"
	var shape = "spark"
	var col = Color.WHITE
	var col2 = Color.WHITE
	var n = 8
	var dir = 1.0
	var reverse = false
	var glow = true
	var card = Vector2(100, 100)
	var follow = null
	var shift = Vector2.ZERO
	var t = 0.0:
		set(v):
			t = v
			if follow != null and is_instance_valid(follow) and follow.is_inside_tree() and get_parent() is Control:
				position = follow.get_global_rect().get_center() + shift - get_parent().get_global_rect().position - size / 2
			queue_redraw()

	func _draw():
		var k = 1.0 - t if reverse else t
		var c = size / 2
		var w = card.x
		var h = card.y
		var R = max(w, h) * 0.55
		var fade = clamp((1.0 - t) * 2.2, 0.0, 1.0)   # full strength for the first half, then it fades
		var piece = clamp(min(w, h) * 0.17, 9.0, 26.0)
		if glow:
			# a soft glow in the keyword's colour (three faint discs, so the card shows through)
			for i in range(3):
				draw_circle(c, R * (0.45 + 0.25 * i) * (0.8 + 0.4 * t), Color(col2, 0.06 * fade))
		match motion:
			"pillar":
				# a beam of light up through the card
				var bw = w * 0.32 * (1.0 - abs(k - 0.4))
				draw_rect(Rect2(c.x - bw / 2, c.y - h * 1.1, bw, h * 1.6), Color(col2, 0.22 * fade))
			"halo":
				draw_arc(c + Vector2(0, -h * 0.55), w * 0.42, 0, TAU, 40, Color(col, 0.5 * fade), 2.0, true)
			"ring", "bloom":
				draw_arc(c, R * (0.4 + 0.7 * k), 0, TAU, 48, Color(col, 0.6 * fade), 2.0 + 3.0 * fade, true)
			"pulse":
				_shape(c, piece * (2.4 + 2.5 * k), 0.0, Color(col, 0.55 * fade))
			"zigzag":
				var pts = PackedVector2Array()
				for i in range(7):
					var y = c.y + h * 0.7 - (h * 1.5) * i / 6.0
					pts.append(Vector2(c.x + (w * 0.22 if i % 2 else -w * 0.22), y))
				var shown = int(clamp(k * 1.6, 0.0, 1.0) * 6) + 1
				if shown >= 2:
					draw_polyline(pts.slice(0, shown), Color(col, 0.8 * fade), 3.0, true)
		for i in range(n):
			var f = float(i) / max(1, n - 1)
			var a0 = TAU * float(i) / n + dir * 0.3
			var p = c
			var rot = 0.0
			var sz = piece
			var alpha = fade
			match motion:
				"burst":
					p = c + Vector2.from_angle(a0) * R * (0.15 + 1.0 * _out(k))
					rot = a0
				"implode":
					p = c + Vector2.from_angle(a0) * R * 1.3 * (1.0 - _out(k))
					rot = a0 + PI
					alpha = min(1.0, k * 3.0) * (1.0 - max(0.0, k - 0.85) * 6.0)
				"rise":
					var lag = f * 0.35
					var kk = clamp((k - lag) / (1.0 - lag + 0.0001), 0.0, 1.0)
					p = Vector2(c.x + (fposmod(f * 2.7, 1.0) - 0.5) * w * 0.8 + sin(kk * 7.0 + i) * 6.0, c.y + h * 0.5 - kk * h * 1.25)
					rot = -PI / 2
					alpha = (1.0 - kk) if kk > 0.0 else 0.0
				"rain":
					var lag = fposmod(f * 1.7, 1.0) * 0.4
					var kk = clamp((k - lag) / 0.6, 0.0, 1.0)
					p = Vector2(c.x + (fposmod(f * 2.3, 1.0) - 0.5) * w * 0.9, c.y - h * 0.9 + kk * h * 1.1)
					rot = PI / 2
					alpha = 1.0 - max(0.0, kk - 0.7) * 3.3 if kk > 0.0 else 0.0
				"orbit":
					var a = a0 + dir * k * TAU * 0.9
					p = c + Vector2(cos(a) * w * 0.62, sin(a) * h * 0.62)
					rot = a + dir * PI / 2
				"spiral":
					var a = a0 + dir * k * TAU * 1.2
					p = c + Vector2.from_angle(a) * R * (0.15 + 1.0 * k)
					rot = a
				"fountain":
					# thrown up one after another, each its own height, then falling back
					var spread = (fposmod(f * 2.3, 1.0) - 0.5) * 2.0
					var lag = fposmod(f * 1.7, 1.0) * 0.35
					var kk = clamp((k - lag) / (1.0 - lag), 0.0, 1.0)
					var up = 1.3 + 0.7 * fposmod(f * 3.3, 1.0)
					p = c + Vector2(spread * R * 1.1 * kk, -R * up * kk + R * (up + 0.4) * kk * kk)
					rot = atan2(-up + 2.0 * (up + 0.4) * kk, spread * 1.1)
					alpha = fade if kk > 0.0 else 0.0
				"ring":
					p = c + Vector2.from_angle(a0) * R * (0.4 + 0.7 * k)
					rot = a0
				"sweep":
					var s = clamp(k * 1.5 - f * 0.5, 0.0, 1.0)
					var a = lerp(-2.4, -0.2, s) if dir > 0 else lerp(-0.74, -2.94, s)
					p = c + Vector2(0, h * 0.3) + Vector2.from_angle(a) * R * 1.05
					rot = a + dir * PI / 2
					alpha = fade if s > 0.0 else 0.0
				"pillar":
					var lag = fposmod(f * 1.3, 1.0) * 0.5
					var kk = clamp((k - lag) / 0.5, 0.0, 1.0)
					p = Vector2(c.x + (fposmod(f * 3.1, 1.0) - 0.5) * w * 0.32, c.y + h * 0.6 - kk * h * 1.6)
					rot = -PI / 2
					alpha = sin(kk * PI)
				"cross":
					var d = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)][i % 4].normalized()
					p = c + d * R * (0.1 + (1.0 + 0.25 * (i / 4)) * _out(k))
					rot = d.angle()
				"wave":
					var x = fposmod(f + k * 0.9, 1.0)
					p = Vector2(c.x - w * 0.7 + x * w * 1.4, c.y + sin(x * TAU * 1.5 + k * 6.0) * h * 0.3)
					rot = cos(x * TAU * 1.5 + k * 6.0) * 0.8
					alpha = fade * sin(x * PI)
				"pulse":
					p = c + Vector2.from_angle(a0 + k * dir) * R * 0.95
					rot = a0
					sz = piece * (0.6 + 0.6 * sin(k * PI))
				"swarm":
					p = c + Vector2(sin(k * 7.0 + i * 1.7) * w * 0.55, cos(k * 5.3 + i * 2.3) * h * 0.5)
					rot = k * 6.0 + i
				"drip":
					var lag = fposmod(f * 1.9, 1.0) * 0.45
					var kk = clamp((k - lag) / 0.55, 0.0, 1.0)
					p = Vector2(c.x + (fposmod(f * 2.7, 1.0) - 0.5) * w * 0.85, c.y - h * 0.45 + kk * kk * h * 1.2)
					rot = PI / 2
					alpha = (1.0 - kk * 0.8) if kk > 0.0 else 0.0
				"halo":
					var a = a0 + dir * k * TAU * 0.6
					p = c + Vector2(0, -h * 0.55) + Vector2(cos(a) * w * 0.42, sin(a) * h * 0.1)
					rot = a
					sz = piece * (0.75 + 0.35 * sin(a))
				"zigzag":
					var j = i % 7
					var y = c.y + h * 0.7 - (h * 1.5) * j / 6.0
					p = Vector2(c.x + (w * 0.22 if j % 2 else -w * 0.22), y)
					alpha = fade if k * 1.6 >= j / 6.0 else 0.0
					rot = -PI / 2
				"bloom":
					var open = _back(k)
					p = c + Vector2.from_angle(a0) * R * 0.6 * open
					rot = a0
					sz = piece * (0.6 + 0.9 * open)
			if alpha <= 0.01:
				continue
			_shape(p, sz, rot, Color(col, clamp(alpha, 0.0, 1.0)))

	static func _out(x):
		return 1.0 - (1.0 - x) * (1.0 - x)

	static func _back(x):
		var s = 1.7
		var y = x - 1.0
		return 1.0 + y * y * ((s + 1.0) * y + s)

	# One piece: a small drawn shape centred on p, about s across, turned by rot.
	func _shape(p, s, rot, color):
		var hi = Color(color.lightened(0.45), color.a)
		var x = Transform2D(rot, p)
		match shape:
			"spark":
				_poly(x, [Vector2(-s, 0), Vector2(0, -s * 0.18), Vector2(s, 0), Vector2(0, s * 0.18)], color)
				_poly(x, [Vector2(0, -s * 0.6), Vector2(s * 0.12, 0), Vector2(0, s * 0.6), Vector2(-s * 0.12, 0)], hi)
			"star":
				var pts = []
				for i in range(10):
					pts.append(Vector2.from_angle(-PI / 2 + i * PI / 5) * (s * 0.6 if i % 2 == 0 else s * 0.25))
				_poly(Transform2D(rot * 0.3, p), pts, color)
			"diamond":
				_poly(x, [Vector2(-s * 0.5, 0), Vector2(0, -s * 0.32), Vector2(s * 0.5, 0), Vector2(0, s * 0.32)], color)
				_poly(x, [Vector2(-s * 0.2, 0), Vector2(0, -s * 0.14), Vector2(s * 0.2, 0), Vector2(0, s * 0.14)], hi)
			"shard":
				_poly(x, [Vector2(s * 0.7, 0), Vector2(-s * 0.4, -s * 0.2), Vector2(-s * 0.25, s * 0.18)], color)
			"flame":
				var y = Transform2D(0.0, p)
				_poly(y, [Vector2(0, -s * 0.75), Vector2(s * 0.35, -s * 0.1), Vector2(s * 0.3, s * 0.3), Vector2(0, s * 0.45),
					Vector2(-s * 0.3, s * 0.3), Vector2(-s * 0.35, -s * 0.1)], color)
				_poly(y, [Vector2(0, -s * 0.3), Vector2(s * 0.15, s * 0.1), Vector2(0, s * 0.3), Vector2(-s * 0.15, s * 0.1)], hi)
			"drop":
				var y = Transform2D(0.0, p)
				draw_circle(p + Vector2(0, s * 0.15), s * 0.3, color)
				_poly(y, [Vector2(0, -s * 0.55), Vector2(s * 0.29, s * 0.08), Vector2(-s * 0.29, s * 0.08)], color)
				draw_circle(p + Vector2(-s * 0.1, s * 0.08), s * 0.08, hi)
			"leaf", "petal":
				var l = s * (0.6 if shape == "leaf" else 0.42)
				var pts = []
				for i in range(9):
					var a = PI * i / 8.0
					pts.append(Vector2(-l + 2.0 * l * i / 8.0, -sin(a) * l * 0.45))
				for i in range(9):
					var a = PI * i / 8.0
					pts.append(Vector2(l - 2.0 * l * i / 8.0, sin(a) * l * 0.45))
				_poly(x, pts, color if shape == "leaf" else hi)
				if shape == "leaf":
					draw_line(x * Vector2(-l, 0), x * Vector2(l, 0), Color(0.1, 0.2, 0.1, color.a * 0.6), 1.0, true)
			"crescent":
				var pts = []
				# the outer edge is a half circle, the inner edge a flatter curve bulging the same way
				for i in range(13):
					pts.append(Vector2.from_angle(PI * 0.5 + PI * i / 12.0) * s * 0.5)
				for i in range(1, 12):
					var a = PI * 1.5 - PI * i / 12.0
					pts.append(Vector2(cos(a) * s * 0.22, sin(a) * s * 0.5))
				_poly(Transform2D(rot * 0.2, p), pts, color)
			"bolt":
				var pts = [Vector2(-s * 0.6, -s * 0.1), Vector2(-s * 0.05, -s * 0.25), Vector2(0, -s * 0.05), Vector2(s * 0.6, s * 0.1),
					Vector2(s * 0.05, s * 0.25), Vector2(0, s * 0.05)]
				_poly(x, pts, color)
			"swirl":
				var pts = PackedVector2Array()
				for i in range(14):
					pts.append(x * (Vector2.from_angle(i * 0.55) * s * (0.08 + 0.042 * i)))
				draw_polyline(pts, color, 2.0, true)
			"coin":
				draw_circle(p, s * 0.4, color)
				draw_arc(p, s * 0.28, 0, TAU, 16, Color(color.darkened(0.35), color.a), 1.5, true)
				draw_circle(p + Vector2(-s * 0.12, -s * 0.12), s * 0.08, hi)
			"gear":
				var pts = []
				for i in range(16):
					var rr = s * (0.5 if i % 2 == 0 else 0.36)
					pts.append(Vector2.from_angle(i * TAU / 16.0) * rr)
				_poly(Transform2D(rot, p), pts, color)
				draw_circle(p, s * 0.14, Color(0.05, 0.05, 0.08, color.a))
			"card":
				var y = Transform2D(rot * 0.25, p)
				_poly(y, [Vector2(-s * 0.3, -s * 0.42), Vector2(s * 0.3, -s * 0.42), Vector2(s * 0.3, s * 0.42), Vector2(-s * 0.3, s * 0.42)], color)
				_poly(y, [Vector2(-s * 0.2, -s * 0.3), Vector2(s * 0.2, -s * 0.3), Vector2(s * 0.2, s * 0.05), Vector2(-s * 0.2, s * 0.05)], hi)
			"heart":
				var pts = []
				for i in range(20):
					var a = TAU * i / 20.0
					pts.append(Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * s * 0.032)
				_poly(Transform2D(0.0, p), pts, color)
			"chain":
				var y = Transform2D(rot, p)
				_ring(y, Vector2(-s * 0.2, 0), s * 0.26, s * 0.16, color)
				_ring(y, Vector2(s * 0.2, 0), s * 0.26, s * 0.16, hi)
			"eye":
				var y = Transform2D(0.0, p)
				var pts = []
				for i in range(9):
					pts.append(Vector2(-s * 0.55 + s * 1.1 * i / 8.0, -sin(PI * i / 8.0) * s * 0.3))
				for i in range(9):
					pts.append(Vector2(s * 0.55 - s * 1.1 * i / 8.0, sin(PI * i / 8.0) * s * 0.3))
				_poly(y, pts, color)
				draw_circle(p, s * 0.17, Color(0.05, 0.05, 0.1, color.a))
				draw_circle(p + Vector2(-s * 0.05, -s * 0.05), s * 0.05, hi)
			"note":
				draw_circle(p + Vector2(-s * 0.15, s * 0.25), s * 0.18, color)
				draw_line(p + Vector2(0.0, s * 0.25), p + Vector2(0.0, -s * 0.45), color, 2.0, true)
				draw_line(p + Vector2(0.0, -s * 0.45), p + Vector2(s * 0.3, -s * 0.25), color, 2.0, true)
			"feather":
				draw_line(x * Vector2(-s * 0.55, 0), x * Vector2(s * 0.55, 0), hi, 1.5, true)
				for i in range(6):
					var u = -s * 0.4 + s * 0.16 * i
					draw_line(x * Vector2(u, 0), x * Vector2(u - s * 0.15, -s * 0.22), color, 1.5, true)
					draw_line(x * Vector2(u, 0), x * Vector2(u - s * 0.15, s * 0.22), color, 1.5, true)
			"blade":
				_poly(x, [Vector2(s * 0.75, 0), Vector2(-s * 0.3, -s * 0.09), Vector2(-s * 0.3, s * 0.09)], hi)
				_poly(x, [Vector2(-s * 0.3, -s * 0.22), Vector2(-s * 0.24, -s * 0.22), Vector2(-s * 0.24, s * 0.22), Vector2(-s * 0.3, s * 0.22)], color)
			"claw":
				for i in range(3):
					var o = (i - 1) * s * 0.22
					var pts = PackedVector2Array()
					for j in range(6):
						var u = j / 5.0
						pts.append(x * Vector2(-s * 0.5 + s * u, o + sin(u * PI) * s * 0.12))
					draw_polyline(pts, color, 2.5 - abs(i - 1) * 0.8, true)
			"shield":
				_poly(Transform2D(0.0, p), [Vector2(-s * 0.4, -s * 0.4), Vector2(s * 0.4, -s * 0.4), Vector2(s * 0.36, s * 0.1),
					Vector2(0, s * 0.5), Vector2(-s * 0.36, s * 0.1)], color)
				_poly(Transform2D(0.0, p), [Vector2(-s * 0.06, -s * 0.3), Vector2(s * 0.06, -s * 0.3), Vector2(s * 0.06, s * 0.3), Vector2(-s * 0.06, s * 0.3)], hi)
			"crown":
				_poly(Transform2D(0.0, p), [Vector2(-s * 0.45, s * 0.25), Vector2(-s * 0.45, -s * 0.2), Vector2(-s * 0.22, s * 0.0),
					Vector2(0, -s * 0.35), Vector2(s * 0.22, 0.0), Vector2(s * 0.45, -s * 0.2), Vector2(s * 0.45, s * 0.25)], color)
				draw_circle(p + Vector2(0, -s * 0.35), s * 0.07, hi)
			"rune":
				var y = Transform2D(rot * 0.5 + PI / 4, p)
				var sq = [Vector2(-s * 0.35, -s * 0.35), Vector2(s * 0.35, -s * 0.35), Vector2(s * 0.35, s * 0.35), Vector2(-s * 0.35, s * 0.35)]
				var pts = PackedVector2Array()
				for q in sq:
					pts.append(y * q)
				pts.append(pts[0])
				draw_polyline(pts, color, 2.0, true)
				draw_line(y * Vector2(-s * 0.2, 0), y * Vector2(s * 0.2, 0), hi, 2.0, true)
			"bubble":
				draw_arc(p, s * 0.4, 0, TAU, 20, color, 2.0, true)
				draw_circle(p + Vector2(-s * 0.13, -s * 0.13), s * 0.09, hi)
			"hourglass":
				var y = Transform2D(rot * 0.3, p)
				_poly(y, [Vector2(-s * 0.3, -s * 0.45), Vector2(s * 0.3, -s * 0.45), Vector2(0, 0)], color)
				_poly(y, [Vector2(-s * 0.3, s * 0.45), Vector2(s * 0.3, s * 0.45), Vector2(0, 0)], hi)
			"wisp":
				for i in range(4):
					draw_circle(x * Vector2(-s * 0.14 * i, 0), s * (0.32 - 0.07 * i), Color(color, color.a * (1.0 - 0.22 * i)))
			"ray":
				_poly(x, [Vector2(-s * 0.7, 0), Vector2(0, -s * 0.1), Vector2(s * 0.7, 0), Vector2(0, s * 0.1)], color)
			"fang":
				_poly(x, [Vector2(-s * 0.35, -s * 0.25), Vector2(s * 0.5, 0.0), Vector2(-s * 0.35, s * 0.25), Vector2(-s * 0.15, 0.0)], color)
			"cube":
				var y = Transform2D(rot * 0.4, p)
				var e = s * 0.32
				_poly(y, [Vector2(0, -e), Vector2(e, -e * 0.5), Vector2(0, 0), Vector2(-e, -e * 0.5)], hi)
				_poly(y, [Vector2(-e, -e * 0.5), Vector2(0, 0), Vector2(0, e), Vector2(-e, e * 0.5)], color)
				_poly(y, [Vector2(e, -e * 0.5), Vector2(e, e * 0.5), Vector2(0, e), Vector2(0, 0)], Color(color.darkened(0.3), color.a))
			_:
				draw_circle(p, s * 0.3, color)

	func _poly(x, pts, color):
		var out = PackedVector2Array()
		for q in pts:
			out.append(x * q)
		if out.size() >= 3:
			draw_colored_polygon(out, color)

	func _ring(x, at, rx, ry, color):
		var pts = PackedVector2Array()
		for i in range(17):
			var a = TAU * i / 16.0
			pts.append(x * (at + Vector2(cos(a) * rx, sin(a) * ry)))
		draw_polyline(pts, color, 2.0, true)
