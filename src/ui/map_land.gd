extends RefCounted
# The living adventure map (2026-12-23, Thomas: a painted landscape that changes by region in place of icons on a road).
# Behind the map's roads lies the land the adventure runs through: its far country on the horizon (it moves slower than
# the road, so the land has depth), its ground underfoot, and towers, ruins, trees and banners cut out of the region's own
# paintings. Every stop stands at a place that says what it is (a camp fire, a market, a ruin, the fortress at the end), the
# roads are worn into the ground, lamps and windows glow, something crosses the sky. What walks on it (the Hunter, the
# rival, foes with a grudge) is in map_movers.gd.
#   land_of(region, seed)   which land that is, "" for none (pure)       PLACES  what stands at which stop
#   plan(...)               where everything stands (pure, the same for as long as the run lasts)
#   add(...)                lays it under the map (called by map_screen.gd)
# Pictures and assets/map_land/map_land.json come from tools/art/map_land.py (a new region needs its row there). Without
# them, outside the scene tree or with the setting "living_map" off the map keeps its plain look. Speed: the land is a
# handful of draws that never change; moving the map only moves nodes. Nothing here is full-screen noise.
const ArtFolder = preload("res://src/content/art_folder.gd")
const Movers = preload("res://src/ui/map_movers.gd")
const MapView = preload("res://src/ui/map_view.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const Rng = preload("res://src/engine/rng.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Weather = preload("res://src/ui/drama/weather.gd")

const TABLE = "res://assets/map_land/map_land.json"
const CHEST = "res://assets/vfx/drama/chest_closed.webp"
# How tall a thing stands on the map, in map pixels (the ones by the horizon a little smaller, see grown()).
const TALL = {"fort": 210.0, "gate": 126.0, "home": 104.0, "ruin": 108.0, "tree": 112.0, "stone": 54.0, "lamp": 66.0,
	"banner": 96.0, "shrine": 80.0, "chest": 50.0, "fire": 40.0}
# What stands at a stop, best first (a land that has none of a kind takes the next). "chest" and "fire" are in every land.
const PLACES = {"boss": ["fort"], "midboss": ["gate", "ruin", "home"], "elite": ["ruin", "gate", "shrine"], "encounter": ["banner", "stone", "ruin"],
	"start": ["home", "gate"], "shop": ["home", "ruin"], "trader": ["home", "gate"], "healer": ["fire"], "treasure": ["chest"], "gold": ["chest"],
	"relic": ["shrine", "ruin"], "power": ["shrine", "stone"], "event": ["shrine", "ruin"], "champion": ["lamp", "home", "banner"],
	"card": ["lamp", "stone"], "item": ["stone", "shrine"], "upgrade": ["shrine", "stone"], "removal": ["stone"]}
# What stands about between the roads: [kind, how often].
const ABOUT = [["tree", 9], ["stone", 9], ["banner", 2], ["lamp", 2], ["ruin", 2], ["shrine", 1], ["gate", 1]]
const FREE = Vector2(132, 118)  # map pixels between two things that only stand about
const BEYOND = 420.0            # the land goes on this far past the first and last stop
const HEAD = 30.0               # the horizon lies this far above the middle of the highest stop
const HIGHEST = 0.44            # ... and never lower than this part of the page
const SINK = 46.0               # the far country's foot goes on this far under the ground's misty edge
const DRIFT = 0.55              # how fast the far country moves, at most, beside the road
const VEIL = 0.62               # how thick the night lies over it
const NIGHT = Color(0.72, 0.8, 1.0)
const GROUND_LIGHT = 56.0 / 255.0   # how light a ground is at least on average, as far as LIFT_MAX goes: the grounds are cut
const LIFT_MAX = 1.6                # from dark paintings, and on a phone in daylight most of them were nearly black
const DARK = Color(0.74, 0.62, 0.98)
const FADE = 0.35

static var only = ""    # tools: show this land whatever the road's region is
static var _table = {}
static var _kept = {}   # {"slug", "far", "ground", "things"}: the pictures of the land shown last

# ---------- which land, and where things stand (pure) ----------

static func table() -> Dictionary:
	if _table.is_empty() and FileAccess.file_exists(TABLE):
		var data = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		_table = data if data is Dictionary else {}
	return _table

# region: as the adventure names it or its key. A land without paintings of its own looks like the base land with the same
# weather; uncharted country (generated maps) is another land each run.
static func land_of(region: String, key := 0) -> String:
	if only != "":
		return only
	var own = RegionArt.slug(region) if region != "" else "iron_dominion"   # The Ashen Road names none: old keeps and mountains
	if table().has(own):
		return own
	var base = ["crimson_reach", "iron_dominion", "frostmere", "gearhaven", "cinderholt", "hollowfen", "saltspire", "starweald", "thornwild"]
	var kind = Weather.kind_of(region)
	for slug in base:
		if kind != "" and Weather.kind_of(slug.replace("_", " ")) == kind:
			return slug
	return base[absi(key) % base.size()] if table().has(base[0]) else ""

# How much a ground picture is lit up (1 = as painted).
static func lift_of(img: Image) -> float:
	var small = img.duplicate()
	small.resize(8, 8, Image.INTERPOLATE_TRILINEAR)
	var sum = 0.0
	for x in range(8):
		for y in range(8):
			var c = small.get_pixel(x, y)
			sum += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
	return clampf(GROUND_LIGHT / maxf(0.01, sum / 64.0), 1.0, LIFT_MAX)

static func picture(slug: String, part: String) -> String:
	return ArtFolder.find("map_land", "%s_%s" % [slug, part])

# Is there a land to show at all (a phone without its art pack has none)?
static func ready(slug: String) -> bool:
	return slug != "" and picture(slug, "far") != "" and picture(slug, "ground") != "" and picture(slug, "things") != ""

# What a stop is, for PLACES.
static func place_of(n: Dictionary, first: String, last: Array) -> String:
	if str(n["id"]) == first and not n.has("enemy"):
		return "start"
	var t = str(n.get("type", ""))
	if t == "boss":
		return "boss" if last.has(n["id"]) else "midboss"
	return t if PLACES.has(t) else "event"

# Bigger towards you, smaller by the horizon.
static func grown(y: float, top: float, bottom: float) -> float:
	return lerpf(0.84, 1.1, clampf((y - top) / maxf(1.0, bottom - top), 0.0, 1.0))

# Where everything stands: [{"kind", "i" (its place in the land's list, -1 for a chest or a fire), "at" (the middle of its
# foot), "tall", "flip", "stop" (the stop it stands at, or "")}], the furthest first. roads: [from, to] middles of stops.
# hidden: stops the map's fog still covers (nothing shows there).
static func plan(things: Array, nodes: Array, centers: Dictionary, roads: Array, extent: Vector2, axis: int, key: int, hidden := {}) -> Array:
	var kinds = {}
	for i in range(things.size()):
		kinds.get_or_add(str(things[i]["k"]), []).append(i)
	var out = []
	var first = ""
	var last = []
	var top = INF
	var bottom = -INF
	for n in nodes:
		if not centers.has(n["id"]):
			continue
		var c = centers[n["id"]]
		top = minf(top, c.y)
		bottom = maxf(bottom, c.y)
		if first == "" or (c[axis] < centers[first][axis] if axis == 0 else c[axis] > centers[first][axis]):
			first = str(n["id"])
		if n.get("next", []).is_empty():
			last.append(n["id"])
	if top == INF:
		return out
	var seen = {}
	var blocked = []   # Rect2: stops with their names, and what stands already
	for id in centers:
		blocked.append(Rect2(centers[id] - Vector2(66, 60), Vector2(132, 142)))
	for n in nodes:
		if not centers.has(n["id"]) or hidden.has(str(n["id"])):
			continue
		var c = centers[n["id"]]
		var r = Rng.new(key * 7 + str(n["id"]).md5_text().substr(0, 7).hex_to_int())
		r.next_int(9)
		for kind in PLACES[place_of(n, first, last)]:
			if not (kind in ["chest", "fire"] or kinds.has(kind)):
				continue
			var i = -1
			if kinds.has(kind):
				# the one seen least so far: a land has three ruins at most, two of a kind side by side look copied
				i = kinds[kind][r.next_int(kinds[kind].size())]
				for other in kinds[kind]:
					if seen.get(other, 0) < seen.get(i, 0):
						i = other
				var spare = PLACES[place_of(n, first, last)].filter(func(k): return kinds.has(k) and k != kind)
				if seen.get(i, 0) >= 2 and not spare.is_empty() and kind != "fort":   # ... or something else that suits the stop
					kind = spare[0]
					i = kinds[kind][r.next_int(kinds[kind].size())]
				seen[i] = seen.get(i, 0) + 1
			var side = 1.0 if r.next_int(2) == 0 else -1.0
			var tall = TALL[kind] * grown(c.y, top, bottom)
			var wide = tall * (float(things[i]["r"][2]) / things[i]["r"][3] if i >= 0 else 1.2)
			var foot = c + Vector2(side * (20.0 + wide * 0.26), 4.0)   # beside the stop, half behind it
			if kind == "fort":
				foot = c + Vector2(0, 14.0)
			elif kind in ["chest", "fire", "stone", "banner", "lamp"]:
				foot = c + Vector2(side * (30.0 + wide * 0.36), 20.0)
			out.append({"kind": kind, "i": i, "at": foot, "tall": tall, "flip": r.next_int(2) == 0 and kind != "fort", "stop": str(n["id"])})
			blocked.append(Rect2(foot - Vector2(wide * 0.5, tall), Vector2(wide, tall)))
			break
	# the rest of the land: jittered over a grid, clear of stops, roads and each other
	var ways = []
	for w in roads:
		ways.append(MapView.curve(w[0], w[1], axis, 10))
	var bag = []
	for a in ABOUT:
		if kinds.has(a[0]):
			for k in range(a[1]):
				bag.append(a[0])
	if bag.is_empty():
		return out
	var r = Rng.new(key * 13 + 5)
	var from = Vector2(-BEYOND, top - HEAD + 26.0)
	var to = Vector2(extent.x + BEYOND, maxf(bottom + 330.0, extent.y + 120.0))
	var row = 0
	var y = from.y
	while y < to.y:
		var x = from.x + (FREE.x * 0.5 if row % 2 == 1 else 0.0)
		while x < to.x:
			var at = Vector2(x + r.next_int(70) - 35, y + r.next_int(64) - 20)
			var kind = bag[r.next_int(bag.size())]
			var i = kinds[kind][r.next_int(kinds[kind].size())]
			var flip = r.next_int(2) == 0
			var skip = r.next_int(100) < 16
			x += FREE.x
			var tall = TALL[kind] * grown(at.y, top, bottom) * 0.92
			var wide = tall * float(things[i]["r"][2]) / things[i]["r"][3]
			var box = Rect2(at - Vector2(wide * 0.5, tall), Vector2(wide, tall + 6.0))
			if skip or at.y < from.y or blocked.any(func(b): return b.intersects(box)) or _crosses(ways, box):
				continue
			out.append({"kind": kind, "i": i, "at": at, "tall": tall, "flip": flip, "stop": ""})
			blocked.append(box.grow(-minf(box.size.x, box.size.y) * 0.12))
		y += FREE.y
		row += 1
	out.sort_custom(func(a, b): return a["at"].y < b["at"].y if a["at"].y != b["at"].y else a["at"].x < b["at"].x)
	return out

# Does a road run through the box?
static func _crosses(ways: Array, box: Rect2) -> bool:
	var near = box.grow_individual(20, 4, 20, 16)
	for w in ways:
		if maxf(w[0].x, w[-1].x) < near.position.x or minf(w[0].x, w[-1].x) > near.end.x or maxf(w[0].y, w[-1].y) < near.position.y or minf(w[0].y, w[-1].y) > near.end.y:
			continue
		for i in range(w.size()):
			if near.has_point(w[i]) or (i > 0 and near.has_point((w[i - 1] + w[i]) / 2.0)):
				return true
	return false

# The far country: [its left edge, its scale] in the page. wide: the page's width, down: how far below the page's top its
# foot is, size: the strip's; moved 0..1: how far along the map you look; room: how far the map can move, in pixels.
static func far_place(size: Vector2, wide: float, down: float, moved: float, room: float) -> Array:
	var s = maxf(down / size.y, wide * 1.12 / size.x)
	var spare = size.x * s - wide
	var travel = minf(spare, room * DRIFT)
	return [-(spare - travel) - travel * moved, s]

# ---------- on the page ----------

# Lays the land under `pan` over the whole page (past the edge margins `bleed`). info: {"slug", "nodes", "centers", "roads",
# "extent", "dir", "key", "hidden", "night", "dark", "margins"}. Null when this land has no pictures or there is no page to show it on.
static func add(ui, pan, info: Dictionary) -> Variant:
	if not ui.is_inside_tree() or not ready(info["slug"]):
		return null
	var land = Land.new()
	land.name = "MapLand"
	land.ui = ui
	land.pan = pan
	land.info = info
	land.moving = not UITheme.reduced_motion and ui.effects_level() != "off"
	ui.screen_root.add_child(land)   # a margin container: it gives the land the page's rect
	ui.screen_root.move_child(land, 0)
	pan.land = land
	land.start()
	return land

class Land extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var ui
	var pan
	var info = {}
	var moving = true
	var things = []
	var colours = {}
	var far = null
	var stage = null      # everything that lies on the map: it takes the map's place and size
	var life = null       # what shines and walks on it, with the stage's place and size: it lies over the night
	var ground = null
	var shade = null
	var sky = null        # NightUI.NightSky, when night falls somewhere on this road
	var horizon = 0.0     # in the page
	var top = 0.0         # the highest stop's middle, on the map
	var _task = -1
	var _loaded = {}
	var _job = {}

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		set_process(false)

	func start():
		var row = Host.table()[info["slug"]]
		things = row["things"]
		colours = {"mist": Color(row["mist"]), "ground": Color(row["ground"])}
		top = INF
		for id in info["centers"]:
			top = minf(top, info["centers"][id].y)
		if Host._kept.get("slug", "") == info["slug"]:
			_loaded = Host._kept
			build()
			return
		# read off the main thread: the plain map shows until the land is there
		_job = {"slug": info["slug"]}
		var job = _job
		var files = {}
		for part in ["far", "ground", "things"]:
			files[part] = Host.picture(info["slug"], part)
		_task = WorkerThreadPool.add_task(func():
			for part in files:
				var img = ArtFolder.load_image(files[part])
				if img != null:
					img.generate_mipmaps()   # the map is mostly seen smaller than these are
				if part == "ground" and img != null:
					job["lift"] = Host.lift_of(img)
				job[part] = img)
		set_process(true)

	func _process(_delta):
		if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
			return
		set_process(false)
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var got = {"slug": _job["slug"], "lift": _job.get("lift", 1.0)}
		for part in ["far", "ground", "things"]:
			if _job.get(part) == null:
				return   # a broken file: the plain map stays
			got[part] = ImageTexture.create_from_image(_job[part])
		Host._kept = got
		_loaded = got
		build()
		if moving:
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, Host.FADE)

	func _exit_tree():
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		if is_instance_valid(ui) and is_instance_valid(ui.backdrop) and ui.backdrop.get_meta("under_land", 0) == get_instance_id():
			ui.backdrop.remove_meta("under_land")
			ui.backdrop.visible = true

	func built() -> bool:
		return stage != null

	func build():
		var tint = Color.WHITE
		if info.get("dark", false):
			tint = Host.DARK
		if info.get("night", false):
			tint *= Host.NIGHT
		far = Far.new()
		far.name = "MapFar"
		far.tex = _loaded["far"]
		far.modulate = tint
		add_child(far)
		stage = Control.new()
		stage.name = "MapStage"
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.size = info["extent"]   # every layer on it has the map's box: a control is only drawn while its own box is on the screen
		add_child(stage)
		life = stage.duplicate(0)
		life.name = "MapLife"
		add_child(life)
		ground = Ground.new()
		ground.name = "MapGround"
		ground.tex = _loaded["ground"]
		ground.mist = colours["mist"]
		ground.wide = Vector2(-Host.BEYOND * 3.0, info["extent"].x + Host.BEYOND * 3.0)
		var lift = float(_loaded.get("lift", 1.0))
		ground.modulate = tint * Color(lift, lift, lift)
		stage.add_child(ground)
		var axis = 1 if info["dir"] == "up" else 0
		var roads = Roads.new()
		roads.name = "MapRoads"
		roads.ways = info["roads"]
		roads.axis = axis
		roads.earth = colours["ground"]
		roads.modulate = tint
		stage.add_child(roads)
		var spread = Host.plan(things, info["nodes"], info["centers"], info["roads"], info["extent"], axis, info["key"], info["hidden"])
		var set_piece = Things.new()
		set_piece.name = "MapThings"
		set_piece.tex = _loaded["things"]
		set_piece.things = things
		set_piece.plan = spread
		set_piece.mist = colours["mist"]
		set_piece.top = top
		set_piece.modulate = tint
		stage.add_child(set_piece)
		var lights = Lights.new()
		lights.name = "MapLights"
		lights.gather(things, spread)
		life.add_child(lights)
		for h in info["haunts"]:
			var f = Movers.Figure.new().setup(h["kind"], h["colour"], 46.0 if h["kind"] == "hoarder" else 60.0, info["centers"][h["stop"]] + Vector2(0, 6), 62.0, info["key"] % 9 + life.get_child_count())
			f.moving = moving
			f.secs = 6.0 if h["kind"] == "hoarder" else 11.0
			life.add_child(f)
		if not info["hidden"].is_empty():
			var fog = Fog.new()
			fog.name = "MapMist"
			fog.colour = colours["mist"].lerp(Color("#aab2c8"), 0.45)
			for id in info["hidden"]:
				if info["centers"].has(id):
					fog.at.append(info["centers"][id])
			life.add_child(fog)
		shade = Shade.new()
		shade.name = "MapShade"
		add_child(shade)
		take_sky()
		if moving:
			lights.breathe()
			far.liven(things, _loaded["things"], info["key"])
		for layer in stage.get_children() + life.get_children():
			if not layer is Movers.Figure:
				layer.size = info["extent"]
		get_tree().create_timer(Host.FADE + 0.1).timeout.connect(_cover)
		follow()

	# The night lies over the whole page now, not only over the map's window.
	func take_sky():
		if sky == null or not is_instance_valid(sky):
			return
		sky.reparent(self, false)
		if life != null:
			move_child(sky, life.get_index())
		sky.modulate.a = Host.VEIL   # the land shows through it
		sky.set_anchors_preset(Control.PRESET_TOP_LEFT)
		sky.edge = 0.0
		follow()

	# Nothing of the painting behind the page shows any more: a phone need not draw it. (Claimed only now: the page before
	# this one may still be going.)
	func _cover():
		if is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(ui.backdrop):
			ui.backdrop.set_meta("under_land", get_instance_id())
			ui.backdrop.visible = false

	func _notification(what):
		if what == NOTIFICATION_RESIZED:
			follow()

	# The map moved or changed its size: the land goes with it.
	func follow():
		if stage == null or not is_instance_valid(pan):
			return
		var m = info["margins"]
		var page = Rect2(Vector2(-m[0], -m[1]), size + Vector2(m[0] + m[2], m[1] + m[3]))
		var at = pan.global_position - global_position
		var s = get_global_transform().get_scale()
		at /= Vector2(maxf(s.x, 0.01), maxf(s.y, 0.01))
		var place = (at + pan.offset + pan.lead()).round()
		stage.position = place
		stage.scale = Vector2(pan.zoom, pan.zoom)
		life.position = stage.position
		life.scale = stage.scale
		horizon = place.y + (top - Host.HEAD) * pan.zoom
		if info["dir"] != "up":
			horizon = minf(horizon, page.position.y + page.size.y * Host.HIGHEST)
		ground.position.y = (horizon - place.y) / pan.zoom
		var room = pan.room().x
		var moved = clampf(-pan.offset.x / room, 0.0, 1.0) if room > 0.0 else 0.5
		if info["dir"] == "up":
			room = page.size.x
			moved = clampf(1.0 + pan.offset.y / maxf(1.0, pan.room().y), 0.0, 1.0)   # the road's end is at the top
		var down = maxf(60.0, horizon + Host.SINK - page.position.y)
		var p = Host.far_place(far.tex.get_size(), page.size.x, down, moved, room)
		far.position = page.position
		far.show_part(p[0], down, p[1], page.size.x)
		if sky != null:
			sky.position = page.position
			sky.size = page.size
			sky.origin = at - page.position
			sky.queue_redraw()
		if shade != null and (shade.position != page.position or shade.size != page.size):
			shade.position = page.position
			shade.size = page.size

