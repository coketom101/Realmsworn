extends Control
# Drawn HUD pieces for the battle screen: Nexus planets, mana gems, the round PASS ring, attack-token
# badges and floating damage numbers. No image assets.
const UITheme = preload("res://src/ui/ui_theme.gd")

var kind = "nexus"     # nexus, mana, float, token
var value = 0
var max_value = 0
var extra = 0          # spell mana for the mana row
var tint = Color(0.4, 0.7, 1.0)
var label = ""
var enemy = false
var mark = "none"      # Nexus: "target" rings it while a Siege spell can aim at it (aim_layer.gd sets it too)
var shape = "gem"      # Nexus style (Cosmetics): gem (the cut gem in a gold setting, both sides' default), planet, sun, crystal, ring
var phase_at = -1       # Nexus: a boss phase still to come at this health (src/ui/enemy_intent.gd), marked under the number
var vertical = false
var mana_from = []     # mana row: [mana, gems, spell mana] before the change being animated
var mana_t = 1.0:      # 0..1 progress of that change
	set(v):
		mana_t = v
		queue_redraw()
var mana_ripple = false   # a new round's refill: gems light one after another, left to right
var pop = 0.0:         # Nexus: 0..1 swell of the number as a hit lands
	set(v):
		pop = v
		queue_redraw()

var flash = 0.0:       # Nexus: 0..1 swell and flare of the planet as a hit lands
	set(v):
		flash = v
		queue_redraw()
var bump = 0.0:        # Nexus: the planet's upward nudge in px (negative is up)
	set(v):
		bump = v
		queue_redraw()
var delta = 0          # Nexus: the last change, shown as a tag beside the number
var delta_a = 0.0:     # the tag's opacity
	set(v):
		delta_a = v
		queue_redraw()
var delta_s = 1.0:     # and its size
	set(v):
		delta_s = v
		queue_redraw()

# The battle's Nexus (PoC layout, 2026-12-08): each side's Nexus is a cut gem in a gold setting on the table's
# left edge, the enemy's red above the centre bar and yours blue below it, with its health beside it.
const ENEMY_GEM = Color("#e2414f")
const OWN_GEM = Color("#4d9bff")

static func nexus(health, max_health, is_enemy):
	var w = new()
	w.kind = "nexus"
	w.value = health
	w.max_value = max_health
	w.enemy = is_enemy
	w.tint = ENEMY_GEM if is_enemy else OWN_GEM
	w.custom_minimum_size = Vector2(150, 92)
	w.mouse_filter = Control.MOUSE_FILTER_PASS
	w.tooltip_text = "%s Nexus: %d of %d health" % ["Enemy" if is_enemy else "Your", health, max_health]
	return w

static func mana(current, gems, spell):
	var w = new()
	w.kind = "mana"
	w.value = current
	w.max_value = gems
	w.extra = spell
	w.custom_minimum_size = Vector2(176, 34)
	w.mouse_filter = Control.MOUSE_FILTER_PASS
	w.tooltip_text = "Mana %d of %d, spell mana %d of 3" % [current, gems, spell]
	return w

static func token(has_token, is_enemy):
	var w = new()
	w.kind = "token"
	w.value = 1 if has_token else 0
	w.enemy = is_enemy
	w.custom_minimum_size = Vector2(38, 38)
	w.mouse_filter = Control.MOUSE_FILTER_PASS
	w.tooltip_text = ("%s the attack token: %s attack this round" % (["Enemy has", "they can"] if is_enemy else ["You have", "you can"])) if has_token \
		else ("%s no attack token this round" % ("The enemy has" if is_enemy else "You have"))
	return w

# Mana row animation (battle_fx.gd): show the old values now, then blend to the current ones.
func hold_mana(from):
	mana_from = from.duplicate()
	mana_t = 0.0

