extends RefCounted
# The home screen's drawn parts (Thomas, 2026-12-08: "this is the design i am after for both pc and phone"): a left
# rail of icon buttons, a row of sub-menu pills along the top and one big picture panel with PLAY. The layout and
# flow follow the PoC home; every shape, icon and word is our own, drawn in code over our own pictures.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

# Where the pointer is on the window, -1..1 each way from the middle (0 on touch screens): the home screen leans by it.
static func pointer_lean(c: Control) -> Vector2:
	if UITheme.touch or not c.is_inside_tree():
		return Vector2.ZERO
	var full = c.get_viewport_rect().size
	var at = c.get_viewport().get_mouse_position()
	if not Rect2(Vector2.ZERO, full).has_point(at):
		return Vector2.ZERO
	return (at / full - Vector2(0.5, 0.5)) * 2.0

# Line icons for the rail, drawn around a centre with a half size r.
class RailIcons:
	static func draw(ci: CanvasItem, kind, c: Vector2, r: float, col: Color):
		var w = max(1.6, r * 0.12)
		match kind:
			"home":
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r, -r * 0.05), c + Vector2(0, -r * 0.9), c + Vector2(r, -r * 0.05)]), col, w, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.3), c + Vector2(-r * 0.7, r * 0.85), c + Vector2(r * 0.7, r * 0.85), c + Vector2(r * 0.7, -r * 0.3)]), col, w, true)
				ci.draw_rect(Rect2(c + Vector2(-r * 0.2, r * 0.25), Vector2(r * 0.4, r * 0.6)), col, false, w)
			"play":
				# a banner flag on a pole
				ci.draw_line(c + Vector2(-r * 0.6, -r * 0.9), c + Vector2(-r * 0.6, r * 0.95), col, w, true)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.85), c + Vector2(r * 0.85, -r * 0.5), c + Vector2(-r * 0.55, -r * 0.1)]), Color(col, 0.85))
				ci.draw_arc(c + Vector2(r * 0.25, r * 0.6), r * 0.35, PI, TAU, 12, col, w, true)
			"champions":
				# a crowned helm
				ci.draw_arc(c + Vector2(0, r * 0.1), r * 0.7, PI, TAU, 18, col, w, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.1), c + Vector2(-r * 0.7, r * 0.85), c + Vector2(r * 0.7, r * 0.85), c + Vector2(r * 0.7, r * 0.1)]), col, w, true)
				ci.draw_line(c + Vector2(-r * 0.5, r * 0.35), c + Vector2(r * 0.5, r * 0.35), col, w, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.45, -r * 0.6), c + Vector2(-r * 0.3, -r * 1.0), c + Vector2(0, -r * 0.7), c + Vector2(r * 0.3, -r * 1.0), c + Vector2(r * 0.45, -r * 0.6)]), col, w, true)
			"quests":
				# a scroll with a tick
				ci.draw_rect(Rect2(c + Vector2(-r * 0.65, -r * 0.8), Vector2(r * 1.3, r * 1.6)), col, false, w)
				ci.draw_line(c + Vector2(-r * 0.85, -r * 0.8), c + Vector2(r * 0.85, -r * 0.8), col, w * 1.4, true)
				ci.draw_line(c + Vector2(-r * 0.85, r * 0.8), c + Vector2(r * 0.85, r * 0.8), col, w * 1.4, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.35, 0), c + Vector2(-r * 0.05, r * 0.35), c + Vector2(r * 0.4, -r * 0.35)]), col, w, true)
			"collection":
				# two cards fanned
				_card(ci, c + Vector2(-r * 0.25, 0), r, -0.25, Color(col, 0.55), w)
				_card(ci, c + Vector2(r * 0.2, 0), r, 0.15, col, w)
			"battles":
				ci.draw_line(c + Vector2(-r * 0.85, -r * 0.85), c + Vector2(r * 0.7, r * 0.7), col, w * 1.3, true)
				ci.draw_line(c + Vector2(r * 0.85, -r * 0.85), c + Vector2(-r * 0.7, r * 0.7), col, w * 1.3, true)
				ci.draw_line(c + Vector2(r * 0.35, r * 0.75), c + Vector2(r * 0.75, r * 0.35), col, w * 1.3, true)
				ci.draw_line(c + Vector2(-r * 0.35, r * 0.75), c + Vector2(-r * 0.75, r * 0.35), col, w * 1.3, true)
			"create":
				# a hammer
				ci.draw_line(c + Vector2(-r * 0.7, r * 0.85), c + Vector2(r * 0.25, -r * 0.1), col, w * 1.4, true)
				var head = PackedVector2Array([c + Vector2(-r * 0.05, -r * 0.65), c + Vector2(r * 0.45, -r * 0.95), c + Vector2(r * 0.95, -r * 0.45), c + Vector2(r * 0.65, -r * 0.05)])
				ci.draw_colored_polygon(head, Color(col, 0.85))
			"settings":
				var pts = PackedVector2Array()
				for i in range(16):
					var a = TAU * i / 16.0
					var rr = r * (0.95 if i % 2 == 0 else 0.7)
					pts.append(c + Vector2(cos(a), sin(a)) * rr)
				pts.append(pts[0])
				ci.draw_polyline(pts, col, w, true)
				ci.draw_arc(c, r * 0.3, 0, TAU, 16, col, w, true)
			"exit":
				ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.1, -r * 0.9), c + Vector2(-r * 0.8, -r * 0.9), c + Vector2(-r * 0.8, r * 0.9), c + Vector2(r * 0.1, r * 0.9)]), col, w, true)
				ci.draw_line(c + Vector2(-r * 0.3, 0), c + Vector2(r * 0.9, 0), col, w, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.5, -r * 0.4), c + Vector2(r * 0.9, 0), c + Vector2(r * 0.5, r * 0.4)]), col, w, true)
			_:
				ci.draw_arc(c, r * 0.8, 0, TAU, 20, col, w, true)
	static func _card(ci, at, r, turn, col, w):
		var hw = r * 0.45
		var hh = r * 0.75
		var pts = PackedVector2Array()
		for p in [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh), Vector2(-hw, -hh)]:
			pts.append(at + p.rotated(turn))
		ci.draw_colored_polygon(pts, Color(0.03, 0.04, 0.1, 0.9))
		ci.draw_polyline(pts, col, w, true)

