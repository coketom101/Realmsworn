extends RefCounted
# Spots and Rugs on the battle board (The Forgotten One; Thomas, 2026-12-10: Juleth's and Jarek's board positions
# showed nothing on the table, only the keyword icon on a unit once it had stepped on one).
# A mark lives on a position of a side's back row (Combat.mark_spot; players[side]["spots"]). This draws it there:
#  - SpotTile: a mark waiting on an empty position stands in the back row where the next unit will land (after the
#    units, in position order; an unmarked position between two marks is a faint empty outline so the order reads
#    right). It is a glowing floor tile whose rim says what the mark does to the unit that steps on it (HURT violet
#    for harmful Spots, HELP amber for Rugs and other kind marks); inside it plays the mark's own little scene from
#    spot_effects.gd (Wet Floor's rippling puddle, Hearth Rug's embers...), with its keyword icon, name and SPOT/RUG.
#    Hovering it (a tap or long-press on phones) shows the keyword box and which unit it will catch, and draws a
#    dashed thread from the tile to the champion that lays these marks (to that side's Nexus when none is on the
#    board). Hovering that champion threads every mark of its side the same way (main.link_spots).
#  - SpotGlow: a unit standing on a mark (it carries a Spot/Rug keyword, or a kept mark lies under it) stands on the
#    same tinted glow, drawn round its card's slot.
# Everything is drawn in code (no pictures), only when the page is built; the pulse is one modulate tween per tile
# (none with reduced motion, lower effects or outside the scene tree).
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Fx = preload("res://src/ui/spot_effects.gd")   # the look of each mark (puddle, bubbles, embers...)

const HURT = Color("#c77dff")   # a mark that harms the unit standing on it (Juleth's Spots)
const HELP = Color("#ffc861")   # a mark that helps it (Jarek's Rugs)

static var _makers = {}   # card id -> true when its abilities lay marks (op mark_spot)

# "spot" or "rug" for a Forgotten One mark keyword (its text starts "A Spot." / "A Rug."), else "".
static func kind(db, kw) -> String:
	return Look.kind(db, kw)

static func hurts(db, kw) -> bool:
	return bool(db.keywords.get(str(kw), {}).get("harmful", false))

static func tint(db, kw) -> Color:
	return Look.tint(db, kw)

# The back-row tiles after a side's units: one entry per position from the board's end up to the last waiting mark,
# {pos, kw ("" for an unmarked gap), by, keep}. Empty when nothing waits.
static func waiting(game, side) -> Array:
	var size = game.players[side]["board"].size()
	var by_pos = {}
	var last = -1
	for s in game.players[side].get("spots", []):
		var pos = int(s.get("pos", -1))
		if pos < size:
			continue
		by_pos[pos] = s
		last = max(last, pos)
	var out = []
	for pos in range(size, last + 1):
		var s = by_pos.get(pos, {})
		out.append({"pos": pos, "kw": str(s.get("kw", "")), "by": int(s.get("by", -1)), "keep": bool(s.get("keep", false))})
	return out

# The mark a unit stands on: a kept mark under its position, else the first Spot/Rug keyword it carries ("" if none).
static func under(game, side, u) -> String:
	var pos = game.players[side]["board"].find(u)
	for s in game.players[side].get("spots", []):
		if int(s.get("pos", -1)) == pos and pos != -1:
			return str(s.get("kw", ""))
	for kw in game.keywords_of(u):
		if kind(game.db, kw) != "":
			return str(kw)
	return ""

# True when a champion card lays marks itself (its own abilities use op mark_spot) on `where`: "enemy" (Juleth's
# Spots) or "own" (Jarek's Rugs, laid under allies or on your own positions); "" for either.
static func is_maker(db, card_id, where = "") -> bool:
	var id = str(db.base_of(db.strip_mods(str(card_id))))
	if not _makers.has(id):
		var data = db.cards.get(id, {})
		var sides = {}
		if bool(data.get("champion", false)):
			_scan(data.get("abilities", []), sides)
		_makers[id] = sides
	return not _makers[id].is_empty() if where == "" else _makers[id].has(where)

