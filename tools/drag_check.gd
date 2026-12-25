extends SceneTree
# Dev tool: drags board units into the attack lane with real input events, by mouse and by finger, in a running game.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/drag_check.gd -- [mouse|touch] [WxH] [out.png] [phone] [ground]
# "phone" (anywhere): the phone layout (the phone board on its 600 canvas); positions are turned into window pixels.
# "ground": the same on a living battlefield (src/engine/battlefield.gd), then drags and taps into each lane.
# Prints one "ok"/"FAIL" line per check and "drag check: N failures". The headless suite covers drop_unit_on's rules;
# this covers what only a running scene tree does: the press, the motion events reaching the unit, the drop.
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var frame = 0
var step = 0
var wait_until = 0
var failures = 0
var mode = "mouse"
var out = ""
var units = []
var foe = null
var foe2 = null
var duel = null
var view = Vector2i(1280, 800)
var hold = 0   # frames the finger rests before it moves ("hold" as a fourth argument: past the long-press time)

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1 and "x" in args[1]:
		view = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	if args.size() > 2 and not args[2] in ["phone", "hold", "ground"]:
		out = args[2]
	if args.has("hold"):
		hold = 50
	TouchInput.force = mode == "touch"
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	if args.has("phone"):
		TouchInput.force_phone = true
		root.size = view
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://drag_check_profiles"
	if OS.get_cmdline_user_args().has("phone"):
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # follows the phone canvas
	else:
		ui.size = Vector2(view)
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func press(pos, pressed):
	pos = root.get_final_transform() * pos   # canvas -> window pixels (the same without a content scale)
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

# Drags from a to b in a few steps over several frames (returns the frames it needs).
var path = []
var places = []   # where the lanes and units were a frame ago, and for how many frames they have not moved
var still = 0
var snap = ""   # the name of a picture taken just before the drop
func drag(a, b, steps = 8, picture = ""):
	snap = picture
	path = [["press", a]]
	for i in range(hold):
		path.append(["wait", a])
	for i in range(1, steps + 1):
		path.append(["move", a.lerp(b, i / float(steps))])
	path.append(["release", b])

func tap(at):
	path = [["press", at], ["release", at]]

func _run_path():
	if path.is_empty():
		return false
	var p = path.pop_front()
	if path.size() == 1 and out != "" and step == 2:   # mid-drag of the first unit: the lit lane
		root.get_texture().get_image().save_png(out.get_basename() + "_mid.png")
	if path.size() == 1 and out != "" and step == 5:   # mid-drag of the Challenger: the enemies it can challenge glow
		root.get_texture().get_image().save_png(out.get_basename() + "_glow.png")
	if path.is_empty() and out != "" and snap != "":
		root.get_texture().get_image().save_png(out.get_basename() + snap + ".png")
	match p[0]:
		"press":
			press(p[1], true)
		"move":
			move(p[1], Vector2(0, -10))
		"release":
			press(p[1], false)
		"wait":
			pass
	return true

func _lane_point():
	var lane = ui.lane_rows[ui.ME]
	var r = lane.get_parent().get_global_rect() if is_instance_valid(lane.get_parent()) else lane.get_global_rect()
	return Vector2(r.get_center().x, r.position.y + r.size.y * 0.5)

func _in_lane(n):
	var r = ui.lane_rows[ui.ME].get_parent().get_global_rect()
	return Vector2(r.position.x + r.size.x * (n + 0.5) / 3.0, r.get_center().y)

# Whether the lanes and units stand where they stood a few frames ago. The phone board slides its rows when a fight opens
# or folds, and a drag aimed at a moving board ends beside its mark: flat along the row, which picks up the neighbours.
func _board_still():
	var now = [ui.lane_rows[ui.ME].get_parent().get_global_rect()] if ui.lane_rows.has(ui.ME) else []
	for w in ui.unit_widgets.values():
		if is_instance_valid(w):
			now.append(w.get_parent().get_global_rect())   # its slot: the card itself may sway
	var same = now.size() == places.size() and range(now.size()).all(func(i): return now[i].position.distance_to(places[i].position) < 0.5 and now[i].size.distance_to(places[i].size) < 0.5)
	still = still + 1 if same else 0
	places = now
	return still >= 5

