extends "res://src/ui/pet_art.gd"
# The pet maker (2026-12-08, Thomas asked for 100 pets): draws every pet that is not one of pet_art.gd's eleven
# hand-drawn ones from a recipe in assets/pets/pets.json (written by tools/pets_batch2.py), with the same brushes,
# lighting, big eyes and moods. It extends pet_art.gd so it shares its brushes and transform stack; pet_art.draw
# loads it on first use (a preload either way would be a cycle).
#
# A recipe ("look" of a pet in assets/pets/pets.json; every field optional):
#   body    sit | bird | blob | float | fish | bug | coil | bot | frog | shell   (the body plan)
#   col belly accent dark eye aura   colours (#rrggbb)
#   ears    none | cat | fox | bear | bunny | floppy | mouse | tufts | fins | nubs | leaf | flame | antenna | crest | lop
#   face    snout | beak | nose | muzzle | flat | trunk | bill
#   mouth   smile | cat | fang | open | tongue | none
#   tail    none | fluffy | thin | ringed | puff | fin | spade | fan | leaf | flame | bolt | curl | stinger | stripe
#   marks   [belly, stripes, spots, mask, star, gem, crescent, socks, freckles, heart, whiskers, cheeks, brows, patch]
#   wings   "" | feather | bat | leaf | fairy | butterfly       horn  "" | uni | nub | antlers | ram
#   extras  [scarf, bow, crown, flower, leafhat, mushcap, acorn, bell, goggles, halo, lantern, cape, tophat, witch,
#            crystals, spikes, mane, fluff, petals, collar, monocle, pearl, sprout, candle, star_wand, glasses]
#   trick   spin | hop | wag | flick | puff | float | peek | sparkle | wiggle | yawn | juggle | bubbles | notes |
#           leaves | snow | flame | zap | hearts | dig | stretch     (its own idle trick, also played on "trick")
#   flair   "" | motes | embers | snow | stars | petals | bubbles | runes | aurora   (higher tiers glow more)
#   size    0.8 .. 1.15

const PetsData = preload("res://src/progression/pets.gd")

static func recipe(kind) -> Dictionary:
	return PetsData.look_of(kind)

static func aura_of(kind) -> Color:
	var r = recipe(kind)
	return Color(str(r.get("aura", r.get("accent", "#ffffff"))))

static func _c(r: Dictionary, key: String, fallback: String) -> Color:
	return Color(str(r.get(key, fallback)))

static func _has(r: Dictionary, key: String, what: String) -> bool:
	return r.get(key, []).has(what)

# A rounded rectangle (bots, lanterns, hats).
static func rrect(c: Vector2, sz: Vector2, rad: float, col: Color):
	var pts = []
	var h = sz / 2.0
	rad = min(rad, min(h.x, h.y))
	var corners = [[Vector2(h.x - rad, -h.y + rad), -PI / 2], [Vector2(h.x - rad, h.y - rad), 0.0], [Vector2(-h.x + rad, h.y - rad), PI / 2], [Vector2(-h.x + rad, -h.y + rad), PI]]
	for cr in corners:
		for i in range(5):
			var a = cr[1] + PI / 2 * i / 4.0
			pts.append(c + cr[0] + Vector2(cos(a), sin(a)) * rad)
	poly(pts, col)

static func shade_rect(c: Vector2, sz: Vector2, rad: float, col: Color):
	rrect(c, sz, rad, col.darkened(0.45))
	rrect(c + Vector2(-0.6, -0.8), sz * 0.92, rad * 0.9, col)
	rrect(c + Vector2(-sz.x * 0.16, -sz.y * 0.22), sz * Vector2(0.45, 0.28), rad * 0.5, Color(col.lightened(0.45), 0.4))

# ---------- the whole pet ----------
static func body(kind: String, pose: Dictionary):
	var r = recipe(kind)
	if r.is_empty():
		return
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var k = float(pose.get("k", 0.0))
	var trick = str(r.get("trick", "hop"))
	var q = quirk(pose, 6.0 + float(PetsData.code(kind) % 5), _trick_len(trick))
	if mood == "happy" and not still and trick in ["juggle", "spin", "wag", "notes", "bubbles", "sparkle"]:
		q = fmod(float(pose.get("mt", 0.0)) * 0.9, 1.0)
	var sz = float(r.get("size", 1.0))
	var plan = str(r.get("body", "sit"))
	var lift = Vector2.ZERO
	var rot = 0.0
	var sc = Vector2(sz, sz)
	match trick:
		"hop": lift.y = -ease_bump(q) * 12.0
		"spin": sc.x *= cos(q * TAU) if q > 0.0 else 1.0
		"float": lift.y = -ease_bump(q) * 10.0
		"wiggle": rot = sin(q * TAU * 3.0) * 0.12 * ease_bump(q)
		"stretch": sc *= Vector2(1.0 - 0.08 * ease_bump(q), 1.0 + 0.12 * ease_bump(q))
		"dig": rot = sin(q * TAU * 4.0) * 0.05 * ease_bump(q)
	if plan in ["float", "fish"] and not still:
		lift.y += sin(t * 1.7) * 3.0 - 4.0
	if abs(sc.x) < 0.08:
		sc.x = 0.08 * sign(sc.x if sc.x != 0.0 else 1.0)
	_push(FEET, rot, sc, lift)
	_flair_back(r, pose)
	var a = _anchors(plan)
	_tail(r, a, pose)
	_wings(r, a, pose, q if trick == "flick" else 0.0)
	_extras_back(r, a, pose)
	match plan:
		"bird": _bird(r, a, pose)
		"blob": _blob(r, a, pose)
		"float": _float(r, a, pose)
		"fish": _fish(r, a, pose)
		"bug": _bug(r, a, pose)
		"coil": _coil(r, a, pose)
		"bot": _bot(r, a, pose)
		"frog": _frog(r, a, pose)
		"shell": _shell(r, a, pose)
		_: _sit(r, a, pose)
	var peek = trick == "peek" and q > 0.0
	if not peek or ease_bump(q) < 0.6:
		_head(r, a, pose, q if trick in ["flick", "yawn"] else 0.0, trick)
	_extras_front(r, a, pose)
	_trick_fx(r, a, pose, trick, q)
	_flair_front(r, pose)
	_pop()

static func _trick_len(trick: String) -> float:
	match trick:
		"spin": return 0.9
		"hop": return 0.8
		"flick": return 0.6
		"yawn": return 1.6
		"juggle", "notes", "bubbles", "leaves", "snow", "flame", "zap", "hearts", "sparkle": return 1.8
	return 1.2

# Where the parts of a body plan sit: head centre and radii, body centre and radii, feet, tail root, wing roots.
static func _anchors(plan: String) -> Dictionary:
	match plan:
		"bird": return {"head": Vector2(50, 42), "hr": Vector2(16, 15), "body": Vector2(50, 67), "br": Vector2(19, 23), "tail": Vector2(50, 84), "wing": 18.0, "feet": true}
		"blob": return {"head": Vector2(50, 70), "hr": Vector2(25, 22), "body": Vector2(50, 74), "br": Vector2(26, 20), "tail": Vector2(70, 84), "wing": 22.0, "feet": false, "face_on_body": true}
		"float": return {"head": Vector2(50, 50), "hr": Vector2(20, 19), "body": Vector2(50, 50), "br": Vector2(20, 19), "tail": Vector2(50, 70), "wing": 18.0, "feet": false, "face_on_body": true}
		"fish": return {"head": Vector2(50, 54), "hr": Vector2(22, 19), "body": Vector2(50, 56), "br": Vector2(22, 19), "tail": Vector2(70, 50), "wing": 20.0, "feet": false, "face_on_body": true}
		"bug": return {"head": Vector2(50, 46), "hr": Vector2(14, 12.5), "body": Vector2(50, 72), "br": Vector2(22, 17), "tail": Vector2(66, 84), "wing": 18.0, "feet": true}
		"coil": return {"head": Vector2(50, 44), "hr": Vector2(15, 13.5), "body": Vector2(50, 78), "br": Vector2(24, 12), "tail": Vector2(72, 86), "wing": 18.0, "feet": false, "wing_y": 62.0}
		"bot": return {"head": Vector2(50, 43), "hr": Vector2(17, 13), "body": Vector2(50, 73), "br": Vector2(17, 14), "tail": Vector2(66, 80), "wing": 18.0, "feet": true}
		"frog": return {"head": Vector2(50, 60), "hr": Vector2(22, 14), "body": Vector2(50, 78), "br": Vector2(24, 13), "tail": Vector2(70, 86), "wing": 20.0, "feet": true}
		"shell": return {"head": Vector2(50, 47), "hr": Vector2(14, 13), "body": Vector2(50, 74), "br": Vector2(25, 17), "tail": Vector2(72, 86), "wing": 20.0, "feet": true}
	return {"head": Vector2(50, 45), "hr": Vector2(16.5, 14.5), "body": Vector2(50, 72), "br": Vector2(19, 18), "tail": Vector2(64, 82), "wing": 18.0, "feet": true}

