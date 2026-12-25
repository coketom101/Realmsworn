extends RefCounted
# Phone buzzes on the battle's impacts (game feel round 18, 2026-12-12): every screen shake in a battle (a heavy card
# landing, a big blow, a Nexus hit, a level-up, the finishing blow) also gives a short buzz, longer and stronger for a
# bigger shake. Before, the phone only buzzed when a long-press opened card details. Settings > Controls "Vibrate"
# turns both off; never on PC. Buzzes closer together than GAP_MS are one buzz, and none play while the board
# fast-forwards (a held move or the enemy hurrying the last move's after-touches).

static var on = false   # main.apply_settings: the vibrate setting on a phone
static var _last_ms = -100000
const GAP_MS = 90
const MIN_STRENGTH = 1.5   # the gentlest shakes (a small card settling) stay silent

# Milliseconds of buzz for a shake of `strength` pixels (2 = a light card, 11 = the heaviest landing, 18 = the
# finishing blow).
static func length_ms(strength: float) -> int:
	return clampi(int(round(8.0 + strength * 2.5)), 10, 55)

# How hard the motor runs (0-1; phones that can't set it ignore it).
static func amplitude(strength: float) -> float:
	return clampf(0.25 + strength / 20.0, 0.25, 1.0)

# Whether a shake at `now_ms` buzzes (pure: tests call it with their own clock).
static func due(strength: float, now_ms: int, last_ms: int, hurry: float) -> bool:
	return now_ms >= _busy_until and strength >= MIN_STRENGTH and hurry <= 1.0 and now_ms - last_ms >= GAP_MS

static func thump(strength: float, hurry := 1.0):
	if not on:
		return
	var now = Time.get_ticks_msec()
	if not due(strength, now, _last_ms, hurry):
		return
	_last_ms = now
	Input.vibrate_handheld(length_ms(strength), amplitude(strength))

# ---------- patterns (Thomas, 2026-12-22: a block, a crit, a level-up and a win each feel different) ----------
# [[ms from the start, ms of buzz, how hard 0-1], ...]. While one runs the plain thumps stay out of its way.
const PATTERNS = {
	"tap": [[0, 10, 0.25]],                                                            # a small unit's blow
	"solid": [[0, 18, 0.5]],
	"heavy": [[0, 45, 0.85], [72, 18, 0.4]],                                           # thud, and it settles
	"giant": [[0, 110, 1.0], [135, 60, 0.65], [220, 50, 0.4], [300, 40, 0.2]],         # it hits, and the ground rolls on
	"block": [[0, 14, 0.9], [44, 10, 0.45]],                                           # tk-tk: metal on metal
	"crit": [[0, 60, 1.0], [95, 22, 0.55]],                                            # THUD and its echo
	"chain": [[0, 12, 0.4], [70, 12, 0.6], [140, 16, 0.85]],                           # three quick steps up
	"level_up": [[0, 18, 0.3], [90, 24, 0.5], [180, 32, 0.75], [290, 90, 1.0]],        # a swell that breaks
	"blow": [[0, 20, 0.35], [130, 20, 0.45], [260, 24, 0.6], [390, 28, 0.75]],         # the final blow winding up
	"win": [[0, 120, 1.0], [220, 40, 0.7], [320, 40, 0.7], [420, 140, 0.9]],           # the Nexus goes, then ta-ta-taa
	"lose": [[0, 140, 0.8], [260, 110, 0.5], [500, 80, 0.3]],                          # three beats, each weaker
	"chest": [[0, 40, 0.9], [60, 60, 1.0], [200, 24, 0.4], [270, 24, 0.3]],            # the lid breaks, things spill
	"boss_crack": [[0, 55, 0.7], [90, 35, 0.35]],   # a final boss cracks, three times (drama/boss_fall.gd) ...
	"boss_fall": [[0, 260, 1.0], [300, 130, 0.65], [470, 90, 0.4], [610, 70, 0.2]],   # ... and all of it comes down
	"legendary": [[0, 30, 0.3], [160, 30, 0.45], [320, 30, 0.6], [480, 30, 0.8], [700, 130, 1.0]],
}
const RANK = {"tap": 0, "solid": 1, "chain": 1, "block": 1, "heavy": 2, "crit": 2, "giant": 3, "level_up": 3, "blow": 4, "win": 5, "lose": 5, "chest": 5, "legendary": 5, "boss_crack": 5, "boss_fall": 6}
const STRIKE_LANDS = 0.13   # BattleFx.LUNGE_IN: from a strike's start to its landing
static var _busy_until = -100000
static var _busy_rank = 0
static var played = []   # names of the last patterns (tests)

