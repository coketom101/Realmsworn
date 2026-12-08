extends RefCounted
# Pets (src/progression/pets.gd) drawn in code: ten original little companions in the game's dark painted look
# (deep shading in three tones, a rim of light, glinting eyes, a soft glow on the ground). No picture files.
# draw(ci, kind, rect, pose) paints one pet into `rect` of a CanvasItem; `pose` says how it moves now:
#   t      the pet's clock in seconds (breathing, blinks, idle quirks)
#   mood   "" (idle), "happy" (a hop and its own trick), "sad" (droops), "sleep" (eyes shut, Zzz), "pet" (a squish
#          and hearts), "trick" (its own idle trick: Pebble's belly slide, Ripple's pebble toss...)
#   k      how strong the mood is now, 1 -> 0 as it fades
#   mt     seconds since the mood started
#   still  Reduce motion: no movement at all, only the pose
# Everything is in a 100 x 100 space with the pet's feet at (50, 92); draw() scales it to the rect.

const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const PetSprites = preload("res://src/ui/pet_sprites.gd")

const KINDS = ["pebble", "ripple", "cinder", "hoot", "bramble", "mochi", "wisp", "clank", "fen", "bloop", "harry"]
const FEET = Vector2(50, 92)
# The glow each pet stands in (and the colour of its hearts and sparkles).
const AURA = {"pebble": Color("#7fc8ee"), "ripple": Color("#5fd0c0"), "cinder": Color("#ff8a3a"), "hoot": Color("#e8c050"),
	"bramble": Color("#b8d070"), "mochi": Color("#d8c8ff"), "wisp": Color("#ffe7a0"), "clank": Color("#5ee0d0"),
	"fen": Color("#ffb060"), "bloop": Color("#7affd8"), "harry": Color("#ffd890")}
const INK = Color("#120c16")
const PAINTED_SIDE = 100.0   # a painted frame fills the 100-unit box (pet_sprites.gd)
const EYE_SCALE = 1.4   # big round eyes: cute first, moody lighting second

static var _ci: CanvasItem
static var _xf = Transform2D()
static var _stack = []
static var _font: Font
static var _maker = null   # src/ui/pet_maker.gd (draws the pets made from recipes); loaded on first use

static func maker():
	if _maker == null:
		_maker = load("res://src/ui/pet_maker.gd")
	return _maker

static func aura_for(kind: String) -> Color:
	if AURA.has(kind):
		return AURA[kind]
	return maker().aura_of(kind)

# ---------- drawing helpers (local 100 x 100 space) ----------
static func _push(pivot: Vector2, rot := 0.0, sc := Vector2.ONE, move := Vector2.ZERO):
	_stack.append(_xf)
	_xf = _xf * Transform2D(rot, sc, 0.0, pivot + move) * Transform2D(0.0, -pivot)

static func _pop():
	_xf = _stack.pop_back()

static func oval(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0):
	if rx <= 0.0 or ry <= 0.0:
		return
	_ci.draw_set_transform_matrix(_xf * Transform2D(rot, Vector2(1.0, ry / rx), 0.0, c))
	_ci.draw_circle(Vector2.ZERO, rx, col)

# A painted ball: a dark base, the body colour lit from the upper left, a soft highlight and a rim of light.
static func shade(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0, rim = null):
	oval(c, rx, ry, col.darkened(0.45), rot)
	oval(c + Vector2(-rx * 0.07, -ry * 0.08).rotated(rot), rx * 0.9, ry * 0.88, col, rot)
	oval(c + Vector2(-rx * 0.3, -ry * 0.36).rotated(rot), rx * 0.42, ry * 0.3, Color(col.lightened(0.45), 0.45), rot)
	if rim != null:
		_ci.draw_set_transform_matrix(_xf * Transform2D(rot, Vector2(1.0, ry / rx), 0.0, c))
		_ci.draw_arc(Vector2.ZERO, rx - 0.8, -PI * 0.85, -PI * 0.25, 16, Color(rim, 0.55), 1.4, true)

static func poly(points: Array, col: Color):
	_ci.draw_set_transform_matrix(_xf)
	_ci.draw_colored_polygon(PackedVector2Array(points), col)

static func line(a: Vector2, b: Vector2, col: Color, w := 1.5):
	_ci.draw_set_transform_matrix(_xf)
	_ci.draw_line(a, b, col, w, true)

static func arc(c: Vector2, r: float, from: float, to: float, col: Color, w := 1.6):
	_ci.draw_set_transform_matrix(_xf)
	_ci.draw_arc(c, r, from, to, 14, col, w, true)

static func heart(c: Vector2, r: float, col: Color):
	_ci.draw_set_transform_matrix(_xf)
	HudWidgets.draw_heart(_ci, c, r, col)

