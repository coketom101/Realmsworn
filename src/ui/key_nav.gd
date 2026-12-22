extends Control
# Keyboard play on menu pages (Thomas chose it, 2026-12-19): arrow keys and Tab move between buttons, Enter or
# Space presses the one with the gold ring, Esc goes back (TouchInput.go_back, as before). Battles keep their
# own keys (KeyBindings) and are left alone here.
#
# Godot already moves focus between controls; this part fills the gaps:
#  - buttons drawn as cards, tiles, portraits, map stops and rail icons were made FOCUS_NONE so a click never left
#    them focused: outside battles they take keyboard focus (meta "no_key_focus" keeps one out);
#  - the first arrow or Tab press on a page with nothing focused lands on the page's main button (UITheme.primary)
#    or its top left button;
#  - one gold ring (drawn here, on top of everything) shows the focused control, only while the keyboard is in use
#    (a mouse click or a touch gives focus that is not shown: Control.has_focus(true));
#  - the focused control is scrolled into view, and a map moves to show it (show_control on an ancestor);
#  - a focused control tells its hover handlers it is hovered, so the details box follows the keyboard;
#  - when a press redraws the page, the focus goes back to the control in the same place (same path and words).
# KeyNav.plan_start (pure) is tested in tests/suites/key_nav.gd; tools/key_nav_check.gd walks real screens.
const PRIMARY_META = "primary"
const SKIP_META = "no_key_focus"
const RIM = Color("#f0d58a")
const GLOW = Color(0.94, 0.84, 0.54, 0.28)
const PAD = 3.0
const RESTORE_FRAMES = 6   # frames a redrawn page gets to build before the old focus is looked for

var ui
var keyboard = false:       # the last input was a keyboard move
	set(v):
		if keyboard != v and ui != null and ui.shell != null:
			ui.shell.show_keys(v)
		keyboard = v
var last_key = ""           # where the visible focus was (see key_of)
var lost = -1               # frames since the focused control left the tree while the keyboard was in use (-1 none)
var hovered = null          # the control told it is hovered by the keyboard
var ring = Rect2()

func _init(main_ui):
	ui = main_ui
	name = "KeyNavRing"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_process(false)

func attach():
	if not ui.is_inside_tree():
		return
	var layer = CanvasLayer.new()
	layer.name = "KeyNavLayer"
	layer.layer = 120
	layer.add_child(self)
	ui.add_child(layer)
	ui.get_tree().node_added.connect(_on_node_added)
	ui.get_viewport().gui_focus_changed.connect(_on_focus)

func in_battle() -> bool:
	return ui.screen == "combat"

# ---------- focus for buttons drawn as pictures ----------
func _on_node_added(n):
	if n is BaseButton and not in_battle():
		_open_later.call_deferred(n)

func _open_later(n):
	if not is_instance_valid(n) or in_battle() or n.focus_mode != Control.FOCUS_NONE or n.has_meta(SKIP_META) \
			or n.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return   # (a card shown in a details box is a picture, not a button)
	n.focus_mode = Control.FOCUS_ALL

# ---------- input ----------
const MOVES = ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]

func _input(event):
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if keyboard:
			keyboard = false
			_unhover()
			_redraw_ring()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var move = false
	for a in MOVES:
		if event.is_action_pressed(a, true):
			move = true
	if not move and not event.is_action_pressed("ui_accept"):
		return
	keyboard = true
	set_process(true)
	if move and not in_battle() and not _focus_ok(get_viewport().gui_get_focus_owner()):
		var start = start_control()
		if start != null:
			start.grab_focus()
			get_viewport().set_input_as_handled()

