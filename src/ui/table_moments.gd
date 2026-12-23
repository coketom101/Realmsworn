extends RefCounted
# Moments around a battle that card battlers make a fuss of (PoC look and feel, part 3, 2026-12-06): the opening
# hand (a heading and a clear swap mark on each card going back) and the end of a battle (a result screen over the
# table: a dark veil, a crest, VICTORY or DEFEAT across it and a line on how it went). All drawn in code, our own
# design. The pure parts are tested (tests/suites/poc_battle_feel.gd).
const UITheme = preload("res://src/ui/ui_theme.gd")

# ---------- mulligan ----------

static func mulligan_caption(picked) -> String:
	if picked <= 0:
		return "CHOOSE CARDS TO SWAP"
	return "%d CARD%s WILL BE SWAPPED" % [picked, "" if picked == 1 else "S"]

# PoC layout (2026-12-08): a big title over the opening hand with a smaller line under it, our own words.
static func mulligan_heading(picked) -> Control:
	var box = VBoxContainer.new()
	box.name = "MulliganHeading"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 0)
	var title = Label.new()
	title.name = "MulliganTitle"
	title.text = "OPENING HAND"
	var big = 30 if UITheme.phone_battle else 44
	UITheme.heading(title, big, Color("#e9dcc3"), 3, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 8)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var sub = Label.new()
	sub.name = "MulliganCaption"
	sub.text = mulligan_caption(picked)
	UITheme.heading(sub, 16 if UITheme.phone_battle else 20, Color("#e9dcc3") if picked <= 0 else Color("#ffb38a"), 2, 700)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("outline_size", 6)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub)
	return box