# The strip of far country, and what moves in it (big things that walk, wings that cross the sky).
class Far extends Control:
	var tex
	const STRIP = Vector2(2910, 330)   # its size as it is made (phones may hold a smaller copy)
	var air = Control.new()   # what moves in it, placed on a strip of that size
	var _to = Rect2()
	var _from = Rect2()
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		air.mouse_filter = Control.MOUSE_FILTER_IGNORE
		air.name = "MapAir"
		add_child(air)

	# Only the part you see is drawn.
	func show_part(left: float, foot: float, s: float, wide: float):
		var high = minf(foot, tex.get_height() * s)
		_to = Rect2(0, foot - high, wide, high)
		size = Vector2(wide, foot)
		_from = Rect2(-left / s, tex.get_height() - high / s, wide / s, high / s)
		air.position = Vector2(left, foot - tex.get_height() * s)
		air.scale = Vector2(s, s) * (tex.get_height() / STRIP.y)
		queue_redraw()
	func _draw():
		draw_texture_rect_region(tex, _to, _from)

	func liven(things: Array, sheet, key: int):
		var r = Rng.new(key + 11)
		var s = sheet.get_width() / 1024.0
		var fliers = things.filter(func(t): return t["k"] == "fly")
		var giants = things.filter(func(t): return t["k"] == "giant")
		for i in range(mini(giants.size(), 2)):
			var t = giants[(r.next_int(giants.size()) + i) % giants.size()]
			var g = Walker.new()
			g.name = "MapGiant%d" % i
			g.cut(sheet, t["r"], s, 74.0 - i * 16.0)
			g.modulate = Color(0.8, 0.76, 0.78, 0.82)
			var x = STRIP.x * (0.3 + 0.36 * i + r.next_int(100) / 900.0)
			g.stride(Vector2(x, STRIP.y - 62.0 - i * 6.0), -120.0 if i == 0 else 90.0, 46.0 + i * 13.0)
			air.add_child(g)
		for i in range(2 if fliers.is_empty() else mini(3, fliers.size() + 1)):
			var f
			if fliers.is_empty() or i == 2:
				f = Flock.new()
				f.count = 5 + r.next_int(5)
				f.seed_of = key + i * 17
			else:
				f = Walker.new()
				f.cut(sheet, fliers[i % fliers.size()]["r"], s, 30.0 + 9.0 * (i % 2))
				f.flying = true
				f.modulate = Color(0.85, 0.85, 0.9, 0.9)
			f.name = "MapFlier%d" % i
			f.y = 44.0 + 46.0 * i + r.next_int(26)
			f.life = 46.0 + 17.0 * i + r.next_int(12)
			f.began = r.next_int(1000) / 1000.0
			f.back = r.next_int(2) == 0
			air.add_child(f)
			f.cross(STRIP.x)

