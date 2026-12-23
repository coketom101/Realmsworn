extends RefCounted
# What a battle's mission (src/engine/mission.gd) looks like while you fight: one strip with the mission's name, how far
# it is and a small drawn scene of it (a line of posts to hold, a caravan on its road, the ritual's candles, the gate's
# planks), and the moments it moves, is done or fails. All drawn in code. It sits in the battle's top bar, upright in
# the free band over the enemy's hand (BattleScreen._mission_strip); a hover or a tap shows the whole rule.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Mission = preload("res://src/engine/mission.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const COLOURS = {"hold": Color("#8fc7ff"), "escort": Color("#ffcf7a"), "ritual": Color("#d99bff"), "gate": Color("#ffab6b")}
const FAIL = Color("#ff7a6a")
const DONE = Color("#ffe08a")
const BAR = Vector2(452, 40)          # in the top bar: the most it takes, and the least (its scene goes first)
const BAR_LEAST = 178.0
const TALL = 62.0                     # upright, on a row of its own

static func colour(kind) -> Color:
	return COLOURS.get(str(kind), DONE)

# The strip's second line.
static func status(game) -> String:
	var m = game.mission
	if m["state"] != "open":
		return str(m.get("won" if m["state"] == "won" else "lost", ""))
	var left = "" if int(m.get("rounds", 0)) <= 0 else ", last round!" if game.round_num >= int(m["rounds"]) else ", round %d of %d" % [max(1, game.round_num), int(m["rounds"])]
	match str(m["kind"]):
		"hold":
			return "Last round!" if game.round_num >= int(m["goal"]) else "Round %d of %d" % [max(1, game.round_num), int(m["goal"])]
		"escort":
			return "%d of %d steps, %d health" % [int(m["count"]), int(m["goal"]), int(m["hp"])]
		"ritual":
			return "%d of %d candles%s" % [int(m["count"]), int(m["goal"]), left]
	return "%d of %d planks%s" % [int(m["count"]), int(m["goal"]), left]

# The whole rule, for the hover panel.
static func words(game) -> String:
	var m = game.mission
	var out = "Mission: %s\n%s\n%s." % [str(m.get("name", "")), Mission.words(m), status(game)]
	if m["state"] == "lost":
		out += "\nThe battle goes on: only their Nexus wins it now."
	return out

static func make(game, tall: bool) -> Control:
	var s = Strip.new().setup(game, tall)
	s.line = status(game)
	s.tint = colour(s.kind)
	return s

# The scene alone, as the battle begins (the map's battle preview).
static func sample(m) -> Control:
	var s = Strip.new()
	s.name = "MissionScene"
	s.read(m)
	s.tint = colour(s.kind)
	s.custom_minimum_size.y = 46.0
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

