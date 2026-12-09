extends RefCounted
# A free corner for the things that ride along a battle (your pet, Posy): Thomas, 2026-12-08 on his phone, "find a
# space in bottom left does not cover anything". solids() lists what is drawn on the page (labels, buttons, cards,
# the lanes...), find() looks for the lowest, then leftmost, square in a region that touches none of them.
# Pure rectangles in find(), so tests need no layout.

# The rectangles of what is drawn on `root` (global): visible controls that are not plain containers or full-screen
# layers. Controls under any node in `skip` (the pet itself, Posy) are left out.
static func solids(root: Node, view: Vector2, skip: Array = []) -> Array:
	var out = []
	_walk(root, view, skip, out)
	return out

static func _walk(n: Node, view: Vector2, skip: Array, out: Array):
	if n == null or skip.has(n):
		return
	if n is CanvasItem and not n.visible:
		return
	if n is Control and not n is Container:
		var r = n.get_global_rect()
		var big = r.size.x >= view.x * 0.8 or r.size.y >= view.y * 0.6
		if r.size.x > 2.0 and r.size.y > 2.0 and not big and _drawn(n):
			out.append(r)
	for c in n.get_children():
		_walk(c, view, skip, out)

# Plain Controls with nothing of their own to draw (slots, spacers) don't count; everything else does.
static func _drawn(n: Control) -> bool:
	if n.get_class() != "Control":
		return true
	return n.get_script() != null   # self-drawing controls (cards, tiles, chips) have a script

# The lowest free square of `side` inside `region` (rows `step` px apart), nearest the right edge (from_right) or
# the left one, or null when none fits. A square keeps `gap` px from everything; a blocked try jumps past what
# blocked it.
static func find(solids_list: Array, region: Rect2, side: float, gap := 6.0, step := 6.0, from_right := false) -> Variant:
	var near = solids_list.filter(func(s): return s.intersects(region.grow(gap)))
	var y = region.end.y - side
	while y >= region.position.y - 0.01:
		if from_right:
			var x = region.end.x - side
			while x >= region.position.x - 0.01:
				var hit = _hit(near, Rect2(x, y, side, side).grow(gap))
				if hit == null:
					return Rect2(x, y, side, side)
				x = min(x - 1.0, hit.position.x - gap - side)
		else:
			var x = region.position.x
			while x + side <= region.end.x + 0.01:
				var hit = _hit(near, Rect2(x, y, side, side).grow(gap))
				if hit == null:
					return Rect2(x, y, side, side)
				x = max(x + 1.0, hit.end.x + gap)
		y -= step
	return null

static func _hit(solids_list: Array, r: Rect2) -> Variant:
	for s in solids_list:
		if s.intersects(r):
			return s
	return null

# The bottom-right part of the page where your pet looks for room (Thomas, 2026-12-08: "I think right is better
# for pet"): the right third, lower half.
static func bottom_right(view: Vector2, margin := 4.0) -> Rect2:
	return Rect2(view.x * 0.67, view.y * 0.45, view.x * 0.33 - margin, view.y * 0.55 - margin)

# The bottom-left part of the page where riders look for room: the left third, lower half.
static func bottom_left(view: Vector2, margin := 4.0) -> Rect2:
	return Rect2(margin, view.y * 0.45, view.x * 0.33, view.y * 0.55 - margin)

# What a rider must leave room for beyond what is drawn now (2.6 playtest, Thomas: "pets and posy keep moving"):
# riders now take their spot once per battle and keep it, so the hand's whole strip counts as taken (cards fan
# wider as the hand grows), from the top of its highest card to the strip's foot.
static func reserved(ui) -> Array:
	var out = []
	var holder = ui.get("hand_holder")
	if holder == null or not is_instance_valid(holder) or not holder.is_inside_tree():
		return out
	var band = holder.get_global_rect()
	if band.size.x <= 2.0:
		return out
	for w in ui.get("hand_widgets") if ui.get("hand_widgets") != null else []:
		if is_instance_valid(w) and w is Control and w.is_inside_tree():
			band = band.merge(w.get_global_rect())
	out.append(band)
	return out

# True when a rider's battle spot is settled: the battle page has been laid out (its hand strip has a size).
static func laid_out(ui) -> bool:
	var holder = ui.get("hand_holder")
	return holder != null and is_instance_valid(holder) and holder.is_inside_tree() and holder.size.x > 2.0
