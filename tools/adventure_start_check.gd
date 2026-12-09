extends SceneTree
# Dev tool: starts an adventure the way a player does, with real taps (touch) or clicks (mouse) on the running game,
# and checks that each tap does what it should: adventure list -> adventure tile -> champion -> EMBARK -> the map.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/adventure_start_check.gd -- [w h] [touch] [phone] [shots=<dir>]
# Prints one "ok"/"FAIL" line per check and "adventure start check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")

var ui
var view = Vector2i(1280, 800)
var touch = false
var shots = ""
var frame = 0
var wait_until = 0
var step = 0
var failures = 0
var chosen = ""
var swipe_from = -1
var looks_open = false

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
		elif a == "phone":   # the phone layout (Settings > Display "Layout": Phone)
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
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://adventure_start_check"
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _all(n, out = []):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

# The newest visible control with this name (old screens are freed at the end of the frame).
func find(name) -> Variant:
	var found = null
	for n in _all(ui):
		if n is Control and n.name == name and n.is_visible_in_tree() and not n.is_queued_for_deletion():
			found = n
	return found

# Taps (or clicks) the middle of a control, as the player would, after checking it is on screen.
func tap(name) -> bool:
	var c = find(name)
	if c == null:
		check(false, "%s is on screen" % name)
		return false
	var rect = c.get_global_rect()
	var screen = ui.get_viewport().get_visible_rect()
	var p = rect.get_center()
	check(screen.has_point(p), "%s is inside the screen (%s in %s)" % [name, str(rect), str(screen.size)])
	if c is BaseButton:
		check(not c.disabled, "%s is enabled%s" % [name, ("" if not c.disabled else ": " + c.tooltip_text)])
	var cp = root.get_final_transform() * (ui.get_viewport().get_canvas_transform() * p)   # window pixels (the game may be stretched)
	if touch:
		for pressed in [true, false]:
			var e = InputEventScreenTouch.new()
			e.index = 0
			e.position = cp
			e.pressed = pressed
			Input.parse_input_event(e)
	else:
		var mv = InputEventMouseMotion.new()
		mv.position = cp
		Input.parse_input_event(mv)
		for pressed in [true, false]:
			var e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = cp
			e.pressed = pressed
			Input.parse_input_event(e)
	return true

# Drags a finger (or the mouse) right to left across the middle of a control: the next page.
func swipe(name):
	var c = find(name)
	if c == null:
		check(false, "%s is on screen" % name)
		return
	var r = c.get_global_rect()
	var to_window = root.get_final_transform() * ui.get_viewport().get_canvas_transform()
	var a = to_window * (r.get_center() + Vector2(r.size.x * 0.25, 0))
	var b = to_window * (r.get_center() - Vector2(r.size.x * 0.25, 0))
	if touch:
		var e = InputEventScreenTouch.new()
		e.position = a
		e.pressed = true
		Input.parse_input_event(e)
		for i in range(1, 6):
			var d = InputEventScreenDrag.new()
			d.position = a.lerp(b, i / 5.0)
			d.relative = (b - a) / 5.0
			Input.parse_input_event(d)
		var up = InputEventScreenTouch.new()
		up.position = b
		up.pressed = false
		Input.parse_input_event(up)
	else:
		var down = InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.position = a
		down.pressed = true
		Input.parse_input_event(down)
		for i in range(1, 6):
			var m = InputEventMouseMotion.new()
			m.position = a.lerp(b, i / 5.0)
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(m)
		var up = InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = b
		up.pressed = false
		Input.parse_input_event(up)

func shot(name):
	if shots != "":
		root.get_texture().get_image().save_png(shots.path_join(name + ".png"))

