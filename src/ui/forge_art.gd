extends RefCounted
# The pictures of forged relics (src/progression/relic_forge.gd), put together from painted pieces: the wreath of its
# binding, the vessel of its moment with the gem of its rune in the socket, a second gem under a crowned relic, all on
# a dark ground lit in the rune's colour. file() keeps each as a PNG in user://forged_art, made the first time any
# screen asks ArtFolder for it, so every place that shows a relic's picture shows these too.
# Pieces: assets/forge (tools/art/forge_art.py; pieces.json holds where each vessel's socket is).
const ArtFolder = preload("res://src/content/art_folder.gd")
const PIECES = "res://assets/forge/"
const SIDE = 384
const VESSEL = 0.80        # the vessel's share of the picture
const GEM_OVER = 2.36      # a gem's width for its socket's radius: it covers the socket's rim
const SECOND_AT = Vector2(0.5, 0.86)
const SECOND_SIDE = 84
const LOOK = 1             # raise it when the pieces or the way they are put together change: old pictures are left behind

const GLOW = {"might": "#e0503c", "legion": "#ff9a3c", "flame": "#ff7a2c", "storm": "#a06cff", "siege": "#8fa0b4", "mending": "#58d888",
	"guard": "#ffc850", "frost": "#70c8ff", "insight": "#4c80ff", "brood": "#6fe0d0", "spark": "#40e0ff", "haste": "#d0dcf0",
	"wither": "#a8c050", "return": "#b0b0d8", "crownsworn": "#ff60b8"}

static var folder = "user://forged_art"   # tests use their own
static var _sockets = null

static func piece(name) -> String:
	return PIECES + str(name) + ".webp"

static func vessel(moment) -> String:
	return piece("vessel_" + str(moment))

static func gem(rune) -> String:
	return piece("gem_" + str(rune))

static func chain(binding) -> String:
	return piece("chain_" + str(binding))

static func glow(rune) -> Color:
	return Color(GLOW.get(rune, "#ffd76a"))

# The picture file of a forged relic, made when it isn't there yet. "" when it can't be made.
static func file(id, parts) -> String:
	var path = "%s/%d_%s.png" % [folder, LOOK, str(id).replace(":", "--")]
	if FileAccess.file_exists(path):
		return path
	var img = compose(parts)
	if img == null:
		return ""
	DirAccess.make_dir_recursive_absolute(folder)
	return path if img.save_png(path) == OK else ""

static func compose(parts) -> Variant:
	var out = _ground(glow(parts["rune"]), str(parts.get("second", "")) != "")
	var ring = _load(chain(parts["binding"]), SIDE)
	var body = _load(vessel(parts["moment"]), int(SIDE * VESSEL))
	if ring == null or body == null:
		return null
	_put(out, ring, Vector2(0.5, 0.5))
	_put(out, body, Vector2(0.5, 0.5))
	var s = socket(parts["moment"])
	var stone = _load(gem(parts["rune"]), int(s[2] * SIDE * VESSEL * GEM_OVER))
	if stone == null:
		return null
	_put(out, stone, Vector2(0.5 + (s[0] - 0.5) * VESSEL, 0.5 + (s[1] - 0.5) * VESSEL))
	if str(parts.get("second", "")) != "":
		var other = _load(gem(parts["second"]), SECOND_SIDE)
		if other != null:
			_put(out, other, SECOND_AT)
	return out

# [x, y, radius] of a vessel's socket, as shares of its picture.
static func socket(moment) -> Array:
	if _sockets == null:
		var d = JSON.parse_string(FileAccess.get_file_as_string(PIECES + "pieces.json"))
		_sockets = d.get("sockets", {}) if typeof(d) == TYPE_DICTIONARY else {}
	return _sockets.get(moment, [0.5, 0.5, 0.12])

static func _load(path, side) -> Variant:
	var img = ArtFolder.load_image(path)
	if img == null:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != side:
		img.resize(side, side, Image.INTERPOLATE_LANCZOS)
	return img

static func _put(onto, img, at):
	onto.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(at * SIDE) - img.get_size() / 2)

# The ground, painted small and scaled up: near black at the edges, the rune's light behind the vessel, a gold rim of
# light for a crowned relic.
static func _ground(col: Color, crowned: bool) -> Image:
	var img = _ground_small(col, crowned)
	img.resize(SIDE, SIDE, Image.INTERPOLATE_CUBIC)
	return img

static func _ground_small(col: Color, crowned: bool) -> Image:
	var n = 48
	var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var dark = Color("#0b0c16")
	for y in range(n):
		for x in range(n):
			var d = Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5).length() * 2.0
			var c = dark.lerp(col.darkened(0.3), pow(max(0.0, 1.25 - d), 1.2) * 0.62)
			if crowned:
				c = c.lerp(Color("#c8963c"), clamp((d - 0.86) * 1.3, 0.0, 0.55))
			img.set_pixel(x, y, Color(c, 1.0))
	return img

# A forged relic's picture drawn live from the pieces' textures (the forge page changes it with every tap), set in a
# cast medal: gold for a crowned relic, violet for the others.
class Picture extends Control:
	const Art = preload("res://src/ui/forge_art.gd")
	const Medal = preload("res://src/ui/stop_medal.gd")
	const INSIDE = 0.88   # the pieces keep clear of the band
	var parts = {}
	var ground = null
	var textures = {}   # path -> texture, kept while the picture shows

	func setup(new_parts, side) -> Control:
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_parts(new_parts)
		return self

	func show_parts(new_parts):
		parts = new_parts
		ground = ImageTexture.create_from_image(Art._ground_small(Art.glow(parts["rune"]), str(parts.get("second", "")) != ""))
		queue_redraw()

	func _tex(path) -> Texture2D:
		if not textures.has(path):
			textures[path] = load(path)
		return textures[path]

	func _piece(path, at: Vector2, share: float):
		var side = Vector2.ONE * size.x * share * INSIDE
		draw_texture_rect(_tex(path), Rect2((at - Vector2(0.5, 0.5)) * size.x * INSIDE + Vector2.ONE * size.x * 0.5 - side / 2.0, side), false)

	func _draw():
		if parts.is_empty():
			return
		var c = Vector2.ONE * size.x * 0.5
		var r = c.x - 2.0
		var band = max(3.5, r * 0.055)
		Medal.draw(self, c, r, band, Color("#e2b85a") if str(parts.get("second", "")) != "" else Color("#8260c4"), Color("#0b0c16"))
		var pts = PackedVector2Array(Medal.round_pts(Vector2.ZERO, 1.0, 48))
		var uvs = PackedVector2Array()
		for i in range(pts.size()):
			uvs.append(pts[i] * 0.5 + Vector2(0.5, 0.5))
			pts[i] = c + pts[i] * (r - band - 1.0)
		draw_colored_polygon(pts, Color.WHITE, uvs, ground)
		_piece(Art.chain(parts["binding"]), Vector2(0.5, 0.5), 1.0)
		_piece(Art.vessel(parts["moment"]), Vector2(0.5, 0.5), Art.VESSEL)
		var s = Art.socket(parts["moment"])
		_piece(Art.gem(parts["rune"]), Vector2(0.5 + (s[0] - 0.5) * Art.VESSEL, 0.5 + (s[1] - 0.5) * Art.VESSEL), s[2] * Art.VESSEL * Art.GEM_OVER)
		if str(parts.get("second", "")) != "":
			_piece(Art.gem(parts["second"]), Art.SECOND_AT, float(Art.SECOND_SIDE) / Art.SIDE)
