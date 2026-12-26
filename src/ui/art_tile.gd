extends Button
# A picture tile for choosing things (adventures, modes): the picture fills the tile, a dark veil rises from the
# bottom, the title sits over it in the display face with a short line or two under it, and small tags (stars,
# region) ride along the top. The picture is cut to the shape of the game's plates (plate.gd) with a metal rim that is
# brightest at its corners; hovering or selecting turns it gold. A locked tile is dimmed and shows why. Drawn in code
# over our own pictures.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const WinSeal = preload("res://src/ui/win_seal.gd")
const Plate = preload("res://src/ui/plate.gd")

var title = ""
var lines = []          # small lines under the title (description, counts)
var art_file = ""       # picture path (ArtFolder); a gradient stands in without one
var tint = Color("#2a3a8c")   # gradient colour when there is no picture
var stars = 0           # filled stars shown at the top left (0 = none)
var star_total = 0
var tag = ""            # short text at the top right (region, NIGHTMARE)
var tag_color = Color("#e2b85a")
var crest = ""          # a region: its painted crest sits in the top right corner, the tag moves left of it
var locked_reason = ""  # non-empty: dimmed, with this under a lock
var selected = false
var seal = {}           # a win mark (WinMarks.seal): a rosette under the stars, in its tier's colour
var title_color = Color("#f3d48a")
var title_size = 20
var crown = false       # it is the head of a bigger plate: square at its foot, where the picture melts into the plate
var face = false        # a champion's painting: cut so that the face shows, whatever the tile's shape

const FACE_NEAR = 190.0
const CUT = 12.0   # how much of each corner is cut away
const DARK = Color(0.02, 0.03, 0.09)     # what the picture melts into under the words
const PLATE = Color(0.055, 0.072, 0.168)   # (a crown: the plate under it)

# The tile's outline, `d` inside its edge.
func _shape(d: float) -> PackedVector2Array:
	var pts = Plate.ring(size, min(CUT, min(size.x, size.y) * 0.5), d)
	if crown:   # square corners at the foot
		for q in [[6, 7, size.x - d], [9, 10, d]]:
			for i in [q[0], q[1]]:
				pts[i] = Vector2(q[2], size.y - d)
	return pts

# A picture cut to the outline `shape` of a control: `from` = the picture's point at its top left, `k` = how big it is drawn.
static func paint(on: CanvasItem, shape: PackedVector2Array, tex, from: Vector2, k: float, light: Color):
	var uv = PackedVector2Array()
	for p in shape:
		uv.append((from + p / k) / tex.get_size())
	on.draw_colored_polygon(shape, light, uv, tex)

# The dark that rises from the foot of a picture to `top`; `cut` = how much of the lower corners is cut away.
static func shade(on: CanvasItem, room: Vector2, top: float, dark: Color, cut: float):
	var low = room.y - cut
	var near = Color(dark, dark.a * (low - top) / max(1.0, room.y - top))
	on.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(room.x, top), Vector2(room.x, low), Vector2(room.x - cut, room.y),
		Vector2(cut, room.y), Vector2(0, low)]), PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), near, dark, dark, near]))

# The metal rim along an outline, brightest at the cut corners; gold while hovered or chosen.
static func metal(on: CanvasItem, rim: PackedVector2Array, lit: bool, middle = Color(0.75, 0.8, 0.95, 0.30), corner = Color(0.92, 0.86, 0.68, 0.75)):
	rim.append(rim[0])
	var cols = PackedColorArray()
	for i in range(rim.size()):
		var mid = i in Plate.MIDS
		cols.append((UITheme.GOLD if mid else UITheme.GOLD_BRIGHT) if lit else (middle if mid else corner))
	if lit:
		on.draw_polyline(rim, Color(UITheme.GOLD, 0.25), 7.0, true)
	on.draw_polyline_colors(rim, cols, 2.5 if lit else 1.5, true)

func setup(t, sub_lines = [], picture = "") -> Button:
	title = str(t)
	lines = sub_lines
	art_file = picture
	text = ""
	flat = true
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	resized.connect(queue_redraw)
	tooltip_text = title if locked_reason == "" else "%s: %s" % [title, locked_reason]
	return self

