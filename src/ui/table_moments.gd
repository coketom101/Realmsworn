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

# What the battle came to, for the tiles under the words: [[number, words], ...] (the battle's tale counts them).
static func stats_of(game, me) -> Array:
	var out = [[int(game.round_num), "ROUND" if int(game.round_num) == 1 else "ROUNDS"]]
	if game.tale != null:
		out.append([game.tale.total(me, "dmg"), "NEXUS DAMAGE"])
		out.append([int(game.players[1 - me].get("biggest_hit", 0)), "BEST HIT"])
		out.append([game.tale.total(me, "kills"), "ENEMIES FELLED"])
	return out

# VICTORY or DEFEAT over the whole screen, with your champion.
const ResultScreen = preload("res://src/ui/result_screen.gd")
