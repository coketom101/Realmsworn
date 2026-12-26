extends SceneTree
# Dev tool: plays the tutorial the way a new player does, with real taps (touch) or clicks (mouse) on the running
# game: the main menu's offer -> the guided adventure (map stops, its three battles, rewards, shop or healer, the
# relic stop) -> the Adventure page tour -> Settings > Gameplay "Tutorial" (the tour again, then a lesson).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/tutorial_check.gd -- [w h] [touch] [phone] [shots=<dir>]
#   (half a minute instead of ten, without pictures: godot --headless --fixed-fps 60 --path . ...)
# Battles are played with taps too: the hand card the coach asks for, units into the attack, blocks, spell targets
# and the round ring. When nothing a tap can do moves the battle on (a choice, a stuck state), one engine move is
# made instead and counted as a fallback. Checks: the coach box and its ring are on screen at every step, every
# tap lands inside the screen, the coach moves through its steps, the relic is kept, the tour walks every tab.
# Prints one "ok"/"FAIL" line per check and "tutorial check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")

var ui
var view = Vector2i(1280, 800)
var touch = false
var shots = ""
var frame = 0
var wait_until = 0
var phase = "start"
var failures = 0
var taps = 0
var fallbacks = 0
var bot = null
var last_sig = ""
var same_for = 0
var battle_taps = 0
var steps_seen = {}        # "<lesson>#<step>" -> true
var fallback_steps = {}    # "<lesson>#<step>" of steps a fallback move passed
var attack_round = -1
var tapped_attackers = {}  # units tapped into this round's attack (a Challenger's second tap would take it out)
var tour_steps = 0
var stops_done = 0
var moving_for = 0
var ring_waits = 0         # looks at a map page whose ring has not found its stop yet
var shot_names = {}
var pending = ""           # a second tap that must follow ("target", "ring", "block_attacker")
var pending_uid = -1
var verbose = false        # "verbose": print every tap

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "touch":
			touch = true
		elif a == "phone":
			TouchInput.force_phone = true
		elif a == "verbose":
			verbose = true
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
	var root_dir = "user://tutorial_check_%dx%d%s" % [view.x, view.y, "_touch" if touch else ""]   # runs side by side keep apart
	_wipe(root_dir)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = root_dir
	root.add_child(ui)
	bot = AIPlayer.new("aggressive", "normal")

static func _wipe(dir):
	var d = DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_wipe(dir + "/" + sub)
		d.remove(sub)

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

func screen_rect() -> Rect2:
	return ui.get_viewport().get_visible_rect()

func on_screen(c) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	var r = c.get_global_rect()
	return screen_rect().grow(1).encloses(r)

func tap_at(p):
	var cp = root.get_final_transform() * (ui.get_viewport().get_canvas_transform() * p)
	taps += 1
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

# Taps the middle of a control (by name or the control itself) after checking it is on the screen.
func tap(what, label = "") -> bool:
	var c = find(what) if what is String else what
	var name = label if label != "" else (what if what is String else str(c.name if c != null else "?"))
	if c == null or not is_instance_valid(c):
		check(false, "%s is on screen" % name)
		return false
	var p = c.get_global_rect().get_center()
	if not screen_rect().has_point(p):
		check(false, "%s is inside the screen (%s in %s)" % [name, str(c.get_global_rect()), str(screen_rect().size)])
		return false
	if c is BaseButton and c.disabled:
		check(false, "%s is enabled" % name)
		return false
	tap_at(p)
	if verbose:
		print("  tap %s%s" % [name, (" (round %d)" % ui.game.round_num) if ui.game != null and ui.screen == "combat" else ""])
	return true

func shot(name):
	if shots == "" or shot_names.has(name):
		return
	shot_names[name] = true
	var img = root.get_texture().get_image()
	img.save_png(shots + "/" + name + ".png")

