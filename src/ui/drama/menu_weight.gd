extends RefCounted
# Menus with weight (Thomas, 2026-12-22): things in the menus have a body.
#   settle(...)   a relic drops into its slot and locks: it falls from above the slot, lands with two clicks, a ring of
#                 dust and a short buzz (menu_fx.gd relic_set)
#   turn(...)     another section of a hub or of a champion's page turns over like a leaf of a heavy book
#   ring(...)     a star rings as it is lit, each of the six a note higher than the last (menu_fx.gd)
# Off with Battle drama off; no motion with Reduce motion (Drama is off then).
const Drama = preload("res://src/ui/drama/drama.gd")
const Haptics = preload("res://src/ui/haptics.gd")

const FALL = 0.15          # seconds a relic takes to reach its slot
const TURN = 0.3           # seconds a page takes to turn
const NOTES = [0, 2, 4, 7, 9, 12]   # half tones over the first star's bell, one each for the six stars

# How much higher the bell of star `n` rings (1-6; 0: a bonus star, the lowest).
static func note(n: int) -> float:
	return pow(2.0, NOTES[clampi(n - 1, 0, NOTES.size() - 1)] / 12.0) if n > 0 else 0.84

# "s3" -> 3: which of the six stars a constellation node is (0: a bonus star).
static func star_of(node_id: String) -> int:
	return int(node_id.substr(1)) if node_id.length() == 2 and node_id[0] == "s" and node_id[1].is_valid_int() else 0

static func ring(ui, n: int):
	if Drama.on():
		ui.sound_at("ring", note(n))

# `c`: the slot on the rebuilt page. land: called as it lands (the light and dust go there).
static func settle(ui, c, land: Callable):
	c.pivot_offset = c.size / 2.0
	var over = c.z_index
	c.z_index = 5
	c.scale = Vector2(1.2, 1.2)
	c.rotation = -0.02
	c.modulate = Color(1.0, 1.0, 1.0, 0.75)
	var t = c.create_tween()
	t.tween_property(c, "scale", Vector2(0.965, 0.965), FALL).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "rotation", 0.0, FALL).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "modulate", Color.WHITE, FALL * 0.7)
	t.tween_callback(func():
		c.z_index = over
		c.modulate = Color(1.35, 1.25, 1.0)
		ui.sound_at("latch", 1.0)
		Haptics.thump(6.0)
		land.call())
	t.tween_property(c, "scale", Vector2(1.012, 1.012), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "modulate", Color.WHITE, 0.4)
	t.tween_property(c, "scale", Vector2.ONE, 0.09)

# A leaf turns over `room` (a rectangle on the screen) and shows the new section under it. back: it turns the other way.
static func turn(ui, layer, room: Rect2, back: bool):
	if not Drama.on() or layer == null or room.size.x < 40.0 or room.size.y < 40.0:
		return
	var old = layer.get_node_or_null("Leaf")
	if old != null:
		old.free()
	var leaf = Leaf.new()
	leaf.name = "Leaf"
	leaf.back = back
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(leaf)
	leaf.global_position = room.position
	leaf.size = room.size
	ui.sound_at("leaf", 1.06 if back else 1.0)
	var t = leaf.create_tween()
	t.tween_method(leaf.pose, 0.0, 1.0, TURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(leaf.queue_free)

# One leaf seen turning about its spine: its free edge swings over from one side to the other, taller while it stands
# up, lit on its face and dark on its back, with its shadow running ahead. Three shaded shapes, no picture.
class Leaf extends Control:
	const FACE = Color(0.075, 0.09, 0.17)
	const LIT = Color(0.2, 0.23, 0.36)
	const EDGE = Color(0.95, 0.8, 0.48)
	var back = false
	var f = 0.0

	func pose(v: float):
		f = v
		queue_redraw()

	func _draw():
		var a = f * PI * 0.5            # 0: flat over the page, a quarter turn: edge on, gone
		var w = size.x
		var reach = w * cos(a)
		var rise = sin(a) * size.y * 0.05
		var thin = clampf((1.0 - f) * 3.0, 0.0, 1.0) * 0.94
		var spine = w if back else 0.0
		var edge = w - reach if back else reach
		var out = -1.0 if back else 1.0
		# its shadow on the page that comes out from under it
		var dark = Color(0, 0, 0, 0.5 * (1.0 - f))
		draw_polygon(PackedVector2Array([Vector2(edge, 0), Vector2(clampf(edge + out * 90.0, 0.0, w), 0), Vector2(clampf(edge + out * 90.0, 0.0, w), size.y), Vector2(edge, size.y)]),
			PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))
		var mid = lerpf(spine, edge, 0.62)
		var near = Color(FACE, thin)
		var lit = Color(FACE.lerp(LIT, 0.35 + 0.65 * sin(a)), thin)
		for part in [[spine, mid, near, lit, 0.0, 0.62], [mid, edge, lit, near, 0.62, 1.0]]:
			draw_polygon(PackedVector2Array([Vector2(part[0], -rise * part[4]), Vector2(part[1], -rise * part[5]), Vector2(part[1], size.y + rise * part[5]), Vector2(part[0], size.y + rise * part[4])]),
				PackedColorArray([part[2], part[3], part[3], part[2]]))
		draw_line(Vector2(edge, -rise), Vector2(edge, size.y + rise), Color(EDGE, thin * 0.8), 2.0, true)