# ---------- body plans ----------
static func _sit(r, a, pose):
	var col = _c(r, "col", "#a08060")
	var belly = _c(r, "belly", "#e8dcc8")
	var dark = _c(r, "dark", col.darkened(0.35).to_html())
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffe0a0"))
	if not _has(r, "marks", "plain"):
		shade(a["body"] + Vector2(0, 4), a["br"].x * 0.6, a["br"].y * 0.66, belly)
	_body_marks(r, a, col)
	var sock = belly if _has(r, "marks", "socks") else dark
	oval(Vector2(41, 90), 6, 3, sock.darkened(0.1))
	oval(Vector2(59, 90), 6, 3, sock.darkened(0.1))
	var wave = 0.0
	if str(pose.get("mood", "")) == "happy" and not pose.get("still", false):
		wave = sin(float(pose.get("t", 0.0)) * 14.0) * 4.0 * float(pose.get("k", 0.0))
	shade(Vector2(42, 70 - max(0.0, wave)), 3.8, 3.4, dark)
	shade(Vector2(58, 70 - max(0.0, -wave)), 3.8, 3.4, dark)

static func _bird(r, a, pose):
	var col = _c(r, "col", "#5a6a8a")
	var belly = _c(r, "belly", "#e8e4d8")
	var dark = _c(r, "dark", col.darkened(0.35).to_html())
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var happy = str(pose.get("mood", "")) == "happy"
	var flap = 0.0 if still else (sin(t * 18.0) * 0.5 * float(pose.get("k", 0.0)) if happy else sin(t * 1.7) * 0.06)
	oval(Vector2(44, 90), 4.5, 2.2, _c(r, "accent", "#e0a040"))
	oval(Vector2(56, 90), 4.5, 2.2, _c(r, "accent", "#e0a040"))
	if str(r.get("wings", "")) == "":
		shade(Vector2(31, 66), 5.5, 15, dark, 0.3 + flap)
		shade(Vector2(69, 66), 5.5, 15, dark, -0.3 - flap)
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffe0a0"))
	shade(a["body"] + Vector2(0, 5), a["br"].x * 0.62, a["br"].y * 0.68, belly)
	for row in range(2):
		for j in range(3 - row):
			arc(Vector2(43 + j * 7 + row * 3.5, 66 + row * 7), 3.0, 0.1, PI - 0.1, Color(col.darkened(0.15), 0.6), 1.0)
	_body_marks(r, a, col)

static func _blob(r, a, pose):
	var col = _c(r, "col", "#4ab0a0")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var wob = 0.0 if still else sin(t * 4.0) * 0.04
	_push(FEET, 0.0, Vector2(1.0 + wob, 1.0 - wob))
	var pts = []
	var ghost = _has(r, "marks", "wavy")
	for i in range(30):
		var ang = PI + PI * i / 29.0
		pts.append(Vector2(50, 88) + Vector2(cos(ang) * 26.0, sin(ang) * 38.0))
	if ghost:
		for i in range(7):
			var x = 76 - i * 52.0 / 6.0
			pts.append(Vector2(x, 92 + (3.0 if i % 2 == 0 else -1.0) + (0.0 if still else sin(t * 4.0 + i) * 1.2)))
	else:
		pts.append(Vector2(78, 92))
		pts.append(Vector2(22, 92))
	var alpha = float(r.get("alpha", 0.9))
	poly(pts, Color(col.darkened(0.4), alpha))
	var inner = []
	for p in pts:
		inner.append(Vector2(50, 88) + (p - Vector2(50, 88)) * 0.88 + Vector2(-1, -1.5))
	poly(inner, Color(col, alpha))
	oval(Vector2(38, 62), 6, 9, Color(1, 1, 1, 0.2), 0.3)
	oval(Vector2(37, 58), 2.2, 3.4, Color(1, 1, 1, 0.55), 0.3)
	_body_marks(r, a, col)
	_pop()

static func _float(r, a, pose):
	var col = _c(r, "col", "#9ab0ff")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	for i in range(5):   # its glow
		oval(a["body"], a["br"].x + 12.0 - i * 2.5, a["br"].y + 12.0 - i * 2.5, Color(_c(r, "aura", col.to_html()), 0.03 + i * 0.015))
	for j in range(4):   # a trailing wisp underneath
		var y = a["body"].y + a["br"].y - 2.0 + j * 6.0
		oval(Vector2(50 + (0.0 if still else sin(t * 2.0 - j * 0.6) * 3.0), y), 8.0 - j * 1.8, 4.0 - j * 0.8, Color(col, 0.55 - j * 0.12))
	if _has(r, "marks", "tentacles"):
		for j in range(5):
			var x0 = 50 + (j - 2) * 7.0
			var pts = []
			for k in range(7):
				var y = a["body"].y + a["br"].y * 0.5 + k * 4.5
				pts.append(Vector2(x0 + (0.0 if still else sin(t * 2.5 + j + k * 0.7) * 2.2) * (k / 6.0 + 0.3), y))
			for k in range(pts.size() - 1):
				line(pts[k], pts[k + 1], Color(_c(r, "accent", col.to_html()), 0.75 - k * 0.09), 2.2 - k * 0.2)
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffffff"))
	_body_marks(r, a, col)

static func _fish(r, a, pose):
	var col = _c(r, "col", "#e08a40")
	var belly = _c(r, "belly", "#f8e0c0")
	var fin = _c(r, "accent", col.lightened(0.2).to_html())
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var flap = 0.0 if still else sin(t * 6.0) * 0.25
	for side in [-1, 1]:
		_push(Vector2(50 + side * 20, 58), side * (0.3 + flap))
		poly([Vector2(50 + side * 18, 54), Vector2(50 + side * 32, 50), Vector2(50 + side * 30, 64), Vector2(50 + side * 18, 62)], Color(fin, 0.85))
		_pop()
	poly([Vector2(42, 38), Vector2(50, 26), Vector2(60, 36)], Color(fin, 0.9))
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffe0a0"))
	shade(a["body"] + Vector2(0, 7), a["br"].x * 0.6, a["br"].y * 0.5, belly)
	_body_marks(r, a, col)
	for j in range(3):   # bubbles drifting up
		var f = 0.5 if still else fmod(t * 0.35 + j * 0.33, 1.0)
		arc(Vector2(68 + j * 4 + sin(t + j) * 2.0, 40 - f * 30), 1.4 + j * 0.4, 0, TAU, Color(1, 1, 1, 0.5 * (1.0 - f)), 0.8)

static func _bug(r, a, pose):
	var col = _c(r, "col", "#c03a3a")
	var dark = _c(r, "dark", "#2a1a20")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	for side in [-1, 1]:
		for j in range(3):
			var wig = 0.0 if still else sin(t * 6.0 + j) * 1.0
			line(Vector2(50 + side * 14, 74 + j * 5), Vector2(50 + side * (22 + j), 82 + j * 4 + wig), dark, 1.6)
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffe0a0"))
	line(Vector2(50, 56), Vector2(50, 89), Color(dark, 0.8), 1.4)
	_body_marks(r, a, col)

