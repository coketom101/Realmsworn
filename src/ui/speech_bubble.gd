extends Control
# A speech bubble with a tail (2026-12-08, Thomas: bosses that talk, written lines, no audio). It never takes
# input. main._speech_bubble rebuilds it on every battle redraw with the time it has left, so only the first build
# fades in. Setup: setup(speaker, text, tail_down, seconds_left, fade_in).

const UITheme = preload("res://src/ui/ui_theme.gd")

const WIDTH = 300.0
const WIDE = 420.0     # a long line gets a wider, lower bubble: it fits between the rows of the table
const LONG = 60        # letters
const TAIL = 12.0
const FILL = Color(0.07, 0.06, 0.09, 0.93)
const RIM = Color(0.86, 0.68, 0.36)

var speaker = ""
var text = ""
var tail_down = false   # true: the tail points down (the bubble sits above the speaker)
var tail_left = false   # true: the tail points left (the bubble sits beside its target)
var target: Control = null   # follow this control (the enemy Nexus): sit to its right, the tail pointing at it

func setup(who: String, said: String, down: bool, seconds_left: float, fade_in: bool):
	speaker = who
	text = said
	tail_down = down
	name = "SpeechBubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	var box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(14, 10 + (0.0 if tail_down else TAIL))
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	var who_label = Label.new()
	who_label.name = "Speaker"
	who_label.text = who.to_upper()
	who_label.add_theme_font_size_override("font_size", UITheme.fs(11))
	who_label.add_theme_color_override("font_color", RIM)
	box.add_child(who_label)
	var line = Label.new()
	line.name = "Line"
	line.text = "“%s”" % said
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var wide = WIDE if said.length() > LONG else WIDTH
	line.custom_minimum_size = Vector2(wide - 28, 0)
	line.add_theme_font_size_override("font_size", UITheme.fs(14))
	line.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	box.add_child(line)
	# height from the text: about 36 letters a line at this size
	var rows = max(1, ceil(float(line.text.length()) / (34.0 * wide / WIDTH)))
	var h = 10 + 18 + rows * 20 + 12
	size = Vector2(wide, h + TAIL)
	custom_minimum_size = size
	left = seconds_left
	fades_in = fade_in
	return self

var left = 4.0
var fades_in = true

# (tweens need the scene tree; tests build the bubble outside it and only read its words)
# Beside a target: the tail on the left points at it, the bubble keeps up with the layout as it settles.
func follow(c: Control):
	target = c
	tail_left = true
	var box = get_child(0) if get_child_count() > 0 else null
	if box != null:
		box.position = Vector2(TAIL + 14, 10)
	size.x += TAIL
	custom_minimum_size = size
	return self

var avoid = []         # what it must not cover: controls, or Callables that give a Rect2 (units, cards, labels, buttons)
var panel = null       # the speaker's painting: the bubble starts beside it where the screen has room
var tail_at = 0.5      # how far down the bubble its tail leaves (it moves when the bubble steps aside; below 0: no tail)

func _process(_d):
	if target == null or not is_instance_valid(target) or not target.is_inside_tree() or get_parent() == null:
		return
	var r = target.get_global_rect()
	var origin = (get_parent() as Control).get_global_rect().position if get_parent() is Control else Vector2.ZERO
	var h = size.y - TAIL
	var solids = []
	for c in avoid:
		if c is Callable:
			solids.append(c.call())
		elif c != null and is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
			solids.append(c.get_global_rect())
	var view = get_viewport_rect().size
	var x = r.end.x + 6.0
	if panel != null and is_instance_valid(panel) and panel.is_inside_tree() and panel.get_global_rect().end.x + 6.0 + size.x < view.x:
		x = panel.get_global_rect().end.x + 2.0
	x = max(4.0, min(x, view.x - size.x - 4.0))
	var y = clear_y(x, r.get_center().y - h * 0.5, Vector2(size.x, h), solids, view.y)
	position = Vector2(x, y) - origin
	var far = (r.get_center().y - y) / h
	var k = clampf(far, 0.2, 0.8) if far > -0.4 and far < 1.4 else -1.0   # too far off to point at its speaker: no tail
	if not is_equal_approx(k, tail_at):
		tail_at = k
		queue_redraw()

# The height nearest to `y` where a bubble of `box` covers none of `solids`; when there is no such place, the one that
# covers least.
static func clear_y(x: float, y: float, box: Vector2, solids: Array, room: float) -> float:
	var best = y
	var least = INF
	for i in range(0, 60):
		for way in ([1.0] if i == 0 else [-1.0, 1.0]):
			var at = y + way * i * 6.0
			if at < 4.0 or at + box.y > room - 4.0:
				continue
			var r = Rect2(Vector2(x, at), box)
			var covered = 0.0
			for s in solids:
				covered += s.intersection(r).get_area()
			if covered <= 0.0:
				return at
			if covered < least - 1.0:
				least = covered
				best = at
	return best

func _ready():
	set_process(target != null)
	var t = create_tween()
	if fades_in:
		modulate.a = 0.0
		t.tween_property(self, "modulate:a", 1.0, 0.25)
	t.tween_interval(max(0.0, left - 0.6))
	t.tween_property(self, "modulate:a", 0.0, 0.35)

func _draw():
	if tail_left:
		var bl = Rect2(TAIL, 0, size.x - TAIL, size.y - TAIL)
		var sbl = StyleBoxFlat.new()
		sbl.bg_color = FILL
		sbl.border_color = RIM
		sbl.set_border_width_all(2)
		sbl.set_corner_radius_all(10)
		draw_style_box(sbl, bl)
		if tail_at < 0.0:
			return
		var y = bl.size.y * tail_at
		var tl = PackedVector2Array([Vector2(TAIL + 1, y - 9), Vector2(TAIL + 1, y + 9), Vector2(0, y + 2)])
		draw_colored_polygon(tl, FILL)
		draw_polyline(PackedVector2Array([tl[0], tl[2], tl[1]]), RIM, 2.0, true)
		return
	var top = 0.0 if tail_down else TAIL
	var body = Rect2(0, top, size.x, size.y - TAIL)
	var sb = StyleBoxFlat.new()
	sb.bg_color = FILL
	sb.border_color = RIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	draw_style_box(sb, body)
	var x = 36.0
	var tail: PackedVector2Array
	if tail_down:
		tail = PackedVector2Array([Vector2(x - 9, body.end.y - 1), Vector2(x + 9, body.end.y - 1), Vector2(x - 2, size.y)])
	else:
		tail = PackedVector2Array([Vector2(x - 9, top + 1), Vector2(x + 9, top + 1), Vector2(x - 2, 0)])
	draw_colored_polygon(tail, FILL)
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), RIM, 2.0, true)
