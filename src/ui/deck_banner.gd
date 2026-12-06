extends Control
# A deck's picture strip in the astralab style (Play local tiles, the chosen-deck banner, Deckbuilder tiles):
# one champion's art across the whole strip, or two champions split by a gold diagonal, a dark fade along the
# bottom for the name, and region badges (small hexagons) in the top right corner.
# Drawing only: the name and counts are labels the caller lays on top.
const CardWidget = preload("res://src/ui/card_widget.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const SPLIT_TOP = 0.56      # where the gold diagonal meets the top edge (share of the width)
const SPLIT_BOTTOM = 0.44   # and the bottom edge
const FADE = 0.62           # the bottom fade starts this far down

var paths = []      # one or two picture files
var regions = []    # region names, drawn as badges top right
var dim = 0.0       # 0..1 darker (tiles that are not picked)
var strip = false   # a deck list row: dark on the left behind the name, the picture showing on the right
var _tex = []
var _tries = 0

func setup(art_paths: Array, region_names: Array = []) -> Control:
	paths = art_paths.slice(0, 2)
	regions = region_names.slice(0, 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = []
	for p in paths:
		_tex.append(null)
	set_process(true)
	queue_redraw()
	return self

func _process(_delta):
	# pictures decode on worker threads (CardWidget.card_texture): ask again until they are all in
	_tries += 1
	var missing = false
	for i in range(paths.size()):
		if _tex[i] == null and str(paths[i]) != "":
			_tex[i] = CardWidget.card_texture(paths[i], max(size.x, 171.0), is_inside_tree())
			if _tex[i] == null:
				missing = true
			else:
				queue_redraw()
	if not missing or _tries > 600:
		set_process(false)

func _draw():
	if _tex.size() < paths.size():
		return
	var w = size.x
	var h = size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("#141a36"))
	if paths.size() >= 2:
		var a = [Vector2(0, 0), Vector2(w * SPLIT_TOP, 0), Vector2(w * SPLIT_BOTTOM, h), Vector2(0, h)]
		var b = [Vector2(w * SPLIT_TOP, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * SPLIT_BOTTOM, h)]
		_draw_part(0, a, Rect2(0, 0, w * SPLIT_TOP, h))
		_draw_part(1, b, Rect2(w * SPLIT_BOTTOM, 0, w * (1.0 - SPLIT_BOTTOM), h))
		draw_line(Vector2(w * SPLIT_TOP, 0), Vector2(w * SPLIT_BOTTOM, h), Color(0, 0, 0, 0.55), 3.0, true)
		draw_line(Vector2(w * SPLIT_TOP, 0), Vector2(w * SPLIT_BOTTOM, h), Color(UITheme.GOLD, 0.95), 1.4, true)
	elif paths.size() == 1:
		_draw_part(0, [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)], Rect2(Vector2.ZERO, size))
	if strip:
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(0.02, 0.03, 0.08, 0.94), Color(0.02, 0.03, 0.08, 0.15), Color(0.02, 0.03, 0.08, 0.15), Color(0.02, 0.03, 0.08, 0.94)]))
		if dim > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08, dim))
		return
	# the fade under the name
	var top = h * FADE
	draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(w, top), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0.92), Color(0.02, 0.03, 0.08, 0.92)]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, h), Vector2(0, h)]),
		PackedColorArray([Color(0.02, 0.03, 0.08, 0.35), Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0), Color(0.02, 0.03, 0.08, 0.35)]))
	if dim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08, dim))
	var r = clamp(h * 0.12, 9.0, 14.0)
	for i in range(regions.size()):
		var c = Vector2(w - r - 8 - i * (r * 2 + 4), r + 8)
		region_badge(self, c, r, str(regions[regions.size() - 1 - i]))

# One champion's picture, cut to `poly`, covering `box` (the picture's own crop keeps the face in view).
func _draw_part(i, poly, box: Rect2):
	var tex = _tex[i] if i < _tex.size() else null
	if tex == null:
		draw_colored_polygon(PackedVector2Array(poly), Color("#1d2550"))
		return
	var ts = tex.get_size()
	var scale_by = max(box.size.x / ts.x, box.size.y / ts.y)
	var src = box.size / scale_by
	var focus = CardWidget.art_focus(paths[i], tex, box.size.x / max(box.size.y, 1.0))
	var origin = Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * focus)
	var uvs = PackedVector2Array()
	for p in poly:
		var q = origin + (p - box.position) / box.size * src
		uvs.append(q / ts)
	draw_colored_polygon(PackedVector2Array(poly), Color.WHITE, uvs, tex)

# A region's badge: a dark hexagon with a coloured rim and the region's first letter.
static func region_badge(canvas: CanvasItem, c: Vector2, r: float, region: String):
	var col = region_colour(region)
	var pts = PackedVector2Array()
	for k in range(7):
		var a = PI / 6.0 + k * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(pts.slice(0, 6), Color("#0b1030"))
	canvas.draw_polyline(pts, Color(col, 0.95), 1.6, true)
	var inner = PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.62)
	canvas.draw_colored_polygon(inner.slice(0, 6), Color(col, 0.35))
	var f = UITheme.display(700, 0)
	if f == null:
		f = ThemeDB.fallback_font
	var letter = region.strip_edges().trim_prefix("The ").substr(0, 1).to_upper()
	var fs = int(r * 1.05)
	var sz = f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	canvas.draw_string(f, c + Vector2(-sz.x / 2.0, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f6ecd0"))

# A steady colour per region (named ones by hand, others from their name).
const REGION_HUES = {"crimson reach": Color("#e0504a"), "iron dominion": Color("#a8b4c8"), "frostmere": Color("#7fd0ff"),
	"gearhaven": Color("#f0a040"), "cinderholt": Color("#ff7a3a"), "hollowfen": Color("#4fd18b"), "saltspire": Color("#3fb8c8"),
	"starweald": Color("#c7a6ff"), "thornwild": Color("#8bc34a")}
static func region_colour(region: String) -> Color:
	var key = region.strip_edges().to_lower()
	if REGION_HUES.has(key):
		return REGION_HUES[key]
	var h = float(abs(hash(key)) % 360) / 360.0
	return Color.from_hsv(h, 0.55, 0.95)