static func _coil(r, a, pose):
	var col = _c(r, "col", "#4a9a5a")
	var belly = _c(r, "belly", "#e8e0a0")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var sway = 0.0 if still else sin(t * 1.6) * 2.0
	shade(Vector2(50, 86), 25, 7, col)
	shade(Vector2(50 + sway * 0.3, 78), 20, 6.5, col)
	shade(Vector2(50 + sway * 0.6, 70), 15, 6, col)
	# the neck up to the head
	poly([Vector2(42 + sway * 0.6, 70), Vector2(58 + sway * 0.6, 70), Vector2(57, 52), Vector2(43, 52)], col)
	poly([Vector2(46 + sway * 0.6, 72), Vector2(54 + sway * 0.6, 72), Vector2(53, 54), Vector2(47, 54)], belly)
	_body_marks(r, a, col)

static func _bot(r, a, pose):
	var col = _c(r, "col", "#8a9aaa")
	var dark = _c(r, "dark", "#3a4450")
	var accent = _c(r, "accent", "#5ee0d0")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	for x in [40, 60]:
		shade_rect(Vector2(x, 88), Vector2(9, 6), 2.0, dark)
	shade_rect(a["body"], Vector2(34, 28), 7.0, col)
	rrect(a["body"] + Vector2(0, 2), Vector2(16, 10), 3.0, dark)
	var glow = 0.6 + (0.0 if still else 0.35 * sin(t * 3.0))
	oval(a["body"] + Vector2(0, 2), 3.0, 3.0, Color(accent, glow))
	for side in [-1, 1]:
		shade_rect(Vector2(50 + side * 21, 72), Vector2(6, 14), 3.0, dark)
	_body_marks(r, a, col)

static func _frog(r, a, pose):
	var col = _c(r, "col", "#5aa04a")
	var belly = _c(r, "belly", "#e8f0b0")
	var dark = _c(r, "dark", col.darkened(0.3).to_html())
	for side in [-1, 1]:
		shade(Vector2(50 + side * 22, 86), 9, 5, dark, side * 0.3)
	shade(a["body"], a["br"].x, a["br"].y, col, 0.0, _c(r, "aura", "#ffe0a0"))
	shade(a["body"] + Vector2(0, 3), a["br"].x * 0.6, a["br"].y * 0.6, belly)
	for side in [-1, 1]:
		shade(Vector2(50 + side * 10, 89), 5, 2.6, dark)
	_body_marks(r, a, col)

static func _shell(r, a, pose):
	var col = _c(r, "col", "#7aa060")
	var shell = _c(r, "accent", "#8a5a30")
	var dark = _c(r, "dark", col.darkened(0.3).to_html())
	for side in [-1, 1]:
		shade(Vector2(50 + side * 18, 88), 6, 4, col)
	shade(a["body"], a["br"].x, a["br"].y, shell, 0.0, _c(r, "aura", "#ffe0a0"))
	# the plates of the shell
	var rim = shell.lightened(0.25)
	for j in range(3):
		var c = a["body"] + Vector2((j - 1) * 13.0, -3.0)
		arc(c, 6.0, 0, TAU, Color(rim, 0.7), 1.4)
	arc(a["body"] + Vector2(0, -12), 5.0, 0, TAU, Color(rim, 0.6), 1.2)
	oval(a["body"] + Vector2(0, a["br"].y - 3.0), a["br"].x * 0.9, 3.5, dark)
	_body_marks(r, a, shell)

# Marks drawn on the body (the head has its own in _head).
static func _body_marks(r, a, col: Color):
	var m = r.get("marks", [])
	var accent = _c(r, "accent", col.lightened(0.4).to_html())
	var b = a["body"]
	var br = a["br"]
	if m.has("stripes"):
		for j in range(3):
			var y = b.y - br.y * 0.45 + j * br.y * 0.38
			poly([Vector2(b.x - br.x * 0.95, y), Vector2(b.x - br.x * 0.45, y + 2.0), Vector2(b.x - br.x * 0.95, y + 4.0)], Color(col.darkened(0.5), 0.8))
			poly([Vector2(b.x + br.x * 0.95, y), Vector2(b.x + br.x * 0.45, y + 2.0), Vector2(b.x + br.x * 0.95, y + 4.0)], Color(col.darkened(0.5), 0.8))
	if m.has("spots"):
		for p in [Vector2(-0.5, -0.3), Vector2(0.45, -0.1), Vector2(-0.25, 0.4), Vector2(0.3, 0.5), Vector2(0.0, -0.55)]:
			oval(b + Vector2(p.x * br.x, p.y * br.y), br.x * 0.13, br.x * 0.12, Color(accent, 0.75))
	if m.has("heart"):
		heart(b + Vector2(0, br.y * 0.2), br.x * 0.22, Color(accent, 0.85))
	if m.has("patch"):
		oval(b + Vector2(br.x * 0.35, -br.y * 0.2), br.x * 0.32, br.y * 0.3, Color(accent, 0.6))

# ---------- the head ----------
static func _head(r, a, pose, q: float, trick: String):
	var col = _c(r, "col", "#a08060")
	var plan = str(r.get("body", "sit"))
	var head_col = _c(r, "head", col.to_html())
	var hc = a["head"]
	var hr = a["hr"]
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var mood = str(pose.get("mood", ""))
	var droop = 1.0 if mood in ["sad", "sleep"] else 0.0
	var tilt = 0.0 if still else sin(t * 0.9) * 0.03
	_push(hc, tilt)
	_ears(r, hc, hr, pose, q if trick == "flick" else 0.0, droop, true)
	if not a.get("face_on_body", false):
		if plan == "bot":
			shade_rect(hc, Vector2(hr.x * 2.0, hr.y * 2.0), 8.0, head_col)
			rrect(hc + Vector2(0, 1), Vector2(hr.x * 1.6, hr.y * 1.35), 5.0, Color("#10141c"))
		else:
			shade(hc, hr.x, hr.y, head_col, 0.0, _c(r, "aura", "#ffe0a0"))
	_ears(r, hc, hr, pose, q if trick == "flick" else 0.0, droop, false)
	_horns(r, hc, hr)
	_head_marks(r, hc, hr)
	_face(r, hc, hr, pose, q if trick == "yawn" else 0.0)
	_pop()

