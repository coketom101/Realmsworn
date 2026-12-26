extends SceneTree
# Dev tool (2.6 playtest, Thomas on his phone: picking a card on the reward, power and shop pages showed only the big
# card and nothing could be picked; a tap off the full card view should close it). Real finger taps (or clicks):
# each page's first choice is tapped, then SELECT (rewards) or the ware's buy (shop); after each tap it checks that
# no full card view or hover card covers the page and that the pick happened. Then it opens the full card view and
# taps off the card, at the four sides, and checks the view closes each time.
#   xvfb-run -a godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/reward_tap_check.gd -- [w h] [touch] [phone] [shots=<dir>]
#   (a quarter of a minute, without pictures: godot --headless --fixed-fps 60 --path . ...)
# Prints "reward tap check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1920, 1080)
var touch = false
var shots = ""
var failures = 0
var frame = 0
var steps = []
var next_step = 0
var memo = {}

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
		elif a == "phone":
			TouchInput.force_phone = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots)
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	TouchInput.force = touch
	DisplayServer.window_set_size(view)
	root.size = view
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://reward_tap_profiles"
	root.add_child(ui)
	_plan()

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _press(layout_pt, pressed):
	var pt = root.get_final_transform() * layout_pt
	if touch:
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = pt
		e.pressed = pressed
		Input.parse_input_event(e)
	else:
		var mv = InputEventMouseMotion.new()
		mv.position = pt
		mv.global_position = pt
		Input.parse_input_event(mv)
		var m = InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = pt
		m.global_position = pt
		m.pressed = pressed
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(m)

func _tap_at(pt_fn: Callable, label):
	steps.append([2, func():
		var pt = pt_fn.call()
		memo["pt"] = pt
		check(pt != null, "%s: there is something to tap" % label)
		if pt != null:
			if OS.get_cmdline_user_args().has("why"):
				var vp = root
				print("  tap at %s, under: %s" % [pt, _under(pt)])
			_press(pt, true)])
	steps.append([4, func():
		if memo.get("pt") != null:
			_press(memo["pt"], false)])

func _tap(find: Callable, label):
	_tap_at(func():
		var c = find.call()
		return c.get_global_rect().get_center() if c != null and is_instance_valid(c) and c.is_visible_in_tree() else null, label)

func _then(fn: Callable, wait = 10):
	steps.append([wait, fn])

func _shot(name):
	_then(func():
		if shots != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [shots, name]), 2)

func _named(n) -> Variant:
	var all = ui.find_children(n, "", true, false).filter(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion())
	return all[0] if not all.is_empty() else null

func _under(pt) -> String:
	var best = []
	for c in ui.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(pt):
			best.append("%s(%s)" % [c.name, c.get_class()])
	return ", ".join(PackedStringArray(best.slice(max(0, best.size() - 4))))

func _zoom_open() -> bool:
	return _named("CardZoom") != null

func _covered(label):
	var ip = ui.inspect_panel
	check(not _zoom_open(), "%s: no full card view opened" % label)
	if touch:   # a mouse that rests on a choice may show its card beside it
		check(not (is_instance_valid(ip) and ip.is_visible_in_tree()), "%s: no hover card is left over the page" % label)

func _revealed(label):
	var left = [600]
	var look = [null]
	look[0] = func():
		if _named("RevealCover") != null and left[0] > 0:
			left[0] -= 1
			steps.push_front([1, look[0]])
			return
		check(_named("RevealCover") == null, "%s: every choice has turned over (%d frames to spare)" % [label, left[0]])
	steps.append([1, look[0]])

