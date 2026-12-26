extends Control
# A painted world map that fills its area (src/content/world_maps.gd, art/maps/*.jpg): the picture grows until it
# covers the room right of `inset_left`, as far as every place (`spots`) keeps room for its pin there, so the side
# tiles never cover a pin. Its edges melt into a dimmed copy that covers the rest of the area. Pins (Pin buttons,
# children of this control) sit at their places' picture fractions and move with the picture when the area changes size.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const DarkUI = preload("res://src/ui/dark_ui.gd")

var art_file = ""
var inset_left = 0.0
var inset_right = 0.0
var inset_top = 0.0   # (the upright layout: the side tiles are a row above the map)
var pins = []   # [[Pin, Vector2 fraction]]
var spots = Rect2(0, 0, 1, 1)   # the part of the picture that holds every place (fractions): it always stays in the room
const PIN_ROOM = [92.0, 44.0, 92.0, 104.0]   # what a pin needs left of, over, right of and under its place
const MELT = 96.0   # how wide the picture's edges melt into the dimmed copy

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

# The places the map will show (Vector2 fractions).
func set_spots(at: Array):
	if at.is_empty():
		return
	spots = Rect2(at[0], Vector2.ZERO)
	for v in at:
		spots = spots.expand(v)

# Where the whole picture is drawn: it covers the room between the insets when every place still fits there with its
# pin, else as big as they allow; never smaller than the whole picture in the room.
func picture_rect(tex_size: Vector2) -> Rect2:
	var room = Rect2(inset_left, inset_top, max(1.0, size.x - inset_left - inset_right), max(1.0, size.y - inset_top))
	var ts = tex_size if tex_size.x > 0 else Vector2(1536, 1024)
	var fit = min(room.size.x / ts.x, room.size.y / ts.y)
	var cover = max(room.size.x / ts.x, room.size.y / ts.y)
	var most = min((room.size.x - PIN_ROOM[0] - PIN_ROOM[2]) / max(1.0, spots.size.x * ts.x), (room.size.y - PIN_ROOM[1] - PIN_ROOM[3]) / max(1.0, spots.size.y * ts.y))
	var s = ts * max(fit, min(cover, most))
	var at = room.position + (room.size - s) / 2.0
	for axis in 2:
		if s[axis] > room.size[axis] + 0.5:   # the places in the middle of the room, the picture past both its ends
			var middle = room.position[axis] + (PIN_ROOM[axis] + room.size[axis] - PIN_ROOM[axis + 2]) / 2.0
			at[axis] = clampf(middle - spots.get_center()[axis] * s[axis], room.end[axis] - s[axis], room.position[axis])
	return Rect2(at, s)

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
	# the dimmed copy that covers the whole area, then the picture, whose edges melt into it
	var k = max(size.x / ts.x, size.y / ts.y)
	var src = size / k
	draw_texture_rect_region(tex, area, Rect2((ts - src) / 2.0, src), Color(0.2, 0.22, 0.32))
	_melted(tex, picture_rect(ts), area)
	if inset_left > 150.0:   # the side tiles stand on a shade, not on bright snow
		var edge = inset_left + 70.0
		var dark = Color(0.015, 0.025, 0.07, 0.72)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(edge, 0), Vector2(edge, size.y), Vector2(0, size.y)]),
			PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))

# The picture as one mesh of 3 x 3 pieces: whole in the middle, see-through at each edge that lies inside the area.
func _melted(tex, r: Rect2, area: Rect2):
	var low = [r.position.x, r.position.y]
	var high = [r.end.x, r.end.y]
	var xs = [low[0], low[0] + min(MELT, r.size.x / 3.0), high[0] - min(MELT, r.size.x / 3.0), high[0]]
	var ys = [low[1], low[1] + min(MELT, r.size.y / 3.0), high[1] - min(MELT, r.size.y / 3.0), high[1]]
	var pts = PackedVector2Array()
	var uvs = PackedVector2Array()
	var cols = PackedColorArray()
	for j in 4:
		for i in 4:
			var clear = (i == 0 and low[0] > area.position.x + 1) or (i == 3 and high[0] < area.end.x - 1) \
				or (j == 0 and low[1] > area.position.y + 1) or (j == 3 and high[1] < area.end.y - 1)
			pts.append(Vector2(xs[i], ys[j]))
			uvs.append((Vector2(xs[i], ys[j]) - r.position) / r.size)
			cols.append(Color(1, 1, 1, 0.0 if clear else 1.0))
	var tris = PackedInt32Array()
	for j in 3:
		for i in 3:
			var q = j * 4 + i
			tris.append_array([q, q + 1, q + 5, q, q + 5, q + 4] if (i + j) % 2 == 0 else [q, q + 1, q + 4, q + 1, q + 5, q + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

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
		sb.set_corner_radius_all(5)
		sb.corner_detail = 1   # (cut corners, as every plate has)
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