func _process(_delta):
	frame += 1
	if frame < wait_until:
		return false
	wait_until = frame + 12
	match step:
		0:
			# PoC (2026-12-08): adventures start from the painted world map; More options opens the setup page
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.world_map().open()
		1:
			check(ui.screen == "world_map", "the world map opens (%s)" % ui.screen)
			if find("MoreOptions") == null:
				tap("JourneyTile")   # the next Journey leg opens the place's side panel
				return false
			shot("1_world_map")
			tap("MoreOptions")
		2:
			check(ui.screen == "adventure_setup", "More options opens the setup page (%s)" % ui.screen)
			shot("2_options")
			tap("SetupTab_relics")
		3:
			check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "relics", "the Relics section opens (%s)" % ui.screen)
			shot("3_setup")
			tap("Embark")
		4:
			shot("4_after_embark")
			check(ui.run != null, "EMBARK starts the run (screen %s, message '%s')" % [ui.screen, ui.message])
			check(ui.screen == "adventure", "and shows the adventure (%s)" % ui.screen)
		5:
			# the one screen (Thomas, 2026-12-08): Adventure on the home menu -> champion, adventure and looks on one
			# page -> EMBARK
			ui.abandon_run()
			ui.show_menu()
		6:
			tap("HomeTilePlay" if find("HomeTilePlay") != null else "Menu_adventures")
		7:
			if ui.screen == "world_map":
				tap("MoreOptions" if find("MoreOptions") != null else "JourneyTile")   # Play opens the world map; its More options is the one-screen page
				return false
			if ui.screen == "adventure_setup" and ui.menus.setup.tab != "champion":
				tap("SetupTab_champion")
				return false
			check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "champion", "Play, More options and Champion give the one-screen page's Champion section (%s)" % ui.screen)
			shot("5_one_screen")
			var screen = ui.get_viewport().get_visible_rect()
			chosen = ""
			for n in _all(ui):
				if n is Control and str(n.name).begins_with("SetupPick_") and n.is_visible_in_tree() and not n.locked and not n.is_queued_for_deletion() \
						and screen.encloses(n.get_global_rect()) and str(n.name) != "SetupPick_" + ui.menus.setup.champion().replace(":", "_"):
					chosen = str(n.name)
					break
			check(chosen != "", "another unlocked champion is on screen")
			if chosen != "":
				tap(chosen)
		8:
			check(ui.screen == "adventure_setup" and "SetupPick_" + ui.menus.setup.champion().replace(":", "_") == chosen, "the tap makes it the champion, on the same page (%s)" % ui.menus.setup.champion())
			shot("6_champion_picked")
			tap("SetupTab_adventure")
		9:
			check(ui.menus.setup.tab == "adventure", "the Adventure tab opens in place (%s)" % ui.menus.setup.tab)
			# bring the first open adventure tile into the list's view, as a finger would
			var first = null
			for n in _all(ui):
				if n is Button and str(n.name).begins_with("ChooseAdv_") and n.is_visible_in_tree() and not n.disabled and not n.is_queued_for_deletion():
					first = n
					break
			check(first != null, "an open adventure tile is in the Adventure tab")
			if first != null:
				chosen = str(first.name)
				var sc = ui.menus.setup.body_scroll
				sc.scroll_vertical = int(sc.scroll_vertical + first.get_global_rect().position.y - sc.get_global_rect().position.y - 10)
		10:
			shot("7_adventure_tab")
			if chosen != "":
				tap(chosen)
		11:
			var want = ""
			for aid in ui.db.adventures:
				if "ChooseAdv_" + aid.replace(":", "_") == chosen:
					want = aid
			check(ui.screen == "adventure_setup" and ui.menus.setup.plan["adventure"] == want, "the tap chooses that adventure on the same page (%s)" % want)
			# looks live on the champion page since the PoC pass (2026-12-08); the setup page links to it
			tap("SetupChampionPage")
		12:
			if not looks_open:
				looks_open = true
				check(ui.screen == "champion", "Champion page opens the champion's page (%s)" % ui.screen)
				tap("ChampionSection_looks")
				return false
			check(ui.menus.champion_tab == "looks", "the Looks section opens (%s)" % ui.menus.champion_tab)
			shot("8_looks_tab")
			chosen = ""
			for n in _all(ui):
				if n is Button and str(n.name).begins_with("Look_") and n.is_visible_in_tree() and not n.disabled and not n.is_queued_for_deletion() \
						and ui.get_viewport().get_visible_rect().encloses(n.get_global_rect()):
					chosen = str(n.name).substr(5)
					tap(str(n.name))
					break
			check(chosen != "", "an owned look is on screen")
		13:
			var cos = ui.cosmetics()
			var champ = ui.menus.setup.champion()
			var slot = str(cos.items.get(chosen, {}).get("slot", ""))
			check(cos.champion_choice(champ, slot) == chosen, "the champion wears its own %s (%s)" % [slot, chosen])
			if ui.screen == "champion":
				var backs = _all(ui).filter(func(n): return n is Button and n.has_meta("back") and n.is_visible_in_tree() and not n.is_queued_for_deletion())
				check(not backs.is_empty(), "the champion page has a Back")
				if not backs.is_empty():
					backs[-1].name = "ChampionPageBack"
					tap("ChampionPageBack")
				return false
			check(ui.screen == "adventure_setup", "Back returns to the setup page (%s)" % ui.screen)
			tap("Embark")
		14:
			shot("9_after_embark")
			check(ui.run != null and ui.screen == "adventure", "EMBARK starts the run (screen %s, message '%s')" % [ui.screen, ui.message])
			var cos = ui.cosmetics()
			check(cos != null and cos.champion == str(ui.run.state.get("champion_id", "")) and cos.champion != "" if ui.run != null else false, "the run shows its champion's own looks")
			if ui.run != null:
				ui.run.state["status"] = "won"
				ui.run.state["combat"] = {}
				ui.show_run()
		15:
			shot("10_run_end")
			tap("EndRunAdventures")
		16:
			check(ui.run == null and ui.screen == "world_map", "Start a new adventure goes back to the world map (%s)" % ui.screen)
			print("adventure start check: %d failures" % failures)
			quit(1 if failures > 0 else 0)
	step += 1
	return false
