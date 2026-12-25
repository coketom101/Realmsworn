extends RefCounted
# A final boss goes down in an ending of its own (Thomas, 2026-12-25: "a bigger boss finish"). Every other battle won
# ends on the champion's final blow (finishers.gd); the boss that ends a road is not done yet when that lands:
#   it looms   the table goes dark and the boss's painting rises out of its corner to the middle, as tall as the table
#   it cracks  three times, each deeper, light breaking through; the table shakes harder each time
#   it breaks  into pieces of its own picture, in its land's element; what is left of its army goes with it
#   its name   HAS FALLEN, and then the champion's emblem and the victory, as after any battle
#   steps(plan, after, info)   puts it into the plan (pure, tests/suites/boss_fall.gd)
#   play(fx, layer, ...)       draws it. A tap goes straight on to the victory.
# battle_screen.gd says when (a won final boss of a run, not while a replay is watched). Drama "off" and reduced
# effects keep the usual ending; "light" has fewer pieces.
const Drama = preload("res://src/ui/drama/drama.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const Deaths = preload("res://src/ui/drama/death_looks.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const WAIT = 0.25            # after the Nexus breaks
const RISES = 0.55           # the painting reaches the middle
const CRACKS = [0.85, 1.2, 1.5]
const QUAKES = [5.0, 9.0, 13.0]
const BREAKS = 1.9
const ARMY = 0.07            # between one of its units crumbling and the next
const NAMED = 2.1
const LENGTH = 3.7           # from its start until the victory takes over
const BLEED = 90.0           # past the page's margins, to the window's own edges

# ---------- the plan (pure) ----------
# info: {"name": the boss's name, "side": which side it is}; {} when this battle ends no road.
static func steps(plan: Array, after: Dictionary, info: Dictionary) -> Array:
	if info.is_empty() or not Drama.on():
		return plan
	for s in plan:
		if s["anim"] != "finisher" or not s.get("win", false) or not s.get("slow", false) or s.get("quiet", false):
			continue
		var side = int(info["side"])
		var at = float(s["at"]) + (Drama.BLOW_LANDS if s.get("own", false) else 0.0) + WAIT
		s["boss"] = true       # its triumph and the result wait for the fall (BattleFx.play)
		var army = []
		var units = after.get("units", {})
		for uid in units:
			if int(units[uid]["side"]) == side:
				army.append(uid)
		army.sort_custom(func(a, b): return int(units[a].get("slot", 0)) < int(units[b].get("slot", 0)))
		for o in plan:
			if o["anim"] in ["flawless", "swift"]:
				o["at"] = float(o["at"]) + WAIT + LENGTH
		# (one swing past half its health and to its end: no second phase to announce any more)
		var out = plan.filter(func(o): return o["anim"] != "phase") + [{"anim": "boss_fall", "at": at, "side": side, "name": str(info["name"]), "uids": army}]
		var n = 0
		for uid in units:      # your side cheers as it breaks
			if int(units[uid]["side"]) != side and n < Drama.pieces(6):
				out.append({"anim": "react", "how": "cheer", "uid": uid, "side": int(units[uid]["side"]), "at": at + BREAKS + 0.25 + 0.08 * n, "dir": 1 if n % 2 == 0 else -1})
				n += 1
		return out
	return plan

static func in_plan(plan) -> Variant:
	for s in plan:
		if s["anim"] == "boss_fall":
			return s
	return null

# Seconds from the start of the plan until the boss is in pieces (the victory's music waits for it); 0 without one.
static func broken_at(plan) -> float:
	var s = in_plan(plan)
	return float(s["at"]) + BREAKS if s != null else 0.0

# Its sounds: each crack louder than the last, then the whole of it coming down.
const SOUNDS = [[0.05, "vs_whoosh"], [CRACKS[0], "boss_crack"], [CRACKS[1], "boss_crack"], [CRACKS[2], "boss_crack"], [CRACKS[2], "kw_glass"],
	[BREAKS, "boss_break"], [BREAKS + 0.04, "tear"], [NAMED + 0.05, "vs_impact"]]

# The light that breaks out of it: its land's colour, bright enough to read on the dark.
static func light_of(region) -> Color:
	var c = Entrance.theme(region)["col"]
	return c.lightened(maxf(0.0, 0.6 - c.get_luminance()) * 0.7)

# The jagged lines of the cracks, as shares of the picture: [{"at": which crack, "points": [...]}, ...].
static func cracks(seed_value: int, light_only := false) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var out = []
	for i in range(CRACKS.size()):
		var from = Vector2(rng.randf_range(0.35, 0.65), rng.randf_range(0.3, 0.6))
		var arms = (2 if light_only else 3) + i
		var turn = rng.randf_range(0.0, TAU)
		for k in range(arms):
			var a = turn + TAU * k / arms + rng.randf_range(-0.35, 0.35)
			var p = from
			var pts = [p]
			for j in range(5 + i):
				a += rng.randf_range(-0.55, 0.55)
				p += Vector2(cos(a), sin(a) * 0.75) * rng.randf_range(0.06, 0.12) * (1.0 + 0.25 * i)
				pts.append(p)
				if p.x < 0.0 or p.x > 1.0 or p.y < 0.0 or p.y > 1.0:
					break
			out.append({"at": i, "points": pts})
	return out

# Where the painting stands: as tall as the table allows, with room for the name below it.
static func frame_in(view: Vector2) -> Rect2:
	var h = minf(view.y * 0.64, view.x * 0.86 * 1.32)
	var s = Vector2(h / 1.32, h)
	return Rect2(Vector2((view.x - s.x) / 2.0, view.y * 0.42 - h / 2.0), s)

# ---------- on the table ----------
# fx: BattleFx. start: where the boss's portrait stands on the table (global); art: its painting; region: its land.
static func play(fx, layer, s, at: float, start: Rect2, art: String, region: String, widgets: Dictionary, sfx: Callable, on_done: Callable):
	var f = Fall.new()
	f.name = "BossFall"
	f.art_file = art
	f.title = str(s["name"])
	f.region = region
	f.light = light_of(region)
	f.lines = cracks(hash(f.title), not Drama.full())
	f.flashes = fx.flashes
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.z_index = 20
	layer.add_child(f)
	f.global_position = -Vector2(BLEED, BLEED)
	f.size = layer.get_viewport_rect().size + Vector2(BLEED, BLEED) * 2.0
	f.words = Words.new()
	f.words.fall = f
	f.words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.words.z_index = 60     # over the pieces and the light
	f.words.size = f.size
	f.add_child(f.words)
	f.home = Rect2(start.position + Vector2(BLEED, BLEED), start.size)
	f.goal = frame_in(layer.get_viewport_rect().size)
	f.goal.position += Vector2(BLEED, BLEED)
	f.on_done = on_done
	var t = fx._tween(f)
	t.tween_interval(maxf(0.001, at))
	t.tween_callback(func(): f.mouse_filter = Control.MOUSE_FILTER_STOP)
	t.tween_property(f, "now", LENGTH, LENGTH)
	t.tween_callback(f.finish)
	var page = layer.get_parent()
	# everything that goes with it hangs on `f`, so a tap that skips it ends all of it
	var when = func(seconds: float, what: Callable):
		var w = fx._tween(f)
		w.tween_interval(maxf(0.001, at + seconds))
		w.tween_callback(what)
	for i in range(CRACKS.size()):
		when.call(CRACKS[i], func():
			fx._quake(page, QUAKES[i], 0.0, 6 + 2 * i, false)
			Haptics.pattern("boss_crack", layer))
	when.call(BREAKS, func():
		fx._quake(page, 24.0, 0.0, 20, false)
		fx._hit_stop(layer, 0.0, 0.05, 0.16)
		Haptics.pattern("boss_fall", layer)
		f.shatter())
	if sfx.is_valid():
		for one in SOUNDS:
			when.call(one[0], sfx.bind(one[1]))
	# its army crumbles after it, one after another
	var k = 0
	for uid in s["uids"]:
		var w = widgets.get(uid)
		if not is_instance_valid(w):
			continue
		when.call(BREAKS + 0.12 + ARMY * k, func():
			if is_instance_valid(w) and is_instance_valid(layer):
				Deaths.break_up(layer, w, w.get_global_rect(), f.light.lerp(Color.WHITE, 0.4), uid, 1, 1.2)
				w.modulate.a = 0.0)
		k += 1

class Fall extends Control:
	const Deaths = preload("res://src/ui/drama/death_looks.gd")
	const Painted = preload("res://src/ui/vfx/painted_fx.gd")
	const Drama = preload("res://src/ui/drama/drama.gd")
	var art_file = ""
	var title = ""
	var region = ""
	var light = Color.WHITE
	var lines = []
	var flashes = true
	var home = Rect2()
	var goal = Rect2()
	var on_done = Callable()
	var words = null
	var halo = null
	var broken = false
	var texture = null      # held, or the picture cache may free it
	var now = 0.0:
		set(v):
			now = v
			queue_redraw()
			if words != null and v >= NAMED:
				words.queue_redraw()

	func finish():
		if on_done.is_valid():
			on_done.call()
		on_done = Callable()
		queue_free()

	func _gui_input(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and now > 0.3:
			accept_event()
			finish()   # seen it: straight on to the victory

	# Where the painting is now: out of its corner, then shaking harder with every crack.
	func _frame() -> Rect2:
		var k = clampf(now / RISES, 0.0, 1.0)
		var e = 1.0 - pow(1.0 - k, 3.0)
		var r = Rect2(home.position.lerp(goal.position, e), home.size.lerp(goal.size, e))
		var shake = 0.0
		for i in range(CRACKS.size()):
			if now >= CRACKS[i]:
				shake = 1.5 + 2.0 * i + 9.0 * exp(-(now - CRACKS[i]) * 9.0)
		if now > CRACKS[-1]:
			shake += 7.0 * (now - CRACKS[-1]) / (BREAKS - CRACKS[-1])
		r.position += Vector2(sin(now * 83.0), cos(now * 97.0)) * shake
		return r.grow(goal.size.x * 0.02 * clampf((now - RISES) / (BREAKS - RISES), 0.0, 1.0))

	func _source(area: Vector2) -> Rect2:
		var ts = Vector2(texture.get_size())
		var s = area / maxf(area.x / ts.x, area.y / ts.y)
		return Rect2(Vector2((ts.x - s.x) * 0.5, (ts.y - s.y) * CardWidget.art_focus(art_file, texture, area.x / area.y)), s)

	func shatter():
		if broken:
			return
		broken = true
		var r = _frame()
		var col = light
		if texture != null:
			var p = Deaths.Pieces.new()
			p.texture = texture
			p.frame = Rect2(Vector2.ZERO, r.size)
			p.source = _source(r.size)
			p.colour = Color.WHITE.lerp(col, 0.35)
			p.force = 2.6
			p.split(hash(title), 9 if Drama.full() else 5, 11 if Drama.full() else 6)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.size = r.size
			p.position = r.position
			add_child(p)
			var t = Drama.tween(p)
			t.tween_property(p, "k", 1.0, 1.35)
			t.tween_callback(p.queue_free)
		var c = global_position + r.get_center()
		var th = Entrance.theme(region)
		var tint = Drama.tint(col, 0.6)
		var w = r.size.y
		var all = [
			{"el": str(th["sheet"]), "tint": tint, "size": w * 1.9, "s0": 0.6, "s1": 1.35, "life": 1.1, "in": 0.04, "erode": [0.0, 1.0], "glow": 1.5, "radial": 1},
			{"el": "crack_burst", "tint": tint, "size": w * 1.7, "s0": 0.5, "s1": 1.3, "life": 0.6, "in": 0.03, "erode": [0.0, 1.0], "glow": 1.6, "radial": 1},
			{"el": str(th["ring"]), "tint": tint, "size": w * 2.4, "s0": 0.25, "s1": 1.25, "life": 0.9, "in": 0.05, "erode": [0.0, 1.0], "glow": 1.2, "radial": 1},
			{"el": str(th["rise"]), "tint": tint, "size": w * 1.3, "offset": [0.0, 30.0], "drift": [0, -70], "s0": 0.7, "s1": 1.2, "delay": 0.1, "life": 1.1, "in": 0.1, "erode": [0.0, 1.0], "glow": 1.1},
			{"el": str(th["bit"]), "tint": tint, "particles": Drama.pieces(60), "size": 26.0, "speed": [160.0, 720.0], "gravity": [0.0, 260.0], "angle": 180.0, "life": 1.6}]
		for l in all if Drama.full() else [all[0], all[2], all[4]]:
			Painted.put(self, c, l, 0.0)

	func _draw():
		if now <= 0.0:
			return
		var into = clampf(now / RISES, 0.0, 1.0)
		var out = clampf((LENGTH - now) / 0.35, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, 0.78 * into * out))
		var col = light
		if not broken:
			_draw_boss(_frame(), into, col)
		var hit = 0.0           # each crack lights the table for a moment, the break most of all
		for i in range(CRACKS.size()):
			if now >= CRACKS[i]:
				hit = maxf(hit, (0.1 + 0.05 * i) * exp(-(now - CRACKS[i]) * 11.0))
		if now >= BREAKS:
			hit = maxf(hit, 0.55 * exp(-(now - BREAKS) * 8.0))
		if flashes and hit > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(col.lerp(Color.WHITE, 0.7), hit))

	func _draw_boss(r: Rect2, into: float, col: Color):
		texture = CardWidget.texture_for(self, art_file, goal.size.x) if art_file != "" else null
		if halo == null:         # its light behind it, stronger as it gives way
			var g = Gradient.new()
			g.set_color(0, Color.WHITE)
			g.set_color(1, Color(1, 1, 1, 0))
			g.add_point(0.45, Color(1, 1, 1, 0.55))
			halo = GradientTexture2D.new()
			halo.gradient = g
			halo.fill = GradientTexture2D.FILL_RADIAL
			halo.fill_from = Vector2(0.5, 0.5)
			halo.fill_to = Vector2(1.0, 0.5)
		var give = clampf((now - CRACKS[0]) / (BREAKS - CRACKS[0]), 0.0, 1.0)
		draw_texture_rect(halo, r.grow(r.size.x * (0.45 + 0.35 * give)), false, Color(col, into * (0.35 + 0.5 * give)))
		draw_rect(r.grow(5), Color(0.03, 0.03, 0.07, into))
		if texture != null:
			var pale = 1.0 + (0.9 * smoothstep(CRACKS[-1], BREAKS, now) if flashes else 0.0)
			draw_texture_rect_region(texture, r, _source(r.size), Color(pale, pale, pale, into))
		draw_rect(r.grow(2), Color(0.86, 0.7, 0.4, into), false, 3.0)
		for l in lines:
			var since = now - CRACKS[l["at"]]
			if since < 0.0:
				continue
			var shown = clampf(since / 0.14, 0.0, 1.0) * (l["points"].size() - 1)
			var pts = PackedVector2Array()
			for j in range(l["points"].size()):
				if j > shown + 1.0:
					break
				var p = l["points"][j]
				if j > shown:
					p = l["points"][j - 1].lerp(p, shown - (j - 1))
				pts.append(r.position + p.clamp(Vector2.ZERO, Vector2.ONE) * r.size)
			if pts.size() < 2:
				continue
			var hot = 0.75 + 0.25 * sin(now * 31.0 + l["at"])
			draw_polyline(pts, Color(col, 0.3 * hot), 13.0, true)
			draw_polyline(pts, Color(col.lightened(0.3), 0.85), 5.0, true)
			draw_polyline(pts, Color(1.0, 0.98, 0.92, hot), 2.0, true)

