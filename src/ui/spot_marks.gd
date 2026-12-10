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
		var f = UITheme.display(700, 1)
		return f if f != null else ThemeDB.fallback_font

	# A tinted rounded floor tile with a soft glow; shared by both controls.
	static func draw_floor(ci: CanvasItem, r: Rect2, col: Color, strength: float, k: String):
		var box = StyleBoxFlat.new()
		# a dark floor under a tinted rim and outer glow, so the mark's scene stands out on it
		box.bg_color = Color(0.025, 0.03, 0.08, 0.92).lerp(col, 0.10 * strength)
		box.border_color = Color(col, 0.85 * strength)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		box.shadow_color = Color(col, 0.45 * strength)
		box.shadow_size = 9
		box.anti_aliasing = true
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

# A mark waiting on an empty position (or, with kw "", an unmarked position between two marks).
class SpotTile extends Control:
	var kw = ""
	var kind = ""
	var col = Color.WHITE
	var label = ""
	var caption = ""
	var icon = null
	var style = ""          # spot_effects.gd look ("water", "hearth"...; "" = plain puddle/rug)
	var look_col = Color.WHITE
	var painting = null     # the look's painting (spot_effects.gd painting), drawn under the moving parts
	var phase = 0.35:       # the look's loop position (0..1), tweened while effects are on
		set(v):
			phase = v
			queue_redraw()
	var linked = false
	var link_targets = Callable()   # returns the Controls to thread to while hovered

	func setup(db, mark, next):
		kw = str(mark.get("kw", ""))
		mouse_filter = Control.MOUSE_FILTER_PASS if kw != "" else Control.MOUSE_FILTER_IGNORE
		if kw == "":
			return self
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
		return self

	func set_linked(on):
		if linked != on:
			linked = on
			queue_redraw()

	# Runs the mark's look: its scene loops (ripples, bubbles, embers), still looks just breathe.
	func pulse():
		if kw == "" or not is_inside_tree():
			return
		var t = create_tween().set_loops()
		if Fx.moves(style):
			t.tween_property(self, "phase", 1.0, 2.6).from(0.0)
		else:
			t.tween_property(self, "self_modulate:a", 0.75, 1.1).set_trans(Tween.TRANS_SINE)
			t.tween_property(self, "self_modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)

	func _draw():
		var r = Rect2(Vector2(3, 3), size - Vector2(6, 6))
		if kw == "":
			# an empty position between two marks: a faint dashed outline, so the marks' order reads right
			var c = Color(UITheme.FAINT, 0.45)
			var pts = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
			for i in range(4):
				draw_dashed_line(pts[i], pts[i + 1], c, 1.0, 6.0)
			return
		var strength = 1.35 if linked else 1.0
		var f = Look.font()
		var side = min(r.size.x, r.size.y)
		var fs = int(clamp(side * 0.1, 8, 13))
		if style == "":
			Look.draw_floor(self, r, col, strength, kind)
			if icon != null:
				var s = side * 0.42
				draw_texture_rect(icon, Rect2(r.get_center() - Vector2(s, s) / 2 - Vector2(0, side * 0.03), Vector2(s, s)), false)
		else:
			# the rim keeps the hurt/help colour; the mark's own scene plays between the caption and the name
			Look.draw_floor(self, r, col, strength, "")
			var scene = r.grow_individual(-4, -(fs + 6), -4, -(fs + 8))
			if painting != null:
				# the painting fades to black at its edges, so it is drawn a little larger than the scene, square
				var s = max(scene.size.x, scene.size.y) * 1.08
				var pr = Rect2(scene.get_center() - Vector2(s, s) / 2.0, Vector2(s, s))
				pr = pr.intersection(r.grow(-2))
				var side_p = min(pr.size.x, pr.size.y)
				draw_texture_rect(painting, Rect2(pr.get_center() - Vector2(side_p, side_p) / 2.0, Vector2(side_p, side_p)), false)
			Fx.draw(self, scene, style, look_col, phase, f, painting != null)
			if icon != null:
				var s = side * 0.24
				draw_texture_rect(icon, Rect2(Vector2(r.position.x + 5, r.position.y + fs + 8), Vector2(s, s)), false, Color(1, 1, 1, 0.9))
		_text(f, caption, r.position.y + fs + 4, fs, Color(col.lightened(0.25), 0.95))
		_text(f, label, r.end.y - 6, fs, UITheme.TEXT, r.size.x - 8)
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

	func _text(f, t, y, fs, c, max_w = -1.0):
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if max_w > 0 and w > max_w:
			fs = max(7, int(fs * max_w / w))
			w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x = (size.x - w) / 2.0
		draw_string_outline(f, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
		draw_string(f, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

# The glow round the slot of a unit that stands on a mark (drawn behind its card): the rim in the hurt/help colour,
# the glow in the mark's own colour (spot_effects.gd COLOURS).
class SpotGlow extends Control:
	var col = Color.WHITE
	var kind = ""
	var style = ""
	var look_col = Color.WHITE

	func setup(db, kw, slot_size):
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		kind = Look.kind(db, kw)
		col = Look.tint(db, kw)
		style = Fx.style_of(kw)
		look_col = Fx.colour_of(style, col)
		position = Vector2(-5, -5)
		size = slot_size + Vector2(10, 10)
		return self

	func _draw():
		var box = StyleBoxFlat.new()
		box.bg_color = Color(look_col, 0.2)
		box.border_color = Color(col, 0.9)
		box.set_border_width_all(2)
		box.set_corner_radius_all(12)
		box.shadow_color = Color(look_col, 0.55)
		box.shadow_size = 10
		box.anti_aliasing = true
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		# little corner ticks, so the floor mark reads even where the card covers the middle
		var l = 10.0
		var c = Color(col.lightened(0.3), 0.95)
		for corner in [Vector2(0, 0), Vector2(size.x, 0), Vector2(0, size.y), size]:
			var sx = 1.0 if corner.x == 0 else -1.0
			var sy = 1.0 if corner.y == 0 else -1.0
			var p = corner + Vector2(sx * 2, sy * 2)
			draw_line(p, p + Vector2(sx * l, 0), c, 2.0)
			draw_line(p, p + Vector2(0, sy * l), c, 2.0)