static func _scan(v, sides):
	if v is Dictionary:
		if str(v.get("op", "")) == "mark_spot":
			# a mark laid under target units goes on their own side; else side "own" or the enemy (the default)
			var own = str(v.get("side", "enemy")) == "own" or (v.has("target") and not "enem" in str(v["target"]))
			sides["own" if own else "enemy"] = true
		for k in v:
			_scan(v[k], sides)
	elif v is Array:
		for e in v:
			_scan(e, sides)

# What hovering a waiting mark says (the keyword box beside it explains the mark itself).
static func detail(db, mark, side, me) -> String:
	var kw = str(mark.get("kw", ""))
	var k = kind(db, kw)
	var name = str(db.keywords.get(kw, {}).get("name", kw))
	var whose = "your" if side == me else "the enemy's"
	var who = "ally" if side == me else "enemy unit"
	var lines = ["%s: a %s on %s board, position %d." % [name, "Rug" if k == "rug" else "Spot", whose, int(mark.get("pos", 0)) + 1]]
	lines.append("The next %s to stand here steps on it." % who)
	if mark.get("keep", false):
		lines.append("It stays after it springs.")
	if int(mark.get("by", -1)) != -1:
		lines.append("Laid by %s." % ("you" if int(mark["by"]) == me else "the enemy"))
	return "\n".join(PackedStringArray(lines))