# The boss's name, HAS FALLEN.
class Words extends Control:
	var fall = null

	func _draw():
		var since = fall.now - NAMED
		if since < 0.0:
			return
		var col = fall.light
		var out = clampf((LENGTH - fall.now) / 0.35, 0.0, 1.0)
		var a = clampf(since / 0.18, 0.0, 1.0) * out
		var font = UITheme.display(800, 2)
		var small = UITheme.display(700, 4)
		if font == null:
			font = ThemeDB.fallback_font
		if small == null:
			small = font
		var mid = size / 2.0
		var room = size.x - 2.0 * BLEED - 48.0
		var words = fall.title.to_upper()
		var fs = 62
		while fs > 22 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 2
		var tw = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var grow = 1.0 + 0.28 * pow(1.0 - clampf(since / 0.22, 0.0, 1.0), 2.0)   # it slams in
		var half = minf(room, maxf(tw + 80.0, 420.0)) / 2.0
		for i in range(12):     # a dark band behind it that fades out at both ends
			var x = -half + 2.0 * half * i / 12.0
			var d = absf(x + half / 12.0) / half
			draw_rect(Rect2(mid.x + x, mid.y - fs * 1.05, half / 6.0 + 1.0, fs * 2.25), Color(0.01, 0.01, 0.04, 0.8 * a * (1.0 - d * d)))
		var sweep = half * (1.0 - pow(1.0 - clampf(since / 0.5, 0.0, 1.0), 3.0))
		for y in [mid.y - fs * 1.05, mid.y + fs * 1.2]:
			draw_line(Vector2(mid.x - sweep, y), Vector2(mid.x + sweep, y), Color(col, 0.9 * a), 2.0, true)
		draw_set_transform(mid, 0.0, Vector2.ONE * grow)
		draw_string_outline(font, Vector2(-tw / 2.0, fs * 0.18), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.85 * a))
		draw_string(font, Vector2(-tw / 2.0, fs * 0.18), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.97, 0.93, 0.84, a))
		draw_set_transform(Vector2.ZERO)
		var under = "HAS FALLEN"
		var a2 = clampf((since - 0.22) / 0.25, 0.0, 1.0) * out
		var ss = maxi(18, int(fs * 0.42))
		var uw = small.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
		draw_string(small, Vector2(mid.x - uw / 2.0, mid.y + fs * 0.92), under, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(col.lightened(0.25), a2))