func play_mana(from, _to, at, ripple = false):
	mana_from = from.duplicate()
	mana_t = 0.0
	mana_ripple = ripple
	var t = create_tween()
	t.tween_interval(at)
	# astralab: a gem lights up over 0.55 s and a spent one fades over 0.45 s
	var dur = 0.9 if ripple else (MANA_FILL if _mana_sum(_to) > _mana_sum(from) else MANA_DRAIN)
	t.tween_property(self, "mana_t", 1.0, dur).set_trans(Tween.TRANS_LINEAR if ripple else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

const MANA_FILL = 0.55
const MANA_DRAIN = 0.45
static func _mana_sum(v) -> float:
	if typeof(v) == TYPE_ARRAY:
		var n = 0.0
		for x in v:
			if typeof(x) in [TYPE_INT, TYPE_FLOAT]:
				n += float(x)
		return n
	return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0.0

# The share of a change gem i has made at overall progress t: all at once, or (ripple) one gem after another.
static func gem_t(t, i, ripple) -> float:
	if not ripple:
		return t
	return clamp(t * 2.0 - i * 0.1, 0.0, 1.0)

# Token pop (a new round hands it over): the token swells and flashes.
func pop_token(at):
	var tw = create_tween()
	tw.tween_interval(at)
	tw.tween_property(self, "pop", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "pop", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

# [from s, to s, scale, rise (in number heights), opacity] for a floating number (astralab's fx-number)
const FLOAT_STEPS = [[0.0, 0.2, 1.25, 0.3, 1.0], [0.2, 0.7, 1.0, 0.8, 1.0], [0.7, 1.0, 1.0, 1.15, 0.0]]

static func floating(text, color, font_size = 28):
	var w = new()
	w.kind = "float"
	w.label = text
	w.tint = color
	w.value = font_size
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.size = Vector2(60, 30) * (font_size / 28.0)
	return w

func _ready():
	if kind == "float":
		# astralab's number: 1 s in all; grows from half size to 1.25x as it appears (first 20%), settles to 1x
		# while rising (to 70%), then keeps rising as it fades
		pivot_offset = Vector2(size.y * 0.5, size.y * 0.5)
		scale = Vector2.ONE * 0.5
		modulate.a = 0.0
		var y0 = position.y
		var h = size.y * 1.3
		var t = create_tween()
		t.set_parallel(true)
		for step in FLOAT_STEPS:
			var span = step[1] - step[0]
			t.tween_property(self, "scale", Vector2.ONE * step[2], span).set_delay(step[0]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			t.tween_property(self, "position:y", y0 - h * step[3], span).set_delay(step[0]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			t.tween_property(self, "modulate:a", step[4], span).set_delay(step[0])
		t.chain().tween_callback(queue_free)

func _draw():
	var font = UITheme.display(800, 0)
	if font == null:
		font = get_theme_default_font()
	match kind:
		"nexus":
			if mark == "target":
				draw_arc(Vector2(44, size.y / 2), 40, 0, TAU, 48, Color(0.45, 0.8, 1.0, 0.9), 3.0, true)
			# a hit makes the planet swell and flare (flash) and nudges it up (bump), as astralab's do
			var pc = Vector2(44, size.y / 2 + bump)
			var swell = 1.0 + 0.25 * flash
			draw_set_transform(pc * (1.0 - swell), 0.0, Vector2.ONE * swell)
			if shape == "gem":
				_draw_gem(pc, 34)
			else:
				_draw_planet(pc, 34)
				_draw_nexus_shape(pc, 34)
			_draw_cracks(pc, 34)
			if flash > 0.0:
				draw_circle(pc, 34, Color(1, 1, 1, 0.45 * flash))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var s = str(value)
			var fs = int(40 * (1.0 + 0.4 * pop))
			var pos = Vector2(92, size.y / 2 + font.get_ascent(fs) * 0.38)
			var col = Color.WHITE if value > max_value / 4 else Color(1, 0.55, 0.5)
			draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
			draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lerp(Color(1, 0.35, 0.3), pop))
			if phase_at > 0 and value > phase_at:
				_draw_phase_mark(font, Vector2(pos.x, min(size.y - 3, pos.y + 18)))
			if delta != 0 and delta_a > 0.0:
				# the change tag beside the number ("20-1"): pops in, stays a moment, fades
				var dt = ("+%d" if delta > 0 else "%d") % delta
				var dfs = int(22 * delta_s)
				var dpos = pos + Vector2(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3, 0)
				var dcol = Color(0.55, 1.0, 0.6) if delta > 0 else Color(1.0, 0.32, 0.3)
				draw_string_outline(font, dpos, dt, HORIZONTAL_ALIGNMENT_LEFT, -1, dfs, 4, Color(0, 0, 0, 0.8 * delta_a))
				draw_string(font, dpos, dt, HORIZONTAL_ALIGNMENT_LEFT, -1, dfs, Color(dcol, delta_a))
		"mana":
			# the mana count, a pip for each gem (lit while unspent) and three spell-mana orbs;
			# while a change is animated (mana_t < 1), each pip blends from how it was to how it is now
			var was = mana_from if mana_from.size() == 3 and mana_t < 1.0 else [value, max_value, extra]
			var t = mana_t if mana_from.size() == 3 else 1.0
			var glow = sin(t * PI)
			var cy = size.y / 2
			var shown = int(round(lerp(float(was[0]), float(value), t)))
			var nfs = 26
			var npos = Vector2(15 - font.get_string_size(str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x / 2, cy + font.get_ascent(nfs) * 0.36)
			draw_string_outline(font, npos, str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, 5, Color(0, 0, 0, 0.75))
			draw_string(font, npos, str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, Color("#bfe2ff") if value > 0 else Color(UITheme.DIM, 0.8))
			for i in range(10):
				var center = Vector2(38 + i * 9.6, cy)
				var gt = gem_t(t, i, mana_ripple and mana_from.size() == 3)
				glow = sin(gt * PI)
				var slot = lerp(1.0 if i < was[1] else 0.0, 1.0 if i < max_value else 0.0, gt)
				var lit = lerp(1.0 if i < was[0] else 0.0, 1.0 if i < value else 0.0, gt)
				draw_circle(center, 3.9, Color(Color("#0c1534"), 0.55 + 0.45 * slot))
				if lit > 0.0:
					draw_circle(center, 3.9, Color(Color("#4aa8ff"), lit))
					draw_circle(center + Vector2(-1, -1.2), 1.5, Color(Color("#e6f4ff"), 0.8 * lit))
				if glow > 0.01 and (i < value) != (i < was[0]) and i < max(value, was[0]):
					var gc = Color("#bfe6ff") if i < value else Color("#ffffff")
					draw_circle(center, 4.0 + 4.0 * glow, Color(gc, 0.35 * glow))
				draw_arc(center, 3.9, 0, TAU, 14, Color(0.6, 0.8, 1.0, 0.18 + 0.6 * slot), 1.0, true)
			glow = sin(t * PI)
			for i in range(3):
				var center = Vector2(38 + 10 * 9.6 + 6 + i * 12.5, cy)
				var on = lerp(1.0 if i < was[2] else 0.0, 1.0 if i < extra else 0.0, t)
				draw_circle(center, 5.2, Color("#1e1236"))
				if on > 0.0:
					draw_circle(center, 5.2, Color(Color("#b46cff"), on))
					draw_circle(center + Vector2(-1.3, -1.6), 2.0, Color(1, 0.9, 1, 0.6 * on))
				if glow > 0.01 and (i < extra) != (i < was[2]):
					draw_circle(center, 6.0 + 4.0 * glow, Color(0.85, 0.65, 1.0, 0.35 * glow))
				draw_arc(center, 5.2, 0, TAU, 18, Color(0.85, 0.65, 1.0, 0.35 + 0.5 * on), 1.1, true)
		"token":
			# the attack token: a small grey moon, lit gold with a sword across it while this side holds the token
			var c = size / 2
			var r = (min(size.x, size.y) / 2 - 3) * (1.0 + 0.35 * pop)
			var on = value > 0
			if pop > 0.01:
				draw_circle(c, r + 10 * pop, Color(UITheme.GOLD_BRIGHT, 0.3 * pop))
			if on:
				for i in range(5):
					draw_circle(c, r + 7 - i * 1.5, Color(UITheme.GOLD, 0.05 + i * 0.03))
			var dark = Color("#1b1d2a")
			var lite = Color("#9a96a0") if not on else Color("#c9b183")
			for i in range(8):
				var k = float(i) / 8
				draw_circle(c + Vector2(-r * 0.22, -r * 0.22) * k, r * (1.0 - k * 0.8), dark.lerp(lite, k * 0.8))
			for spot in [Vector2(0.32, 0.18), Vector2(-0.28, 0.35), Vector2(0.05, -0.38)]:
				draw_circle(c + spot * r, r * 0.16, Color(0, 0, 0, 0.18))
			draw_arc(c, r, 0, TAU, 32, UITheme.GOLD if on else Color(UITheme.FAINT, 0.8), 1.5 if on else 1.0, true)
			if on:
				var col = UITheme.GOLD_BRIGHT
				var a = c + Vector2(-r * 0.55, r * 0.55)
				var b = c + Vector2(r * 0.55, -r * 0.55)
				draw_line(a, b, Color(0, 0, 0, 0.6), 4.5, true)
				draw_line(a, b, col, 2.6, true)
				var n = (b - a).normalized()
				var guard = Vector2(-n.y, n.x) * r * 0.3
				var at = a + n * r * 0.32
				draw_line(at - guard, at + guard, col, 2.2, true)
		"float":
			var fs = value if value > 0 else 28
			var base_y = fs * 0.86
			draw_string_outline(font, Vector2(0, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6 + fs / 14, Color.BLACK)
			draw_string(font, Vector2(0, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tint)

# The phase mark: a small amber diamond and the health the boss's next phase starts at ("PHASE 15"), so a big hit
# that crosses it is never a surprise.
const PHASE_COL = Color(1.0, 0.72, 0.35)
func _draw_phase_mark(font, at: Vector2):
	var fs = 12
	var d = 4.5
	var c = at + Vector2(d, -fs * 0.36)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), PHASE_COL)
	var t = "PHASE %d" % phase_at
	var p = at + Vector2(d * 2 + 4, 0)
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PHASE_COL)

# How cracked a Nexus looks: none above three quarters of its health, then more cracks as it falls (0..1).
static func crack_level(health, max_health) -> float:
	var frac = clamp(float(health) / max(1, max_health), 0.0, 1.0)
	return clamp((0.75 - frac) / 0.65, 0.0, 1.0)

# Cracks across the Nexus that spread as it loses health, glowing hot when it is nearly gone.
func _draw_cracks(c, r):
	var k = crack_level(value, max_value)
	if k <= 0.0:
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = 991 if enemy else 523
	var hot = Color(1.0, 0.45, 0.25, 0.35 + 0.5 * k)
	var lines = 2 + int(k * 5)
	for i in range(lines):
		var a = rng.randf() * TAU
		var p = c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.85, 1.0)
		var dir = (c - p).normalized().rotated(rng.randf_range(-0.5, 0.5))
		var reach = r * rng.randf_range(0.35, 0.9) * (0.5 + 0.5 * k)
		var pts = PackedVector2Array([p])
		for j in range(4):
			p += dir.rotated(rng.randf_range(-0.6, 0.6)) * reach / 4.0
			pts.append(p)
		draw_polyline(pts, Color(0, 0, 0, 0.55), 3.0, true)
		draw_polyline(pts, hot if k > 0.6 else Color(1, 1, 1, 0.35 + 0.3 * k), 1.2, true)

# The Nexus style drawn over the planet: a sun's corona, a crystal's facets or an orbiting ring.
func _draw_nexus_shape(c, r):
	match shape:
		"sun":
			for i in range(16):
				var ang = TAU * i / 16.0 + pop * 0.6
				var a = c + Vector2(cos(ang), sin(ang)) * (r + 2)
				var b = c + Vector2(cos(ang), sin(ang)) * (r + (9 if i % 2 == 0 else 5) + 6 * pop)
				draw_line(a, b, Color(tint.lightened(0.3), 0.75), 2.0, true)
		"crystal":
			var pts = PackedVector2Array()
			for i in range(6):
				var ang = -PI / 2 + TAU * i / 6.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * r * 0.86)
			pts.append(pts[0])
			draw_polyline(pts, Color(tint.lightened(0.5), 0.8), 1.6, true)
			for i in range(0, 6, 2):
				draw_line(c, pts[i], Color(1, 1, 1, 0.22), 1.0, true)
			draw_colored_polygon(PackedVector2Array([c, pts[0], pts[1]]), Color(1, 1, 1, 0.10))
		"heart":   # Girlfriend mode's Heartlight: little hearts circling the orb
			for i in range(6):
				var ang = TAU * i / 6.0 + pop * 0.8
				draw_heart(self, c + Vector2(cos(ang), sin(ang)) * (r + 9), 5.0 + 2.0 * pop, Color(tint.lightened(0.35), 0.9))
		"ring":
			var pts = PackedVector2Array()
			for i in range(49):
				var ang = TAU * i / 48.0
				pts.append(c + Vector2(cos(ang) * (r + 12), sin(ang) * (r * 0.32)).rotated(-0.35))
			draw_polyline(pts, Color(tint.lightened(0.35), 0.75), 2.2, true)

# The cut gem: a wide eight-sided stone with a lighter table facet, alternating light and dark side facets, a gold
# setting with three claws hugging its right side (where the health number sits) and a glint. Drawn, no picture.
func _draw_gem(c, r):
	for i in range(6):
		draw_circle(c, r + 16 - i * 3, Color(tint, 0.03 + i * 0.012))
	var rx = r * 1.08
	var ry = r * 0.84
	var outer = PackedVector2Array()
	var inner = PackedVector2Array()
	var table_c = c + Vector2(-r * 0.10, -r * 0.12)
	for i in range(8):
		var a = TAU * i / 8.0 + PI / 8.0
		outer.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		inner.append(table_c + Vector2(cos(a) * rx * 0.52, sin(a) * ry * 0.50))
	# the gold setting behind the stone: a thick crescent on the right, three claws
	var gold = Color("#d6a64e")
	var gold_dark = Color("#6b4a1c")
	draw_arc(c, r + 3, -PI * 0.42, PI * 0.42, 32, gold_dark, 9.0, true)
	draw_arc(c, r + 3, -PI * 0.40, PI * 0.40, 32, gold, 6.0, true)
	draw_arc(c, r + 1, -PI * 0.38, PI * 0.38, 32, Color(1.0, 0.92, 0.7, 0.55), 1.5, true)
	draw_colored_polygon(outer, tint.darkened(0.55))
	# side facets: light towards the top left, dark towards the bottom right
	for i in range(8):
		var j = (i + 1) % 8
		var mid = (outer[i] + outer[j]) / 2.0 - c
		var light = clamp(0.5 - 0.5 * mid.normalized().dot(Vector2(0.7, 0.7)), 0.0, 1.0)
		var col = tint.darkened(0.45).lerp(tint.lightened(0.25), light)
		if i % 2 == 1:
			col = col.darkened(0.12)
		draw_colored_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), col)
	draw_colored_polygon(inner, tint.lightened(0.18))
	draw_colored_polygon(PackedVector2Array([inner[4], inner[5], inner[6], table_c]), Color(1, 1, 1, 0.18))
	for i in range(8):
		draw_line(outer[i], inner[i], Color(1, 1, 1, 0.16), 1.0, true)
	var ring = outer.duplicate()
	ring.append(outer[0])
	draw_polyline(ring, Color(tint.lightened(0.55), 0.85), 1.6, true)
	var iring = inner.duplicate()
	iring.append(inner[0])
	draw_polyline(iring, Color(1, 1, 1, 0.28), 1.0, true)
	# the claws over the stone's right edge
	for k in [-0.3, 0.0, 0.3]:
		var a = k * PI
		var p = c + Vector2(cos(a) * rx * 0.97, sin(a) * ry * 0.97)
		draw_circle(p, 3.6, gold_dark)
		draw_circle(p, 2.6, gold)
	# glint
	draw_circle(c + Vector2(-r * 0.42, -r * 0.38), r * 0.10, Color(1, 1, 1, 0.75))
	draw_circle(c + Vector2(-r * 0.42, -r * 0.38), r * 0.22, Color(1, 1, 1, 0.12))

