extends RefCounted
# Full-screen rewards (PoC look and feel, part 6, 2026-12-06, Thomas: match the game feel of card roguelikes):
# the reward page has the whole screen, the offered cards are drawn big in the middle, powers and relics are round
# medallions with their picture in a rarity ring and their words under it, and Reroll and Skip sit under them.
# The medallions turn over like the cards (RewardReveal calls set_face_down). Our own drawing, no borrowed frames.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const MEDALLION = Vector2(232, 300)   # a power or relic medallion at size 1
const GROW_MAX = 1.75                 # how much bigger than size 1 the choices may be drawn on a roomy page (1.45 until UI pass 29: a 1080p page had a third of its height to spare)
const GAP = 34
const RARITY_COLORS = {"common": Color(0.78, 0.82, 0.9), "rare": Color(0.45, 0.70, 1.0), "epic": Color(0.80, 0.50, 1.0), "legendary": Color("#f3d48a")}

# Reward kinds drawn as medallions.
static func uses_medallion(kind) -> bool:
	return kind in ["power", "relic", "ultimate"]

# How much bigger than size 1 `count` choices of `base` size may be drawn in `room` (1.0 to GROW_MAX); only the
# simple kinds grow (cards, boss loot, powers, relics), the framed kinds keep their size.
# `least`: smaller than size 1 only where the fit of the row can't shrink them (an upright phone's two rows of cards).
static func grow(kind, count, room: Vector2, base: Vector2, least := 1.0) -> float:
	if not kind in ["card", "loot", "power", "relic"] or count <= 0:
		return 1.0
	var by_h = (room.y - 14.0) / base.y
	var by_w = (room.x - GAP * (count - 1)) / (base.x * count)
	return clamp(snappedf(min(by_h, by_w) - 0.005, 0.01), least, GROW_MAX)

# Taking a reward (PoC and astralab both send the chosen card off to your deck): the chosen card or medallion is
# lifted off the reward page before the page goes, so it lives on while the next page comes in, then it pops, flies
# to the run drawer's button (or off the bottom of the screen) shrinking and fading, and is freed. Full effects only.
const TAKE_POP = 0.14
const TAKE_FLY = 0.48

# A first tap chooses a reward (game feel round 6: it used to snap): the others sink to DIM over PICK_TIME and the
# chosen one flashes bright and settles, so the choice reads as a move rather than a recolour.
const PICK_TIME = 0.16
const DIM = Color(0.55, 0.57, 0.68)
const PICK_FLASH = Color(1.35, 1.3, 1.1)

