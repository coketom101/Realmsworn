extends SceneTree
# Dev tool: walks menu screens with the keyboard only (real key events) and reports what a keyboard player can't do.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/key_nav_check.gd -- [width height [touch]] [phone] [scenario ...]
# Scenarios are tools/scroll_check.gd's (battle screens are skipped: battles have their own keys). For each screen:
#  - START: an arrow key on a page with nothing focused does not land on a control;
#  - UNREACH: a button (or a control that takes clicks) that can't take keyboard focus, so Tab never reaches it;
#  - RING: the focused control shows no focus ring;
#  - HIDDEN: the focused control stays scrolled or panned out of sight;
#  - STUCK: Tab stops moving (a box that keeps the Tab key for itself);
#  - ERROR: an engine or script error while the screen was walked.
# Must end with "key nav check: 0 problems". Use a separate HOME per parallel run (user:// is shared).
const TouchInput = preload("res://src/ui/touch_input.gd")
const ScrollCheck = preload("res://tools/scroll_check.gd")

var ui
var list = []
var at = 0
var frames = 0
var wait = 0
var stage = 0
var seen = {}
var tabs = 0
var limit = 0
var first = null
var stuck = 0
var last_fo = null
var errors_before = 0
var problems = 0
var view = Vector2i(1280, 800)
var touch = false
var bad = {}
var errors = Errors.new()

class Errors extends Logger:
	var count = 0
	var last = ""
	func _log_error(_function, _file, _line, code, rationale, _editor_notify, _error_type, _script_backtrace):
		count += 1
		last = str(rationale if str(rationale) != "" else code)
	func _log_message(_message, _error):
		pass

func _initialize():
	var rest = []
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
		elif a == "phone":
			TouchInput.force_phone = true
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		else:
			rest.append(a)
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	list = rest if not rest.is_empty() else ScrollCheck.SCENARIOS
	TouchInput.force = touch
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://key_nav_check_profiles"
	OS.add_logger(errors)
	root.add_child(ui)

func report(kind, text):
	problems += 1
	print("%-8s %-22s %s" % [kind, list[at], text])

func _all(n, out):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _path(n):
	var parts = []
	var p = n
	while p != null and p != ui and parts.size() < 4:
		parts.push_front(p.get_class() if str(p.name).begins_with("@") else str(p.name))
		p = p.get_parent()
	return "/".join(parts)

func _visible_rect(c):
	var r = c.get_global_rect().intersection(root.get_visible_rect())
	var p = c.get_parent()
	while p != null:
		if p is Control and (p.clip_contents or p is ScrollContainer):
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r

func _shown(c) -> bool:
	if not c.is_visible_in_tree() or c.size.x <= 2 or c.size.y <= 2:
		return false
	var r = _visible_rect(c)   # (half of it, or enough to see and read when it is very big)
	return r.size.x >= minf(c.size.x * 0.5, 60.0) and r.size.y >= minf(c.size.y * 0.5, 24.0)

# What a mouse player can click on this screen right now (visible, on the window, not blocked by a veil).
func clickables():
	var out = []
	for n in _all(ui.screen_root if ui.screen_root != null else ui, []):
		if not (n is Control) or not _shown(n) or n.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if n is BaseButton and not n.disabled:
			out.append(n)
		elif n.mouse_filter == Control.MOUSE_FILTER_STOP and n.gui_input.get_connections().size() > 0 \
				and not (n is ScrollContainer or n is ScrollBar or n is Range or n is LineEdit or n is TextEdit or n.has_method("owns_drag")):
			out.append(n)
	return out

func _has_focusable(n) -> bool:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and (c.get_focus_mode_with_override() == Control.FOCUS_ALL or _has_focusable(c)):
			return true
	return false

func key(k, shift = false):
	var e = InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.shift_pressed = shift
	e.pressed = true
	Input.parse_input_event(e)
	var u = e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)

func _process(_d):
	frames += 1
	if frames < wait:
		return false
	if stage == 0:
		if at >= list.size():
			print("key nav check: %d problems" % problems)
			quit()
			return false
		if frames < 3:
			return false
		ui.screenshot_setup(list[at])
		errors_before = errors.count
		stage = 1
		wait = frames + 8
		return false
	if stage == 1:
		if ui.screen == "combat":
			at += 1
			stage = 0
			return false
		var fo = root.gui_get_focus_owner()
		if fo != null:
			fo.release_focus()
		ui.key_nav.keyboard = false
		key(KEY_DOWN)
		stage = 2
		wait = frames + 2
		return false
	if stage == 2:
		var fo = root.gui_get_focus_owner()
		if fo == null or not fo.is_visible_in_tree():
			report("START", "the first arrow key focused nothing")
		seen = {}
		bad = {}
		tabs = 0
		limit = 200
		first = null
		stuck = 0
		key(KEY_TAB)
		stage = 3
		wait = frames + 2
		return false
	if stage == 3:
		var fo = root.gui_get_focus_owner()
		if fo != null and is_instance_valid(fo):
			seen[fo] = true
			if fo.is_visible_in_tree() and fo.size.x > 2:
				if ui.key_nav.ring.size.x <= 0:
					bad["RING " + _path(fo)] = true
				if not _shown(fo):
					bad["HIDDEN " + _path(fo)] = true
					if OS.has_environment("KN_DEBUG"):
						print("hidden ", fo.get_global_rect(), " shown ", _visible_rect(fo), " ", fo.text if fo is Button else "")
		tabs += 1
		var cycled = first != null and fo == first and tabs > 2
		if first == null:
			first = fo
		stuck = stuck + 1 if fo == last_fo else 0
		last_fo = fo
		if stuck == 3 and fo != null:
			bad["STUCK " + _path(fo)] = true   # Tab no longer moves on (a box that takes the Tab key itself)
		if tabs < limit and not cycled and stuck < 3:
			key(KEY_TAB)
			wait = frames + 2
			return false
		for k in bad:
			report(k.get_slice(" ", 0), k.get_slice(" ", 1))
		# Tab visits every control that takes focus in tree order (a long list first walks its whole length, so the
		# walk above is capped): what can't take focus at all is what the keyboard never reaches.
		var missing = []
		var whole = root.get_visible_rect().get_area()
		for c in clickables():
			if c.get_focus_mode_with_override() != Control.FOCUS_NONE or _has_focusable(c) or c.has_meta("no_key_focus"):   # (kept out on purpose: a button beside it does the same)
				continue   # (a panel whose own button inside does the same is reached through that button)
			if c.get_global_rect().get_area() >= 0.8 * whole:
				continue   # a veil that closes a panel on a click: Esc does that from the keyboard
			missing.append(_path(c))
		if errors.count > errors_before:
			report("ERROR", "%d: %s" % [errors.count - errors_before, errors.last])
		if not missing.is_empty():
			report("UNREACH", "%d: %s" % [missing.size(), ", ".join(PackedStringArray(missing.slice(0, 4)))])
		at += 1
		stage = 0
	return false
