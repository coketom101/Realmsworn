extends RefCounted
# What Break the boss (src/engine/boss_guard.gd) looks like in a battle: the pips of a boss's guard under its name, the
# cracked, dimmed painting while it is broken, and the moments a pip goes, the guard shatters and it comes back.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const STEEL = Color("#ffc24a")
const BREAK = Color("#ff8a3c")
const BAR_H = 15.0
const WORD_FROM = 200.0  # the least height of a painting that carries the word BROKEN
const STEP = 0.3         # from the last pip's crack to the guard going to pieces

static func words(game, side: int) -> String:
	var g = game.players[side].get("guard", {})
	if g.is_empty():
		return ""
	if int(g["left"]) <= 0:
		return "BROKEN: no cards and no attacks until the round ends. Its guard is back next round, %d longer." % int(g["more"])
	var steps = []
	for s in game.players[1 - side].get("chains", []):
		if int(s.get("guard", 0)) > 0:
			steps.append("chain of %d: %d" % [int(s["at"]), int(s["guard"])])
	return "Guard %d of %d. Wear it down to break the boss: it loses its turn for the rest of the round and you may attack again.\n%sit of %d or more on its Nexus: 1, your Ultimate: %d" % [
		int(g["left"]), int(g["max"]), (", ".join(PackedStringArray(steps)).capitalize() + ", a h") if not steps.is_empty() else "A h",
		int(g["hit"]), int(g["ultimate"]) + int(game.players[1 - side].get("ult", {}).get("guard", 0))]

class Bar extends Control:
	var left = 0
	var most = 1
	func setup(g: Dictionary, wide: float):
		name = "GuardBar"
		left = int(g["left"])
		most = max(1, int(g["max"]))
		custom_minimum_size = Vector2(wide, BAR_H)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_PASS
		return self
	# Before the guard breaks (animation seconds from now): the last pips are still up.
	func hold(at: float):
		var gone = left
		left = 1
		var t = Juice._tw(self)
		t.tween_interval(at)
		t.tween_callback(func():
			left = gone
			queue_redraw())
		queue_redraw()
	# Where pip i sits (the last one goes first).
	func pip(i: int) -> Rect2:
		var x0 = 20.0
		var w = (size.x - x0 - 2.0) / most
		return Rect2(x0 + w * i, 2.0, max(2.0, w - 3.0), size.y - 4.0)
	func _draw():
		draw_style_box(UITheme.box(Color(0.012, 0.018, 0.06, 0.88), Color(STEEL, 0.45) if left > 0 else Color(BREAK, 0.8), 1, 5), Rect2(Vector2.ZERO, size))
		# a small shield, split in two when the guard is gone
		var s = PackedVector2Array([Vector2(5, 3), Vector2(16, 3), Vector2(16, 8), Vector2(10.5, 13), Vector2(5, 8)])
		draw_colored_polygon(s, STEEL if left > 0 else Color(BREAK.darkened(0.35)))
		if left <= 0:
			draw_polyline(PackedVector2Array([Vector2(11, 1), Vector2(9, 6), Vector2(12, 8), Vector2(10, 14)]), Color(0.02, 0.02, 0.06), 2.0)
		if left <= 0:   # the word in the pips' place
			var f = UITheme.ui_font(700, 3)
			if f == null:
				f = ThemeDB.fallback_font
			var tw = f.get_string_size("BROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(f, Vector2(18.0 + (size.x - 18.0 - tw) / 2.0, size.y - 3.5), "BROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BREAK.lightened(0.3))
			return
		for i in range(most):
			var r = pip(i)
			var k = 3.0   # slanted, like plates of armour laid over each other
			var pts = PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x + k * 0.4, r.position.y), Vector2(r.end.x - k, r.end.y), Vector2(r.position.x, r.end.y)])
			draw_colored_polygon(pts, STEEL if i < left else Color(1, 1, 1, 0.08))
			if i < left:
				draw_line(pts[0], pts[1], Color(1, 1, 1, 0.55), 1.0)