static func _ears(r, hc: Vector2, hr: Vector2, pose, flick: float, droop: float, back: bool):
	var e = str(r.get("ears", "none"))
	var col = _c(r, "ear", _c(r, "head", _c(r, "col", "#a08060").to_html()).to_html())
	var inner = _c(r, "inner", "#e8a0b0")
	var dark = _c(r, "dark", col.darkened(0.35).to_html())
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var top = hc.y - hr.y
	for side in [-1, 1]:
		var f = ease_bump(flick) * 0.35 if side == 1 else 0.0
		var dx = hr.x * 0.62 * side
		var base = Vector2(hc.x + dx, top + hr.y * 0.35)
		match e:
			"cat", "fox":
				if back:
					continue
				var tall = 16.0 if e == "fox" else 11.0
				_push(base, side * (0.12 + f + droop * 0.45))
				poly([base + Vector2(-side * 3.0, 2), base + Vector2(side * 4.0, -tall), base + Vector2(side * 9.0, 3)], col)
				poly([base + Vector2(-side * 0.5, 1), base + Vector2(side * 4.0, -tall + 5.0), base + Vector2(side * 6.5, 2)], inner)
				if e == "fox":
					poly([base + Vector2(side * 2.5, -tall + 4.0), base + Vector2(side * 4.0, -tall), base + Vector2(side * 5.6, -tall + 4.4)], dark)
				_pop()
			"bear", "mouse":
				if not back:
					continue
				var rr = 5.5 if e == "bear" else 9.0
				var p = base + Vector2(side * (1.0 if e == "bear" else 3.0), -3.0 - (0.0 if e == "bear" else 2.0))
				shade(p, rr, rr, col)
				oval(p + Vector2(0, 1), rr * 0.55, rr * 0.55, inner)
			"bunny", "lop":
				if not back:
					continue
				var flop = (0.9 if e == "lop" else 0.0) + droop * 0.6
				_push(base, side * (0.12 + f + flop) + (0.0 if still else sin(t * 1.3 + side) * 0.04))
				shade(base + Vector2(side * 1.0, -12), 5.0, 13.0, col)
				oval(base + Vector2(side * 1.0, -11), 2.4, 9.5, inner)
				_pop()
			"floppy":
				if back:
					continue
				_push(base + Vector2(side * 2.0, 0), side * (0.25 + droop * 0.25) + (0.0 if still else sin(t * 2.0) * 0.05))
				shade(base + Vector2(side * 6.0, 7.0), 5.5, 11.0, dark, -side * 0.35)
				_pop()
			"tufts":
				if back:
					continue
				poly([base + Vector2(-side * 2.0, 2), base + Vector2(side * 6.0, -10), base + Vector2(side * 6.0, 3)], col)
				poly([base + Vector2(side * 3.0, -2), base + Vector2(side * 6.0, -10), base + Vector2(side * 5.0, -2)], dark)
			"fins":
				if not back:
					continue
				_push(base + Vector2(side * 4.0, 4.0), side * (0.4 + f) + (0.0 if still else sin(t * 3.0) * 0.08))
				poly([base + Vector2(side * 2.0, 6.0), base + Vector2(side * 16.0, -6.0), base + Vector2(side * 12.0, 4.0), base + Vector2(side * 14.0, 10.0)], Color(_c(r, "accent", col.to_html()), 0.85))
				_pop()
			"nubs":
				if back:
					continue
				shade(base + Vector2(0, -2), 3.2, 3.2, dark)
			"leaf", "sprout_ears":
				if back:
					continue
				_push(base, side * (0.4 + f) - droop * side * 0.3)
				poly([base, base + Vector2(side * 5.0, -9.0), base + Vector2(side * 2.0, -16.0), base + Vector2(-side * 2.0, -8.0)], _c(r, "accent", "#6ab04a"))
				line(base, base + Vector2(side * 1.5, -13.0), Color("#2a5a2a", 0.7), 0.8)
				_pop()
			"flame":
				if back:
					continue
				var flick2 = 0.0 if still else sin(t * 9.0 + side) * 2.0
				poly([base + Vector2(-side * 2.0, 2), base + Vector2(side * 3.0 + flick2, -13.0), base + Vector2(side * 8.0, 2)], _c(r, "accent", "#ff8a3a"))
				poly([base + Vector2(side * 1.0, 1), base + Vector2(side * 3.5 + flick2 * 0.6, -7.0), base + Vector2(side * 5.5, 1)], Color("#ffe080"))
			"antenna":
				if back:
					continue
				var tip = base + Vector2(side * 6.0, -14.0 + (0.0 if still else sin(t * 4.0 + side) * 1.5))
				line(base, tip, dark, 1.3)
				shade(tip, 2.6, 2.6, _c(r, "accent", "#ffd040"))
			"crest":
				if back or side == 1:
					continue
				for j in range(3):
					poly([Vector2(hc.x - 4 + j * 4, top + 3), Vector2(hc.x - 6 + j * 5 + (0.0 if still else sin(t * 2.0) * 1.0), top - 9 + abs(j - 1) * 3), Vector2(hc.x + j * 4, top + 3)], _c(r, "accent", col.lightened(0.3).to_html()))

static func _horns(r, hc: Vector2, hr: Vector2):
	var h = str(r.get("horn", ""))
	if h == "":
		return
	var top = hc.y - hr.y
	var accent = _c(r, "horn_col", _c(r, "accent", "#e8d8b0").to_html())
	match h:
		"uni":
			var base = Vector2(hc.x, top + 4.0)
			poly([base + Vector2(-3.2, 0), base + Vector2(0, -17), base + Vector2(3.2, 0)], accent.lightened(0.2))
			poly([base + Vector2(-3.2, 0), base + Vector2(0, -17), base + Vector2(0, 0)], Color(1, 1, 1, 0.35))
			for j in range(3):
				line(base + Vector2(-2.6 + j * 0.8, -3.0 - j * 4.5), base + Vector2(2.2 - j * 0.6, -5.0 - j * 4.5), accent.darkened(0.3), 0.8)
		"nub":
			for side in [-1, 1]:
				var b = Vector2(hc.x + side * hr.x * 0.4, top + 3.0)
				poly([b + Vector2(-2.6, 0), b + Vector2(side * 1.0, -7.0), b + Vector2(2.6, 0)], accent)
		"antlers":
			var col = _c(r, "horn_col", "#d0b080")
			for side in [-1, 1]:
				var b = Vector2(hc.x + side * hr.x * 0.4, top + 3.0)
				var tip = b + Vector2(side * 6.0, -14.0)
				line(b, tip, col, 2.2)
				line(b + Vector2(side * 2.5, -6.0), b + Vector2(side * 9.0, -8.0), col, 1.8)
				line(b + Vector2(side * 4.5, -10.5), b + Vector2(side * 1.0, -16.0), col, 1.6)
				if _has(r, "extras", "leafhat") or _has(r, "marks", "bloom"):
					oval(tip, 2.0, 1.4, Color("#ffb0d0"))
		"ram":
			for side in [-1, 1]:
				var c = Vector2(hc.x + side * hr.x * 0.85, top + hr.y * 0.55)
				arc(c, 5.5, 0, TAU * 0.85, accent, 2.6)
				arc(c, 2.8, 0, TAU * 0.7, accent.darkened(0.2), 1.6)

static func _head_marks(r, hc: Vector2, hr: Vector2):
	var m = r.get("marks", [])
	var accent = _c(r, "accent", "#ffe0a0")
	var col = _c(r, "head", _c(r, "col", "#a08060").to_html())
	if m.has("mask"):
		oval(hc + Vector2(-hr.x * 0.4, 0), hr.x * 0.36, hr.y * 0.3, Color(col.darkened(0.55), 0.9))
		oval(hc + Vector2(hr.x * 0.4, 0), hr.x * 0.36, hr.y * 0.3, Color(col.darkened(0.55), 0.9))
	if m.has("brows"):
		for side in [-1, 1]:
			line(hc + Vector2(side * hr.x * 0.25, -hr.y * 0.38), hc + Vector2(side * hr.x * 0.55, -hr.y * 0.32), Color(col.lightened(0.5), 0.9), 1.6)
	if m.has("star"):
		var c = hc + Vector2(0, -hr.y * 0.55)
		var pts = []
		for i in range(10):
			var ang = -PI / 2 + TAU * i / 10.0
			pts.append(c + Vector2(cos(ang), sin(ang)) * (3.4 if i % 2 == 0 else 1.5))
		poly(pts, Color(accent, 0.95))
	if m.has("gem"):
		var c = hc + Vector2(0, -hr.y * 0.55)
		poly([c + Vector2(0, -3.2), c + Vector2(2.6, 0), c + Vector2(0, 3.2), c + Vector2(-2.6, 0)], accent)
		poly([c + Vector2(0, -3.2), c + Vector2(1.2, -0.6), c + Vector2(-1.2, -0.6)], Color(1, 1, 1, 0.6))
	if m.has("crescent"):
		arc(hc + Vector2(0, -hr.y * 0.55), 3.0, PI * 0.6, PI * 1.6, Color(accent, 0.95), 1.6)
	if m.has("freckles"):
		for side in [-1, 1]:
			for j in range(3):
				oval(hc + Vector2(side * (hr.x * 0.55 + j * 1.6), hr.y * 0.25 + (j % 2) * 1.4), 0.6, 0.6, Color(col.darkened(0.45), 0.8))
	if m.has("blaze"):
		oval(hc + Vector2(0, -hr.y * 0.2), hr.x * 0.18, hr.y * 0.55, _c(r, "belly", "#f0e6d0"))

