extends Control
# The line where the two attack lanes meet, across the middle of the battle table: a thin glowing rule that
# fades out at both ends, with the round number written just above its left end. Drawn only, no input.
const UITheme = preload("res://src/ui/ui_theme.gd")

var round_num = 1
var final = false    # a last stand: "FINAL ROUND" (src/engine/last_stand.gd)
var last_round = 0   # a golden foe's last round (Combat flee_round, 0 = none): "ROUND 2 OF 3" in gold
var lit = false   # brighter while a fight is lined up in the lanes
var tint = Color("#c8d6ff")   # the board theme's line colour (Cosmetics)
const BEAM = 7.0   # astralab: a light runs along the line, end to end, every 7 seconds
var beam_on = true   # off with the Effects setting

# Where the running light is at time t (0..1 across the line) and how bright (0 at the ends, 1 in the middle).
static func beam_at(t: float) -> Vector2:
	var x = fmod(t, BEAM) / BEAM
	return Vector2(x, sin(PI * x))

func _process(_delta):
	if beam_on:
		_move_beam()

# The running light is its own layer, drawn once and slid along the line (game feel round 13: the whole line was
# drawn again every frame); a clipping box the line's size keeps it from running past the ends.
class Beam extends Node2D:
	var half = 40.0
	func _draw():
		for i in range(8):
			var f = float(i) / 8.0
			draw_line(Vector2(-half * (1.0 - f), 0), Vector2(half * (1.0 - f) * 0.35, 0), Color(1.0, 0.92, 0.7, 0.14), 1.0 + 2.5 * (1.0 - f))

var beam = null
var _beam_box = null
func _move_beam():
	if not beam_on:
		return
	if beam == null:
		_beam_box = Control.new()
		_beam_box.name = "BeamBox"
		_beam_box.clip_contents = true
		_beam_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_beam_box)
		beam = Beam.new()
		_beam_box.add_child(beam)
		resized.connect(_fit_beam)
		_fit_beam()
	var b = beam_at(Time.get_ticks_msec() / 1000.0)
	beam.position.x = size.x * b.x
	beam.modulate.a = b.y

func _fit_beam():
	if beam == null:
		return
	_beam_box.position = Vector2(0, size.y / 2 - 6)
	_beam_box.size = Vector2(size.x, 12)
	beam.position.y = 6
	beam.half = size.x * 0.06
	beam.queue_redraw()

func setup(round_value, fight_on):
	round_num = round_value
	lit = fight_on
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 2
	return self

func round_text() -> String:
	if final:
		return "FINAL ROUND"
	return "ROUND %d" % round_num if last_round <= 0 else "ROUND %d OF %d" % [round_num, last_round]

# A fight's units stand over the pill's place, so the plain round number steps aside for it; a last round stays.
func shows_round() -> bool:
	return round_num >= 1 and (not lit or final or last_round > 0)

func _round_font():
	var font = UITheme.ui_font(600, 2)
	return font if font != null else get_theme_default_font()

func _round_pill() -> Rect2:
	return Rect2(14, size.y / 2 - 12, _round_font().get_string_size(round_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22, 24)

# Where the round's pill stands on the screen (a speech bubble keeps clear of it); nothing when there is none.
func round_rect() -> Rect2:
	var r = _round_pill() if shows_round() else Rect2()
	return Rect2(get_global_rect().position + r.position, r.size)

# UI overhaul part 4: a thin line of light that fades out at both ends, and the round in a small pill at its left.
func _draw():
	var y = size.y / 2
	var w = size.x
	var col = Color("#ffe0a0").lerp(tint, 0.25)
	if lit:
		col = UITheme.GOLD_BRIGHT
	var pts = PackedVector2Array([Vector2(0, y), Vector2(w * 0.25, y), Vector2(w * 0.75, y), Vector2(w, y)])
	draw_polyline_colors(pts, PackedColorArray([Color(col, 0.0), Color(col, 0.28 if lit else 0.12), Color(col, 0.28 if lit else 0.12), Color(col, 0.0)]), 12.0)
	draw_polyline_colors(pts, PackedColorArray([Color(col, 0.0), Color(col, 0.95), Color(col, 0.95), Color(col, 0.0)]), 2.5 if lit else 2.0)
	if not shows_round():
		return
	var font = _round_font()
	var t = round_text()
	draw_style_box(UITheme.box(Color(0.014, 0.02, 0.05, 0.92), Color("#ffd264") if last_round > 0 or final else Color(col, 0.4), 1, 12), _round_pill())
	draw_string(font, Vector2(25, y + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd264") if last_round > 0 or final else Color("#ffe9bf"))