static func pattern_ms(name) -> int:
	var last = PATTERNS[name][-1]
	return int(last[0]) + int(last[1])

# The patterns a battle plan calls for: [[seconds, name], ...] (pure), at most one at a time: of two at once the stronger.
# A strike buzzes by its weight (blow_weight.gd). finisher_lands: how long a final blow winds up.
const BLOWS = ["tap", "solid", "heavy", "giant"]
static func of_plan(steps, finisher_lands := 0.0) -> Array:
	var out = []
	for s in steps:
		var at = float(s.get("at", 0.0))
		match str(s["anim"]):
			"clash": out.append([at, "block"])
			"lunge":
				if int(s.get("blow", -1)) >= 0:
					out.append([at + STRIKE_LANDS, BLOWS[int(s["blow"])]])
			"hit":
				if s.get("size", "") == "huge" and not s.has("blow"):
					out.append([at, "crit"])
			"chain": out.append([at, "chain"])
			"combo_run":   # each hit of a long chain buzzes harder, the last one hardest (combo_finish.gd)
				for b in s["beats"]:
					var k = float(b["power"])
					out.append([at + float(b["at"]), "giant" if k >= 1.0 else ("heavy" if k > 0.55 else ("solid" if k > 0.25 else "tap"))])
			"level_up": out.append([at, "level_up"])
			"finisher":
				var lands = finisher_lands if s.get("own", false) else 0.0
				if lands > 0.0:
					out.append([at, "blow"])
				out.append([at + lands, "win" if s.get("win", false) else "lose"])
	out.sort_custom(func(a, b): return a[0] < b[0] - 0.001 or (absf(a[0] - b[0]) <= 0.001 and int(RANK[a[1]]) < int(RANK[b[1]])))
	var one = []
	for b in out:
		if not one.is_empty() and absf(one[-1][0] - b[0]) <= 0.001:
			one[-1] = b
		else:
			one.append(b)
	return one

# Plays a pattern on `host`'s clock. One that is running gives way only to a stronger or equal one.
static func pattern(name: String, host):
	if not PATTERNS.has(name):
		return
	var now = Time.get_ticks_msec()
	if now < _busy_until and int(RANK[name]) < _busy_rank:
		return
	played.append(name)
	if played.size() > 20:
		played.pop_front()
	_busy_until = now + pattern_ms(name) + 30
	_busy_rank = int(RANK[name])
	if not on or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var mine = _busy_until
	for beat in PATTERNS[name]:
		host.get_tree().create_timer(beat[0] / 1000.0, true, false, true).timeout.connect(func():
			if _busy_until == mine:   # a stronger one has not taken over
				Input.vibrate_handheld(int(beat[1]), float(beat[2])))

# A plan's patterns, each when its moment comes (they go with the effects layer when the board moves on).
static func schedule(steps, layer, speed: float, finisher_lands := 0.0):
	if not on or not is_instance_valid(layer) or not layer.is_inside_tree():
		return
	for b in of_plan(steps, finisher_lands):
		var t = layer.create_tween()
		t.set_speed_scale(clamp(speed, 0.25, 8.0))
		t.tween_interval(max(0.001, b[0]))
		t.tween_callback(pattern.bind(b[1], layer))