# A glowing planet: halo, shaded sphere with surface bands, rim light and a health arc.
func _draw_planet(c, r):
	for i in range(6):
		draw_circle(c, r + 18 - i * 3, Color(tint, 0.035 + i * 0.012))
	var dark = tint.darkened(0.75)
	var steps = 10
	for i in range(steps):
		var t = float(i) / steps
		var rr = r * (1.0 - t * 0.85)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.25) * t, rr, dark.lerp(tint, t * 0.9))
	var rng = RandomNumberGenerator.new()
	rng.seed = 77 if enemy else 31
	for i in range(7):
		var y = rng.randf_range(-r * 0.8, r * 0.8)
		var half = sqrt(max(0.0, r * r - y * y)) * 0.92
		draw_line(c + Vector2(-half, y), c + Vector2(half, y + rng.randf_range(-3, 3)), Color(1, 1, 1, rng.randf_range(0.04, 0.12)), rng.randf_range(2, 5), true)
	draw_arc(c, r, -PI * 0.9, -PI * 0.15, 24, Color(1, 1, 1, 0.45), 2.0, true)
	var frac = clamp(float(value) / max(1, max_value), 0.0, 1.0)
	draw_arc(c, r + 5, -PI / 2, -PI / 2 + TAU, 64, Color(0, 0, 0, 0.45), 3.0, true)
	draw_arc(c, r + 5, -PI / 2, -PI / 2 + TAU * frac, 64, Color(tint.lightened(0.2), 0.9), 3.0, true)

# A small filled heart centred on `c` (Girlfriend mode: the Heartlight Nexus, Posy's hearts).
static func draw_heart(ci: CanvasItem, c: Vector2, r: float, col: Color):
	var pts = PackedVector2Array()
	for i in range(32):
		var t = TAU * i / 32.0
		# the classic heart curve, scaled so its width is about 2r
		var x = 16.0 * pow(sin(t), 3)
		var y = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * (r / 16.0))
	ci.draw_colored_polygon(pts, col)
