extends RefCounted
# A page tour (content/base/tutorials.json "tours"): a short walk over a menu page. A coach box shows one step at a
# time with a gold ring (src/ui/coach_ring.gd) around the part it talks about, and Back / Next / Skip tour. A step
# may open one of the page's tabs ("tab"); the page redraws itself and calls draw() again from its show(), so the
# box and the ring come back on the new page. The page stays usable under the tour (the box is not modal).
# A finished or skipped tour is remembered in profile["tutorials"]["tour:<id>"]; new players get it once by
# themselves (wants_auto), and Settings > Gameplay or the Tutorial page play it again.
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CoachRing = preload("res://src/ui/coach_ring.gd")

var ui
var data = {}       # the tour (Tutorial.tour)
var step = 0
var active = false
var shown = 0       # how many times the box was drawn (tests read it)

func _init(main_ui):
	ui = main_ui

func id() -> String:
	return str(data.get("id", ""))

func steps() -> Array:
	return data.get("steps", [])

func current() -> Dictionary:
	var s = steps()[step] if active and step < steps().size() else {}
	# a step may carry an "upright" part (other words or target) for a phone held upright, whose one-column pages
	# leave out side panels such as the Adventure page's champion column (UI pass 13)
	if typeof(s.get("upright")) == TYPE_DICTIONARY and UITheme.upright and UITheme.phone_pages:
		s = s.duplicate()
		s.merge(s["upright"], true)
	return s

# Starts tour `tour_id` at its first step. With `open` the tour opens its page itself (Settings, Tutorial page).
func start(tour_id, open = false) -> bool:
	var t = Tutorial.tour(tour_id)
	if t == null:
		return false
	data = t
	step = 0
	active = true
	if open:
		_open_page()
	elif _on_page():
		_go()
	return true

# A brand-new player opening the page gets its tour once (never in the sandbox profile).
func wants_auto(tour_id) -> bool:
	if ui.profile == null or ui.PROFILE == "sandbox" or Tutorial.tour(tour_id) == null:
		return false
	if ui.profile.get("tutorials", {}).has(Tutorial.tour_key(tour_id)):
		return false
	return int(ui.profile.get("adventures", {}).get("started", 0)) == 0

# Called by a page at the end of its show(): draws the running tour's box on it, or starts the page's own tour
# for a new player (only in the running game: tests build pages outside the scene tree).
func on_page(screen):
	if active:
		if str(data.get("screen", "")) == screen:
			draw()
		return
	for t in Tutorial.tours():
		if str(t.get("screen", "")) == screen and ui.is_inside_tree() and wants_auto(t["id"]):
			start(t["id"])
			return

func _on_page() -> bool:
	return str(ui.screen) == str(data.get("screen", ""))

func _open_page():
	match str(data.get("screen", "")):
		"adventure_setup":
			var setup = ui.menus.adventure_setup()
			var tab = str(current().get("tab", ""))
			setup.open_home()
			if tab != "" and ui.screen == "adventure_setup" and setup.tab != tab:
				setup.set_tab(tab)
		_:
			draw()

# Shows the current step: its tab first (the page redraws and calls draw), else the box on the page as it is.
func _go():
	var tab = str(current().get("tab", ""))
	if tab != "" and str(data.get("screen", "")) == "adventure_setup" and ui.screen == "adventure_setup":
		var setup = ui.menus.adventure_setup()
		if setup.tab != tab and setup.tabs_for().any(func(x): return x[0] == tab):
			setup.set_tab(tab)
			return
	draw()

func next():
	if not active:
		return
	ui._click()
	step += 1
	if step >= steps().size():
		finish()
		return
	_go()

func back():
	if not active or step == 0:
		return
	ui._click()
	step -= 1
	_go()

# Ends the tour (Done or Skip tour) and remembers it.
func finish():
	if not data.is_empty() and ui.profile != null:
		if not ui.profile.has("tutorials"):
			ui.profile["tutorials"] = {}
		ui.profile["tutorials"][Tutorial.tour_key(id())] = true
		ui.save_profile()
	active = false
	_clear()

func _clear():
	if not is_instance_valid(ui.screen_root):
		return
	for n in ["PageTourLayer"]:
		for old in ui.screen_root.find_children(n, "", true, false):
			old.get_parent().remove_child(old)   # out at once, so the next box keeps its name
			old.queue_free()

func draw():
	if not active or not is_instance_valid(ui.screen_root):
		return
	_clear()
	var s = current()
	if s.is_empty():
		return
	shown += 1
	var phone = UITheme.phone_pages
	# a plain layer over the page (screen_root is a MarginContainer, which would stretch the box over everything)
	var layer = Control.new()
	layer.name = "PageTourLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 40
	ui.screen_root.add_child(layer)
	var panel = PanelContainer.new()
	panel.name = "PageTour"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.97), UITheme.GOLD, Color(UITheme.GOLD, 0.3), 1, 10, 12))
	var w = 380.0 if phone else 420.0
	panel.custom_minimum_size.x = w
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head = HBoxContainer.new()
	v.add_child(head)
	var t = ui._add_label(head, str(data.get("name", "Tour")).to_upper(), 13)
	UITheme.heading(t, 13, UITheme.GOLD, 3, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui._add_label(head, "%d/%d" % [step + 1, steps().size()], 12, UITheme.DIM)
	var text = ui._add_label(v, Tutorial.text_of(s, UITheme.touch, UITheme.upright and UITheme.phone_pages), 14)
	text.name = "PageTourText"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = w - 24
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	var skip = ui._add_button(foot, "Skip tour", finish)
	skip.name = "TourSkip"
	skip.flat = true
	skip.add_theme_color_override("font_color", UITheme.FAINT)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	if step > 0:
		ui._add_button(foot, "Back", back).name = "TourBack"
	var last = step >= steps().size() - 1
	var nb = UITheme.primary(ui._add_button(foot, "Done" if last else "Next", next))
	nb.name = "TourNext"
	nb.custom_minimum_size.x = 110
	layer.add_child(panel)
	_place(panel, str(s.get("target", "")))
	if ui.is_inside_tree():   # the page was just built: place the box again once its layout is done
		var target_name = str(s.get("target", ""))
		var held = weakref(panel)   # a weak hold: a lambda capturing a freed panel logs an engine error
		ui.get_tree().process_frame.connect(func():
			var p = held.get_ref()
			if p != null:
				_place(p, target_name), CONNECT_ONE_SHOT)
	var ring = CoachRing.new()
	ring.name = "PageTourRing"
	ring.names = [str(s.get("target", ""))]
	ring.search_root = ui.screen_root
	ring.calm = ui.effects_level() == "off" or UITheme.reduced_motion
	ring.z_index = -1   # under the box
	layer.add_child(ring)

# The box sits at the bottom of the page on the side away from what it talks about.
func _place(panel, target_name):
	var page = ui.screen_root.size if ui.screen_root.size.x > 0 else Vector2(1280, 800)
	var m = 24.0
	var ps = panel.get_combined_minimum_size()
	var target = CoachRing._newest(ui.screen_root, target_name) if target_name != "" else null
	var left = true
	if target != null and target.size.x > 0:
		var c = target.get_global_rect().get_center() - ui.screen_root.get_global_rect().position
		left = c.x > page.x * 0.5
	var x = m if left else page.x - ps.x - m
	panel.position = Vector2(max(m, x), max(m, page.y - ps.y - m - 64.0))
