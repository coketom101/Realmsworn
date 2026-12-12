extends Control
# A ring that fills round the finger while a long-press builds up (game feel round 6: on a phone a long-press
# showed nothing until the hover card or card view opened, so a finger held still felt like a dropped tap).
# TouchInput shows it a moment after the finger goes down on something a long-press opens, fills it as the
# press time passes, pops it when the long-press fires and fades it when the finger moves or lifts early.

const UITheme = preload("res://src/ui/ui_theme.gd")
const RADIUS = 40.0      # canvas pixels: outside a fingertip on the phone canvas
const WIDTH = 4.0
const POP_TIME = 0.2
const DROP_TIME = 0.12

var progress = 0.0   # 0..1 share of the press time passed
var _ending = false

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(RADIUS, RADIUS) * 2.0 + Vector2(16, 16)
	pivot_offset = size * 0.5

# Puts the ring's centre on `at` (canvas position of the finger).
func centre_on(at):
	position = at - size * 0.5

# Share of the ring drawn after `held` seconds of a press that fires at `press_time`, starting after `delay`.
static func fill(held, press_time, delay) -> float:
	var span = max(0.01, float(press_time) - float(delay))
	return clamp((float(held) - float(delay)) / span, 0.0, 1.0)

func set_progress(p):
	if _ending:
		return
	p = clamp(float(p), 0.0, 1.0)
	if abs(p - progress) < 0.004:
		return
	progress = p
	queue_redraw()

func _draw():
	var c = size * 0.5
	var ease_p = 1.0 - pow(1.0 - progress, 2.0)
	draw_arc(c, RADIUS, 0.0, TAU, 48, Color(0, 0, 0, 0.35), WIDTH + 3.0, true)
	draw_arc(c, RADIUS, 0.0, TAU, 48, Color(UITheme.GOLD_DIM, 0.45), WIDTH, true)
	if ease_p > 0.0:
		draw_arc(c, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * ease_p, 48, UITheme.GOLD, WIDTH, true)

# The long-press fired: the ring closes, swells and fades.
func pop():
	if _ending:
		return
	progress = 1.0
	queue_redraw()
	_end(1.35, POP_TIME)

# The finger moved or lifted before the press fired: the ring fades where it is.
func drop():
	if _ending:
		return
	_end(0.9, DROP_TIME)

func _end(grow, time):
	_ending = true
	if not is_inside_tree():
		queue_free()
		return
	var t = create_tween().set_parallel(true)
	t.tween_property(self, "scale", Vector2.ONE * grow, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 0.0, time)
	t.chain().tween_callback(queue_free)
