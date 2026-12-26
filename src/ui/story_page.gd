extends RefCounted
# A finished run drawn as a story (2026-12-22, src/progression/run_story.gd says what is in it): the scenes as the
# panels of a painted comic page with slanted gutters, your Nexus along the road with the scenes' numbers on it, and
# the final deck. Everything is drawn in code over pictures the game already has.
# Used by the run's end page (xp_results.gd) and the open recap in Battles > Runs (run_history_screen.gd).
#   build(ui, parent, data, reveal) - data {"story", "battles", "deck"}: adds the parts to a column
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const RunStory = preload("res://src/progression/run_story.gd")

const CELL = 236.0          # a scene is about this wide at least: how many stand in a row
const ROW_H = 176.0         # the least height of a row of scenes
const ROW_H_PHONE = 208.0
const GUTTER = 7.0
const SLANT = 18.0
const WIDER = {"best_turn": 1.35, "toughest": 1.15, "end_won": 1.3, "end_lost": 1.2}
const STEP = 0.32           # seconds between one scene and the next turning up
const FIRST = 0.25

static func build(ui, parent: Control, data: Dictionary, reveal := false) -> Control:
	var phone = UITheme.phone_pages
	var scenes = data.get("story", [])
	var comic = Comic.new()
	comic.name = "StoryComic"
	comic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(comic)
	for i in range(scenes.size()):
		var p = Scene.new()
		p.setup(ui, scenes[i], i + 1)
		comic.add_child(p)
		comic.kinds.append(str(scenes[i].get("k", "")))
	comic.row_h = ROW_H if not phone else ROW_H_PHONE
	var road = null
	var stops = RunStory.road(data.get("battles", []))
	if stops.size() > 1 and stops.any(func(s): return s["left"] >= 0.0):
		_head(ui, parent, "YOUR NEXUS ALONG THE ROAD", "%d of %d battles won" % [stops.filter(func(s): return s["won"]).size(), stops.size()])
		road = Road.new()
		road.name = "StoryRoad"
		road.setup(stops, scenes)
		parent.add_child(road)
	var deck = data.get("deck", []).filter(func(e): return ui.db.cards.has(e["id"]) or ui.db.materialize(str(e["id"])))
	if not deck.is_empty():
		var n = 0
		var fresh = 0
		for e in deck:
			n += int(e["n"])
			fresh += int(e["n"]) if e.get("new", false) else 0
		_head(ui, parent, "YOUR FINAL DECK", "%d cards%s" % [n, ", %d joined on the road" % fresh if fresh > 0 else ""], fresh > 0)
		var flow = HFlowContainer.new()
		flow.name = "StoryDeck"
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		parent.add_child(flow)
		for e in deck:
			flow.add_child(DeckTile.new().setup(ui, e))
	if reveal and comic.is_inside_tree() and ui.effects_level() != "off":
		_reveal(ui, comic, road)
	return comic

