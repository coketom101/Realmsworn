extends RefCounted
# Painted battle effects: AI-painted elements (a burst, a slash, smoke, a rune circle...) brought to life by shaders
# (painted.gdshaderinc: frame crossfades, noise warp, erode with a burning rim, tint, glow), plus bent-air shock rings
# (shockwave.gdshader), cards that burn away when they die (dissolve.gdshader on a CanvasGroup) and glowing trails.
#
#   data: assets/vfx/vfx.json (elements + effects made of layers; documented in its "_doc"), pictures in
#     assets/vfx/elements/<id>.webp, painted on black (prompts and shrinking: tools/art/vfx_art.py). An element whose
#     picture is missing draws a code-made stand-in (BUILTINS), so every effect works before and without its painting.
#   plan side (pure data, tested): layers(name, seed, quality) resolves an effect's layers with their random parts.
#   play side: play(layer, name, global_pos, at, opts) on the 2D board (a Control layer). A no-op outside the scene
#     tree (tests) and when quality is "off".
# Quality (settings "painted_fx", main.apply_settings): full, light (no shock rings or dissolves, half the scattered
# copies: phones) or off. BattleFx.play keeps speed and flashes in step with the battle animations.

const LIB_PATH = "res://assets/vfx/vfx.json"
const ELEMENT_DIR = "res://assets/vfx/elements/"
const ADD_SHADER = preload("res://src/ui/vfx/painted_add.gdshader")
const MIX_SHADER = preload("res://src/ui/vfx/painted_mix.gdshader")
const SHOCK_SHADER = preload("res://src/ui/vfx/shockwave.gdshader")
const DISSOLVE_SHADER = preload("res://src/ui/vfx/dissolve.gdshader")
const BUILTINS = ["soft", "ring", "streak", "streak_v", "spark", "shard", "smoke"]
const BLENDS = ["add", "paint", "smoke"]
const QUALITIES = ["full", "light", "off"]
const LAYER_KEYS = ["el", "blend", "tint", "size", "s0", "s1", "rot", "spin", "life", "delay", "in", "erode", "warp",
	"glow", "count", "spread", "drift", "y", "radial", "frames", "frame_count", "edge",
	"particles", "speed", "gravity", "angle"]
# A layer with "particles": N is a one-shot burst of N small pieces of `el` (CPU particles, so phones without a
# GPU particle path draw them too): speed [min, max] px/s, gravity [x, y] px/s², angle = spread in degrees around
# straight up (180 = every way), size = one piece in px. Light quality halves N.

static var quality = "full"
static var speed = 1.0
static var flashes = true      # off: no shock rings and dimmer light (the photosensitive setting)
static var _lib = {}
static var _tex = {}           # element id -> Texture2D (painted or built in)

# ---------- data ----------

static func library() -> Dictionary:
	if _lib.is_empty():
		var f = FileAccess.open(LIB_PATH, FileAccess.READ)
		if f != null:
			var data = JSON.parse_string(f.get_as_text())
			if typeof(data) == TYPE_DICTIONARY:
				_lib = data
	return _lib

static func has_effect(name) -> bool:
	return library().get("effects", {}).has(name)

static func element_path(id) -> String:
	return ELEMENT_DIR + str(id) + ".webp"

# Is the element's painting in the game (else its stand-in draws)?
static var _exists = {}
static func painted(id) -> bool:
	if BUILTINS.has(id):
		return false
	if not _exists.has(id):
		_exists[id] = ResourceLoader.exists(element_path(id))
	return _exists[id]

# Sheet layout of an element: [columns, rows, frame count].
static func sheet_of(id) -> Array:
	if not painted(id):
		return [1, 1, 1]
	var e = library().get("elements", {}).get(id, {})
	var fr = e.get("frames", [1, 1])
	return [int(fr[0]), int(fr[1]), int(e.get("frame_count", int(fr[0]) * int(fr[1])))]

# One painted layer made in code (card_entrance.gd, champion_mark.gd): the same words as a vfx.json layer, plus
# "flat" (it lies on the table: squashed to this part of its height, spinning in the plane of the table), "orbit" (it circles at this
# distance: "turn0", "turn" in degrees), "behind"
# (drawn before the host's other children: under a unit's card when the host is its slot), "z" (its z_index),
# "ease_in" (a drift that speeds up: a missile), "slam" (its size speeds up instead of settling: a seal coming down)
# and "hold" (it keeps its full light to the end of its life).
static func put(host, global_pos, spec, at = 0.0) -> Variant:
	if quality == "off" or host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return null
	var l = {"blend": "add", "tint": [1.0, 1.0, 1.0], "size": 100.0, "rot": 0.0, "delay": 0.0, "life": 0.4, "offset": [0.0, 0.0],
		"sheet": sheet_of(str(spec.get("el", "soft"))), "seed": 3.0}
	l.merge(spec, true)
	if quality == "light" and l.has("particles"):
		l["particles"] = max(1, int(l["particles"]) / 2)
	var origin = global_pos - (host.get_global_rect().position if host is Control else Vector2.ZERO)
	return _place(host, origin, l, at, 1.0)

