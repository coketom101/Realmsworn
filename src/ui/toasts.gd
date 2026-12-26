extends Control
# Pop-up notices (2026-12-22, UI overhaul): what you just finished slides in at the top right (upright phones: across
# the top) and leaves by itself, on any page but a battle. Before, a finished quest only showed as a number on Home.
#  - quests and achievements ready to claim, champions unlocked and expeditions back since the last look (news(), pure);
#  - what a menu page has to say about the last press (say(): MenuScreens._header; it used to push the page down);
#  - a press opens the page it is about; in an adventure it only closes the notice (the run stays on screen);
#  - at most MOST at a time; the rest wait, and a long list ends in one "and n more". In an adventure one at a time, over
#    the road on the run bar, so no reward, stop or number is covered; a finished run's own pages list what it earned, so
#    nothing pops up over them (it is told on the next page);
# main._fade_in asks for a look after each new page (look_soon), LOOK_AFTER later so it never lands in a page's own
# redraw. The first look after a start or a profile switch only learns what is already there.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const Expeditions = preload("res://src/progression/expeditions.gd")

const MOST = 2   # (three stood over a third of an upright page)
const LOOK_AFTER = 0.55
const HOLD = 4.2
const SLIDE = 0.30
const WIDTH = 330.0
const GAP = 8.0
const MESSAGE_LINES = 6

var ui
var known = {}         # {"quests": {id: true}, "champions": {id: true}, "trips": {id: true}} at the last look
var known_for = null   # the profile it was learnt from
var waiting = []       # notices still to show
var shown = []         # Notice controls on screen, top first
var _look_serial = 0

func _init(main_ui):
	ui = main_ui
	name = "Toasts"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func attach():
	var layer = CanvasLayer.new()
	layer.name = "ToastLayer"
	layer.layer = 110   # over pages and their panels, under the keyboard's focus ring
	layer.add_child(self)
	ui.add_child(layer)
	resized.connect(_replace)

# The page behind the notices got another size (a wide tool page on an upright phone, a turned phone): back into view.
func _replace():
	for i in range(shown.size()):
		var t = shown[i]
		if t.slide != null:
			t.slide.kill()
			t.slide = null
		var w = min(WIDTH, size.x - 24.0)
		t.size = Vector2(w, t.height_for(w))
		t.position = _spot(i)
		t.modulate.a = 1.0

# ---------- what is new ----------
# The entries of `now` that `before` did not have (pure).
static func news(before: Dictionary, now: Array) -> Array:
	return now.filter(func(id): return not before.has(id))

# The list cut to `most` notices: when there are more, the last one stands for the rest (pure).
static func trimmed(list: Array, most: int) -> Array:
	if list.size() <= most:
		return list
	var out = list.slice(0, most - 1)
	out.append({"kind": "more", "title": "AND %d MORE" % (list.size() - most + 1), "line": "Ready to claim on the Quests page", "go": "quests", "icon": "star"})
	return out

func _run_over() -> bool:
	return ui.screen == "adventure" and ui.run != null and ui.run.is_over()

func look_soon():
	if not is_inside_tree():
		return
	for t in shown.duplicate():   # what one page had to say does not follow you to another
		if t.kind == "message" and t.said_on != ui.screen:
			close(t)
	_look_serial += 1
	var mine = _look_serial
	get_tree().create_timer(LOOK_AFTER).timeout.connect(func():
		if is_instance_valid(self) and mine == _look_serial:
			look())