# "YOUR FINAL DECK    31 cards, 9 joined on the road  *"
static func _head(ui, parent, text: String, note: String, starred := false):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	UITheme.caption(ui._add_label(row, text, 12))
	var l = ui._add_label(row, note, 12, UITheme.DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if starred:   # the mark those cards carry
		row.add_child(StatIcon.make("star", 12))

# The scenes turn up one after another, each settling from slightly too big; then the road draws itself.
static func _reveal(ui, comic, road):
	var full = ui.effects_level() == "full" and not UITheme.reduced_motion
	var at = FIRST
	for s in comic.get_children():
		s.modulate.a = 0.0
		var t = s.create_tween()
		t.tween_interval(at)
		t.tween_callback(func(): ui.sfx("page"))
		t.tween_property(s, "modulate:a", 1.0, 0.22)
		if full:
			s.zoom = 1.16
			s.flash = 0.7
			t.parallel().tween_property(s, "zoom", 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(s, "flash", 0.0, 0.45)
		at += STEP
	if road != null:
		road.drawn = 0.0
		var t = road.create_tween()
		t.tween_interval(at)
		t.tween_property(road, "drawn", 1.0, 1.2).set_trans(Tween.TRANS_SINE)

# How many scenes each row holds (pure, tested): up to four on a wide page, with the fuller rows at the end, and pairs on
# a narrow one with an odd ending on a row of its own.
static func rows_of(n: int, width: float) -> Array:
	var most = clampi(int(width / CELL), 2, 4)
	var out = []
	if most == 2:
		while n > 0:
			out.append(min(2, n))
			n -= 2
		return out
	var rows = ceili(float(n) / most) if n <= 3 else max(2, ceili(float(n) / most))
	for i in range(rows):
		out.append(n / rows + (1 if i >= rows - n % rows else 0))
	return out

# The corners of every scene (pure, tested): [top left, top right, bottom right, bottom left] each, inside `size`.
static func frames(kinds: Array, size: Vector2) -> Array:
	var out = []
	var rows = rows_of(kinds.size(), size.x)
	if rows.is_empty():
		return out
	var h = (size.y - GUTTER * (rows.size() - 1)) / rows.size()
	var k = 0
	for r in range(rows.size()):
		var y = r * (h + GUTTER)
		var total = 0.0
		for i in range(rows[r]):
			total += float(WIDER.get(kinds[k + i], 1.0))
		var room = size.x - GUTTER * (rows[r] - 1)
		var x = 0.0
		var lean = 0.0   # how far the edge between two scenes leans, at its top (and the other way at its foot)
		for i in range(rows[r]):
			var w = room * float(WIDER.get(kinds[k + i], 1.0)) / total
			var last = i == rows[r] - 1
			var next = 0.0 if last else (SLANT / 2.0 if (r + i) % 2 == 0 else -SLANT / 2.0)
			var right = size.x if last else x + w
			out.append(PackedVector2Array([Vector2(x + lean, y), Vector2(right + next, y), Vector2(right - next, y + h), Vector2(x - lean, y + h)]))
			x = right + GUTTER
			lean = next
		k += rows[r]
	return out

# The page of scenes: lays its Scene children out by frames().
class Comic extends Container:
	const Page = preload("res://src/ui/story_page.gd")
	var kinds = []
	var row_h = 176.0
	func _get_minimum_size() -> Vector2:
		var rows = Page.rows_of(kinds.size(), size.x).size()
		return Vector2(0, rows * row_h + Page.GUTTER * max(0, rows - 1))
	func _notification(what):
		if what == NOTIFICATION_RESIZED:
			update_minimum_size()
		elif what == NOTIFICATION_SORT_CHILDREN:
			var f = Page.frames(kinds, size)
			for i in range(min(f.size(), get_child_count())):
				get_child(i).place(f[i])

# One scene: the picture cut to its slanted frame, its tag with the scene's number, and its words over a dark foot.
class Scene extends Button:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const StatIcon = preload("res://src/ui/stat_icon.gd")
	const RunStory = preload("res://src/progression/run_story.gd")
	var ui
	var number = 1
	var tint = Color.WHITE
	var art_file = ""
	var card = ""
	var corners = PackedVector2Array()
	var words = null
	var tag = null
	var sign = null
	var zoom = 1.0:
		set(v):
			zoom = v
			queue_redraw()
	var flash = 0.0:
		set(v):
			flash = v
			queue_redraw()

	func setup(main_ui, m: Dictionary, n: int) -> Control:
		ui = main_ui
		number = n
		name = "StoryScene%d" % n
		var row = RunStory.KINDS.get(str(m.get("k", "")), {})
		tint = Color(str(row.get("tint", RunStory.GOLD)))
		var pic = str(m.get("pic", ""))
		art_file = RunStory.picture(ui.db, pic)
		if pic.begins_with("card:") and ui.db.cards.has(pic.substr(5)):
			card = pic.substr(5)
			set_meta("zoom_card", card)
			pressed.connect(func(): ui.open_card_zoom(ui._card_info(card)))
		else:
			focus_mode = Control.FOCUS_NONE   # nothing to open: only a picture
			mouse_filter = Control.MOUSE_FILTER_IGNORE
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		var phone = UITheme.phone_pages
		if art_file == "":   # no picture: its sign, big and quiet
			sign = StatIcon.make(str(row.get("icon", "star")), 72, Color(tint, 0.4))
			add_child(sign)
		tag = Label.new()
		tag.text = str(m.get("tag", ""))
		UITheme.heading(tag, 11 if not phone else 12, tint.lightened(0.25), 2, 600)
		tag.add_theme_constant_override("outline_size", 4)
		tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tag)
		words = VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_END
		words.add_theme_constant_override("separation", 1)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(words)
		var title = Label.new()
		title.name = "SceneTitle"
		title.text = str(m.get("title", ""))
		var big = str(m.get("k", "")) == "best_turn"
		UITheme.heading(title, 27 if big else (20 if title.text.length() < 22 else 17), Color("#fff3d8"), 1, 800)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.max_lines_visible = 2
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		title.add_theme_constant_override("shadow_offset_y", 2)
		title.add_theme_constant_override("line_spacing", 0)   # (a Label with less counts one line too few)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(title)
		var text = Label.new()
		text.name = "SceneText"
		text.text = str(m.get("text", ""))
		text.add_theme_font_size_override("font_size", UITheme.fs(13))
		text.add_theme_color_override("font_color", Color("#e6e2d8"))
		text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		text.add_theme_constant_override("line_spacing", 0)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.max_lines_visible = 4
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(text)
		return self

	# Takes the frame's corners (in the page's space): the control is its bounding box.
	func place(c: PackedVector2Array):
		var x0 = min(c[0].x, c[3].x)
		var x1 = max(c[1].x, c[2].x)
		var p = get_parent()
		p.fit_child_in_rect(self, Rect2(x0, c[0].y, x1 - x0, c[2].y - c[0].y))
		corners = PackedVector2Array()
		for v in c:
			corners.append(v - Vector2(x0, c[0].y))
		var h = corners[2].y
		var left = max(corners[0].x, corners[3].x) + 12
		var right = min(corners[1].x, corners[2].x) - 12
		words.position = Vector2(left, 28)
		words.size = Vector2(right - left, h - 38)
		tag.position = Vector2(corners[0].x + 34, (27 - tag.get_combined_minimum_size().y) / 2.0)
		if sign != null:
			sign.position = Vector2((x1 - x0) / 2 - 36, h * 0.3 - 28)
			sign.size = Vector2(72, 72)
		pivot_offset = Vector2(x1 - x0, h) / 2
		queue_redraw()

	func _has_point(p: Vector2) -> bool:
		return corners.size() == 4 and Geometry2D.is_point_in_polygon(p, corners)

	# The frame's left and right edge at height y.
	func _at(y: float) -> Array:
		var f = y / max(1.0, corners[2].y)
		return [lerpf(corners[0].x, corners[3].x, f), lerpf(corners[1].x, corners[2].x, f)]

	func _band(y0: float, y1: float, a: Color, b: Color):
		var t = _at(y0)
		var u = _at(y1)
		draw_polygon(PackedVector2Array([Vector2(t[0], y0), Vector2(t[1], y0), Vector2(u[1], y1), Vector2(u[0], y1)]), PackedColorArray([a, a, b, b]))

	func _draw():
		if corners.size() < 4:
			return
		var h = corners[2].y
		draw_colored_polygon(corners, Color(0.05, 0.05, 0.09).lerp(tint, 0.10))
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var cut = Vector2(size.x, h) / max(size.x / ts.x, h / ts.y) / zoom
			var from = Vector2((ts.x - cut.x) / 2, (ts.y - cut.y) * CardWidget.art_focus(art_file, tex, size.x / max(1.0, h)))
			var uvs = PackedVector2Array()
			for v in corners:
				uvs.append((from + v / Vector2(size.x, h) * cut) / ts)
			draw_colored_polygon(corners, Color.WHITE, uvs, tex)
		var dark = Color(0.02, 0.02, 0.05)
		if tag != null:   # its tag on a dark plate, cut like the frame
			var foot = _at(27.0)[0]
			var to = tag.position.x + tag.get_combined_minimum_size().x + 12
			var plate = PackedVector2Array([corners[0], Vector2(min(to + 9, corners[1].x), 0), Vector2(min(to, corners[1].x), 27), Vector2(foot, 27)])
			draw_colored_polygon(plate, Color(dark, 0.86))
			draw_line(plate[3], plate[2], Color(tint, 0.8), 1.5)
		var top = clamp(h - 10 - words.get_combined_minimum_size().y, 36.0, h * 0.8)   # the dark foot is as tall as the words
		_band(max(20.0, top - 46), top + 8, Color(dark, 0.0), Color(dark, 0.72))
		_band(top + 8, h, Color(dark, 0.72), Color(dark, 0.94))
		if flash > 0.0:
			draw_colored_polygon(corners, Color(1.0, 0.92, 0.75, flash * 0.5))
		# the scene's number, as it stands on the road below
		var c = Vector2(corners[0].x + 18, 14)
		draw_circle(c, 11, Color(dark, 0.9))
		draw_arc(c, 11, 0, TAU, 28, tint, 1.5, true)
		var f = UITheme.ui_font(600, 0)
		if f != null:
			var s = str(number)
			draw_string(f, c + Vector2(-f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2, 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff3d8"))
		var edge = corners.duplicate()
		edge.append(corners[0])
		var hot = card != "" and is_hovered()
		draw_polyline(edge, Color(tint, 0.95 if hot else 0.45), 2.0 if hot else 1.5, true)

# Your Nexus along the road: one mark per battle, as high as your Nexus stood after it, with a thread down to the
# lowest it got in the fight, and the scenes' numbers under the battles they happened in.
class Road extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const TOP = 14.0
	const FOOT = 26.0
	var stops = []
	var marks = {}   # battle index -> [scene numbers]
	var drawn = 1.0:
		set(v):
			drawn = v
			queue_redraw()

	func setup(list: Array, scenes: Array):
		stops = list.duplicate(true)
		var last = 1.0
		for s in stops:   # (a battle from before this was recorded keeps the height of the one before)
			if s["left"] < 0.0:
				s["left"] = last
				s["low"] = last
			last = s["left"]
		for i in range(scenes.size()):
			var at = clampi(int(scenes[i].get("at", 0)) - 1, 0, stops.size() - 1)
			if int(scenes[i].get("at", 0)) >= 1:
				marks[at] = marks.get(at, []) + [i + 1]
		custom_minimum_size = Vector2(0, 96 if not UITheme.phone_pages else 104)
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = " "   # _get_tooltip names the battle under the mouse

	func _x(i: int) -> float:
		return 22.0 + (size.x - 44.0) * (float(i) / max(1, stops.size() - 1))

	func _y(share: float) -> float:
		return TOP + (size.y - TOP - FOOT) * (1.0 - share)

	func _get_tooltip(p: Vector2) -> String:
		var i = clampi(int(round((p.x - 22.0) / max(1.0, size.x - 44.0) * (stops.size() - 1))), 0, stops.size() - 1)
		var s = stops[i]
		return "%s: %s in %d round%s, Nexus at %d%%" % [s["name"], "won" if s["won"] else "lost", s["rounds"], "" if s["rounds"] == 1 else "s", int(round(s["left"] * 100))]

	func _draw():
		var base = size.y - FOOT
		draw_line(Vector2(0, base), Vector2(size.x, base), Color(1, 1, 1, 0.12), 1.0)
		draw_line(Vector2(0, TOP), Vector2(size.x, TOP), Color(1, 1, 1, 0.06), 1.0)
		var upto = drawn * max(1, stops.size() - 1)
		var pts = PackedVector2Array()
		for i in range(stops.size()):
			var p = Vector2(_x(i), _y(stops[i]["left"]))
			if float(i) <= upto:
				pts.append(p)
			elif i > 0 and float(i - 1) < upto:
				pts.append(pts[-1].lerp(p, upto - (i - 1)))
				break
		var line = Color("#6fc3ff")
		for i in range(1, pts.size()):
			draw_polygon(PackedVector2Array([pts[i - 1], pts[i], Vector2(pts[i].x, base), Vector2(pts[i - 1].x, base)]),
				PackedColorArray([Color(line, 0.24), Color(line, 0.24), Color(line, 0.02), Color(line, 0.02)]))
		if pts.size() > 1:
			draw_polyline(pts, line, 2.5, true)
		var gap = (size.x - 44.0) / max(1, stops.size() - 1)
		var r = clamp(gap * 0.2, 3.0, 6.0)
		var font = UITheme.ui_font(600, 0)
		for i in range(stops.size()):
			if float(i) > upto + 0.001:
				break
			var s = stops[i]
			var p = Vector2(_x(i), _y(s["left"]))
			if s["low"] < s["left"]:
				draw_line(p, Vector2(p.x, _y(s["low"])), Color("#ff8a5c", 0.75), 1.5)
				draw_line(Vector2(p.x - 3, _y(s["low"])), Vector2(p.x + 3, _y(s["low"])), Color("#ff8a5c", 0.75), 1.5)
			var col = Color("#e07a7a") if not s["won"] else {"boss": Color("#f0c860"), "miniboss": Color("#f0c860"), "elite": Color("#ffb85a")}.get(s["type"], Color("#bfe4ff"))
			if not s["won"]:
				draw_line(p - Vector2(r, r), p + Vector2(r, r), col, 3.0, true)
				draw_line(p - Vector2(r, -r), p + Vector2(r, -r), col, 3.0, true)
			elif s["type"] in ["boss", "miniboss", "elite"]:
				var q = r * (1.7 if s["type"] == "boss" else 1.35)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -q), p + Vector2(q, 0), p + Vector2(0, q), p + Vector2(-q, 0)]), col)
			else:
				draw_circle(p, r, col)
			if marks.has(i) and font != null:   # the scenes that happened here
				var w = 17.0
				var x = clamp(p.x - w * marks[i].size() / 2.0, 0.0, size.x - w * marks[i].size())
				draw_line(Vector2(p.x, base), Vector2(p.x, base + 5), Color(UITheme.GOLD, 0.6), 1.0)
				for n in marks[i]:
					var c = Vector2(x + w / 2, base + 14)
					draw_circle(c, 8, Color(0.02, 0.02, 0.05, 0.9))
					draw_arc(c, 8, 0, TAU, 22, Color(UITheme.GOLD, 0.8), 1.0, true)
					draw_string(font, c + Vector2(-font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2, 4), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff3d8"))
					x += w

# One card of the final deck: its picture with cost, copies and items; a gold star when it joined on the road. A tap
# opens the full card view.
class DeckTile extends Button:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const TILE = Vector2(56, 74)
	const TILE_PHONE = Vector2(66, 86)
	var art_file = ""
	var cost = 0
	var copies = 1
	var fresh = false
	var items = 0
	var rim = Color.WHITE

	func setup(ui, e: Dictionary) -> Control:
		var id = str(e["id"])
		var c = ui.db.cards[id]
		name = "StoryCard"
		custom_minimum_size = TILE if not UITheme.phone_pages else TILE_PHONE
		art_file = ui.db.art_file(id)
		cost = int(c.get("cost", 0))
		copies = int(e.get("n", 1))
		fresh = bool(e.get("new", false))
		items = c.get("items", []).size()
		rim = Color("#ffd36a") if c.get("champion", false) else CardWidget.RARITY_GEMS.get(str(c.get("rarity", "")), Color("#7f88a8")).darkened(0.15)
		tooltip_text = "%s%s" % [c["name"], " x%d" % copies if copies > 1 else ""]
		set_meta("zoom_card", id)
		pressed.connect(func(): ui.open_card_zoom(ui._card_info(id)))
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		return self

	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.06, 0.11))
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var cut = size / max(size.x / ts.x, size.y / ts.y)
			draw_texture_rect_region(tex, r, Rect2(Vector2((ts.x - cut.x) / 2, (ts.y - cut.y) * CardWidget.art_focus(art_file, tex, size.x / size.y)), cut))
		var f = UITheme.ui_font(600, 0)
		draw_circle(Vector2(11, 11), 9, Color(0.03, 0.07, 0.20, 0.92))
		draw_arc(Vector2(11, 11), 9, 0, TAU, 24, Color("#6fb0ff"), 1.0, true)
		if f != null:
			draw_string(f, Vector2(11 - f.get_string_size(str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2, 16), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
			if copies > 1:
				var s = "x%d" % copies
				var w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_rect(Rect2(size.x - w - 8, size.y - 17, w + 8, 17), Color(0.02, 0.02, 0.05, 0.85))
				draw_string(f, Vector2(size.x - w - 4, size.y - 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#fff3d8"))
		for i in range(min(3, items)):   # a small hexagon per item it carries
			var c = Vector2(8, size.y - 9 - i * 11)
			var hex = PackedVector2Array()
			for k in range(6):
				hex.append(c + Vector2.from_angle(PI / 6 + k * PI / 3) * 5.0)
			draw_colored_polygon(hex, Color("#e0b070"))
		if fresh:
			var c = Vector2(size.x - 10, 10)
			var star = PackedVector2Array()
			for i in range(10):
				star.append(c + Vector2.from_angle(-PI / 2 + PI * i / 5.0) * (8.0 if i % 2 == 0 else 3.4))
			draw_circle(c, 9, Color(0.02, 0.02, 0.05, 0.75))
			draw_colored_polygon(star, Color("#f0d070"))
		draw_rect(r.grow(-1), Color(rim.lightened(0.3) if is_hovered() else rim, 1.0 if is_hovered() else 0.8), false, 2.0)
