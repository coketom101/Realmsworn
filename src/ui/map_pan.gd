extends Control
# The adventure map's window: holds one content control (the MapView with its stop buttons) and lets the player
# move around it by dragging with the mouse or a finger and zoom with the mouse wheel, a pinch or a trackpad.
# A short press still taps the stop under it; once a press has moved past DRAG_SLOP it is a drag, and the press on
# the stop is cancelled. The rules (pan_by, zoom_at, focus_on, clamp) are plain functions so tests can call them
# without a window; handle(event) is the input side.
const DRAG_SLOP = 10.0      # pixels a press may move and still be a tap
const ZOOM_MIN = 0.5
const ZOOM_MAX = 1.6
const WHEEL_STEP = 1.1

var content = null          # the map itself; its size at zoom 1 is `extent`
var extent = Vector2.ZERO
var zoom = 1.0
var offset = Vector2.ZERO   # where the content's top left corner sits inside this control
var under = null            # something drawn behind the map that follows it (NightUI.NightSky), or null
var land = null             # the landscape under the map (MapLand.Land): it goes wherever the map goes
var view_override = null    # tests: the size to use instead of the control's own
var zoom_changed = Callable()   # called with the new zoom (the screen remembers it for the next map)
var moved = Callable()          # called with the new offset whenever the map moves (the screen remembers it too)
var home = null             # "you are here": the map point (zoom 1) the map opens on and Back to me returns to
var home_button = null      # shown only while the view is away from home
var smooth = true           # glide to home instead of jumping (off with reduced motion and outside the scene tree)
const AWAY = 40.0           # pixels the view may be off home before Back to me shows
const GLIDE_SECONDS = 0.45

var _press = null           # where the pointer went down, or null
var _dragging = false
var _last = Vector2.ZERO
var _touches = {}           # finger index -> position
var _pinch = 0.0            # the finger distance the pinch started from (0 = none)
var _wants_open = false     # open_on was called before this control had its size
var _open_from = null
var _glide = null
var _above = null           # [map point, room] while show_above holds the view
var foot_cover = 0.0        # the view's foot covered by the map's own HUD (upright: the champion chip); home centres above it
var _at_home = false        # the view sits where focus_on(home) put it: a resize (the page settling) re-centres it
var show_over = 0.0:        # how far above its window the map still shows (behind the notes over it): only drawn there, a
	set(v):                 # press there is not the map's. Without it a stop's name is cut in half on open land.
		show_over = v
		queue_redraw()
var tail = 0.0              # extra room to move the map up, for a sheet covering the view's foot (upright stop preview)

# (A control that clips is cut to its drawing box, which Godot sets to its size just before this.)
func _draw():
	if show_over > 0.0:
		_cut_at(self, show_over)

static func _cut_at(c: Control, over: float):
	RenderingServer.canvas_item_set_custom_rect(c.get_canvas_item(), true, Rect2(0, -over, c.size.x, c.size.y + over))

# ... and the scrolling page the map sits in may show this much above itself (the gap under the run bar).
func open_page(over: float):
	var p = get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	if p != null:
		p.draw.connect(func(): _cut_at(p, over))
		p.queue_redraw()

func _init():
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func set_content(c, content_extent):
	content = c
	extent = content_extent
	c.custom_minimum_size = extent
	c.size = extent
	add_child(c)
	_place()

func _notification(what):
	if what == NOTIFICATION_RESIZED:
		if _wants_open and view_size().x > 0:
			_wants_open = false
			_open()
		elif _above != null:
			show_above(_above[0], _above[1])
		elif _glide != null:
			go_home()        # still on its way: the middle of the view is somewhere else now
		elif _at_home:
			focus_on(home)   # the page was still settling when the map opened (upright guided runs opened on the old size)
		else:
			_place()

func view_size() -> Vector2:
	return view_override if view_override != null else size

# The zoom at which the whole map fits the view (never above 1: a small map is not blown up).
func fit_zoom() -> float:
	var v = view_size()
	if extent.x <= 0 or extent.y <= 0 or v.x <= 0 or v.y <= 0:
		return 1.0
	return clamp(min(v.x / extent.x, v.y / extent.y), ZOOM_MIN, 1.0)