# A cut-out that walks or flies. Only its place changes, so nothing is drawn again.
class Walker extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var tex
	var src = Rect2()
	var box = Rect2()
	var flying = false
	var y = 0.0
	var life = 40.0
	var began = 0.0
	var back = false
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _enter_tree():
		Host.boxed(self, Rect2(-140, -140, 280, 280))
	func cut(sheet, r, s: float, tall: float):
		tex = sheet
		src = Rect2(r[0] * s, r[1] * s, r[2] * s, r[3] * s)
		var wide = tall * r[2] / r[3]
		box = Rect2(-wide / 2.0, -tall, wide, tall)
	func _draw():
		draw_texture_rect_region(tex, box, src)

	# Back and forth over `way` pixels, swaying from foot to foot.
	func stride(at: Vector2, way: float, secs: float):
		position = at
		var t = create_tween().set_loops()
		t.tween_method(_step.bind(at, way), 0.0, 1.0, secs)
		t.tween_method(_step.bind(at, way), 1.0, 0.0, secs)
	func _step(f: float, at: Vector2, way: float):
		var beat = f * absf(way) / 7.0
		position = at + Vector2(way * f, -absf(sin(beat)) * 1.6)
		rotation = sin(beat) * 0.018

	func cross(wide: float):
		_fly(began, wide)
		var t = create_tween()
		t.tween_method(_fly.bind(wide), began, 1.0, life * (1.0 - began))
		t.tween_callback(func(): create_tween().set_loops().tween_method(_fly.bind(wide), 0.0, 1.0, life))
	func _fly(f: float, wide: float):
		var x = lerpf(-90.0, wide + 90.0, f)
		position = Vector2(wide - x if back else x, y + sin(f * TAU * 3.0) * 9.0)
		rotation = sin(f * TAU * 5.0) * 0.06
		scale.x = 1.0 if back else -1.0

