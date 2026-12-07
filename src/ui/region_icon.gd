extends Control
# Region and set crests (Thomas, 2026-12-07: icons for regions, in filters and on cards, for easier identification).
# One original crest per region, Worlds Beyond set and Astralab pack, drawn by tools/art/region_icons.py into
# assets/region_icons/<slug>.png (normal imports, so phones have them too) with assets/region_icons/regions.json
# holding each region's colour. A region without a crest gets the old lettered hexagon, so new content never breaks.
#
# Static helpers draw a crest on any canvas (card badges, deck banners); as a node it is a small Control that draws
# its own crest (filter chips, list rows): RegionIcon.make(region, px).
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const INDEX = "res://assets/region_icons/regions.json"
const DIR = "res://assets/region_icons/"

static var _index = null
static var _textures = {}
static var _painted = {}

var region = ""
var use_painted = false

# The colours of the nine base regions before the crests came (kept for regions.json-less runs).
const BASE_HUES = {"crimson reach": "#e0504a", "iron dominion": "#a8b4c8", "frostmere": "#7fd0ff",
	"gearhaven": "#f0a040", "cinderholt": "#ff7a3a", "hollowfen": "#4fd18b", "saltspire": "#3fb8c8",
	"starweald": "#c7a6ff", "thornwild": "#8bc34a"}

# {lower-case region name: {"icon": slug, "colour": "#rrggbb"}} from regions.json.
static func index() -> Dictionary:
	if _index == null:
		_index = {}
		if FileAccess.file_exists(INDEX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if data is Dictionary and data.get("regions") is Dictionary:
				for name in data["regions"]:
					_index[str(name).strip_edges().to_lower()] = data["regions"][name]
	return _index

static func has_icon(region_name) -> bool:
	return texture(region_name) != null

# The region's crest picture, or null.
static func texture(region_name) -> Variant:
	var key = str(region_name).strip_edges().to_lower()
	if key == "":
		return null
	if _textures.has(key):
		return _textures[key]
	var tex = null
	var row = index().get(key, {})
	if row is Dictionary and row.has("icon"):
		var path = DIR + str(row["icon"]) + ".png"
		if ResourceLoader.exists(path):
			tex = load(path)
	_textures[key] = tex
	return tex

# The painted crest (art/region_crests/<slug>.png, tools/art/region_icons.py --cut) for big places: picker tiles,
# region headers. "" when there is none (callers draw the code crest instead).
static func painted(region_name) -> String:
	var key = str(region_name).strip_edges().to_lower()
	var row = index().get(key, {})
	if not (row is Dictionary) or not row.has("icon"):
		return ""
	return ArtFolder.find("region_crests", str(row["icon"]))

# The painted crest as a texture (cached; null without one).
static func painted_texture(region_name) -> Variant:
	var key = str(region_name).strip_edges().to_lower()
	if _painted.has(key):
		return _painted[key]
	var tex = null
	var path = painted(region_name)
	if path != "":
		var img = ArtFolder.load_image(path)
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_painted[key] = tex
	return tex

# The region's colour (regions.json, else the old hues, else one picked from the name).
static func colour(region_name) -> Color:
	var key = str(region_name).strip_edges().to_lower()
	var row = index().get(key, {})
	if row is Dictionary and row.has("colour"):
		return Color(str(row["colour"]))
	if BASE_HUES.has(key):
		return Color(BASE_HUES[key])
	var hue = float(abs(hash(key)) % 360) / 360.0
	return Color.from_hsv(hue, 0.55, 0.95)

# Draws the region's crest centred on c, about 2r tall (the size the lettered hexagon had).
static func draw_crest(canvas: CanvasItem, c: Vector2, r: float, region_name: String):
	var tex = texture(region_name)
	if tex != null:
		var side = r * 2.3
		canvas.draw_texture_rect(tex, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		return
	_draw_letter(canvas, c, r, region_name)

# The fallback: a dark hexagon with a coloured rim and the region's first letter.
static func _draw_letter(canvas: CanvasItem, c: Vector2, r: float, region_name: String):
	var col = colour(region_name)
	var pts = PackedVector2Array()
	for i in range(7):
		var a = PI / 6.0 + i * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(pts.slice(0, 6), Color("#0b1030"))
	canvas.draw_polyline(pts, Color(col, 0.95), max(1.2, r * 0.12), true)
	var inner = PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.62)
	canvas.draw_colored_polygon(inner.slice(0, 6), Color(col, 0.35))
	var f = UITheme.display(700, 0)
	if f == null:
		f = ThemeDB.fallback_font
	var letter = region_name.strip_edges().trim_prefix("The ").substr(0, 1).to_upper()
	var fs = max(1, int(r * 1.05))
	var sz = f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	canvas.draw_string(f, c + Vector2(-sz.x / 2.0, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f6ecd0"))

# A small square Control that draws the region's crest (tooltip = the region's name). With painted = true it shows
# the painted crest when there is one (big places only; cards and filters keep the code crest).
static func make(region_name, px = 22, painted_one = false) -> Control:
	var node = load("res://src/ui/region_icon.gd").new()
	node.region = str(region_name)
	node.name = "RegionIcon"
	node.custom_minimum_size = Vector2(px, px)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.tooltip_text = str(region_name)
	node.use_painted = painted_one
	return node

func _draw():
	if region == "":
		return
	var side = min(size.x, size.y)
	if use_painted:
		var tex = painted_texture(region)
		if tex != null:
			draw_texture_rect(tex, Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side)), false)
			return
	draw_crest(self, size / 2.0, side / 2.3, region)

# Keeps crest icons small on an OptionButton / Button and its drop-down list.
static func size_icons(control: Control, px: int):
	control.add_theme_constant_override("icon_max_width", px)
	if control is OptionButton:
		control.get_popup().add_theme_constant_override("icon_max_width", px)

# The file name part of a region's crest ("The Moonward Isles" -> "moonward_isles"), else the name made safe.
static func slug_of(region_name) -> String:
	var row = index().get(str(region_name).strip_edges().to_lower(), {})
	if row is Dictionary and row.has("icon"):
		return str(row["icon"])
	return str(region_name).to_lower().replace(" ", "_")
