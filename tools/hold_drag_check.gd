extends SceneTree
# Dev tool: drags that start while the battle still holds a redraw (main.tap_refresh, after a drop or a picking tap
# while animations play). Before game feel round 15 the old widgets ignored every press in that moment (up to 0.3 s), so
# dragging a second unit straight after dropping the first one into the lane did nothing.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/hold_drag_check.gd -- [mouse|touch] [WxH] [phone]
# Prints one "ok"/"FAIL" line per check and "hold drag check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var frame = 0
var step = 0
var wait_until = 0
var failures = 0
var mode = "mouse"
var units = []
var view = Vector2i(1280, 800)
var path = []
var saw_hold = false

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1 and "x" in args[1]:
		view = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	TouchInput.force = mode == "touch"
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	if args.has("phone"):
		TouchInput.force_phone = true
		root.size = view
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://hold_drag_check_profiles"
	if args.has("phone"):
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		ui.size = Vector2(view)
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func press(pos, pressed):
	pos = root.get_final_transform() * pos
	if mode == "touch":
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = pos
		e.pressed = pressed
		Input.parse_input_event(e)
	else:
		var m = InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = pos
		m.global_position = pos
		m.pressed = pressed
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(m)

func move(pos, rel):
	pos = root.get_final_transform() * pos
	rel = root.get_final_transform().basis_xform(rel)
	if mode == "touch":
		var e = InputEventScreenDrag.new()
		e.index = 0
		e.position = pos
		e.relative = rel
		Input.parse_input_event(e)
	else:
		var m = InputEventMouseMotion.new()
		m.position = pos
		m.global_position = pos
		m.relative = rel
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)

func drag(a, b, steps = 8):
	path = [["press", a]]
	for i in range(1, steps + 1):
		path.append(["move", a.lerp(b, i / float(steps))])
	path.append(["release", b])

func tap(at):
	path = [["press", at], ["release", at]]

func _run_path():
	if path.is_empty():
		return false
	var p = path.pop_front()
	if ui.refresh_held:
		saw_hold = true
	match p[0]:
		"press":
			press(p[1], true)
		"move":
			move(p[1], (p[1] - Vector2.ZERO).normalized() * 10.0)
		"release":
			press(p[1], false)
	return true

func _lane_point():
	var lane = ui.lane_rows[ui.ME]
	var r = lane.get_parent().get_global_rect() if is_instance_valid(lane.get_parent()) else lane.get_global_rect()
	return Vector2(r.get_center().x, r.position.y + r.size.y * 0.5)

# Animations still to play: the next drop or picking tap holds its redraw for a moment.
func _busy():
	ui.fx_end_ms = Time.get_ticks_msec() + 4000

func _process(_delta):
	frame += 1
	if frame < wait_until:
		return false
	if _run_path():
		return false
	match step:
		0:
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 7)
			ui._on_confirm_mulligan()
			var gm = ui.game
			for p in range(2):
				gm.players[p]["board"].clear()
				gm.players[p]["landmarks"].clear()
			for i in range(3):
				units.append(gm.summon(0, "base:recruit"))
			gm.summon(1, "base:recruit")
			gm.players[0]["hand"] = ["base:recruit"]
			gm.players[0]["mana"] = 10
			gm.events.clear()
			gm.phase = "main"
			gm.stack.clear()
			gm.priority = 0
			gm.players[0]["attack_token"] = true
			ui._refresh()
			wait_until = frame + 5
		1:
			_busy()
			var w = ui.unit_widgets[units[0]["uid"]]
			drag(w.get_global_rect().get_center(), _lane_point())
		2:
			# straight after the drop: the redraw that shows the first unit in the lane is still held
			check(ui.refresh_held, "%s %s: the drop holds its redraw while the board animates" % [mode, view])
			var w = ui.unit_widgets[units[1]["uid"]]
			saw_hold = false
			drag(w.get_global_rect().get_center(), _lane_point() + Vector2(160, 0))
		3:
			check(saw_hold, "%s: the second drag started during the hold" % mode)
			wait_until = frame + 30
		4:
			check(ui.attack_group.has(units[0]["uid"]), "%s: the first unit attacks" % mode)
			check(ui.attack_group.has(units[1]["uid"]), "%s: a unit dragged during the hold joins the attack" % mode)
			check(not ui.attack_group.has(units[2]["uid"]), "%s: the unit left behind stays home" % mode)
			check(ui.unit_drag.is_empty(), "%s: no drag is left over" % mode)
			# a tap during the hold still acts (round 14): pull the second one back out by dragging, then a tap
			_busy()
			var w = ui.unit_widgets[units[2]["uid"]]
			drag(w.get_global_rect().get_center(), _lane_point() - Vector2(160, 0))
		5:
			wait_until = frame + 30
		6:
			check(ui.attack_group.has(units[2]["uid"]), "%s: the third unit attacks" % mode)
			# a hand card dragged onto the board during a hold is played
			ui.attack_group = {}
			ui._refresh()
			wait_until = frame + 5
		7:
			_busy()
			ui.tap_refresh()   # as after a picking tap
			check(ui.refresh_held, "%s: a picking tap holds its redraw" % mode)
			var hw = ui.hand_widgets[0]
			var home = ui.board_rows[ui.ME].get_parent().get_global_rect().get_center()
			saw_hold = false
			drag(hw.get_global_rect().get_center(), home, 10)
		8:
			check(saw_hold, "%s: the hand drag started during the hold" % mode)
			wait_until = frame + 40
		9:
			check(ui.game.players[0]["hand"].is_empty(), "%s: a hand card dragged during the hold is played" % mode)
			check(ui.aim == null or not ui.aim.pressing, "%s: the aim is not left pressing" % mode)
			print("hold drag check: %d failures" % failures)
			quit(1 if failures > 0 else 0)
			return true
	step += 1
	return false
