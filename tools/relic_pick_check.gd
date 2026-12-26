extends SceneTree
# Dev tool (2026-12-09, Thomas: picking a relic on the champion page was hard because the picker changed as the mouse
# moved to the Equip button). Real clicks or finger taps on the champion page's Relics tab with 60 relics owned:
# opens slot 2's picker, scrolls to a relic far down the list, moves the mouse over the other relic cards (nothing
# may change or move), taps the relic and checks it is in the slot, the picker closed and the slot is on the screen.
# Then it opens slot 1's picker and taps the same relic, which must swap the two slots' relics.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/relic_pick_check.gd -- [w h] [touch] [phone] [shots=<dir>]
# Prints "relic pick check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")
const CHAMP = "base:champ_veyra"

var ui
var view = Vector2i(1920, 1080)
var touch = false
var phone = false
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
			phone = true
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
	ui.save_root = "user://relic_pick_profiles_%s" % ("phone" if phone else ("touch" if touch else "pc"))
	root.add_child(ui)
	_plan()

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _event_at(pt, pressed, motion_only = false):
	var p = root.get_final_transform() * pt
	if touch:
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = pressed
		Input.parse_input_event(e)
		return
	var mv = InputEventMouseMotion.new()
	mv.position = p
	mv.global_position = p
	Input.parse_input_event(mv)
	if motion_only:
		return
	var m = InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = p
	m.global_position = p
	m.pressed = pressed
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(m)

func _then(fn: Callable, wait = 10):
	steps.append([wait, fn])

func _tap(find: Callable, label):
	_then(func():
		var c = find.call()
		var ok = c != null and is_instance_valid(c) and c.is_visible_in_tree()
		check(ok, "%s: there is something to tap" % label)
		memo["pt"] = c.get_global_rect().get_center() if ok else null
		if ok:
			_event_at(memo["pt"], true), 2)
	_then(func():
		if memo.get("pt") != null:
			_event_at(memo["pt"], false), 12)

func _shot(name):
	_then(func():
		if shots != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [shots, name]), 2)

func _named(n) -> Variant:
	var all = ui.find_children(n, "", true, false).filter(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion())
	return all[0] if not all.is_empty() else null

func _on_screen(c) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	var sc = ui.menus.detail_scroll
	var r = c.get_global_rect()
	var box = sc.get_global_rect() if is_instance_valid(sc) else Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size))
	return box.encloses(r)

func _target_node() -> Variant:
	return _named("RelicChoice_" + str(memo["target"]).replace(":", "_"))

func _plan():
	_then(func():
		if phone:   # (apply_settings on the PC layout would put the tool's window in full screen)
			ui.profile["settings"]["ui_layout"] = "phone"
			ui.profile["settings"]["touch_layout"] = "on"
			ui.apply_settings()
		var n = 0
		for rid in ui.menus._sorted_relics(ui.db.relics.keys().filter(func(r): return not str(r).contains("^") and str(ui.db.relics[r].get("champion", "")) == "" and str(ui.db.relics[r].get("rarity", "")) != "legendary")):
			ui.progression.grant_relic(rid)
			n += 1
			if n >= 60:
				break
		ui.progression.add_xp(CHAMP, 6000)
		for i in range(ui.progression.loadout(CHAMP).size()):
			ui.progression.equip_relic(CHAMP, i, "")
		ui.menus.champion_tab = "relics"
		ui.menus.show_champions(CHAMP), 3)
	_tap(func(): return _named("ChooseRelic1"), "slot 2's Choose relic")
	_then(func():
		check(_named("RelicPicker") != null, "the picker opened")
		var choices = ui.menus.relic_choices(CHAMP, 1)
		check(choices.size() >= 40, "the picker lists the owned relics (%d)" % choices.size())
		memo["target"] = choices[min(35, choices.size() - 1)])
	# scroll down until the target card is built and wholly on the screen
	for i in range(70):   # (one card a row on an upright phone)
		_then(func():
			if _on_screen(_target_node()):
				return
			ui.menus.detail_scroll.scroll_vertical += 120, 3)
	_shot("picker")
	_then(func():
		var t = _target_node()
		check(_on_screen(t), "the far-down relic card is on the screen")
		memo["pos"] = t.get_global_rect().get_center() if t != null else Vector2.ZERO
		memo["loadout"] = ui.progression.loadout(CHAMP)
		if not touch:   # sweep the mouse over every card on the screen: nothing may change (the one under it swells a little)
			for c in ui.find_children("RelicChoice_*", "Button", true, false):
				if _on_screen(c):
					_event_at(c.get_global_rect().get_center(), false, true), 2)
	_then(func():
		var t = _target_node()
		check(t != null and t.get_global_rect().get_center().distance_to(memo["pos"]) < 1.0, "the cards did not move while the mouse went over them")
		check(ui.progression.loadout(CHAMP) == memo["loadout"], "looking equips nothing"), 6)
	_tap(func(): return _target_node(), "the relic card")
	_then(func():
		check(ui.progression.loadout(CHAMP)[1] == memo["target"], "one tap put %s in slot 2" % memo["target"])
		check(_named("RelicPicker") == null, "the picker closed"), 4)
	_then(func():
		check(_on_screen(_named("RelicSlot1")), "slot 2 is on the screen after picking"), 6)
	_shot("picked")
	_then(func(): ui.menus.detail_scroll.ensure_control_visible(_named("RelicSlot0")), 4)
	_tap(func(): return _named("ChooseRelic0"), "slot 1's Choose relic")
	_then(func(): check(ui.menus.relic_pick_slot == 0 and _named("RelicPicker") != null, "slot 1's picker opened"), 4)
	for i in range(70):   # (one card a row on an upright phone)
		_then(func():
			if _on_screen(_target_node()):
				return
			ui.menus.detail_scroll.scroll_vertical += 120, 3)
	_then(func():
		var t = _target_node()
		check(t != null and str(t.find_child("RelicChoiceState", true, false).text).contains("in slot 2"), "the relic in slot 2 says where it is"))
	_tap(func(): return _target_node(), "the relic from slot 2")
	_then(func():
		var lo = ui.progression.loadout(CHAMP)
		check(lo[0] == memo["target"] and lo[1] == "", "it moved to slot 1 (%s)" % [lo]))

func _process(_delta):
	frame += 1
	if frame < next_step:
		return false
	if steps.is_empty():
		print("relic pick check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
		return true
	var s = steps.pop_front()
	next_step = frame + int(s[0])
	s[1].call()
	return false
