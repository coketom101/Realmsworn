extends HFlowContainer
# Cards in rows that fill the width (design overhaul part 5, 2026-12-26): as many to a row as fit at the least size,
# then a little bigger until the row ends at the edge. A deck of fixed-size cards left a strip of bare panel beside it.
const GAP = 12
var least = Vector2(120, 168)
var most_w = 200.0

func setup(smallest: Vector2, biggest_w: float = 200.0):
	least = smallest
	most_w = biggest_w
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", GAP)
	add_theme_constant_override("v_separation", GAP)
	resized.connect(_fit)
	child_entered_tree.connect(func(_c): _fit.call_deferred())
	return self

# The width of one card in a row `room` wide (pure).
static func card_w(room: float, least_w: float, most: float) -> float:
	var n = maxi(1, int(floor((room + GAP) / (least_w + GAP))))
	return clampf(floor((room - GAP * (n - 1)) / n), least_w, most)

func _fit():
	if size.x < least.x:
		return
	var w = card_w(size.x, least.x, most_w)
	var to = Vector2(w, round(w * least.y / least.x))
	for c in get_children():
		if c is Control and not c.custom_minimum_size.is_equal_approx(to):
			c.custom_minimum_size = to
			c.queue_redraw()