class Strip extends Control:
	var kind = "hold"
	var title = ""
	var line = ""
	var tint = DONE
	var state = "open"
	var count = 0
	var goal = 1
	var health = 1.0
	var urgent = false
	var marks = []        # hold: the rounds reinforcements come in
	var tall = false

	func setup(game, over: bool):
		name = "MissionStrip"
		read(game.mission)
		title = str(game.mission.get("name", "")).to_upper()
		var last = Mission.last_round(game)
		urgent = last > 0 and game.round_num >= last and kind != "hold"
		tall = over
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_HELP
		return self
	func read(m):
		kind = str(m["kind"])
		state = str(m.get("state", "open"))
		count = int(m.get("count", 0))
		goal = max(1, int(m["goal"]))
		health = float(m.get("hp", 1)) / max(1.0, float(m.get("max_hp", 1)))
		if kind == "hold" and int(m.get("wave_every", 0)) > 0 and not m.get("waves", []).is_empty():
			for r in range(max(1, int(m.get("wave_from", 2))), goal + 1):
				if (r - int(m["wave_from"])) % int(m["wave_every"]) == 0:
					marks.append(r)

	# Where the scene is drawn, right of the words (under them on the tall strip, where the row is as wide as the page).
	func stage() -> Rect2:
		var x = 14.0 + (_words_w() + 12.0 if title != "" else 0.0)
		return Rect2(x, 3.0, max(0.0, size.x - x - 14.0), size.y - 6.0)
	func _words_w() -> float:
		var f = _font(700)
		var g = _font(500)
		return max(f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _big()).x, g.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _small()).x)
	func _font(w):
		var f = UITheme.ui_font(w, 1)
		return f if f != null else ThemeDB.fallback_font
	func _big() -> int:
		return 17 if tall else 13
	func _small() -> int:
		return 15 if tall else 12

	# The place of step i (0-based) in the scene, in the strip's own space.
	func spot(i: int) -> Vector2:
		var r = stage()
		return Vector2(r.position.x + r.size.x * (float(clampi(i, 0, goal - 1)) + 0.5) / goal, r.get_center().y)
	# Where a blow at the caravan, or the latest step, lands on the screen.
	func aim() -> Vector2:
		return get_global_transform() * (spot(count if kind == "escort" else count - 1) if stage().size.x > 60.0 else size / 2.0)

	func _draw():
		var c = tint if state == "open" else DONE if state == "won" else FAIL
		draw_style_box(UITheme.box(Color(0.014, 0.02, 0.06, 0.92), Color(c, 0.8 if urgent or state == "won" else 0.45), 2 if urgent else 1, 9), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(0, 8, 3, size.y - 16), c)
		var mid = size.y / 2.0
		draw_string(_font(700), Vector2(14, mid - 2), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, _big(), c.lightened(0.1))
		draw_string(_font(500), Vector2(14, mid + _small()), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, _small(), FAIL.lightened(0.2) if urgent or state == "lost" else Color(0.86, 0.88, 0.96))
		var r = stage()
		if r.size.x <= 60.0:
			return
		var fade = 0.35 if state == "lost" else 1.0
		match kind:
			"hold":
				_draw_line(r, c, fade)
			"escort":
				_draw_road(r, c, fade)
			"ritual":
				_draw_candles(r, c, fade)
			"gate":
				_draw_gate(r, c, fade)

	# Hold the line: a palisade of posts, one a round; the held ones stand lit, a red pennant marks reinforcements.
	func _draw_line(r: Rect2, c: Color, fade: float):
		var low = r.end.y - 4.0
		var step = r.size.x / goal
		draw_line(Vector2(r.position.x, low), Vector2(r.end.x, low), Color(c, 0.35 * fade), 2.0)
		for i in range(goal):
			var x = spot(i).x
			var held = i < count
			var now = i == count and state == "open"
			var col = Color(c if held else c.lightened(0.35) if now else Color(0.36, 0.4, 0.56), fade)
			var h = r.size.y - 12.0
			var w = min(13.0, step * 0.34)
			var top = low - h
			# a sharpened stake each side of a shield
			for k in [-1, 1]:
				var sx = x + k * w * 0.8
				draw_colored_polygon(PackedVector2Array([Vector2(sx - 2, low), Vector2(sx - 2, top + 9), Vector2(sx, top + 4), Vector2(sx + 2, top + 9), Vector2(sx + 2, low)]), Color(col.darkened(0.45), fade))
			var pts = PackedVector2Array([Vector2(x - w * 0.62, top + 5), Vector2(x + w * 0.62, top + 5), Vector2(x + w * 0.62, top + h * 0.55), Vector2(x, low - 3), Vector2(x - w * 0.62, top + h * 0.55)])
			if held or now:
				draw_colored_polygon(pts, Color(col, (1.0 if held else 0.25) * fade))
			var edge = pts.duplicate()
			edge.append(pts[0])
			draw_polyline(edge, col, 1.5, true)
			if marks.has(i + 1) and not held:
				var fx = x + w * 1.25
				draw_line(Vector2(fx, top), Vector2(fx, low), Color(FAIL.darkened(0.3), fade), 1.5)
				draw_colored_polygon(PackedVector2Array([Vector2(fx, top), Vector2(fx + 8, top + 3.5), Vector2(fx, top + 7)]), Color(FAIL, fade))

	# Escort: a dotted road to a flag, the wagon on it with its health above.
	func _draw_road(r: Rect2, c: Color, fade: float):
		var low = r.end.y - 6.0
		var step = r.size.x / goal
		var here = spot(count) if count < goal else Vector2(r.end.x - 8, 0)
		draw_line(Vector2(r.position.x, low), Vector2(r.end.x - 6, low), Color(0.36, 0.4, 0.56, fade), 3.0)
		draw_line(Vector2(r.position.x, low), Vector2(here.x, low), Color(c, fade), 3.0)
		for i in range(goal):
			draw_circle(Vector2(spot(i).x, low), 3.0, Color(c if i <= count else Color(0.5, 0.55, 0.72), fade))
		var fx = r.end.x - 4.0
		draw_line(Vector2(fx, low), Vector2(fx, r.position.y + 1), Color(0.9, 0.88, 0.8, fade), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(fx, r.position.y + 1), Vector2(fx - 12, r.position.y + 6), Vector2(fx, r.position.y + 11)]), Color(DONE, fade))
		if state == "lost":   # the wreck: a wheel and the tilted bed
			draw_line(Vector2(here.x - 9, low - 2), Vector2(here.x + 8, low - 9), Color(0.45, 0.3, 0.2), 4.0)
			draw_arc(Vector2(here.x + 11, low - 3), 4.0, 0, TAU, 14, Color(0.6, 0.45, 0.3), 2.0)
			return
		var s = min(1.25 if tall else 0.92, step / 26.0 + 0.35)
		var at = Vector2(here.x, low - 3.5 * s)
		# canvas cover, bed, wheels
		var cover = PackedVector2Array()
		for i in range(9):
			var a = PI + PI * i / 8.0
			cover.append(at + Vector2(cos(a) * 11.0, sin(a) * 11.0 - 6.0) * s)
		draw_colored_polygon(cover, Color(0.93, 0.88, 0.76))
		for k in [-4.0, 4.0]:
			draw_line(at + Vector2(k, -16) * s, at + Vector2(k, -6) * s, Color(0.7, 0.62, 0.48), 1.2)
		draw_rect(Rect2(at + Vector2(-12, -7) * s, Vector2(24, 5) * s), Color(0.55, 0.35, 0.2))
		for k in [-7.0, 7.0]:
			draw_circle(at + Vector2(k, 0) * s, 4.0 * s, Color(0.24, 0.15, 0.1))
			draw_arc(at + Vector2(k, 0) * s, 4.0 * s, 0, TAU, 14, Color(0.78, 0.6, 0.38), 1.4)
		# its health: a small bar over the road, green to red
		var hw = 30.0 * s
		var bar = Rect2(at.x - hw / 2.0, max(r.position.y - 1.0, at.y - 23.0 * s), hw, 3.5)
		draw_rect(bar.grow(1.0), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(health, 0.0, 1.0), bar.size.y)), Color("#ff6a5a").lerp(Color("#7be08a"), clampf(health, 0.0, 1.0)))

	# Ritual: a row of candles; the ones put out stand grey with a thread of smoke.
	func _draw_candles(r: Rect2, c: Color, fade: float):
		var low = r.end.y - 3.0
		draw_line(Vector2(r.position.x, low), Vector2(r.end.x, low), Color(c, 0.35 * fade), 2.0)
		var w = min(9.0, r.size.x / goal * 0.42)
		for i in range(goal):
			var x = spot(i).x
			var out = i < count
			var h = (r.size.y - 13.0) * (0.72 + 0.14 * float((i * 5) % 3))
			var top = low - h
			draw_rect(Rect2(x - w / 2.0, top, w, h), Color(Color(0.34, 0.33, 0.42) if out else Color(0.86, 0.8, 0.9), 1.0))
			draw_rect(Rect2(x - w / 2.0, top, w * 0.35, h), Color(1, 1, 1, 0.05 if out else 0.3))
			if out:
				draw_polyline(PackedVector2Array([Vector2(x, top), Vector2(x + 2.5, top - 4), Vector2(x - 2, top - 8), Vector2(x + 1.5, top - 12)]), Color(0.75, 0.75, 0.85, 0.5), 1.3, true)
				continue
			var hot = FAIL if state == "lost" else c
			draw_circle(Vector2(x, top - 5), 8.0, Color(hot, 0.22))
			draw_colored_polygon(PackedVector2Array([Vector2(x, top - 12), Vector2(x + 3.6, top - 4.5), Vector2(x, top - 0.5), Vector2(x - 3.6, top - 4.5)]), hot.lightened(0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(x, top - 8), Vector2(x + 1.7, top - 4), Vector2(x, top - 1.5), Vector2(x - 1.7, top - 4)]), Color(1, 0.98, 0.9))

	# Gate: planks between two iron bands; broken ones leave a dark gap and splinters.
	func _draw_gate(r: Rect2, c: Color, fade: float):
		var top = r.position.y + 2.0
		var low = r.end.y - 2.0
		draw_rect(Rect2(r.position.x - 3, top, r.size.x + 6, low - top), Color(0.02, 0.02, 0.05, 0.9))
		var step = r.size.x / goal
		var w = max(3.0, step - 3.0)
		for i in range(goal):
			var x = spot(i).x - w / 2.0
			var wood = Color(0.5, 0.33, 0.2).lightened(0.05 * float((i * 7) % 3))
			if i >= count:
				draw_rect(Rect2(x, top, w, low - top), Color(wood, 0.4 + 0.6 * fade))
				draw_line(Vector2(x + 1, top), Vector2(x + 1, low), Color(1, 0.85, 0.6, 0.35), 1.2)
				continue
			for k in [0, 1]:   # the stumps
				var y0 = top if k == 0 else low
				var d = 1.0 if k == 0 else -1.0
				draw_colored_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x + w, y0), Vector2(x + w, y0 + d * 5), Vector2(x + w * 0.6, y0 + d * 2.5), Vector2(x + w * 0.3, y0 + d * 7)]), wood.darkened(0.45))
		for k in [0.3, 0.72]:
			var y = lerp(top, low, k)
			var from = spot(count).x - step / 2.0 if count < goal else r.end.x
			draw_line(Vector2(from, y), Vector2(r.end.x, y), Color(0.72, 0.74, 0.82, fade), 3.0)
			for i in range(count, goal):
				draw_circle(Vector2(spot(i).x, y), 1.6, Color(0.16, 0.17, 0.24))

