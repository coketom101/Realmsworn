extends RefCounted
# Weather over the table (Thomas, 2026-12-22): snow in Frostmere, embers in Cinderholt, rain on the coast, sand in the
# tombs... It drifts over the glass and under every card, and it builds as the fight nears its end: more of it, faster,
# and what falls gathers along the table's edges.
#   KINDS             what each element family (vfx.json region "spell" sheet, as card_entrance.gd) brings
#   stage(game)       0 calm, 1 rising, 2 storm: how near either Nexus is to its end (pure, tests/suites/game_drama2.gd)
#   follow(table...)  puts it on the battle's new page: the same particles go on, nothing starts again
# Two CPUParticles2D of a few dozen 32 px sprites made in code: no painting, no shader, nothing full-screen.
const Drama = preload("res://src/ui/drama/drama.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")

const BIG = 1.55           # every sprite, over the sizes below
const RISING = 0.6         # a Nexus with less than this part left: the weather rises
const STORM = 0.3
const AMOUNT = [54, 80]    # of the steady weather, and of the storm on top of it (light: half)

# pic: the sprite; col: two colours it varies between; size: px, from-to; life; way: where it goes (degrees, 90 = down) and
# how far it strays; speed: px a second; pull: gravity; spin: degrees a second; glow: adds light; lie: what gathers
const KINDS = {
	"snow": {"pic": "dot", "col": [Color(0.9, 0.96, 1.0, 0.85), Color(0.7, 0.85, 1.0, 0.5)], "size": [5, 13], "life": 7.0, "way": [98, 18], "speed": [45, 95], "pull": Vector2(0, 0), "spin": 0, "lie": Color(0.86, 0.93, 1.0, 0.5)},
	"embers": {"pic": "dot", "col": [Color(1.0, 0.62, 0.2, 0.95), Color(1.0, 0.3, 0.08, 0.8)], "size": [4, 10], "life": 4.5, "way": [-80, 26], "speed": [50, 130], "pull": Vector2(8, -14), "spin": 0, "glow": true, "lie": Color(0.09, 0.07, 0.07, 0.6)},
	"blood": {"pic": "dot", "col": [Color(0.85, 0.1, 0.1, 0.7), Color(0.5, 0.02, 0.05, 0.6)], "size": [5, 14], "life": 6.0, "way": [-65, 40], "speed": [20, 60], "pull": Vector2(4, -4), "spin": 0, "glow": true},
	"dust": {"pic": "dot", "col": [Color(0.8, 0.72, 0.6, 0.4), Color(0.6, 0.56, 0.5, 0.3)], "size": [5, 16], "life": 5.0, "way": [6, 12], "speed": [70, 170], "pull": Vector2(0, 5), "spin": 0, "lie": Color(0.52, 0.47, 0.4, 0.42)},
	"sparks": {"pic": "streak", "col": [Color(1.0, 0.8, 0.4, 0.95), Color(1.0, 0.55, 0.2, 0.8)], "size": [6, 13], "life": 2.2, "way": [78, 26], "speed": [90, 240], "pull": Vector2(0, 120), "spin": 0, "glow": true, "along": true},
	"spores": {"pic": "dot", "col": [Color(0.6, 1.0, 0.5, 0.6), Color(0.3, 0.8, 0.6, 0.5)], "size": [5, 12], "life": 7.5, "way": [-90, 60], "speed": [14, 45], "pull": Vector2(0, -2), "spin": 0, "glow": true},
	"rain": {"pic": "streak", "col": [Color(0.7, 0.88, 1.0, 0.5), Color(0.5, 0.75, 0.95, 0.32)], "size": [26, 44], "life": 1.1, "way": [101, 2], "speed": [720, 980], "pull": Vector2(0, 0), "spin": 0, "along": true, "more": 2.2},
	"stardust": {"pic": "star", "col": [Color(0.85, 0.75, 1.0, 0.9), Color(0.55, 0.85, 1.0, 0.7)], "size": [6, 15], "life": 6.0, "way": [105, 20], "speed": [15, 50], "pull": Vector2(0, 0), "spin": 40, "glow": true},
	"leaves": {"pic": "leaf", "col": [Color(0.6, 0.72, 0.3, 0.85), Color(0.75, 0.5, 0.2, 0.8)], "size": [11, 20], "life": 6.0, "way": [62, 24], "speed": [50, 120], "pull": Vector2(6, 4), "spin": 150, "lie": Color(0.34, 0.33, 0.13, 0.45)},
	"light": {"pic": "dot", "col": [Color(1.0, 0.92, 0.65, 0.8), Color(1.0, 0.8, 0.4, 0.55)], "size": [4, 12], "life": 6.5, "way": [-90, 30], "speed": [18, 55], "pull": Vector2(0, -2), "spin": 0, "glow": true},
	"petals": {"pic": "leaf", "col": [Color(1.0, 0.72, 0.84, 0.9), Color(1.0, 0.88, 0.94, 0.8)], "size": [9, 16], "life": 6.5, "way": [58, 22], "speed": [45, 105], "pull": Vector2(8, 3), "spin": 130, "lie": Color(0.85, 0.55, 0.68, 0.42)},
	"sand": {"pic": "streak", "col": [Color(1.0, 0.86, 0.56, 0.78), Color(0.86, 0.68, 0.4, 0.6)], "size": [16, 34], "life": 2.4, "way": [4, 7], "speed": [230, 430], "pull": Vector2(0, 8), "spin": 0, "along": true, "more": 1.4, "lie": Color(0.66, 0.51, 0.28, 0.5)},
	"ash": {"pic": "flake", "col": [Color(0.75, 0.78, 0.72, 0.6), Color(0.5, 0.55, 0.5, 0.5)], "size": [6, 13], "life": 7.5, "way": [100, 30], "speed": [25, 60], "pull": Vector2(0, 0), "spin": 70, "lie": Color(0.4, 0.42, 0.4, 0.42)},
	"confetti": {"pic": "flake", "col": [Color(1.0, 0.45, 0.85, 0.9), Color(0.4, 0.85, 1.0, 0.9)], "size": [6, 11], "life": 6.0, "way": [90, 28], "speed": [45, 100], "pull": Vector2(0, 0), "spin": 260},
	"void": {"pic": "dot", "col": [Color(0.7, 0.3, 1.0, 0.8), Color(0.35, 0.1, 0.7, 0.7)], "size": [5, 13], "life": 4.5, "way": [-90, 28], "speed": [35, 110], "pull": Vector2(0, -10), "spin": 0, "glow": true},
	"code": {"pic": "streak", "col": [Color(0.25, 0.95, 1.0, 0.7), Color(1.0, 0.25, 0.8, 0.55)], "size": [16, 34], "life": 1.6, "way": [90, 0], "speed": [380, 620], "pull": Vector2(0, 0), "spin": 0, "glow": true, "along": true, "more": 1.3},
}
const OF_FAMILY = {"spell_fire_sheet": "embers", "spell_frost_sheet": "snow", "spell_blood_sheet": "blood", "spell_earth_sheet": "dust",
	"spell_time_sheet": "sparks", "spell_poison_sheet": "spores", "spell_water_sheet": "rain", "spell_star_sheet": "stardust",
	"spell_nature_sheet": "leaves", "spell_holy_sheet": "light", "spell_wind_sheet": "petals", "spell_sand_sheet": "sand",
	"spell_bone_sheet": "ash", "spell_arcane_sheet": "confetti", "spell_void_sheet": "void", "spell_tech_sheet": "code"}

