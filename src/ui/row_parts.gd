extends RefCounted
# What the rows of the menu's lists are made of (design overhaul part 5, 2026-12-26):
#  - Faces: the paintings of one or two champions in one cut-corner plate, two of them parted by a slanting metal line
#    (with VS on a medal where they fought each other): Battles > History and Runs;
#  - Mark: a medal with a number on it, or a tick once it is done: lessons, the stronghold's levels;
#  - Gauge: a cut-corner bar that fills with gold, its count on it; goal() turns the button of something still locked
#    into one (how far you are, in place of a dead "Locked"), worn() is the button of what you wear or have picked;
#  - place(): an empty place for a card, a sunk plate with a small stone in its middle (or a plus);
#  - Stand: the lit pedestal something small stands on (pets), a medal lying flat.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const Medal = preload("res://src/ui/stop_medal.gd")
const Plate = preload("res://src/ui/plate.gd")

# `files` = one or two picture paths ("" = none); `versus` puts VS between two.
static func faces(files: Array, versus: bool, room: Vector2) -> Control:
	var f = Faces.new()
	f.files = files
	f.versus = versus
	f.custom_minimum_size = room
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

static func mark(number: int, done: bool, px: float, rim = UITheme.GOLD) -> Control:
	var m = Mark.new()
	m.number = number
	m.done = done
	m.rim = rim
	m.custom_minimum_size = Vector2(px, px)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m

static func gauge(done: float, target: float, words: String, room: Vector2, color = UITheme.GOLD) -> Control:
	var g = Gauge.new()
	g.name = "Gauge"
	g.frac = clampf(done / max(1.0, target), 0.0, 1.0)
	g.words = words
	g.color = color
	g.custom_minimum_size = room
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g

static func goal(b: Button, done: float, target: float):
	b.disabled = true
	b.text = "%s / %s" % [UITheme.amount(int(min(done, target))), UITheme.amount(int(target))]
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", UITheme.TEXT)
	var g = gauge(done, target, "", Vector2.ZERO)
	g.show_behind_parent = true
	b.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func place(on: CanvasItem, room: Vector2, rim: Color, plus = false):
	var cut = min(9.0, room.x * 0.12)
	var ring = Plate.ring(room, cut, 1.0)
	var cols = PackedColorArray()
	for q in ring:   # deeper at the top, where its edge throws a shadow
		cols.append(Color(0.012, 0.016, 0.045, 0.80).lerp(Color(0.075, 0.095, 0.21, 0.62), q.y / room.y))
	on.draw_polygon(ring, cols)
	ArtTile.metal(on, Plate.ring(room, cut, 1.0), false, Color(rim, 0.22), Color(rim, 0.60))
	var c = room / 2.0
	if plus:
		on.draw_line(c - Vector2(9, 0), c + Vector2(9, 0), Color(rim, 0.85), 2.0)
		on.draw_line(c - Vector2(0, 9), c + Vector2(0, 9), Color(rim, 0.85), 2.0)
		return
	var r = room.x * 0.075
	var stone = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	on.draw_colored_polygon(stone, Color(rim, 0.10))
	stone.append(stone[0])
	on.draw_polyline(stone, Color(rim, 0.40), 1.2, true)

static func worn(b: Button):
	b.disabled = true
	var s = UITheme.plate(Color("#4a3713"), Color("#2b1f0c"), Color(UITheme.GOLD, 0.55), UITheme.GOLD).margins(14, 6)
	b.add_theme_stylebox_override("disabled", s)
	b.add_theme_color_override("font_disabled_color", UITheme.GOLD_BRIGHT)

static func stand(what: Control, room: Vector2, rim: Color, foot = 0.86) -> Control:
	var s = Stand.new()
	s.rim = rim
	s.foot = foot
	s.custom_minimum_size = room
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(what)
	return s

