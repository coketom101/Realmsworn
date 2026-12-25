extends RefCounted
# What a comeback goal (src/engine/turn_tide.gd, "Turn the tide") looks like: one strip where a mission's or a boss's
# plan would be, with what to do this round, how far you are and what it brings, and the moments it appears and is done.
# It is gone as soon as it is done or the round is over, and a goal that was missed says nothing. All drawn in code. A
# hover or a tap tells the whole of it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const TurnTide = preload("res://src/engine/turn_tide.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const TIDE = Color("#5fd6e8")
const DONE = Color("#ffe08a")
const BAR = Vector2(400, 40)          # in the top bar: the most it takes, and the least
const BAR_LEAST = 236.0
const TALL = 62.0                     # upright, on a row of its own

static func showing(game) -> bool:
	return not TurnTide.goal(game).is_empty()

static func count(now: Dictionary) -> String:
	return "%d/%d" % [int(now["got"]), int(now["need"])]

# The whole of it, for the hover panel.
static func words(game) -> String:
	var now = TurnTide.goal(game)
	return "Turn the tide\nYou are badly behind, so here is a chance: %s this round (%s).\n\nDo it and you %s at once. Miss it and nothing happens." % [
		_small_first(TurnTide.goal_words(now)), count(now), _small_first(TurnTide.reward_words(game.players[TurnTide.HERO]["tide"]))]

static func _small_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)

static func make(game, tall: bool) -> Control:
	return Strip.new().setup(game, tall)

class Strip extends Control:
	var line = ""
	var gain = ""
	var tally = ""
	var got = 0
	var need = 1
	var tall = false

	func setup(game, over: bool):
		name = "TideStrip"
		tall = over
		var now = TurnTide.goal(game)
		var s = game.players[TurnTide.HERO]["tide"]
		line = TurnTide.goal_words(now)
		gain = "This round, for %s and %d mana" % ["a card" if int(s["draw"]) == 1 else "%d cards" % int(s["draw"]), int(s["mana"])]
		got = int(now["got"])
		need = int(now["need"])
		tally = "%d/%d" % [got, need] if need > 1 else ""
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_HELP
		return self
	func _font(w):
		var f = UITheme.ui_font(w, 1)
		return f if f != null else ThemeDB.fallback_font
	func _wide(text: String, w: int, fs: int) -> float:
		return _font(w).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

	func _draw():
		draw_style_box(UITheme.box(Color(0.012, 0.035, 0.06, 0.94), Color(TIDE, 0.75), 2, 9), Rect2(Vector2.ZERO, size))
		var big = 19 if tall else 14
		var small = 16 if tall else 12
		var x = size.y + 2.0
		_wave(Vector2(size.y / 2.0 + 3.0, size.y / 2.0), size.y * 0.36)
		var cw = _wide(tally, 700, big) + 10.0 if tally != "" else 0.0
		var y = 25.0 if tall else 17.0
		_say(Vector2(x, y), line, 700, big, TIDE.lightened(0.45), size.x - x - 12.0 - cw)
		if tally != "":
			_say(Vector2(size.x - 2.0 - cw, y), tally, 700, big, Color(0.94, 0.96, 1.0), cw)
		_say(Vector2(x, 46.0 if tall else 32.0), gain, 500, small, DONE, size.x - x - 12.0)
		if need > 1:
			var r = Rect2(x, size.y - (9.0 if tall else 5.0), size.x - x - 12.0, 4.0 if tall else 2.5)
			draw_rect(r, Color(1, 1, 1, 0.13))
			draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(got) / need, 0.0, 1.0), r.size.y)), TIDE)
	func _say(at: Vector2, text: String, weight: int, fs: int, col: Color, room: float):
		var out = text
		while out.length() > 3 and _wide(out, weight, fs) > room:   # (longer words end in "...": the tap tells them whole)
			out = out.trim_suffix("...").left(-1).strip_edges() + "..."
		draw_string(_font(weight), at, out, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# A breaking wave in a ring.
	func _wave(c: Vector2, r: float):
		draw_circle(c, r + 2.0, Color(TIDE, 0.14))
		draw_arc(c, r + 1.0, 0, TAU, 32, Color(TIDE, 0.8), 1.5, true)
		var body = PackedVector2Array()
		for p in [[-0.82, 0.5], [-0.6, 0.12], [-0.36, -0.28], [-0.02, -0.56], [0.34, -0.56], [0.62, -0.3], [0.64, -0.02], [0.42, -0.2], [0.18, -0.16], [0.08, 0.08], [0.24, 0.32], [0.54, 0.42], [0.82, 0.38], [0.6, 0.62], [0.0, 0.74], [-0.5, 0.68]]:
			body.append(c + Vector2(p[0], p[1]) * r)
		draw_colored_polygon(body, TIDE)
		var foam = PackedVector2Array()
		for p in [[-0.6, 0.1], [-0.34, -0.3], [0.0, -0.57], [0.34, -0.57], [0.62, -0.31], [0.64, -0.02]]:
			foam.append(c + Vector2(p[0], p[1]) * r)
		draw_polyline(foam, Color(0.95, 1.0, 1.0), 1.8, true)

# ---------- the moments ----------
# The steps it adds to a battle's animation plan. It appears once everything else has settled, after the round's banner.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var last = out.reduce(func(most, st): return max(most, float(st["at"])), 0.0)
	for e in events:
		if str(e.get("t", "")) == "tide" and str(e["how"]) != "missed":
			more.append({"anim": "tide_" + str(e["how"]), "at": last * 0.5 if e["how"] == "step" else last + (0.6 if e["how"] == "done" else 0.35), "words": str(e.get("words", "")), "full": full})
	return out + more

static func play(layer: Control, s: Dictionary, strip, hero, center: Vector2):
	var at = float(s["at"])
	var fs = 34 if UITheme.upright else 44
	# A new goal in the enemy's empty lane (yours has the hint how to attack), a done one in yours ("DOUBLE KILL" is up there).
	center += Vector2(0, (62 if UITheme.phone_battle or UITheme.upright else 92) * (1 if s["anim"] == "tide_done" else -1))
	match s["anim"]:
		"tide_set":
			Juice.callout(layer, TurnTide.NAME, center, at, TIDE, fs, s["full"], s["words"] + ("" if UITheme.upright else " this round"), 1.1)
			if is_instance_valid(strip):
				Juice.ring(layer, strip.get_global_rect().get_center(), TIDE, at + 0.2, 1.2)
		"tide_step":
			if is_instance_valid(strip):
				strip.pivot_offset = strip.size / 2.0
				var t = Juice._tw(strip)
				t.tween_interval(at)
				t.tween_property(strip, "scale", Vector2(1.03, 1.1), 0.07)
				t.tween_property(strip, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"tide_done":
			Juice.callout(layer, "THE TIDE TURNS", center, at, DONE, fs, s["full"], s["words"], 1.0)
			if is_instance_valid(hero):
				Painted.play(layer, "level_up", hero.get_global_rect().get_center(), at, {"scale": 0.8, "tint": TIDE})
