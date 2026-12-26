extends Control
# A side's hero on the battle screen (2026-12-22, UI overhaul part 4): the painting of whoever leads it, with its name
# plate along the top and its Nexus gem and health over the bottom. Yours follows your champion's level: once it has
# levelled on the board, the levelled painting shows. The rim lights while it is that side's move.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Drama = preload("res://src/ui/drama/drama.gd")

const CUT = 12.0          # how much of each corner is cut away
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
# its painted faces (drama/faces.gd): {"happy": path, "hurt": path, "worried": path}, {} when it has none. "" is the
# champion's own painting.
var faces = {}
var mood = ""           # the face that shows,
var mood_was = ""       # the one it came from,
var blend = 1.0         # and how far the change is
var calm = ""           # the face it goes back to: worried near its end, happy when it is nearly won
var stir = 0.0          # seconds it has been breathing (fast when worried, a slow glow when winning)

# Two champions on one adventure (src/adventure/pair_run.gd): both look out of one panel, split by a slanted seam. The
# second one is a panel of its own over the first, painting only its half, so each has its own face and moves by itself.
var mate = null         # the second champion's panel
var half = -1           # -1 the whole panel, 0 the left part, 1 the right part

func pair_with(path: String) -> Control:
	mate = get_script().new().setup(path, tint, lit, away)
	mate.name = "HeroMate"
	mate.half = 1
	mate.wear = wear
	mate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	half = 0
	add_child(mate)
	mate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return mate

func setup(path: String, side_tint: Color, acting: bool, mirrored: bool):
	art_file = path
	tint = side_tint
	lit = acting
	away = mirrored
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false
	resized.connect(queue_redraw)
	return self

# Which faces it has, and the one it wears between two reactions.
func wear_faces(files: Dictionary, resting: String):
	faces = files
	settle(resting)

func settle(resting: String):
	calm = resting
	mood = _known(resting)
	mood_was = mood
	blend = 1.0
	set_process(calm != "" and Drama.on())
	queue_redraw()

# From now on it rests with this face; one it is making just now stays to its end.
func calm_down(resting: String):
	var at_rest = mood == _known(calm)
	calm = resting
	set_process(calm != "" and Drama.on())
	if at_rest and _known(calm) != mood and is_inside_tree():
		if _face_tween != null:
			_face_tween.kill()
		_face_tween = Drama.tween(self)
		_turn_to(_face_tween, calm, 0.3)

func _known(m: String) -> String:
	return m if faces.has(m) else ""

func _ready():
	set_process(calm != "" and Drama.on())

# Shows a face for `secs` (at the battle's speed), then the calm one again; 0: until the next one.
var _face_tween = null
func express(m: String, secs: float):
	if not is_inside_tree() or faces.is_empty():
		return
	if _face_tween != null:
		_face_tween.kill()
	_face_tween = Drama.tween(self)
	_turn_to(_face_tween, m, 0.07)
	if secs > 0.0:
		_face_tween.tween_interval(secs)
		_face_tween.tween_callback(func(): _change(calm))
		_face_tween.tween_method(_blend, 0.0, 1.0, 0.3)

func _turn_to(t: Tween, m: String, secs: float):
	_change(m)
	t.tween_method(_blend, 0.0, 1.0, secs)

func _change(m: String):
	m = _known(m)
	if m == mood:
		blend = 1.0
		mood_was = m
	else:
		mood_was = mood
		mood = m
		blend = 0.0

func _blend(k: float):
	if mood_was != mood:
		blend = k
		queue_redraw()

# Only a hero in danger or about to win moves by itself; every other one is drawn once.
const FRAME = 1.0 / 30.0
const SLOW = 1.0 / 12.0    # the glow of one about to win changes slowly
var _due = 0.0
func _process(delta):
	stir += delta
	_due -= delta
	if _due <= 0.0:
		_due = SLOW if calm != "worried" else FRAME if Drama.full() else FRAME * 1.5
		queue_redraw()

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

# The panel's shape: its corners are cut, as every plate's (plate.gd).
func _outline(r: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(0, cut), r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.end.y - cut)])

const FOOT = 128.0   # (half of a low panel) how much of the panel melts into dark for the gem and its number
const DEEP = 0.12     # and how much of the picture's light is left there

func _foot() -> float:
	return min(FOOT, size.y * 0.5)

