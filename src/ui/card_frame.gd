extends RefCounted
# Card frames (Thomas, 2026-12-22: a fresh frame for each region and rarity, so a legendary looks legendary at a
# glance). Every region, Worlds Beyond set and pack has a frame of its own material and ornament, and every rarity a
# trim laid over it: nothing but a small mount for commons, silver, violet, blazing gold, a crown for champions.
# The pictures are made in code by tools/art/card_frames.py (assets/card_frames/<name>.png + frames.json).
#
# One picture holds the left half of a frame cut into pieces (corners, edges that repeat, the ornaments halfway along
# the sides, the bottom mount, half a ring for spells). draw_* put them round a card of any size or shape and mirror
# them, so hand cards, board tiles, lane cards and the full card view share one small picture, and a frame costs the
# graphics chip one draw call and its trim a second.
#
# On screen a picture loads on a thread and the card draws again when it is in; until then (and if a picture is
# missing) texture() is null and CardWidget draws its plain metal rim. A widget must keep the textures it drew
# (CardWidget.frame_refs): the store lets go of the ones not used lately.
const TouchInput = preload("res://src/ui/touch_input.gd")
const DIR = "res://assets/card_frames/"
const INDEX = DIR + "frames.json"
const CUTS = DIR + "cuts.json"   # which parts of each piece are not empty: only those are drawn
const RARITIES = ["common", "rare", "epic", "legendary", "champion"]
# the metal of each trim: the subtype tab's edge and letters take it
const TRIM = {"common": Color("#a9b4c8"), "rare": Color("#a8c8f4"), "epic": Color("#c79cf4"), "legendary": Color("#ffb648"),
	"champion": Color("#f0cb68")}
const KEEP_PC = 24      # frame pictures kept in memory (about 1.2 MB each)
const KEEP_PHONE = 14

static var threaded = true      # tests and screenshot tools may turn it off
static var _index = null
static var _src = {}            # piece -> Rect2 in the atlas
static var _box = {}            # piece -> Rect2 on the 512 wide design card
static var _cuts = {}           # name -> {piece: [Rect2 from the piece's corner in the atlas]}
static var _textures = {}       # name -> Texture2D, least recently used first
static var _missing = {}
static var _waiting = {}        # name -> [WeakRef to controls that drew without it]
static var _polling = false