static func mark_pick(faces, i):
	for j in range(faces.size()):
		var f = faces[j]
		if not is_instance_valid(f):
			continue
		if "mark" in f and f.mark in ["offer", "selected"]:
			f.mark = "selected" if j == i else "offer"
			f.queue_redraw()
		var goal = Color.WHITE if j == i else DIM
		if not f.is_inside_tree() or UITheme.reduced_motion:
			f.modulate = goal
			continue
		if f.has_meta("pick_tween"):
			var old = f.get_meta("pick_tween")
			if old is Tween and old.is_valid():
				old.kill()
		var t = f.create_tween()
		if j == i:
			t.tween_property(f, "modulate", PICK_FLASH, PICK_TIME * 0.4).set_ease(Tween.EASE_OUT)
			t.tween_property(f, "modulate", goal, PICK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			t.tween_property(f, "modulate", goal, PICK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		f.set_meta("pick_tween", t)

static func take_away(ui, w) -> Variant:
	if not is_instance_valid(w) or not w.is_inside_tree() or not is_instance_valid(ui) or not ui.is_inside_tree():
		return null
	if ui.has_method("effects_level") and ui.effects_level() != "full":
		return null
	if UITheme.reduced_motion:
		return null
	if ui.has_method("_hide_inspect"):
		ui._hide_inspect()
	if w.has_meta("pick_tween") and w.get_meta("pick_tween") is Tween and w.get_meta("pick_tween").is_valid():
		w.get_meta("pick_tween").kill()   # a quick second tap: the pick flash must not fight the flight's light
	if w.has_method("stop_lift"):
		w.stop_lift()   # a hand-style hover lift would tween it back to its old place on the page
	if "lift_home" in w:
		w.lift_home = null
	var at = w.global_position
	w.get_parent().remove_child(w)
	ui.add_child(w)
	w.global_position = at
	w.z_index = 60
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w is BaseButton:
		w.disabled = true
	return w

static func fly_home(ui, w):
	if not is_instance_valid(w):
		return
	w.pivot_offset = w.size / 2
	var t = w.create_tween()
	t.tween_property(w, "scale", Vector2.ONE * 1.1, TAKE_POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(w, "modulate", Color(1.5, 1.4, 1.15), TAKE_POP)
	# the next page has been laid out by the time the pop ends: aim at its DECK & POWERS button then
	t.tween_callback(func(): _fly(ui, w))

static func home_point(ui) -> Vector2:
	var to = Vector2(ui.size.x / 2, ui.size.y + 200.0)
	var page = ui.get("screen_root")
	var drawer = page.find_child("RunPanelToggle", true, false) if page != null and is_instance_valid(page) else null
	if drawer is Control and drawer.is_visible_in_tree() and drawer.size.x > 0:
		to = drawer.get_global_rect().get_center()
	return to

static func _fly(ui, w):
	if not is_instance_valid(w) or not is_instance_valid(ui):
		return
	var from = w.global_position
	var goal = home_point(ui) - w.size / 2
	var t = w.create_tween()
	t.tween_method(func(k):
		if not is_instance_valid(w):
			return
		var e = k * k * (3.0 - 2.0 * k)
		var arc = Vector2(0, -90.0 * sin(PI * k))
		w.global_position = from.lerp(goal, e) + arc
		w.scale = Vector2.ONE * lerp(1.1, 0.14, e)
		w.rotation_degrees = 14.0 * e
		var lit = lerp(1.5, 1.0, min(1.0, k * 2.0))
		w.modulate = Color(lit, lit * 0.95, lit * 0.8, 1.0 - pow(k, 4)), 0.0, 1.0, TAKE_FLY)
	t.tween_callback(w.queue_free)

# A power or relic to choose: a round picture in a ring of its rarity colour, its name, rarity and words below.
class PowerMedallion extends Button:
	var title = ""
	var subtitle = ""
	var body = ""
	var rarity = "common"
	var art_file = ""
	var face_down = false
	var _tex = null   # held here: the shared picture cache may drop it while this medallion still draws it
	var _words = null
	var wide = false   # upright phones (UI pass 73): one a row, the disc on the left and the words beside it

	func setup(info: Dictionary, rarity_name, box: Vector2, wide_row = false) -> Button:
		wide = wide_row
		title = str(info.get("name", ""))
		subtitle = str(info.get("subtitle", ""))
		body = str(info.get("text", "")).replace("\n\n", "\n")   # (an empty line cost a quest relic its last words)
		rarity = rarity_name if RARITY_COLORS.has(rarity_name) else "common"
		art_file = str(info.get("art_file", ""))
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = box
		size = box
		name = "Medallion"
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		if wide:
			_build_wide_words(box)
		else:
			_build_words(box)
		return self

	func ring_colour() -> Color:
		return RARITY_COLORS[rarity]

	# A wide medallion's disc: at the left, as tall as the row allows.
	static func wide_disc(box: Vector2) -> Array:
		var r = min(box.y * 0.40, box.x * 0.2)
		return [Vector2(r + 14.0, box.y / 2.0), r]

	func _disc() -> Array:
		return wide_disc(size) if wide else disc(size)

	# The words of a wide medallion, left-aligned in the plate beside the disc, as big as they fit.
	const WIDE_TEXT = 16
	func _build_wide_words(box):
		var d = wide_disc(box)
		var left = d[0].x + d[1] + 18.0
		var col = VBoxContainer.new()
		col.name = "MedallionWords"
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		col.position = Vector2(left, 12.0)
		col.size = Vector2(box.x - left - 14.0, box.y - 24.0)
		col.clip_contents = true
		add_child(col)
		var sub = _label(col, subtitle.to_upper(), 12)
		sub.name = "MedallionRarity"
		sub.add_theme_color_override("font_color", ring_colour().lerp(Color.WHITE, 0.15))
		var n = _label(col, title.to_upper(), 18)
		UITheme.heading(n, 18, UITheme.GOLD_BRIGHT, 1, 700)
		n.name = "MedallionName"
		var w = _label(col, body, WIDE_TEXT)
		w.name = "MedallionText"
		w.add_theme_color_override("font_color", UITheme.TEXT)
		w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		w.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for l in [sub, n, w]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var size_now = fit_words(col, [sub, n], w)
		# the words sit in the middle of the row: the column is only as tall as they are
		var width = col.size.x
		var tall = text_height(sub, width) + text_height(n, width) + text_height(w, width, size_now) + 6.0
		var top = clamp((box.y - tall) / 2.0, 12.0, box.y / 2.0)
		col.position.y = top
		col.size.y = box.y - 2.0 * top
		_words = col

	# The disc: centre and radius inside a box of `box` size.
	static func disc(box: Vector2) -> Array:
		var r = box.x * 0.36
		return [Vector2(box.x / 2.0, r + box.x * 0.05), r]

	func _build_words(box):
		var s = box.x / MEDALLION.x
		var d = disc(box)
		var top = d[0].y + d[1] + 8.0 * s
		var col = VBoxContainer.new()
		col.name = "MedallionWords"
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", int(round(2 * s)))
		col.position = Vector2(10 * s, top)
		col.size = Vector2(box.x - 20 * s, box.y - top - 8 * s)
		col.clip_contents = true
		add_child(col)
		var n = _label(col, title.to_upper(), max(11, int(round(15 * s))))
		UITheme.heading(n, max(11, int(round(15 * s))), UITheme.GOLD_BRIGHT, 1, 700)
		n.name = "MedallionName"
		var sub = _label(col, subtitle.to_upper(), max(9, int(round(10 * s))))
		sub.name = "MedallionRarity"
		sub.add_theme_color_override("font_color", ring_colour().lerp(Color.WHITE, 0.15))
		var w = _label(col, body, max(11, int(round(13 * s))))
		w.name = "MedallionText"
		w.add_theme_color_override("font_color", UITheme.TEXT)
		w.size_flags_vertical = Control.SIZE_EXPAND_FILL
		w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		fit_words(col, [n, sub], w)
		_words = col

	# The words get smaller letters until all of them show (the longer power texts of the overhaul ended in "..."),
	# down to WORDS_MIN. Worked out from the font, so it also holds before the medallion is on screen.
	const WORDS_MIN = 9
	static func fit_words(col, above: Array, words) -> int:
		var width = col.size.x
		var room = col.size.y
		for l in above:
			room -= text_height(l, width) + col.get_theme_constant("separation")
		var font_size = words.get_theme_font_size("font_size")
		while font_size > WORDS_MIN and text_height(words, width, font_size) > room:
			font_size -= 1
		words.add_theme_font_size_override("font_size", font_size)
		return font_size

	static func text_height(label, width, font_size = 0) -> float:
		var font = label.get_theme_font("font")
		if font_size <= 0:
			font_size = label.get_theme_font_size("font_size")
		var line = font.get_height(font_size)
		var lines = 1.0
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			lines = max(1.0, round(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y / line))
		return lines * line + (lines - 1.0) * label.get_theme_constant("line_spacing")

	func _label(parent, t, font_size) -> Label:
		var l = Label.new()
		l.text = t
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 10
		l.add_theme_font_size_override("font_size", font_size)
		parent.add_child(l)
		return l

	# Face down (the reveal turns it over): the back of a medallion, no words.
	func set_face_down(v):
		face_down = v
		if _words != null:
			_words.visible = not v
		queue_redraw()

	func _picture() -> Variant:
		if _tex != null or art_file == "":
			return _tex
		CardWidget.pending_art = false
		_tex = CardWidget.card_texture(art_file, 256, is_inside_tree())
		if _tex == null and CardWidget.pending_art:
			set_process(true)
		return _tex

	func _ready():
		set_process(false)

	func _process(_delta):
		if _picture() != null:
			set_process(false)
			queue_redraw()

	func _draw():
		var box = size
		var s = box.x / MEDALLION.x
		var d = _disc()
		var c: Vector2 = d[0]
		var r: float = d[1]
		var rc = ring_colour()
		var hot = is_hovered() and not face_down
		if wide:
			s = box.y / (MEDALLION.x * 0.85)
		# the plate under the words (wide: from the disc's middle to the right edge)
		if wide and not face_down:
			var wp = StyleBoxFlat.new()
			wp.bg_color = Color(0.03, 0.04, 0.10, 0.92)
			wp.border_color = Color(rc, 0.75 if hot else 0.45)
			wp.set_border_width_all(2)
			wp.set_corner_radius_all(12)
			wp.corner_detail = 1   # cut corners, as every panel has
			wp.shadow_color = Color(0, 0, 0, 0.55)
			wp.shadow_size = 10
			draw_style_box(wp, Rect2(Vector2(c.x, 4.0), Vector2(box.x - c.x - 4.0, box.y - 8.0)))
		elif not face_down:
			var plate = StyleBoxFlat.new()
			plate.bg_color = Color(0.03, 0.04, 0.10, 0.92)
			plate.border_color = Color(rc, 0.75 if hot else 0.45)
			plate.set_border_width_all(max(1, int(round(1.5 * s))))
			plate.set_corner_radius_all(int(12 * s))
			plate.corner_detail = 1
			plate.shadow_color = Color(0, 0, 0, 0.55)
			plate.shadow_size = int(10 * s)
			draw_style_box(plate, Rect2(Vector2(2 * s, c.y + r * 0.45), Vector2(box.x - 4 * s, box.y - c.y - r * 0.45 - 2 * s)))
		# glow behind the disc
		for i in range(6):
			# (face down it is gold for every rarity: only the reveal's own glow may tell)
			draw_circle(c, r + (16 - i * 2.5) * s, Color(UITheme.GOLD if face_down else rc, (0.05 if not hot else 0.09) + i * 0.012))
		if face_down:
			draw_circle(c, r, Color("#0b1330"))
			draw_circle(c, r * 0.78, Color("#101b44"))
			_star(c, r * 0.55, UITheme.GOLD)
			draw_arc(c, r * 0.78, 0, TAU, 64, Color(UITheme.GOLD, 0.6), 2.0 * s, true)
			draw_arc(c, r, 0, TAU, 72, UITheme.GOLD, 5.0 * s, true)
			return
		var tex = _picture()
		if tex != null:
			_textured_disc(tex, c, r - 3 * s, Color(1.1, 1.08, 1.04) if hot else Color.WHITE)
		else:
			draw_circle(c, r, rc.darkened(0.75))
		# inner shade at the rim, then the ring: a dark band, the rarity colour and a thin gold edge
		for i in range(5):
			draw_arc(c, r - (4 + i * 3) * s, 0, TAU, 64, Color(0, 0, 0, 0.16 - i * 0.03), 3.0 * s, true)
		draw_arc(c, r + 1 * s, 0, TAU, 72, Color("#0a0d18"), 7.0 * s, true)
		draw_arc(c, r + 1 * s, 0, TAU, 72, rc, 4.0 * s, true)
		draw_arc(c, r + 6 * s, 0, TAU, 72, Color(UITheme.GOLD, 0.85), 1.5 * s, true)
		# four small gems on the ring in the rarity colour
		for k in range(4):
			var at = c + Vector2.UP.rotated(TAU * k / 4.0) * (r + 1 * s)
			var g = 5.0 * s
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -g), at + Vector2(g, 0), at + Vector2(0, g), at + Vector2(-g, 0)]), rc.lightened(0.2))
			draw_polyline(PackedVector2Array([at + Vector2(0, -g), at + Vector2(g, 0), at + Vector2(0, g), at + Vector2(-g, 0), at + Vector2(0, -g)]), Color("#0a0d18"), 1.0, true)

	# The picture cut to a circle (a square from its middle).
	func _textured_disc(tex, c, r, tint):
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		var ts = tex.get_size()
		var side = min(ts.x, ts.y)
		var origin = Vector2((ts.x - side) / 2.0, (ts.y - side) * 0.3)
		for i in range(64):
			var dir = Vector2.RIGHT.rotated(TAU * i / 64.0)
			pts.append(c + dir * r)
			var px = origin + (Vector2(0.5, 0.5) + dir * 0.5) * side
			uvs.append(Vector2(px.x / ts.x, px.y / ts.y))
			cols.append(tint)
		draw_polygon(pts, cols, uvs, tex)

	func _star(c, r, col):
		var pts = PackedVector2Array()
		for i in range(16):
			var rr = r if i % 2 == 0 else r * 0.38
			pts.append(c + Vector2.UP.rotated(TAU * i / 16.0) * rr)
		draw_colored_polygon(pts, Color(col, 0.85))