static func _face(r, hc: Vector2, hr: Vector2, pose, yawn: float):
	var m = r.get("marks", [])
	var face = str(r.get("face", "nose"))
	var mouth = str(r.get("mouth", "smile"))
	var iris = _c(r, "eye", "#80c0ff")
	var col = _c(r, "head", _c(r, "col", "#a08060").to_html())
	var accent = _c(r, "accent", "#f0a838")
	var belly = _c(r, "belly", "#f0e6d0")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var plan = str(r.get("body", "sit"))
	var look = eyes_for(pose)
	if yawn > 0.0 and ease_bump(yawn) > 0.4:
		look = "shut"
	var es = clamp(hr.x * 0.19, 2.2, 3.6) * float(r.get("eyes", 1.0))
	var ey = hc.y + hr.y * (0.0 if plan != "frog" else -0.55)
	var ex = hr.x * 0.42
	if plan == "frog":   # bulging eyes on top of the head
		for side in [-1, 1]:
			shade(Vector2(hc.x + side * ex * 1.05, ey - 2.0), es * 2.0, es * 2.0, col)
	if m.has("cheeks"):
		var puff = 1.0 + (0.2 * float(pose.get("k", 0.0)) if str(pose.get("mood", "")) in ["happy", "pet"] else 0.0)
		for side in [-1, 1]:
			shade(hc + Vector2(side * hr.x * 0.72, hr.y * 0.45), hr.x * 0.42 * puff, hr.y * 0.4 * puff, belly)
	# muzzle and nose first, eyes over them
	match face:
		"snout", "muzzle":
			shade(hc + Vector2(0, hr.y * 0.42), hr.x * 0.42, hr.y * 0.32, belly)
			oval(hc + Vector2(0, hr.y * 0.3), 2.4, 1.7, Color("#20141a"))
		"beak":
			poly([hc + Vector2(-4, hr.y * 0.25), hc + Vector2(4, hr.y * 0.25), hc + Vector2(0, hr.y * 0.25 + 6.0)], accent)
			poly([hc + Vector2(-4, hr.y * 0.25), hc + Vector2(4, hr.y * 0.25), hc + Vector2(0, hr.y * 0.25 + 1.6)], accent.lightened(0.35))
		"bill":
			shade(hc + Vector2(0, hr.y * 0.4), 7.0, 3.6, accent)
			oval(hc + Vector2(-2, hr.y * 0.32), 0.7, 0.5, Color("#20141a"))
			oval(hc + Vector2(2, hr.y * 0.32), 0.7, 0.5, Color("#20141a"))
		"trunk":
			var sw = 0.0 if still else sin(t * 2.0) * 0.2
			_push(hc + Vector2(0, hr.y * 0.25), sw)
			shade(hc + Vector2(0, hr.y * 0.55), 3.4, 7.0, col.darkened(0.08))
			_pop()
		"nose":
			oval(hc + Vector2(0, hr.y * 0.3), 1.8, 1.3, Color("#d06a7a") if plan != "bot" else Color(accent, 0.0))
		"flat":
			pass
	if plan == "bot":
		var glow = 0.75 + (0.0 if still else 0.25 * sin(t * 3.0))
		for side in [-1, 1]:
			var c = hc + Vector2(side * ex, ey - hc.y)
			if look == "open":
				oval(c, es * 1.2, es * 1.3, Color(iris, glow))
				oval(c + Vector2(-1, -1.2), es * 0.4, es * 0.4, Color(1, 1, 1, 0.9))
			else:
				eye(c, es * 0.8, iris, look)
				line(c + Vector2(-es, 0), c + Vector2(es, 0), Color(iris, 0.0), 0.1)
	elif _has(r, "marks", "cyclops"):
		eye(Vector2(hc.x, ey), es * 1.7, iris, look)
	else:
		for side in [-1, 1]:
			eye(Vector2(hc.x + side * ex, ey), es, iris, look)
	if m.has("monocle_eye"):
		arc(Vector2(hc.x + ex, ey), es * 2.0, 0, TAU, accent, 1.2)
	# blush (every pet has it)
	blush(hc + Vector2(-hr.x * 0.62, hr.y * 0.38), clamp(hr.x * 0.18, 2.2, 3.4), 0.45)
	blush(hc + Vector2(hr.x * 0.62, hr.y * 0.38), clamp(hr.x * 0.18, 2.2, 3.4), 0.45)
	if m.has("whiskers"):
		for side in [-1, 1]:
			line(hc + Vector2(side * hr.x * 0.32, hr.y * 0.38), hc + Vector2(side * hr.x * 1.0, hr.y * 0.28), Color(1, 1, 1, 0.45), 0.7)
			line(hc + Vector2(side * hr.x * 0.32, hr.y * 0.46), hc + Vector2(side * hr.x * 1.0, hr.y * 0.56), Color(1, 1, 1, 0.45), 0.7)
	var my = hc.y + hr.y * (0.55 if face in ["snout", "muzzle"] else 0.48)
	if face in ["beak", "trunk"]:
		return
	if face == "bill":
		my += 3.0
	var ink = Color("#2a1418") if plan != "bot" else Color(iris, 0.9)
	if yawn > 0.0 and ease_bump(yawn) > 0.2:
		oval(Vector2(hc.x, my + 1.0), 2.6 * ease_bump(yawn) + 0.6, 3.4 * ease_bump(yawn) + 0.4, Color("#3a1420"))
		return
	match mouth:
		"cat":
			arc(Vector2(hc.x - 1.6, my), 1.6, 0.1, PI - 0.1, ink, 1.0)
			arc(Vector2(hc.x + 1.6, my), 1.6, 0.1, PI - 0.1, ink, 1.0)
		"fang":
			arc(Vector2(hc.x, my - 1.0), 2.6, PI * 0.15, PI * 0.85, ink, 1.1)
			poly([Vector2(hc.x - 1.6, my + 0.6), Vector2(hc.x - 0.6, my + 0.6), Vector2(hc.x - 1.1, my + 2.4)], Color(1, 1, 1, 0.95))
		"open":
			oval(Vector2(hc.x, my + 0.6), 2.4, 1.8, Color("#4a1420"))
			oval(Vector2(hc.x, my + 1.4), 1.4, 0.8, Color("#e06a80"))
		"tongue":
			arc(Vector2(hc.x, my - 1.0), 2.4, PI * 0.15, PI * 0.85, ink, 1.1)
			oval(Vector2(hc.x + 0.6, my + 1.6), 1.3, 1.6, Color("#e86a80"))
		"none":
			pass
		_:
			arc(Vector2(hc.x, my - 1.0), 2.4, PI * 0.15, PI * 0.85, ink, 1.1)