# The shared drawing and colour rules (inner classes cannot call the script's own static functions by name).
class Look:
	static func kind(db, kw) -> String:
		var t = str(db.keywords.get(str(kw), {}).get("text", ""))
		if t.begins_with("A Spot"):
			return "spot"
		if t.begins_with("A Rug"):
			return "rug"
		return ""

	static func tint(db, kw) -> Color:
		return HURT if bool(db.keywords.get(str(kw), {}).get("harmful", false)) else HELP

	static func font():
		var f = UITheme.ui_font(600, 1)
		return f if f != null else ThemeDB.fallback_font

	# Adds the aura and the painting behind `owner_ctl`, centred on `centre`, the painting `side` px square.
	static func lay_floor(owner_ctl: Control, centre: Vector2, side: float, painting, col, look_col, angle_deg, slot = false) -> Array:
		var aura = FloorAura.new()
		aura.name = "FloorAura"
		aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		aura.show_behind_parent = true
		aura.col = col
		aura.look_col = look_col
		aura.slot = slot
		aura.size = owner_ctl.size if slot else Vector2(side, side) * 1.1
		aura.position = Vector2.ZERO if slot else centre - aura.size / 2.0
		owner_ctl.add_child(aura)
		var paint = null
		if painting != null:
			paint = FloorPaint.new()
			paint.name = "FloorPaint"
			paint.show_behind_parent = true
			paint.painting = painting
			var m = ShaderMaterial.new()
			m.shader = FLOOR_SHADER
			# toned down so it reads as part of the table, not a sticker on it
			m.set_shader_parameter("saturation", 0.72)
			m.set_shader_parameter("bright", 0.8)
			paint.material = m
			paint.size = Vector2(side, side)
			paint.position = centre - paint.size / 2.0
			paint.pivot_offset = paint.size / 2.0
			paint.rotation = deg_to_rad(angle_deg)
			owner_ctl.add_child(paint)
		return [aura, paint]

	# A small turn per mark and position (-4..4 degrees), so a row of marks lies a little unevenly.
	static func tilt(kw, pos) -> float:
		return float(abs(hash(str(kw)) + int(pos) * 37) % 9) - 4.0

	# A tinted rounded floor tile with a soft glow; shared by both controls.
	static func draw_floor(ci: CanvasItem, r: Rect2, col: Color, strength: float, k: String, boxed = true):
		var box = StyleBoxFlat.new()
		# a dark floor under a tinted rim and outer glow, so the mark's scene stands out on it
		box.bg_color = Color(0.025, 0.03, 0.08, 0.92).lerp(col, 0.10 * strength)
		box.border_color = Color(col, 0.85 * strength)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		box.corner_detail = 1
		box.shadow_color = Color(col, 0.45 * strength)
		box.shadow_size = 9
		box.anti_aliasing = true
		if boxed:
			ci.draw_style_box(box, r)
		var c = r.get_center()
		if k == "rug":
			# a little woven rug: an inner frame, stripes and a fringe top and bottom
			var rug = r.grow(-r.size.x * 0.16)
			rug.size.y = r.size.y * 0.58
			rug.position.y = c.y - rug.size.y / 2
			ci.draw_rect(rug, Color(col, 0.16 * strength))
			ci.draw_rect(rug, Color(col, 0.55 * strength), false, 1.5)
			var inner = rug.grow(-5)
			ci.draw_rect(inner, Color(col, 0.35 * strength), false, 1.0)
			for i in range(1, 4):
				var y = inner.position.y + inner.size.y * i / 4.0
				ci.draw_line(Vector2(inner.position.x + 3, y), Vector2(inner.end.x - 3, y), Color(col, 0.18 * strength), 1.0)
			var n = int(rug.size.x / 6)
			for i in range(n + 1):
				var x = rug.position.x + rug.size.x * i / float(max(1, n))
				ci.draw_line(Vector2(x, rug.position.y), Vector2(x, rug.position.y - 5), Color(col, 0.6 * strength), 1.0)
				ci.draw_line(Vector2(x, rug.end.y), Vector2(x, rug.end.y + 5), Color(col, 0.6 * strength), 1.0)
		elif k == "spot":
			# a splash on the floor: a lumpy puddle and two rings
			var rad = min(r.size.x, r.size.y) * 0.36
			var pts = PackedVector2Array()
			for i in range(20):
				var a = TAU * i / 20.0
				var wob = 1.0 + 0.10 * sin(a * 3.0 + 0.7) + 0.06 * sin(a * 5.0)
				pts.append(c + Vector2(cos(a) * rad * 1.18, sin(a) * rad * 0.82) * wob)
			ci.draw_colored_polygon(pts, Color(col, 0.20 * strength))
			pts.append(pts[0])
			ci.draw_polyline(pts, Color(col, 0.55 * strength), 1.5, true)
			ci.draw_arc(c, rad * 0.55, 0, TAU, 28, Color(col, 0.35 * strength), 1.0, true)

# The floor under a mark (Thomas, 2026-12-10: "can they feel more natural on board"): no card frame or words, just
# the mark lying on the table. FloorAura is the soft contact shadow and the faint hurt/help glow on the table;
# FloorPaint is the painting with its black made see-through and its edges faded round (spot_floor.gdshader), turned a
# few degrees so a row of marks doesn't look stamped. Both sit behind the control that owns them.
const FLOOR_SHADER = preload("res://src/ui/spot_floor.gdshader")