# True while the page still slides or zooms into place (a second at most): nothing on it is where it will stay.
func _moving() -> bool:
	var page = ui.screen_root if ui != null else null
	var still = page == null or not is_instance_valid(page) or (page.scale.is_equal_approx(Vector2.ONE) and page.position.length() < 0.5)
	moving_for = 0 if still else moving_for + 1
	return not still and moving_for < 15

func later(frames):
	if DisplayServer.get_name() == "headless":
		frames *= 3   # without a screen the frames are short: give pages the time they need to slide in
	wait_until = frame + frames

func _process(_delta):
	frame += 1
	if DisplayServer.get_name() == "headless" and root.size != view:   # a window nobody shows forgets its size
		root.size = view
	if frame < wait_until:
		return false
	if frame > 60 * 60 * 25:
		check(false, "the check finished in time (stuck in %s)" % phase)
		_finish()
		return false
	if _moving():
		later(4)
		return false
	match phase:
		"start":
			if frame < 40:
				return false
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.profile["settings"]["battle_speed"] = 3
			ui.profile["settings"]["auto_continue"] = false
			ui.save_profile()
			ui.apply_settings()
			ui.show_menu()
			phase = "offer"
			later(20)
		"offer":
			var offer = find("TutorialOffer")
			check(offer != null and on_screen(offer), "a new player sees the tutorial offer on the main menu")
			shot("01_offer")
			tap("StartTutorial")
			phase = "guided"
			later(30)
		"guided":
			_guided_tick()
		"tour":
			_tour_tick()
		"settings":
			_settings_tick()
		"lesson":
			_lesson_tick()
	return false

# ---------- the guided adventure ----------
func _guided_tick():
	if ui.run == null:
		check(false, "the guided run is on (screen %s)" % ui.screen)
		_finish()
		return
	var st = str(ui.run.state["status"])
	if st != "combat":
		_check_guide(st)
	match st:
		"map":
			if ui.adventure_ui.token_walking:
				later(10)
				return
			# a battle stop opens its enemy panel first (setting stop_preview, on by default): go in from there
			var go = find("StopGo")
			if go != null and go.is_visible_in_tree():
				tap(go, "the stop panel's go button")
				later(60)
				return
			var ring = find("GuidePoint")
			var target = ring.targets()[0] if ring != null and not ring.targets().is_empty() else null
			if target == null and ring_waits < 2:   # the page has only just been drawn: the ring finds its stop a moment later
				ring_waits += 1
				later(15)
				return
			ring_waits = 0
			check(target != null, "the guide rings a stop on the map (%s)" % ui.run.state.get("position", "start"))
			if target == null:
				var open = ui.run.available_nodes()
				target = find("Stop_" + open[0])
			if stops_done == 0:
				shot("02_map")
			# the stop may be outside the visible part of the map: centre it first, as a player would drag
			var pan = find("MapPan")
			if pan != null and not pan.get_global_rect().has_point(target.get_global_rect().get_center()):
				pan.focus_on(target.position + target.size / 2)
				later(10)
				return
			stops_done += 1
			tap(target, "map stop " + str(target.name))
			later(60)
		"combat":
			_battle_tick()
		"reward":
			shot("04_reward_" + str(ui.run.state.get("node", "")))
			var ring = find("GuidePoint")
			check(ring != null and ring.visible, "the guide rings the reward choices (%s)" % ui.run.state.get("node", ""))
			var row = find("RewardRow")
			var pick = null
			if row != null:
				for c in row.get_children():
					if c is Control and c.visible:
						pick = c
						break
			if pick == null:
				check(false, "a reward to pick")
				ui.run.choose_reward(0)
				ui.show_run()
			else:
				tap(pick, "reward choice")
			later(40)
		"shop":
			shot("05_shop")
			tap("LeaveShop")
			later(30)
		"healer":
			shot("05_healer")
			tap("HealButton")
			later(30)
		"defeated":
			for b in _all(ui.screen_root):
				if b is Button and b.is_visible_in_tree() and b.text.begins_with("Revive"):
					tap(b, "Revive")
					break
			later(40)
		"won":
			shot("06_won")
			check(ui.profile.get("tutorials", {}).has(Tutorial.guided()["id"]), "the guided adventure is marked done")
			var kept = ui.run.state.get("tutorial_relics", [])
			check(kept.size() == 1 and int(ui.profile["relics"].get(kept[0], 0)) >= 1, "the relic chosen on the road is kept: %s" % [kept])
			check(int(ui.profile["adventures"].get("started", 0)) == 0, "the tutorial is not counted as an adventure")
			tap("GuideTour")
			phase = "tour"
			later(40)
		_:
			check(false, "unexpected run status " + st)
			_finish()

