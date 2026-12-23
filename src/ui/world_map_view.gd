extends Control
# A painted world map that fills its area (src/content/world_maps.gd, art/maps/*.jpg): the whole picture fits the
# room right of `inset_left` (so the side tiles never cover a pin), a dimmed copy covers the rest of the area so there
# are no empty bars, and pins (Pin buttons, children of this control) sit at their places' picture fractions. Pins
# move with the picture when the area changes size.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const DarkUI = preload("res://src/ui/dark_ui.gd")

var art_file = ""
var inset_left = 0.0
var inset_right = 0.0
var inset_top = 0.0   # (the upright layout: the side tiles are a row above the map)
var pins = []   # [[Pin, Vector2 fraction]]

func setup(picture: String) -> Control:
	art_file = picture
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_place_pins)
	return self

# A layer between the painting and the pins (the Encroaching Dark's smoke).
func add_veil(veil: Control):
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.place()

func add_pin(pin: Control, at: Vector2):
	add_child(pin)
	pins.append([pin, at])
	_place_pins()

# Where the whole picture is drawn: as big as fits the room between the insets, centred there.
func picture_rect(tex_size: Vector2) -> Rect2:
	var room = Rect2(inset_left, inset_top, max(1.0, size.x - inset_left - inset_right), max(1.0, size.y - inset_top))
	var ts = tex_size if tex_size.x > 0 else Vector2(1536, 1024)
	var k = min(room.size.x / ts.x, room.size.y / ts.y)
	var s = ts * k
	return Rect2(room.position + (room.size - s) / 2.0, s)

func _place_pins():
	var r = picture_rect(Vector2(1536, 1024))
	for p in pins:
		var pin = p[0]
		if is_instance_valid(pin):
			pin.position = (r.position + r.size * p[1] - Vector2(pin.custom_minimum_size.x * 0.5, Pin.CREST_Y)).round()
	queue_redraw()

func _draw():
	var tex = CardWidget.texture_for(self, art_file, 1536) if art_file != "" else null
	var area = Rect2(Vector2.ZERO, size)
	draw_rect(area, Color("#05081a"))
	if tex == null:
		return
	var ts = tex.get_size()
	# the dimmed copy that covers the whole area
	var k = max(size.x / ts.x, size.y / ts.y)
	var src = size / k
	draw_texture_rect_region(tex, area, Rect2((ts - src) / 2.0, src), Color(0.32, 0.34, 0.45))
	# the whole picture, with soft dark edges where it meets the dimmed copy
	var r = picture_rect(ts)
	draw_texture_rect(tex, r, false)
	var fade = 46.0
	for i in range(8):
		var t = float(i) / 8.0
		var a = 0.42 * (1.0 - t)
		var w = fade / 8.0
		draw_rect(Rect2(r.position.x + w * i, r.position.y, w, r.size.y), Color(0.02, 0.03, 0.08, a))
		draw_rect(Rect2(r.end.x - w * (i + 1), r.position.y, w, r.size.y), Color(0.02, 0.03, 0.08, a))