class FloorAura extends Control:
	var col = Color.WHITE
	var look_col = Color.WHITE
	var strength = 1.0
	var spread = 0.5         # radius of the glow as a share of the control's width

	static var _soft = null   # one shared radial fade, white in the middle

	static func soft() -> Texture2D:
		if _soft == null:
			var g = Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
			var t = GradientTexture2D.new()
			t.gradient = g
			t.fill = GradientTexture2D.FILL_RADIAL
			t.fill_from = Vector2(0.5, 0.5)
			t.fill_to = Vector2(1.0, 0.5)
			t.width = 64
			t.height = 64
			_soft = t
		return _soft

	var slot = false         # true: a carved card position in the table (a waiting mark), else a soft glow

	func _draw():
		if slot:
			_slot()
			return
		# a soft contact shadow, then a faint glow in the hurt/help colour, both squashed flat like the floor
		var c = size / 2.0
		var w = size.x * spread * 2.0
		var r = Rect2(c - Vector2(w, w * 0.8) / 2.0, Vector2(w, w * 0.8))
		draw_texture_rect(soft(), r.grow(-w * 0.06), false, Color(0, 0, 0, 0.42))
		draw_texture_rect(soft(), r, false, Color(col.lerp(look_col, 0.4), 0.16 * strength))

	# A shallow recess carved into the table where a card would stand: darker inside, a shadow along its top and left
	# edges, a faint lit lip along the bottom and right, and a thin rim in the hurt/help colour.
	func _slot():
		var r = Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0.0, 0.01, 0.03, 0.30)
		box.set_corner_radius_all(10)
		box.corner_detail = 1
		box.anti_aliasing = true
		draw_style_box(box, r)
		draw_texture_rect(soft(), r.grow(-r.size.x * 0.08), false, Color(col.lerp(look_col, 0.5), 0.14 * strength))
		var lip = StyleBoxFlat.new()
		lip.draw_center = false
		lip.set_corner_radius_all(10)
		lip.corner_detail = 1
		lip.anti_aliasing = true
		lip.border_width_top = 2
		lip.border_width_left = 2
		lip.border_color = Color(0, 0, 0, 0.45)
		draw_style_box(lip, r)
		var lit = StyleBoxFlat.new()
		lit.draw_center = false
		lit.set_corner_radius_all(10)
		lit.corner_detail = 1
		lit.anti_aliasing = true
		lit.border_width_bottom = 1
		lit.border_width_right = 1
		lit.border_color = Color(1, 1, 1, 0.07)
		draw_style_box(lit, r.grow(1))
		var rim = StyleBoxFlat.new()
		rim.draw_center = false
		rim.set_corner_radius_all(10)
		rim.corner_detail = 1
		rim.anti_aliasing = true
		rim.set_border_width_all(1)
		rim.border_color = Color(col, 0.42 * strength)
		draw_style_box(rim, r.grow(-2))

class FloorPaint extends Control:
	var painting = null

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		if painting != null:
			draw_texture_rect(painting, Rect2(Vector2.ZERO, size), false)