# A few birds, far away. Their wings beat three times a second.
class Flock extends Walker:
	var count = 6
	var seed_of = 1
	var _birds = []
	var _beat = 0
	var _wait = 0.0
	func _ready():
		var r = Rng.new(seed_of)
		for i in range(count):
			_birds.append([Vector2(-absf(i - count / 2.0) * 11.0 + r.next_int(7), (i - count / 2.0) * 7.0 + r.next_int(6)), r.next_int(3), 3.4 + r.next_int(12) / 10.0])
	func _process(delta):
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.16
			_beat += 1
			queue_redraw()
	func _draw():
		var ink = Color(0.03, 0.03, 0.06, 0.75)
		for b in _birds:
			var up = [-0.7, 0.1, 0.5, 0.1][(_beat + b[1]) % 4] * b[2]
			draw_polyline(PackedVector2Array([b[0] + Vector2(-b[2], up), b[0], b[0] + Vector2(b[2], up)]), ink, 1.2, true)

# The ground: rows of the region's tile, closer together towards the horizon, with mist where it meets the far country.
class Ground extends Control:
	const ROWS = [0.0, 14.0, 34.0, 62.0, 100.0, 150.0, 220.0, 320.0, 480.0, 760.0, 1400.0, 3600.0]
	const HAZE = 7   # rows the mist lies over: no use blending a whole page with nothing
	var tex
	var mist = Color.GRAY
	var wide = Vector2(-1000, 3000)
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	# Where a row of the ground lies in its tile: squeezed near the horizon, plain further down.
	static func along(y: float) -> float:
		return (y * 1.7 + 240.0 * (1.0 - exp(-y / 95.0))) / 512.0

	func _draw():
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		var veil = PackedColorArray()
		var order = PackedInt32Array()
		for k in range(ROWS.size()):
			var y = ROWS[k]
			var near = clampf(y / 420.0, 0.0, 1.0)
			var light = lerpf(1.0, 0.8, near)
			for x in [wide.x, wide.y]:
				pts.append(Vector2(x, y))
				uvs.append(Vector2(x / 512.0, along(y)))
				cols.append(Color(light, light, light, clampf(y / 30.0, 0.0, 1.0)))
				if k < HAZE:
					veil.append(Color(mist, 0.62 * exp(-y / 70.0) * clampf(y / 20.0, 0.25, 1.0) * (1.0 if k < HAZE - 1 else 0.0)))
			if k > 0:
				var a = (k - 1) * 2
				order.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order.slice(0, (HAZE - 1) * 6), pts.slice(0, HAZE * 2), veil)