static func text(at: Vector2, s: String, size: int, col: Color):
	if _font == null:
		_font = ThemeDB.fallback_font
	_ci.draw_set_transform_matrix(_xf)
	_ci.draw_string(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

# An eye: open (dark with a coloured iris and a glint), shut (sleep, a blink), happy (an arc) or sad (a low arc).
static func eye(c: Vector2, r: float, iris: Color, look: String, gaze := Vector2.ZERO):
	r *= EYE_SCALE
	match look:
		"shut":
			arc(c + Vector2(0, -r * 0.3), r, PI * 0.15, PI * 0.85, INK, max(1.2, r * 0.45))
		"happy":
			arc(c + Vector2(0, r * 0.5), r, PI * 1.15, PI * 1.85, INK, max(1.2, r * 0.45))
		"sad":
			arc(c + Vector2(0, -r * 0.1), r * 0.9, PI * 0.2, PI * 0.8, INK, max(1.2, r * 0.4))
			line(c + Vector2(-r, -r * 1.1), c + Vector2(r * 0.6, -r * 1.5), Color(INK, 0.8), max(1.0, r * 0.3))
		_:
			oval(c, r, r * 1.12, INK)
			oval(c + gaze * r * 0.25, r * 0.62, r * 0.7, iris.darkened(0.2))
			oval(c + gaze * r * 0.3, r * 0.32, r * 0.36, INK)
			oval(c + Vector2(-r * 0.3, -r * 0.38), r * 0.34, r * 0.34, Color(1, 1, 1, 0.95))
			oval(c + Vector2(r * 0.32, r * 0.36), r * 0.14, r * 0.14, Color(1, 1, 1, 0.8))

# Rosy cheeks (every pet has them: they are meant to be cute).
static func blush(c: Vector2, r := 3.0, a := 0.4):
	oval(c, r, r * 0.6, Color(1.0, 0.5, 0.62, a))

# The eyes a pet shows for its mood (with a blink every few seconds while idle).
static func eyes_for(pose: Dictionary) -> String:
	var mood = str(pose.get("mood", ""))
	if mood == "sleep":
		return "shut"
	if mood == "sad":
		return "sad"
	if mood in ["happy", "pet"] and float(pose.get("k", 0.0)) > 0.2:
		return "happy"
	if not pose.get("still", false) and fmod(float(pose.get("t", 0.0)) + float(pose.get("seed", 0.0)), 4.1) < 0.13:
		return "shut"
	return "open"

# 0..1, how far through a repeating idle trick of `length` seconds every `every` seconds (0 outside it).
static func quirk(pose: Dictionary, every: float, length: float) -> float:
	if pose.get("still", false):
		return 0.0
	if str(pose.get("mood", "")) == "trick":
		return clamp(float(pose.get("mt", 0.0)) / length, 0.0, 1.0) if float(pose.get("mt", 0.0)) < length else 0.0
	if str(pose.get("mood", "")) != "":
		return 0.0
	var f = fmod(float(pose.get("t", 0.0)) + float(pose.get("seed", 0.0)) * 3.0, every)
	return f / length if f < length else 0.0

static func ease_bump(f: float) -> float:   # 0 -> 1 -> 0
	return sin(clamp(f, 0.0, 1.0) * PI)

# ---------- the whole pet ----------
static func draw(ci: CanvasItem, kind: String, rect: Rect2, pose: Dictionary = {}, mirror := false):
	_ci = ci
	_stack = []
	var s = min(rect.size.x, rect.size.y) / 100.0
	var origin = rect.position + (rect.size - Vector2(100, 100) * s) / 2.0
	_xf = Transform2D(0.0, Vector2(s, s), 0.0, origin)
	if mirror:   # looking the other way
		_xf = Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(rect.position.x * 2.0 + rect.size.x, 0)) * _xf
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var k = float(pose.get("k", 0.0))
	var aura = aura_for(kind)
	# the glow on the ground and its shadow
	for i in range(5):
		oval(FEET + Vector2(0, -2), 34.0 - i * 5.0, 9.0 - i * 1.2, Color(aura, 0.035 + i * 0.02))
	var hop = 0.0
	var tilt = 0.0
	var squash = Vector2.ONE
	if not still:
		squash.y += sin(t * 2.2) * 0.015
		if mood == "happy":
			hop = -abs(sin(t * 8.0)) * 9.0 * k
			squash = Vector2(1.0 + 0.05 * k * cos(t * 16.0), 1.0 - 0.05 * k * cos(t * 16.0))
		elif mood == "pet":
			squash = Vector2(1.0 + 0.08 * k, 1.0 - 0.08 * k)
			tilt = sin(t * 5.0) * 0.06 * k
		elif mood == "sad":
			squash = Vector2(1.03, 0.94)
		elif mood == "sleep":
			squash.y += sin(t * 1.2) * 0.02
	oval(FEET, 20.0 * (1.0 + hop / 40.0), 4.0, Color(0, 0, 0, 0.45))
	_push(FEET, tilt, squash, Vector2(0, hop))
	if PetSprites.has(kind):   # a painted sheet (Epic and Legendary pets); the code drawing is the fallback
		_ci.draw_set_transform_matrix(_xf)
		PetSprites.draw_frame(_ci, kind, PetSprites.frame_for(pose, eyes_for(pose) == "shut"), FEET, PAINTED_SIDE)
	else:
		_body(kind, pose)
	_pop()
	# moods drawn over every pet: hearts while petted, Zzz while asleep, sparkles while happy, a raincloud while sad
	if mood == "pet" and not still:
		for j in range(3):
			var f = fmod(float(pose.get("mt", 0.0)) * 0.8 + j * 0.33, 1.0)
			heart(Vector2(36 + j * 14 + sin(t * 3.0 + j) * 3.0, 34 - f * 30.0), 4.0 + 2.5 * (1.0 - f), Color(aura.lerp(Color("#ff7fb0"), 0.6), (1.0 - f) * k))
	elif mood == "sleep" and not still:
		for j in range(3):
			var f = fmod(t * 0.35 + j * 0.33, 1.0)
			text(Vector2(64 + f * 14 + j * 2, 30 - f * 22), "z", int(8 + 6 * f), Color(aura.lightened(0.4), 1.0 - f))
	elif mood == "happy" and not still:
		for j in range(4):
			var f = fmod(float(pose.get("mt", 0.0)) * 1.1 + j * 0.25, 1.0)
			var a = TAU * j / 4.0 + t
			var p = Vector2(50, 50) + Vector2(cos(a), sin(a) * 0.6) * (26 + f * 12)
			_sparkle(p, 3.0 * (1.0 - f) + 1.0, Color(aura.lightened(0.5), (1.0 - f) * k))
	elif mood == "sad":
		var drop = 0.0 if still else fmod(t * 1.4, 1.0)
		oval(Vector2(50, 10), 12, 5, Color("#4a5060", 0.8 * k))
		oval(Vector2(44, 8), 7, 5, Color("#5a6070", 0.8 * k))
		for j in range(3):
			var y = 16 + fmod(drop + j * 0.33, 1.0) * 14
			line(Vector2(42 + j * 7, y), Vector2(41 + j * 7, y + 3), Color("#8ab0e0", 0.7 * k), 1.2)
	_ci.draw_set_transform_matrix(Transform2D())

