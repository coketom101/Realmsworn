extends Control
# A soft gold ring that breathes around what a tutorial coach is talking about (astralab's tutorial highlight).
# It follows its target's place every frame. The target is a control (or an Array of them), or control names
# looked up under `search_root` (resolved again whenever the page is rebuilt, so a ring survives redraws).

var target = null        # a Control, or an Array of Controls
var names = []           # control names to find under search_root when target is not set
var search_root = null
var calm = false         # Reduce motion / effects off: no breathing
var t = 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 9

# The controls the ring goes around right now (names are looked up again when the old ones went away).
func targets() -> Array:
	if target != null:
		return target if target is Array else [target]
	if names.is_empty() or not is_instance_valid(search_root):
		return []
	var out = []
	for n in names:
		var found = _newest(search_root, str(n))
		if found != null:
			out.append(found)
	return out

static func _newest(root, name) -> Variant:
	var hit = null
	for c in root.find_children(name, "Control", true, false):
		# outside the scene tree (tests) nothing is "visible in tree": then the newest one that is shown
		if not c.is_queued_for_deletion() and (c.is_visible_in_tree() or (not root.is_inside_tree() and c.visible)):
			hit = c
	return hit

func _process(delta):
	t += delta
	var r = Rect2()
	for n in targets():
		if is_instance_valid(n) and n.is_visible_in_tree():
			var nr = _seen_rect(n)
			if nr.size.x > 0 and nr.size.y > 0:
				r = nr if r.size == Vector2.ZERO else r.merge(nr)
	visible = r.size != Vector2.ZERO
	if not visible:
		return
	r = r.grow(8)
	global_position = r.position
	size = r.size
	queue_redraw()

# The part of a control that is on screen: cut by any clipping parent (a map stop scrolled out of its panel).
static func _seen_rect(n) -> Rect2:
	var r = n.get_global_rect()
	var p = n.get_parent()
	while p != null and p is CanvasItem:
		if p is Control and p.clip_contents:
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r

func _draw():
	var pulse = 0.0 if calm else 0.5 + 0.5 * sin(t * TAU / 1.4)
	var rect = Rect2(Vector2.ZERO, size)
	var gold = Color("#f3d48a")
	if abs(size.x - size.y) < size.x * 0.2:
		# a round target (the turn ring, a Nexus orb, a map stop): circles
		var c = size / 2.0
		var rad = min(size.x, size.y) / 2.0
		for i in range(4):
			draw_arc(c, rad + 2 + i * 3 + pulse * 3, 0, TAU, 64, Color(gold, 0.12 * (1.0 - i / 4.0) * (0.6 + 0.4 * pulse)), 3.0, true)
		draw_arc(c, rad, 0, TAU, 64, Color(gold, 0.75 + 0.25 * pulse), 2.0, true)
		return
	for i in range(4):
		var g = rect.grow(2 + i * 3 + pulse * 3)
		draw_rect(g, Color(gold, 0.12 * (1.0 - i / 4.0) * (0.6 + 0.4 * pulse)), false, 3.0)
	draw_rect(rect, Color(gold, 0.75 + 0.25 * pulse), false, 2.0)
