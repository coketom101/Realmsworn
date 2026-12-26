extends SceneTree
# Dev tool: the shop's Leave button must stay on screen whatever the run holds and whatever you do in the shop.
# (0.35: every card bought added a removal chip, the list grew and pushed Leave off the bottom of the screen.
# 0.37, Thomas's phone: a run with many powers and relics made the run panel taller than the screen, which pushed
# the bottom of the page, Leave shop included, off it.)
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/shop_check.gd -- [WxH] [touch] [phone] [wares=C,P,I,U] [powers=N] [out.png]
# Opens a shop, adds `extra` different cards to the deck as if bought, and checks at each step that Leave shop is
# fully inside the window and can be pressed, and that every ware is on the page without scrolling. Then it uses the
# shop with real input (finger touches with "touch", else the mouse): buys a card, a power and an upgrade with taps,
# drags the page, removes a card, holds a finger on a ware, and at the end taps Leave shop itself; the button is
# looked for after every step.
# wares=4,2,1,1 stocks the shop with that many cards, powers, items and two-version upgrades (a big shop: Thomas's
# 0.35 screenshot had eight wares running off the right edge). powers=N gives the run N more powers with long texts.
# With out.png the first page is saved beside it as <out>_start.png and the page after the real input as
# <out>_used.png. Prints "shop check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1280, 800)
var out = ""
var failures = 0
var frame = 0
var added = 0
var ids = []
var wares = []
var powers = 0

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a == "touch":
			TouchInput.force = true
		elif a == "phone":   # the phone layout and its canvas, as tools/scroll_check.gd (sideways or upright by the size)
			TouchInput.force_phone = true
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		elif a.begins_with("powers="):
			powers = int(a.substr(7))
		elif a.begins_with("wares="):
			wares = Array(a.substr(6).split(",")).map(func(x): return int(x))
		elif "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
		else:
			out = a
	DisplayServer.window_set_size(view)
	if TouchInput.force_phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = view if not TouchInput.force_phone else TouchInput.layout_size(view)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://scroll_check_profiles"   # the profile tools/scroll_check.gd uses: its shop has a two-version upgrade ware
	if TouchInput.force_phone:
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		ui.size = Vector2(view)
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _leave() -> Variant:
	for b in ui.screen_root.find_children("*", "Button", true, false):
		if b.text == "Leave shop" and b.is_visible_in_tree():
			return b
	return null

func _look(label):
	var b = _leave()
	var screen = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	check(b != null, "%s: there is a Leave shop button" % label)
	if b != null:
		var r = b.get_global_rect()
		check(screen.encloses(r), "%s: Leave shop is on screen (%s in %s)" % [label, r, screen.size])
	var panel = ui.screen_root.find_child("RunPanel", true, false)
	var counter = ui.screen_root.find_child("ShopCounter", true, false)
	check(panel != null and (not panel.is_visible_in_tree() or screen.encloses(panel.get_global_rect())), "%s: the run panel is on the page or put away" % label)
	check(counter != null and counter.get_global_rect().position.x >= 0 and counter.get_global_rect().end.x <= screen.size.x, "%s: the page is no wider than the screen" % label)
	var scroll = ui.screen_root.find_child("ShopScroll", true, false)
	var shelf = scroll.get_global_rect() if scroll != null else screen
	var n = 0
	var off = []
	for w in ui.screen_root.find_children("Ware*", "VBoxContainer", true, false):
		if w.get_parent().name != "Wares":
			continue
		n += 1
		if not shelf.grow(1).encloses(w.get_global_rect()):
			off.append("%s %s" % [w.name, w.get_global_rect()])
	if scroll != null and scroll.scroll_vertical > 0:
		return   # the page was scrolled down to the removal list: the wares are meant to be above it
	if TouchInput.force_phone:
		# a phone keeps its wares readable: the shelf slides sideways, the upright shop scrolls (StopScreens.show_shop)
		var slide = ui.screen_root.find_child("WareSlide", true, false)
		check(n == ui.run.state["offer"]["items"].size() and (off.is_empty() or slide != null or scroll != null), "%s: all %d wares are on the page or a swipe away" % [label, n])
		return
	check(n == ui.run.state["offer"]["items"].size() and off.is_empty(), "%s: all %d wares are on the page without scrolling, at size %.2f (off: %s, shelf %s)" % [label, n, ui.adventure_ui.ware_scale, off, shelf])