# The roads: earth worn lighter than the ground beside it, with darker edges. (Which roads are open or walked is drawn over
# them by MapView, as on the plain map.)
class Roads extends Control:
	const HALF = 17.0
	var ways = []
	var axis = 0
	var earth = Color.GRAY
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var worn = earth.lerp(Color("#d8b98c"), 0.42)
		var bands = [[-1.55, Color(0, 0, 0, 0.0)], [-1.0, Color(0, 0, 0, 0.30)], [-0.72, Color(worn, 0.30)], [-0.3, Color(worn, 0.46)], [0.0, Color(worn, 0.34)],
			[0.3, Color(worn, 0.46)], [0.72, Color(worn, 0.30)], [1.0, Color(0, 0, 0, 0.30)], [1.55, Color(0, 0, 0, 0.0)]]
		for w in ways:
			_ribbon(MapView.curve(w[0], w[1], axis, 22), bands)

	func _ribbon(road: PackedVector2Array, bands: Array):
		var pts = PackedVector2Array()
		var cols = PackedColorArray()
		var order = PackedInt32Array()
		var n = bands.size()
		for i in range(road.size()):
			var way = (road[mini(i + 1, road.size() - 1)] - road[maxi(i - 1, 0)]).normalized()
			var side = way.orthogonal() * HALF * (1.0 + 0.10 * sin(road[i].x * 0.045 + road[i].y * 0.07))
			side.y *= 0.72   # it lies on the ground, seen from in front
			for b in bands:
				pts.append(road[i] + side * b[0])
				cols.append(b[1])
			if i > 0:
				for k in range(n - 1):
					var a = (i - 1) * n + k
					order.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, pts, cols)