# How far the map can be moved: Vector2(sideways, up and down) in pixels (0 when it fits).
func room() -> Vector2:
	var over = extent * zoom - view_size()
	return Vector2(max(0.0, over.x), max(0.0, over.y))

# A map smaller than the view on an axis sits in the middle of that axis (offset stays 0 there).
func lead() -> Vector2:
	var spare = view_size() - extent * zoom
	return Vector2(max(0.0, spare.x) / 2.0, max(0.0, spare.y) / 2.0)

func can_pan() -> bool:
	return room() != Vector2.ZERO

func _clamped(at) -> Vector2:
	var r = room()
	return Vector2(clamp(at.x, -r.x, 0.0), clamp(at.y, -r.y - tail, 0.0))

func _place():
	offset = _clamped(offset)
	if content != null and is_instance_valid(content):
		content.scale = Vector2(zoom, zoom)
		content.position = (offset + lead()).round()
	if under != null and is_instance_valid(under):
		under.queue_redraw()
	if land != null and is_instance_valid(land):
		land.follow()
	if home_button != null and is_instance_valid(home_button):
		home_button.visible = is_away() and _glide == null   # not while the map is still gliding home
		home_button.position = view_size() - home_button.size - Vector2(12, 12)
	if moved.is_valid():
		moved.call(offset)

# Moves the map by `delta` pixels (a drag to the right shows what is further left). Returns how far it moved.
func pan_by(delta) -> Vector2:
	_stop_glide()
	_at_home = false
	var before = offset
	offset = _clamped(offset + delta)
	_place()
	return offset - before