# The home picture: it fills the window and drifts slowly (one quad moved, never redrawn), with veils at the left, the
# top and the foot so the words over it read on any painting.
class Hero extends Control:
	const DRIFT = 14.0   # pixels it wanders each way; the picture is that much bigger than the window
	const LEAN = 10.0
	const LAP = 36.0     # seconds for one round
	var art_file = ""
	var moves = false
	var pic = Picture.new()
	var veil = Veil.new()
	var figure = null    # the champion who stands before it (champion_stage.gd Figure)
	var _t = 0.0
	var _lean = Vector2.ZERO
	func stand(who, file, upright):
		figure = who
		figure.art_file = file
		figure.upright = upright
		figure.melt_top = upright
		add_child(figure)
		move_child(figure, veil.get_index())
		_fit()
	# Where the champion stands: at the right of a wide window, across the top of a tall one.
	static func spot(room: Vector2, upright: bool) -> Rect2:
		if upright:
			var w = max(room.x, room.y * 0.62 * 0.778)
			return Rect2((room.x - w) / 2.0, room.y * 0.082, w, w / 0.778)
		var w = room.y * 0.86
		return Rect2(room.x * 0.69 - w / 2.0, 0.0, w, w / 0.778)
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		add_child(pic)
		add_child(veil)
	func _ready():
		pic.art_file = art_file
		set_process(moves)
		resized.connect(_fit)
		_fit()
	func _fit():
		var m = Vector2.ONE * (DRIFT + LEAN)
		pic.size = size + m * 2.0
		pic.position = -m
		veil.size = size
		if figure != null:
			var r = spot(size, figure.upright)
			figure.size = r.size
			figure.position = r.position
			figure.queue_redraw()
		pic.queue_redraw()
		veil.queue_redraw()
	func _process(delta):
		_t += delta
		_lean = _lean.lerp(load("res://src/ui/home_parts.gd").pointer_lean(self) * -LEAN, 1.0 - exp(-4.0 * delta))
		pic.position = Vector2(sin(TAU * _t / LAP), cos(TAU * _t / LAP * 0.7)) * DRIFT + _lean - Vector2.ONE * (DRIFT + LEAN)
		if figure != null:   # nearer than the land behind it
			figure.position = spot(size, figure.upright).position + _lean * 1.7 + Vector2(0, sin(_t * 0.5) * 5.0)