func _reward_page(scenario):
	_then(func():
		Engine.time_scale = 0.05   # a slow machine draws so few frames that the choices would all have turned before the first tap
		ui.screenshot_setup(scenario)
		memo["status"] = ui.run.state["status"]
		memo["offer"] = JSON.stringify(ui.run.state.get("offer", {})), 20)
	_shot(scenario + "_0")
	# a press while choices are still face down only hurries them (RewardReveal.Show)
	_tap(func():
		memo["was_covered"] = _named("RevealCover") != null
		return ui.adventure_ui._reward_faces[0], scenario + " while the choices turn over")
	_then(func():
		Engine.time_scale = 1.0
		check(memo["was_covered"], scenario + ": the choices are still turning over at the first tap")
		check(ui.adventure_ui.reward_pick == -1, scenario + ": a tap during the reveal chooses nothing"), 2)
	_revealed(scenario)
	_tap(func():
		var faces = ui.adventure_ui._reward_faces.filter(func(f): return is_instance_valid(f) and f.is_visible_in_tree())
		return faces[0] if not faces.is_empty() else null, scenario + " first choice")
	_shot(scenario + "_1_tapped")
	_then(func():
		_covered(scenario + " after a tap on a choice")
		check(ui.adventure_ui.reward_pick == 0, "%s: the tap chose it (pick %d)" % [scenario, ui.adventure_ui.reward_pick])
		var sel = _named("RewardSelect")
		check(sel != null and not sel.disabled, "%s: SELECT is lit" % scenario), 2)
	_tap(func(): return _named("RewardSelect"), scenario + " SELECT")
	_shot(scenario + "_2_selected")
	_then(func():
		_covered(scenario + " after SELECT")
		check(JSON.stringify(ui.run.state.get("offer", {})) != memo["offer"] or ui.run.state["status"] != memo["status"], "%s: SELECT took it (status %s)" % [scenario, ui.run.state["status"]]), 20)

func _shop():
	_then(func():
		ui.screenshot_setup("shop")
		memo["gold"] = int(ui.run.state.get("gold", 0))
		ui.run.state["gold"] = 999
		ui.show_run(), 20)
	_shot("shop_0")
	_tap(func():
		var found = null
		for w in ui.screen_root.find_children("Ware*", "VBoxContainer", true, false):
			if found == null and w.get_parent().name == "Wares" and w.is_visible_in_tree():
				var cw = w.find_children("*", "Control", true, false).filter(func(x): return x.get_class() == "Control" and x.has_signal("pressed") and x.is_visible_in_tree())
				found = cw[0] if not cw.is_empty() else w
		return found, "shop first ware")
	_shot("shop_1_tapped")
	_then(func():
		_covered("shop after a tap on a ware")
		memo["after_first"] = int(ui.run.state.get("gold", 0)), 2)

func _zoom_off():
	for side in ["left", "right", "top", "bottom", "details", "card"]:
		_then(func():
			ui.screenshot_setup("reward")
			var faces = ui.adventure_ui._reward_faces
			ui.open_card_zoom(ui._card_info(str(faces[0].info.get("id", "base:recruit"))) if not faces.is_empty() else ui._card_info("base:recruit")), 16)
		_shot("zoom_open_" + side)
		_tap_at(func():
			check(_zoom_open(), "the full card view is open (%s)" % side)
			var z = _named("CardZoom")
			var hero = z.hero_card if z != null and is_instance_valid(z.hero_card) else null
			var r = Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size))
			var card_r = hero.get_global_rect() if hero != null else Rect2(r.get_center() - Vector2(150, 200), Vector2(300, 400))
			if side == "details":
				var d = _named("ZoomDetailsScroll")
				return d.get_global_rect().get_center() if d != null else null
			if side == "card":
				return card_r.get_center()
			match side:
				"left": return Vector2(max(6.0, card_r.position.x * 0.5), r.get_center().y)
				"right": return Vector2(r.size.x - 8.0, r.size.y * 0.55)
				"top": return Vector2(r.get_center().x * 0.4, 6.0)
				_: return Vector2(r.size.x * 0.5, r.size.y - 6.0)
			, "tap off the card (" + side + ")")
		_then(func():
			if side == "card":
				check(_zoom_open(), "a tap on the card itself keeps the full card view open")
				var z = _named("CardZoom")
				if z != null:
					z.close()
			else:
				check(not _zoom_open(), "a tap off the card (%s) closes the full card view" % side), 12)

func _plan():
	_then(func(): pass, 3)
	for sc in ["reward", "power_reward", "relic_reward", "item_reward", "support_reward"]:
		_reward_page(sc)
	_shop()
	_zoom_off()

func _process(_delta):
	frame += 1
	if frame < next_step:
		return false
	if steps.is_empty():
		print("reward tap check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
		return true
	var s = steps.pop_front()
	next_step = frame + int(s[0])
	s[1].call()
	return false
