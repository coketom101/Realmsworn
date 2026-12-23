extends Control
# A side's hero on the battle screen (2026-12-22, UI overhaul part 4): the painting of whoever leads it, with its name
# plate along the top and its Nexus gem and health over the bottom. Yours follows your champion's level: once it has
# levelled on the board, the levelled painting shows. The rim lights while it is that side's move.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const ROUND = 14.0
const PLATE_H = 26.0       # the painting starts under the name plate, so no head hides behind it
const WIDE_FROM = 0.3       # and in a low, wide panel this far to the right, clear of the gem
const FACE_UP = 0.05       # a little room over the head
const FACE_ASPECT = 1.7    # the band of the picture the art focus looks for: where the face is
var art_file = ""
var tint = Color.WHITE
var lit = false
var away = false   # mirrored: the enemy looks towards you
# how the hero takes the fight (drama/portraits.gd moves these)
var wear = 0.0          # 0 fresh .. 1 beaten: the painting darkens and bleeds red at its edges, and its glass cracks
var lean = Vector2.ZERO # the painting pushed aside inside its frame, in parts of the panel
var swell = 0.0         # and grown (0.1: a tenth bigger); any lean or turn needs some, or its edge would show
var turn = 0.0          # and turned, in radians
var flush = Color.WHITE # its light: red as it is hurt, gold as it gloats

func setup(path: String, side_tint: Color, acting: bool, mirrored: bool):
	art_file = path
	tint = side_tint
	lit = acting
	away = mirrored
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false
	resized.connect(queue_redraw)
	return self

# The Nexus gem over the painting's foot, and the plate across its top.
func dress(orb: Control, plate: Control):
	add_child(orb)
	orb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	orb.offset_top = -orb.custom_minimum_size.y - 2.0
	orb.offset_bottom = -2.0
	orb.offset_left = 0.0
	orb.offset_right = orb.custom_minimum_size.x
	if plate != null:
		if plate.get_parent() != self:
			add_child(plate)
		plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)

# Whose painting a side shows: its champion on the board (as it has levelled), else the card that leads its deck, the
# one the VS page showed: its first champion, or its biggest unit.
static func face(game, side: int, lead: String) -> String:
	for u in game.players[side]["board"]:
		var c = game.db.cards.get(game.db.base_of(str(u["card"])), {})
		if c.get("champion", false) and (lead == "" or same_champion(game.db, str(u["card"]), lead)):
			return game.db.base_of(str(u["card"]))
	return lead

static func same_champion(db, a: String, b: String) -> bool:
	return db.champion_root(db.base_of(a)) == db.champion_root(db.base_of(b))

static func lead_of(db, cards: Array) -> String:
	var best = ""
	for id in cards:
		var base = db.base_of(str(id))
		var c = db.cards.get(base, {})
		if c.get("champion", false):
			return base
		if c.get("type", "") == "unit" and (best == "" or [int(c.get("cost", 0)), base] > [int(db.cards[best].get("cost", 0)), best]):
			best = base
	return best

# Where in the picture (its pixels, from the top) the head begins, as the art focus judges it.
static func face_top(path: String, tex) -> float:
	var ts = tex.get_size()
	return max(0.0, CardWidget.art_focus(path, tex, FACE_ASPECT) * max(0.0, ts.y - ts.x / FACE_ASPECT) - ts.y * FACE_UP)

func _outline(r: Rect2, rad: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for k in range(4):
		var c = [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad), Vector2(r.position.x + rad, r.end.y - rad)][k]
		for i in range(5):
			var a = PI + k * PI / 2.0 + i * PI / 8.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts

const FOOT = 128.0   # how much of the panel melts into dark for the gem and its number
const DEEP = 0.12     # and how much of the picture's light is left there