class Picture extends Control:
	var art_file = ""
	# The part of a picture that fills `box` without stretching; `high` is how far down the cut sits (0 top, 1 bottom).
	static func cover(ts: Vector2, box: Vector2, high = 0.4) -> Rect2:
		var k = max(box.x / ts.x, box.y / ts.y)
		var src = box / k
		return Rect2(Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * high), src)
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex == null:
			draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0f26"))
			return
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), cover(tex.get_size(), size, 0.35))

# A champion's painting down the right side of its page (2026-12-22, UI overhaul): it runs to the window's edge, melts
# into the page on its left, and darkens at the foot under the name and the buttons.
class SidePicture extends Control:
	const MELT = 0.42   # the share of its width that fades in from the left
	var art_file = ""
	var across = false   # upright phones: over the page's top, melting downward instead
	var middle = 0.69   # where across it the painting's own middle (the face) stands: over the column of words
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if across:
			if tex != null:
				var ts = tex.get_size()
				var src = Picture.cover(ts, size, 0.06)
				var a = src.position / ts
				var b = src.end / ts
				var my = size.y * (1.0 - MELT)
				var mv = lerpf(a.y, b.y, 1.0 - MELT)
				draw_texture_rect_region(tex, Rect2(0, 0, size.x, my), Rect2(src.position, Vector2(src.size.x, src.size.y * (1.0 - MELT))))
				draw_polygon(PackedVector2Array([Vector2(0, my), Vector2(size.x, my), size, Vector2(0, size.y)]),
					PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0), Color(1, 1, 1, 0)]),
					PackedVector2Array([Vector2(a.x, mv), Vector2(b.x, mv), Vector2(b.x, b.y), Vector2(a.x, b.y)]), tex)
			return
		if tex != null:
			var ts = tex.get_size()
			var src = Picture.cover(ts, size, 0.0)
			src.position.x = clampf(ts.x * 0.5 - src.size.x * middle, 0.0, ts.x - src.size.x)
			var a = src.position / ts
			var b = src.end / ts
			var mx = size.x * MELT
			var mu = lerpf(a.x, b.x, MELT)
			_piece(tex, 0.0, mx, a.x, mu, a.y, b.y, 0.0, 1.0)
			_piece(tex, mx, size.x, mu, b.x, a.y, b.y, 1.0, 1.0)
		var d = Color(0.012, 0.018, 0.06)
		var y = size.y * 0.45
		draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), size, Vector2(0, size.y)]),
			PackedColorArray([Color(d, 0.0), Color(d, 0.0), Color(d, 0.96), Color(d, 0.0)]))
	func _piece(tex, x0, x1, u0, u1, v0, v1, a0, a1):
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]),
			PackedColorArray([Color(1, 1, 1, a0), Color(1, 1, 1, a1), Color(1, 1, 1, a1), Color(1, 1, 1, a0)]),
			PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]), tex)

class Veil extends Control:
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _shade(r: Rect2, tl, tr, br, bl):
		var d = Color(0.012, 0.018, 0.06)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color(d, tl), Color(d, tr), Color(d, br), Color(d, bl)]))
	func _draw():
		_shade(Rect2(0, 0, size.x * 0.62, size.y), 0.70, 0.0, 0.0, 0.82)
		_shade(Rect2(0, 0, size.x, size.y * 0.22), 0.62, 0.62, 0.0, 0.0)
		_shade(Rect2(0, size.y * 0.52, size.x, size.y * 0.48), 0.0, 0.0, 0.92, 0.92)