func _draw():
	var rect = Rect2(Vector2.ZERO, size)
	var hot = is_hovered() and locked_reason == ""
	var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
	var art = rect
	var shape = _shape(0.0)
	if tex != null:
		var ts = tex.get_size()
		var k = max(art.size.x / ts.x, art.size.y / ts.y)
		if face and size.x < size.y * 1.1:
			k *= clampf(FACE_NEAR / size.y, 1.0, 1.8)   # a small tall frame shows the face, not a tiny figure
		var src_size = art.size / k
		var from = (ts.y - src_size.y) * 0.35
		if face:   # the head stands in the upper part of the cut
			from = clampf(HeroPanel.face_top(art_file, tex) - src_size.y * 0.06, 0.0, ts.y - src_size.y)
		from = Vector2((ts.x - src_size.x) * 0.5, from)
		paint(self, shape, tex, from, k, Color(1, 1, 1) if locked_reason == "" else Color(0.45, 0.45, 0.55))
	else:
		var ground = PackedColorArray()
		for p in shape:
			ground.append(tint.lightened(0.15 * (1.0 - p.x / size.x)).lerp(Color("#060918"), p.y / size.y))
		draw_polygon(shape, ground)
	# the veil the words sit on
	var veil_top = art.position.y + art.size.y * 0.38
	var dark = Color(DARK, 0.92) if not crown else PLATE
	shade(self, size, veil_top, dark, CUT if not crown else 0.0)
	var narrow = art.size.x < 150.0   # a strip of tiles across an upright phone: closer letters, less edge
	var font = UITheme.display(700, 0 if narrow else 2)
	if font == null:
		font = get_theme_default_font()
	var body_font = get_theme_default_font()
	var pad = 8.0 if narrow else 14.0
	var y = art.end.y - pad
	var small = UITheme.fs(12)
	# lines bottom-up, then the title above them
	var shown = []
	for l in lines:
		if str(l) != "":
			shown.append(str(l))
	if locked_reason != "":
		shown = ["LOCKED  -  " + locked_reason]
	var room = art.size.x - pad * 2
	for i in range(shown.size() - 1, -1, -1):
		var col = UITheme.DIM if locked_reason == "" else UITheme.FAINT
		if i == 0 and locked_reason == "":
			col = Color(0.86, 0.86, 0.92)
		# the first line (a description) may wrap onto a second line; the rest stay on one
		var text_i = CardWidget._fit_text(body_font, shown[i], room, small, 2 if i == 0 else 1)
		var h = body_font.get_multiline_string_size(text_i, HORIZONTAL_ALIGNMENT_LEFT, room, small).y if i == 0 else body_font.get_height(small)
		var top_y = y - h + body_font.get_ascent(small)
		draw_multiline_string(body_font, Vector2(art.position.x + pad, top_y), text_i, HORIZONTAL_ALIGNMENT_LEFT, room, small, 2, col)
		y -= h + 1
	var tfs = UITheme.fs(title_size)
	var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
	while tw > art.size.x - pad * 2 and tfs > (10 if narrow else 12):
		tfs -= 1
		tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
	y -= 4
	tfs = int(min(tfs, max(11.0, (y - art.position.y) * 0.95)))   # (a low tile: the title stays inside it)
	draw_string_outline(font, Vector2(art.position.x + pad, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, 4, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(art.position.x + pad, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs,
		title_color if locked_reason == "" else Color(title_color, 0.55))
	# top: stars on the left, a tag on the right, a lock in the middle when locked
	if star_total > 0:
		for i in range(star_total):
			var c = art.position + Vector2(18 + i * 18, 18)
			var pts = PackedVector2Array()
			for kk in range(11):
				var rad = 7.5 if kk % 2 == 0 else 3.2
				var ang = -PI / 2 + TAU * kk / 10.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Color(0, 0, 0, 0.45) if i >= stars else Color("#e2b85a"))
			draw_polyline(pts, Color("#e2b85a") if i < stars else Color(0.8, 0.8, 0.9, 0.6), 1.1, true)
	if not seal.is_empty() and locked_reason == "":
		var sc = art.position + Vector2(22, 46 if star_total > 0 else 22)
		WinSeal.draw(self, sc, 14.0, int(seal.get("tier", 1)))
		var sf = UITheme.fs(11)
		var label = str(seal.get("name", "Won")).to_upper()
		draw_string_outline(body_font, sc + Vector2(20, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, 3, Color(0, 0, 0, 0.85))
		draw_string(body_font, sc + Vector2(20, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, WinSeal.colour(int(seal.get("tier", 1))))
	var tag_right = art.end.x - 10
	if crest != "":
		var ct = RegionIcon.painted_texture(crest)
		var side = clamp(art.size.y * 0.3, 34.0, 64.0)
		var cr = Rect2(art.end.x - side - 6, art.position.y + 4, side, side)
		if ct != null:
			draw_texture_rect(ct, cr, false, Color(1, 1, 1) if locked_reason == "" else Color(0.5, 0.5, 0.6))
		else:
			RegionIcon.draw_crest(self, cr.get_center(), side / 2.3, crest)
		tag_right = cr.position.x - 4
	if tag != "":
		var tf = UITheme.fs(11)
		var w = body_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tf).x + 16
		var chip = Rect2(tag_right - w, art.position.y + 9, w, 20)
		var cs = StyleBoxFlat.new()
		cs.bg_color = Color(0.02, 0.03, 0.10, 0.85)
		cs.border_color = Color(tag_color, 0.8)
		cs.set_border_width_all(1)
		cs.set_corner_radius_all(10)
		cs.corner_detail = 1
		draw_style_box(cs, chip)
		draw_string(body_font, Vector2(chip.position.x + 8, chip.position.y + 14), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tf, tag_color)
	if locked_reason != "":
		var c = rect.get_center() - Vector2(0, 12)
		draw_circle(c, 18, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(c + Vector2(-8, -2), Vector2(16, 12)), Color(0.75, 0.75, 0.82))
		draw_arc(c + Vector2(0, -3), 5.5, PI, TAU, 12, Color(0.75, 0.75, 0.82), 2.0, true)
	if crown and not (hot or selected):
		return   # (the plate's own rim runs round it)
	# rim: thin metal, brightest where the corners are cut; gold and brighter when hovered or chosen
	metal(self, _shape(1.0), hot or selected)