func _process(_delta):
	frame += 1
	if frame < wait_until:
		return false
	if _run_path():
		return false
	if ui.refresh_held or not ui.held_move.is_empty():
		return false   # a tap or drop while the board animates redraws a moment later (main.tap_refresh)
	if step > 0 and not _board_still():
		return false
	if step >= 16 and ui.fx_left() > 0.0:
		wait_until = frame + 10
		return false   # the places to press are read from a board at rest
	match step:
		0:
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 7)
			ui._on_confirm_mulligan()
			if OS.get_cmdline_user_args().has("phone"):
				var short_side = min(ui.get_global_rect().size.x, ui.get_global_rect().size.y)   # (upright: 600 wide)
				check(ui.UITheme.phone_battle and short_side == 600, "the phone board on its 600 canvas (%s)" % str(ui.get_global_rect().size))
			var gm = ui.game
			for p in range(2):
				gm.players[p]["board"].clear()
				gm.players[p]["landmarks"].clear()
			for i in range(3):
				units.append(gm.summon(0, "base:recruit"))
			foe = gm.summon(1, "base:recruit")
			gm.events.clear()
			gm.phase = "main"
			gm.stack.clear()
			gm.priority = 0
			gm.players[0]["attack_token"] = true
			if OS.get_cmdline_user_args().has("ground"):
				var Battlefield = load("res://src/engine/battlefield.gd")
				Battlefield.setup(gm, Battlefield.config("broken_elements"))
			ui._refresh()
			wait_until = frame + 5
		1:
			var w = ui.unit_widgets[units[0]["uid"]]
			drag(w.get_global_rect().get_center(), _lane_point())
		2:
			check(ui.attack_group.has(units[0]["uid"]), "%s %s: the first unit dragged into the lane attacks" % [mode, view])
			var w = ui.unit_widgets[units[1]["uid"]]
			drag(w.get_global_rect().get_center(), _lane_point() + Vector2(160, 0))
		3:
			check(ui.attack_group.has(units[1]["uid"]), "%s: a second unit joins the attack" % mode)
			check(not ui.attack_group.has(units[2]["uid"]), "%s: the unit left behind does not attack" % mode)
			if out != "":
				root.get_texture().get_image().save_png(out)
			# drag the first one back down to its row
			var w = ui.unit_widgets[units[0]["uid"]]
			var back = ui.board_rows[ui.ME].get_parent().get_global_rect()
			drag(w.get_global_rect().get_center(), Vector2(back.get_center().x, back.get_center().y + 10))
		4:
			check(not ui.attack_group.has(units[0]["uid"]), "%s: dragged back down, it stays home" % mode)
			check(ui.attack_group.has(units[1]["uid"]), "%s: the other attacker stays" % mode)
			# Challenger: drag it into the lane, then tap the enemy it challenges
			ui.attack_group = {}
			duel = ui.game.summon(0, "base:duelist")
			ui.game.events.clear()
			ui._refresh()
		5:
			var w = ui.unit_widgets[duel["uid"]]
			drag(w.get_global_rect().get_center(), _lane_point())
		6:
			check(ui.attack_group.get(duel["uid"], -2) == -1 and ui.selected_unit == duel["uid"], "%s: a Challenger dropped in the lane attacks and stays picked" % mode)
			var w = ui.unit_widgets[foe["uid"]]
			tap(w.get_global_rect().get_center())
		7:
			check(ui.attack_group.get(duel["uid"], -2) == foe["uid"], "%s: tapping the enemy challenges it" % mode)
			check(ui.lane_rows[ui.FOE].is_ancestor_of(ui.unit_widgets[foe["uid"]]), "%s: the challenged enemy stands in its lane" % mode)
			# a second enemy, then drag the Challenger straight onto it
			foe2 = ui.game.summon(1, "base:recruit")
			ui.game.events.clear()
			ui.attack_group = {}
			ui._refresh()
		8:
			var w = ui.unit_widgets[duel["uid"]]
			drag(w.get_global_rect().get_center(), ui.unit_widgets[foe2["uid"]].get_global_rect().get_center())
		9:
			check(ui.attack_group.get(duel["uid"], -2) == foe2["uid"], "%s: a Challenger dragged onto an enemy challenges it" % mode)
			if out != "":
				root.get_texture().get_image().save_png(out.get_basename() + "_challenge.png")
			ui.attack_group = {}
			ui.attack_lanes = {}
			ui._refresh()
			if ui.game.field.is_empty():
				step = 15
		10, 12:   # living ground: from the back row into the left lane, then from there to the right one
			var w = ui.unit_widgets[units[0]["uid"]]
			drag(w.get_global_rect().get_center(), _in_lane(0 if step == 10 else 2))
		11, 13:
			var want = 0 if step == 11 else 2
			check(ui.attack_lanes.get(units[0]["uid"], -1) == want, "%s: dropped in lane %d it stands there (%s)" % [mode, want, str(ui.attack_lanes)])
			if step == 13:
				ui.selected_unit = units[0]["uid"]
				ui._refresh()
		14:
			tap(_in_lane(1))
		15:
			check(ui.attack_lanes.get(units[0]["uid"], -1) == 1, "%s: a tap on a lane moves the picked attacker there (%s)" % [mode, str(ui.attack_lanes)])
			if out != "":
				root.get_texture().get_image().save_png(out.get_basename() + "_lanes.png")
			ui.attack_group = {}
			ui.attack_lanes = {}
			ui._refresh()
		16:   # everyone at once: the empty table beside the units, swiped up (src/ui/attack_plan.gd)
			var r = ui.board_rows[ui.ME].get_parent().get_global_rect()
			var from = Vector2(r.position.x + 12, r.get_center().y)
			var to = Vector2(r.position.x + 60, _lane_point().y)
			if ui.UITheme.upright:   # there the units fill their row: the swipe starts in the empty lane over it
				from = Vector2(r.position.x + 40, _lane_point().y + 14)
				to = from - Vector2(0, 44)
			drag(from, to, 8, "_all")
		17:
			check(ui.attack_group.size() == 4, "%s: a drag of the empty table sends all four units in (%d)" % [mode, ui.attack_group.size()])
			var r = ui.lane_rows[ui.ME].get_parent().get_global_rect()
			var back = ui.board_rows[ui.ME].get_parent().get_global_rect()
			drag(Vector2(r.position.x + 6, r.get_center().y), Vector2(r.position.x + 30, back.end.y - 12))
		18:
			check(ui.attack_group.is_empty(), "%s: the empty lane dragged down brings them all home (%d)" % [mode, ui.attack_group.size()])
			# sweeping one unit over its neighbours picks them up
			var a = ui.unit_widgets[units[0]["uid"]].get_global_rect().get_center()
			var b = ui.unit_widgets[units[2]["uid"]].get_global_rect().get_center()
			drag(a, b, 12)
			path.pop_back()
			for i in range(1, 7):
				path.append(["move", b.lerp(_lane_point(), i / 6.0)])
			path.append(["release", _lane_point()])
		19:
			check(ui.attack_group.size() == 3 and not ui.attack_group.has(duel["uid"]), "%s: one unit swept over two others takes them along (%s)" % [mode, str(ui.attack_group)])
			ui._on_select_all()
		20:   # the second step: an enemy dragged onto the Challenger
			var from = ui.unit_widgets[foe["uid"]].get_global_rect().get_center()
			drag(from, ui.unit_widgets[duel["uid"]].get_global_rect().get_center(), 8, "_foe")
		21:
			check(ui.attack_group.get(duel["uid"], -2) == foe["uid"], "%s: an enemy dragged onto the Challenger fights it" % mode)
			drag(ui.unit_widgets[foe2["uid"]].get_global_rect().get_center(), ui.unit_widgets[units[1]["uid"]].get_global_rect().get_center())
		22:
			check(ui.attack_group.get(units[1]["uid"], -2) == -1 and ui.attack_group.size() == 4, "%s: a unit without Challenger can't take one" % mode)
			if out != "":
				root.get_texture().get_image().save_png(out.get_basename() + "_pairs.png")
			# a buff cast by hand on an attacker: the line-up stays
			ui.game.players[0]["hand"] = ["base:gene_splice"]
			ui.game.players[0]["mana"] = 10
			ui._refresh()
		23:
			drag(ui.hand_widgets[0].get_global_rect().get_center() if mode == "mouse" else ui.hand_widgets[0].get_global_rect().position + Vector2(40, 40), ui.unit_widgets[units[0]["uid"]].get_global_rect().get_center())
		24:
			check(ui.game.players[0]["hand"].is_empty(), "%s: the buff was cast" % mode)
			check(ui.attack_group.size() == 4 and ui.attack_group.get(duel["uid"], -2) == foe["uid"], "%s: and the attack stands as it was lined up (%s)" % [mode, str(ui.attack_group)])
			if out != "":
				root.get_texture().get_image().save_png(out.get_basename() + "_buffed.png")
			# the enemy dragged back to its row is let go
			var back = ui.board_rows[ui.FOE].get_parent().get_global_rect()
			drag(ui.unit_widgets[foe["uid"]].get_global_rect().get_center(), back.get_center())
		25:
			check(ui.attack_group.get(duel["uid"], -2) == -1, "%s: dragged back up, the enemy is let go" % mode)
			# a full table leaves hardly any empty room beside the units: the empty lane takes the swipe as well
			ui.attack_group = {}
			ui.attack_lanes = {}
			while ui.game.players[ui.ME]["board"].size() < 6:
				ui.game.summon(0, "base:recruit")
			ui.game.events.clear()
			ui._refresh()
			wait_until = frame + 40
			step += 1
			return false
		26:
			if out != "":
				root.get_texture().get_image().save_png(out.get_basename() + "_empty.png")
			var r = ui.lane_rows[ui.ME].get_parent().get_global_rect()
			drag(Vector2(r.get_center().x, r.end.y - 12), Vector2(r.get_center().x, r.position.y + 10))
		27:
			check(ui.attack_group.size() == 6, "%s: a swipe up in the empty lane sends a full table in (%d)" % [mode, ui.attack_group.size()])
			return _finish()
	step += 1
	wait_until = frame + (12 if step > 16 else 4)
	return false

func _finish():
	print("drag check: %d failures" % failures)
	quit(1 if failures > 0 else 0)
	return true