# Zooms by `factor`, keeping the map point under `point` (in this control) where it is.
func zoom_at(point, factor):
	var z = clamp(zoom * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(z, zoom):
		return
	_stop_glide()
	_at_home = false
	var on_map = (point - offset - lead()) / zoom
	zoom = z
	offset = point - lead() - on_map * zoom
	_place()
	if zoom_changed.is_valid():
		zoom_changed.call(zoom)

# Keyboard focus (KeyNav): a stop moved to with the arrow keys is brought into the view.
func show_control(c):
	var r = get_global_rect().grow(-24.0)
	var at = c.get_global_rect().get_center()
	if r.size.x <= 0 or r.encloses(c.get_global_rect()):
		return
	var s = get_global_transform().get_scale()
	pan_by((r.get_center() - at) / Vector2(maxf(s.x, 0.01), maxf(s.y, 0.01)))

# Centres the view on a map point (at zoom 1 coordinates), as far as the map's edges allow.
func focus_on(map_point):
	_stop_glide()
	_at_home = home != null and map_point == home
	offset = _centre(map_point)
	_place()

# The offset that puts a map point in the middle of the uncovered part of the view.
func _centre(map_point) -> Vector2:
	var v = view_size()
	return Vector2(v.x / 2.0, max(v.y - foot_cover, v.y * 0.5) / 2.0) - map_point * zoom

# Shows a map point in the middle of the part of the view above `cover_top` (a screen y where a sheet starts); the
# map may move up past its foot by the covered height until clear_tail().
func show_above(map_point, cover_top):
	_above = [map_point, cover_top]
	if view_size().y <= 0:
		return   # not laid out yet: _open() does it
	_stop_glide()
	_at_home = false
	var room = clamp(cover_top - get_global_rect().position.y, 80.0, view_size().y)
	tail = view_size().y - room
	offset = Vector2(view_size().x / 2.0, room / 2.0) - lead() - map_point * zoom
	_place()

func clear_tail():
	tail = 0.0
	_above = null
	_place()

# Opens the map on "you are here". With `from` (where the view was on the last map) it starts there and glides
# over, so the map is seen to follow you from stop to stop.
func open_on(map_point, from = null):
	home = map_point
	_open_from = from
	if view_size().x <= 0 and view_override == null:
		_wants_open = true   # not laid out yet: do it when the size is known
		return
	_open()

func _open():
	if _above != null:
		_open_from = null
		show_above(_above[0], _above[1])
		return
	if _open_from != null:
		offset = _open_from
		_place()
		_open_from = null
		go_home()
	else:
		focus_on(home)

# Where the map sits when it is centred on home.
func home_offset() -> Vector2:
	return _clamped(_centre(home)) if home != null else offset

# True when the player has moved the map away from where they are.
func is_away() -> bool:
	return home != null and offset.distance_to(home_offset()) > AWAY

# Back to me: glides (or jumps) back to home.
func go_home():
	if home == null:
		return
	_stop_glide()
	var to = home_offset()
	if not smooth or not is_inside_tree() or offset.distance_to(to) < 2.0:
		focus_on(home)
		return
	_glide = create_tween()
	_glide.tween_method(_glide_step, offset, to, GLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide.finished.connect(_glide_done)
	_place()

func _glide_done():
	_glide = null
	_at_home = true
	_place()

func _glide_step(at):
	offset = at
	_place()

func _stop_glide():
	if _glide != null and _glide.is_valid():
		_glide.kill()
	_glide = null

func set_home_button(b):
	home_button = b
	b.visible = false
	add_child(b)
	b.pressed.connect(go_home)

# TouchInput asks this: the map keeps drags that start on it (it is not a scroll list).
func owns_drag(global_pos) -> bool:
	return is_visible_in_tree() and get_global_rect().has_point(global_pos)

func _inside(global_pos) -> bool:
	return view_override != null or (is_visible_in_tree() and get_global_rect().has_point(global_pos) and not _covered(global_pos))

# A panel over the map (the run viewer, the full card view) takes the press: the map under it must not pan or zoom
# (UI pass 26: dragging the run viewer's cards on a sideways phone moved the map behind it and the list never
# scrolled). The control on top is the map's own, one of its pages behind it, or nothing at all, else it covers.
const TouchInput = preload("res://src/ui/touch_input.gd")
func _covered(global_pos) -> bool:
	if not is_inside_tree():
		return false
	var top = TouchInput.control_at(get_tree().root, global_pos)
	return top != null and top != self and not is_ancestor_of(top) and not top.is_ancestor_of(self)

func _local(global_pos) -> Vector2:
	return global_pos - (global_position if view_override == null else Vector2.ZERO)

func _input(event):
	if handle(event) and is_inside_tree():
		get_viewport().set_input_as_handled()

# Returns true when the event was used for moving or zooming the map and must not reach the stops.
func handle(event) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed and _inside(event.position):
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch = _finger_gap() if _touches.size() == 2 else 0.0
		if _touches.size() == 2:
			_cancel_press()   # two fingers: a pinch, not a tap or a drag
		return false
	if event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return false
		_touches[event.index] = event.position
		if _touches.size() == 2 and _pinch > 0.0:
			var gap = _finger_gap()
			if gap > 1.0:
				var keys = _touches.keys()
				zoom_at(_local((_touches[keys[0]] + _touches[keys[1]]) / 2), gap / _pinch)
				_pinch = gap
			return true
		return false
	if event is InputEventMagnifyGesture:
		if not _inside(event.position):
			return false
		zoom_at(_local(event.position), event.factor)
		return true
	if event is InputEventPanGesture:
		if not _inside(event.position) or not can_pan():
			return false
		pan_by(-event.delta * 30.0)
		return true
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if not event.pressed or not _inside(event.position):
				return false
			zoom_at(_local(event.position), WHEEL_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_STEP)
			return true
		if not event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			return false
		if event.pressed:
			_dragging = false
			_press = event.position if _inside(event.position) and _touches.size() < 2 else null
			_last = event.position
			return false
		var was = _dragging
		_press = null
		_dragging = false
		return was and event.button_index != MOUSE_BUTTON_LEFT   # the left release ends a press that was already cancelled
	if event is InputEventMouseMotion and _press != null:
		if _touches.size() >= 2:
			return true   # pinching: the first finger does not also drag
		if not _dragging:
			if event.position.distance_to(_press) < DRAG_SLOP:
				return false
			if not can_pan():
				_press = null
				return false
			_dragging = true
			_last = _press
			_cancel_press()
		pan_by(event.position - _last)
		_last = event.position
		return true
	return false

func is_dragging() -> bool:
	return _dragging

func _finger_gap() -> float:
	var keys = _touches.keys()
	return _touches[keys[0]].distance_to(_touches[keys[1]]) if keys.size() == 2 else 0.0

# The stop under the pointer was pressed when the drag began: it must not count as a tap when the button lifts.
func _cancel_press():
	_press = _press if _dragging else null
	if content != null and is_instance_valid(content):
		content.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