# Over a broken boss's painting: the dark, the cracks and the word.
class Cracks extends Control:
	func _init():
		name = "GuardCracks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.04, 0.42))
		var c = size * Vector2(0.55, 0.42)
		var rng = RandomNumberGenerator.new()
		rng.seed = 41
		for i in range(9):
			var a = TAU * i / 9.0 + rng.randf_range(-0.25, 0.25)
			var p = c
			var line = PackedVector2Array([p])
			var reach = size.length() * rng.randf_range(0.28, 0.5)
			for j in range(4):
				p += Vector2.from_angle(a + rng.randf_range(-0.45, 0.45)) * reach / 4.0
				line.append(p.clamp(Vector2.ZERO, size))
			draw_polyline(line, Color(0.01, 0.01, 0.03, 0.9), 4.0, true)
			draw_polyline(line, Color(BREAK, 0.85), 1.4, true)
		if size.y < WORD_FROM:   # a low panel: the bar says it
			return
		var f = UITheme.display(800, 2)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = int(clampf(size.x * 0.14, 18.0, 34.0))
		var tw = f.get_string_size("BROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at = Vector2((size.x - tw) / 2.0, size.y * 0.42 + fs * 0.4)
		draw_rect(Rect2(0, at.y - fs, size.x, fs * 1.35), Color(0.02, 0.01, 0.03, 0.72))
		draw_string(f, at, "BROKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, BREAK.lightened(0.25))

# The steps it adds to a battle's animation plan: a pip goes when what wore it down lands, then the guard shatters.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var last = 0.0
	for e in events:
		match str(e.get("t", "")):
			"guard":
				var at = 0.55
				for st in out:
					if e["why"] == "part" and st["anim"] == "part_break":   # a giant's part breaking off (giant_ui.gd)
						at = max(at, float(st["at"]) + 0.25)
					if (e["why"] == "hit" and st["anim"] == "nexus_hit" and int(st.get("side", -1)) == int(e["p"])) or st["anim"] == e["why"]:
						at = max(at, float(st["at"]) + (0.05 if e["why"] == "hit" else (float(st.get("lead", 0.95)) if e["why"] == "ultimate" else 0.25)))
				last = max(last, at)
				more.append({"anim": "guard", "at": at, "side": int(e["p"]), "left": int(e["left"]), "off": int(e["off"]), "full": full})
			"guard_break":
				var fall = events.any(func(x): return str(x.get("t", "")) == "giant_topple" and int(x["p"]) == int(e["p"]))   # a giant with no part left
				more.append({"anim": "guard_break", "at": last + (STEP if not fall else 0.8), "side": int(e["p"]), "full": full, "fall": fall})
			"guard_back":
				more.append({"anim": "guard_back", "at": 0.5, "side": int(e["p"])})
	return out + more

static func _appear(node: Control, at: float):
	node.modulate.a = 0.0
	var t = Juice._tw(node)
	t.tween_interval(at)
	t.tween_property(node, "modulate:a", 1.0, 0.06)

static func play(layer: Control, s: Dictionary, bar, hero, center: Vector2):
	var at = float(s["at"])
	match s["anim"]:
		"guard":
			if is_instance_valid(bar):
				for i in range(int(s["left"]), min(bar.most, int(s["left"]) + int(s["off"]))):   # the pips that went
					var r = bar.pip(i)
					var g = Rect2(bar.global_position + r.position * bar.get_global_transform().get_scale(), r.size)
					Juice.shatter(layer, g.grow(3.0), STEEL, at + 0.05 * (i - int(s["left"])), 11 + i, 0.55)
		"guard_break":
			var spot = hero.get_global_rect().get_center() if is_instance_valid(hero) else center
			Painted.play(layer, "shatter", spot, at, {"scale": 1.7, "seed": 5})
			if s["full"]:
				Painted.play(layer, "impact_huge", spot, at, {"scale": 1.2, "seed": 9})
				Juice.shatter(layer, Rect2(spot - Vector2(90, 80), Vector2(180, 160)), STEEL, at, 3, 1.6)
				Juice.screen_flash(layer, Color(1.0, 0.75, 0.4), at, 0.3)
			Juice.callout(layer, "GUARD BROKEN" if not s.get("fall", false) else "TOPPLED", center, at + 0.08, BREAK, 58 if not UITheme.upright else 44, s["full"], "The boss loses its turn. Attack again!" if not s.get("fall", false) else "Every part is broken. Attack again!", 1.15)
			# the redraw already shows it broken: the painting stays whole and the pips stay up until the blow lands
			var cr = hero.get_node_or_null("GuardCracks") if is_instance_valid(hero) else null
			if cr != null:
				_appear(cr, at)
			if is_instance_valid(bar):
				bar.hold(at)
		"guard_back":
			if is_instance_valid(bar):
				Juice.ring(layer, bar.get_global_rect().get_center(), STEEL, at, 1.5)