# Compares what can be claimed now with the last look and queues a notice for each new thing. Returns the notices.
func look() -> Array:
	if ui.screen == "combat" or _run_over() or ui.goals == null or ui.progression == null or ui.profile == null:
		return []
	var quests = ui.goals.claimable()
	var champs = ui.progression.new_champions()
	var back = Expeditions.waiting(ui.profile, ui.local_now()).map(func(a): return int(a["mission"]["id"]))
	var first = not is_same(known_for, ui.profile)
	var out = []
	if not first:
		if ui.screen != "quests":   # (that page shows them itself)
			for id in news(known["quests"], quests):
				out.append(quest_notice(id))
		for id in news(known["champions"], champs):
			out.append({"kind": "champion", "title": "CHAMPION UNLOCKED", "line": str(ui.db.champions.get(id, {}).get("name", id)), "go": "champion", "id": id, "icon": "star"})
	if ui.screen != "expeditions" and (first or not news(known["trips"], back).is_empty()) and not back.is_empty():   # (told at a start too)
		out.append({"kind": "expedition", "title": "BACK FROM AN EXPEDITION", "line": "%d waiting with a story" % back.size(), "go": "expeditions", "icon": "star"})
	known_for = ui.profile
	known = {"quests": _set_of(quests), "champions": _set_of(champs), "trips": _set_of(back)}
	out = trimmed(out, MOST)
	for n in out:
		waiting.append(n)
	_next()
	return out

# A page's own message ("Claimed Skirmisher.", "Not enough stardust.") as a notice; false outside the running game,
# where the page writes it under its title. It wraps, and a long one stays longer.
func say(text: String) -> bool:
	if not is_inside_tree() or text == "":
		return false
	for t in shown.duplicate():
		if t.kind == "message":   # the newest message takes the place of the last one
			shown.erase(t)
			t.queue_free()
	_show({"kind": "message", "title": "", "line": text, "icon": "", "hold": HOLD + text.length() * 0.03})
	return true

static func _set_of(list) -> Dictionary:
	var d = {}
	for x in list:
		d[x] = true
	return d

func quest_notice(id) -> Dictionary:
	var q = ui.goals.quest(id)
	var ach = str(q.get("period", "")) == "achievement"
	return {"kind": "achievement" if ach else "quest", "title": "ACHIEVEMENT" if ach else "QUEST COMPLETE", "line": str(q.get("name", id)),
		"go": "achievements" if ach else "quests", "icon": "star" if ach else "coin"}

# ---------- on screen ----------
func _next():
	if not is_inside_tree():
		return
	while not waiting.is_empty() and shown.size() < (1 if ui.screen == "adventure" else MOST):
		_show(waiting.pop_front())

func _show(n):
	var t = Notice.new()
	t.name = "Toast"
	t.said_on = ui.screen
	t.setup(n)
	add_child(t)
	shown.append(t)
	t.pressed.connect(_pressed.bind(t, n))
	var w = min(WIDTH, size.x - 24.0)
	t.size = Vector2(w, t.height_for(w))
	t.left = float(n.get("hold", HOLD))
	if ui.screen == "adventure" and is_inside_tree():   # a page that was only just built has no places yet: wait until it is laid out
		t.visible = false
		for i in range(2):
			await get_tree().process_frame
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			return
		t.visible = true
	_slide_in(t)

func _slide_in(t):
	var to = _spot(max(0, shown.find(t)))
	t.position = to
	ui.sfx("rise")
	if not UITheme.reduced_motion:
		t.position = to + (Vector2(0, -40) if UITheme.upright or ui.screen == "adventure" else Vector2(60, 0))
		t.modulate.a = 0.0
		var tw = t.create_tween().set_parallel(true)
		t.slide = tw
		tw.tween_property(t, "position", to, SLIDE).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "modulate:a", 1.0, SLIDE * 0.7)

func _spot(i) -> Vector2:
	var m = ui.edge_margins
	var w = min(WIDTH, size.x - 24.0)
	if ui.screen == "adventure":
		return Vector2(clampf(_road_middle() - w / 2.0, 12.0, size.x - w - 12.0), _road_top())
	var x = (size.x - w) / 2.0 if UITheme.upright else size.x - w - max(14.0, m[2])
	var y = max(10.0, m[1]) + (74.0 if not UITheme.upright else 84.0)   # under the title bar
	if UITheme.upright and ui.screen == "menu":   # clear of the currencies and of your champion's face
		y = size.y * 0.4
	for k in range(i):
		y += shown[k].size.y + GAP
	return Vector2(x, y)

