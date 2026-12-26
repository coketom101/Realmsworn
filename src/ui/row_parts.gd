extends RefCounted
# What the rows of the menu's lists are made of (design overhaul part 5, 2026-12-26):
#  - Faces: the paintings of one or two champions in one cut-corner plate, two of them parted by a slanting metal line
#    (with VS on a medal where they fought each other): Battles > History and Runs;
#  - Mark: a medal with a number on it, or a tick once it is done: lessons, the stronghold's levels.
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