func _check_guide(st):
	var box = find("GuideTip")
	check(box != null and on_screen(box), "the guide box is on screen (%s)" % st)
	var skip = find("SkipTutorial")
	if st != "won":
		check(skip != null and on_screen(skip), "Skip tutorial is on screen (%s)" % st)

# ---------- battles, played with taps ----------
func _sig() -> String:
	var g = ui.game
	return "%d|%d|%s|%d|%d|%s|%s" % [g.history.size(), ui.tutorial.step if ui.tutorial != null else -1, g.phase, ui.selected_hand,
		ui.attack_group.size() + ui.blocks.size() * 10, ui.screen, str(find("ZoomAction") != null)]

func _battle_tick():
	var g = ui.game
	if g == null or ui.screen != "combat":
		later(10)
		return
	var t = ui.tutorial
	var key = ""
	if t != null and not t.finished:
		key = "%s#%d" % [t.lesson["id"], t.step]
		if not steps_seen.has(key):
			steps_seen[key] = true
			var panel = find("CoachPanel")
			check(panel != null and on_screen(panel), "coach box on screen: %s" % key)
			var pt = Tutorial.point_of(t.current())
			if pt != "":
				var ring = find("CoachPoint")
				later(2)
				check(ring != null, "coach ring for %s (%s)" % [key, pt])
			if steps_seen.size() <= 3 or t.step == 0:
				shot("03_battle_" + key.replace(":", "_").replace("#", "_"))
	var sig = _sig()
	if sig == last_sig:
		same_for += 1
	else:
		same_for = 0
		last_sig = sig
	if same_for > 30:
		# nothing a tap did moved the battle on: one engine move instead
		same_for = 0
		pending = ""
		fallbacks += 1
		if key != "":
			fallback_steps[key] = true
		if verbose:
			print("  FALLBACK at %s (%s)" % [key, sig])
		ui._on_clear()
		var p = 0
		if g.phase != "over" and (g.priority == 0 or g.phase == "mulligan" or ui._my_choice()):
			ui._do(bot.choose(g, p))
		later(10)
		return
	if g.phase == "over":
		if t != null and g.winner == 0:
			check(t.finished, "the coach finishes with the battle (%s)" % t.lesson["id"])
		tap("Result_continue", "CONTINUE on the victory screen")
		later(40)
		return
	var zoom = find("ZoomAction")
	if zoom != null:
		tap(zoom, "PLAY in the card view")
		later(12)
		return
	if t != null and not t.finished and str(t.current().get("wait", "")) == "continue":
		tap("CoachContinue")
		later(8)
		return
	if g.phase == "mulligan":
		tap(ui.pass_ring_widget, "round ring (KEEP)")
		later(20)
		return
	if g.priority != 0 or ui._my_choice():
		later(6)
		return
	if ui.selected_hand != -1:
		# a spell waits for its target: an enemy unit if it can, else any lit target
		var best = -1
		for side in [1, 0]:
			for u in g.players[side]["board"]:
				if best == -1 and ui._is_target(u["uid"]) and ui.unit_widgets.has(u["uid"]):
					best = u["uid"]
		if best == -1:
			ui._on_clear()
		else:
			tap(ui.unit_widgets[best], "spell target")
		later(12)
		return
	if ui._defending():
		if ui.blocks.is_empty() and pending != "blocked":
			if pending == "block_attacker" and ui.selected_unit != -1:
				for atk in g.attacks:
					var a = atk["attacker"]
					if ui._can_assign_block(ui.selected_unit, a) and ui.unit_widgets.has(a):
						tap(ui.unit_widgets[a], "the attacker to block")
						pending = "blocked"
						later(10)
						return
			for u in g.players[0]["board"]:
				if ui._can_block_any(u) and ui.unit_widgets.has(u["uid"]) and u["power"] > 0:
					tap(ui.unit_widgets[u["uid"]], "a blocker")
					pending = "block_attacker"
					later(10)
					return
		pending = ""
		tap(ui.pass_ring_widget, "round ring (BLOCK)")
		later(20)
		return
	pending = ""
	var want = str(t.current().get("wait", "")) if t != null and not t.finished else ""
	var hand = g.players[0]["hand"]
	# a spell when the coach asks for one, or a removal spell whenever it can kill something
	for i in range(hand.size()):
		var c = g.card(hand[i])
		if c.get("type", "") == "spell" and g.can_play(0, i) and g.needs_target(c) and (want == "play_spell" or want == "level_up" or want == "kill"):
			if _tap_hand(i):
				return
	if want != "attack":
		for i in range(hand.size()):
			var c = g.card(hand[i])
			if c.get("type", "") == "unit" and g.can_play(0, i) and g.players[0]["board"].size() < 6:
				if _tap_hand(i):
					return
	if g.can_attack(0) and attack_round != g.round_num:
		# every unit that can attack goes in, one tap each, then ATTACK on the ring
		for u in g.players[0]["board"]:
			if g.can_be_attacker(u) and ui.unit_widgets.has(u["uid"]) and not ui.attack_group.has(u["uid"]) and not tapped_attackers.has(u["uid"]):
				tapped_attackers[u["uid"]] = true
				tap(ui.unit_widgets[u["uid"]], "an attacker")
				later(8)
				return
		if not ui.attack_group.is_empty():
			attack_round = g.round_num
			tapped_attackers = {}
			tap(ui.pass_ring_widget, "round ring (ATTACK)")
			later(20)
			return
	tap(ui.pass_ring_widget, "round ring (PASS)")
	later(16)