# ---------- the moments ----------
# The steps a mission adds to a battle's animation plan, after what caused them has landed.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var last = 0.0
	var hits = []        # when the strikes on the caravan land
	for st in out:
		if st["anim"] == "lunge" and st.get("caravan", false):
			hits.append(float(st["at"]) + 0.12)
	var deaths = out.filter(func(st): return st["anim"] == "death" and int(st.get("side", 0)) == Mission.FOE).map(func(st): return float(st["at"]) + 0.15)
	var blows = out.filter(func(st): return st["anim"] == "nexus_hit" and int(st.get("side", 0)) == Mission.FOE).map(func(st): return float(st["at"]) + 0.05)
	for e in events:
		if str(e.get("t", "")) != "mission":
			continue
		var how = str(e["how"])
		var queue = hits if how == "hit" else deaths if e["kind"] == "ritual" and how == "step" else blows if e["kind"] == "gate" and how == "step" else []
		var at = float(queue.pop_front()) if not queue.is_empty() else last + (0.12 if how in ["hit", "step"] else 0.3)
		if how in ["wave", "beast"]:
			at = 0.35
		at = max(at, last if how in ["won", "lost"] else 0.0)
		last = max(last, at)
		more.append({"anim": "mission_" + how, "at": at, "kind": str(e["kind"]), "count": int(e["count"]), "goal": int(e["goal"]), "n": int(e.get("n", 0)),
			"hp": int(e["hp"]), "max_hp": int(e["max_hp"]), "uid": int(e.get("uid", -1)), "card": str(e.get("card", "")), "full": full})
	return out + more