# ---------- end-of-run XP bar ----------

# How the XP bar fills from `before_xp` to `after_xp` total XP. totals[n - 1] is the total XP that level n needs
# (totals[0] = 0, one entry per level up to the top level). One segment per level the bar passes through:
# {"level", "from", "to", "up"} where from/to are 0..1 of that level and "up" means it fills and levels up.
static func xp_segments(before_xp, after_xp, totals: Array) -> Array:
	var out = []
	var top = totals.size()
	if top == 0:
		return out
	var xp = int(before_xp)
	after_xp = max(int(after_xp), xp)
	while out.size() < 60:
		var lvl = _level_at(xp, totals)
		if lvl >= top:
			out.append({"level": top, "from": 1.0, "to": 1.0, "up": false})
			break
		var lo = float(totals[lvl - 1])
		var hi = float(totals[lvl])
		var span = max(1.0, hi - lo)
		var from = clamp((xp - lo) / span, 0.0, 1.0)
		if after_xp >= hi:
			out.append({"level": lvl, "from": from, "to": 1.0, "up": true})
			xp = int(hi)
		else:
			out.append({"level": lvl, "from": from, "to": clamp((after_xp - lo) / span, 0.0, 1.0), "up": false})
			break
	return out

static func _level_at(xp, totals) -> int:
	var lvl = 1
	while lvl < totals.size() and xp >= int(totals[lvl]):
		lvl += 1
	return lvl