# ---------- what it is like (pure) ----------

static func kind_of(region: String) -> String:
	var land = land_named(region)
	return str(OF_FAMILY.get(str(Entrance.theme(land)["sheet"]), "")) if land != "" else ""

# A land by its proper name, as the painted effects know it, from a name in any case (main.battle_land); "" for none.
static func land_named(region: String) -> String:
	for r in Entrance.Painted.library().get("regions", {}):
		if r.to_lower() == region.to_lower():
			return r
	return ""

static func stage(game) -> int:
	var least = 1.0
	for p in game.players:
		least = min(least, float(p["nexus"]) / max(1.0, float(p.get("max_nexus", p["nexus"]))))
	return 2 if least <= STORM else (1 if least <= RISING else 0)

# ---------- on the table ----------
static var _sky = null       # this battle's weather, handed from page to page

# table: the new page's BattleTable. region: whose land the battle stands in. battle: main.battle_serial.
static func follow(table, battle: int, region: String, how_far: int):
	if not is_instance_valid(table) or not table.is_inside_tree():
		return
	var kind = kind_of(region)
	if is_instance_valid(_sky) and (_sky.battle != battle or _sky.kind != kind or _sky.full != Drama.full() or not Drama.on()):
		_sky.queue_free()
		_sky = null
	if not Drama.on() or kind == "":
		return
	if not is_instance_valid(_sky):
		_sky = Clouds.new()
		_sky.name = "Weather"
		_sky.battle = battle
		_sky.kind = kind
		_sky.full = Drama.full()
		table.add_child(_sky)
		_sky.build()
	elif _sky.get_parent() != table:
		_sky.reparent(table, false)
	if not table.has_method("table_rect"):
		table.move_child(_sky, 0)   # under the map's roads and stops
	_sky.table = table
	if not table.draw.is_connected(_sky.fit):
		table.draw.connect(_sky.fit)
	_sky.fit()
	_sky.rise(how_far)