# ---------- tails and wings ----------
static func _tail(r, a, pose):
	var kind = str(r.get("tail", "none"))
	if kind == "none":
		return
	var col = _c(r, "tail_col", _c(r, "col", "#a08060").to_html())
	var accent = _c(r, "accent", col.lightened(0.4).to_html())
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var happy = str(pose.get("mood", "")) == "happy"
	var wag_trick = str(r.get("trick", "")) == "wag"
	var sw = 0.0 if still else sin(t * (12.0 if happy or wag_trick else 1.8)) * (0.35 if happy or wag_trick else 0.14)
	var root = a["tail"]
	_push(root, sw - 0.2)
	match kind:
		"fluffy":
			poly([root + Vector2(-4, 2), root + Vector2(8, -12), root + Vector2(24, -26), root + Vector2(30, -16), root + Vector2(24, -2), root + Vector2(8, 6)], col.darkened(0.25))
			poly([root + Vector2(-1, 1), root + Vector2(9, -10), root + Vector2(23, -22), root + Vector2(26, -14), root + Vector2(20, -2), root + Vector2(8, 3)], col)
			poly([root + Vector2(24, -26), root + Vector2(30, -16), root + Vector2(27, -13), root + Vector2(21, -21)], accent)
		"thin":
			for j in range(6):
				var p = root + Vector2(j * 4.0, -sin(j * 0.7) * 6.0 - j * 1.5)
				oval(p, 1.6, 1.6, col.darkened(0.1))
		"curl":
			arc(root + Vector2(9, -6), 6.0, -PI * 0.5, PI * 1.2, col.darkened(0.1), 2.6)
		"ringed":
			for j in range(5):
				var p = root + Vector2(4 + j * 4.5, -4 - j * 4.0)
				shade(p, 4.6, 4.2, col if j % 2 == 0 else col.darkened(0.55))
		"puff":
			shade(root + Vector2(4, -2), 6.0, 6.0, accent)
		"fin":
			poly([root, root + Vector2(16, -12), root + Vector2(14, 2), root + Vector2(18, 12)], Color(accent, 0.9))
		"spade":
			poly([root + Vector2(-2, 2), root + Vector2(16, -4), root + Vector2(18, 0), root + Vector2(0, 6)], col.darkened(0.2))
			poly([root + Vector2(14, -6), root + Vector2(26, -12), root + Vector2(22, 2)], accent)
		"fan":
			for j in range(5):
				var ang = -PI * 0.5 + (j - 2) * 0.32
				var tip = root + Vector2(cos(ang), sin(ang)) * 22.0
				poly([root + Vector2(-2, 0), tip + Vector2(-3, 0), tip + Vector2(3, 0), root + Vector2(2, 0)], col.darkened(0.15) if j % 2 == 0 else accent)
		"leaf":
			poly([root, root + Vector2(10, -10), root + Vector2(22, -10), root + Vector2(14, 0)], _c(r, "accent", "#6ab04a"))
			line(root, root + Vector2(20, -9), Color("#2a5a2a", 0.7), 0.8)
		"flame":
			var fl = 0.0 if still else sin(t * 9.0) * 2.0
			poly([root, root + Vector2(10, -6), root + Vector2(18 + fl, -22), root + Vector2(20, -6), root + Vector2(8, 4)], _c(r, "accent", "#ff8a3a"))
			poly([root + Vector2(6, -2), root + Vector2(16 + fl * 0.6, -14), root + Vector2(16, -3)], Color("#ffe080"))
		"bolt":
			poly([root, root + Vector2(10, -6), root + Vector2(8, -10), root + Vector2(20, -20), root + Vector2(14, -10), root + Vector2(16, -7), root + Vector2(4, 3)], accent)
		"stinger":
			for j in range(4):
				shade(root + Vector2(4 + j * 3.0, -4 - j * 6.0), 4.0 - j * 0.4, 3.6, col)
			poly([root + Vector2(14, -26), root + Vector2(20, -32), root + Vector2(16, -22)], accent)
		"stripe":
			poly([root + Vector2(-2, 2), root + Vector2(12, -18), root + Vector2(20, -22), root + Vector2(10, 4)], col)
			for j in range(3):
				line(root + Vector2(4 + j * 4, -4 - j * 6), root + Vector2(9 + j * 4, -2 - j * 6), col.darkened(0.55), 2.0)
	_pop()

static func _wings(r, a, pose, flick: float):
	var kind = str(r.get("wings", ""))
	if kind == "":
		return
	var col = _c(r, "wing_col", _c(r, "accent", "#c0d0ff").to_html())
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var happy = str(pose.get("mood", "")) == "happy"
	var beat = 0.0 if still else (sin(t * 18.0) * 0.45 * float(pose.get("k", 0.0)) if happy else sin(t * (6.0 if kind in ["fairy", "butterfly"] else 2.2)) * 0.14)
	beat += ease_bump(flick) * 0.3
	var y = float(a.get("wing_y", a["body"].y - a["br"].y * 0.35))
	var w = a["wing"]
	for side in [-1, 1]:
		var root = Vector2(50 + side * 10, y)
		_push(root, -side * (0.15 + beat))
		match kind:
			"feather":
				poly([root, root + Vector2(side * w, -14), root + Vector2(side * (w + 4), -4), root + Vector2(side * (w - 2), 6), root + Vector2(side * 8, 10)], col.darkened(0.25))
				poly([root + Vector2(side * 2, 1), root + Vector2(side * (w - 2), -11), root + Vector2(side * (w - 1), -2), root + Vector2(side * 8, 7)], col)
			"bat":
				poly([root, root + Vector2(side * w, -18), root + Vector2(side * (w - 4), -6), root + Vector2(side * (w + 2), 0), root + Vector2(side * (w - 6), 4), root + Vector2(side * 6, 10)], col.darkened(0.35))
				poly([root + Vector2(side * 3, 1), root + Vector2(side * (w - 3), -14), root + Vector2(side * (w - 6), -3), root + Vector2(side * 6, 7)], col.darkened(0.05))
			"leaf":
				poly([root, root + Vector2(side * w * 0.6, -16), root + Vector2(side * w, -12), root + Vector2(side * w * 0.7, 4)], col)
				line(root, root + Vector2(side * w * 0.85, -11), col.darkened(0.4), 0.9)
			"fairy":
				oval(root + Vector2(side * w * 0.55, -10), w * 0.5, 8.0, Color(col, 0.45), side * -0.5)
				oval(root + Vector2(side * w * 0.42, 4), w * 0.35, 5.5, Color(col, 0.4), side * 0.5)
				arc(root + Vector2(side * w * 0.55, -10), 5.0, 0, TAU, Color(1, 1, 1, 0.25), 0.6)
			"butterfly":
				shade(root + Vector2(side * w * 0.55, -10), w * 0.5, 10.0, col, side * -0.4)
				shade(root + Vector2(side * w * 0.42, 5), w * 0.32, 6.5, col.darkened(0.15), side * 0.4)
				oval(root + Vector2(side * w * 0.6, -11), 3.0, 3.0, _c(r, "belly", "#ffffff"))
		_pop()

# ---------- extras ----------
static func _extras_back(r, a, pose):
	var ex = r.get("extras", [])
	var accent = _c(r, "accent", "#ffd040")
	var col = _c(r, "col", "#a08060")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	if ex.has("cape"):
		var fl = 0.0 if still else sin(t * 2.0) * 2.0
		poly([Vector2(38, 54), Vector2(62, 54), Vector2(70 + fl, 88), Vector2(30 + fl * 0.5, 88)], accent.darkened(0.35))
	if ex.has("crystals"):
		for j in range(3):
			var c = a["body"] + Vector2((j - 1) * 10.0, -a["br"].y + 2.0 - abs(j - 1) * -3.0)
			poly([c + Vector2(-3, 4), c + Vector2(0, -10 - (2 - abs(j - 1)) * 3.0), c + Vector2(3, 4)], Color(accent, 0.9))
			poly([c + Vector2(-1, 2), c + Vector2(0, -7), c + Vector2(1, 2)], Color(1, 1, 1, 0.5))
	if ex.has("spikes"):
		for j in range(5):
			var ang = PI + PI * (j + 0.5) / 5.0
			var c = a["body"] + Vector2(cos(ang) * a["br"].x * 0.95, sin(ang) * a["br"].y * 0.95)
			var d = Vector2(cos(ang), sin(ang))
			poly([c + Vector2(-d.y, d.x) * 3.0, c + d * 8.0, c - Vector2(-d.y, d.x) * 3.0], accent.darkened(0.2))
	if ex.has("mane"):
		var hc = a["head"]
		for j in range(12):
			var ang = TAU * j / 12.0
			shade(hc + Vector2(cos(ang) * a["hr"].x * 1.05, sin(ang) * a["hr"].y * 1.05), 5.5, 5.5, accent)
	if ex.has("petals"):
		var hc = a["head"]
		for j in range(8):
			var ang = TAU * j / 8.0 + (0.0 if still else t * 0.2)
			oval(hc + Vector2(cos(ang), sin(ang)) * (a["hr"].x + 3.0), 5.0, 3.2, accent, ang)
	if ex.has("lantern"):
		var sw = 0.0 if still else sin(t * 1.5) * 0.12
		_push(Vector2(78, 50), sw)
		line(Vector2(66, 70), Vector2(78, 50), Color("#3a2a20"), 1.4)
		line(Vector2(78, 50), Vector2(78, 60), Color("#3a2a20"), 1.0)
		rrect(Vector2(78, 66), Vector2(8, 10), 2.0, Color("#3a2a20"))
		oval(Vector2(78, 66), 3.2, 4.0, Color(accent, 0.75 + (0.0 if still else 0.2 * sin(t * 4.0))))
		for i in range(3):
			oval(Vector2(78, 66), 8.0 - i * 2.0, 8.0 - i * 2.0, Color(accent, 0.06))
		_pop()