# A place on the map: a round crest medallion with the place's name on a dark plate under it and the champion's
# progress there ("2/3"). Gold rim when chosen, a lock when nothing there can be played yet.
class Pin extends Button:
	const CREST_Y = 32.0   # the crest's centre from the pin's top: the point that sits on the place
	var label = ""
	var region = ""
	var progress_text = ""
	var chosen = false
	var locked = false
	var glow = false   # the champion's next Journey leg is here
	var dark = {}      # what the Encroaching Dark does here (DarkUI.pin_state)

	func setup_pin(name_text, region_name, progress_line, is_locked) -> Button:
		label = str(name_text)
		region = str(region_name)
		progress_text = str(progress_line)
		locked = is_locked
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(176, 126)
		size = custom_minimum_size
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		tooltip_text = label + ("  -  " + progress_text if progress_text != "" else "")
		return self

	func _draw():
		var c = Vector2(size.x / 2.0, CREST_Y)
		var r = 25.0
		var hot = is_hovered() or chosen
		if glow:
			for i in range(5):
				draw_circle(c, r + 14 - i * 2.5, Color(1.0, 0.82, 0.4, 0.07 + 0.03 * i))
		draw_circle(c + Vector2(0, 3), r + 4, Color(0, 0, 0, 0.55))
		if dark.has("level") or dark.has("next"):
			for i in range(4):
				draw_circle(c, r + 12 - i * 2.5, Color(DarkUI.VIOLET, 0.08 + (0.05 * i if dark.has("level") else 0.02 * i)))
		draw_circle(c, r + 3, UITheme.GOLD_BRIGHT if hot else UITheme.GOLD_DIM if not dark.has("level") else DarkUI.VIOLET)
		draw_circle(c, r, Color("#0b1030"))
		if locked:
			_lock(c, r * 0.55)
		else:
			RegionIcon.draw_crest(self, c, r * 0.72, region)
		if dark.has("level"):   # its crest lies in shadow; the suns are the wins that will free it
			draw_circle(c, r, Color(0.05, 0.0, 0.12, 0.45))
			for i in range(int(dark["need"])):
				var ang = PI / 2.0 + (i - (int(dark["need"]) - 1) / 2.0) * -0.62
				DarkUI.Pips.sun(self, c + Vector2.from_angle(ang) * (r + 3), 3.6, i < int(dark["wins"]), DarkUI.DAWN)
		elif dark.has("next"):   # the Dark closes round it, a third with every run
			draw_arc(c, r + 6, -PI / 2.0, -PI / 2.0 + TAU * clamp(1.0 - 0.3 * int(dark["next"]), 0.12, 0.95), 40, DarkUI.VIOLET, 3.0, true)
		elif dark.has("dawn"):
			for i in range(int(dark["dawn"])):
				DarkUI.Pips.sun(self, c + Vector2(r * 0.8 + i * 13, -r * 0.8), 5.0, true, DarkUI.DAWN)
		var font = UITheme.display(700, 1)
		if font == null:
			font = get_theme_default_font()
		var fs = UITheme.fs(13 if UITheme.phone_pages else 13)
		var rows = label_lines(font, fs, size.x - 16)
		var tw = 0.0
		for line in rows:
			tw = max(tw, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var plate_w = min(size.x, tw + 16)
		var line_h = fs + 4
		var plate = Rect2(Vector2((size.x - plate_w) / 2.0, c.y + r + 6), Vector2(plate_w, line_h * rows.size() + 6))
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.03, 0.09, 0.86)
		sb.border_color = UITheme.GOLD if hot else Color(0.89, 0.72, 0.35, 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		draw_style_box(sb, plate)
		for i in rows.size():
			var lw = font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2((size.x - lw) / 2.0, plate.position.y + 3 + line_h * i + fs), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				UITheme.GOLD_BRIGHT if hot else UITheme.TEXT)
		if progress_text != "":
			# UI pass 71: the progress as a small pill under the name, its fill showing how far along this place is
			# (a bare "0/10" in thin gold was hard to read over the painting)
			var pf = UITheme.fs(12)
			var pw = font.get_string_size(progress_text, HORIZONTAL_ALIGNMENT_LEFT, -1, pf).x
			var pill = Rect2(Vector2((size.x - max(pw + 18, 52.0)) / 2.0, plate.end.y + 3), Vector2(max(pw + 18, 52.0), pf + 8))
			var pb = StyleBoxFlat.new()
			pb.bg_color = Color(0.02, 0.03, 0.09, 0.82)
			pb.set_corner_radius_all(int(pill.size.y / 2.0))
			draw_style_box(pb, pill)
			var part = progress_part(progress_text)
			if part > 0.0:
				var fill = StyleBoxFlat.new()
				fill.bg_color = Color(UITheme.GOLD, 0.38)
				fill.set_corner_radius_all(int(pill.size.y / 2.0))
				draw_style_box(fill, Rect2(pill.position, Vector2(max(pill.size.y, pill.size.x * part), pill.size.y)))
			var at = Vector2((size.x - pw) / 2.0, pill.position.y + pf + 2)
			draw_string(font, at, progress_text, HORIZONTAL_ALIGNMENT_LEFT, -1, pf, UITheme.GOLD_BRIGHT if part >= 1.0 else Color(0.92, 0.9, 0.84))

	# How far "a/b" is (0..1); 0 for any other text.
	static func progress_part(t: String) -> float:
		var bits = t.split("/")
		if bits.size() != 2 or not bits[0].strip_edges().is_valid_int() or not bits[1].strip_edges().is_valid_int():
			return 0.0
		var whole = int(bits[1])
		return clamp(float(int(bits[0])) / whole, 0.0, 1.0) if whole > 0 else 0.0

	# The name in capitals on one line, or two (split at the space nearest the middle) when one is wider than `room`.
	func label_lines(font, fs, room) -> Array:
		var t = label.to_upper()
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room or not t.contains(" "):
			return [t]
		var best = -1
		for i in t.length():
			if t[i] == " " and (best < 0 or abs(i - t.length() / 2) < abs(best - t.length() / 2)):
				best = i
		return [t.substr(0, best), t.substr(best + 1)]

	func _lock(c, s):
		draw_arc(c + Vector2(0, -s * 0.35), s * 0.45, PI, TAU, 12, UITheme.DIM, 2.5)
		draw_rect(Rect2(c + Vector2(-s * 0.65, -s * 0.3), Vector2(s * 1.3, s)), UITheme.DIM)
