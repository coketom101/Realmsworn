extends RefCounted
# Moments around a battle that card battlers make a fuss of (PoC look and feel, part 3, 2026-12-06): the opening
# hand (a heading and a clear swap mark on each card going back) and the end of a battle (a result screen over the
# table: a dark veil, a crest, VICTORY or DEFEAT across it and a line on how it went). All drawn in code, our own
# design. The pure parts are tested (tests/suites/poc_battle_feel.gd).
const UITheme = preload("res://src/ui/ui_theme.gd")

# ---------- mulligan ----------

static func mulligan_caption(picked) -> String:
	if picked <= 0:
		return "Tap a card to send it back. Keep the rest."
	return "%d card%s will be swapped for new ones." % [picked, "" if picked == 1 else "s"]

static func mulligan_heading(picked) -> Control:
	var box = VBoxContainer.new()
	box.name = "MulliganHeading"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 2)
	var title = Label.new()
	title.text = "OPENING HAND"
	UITheme.heading(title, 22, UITheme.GOLD_BRIGHT, 6, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 6)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var sub = Label.new()
	sub.name = "MulliganCaption"
	sub.text = mulligan_caption(picked)
	sub.add_theme_font_size_override("font_size", UITheme.fs(14))
	sub.add_theme_color_override("font_color", UITheme.TEXT if picked <= 0 else Color("#ffb38a"))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("outline_size", 4)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub)
	return box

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

# What the result screen says: {title, line, win, draw}. game: a Combat that is over; me: your side.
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
	else:
		line = "Fell in round %d. The enemy's Nexus had %d left." % [int(game.round_num), max(0, int(theirs["nexus"]))]
	return {"title": "DRAW" if draw else ("VICTORY" if win else "DEFEAT"), "line": line, "win": win, "draw": draw}

# A dark veil over the table with a crest and the result across it. It never takes clicks (the turn button and
# the run's Continue stay usable under it), so it is only a look.
class ResultScreen extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var title = "VICTORY"
	var line = ""
	var win = true
	var glow = 0.0

	func setup(result, area):
		name = "ResultScreen"
		title = result["title"]
		line = result["line"]
		win = result["win"]
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = area.position
		size = area.size
		pivot_offset = size / 2
		return self

	func _process(delta):
		glow = fmod(glow + delta * 0.5, TAU)
		queue_redraw()

	func _draw():
		var w = size.x
		var h = size.y
		var rad = min(100.0, h * 0.13)
		var c = Vector2(w / 2, h * 0.36)
		# the veil, darkest across the middle band where the crest and the words sit
		var mid_y = c.y + rad * 0.9
		var bands = 24
		for i in range(bands):
			var y0 = h * i / bands
			var d = abs((y0 + h / bands / 2) - mid_y) / (h / 2)
			draw_rect(Rect2(0, y0, w, h / bands + 1), Color(0.01, 0.01, 0.04, 0.82 - 0.5 * clamp(d * 1.2, 0, 1)))
		var gold = UITheme.GOLD_BRIGHT if win else Color("#c98282")
		var deep = UITheme.GOLD if win else Color("#7a3a3a")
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
		# the word across the crest, with rules either side
		var font = UITheme.display(900, 14)
		if font == null:
			font = get_theme_default_font()
		var fs = int(clamp(w / 11.0, 44.0, 86.0))
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ty = c.y + rad + 18 + font.get_ascent(fs)
		draw_line(Vector2(c.x - tw / 2 - 160, ty - fs * 0.35), Vector2(c.x - tw / 2 - 24, ty - fs * 0.35), Color(gold, 0.8), 2.0, true)
		draw_line(Vector2(c.x + tw / 2 + 24, ty - fs * 0.35), Vector2(c.x + tw / 2 + 160, ty - fs * 0.35), Color(gold, 0.8), 2.0, true)
		draw_string_outline(font, Vector2(c.x - tw / 2, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(c.x - tw / 2, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold)
		if line != "":
			var lf = get_theme_default_font()
			var ls = UITheme.fs(16)
			var lw = lf.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
			var ly = ty + 20 + lf.get_ascent(ls)
			draw_string_outline(lf, Vector2(c.x - lw / 2, ly), line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, 4, Color(0, 0, 0, 0.85))
			draw_string(lf, Vector2(c.x - lw / 2, ly), line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, UITheme.TEXT)
