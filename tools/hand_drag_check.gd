extends SceneTree
# Dev tool: drags hand cards with real input in a running battle and checks that they feel their weight
# (card_weight.gd HOLD, aim_layer.gd): a cheap card stays under the pointer, a colossal one trails behind and
# catches up when the pointer rests; letting go over the hand puts the card back, over the board plays it.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/hand_drag_check.gd -- [touch] [phone] [shots=<dir>]
# "touch": finger events (Godot turns them into mouse events as on a phone); "phone": the phone layout at
# 2400x1080 on the 600 canvas. Prints one "ok"/"FAIL" line per check and "hand drag check: N failures".
# shots=<dir> saves a frame of each drag in mid-swing (drag_<cost>.png) and every frame as f_<n>.png for a clip.
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWeight = preload("res://src/ui/card_weight.gd")

var ui
var frame = 0
var failures = 0
var use_touch = false
var shots = ""
var cards = ["base:wisp", "base:frost_colossus"]   # 1 mana (light) and 8 mana (colossal)
var lags = {}       # card id -> the biggest gap between the card and the pointer while it moved
var rest_gap = {}   # card id -> the gap after the pointer rested
var plan = []       # [frame, Callable]
var pointer = Vector2.ZERO
var shot_n = 0
var origin = {}     # card id -> where its drag started
var measuring = ""  # the card whose trail is measured each frame

func _initialize():
	var args = OS.get_cmdline_user_args()
	use_touch = args.has("touch")
	for a in args:
		if a.begins_with("shots="):
			shots = a.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	if use_touch:
		TouchInput.force = true
	if args.has("phone"):
		TouchInput.force_phone = true
		DisplayServer.window_set_size(Vector2i(2400, 1080))
		root.size = Vector2i(2400, 1080)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(Vector2i(2400, 1080))
	else:
		DisplayServer.window_set_size(Vector2i(1600, 900))
		root.size = Vector2i(1600, 900)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://hand_drag_profiles"
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	RenderingServer.frame_pre_draw.connect(_measure)
	var top = CanvasLayer.new()
	top.layer = 128
	root.add_child(top)
	var dot = PointerDot.new()
	dot.tool = self
	top.add_child(dot)

# A ring where the pointer is, so recordings show how far the card trails it.
class PointerDot extends Node2D:
	var tool = null
	func _process(_d):
		queue_redraw()
	func _draw():
		if tool != null and tool.pressed_now:
			draw_arc(tool._window(tool.pointer), 13.0, 0, TAU, 32, Color(1, 1, 1, 0.9), 3.0, true)
			draw_circle(tool._window(tool.pointer), 4.0, Color(1, 0.85, 0.4))

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _window(pos):
	return root.get_final_transform() * pos   # canvas -> window pixels

var pressed_now = false

func press(pos, on):
	pointer = pos
	pressed_now = on
	if use_touch:
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = _window(pos)
		e.pressed = on
		Input.parse_input_event(e)
	else:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = on
		e.position = _window(pos)
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
		Input.parse_input_event(e)

func move(pos):
	var rel = pos - pointer
	pointer = pos
	if use_touch:
		var e = InputEventScreenDrag.new()
		e.index = 0
		e.position = _window(pos)
		e.relative = rel
		Input.parse_input_event(e)
	else:
		var e = InputEventMouseMotion.new()
		e.position = _window(pos)
		e.global_position = e.position
		e.relative = rel
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)

func _hand_widget(id):
	var hand = ui.game.players[ui.ME]["hand"]
	var i = hand.find(id)
	return ui.hand_widgets[i] if i >= 0 and i < ui.hand_widgets.size() else null

# The gap between where the held card is and where the pointer would put it.
func _gap():
	var aim = ui.aim
	if aim == null or not aim.dragging or not is_instance_valid(aim.drag_w):
		return -1.0
	return aim._place(aim.drag_w).distance_to(aim._goal)

# Measured just before the frame is drawn (after the card has followed), so it is how far the card trails on screen.
func _measure():
	if measuring != "":
		lags[measuring] = max(float(lags.get(measuring, 0.0)), _gap())