# Your Legend level in a ring of its progress, then currencies as an icon and a number each, in one quiet pill.
class Purse extends Button:
	const StatIcon = preload("res://src/ui/stat_icon.gd")
	var level = 1
	var frac = 0.0
	func setup(lvl, f, rows):
		level = lvl
		frac = clampf(f, 0.0, 1.0)
		set_meta("compact", true)
		var h = 48 if UITheme.phone_pages else 42
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			var s = UITheme.box(Color(0.02, 0.03, 0.09, 0.72) if st != "hover" else Color(0.10, 0.13, 0.28, 0.92), UITheme.HAIR_BRIGHT, 1, h / 2)
			add_theme_stylebox_override(st, s)
		var row = HBoxContainer.new()
		row.name = "PurseRow"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = h + 8
		row.offset_right = -14
		var wide = h + 8.0 + 14.0
		var font = UITheme.ui_font(500, 0)
		var fsz = UITheme.fs(15)
		for r in rows:
			if row.get_child_count() > 0:
				var gap = Control.new()
				gap.custom_minimum_size.x = 8
				gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(gap)
				wide += 8 + 10
			row.add_child(StatIcon.make(r["icon"], 17))
			var l = Label.new()
			l.text = r["text"]
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if font != null:
				l.add_theme_font_override("font", font)
			l.add_theme_font_size_override("font_size", fsz)
			l.add_theme_color_override("font_color", UITheme.TEXT)
			row.add_child(l)
			wide += 17 + 5 + (font if font != null else ThemeDB.fallback_font).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		custom_minimum_size = Vector2(ceil(wide), h)
	func _draw():
		var r = size.y / 2.0
		var c = Vector2(r, r)
		draw_circle(c, r - 4, Color("#141b3a"))
		draw_arc(c, r - 5, 0, TAU, 40, Color(1, 1, 1, 0.14), 3.0, true)
		draw_arc(c, r - 5, -PI / 2, -PI / 2 + TAU * frac, 40, UITheme.GOLD, 3.0, true)
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var s = str(level)
		var fsz = 17
		var w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		draw_string(f, c + Vector2(-w / 2.0, fsz * 0.38), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UITheme.GOLD_BRIGHT)

# A place as a big picture: the painting fills the tile, a title and a line stand at its foot; under the pointer the
# picture comes closer and the rim lights up.
class PictureTile extends Button:
	var title = ""
	var line = ""
	var pic = Picture.new()
	var near = 0.0
	func setup(t, l, art):
		title = t
		line = l
		tooltip_text = l
		clip_contents = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(200, 160)
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		pic.art_file = art
		pic.show_behind_parent = true
		add_child(pic)
		var v = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.offset_left = 22
		v.offset_right = -22
		v.offset_bottom = -20
		var a = Label.new()
		a.text = t
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.heading(a, 28, Color("#fff3d6"), 2, 700)
		v.add_child(a)
		var b = Label.new()
		b.text = l
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UITheme.fs(14))
		b.add_theme_color_override("font_color", UITheme.TEXT)
		v.add_child(b)
		resized.connect(_fit)
		mouse_entered.connect(_go.bind(1.0))
		mouse_exited.connect(_go.bind(0.0))
	func _go(to):
		if not is_inside_tree() or UITheme.reduced_motion:
			_near(to)
			return
		create_tween().tween_method(_near, near, to, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	func _near(v):
		near = v
		pic.scale = Vector2.ONE * (1.0 + 0.05 * v)
		queue_redraw()
	func _fit():
		pic.size = size
		pic.pivot_offset = size / 2.0
		pic.queue_redraw()
	func _draw():
		var d = Color(0.012, 0.018, 0.06)
		var y = size.y * 0.35
		draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), size, Vector2(0, size.y)]), PackedColorArray([Color(d, 0), Color(d, 0), Color(d, 0.94), Color(d, 0.94)]))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), UITheme.HAIR_BRIGHT.lerp(UITheme.GOLD, near), false, 2.0)

# The big PLAY button: filled gold with dark letters, brighter on hover.
static func gold_button(b):
	b.set_meta("primary", true)   # the page's main button: where the keyboard starts (KeyNav)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UITheme.gold_plate(st, 14).margins(24, 6))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("#1a1206"))