# The button under each opening card: SWAP sends it back; once picked it turns ember and says KEEP (tap to keep it).
static func swap_button(picked) -> Button:
	var b = Button.new()
	b.text = "KEEP" if picked else "SWAP"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Keep this card after all" if picked else "Send this card back for a new one"
	var f = UITheme.display(800, 3)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", UITheme.fs(15))
	var fill = Color("#5a2a14") if picked else Color("#2b2620")
	var rim = Color("#ff9a5a") if picked else Color("#8a6a3a")
	for st in ["normal", "hover", "pressed"]:
		var box = UITheme.box(fill.lightened(0.12) if st == "hover" else fill, rim.lightened(0.2) if st == "hover" else rim, 2, 6)
		box.shadow_color = Color(0, 0, 0, 0.5)
		box.shadow_size = 6
		b.add_theme_stylebox_override(st, box)
	b.add_theme_color_override("font_color", Color("#ffd2b0") if picked else Color("#e9dcc3"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b

# Who has the attack token in round 1, under the opening hand.
static func first_line(you_first) -> Label:
	var l = Label.new()
	l.name = "MulliganFirst"
	l.text = "YOU ATTACK FIRST" if you_first else "THE ENEMY ATTACKS FIRST"
	UITheme.heading(l, 16 if UITheme.phone_battle else 22, Color("#e9dcc3"), 2, 700)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# A card going back: the card darkens, a ring of two turning arrows sits on it and SWAP underneath.
class SwapMark extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var spin = 0.0

	func _init():
		name = "SwapMark"

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # fills its card; never set size with these anchors

	func _process(delta):
		spin = fmod(spin + delta * 0.6, TAU)
		queue_redraw()

	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		draw_rect(r.grow(-3), Color(0.03, 0.02, 0.06, 0.55))
		var c = size / 2 + Vector2(0, -size.y * 0.06)
		var rad = min(size.x, size.y) * 0.3
		var col = Color("#ff9a5a")
		draw_circle(c, rad + 12, Color(0, 0, 0, 0.6))
		for k in range(2):
			var a0 = spin + k * PI + 0.35
			var a1 = a0 + PI - 0.9
			draw_arc(c, rad, a0, a1, 24, col, 5.0, true)
			# arrow head at the end of each arc
			var tip = c + Vector2(cos(a1), sin(a1)) * rad
			var along = Vector2(-sin(a1), cos(a1))
			var out = Vector2(cos(a1), sin(a1))
			draw_colored_polygon(PackedVector2Array([tip + along * 11, tip + out * 8 - along * 2, tip - out * 8 - along * 2]), col)
		var font = UITheme.display(800, 4)
		if font == null:
			font = get_theme_default_font()
		var fs = 15
		var w = font.get_string_size("SWAP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos = Vector2(size.x / 2 - w / 2, c.y + font.get_ascent(fs) * 0.36)
		draw_string_outline(font, pos, "SWAP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
		draw_string(font, pos, "SWAP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		draw_rect(r.grow(-2), Color(col, 0.9), false, 3.0)

# ---------- result ----------

# What the result screen says: {title, line, win, draw, feats}. game: a Combat that is over; me: your side.
static func result_of(game, me) -> Dictionary:
	var draw = int(game.winner) == 2
	var win = int(game.winner) == me
	var mine = game.players[me]
	var theirs = game.players[1 - me]
	var line = ""
	if draw:
		line = "Both Nexuses fell in round %d." % int(game.round_num)
	elif win:
		line = "Won in round %d with %d Nexus health left." % [int(game.round_num), max(0, int(mine["nexus"]))]
		if int(theirs["nexus"]) > 0:
			line = "Won in round %d. The enemy's Nexus still stood at %d." % [int(game.round_num), int(theirs["nexus"])]
		if str(game.mission.get("state", "")) == "won":   # a battle with a mission (src/engine/mission.gd)
			line = "%s, in round %d." % [str(game.mission.get("won", "Mission done")), int(game.round_num)]
	else:
		line = "Fell in round %d. The enemy's Nexus had %d left." % [int(game.round_num), max(0, int(theirs["nexus"]))]
	# feats the result screen shows as chips: a win without any damage to your Nexus is FLAWLESS
	var feats = []
	var stood = bool(mine["persist"].get("last_stand", false))   # it came to a last stand (src/engine/last_stand.gd)
	if stood:
		if win:
			feats.append({"text": "LAST STAND", "sub": "Won in the final round"})
			line = "Beaten, and still standing: won in the final round."
		elif not draw:
			line = "Your last stand fell. The enemy's Nexus had %d left." % max(0, int(theirs["nexus"]))
	if win and not stood and int(mine.get("nexus_lost", 0)) == 0:
		feats.append({"text": "FLAWLESS", "sub": ""})
	if bool(game.get("fled")):   # a golden foe that got away (src/adventure/gilded.gd): no win, no loss
		return {"title": "IT GOT AWAY", "line": "The golden foe fled at the end of round %d." % int(game.round_num), "win": true, "draw": false, "feats": [], "fled": true}
	return {"title": "DRAW" if draw else ("VICTORY" if win else "DEFEAT"), "line": line, "win": win, "draw": draw, "feats": feats}

# The result over the whole screen (Thomas, 0.40 phone playtest: the old one covered only the table, so it did not
# fill the screen, and FLAWLESS / TRIPLE KILL floated over its words): a veil, a crest, VICTORY or DEFEAT, a line
# on how it went, the battle's feats as chips in their own row (add_feat; battle_fx sends the last move's callouts
# here instead of across the table) and the way on as real buttons. The screen itself never takes clicks (the
# turn ring and the gear menu stay usable under it); only its buttons do.
class ResultScreen extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var title = "VICTORY"
	var line = ""
	var win = true
	var draw_result = false
	var feats = []    # [{"text", "sub"}], in the order they happened
	var glow = 0.0
	var buttons = null   # the HBoxContainer of buttons ("ResultButtons")
	var on_feat = Callable()   # main.note_feat: feats added after setup outlive the screen's redraws

	func setup(result, area, actions = []):
		name = "ResultScreen"
		title = result["title"]
		line = result["line"]
		win = result["win"]
		draw_result = result.get("draw", false)
		for f in result.get("feats", []):
			add_feat(f.get("text", ""), f.get("sub", ""))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 40   # over the battle's animation layer (units flying in the last move stay under the veil)
		position = area.position
		size = area.size
		pivot_offset = size / 2
		_build_buttons(actions)
		return self

	# A feat for the chips row (DOUBLE KILL, FLAWLESS...); the same word twice is kept once.
	func add_feat(text, sub = ""):
		if str(text) == "":
			return
		for f in feats:
			if f["text"] == str(text):
				return
		feats.append({"text": str(text), "sub": str(sub)})
		if on_feat.is_valid():
			on_feat.call(str(text), str(sub))
		_place_buttons()
		queue_redraw()

	# Where everything sits for a screen of size `s` with `n_feats` feats (pure, tested): crest centre and
	# radius, title size and baseline, the line's baseline, the feats row's top and the buttons' top.
	static func layout(s: Vector2, n_feats: int) -> Dictionary:
		var h = s.y
		var rad = min(88.0, h * 0.11)
		var c = Vector2(s.x / 2, h * 0.25)
		var fs = int(clamp(s.x / 15.0, 44.0, 80.0))
		var title_y = c.y + rad + 14 + fs * 0.78
		var line_y = title_y + 34
		var feats_y = line_y + 22
		var feat_h = 50.0 if n_feats > 0 else 0.0
		var buttons_y = feats_y + feat_h + (18 if n_feats > 0 else 6)
		return {"c": c, "rad": rad, "fs": fs, "title_y": title_y, "line_y": line_y, "feats_y": feats_y, "feat_h": feat_h, "buttons_y": buttons_y}

	func _build_buttons(actions):
		if actions.is_empty():
			return
		buttons = HBoxContainer.new()
		buttons.name = "ResultButtons"
		buttons.alignment = BoxContainer.ALIGNMENT_CENTER
		buttons.add_theme_constant_override("separation", 16 if size.x <= 0 or size.x >= 700 else 8)
		buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(buttons)
		for a in actions:
			var b = Button.new()
			b.name = "Result_" + str(a[0]).to_lower().replace(" ", "_")
			if a.size() > 2 and a[2]:
				UITheme.primary(b)
			else:
				UITheme.back(b)   # the quiet look of a way out (not the back gesture's button)
				if a[0] == "WATCH AGAIN":
					b.icon = null   # not a way out: no arrow pointing back
				b.remove_meta("back")
			b.text = str(a[0])
			b.custom_minimum_size = Vector2(220 if a.size() > 2 and a[2] else 180, 50)
			if size.x > 0 and size.x < 700:   # the upright phone layout (600 wide): three buttons still fit
				b.custom_minimum_size.x = 176 if a.size() > 2 and a[2] else 150
			if a[1] is Callable and a[1].is_valid():
				b.pressed.connect(a[1])
			else:
				b.disabled = true
			buttons.add_child(b)
		_place_buttons()

	func _place_buttons():
		if buttons == null:
			return
		var spot = layout(size, feats.size())
		buttons.position = Vector2(0, spot["buttons_y"])
		buttons.size = Vector2(size.x, 50)

	func _process(delta):
		glow = fmod(glow + delta * 0.5, TAU)
		queue_redraw()

	func _draw():
		var w = size.x
		var h = size.y
		var spot = layout(size, feats.size())
		var rad = spot["rad"]
		var c = spot["c"]
		# the veil over the whole screen, darkest across the band that holds the words, lighter at the edges so
		# the table still shows through
		# (UX round 2: dark from the crest down to under the buttons, so no unit shows through behind them)
		var band_top = c.y
		var band_end = spot["buttons_y"] + 56
		var bands = 32
		for i in range(bands):
			var y0 = h * i / bands
			var y_mid = y0 + h / bands / 2
			var d = max(0.0, max(band_top - y_mid, y_mid - band_end)) / (h / 2)
			draw_rect(Rect2(0, y0, w, h / bands + 1), Color(0.01, 0.01, 0.04, 0.86 - 0.44 * clamp(d * 1.1, 0, 1)))
		var gold = UITheme.GOLD_BRIGHT if win or draw_result else Color("#c98282")
		var deep = UITheme.GOLD if win or draw_result else Color("#7a3a3a")
		# rays behind the crest (a win) or a cracked ring (a loss)
		if win:
			for k in range(16):
				var a = k * TAU / 16 + glow * 0.15
				var len_k = rad * (1.9 if k % 2 == 0 else 1.45)
				var p1 = c + Vector2(cos(a - 0.05), sin(a - 0.05)) * rad * 0.9
				var p2 = c + Vector2(cos(a + 0.05), sin(a + 0.05)) * rad * 0.9
				var tip = c + Vector2(cos(a), sin(a)) * len_k
				draw_colored_polygon(PackedVector2Array([p1, tip, p2]), Color(gold, 0.10 + 0.05 * sin(glow * 2 + k)))
		for i in range(6):
			draw_circle(c, rad + 14 - i * 2, Color(deep, 0.04 + i * 0.02))
		draw_circle(c, rad, Color(0.04, 0.05, 0.1, 0.92))
		draw_arc(c, rad, 0, TAU, 64, gold, 3.0, true)
		draw_arc(c, rad - 9, 0, TAU, 64, Color(gold, 0.45), 1.5, true)
		if win:
			# a crown of three points over a laurel line
			var base_y = c.y + rad * 0.18
			var cw = rad * 0.9
			var pts = PackedVector2Array([
				Vector2(c.x - cw / 2, base_y), Vector2(c.x - cw / 2, base_y - rad * 0.42), Vector2(c.x - cw / 4, base_y - rad * 0.2),
				Vector2(c.x, base_y - rad * 0.58), Vector2(c.x + cw / 4, base_y - rad * 0.2), Vector2(c.x + cw / 2, base_y - rad * 0.42),
				Vector2(c.x + cw / 2, base_y)])
			draw_colored_polygon(pts, Color(gold, 0.9))
			draw_rect(Rect2(c.x - cw / 2, base_y + 4, cw, rad * 0.12), Color(gold, 0.9))
			for dx in [-cw / 4, 0.0, cw / 4]:
				draw_circle(Vector2(c.x + dx, base_y - rad * 0.08), rad * 0.06, Color("#6fd0ff"))
		else:
			# a broken blade
			var a = c + Vector2(-rad * 0.45, rad * 0.45)
			var b = c + Vector2(rad * 0.05, -rad * 0.05)
			draw_line(a, b, Color(gold, 0.9), 7.0, true)
			draw_line(b + Vector2(rad * 0.12, -rad * 0.02), c + Vector2(rad * 0.45, -rad * 0.45), Color(gold, 0.6), 7.0, true)
			draw_line(a + Vector2(-rad * 0.12, -rad * 0.12), a + Vector2(rad * 0.12, rad * 0.12), Color(gold, 0.9), 5.0, true)
			for k in range(5):
				var ang = 0.4 + k * 1.2
				draw_line(c + Vector2(cos(ang), sin(ang)) * rad * 0.7, c + Vector2(cos(ang + 0.2), sin(ang + 0.2)) * rad, Color(0, 0, 0, 0.7), 2.0, true)
		# the word under the crest, with rules either side
		var font = UITheme.display(900, 14)
		if font == null:
			font = get_theme_default_font()
		var fs = int(spot["fs"])
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > w - 80:
			fs = int(fs * (w - 80) / tw)
			tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ty = spot["title_y"]
		var rule = min(136.0, (w - tw) / 2 - 40)
		if rule > 20:
			draw_line(Vector2(c.x - tw / 2 - 24 - rule, ty - fs * 0.35), Vector2(c.x - tw / 2 - 24, ty - fs * 0.35), Color(gold, 0.8), 2.0, true)
			draw_line(Vector2(c.x + tw / 2 + 24, ty - fs * 0.35), Vector2(c.x + tw / 2 + 24 + rule, ty - fs * 0.35), Color(gold, 0.8), 2.0, true)
		draw_string_outline(font, Vector2(c.x - tw / 2, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(c.x - tw / 2, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold)
		if line != "":
			var lf = get_theme_default_font()
			var ls = UITheme.fs(17)
			var lw = lf.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
			var ly = spot["line_y"]
			draw_string_outline(lf, Vector2(c.x - lw / 2, ly), line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, 4, Color(0, 0, 0, 0.85))
			draw_string(lf, Vector2(c.x - lw / 2, ly), line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, UITheme.TEXT)
		_draw_feats(spot)

	# The feats side by side, each a chip with its word and (FLAWLESS) what it paid.
	func _draw_feats(spot):
		if feats.is_empty():
			return
		var font = UITheme.display(800, 3)
		if font == null:
			font = get_theme_default_font()
		var sub_font = get_theme_default_font()
		var widths = []
		var total = 0.0
		for f in feats:
			var fw = max(font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x,
				sub_font.get_string_size(f["sub"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 40
			widths.append(fw)
			total += fw
		total += 14 * (feats.size() - 1)
		var x = (size.x - total) / 2
		var y = spot["feats_y"]
		var hgt = spot["feat_h"]
		for i in range(feats.size()):
			var f = feats[i]
			var col = Color(0.75, 1.0, 0.95) if f["text"] == "FLAWLESS" else Color(1.0, 0.8, 0.3)
			var r = Rect2(x, y, widths[i], hgt)
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.03, 0.04, 0.1, 0.92)
			sb.border_color = Color(col, 0.85)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(10)
			sb.shadow_color = Color(col, 0.25 + 0.1 * sin(glow * 3 + i))
			sb.shadow_size = 8
			draw_style_box(sb, r)
			var tw = font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var ty = r.position.y + (hgt * 0.42 if f["sub"] != "" else hgt / 2) + font.get_ascent(22) * 0.36
			draw_string(font, Vector2(r.get_center().x - tw / 2, ty), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col.lightened(0.15))
			if f["sub"] != "":
				var sw = sub_font.get_string_size(f["sub"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_string(sub_font, Vector2(r.get_center().x - sw / 2, r.end.y - 8), f["sub"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.8))
			x += widths[i] + 14