func _focus_ok(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE

# ---------- where the keyboard starts ----------
# The controls a keyboard can stop on, in the topmost place that has any (an open panel or popup layer first,
# then the page).
func candidates() -> Array:
	var layers = []
	for n in ui.get_children():
		if n is CanvasLayer and n != get_parent() and n.visible:
			layers.append(n)
	layers.sort_custom(func(a, b): return a.layer > b.layer)
	for l in layers:
		var found = _focusables(l, [])
		if not found.is_empty():
			return found
	return _focusables(ui.screen_root if ui.screen_root != null and is_instance_valid(ui.screen_root) else ui, [])

func _focusables(n, out) -> Array:
	if n is CanvasItem and not n.visible:
		return out
	if n is Control and n.focus_mode == Control.FOCUS_ALL and n.size.x > 2 and n.size.y > 2 \
			and get_viewport_rect().intersects(n.get_global_rect()):
		out.append(n)
	for c in n.get_children():
		_focusables(c, out)
	return out

func start_control() -> Variant:
	var cs = candidates()
	var rows = []
	for c in cs:
		rows.append({"rect": c.get_global_rect(), "primary": int(c.get_meta(PRIMARY_META, 0)), "typing": c is LineEdit or c is TextEdit})
	var i = plan_start(rows)
	return cs[i] if i >= 0 else null

# Pure: which of the rows the keyboard starts on. A main button first (meta "primary": true = 1, or a higher number
# for a stronger pick, such as the map's next stop, 2), then the top left control (a typing box only when nothing
# else is there, so a key press never lands in a search field by surprise).
static func plan_start(rows) -> int:
	var best = -1
	var top = 0
	for i in rows.size():
		var rank = int(rows[i].get("primary", 0))
		if rank > top and not rows[i].get("typing", false):
			top = rank
			best = i
	if best >= 0:
		return best
	for i in rows.size():
		if rows[i].get("typing", false):
			continue
		if best < 0 or _before(rows[i]["rect"], rows[best]["rect"]):
			best = i
	if best < 0 and not rows.is_empty():
		best = 0
	return best

static func _before(a, b) -> bool:
	if absf(a.position.y - b.position.y) > 8.0:
		return a.position.y < b.position.y
	return a.position.x < b.position.x

# ---------- the focused control ----------
func _on_focus(c):
	_unhover()
	if c == null or not is_instance_valid(c):
		return
	if not c.tree_exiting.is_connected(_on_focus_leaving):
		c.tree_exiting.connect(_on_focus_leaving.bind(c), CONNECT_ONE_SHOT)
	if not keyboard or not c.has_focus(true):
		_redraw_ring()
		return
	last_key = key_of(c)
	lost = -1
	_bring_into_view(c)
	if not in_battle() and c.mouse_entered.get_connections().size() > 0:
		hovered = c
		c.mouse_entered.emit()
	set_process(true)
	_redraw_ring()

func _on_focus_leaving(c):
	if keyboard and c == get_viewport().gui_get_focus_owner():
		lost = 0
		set_process(true)

func _unhover():
	if hovered != null and is_instance_valid(hovered):
		hovered.mouse_exited.emit()
	hovered = null

func _bring_into_view(c):
	var p = c.get_parent()
	while p != null and p != ui:
		if p is ScrollContainer:
			p.ensure_control_visible(c)
		elif p.has_method("show_control"):
			p.show_control(c)
		p = p.get_parent()

# A control's place on the page: the names on its way up (unnamed nodes by class and place among their siblings)
# plus its words, so a redrawn page finds "the same" button again.
func key_of(c) -> String:
	var parts = []
	var n = c
	while n != null and n != ui and parts.size() < 12:
		var nm = str(n.name)
		parts.push_front(("%s#%d" % [n.get_class(), n.get_index(true)]) if nm.begins_with("@") else nm)
		n = n.get_parent()
	return "/".join(parts) + "|" + (str(c.text) if c is BaseButton and "text" in c else "")

func _restore():
	var cs = candidates()
	var text = last_key.get_slice("|", 1)
	var same_words = null
	for c in cs:
		var k = key_of(c)
		if k == last_key:
			c.grab_focus()
			return
		if same_words == null and text != "" and k.get_slice("|", 1) == text:
			same_words = c
	if same_words != null:
		same_words.grab_focus()
		return
	var start = start_control()
	if start != null:
		start.grab_focus()

func _process(_d):
	if lost >= 0:
		lost += 1
		if lost >= RESTORE_FRAMES:
			lost = -1
			if keyboard and not in_battle() and not _focus_ok(get_viewport().gui_get_focus_owner()):
				_restore()
	_redraw_ring()
	if not keyboard and lost < 0:
		set_process(false)

# ---------- the ring ----------
func _redraw_ring():
	var c = get_viewport().gui_get_focus_owner()
	var r = Rect2()
	if keyboard and c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.has_focus(true):
		var t = c.get_global_transform_with_canvas()
		r = Rect2(t.origin, c.size * t.get_scale()).grow(PAD)
	if r != ring:
		ring = r
		queue_redraw()

func _draw():
	if ring.size.x <= 0:
		return
	var inv = get_global_transform_with_canvas().affine_inverse()
	var r = Rect2(inv * ring.position, ring.size * inv.get_scale())
	draw_rect(r.grow(2.0), GLOW, false, 4.0)
	draw_rect(r, RIM, false, 2.0)
