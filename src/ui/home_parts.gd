extends RefCounted
# The home screen's drawn parts (Thomas, 2026-12-08: "this is the design i am after for both pc and phone"): a left
# rail of icon buttons, a row of sub-menu pills along the top and one big picture panel with PLAY. The layout and
# flow follow the PoC home; every shape, icon and word is our own, drawn in code over our own pictures.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const RAIL_W = 116
const PHONE_RAIL_W = 112
const UPRIGHT_BAR_ROW = 64   # upright phones: the rail is a tab bar of two rows this tall along the foot

# The rail's dark strip with a thin gold edge on the right.
# `bottom`: the upright phone's tab bar along the foot of the screen, its gold edge on top.
class Rail extends Control:
	var bottom = false
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]),
			PackedColorArray([Color(0.02, 0.03, 0.09, 0.94), Color(0.04, 0.05, 0.13, 0.90), Color(0.04, 0.05, 0.13, 0.90), Color(0.02, 0.03, 0.09, 0.94)]))
		if bottom:
			draw_line(Vector2(0, 0), Vector2(size.x, 0), Color(UITheme.GOLD, 0.45), 1.0)
			draw_line(Vector2(0, 3), Vector2(size.x, 3), Color(UITheme.GOLD, 0.12), 1.0)
			return
		draw_line(Vector2(size.x - 1, 0), Vector2(size.x - 1, size.y), Color(UITheme.GOLD, 0.45), 1.0)
		draw_line(Vector2(size.x - 4, 0), Vector2(size.x - 4, size.y), Color(UITheme.GOLD, 0.12), 1.0)

# One rail entry: a drawn icon over a short caption. The open section glows gold with a bar on its left edge; a
# number badge (quests to claim) sits on the icon's top right.
class RailButton extends Button:
	var icon_kind = "home"
	var caption = ""
	var chosen = false
	var badge = 0
	var hover_sound = Callable()
	func setup_rail(kind, cap, h) -> Button:
		icon_kind = kind
		caption = cap
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		tooltip_text = cap.capitalize()
		custom_minimum_size = Vector2(0, h)
		set_meta("compact", true)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		mouse_entered.connect(func():
			if hover_sound.is_valid():
				hover_sound.call())
		return self
	func _draw():
		var hot = is_hovered() or chosen
		if chosen:
			draw_rect(Rect2(Vector2(6, 4), Vector2(size.x - 14, size.y - 8)), Color(UITheme.GOLD, 0.10))
			draw_rect(Rect2(Vector2(0, 8), Vector2(4, size.y - 16)), UITheme.GOLD)
		var col = UITheme.GOLD_BRIGHT if hot else Color(0.78, 0.70, 0.52, 0.92)
		var font = UITheme.display(700, 2)
		if font == null:
			font = get_theme_default_font()
		var fsz = UITheme.fs(11) if not UITheme.phone_pages else 13
		var text_h = fsz + 4
		var icon_box = min(size.y - text_h - 10, 34.0)
		var c = Vector2(size.x / 2.0 - 2, 6 + icon_box / 2.0 + max(0.0, (size.y - text_h - 10 - icon_box) / 2.0))
		RailIcons.draw(self, icon_kind, c, icon_box * 0.5, col)
		var tw = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var ty = size.y - 7
		draw_string(font, Vector2((size.x - 2 - tw) / 2.0, ty), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(col, 1.0 if hot else 0.85))
		if badge > 0:
			var b = c + Vector2(icon_box * 0.55, -icon_box * 0.45)
			draw_circle(b, 10, Color("#c0392b"))
			draw_arc(b, 10, 0, TAU, 20, Color(1, 1, 1, 0.7), 1.2, true)
			var s = str(badge) if badge < 100 else "99"
			var bf = get_theme_default_font()
			var w = bf.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(bf, b + Vector2(-w / 2.0, 4.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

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

# The big picture panel: the picture fills it (cut to cover), a veil rises from the left and the bottom so the words
# and PLAY read over any picture, and a thin gold rim goes round it.
class Hero extends Control:
	var art_file = ""
	func _ready():
		resized.connect(queue_redraw)
		clip_contents = true
	func _draw():
		var rect = Rect2(Vector2.ZERO, size)
		var body = StyleBoxFlat.new()
		body.bg_color = Color("#0a0f26")
		body.set_corner_radius_all(12)
		draw_style_box(body, rect)
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		var art = rect.grow(-2)
		if tex != null:
			var ts = tex.get_size()
			var k = max(art.size.x / ts.x, art.size.y / ts.y)
			var src = art.size / k
			draw_texture_rect_region(tex, art, Rect2(Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * 0.4), src))
		var dark = Color(0.02, 0.03, 0.09, 0.92)
		var mid = art.position.x + art.size.x * 0.55
		draw_polygon(PackedVector2Array([art.position, Vector2(mid, art.position.y), Vector2(mid, art.end.y), Vector2(art.position.x, art.end.y)]),
			PackedColorArray([Color(dark, 0.75), Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.9)]))
		var low = art.position.y + art.size.y * 0.5
		draw_polygon(PackedVector2Array([Vector2(art.position.x, low), Vector2(art.end.x, low), art.end, Vector2(art.position.x, art.end.y)]),
			PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.8), Color(dark, 0.95)]))
		var rim = StyleBoxFlat.new()
		rim.draw_center = false
		rim.border_color = Color(UITheme.GOLD, 0.55)
		rim.set_border_width_all(1)
		rim.set_corner_radius_all(12)
		draw_style_box(rim, rect)

# A sub-menu pill along the top: rounded, dark glass, gold when it is the open one.
static func pill(row, text, callback, chosen = false, tip = "") -> Button:
	var b = Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("compact", true)
	var h = 60 if UITheme.phone_pages else 42
	var upright = UITheme.phone_pages and UITheme.upright   # (upright: the pills wrap under the wordmark)
	if upright:
		h = 50
	b.custom_minimum_size = Vector2(0, h)
	var f = UITheme.display(700, 3)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", (13 if upright else 15) if UITheme.phone_pages else UITheme.fs(14))
	for st in ["normal", "hover", "pressed"]:
		var on = chosen or st != "normal"
		var box = UITheme.glow_box(Color(0.10, 0.08, 0.03, 0.92) if chosen else Color(0.03, 0.05, 0.15, 0.80), Color(UITheme.GOLD, 0.95 if on else 0.45),
			Color(UITheme.GOLD, 0.25 if on else 0.0), 1, h / 2, 6 if on else 0)
		box.content_margin_left = (12 if upright else 14) if UITheme.phone_pages else 16
		box.content_margin_right = box.content_margin_left
		b.add_theme_stylebox_override(st, box)
	b.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if chosen else UITheme.TEXT)
	b.add_theme_color_override("font_hover_color", UITheme.GOLD_BRIGHT)
	b.pressed.connect(callback)
	row.add_child(b)
	return b

# The big PLAY button: filled gold with dark letters, brighter on hover.
static func gold_button(b):
	b.set_meta("primary", true)   # the page's main button: where the keyboard starts (KeyNav)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var box = StyleBoxFlat.new()
		box.bg_color = {"normal": Color("#c99a3e"), "hover": Color("#e2b85a"), "pressed": Color("#a77d2c"), "disabled": Color("#5a4a2a")}[st]
		box.border_color = Color("#f6dc96")
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		box.shadow_color = Color(UITheme.GOLD, 0.35 if st == "hover" else 0.18)
		box.shadow_size = 10 if st == "hover" else 5
		box.content_margin_left = 24
		box.content_margin_right = 24
		b.add_theme_stylebox_override(st, box)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("#1a1206"))
