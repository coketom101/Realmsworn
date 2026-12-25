extends RefCounted
# What a card sounds like as it lands (2026-12-25, "Better card play"): on top of the thud its weight makes
# (card_weight.gd), every region lands in its own material: Frostmere cracks like ice, Cinderholt flares up, Saltspire
# splashes, Gearhaven ratchets home. The dearer the card, the deeper, longer and fuller. A spell lands where it hits.
# All made in code (no files): Sound builds "land:<region>:<weight 0-3>" once on a worker thread and keeps it.
#
# The region's own recorded or made accent ("theme:<region>") used to play when the card left the hand; for a unit or
# landmark it now comes in so that its loudest moment falls on the landing (PEAKS).
#   times(steps) is pure: battle_screen gives the steps "region" and "accent" (mark), schedule() plays them.
const Weight = preload("res://src/ui/card_weight.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const RATE = 22050
const PREFIX = "land:"
# region -> [material, pitch, a second material under it ("" for none)]. No two alike.
const REGIONS = {
	"crimson reach": ["blood", 1.0, ""], "iron dominion": ["steel", 1.0, ""], "frostmere": ["ice", 1.0, ""],
	"gearhaven": ["gears", 1.0, ""], "cinderholt": ["fire", 1.0, ""], "hollowfen": ["bog", 1.0, ""],
	"saltspire": ["sea", 1.0, ""], "starweald": ["stars", 1.0, ""], "thornwild": ["wood", 1.0, "leaves"],
	"gallowmere": ["light", 0.75, "steel"], "veilspire": ["ice", 1.4, "stars"], "cinderforge": ["steel", 0.75, "fire"],
	"thornhollow": ["leaves", 0.8, "bone"], "varrow marches": ["leaves", 1.1, "stone"], "mirelight fens": ["bog", 1.35, "stars"],
	"oakhallow": ["wood", 0.72, ""], "greywall": ["stone", 1.0, ""],
	"the starfall": ["stars", 0.7, "tech"], "the moonward isles": ["wood", 1.5, "sea"], "hikari academy": ["stars", 1.35, "leaves"],
	"the ashfall frontier": ["sand", 1.0, "coin"], "the gaslit veil": ["bone", 1.0, ""], "the gilded necropolis": ["sand", 0.7, "light"],
	"the drake clans": ["beast", 1.0, "fire"], "the hollow carnival": ["toy", 1.0, ""], "neon verge": ["tech", 1.3, ""],
	"the titanfall steppe": ["stone", 0.75, "leaves"], "the worldspine": ["stone", 0.6, "beast"], "the hellbreak": ["fire", 0.65, "void"],
	"the forgotten one": ["toy", 0.7, "wood"], "the void war": ["void", 1.0, "tech"],
	"reign of torment": ["blood", 0.7, "steel"], "order of the eternal light": ["light", 1.0, ""], "the final revelation": ["light", 1.35, "void"],
}
# A region the table does not know (a new set, a studio pack) takes the material of its painted element
# (vfx.json "regions", its spell sheet) at a pitch of its own.
const BY_SHEET = {"spell_fire_sheet": "fire", "spell_frost_sheet": "ice", "spell_blood_sheet": "blood", "spell_earth_sheet": "stone",
	"spell_time_sheet": "gears", "spell_poison_sheet": "bog", "spell_water_sheet": "sea", "spell_star_sheet": "stars",
	"spell_nature_sheet": "wood", "spell_holy_sheet": "light", "spell_wind_sheet": "leaves", "spell_sand_sheet": "sand",
	"spell_bone_sheet": "bone", "spell_arcane_sheet": "toy", "spell_void_sheet": "void", "spell_tech_sheet": "tech"}
const PLAIN = ["cloth", 1.0, ""]   # a card of no region: a plain, soft landing

# By weight: how long it rings, how deep, how loud (its loudest moment), how much of it flies about.
const LONG = [0.62, 0.8, 1.0, 1.3]
const DEEP = [1.16, 1.0, 0.86, 0.72]
const LOUD = [0.17, 0.23, 0.3, 0.38]
const BUSY = [0.6, 0.85, 1.15, 1.6]
const SECONDS = 0.62   # of a heavy (2) landing

const SAME = 0.09      # seconds within which the same landing is heard once
const MOST = 3         # landings heard in one move
const UNDER = -4.0     # decibels: how far a region's accent stays under the thud it now falls together with

static func has(name) -> bool:
	return str(name).begins_with(PREFIX)

static func name_of(region, weight) -> String:
	return "%s%s:%d" % [PREFIX, str(region).strip_edges().to_lower(), clampi(int(weight), 0, 3)]

# [material, pitch, second material] of a region.
static func make_of(region) -> Array:
	var key = str(region).strip_edges().to_lower()
	if key == "":
		return PLAIN
	if REGIONS.has(key):
		return REGIONS[key]
	var sig = Painted.region_signature(region)
	return [BY_SHEET.get(str(sig.get("spell", "")), "stone"), 0.7 + 0.1 * float(key.md5_text().substr(0, 4).hex_to_int() % 9), ""]

# ---------- when ----------

# Gives the plan's landings what they need: "region", a spell's "weight", and to the card just played its "accent"
# (the region's "theme:" sound, main.landing_accent = {"card", "side", "name"}). Returns true when that accent found
# its landing: the card's own, else the first of its side (a hand card's id can change as it reaches the table).
static func mark(steps, region_of: Callable, weight_of: Callable, accent := {}) -> bool:
	var land = null
	for st in steps:
		if not st.get("anim", "") in ["summon", "cast"] or str(st.get("card", "")) == "":
			continue
		st["region"] = str(region_of.call(st["card"]))
		if st["anim"] == "cast":
			st["weight"] = int(weight_of.call(st["card"]))
		elif not accent.is_empty() and st.get("fly", false) and int(st.get("side", 0)) == int(accent["side"]):
			if land == null or (str(st["card"]) == str(accent["card"]) and str(land["card"]) != str(accent["card"])):
				land = st
	if land != null:
		land["accent"] = str(accent["name"])
	return land != null

static func impact(st) -> float:
	return float(st.get("at", 0.0)) + Weight.impact_time(int(st.get("weight", 0)), st.get("slam", false))

# The first bolt a spell throws ({} when it throws none) out of the steps of a move.
static func first_shot(steps, cast) -> Dictionary:
	var from = float(cast["at"])
	var until = INF   # when the next spell is cast
	for st in steps:
		if st.get("anim", "") == "cast" and float(st["at"]) > from + 0.001:
			until = minf(until, float(st["at"]))
	var first = {}
	for st in steps:
		var a = str(st.get("anim", ""))
		if not a in ["bolt", "zap"] or int(st.get("side", 0)) != int(cast.get("side", 0)) or (a == "zap" and int(st.get("src", -1)) != -1):
			continue
		var at = float(st["at"])
		if at >= from - 0.001 and at < until and (first.is_empty() or at < float(first["at"])):
			first = st
	return first

# [[seconds, sound], ...]. peak: Callable(accent name) -> seconds into that sound to its loudest moment, in plan time.
static func times(steps, peak := Callable()) -> Array:
	var out = []
	var landings = 0
	var add = func(at, name):
		if out.any(func(o): return o[1] == name and absf(o[0] - at) < SAME):
			return false
		out.append([at, name])
		return true
	for st in steps:
		if st.get("anim", "") == "summon" and st.get("fly", false) and st.has("region"):
			var at = impact(st)
			if st.get("thud", false):
				add.call(at, Weight.sound_of(st.get("weight", 0)))
			if st.has("accent"):
				out.append([maxf(0.0, at - (float(peak.call(st["accent"])) if peak.is_valid() else 0.0)), st["accent"]])
			if landings < MOST and add.call(at, name_of(st["region"], st.get("weight", 0))):
				landings += 1
	for st in steps:
		if st.get("anim", "") != "cast" or not st.has("region") or landings >= MOST:
			continue
		var shot = first_shot(steps, st)
		if not shot.is_empty() and add.call(float(shot["at"]) + float(shot.get("flight", 0.2)), name_of(st["region"], int(st.get("weight", 1)))):
			landings += 1
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

static func schedule(steps, layer, sfx: Callable, speed := 1.0):
	if not sfx.is_valid() or not is_instance_valid(layer) or not layer.is_inside_tree():
		return
	var fast = clampf(speed, 0.25, 8.0)
	for e in times(steps, func(name): return peak_of(name) * fast):
		later(layer, float(e[0]), sfx.bind(e[1], 1.0, UNDER if str(e[1]).begins_with("theme:") else 0.0), fast)

static func later(layer, at: float, what: Callable, speed: float):
	var t = layer.create_tween()
	t.set_speed_scale(clampf(speed, 0.25, 8.0))
	t.tween_interval(maxf(0.001, at))
	t.tween_callback(what)

# Seconds into a region's recorded accent (assets/sfx/ai/theme_*.ogg) to its loudest moment, measured by
# `python tools/sfx/land_peaks.py` (tests check that every region with a recording is listed).
const PEAKS_FILE = "res://assets/sfx/land_peaks.json"
static var _peaks = null

static func peak_of(name) -> float:
	if _peaks == null:
		var data = JSON.parse_string(FileAccess.get_file_as_string(PEAKS_FILE)) if FileAccess.file_exists(PEAKS_FILE) else null
		_peaks = data if typeof(data) == TYPE_DICTIONARY else {}
	return float(_peaks.get(str(name).to_lower(), 0.05))

# ---------- the sounds ----------

static func bytes(name) -> PackedByteArray:
	var data = samples(name)
	var out = PackedByteArray()
	out.resize(data.size() * 2)
	for i in range(data.size()):
		out.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	return out

static func samples(name) -> PackedFloat32Array:
	var rest = str(name).trim_prefix(PREFIX)
	var w = clampi(int(rest.get_slice(":", rest.get_slice_count(":") - 1)), 0, 3)
	var region = rest.left(rest.rfind(":"))
	var made = make_of(region)
	var out = render(made[0], float(made[1]) * DEEP[w], w, name)
	if made[2] != "":
		var under = render(made[2], DEEP[w], w, str(name) + "+")
		for i in range(out.size()):
			out[i] += 0.55 * under[i]
	return level(out, LOUD[w])

# Every landing of one weight is as loud as the next: evened out by its loudest WINDOW (a crackle and a gong of the
# same height don't sound alike), with its peak kept under TOP x the loudness asked for.
const WINDOW = 0.05
const TOP = 1.5
const BODY = 0.42   # a sound's loudest window against a full wave's
static func level(data: PackedFloat32Array, to: float) -> PackedFloat32Array:
	var peak = 0.0
	var loud = 0.0
	var span = int(WINDOW * RATE)
	var sum = 0.0
	for i in range(data.size()):
		peak = maxf(peak, absf(data[i]))
		sum += data[i] * data[i]
		if i >= span:
			sum -= data[i - span] * data[i - span]
		loud = maxf(loud, sum)
	if peak > 0.0001:
		var k = minf(to * BODY / sqrt(maxf(loud, 0.000001) / span), to * TOP / peak)
		var tail = int(0.03 * RATE)
		for i in range(data.size()):
			data[i] *= k * minf(1.0, float(data.size() - 1 - i) / tail)   # (no click at the end)
	return data

# One material struck once, about 1 at its loudest. p: pitch, w: weight.
static func render(what: String, p: float, w: int, from) -> PackedFloat32Array:
	var c = Clip.new(SECONDS * LONG[w], hash(str(from)))
	var n = BUSY[w]
	match what:
		"ice":       # it cracks across, and splinters ring after it
			c.noise(0.0, 0.05, 3400 * p, 0.9, 1.0)
			c.noise(0.045, 0.03, 2600 * p, 0.8, 0.6)
			c.bits(int(16 * n), 0.02, 0.3, 0.012, 4200 * p, 0.7, 0.5)
			for i in range(int(5 * n)):
				c.ring(0.015 + 0.05 * i * c.rnd(0.7, 1.3), [2093.0, 2637.0, 3136.0, 3729.0, 2489.0][i % 5] * p, 0.16, 0.16, [1.0, 1.51, 2.63])
		"fire":      # it catches with a whoomp and crackles out
			c.noise(0.0, 0.2, 420 * p, 0.5, 1.0, 0.03, 150 * p)
			c.noise(0.03, 0.34, 1900 * p, 0.9, 0.22, 0.06, 700 * p)
			c.bits(int(26 * n), 0.05, 0.5, 0.006, 2600 * p, 0.6, 0.55)
		"blood":     # a wet heartbeat
			c.thump(0.0, 92 * p, 0.12, 1.0)
			c.thump(0.17, 70 * p, 0.16, 0.75)
			c.noise(0.0, 0.1, 520 * p, 0.6, 0.6, 0.01, 200 * p)
			c.slide(0.1, 180 * p, 60 * p, 0.3, 0.2)
		"steel":     # plate on plate, and the ring of it
			c.noise(0.0, 0.018, 3000, 0.9, 0.7)
			c.ring(0.0, 311 * p, 0.3, 0.5, [1.0, 2.76, 4.07, 5.4, 6.7])
			c.ring(0.055, 370 * p, 0.2, 0.3, [1.0, 2.6, 4.3, 5.9])
			c.bits(int(5 * n), 0.08, 0.2, 0.02, 3300 * p, 0.8, 0.25)
		"stone":     # a slab set down, gravel running off it
			c.thump(0.0, 74 * p, 0.14, 0.9)
			c.noise(0.0, 0.07, 700 * p, 0.7, 0.9)
			c.noise(0.02, 0.32, 260 * p, 0.6, 0.45, 0.02, 120 * p)
			c.bits(int(20 * n), 0.07, 0.42, 0.014, 1100 * p, 0.5, 0.5)
		"gears":     # it ratchets home, tooth by tooth, and lets off steam
			for i in range(3 + w):
				var at = 0.028 * i * (1.0 + 0.13 * i)
				c.noise(at, 0.01, 2300 * p, 0.8, 0.75)
				c.ring(at, (900 + 60 * i) * p, 0.035, 0.45, [1.0, 2.3])
			c.thump(0.028 * (3 + w), 130 * p, 0.07, 0.8)
			c.noise(0.16, 0.16, 5200, 0.8, 0.3, 0.05, 3200)
		"bog":       # it sinks in, and bubbles come up
			c.noise(0.0, 0.16, 380 * p, 0.5, 1.0, 0.02, 160 * p)
			c.slide(0.0, 210 * p, 80 * p, 0.14, 0.7)
			for i in range(int(6 * n)):
				var f = c.rnd(240, 620) * p
				c.slide(0.1 + 0.36 * LONG[w] * c.rnd(0.0, 1.0), f, f * 2.1, 0.05, 0.4)
		"sea":       # a wave slaps the boards and drains away
			c.noise(0.0, 0.06, 1500 * p, 0.8, 1.0, 0.004)
			c.noise(0.03, 0.42, 2400 * p, 0.9, 0.5, 0.07, 500 * p)
			for i in range(int(6 * n)):
				var f = c.rnd(800, 1900) * p
				c.slide(0.12 + 0.36 * LONG[w] * c.rnd(0.0, 1.0), f, f * 1.7, 0.025, 0.24)
		"stars":     # a handful of small bells thrown on glass
			for i in range(int(6 * n) + 1):
				c.ring(0.028 * i * c.rnd(0.8, 1.2), 880.0 * pow(2.0, [0, 7, 12, 16, 19, 24, 11, 4, 14, 21][i % 10] / 12.0) * p, 0.26, 0.42 / (1.0 + 0.16 * i), [1.0, 2.0, 3.01])
			c.noise(0.0, 0.2, 6000, 1.0, 0.1, 0.02)
		"wood":      # a trunk struck, creaking as it settles
			c.ring(0.0, 164 * p, 0.09, 0.9, [1.0, 2.42, 4.1])
			c.noise(0.0, 0.014, 1700 * p, 0.8, 0.7)
			c.creak(0.11, 118 * p, 0.26 * LONG[w], 0.34)
		"leaves":    # a gust through dry leaves
			c.noise(0.0, 0.26, 3000 * p, 0.9, 0.5, 0.05, 1500 * p)
			c.bits(int(34 * n), 0.0, 0.42, 0.009, 4400 * p, 0.9, 0.7)
		"light":     # a bell under a vault
			for f in [392.0, 587.33, 783.99, 987.77]:
				c.ring(0.0, f * p, 0.34, 0.34, [1.0, 2.0, 2.98])
			c.ring(0.05, 1567.98 * p, 0.22, 0.16, [1.0, 2.01])
			c.noise(0.0, 0.3, 5000, 1.0, 0.07, 0.06)
		"sand":      # it goes down in sand that keeps running
			c.thump(0.0, 96 * p, 0.09, 0.7)
			c.noise(0.0, 0.48, 3600 * p, 1.0, 0.65, 0.025, 1700 * p)
			c.bits(int(18 * n), 0.08, 0.5, 0.005, 5200 * p, 0.8, 0.3)
		"coin":      # a coin spun on a counter
			c.ring(0.02, 2217 * p, 0.12, 0.6, [1.0, 1.48, 2.7])
			for i in range(int(4 * n)):
				c.ring(0.13 + 0.055 * i / (1.0 + 0.12 * i), 1976 * p, 0.05, 0.36 / (1.0 + 0.3 * i), [1.0, 1.48])
		"bone":      # hollow knocks, a breath behind them
			for i in range(3 + int(w > 1)):
				c.ring(0.075 * i, [523.0, 415.0, 349.0, 277.0][i] * p, 0.045, 0.85 / (1.0 + 0.25 * i), [1.0, 1.83, 3.2])
				c.noise(0.075 * i, 0.008, 2400 * p, 0.7, 0.4)
			c.whistle(0.06, 940 * p, 0.4 * LONG[w], 0.13)
		"beast":     # something large breathes out under it
			c.growl(0.0, 88 * p, 0.42 * LONG[w], 1.0)
			c.noise(0.02, 0.3, 700 * p, 0.7, 0.4, 0.05, 260 * p)
		"toy":       # a music box dropped: its spring, and three notes of the tune
			c.slide(0.0, 260 * p, 520 * p, 0.07, 0.6)
			for i in range(3 + int(w > 1)):
				c.ring(0.05 + 0.075 * i, [1318.5, 1108.7, 1567.98, 1864.7][i] * p, 0.16, 0.5, [1.0, 2.0, 5.4])
			c.noise(0.0, 0.012, 2000, 0.8, 0.6)
		"tech":      # it locks in: two clean steps up and a discharge
			c.buzz(0.0, 220 * p, 0.06, 0.6)
			c.buzz(0.065, 330 * p, 0.09, 0.6)
			c.slide(0.0, 2400 * p, 300 * p, 0.09, 0.4)
			c.bits(int(12 * n), 0.1, 0.34, 0.006, 5200, 0.8, 0.4)
		"void":      # the air is drawn in, then a hole of a note
			c.noise(0.0, 0.1, 900 * p, 0.8, 0.5, 0.09)
			c.slide(0.08, 132 * p, 41 * p, 0.4, 1.0)
			c.ring(0.1, 174.6 * p, 0.3, 0.2, [1.0, 1.414, 2.83])
		_:           # "cloth": a soft landing
			c.noise(0.0, 0.09, 900 * p, 0.6, 1.0, 0.01, 400 * p)
	return level(c.out, 1.0)

# A clip that things are struck into. Every call adds one sound starting `at` seconds in.
class Clip extends RefCounted:
	var out = PackedFloat32Array()
	var rng = RandomNumberGenerator.new()

	func _init(seconds: float, from: int):
		out.resize(int(seconds * RATE))
		rng.seed = from

	func rnd(a, b) -> float:
		return rng.randf_range(a, b)

	func _span(at: float, seconds: float) -> Vector2i:
		var a = clampi(int(at * RATE), 0, out.size())
		return Vector2i(a, clampi(a + int(seconds * RATE), a, out.size()))

	# Partials (times of f) that die away, the high ones first; ring: seconds to about a third.
	func ring(at: float, f: float, fall: float, gain: float, partials: Array):
		var s = _span(at, fall * 5.0)
		for k in range(partials.size()):
			var step = TAU * f * float(partials[k]) / RATE
			if step > PI * 0.9:
				continue
			var amp = gain / (1.0 + 0.9 * k)
			var die = exp(-(1.0 + 0.7 * k) / (fall * RATE))
			var ph = 0.0
			for i in range(s.x, s.y):
				out[i] += sin(ph) * amp * minf(1.0, float(i - s.x) / 24.0)
				ph += step
				amp *= die

	# A low knock whose pitch drops as it dies.
	func thump(at: float, f: float, fall: float, gain: float):
		var s = _span(at, fall * 5.0)
		var ph = 0.0
		for i in range(s.x, s.y):
			var t = float(i - s.x) / RATE
			ph += TAU * f * (1.0 + 1.3 * exp(-t * 34.0)) / RATE
			out[i] += sin(ph) * exp(-t / fall) * gain * minf(1.0, t * 700.0)

	# A tone sliding from f0 to f1 over `seconds`.
	func slide(at: float, f0: float, f1: float, seconds: float, gain: float):
		var s = _span(at, seconds)
		var ph = 0.0
		for i in range(s.x, s.y):
			var u = float(i - s.x) / maxf(1.0, seconds * RATE)
			ph += TAU * f0 * pow(f1 / f0, u) / RATE
			out[i] += sin(ph) * gain * pow(1.0 - u, 1.4) * minf(1.0, u * 18.0)

	# Filtered noise round `f` Hz (wide: 0 narrow - 1 open), sliding to f_end; fall: seconds to about a third.
	func noise(at: float, fall: float, f: float, wide: float, gain: float, rise := 0.001, f_end := -1.0):
		var s = _span(at, rise + fall * 4.0)
		var low = 0.0
		var band = 0.0
		var damp = lerpf(0.35, 1.5, wide)
		gain *= clampf(sqrt(900.0 / f), 0.4, 1.6)   # high noise carries more: as loud as low noise
		for i in range(s.x, s.y):
			var t = float(i - s.x) / RATE
			var now = f if f_end < 0.0 else lerpf(f_end, f, exp(-t / fall))
			var k = 2.0 * sin(PI * minf(now, RATE * 0.16) / RATE)
			var high = rng.randf_range(-1.0, 1.0) - low - damp * band
			band += k * high
			low += k * band
			out[i] += band * gain * 1.5 * minf(1.0, t / rise) * exp(-maxf(0.0, t - rise) / fall)

	# n small knocks scattered over from-to (seconds), more of them early on.
	func bits(n: int, from: float, to: float, fall: float, f: float, wide: float, gain: float):
		for i in range(n):
			var u = rng.randf()
			noise(lerpf(from, to, u * u), fall, f * rnd(0.6, 1.35), wide, gain * rnd(0.35, 1.0) * (1.0 - 0.6 * u))

	func creak(at: float, f: float, seconds: float, gain: float):
		var s = _span(at, seconds)
		var ph = 0.0
		for i in range(s.x, s.y):
			var u = float(i - s.x) / maxf(1.0, seconds * RATE)
			ph += f * (1.0 + 0.35 * sin(u * 5.0) + 0.05 * rng.randf()) / RATE
			out[i] += (pow(1.0 - fmod(ph, 1.0), 6.0) - 0.14) * gain * sin(PI * minf(1.0, u * 1.02))

	func whistle(at: float, f: float, seconds: float, gain: float):
		var s = _span(at, seconds)
		var ph = 0.0
		for i in range(s.x, s.y):
			var u = float(i - s.x) / maxf(1.0, seconds * RATE)
			ph += TAU * f * (1.0 + 0.04 * sin(u * 9.0) - 0.12 * u) / RATE
			out[i] += (sin(ph) + 0.35 * rng.randf_range(-1.0, 1.0)) * gain * sin(PI * minf(1.0, u))

	func growl(at: float, f: float, seconds: float, gain: float):
		var s = _span(at, seconds)
		var ph = 0.0
		for i in range(s.x, s.y):
			var u = float(i - s.x) / maxf(1.0, seconds * RATE)
			ph += TAU * f * (1.15 - 0.35 * u + 0.03 * rng.randf()) / RATE
			var flap = 0.55 + 0.45 * sin(TAU * 27.0 * float(i - s.x) / RATE)
			out[i] += (sin(ph) + 0.6 * sin(ph * 2.0) + 0.4 * sin(ph * 3.0) + 0.25 * sin(ph * 5.0)) * 0.5 * flap * gain * sin(PI * pow(minf(1.0, u), 0.5))

	func buzz(at: float, f: float, seconds: float, gain: float):
		var s = _span(at, seconds)
		for i in range(s.x, s.y):
			var t = float(i - s.x) / RATE
			var v = 0.0
			for h in [1, 3, 5, 7]:
				v += sin(TAU * f * h * t) / h
			out[i] += v * gain * minf(1.0, t * 900.0) * minf(1.0, (seconds - t) * 160.0)