class Stand extends Container:
	var rim = UITheme.GOLD
	var foot = 0.86   # how far down the thing on it has its feet, as a part of its height

	func _notification(n):
		if n == NOTIFICATION_SORT_CHILDREN:
			for c in get_children():
				var s = c.get_combined_minimum_size()
				fit_child_in_rect(c, Rect2((size - s) / 2.0, s))
			queue_redraw()

	func _draw():
		if get_child_count() == 0:
			return
		var box = get_child(0).get_rect()
		var c = Vector2(size.x / 2.0, box.position.y + box.size.y * foot)
		var r = box.size.x * 0.46
		# the light behind it
		var pts = PackedVector2Array([Vector2(c.x, c.y - box.size.y * 0.42)])
		var cols = PackedColorArray([Color(rim, 0.30)])
		var tris = PackedInt32Array()
		for i in range(32):
			pts.append(pts[0] + Vector2.from_angle(TAU * i / 32.0) * Vector2(r * 1.25, box.size.y * 0.55))
			cols.append(Color(rim, 0.0))
			tris.append_array([0, i + 1, (i + 1) % 32 + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)   # one call for the whole glow
		# the pedestal: its side, then its top
		draw_set_transform(c + Vector2(0, r * 0.13), 0.0, Vector2(1.0, 0.30))
		Medal.draw(self, Vector2.ZERO, r, r * 0.16, rim.darkened(0.55), Color("#070b20"))
		draw_set_transform(c, 0.0, Vector2(1.0, 0.30))
		Medal.draw(self, Vector2.ZERO, r, r * 0.13, rim, Color("#141d4a"))
		draw_set_transform(Vector2.ZERO)

class Gauge extends Control:
	var frac = 0.0
	var words = ""
	var color = UITheme.GOLD

	func _draw():
		var cut = min(8.0, size.y * 0.36)
		var whole = Plate.ring(size, cut, 0.0)
		draw_colored_polygon(whole, Color(0.022, 0.030, 0.085, 0.95))
		var w = size.x * frac
		if frac > 0.0:
			w = max(w, cut)
			for part in Geometry2D.intersect_polygons(whole, PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)])):
				var cols = PackedColorArray()
				for q in part:
					cols.append(color.darkened(0.42).lerp(color.darkened(0.66), q.y / max(1.0, size.y)))
				draw_polygon(part, cols)
			if frac < 1.0:
				draw_line(Vector2(w, 1.5), Vector2(w, size.y - 1.5), color.lightened(0.2), 1.6)
		ArtTile.metal(self, Plate.ring(size, cut, 0.75), false, Color(color, 0.28), Color(color, 0.65))
		if words == "":
			return
		var font = UITheme.ui_font(600, 0)
		if font == null:
			font = ThemeDB.fallback_font
		var px = int(min(size.y * 0.62, UITheme.fs(14)))
		draw_string_outline(font, Vector2(0, size.y / 2.0 + px * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, 4, Color(0.02, 0.025, 0.07, 0.8))
		draw_string(font, Vector2(0, size.y / 2.0 + px * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, UITheme.TEXT)

class Faces extends Control:
	const CUT = 9.0
	const SLANT = 0.16   # how far the parting line leans, as a part of the height
	var files = []
	var versus = false

	func _draw():
		var whole = Plate.ring(size, CUT, 0.0)
		draw_colored_polygon(whole, Color("#0a0f28"))
		if files.size() == 1:
			_paint(files[0], whole, Rect2(Vector2.ZERO, size))
		else:
			var lean = size.y * SLANT
			var mid = size.x / 2.0
			var halves = [[Vector2(0, 0), Vector2(mid + lean, 0), Vector2(mid - lean, size.y), Vector2(0, size.y)],
				[Vector2(mid + lean, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(mid - lean, size.y)]]
			for i in range(2):
				for part in Geometry2D.intersect_polygons(whole, PackedVector2Array(halves[i])):
					_paint(files[i], part, Rect2(0 if i == 0 else mid - lean, 0, mid + lean, size.y))
			var a = Vector2(mid + lean, 0)
			var b = Vector2(mid - lean, size.y)
			draw_line(a, b, Color(0, 0, 0, 0.75), 5.0, true)
			draw_line(a, b, UITheme.GOLD, 1.8, true)
		ArtTile.metal(self, Plate.ring(size, CUT, 0.75), false)
		if versus:
			var r = clampf(size.y * 0.21, 13.0, 19.0)
			Medal.draw(self, size / 2.0, r, 2.5, UITheme.GOLD, Color("#141c46"))
			_centred("VS", UITheme.ui_font(700, 0), size / 2.0, int(r * 0.95), UITheme.GOLD_BRIGHT)

	func _paint(file, shape, box: Rect2):
		var tex = CardWidget.texture_for(self, str(file), max(224.0, box.size.x)) if str(file) != "" else null
		if tex == null:
			return
		var ts = tex.get_size()
		var k = max(box.size.x / ts.x, box.size.y / ts.y)
		var cut = box.size / k
		var from = Vector2((ts.x - cut.x) / 2.0, clampf(HeroPanel.face_top(str(file), tex) - cut.y * 0.06, 0.0, ts.y - cut.y))
		ArtTile.paint(self, shape, tex, from - box.position / k, k, Color.WHITE)

	func _centred(text, font, at, px, color):
		if font == null:
			font = ThemeDB.fallback_font
		draw_string(font, Vector2(0, at.y + px * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, color)

class Mark extends Control:
	var number = 1
	var done = false
	var rim = UITheme.GOLD

	func _draw():
		var r = min(size.x, size.y) / 2.0 - 2.0
		var c = size / 2.0
		Medal.draw(self, c, r, max(2.5, r * 0.13), rim, Color("#4a3a14") if done else Color("#101840"))
		if done:
			var tick = PackedVector2Array([c + Vector2(-0.40, 0.02) * r, c + Vector2(-0.10, 0.32) * r, c + Vector2(0.42, -0.30) * r])
			draw_polyline(tick, Color(0, 0, 0, 0.5), max(4.0, r * 0.28), true)
			draw_polyline(tick, UITheme.GOLD_BRIGHT, max(2.5, r * 0.17), true)
			return
		var font = UITheme.display(700, 0)
		if font == null:
			font = ThemeDB.fallback_font
		var px = int(r * 1.0)
		draw_string(font, Vector2(0, c.y + px * 0.36), str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, px, Color(rim.lightened(0.35)))
