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
	if layers.is_empty():
		_make_layers()
		mouse_entered.connect(_repaint)
		mouse_exited.connect(_repaint)
		resized.connect(_repaint)
	_repaint()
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

# The dial is drawn once, in layers (game feel round 13: it was drawn whole every frame, the biggest part of an idle
# battle frame's drawing). Each frame only moves them: the glow's strength, the disc's breathing (a scale about the
# centre) and the turning of the inner orbit and of the bright arcs. A layer draws again only when the dial changes
# (hover, size, a new caption).
class Layer extends Node2D:
	var paint: Callable
	func _draw():
		paint.call(self)

var layers = {}   # name -> Layer: glow, rim, disc (scaled; holds orbit, cap and spin), top
func _make_layers():
	_add_layer("glow", _paint_glow, self)
	_add_layer("rim", _paint_rim, self)
	_add_layer("disc", _paint_disc, self)
	_add_layer("top", _paint_top, self)
	_add_layer("orbit", _paint_orbit, layers["disc"])
	_add_layer("cap", _paint_cap, layers["disc"])
	_add_layer("spin", _paint_spin, layers["disc"])
	_move_layers()

func _add_layer(key, paint, parent):
	var l = Layer.new()
	l.name = "Dial_" + key
	l.paint = paint
	layers[key] = l
	parent.add_child(l)

func _repaint():
	if layers.is_empty():
		return
	layers["disc"].position = size / 2
	for l in layers.values():
		l.queue_redraw()
	_move_layers()

func _process(delta):
	clock = Time.get_ticks_msec() / 1000.0   # the page is rebuilt after every move: the dial keeps turning from where it was
	if active:
		pulse = fmod(pulse + delta, 2.0)
	_move_layers()

# Where the moving layers are now (nothing is drawn again).
func _move_layers():
	if layers.is_empty():
		return
	var wave = 0.5 + 0.5 * sin(pulse * PI)
	layers["glow"].modulate.a = 0.7 + 0.3 * wave
	layers["disc"].scale = Vector2.ONE * (breathe_at(clock) / 1.05)
	layers["orbit"].rotation = TAU * clock / ORBIT_INNER
	layers["spin"].rotation = pulse * PI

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

func _r() -> float:
	return min(size.x, size.y) / 2 - 4

func _disc_full() -> float:
	return _r() - 8   # the disc at its biggest; the disc layer's scale breathes it (breathe_at / 1.05)

func _hot() -> bool:
	return is_hovered() and active

func _base() -> Color:
	return tone(caption, urgent) if active else STONE

func _paint_glow(l):
	if not active:
		return
	var glow = tone(caption, urgent)
	for i in range(6):
		l.draw_circle(size / 2, _r() + 9 - i * 2, Color(glow, 0.03 + i * 0.014))

# the bronze rim: dark outer edge, a raised gold band, a groove
func _paint_rim(l):
	var c = size / 2
	var r = _r()
	l.draw_circle(c, r, BRONZE_DARK)
	l.draw_arc(c, r - 3, 0, TAU, 72, BRONZE, 5.0, true)
	l.draw_arc(c, r - 1.5, PI * 1.05, PI * 1.75, 32, Color(1.0, 0.88, 0.6, 0.55), 1.5, true)
	l.draw_arc(c, r - 7, 0, TAU, 72, Color(0, 0, 0, 0.6), 2.0, true)

# the disc, about the layer's origin (the dial's centre): darker towards the bottom, a lighter top
func _paint_disc(l):
	var disc = _disc_full()
	var base = _base()
	var steps = 12
	for i in range(steps):
		var t = float(i) / steps
		var col = base.darkened(0.55).lerp(base.lightened(0.05 if not _hot() else 0.2), t)
		l.draw_circle(Vector2(0, -disc * 0.18) * t, disc * (1.0 - t * 0.55), col)

# a slow swirl of light across it (the layer turns)
func _paint_orbit(l):
	if not active:
		return
	var disc = _disc_full()
	for k in range(3):
		var a0 = TAU * k / 3.0
		l.draw_arc(Vector2.ZERO, disc * (0.45 + 0.15 * k), a0, a0 + PI * 0.55, 18, Color(1, 1, 1, 0.07 + 0.03 * k), disc * 0.08, true)

# the glossy top and the disc's bright edge
func _paint_cap(l):
	var disc = _disc_full()
	var gloss = PackedVector2Array()
	for i in range(17):
		var a = PI + PI * i / 16.0
		gloss.append(Vector2(cos(a) * disc * 0.82, sin(a) * disc * 0.5 - disc * 0.18))
	l.draw_colored_polygon(gloss, Color(1, 1, 1, 0.10 if active else 0.05))
	l.draw_arc(Vector2.ZERO, disc, 0, TAU, 64, Color(_base().lightened(0.45), 0.85 if active else 0.35), 2.0, true)

# two bright arcs chasing round the disc while it is your move (the layer turns)
func _paint_spin(l):
	if not active:
		return
	var glow = tone(caption, urgent)
	var disc = _disc_full()
	for a in [0.0, PI]:
		l.draw_arc(Vector2.ZERO, disc + 3, a, a + PI * 0.5, 24, Color(glow.lightened(0.4), 0.7), 2.0, true)

# two notches on the rim, top and bottom (the dial's pointer marks), and the caption
func _paint_top(l):
	var c = size / 2
	var r = _r()
	for d in [-1, 1]:
		var tip = c + Vector2(0, d * (r - 2))
		var tri = PackedVector2Array([tip + Vector2(-9, 0), tip + Vector2(9, 0), tip + Vector2(0, -d * 9)])
		l.draw_colored_polygon(tri, Color(0.92, 0.94, 1.0, 0.85 if active else 0.4))
	# the caption fits the disc at its middle size, so its letters never change size as the disc breathes
	var disc = _disc_full() * 0.96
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
	if _hot():
		col = UITheme.GOLD_BRIGHT
	var pos = c + Vector2(-dims.x / 2, font.get_ascent(fs) * 0.38)
	l.draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.55))
	l.draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
