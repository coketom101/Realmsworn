extends Control
# The spell stack on the table: spells waiting to resolve stand as cards at the right end of the table, the
# newest on top (it resolves first), each with its owner's glow (the aim layer draws the arrows to the targets from
# card_point), so you see what is
# coming and can answer it, the way card battlers show a stack. It sits over the right end of the attack lanes.
#   entries_of(game, me)  pure data (tested): [{card, mine, target, top}] bottom first
const UITheme = preload("res://src/ui/ui_theme.gd")
const CARD = Vector2(104, 146)
const STEP = 26.0        # how far each newer card sits from the one under it

var host = null          # main.gd: _fx_card, target_widgets, lane_rows
var entries = []
var cards = []           # CardWidgets, bottom first
var pulse = 0.0

static func entries_of(game, me) -> Array:
	var out = []
	for i in range(game.stack.size()):
		var item = game.stack[i]
		out.append({"card": str(item["card"]), "mine": int(item["player"]) == me, "target": item.get("target", -1),
			"top": i == game.stack.size() - 1})
	return out

func setup(host_node, game, me):
	host = host_node
	name = "StackView"
	entries = entries_of(game, me)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(CARD.x + STEP * max(0, entries.size() - 1) + 20, CARD.y + 40)
	var cap = Label.new()
	cap.text = "SPELL STACK"
	UITheme.heading(cap, 11, UITheme.GOLD, 3, 700)
	cap.position = Vector2(0, -2)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cap)
	for i in range(entries.size()):
		var e = entries[i]
		var w = host._fx_card(e["card"], CARD) if host != null else null
		if w == null:
			continue
		w.position = Vector2(10 + i * STEP, 20 + (entries.size() - 1 - i) * 4)
		w.mouse_filter = Control.MOUSE_FILTER_PASS
		w.tooltip_text = "%s (%s)%s" % [str(w.info.get("name", "")), "yours" if e["mine"] else "enemy's", ", resolves next" if e["top"] else ""]
		add_child(w)
		cards.append(w)
	return self

# Over the right end of the attack lanes, centred on the centre line (once the table has been laid out).
func _ready():
	_place.call_deferred()

func _place():
	if host == null or not is_inside_tree():
		return
	var lanes = host.lane_rows
	if lanes.size() < 2 or not is_instance_valid(lanes[0]) or not is_instance_valid(lanes[1]):
		return
	var a = lanes[0].get_parent().get_global_rect()
	var b = lanes[1].get_parent().get_global_rect()
	var right = max(a.end.x, b.end.x)
	var centre_y = (min(a.position.y, b.position.y) + max(a.end.y, b.end.y)) / 2.0
	global_position = Vector2(right - size.x - 6, centre_y - size.y / 2)

func _process(delta):
	pulse = fmod(pulse + delta, 2.0)
	queue_redraw()

func _draw():
	# each card glows in its owner's colour; the one that resolves next pulses
	for i in range(min(cards.size(), entries.size())):
		var w = cards[i]
		if not is_instance_valid(w):
			continue
		var e = entries[i]
		var col = Color(0.45, 0.75, 1.0) if e["mine"] else Color(1.0, 0.45, 0.4)
		var r = Rect2(w.position, w.size)
		var glow = 0.5 + 0.5 * sin(pulse * PI) if e["top"] else 0.35
		for k in range(4):
			var g = r.grow(3 + k * 3)
			draw_rect(g, Color(col, (0.10 - k * 0.022) * (0.6 + glow)), false, 3.0)

# Where the arrow to the target of stack item i starts (global), or Vector2.ZERO: the aim layer draws the
# arrows (aim_layer._draw_stack) from the cards here.
func card_point(i) -> Vector2:
	if i < 0 or i >= cards.size() or not is_instance_valid(cards[i]) or not is_inside_tree():
		return Vector2.ZERO
	var r = cards[i].get_global_rect()
	return r.get_center() + Vector2(-r.size.x * 0.3, 0)