# The part of the panel `pts` inside `room`, painted with `tex` (or plain `col`), darkening towards the foot. One layer:
# the dark is in the corners' colours, not a second see-through piece on top.
func _piece(pts: PackedVector2Array, room: Rect2, col: Color, tex = null, uv_of = null, clear := 1.0):
	var y0 = size.y - _foot()
	var y1 = size.y - CUT
	if tex != null:
		col = col * flush * _light() * Color(1.0 - 0.2 * wear, 1.0 - 0.42 * wear, 1.0 - 0.42 * wear)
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
				cols.append(Color(col.r * k, col.g * k, col.b * k, clear))
				if tex != null:
					uv.append(uv_of.call(p))
			draw_polygon(part, cols, uv, tex)

func _picture(m: String) -> Variant:
	var file = str(faces.get(m, "")) if m != "" else art_file
	return CardWidget.texture_for(self, file, size.x * 1.3) if file != "" else null

# Where the painting stands: under the plate, and in a low, wide panel right of the gem.
func _wide() -> bool:
	return size.x > (size.y - PLATE_H) * 1.3

func _room() -> Rect2:
	var room = Rect2(0, PLATE_H, size.x, size.y - PLATE_H)
	if _wide():
		room.position.x = size.x * WIDE_FROM
		room.size.x -= room.position.x
	if half >= 0:
		var lean_out = _slant()   # each reaches under the seam's far end
		var w = room.size.x * 0.5
		room = Rect2(room.position.x + (w - lean_out if half == 1 else 0.0), room.position.y, w + lean_out, room.size.y)
	return room

# How far the seam between two champions leans to each side of its middle.
func _slant() -> float:
	return min(12.0, size.x * 0.05)

func _seam() -> Array:
	var mid = size.x * (0.5 + WIDE_FROM * 0.5) if _wide() else size.x * 0.5
	var s = _slant()
	return [Vector2(mid + s, PLATE_H), Vector2(mid - s, size.y)]

# The part of the panel this champion paints.
func _my_part(pts: PackedVector2Array) -> PackedVector2Array:
	if half < 0:
		return pts
	var seam = _seam()
	var top = Vector2(seam[0].x + _slant() * 2.0 * PLATE_H / max(1.0, size.y - PLATE_H), 0)
	var x = 0.0 if half == 0 else size.x
	var parts = Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2(x, 0), top, seam[1], Vector2(x, size.y)]))
	return parts[0] if not parts.is_empty() else pts

# How it breathes: [bigger by, up by], and the light that comes and goes with it.
func _breath() -> Array:
	if not is_processing() or calm != "worried":
		return [0.0, 0.0]
	return [0.022 + 0.018 * sin(stir * TAU * 1.5), 0.006 * sin(stir * TAU * 1.5 + 0.8)]

func _light() -> Color:
	if not is_processing():
		return Color.WHITE
	if calm == "worried":
		return Color.WHITE.lerp(Color(1.12, 0.86, 0.84), 0.5 + 0.5 * sin(stir * TAU * 1.5))
	return Color.WHITE.lerp(Color(1.28, 1.2, 1.02), 0.5 + 0.5 * sin(stir * TAU * 0.45))

const FACE_TOP = 0.05      # the part of a painted face's picture left out over the head
const LOW = 190.0          # in a panel lower than this (phones) the gem would cover the face: it stands at the right,
const LOW_FACE = 0.78      # this wide, and higher up, so its eyes and mouth are clear of the gem and the number
const WIDE_FACE = 1.12     # and in a low, wide panel (a phone held upright) this much wider than it is tall