# The effect's layers with every random part settled (rot "rand", scatter offsets), one entry per drawn copy.
# Same name + seed + quality gives the same list. Plain data: the tests can read it.
static func layers(name, seed_value = 0, q = "") -> Array:
	q = quality if q == "" else q
	if q == "off" or not has_effect(name):
		return []
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([name, seed_value])
	var out = []
	for spec in library()["effects"][name].get("layers", []):
		var n = max(1, int(spec.get("count", 1)))
		if spec.has("particles"):
			var l = spec.duplicate(true)
			l["particles"] = max(1, int(spec["particles"]) / (2 if q == "light" else 1))
			l["rot"] = 0.0
			l["offset"] = [0.0, float(spec.get("y", 0.0))]
			l["delay"] = float(spec.get("delay", 0.0))
			l["life"] = float(spec.get("life", 0.6))
			l["sheet"] = [1, 1, 1]
			l["seed"] = rng.randf_range(0.0, 50.0)
			out.append(l)
			continue
		if q == "light" and n > 1:
			n = int(ceil(n / 2.0))
		for i in range(n):
			var l = spec.duplicate(true)
			var rot = spec.get("rot", 0)
			l["rot"] = rng.randf_range(0.0, 360.0) if str(rot) == "rand" else float(rot)
			var spread = float(spec.get("spread", 0.0))
			var off = Vector2.ZERO
			if n > 1 or spread > 0.0:
				off = Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread * 0.5, spread * 0.5))
			l["offset"] = [off.x, off.y + float(spec.get("y", 0.0))]
			l["delay"] = float(spec.get("delay", 0.0)) + (i * 0.05 if n > 1 else 0.0)
			l["life"] = float(spec.get("life", 0.4))
			l["sheet"] = sheet_of(str(spec.get("el", "soft")))
			l["seed"] = rng.randf_range(0.0, 50.0)
			out.append(l)
	return out

# How long the effect runs, in seconds at speed 1.
static func duration(name, q = "") -> float:
	var end = 0.0
	for l in layers(name, 0, q):
		end = max(end, float(l["delay"]) + float(l["life"]))
	var sh = shock_of(name, q)
	if not sh.is_empty():
		end = max(end, float(sh.get("life", 0.5)))
	return end

static func shock_of(name, q = "") -> Dictionary:
	q = quality if q == "" else q
	if q != "full" or not flashes or not has_effect(name):
		return {}
	return library()["effects"][name].get("shock", {})

# Problems in the library (tests): unknown blend or element, layer keys that do nothing, bad numbers.
static func check() -> Array:
	var bad = []
	var lib = library()
	var elements = lib.get("elements", {})
	for id in elements:
		if not BUILTINS.has(elements[id].get("fallback", "")):
			bad.append("element %s: fallback must be one of %s" % [id, BUILTINS])
	for name in lib.get("effects", {}):
		for spec in lib["effects"][name].get("layers", []):
			var el = str(spec.get("el", ""))
			if not BUILTINS.has(el) and not elements.has(el):
				bad.append("%s: unknown element %s" % [name, el])
			if not BLENDS.has(spec.get("blend", "add")):
				bad.append("%s: unknown blend %s" % [name, spec.get("blend")])
			for k in spec:
				if not LAYER_KEYS.has(k):
					bad.append("%s: unknown layer key %s" % [name, k])
			if float(spec.get("life", 0.4)) <= 0.0 or float(spec.get("size", 100)) <= 0.0:
				bad.append("%s: life and size must be above 0" % name)
			if spec.has("particles") and (int(spec["particles"]) < 1 or int(spec["particles"]) > 64 or sheet_of(el)[2] > 1):
				bad.append("%s: particles must be 1-64 pieces of a single-frame element" % name)
	return bad

# ---------- pictures ----------

# Paintings stay loaded for the next effect that needs them, up to a memory budget (2026-12-09, Thomas: "the amount
# of ram usage is too high"): the cache never let a painting go, and one battle left 66 MB of them (the 1024 px sheets
# cost 4 MB each); every champion and keyword has its own painting, so long play kept growing it. The least recently
# used go first. An effect still playing keeps its own reference, so dropping one here never cuts an effect short.
const PC_CACHE_MB = 48.0
const PHONE_CACHE_MB = 24.0
static var cache_mb = PC_CACHE_MB
static var _tex_bytes = 0

static func texture(id) -> Texture2D:
	id = str(id)
	if BUILTINS.has(id):
		return built(id)
	if _tex.has(id) and is_instance_valid(_tex[id]):
		var hit = _tex[id]
		_tex.erase(id)   # most recently used last
		_tex[id] = hit
		return hit
	var t = null
	if painted(id):
		var path = element_path(id)
		if _loading.has(path):
			_loading.erase(path)
			t = ResourceLoader.load_threaded_get(path)   # warm() started it; waits only if it isn't done yet
		if t == null:
			t = load(path)
	if t == null:
		return built(str(library().get("elements", {}).get(id, {}).get("fallback", "soft")))
	_keep(id, t)
	return t

# Puts a painting in the cache as the most recently used and lets the oldest go past the budget.
static func _keep(id, t):
	if _tex.has(id):
		_tex_bytes -= _bytes(_tex[id])
		_tex.erase(id)
	_tex[id] = t
	_tex_bytes += _bytes(t)
	var budget = int(cache_mb * 1048576.0)
	if _tex_bytes > budget:
		for k in _tex.keys():
			if _tex_bytes <= budget or k == id:
				break
			_tex_bytes -= _bytes(_tex[k])
			_tex.erase(k)

static func _bytes(t) -> int:
	return t.get_width() * t.get_height() * 4 if t is Texture2D and is_instance_valid(t) else 0

