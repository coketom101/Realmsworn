extends Control
# The line where the two attack lanes meet, across the middle of the battle table: a thin glowing rule that
# fades out at both ends, with the round number written just above its left end. Drawn only, no input.
const UITheme = preload("res://src/ui/ui_theme.gd")

var round_num = 1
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
		queue_redraw()

func setup(round_value, fight_on):
	round_num = round_value
	lit = fight_on
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 2
	return self

# PoC layout (2026-12-08): a gold rod in a dark groove across the framed field (battle_table.gd carries it on to the
# screen's edges), a glint running along it, and the round number above its left end.
func _draw():
	var y = size.y / 2
	var w = size.x
	var gold = Color("#d9ad5c").lerp(tint, 0.15)
	if lit:
		gold = gold.lerp(UITheme.GOLD_BRIGHT, 0.4)
	var t = 4.0 if size.x > 900 else 3.0
	draw_line(Vector2(0, y), Vector2(w, y), Color("#2a1d0d"), t + 4)
	draw_line(Vector2(0, y), Vector2(w, y), gold.darkened(0.15), t)
	draw_line(Vector2(0, y - t * 0.3), Vector2(w, y - t * 0.3), Color(1.0, 0.89, 0.65, 0.55), 1.0)
	if lit:
		draw_line(Vector2(0, y), Vector2(w, y), Color(UITheme.GOLD_BRIGHT, 0.18), 12.0)
	if beam_on:
		var b = beam_at(Time.get_ticks_msec() / 1000.0)
		var cx = w * b.x
		var half = w * 0.06
		for i in range(8):
			var f = float(i) / 8.0
			var x0 = cx - half * (1.0 - f)
			var x1 = cx + half * (1.0 - f) * 0.35
			draw_line(Vector2(max(0.0, x0), y), Vector2(min(w, x1), y), Color(1.0, 0.92, 0.7, 0.14 * b.y), 1.0 + 2.5 * (1.0 - f))
	var font = UITheme.display(700, 4)
	if font == null:
		font = get_theme_default_font()
	var pos = Vector2(18, y - 9)
	draw_string_outline(font, pos, "ROUND %d" % round_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.7))
	draw_string(font, pos, "ROUND %d" % round_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.9, 0.7, 0.75))