# The part of the panel `pts` inside `room`, painted with `tex` (or plain `col`), darkening towards the foot. One layer:
# the dark is in the corners' colours, not a second see-through piece on top.
func _piece(pts: PackedVector2Array, room: Rect2, col: Color, tex = null, uv_of = null):
	var y0 = max(0.0, size.y - FOOT)
	var y1 = size.y - ROUND
	if tex != null:
		col = col * flush * Color(1.0 - 0.2 * wear, 1.0 - 0.42 * wear, 1.0 - 0.42 * wear)
	for band in [Vector2(0, y0), Vector2(y0, y1), Vector2(y1, size.y)]:
		var box = Rect2(room.position.x, max(band.x, room.position.y), room.size.x, 0)
		box.end.y = min(band.y, room.end.y)
		if box.size.y <= 0.0 or box.size.x <= 0.0:
			continue
		var frame = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		for part in Geometry2D.intersect_polygons(pts, frame):
			var cols = PackedColorArray()
			var uv = PackedVector2Array()
			for p in part:
				var k = lerpf(1.0, DEEP, clampf((p.y - y0) / max(1.0, y1 - y0), 0.0, 1.0))
				cols.append(Color(col.r * k, col.g * k, col.b * k, 1.0))
				if tex != null:
					uv.append(uv_of.call(p))
			draw_polygon(part, cols, uv, tex)

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	if r.size.x < 8 or r.size.y < 8:
		return
	var pts = _outline(r, ROUND)
	var tex = CardWidget.texture_for(self, art_file, size.x * 1.3) if art_file != "" else null
	var ground = Color(tint.darkened(0.75), 1.0)
	if tex == null:
		_piece(pts, r, ground)
	else:
		var room = Rect2(0, PLATE_H, size.x, size.y - PLATE_H)
		var wide = room.size.x > room.size.y * 1.3   # a low, wide panel: the painting stands right of the gem
		if wide:
			room.position.x = size.x * WIDE_FROM
			room.size.x -= room.position.x
			_piece(pts, Rect2(0, PLATE_H, room.position.x, room.size.y), ground)
		_piece(pts, Rect2(0, 0, size.x, PLATE_H), ground)   # no pixel is painted twice: the ground only beside the painting
		var ts = tex.get_size()
		var k = max(room.size.x / ts.x, room.size.y / ts.y)
		var src = Rect2(Vector2.ZERO, room.size / k)
		src.position = Vector2((ts.x - src.size.x) * 0.5, clampf(face_top(art_file, tex), 0.0, ts.y - src.size.y))
		_piece(pts, room, Color.WHITE, tex, func(p):
			var q = ((p - room.position) / room.size - Vector2(0.5, 0.5) - lean) / (1.0 + swell)
			q = Vector2(q.x * room.size.x, q.y * room.size.y).rotated(-turn) / room.size + Vector2(0.5, 0.5)
			return (src.position + src.size * Vector2(1.0 - q.x if away else q.x, q.y)) / ts)
		if wide:   # its left edge comes out of the ground
			var fade = Rect2(room.position, Vector2(room.size.x * 0.45, room.size.y - 1.0))
			var base = Color(ground.r * 0.5, ground.g * 0.5, ground.b * 0.5, 1.0)
			var none = Color(base, 0.0)
			draw_polygon(PackedVector2Array([fade.position, Vector2(fade.end.x, fade.position.y), fade.end, Vector2(fade.position.x, fade.end.y)]), PackedColorArray([ground, Color(ground, 0.0), none, base]))
		if wear > 0.0:
			_worn(room)
	pts.append(pts[0])
	if lit:
		draw_polyline(pts, Color(tint, 0.28), 8.0, true)
		draw_polyline(pts, tint.lightened(0.35), 2.5, true)
	else:
		draw_polyline(pts, Color(tint.lerp(Color("#8a93b8"), 0.6), 0.55), 1.5, true)

# The marks of the fight on the painting: red light closing in from its edges, and cracks in the glass over it that
# grow from the corners with every blow. The same hero cracks the same way.
func _worn(room: Rect2):
	var red = Color(0.75, 0.03, 0.02, 0.5 * wear)
	var none = Color(red, 0.0)
	var w = room.size.x * (0.16 + 0.2 * wear)
	for left in [true, false]:
		var x0 = room.position.x + 1.0 if left else room.end.x - 1.0
		var x1 = x0 + (w if left else -w)
		var y1 = room.end.y - ROUND
		draw_polygon(PackedVector2Array([Vector2(x0, room.position.y), Vector2(x1, room.position.y), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([red, none, none, red]))
	room.size.y = max(20.0, room.size.y - FOOT * 0.75)   # the glass over the number stays whole: cracks there read as a scribble
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(art_file)
	for i in range(CRACKS):
		var from = float(i) / CRACKS   # the first ones are there after a light beating
		var grown = clampf((wear - from) / (1.0 - from) * 1.6, 0.0, 1.0) if wear > from else 0.0
		var side = i % 2 == 0
		var at = Vector2(room.position.x if side else room.end.x, room.position.y + room.size.y * rng.randf_range(0.08, 0.72))
		var dir = Vector2(1.0 if side else -1.0, rng.randf_range(-0.7, 0.9)).normalized()
		_crack(at, dir, room.size.x * 0.4 * grown, rng, 2.0, room)

const CRACKS = 6
func _crack(at: Vector2, dir: Vector2, length: float, rng, wide: float, room: Rect2):
	var line = PackedVector2Array([at])
	var steps = 6
	var forks = []
	for i in range(steps):
		dir = dir.rotated(rng.randf_range(-0.6, 0.6))
		var fork = rng.randf() < 0.45
		at = (at + dir * length / steps).clamp(room.position, room.end)
		line.append(at)
		if fork and wide > 1.2:
			forks.append([at, dir.rotated(0.9 if rng.randf() < 0.5 else -0.9)])
	if length < 4.0:
		return
	draw_polyline(line, Color(0, 0, 0, 0.45), wide + 1.2)
	draw_polyline(line, Color(1.0, 0.92, 0.86, 0.45), max(1.0, wide * 0.4))
	for f in forks:
		_crack(f[0], f[1], length * 0.45, rng, wide * 0.55, room)