# A big blow drives it across the table for a moment.
static func gust():
	if is_instance_valid(_sky) and _sky.is_inside_tree():
		_sky.gust()

class Clouds extends Node2D:
	var battle = -1
	var kind = ""
	var full = true
	var table
	var level = -1
	var steady
	var storm
	var drift
	var _room = Vector2.ZERO
	var _wind = null

	func build():
		steady = _maker(AMOUNT[0])
		storm = _maker(AMOUNT[1])
		storm.emitting = false
		if KINDS[kind].has("lie"):
			drift = Drift.new()
			drift.colour = KINDS[kind]["lie"]
			add_child(drift)
			move_child(drift, 0)

	func _maker(n: int) -> CPUParticles2D:
		var k = KINDS[kind]
		var p = CPUParticles2D.new()
		p.amount = Drama.pieces(int(n * float(k.get("more", 1.0))))
		p.texture = Sprites.of(k["pic"])
		p.lifetime = k["life"]
		p.preprocess = k["life"]    # it is already falling when the battle opens
		p.lifetime_randomness = 0.3
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.direction = Vector2.from_angle(deg_to_rad(k["way"][0]))
		p.spread = k["way"][1]
		p.initial_velocity_min = k["speed"][0]
		p.initial_velocity_max = k["speed"][1]
		p.gravity = k["pull"]
		p.scale_amount_min = k["size"][0] / 32.0 * BIG
		p.scale_amount_max = k["size"][1] / 32.0 * BIG
		if k.get("along", false):
			p.set_particle_flag(CPUParticles2D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
		elif k["spin"] > 0:
			p.angle_min = -180.0
			p.angle_max = 180.0
			p.angular_velocity_min = -float(k["spin"])
			p.angular_velocity_max = k["spin"]
		var two = Gradient.new()
		two.set_color(0, k["col"][0])
		two.set_color(1, k["col"][1])
		p.color_initial_ramp = two
		var life = Gradient.new()   # it comes and goes softly
		life.offsets = PackedFloat32Array([0.0, 0.18, 0.75, 1.0])
		life.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		p.color_ramp = life
		if k.get("glow", false):
			var m = CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			p.material = m
		add_child(p)
		return p

	# Over the whole window, its middle first.
	func fit():
		var r = table.table_rect() if table.has_method("table_rect") else Rect2()   # (an adventure map has no table)
		if table.size != _room and table.size.x > 0:
			var first = _room == Vector2.ZERO
			_room = table.size
			for p in [steady, storm]:
				p.position = _room / 2.0
				p.emission_rect_extents = _room * Vector2(0.55, 0.55)
				if first and p.emitting:
					p.restart()   # (its flakes of before were all in one corner)
		if drift != null and drift.room != r:
			drift.room = r
			drift.queue_redraw()

	func rise(to: int):
		if to == level:
			return
		var first = level < 0
		level = to
		storm.emitting = to > 0
		storm.speed_scale = 1.0 if to < 2 else 1.5
		storm.modulate.a = 0.6 if to < 2 else 1.0
		steady.speed_scale = 1.0 + 0.2 * to
		if drift != null:
			var want = [0.18, 0.55, 1.0][to]
			if first:
				drift.heap = want
				drift.queue_redraw()
			else:
				var t = drift.create_tween()
				t.tween_method(func(v):
					drift.heap = v
					drift.queue_redraw(), drift.heap, want, 4.0).set_ease(Tween.EASE_OUT)

	func gust():
		if _wind != null and _wind.is_valid():
			_wind.kill()
		var home = 1.0 + 0.2 * level
		_wind = Drama.tween(self)
		_wind.tween_property(steady, "speed_scale", 3.4, 0.08)
		_wind.tween_property(steady, "speed_scale", home, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# What has gathered along the table's lower and upper edges: two soft low banks, drawn once a change.
class Drift extends Node2D:
	const STEPS = 26
	var room = Rect2()
	var colour = Color.WHITE
	var heap = 0.0       # 0..1

	func _draw():
		if room.size.x <= 0 or heap <= 0.0:
			return
		for low in [true, false]:
			var h = room.size.y * (0.085 if low else 0.045) * heap
			var y = room.end.y - 1.0 if low else room.position.y + 1.0
			var pts = PackedVector2Array()
			var cols = PackedColorArray()
			var idx = PackedInt32Array()
			for i in range(STEPS + 1):
				var f = float(i) / STEPS
				var wave = 0.55 + 0.25 * sin(f * 9.0 + (1.3 if low else 4.0)) + 0.2 * sin(f * 23.0 + 0.7)
				var corner = 0.45 + 0.9 * pow(absf(f - 0.5) * 2.0, 3.0)   # it piles up in the corners
				var x = lerpf(room.position.x + 8.0, room.end.x - 8.0, f)
				var ends = clampf(min(f, 1.0 - f) * 14.0, 0.0, 1.0)
				pts.append(Vector2(x, y))
				pts.append(Vector2(x, y - h * wave * corner * (1.0 if low else -1.0)))
				cols.append(Color(colour, colour.a * ends))
				cols.append(Color(colour, 0.0))
				if i > 0:
					var n = i * 2
					idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

# The particles' little pictures, 32 px, white, made once in code.
class Sprites:
	static var _made = {}
	static func of(pic: String) -> Texture2D:
		if _made.has(pic):
			return _made[pic]
		var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var v = Vector2(x - 15.5, y - 15.5) / 15.5
				var a = 0.0
				match pic:
					"dot": a = pow(clampf(1.0 - v.length(), 0.0, 1.0), 1.4) * 1.3
					"streak": a = clampf(1.0 - absf(v.x) * 9.0, 0.0, 1.0) * clampf(1.0 - absf(v.y), 0.0, 1.0)
					"star": a = clampf(0.09 / (absf(v.x * v.y) * 9.0 + 0.09) * (1.0 - v.length()), 0.0, 1.0)
					"leaf":
						var w = 0.42 * (1.0 - v.y * v.y)
						a = clampf((w - absf(v.x)) * 9.0, 0.0, 1.0) * (0.72 if absf(v.x) < 0.05 else 1.0)
					"flake": a = clampf((0.62 - absf(v.x) - absf(v.y) * 0.75) * 8.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
		_made[pic] = ImageTexture.create_from_image(img)
		return _made[pic]