# The XP bar: a level badge and a gold bar that fills through every level reached, flashing and popping LEVEL UP at
# each one, while the "+N XP" label counts up. value (0..1000 of the level shown at the end) is what the bar shows
# once done, like a ProgressBar's (tests read it).
class XpFill extends Control:
	var segments = []
	var gained = 0
	var count_label = null   # a Label whose text counts up "+N XP" during the fill
	var sound = Callable()
	var level_sound = "reward"   # the sound of each level reached (the run's champion's own level-up sting)
	var value = 0.0
	var level = 1
	var badge_offset = 0   # the badge shows level + this (Mastery ranks start at 0)
	var up_word = "LEVEL UP!"
	var tint = UITheme.GOLD
	var on_level = Callable()   # called with the new level each time the fill crosses one (the page's name line follows)
	var on_done = Callable()    # called once when the fill ends (the page shows what was reached)
	var _seg = 0
	var _t = 0.0
	var _flash = 0.0
	var _pop = 0.0
	var _done = false
	var _start_delay = 0.35

	# Seconds each segment of the fill takes: about 1.1 s for a plain fill, quicker per level when many level up.
	static func segment_time(count) -> float:
		return clamp(2.6 / max(1, count), 0.35, 1.1)

	func setup(segs: Array, gained_xp: int, animate: bool) -> Control:
		name = "XpBar"
		segments = segs
		gained = gained_xp
		custom_minimum_size = Vector2(0, 40)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if segments.is_empty():
			segments = [{"level": 1, "from": 0.0, "to": 0.0, "up": false}]
		level = int(segments[0]["level"])
		value = float(segments[0]["from"]) * 1000.0
		if not animate:
			finish()
		return self

	func fill() -> float:
		return value / 1000.0

	func finish():
		var last = segments[-1]
		level = int(last["level"])
		value = float(last["to"]) * 1000.0
		_seg = segments.size()
		_done = true
		if count_label != null:
			count_label.text = "+%d XP" % gained
		set_process(false)
		queue_redraw()

	func _ready():
		set_process(not _done)

	func _process(delta):
		_flash = max(0.0, _flash - delta * 2.5)
		_pop = max(0.0, _pop - delta * 1.4)
		if _done:
			if _flash <= 0.0 and _pop <= 0.0:
				set_process(false)
			queue_redraw()
			return
		if _start_delay > 0.0:
			_start_delay -= delta
			return
		var per = segment_time(segments.size())
		_t += delta / per
		var s = segments[_seg]
		var f = 1.0 - pow(1.0 - clamp(_t, 0.0, 1.0), 2.0)
		value = lerp(float(s["from"]), float(s["to"]), f) * 1000.0
		if count_label != null:
			var whole = (float(_seg) + clamp(_t, 0.0, 1.0)) / segments.size()
			count_label.text = "+%d XP" % int(round(gained * whole))
		if _t >= 1.0:
			_t = 0.0
			if s["up"]:
				_flash = 1.0
				_pop = 1.0
				level = int(s["level"]) + 1
				if sound.is_valid():
					sound.call(level_sound)
				if on_level.is_valid():
					on_level.call(level)
			_seg += 1
			if _seg >= segments.size():
				_done = true
				var last = segments[-1]
				value = float(last["to"]) * 1000.0
				if count_label != null:
					count_label.text = "+%d XP" % gained
				if on_done.is_valid():
					on_done.call()
			else:
				value = float(segments[_seg]["from"]) * 1000.0
		queue_redraw()

	func _draw():
		var h = size.y
		var badge_r = h * 0.42
		var bc = Vector2(badge_r + 2, h / 2)
		var x0 = bc.x + badge_r + 10
		var bar = Rect2(Vector2(x0, h / 2 - 8), Vector2(max(10.0, size.x - x0 - 4), 16))
		# the bar's track and ticks
		var track = StyleBoxFlat.new()
		track.bg_color = Color(0.02, 0.03, 0.08, 0.95)
		track.border_color = Color(UITheme.GOLD_DIM, 0.8)
		track.set_border_width_all(1)
		track.set_corner_radius_all(8)
		draw_style_box(track, bar)
		var inner = bar.grow(-3)
		var w = inner.size.x * clamp(fill(), 0.0, 1.0)
		if w > 1.0:
			var full = StyleBoxFlat.new()
			full.bg_color = tint
			full.set_corner_radius_all(5)
			draw_style_box(full, Rect2(inner.position, Vector2(w, inner.size.y)))
			draw_rect(Rect2(inner.position + Vector2(3, 1), Vector2(max(0.0, w - 6), inner.size.y * 0.35)), Color(1, 0.95, 0.75, 0.45))
			# a bright tip while it fills
			if not _done:
				draw_circle(Vector2(inner.position.x + w, inner.get_center().y), 7, Color(1, 0.95, 0.7, 0.55))
		for k in range(1, 10):
			var tx = inner.position.x + inner.size.x * k / 10.0
			draw_line(Vector2(tx, inner.position.y + 2), Vector2(tx, inner.end.y - 2), Color(0, 0, 0, 0.25), 1.0)
		if _flash > 0.0:
			var glow = StyleBoxFlat.new()
			glow.bg_color = Color(1, 0.95, 0.75, 0.6 * _flash)
			glow.set_corner_radius_all(8)
			glow.shadow_color = Color(UITheme.GOLD_BRIGHT, 0.6 * _flash)
			glow.shadow_size = int(14 * _flash)
			draw_style_box(glow, bar)
		# the level badge, popping at a level-up
		var r = badge_r * (1.0 + 0.25 * sin(_pop * PI))
		draw_circle(bc, r + 3, Color(UITheme.GOLD_BRIGHT, 0.25 + 0.5 * _pop))
		draw_circle(bc, r, Color("#0b1330"))
		draw_arc(bc, r, 0, TAU, 48, tint, 2.5, true)
		var font = UITheme.ui_font(600, 1)
		if font == null:
			font = get_theme_default_font()
		var fs = int(r * 0.95)
		var txt = str(level + badge_offset)
		var ts = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, bc + Vector2(-ts.x / 2, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT)
		if _pop > 0.0:
			var up = up_word
			var ufs = 18
			var us = font.get_string_size(up, HORIZONTAL_ALIGNMENT_LEFT, -1, ufs)
			var at = Vector2(bar.position.x + bar.size.x * clamp(fill(), 0.1, 0.9) - us.x / 2, bar.position.y - 6 - (1.0 - _pop) * 14)
			draw_string(font, at, up, HORIZONTAL_ALIGNMENT_LEFT, -1, ufs, Color(UITheme.GOLD_BRIGHT, _pop))