func _tap_hand(i) -> bool:
	if i >= ui.hand_widgets.size() or not is_instance_valid(ui.hand_widgets[i]):
		return false
	var w = ui.hand_widgets[i]
	# hand cards overlap left to right: tap the strip of the card that is not under its right neighbour
	var r = w.get_global_rect()
	var p = r.get_center()
	if i + 1 < ui.hand_widgets.size() and is_instance_valid(ui.hand_widgets[i + 1]):
		var nx = ui.hand_widgets[i + 1].get_global_rect().position.x
		if nx < r.end.x and nx > r.position.x:
			p.x = (r.position.x + nx) / 2.0
	p.y = r.position.y + r.size.y * 0.45
	if not screen_rect().has_point(p):
		p.y = screen_rect().end.y - 12
	tap_at(p)
	if verbose:
		print("  tap hand card %d %s (round %d)" % [i, ui.game.players[0]["hand"][i], ui.game.round_num])
	battle_taps += 1
	later(14)
	return true

# ---------- the Adventure page tour ----------
func _tour_tick():
	if ui.screen != "adventure_setup":
		check(false, "the tour opens the Adventure page (screen %s)" % ui.screen)
		_finish()
		return
	var pt = ui.page_tours()
	if not pt.active:
		check(tour_steps >= Tutorial.tour("adventure_setup")["steps"].size(), "the tour walked all %d steps" % tour_steps)
		check(ui.profile.get("tutorials", {}).has(Tutorial.tour_key("adventure_setup")), "the finished tour is remembered")
		phase = "settings"
		ui.show_menu()
		later(30)
		return
	var box = find("PageTour")
	var s = pt.current()
	check(box != null and on_screen(box), "tour box on screen, step %d" % (pt.step + 1))
	if s.has("tab"):
		check(ui.menus.adventure_setup().tab == s["tab"], "tour step %d shows the %s tab" % [pt.step + 1, s["tab"]])
	var ring = find("PageTourRing")
	var ok = ring != null and ring.visible and screen_rect().grow(2).encloses(ring.get_global_rect())
	check(ok, "tour ring around %s is on screen" % s.get("target", ""))
	# a step about the whole page has nothing to keep clear of the box
	if ok and box != null and ring.get_global_rect().get_area() < screen_rect().get_area() * 0.5:
		var overlap = box.get_global_rect().intersection(ring.get_global_rect().grow(-10))
		check(overlap.get_area() < box.get_global_rect().get_area() * 0.6, "the tour box leaves %s in sight" % s.get("target", ""))
	shot("07_tour_%d" % (pt.step + 1))
	tour_steps += 1
	tap("TourNext")
	later(30)