# Paintings held by the cache, in MB (tools/memory_walk.gd, tests).
static func cache_used_mb() -> float:
	return _tex_bytes / 1048576.0

# Game feel (2026-12-12): the code-made stand-ins are drawn pixel by pixel (the splinters 70 ms, on the main thread),
# and they sat in the paintings' cache, so every Nexus hit after an eviction drew them again in the middle of the
# fight: the frame after the hit hitched. Now each is made once, kept for good (7 x 85 kB) and made on a worker
# thread when a battle starts (warm), and the paintings of the everyday blows start loading on threads then too.
static var _built = {}          # kind -> ImageTexture, never dropped
static var _built_img = {}      # kind -> Image made by a worker, waiting for its texture
static var _built_tasks = {}    # kind -> WorkerThreadPool task id
static var _built_lock = Mutex.new()
static var _loading = {}        # painting path -> its element id while ResourceLoader loads it on a thread

static func built(kind) -> Texture2D:
	kind = str(kind) if BUILTINS.has(str(kind)) else "soft"
	if _built.has(kind):
		return _built[kind]
	if _built_tasks.has(kind):
		WorkerThreadPool.wait_for_task_completion(_built_tasks[kind])
		_built_tasks.erase(kind)
	_built_lock.lock()
	var img = _built_img.get(kind)
	_built_img.erase(kind)
	_built_lock.unlock()
	if img == null:
		img = _builtin_image(kind)
	var t = ImageTexture.create_from_image(img)
	_built[kind] = t
	return t

# The everyday battle blows: their paintings load on threads at battle start (warm).
# The round banner's sweep and the mana refill come first: they play on the first redraws after the opening hand.
const WARM_EFFECTS = ["round_sweep", "mana_refill", "impact", "nexus_hit", "death", "clash", "spell_resolve", "bolt_hurt"]

# Starts making what a battle's first blows draw, off the main thread. Paintings only up to half the cache budget
# (phones have half the budget), so warming never pushes out a painting that is in use.
static func warm(effects = WARM_EFFECTS):
	if quality == "off":
		return
	# every code-made stand-in (7 x 85 kB, kept for good): one made on the main thread took ~13 ms mid-move
	for kind in BUILTINS:
		if not _built.has(kind) and not _built_tasks.has(kind):
			_built_tasks[kind] = WorkerThreadPool.add_task(_make_built.bind(kind), false, "painted fx stand-in")
	prefetch(elements_of(effects), 0.5)

# The pictures the named effects draw, in their order.
static func elements_of(effects) -> Array:
	var want = []
	for name in effects:
		for l in library().get("effects", {}).get(name, {}).get("layers", []):
			var el = str(l.get("el", "soft"))
			if not want.has(el):
				want.append(el)
	return want

# Starts loading paintings on loader threads before an effect needs them (warm at battle start, then what the board
# is about to show after each battle redraw: battle_screen._prefetch_fx). Paintings that have finished loading go into
# the cache first, so everything loaded counts against the budget; new loads start, in the given order, only while
# the cache plus the loads on their way stay under `share` of it, so fetching ahead never pushes out what is in use.
# Stand-ins are made on worker threads as warm() does. `most` > 0 caps the loads on their way, so the loader threads
# never queue so many guesses that a picture an effect is waiting for comes in late behind them.
static func prefetch(els, share = 0.75, most = 0):
	if quality == "off":
		return
	_settle_loads()
	var room = int(cache_mb * 1048576.0 * share) - _tex_bytes
	for path in _loading:
		room -= _cost(str(_loading[path]))
	for el in els:
		el = str(el)
		if el == "":
			continue
		if BUILTINS.has(el) or not painted(el):
			var kind = el if BUILTINS.has(el) else str(library().get("elements", {}).get(el, {}).get("fallback", "soft"))
			kind = kind if BUILTINS.has(kind) else "soft"
			if not _built.has(kind) and not _built_tasks.has(kind):
				_built_tasks[kind] = WorkerThreadPool.add_task(_make_built.bind(kind), false, "painted fx stand-in")
			continue
		var path = element_path(el)
		if (_tex.has(el) and is_instance_valid(_tex[el])) or _loading.has(path):
			continue
		if most > 0 and _loading.size() >= most:
			break
		var cost = _cost(el)
		if cost > room:
			continue
		if ResourceLoader.load_threaded_request(path, "", false) == OK:
			_loading[path] = el
			room -= cost

# What a painting holds in memory once loaded: sheets are 1024 px, single pictures 512 (an estimate before it loads).
static func _cost(el) -> int:
	var fr = library().get("elements", {}).get(str(el), {}).get("frames", [1, 1])
	return 4194304 if int(fr[0]) * int(fr[1]) > 1 else 1048576

# Paintings whose thread loads are done go into the cache (most recent last), so no finished load is held outside it.
static func _settle_loads():
	for path in _loading.keys():
		var st = ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading.erase(path)
			continue
		if st != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		var el = str(_loading[path])
		_loading.erase(path)
		var t = ResourceLoader.load_threaded_get(path)
		if t is Texture2D:
			_keep(el, t)

# Waits for every stand-in still being made (main._exit_tree: an unwaited worker task crashed the game as it closed).
static func finish_tasks():
	for kind in _built_tasks.keys():
		WorkerThreadPool.wait_for_task_completion(_built_tasks[kind])
	_built_tasks.clear()