# The pet drawn in code (also what a pet without a painted sheet shows).
static func _body(kind: String, pose: Dictionary):
	match kind:
		"pebble": _pebble(pose)
		"ripple": _ripple(pose)
		"cinder": _cinder(pose)
		"hoot": _hoot(pose)
		"bramble": _bramble(pose)
		"mochi": _mochi(pose)
		"wisp": _wisp(pose)
		"clank": _clank(pose)
		"fen": _fen(pose)
		"bloop": _bloop(pose)
		"harry": _harry(pose)
		_: maker().body(kind, pose)

static func _sparkle(p: Vector2, r: float, col: Color):
	poly([p + Vector2(0, -r * 2), p + Vector2(r * 0.5, -r * 0.5), p + Vector2(r * 2, 0), p + Vector2(r * 0.5, r * 0.5),
		p + Vector2(0, r * 2), p + Vector2(-r * 0.5, r * 0.5), p + Vector2(-r * 2, 0), p + Vector2(-r * 0.5, -r * 0.5)], col)

# ---------- the ten pets ----------
# Pebble the penguin: slate feathers, a frost-blue scarf, a waddle, and now and then a belly slide.
static func _pebble(pose):
	var t = float(pose["t"]) if pose.has("t") else 0.0
	var still = pose.get("still", false)
	var happy = str(pose.get("mood", "")) == "happy"
	var k = float(pose.get("k", 0.0))
	var slide = quirk(pose, 9.0, 1.6)
	var waddle = 0.0 if still else sin(t * 3.4) * 0.07
	var lean = waddle + ease_bump(slide) * 0.95
	_push(FEET, lean, Vector2.ONE, Vector2(sin(slide * PI * 2.0) * 6.0, -ease_bump(slide) * 4.0))
	# feet (alternating little steps)
	var step = 0.0 if still else sin(t * 3.4) * 1.5
	oval(Vector2(42, 90 - max(0.0, step)), 6, 2.6, Color("#d88a2a"))
	oval(Vector2(58, 90 - max(0.0, -step)), 6, 2.6, Color("#d88a2a"))
	var flap = (0.0 if still else (sin(t * 18.0) * 0.5 * k if happy else sin(t * 1.7) * 0.06)) + ease_bump(slide) * 0.9
	# flippers
	shade(Vector2(29, 64), 5, 15, Color("#283246"), 0.35 + flap)
	shade(Vector2(71, 64), 5, 15, Color("#283246"), -0.35 - flap)
	shade(Vector2(50, 60), 22, 30, Color("#2c3650"), 0.0, Color("#9fd4ff"))
	shade(Vector2(50, 67), 15, 22, Color("#e6e8ee"))
	# a frost-blue scarf with a little tail that flutters
	oval(Vector2(50, 50), 17, 4.5, Color("#2f6f96"))
	oval(Vector2(50, 49), 16, 3.4, Color("#5fb0dc"))
	var flutter = 0.0 if still else sin(t * 5.0) * 2.0
	poly([Vector2(60, 50), Vector2(67, 51 + flutter), Vector2(66, 60 + flutter), Vector2(60, 55)], Color("#4a9ac8"))
	shade(Vector2(44, 40), 8, 8, Color("#e6e8ee"))
	shade(Vector2(56, 40), 8, 8, Color("#e6e8ee"))
	var look = eyes_for(pose)
	eye(Vector2(44, 40), 3.2, Color("#5fa8e0"), look)
	eye(Vector2(56, 40), 3.2, Color("#5fa8e0"), look)
	blush(Vector2(39, 46))
	blush(Vector2(61, 46))
	poly([Vector2(46, 45), Vector2(54, 45), Vector2(50, 50)], Color("#f0a838"))
	poly([Vector2(46, 45), Vector2(54, 45), Vector2(50, 46.5)], Color("#ffd070"))
	# frost glints on the scarf
	if not still:
		_sparkle(Vector2(41, 49), 1.0 + 0.6 * sin(t * 3.0), Color(1, 1, 1, 0.7))
	_pop()

