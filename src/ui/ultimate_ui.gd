extends RefCounted
# What Ultimates and Chains (src/engine/heroics.gd) look like in a battle: the round Ultimate button whose ring fills,
# the five chain marks, and the cut-in when one goes off. Everything is drawn in code over the champion's own painting.
const UITheme = preload("res://src/ui/ui_theme.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const FaceCircle = preload("res://src/ui/face_circle.gd")
const TeamUI = preload("res://src/ui/team_ui.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const FULL = Color("#ffd76a")
const FILL = Color("#6fb4ff")
const FOE = Color("#ff6a5a")

# The words for the hover panel.
static func words(u: Dictionary, mine: bool) -> String:
	var left = int(u["need"]) - int(u["points"])
	var state = "Used this battle." if u["used"] else ("Ready!" if left <= 0 else "%d%% charged." % int(100.0 * int(u["points"]) / int(u["need"])))
	if u.has("toll"):   # Everburn (Averil): it never burns out
		var next = int(u["toll"]) if int(u.get("fired", 0)) > 0 else 0
		return "%s: %s\n%s\n%s It never burns out: %s." % ["Ultimate" if mine else "Enemy Ultimate", u["name"], u["text"],
			"Ready!" if left <= 0 else "%d%% charged." % int(100.0 * int(u["points"]) / int(u["need"])),
			"the next use costs %d Nexus health" % next if next > 0 else "this use is free, each later one costs %d Nexus health" % int(u["toll"])]
	return "%s: %s\n%s\n%s %s" % ["Ultimate" if mine else "Enemy Ultimate", u["name"], u["text"], state,
		("%s to charge it. Free, once a battle." % u["how"]) if mine else "Free, once a battle."]

class Meter extends Button:
	var art_file = ""
	var frac = 0.0
	var full = false
	var used = false
	var mine = true
	var team = false   # a partner stands ready to join in (src/ui/team_ui.gd)
	var clock = 0.0
	func setup(u: Dictionary, path: String, is_mine: bool, can: bool, d: float):
		name = "Ultimate%d" % (0 if is_mine else 1)
		art_file = path
		mine = is_mine
		used = u["used"]
		frac = clampf(float(u["points"]) / float(u["need"]), 0.0, 1.0)
		full = frac >= 1.0 and not used
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(d, d)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can else Control.CURSOR_ARROW
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		set_process(full and not UITheme.reduced_motion)
		return self
	func _process(delta):
		clock += delta
		queue_redraw()
	func _draw():
		var c = size / 2.0
		var r = size.x / 2.0 - size.x * 0.10
		var tone = FULL if mine else FOE
		var wave = 0.5 + 0.5 * sin(clock * 3.2)
		if full:
			for i in range(3):
				draw_circle(c, r + size.x * (0.05 + 0.035 * i) * (0.8 + 0.2 * wave), Color(tone, 0.16 - 0.04 * i))
		draw_circle(c, r + 3.0, Color(0.012, 0.018, 0.06, 0.96))
		FaceCircle.draw(self, art_file, c, r - 3.0, Color.WHITE if full else (Color(0.32, 0.34, 0.42) if used else Color(0.62, 0.66, 0.8)))
		var w = max(4.0, size.x * 0.065)
		draw_arc(c, r, 0, TAU, 56, Color(1, 1, 1, 0.10), w, true)
		if not used and frac > 0.0:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * frac, 56, tone if full else (FILL if mine else FOE.darkened(0.1)), w, true)
		if full:   # a glint runs round the ring
			var a = clock * 2.0
			draw_arc(c, r, a, a + 0.7, 14, Color(1, 1, 1, 0.75), w * 0.55, true)
		if is_hovered():
			draw_arc(c, r + w, 0, TAU, 56, Color(1, 1, 1, 0.35), 1.5, true)
		if size.x < (60.0 if mine else 70.0):
			return
		var f = UITheme.ui_font(700, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var t = "USED" if used else (("TEAM UP" if team else "ULTIMATE") if full else "%d%%" % int(frac * 100.0))
		var fs = 14 if full or used or size.x < 80.0 else 17
		var tw = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tag = Rect2(c.x - tw / 2.0 - 8.0, size.y - fs - 9.0, tw + 16.0, fs + 8.0)
		var sb = UITheme.box(Color(0.012, 0.018, 0.06, 0.94) if not full else tone, Color(tone, 0.8) if full else Color(1, 1, 1, 0.18), 1, 8)
		draw_style_box(sb, tag)
		draw_string(f, Vector2(tag.position.x + 8.0, tag.position.y + fs + 1.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1a1204") if full else Color("#c9d2ee"))

# On touch a tap on an Ultimate opens this beside it: its name, what it does, how it charges and, once it is full, the
# button that lets it go. A tap anywhere else (or Back) closes it.
class Card extends Button:
	const WIDE = 330.0
	var box = null
	var by = null
	var done = Callable()
	var use = Callable()

	# `team`: the pair's move instead (BattleScreen.team_words): {name, text, state, can, faces, both, alone}.
	func setup(ui, u: Dictionary, mine: bool, can: bool, meter: Control, let_go: Callable, shut: Callable, team := {}):
		name = "UltimateCard"
		flat = true
		focus_mode = Control.FOCUS_NONE
		z_index = 40
		set_meta("back", true)
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [SIDE_LEFT, SIDE_TOP]:   # over the page's margins too
			set_offset(side, -BLEED)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]:
			set_offset(side, BLEED)
		by = meter
		done = shut
		use = let_go if can else Callable()
		pressed.connect(_press)
		var tone = FULL if mine else FOE
		if not team.is_empty():
			use = let_go if team["can"] else Callable()
		box = PanelContainer.new()
		var sb = UITheme.box(Color(0.025, 0.035, 0.10, 0.98), Color(tone, 0.85), 2, 14)
		sb.set_content_margin_all(16)
		sb.shadow_color = Color(tone, 0.28)
		sb.shadow_size = 16
		box.add_theme_stylebox_override("panel", sb)
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(box)
		var col = VBoxContainer.new()
		col.custom_minimum_size.x = WIDE
		col.add_theme_constant_override("separation", 6)
		box.add_child(col)
		var used = bool(u["used"])
		var part = clampf(float(u["points"]) / float(u["need"]), 0.0, 1.0)
		var state = "USED THIS BATTLE" if used else ("READY" if part >= 1.0 else "%d%% CHARGED" % int(part * 100.0))
		var own = "YOUR ULTIMATE" if mine else "ENEMY ULTIMATE"
		if not team.is_empty():
			own = "TEAM ULTIMATE" if mine else "ENEMY TEAM ULTIMATE"
			state = team["both"]
		var cap = ui._add_label(col, "%s  -  %s" % [own, state], 13, Color(tone, 0.9))
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF
		var said = u if team.is_empty() else team
		var title = ui._add_label(col, str(said["name"]), 24, Color.WHITE)
		UITheme.heading(title, 24, Color.WHITE, 1, 800)
		for l in [title, ui._add_label(col, str(said["text"]), 17, UITheme.TEXT)]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = WIDE
		var more = []
		if not team.is_empty():
			more.append(str(team["state"]))
			if mine and TeamUI.waits(team, part, used, can):
				more.append("You can use it on your turn.")
		elif mine and not used and part < 1.0:
			more.append("%s to charge it." % str(u["how"]).trim_suffix("."))
		if not team.is_empty():
			pass
		elif u.has("toll"):   # Everburn (Averil): it never burns out
			more.append("It never burns out: %s." % ("the next use costs %d Nexus health" % int(u["toll"]) if int(u.get("fired", 0)) > 0 else "this use is free, each later one costs %d Nexus health" % int(u["toll"])))
		elif not used:
			more.append("Free, once a battle.")
		if team.is_empty() and mine and part >= 1.0 and not used and not can:
			more.append("You can use it on your turn.")
		if not more.is_empty():
			var l = ui._add_label(col, " ".join(PackedStringArray(more)), 14, UITheme.DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = WIDE
		if use.is_valid():
			var b = UITheme.primary(ui._add_button(col, "UNLEASH IT" if team.is_empty() else "UNLEASH TOGETHER", let_go))
			b.name = "UltimateGo"
			b.custom_minimum_size.y = 56
			if not team.is_empty():   # your own Ultimate is still there to choose
				var solo = ui._add_button(col, "ONLY %s" % str(u["name"]).to_upper(), team["alone"])
				solo.name = "UltimateAlone"
				solo.tooltip_text = "%s: %s" % [u["name"], u["text"]]
				solo.clip_text = true
				solo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				solo.custom_minimum_size = Vector2(WIDE, 48 if UITheme.touch else 38)
		_place()
		box.minimum_size_changed.connect(_place)
		if not UITheme.reduced_motion and is_inside_tree():
			box.modulate.a = 0.0
			create_tween().tween_property(box, "modulate:a", 1.0, 0.12)

	func _press():
		if use.is_valid() and is_instance_valid(by) and by.get_global_rect().grow(8.0).has_point(get_global_mouse_position()):
			use.call()   # the second tap on the Ultimate itself
		else:
			done.call()

	# Beside the medallion, above your thumb, always whole on the screen.
	func _place():
		if not is_instance_valid(by) or not is_inside_tree():
			return
		box.size = box.get_combined_minimum_size()
		var m = by.get_global_rect()
		var room = get_viewport_rect().size
		var at = Vector2(m.get_center().x - box.size.x / 2.0, m.position.y - box.size.y - 14.0)
		if at.y < 10.0:
			at.y = m.end.y + 14.0   # (the enemy's, near the top)
		at = at.clamp(Vector2(14, 10), (room - box.size - Vector2(14, 10)).max(Vector2(14, 10)))
		box.position = at - global_position

# The chain of cards played this round: a mark per card, the ones that pay are bigger diamonds.
class Chain extends Control:
	var n = 0
	var steps = []
	func setup(played: int, list: Array):
		name = "ChainMarks"
		n = played
		steps = list
		custom_minimum_size = Vector2(150, 22)
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_meta("tap_tip", true)
		var lines = ["Chain: cards you played this round (%d)" % played]
		for s in list:
			lines.append("%d cards: %s" % [int(s["at"]), s["text"]])
		tooltip_text = "\n".join(PackedStringArray(lines))
		return self
	func last_at() -> int:
		return int(steps[-1]["at"]) if not steps.is_empty() else 0
	func _draw():
		var most = last_at()
		if most == 0:
			return
		var gap = min(26.0, (size.x - 20.0) / max(1, most - 1))
		var x0 = (size.x - gap * (most - 1)) / 2.0
		var y = size.y / 2.0
		draw_line(Vector2(x0, y), Vector2(x0 + gap * (most - 1), y), Color(1, 1, 1, 0.12), 2.0)
		if n > 1:
			draw_line(Vector2(x0, y), Vector2(x0 + gap * (min(n, most) - 1), y), Color(FULL, 0.8), 2.0)
		for i in range(most):
			var pays = steps.any(func(s): return int(s["at"]) == i + 1)
			var c = Vector2(x0 + gap * i, y)
			var r = 8.0 if pays else 4.0
			var on = i < n
			var pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			draw_colored_polygon(pts, FULL if on else Color(0.05, 0.07, 0.17))
			pts.append(pts[0])
			draw_polyline(pts, FULL if on else (Color(FULL, 0.65) if pays else Color(1, 1, 1, 0.25)), 1.4, true)

# The cut-in: a slanted band across the screen with the champion's painting and the Ultimate's name.
const CUT_IN = 1.25      # seconds it shows
const BLEED = 90.0
const LEAD = 0.95        # and when what it does starts to land
class CutIn extends Control:
	var art_file = ""
	var title = ""
	var words = ""
	var mine = true
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var into = 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0)
		var out = clampf((t - 0.82) / 0.18, 0.0, 1.0)
		var a = into * (1.0 - out)
		var tone = FULL if mine else FOE
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55 * a))
		var h = min(size.y * 0.42, size.x * 0.42)
		var cy = size.y * 0.46
		var slant = h * 0.22
		var side = 1.0 if mine else -1.0
		var open = h * into * (1.0 - out)   # the band opens from its middle line and shuts again
		var top = cy - open / 2.0
		var low = cy + open / 2.0
		var band = PackedVector2Array([Vector2(0, top + slant * side * 0.5), Vector2(size.x, top - slant * side * 0.5), Vector2(size.x, low - slant * side * 0.5), Vector2(0, low + slant * side * 0.5)])
		if open < 4.0:
			return
		draw_colored_polygon(band, Color(0.02, 0.028, 0.08, 0.97))
		var tex = CardWidget.texture_for(self, art_file, 700.0) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var pw = min(size.x * 0.62, h * 1.9)
			var drift = (1.0 - into) * -160.0 * side + t * 26.0 * side
			var x0 = (drift - 60.0 if mine else size.x - pw + drift + 60.0)   # past the edge, so its side never shows
			var k = pw / ts.x
			var v0 = clampf(HeroPanel.face_top(art_file, tex) / ts.y + (h - open) / 2.0 / k / ts.y, 0.0, 1.0)
			var v1 = clampf(v0 + open / k / ts.y, 0.0, 1.0)
			var solid = pw * 0.62
			var xs = [x0, x0 + solid, x0 + pw] if mine else [x0, x0 + pw - solid, x0 + pw]
			var al = [1.0, 1.0, 0.0] if mine else [0.0, 1.0, 1.0]
			for i in range(2):
				var ya = func(x): return lerpf(slant * side * 0.5, -slant * side * 0.5, clampf(x / size.x, 0.0, 1.0))
				var ua = (xs[i] - x0) / pw
				var ub = (xs[i + 1] - x0) / pw
				draw_polygon(PackedVector2Array([Vector2(xs[i], top + ya.call(xs[i])), Vector2(xs[i + 1], top + ya.call(xs[i + 1])), Vector2(xs[i + 1], low + ya.call(xs[i + 1])), Vector2(xs[i], low + ya.call(xs[i]))]),
					PackedColorArray([Color(1, 1, 1, al[i]), Color(1, 1, 1, al[i + 1]), Color(1, 1, 1, al[i + 1]), Color(1, 1, 1, al[i])]),
					PackedVector2Array([Vector2(ua, v0), Vector2(ub, v0), Vector2(ub, v1), Vector2(ua, v1)]), tex)
		draw_line(band[0], band[1], tone, 3.0, true)
		draw_line(band[3], band[2], tone, 3.0, true)
		if open < h * 0.6:
			return
		var f = UITheme.display(800, 1)
		var g = UITheme.ui_font(600, 1)
		if f == null:
			f = ThemeDB.fallback_font
		if g == null:
			g = ThemeDB.fallback_font
		var room = size.x * 0.5
		var tx = size.x * 0.46 if mine else size.x * 0.04
		var fs = int(min(64.0, h * 0.2))
		while fs > 18 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 2
		var slide = (1.0 - into) * 120.0 * side
		draw_string(g, Vector2(tx + slide, cy - fs * 0.75), "ULTIMATE" if mine else "ENEMY ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(tone, a))
		draw_string_outline(f, Vector2(tx + slide, cy + fs * 0.3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.7 * a))
		draw_string(f, Vector2(tx + slide, cy + fs * 0.3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))
		draw_multiline_string(g, Vector2(tx + slide, cy + fs * 0.3 + 28.0), words, HORIZONTAL_ALIGNMENT_LEFT, room, 17, 3, Color("#d6def5", a))

# The steps these add to a battle's animation plan (BattleFx.plan): an Ultimate is shown first and what it does lands
# after it; a paying chain is called out over the table; a bar that fills says so.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var lead = 0.0
	var more = []
	for e in events:
		match str(e.get("t", "")):
			"ultimate":
				more.append({"anim": "ultimate", "at": lead, "side": int(e["p"]), "mine": int(e["p"]) == 0, "name": e["name"], "text": e["text"], "card": e["card"], "full": full, "lead": LEAD})
				if e.has("with"):   # two champions together
					more[-1].merge({"with": e["with"], "pair": e["pair"], "lead": TeamUI.LEAD}, true)
				lead += more[-1]["lead"]
			"chain":
				more.append({"anim": "chain", "at": 0.35, "side": int(e["p"]), "n": int(e["at"]), "text": e["text"], "full": full})
			"ult_ready":
				more.append({"anim": "ult_ready", "at": 0.4, "side": int(e["p"])})
			"partner_ready":
				more.append({"anim": "ult_ready", "at": 0.4, "side": int(e["p"]), "partner": str(e["card"])})
			"team_ready":
				more.append({"anim": "team_ready", "at": 0.55, "side": int(e["p"]), "pair": e["pair"], "name": str(e["name"]), "full": full})
	if more.is_empty():
		return out
	if lead > 0.0:
		for st in out:
			st["at"] = float(st["at"]) + lead
	return more + out

static func cut_in(layer: Control, path: String, step: Dictionary, at: float, speed_tween: Callable):
	var c = CutIn.new()
	c.name = "UltimateCutIn"
	c.art_file = path
	c.title = str(step["name"]).to_upper()
	c.words = str(step["text"])
	c.mine = bool(step.get("mine", true))
	layer.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # out over the page's margins, to the window's own edges
		c.set_offset(side, -BLEED)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		c.set_offset(side, BLEED)
	c.z_index = 30
	var tw = speed_tween.call(c)
	if at > 0.0:
		tw.tween_interval(at)
	tw.tween_property(c, "t", 1.0, CUT_IN)
	tw.tween_callback(c.queue_free)