# Everything that stands on the land, in one go: first the shadows, then the things from the back to the front.
class Things extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var tex
	var things = []
	var plan = []
	var mist = Color.GRAY
	var top = 0.0
	var _chest = null
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var s = tex.get_width() / 1024.0
		var soft = Host.puff()
		for p in plan:
			var w = p["tall"] * (float(things[p["i"]]["r"][2]) / things[p["i"]]["r"][3] if p["i"] >= 0 else 1.2) * 1.25
			draw_texture_rect(soft, Rect2(p["at"].x - w * 0.5, p["at"].y - w * 0.11, w, w * 0.2), false, Color(0, 0, 0, 0.5))
		for p in plan:
			if p["i"] < 0:
				if p["kind"] == "chest":
					if _chest == null:
						_chest = load(Host.CHEST)
					var h = p["tall"]
					var cw = h * _chest.get_width() / _chest.get_height()
					draw_texture_rect(_chest, Rect2(p["at"].x - cw / 2.0, p["at"].y - h, cw, h), false)
				else:
					_camp(p["at"], p["tall"])
				continue
			var r = things[p["i"]]["r"]
			var wide = p["tall"] * r[2] / r[3]
			# what is far away is paler, what only stands about is darker than the places you can go
			var pale = clampf(1.0 - (p["at"].y - top + 20.0) / 150.0, 0.0, 1.0) * 0.4
			var c = Color(1.22, 1.2, 1.16) if p["stop"] != "" else Color(0.78, 0.78, 0.82)
			c = c.lerp(Color(mist.lightened(0.2), 0.86), pale)
			draw_set_transform(p["at"], 0.0, Vector2(-1.0 if p["flip"] else 1.0, 1.0))
			draw_texture_rect_region(tex, Rect2(-wide / 2.0, -p["tall"], wide, p["tall"] * 1.03), Rect2(r[0] * s, r[1] * s, r[2] * s, r[3] * s), c)
			draw_set_transform(Vector2.ZERO)

	# A camp: crossed logs in a ring of stones (its fire is in Lights).
	func _camp(at: Vector2, tall: float):
		var u = tall / 40.0
		for i in range(9):
			var a = TAU * i / 9.0
			var p = at + Vector2(cos(a) * 17.0, sin(a) * 6.5 - 3.0) * u
			draw_circle(p + Vector2(0, 1.5), 4.2 * u, Color(0.05, 0.05, 0.07))
			draw_circle(p, 3.6 * u, Color(0.3, 0.29, 0.3).darkened(0.12 * (i % 3)))
		for k in [[Vector2(-11, -2), Vector2(9, -7)], [Vector2(11, -2), Vector2(-9, -7)], [Vector2(-2, -1), Vector2(3, -11)]]:
			draw_line(at + k[0] * u, at + k[1] * u, Color(0.2, 0.11, 0.06), 4.6 * u, true)
			draw_line(at + (k[0] + Vector2(0, -1)) * u, at + (k[1] + Vector2(0, -1)) * u, Color(0.42, 0.24, 0.12), 2.0 * u, true)