func _shot():
	if shots == "":
		return
	root.get_texture().get_image().save_png("%s/f_%04d.png" % [shots, shot_n])
	shot_n += 1

func _drag(id, start_frame, play):
	var f = start_frame
	plan.append([f, func():
		var w = _hand_widget(id)
		check(w != null, "%s is in the hand" % id)
		if w == null:
			return
		origin[id] = w.get_global_rect().get_center()
		press(origin[id], true)])
	f += 2
	# a quick pull up and to the right over 14 frames, a sweep left and right over 30 more, then the pointer rests
	for i in range(1, 45):
		var k = i
		plan.append([f, func():
			var to = origin[id] + Vector2(min(k, 14) * 10, -min(k, 14) * 22)
			if k > 14:
				to.x += sin((k - 14) / 30.0 * TAU) * 220.0
			move(to)
			if OS.get_environment("DRAG_DEBUG") != "":
				print("debug k=%d pressing=%s dragging=%s phase=%s prio=%s at=%s" % [k, ui.aim.pressing, ui.aim.dragging, ui.game.phase, ui.game.priority, origin[id]])
			measuring = id])
		f += 1
	plan.append([f, func():
		measuring = ""
		if shots != "":
			root.get_texture().get_image().save_png("%s/drag_%s.png" % [shots, id.get_slice(":", 1)])])
	f += 40
	plan.append([f, func(): rest_gap[id] = _gap()])
	f += 1
	if play:
		plan.append([f, func(): press(pointer, false)])
	else:
		# back over the hand: the card goes back
		plan.append([f, func(): move(Vector2(origin[id].x, ui.get_rect().size.y - 12.0))])
		f += 3
		plan.append([f, func(): press(Vector2(origin[id].x, ui.get_rect().size.y - 12.0), false)])
	return f + 30

func _process(_delta):
	frame += 1
	if OS.get_environment("DRAG_DEBUG") != "" and ui != null and ui.aim != null and ui.aim.dragging:
		print("debug f=%d delta=%.3f card=%s goal=%s gap=%.1f" % [frame, _delta, ui.aim._place(ui.aim.drag_w), ui.aim._goal, _gap()])
	if frame == 3:
		ui.profile["settings"]["enemy_pace"] = "instant"
		ui.start_game("base:enc_hours", 21)
		ui._on_confirm_mulligan()
	if frame == 10:
		ui.game.players[ui.ME]["hand"] = cards.duplicate()
		ui.game.players[ui.ME]["mana"] = 10
		ui.game.priority = ui.ME
		ui._refresh()
		var f = 40
		f = _drag(cards[0], f, false)
		f = _drag(cards[1], f, false)
		plan.append([f, func():
			check(ui.game.players[ui.ME]["hand"] == cards, "letting go over the hand puts both cards back")
			var light = float(lags.get(cards[0], -1.0))
			var heavy = float(lags.get(cards[1], -1.0))
			check(light >= 0.0 and light < 12.0, "the 1-mana card stays under the pointer (gap %.1f px)" % light)
			check(heavy > max(25.0, light * 3.0), "the 8-mana card trails behind (gap %.1f px)" % heavy)
			check(float(rest_gap.get(cards[0], 99.0)) < 2.0 and float(rest_gap.get(cards[1], 99.0)) < 2.0,
				"both catch up once the pointer rests (%.1f, %.1f px)" % [float(rest_gap.get(cards[0], 99.0)), float(rest_gap.get(cards[1], 99.0))])])
		f += 2
		f = _drag(cards[1], f, true)
		plan.append([f, func():
			check(not ui.game.players[ui.ME]["hand"].has(cards[1]), "letting the colossal card go over the board plays it")])
		plan.append([f + 2, func():
			print("hand drag check: %d failures" % failures)
			quit(1 if failures > 0 else 0)])
	if frame == 10 and (ui.game.priority != ui.ME or ui.game.phase != "main"):
		print("note: battle phase %s, priority %s" % [ui.game.phase, ui.game.priority])
	for p in plan:
		if p[0] == frame:
			p[1].call()
	if frame > 40:
		_shot()
	return false