func _process(_delta):
	frame += 1
	if frame == 3:
		ui.screenshot_setup("shop")
		var owned = 0
		for id in ui.db.powers.keys():
			var p = ui.db.powers[id]
			if owned < powers and str(id).begins_with("base:") and str(p.get("text", "")).length() > 60 and p.get("rarity", "") in ["rare", "epic", "legendary"]:
				ui.run.state["powers"].append(id)
				owned += 1
		if wares.size() == 4 or powers > 0:
			ui.show_run()
		if wares.size() == 4:
			ui.run.state["offer"] = ui.run._make_shop({"cards": wares[0], "powers": wares[1], "items": wares[2], "upgrades": wares[3]})
			ui.show_run()
		for id in ui.db.content_card_ids():
			if ui.db.cards[id].get("type", "") == "unit" and not ui.run.state["deck"].has(id) and str(id).begins_with("base:") and ids.size() < 40:
				ids.append(id)
	if frame == 12:
		_look("a new shop (%d different cards)" % _different())
		if out != "":
			root.get_texture().get_image().save_png(out.get_basename() + "_start.png")
	if frame > 12 and frame % 10 == 0 and added < 40:
		for i in range(10):
			ui.run.state["deck"].append(ids[added])
			added += 1
		ui.show_run()
	if frame > 12 and frame % 10 == 6 and added > 0 and not real_done:
		_look("after %d more cards (%d different)" % [added, _different()])
		if added >= 40:
			if out != "":
				root.get_texture().get_image().save_png(out)
			_plan_real_use()
	if not steps.is_empty() and frame >= next_step:
		var step = steps.pop_front()
		next_step = frame + int(step[0])
		step[1].call()
	elif steps.is_empty() and real_done and frame >= next_step:
		print("shop check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
		return true
	return false

# ---------- real use: taps, drags and holds, as a player's finger or mouse sends them ----------
var steps = []        # [[frames to wait after it, Callable]]
var next_step = 0
var real_done = false
var touch = false
var memo = {}

func _press(layout_pt, pressed):
	var pt = root.get_final_transform() * layout_pt   # events arrive in window pixels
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

func _wheel(layout_pt):
	var pt = root.get_final_transform() * layout_pt
	for pressed in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.position = pt
		e.global_position = pt
		e.pressed = pressed
		e.factor = 1.0
		Input.parse_input_event(e)

func _slide(from_pt, to_pt):
	var xf = root.get_final_transform()
	if touch:
		var e = InputEventScreenDrag.new()
		e.index = 0
		e.position = xf * to_pt
		e.relative = xf.basis_xform(to_pt - from_pt)
		Input.parse_input_event(e)
	else:
		var m = InputEventMouseMotion.new()
		m.position = xf * to_pt
		m.global_position = xf * to_pt
		m.relative = xf.basis_xform(to_pt - from_pt)
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)

# Queues a tap at the middle of the control `find` returns when the step runs.
func _tap(find: Callable, label):
	steps.append([3, func():
		var c = find.call()
		memo["tap"] = c
		check(c != null, "%s: there is something to tap" % label)
		if c != null:
			_press(c.get_global_rect().get_center(), true)])
	steps.append([10, func():
		var c = memo.get("tap")
		if c != null and is_instance_valid(c):
			_press(c.get_global_rect().get_center(), false)])

func _ware(kind) -> Variant:
	var items = ui.run.state["offer"]["items"]
	for i in range(items.size()):
		if items[i]["kind"] == kind and not items[i]["sold"] and ui.run.why_cannot_buy(i) == "":
			var col = ui.screen_root.find_children("Ware%d" % i, "VBoxContainer", true, false)
			if col.is_empty():
				return null
			var version = col[-1].find_child("Version0", true, false)
			if version != null:
				return version
			for c in col[-1].find_children("*", "Control", true, false):
				if c.has_method("setup") and c.size.y > 60:
					return c
	return null

func _scroll() -> Variant:
	var found = ui.screen_root.find_children("ShopScroll", "ScrollContainer", true, false)
	return found[-1] if not found.is_empty() else null

func _chip() -> Variant:
	var sc = _scroll()
	var lists = ui.screen_root.find_children("RemovalList", "", true, false)
	if lists.is_empty() or sc == null:
		return null
	for b in lists[-1].find_children("*", "Button", true, false):   # the removal cards sit in lazy-list slots
		if not b.disabled and sc.get_global_rect().encloses(b.get_global_rect()):
			return b
	return null

func _sold() -> int:
	return ui.run.state["offer"]["items"].filter(func(x): return x["sold"]).size()