# The light of windows, lamps and fires, laid over the things as light; it breathes by itself (only its strength changes).
class Lights extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var spots = []   # [place, radius, colour]
	var fires = []
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m = CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func gather(things: Array, plan: Array):
		for p in plan:
			if p["kind"] == "fire":
				var f = Fire.new()
				f.name = "MapFire"
				f.position = p["at"] + Vector2(0, -6)
				f.tall = p["tall"]
				add_child(f)
				fires.append(f)
				spots.append([p["at"] + Vector2(0, -12), 62.0, Color(1.0, 0.52, 0.18, 0.5)])
			if p["i"] < 0:
				continue
			var t = things[p["i"]]
			var k = p["tall"] / t["r"][3]
			for l in t.get("l", []):
				var x = (l[0] - t["r"][2] / 2.0) * k * (-1.0 if p["flip"] else 1.0)
				spots.append([p["at"] + Vector2(x, (l[1] - t["r"][3]) * k), maxf(9.0, l[2] * k * 1.7), Color(Color(l[3]), 0.42 if p["stop"] != "" else 0.26)])

	func breathe():
		for f in fires:
			f.set_process(true)
		if spots.is_empty():
			return
		var t = create_tween().set_loops()
		for a in [0.72, 1.0, 0.86, 1.0]:
			t.tween_property(self, "self_modulate:a", a, 0.7 + 0.35 * a).set_trans(Tween.TRANS_SINE)

	func _draw():
		var soft = Host.puff()
		for s in spots:
			draw_texture_rect(soft, Rect2(s[0] - Vector2(s[1], s[1]), Vector2(s[1], s[1]) * 2.0), false, s[2])

