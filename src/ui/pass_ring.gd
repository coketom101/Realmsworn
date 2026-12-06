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
	if is_urgent or t.begins_with("KEEP") or t.begins_with("SWAP") or t in ["CONTINUE", "RESULTS", "AGAIN", "HISTORY", "BRACKET"]:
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

func _draw():
	var c = size / 2
	var r = min(size.x, size.y) / 2 - 4
	var hot = is_hovered() and active
	var glow = tone(caption, urgent)
	var wave = 0.5 + 0.5 * sin(pulse * PI)
	for i in range(6):
		draw_circle(c, r + 8 - i * 2, Color(glow, (0.03 + i * 0.012) * (1.0 if active else 0.55) * (0.7 + 0.3 * wave)))
	draw_circle(c, r, Color("#060b22"))
	draw_arc(c, r, 0, TAU, 64, Color("#2a3770"), 2.0, true)
	draw_arc(c, r - 7, 0, TAU, 64, Color(glow, 0.25 if active else 0.1), 1.0, true)
	if active:
		var a0 = pulse * PI
		draw_arc(c, r - 3, a0, a0 + PI * 0.6, 24, Color(glow, 0.8), 2.0, true)
		draw_arc(c, r - 3, a0 + PI, a0 + PI * 1.6, 24, Color(glow, 0.8), 2.0, true)
	# two slow orbits with small moons (outer clockwise, inner the other way)
	for orbit in [[r + 1, ORBIT_OUTER, 1.0, 3], [r - 7, ORBIT_INNER, -1.0, 2]]:
		var turn = TAU * clock / orbit[1] * orbit[2]
		for m in range(orbit[3]):
			var a = turn + TAU * m / orbit[3]
			draw_circle(c + Vector2.from_angle(a) * orbit[0], 2.2 if orbit[3] == 3 else 1.6, Color(glow.lightened(0.35), 0.75 if active else 0.4))
	var inner = r * 0.62 * breathe_at(clock)
	var core = Color("#0d1a4a") if not hot else Color("#16286a")
	if active and glow != Color("#5a8cff"):
		core = glow.darkened(0.82) if not hot else glow.darkened(0.72)
	draw_circle(c, inner, core)
	draw_arc(c, inner, 0, TAU, 48, Color(glow, 0.9 if active else 0.5), 2.0, true)
	# Small up/down markers like a dial
	for d in [-1, 1]:
		var tip = c + Vector2(0, d * (inner + 10))
		var tri = PackedVector2Array([tip + Vector2(-5, -d * 4), tip + Vector2(5, -d * 4), tip + Vector2(0, d * 3)])
		draw_colored_polygon(tri, Color(UITheme.DIM, 0.6))
	var font = UITheme.display(800, 2)
	if font == null:
		font = get_theme_default_font()
	var fs = 15 if caption.length() <= 8 else (13 if caption.length() <= 10 else 12)
	var dims = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var col = UITheme.GOLD_BRIGHT if (urgent and active) or hot else (Color.WHITE if active else Color(glow.lightened(0.25), 0.85))
	draw_string(font, c + Vector2(-dims.x / 2, font.get_ascent(fs) * 0.38), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