static func _make_built(kind):
	var img = _builtin_image(kind)
	_built_lock.lock()
	_built_img[kind] = img
	_built_lock.unlock()

# Code-made stand-ins, white light on black (the shaders tint them).
static func _builtin_image(kind) -> Image:
	var n = 128
	var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var blobs = []
	for i in range(14):
		blobs.append([Vector2(rng.randf_range(0.25, 0.75), rng.randf_range(0.25, 0.75)), rng.randf_range(0.08, 0.2)])
	for y in range(n):
		for x in range(n):
			var p = Vector2((x + 0.5) / n, (y + 0.5) / n)
			var d = p.distance_to(Vector2(0.5, 0.5)) * 2.0
			var v = 0.0
			match kind:
				"soft":
					v = pow(clamp(1.0 - d, 0.0, 1.0), 2.2)
				"ring":
					v = clamp(1.0 - abs(d - 0.8) / 0.08, 0.0, 1.0) + 0.15 * clamp(1.0 - abs(d - 0.62) / 0.04, 0.0, 1.0)
				"streak":
					v = pow(clamp(1.0 - abs(p.y - 0.5) * 9.0, 0.0, 1.0), 1.5) * pow(sin(p.x * PI), 0.7)
				"streak_v":
					v = pow(clamp(1.0 - abs(p.x - 0.5) * 6.0, 0.0, 1.0), 1.5) * pow(sin(p.y * PI), 0.5)
				"spark":
					var q = (p - Vector2(0.5, 0.5)).abs() * 2.0
					v = clamp(1.0 - q.x * 9.0 - q.y, 0.0, 1.0) + clamp(1.0 - q.y * 9.0 - q.x, 0.0, 1.0) + pow(clamp(1.0 - d, 0.0, 1.0), 6.0)
				"shard":
					# a scatter of small bright splinters
					for b in blobs:
						var q = (p - b[0]).rotated(b[1] * 20.0)
						v += clamp(1.0 - abs(q.x) / (b[1] * 0.35) - abs(q.y) / (b[1] * 0.08), 0.0, 1.0)
				"smoke":
					for b in blobs:
						v += pow(clamp(1.0 - p.distance_to(b[0]) / b[1], 0.0, 1.0), 1.5) * 0.45
					v *= clamp(1.0 - d, 0.0, 1.0)
			v = clamp(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	img.generate_mipmaps()
	return img

# ---------- 2D board ----------

static func _tween(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

static func material_for(l) -> ShaderMaterial:
	var blend = str(l.get("blend", "add"))
	var m = ShaderMaterial.new()
	m.shader = ADD_SHADER if blend == "add" else MIX_SHADER
	var el = str(l.get("el", "soft"))
	m.set_shader_parameter("tex", texture(el))
	var sh = l.get("sheet", sheet_of(el))
	m.set_shader_parameter("frames", Vector2(sh[0], sh[1]))
	m.set_shader_parameter("frame_count", float(sh[2]))
	var tint = l.get("tint", [1.0, 1.0, 1.0])
	m.set_shader_parameter("tint", Color(tint[0], tint[1], tint[2], tint[3] if tint.size() > 3 else 1.0))
	var glow = float(l.get("glow", 1.0))
	if not flashes and blend == "add":
		glow *= 0.55
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("warp", float(l.get("warp", 0.0)))
	m.set_shader_parameter("mode", 1.0 if blend == "smoke" else 0.0)
	m.set_shader_parameter("seed", float(l.get("seed", 0.0)))
	m.set_shader_parameter("radial", float(l.get("radial", 0)))
	m.set_shader_parameter("edge", float(l.get("edge", 0.1)))
	m.set_shader_parameter("edge_colour", Color(tint[0], tint[1], tint[2]).lightened(0.3))
	var er = l.get("erode", [0.0, 0.0])
	m.set_shader_parameter("erode", float(er[0]))
	m.set_shader_parameter("fade", 0.0)
	m.set_shader_parameter("flow", 0.0)      # every tweened uniform needs a value first, or the tween can't find it
	m.set_shader_parameter("frame", 0.0)
	return m

# Runs one layer's life on `node` (a Sprite2D) and its material. size_of(scale) -> node scale.
static func _animate(node, m, l, at, base_scale, base_pos, move):
	var life = float(l["life"])
	var s0 = float(l.get("s0", 1.0))
	var s1 = float(l.get("s1", 1.0))
	var fin = clamp(float(l.get("in", 0.1)), 0.01, 0.9) * life
	var er = l.get("erode", [0.0, 0.0])
	var sh = l.get("sheet", [1, 1, 1])
	var t = _tween(node)
	t.tween_interval(at + float(l["delay"]))
	t.tween_callback(func(): node.visible = true)
	t.set_parallel(true)
	t.tween_method(func(v): node.scale = base_scale * v, s0, s1, life).set_trans(Tween.TRANS_CUBIC if l.get("slam", false) else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if l.get("slam", false) else Tween.EASE_OUT)
	t.tween_property(m, "shader_parameter/fade", 1.0, fin)
	t.tween_property(m, "shader_parameter/flow", 1.0, life)
	if float(er[1]) > float(er[0]):
		t.tween_property(m, "shader_parameter/erode", float(er[1]), life - fin).set_delay(fin).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	elif l.get("hold", false):
		t.tween_property(m, "shader_parameter/fade", 0.0, life * 0.1).set_delay(life * 0.9)
	else:
		t.tween_property(m, "shader_parameter/fade", 0.0, life * 0.4).set_delay(life * 0.6)
	if int(sh[2]) > 1:
		t.tween_property(m, "shader_parameter/frame", float(sh[2]) - 1.0, life)
	var spin = float(l.get("spin", 0.0))
	if spin != 0.0:
		move.call(t, "spin", spin, life)
	var drift = l.get("drift", [0, 0])
	if drift[0] != 0 or drift[1] != 0:
		move.call(t, "drift", Vector2(drift[0], drift[1]), life)
	t.chain().tween_callback(node.queue_free)
	return t

# Plays an effect centred on global_pos (a point on the 2D board) after `at` seconds. opts: scale (size multiplier),
# tint ([r,g,b] mixed into every layer; a fourth number: how opaque), seed, rotation (degrees added to every layer), no_shock (no ring of
# bent air: it copies the screen once a frame, so two at a time show black, and a container squashes it). Returns the nodes made.
static func play(layer, name, global_pos, at = 0.0, opts = {}) -> Array:
	if layer == null or not is_instance_valid(layer) or not layer.is_inside_tree():
		return []
	var made = []
	var origin = global_pos - (layer.get_global_rect().position if layer is Control else Vector2.ZERO)
	var mul = float(opts.get("scale", 1.0))
	var rot = float(opts.get("rotation", 0.0))
	for l in layers(name, int(opts.get("seed", 0))):
		if opts.has("tint"):
			var tt = opts["tint"]
			if tt is Color:
				tt = [tt.r, tt.g, tt.b]
			var c = l.get("tint", [1, 1, 1])
			l["tint"] = [lerp(float(c[0]), float(tt[0]), 0.6), lerp(float(c[1]), float(tt[1]), 0.6), lerp(float(c[2]), float(tt[2]), 0.6)] + ([tt[3]] if tt.size() > 3 else [c[3]] if c.size() > 3 else [])
		var n = _place(layer, origin, l, at, mul, rot)
		if n != null:
			made.append(n)
	var sh = shock_of(name)
	if not sh.is_empty() and not opts.get("no_shock", false):
		made.append(shock(layer, global_pos, at, float(sh.get("size", 400)) * mul, float(sh.get("strength", 0.02)), float(sh.get("life", 0.5))))
	return made

# Game feel (2026-12-18): play() makes every layer when the move is planned, and a painting that was not loaded yet
# was read from disk right then: a level-up 0.6 s into a move read its four paintings (~40 ms) in the frame the move
# began, so the board hitched as it started. A layer that starts LATE_LOAD or later now asks for its picture on a
# loader thread (or its code-made stand-in on a worker) and is made halfway to its start, when the picture is in.
const LATE_LOAD = 0.15

# Starts loading what layer element `el` draws when it is not in memory yet; true when it did (the layer can wait).
static func _prepare(el) -> bool:
	if BUILTINS.has(el) or not painted(el):
		var kind = el if BUILTINS.has(el) else str(library().get("elements", {}).get(el, {}).get("fallback", "soft"))
		kind = kind if BUILTINS.has(kind) else "soft"
		if _built.has(kind):
			return false
		if not _built_tasks.has(kind):
			_built_tasks[kind] = WorkerThreadPool.add_task(_make_built.bind(kind), false, "painted fx stand-in")
		return true
	if _tex.has(el) and is_instance_valid(_tex[el]):
		return false
	var path = element_path(el)
	if _loading.has(path):
		return true
	if ResourceLoader.load_threaded_request(path, "", false) == OK:
		_loading[path] = el
		return true
	return false

# Makes a layer now when its picture is in memory, else asks for the picture on a thread (_prepare) and makes the
# layer once it is in: one that starts LATE_LOAD or later halfway to its start (_spawn_later), one that starts at
# once as soon as the picture is in (_spawn_when_in). null when the layer waits. Every painted layer goes through
# here (effects, keyword pieces, champion bursts, region signatures and spells).
static func _place(layer, origin, l, at, mul, rot = 0.0) -> Variant:
	var start = at + float(l.get("delay", 0.0))
	if _prepare(str(l.get("el", "soft"))):
		if start >= LATE_LOAD:
			_spawn_later(layer, origin, l, at, mul, rot, start * 0.5)
		else:
			_spawn_when_in(layer, origin, l, at, mul, rot)
		return null
	if l.has("particles"):
		return _particles(layer, origin, l, at, mul)
	return _spawn(layer, origin, l, at, mul, rot)

# Game feel round 22 (2026-12-18): a layer that starts at once used to read its painting from disk in the frame the
# move was drawn (a 1024 px sheet 7-11 ms on the cloud PC, several times that on a phone; keyword pieces, champion
# bursts and region signatures every time the cache had let them go). Now it waits for the loader thread, looking
# every frame, and comes in that much later: a frame or two. The wait runs on the effects' own clock (battle speed,
# hit-stops), so the layer keeps its place against the rest of the effect. After WAIT_MAX it is made anyway (the
# picture is then read in that frame, as before).
const WAIT_MAX = 0.1

static func _spawn_when_in(layer, origin, l, at, mul, rot):
	var el = str(l.get("el", "soft"))
	var made = [false]
	var t = _tween(layer)
	t.tween_method(func(waited):
		if made[0] or not is_instance_valid(layer) or not layer.is_inside_tree():
			return
		if not _is_in(el) and waited < WAIT_MAX:
			return
		made[0] = true
		var now_at = max(0.0, at - waited)
		if l.has("particles"):
			_particles(layer, origin, l, now_at, mul)
		else:
			_spawn(layer, origin, l, now_at, mul, rot), 0.0, WAIT_MAX, WAIT_MAX)

# Is what layer element `el` draws ready to use without waiting (in memory, or its thread load or stand-in done)?
static func _is_in(el) -> bool:
	if BUILTINS.has(el) or not painted(el):
		var kind = el if BUILTINS.has(el) else str(library().get("elements", {}).get(el, {}).get("fallback", "soft"))
		kind = kind if BUILTINS.has(kind) else "soft"
		return _built.has(kind) or not _built_tasks.has(kind) or WorkerThreadPool.is_task_completed(_built_tasks[kind])
	if _tex.has(el) and is_instance_valid(_tex[el]):
		return true
	var path = element_path(el)
	return not _loading.has(path) or ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS

# Makes the layer `lead` seconds (effect time) from now, `lead` sooner than it shows.
static func _spawn_later(layer, origin, l, at, mul, rot, lead):
	var t = _tween(layer)
	t.tween_interval(lead)
	t.tween_callback(func():
		if not is_instance_valid(layer) or not layer.is_inside_tree():
			return
		if l.has("particles"):
			_particles(layer, origin, l, at - lead, mul)
		else:
			_spawn(layer, origin, l, at - lead, mul, rot))

# One settled layer (see layers()) as a sprite on the 2D layer, at origin (layer-local), running its life.
static func _spawn(layer, origin, l, at, mul, extra_rot = 0.0) -> Sprite2D:
	var s = Sprite2D.new()
	var m = material_for(l)
	s.texture = texture(l.get("el", "soft"))
	s.material = m
	s.centered = true
	s.visible = false
	s.z_index = int(l.get("z", 5))
	var off = Vector2(l["offset"][0], l["offset"][1]) * mul
	s.position = origin + off
	s.rotation_degrees = float(l["rot"]) + extra_rot
	var top = s
	if l.has("flat") or l.has("orbit"):
		# lying on the table: turned first, then squashed, so it needs a parent that does the squashing
		top = Node2D.new()
		top.position = s.position
		top.scale = Vector2(1.0, float(l.get("flat", 1.0)))
		s.position = Vector2.ZERO
		top.add_child(s)
		s.tree_exited.connect(top.queue_free)
		if l.has("orbit"):
			# circling at this distance, upright all the way round, from turn0 through turn degrees
			var reach = float(l["orbit"]) * mul
			var squash = top.scale.y
			top.scale = Vector2.ONE
			var go = _tween(s)
			go.tween_interval(at + float(l["delay"]))
			go.tween_method(func(k):
				var a = deg_to_rad(float(l.get("turn0", 0.0)) + float(l.get("turn", 180.0)) * k)
				s.position = Vector2(cos(a), sin(a) * squash) * reach, 0.0, 1.0, float(l["life"]))
	layer.add_child(top)
	if l.get("behind", false):
		layer.move_child(top, 0)
	# a sheet's texture holds every frame and the shader shows one cell over the whole sprite, so the sprite is
	# sized to one cell: `size` pixels wide, as tall as the cell's shape
	var tw = float(max(1, s.texture.get_width()))
	var th = float(max(1, s.texture.get_height()))
	var cell_aspect = (th / float(l["sheet"][1])) / (tw / float(l["sheet"][0]))
	var px = float(l.get("size", 100)) * mul
	var base = Vector2(px / tw, px * cell_aspect / th)
	var start_rot = s.rotation_degrees
	var start_pos = s.position
	var move = func(t, what, v, life):
		if what == "spin":
			t.tween_property(s, "rotation_degrees", start_rot + v, life)
		else:
			t.tween_property(s, "position", start_pos + v * mul, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if l.get("ease_in", false) else Tween.EASE_OUT)
	_animate(s, m, l, at, base, start_pos, move)
	return s

# ---------- particles (free, made in code; pieces are any single-frame element) ----------

static func _ramp(l) -> Gradient:
	var c = l.get("tint", [1, 1, 1])
	var col = Color(float(c[0]), float(c[1]), float(c[2]), 1.0) * Color(float(l.get("glow", 1.0)), float(l.get("glow", 1.0)), float(l.get("glow", 1.0)), 1.0)
	var g = Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.6, Color(col.r, col.g, col.b, 0.8))
	return g

static func _particles(layer, origin, l, at, mul) -> CPUParticles2D:
	var p = CPUParticles2D.new()
	var tx = texture(str(l.get("el", "spark")))
	p.texture = tx
	var cm = CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if str(l.get("blend", "add")) == "add" else CanvasItemMaterial.BLEND_MODE_MIX
	p.material = cm
	p.z_index = 6
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = int(l["particles"])
	p.lifetime = float(l["life"])
	p.speed_scale = clamp(speed, 0.25, 8.0)
	p.randomness = 0.5
	p.position = origin + Vector2(l["offset"][0], l["offset"][1]) * mul
	p.direction = Vector2(0, -1)
	p.spread = float(l.get("angle", 180.0))
	var sp = l.get("speed", [120.0, 320.0])
	p.initial_velocity_min = float(sp[0]) * mul
	p.initial_velocity_max = float(sp[1]) * mul
	var g = l.get("gravity", [0.0, 0.0])
	p.gravity = Vector2(float(g[0]), float(g[1])) * mul
	p.damping_min = 20.0 * mul
	p.damping_max = 80.0 * mul
	var px = float(l.get("size", 18.0)) * mul / float(max(1, tx.get_width()))
	p.scale_amount_min = px * 0.5
	p.scale_amount_max = px
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.color_ramp = _ramp(l)
	p.seed = int(float(l.get("seed", 0.0)) * 1000.0)
	p.use_fixed_seed = true
	layer.add_child(p)
	var t = _tween(p)
	t.tween_interval(at + float(l["delay"]))
	t.tween_callback(func(): p.emitting = true)
	t.tween_interval(float(l["life"]) * 1.6 + 0.1)
	t.tween_callback(p.queue_free)
	return p

# ---------- every champion's own level-up painting ----------

# The painting of a champion (its first form's card id, CardDB.champion_root): assets/vfx/elements/lvl_<id>.webp
# with ":" as "--" (tools/art/vfx_art.py paints its emblem motif in its region's colour). "" when it has none.
# A champion playing a spare star set wears that set's own painting in battle (`worn`, main.start_run_battle).
static var worn = {}   # root -> element
static func champion_element(root) -> String:
	if worn.has(root) and painted(worn[root]):
		return worn[root]
	var id = "lvl_" + str(root).replace(":", "--")
	return id if str(root) != "" and painted(id) else ""

static func champion_burst(layer, root, global_pos, at, mul = 1.0) -> Variant:
	var el = champion_element(root)
	if el == "" or quality == "off" or layer == null or not is_instance_valid(layer) or not layer.is_inside_tree():
		return null
	# it comes in as the gold light settles, so the emblem reads on its own rather than adding to the glare
	var l = {"el": el, "blend": "add", "tint": [1.0, 1.0, 1.0], "size": 170.0, "s0": 0.6, "s1": 1.05, "life": 1.4,
		"in": 0.2, "erode": [0.0, 1.0], "glow": 0.95, "warp": 0.02, "radial": 1, "rot": 0.0, "offset": [0.0, -48.0],
		"delay": 0.35, "sheet": [1, 1, 1], "seed": 7.0, "drift": [0, -20]}
	var origin = global_pos - (layer.get_global_rect().position if layer is Control else Vector2.ZERO)
	return _place(layer, origin, l, at, mul)

# ---------- keyword pieces and region signatures ----------

# How a keyword's code animation moves (keyword_sigils.gd motions) shapes its painted piece's life.
const MOTION_LIFE = {
	"rise": {"drift": [0, -50]}, "fountain": {"drift": [0, -60]}, "pillar": {"drift": [0, -40]},
	"rain": {"drift": [0, 40]}, "drip": {"drift": [0, 30]},
	"implode": {"s0": 1.3, "s1": 0.5}, "orbit": {"spin": 120}, "spiral": {"spin": 200}, "halo": {"spin": 60},
	"ring": {"s0": 0.4, "s1": 1.25}, "burst": {"s0": 0.4, "s1": 1.2}, "bloom": {"s0": 0.3, "s1": 1.1},
	"sweep": {"drift": [40, 0]}, "wave": {"drift": [30, -10]}, "zigzag": {"spin": -80}, "swarm": {"spin": 40},
	"pulse": {"s0": 0.8, "s1": 1.05}, "cross": {"spin": 45},
}

# The painted piece for a keyword recipe's shape (vfx.json "keyword_shapes"), or "" for none.
static func keyword_element(recipe) -> String:
	var own = own_painting(recipe)
	if own != "":
		return own
	return str(library().get("keyword_shapes", {}).get(str(recipe.get("shape", "")), ""))

# A keyword's or card-effect kind's own painting (kwp_<keyword id> / fxp_<kind>; KeywordSigils puts "id" / "fx"
# in its recipes), "" when it has none (a studio keyword): then the shape's shared piece is used.
static func own_painting(recipe) -> String:
	var id = ""
	if recipe.has("id"):
		id = "kwp_" + str(recipe["id"]).replace(":", "--")
	elif recipe.has("fx"):
		id = "fxp_" + str(recipe["fx"])
	return id if id != "" and painted(id) else ""

# A keyword's painted piece under its code animation: the shape picks the painting, the recipe's colours tint it and
# its motion moves it, so every keyword keeps its own look. reverse (a keyword lost) shrinks it inward.
static func keyword_underlay(layer, global_pos, recipe, at, card_w = 120.0, reverse = false) -> Variant:
	var el = keyword_element(recipe)
	if el == "" or quality == "off" or layer == null or not is_instance_valid(layer) or not layer.is_inside_tree():
		return null
	var col = recipe.get("col", [1.0, 1.0, 1.0])
	var own = el.begins_with("kwp_") or el.begins_with("fxp_")
	var l = {"el": el, "blend": "add", "tint": [col[0], col[1], col[2]], "size": card_w * 1.6, "s0": 0.5, "s1": 1.1,
		"life": 0.62, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.1, "warp": 0.04, "radial": 1}
	l.merge(MOTION_LIFE.get(str(recipe.get("motion", "")), {}), true)
	if own:
		# painted in its own colours already: a light tint, upright, turning a little at most
		l["tint"] = [lerp(1.0, float(col[0]), 0.25), lerp(1.0, float(col[1]), 0.25), lerp(1.0, float(col[2]), 0.25)]
		l["size"] = card_w * 1.45
		l["spin"] = clamp(float(l.get("spin", 0.0)), -30.0, 30.0)
		l["life"] = 0.75
		l["glow"] = 1.2
	if reverse:
		var a = float(l["s0"])
		l["s0"] = l["s1"]
		l["s1"] = a
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([el, recipe.get("motion", ""), col])
	l["rot"] = rng.randf_range(-12.0, 12.0) if own else rng.randf_range(0.0, 360.0)
	l["offset"] = [0.0, 0.0]
	l["delay"] = 0.0
	l["sheet"] = sheet_of(el)
	l["seed"] = rng.randf_range(0.0, 50.0)
	if quality == "light":
		l["size"] = float(l["size"]) * 0.85
	var origin = global_pos - (layer.get_global_rect().position if layer is Control else Vector2.ZERO)
	return _place(layer, origin, l, at, 1.0)

# A region's signature (vfx.json "regions": element + colour): a card of that region showing off. "" if none.
static func region_signature(region) -> Dictionary:
	return library().get("regions", {}).get(str(region), {})

# A ring of bent air spreading from global_pos (full quality and flashes on only).
static func shock(layer, global_pos, at, size = 400.0, strength = 0.02, life = 0.5, light = Color(1.0, 0.85, 0.6)) -> Variant:
	if layer == null or not layer.is_inside_tree() or quality != "full" or not flashes:
		return null
	var r = ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(size, size)
	var origin = global_pos - (layer.get_global_rect().position if layer is Control else Vector2.ZERO)
	r.position = origin - r.size / 2
	var m = ShaderMaterial.new()
	m.shader = SHOCK_SHADER
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("light", light)
	m.set_shader_parameter("radius", 0.0)
	m.set_shader_parameter("fade", 0.0)
	r.material = m
	r.visible = false
	layer.add_child(r)
	var t = _tween(r)
	t.tween_interval(at)
	t.tween_callback(func(): r.visible = true)
	t.set_parallel(true)
	t.tween_property(m, "shader_parameter/radius", 0.46, life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "shader_parameter/fade", 1.0, life * 0.1)
	t.tween_property(m, "shader_parameter/fade", 0.0, life * 0.6).set_delay(life * 0.4)
	t.chain().tween_callback(r.queue_free)
	return r

# A dying card burns away: `ghost` (a Control already on the effects layer) is moved into a CanvasGroup whose shader
# eats it with noise from the edges in, leaving a glowing rim. Its own tweens (falling, fading) carry on as before.
static func dissolve(ghost, at, dur = 0.5, rim = Color(1.0, 0.55, 0.2)) -> Variant:
	if quality != "full" or ghost == null or not is_instance_valid(ghost) or not ghost.is_inside_tree():
		return null
	var parent = ghost.get_parent()
	var g = CanvasGroup.new()
	g.fit_margin = 24.0
	var m = ShaderMaterial.new()
	m.shader = DISSOLVE_SHADER
	m.set_shader_parameter("edge_colour", rim)
	m.set_shader_parameter("seed", float(ghost.get_instance_id() % 97))
	m.set_shader_parameter("erode", 0.0)
	g.material = m
	parent.add_child(g)
	parent.move_child(g, ghost.get_index())
	ghost.reparent(g, false)
	var t = _tween(g)
	t.tween_interval(at)
	t.tween_callback(func():
		if is_instance_valid(ghost) and ghost.is_inside_tree():
			var vp = ghost.get_viewport_rect().size
			var gr = ghost.get_global_rect()
			m.set_shader_parameter("box", Vector4(gr.position.x / vp.x, gr.position.y / vp.y, gr.size.x / vp.x, gr.size.y / vp.y)))
	t.tween_property(m, "shader_parameter/erode", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# the group goes when its card has gone (the card's own tween frees it)
	ghost.tree_exited.connect(func():
		if is_instance_valid(g):
			g.queue_free())
	return g

# A glowing trail from `from` to `to` (global points) that draws itself and burns out: an attacker's charge, a bolt.
static func trail(layer, from, to, at, colour = Color(1.0, 0.8, 0.45), width = 22.0, life = 0.32) -> Variant:
	if layer == null or not layer.is_inside_tree() or quality == "off":
		return null
	var origin = layer.get_global_rect().position if layer is Control else Vector2.ZERO
	var line = Line2D.new()
	line.texture = texture("streak")
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.width = width
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var g = Gradient.new()
	g.set_color(0, Color(colour, 0.0))
	g.set_color(1, Color(colour.lightened(0.4), 1.0))
	line.gradient = g
	var cm = CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	line.material = cm
	var a = from - origin
	var b = to - origin
	line.points = PackedVector2Array([a, a])
	line.visible = false
	line.z_index = 4
	layer.add_child(line)
	var t = _tween(line)
	t.tween_interval(at)
	t.tween_callback(func(): line.visible = true)
	t.tween_method(func(k):
		var steps = 10
		var pts = PackedVector2Array()
		for i in range(steps + 1):
			var f = float(i) / steps * k
			# a slight arc, so the trail reads as motion rather than a ruled line
			var bend = (b - a).orthogonal().normalized() * sin(f * PI) * 14.0
			pts.append(a.lerp(b, f) + bend)
		line.points = pts, 0.0, 1.0, life * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(line, "modulate:a", 0.0, life * 0.55)
	t.tween_callback(line.queue_free)
	return line