static func _extras_front(r, a, pose):
	var ex = r.get("extras", [])
	var accent = _c(r, "accent", "#ffd040")
	var t = float(pose.get("t", 0.0))
	var still = pose.get("still", false)
	var hc = a["head"]
	var hr = a["hr"]
	var top = hc + Vector2(0, -hr.y)
	var neck = hc + Vector2(0, hr.y * 0.92)
	var hat_col = _c(r, "hat", accent.to_html())
	if ex.has("fluff"):
		for side in [-1, 1]:
			for j in range(3):
				poly([hc + Vector2(side * hr.x * 0.8, hr.y * (0.1 + j * 0.2)), hc + Vector2(side * (hr.x + 5.0), hr.y * (0.2 + j * 0.22)), hc + Vector2(side * hr.x * 0.8, hr.y * (0.3 + j * 0.2))], _c(r, "belly", "#f0e6d0"))
	if ex.has("scarf"):
		oval(neck, hr.x * 0.95, 4.0, hat_col.darkened(0.3))
		oval(neck + Vector2(0, -0.8), hr.x * 0.9, 3.0, hat_col)
		var fl = 0.0 if still else sin(t * 5.0) * 2.0
		poly([neck + Vector2(hr.x * 0.5, 0), neck + Vector2(hr.x * 0.95, 2 + fl), neck + Vector2(hr.x * 0.85, 10 + fl), neck + Vector2(hr.x * 0.5, 5)], hat_col.darkened(0.1))
	if ex.has("collar") or ex.has("bell"):
		oval(neck, hr.x * 0.8, 2.6, _c(r, "collar", "#b0303a"))
		if ex.has("bell"):
			shade(neck + Vector2(0, 3.0), 2.8, 2.8, Color("#e8c050"))
			oval(neck + Vector2(0, 4.4), 0.8, 0.6, Color("#5a4010"))
	if ex.has("pearl"):
		for j in range(7):
			oval(neck + Vector2((j - 3) * hr.x * 0.24, abs(j - 3) * -0.7), 1.6, 1.6, Color("#f4f0ff"))
	if ex.has("bow"):
		var c = top + Vector2(hr.x * 0.5, hr.y * 0.3)
		poly([c, c + Vector2(-6, -4), c + Vector2(-6, 4)], hat_col)
		poly([c, c + Vector2(6, -4), c + Vector2(6, 4)], hat_col)
		oval(c, 1.8, 1.8, hat_col.darkened(0.25))
	if ex.has("flower"):
		var c = top + Vector2(-hr.x * 0.5, hr.y * 0.32)
		for j in range(5):
			var ang = TAU * j / 5.0
			oval(c + Vector2(cos(ang), sin(ang)) * 2.8, 2.4, 2.4, hat_col)
		oval(c, 1.6, 1.6, Color("#ffe060"))
	if ex.has("crown"):
		var c = top + Vector2(0, 3.0)
		poly([c + Vector2(-8, 0), c + Vector2(-8, -7), c + Vector2(-4, -3), c + Vector2(0, -9), c + Vector2(4, -3), c + Vector2(8, -7), c + Vector2(8, 0)], Color("#e8c050"))
		oval(c + Vector2(0, -2.5), 1.4, 1.4, Color("#e04a6a"))
	if ex.has("halo"):
		var hy = top.y - 6.0 + (0.0 if still else sin(t * 2.0) * 1.0)
		_ci_ring(Vector2(hc.x, hy), 9.0, 2.6, Color("#fff0b0"))
	if ex.has("tophat"):
		var c = top + Vector2(0, 2.0)
		rrect(c + Vector2(0, -1), Vector2(18, 3), 1.0, hat_col.darkened(0.3))
		rrect(c + Vector2(0, -8), Vector2(11, 12), 1.5, hat_col.darkened(0.3))
		rrect(c + Vector2(0, -4.5), Vector2(11, 2), 0.5, accent.lightened(0.2))
	if ex.has("witch"):
		var c = top + Vector2(0, 2.0)
		oval(c, 12.0, 3.0, hat_col.darkened(0.35))
		poly([c + Vector2(-7, 0), c + Vector2(4, -18 + (0.0 if still else sin(t * 1.5) * 1.0)), c + Vector2(7, 0)], hat_col.darkened(0.2))
		oval(c + Vector2(0, -1.5), 7.0, 1.4, accent.lightened(0.2))
	if ex.has("leafhat"):
		var c = top + Vector2(0, 3.0)
		poly([c + Vector2(-13, 2), c + Vector2(-2, -8), c + Vector2(13, 0), c + Vector2(0, 4)], Color("#4a8a3a"))
		line(c + Vector2(-11, 2), c + Vector2(11, 0), Color("#2a5a2a", 0.8), 0.9)
		line(c + Vector2(0, 0), c + Vector2(2, -10), Color("#5a3a20"), 1.2)
	if ex.has("mushcap"):
		var c = top + Vector2(0, 4.0)
		shade(c + Vector2(0, -3), 13.0, 7.0, hat_col)
		for p in [Vector2(-6, -5), Vector2(3, -7), Vector2(7, -3)]:
			oval(c + p, 1.6, 1.3, Color(1, 1, 1, 0.85))
	if ex.has("acorn"):
		var c = top + Vector2(0, 4.0)
		shade(c + Vector2(0, -3), 11.0, 6.0, Color("#7a5230"))
		for j in range(4):
			arc(c + Vector2(-6 + j * 4, -3), 2.0, PI, TAU, Color("#5a3a20"), 0.8)
		line(c + Vector2(0, -9), c + Vector2(2, -13), Color("#5a3a20"), 1.4)
	if ex.has("goggles"):
		var y = hc.y - hr.y * 0.55
		line(Vector2(hc.x - hr.x, y), Vector2(hc.x + hr.x, y), Color("#3a2a20"), 1.8)
		for side in [-1, 1]:
			oval(Vector2(hc.x + side * 5.0, y), 4.0, 3.6, Color("#c89a40"))
			oval(Vector2(hc.x + side * 5.0, y), 2.8, 2.5, Color(accent, 0.8))
	if ex.has("glasses"):
		for side in [-1, 1]:
			arc(Vector2(hc.x + side * hr.x * 0.42, hc.y), 4.6, 0, TAU, Color("#2a1a14"), 1.0)
		line(Vector2(hc.x - hr.x * 0.15, hc.y - 0.5), Vector2(hc.x + hr.x * 0.15, hc.y - 0.5), Color("#2a1a14"), 0.9)
	if ex.has("monocle"):
		arc(Vector2(hc.x + hr.x * 0.42, hc.y), 4.8, 0, TAU, Color("#e8c050"), 1.1)
		line(Vector2(hc.x + hr.x * 0.42 + 3.4, hc.y + 3.4), Vector2(hc.x + hr.x * 0.6, hc.y + hr.y * 1.2), Color("#e8c050", 0.7), 0.6)
	if ex.has("sprout"):
		var sw = 0.0 if still else sin(t * 2.0) * 0.15
		_push(top + Vector2(0, 2), sw)
		line(top + Vector2(0, 2), top + Vector2(0, -6), Color("#4a8a3a"), 1.4)
		oval(top + Vector2(-3.5, -7), 4.0, 2.2, Color("#6ab04a"), 0.4)
		oval(top + Vector2(3.5, -7), 4.0, 2.2, Color("#6ab04a"), -0.4)
		_pop()
	if ex.has("cream"):
		var c = top + Vector2(0, 5.0)
		shade(c, hr.x * 0.7, 5.0, Color("#fff8ec"))
		for j in range(3):
			oval(c + Vector2((j - 1) * hr.x * 0.45, 4.0 + (j % 2) * 2.0), 2.2, 3.4, Color("#fff8ec"))
		shade(c + Vector2(0, -5.0), 2.6, 2.6, Color("#e04a5a"))
	if ex.has("candle"):
		var c = top + Vector2(0, 2.0)
		rrect(c + Vector2(0, -4), Vector2(5, 8), 1.0, Color("#f0e6d0"))
		var fl = 0.0 if still else sin(t * 9.0) * 0.8
		poly([c + Vector2(-1.6, -8), c + Vector2(fl, -14), c + Vector2(1.6, -8)], Color("#ffb040"))
		oval(c + Vector2(0, -12), 5.0, 5.0, Color("#ffd070", 0.12))
	if ex.has("star_wand"):
		var c = a["body"] + Vector2(a["br"].x * 0.55, -2.0)
		line(c + Vector2(0, 8), c + Vector2(6, -8), Color("#8a6a4a"), 1.4)
		_sparkle(c + Vector2(6, -10), 2.4 + (0.0 if still else 0.6 * sin(t * 4.0)), Color("#ffe890"))

