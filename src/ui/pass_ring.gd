extends Button
# The round action button in the middle of the battle's right column: a ringed orb that shows the main
# action (Pass, End round, Attack, Block, Keep hand...). It glows when it is the player's move.
const UITheme = preload("res://src/ui/ui_theme.gd")

var caption = "PASS"
var active = true      # player's move
var urgent = false     # highlighted action (attack, confirm, continue)
var round_num = 1
var pulse = 0.0
var clock = 0.0   # seconds since start-up: astralab's dial turns slowly and its core breathes whether or not it is your move
const ORBIT_OUTER = 90.0   # one turn of the outer orbit, seconds
const ORBIT_INNER = 60.0   # the inner orbit turns the other way
const BREATHE = 3.2        # the core grows 0.96 -> 1.05 and back, this long each way

func setup(text_value, is_active, is_urgent, round_value):
	caption = text_value
	active = is_active
	urgent = is_urgent
	round_num = round_value
	text = ""
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(132, 132)
	tooltip_text = caption.capitalize()
	disabled = not is_active
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	return self

# Each kind of move has its own colour, so the state of play reads at a glance: blue to pass or end the round,
# fiery orange to attack, steel teal to block, gold to confirm or carry on, and a dull red while the enemy acts.
static func tone(text_value, is_urgent) -> Color:
	var t = str(text_value).to_upper()
	if t.begins_with("ATTACK") or t == "FIGHT!":
		return Color("#ff7a3a")
	if t.begins_with("BLOCK") or t == "NO BLOCK":
		return Color("#4fd0c8")
	if t == "ENEMY TURN" or t == "WATCHING" or t == "CHOOSE":
		return Color("#c0504a")
	if t == "END ROUND":
		return Color("#8a7cff")
	if is_urgent or t.begins_with("KEEP") or t.begins_with("SWAP") or t in ["READY", "CONTINUE", "RESULTS", "AGAIN", "HISTORY", "BRACKET"]:
		return UITheme.GOLD
	return Color("#5a8cff")

func _process(delta):
	clock = Time.get_ticks_msec() / 1000.0   # the page is rebuilt after every move: the dial keeps turning from where it was
	if active:
		pulse = fmod(pulse + delta, 2.0)
	queue_redraw()

# The core's size now (0.96 to 1.05, eased at both ends).
static func breathe_at(t: float) -> float:
	var k = 0.5 - 0.5 * cos(PI * fmod(t, BREATHE * 2.0) / BREATHE)
	return lerp(0.96, 1.05, k)

# The dial (PoC layout, 2026-12-08): a big glossy disc in a bronze rim with two notches, sitting on the table's gold
# centre bar at the right edge. Its colour says what pressing it does (tone); while the enemy acts it turns dull
# stone and stays silent. Our own drawing: no picture.
const BRONZE = Color("#8a6a3a")
const BRONZE_DARK = Color("#3a2a14")
const STONE = Color("#4a4f58")

func _draw():
	var c = size / 2
	var r = min(size.x, size.y) / 2 - 4
	var hot = is_hovered() and active
	var glow = tone(caption, urgent)
	var wave = 0.5 + 0.5 * sin(pulse * PI)
	var base = glow if active else STONE
	if active:
		for i in range(6):
			draw_circle(c, r + 9 - i * 2, Color(glow, (0.03 + i * 0.014) * (0.7 + 0.3 * wave)))
	# the bronze rim: dark outer edge, a raised gold band, a groove, then the disc
	draw_circle(c, r, BRONZE_DARK)
	draw_arc(c, r - 3, 0, TAU, 72, BRONZE, 5.0, true)
	draw_arc(c, r - 1.5, PI * 1.05, PI * 1.75, 32, Color(1.0, 0.88, 0.6, 0.55), 1.5, true)
	draw_arc(c, r - 7, 0, TAU, 72, Color(0, 0, 0, 0.6), 2.0, true)
	var disc = (r - 8) * breathe_at(clock) / 1.05
	# the disc: darker towards the bottom, a lighter top, a slow swirl of light across it
	var steps = 12
	for i in range(steps):
		var t = float(i) / steps
		var col = base.darkened(0.55).lerp(base.lightened(0.05 if not hot else 0.2), t)
		draw_circle(c + Vector2(0, -disc * 0.18) * t, disc * (1.0 - t * 0.55), col)
	if active:
		var turn = TAU * clock / ORBIT_INNER
		for k in range(3):
			var a0 = turn + TAU * k / 3.0
			draw_arc(c, disc * (0.45 + 0.15 * k), a0, a0 + PI * 0.55, 18, Color(1, 1, 1, 0.07 + 0.03 * k), disc * 0.08, true)
	# glossy top
	var gloss = PackedVector2Array()
	for i in range(17):
		var a = PI + PI * i / 16.0
		gloss.append(c + Vector2(cos(a) * disc * 0.82, sin(a) * disc * 0.5 - disc * 0.18))
	draw_colored_polygon(gloss, Color(1, 1, 1, 0.10 if active else 0.05))
	draw_arc(c, disc, 0, TAU, 64, Color(base.lightened(0.45), 0.85 if active else 0.35), 2.0, true)
	if active:
		var a1 = pulse * PI
		draw_arc(c, disc + 3, a1, a1 + PI * 0.5, 24, Color(glow.lightened(0.4), 0.7), 2.0, true)
		draw_arc(c, disc + 3, a1 + PI, a1 + PI * 1.5, 24, Color(glow.lightened(0.4), 0.7), 2.0, true)
	# two notches on the rim, top and bottom (the dial's pointer marks)
	for d in [-1, 1]:
		var tip = c + Vector2(0, d * (r - 2))
		var tri = PackedVector2Array([tip + Vector2(-9, 0), tip + Vector2(9, 0), tip + Vector2(0, -d * 9)])
		draw_colored_polygon(tri, Color(0.92, 0.94, 1.0, 0.85 if active else 0.4))
	var font = UITheme.display(800, 1)
	if font == null:
		font = get_theme_default_font()
	var big = r / 66.0
	var fs = int((22 if caption.length() <= 6 else (17 if caption.length() <= 9 else 14)) * big)
	var dims = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	while dims.x > disc * 1.8 and fs > 9:
		fs -= 1
		dims = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var col = Color.WHITE if active else Color(0.85, 0.86, 0.9, 0.7)
	if hot:
		col = UITheme.GOLD_BRIGHT
	var pos = c + Vector2(-dims.x / 2, font.get_ascent(fs) * 0.38)
	draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.55))
	draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