# The strip was rebuilt with what is true now: until a step lands it shows how things stood before it.
static func hold(strip, plan: Array):
	if not is_instance_valid(strip):
		return
	var first = true
	for s in plan:
		if s["anim"] == "mission_step" and first:
			strip.count = int(s["count"]) - int(s["n"])
			first = false
		elif s["anim"] == "mission_hit":
			strip.health = max(strip.health, float(int(s["hp"]) + int(s["n"])) / max(1.0, float(s["max_hp"])))
	strip.queue_redraw()

static func play(layer: Control, s: Dictionary, strip, center: Vector2, words: Dictionary):
	var at = float(s["at"])
	var there = is_instance_valid(strip)
	var c = colour(s["kind"])
	match s["anim"]:
		"mission_step", "mission_hit":
			if not there:
				return
			var hit = s["anim"] == "mission_hit"
			var t = Juice._tw(strip)
			t.tween_interval(at)
			t.tween_callback(func():
				if hit:
					strip.health = float(s["hp"]) / max(1.0, float(s["max_hp"]))
				else:
					strip.count = int(s["count"])
				strip.queue_redraw())
			strip.pivot_offset = strip.size / 2.0
			t.tween_property(strip, "scale", Vector2(1.05, 1.12), 0.07)
			t.tween_property(strip, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var here = strip.aim() if hit else strip.get_global_transform() * (strip.spot(int(s["count"]) - (0 if s["kind"] == "escort" else 1)) if strip.stage().size.x > 60.0 else strip.size / 2.0)
			if hit:
				Painted.play(layer, "impact", here, at, {"scale": 0.6, "seed": int(s["hp"])})
				Juice.callout(layer, "-%d" % int(s["n"]), here + Vector2(0, 26), at, FAIL, 24, s["full"], "", 0.4)
			else:
				Juice.ring(layer, here, c, at, 0.8)
				if s["kind"] == "gate":
					Juice.shatter(layer, Rect2(here - Vector2(8, 14), Vector2(16, 28)), Color(0.62, 0.42, 0.26), at, int(s["count"]), 0.6)
		"mission_won":
			Juice.callout(layer, "MISSION COMPLETE", center, at + 0.1, DONE, 40 if UITheme.upright else 54, s["full"], str(words.get("won", "")), 1.0)
			if there:
				Painted.play(layer, "level_up", strip.get_global_rect().get_center(), at, {"scale": 0.6})
		"mission_lost":
			Juice.callout(layer, str(words.get("lost", "")).to_upper(), center, at + 0.1, FAIL, 32 if UITheme.upright else 44, s["full"], "The battle goes on: break their Nexus.", 1.1)
		"mission_wave", "mission_beast":
			var w = words.get("units", {}).get(s["uid"])
			if is_instance_valid(w):
				Juice.tag(layer, w, "REINFORCEMENTS" if s["anim"] == "mission_wave" else "THE CALL IS ANSWERED", null, FAIL, at, s["full"])