# Over the road on the run bar: a notice there covers neither your Nexus and gold nor a stop or a reward.
func _road_middle() -> float:
	var road = ui.run_road
	return road.get_global_rect().get_center().x if is_instance_valid(road) and road.is_inside_tree() else size.x / 2.0

func _road_top() -> float:
	var road = ui.run_road
	return road.get_global_rect().position.y if is_instance_valid(road) and road.is_inside_tree() and road.size.y > 0.0 else max(12.0, ui.edge_margins[1] - 2.0)

func _pressed(t, n):
	close(t)
	if ui.screen == "adventure" or ui.menus == null:
		return   # a press must not throw you out of a run
	ui._click()
	match str(n.get("go", "")):
		"champion": ui.menus.show_champions(n["id"])
		"achievements":
			ui.menus.quests_section = "achievements"
			ui.menus.show_quests()
		"expeditions": ui.menus.show_expeditions()
		"quests":
			ui.menus.quests_section = "quests"
			ui.menus.show_quests()

func close(t):
	if not shown.has(t):
		return
	shown.erase(t)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_process(false)
	if UITheme.reduced_motion or not t.is_inside_tree():
		t.queue_free()
	else:
		var tw = t.create_tween()
		tw.tween_property(t, "modulate:a", 0.0, 0.2)
		tw.tween_callback(t.queue_free)
	for i in range(shown.size()):   # the ones below move up
		var to = _spot(i)
		if UITheme.reduced_motion or not is_inside_tree():
			shown[i].position = to
		else:
			shown[i].create_tween().tween_property(shown[i], "position", to, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_next()

# A battle has the whole screen: notices still up are put away.
func clear():
	waiting.clear()
	for t in shown.duplicate():
		shown.erase(t)
		t.queue_free()

class Notice extends Button:
	var left = 0.0      # seconds it still stays; waits while the pointer is on it
	var slide = null    # the tween it comes in with
	var kind = ""
	var said_on = ""    # the screen it came up on
	var title = ""
	var line = ""
	func setup(n):
		kind = str(n["kind"])
		title = str(n["title"])
		line = str(n["line"])
		set_meta("compact", true)
		set_meta("no_key_focus", true)
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(0, 62)
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			var s = UITheme.box(Color(0.045, 0.058, 0.14, 0.97) if st != "hover" else Color(0.09, 0.11, 0.24, 0.98), UITheme.HAIR_BRIGHT, 1, 10)
			s.shadow_color = Color(0, 0, 0, 0.5)
			s.shadow_size = 14
			add_theme_stylebox_override(st, s)
		var pictured = str(n.get("icon", "star")) != ""
		if pictured:
			var icon = StatIcon.make(str(n.get("icon", "star")), 26)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(icon)
			icon.position = Vector2(20, 18)
			icon.size = Vector2(26, 26)
		var v = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 60 if pictured else 20
		v.offset_right = -14
		for part in [[title, 13, UITheme.GOLD, true], [line, 15, UITheme.TEXT, false]]:
			if part[0] == "":
				continue
			var l = Label.new()
			l.text = part[0]
			if kind == "message":
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.max_lines_visible = MESSAGE_LINES
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.clip_text = kind != "message"   # (a wrapping label that clips asks for no height: its words never showed)
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.add_theme_font_size_override("font_size", part[1])
			l.add_theme_color_override("font_color", part[2])
			var f = UITheme.ui_font(600, 2) if part[3] else null
			if f != null:
				l.add_theme_font_override("font", f)
			v.add_child(l)
	# A message is as tall as its words need at this width; the others keep one height.
	func height_for(w: float) -> float:
		if kind != "message":
			return custom_minimum_size.y
		var f = get_theme_font("font", "Label")
		var h = f.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, w - 40.0, 15, MESSAGE_LINES).y
		return max(48.0, h + 26.0)
	func _process(delta):
		if left <= 0.0 or is_hovered():
			return
		left -= delta
		if left <= 0.0:
			get_parent().close(self)
	func _draw():
		draw_rect(Rect2(1, 10, 3, size.y - 20), UITheme.GOLD)