# The panel filled with one picture: the champion's painting (m = "") or one of its painted faces.
func _paint(pts: PackedVector2Array, tex, m: String, clear: float):
	var ground = Color(tint.darkened(0.75), 1.0)
	if tex == null:
		_piece(pts, Rect2(Vector2.ZERO, size), ground, null, null, clear)
		return
	var room = _room()
	var wide = _wide()
	var low = m != "" and size.y < LOW and half < 0
	if low:   # the whole head, not a strip of it
		var w = min(room.size.x, room.size.y * WIDE_FACE) if wide else room.size.x * LOW_FACE
		room.position.x = room.end.x - w
		room.size.x = w
		wide = true
	if wide:
		_piece(pts, Rect2(0, PLATE_H, room.position.x, room.size.y), ground, null, null, clear)
	_piece(pts, Rect2(0, 0, size.x, PLATE_H), ground, null, null, clear)   # no pixel is painted twice: the ground only beside the painting
	var ts = tex.get_size()
	var k = max(room.size.x / ts.x, room.size.y / ts.y)
	var src = Rect2(Vector2.ZERO, room.size / k)
	var top = ts.y * (0.09 if low else FACE_TOP) if m != "" else face_top(art_file, tex)
	src.position = Vector2((ts.x - src.size.x) * 0.5, clampf(top, 0.0, ts.y - src.size.y))
	var air = _breath()
	_piece(pts, room, Color.WHITE, tex, func(p):
		var q = ((p - room.position) / room.size - Vector2(0.5, 0.5) - lean - Vector2(0, air[1])) / (1.0 + swell + air[0])
		q = Vector2(q.x * room.size.x, q.y * room.size.y).rotated(-turn) / room.size + Vector2(0.5, 0.5)
		return (src.position + src.size * Vector2(1.0 - q.x if away else q.x, q.y)) / ts, clear)
	if wide and half != 1:   # its left edge comes out of the ground
		var x0 = room.position.x
		var x1 = x0 + room.size.x * (0.3 if low else 0.45)
		var foot = Color(ground.r * DEEP, ground.g * DEEP, ground.b * DEEP, clear)
		var mid = size.y - _foot()   # as the ground beside it darkens (_piece)
		for q in [[room.position.y, mid, ground, ground], [mid, size.y - CUT, ground, foot], [size.y - CUT, size.y - 1.0, foot, foot]]:
			draw_polygon(PackedVector2Array([Vector2(x0, q[0]), Vector2(x1, q[0]), Vector2(x1, q[1]), Vector2(x0, q[1])]),
				PackedColorArray([Color(q[2], clear), Color(q[2], 0.0), Color(q[3], 0.0), Color(q[3], clear)]))

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	if r.size.x < 8 or r.size.y < 8:
		return
	var whole = _outline(r, CUT)
	var pts = _my_part(whole)
	var under = _picture(mood_was) if blend < 1.0 else null
	var tex = _picture(mood)
	if tex == null and mood != "":
		tex = _picture("")   # still being read from the disk
		_paint(pts, tex, "", 1.0)
	else:
		if blend < 1.0:
			_paint(pts, under, mood_was, 1.0)
		_paint(pts, tex, mood, blend)
	for m in faces:          # ready before the first blow
		_picture(m)
	if tex != null and wear > 0.0:
		_worn(_room())
	if mate != null:
		return   # (the rim runs round both: the second one, on top, draws it)
	if half == 1:
		var seam = _seam()
		draw_line(seam[0], seam[1], Color(0, 0, 0, 0.6), 5.0, true)
		draw_line(seam[0], seam[1], Color(UITheme.GOLD, 0.8), 1.8, true)
	whole.append(whole[0])
	if lit:
		draw_polyline(whole, Color(tint, 0.28), 8.0, true)
		draw_polyline(whole, tint.lightened(0.35), 2.5, true)
	else:
		var rim = tint.lerp(Color("#8a93b8"), 0.6)   # brighter along the cut corners, as the metal of every plate
		var cols = PackedColorArray()
		for i in range(whole.size()):
			cols.append(Color(rim.lightened(0.25), 0.85) if i % 2 == 0 else Color(rim, 0.7))
		draw_polyline_colors(whole, cols, 1.5, true)

# The marks of the fight on the painting: red light closing in from its edges, and cracks in the glass over it that
# grow from the corners with every blow. The same hero cracks the same way.
func _worn(room: Rect2):
	var red = Color(0.75, 0.03, 0.02, (0.5 if mood == "" else 0.3) * wear)
	var none = Color(red, 0.0)
	var w = room.size.x * (0.16 + 0.2 * wear)
	for left in [true, false]:
		var x0 = room.position.x + 1.0 if left else room.end.x - 1.0
		var x1 = x0 + (w if left else -w)
		var y1 = room.end.y - CUT
		draw_polygon(PackedVector2Array([Vector2(x0, room.position.y), Vector2(x1, room.position.y), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([red, none, none, red]))
	if mood != "" and size.y < LOW:
		return   # no cracks across a small face
	room.size.y = max(20.0, room.size.y - _foot() * 0.75)   # the glass over the number stays whole: cracks there read as a scribble
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(art_file)
	for i in range(CRACKS):
		var from = float(i) / CRACKS   # the first ones are there after a light beating
		var grown = clampf((wear - from) / (1.0 - from) * 1.6, 0.0, 1.0) if wear > from else 0.0
		var side = i % 2 == 0
		var at = Vector2(room.position.x if side else room.end.x, room.position.y + room.size.y * rng.randf_range(0.08, 0.72))
		var dir = Vector2(1.0 if side else -1.0, rng.randf_range(-0.7, 0.9)).normalized()
		_crack(at, dir, room.size.x * (0.4 if mood == "" else 0.2) * grown, rng, 2.0, room)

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