# A mark waiting on an empty position (or, with kw "", an unmarked position between two marks, which shows nothing).
class SpotTile extends Control:
	var kw = ""
	var kind = ""
	var col = Color.WHITE
	var label = ""
	var caption = ""        # kept for the hover box and tests; nothing is written on the table
	var next = false
	var pos = 0
	var icon = null
	var style = ""          # spot_effects.gd look ("water", "hearth"...; "" = plain puddle/rug)
	var look_col = Color.WHITE
	var painting = null     # the look's painting (spot_effects.gd painting), laid under the moving parts
	var aura = null
	var paint = null
	var phase = 0.35:       # the look's loop position (0..1), tweened while effects are on
		set(v):
			phase = v
			queue_redraw()
	var breath = 1.0:       # a still look's slow breathing (painting alpha)
		set(v):
			breath = v
			if paint != null and is_instance_valid(paint):
				paint.modulate.a = v
	var linked = false
	var link_targets = Callable()   # returns the Controls to thread to while hovered

	func setup(db, mark, is_next):
		kw = str(mark.get("kw", ""))
		mouse_filter = Control.MOUSE_FILTER_PASS if kw != "" else Control.MOUSE_FILTER_IGNORE
		if kw == "":
			return self
		next = is_next
		pos = int(mark.get("pos", 0))
		kind = Look.kind(db, kw)
		col = Look.tint(db, kw)
		label = str(db.keywords.get(kw, {}).get("name", kw)).to_upper()
		caption = ("NEXT " if next else "") + ("RUG" if kind == "rug" else "SPOT")
		style = Fx.style_of(kw)
		look_col = Fx.colour_of(style, col)
		painting = Fx.painting(style)
		var path = ArtFolder.keyword_icon(kw)
		if path != "":
			icon = CardWidget.texture(path)
		resized.connect(_lay)
		return self

	func _ready():
		_lay()

	func _lay():
		for c in [aura, paint]:
			if c != null and is_instance_valid(c):
				c.queue_free()
		aura = null
		paint = null
		if kw == "" or size.x <= 0:
			return
		var parts = Look.lay_floor(self, size / 2.0, min(size.x, size.y) * 1.0, painting, col, look_col, Look.tilt(kw, pos) * 0.5, true)
		aura = parts[0]
		paint = parts[1]
		_light()

	func _light():
		if aura != null:
			aura.strength = (2.2 if linked else 1.0) * (1.4 if next else 1.0)
			aura.queue_redraw()
		if paint != null:
			paint.modulate = Color(1.3, 1.3, 1.3, breath) if linked else Color(1, 1, 1, breath)

	func set_linked(on):
		if linked != on:
			linked = on
			_light()
			queue_redraw()

	# Runs the mark's look: its scene loops (ripples, bubbles, embers), still looks just breathe.
	func pulse():
		if kw == "" or not is_inside_tree():
			return
		var t = create_tween().set_loops()
		if Fx.moves(style):
			t.tween_property(self, "phase", 1.0, 2.6).from(0.0)
		elif painting != null:
			# the tween stays on the tile: the painting under it is laid again when the tile is resized
			t.tween_property(self, "breath", 0.8, 1.4).set_trans(Tween.TRANS_SINE)
			t.tween_property(self, "breath", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
		else:
			t.tween_property(self, "self_modulate:a", 0.75, 1.1).set_trans(Tween.TRANS_SINE)
			t.tween_property(self, "self_modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)

	func _draw():
		if kw == "":
			return
		var r = Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var strength = 1.35 if linked else 1.0
		var f = Look.font()
		var side = min(r.size.x, r.size.y)
		if style == "":
			Look.draw_floor(self, r, col, strength, kind, false)
		else:
			# the moving parts of the look (ripples, bubbles, embers...) over the painting on the floor
			Fx.draw(self, r.grow_individual(-4, -6, -4, -6), style, look_col, phase, f, painting != null)
		if linked and link_targets.is_valid():
			var inv = get_global_transform().affine_inverse()
			var from = r.get_center()
			for t in link_targets.call():
				if not is_instance_valid(t) or not t.is_inside_tree():
					continue
				var to = inv * t.get_global_rect().get_center()
				var dir = (to - from).normalized()
				var a = from + dir * side * 0.45
				var b = to - dir * min(t.size.x, t.size.y) * 0.42
				draw_dashed_line(a, b, Color(col, 0.9), 2.5, 9.0, true)
				draw_circle(b, 4.0, col)
				draw_arc(b, 9.0, 0, TAU, 20, Color(col, 0.6), 1.5, true)

# The mark under a unit that stands on one (behind its card): the same painting and floor glow, a little bigger than
# the card so it shows round its edges, as if the unit stood on the rug or in the puddle.
class SpotGlow extends Control:
	var col = Color.WHITE
	var kind = ""
	var style = ""
	var look_col = Color.WHITE
	var painting = null
	var angle = 0.0

	func setup(db, kw, slot_size):
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		kind = Look.kind(db, kw)
		col = Look.tint(db, kw)
		style = Fx.style_of(kw)
		look_col = Fx.colour_of(style, col)
		painting = Fx.painting(style)
		angle = Look.tilt(kw, 0)
		position = Vector2(-5, -5)
		size = slot_size + Vector2(10, 10)
		var parts = Look.lay_floor(self, size / 2.0, max(size.x, size.y) * 1.25, painting, col, look_col, angle)
		parts[0].strength = 1.6
		return self

	func _draw():
		if painting == null:
			# no painting: the plain puddle or rug of its kind peeks out round the card
			Look.draw_floor(self, Rect2(Vector2.ZERO, size).grow(-2), col, 1.0, kind, false)