# ---------- Settings > Tutorial (the replay buttons left the Gameplay tab in the UI review, 2026-12-11) ----------
var settings_step = 0
func _settings_tick():
	match settings_step:
		0:
			tap("Menu_settings")
			settings_step = 1
			later(30)
		1:
			tap("Section_tutorial")
			settings_step = 2
			later(30)
		2:
			# a phone's page may need a scroll to reach the tours, as a player would do
			var tour_b = find("Tour_adventure_setup")
			var sc = tour_b.get_parent() if tour_b != null else null
			while sc != null and not (sc is ScrollContainer):
				sc = sc.get_parent()
			if sc != null:
				sc.ensure_control_visible(tour_b)
			settings_step = 21
			later(10)
		21:
			check(find("TutorialButtons") != null and on_screen(find("Tour_adventure_setup")), "Settings > Tutorial has the tour and Start over")
			shot("08_settings")
			tap("Tour_adventure_setup")
			settings_step = 3
			later(40)
		3:
			check(ui.screen == "adventure_setup" and ui.page_tours().active and find("PageTour") != null, "the tour plays again from Settings")
			tap("TourSkip")
			settings_step = 4
			later(20)
		4:
			check(not ui.page_tours().active and find("PageTour") == null, "Skip tour closes it")
			ui.show_menu()
			settings_step = 5
			later(20)
		5:
			tap("Menu_settings")
			settings_step = 51
			later(30)
		51:
			tap("Section_tutorial")
			settings_step = 6
			later(30)
		6:
			check(ui.screen == "tutorials", "the Tutorial section opens the Tutorial page")
			shot("09_lessons")
			var tour = find("Tour_adventure_setup")
			check(tour != null, "the Tutorial page lists the Adventure page tour")
			# the Keywords lesson, with taps
			var buttons = Tutorial.lessons().filter(func(l): return find("Lesson_" + l["id"]) != null)
			check(buttons.size() == Tutorial.lessons().size(), "a Play button per lesson (%d)" % buttons.size())
			var scroll = find("LessonScroll")
			if scroll != null and find("Lesson_keywords") != null:
				scroll.ensure_control_visible(find("Lesson_keywords"))
			settings_step = 7
			later(10)
		7:
			tap("Lesson_keywords", "Play: Keywords")
			phase = "lesson"
			later(40)

func _lesson_tick():
	if ui.screen != "combat" or ui.tutorial == null:
		check(false, "the lesson battle is on (screen %s)" % ui.screen)
		_finish()
		return
	if ui.tutorial.finished:
		check(find("CoachPanel") != null, "the finished lesson shows its coach box")
		shot("10_lesson_done")
		_finish()
		return
	_battle_tick()

func _finish():
	print("taps %d (battle hand taps %d), engine fallbacks %d, coach steps seen %d" % [taps, battle_taps, fallbacks, steps_seen.size()])
	print("steps a fallback move passed: %s" % [fallback_steps.keys()])
	print("tutorial check: %d failures" % failures)
	quit(1 if failures > 0 else 0)