# A small fire: three tongues that change ten times a second.
class Fire extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var tall = 40.0
	var _t = 0.0
	var _wait = 0.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)
	func _enter_tree():
		Host.boxed(self, Rect2(-20, -50, 40, 60))
	func _process(delta):
		_t += delta
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.1
			queue_redraw()
	func _draw():
		var u = tall / 40.0
		for k in [[-6.0, 17.0, 6.0, 1.7], [6.0, 15.0, 5.5, 2.9], [0.0, 27.0, 8.0, 0.4]]:
			var sway = sin(_t * 7.0 + k[3] * 5.0) * 3.0
			var h = k[1] * (0.86 + 0.2 * sin(_t * 11.0 + k[3] * 3.0))
			for part in [[1.0, Color(0.9, 0.24, 0.04, 0.75)], [0.66, Color(1.0, 0.55, 0.12, 0.8)], [0.36, Color(1.0, 0.86, 0.5, 0.9)]]:
				var w = k[2] * part[0]
				var g = h * part[0]
				draw_colored_polygon(PackedVector2Array([Vector2(k[0] - w, 0) * u, Vector2(k[0] - w * 0.7, -g * 0.45) * u, Vector2(k[0] + sway * part[0], -g) * u,
					Vector2(k[0] + w * 0.75, -g * 0.4) * u, Vector2(k[0] + w, 0) * u, Vector2(k[0], w * 0.35) * u]), part[1])

# Mist over the stops you can't see yet.
class Fog extends Control:
	const Host = preload("res://src/ui/map_land.gd")
	var at = []
	var colour = Color.GRAY
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var soft = Host.puff()
		for c in at:
			draw_texture_rect(soft, Rect2(c - Vector2(120, 62), Vector2(240, 130)), false, Color(colour, 0.34))
			draw_texture_rect(soft, Rect2(c + Vector2(-150, -14), Vector2(190, 74)), false, Color(colour, 0.24))
			draw_texture_rect(soft, Rect2(c + Vector2(-30, -48), Vector2(180, 78)), false, Color(colour, 0.24))

# Darker towards the page's top (the run bar and the question stand there), foot (the buttons) and sides.
class Shade extends Control:
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var ink = Color(0.01, 0.015, 0.05)
		var head = minf(118.0, size.y * 0.24)   # what the page says stands here
		_band(Rect2(0, 0, size.x, head), Color(ink, 0.74), Color(ink, 0.6))
		_band(Rect2(0, head, size.x, 72), Color(ink, 0.6), Color(ink, 0.0))
		_band(Rect2(0, size.y - minf(170.0, size.y * 0.28), size.x, minf(170.0, size.y * 0.28)), Color(ink, 0.0), Color(ink, 0.66))
		var w = minf(120.0, size.x * 0.12)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]), PackedColorArray([Color(ink, 0.5), Color(ink, 0.0), Color(ink, 0.0), Color(ink, 0.5)]))
		draw_polygon(PackedVector2Array([Vector2(size.x - w, 0), Vector2(size.x, 0), size, Vector2(size.x - w, size.y)]), PackedColorArray([Color(ink, 0.0), Color(ink, 0.5), Color(ink, 0.5), Color(ink, 0.0)]))
	func _band(r: Rect2, a: Color, b: Color):
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b]))

# A small thing whose picture lies round its own (0, 0): this is the box it is drawn in, so it does not vanish at the edge.
static func boxed(c: Control, box: Rect2):
	RenderingServer.canvas_item_set_custom_rect(c.get_canvas_item(), true, box)

# A soft round spot, made once: shadows, light and mist are all this one picture.
static var _puff = null
static func puff() -> Texture2D:
	if _puff == null:
		var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var d = Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a = clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
		_puff = ImageTexture.create_from_image(img)
	return _puff
