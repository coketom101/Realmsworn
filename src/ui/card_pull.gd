extends RefCounted
# A card you drag is drawn to where it wants to go (2026-12-25, "Better card play"):
#   - A unit or landmark to its own place in your back row: over the table the row opens a gap for it, the place lights
#     up in its region's colour, and the closer the card comes the harder it is pulled in. A spell without a target is
#     drawn to the middle of the table, where it is shown.
#   - A card that needs a target strains out of your hand towards the one you aim at, and the arrow jumps the last bit
#     to it: near a target (REACH) counts as on it, which a finger that hides the target needs. Pointing straight at
#     something that is no target, or back over the hand, never does.
# It moves pictures only: letting go plays a card by where the pointer is, as before (aim_layer.gd release).
# nearest(), grip() and pulled() are pure (tests/suites/card_pull.gd). The host gives landing_place(i) (battle_board.gd).
const Haptics = preload("res://src/ui/haptics.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")

const REACH = 34.0       # px round a target that still count as on it
const KEEP = 1.5         # times as far before it lets go again, so it does not flicker at the rim
const GRIP = 0.62        # how much of the way a card is pulled when it is right at its place
const EDGE = 70.0        # px over the hand in which the pull comes on (sooner when its place is nearer than that)
const FELT = 0.2         # the grip at which you feel it take hold (a soft tick, a short buzz)
const STRAIN = 10.0      # px a card with a target leans out of the hand towards the pointer...
const STRAIN_HOT = 26.0  # ... and towards a target it has found
const OPEN_SPEED = 13.0  # how fast the row opens and closes

# ---------- pure ----------

# The target the pointer means: the one under it, else the nearest within reach. rects: uid -> Rect2 of the valid
# targets; last: the one it held a moment ago (-1 for none).
static func nearest(pos: Vector2, rects: Dictionary, last := -1) -> int:
	var best = -1
	var least = INF
	for uid in rects:
		var r = rects[uid]
		var d = pos.distance_to(pos.clamp(r.position, r.end))
		if d <= REACH * (KEEP if uid == last else 1.0) and (d < least or (d == least and uid == last)):
			best = uid
			least = d
	return best

# How hard a place pulls a card `d` px away from it, 0 to GRIP; nothing from `reach` px on.
static func grip(d: float, reach: float) -> float:
	var near = clampf(1.0 - d / maxf(1.0, reach), 0.0, 1.0)
	return GRIP * near * near

# Where a card whose middle would be at `at` is drawn to. on: 0-1, how far the pull has come on.
static func pulled(at: Vector2, place: Vector2, reach: float, on := 1.0) -> Vector2:
	return at.lerp(place, grip(at.distance_to(place), reach) * clampf(on, 0.0, 1.0))

# ---------- one drag ----------
var place = {}      # host.landing_place: {"rect", "slot" (a place in the row, or just the middle), "col", "moves", "reach"}
var held = 0.0      # how hard it pulls now (0-GRIP)
var near = 0.0      # 0-1: how much of the place shows
var open = 0.0      # 0-1: how far the row has opened
var _felt = false
var _want = 0.0
var _moved = {}     # row child -> how far it has moved over so far
var _row = null     # their row

func begin(host, i):
	close_now()
	place = host.landing_place(i) if host != null and host.has_method("landing_place") else {}
	held = 0.0
	near = 0.0
	_felt = false
	_want = 0.0
	for m in place.get("moves", []):
		if is_instance_valid(m[0]):
			_moved[m[0]] = 0.0
			_row = m[0].get_parent()
	if _row is Container:
		_row.sort_children.connect(_laid_out)

# The row was laid out again: everyone is back at their place and makes room anew.
func _laid_out():
	for c in _moved:
		_moved[c] = 0.0

# The held card's top-left corner for a pointer at `pos` that would put it at `goal`.
func toward(goal: Vector2, size: Vector2, pos: Vector2, hand_top: float) -> Vector2:
	if place.is_empty():
		return goal
	var edge = clampf((hand_top - place["rect"].get_center().y) * 0.5, 16.0, EDGE)
	var on = clampf((hand_top - pos.y) / edge, 0.0, 1.0)
	_want = on
	var mid = goal + size / 2.0
	var goes = pulled(mid, place["rect"].get_center(), place["reach"], on)
	held = grip(mid.distance_to(place["rect"].get_center()), place["reach"]) * on
	return goes - size / 2.0

# True once, as it takes hold (and again after it has let go).
func takes_hold() -> bool:
	if held >= FELT and not _felt:
		_felt = true
		return true
	if held < FELT * 0.5:
		_felt = false
	return false

# One frame: the row opens while the card is over the table and closes when it leaves.
func step(delta: float, dragging: bool):
	if _moved.is_empty() and near == 0.0 and not dragging:
		return
	var to = _want if dragging else 0.0
	var k = 1.0 - exp(-OPEN_SPEED * maxf(0.0, delta))
	near = lerpf(near, to, k)
	open = lerpf(open, to, k)
	if not dragging and open < 0.01:
		close_now()
		return
	for m in place.get("moves", []):
		if is_instance_valid(m[0]) and _moved.has(m[0]):
			Reactions.shift(m[0], float(m[1]) * open - _moved[m[0]])
			_moved[m[0]] = float(m[1]) * open

# The card was played: the row stays open for it, and the redraw goes on from there.
func played():
	if is_instance_valid(_row) and _row is Container and _row.sort_children.is_connected(_laid_out):
		_row.sort_children.disconnect(_laid_out)
	_row = null
	_moved = {}
	place = {}
	near = 0.0
	open = 0.0

func close_now():
	for c in _moved:
		if is_instance_valid(c):
			Reactions.shift(c, -_moved[c])
	played()

static func tick(host, node):
	if host != null and host.has_method("sfx"):
		host.sfx("hover")
	Haptics.pattern("tap", node)

# The place waiting for the card: a soft rim in its region's colour that closes in on the place as the card nears.
func draw(ci: CanvasItem, origin: Vector2, pulse: float):
	if place.is_empty() or not place["slot"] or near < 0.02:
		return
	var col = place["col"]
	var hold = held / GRIP
	var r = Rect2(place["rect"].position - origin, place["rect"].size).grow(lerpf(7.0, 1.0, hold))
	var beat = 0.5 + 0.5 * sin(pulse * TAU)
	for k in range(3):
		var box = StyleBoxFlat.new()
		box.draw_center = k == 0
		box.bg_color = Color(col, (0.10 + 0.16 * hold) * near)
		box.border_color = Color(col.lightened(0.35 if k == 0 else 0.0), ((0.6 + 0.3 * hold) if k == 0 else (0.22 - 0.09 * k) * (0.6 + 0.4 * beat)) * near)
		box.set_border_width_all(2 if k == 0 else 3)
		box.set_corner_radius_all(9 + k * 3)
		box.anti_aliasing = true
		ci.draw_style_box(box, r.grow(k * 3.0))