static func _ci_ring(c: Vector2, rx: float, ry: float, col: Color):
	_ci.draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(1.0, ry / rx), 0.0, c))
	_ci.draw_arc(Vector2.ZERO, rx, 0, TAU, 24, Color(col, 0.9), 1.6, true)
	_ci.draw_arc(Vector2.ZERO, rx, 0, TAU, 24, Color(col, 0.25), 4.0, true)

# ---------- its idle trick ----------
static func _trick_fx(r, a, pose, trick: String, q: float):
	if q <= 0.0 or pose.get("still", false):
		return
	var accent = _c(r, "accent", "#ffd040")
	var hc = a["head"]
	var hr = a["hr"]
	var f = q
	match trick:
		"puff", "flame":
			for j in range(3):
				var g = clamp(f * 1.6 - j * 0.25, 0.0, 1.0)
				if g > 0.0 and g < 1.0:
					var c = hc + Vector2(j * 3.0, hr.y * 0.4 - g * 26.0)
					if trick == "flame":
						poly([c + Vector2(-3, 2), c + Vector2(0, -6 - g * 3.0), c + Vector2(3, 2)], Color(accent, 1.0 - g))
					else:
						oval(c, 3 + g * 5, 2 + g * 3, Color(accent, 0.55 * (1.0 - g)))
		"bubbles":
			for j in range(4):
				var g = clamp(f * 1.4 - j * 0.15, 0.0, 1.0)
				if g > 0.0 and g < 1.0:
					arc(hc + Vector2(-8 + j * 5 + sin(g * 6.0 + j) * 3.0, hr.y * 0.4 - g * 34.0), 2.0 + j * 0.5, 0, TAU, Color(accent.lightened(0.4), 1.0 - g), 1.0)
		"notes":
			for j in range(3):
				var g = clamp(f * 1.4 - j * 0.2, 0.0, 1.0)
				if g > 0.0 and g < 1.0:
					var c = hc + Vector2(10 + j * 6, -hr.y - g * 22.0 + sin(g * 8.0) * 2.0)
					oval(c, 2.0, 1.5, Color(accent, 1.0 - g), -0.4)
					line(c + Vector2(1.8, 0), c + Vector2(1.8, -6), Color(accent, 1.0 - g), 0.9)
		"leaves", "snow", "hearts", "sparkle", "zap":
			for j in range(5):
				var g = clamp(f * 1.3 - j * 0.12, 0.0, 1.0)
				if g <= 0.0 or g >= 1.0:
					continue
				var ang = TAU * j / 5.0 + f * 2.0
				var p = Vector2(50, 56) + Vector2(cos(ang) * (16 + g * 18), sin(ang) * (10 + g * 10) - g * 10)
				match trick:
					"leaves": oval(p, 3.0, 1.6, Color(accent, 1.0 - g), ang)
					"snow": _sparkle(p, 1.4, Color(1, 1, 1, 1.0 - g))
					"hearts": heart(p, 3.0, Color(accent.lerp(Color("#ff7fb0"), 0.5), 1.0 - g))
					"zap": line(p, p + Vector2(3, 5), Color(accent, 1.0 - g), 1.4)
					_: _sparkle(p, 1.8 * (1.0 - g) + 0.6, Color(accent.lightened(0.4), 1.0 - g))
		"juggle":
			for j in range(3):
				var ang = f * TAU * 2.0 + TAU * j / 3.0
				var p = hc + Vector2(cos(ang) * 10.0, -hr.y - 8.0 - abs(sin(ang)) * 10.0)
				shade(p, 2.6, 2.6, accent if j != 1 else accent.lerp(Color.WHITE, 0.4))
		"dig":
			for j in range(4):
				var g = clamp(f * 1.5 - j * 0.15, 0.0, 1.0)
				if g > 0.0 and g < 1.0:
					oval(Vector2(40 + j * 7, 92 - sin(g * PI) * 10.0), 2.0, 1.4, Color("#6a4a30", 1.0 - g))

# ---------- tier glow (epic and legendary pets shimmer) ----------
static func _flair_back(r, pose):
	var fl = str(r.get("flair", ""))
	if fl == "" or fl in ["snow", "petals", "bubbles", "embers", "stars"]:
		return
	var t = float(pose.get("t", 0.0))
	var aura = _c(r, "aura", "#ffffff")
	match fl:
		"aurora":
			for j in range(4):
				var y = 22 + j * 5 + (0.0 if pose.get("still", false) else sin(t * 0.8 + j) * 2.0)
				oval(Vector2(50, y), 34 - j * 4, 3.0, Color(aura.lerp(Color("#80ffd0"), j * 0.3), 0.12))
		"runes":
			for j in range(6):
				var ang = TAU * j / 6.0 + (0.0 if pose.get("still", false) else t * 0.4)
				var p = Vector2(50, 60) + Vector2(cos(ang) * 34.0, sin(ang) * 12.0)
				line(p + Vector2(-2, -3), p + Vector2(2, 3), Color(aura, 0.45), 1.0)
				line(p + Vector2(2, -3), p + Vector2(-1, 0), Color(aura, 0.45), 1.0)
		"motes":
			for i in range(4):
				oval(Vector2(50, 60), 40.0 - i * 6.0, 34.0 - i * 5.0, Color(aura, 0.025 + i * 0.01))

static func _flair_front(r, pose):
	var fl = str(r.get("flair", ""))
	if fl == "" or pose.get("still", false) and fl != "motes":
		return
	var t = float(pose.get("t", 0.0))
	var aura = _c(r, "aura", "#ffffff")
	var n = 4 if fl != "motes" else 3
	for j in range(n):
		var g = fmod(t * 0.3 + j / float(n), 1.0)
		match fl:
			"motes", "stars":
				var ang = (0.0 if pose.get("still", false) else t * 1.2) + TAU * j / float(n)
				var p = Vector2(50, 56) + Vector2(cos(ang) * 34.0, sin(ang) * 12.0)
				_sparkle(p, 1.3 + 0.4 * sin(t * 3.0 + j), Color(aura.lightened(0.4), 0.85 if sin(ang) > 0 else 0.4))
			"embers":
				var p = Vector2(26 + j * 16 + sin(t + j) * 4.0, 90 - g * 70.0)
				oval(p, 1.2, 1.2, Color("#ffa040", 1.0 - g))
			"snow":
				var p = Vector2(20 + j * 20 + sin(t * 0.7 + j) * 5.0, 10 + g * 80.0)
				_sparkle(p, 1.0, Color(1, 1, 1, 0.8 * (1.0 - g)))
			"petals":
				var p = Vector2(20 + j * 20 + sin(t + j) * 6.0, 10 + g * 80.0)
				oval(p, 2.4, 1.3, Color(aura, 0.9 * (1.0 - g)), t * 2.0 + j)
			"bubbles":
				var p = Vector2(22 + j * 18 + sin(t + j) * 3.0, 90 - g * 80.0)
				arc(p, 1.6 + j * 0.4, 0, TAU, Color(aura.lightened(0.4), 0.7 * (1.0 - g)), 0.8)
			"runes", "aurora":
				var p = Vector2(50, 50) + Vector2(cos(t + j * 2.0) * 30.0, sin(t * 1.3 + j) * 20.0)
				_sparkle(p, 1.0, Color(aura.lightened(0.5), 0.6))
