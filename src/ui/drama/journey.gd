extends RefCounted
# A journey you can feel (Thomas, 2026-12-22): your champion walks the adventure map's road step by step. Each step is
# heard on the ground of that land (snow crunches, sand hisses, a wet shore splashes), kicks up its dust and leaves a
# footprint; the road you have already walked keeps its worn prints. The land's weather drifts over the map, and as
# the boss comes nearer it thickens and the steps sound lower and heavier.
#   ground(region)   what is underfoot there (pure)          far(nodes, at)  how far along the road you are, 0..1 (pure)
#   tread(...)       where a walker is part of the way along a road (pure)
#   prints(...)      the footprints on the roads you walked   walk(...)       one walk (called by map_screen.gd)
# Off with Battle drama off (then the old single hop); light: fewer prints and no weather.
const Drama = preload("res://src/ui/drama/drama.gd")
const Weather = preload("res://src/ui/drama/weather.gd")
const MapView = preload("res://src/ui/map_view.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")

const STEP = 0.16          # seconds a step takes
const LONGEST = 1.15       # a long road still takes no longer than this
const SLOWER = 1.45        # a walk with steps, over the plain hop's time
const PACE = 13.0          # px between two footprints
const WIDE = 6.5           # px a foot falls beside the road's middle
const NEAR = 0.55          # this far along the road the weather rises
const AT_BOSS = 0.85       # ... and here it storms

# weather kind (Weather.kind_of) -> [ground (the step_<ground> and air_<ground> sounds), dust, footprint]
const GROUNDS = {
	"snow": ["snow", Color(0.92, 0.97, 1.0), Color(0.62, 0.76, 0.95)],
	"embers": ["stone", Color(0.62, 0.46, 0.4), Color(1.0, 0.5, 0.2)],
	"blood": ["wet", Color(0.72, 0.3, 0.3), Color(0.75, 0.12, 0.14)],
	"dust": ["stone", Color(0.82, 0.74, 0.62), Color(0.72, 0.64, 0.52)],
	"sparks": ["metal", Color(0.9, 0.7, 0.45), Color(0.95, 0.68, 0.32)],
	"spores": ["wet", Color(0.55, 0.72, 0.5), Color(0.4, 0.75, 0.45)],
	"rain": ["wet", Color(0.7, 0.86, 0.95), Color(0.45, 0.7, 0.88)],
	"stardust": ["magic", Color(0.82, 0.74, 1.0), Color(0.72, 0.62, 1.0)],
	"leaves": ["grass", Color(0.66, 0.68, 0.42), Color(0.55, 0.62, 0.3)],
	"light": ["stone", Color(1.0, 0.92, 0.7), Color(0.95, 0.82, 0.5)],
	"petals": ["grass", Color(1.0, 0.82, 0.9), Color(0.95, 0.62, 0.76)],
	"sand": ["sand", Color(0.95, 0.82, 0.56), Color(0.85, 0.68, 0.4)],
	"ash": ["stone", Color(0.7, 0.74, 0.68), Color(0.6, 0.68, 0.56)],
	"confetti": ["wood", Color(0.86, 0.66, 0.9), Color(0.82, 0.5, 0.9)],
	"void": ["magic", Color(0.66, 0.42, 0.95), Color(0.62, 0.3, 0.95)],
	"code": ["metal", Color(0.5, 0.9, 1.0), Color(0.3, 0.88, 1.0)],
}
const PLAIN = ["stone", Color(0.85, 0.78, 0.65), Color(0.78, 0.68, 0.48)]

# ---------- what it is like (pure) ----------

static func ground(region: String) -> Dictionary:
	var g = GROUNDS.get(Weather.kind_of(region), PLAIN)
	return {"name": g[0], "dust": g[1], "print": g[2]}

# Along the road's own direction, from the first stop (0) to the last (1).
static func far(nodes: Array, at: String) -> float:
	var last = 0.0
	var here = 0.0
	for n in nodes:
		if n.has("secret"):
			continue
		last = max(last, float(n.get("x", 0)))
		if str(n["id"]) == at:
			here = float(n.get("x", 0))
	return clampf(here / last, 0.0, 1.0) if last > 0.0 else 0.0

static func stage(how_far: float) -> int:
	return 2 if how_far >= AT_BOSS else (1 if how_far >= NEAR else 0)

# The nearer the boss, the lower the steps.
static func pitch(how_far: float, left: bool) -> float:
	return lerpf(1.08, 0.84, how_far) * (0.96 if left else 1.04)

static func walk_time(plain: float) -> float:
	return min(plain * SLOWER, LONGEST) if Drama.on() else plain

static func steps(time: float) -> int:
	return maxi(2, roundi(time / STEP))

# {pos, tilt (radians), lift}: `f` of the way from `from` to `to` along the road's curve, in `n` steps.
static func tread(road: PackedVector2Array, f: float, n: int) -> Dictionary:
	var at = clampf(f, 0.0, 1.0) * (road.size() - 1)
	var i = mini(int(at), road.size() - 2)
	var beat = clampf(f, 0.0, 1.0) * n
	var up = absf(sin(beat * PI))
	return {"pos": road[i].lerp(road[i + 1], at - i) - Vector2(0, up * 6.0), "lift": up,
		"tilt": sin(beat * PI) * 0.07}