func _plan_real_use():
	real_done = true
	touch = TouchInput.force
	steps.append([8, func():
		ui.run.state["gold"] = 999
		ui.show_run()])
	for kind in ["card", "power", "upgrade"]:
		if ui.run.state["offer"]["items"].any(func(x): return x["kind"] == kind):
			steps.append([1, func(): memo["sold"] = _sold()])
			_tap(_ware.bind(kind), "buying a %s" % kind)
			steps.append([1, func():
				check(_sold() == memo["sold"] + 1, "a real tap buys the %s" % kind)
				_look("after buying a %s" % kind)])
	# drag the page upwards over the removal list, as a finger scrolls it
	steps.append([2, func():
		var sc = _scroll()
		memo["scroll"] = sc.scroll_vertical
		memo["leave"] = _leave().get_global_rect() if _leave() != null else Rect2()
		memo["at"] = Vector2(sc.get_global_rect().get_center().x, sc.get_global_rect().end.y - 30)
		_press(memo["at"], true)])
	for i in range(1, 9):
		steps.append([1, func(): _slide(memo["at"] - Vector2(0, 25 * (i - 1)), memo["at"] - Vector2(0, 25 * i))])
	steps.append([8, func(): _press(memo["at"] - Vector2(0, 200), false)])
	steps.append([1, func():
		var sc = _scroll()
		var content = null
		for k in sc.get_children():
			if k is Control and not (k is ScrollBar):
				content = k
		if content != null and content.size.y > sc.size.y + 2:
			check(sc.scroll_vertical > memo["scroll"] or not touch, "a real drag scrolls the shop (%d to %d)" % [memo["scroll"], sc.scroll_vertical])
		check(ui.run.state["status"] == "shop" and not ui.run.state["offer"]["removed"], "the drag pressed nothing")
		check(_leave() != null and _leave().get_global_rect() == memo["leave"], "Leave shop did not move with the drag")
		_look("after scrolling")])
	if not touch:
		# A mouse scrolls with its wheel. The removal tray holds whole cards (0.39), so on a 1280x800 window it starts
		# partly under the fold: turn the wheel until one card is whole on the page, as a player would.
		for i in range(8):
			steps.append([2, func():
				if _chip() == null:
					_wheel(_scroll().get_global_rect().get_center())])
		steps.append([2, func():
			check(_chip() != null, "the mouse wheel brings a removal card onto the page (scrolled to %d)" % _scroll().scroll_vertical)
			check(_leave() != null and _leave().get_global_rect() == memo["leave"], "Leave shop did not move with the wheel")])
	else:
		# upright phones have the whole shop above the removal list: swipe on until one card of it is whole on the page
		for i in range(8):
			steps.append([2, func():
				memo["swipe"] = _chip() == null
				if memo["swipe"]:
					_press(memo["at"], true)])
			for k in range(1, 9):
				steps.append([1, func():
					if memo["swipe"]:
						_slide(memo["at"] - Vector2(0, 25 * (k - 1)), memo["at"] - Vector2(0, 25 * k))])
			steps.append([30, func():
				if memo["swipe"]:
					_press(memo["at"] - Vector2(0, 200), false)])
	_tap(_chip, "removing a card")
	steps.append([1, func():
		check(ui.run.state["offer"]["removed"], "a real tap removes a card")
		_look("after removing a card")])
	# a finger held on a ware (the phone's hover): the card pops up large, the page must not move
	steps.append([45, func():
		var items = ui.run.state["offer"]["items"]
		var col = ui.screen_root.find_children("Ware%d" % (items.size() - 1), "VBoxContainer", true, false)
		memo["hold"] = col[-1].get_global_rect().get_center() if not col.is_empty() else Vector2(200, 300)
		_press(memo["hold"], true)])
	steps.append([1, func(): _look("while holding a ware")])
	steps.append([8, func(): _press(memo["hold"], false)])
	steps.append([1, func():
		_look("after everything")
		if out != "":
			root.get_texture().get_image().save_png(out.get_basename() + "_used.png")])
	steps.append([1, func(): check(ui.run.state["status"] == "shop", "still in the shop before Leave is tapped")])
	_tap(_leave, "leaving")
	steps.append([2, func(): check(ui.run.state["status"] != "shop", "a real tap on Leave shop leaves")])
	next_step = frame + 2

func _different() -> int:
	var seen = {}
	for c in ui.run.state["deck"]:
		seen[c] = true
	return seen.size()
