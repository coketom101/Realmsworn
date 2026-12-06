extends Control
# A deck on the battle table as astralab shows it: a tilted stack of card backs floating gently up and down
# (BOB seconds each way, 2 px down to 5 px up) over a soft glow that swells and fades (GLOW seconds each way).
# Both run from the clock, so the stack keeps its rhythm when the battle page is rebuilt after a move.
const CardWidget = preload("res://src/ui/card_widget.gd")
const BOB = 5.0
const GLOW = 5.0
var count = 0
var holder = null

func setup(cards: int, card_size: Vector2 = Vector2(48, 66), tilt_deg: float = -8.0):
	count = cards
	custom_minimum_size = card_size + Vector2(16, 18)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder = Control.new()
	holder.name = "Stack"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = card_size
	holder.position = Vector2(8, 9)
	holder.pivot_offset = card_size / 2
	holder.rotation_degrees = tilt_deg
	add_child(holder)
	for i in range(min(3, cards)):
		var w = CardWidget.new()
		w.custom_minimum_size = card_size
		w.size = card_size
		w.setup({"back": true})
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.position = Vector2(i * 2 - 2, 2 - i * 2)
		holder.add_child(w)
	return self

# How far the stack sits from its place at time t (px, + is down).
static func bob_at(t: float) -> float:
	return lerp(2.0, -5.0, _ease(t, BOB))

# The glow's size and strength at time t: 0.95 -> 1.05 and 0.35 -> 0.7, eased.
static func glow_at(t: float) -> Vector2:
	var k = _ease(t, GLOW)
	return Vector2(lerp(0.95, 1.05, k), lerp(0.35, 0.7, k))

static func _ease(t: float, half: float) -> float:
	return 0.5 - 0.5 * cos(PI * fmod(t, half * 2.0) / half)

func _process(_delta):
	var t = Time.get_ticks_msec() / 1000.0
	if holder != null:
		holder.position.y = 9.0 + bob_at(t)
	queue_redraw()

func _draw():
	if count <= 0:
		return
	var g = glow_at(Time.get_ticks_msec() / 1000.0)
	var c = size / 2
	var r = max(size.x, size.y) * 0.55 * g.x
	for i in range(6):
		draw_circle(c, r * (1.0 - i * 0.13), Color(0.42, 0.55, 1.0, g.y * 0.05 * (i + 1)))