# Where the feet fall on a road: [place, angle, left], every PACE px, clear of the stops at both ends.
static func footfalls(road: PackedVector2Array, gap := 34.0) -> Array:
	var length = 0.0
	for i in range(road.size() - 1):
		length += road[i].distance_to(road[i + 1])
	var out = []
	var gone = 0.0
	var want = gap
	for i in range(road.size() - 1):
		var piece = road[i].distance_to(road[i + 1])
		while piece > 0.0 and want <= gone + piece and want <= length - gap:
			var way = (road[i + 1] - road[i]) / piece
			var left = out.size() % 2 == 0
			out.append([road[i] + way * (want - gone) + way.orthogonal() * (WIDE if left else -WIDE), way.angle() + PI / 2.0, left])
			want += PACE if Drama.full() else PACE * 1.7
		gone += piece
	return out

# ---------- on the map ----------

# The prints on every road of `lines` you have walked ([from, to] pairs of stops' middles), under the stops.
static func prints(ui, view, walked: Array, axis: int, region: String):
	if not Drama.on():
		return
	if ui.sound != null:   # made ahead, so the first step is heard on time
		ui.sound.warm(["step_" + ground(region)["name"], "air_" + ground(region)["name"]])
	var t = Trail.new()
	t.name = "Footprints"
	t.colour = ground(region)["print"]
	for w in walked:
		t.worn.append_array(footfalls(MapView.curve(w[0], w[1], axis)))
	t.set_anchors_preset(Control.PRESET_FULL_RECT)   # (a control is only drawn where its own box is on the screen)
	view.add_child(t)

# The land's weather over the map, under the roads and stops. `key`: one map's number for as long as you walk it.
static func weather(pan, key: int, region: String, how_far: float):
	if Drama.full():
		Weather.follow(pan, key, region, stage(how_far))

# The token goes from where it stands (`from`, its top left corner) to `to`; the road between runs beside it.
static func walk(ui, view, token, from: Vector2, to: Vector2, road_from: Vector2, road_to: Vector2, axis: int, time: float, region: String, how_far: float):
	var g = ground(region)
	var road = MapView.curve(from, to, axis)
	var n = steps(time)
	token.pivot_offset = Vector2(token.size.x / 2.0, token.size.y - 4.0)
	var falls = footfalls(MapView.curve(road_from, road_to, axis), 26.0)
	var trail = view.get_node_or_null("Footprints")
	var t = token.create_tween()
	t.tween_method(func(f):
		var s = tread(road, f, n)
		token.position = s["pos"]
		token.rotation = s["tilt"]
		if is_instance_valid(trail):
			trail.walk_to(falls, f), 0.0, 1.0, time)
	# it lands with its weight on the stop
	t.tween_property(token, "scale", Vector2(1.14, 0.84), 0.05)
	t.tween_property(token, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ui.sound_at("air_" + g["name"], lerpf(1.0, 0.8, how_far))
	MenuFx.walk(ui, token, time, {"steps": n, "tint": Drama.tint(g["dust"]) + [0.42], "step": func(i): ui.sound_at("step_" + g["name"], pitch(how_far, i % 2 == 0))})
	return t

# The footprints: `worn` ones from before, `fresh` ones of this walk. Drawn once each time a foot falls.
class Trail extends Control:
	static var _foot = null
	var colour = Color.WHITE
	var worn = []
	var fresh = []
	var shown = 0

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func walk_to(falls: Array, f: float):
		fresh = falls
		var n = int(f * falls.size())
		if n != shown:
			shown = n
			queue_redraw()

	func _draw():
		for w in worn:
			_foot_at(w, 0.42)
		for i in range(mini(shown, fresh.size())):
			_foot_at(fresh[i], 0.9)
		draw_set_transform(Vector2.ZERO)

	func _foot_at(w, alpha):
		draw_set_transform(w[0], w[1], Vector2(1.0 if w[2] else -1.0, 1.0))
		draw_texture_rect(_picture(), Rect2(-4, -7, 8, 14), false, Color(colour, alpha))

	# One boot print, 20 x 32, made once: a sole that turns in a little, and a heel.
	static func _picture() -> Texture2D:
		if _foot == null:
			var img = Image.create(20, 32, false, Image.FORMAT_RGBA8)
			for y in range(32):
				for x in range(20):
					var sole = Vector2((x - 10.5 + (y - 11.0) * 0.12) / 8.2, (y - 11.0) / 10.8).length()
					var heel = Vector2((x - 9.5) / 6.2, (y - 26.5) / 5.2).length()
					var a = clampf((1.0 - min(sole, heel)) * 7.0, 0.0, 1.0)
					img.set_pixel(x, y, Color(1, 1, 1, a))
			_foot = ImageTexture.create_from_image(img)
		return _foot