# Ripple the otter: a sleek brown otter holding a rune-lit river stone, which it tosses and catches.
static func _ripple(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var happy = str(pose.get("mood", "")) == "happy"
	var toss = quirk(pose, 7.0, 1.2)
	if happy and not still:
		toss = fmod(float(pose.get("mt", 0.0)) * 1.4, 1.0)
	var sway = 0.0 if still else sin(t * 1.8) * 0.12
	# tail behind, swaying
	_push(Vector2(60, 84), sway)
	poly([Vector2(56, 80), Vector2(64, 76), Vector2(84, 86), Vector2(88, 92), Vector2(80, 92)], Color("#3e2a1c"))
	poly([Vector2(58, 80), Vector2(64, 78), Vector2(82, 87), Vector2(84, 90)], Color("#5a3e28"))
	_pop()
	shade(Vector2(50, 70), 19, 23, Color("#6b4a32"), 0.0, Color("#ffd8a0"))
	shade(Vector2(50, 72), 12, 16, Color("#cdb08a"))
	oval(Vector2(42, 90), 6, 3, Color("#3e2a1c"))
	oval(Vector2(58, 90), 6, 3, Color("#3e2a1c"))
	# head
	shade(Vector2(36, 34), 4, 4, Color("#5a3e28"))
	shade(Vector2(64, 34), 4, 4, Color("#5a3e28"))
	shade(Vector2(50, 42), 16, 14, Color("#6b4a32"), 0.0, Color("#ffd8a0"))
	shade(Vector2(50, 48), 10, 7, Color("#e0cca8"))
	oval(Vector2(50, 45), 3.2, 2.3, INK)
	for side in [-1, 1]:
		line(Vector2(50 + side * 5, 48), Vector2(50 + side * 15, 46), Color("#f0e8d8", 0.6), 0.8)
		line(Vector2(50 + side * 5, 49.5), Vector2(50 + side * 15, 51), Color("#f0e8d8", 0.6), 0.8)
	var look = eyes_for(pose)
	eye(Vector2(43, 38), 2.8, Color("#5fd0c0"), look)
	eye(Vector2(57, 38), 2.8, Color("#5fd0c0"), look)
	blush(Vector2(38, 44))
	blush(Vector2(62, 44))
	# the stone: at the paws, or in the air mid-toss
	var stone = Vector2(50, 62)
	if toss > 0.0:
		stone += Vector2(sin(toss * PI) * 4.0, -sin(toss * PI) * 30.0)
	_push(stone, 0.0 if still else t * 2.0 * ease_bump(toss))
	shade(stone, 5.5, 4.5, Color("#5a6a7a"))
	line(stone + Vector2(-2, -1), stone + Vector2(1, 2), Color("#7affe8", 0.8 + 0.2 * sin(t * 4.0)), 1.2)
	line(stone + Vector2(1, -2), stone + Vector2(2.5, 0.5), Color("#7affe8", 0.7), 1.0)
	_pop()
	# paws over the stone (raised to catch while it flies)
	var up = ease_bump(toss) * 6.0
	shade(Vector2(43, 62 - up), 4, 3.5, Color("#5a3e28"))
	shade(Vector2(57, 62 - up), 4, 3.5, Color("#5a3e28"))

# Cinder the dragon hatchling: crimson scales, an ember-lit belly, little wings, and puffs of smoke and sparks.
static func _cinder(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var k = float(pose.get("k", 0.0))
	var puff = quirk(pose, 6.5, 1.4)
	if mood == "happy" and not still:
		puff = fmod(float(pose.get("mt", 0.0)) * 0.9, 1.0)
	var beat = 0.0 if still else (sin(t * 16.0) * 0.4 * k if mood == "happy" else sin(t * 2.4) * 0.12)
	# tail with a spade tip
	var swish = 0.0 if still else sin(t * 2.0) * 0.15
	_push(Vector2(62, 82), swish)
	poly([Vector2(58, 78), Vector2(66, 80), Vector2(82, 84), Vector2(86, 76), Vector2(90, 86), Vector2(80, 90), Vector2(60, 88)], Color("#5a1414"))
	_pop()
	# wings
	for side in [-1, 1]:
		_push(Vector2(50 + side * 12, 54), -side * (0.2 + beat))
		poly([Vector2(50 + side * 12, 54), Vector2(50 + side * 34, 34), Vector2(50 + side * 30, 50), Vector2(50 + side * 34, 58), Vector2(50 + side * 16, 64)], Color("#3a0e10"))
		poly([Vector2(50 + side * 14, 56), Vector2(50 + side * 31, 38), Vector2(50 + side * 28, 51), Vector2(50 + side * 18, 61)], Color("#6a1c1c"))
		_pop()
	shade(Vector2(50, 70), 18, 21, Color("#8a2420"), 0.0, Color("#ffb070"))
	# the ember belly glows brighter as it breathes
	var glow = 0.55 + (0.0 if still else 0.25 * sin(t * 2.2)) + 0.3 * ease_bump(puff)
	oval(Vector2(50, 74), 10, 14, Color("#e08a3a", glow))
	for j in range(4):
		line(Vector2(42, 64 + j * 6), Vector2(58, 64 + j * 6), Color("#7a2a10", 0.6), 1.0)
	oval(Vector2(41, 90), 6, 3, Color("#5a1414"))
	oval(Vector2(59, 90), 6, 3, Color("#5a1414"))
	# horns, head and snout
	poly([Vector2(40, 32), Vector2(36, 18), Vector2(45, 29)], Color("#d8c8a0"))
	poly([Vector2(60, 32), Vector2(64, 18), Vector2(55, 29)], Color("#d8c8a0"))
	shade(Vector2(50, 40), 16, 14, Color("#9a2a24"), 0.0, Color("#ffb070"))
	shade(Vector2(50, 48), 7, 4.5, Color("#b84a34"))
	oval(Vector2(47.5, 47.5), 1.0, 0.8, INK)
	oval(Vector2(52.5, 47.5), 1.0, 0.8, INK)
	var look = eyes_for(pose)
	eye(Vector2(43, 37), 3.0, Color("#ffb040"), look)
	eye(Vector2(57, 37), 3.0, Color("#ffb040"), look)
	blush(Vector2(39, 43), 3.0, 0.5)
	blush(Vector2(61, 43), 3.0, 0.5)
	# smoke rings and sparks from the snout
	if puff > 0.0:
		for j in range(3):
			var f = clamp(puff * 1.6 - j * 0.25, 0.0, 1.0)
			if f > 0.0 and f < 1.0:
				oval(Vector2(50 + j * 3, 44 - f * 26), 3 + f * 5, 2 + f * 3, Color("#5a4a4a", 0.6 * (1.0 - f)))
				_sparkle(Vector2(46 + j * 6 + sin(f * 9.0) * 3.0, 42 - f * 20), 1.4 * (1.0 - f) + 0.4, Color("#ffb040", 1.0 - f))

# Hoot the owl: a dusk-violet owl with gold-ringed eyes that turns its head right round now and then.
static func _hoot(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var turn = quirk(pose, 8.0, 1.8)
	var head_rot = ease_bump(turn) * 0.55
	shade(Vector2(50, 68), 21, 24, Color("#5a4a6e"), 0.0, Color("#e8c050"))
	# chest scallops
	for row in range(3):
		for j in range(3 - (row % 2)):
			var c = Vector2(42 + j * 8 + (row % 2) * 4, 64 + row * 7)
			arc(c, 3.5, 0.0, PI, Color("#9a88b0", 0.8), 1.2)
	var flap = 0.0 if still or str(pose.get("mood", "")) != "happy" else sin(t * 18.0) * 0.4 * float(pose.get("k", 0.0))
	shade(Vector2(30, 70), 6, 16, Color("#46385a"), 0.2 + flap)
	shade(Vector2(70, 70), 6, 16, Color("#46385a"), -0.2 - flap)
	# talons on a little branch
	line(Vector2(24, 91), Vector2(78, 89), Color("#4a3424"), 3.0)
	for side in [-1, 1]:
		for j in range(3):
			line(Vector2(50 + side * 7 + (j - 1) * 2, 86), Vector2(50 + side * 7 + (j - 1) * 2.5, 91), Color("#c8a040"), 1.2)
	_push(Vector2(50, 48), head_rot)
	poly([Vector2(34, 34), Vector2(32, 20), Vector2(42, 30)], Color("#46385a"))
	poly([Vector2(66, 34), Vector2(68, 20), Vector2(58, 30)], Color("#46385a"))
	shade(Vector2(50, 40), 19, 15, Color("#5a4a6e"), 0.0, Color("#e8c050"))
	oval(Vector2(42, 40), 9.5, 9.5, Color("#8a7a9a"))
	oval(Vector2(58, 40), 9.5, 9.5, Color("#8a7a9a"))
	var look = eyes_for(pose)
	# a slow blink, one eye after the other
	var one = not still and str(pose.get("mood", "")) == "" and fmod(t + 1.7, 6.3) < 0.25
	for side in [-1, 1]:
		var c = Vector2(50 + side * 8, 40)
		if look == "open" and not (one and side == 1):
			oval(c, 7.6, 7.6, Color("#e8c050"))
			eye(c, 4.2, Color("#ffcf40"), "open", Vector2(sin(t * 0.5) * 0.6, 0) if not still else Vector2.ZERO)
		else:
			eye(c, 4.5, Color("#ffcf40"), look if look != "open" else "shut")
	poly([Vector2(47, 47), Vector2(53, 47), Vector2(50, 52)], Color("#d8a040"))
	blush(Vector2(36, 48), 2.6, 0.4)
	blush(Vector2(64, 48), 2.6, 0.4)
	_pop()

# Bramble the hedgehog: a round bundle of bark-brown spines with a red berry stuck on top; curls into a ball and rolls.
static func _bramble(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var k = float(pose.get("k", 0.0))
	var roll = quirk(pose, 10.0, 1.8)
	var curl = clamp(ease_bump(roll) * 1.6, 0.0, 1.0)
	var bristle = 1.0 + (0.35 * k if mood in ["happy", "pet"] else 0.0) + (0.0 if still else sin(t * 2.0) * 0.04)
	var c = Vector2(50 + sin(roll * TAU) * 8.0 * curl, 70 - curl * 2.0)
	_push(c, roll * TAU if curl > 0.0 else 0.0)
	# the spines: rings of little dark triangles, tips catching the light
	for ring in range(2):
		var n = 13 - ring * 2
		for j in range(n):
			var a = PI + (PI * (1.0 + curl * 0.9)) * (j + 0.5 * ring) / float(n) - curl * PI * 0.45
			var d = Vector2(cos(a), sin(a))
			var base_r = 18.0 - ring * 4.0
			var tip = c + d * (base_r + 10.0 * bristle - ring * 2.0)
			var side = Vector2(-d.y, d.x) * 3.2
			poly([c + d * base_r + side, tip, c + d * base_r - side], Color("#3a281c") if ring == 0 else Color("#5a4030"))
			oval(tip - d * 2.0, 1.0, 1.0, Color("#d8c0a0", 0.7))
	shade(c, 20, 17, Color("#6a4a32"))
	if curl < 0.6:
		# face (pointing right) and feet
		shade(c + Vector2(13, 4), 10, 8, Color("#d8b890"), -0.2)
		oval(c + Vector2(23, 4), 2.4, 2.0, INK)
		eye(c + Vector2(12, 0), 2.6, Color("#b8d070"), eyes_for(pose))
		oval(c + Vector2(8, 8), 2.6, 1.6, Color(1.0, 0.5, 0.5, 0.45))
		oval(c + Vector2(-8, 18), 4, 2.4, Color("#4a3424"))
		oval(c + Vector2(8, 18), 4, 2.4, Color("#4a3424"))
	# the berry it carries on its spines, with a leaf
	shade(c + Vector2(-6, -24), 4.5, 4.5, Color("#c02a3a"))
	poly([c + Vector2(-6, -28), c + Vector2(0, -33), c + Vector2(-2, -27)], Color("#5a8a3a"))
	_pop()

# Mochi the bunny: a soft moon-grey rabbit with a silver crescent on its brow; one ear flops, its nose twitches.
static func _mochi(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var flick = quirk(pose, 6.0, 0.8)
	var droop = 0.5 if str(pose.get("mood", "")) in ["sad", "sleep"] else 0.0
	oval(Vector2(70, 80), 6, 6, Color("#f0ecf8"))   # the tail puff
	shade(Vector2(50, 72), 21, 19, Color("#b8b0c8"), 0.0, Color("#e8e0ff"))
	shade(Vector2(50, 76), 11, 12, Color("#dcd6e8"))
	oval(Vector2(40, 90), 7, 3, Color("#a098b0"))
	oval(Vector2(60, 90), 7, 3, Color("#a098b0"))
	# ears: the left one stands (with a twitch), the right one flops
	_push(Vector2(44, 34), -0.12 - droop * 0.6 - ease_bump(flick) * 0.25)
	shade(Vector2(43, 20), 5.5, 14, Color("#b8b0c8"))
	oval(Vector2(43, 21), 2.8, 10, Color("#d8a0b8"))
	_pop()
	_push(Vector2(56, 34), 0.9 + droop * 0.4 + (0.0 if still else sin(t * 1.5) * 0.06))
	shade(Vector2(57, 20), 5.5, 14, Color("#a8a0b8"))
	oval(Vector2(57, 21), 2.8, 10, Color("#c890a8"))
	_pop()
	shade(Vector2(50, 46), 16, 14, Color("#b8b0c8"), 0.0, Color("#e8e0ff"))
	# the silver crescent on its brow
	arc(Vector2(50, 36), 3.2, PI * 0.6, PI * 1.6, Color("#e8f0ff", 0.9), 1.6)
	var look = eyes_for(pose)
	eye(Vector2(43, 46), 3.0, Color("#b0a0ff"), look)
	eye(Vector2(57, 46), 3.0, Color("#b0a0ff"), look)
	var twitch = 0.0 if still else (sin(t * 14.0) * 0.8 if fmod(t, 3.0) < 0.6 else 0.0)
	oval(Vector2(50, 51 + twitch * 0.3), 2.2, 1.6, Color("#e07a9a"))
	oval(Vector2(43, 52), 2.4, 1.4, Color(1.0, 0.55, 0.7, 0.4))
	oval(Vector2(57, 52), 2.4, 1.4, Color(1.0, 0.55, 0.7, 0.4))

# Wisp the star sprite: a little five-pointed star of soft light with motes circling it; it floats and twirls.
static func _wisp(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var twirl = quirk(pose, 7.5, 1.2)
	var float_y = 0.0 if still else sin(t * 1.6) * 4.0
	var c = Vector2(50, 54 + float_y)
	# trail of fading light under it
	for j in range(5):
		oval(Vector2(50 + sin(t * 1.6 - j * 0.4) * 2.0, 70 + j * 4), 5.0 - j * 0.8, 2.6 - j * 0.4, Color("#ffe7a0", 0.18 - j * 0.03))
	for i in range(6):
		oval(c, 30.0 - i * 4.0, 30.0 - i * 4.0, Color("#ffd870", 0.03 + i * 0.015))
	_push(c, (ease_bump(twirl) * 0.5 + twirl) * TAU * 0.2 + (0.0 if still else sin(t * 0.9) * 0.08))
	var pts = []
	var inner = []
	for i in range(10):
		var a = -PI / 2 + TAU * i / 10.0
		var r = 22.0 if i % 2 == 0 else 10.5
		pts.append(c + Vector2(cos(a), sin(a)) * r)
		inner.append(c + Vector2(cos(a), sin(a)) * r * 0.72 + Vector2(-1, -1.5))
	poly(pts, Color("#d8a040"))
	poly(inner, Color("#ffe7a0"))
	oval(c + Vector2(-3, -5), 6, 4, Color(1, 1, 0.9, 0.6))
	var look = eyes_for(pose)
	eye(c + Vector2(-4.5, 0), 2.2, Color("#ffb040"), look)
	eye(c + Vector2(4.5, 0), 2.2, Color("#ffb040"), look)
	blush(c + Vector2(-8, 3.5), 2.0, 0.5)
	blush(c + Vector2(8, 3.5), 2.0, 0.5)
	arc(c + Vector2(0, 3.5), 2.4, PI * 0.2, PI * 0.8, Color("#8a5020"), 1.1)
	_pop()
	# the motes that circle it
	for j in range(3):
		var a = (0.0 if still else t * 1.4) + TAU * j / 3.0
		var p = c + Vector2(cos(a) * 30.0, sin(a) * 10.0)
		_sparkle(p, 1.4 + 0.5 * sin(t * 3.0 + j), Color("#fff4c8", 0.85 if sin(a) > 0 else 0.45))

# Clank the clockwork pup: a brass hound with teal lens eyes, a wind-up key that turns, a spring tail and puffs of steam.
static func _clank(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var steam = quirk(pose, 8.0, 1.3)
	var wag = 0.0 if still else sin(t * (14.0 if mood == "happy" else 4.0)) * (0.45 if mood == "happy" else 0.2)
	# spring tail
	_push(Vector2(68, 66), -0.5 + wag)
	for j in range(4):
		arc(Vector2(72 + j * 3, 60 - j * 2), 3.0, 0.0, TAU, Color("#8a6a30"), 1.4)
	_pop()
	# the wind-up key on its back
	var spin = 0.0 if still else t * 2.4
	_push(Vector2(72, 58), 0.0, Vector2(1.0, cos(spin)))
	line(Vector2(64, 62), Vector2(74, 58), Color("#6a5020"), 2.0)
	shade(Vector2(76, 52), 3.5, 5, Color("#c89a40"))
	shade(Vector2(76, 64), 3.5, 5, Color("#c89a40"))
	_pop()
	shade(Vector2(50, 70), 20, 17, Color("#a07a34"), 0.0, Color("#ffe0a0"))
	for j in range(5):
		oval(Vector2(36 + j * 7, 62), 1.0, 1.0, Color("#ffe0a0", 0.8))
	# legs
	for x in [38, 46, 54, 62]:
		shade(Vector2(x, 85), 3.5, 6, Color("#6a5020"))
	# a gear on its side, turning
	_push(Vector2(50, 72), 0.0 if still else t * 1.2)
	for j in range(8):
		var a = TAU * j / 8.0
		oval(Vector2(50, 72) + Vector2(cos(a), sin(a)) * 6.5, 1.8, 1.8, Color("#5a4418"))
	oval(Vector2(50, 72), 5.5, 5.5, Color("#5a4418"))
	oval(Vector2(50, 72), 2.2, 2.2, Color("#c89a40"))
	_pop()
	# head with iron ears
	poly([Vector2(36, 34), Vector2(30, 48), Vector2(40, 44)], Color("#3a3a44"))
	poly([Vector2(64, 34), Vector2(70, 48), Vector2(60, 44)], Color("#3a3a44"))
	shade(Vector2(50, 42), 15, 13, Color("#b08840"), 0.0, Color("#ffe0a0"))
	shade(Vector2(50, 50), 8, 5, Color("#8a6a30"))
	oval(Vector2(50, 47.5), 2.4, 1.6, INK)
	var look = eyes_for(pose)
	for side in [-1, 1]:
		var c = Vector2(50 + side * 7, 39)
		oval(c, 4.6, 4.6, Color("#3a3a44"))
		if look == "open":
			var g = 0.7 + (0.0 if still else 0.3 * sin(t * 3.0))
			oval(c, 3.4, 3.4, Color("#5ee0d0", g))
			oval(c + Vector2(-1, -1), 1.1, 1.1, Color(1, 1, 1, 0.9))
		else:
			oval(c, 3.4, 3.4, Color("#1e5a58"))
			eye(c, 2.4, Color("#5ee0d0"), look)
	blush(Vector2(39, 46), 2.6, 0.45)
	blush(Vector2(61, 46), 2.6, 0.45)
	# steam from the vent on its head
	if steam > 0.0:
		for j in range(3):
			var f = clamp(steam * 1.5 - j * 0.22, 0.0, 1.0)
			if f > 0.0 and f < 1.0:
				oval(Vector2(50 + sin(f * 6.0 + j) * 4.0, 28 - f * 22), 3 + f * 5, 2.5 + f * 3, Color("#d8e0e8", 0.55 * (1.0 - f)))

# Fen the fox kit: a russet fox cub with dark-tipped ears and a huge white-tipped tail it swishes and curls.
static func _fen(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var flick = quirk(pose, 5.5, 0.6)
	var swish = 0.0 if still else sin(t * (9.0 if mood == "happy" else 1.6)) * (0.35 if mood == "happy" else 0.18)
	# the big tail, curling round
	_push(Vector2(62, 84), -0.3 + swish)
	poly([Vector2(58, 84), Vector2(70, 70), Vector2(86, 56), Vector2(92, 66), Vector2(86, 80), Vector2(70, 90)], Color("#8a3e1a"))
	poly([Vector2(62, 84), Vector2(72, 72), Vector2(86, 60), Vector2(88, 70), Vector2(80, 82), Vector2(68, 88)], Color("#c0602a"))
	poly([Vector2(86, 56), Vector2(92, 66), Vector2(89, 70), Vector2(83, 61)], Color("#f4ead8"))
	_pop()
	shade(Vector2(48, 70), 17, 20, Color("#b8582a"), 0.0, Color("#ffc080"))
	poly([Vector2(40, 58), Vector2(56, 58), Vector2(48, 82)], Color("#f0e2c8"))
	shade(Vector2(40, 88), 4, 5, Color("#3a2014"))
	shade(Vector2(56, 88), 4, 5, Color("#3a2014"))
	# ears (one flicks)
	for side in [-1, 1]:
		var f = ease_bump(flick) * 0.3 if side == 1 else 0.0
		_push(Vector2(48 + side * 9, 34), side * (0.15 + f) + (0.25 * side if mood in ["sad", "sleep"] else 0.0))
		poly([Vector2(48 + side * 4, 36), Vector2(48 + side * 13, 12), Vector2(48 + side * 17, 34)], Color("#b8582a"))
		poly([Vector2(48 + side * 7, 33), Vector2(48 + side * 13, 18), Vector2(48 + side * 15, 32)], Color("#f0d0b0"))
		poly([Vector2(48 + side * 11, 18), Vector2(48 + side * 13, 12), Vector2(48 + side * 15, 19)], Color("#2a1810"))
		_pop()
	shade(Vector2(48, 42), 15, 12, Color("#c0602a"), 0.0, Color("#ffc080"))
	poly([Vector2(36, 44), Vector2(48, 58), Vector2(60, 44), Vector2(48, 48)], Color("#f4ead8"))
	oval(Vector2(48, 56), 2.2, 1.6, INK)
	var look = eyes_for(pose)
	eye(Vector2(42, 42), 2.8, Color("#80e070"), look)
	eye(Vector2(54, 42), 2.8, Color("#80e070"), look)
	blush(Vector2(37, 47))
	blush(Vector2(59, 47))

# Bloop the jelly slime: a glassy teal blob with bubbles drifting inside; it wobbles, and sometimes bounces high.
static func _bloop(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var bounce = quirk(pose, 6.0, 1.0)
	var wob = 0.0 if still else sin(t * 4.0) * 0.05
	var up = ease_bump(bounce)
	var stretch = Vector2(1.0 + wob - 0.15 * up + (0.12 if bounce > 0.0 and bounce < 0.15 else 0.0), 1.0 - wob + 0.2 * up)
	_push(FEET, 0.0, stretch, Vector2(0, -up * 18.0))
	var body = []
	for i in range(28):
		var a = PI + PI * i / 27.0
		body.append(Vector2(50, 88) + Vector2(cos(a) * 26.0, sin(a) * 34.0))
	body.append(Vector2(78, 92))
	body.append(Vector2(22, 92))
	poly(body, Color("#1f8a80", 0.85))
	var inner = []
	for p in body:
		inner.append(Vector2(50, 88) + (p - Vector2(50, 88)) * 0.86 + Vector2(-1, -1))
	poly(inner, Color("#3ac0b0", 0.75))
	oval(Vector2(40, 66), 7, 10, Color(1, 1, 1, 0.22), 0.3)
	oval(Vector2(38, 62), 2.4, 3.6, Color(1, 1, 1, 0.6), 0.3)
	# bubbles rising inside
	for j in range(4):
		var f = 0.5 if still else fmod(t * 0.3 + j * 0.27, 1.0)
		var p = Vector2(42 + j * 6 + sin(t + j) * 2.0, 88 - f * 30)
		arc(p, 1.4 + j * 0.3, 0, TAU, Color(1, 1, 1, 0.45 * (1.0 - f)), 0.8)
	var look = eyes_for(pose)
	eye(Vector2(43, 74), 3.4, Color("#7affd8"), look)
	eye(Vector2(57, 74), 3.4, Color("#7affd8"), look)
	blush(Vector2(36, 80), 3.4, 0.45)
	blush(Vector2(64, 80), 3.4, 0.45)
	arc(Vector2(50, 79), 3.0, PI * 0.15, PI * 0.85, Color("#0a3a36"), 1.4)
	# a little rune glowing at its heart
	var g = 0.5 + (0.0 if still else 0.3 * sin(t * 2.0))
	_sparkle(Vector2(50, 84), 1.6, Color("#c8fff0", g))
	_pop()

# Harry the hamster: a round golden hamster with stuffed cheek pouches and a sunflower seed; now and then he hops
# into his little wheel and runs.
static func _harry(pose):
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var k = float(pose.get("k", 0.0))
	var run = quirk(pose, 8.5, 2.2)
	var running = run > 0.0
	var puff = 1.0 + (0.25 * k if mood in ["happy", "pet"] else 0.0)
	if running:
		# the wheel behind him, spinning
		var c = Vector2(50, 62)
		arc(c, 30, 0, TAU, Color("#6a4a2a"), 3.0)
		arc(c, 27, 0, TAU, Color("#a07a4a", 0.7), 1.2)
		for j in range(8):
			var a = TAU * j / 8.0 + (0.0 if still else t * 9.0)
			line(c, c + Vector2(cos(a), sin(a)) * 27.0, Color("#8a6a3a", 0.6), 1.2)
		oval(c, 3, 3, Color("#c89a50"))
	var bob = 0.0 if still or not running else -abs(sin(t * 18.0)) * 3.0
	_push(FEET, 0.0, Vector2.ONE, Vector2(0, bob))
	# feet: pumping while he runs
	for side in [-1, 1]:
		var lift = 0.0 if still or not running else max(0.0, sin(t * 18.0 + (PI if side == 1 else 0.0))) * 4.0
		oval(Vector2(50 + side * 9, 90 - lift), 5, 2.6, Color("#e8a8a0"))
	shade(Vector2(50, 70), 23, 20, Color("#d89a48"), 0.0, Color("#ffe0a0"))
	shade(Vector2(50, 76), 15, 13, Color("#f4e6cc"))
	# ears
	for side in [-1, 1]:
		shade(Vector2(50 + side * 13, 42), 5.5, 5.5, Color("#c88a3c"))
		oval(Vector2(50 + side * 13, 43), 3, 3, Color("#e8a0a0"))
	shade(Vector2(50, 54), 18, 15, Color("#d89a48"), 0.0, Color("#ffe0a0"))
	# the white blaze and the stuffed cheeks
	oval(Vector2(50, 50), 4, 8, Color("#f4e6cc"))
	shade(Vector2(36, 60), 8 * puff, 7 * puff, Color("#f0d8b0"))
	shade(Vector2(64, 60), 8 * puff, 7 * puff, Color("#f0d8b0"))
	var look = eyes_for(pose)
	eye(Vector2(43, 52), 3.0, Color("#a06030"), look)
	eye(Vector2(57, 52), 3.0, Color("#a06030"), look)
	blush(Vector2(37, 60), 3.2, 0.45)
	blush(Vector2(63, 60), 3.2, 0.45)
	var twitch = 0.0 if still else (sin(t * 16.0) * 0.6 if fmod(t, 2.6) < 0.5 else 0.0)
	oval(Vector2(50, 58 + twitch * 0.3), 2.0, 1.4, Color("#c86a7a"))
	for side in [-1, 1]:
		line(Vector2(50 + side * 4, 59), Vector2(50 + side * 13, 57), Color("#fff4e0", 0.55), 0.7)
	# paws holding a sunflower seed (not while running)
	if not running:
		_push(Vector2(50, 68), 0.0 if still else sin(t * 3.0) * 0.08)
		poly([Vector2(47, 64), Vector2(50, 60), Vector2(53, 64), Vector2(50, 71)], Color("#3a3028"))
		line(Vector2(50, 61), Vector2(50, 69), Color("#e8e0d0", 0.8), 0.9)
		_pop()
		shade(Vector2(45, 69), 3.5, 3, Color("#e8a8a0"))
		shade(Vector2(55, 69), 3.5, 3, Color("#e8a8a0"))
	_pop()