static func index() -> Dictionary:
	if _index == null:
		_index = {}
		if FileAccess.file_exists(INDEX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if data is Dictionary and data.has("cells"):
				_index = data
				for piece in data["cells"]:
					var c = data["cells"][piece]
					var k = float(data["ring_scale"]) if piece == "ring" else 1.0
					_box[piece] = Rect2(c[0], c[1], c[2] - c[0], c[3] - c[1])
					_src[piece] = Rect2(Vector2(data["spots"][piece][0], data["spots"][piece][1]), _box[piece].size * k)
				var cuts = JSON.parse_string(FileAccess.get_file_as_string(CUTS)) if FileAccess.file_exists(CUTS) else {}
				for name in cuts:
					_cuts[name] = {}
					for piece in cuts[name]:
						_cuts[name][piece] = cuts[name][piece].map(func(c): return Rect2(c[0], c[1], c[2], c[3]))
	return _index

# The frame a card wears: a Gilded copy the gold one, a Void War faction its own, else its region's; "wayfarer" for a
# card of no region, or of a region without a frame (studio content).
static func name_of(info: Dictionary) -> String:
	if info.get("gilded", false):
		return "gilded"
	var accent = str(info.get("frame_accent", ""))
	if accent != "" and index().get("accents", {}).has(accent):
		return index()["accents"][accent]
	return str(index().get("regions", {}).get(str(info.get("region", "")).strip_edges().to_lower(), "wayfarer"))

static func rarity_of(info: Dictionary) -> String:
	if info.get("kind", "") == "champion":
		return "champion"
	var r = str(info.get("rarity", "common"))
	return r if r in RARITIES else "common"

# The colours the body of a spell, equipment or landmark is filled with: [top, bottom].
static func body(name: String) -> Array:
	var b = index().get("frames", {}).get(name, {}).get("body", ["#535b6e", "#1f2330"])
	return [Color(b[0]), Color(b[1])]

# ---------- the pictures ----------
# The picture of a frame ("frostmere") or trim ("rarity_epic"), or null while it loads (`node` then draws again by
# itself) or when there is none.
static func texture(name: String, node = null) -> Variant:
	var hit = _textures.get(name)
	if hit != null:
		_textures.erase(name)   # used just now: to the end of the line
		_textures[name] = hit
		return hit
	if _missing.has(name):
		return null
	var path = DIR + name + ".png"
	if not _waiting.has(name) and not ResourceLoader.exists(path):
		_missing[name] = true
		return null
	if threaded and node != null and node.is_inside_tree() and DisplayServer.get_name() != "headless":
		if not _waiting.has(name):
			if ResourceLoader.load_threaded_request(path) != OK:
				_missing[name] = true
				return null
			_waiting[name] = []
		_waiting[name].append(weakref(node))
		if not _polling:
			_polling = true
			node.get_tree().process_frame.connect(_poll)
		return null
	return _keep(name, load(path))

static func _keep(name, tex) -> Variant:
	if tex == null:
		_missing[name] = true
		return null
	index()
	tex.set_meta("cuts", _cuts.get(str(name), {}))
	_textures[name] = tex
	var most = KEEP_PHONE if TouchInput.is_touch() else KEEP_PC
	while _textures.size() > most:
		_textures.erase(_textures.keys()[0])
	return tex

static func _poll():
	for name in _waiting.keys():
		var path = DIR + str(name) + ".png"
		var st = ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_keep(name, ResourceLoader.load_threaded_get(path) if st == ResourceLoader.THREAD_LOAD_LOADED else null)
		for ref in _waiting[name]:
			var n = ref.get_ref()
			if n != null and is_instance_valid(n):
				n.queue_redraw()
		_waiting.erase(name)
	if _waiting.is_empty():
		_polling = false
		Engine.get_main_loop().process_frame.disconnect(_poll)

# Waits for every picture asked for (screenshots).
static func finish():
	for name in _waiting.keys():
		ResourceLoader.load_threaded_get_status(DIR + str(name) + ".png")
		_keep(name, ResourceLoader.load_threaded_get(DIR + str(name) + ".png"))
		for ref in _waiting[name]:
			var n = ref.get_ref()
			if n != null and is_instance_valid(n):
				n.queue_redraw()
		_waiting.erase(name)

# ---------- putting the pieces round a card ----------
# One piece, only where it holds any picture; `part` is how much of the piece's height is used, from the top.
static func _put(ci: CanvasItem, tex, piece: String, at: Vector2, sz: Vector2, mirror: bool, upside = false, part = 1.0):
	var src: Rect2 = _src[piece]
	var k = sz / Vector2(src.size.x, src.size.y * part)
	var most = src.size.y * part
	for cut in tex.get_meta("cuts", {}).get(piece, [Rect2(Vector2.ZERO, src.size)]):
		var c: Rect2 = cut
		if c.position.y >= most:
			break
		c.size.y = min(c.size.y, most - c.position.y)
		var to = Vector2(sz.x - c.end.x * k.x if mirror else c.position.x * k.x, sz.y - c.end.y * k.y if upside else c.position.y * k.y)
		var by = c.size * k
		ci.draw_texture_rect_region(tex, Rect2(at + to, Vector2(-by.x if mirror else by.x, -by.y if upside else by.y)), Rect2(src.position + c.position, c.size))

# A piece and its mirror image, `y` from the top of the card; `part` is how much of the piece's height is used.
static func _pair(ci, tex, piece, r: Rect2, q: float, y: float, height: float, part = 1.0):
	var b: Rect2 = _box[piece]
	var sz = Vector2(b.size.x * q, height)
	_put(ci, tex, piece, Vector2(r.position.x + b.position.x * q, y), sz, false, false, part)
	_put(ci, tex, piece, Vector2(r.end.x - b.end.x * q, y), sz, true, false, part)

# How much of the design's size a frame gets on a card: the whole width for a full card; on a board tile a band of
# about `band` pixels, as long as the corners still fit.
static func tile_scale(r: Rect2, band: float) -> float:
	return min(band / 22.0, min(r.size.y / 356.0, r.size.x / 280.0))

# The frame round `r` at design scale `q`. `parts`: "all", "body" (under a medallion: no top edge) or "tile" (edges
# of any length, no ornaments in the middle).
static func draw(ci: CanvasItem, tex, r: Rect2, q: float, parts = "all"):
	if tex == null or index().is_empty():
		return
	var corner = 176.0 * q
	var y0 = r.position.y + corner
	var y1 = r.end.y - corner
	# the sides: the repeated strip, with the ornament in the middle when there is room for it
	var run = y1 - y0
	var step = 128.0 * q
	if run > 0.0 and run < step * 0.6:
		# a short gap (board tiles): a slice of the strip at its own size, a pixel under each corner so no seam shows
		_pair(ci, tex, "ss", r, q, y0 - 1.0, run + 2.0, min(1.0, (run + 2.0) / step))
	elif run > 0.0:
		if parts == "all" and run > step * 1.6:
			var half = (run - step) / 2.0
			var n = max(1, int(round(half / step)))
			for i in range(n):
				_pair(ci, tex, "ss", r, q, y0 + half * i / n, half / n)
				_pair(ci, tex, "ss", r, q, y1 - half + half * i / n, half / n)
			_pair(ci, tex, "sm", r, q, y0 + half, step)
		else:
			var n = max(1, int(round(run / step)))
			for i in range(n):
				_pair(ci, tex, "ss", r, q, y0 + run * i / n, run / n)
	if parts == "tile":
		var x0 = r.position.x + step
		var wide = r.size.x - 2.0 * step
		if wide > 0.5:
			var n = max(1, int(round(wide / step)))
			for piece in ["ts", "bs"]:
				var b: Rect2 = _box[piece]
				var y = r.position.y + b.position.y * q if piece == "ts" else r.end.y - (736.0 - b.position.y) * q
				for i in range(n):
					_put(ci, tex, piece, Vector2(x0 + wide * i / n, y), Vector2(wide / n, b.size.y * q), false)
	else:
		if parts != "body":
			_pair(ci, tex, "tm", r, q, r.position.y + _box["tm"].position.y * q, _box["tm"].size.y * q)
		_pair(ci, tex, "bm", r, q, r.end.y - (736.0 - _box["bm"].position.y) * q, _box["bm"].size.y * q)
	_pair(ci, tex, "tl", r, q, r.position.y + _box["tl"].position.y * q, _box["tl"].size.y * q)
	_pair(ci, tex, "bl", r, q, r.end.y - (736.0 - _box["bl"].position.y) * q, _box["bl"].size.y * q)

# The ring round a spell's picture; `outer` is where its outer edge lies.
static func draw_ring(ci: CanvasItem, tex, c: Vector2, outer: float):
	if tex == null or index().is_empty():
		return
	var q = outer / float(index()["ring"])
	_pair(ci, tex, "ring", Rect2(c, Vector2.ZERO), q, c.y + _box["ring"].position.y * q, _box["ring"].size.y * q)

# Only a trim's bottom mount, its gem on `at` (the middle of a board tile's edge; `top` when that is the upper edge).
static func draw_mount(ci: CanvasItem, tex, at: Vector2, q: float, top: bool):
	if tex == null or index().is_empty():
		return
	var b: Rect2 = _box["bm"]
	var sz = b.size * q
	var y = at.y - (b.end.y - 736.0) * q if top else at.y - (736.0 - b.position.y) * q
	_put(ci, tex, "bm", Vector2(at.x - sz.x, y), sz, false, top)
	_put(ci, tex, "bm", Vector2(at.x, y), sz, true, top)
