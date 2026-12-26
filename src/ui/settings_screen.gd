extends RefCounted
# The Settings screen, in tabs: Gameplay, Display, Sound, Accessibility, Controls (keys and touch), Updates and
# Saves (moving progress between devices, src/ui/saves_tab.gd).
# Values, defaults and checks live in settings_model.gd; main.apply_settings() applies them. Every change is
# saved in the profile straight away. menus.show_settings() opens this; menus.set_setting() changes one value.
# Short pages (Thomas, 2026-12-25): a tab shows its everyday settings (SettingsModel.EVERYDAY); everything else waits
# under the ADVANCED bar at its end (_advanced), which stays open until it is closed or the game is.
const UITheme = preload("res://src/ui/ui_theme.gd")
const KeyBindings = preload("res://src/ui/key_bindings.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const GraphicsEngine = preload("res://src/ui/graphics_engine.gd")

const TABS = [["gameplay", "Gameplay"], ["power", "Power"], ["display", "Display"], ["sound", "Sound"], ["accessibility", "Accessibility"], ["controls", "Controls"], ["updates", "Updates"], ["saves", "Saves"]]
const SPEEDS = {"slow": "Slow", "normal": "Normal", "fast": "Fast"}
const AI_LEVELS = {"easy": "Easy", "normal": "Normal", "hard": "Hard"}
const PACES = {"instant": "Instant", "fast": "Fast", "normal": "Normal", "slow": "Slow"}
const COLOUR_HINTS = {
	"standard": "Green for gains and playable cards, red for losses.",
	"red_green": "For red-green colour blindness (deuteranopia, protanopia): blue for gains, orange for losses.",
	"blue_yellow": "For blue-yellow colour blindness (tritanopia): cyan for gains, pink-red for losses.",
	"high_contrast": "The brightest colours for keywords, gains, losses and highlights.",
}

var ui
var menus
var tab = "gameplay"
var scroll_y = {}   # tab -> scroll position, kept while the screen is rebuilt after each change
var scroll = null   # the open tab's ScrollContainer (tests read it)
var advanced_open = {}   # tab -> true while its ADVANCED part is open
var to_advanced = false   # the next drawing brings the ADVANCED bar to the top (it was just opened)
var saves = null    # the Saves tab (src/ui/saves_tab.gd: export/import between devices), made on first use

func _init(menu_screens):
	menus = menu_screens
	ui = menu_screens.ui

func settings() -> Dictionary:
	if typeof(ui.profile.get("settings")) != TYPE_DICTIONARY:
		ui.profile["settings"] = {}
	return ui.profile["settings"]

func saves_tab():
	if saves == null:
		saves = load("res://src/ui/saves_tab.gd").new(self)
	return saves

func val(key) -> Variant:
	return SettingsModel.value(settings(), key)

func show():
	ui.screen = "settings"
	var page = menus.hub_page("Settings", "settings", tab)
	# Restore defaults goes at the end of the section's settings (upright phones: under the section strip)
	var reset_at_end = not menus.upright_pages()
	if tab != "saves" and not reset_at_end:
		_reset_button(menus.hub_foot)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var keep = scroll_y.get(tab, 0.0)
	var which = tab
	scroll.get_v_scroll_bar().value_changed.connect(func(y): scroll_y[which] = y)
	if to_advanced:
		_scroll_to_advanced.call_deferred(weakref(scroll))
	else:
		_restore_scroll.call_deferred(weakref(scroll), keep)
	to_advanced = false
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	match tab:
		"display":
			_display(v)
		"sound":
			_sound(v)
		"accessibility":
			_accessibility(v)
		"controls":
			_controls(v)
		"updates":
			_updates(v)
		"saves":
			saves_tab().build(v)
		"power":
			_power_tab(v)
		_:
			_gameplay(v)
	_arrange_rows(v)
	_group_sections(v)
	if tab != "saves" and reset_at_end:
		var foot = HBoxContainer.new()
		foot.alignment = BoxContainer.ALIGNMENT_END
		v.add_child(foot)
		_reset_button(foot)
	ui.render_count += 1

func _reset_button(parent):
	var reset = ui._add_button(parent, "Restore defaults", reset_tab)
	reset.name = "RestoreDefaults"
	reset.set_meta("chip", true)
	reset.tooltip_text = "Put this section's settings (Advanced ones too) back to how the game starts"

# Columns of the 360 px choice cards (reward profiles) that fit beside the section list (inside a section panel).
func card_columns() -> int:
	return clamp(int((menus.page_w() - 24.0 - 2.0 * _panel_pad() + 12.0) / (360.0 + 12.0)), 1, 3)

# A section heading (LAYOUT, WINDOW ...): the rows after it, up to the next one, sit in a panel of their own.
func _section(v, text):
	var l = UITheme.caption(ui._add_label(v, text, 13))
	l.set_meta("settings_section", true)
	return l

static func _panel_pad() -> float:
	return 10.0 if _upright() else 18.0

# UI pass 23: each section's rows go on a soft framed panel (the tabs read as one long grey list before), so the
# eye finds LAYOUT, WINDOW, PERFORMANCE ... as blocks. Rows keep their names and order; only their parent changes.
func _group_sections(v):
	var box = null
	for c in v.get_children():
		if c.has_meta("settings_break"):
			box = null
		if c.has_meta("settings_section"):
			var panel = PanelContainer.new()
			panel.name = "SettingsGroup_" + str(c.text).validate_node_name().replace(" ", "")
			var sb = UITheme.glass(false, 12)
			sb.set_content_margin_all(_panel_pad())
			sb.content_margin_top = _panel_pad() - 4.0
			panel.add_theme_stylebox_override("panel", sb)
			v.add_child(panel)
			v.move_child(panel, c.get_index())
			box = VBoxContainer.new()
			box.add_theme_constant_override("separation", 10)
			panel.add_child(box)
		if box != null:
			if c.has_meta("setting_row") and box.get_child_count() > 1:
				var line = ColorRect.new()   # a thin line between two settings
				line.color = Color(1, 1, 1, 0.07)
				line.custom_minimum_size.y = 1
				line.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(line)
			c.reparent(box, false)

# How a setting stands on its panel (design overhaul part 5): its name with the explanation under it on the left, what
# you press at the right end of the row. An upright phone puts chips and sliders between the name and the explanation.
func _arrange_rows(v):
	var row = null
	for c in v.get_children():
		if c.has_meta("hint") and row != null:
			v.remove_child(c)
			_words_of(row).add_child(c)
			continue
		row = c if c.has_meta("setting_row") and c.get_child(0) is Label else null
		if row != null:
			_arrange_row(row)

func _words_of(row) -> VBoxContainer:
	return row.get_child(0)

func _arrange_row(row):
	var label = row.get_child(0)
	var words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)
	row.move_child(words, 0)
	label.reparent(words, false)
	label.custom_minimum_size.x = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f = UITheme.ui_font(600, 0)
	if f != null:
		label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", UITheme.fs(15))
	var controls = row.get_children().slice(1)
	var below = null   # (upright: the row of what you press)
	if _upright() and not controls.any(func(c): return c is CheckBox):
		below = HBoxContainer.new()
		below.add_theme_constant_override("separation", 10)
		words.add_theme_constant_override("separation", 8)
		words.add_child(below)
	for c in controls:
		if c.has_meta("hint"):
			c.reparent(words, false)
		elif below != null:
			c.reparent(below, false)
		elif c is HFlowContainer:
			c.alignment = FlowContainer.ALIGNMENT_END
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.size_flags_stretch_ratio = 1.15
		else:
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER

static func _restore_scroll(ref, y):
	var s = ref.get_ref()
	if s != null:
		s.scroll_vertical = int(y)

# Opening ADVANCED at the foot of a page would show nothing new on a phone: its bar moves to the top.
static func _scroll_to_advanced(ref):
	var s = ref.get_ref()
	var bar = s.find_child("Advanced", true, false) if s != null else null
	if bar != null and s.is_inside_tree():
		await s.get_tree().process_frame   # (the rows need their places first)
		if is_instance_valid(s) and is_instance_valid(bar):
			s.scroll_vertical = int(bar.position.y)

func set_tab(id):
	tab = id
	ui.key_capture = ""
	show()

func reset_tab():
	var n = SettingsModel.reset_tab(settings(), tab)
	ui.key_capture = ""
	ui.message = "Defaults restored." if n > 0 else "Already at the defaults."
	ui.save_profile()
	ui.apply_settings()
	show()
	ui.message = ""

# Opens a tab with its ADVANCED part showing (links to a setting that waits there).
func open_advanced(id):
	advanced_open[id] = true
	to_advanced = true
	set_tab(id)

# ---------- building blocks ----------
# The ADVANCED bar: what waits behind it and how many of those settings the player has changed, so a setting that is
# out of sight is not out of mind. Returns true while it is open; the caller then adds the settings under it.
const ADVANCED_H = 72.0
func _advanced(v, words, changed: int) -> bool:
	var open = bool(advanced_open.get(tab, false))
	var which = tab
	var b = Button.new()
	b.name = "Advanced"
	UITheme.chip(b, false)
	b.set_meta("settings_break", true)
	b.tooltip_text = "Hide these settings" if open else "Show these settings"
	b.custom_minimum_size = Vector2(0, ADVANCED_H if not _upright() else ADVANCED_H + 24.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func():
		advanced_open[which] = not open
		to_advanced = not open
		menus.show_settings())
	v.add_child(b)
	var face = MarginContainer.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.add_theme_constant_override("margin_left", 16)
	face.add_theme_constant_override("margin_right", 16)
	b.add_child(face)
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	face.add_child(col)
	var top = HBoxContainer.new()
	col.add_child(top)
	var title = ui._add_label(top, ("▾  " if open else "▸  ") + "ADVANCED", 15)
	UITheme.heading(title, 15, UITheme.GOLD if open else UITheme.TEXT, 2, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if changed > 0:
		var tag = ui._add_label(top, "%d changed" % changed, 12, UITheme.GOLD)
		tag.name = "AdvancedChanged"
	var line = ui._add_label(col, words, 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for c in [face, col, top] + top.get_children() + [line]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return open

func _row(v, label):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.set_meta("setting_row", true)
	v.add_child(row)
	var l = ui._add_label(row, label, 14)
	l.custom_minimum_size.x = 240
	if UITheme.upright and UITheme.phone_pages:   # (upright, 600 wide: a narrower label that wraps)
		l.custom_minimum_size.x = 140
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return row

# The upright phone layout (600 wide) is showing.
static func _upright() -> bool:
	return UITheme.upright and UITheme.phone_pages

# A row of buttons after a row label that wraps under it on an upright phone (600 wide).
func _button_row(v, label):
	var row = _row(v, label)
	if not _upright():
		return row
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(flow)
	return flow

# A setting's explanation. Long ones show their first sentence and a gold "More" that opens the rest in place
# (UI pass 4, 2026-12-11: the Gameplay tab read as a wall of grey paragraphs); a tap on it closes it again.
const HINT_SHORT = 110
func _hint(parent, text):
	var short = hint_short(text)
	if short == text:
		var l = ui._add_label(parent, text, 12, UITheme.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.set_meta("hint", true)
		return l
	var r = RichTextLabel.new()
	r.name = "Hint"
	r.set_meta("hint", true)
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # (level with its switch)
	r.custom_minimum_size.x = 120
	r.add_theme_font_size_override("normal_font_size", UITheme.fs(12))
	r.add_theme_color_override("default_color", UITheme.DIM)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	r.tooltip_text = text
	r.set_meta("full", text)
	var more = "  [color=#%s]More[/color]" % UITheme.CAPTION.to_html(false)
	var less = "  [color=#%s]Less[/color]" % UITheme.CAPTION.to_html(false)
	r.text = short + more
	r.focus_mode = Control.FOCUS_ALL   # Enter opens it too (KeyNav draws the focus ring)
	r.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	r.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed) or ev.is_action_pressed("ui_accept"):
			r.text = (text + less) if r.text.begins_with(short + more) else (short + more))
	parent.add_child(r)
	return r

# The first sentence of a long explanation ("" never; the text itself when it is short or one sentence).
static func hint_short(text: String) -> String:
	if text.length() <= HINT_SHORT:
		return text
	var at = text.find(". ")
	if at < 12 or at >= text.length() - 3:
		return text
	return text.substr(0, at + 1)

# A row of chips, one per choice; `choices` is [[value, label], ...] or {value: label}.
func _choices(v, label, key, choices, current = null):
	var row = _row(v, label)
	row.set_meta("setting", key)   # (tests look rows up by their setting)
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(flow)
	var now = val(key) if current == null else current
	var list = choices if typeof(choices) == TYPE_ARRAY else choices.keys().map(func(k): return [k, choices[k]])
	for c in list:
		UITheme.chip(ui._add_button(flow, c[1], menus.set_setting.bind(key, c[0])), str(now) == str(c[0]))
	return row

# Settings > Display "Graphics engine": kept in user://graphics.cfg (src/ui/graphics_engine.gd), not the profile,
# because Godot picks the renderer before the game starts; it applies on the next start.
func _graphics_engine(v):
	var row = _row(v, "Graphics engine")
	row.name = "GraphicsEngineRow"
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(flow)
	var now = GraphicsEngine.chosen()
	for c in GraphicsEngine.CHOICES:
		var b = ui._add_button(flow, c[1], func():
			GraphicsEngine.choose(c[0])
			menus.show_settings())
		b.name = "GraphicsEngine_" + c[0]
		UITheme.chip(b, now == c[0])
	_hint(v, GraphicsEngine.note(now, GraphicsEngine.running()))

# A check box that looks like a switch.
static func _switch() -> CheckBox:
	var cb = CheckBox.new()
	cb.add_theme_icon_override("checked", UITheme.switch_icon(true, true))
	cb.add_theme_icon_override("unchecked", UITheme.switch_icon(false, true))
	return cb

func _toggle(v, key, label, hint, inverted = false):
	var row = _row(v, label)
	row.set_meta("setting", key)
	var cb = _switch()
	cb.button_pressed = bool(val(key)) != inverted
	cb.toggled.connect(func(on): menus.set_setting(key, on != inverted))
	row.add_child(cb)
	if hint != "":
		_hint(row, hint)
	return cb

func _slider(v, key, label, test_sound = ""):
	var row = _row(v, label)
	row.set_meta("setting", key)
	row.add_theme_constant_override("separation", 10)
	var slider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = int(val(key))
	slider.custom_minimum_size = Vector2(280, 36 if UITheme.touch else 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown = ui._add_label(row, "%d" % int(slider.value) if slider.value > 0 else "Off", 13, UITheme.DIM)
	slider.value_changed.connect(func(x):
		settings()[key] = int(x)
		shown.text = "%d" % int(x) if x > 0 else "Off"
		ui.save_profile()
		ui.apply_settings())
	if test_sound != "":
		slider.drag_ended.connect(func(_c): ui.sound.play(test_sound))
	return slider

# A preset button's face (UI pass 40): a coloured edge, the name as a heading and CHOSEN on the one in use, the
# description under it, in dark letters on the chosen one's solid gold (the plain two-line button text read like a form field).
const PRESET_H = 104.0
const PRESET_TONES = [Color("#6fa8ff"), Color("#e8c26a"), Color("#ff9a4d"), Color("#c38bff")]

func _preset_face(pb, pre, on, index):
	var face = MarginContainer.new()
	face.name = "PresetFace"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		face.add_theme_constant_override("margin_" + side, 16 if side == "left" else 10)
	pb.add_child(face)
	var edge = ColorRect.new()
	edge.name = "PresetEdge"
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.color = Color(PRESET_TONES[index % PRESET_TONES.size()], 1.0 if on else 0.55)
	edge.anchor_bottom = 1.0
	edge.offset_left = 2
	edge.offset_right = 6
	edge.offset_top = 10
	edge.offset_bottom = -10
	pb.add_child(edge)
	var col = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	face.add_child(col)
	var top = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var name = ui._add_label(top, str(pre.get("name", pre["id"])).to_upper(), 15)
	UITheme.heading(name, 15, UITheme.INK if on else UITheme.TEXT, 2, 700)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:
		var tag = ui._add_label(top, "✓ CHOSEN", 11)
		UITheme.heading(tag, 11, UITheme.INK, 1, 800)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words = ui._add_label(col, str(pre.get("description", "")), 13, UITheme.INK if on else UITheme.DIM)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE

# Power dials (src/engine/power_dials.gd): presets, then one row per dial. A battle in progress keeps its numbers.
func _power_section(v):
	var st = settings()
	var now = PowerDials.choice(ui.db, st)
	_section(v, "POWER")
	_hint(v, "How strong each part of the game is. Balanced: fair fights that last several rounds, so you have to attack and plan to win (pays 25% more XP and gold). Power Fantasy: the game as it has always played. Change it any time; it applies from the next battle.")
	var grid = GridContainer.new()
	grid.name = "PowerPresets"
	grid.columns = 2 if not _upright() else 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for pre in PowerDials.presets(ui.db):
		var on = now["preset"] == pre["id"]
		var pb = Button.new()
		pb.name = "Preset_" + str(pre["id"]).get_slice(":", 1)
		pb.toggle_mode = true
		pb.button_pressed = on
		UITheme.chip(pb, on)
		pb.tooltip_text = "%s: %s" % [pre.get("name", pre["id"]), pre.get("description", "")]
		pb.custom_minimum_size = Vector2(360, PRESET_H) if not _upright() else Vector2(0, PRESET_H)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_preset_face(pb, pre, on, grid.get_child_count())
		pb.pressed.connect(func():
			PowerDials.set_preset(settings(), pre["id"])
			_save_power())
		grid.add_child(pb)
	if now["preset"] == PowerDials.CUSTOM:
		_hint(v, "Custom: your own mix of the dials under Advanced.")
	if now["preset"] == PowerDials.CLASSIC:
		_power_classic(v)

# The dials one by one, their numbers and the difficulty tiers (under ADVANCED).
func _power_dials(v):
	var now = PowerDials.choice(ui.db, settings())
	if now["preset"] == PowerDials.CLASSIC:
		return
	_section(v, "DIALS")
	_hint(v, "Set each part of the game by itself. Changing one turns your choice into Custom.")
	for d in PowerDials.dials(ui.db):
		var row = _row(v, str(d.get("name", d["id"])))
		row.name = "Dial_" + str(d["id"]).get_slice(":", 1)
		row.tooltip_text = str(d.get("description", ""))
		# what the dial moves, in plain words under its name (UI review 2026-12-11: the step names alone, Mortal ...
		# Myth, said nothing about what changes)
		var what = ui._add_label(row, str(d.get("description", "")), 12, UITheme.FAINT)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.set_meta("hint", true)
		var flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(flow)
		var picked = str(now["steps"].get(d["id"], ""))
		for stp in PowerDials.steps(d):
			var b = ui._add_button(flow, str(stp.get("name", stp["id"])), func():
				PowerDials.set_dial(ui.db, settings(), d["id"], stp["id"])
				_save_power())
			b.name = "Step_" + str(stp["id"])
			b.tooltip_text = str(stp.get("description", ""))
			UITheme.chip(b, picked == str(stp["id"]))
	_power_advanced(v)
	_power_tiers(v)

# Exact numbers (phase 4): every number behind each dial, set by hand. Changing one makes the choice Custom.
func _power_advanced(v):
	var open = bool(ui.get_meta("power_advanced_open", false))
	var tb = ui._add_button(v, ("▾ " if open else "▸ ") + "EXACT NUMBERS", func():
		ui.set_meta("power_advanced_open", not bool(ui.get_meta("power_advanced_open", false)))
		menus.show_settings())
	tb.name = "PowerAdvanced"
	UITheme.chip(tb, open)
	if not open:
		return
	_hint(v, "Set any number behind a dial yourself (x1 = as printed). Changing one turns your choice into Custom.")
	var st = settings()
	for d in PowerDials.dials(ui.db):
		UITheme.caption(ui._add_label(v, str(d.get("name", d["id"])).to_upper(), 12))
		for pair in PowerDials.dial_numbers(ui.db, st, d):
			var info = PowerDials.NUMBER_INFO[pair[0]]
			var did = d["id"]
			var key = pair[0]
			_stepper(v, "Num_%s_%s" % [str(did).get_slice(":", 1), key], str(info[0]), pair[1], float(info[3]), func(nv):
				PowerDials.set_number(ui.db, settings(), did, key, nv)
				_save_power())
		var did2 = d["id"]
		if PowerDials.choice(ui.db, st).get("overrides", {}).has(did2):
			ui._add_button(v, "Reset " + str(d.get("name", "")), func():
				PowerDials.reset_numbers(settings(), did2)
				_save_power()).name = "Reset_" + str(did2).get_slice(":", 1)

# Difficulty tiers (phase 4, Thomas: multipliers for health, starting mana, keywords, power and extras per difficulty).
func _power_tiers(v):
	var tiers = PowerDials.tiers(ui.db)
	if tiers.is_empty():
		return
	var open = bool(ui.get_meta("power_tiers_open", false))
	var tb = ui._add_button(v, ("▾ " if open else "▸ ") + "DIFFICULTY TIERS", func():
		ui.set_meta("power_tiers_open", not bool(ui.get_meta("power_tiers_open", false)))
		menus.show_settings())
	tb.name = "PowerTiers"
	UITheme.chip(tb, open)
	if not open:
		return
	_hint(v, "Extra numbers for adventures of one difficulty, on top of the dials and any preset. For example: Nightmares 9-10 with enemy Nexus x1.5 and +1 enemy starting mana.")
	var st = settings()
	var now = str(ui.get_meta("power_tier", tiers[0]["id"]))
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	v.add_child(flow)
	for t in tiers:
		var tid = str(t["id"])
		var set_here = st.get("power_tiers", {}).has(tid)
		var b = ui._add_button(flow, str(t.get("name", tid)) + (" •" if set_here else ""), func():
			ui.set_meta("power_tier", tid)
			menus.show_settings())
		b.name = "Tier_" + tid
		UITheme.chip(b, tid == now)
	for pair in PowerDials.tier_numbers(st, now):
		var info = PowerDials.TIER_INFO[pair[0]]
		var key = pair[0]
		_stepper(v, "TierNum_" + key, str(info[0]), pair[1], float(info[3]), func(nv):
			PowerDials.set_tier_number(settings(), now, key, nv)
			_save_power(), int(info[3]) == info[3] and float(info[3]) >= 1.0)

# A number with - and + buttons. whole: show it as a whole number (+1) rather than a multiplier (x1.20).
func _stepper(v, node_name, label, value, step, on_change, whole = false):
	var row = _row(v, label)
	row.name = node_name
	var minus = ui._add_button(row, "−", func(): on_change.call(value - step))
	minus.name = "Minus"
	minus.custom_minimum_size.x = 56
	var shown = ui._add_label(row, ("+%d" % int(value)) if whole else ("x%.2f" % value), 14)
	shown.name = "Value"
	shown.custom_minimum_size.x = 64
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus = ui._add_button(row, "+", func(): on_change.call(value + step))
	plus.name = "Plus"
	plus.custom_minimum_size.x = 56
	return row

# The settings from before the dials (an old save that chose Normal, or another enemy strength): kept as they were
# until a preset is picked.
func _power_classic(v):
	_hint(v, "Classic: your Power Fantasy level and enemy strength from before the dials. Pick a preset above to use the dials.")
	var pf_now = ui.power_fantasy()
	var levels = []
	for id in PowerFantasy.ordered(ui.db):
		levels.append([id, str(ui.db.power_levels[id].get("name", id))])
	_choices(v, "Power level", "power_fantasy", levels, pf_now)
	_choices(v, "Enemy cards", "enemy_strength", SettingsModel.CHOICES["enemy_strength"])

func _save_power():
	ui.save_profile()
	menus.show_settings()

# ---------- tabs ----------
# The Power tab (UI review 2026-12-11: split from Gameplay, which held power, rewards, battles and the tutorial on
# one long page): how strong each part of the game is, how power offers lean and how adventures pay.
func _power_tab(v):
	_power_section(v)
	_section(v, "REWARD PROFILE")
	_hint(v, "How much adventures pay out in fragments, crystals, gemstones and stardust. Make your own in the studio's Rewards tab.")
	var grid = GridContainer.new()
	grid.columns = card_columns()
	if grid.columns == 3 and ui.db.economy.size() % 3 == 1:   # (four cards: two and two, not three and a lonely one)
		grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	var current = ui.progression.economy().get("id", "")
	var ids = ui.db.economy.keys()
	ids.sort()
	for id in ids:
		var eco = ui.db.economy[id]
		var b = Button.new()
		b.toggle_mode = true
		b.button_pressed = id == current
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s" % [eco.get("name", id), menus.economy_summary(eco)]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.chip(b, id == current)
		b.custom_minimum_size = Vector2(360, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(menus.set_economy.bind(id))
		grid.add_child(b)
	if not _advanced(v, "Each power dial by itself, exact numbers, difficulty tiers and power offers.", SettingsModel.advanced_changed(settings(), "power")):
		return
	_power_dials(v)
	_section(v, "POWER OFFERS")
	_hint(v, "How often adventure power offers lean towards your champion. Balanced: the first power fits your champion's own plan half the time, the second fits its style half the time, the third is anyone's. More focused leans most of the time; More random rarely.")
	_choices(v, "Power offers", "power_offers", SettingsModel.CHOICES["power_offers"])

func _gameplay(v):
	var st = settings()
	_section(v, "BATTLES")
	_choices(v, "Enemy AI", "ai_difficulty", AI_LEVELS, st.get("ai_difficulty", PowerFantasy.DEFAULT_AI))
	_hint(v, "Easy sometimes misses plays and blocks. Hard tries its best moves ahead before it acts. Some battles set their own level.")
	_choices(v, "Battle speed", "battle_speed", SettingsModel.CHOICES["battle_speed"], SettingsModel.value(st, "battle_speed"))
	_hint(v, "Speeds up every battle animation and the pause between enemy moves (also on the 1x button in battle). Reduce motion and Battle effects still decide what plays.")
	_switches(v, true)
	_section(v, "GIRLFRIEND MODE ♥")
	_toggle(v, "girlfriend_mode", "Girlfriend mode", "A cosy way to play. Posy cheers you on in battle and gives hints when you are stuck (tap her any time). Your Nexus survives one killing blow per adventure battle, shops are half price, battles pay double gold, healers heal more, runs pay double XP, playable cards glow pink, beaten enemies pop into hearts and battles play softer music. Silly achievements included.").name = "GirlfriendMode"
	if _advanced(v, "Enemy turns, replays, the answer window, the map, and switches for everything that can turn up on a road.", SettingsModel.advanced_changed(st, "gameplay")):
		_gameplay_more(v)

func _gameplay_more(v):
	var st = settings()
	_section(v, "BATTLE DETAILS")
	_choices(v, "Enemy turns", "enemy_pace", PACES, st.get("enemy_pace", "normal"))
	_hint(v, "How long each enemy move stays on screen before the next one. Instant shows them with no pause.")
	_choices(v, "Battle effects", "effects", [["full", "Full"], ["reduced", "Reduced"], ["off", "Off"]], st.get("effects", "full"))
	_choices(v, "Replay speed", "speed", SPEEDS, st.get("speed", "normal"))
	_hint(v, "How fast the Sandbox's Replay button plays a battle's moves back.")
	_choices(v, "Answer window", "answer_window", SettingsModel.CHOICES["answer_window"], SettingsModel.value(st, "answer_window"))
	_hint(v, "When the enemy casts a spell, attacks or blocks, the battle waits for your answer. When I can answer: it waits while you hold a card that can answer, and otherwise shows the enemy's spell for a moment before it lands. Always wait for me: it waits every time, until you press the dial. Don't wait: Auto pass lets spells you can't answer land at once.")
	_choices(v, "Instant replay", "instant_replay", SettingsModel.CHOICES["instant_replay"], SettingsModel.value(st, "instant_replay"))
	_hint(v, "After a win, the best moment of the battle plays again in slow motion. Great moments: by itself after a really good one, and any tap or key skips it. Only when I ask: with WATCH AGAIN on the victory screen.")
	_switches(v, false)

# The on/off settings of the Gameplay tab: the everyday ones, or the rest (under ADVANCED). A new switch lands under
# ADVANCED unless SettingsModel.EVERYDAY names it.
func _switches(v, everyday: bool):
	var st = settings()
	for opt in [["auto_pass", "Auto pass", "Pass for me when I can't play a card or attack (blocking is always mine to choose)."],
			["auto_continue", "Go on after a win", "After you win an adventure battle, carry on to the rewards and the map by itself once the victory has shown."],
			["lane_text", "Rules text on fighting units", "Attacking and blocking units show their full art; with this on, a short rules text is laid over the picture too. Hovering (or a long press) always shows the whole card."],
			["stop_preview", "Battle details before going in", "Tapping a battle stop on the adventure map first shows who waits there, with a button to go in. Off: the battle starts at once (hold a finger on a stop, or right-click it, to see its details first)."],
			["map_fog", "Map fog", "Stops more than two steps ahead of you show as unknown until you get close. Bosses and power stops always show; champion levels let you see further. Off: the whole road shows from the start."],
			["feature_cards", "Explain new features", "The first time something new is in front of you, a short card tells what it does. The Guide page beside these settings keeps every card."],
			["speech_bubbles", "Speech bubbles", "Bosses greet you, taunt you and remember how your last battle ended. Champions speak when they are played and level up, and talk to each other, friends and enemies alike. In an adventure they keep quiet in battles that have a rule of their own, such as a Portent."],
			["rule_seasons", "Rule seasons", "Every two weeks a new season rule joins every adventure you start: a power for you and one for the enemies (the Adventures map shows this season). Off: adventures play without it. A run keeps the season it started in."],
			["monster_bounties", "Monster bounties", "Track a named monster over several runs: fresh tracks at a few stops of every new adventure give clues to its weak spot, then you set out on the hunt from Quests > Bounties. Off: no tracks and no board. Counts from the next adventure on."],
			["map_hunter", "The Hunter", "On some roads of 3 stars and more a Hunter follows your trail. Shops, camps and other quiet stops let it gain on you, and if it catches you there you fight it first. Turn on it before that for a legendary power. Off: nothing follows you. Counts from your next adventure."],
			["giant_bosses", "Giant bosses", "On 2-star roads and harder a mid-boss can be a giant: a huge boss made of parts, such as a horn, a tower or a stone hide. Tap a part to aim your hits at it. A broken part takes its power away, tears at the giant's Nexus and pays gold. Off: mid-bosses stay their normal size. Counts from your next adventure."],
			["boss_choice", "A choice of final boss", "Two bosses wait at the end of an adventure: its own, and one from another road about as hard. Tap the last stop at any time to compare them, and choose when you get there. Each pays a prize of its own on top of the usual reward. Off: the adventure's own boss, without the extra prize. Counts from the next adventure you start."],
			["road_rival", "Road rivals", "On some roads of 2 stars and more another champion races you. They take the stops you pass by and pick up what you leave, and wait before the last boss to duel you with all of it. Beat them to win one of their powers and their gold. A road with a rival has no Hunter. Counts from your next adventure."],
			["encroaching_dark", "The Encroaching Dark", "A slow campaign on the world map: every few adventures the Dark takes one more place. Its roads are harder and pay more, and three wins there free it and give its champions a lasting perk. Off: the Dark stands still and its roads play as usual. Perks you have won stay."],
			["story_events", "Story events", "Event stops deal a different story on every journey (from your adventure's region and your champions' homelands), and now and then a short moment on the road follows a battle win. Off: event stops keep the event the adventure was made with."],
			["portents", "Portents", "On one stretch of longer adventures every battle has a Portent: one rule that you and the enemy both play under, such as Crimson Moon (from Round 4 every unit hits harder) or Bog Mist (small units arrive Elusive). The map marks those stops with a blue badge and the battle details name it. Off: new adventures have none."],
			["living_ground", "Living battlefields", "On one stretch of longer adventures the battles are fought on living ground: the table has three lanes, and a lane can burn (both sides strike harder, then burn), freeze (strikes are halved) or flood (extra damage reaches the Nexus). You choose the lane each attacker goes to, and the ground changes every round. The map marks those stops. Off: new adventures have none."],
			["missions", "Battles with a mission", "Now and then a battle asks for something else than their Nexus: hold the line for some rounds, escort a caravan, stop a ritual or break a gate. Do it and you win at once, with a little extra gold; miss it and the battle goes on. The map marks those stops with a flag. Off: new adventures have none."],
			["day_night", "Day and night", "On longer roads night falls after a few stops, and day and night take turns until the last boss. Night battles are harder and bring out other foes, but pay more gold and offer one more reward to pick from. Rest at a camp at night to sleep until dawn. The map shows where it is dark. Off: new adventures stay in daylight."],
			["wild_monsters", "Wild monsters", "Now and then a wild monster joins a battle at Round 2 and attacks both sides every round. Tap it to hunt it: your hits on the enemy Nexus land on it first. Whoever lands the last hit takes its power for the rest of the battle. The map marks those stops with a green claw. Off: new adventures have none."],
			["gilded", "Gilded cards and golden foes", "Now and then a reward or shop card comes Gilded: a gold-foil copy with +1|+1 (spells and other cards cost 1 less) that goes into your Gilded Collection when the run ends. Rarely a golden foe waits at a battle stop: beat it before it flees at the end of Round 3 for gemstones and Pet Treats. Off: neither appears."],
			["heroics", "Ultimates and Chains", "Your champion charges one huge move by playing its own way; press it once a battle when it is full. On one stretch of an adventure the battles have Chains as well: the 3rd and the 5th card played in one round pay a bonus, for you and for the enemy. Bosses have an Ultimate and a guard you can break. Off: battles play without them."],
			["team_ultimates", "Team Ultimates", "With two of your champions on the board, both charged, they can combine for one huge move instead of your Ultimate. Every pair of fighting styles has a move of its own. Off: only your lead champion has an Ultimate."],
			["enemy_plans", "Enemy plans", "Every few rounds a boss tells you the big move it will make next round, and what stops it. Stop it and the boss is Vulnerable: its Nexus takes half again as much damage for a round. Get half way and the move is half as strong. Off: bosses play without plans."],
			["personal_goals", "Personal goals", "At the start of an adventure your champion offers two goals of its own: a steady one that adds up over your battles, and a harder feat for one battle. Take one, reach it, and you get a gift only this champion gives, for the rest of the adventure. Off: no goals."],
			["last_stand", "Last stand", "Once in every adventure, the blow that would beat you gives you one final round instead: full mana, your Ultimate ready, your champion back at your side and everything you have hitting half again as hard. Win in that round or fall. Off: a lost battle is lost at once."],
			["turn_tide", "Turn the tide", "When a round starts and you are badly behind, a small goal can appear for that round, such as defeating an enemy unit or playing 3 cards. Do it and you draw a card and get mana back at once; miss it and nothing happens. It never comes beside another special rule, a mission or a boss's plan. Off: no goals."],
			["grudge_foes", "Grudge foes", "An elite or boss that ends one of your runs keeps a grudge: it can come back in a later run (any champion) as a marked stop with a title, one of the powers it took from you and lines that remember you. Beat it for a trophy relic. Off: no new grudges and none come back."],
			["echoes", "Echoes", "Every adventure you win leaves an Echo: the deck you finished with, your items and your best powers. It can stand at an elite stop of a later road, played against you. Beat it to take back one of those powers on top of the elite's reward, and it fades. The map marks its stop in pale blue. Off: no new Echoes and none appear."],
			["recruit_elites", "Recruit elites", "Beat an elite and choose: take its loot, or have its captain join your deck for the rest of the adventure. The captain costs less, is stronger and brings the elite's own power. Off: elites only pay their loot. Counts from your next adventure."],
			["risk_battles", "Risk it for more", "One to three times a road you can put the reward of a battle you just won on the line and fight a tougher foe for it. Win and you get two rewards like it and the gold again; lose and the reward and half your Nexus health are gone, but the adventure goes on. Off: no RISK IT button on the reward page. Counts from your next adventure."],
			["deck_bonds", "Deck Bonds", "Build an adventure deck around one keyword (Elusive, Tough...) or one kind of unit (Beasts, Drakes...) and it earns small bonuses as the count grows (4, 8 and 12 cards of a keyword; 12, 18 and 24 of one kind). The run panel shows your bonds; reward cards say which bond they add to. Off: battles play without them."],
			["reward_helper", "Reward helper", "Every card, power, relic, item and champion you are offered says in one line why it suits your deck, or why it doesn't. Point at the line, or tap it, for every reason. Off: offers only carry the SYNERGY and BOND UP tags."],
			["take_back", "Take back in adventures", "One-step Take back of your last move in adventure battles, before the enemy answers it and only if it revealed nothing (no draws or random results)."],
			["undo_in_runs", "Full undo in adventures", "Allow unlimited Undo and Redo in adventure battles too, like free battles. Replaces Take back."]]:
		if SettingsModel.EVERYDAY["gameplay"].has(opt[0]) != everyday:
			continue
		if opt[0] == "stop_preview":
			_section(v, "ADVENTURES")   # (UI pass 23: the map and run options get a panel of their own)
		var row = _row(v, opt[1])
		row.set_meta("setting", opt[0])
		var cb = _switch()
		cb.button_pressed = bool(SettingsModel.value(st, opt[0])) if SettingsModel.DEFAULTS.has(opt[0]) else st.get(opt[0], false)
		cb.toggled.connect(func(on): menus.set_setting(opt[0], on))
		row.add_child(cb)
		_hint(row, opt[2])

# Start over (on the Tutorial page since the UI review, 2026-12-11; the Gameplay tab held a second set of tutorial
# buttons that only repeated that page): forget what the tutorial has shown.
func _on_reset_tutorial():
	ui.reset_tutorial()
	ui.message = "The tutorial will greet you again on the main menu."
	menus.show_tutorials()
	ui.message = ""

func _display(v):
	_section(v, "LAYOUT")
	_choices(v, "Layout", "ui_layout", SettingsModel.CHOICES["ui_layout"])
	_hint(v, "Phone draws menus and adventure pages bigger, with larger letters and buttons made for fingers; PC fits more on a big screen. Automatic picks Phone on phones and tablets (%s)." %
		("this is one" if ui.TouchInput.is_phone() else "this is not one"))
	if UITheme.phone:
		var turn_row = _choices(v, "Screen", "screen_turn", SettingsModel.CHOICES["screen_turn"])
		turn_row.name = "ScreenTurnRow"
		if OS.has_feature("mobile"):
			_hint(v, "Upright holds the phone tall for one hand: the battle stacks the enemy above your side and your hand sits under your thumb. Sideways is the wide table. Turn with the phone follows how you hold it. The Studio, Sandbox and Packs always turn sideways.")
		else:
			_hint(v, "On phones: upright (tall) or sideways (wide). On a PC the window's shape decides: a window taller than wide shows the upright layout.")
	_section(v, "WINDOW")
	if OS.has_feature("mobile"):
		_hint(v, "On phones and tablets the game always fills the screen. Text sizes are under Accessibility and touch options under Controls.")
	else:
		_choices(v, "Window mode", "window_mode", SettingsModel.CHOICES["window_mode"])
		_hint(v, "F11 or Alt+Enter switches between full screen and a window. Borderless full screen switches quickly between apps; exclusive full screen can run smoother on some PCs.")
		var screen = null
		if DisplayServer.get_name() != "headless":
			screen = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
		var sizes = SettingsModel.sizes_for(screen).map(func(s): return [s, s.replace("x", " x ")])
		var size_row = _choices(v, "Window size", "window_size", sizes)
		if ui.window_mode(ui.profile.get("settings", {})) != "windowed":
			_hint(size_row, "(used in Window mode)")
		_hint(v, "Everything scales with the window, so a bigger window shows the same table, larger. Drag the window's edge for any other size.")
	_choices(v, "Screen edge space", "edge_margin", SettingsModel.CHOICES["edge_margin"])
	_hint(v, "Keeps health, mana and card counts clear of camera holes and rounded screen corners. Automatic avoids the camera hole and adds a little space on touch screens; pick a larger size if anything at the edge is still hidden.")
	var changed = SettingsModel.advanced_changed(settings(), "display") + (0 if GraphicsEngine.chosen() == GraphicsEngine.CHOICES[0][0] else 1)
	if not _advanced(v, "Frame rate, graphics engine, your own art, painted backgrounds, living cards and battle effects.", changed):
		return
	_section(v, "PERFORMANCE")
	_toggle(v, "vsync", "Vertical sync", "Matches frames to the screen, so moving cards do not tear.")
	_choices(v, "Frame rate limit", "max_fps", SettingsModel.CHOICES["max_fps"])
	_hint(v, "A lower limit saves battery and keeps laptops and phones cooler. Automatic draws at most 60 frames a second on phones and follows vertical sync on a PC.")
	_graphics_engine(v)
	_section(v, "ART")
	var counts = ArtFolder.count()
	var total = 0
	for k in counts:
		total += counts[k]
	_hint(v, ("%d pictures found (%d cards, %d relics, %d powers, %d items, %d adventures, %d keyword icons, %d backgrounds). " % [total, counts["cards"], counts["relics"], counts["powers"], counts["items"], counts["adventures"], counts["keywords"], counts.get("backgrounds", 0)] if total > 0 else "No pictures yet. ")
		+ "Pictures named after a card, relic, power or adventure in the art folder replace the drawn art. The art kit lists every name and a prompt for each.")
	var art_row = HBoxContainer.new()
	art_row.add_theme_constant_override("separation", 8)
	v.add_child(art_row)
	ui._add_button(art_row, "Open art folder", menus.open_art_folder).tooltip_text = ProjectSettings.globalize_path(ArtFolder.main_folder())
	ui._add_button(art_row, "Reload art", menus.reload_art).tooltip_text = "Look for new pictures without restarting"
	var bg = _toggle(v, "backgrounds", "Painted backgrounds", "Painted scenes behind menus, maps and battles, chosen by adventure and region. Off shows the starfield only.")
	bg.toggled.connect(func(_on): ui.update_backdrop())
	_choices(v, "Living cards", "card_motion", SettingsModel.CHOICES["card_motion"])
	_hint(v, "Light sweeps across card pictures, champion frames glow and sparks drift up through them. Reduce motion keeps the glow and stops the rest. Right-click a card, or hold a finger on it and let go, to see it full size with every keyword explained and every champion level.")
	_choices(v, "Painted battle effects", "painted_fx", SettingsModel.CHOICES["painted_fx"])
	_hint(v, "Painted fire, light, slashes and shards on hits, deaths, level-ups and big spells, with rings of bent air on the biggest blows. Light drops the bent air and burning cards and draws fewer pieces (Automatic picks it on phones).")
	_choices(v, "Battle drama", "battle_drama", SettingsModel.CHOICES["battle_drama"])
	_hint(v, "Champions end battles with their own final blow, units brace, flinch and cheer, deaths differ by what killed them, big blows scar the table, the music follows the fight and treasure chests crack open under your hand. Light shows fewer and smaller moments (Automatic picks it on phones). Off plays battles and rewards plainly.")
	_toggle(v, "living_map", "Living map", "Adventure roads run through a painted land of their region, with the places you stop at and what walks there. Off draws the plain map.")
	_toggle(v, "painted_pets", "Painted pets", "Hand-painted animated frames for Epic and Legendary pets and for Posy. Off draws them in the simpler code style.")

func _sound(v):
	_section(v, "VOLUME")
	_toggle(v, "muted", "Sound on", "", true)
	_slider(v, "master_volume", "Master volume", "summon")
	_hint(v, "The master volume turns everything up or down together. You can also mute from the battle screen's sound button.")
	_slider(v, "sfx_volume", "Effects volume", "summon")
	_slider(v, "music_volume", "Music volume")
	_toggle(v, "fight_music", "Music follows the fight", "Drums join the battle music as you get closer to winning, and it drops to a heartbeat when you are nearly beaten. Off plays every track as it is.")
	_choices(v, "Sound effects", "sound_style", SettingsModel.CHOICES["sound_style"])
	_hint(v, "New: recorded-quality sound effects for cards, keywords, regions and champions. Classic: the game's earlier sounds.")
	_toggle(v, "pet_sounds", "Pet sounds", "Your pet's own little call when you pet it, and its happy, sad, sleepy and trick sounds.")
	_section(v, "CREDITS")
	var music_row = HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 8)
	v.add_child(music_row)
	var tracks = ui.music_lib.credits().size() if ui.music_lib != null else 0
	var words = ui._add_label(music_row, ("%d music tracks, made for the game or free to use (see Credits)." % tracks) if tracks > 0
		else "No music files found, so the game plays its own generated music.", 12, UITheme.DIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # (with no width it wrapped one letter a line, UI pass 48)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui._add_button(music_row, "Credits", menus.show_credits).size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _accessibility(v):
	_section(v, "TEXT")
	_choices(v, "Card text size", "text_size", SettingsModel.CHOICES["text_size"])
	_choices(v, "Menu text size", "ui_text_size", SettingsModel.CHOICES["ui_text_size"])
	_hint(v, "Card text size changes the rules text on cards. Menu text size changes labels, buttons and panels everywhere else.")
	_section(v, "COLOURS")
	_choices(v, "Colour palette", "colour_mode", SettingsModel.CHOICES["colour_mode"])
	var mode = val("colour_mode")
	var row = _row(v, "Preview")
	if _upright():   # 600 wide: the samples wrap
		var flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(flow)
		row = flow
	for sample in [["+2|+1", UITheme.good()], ["-2|-0", UITheme.bad()], ["Playable", UITheme.mark_color("playable")],
			["Target", UITheme.mark_color("target")], ["Attacking", UITheme.mark_color("committed")]]:
		var chip = PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UITheme.box(Color(0, 0, 0, 0.35), sample[1], 2, 10))
		row.add_child(chip)
		var l = ui._add_label(chip, "  %s  " % sample[0], 14, sample[1])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint(v, COLOUR_HINTS.get(mode, "") + " Spell speeds also have their own symbols in every palette.")
	_section(v, "MOTION")
	_toggle(v, "reduced_motion", "Reduce motion", "No card lunges, fly-ins, shakes, hover zooms or screen fades. Flashes and fades in battle stay so you can follow it.")
	_toggle(v, "screen_shake", "Screen shake", "The table and cards shake on big hits.")
	_toggle(v, "flashes", "Bright flashes", "Units flash white-hot and burst with light when hit or levelled up. Turn off if flashing light bothers you.")
	_choices(v, "Animation speed", "anim_speed", SettingsModel.CHOICES["anim_speed"])
	_hint(v, "How fast battle animations play. Enemy turns (Gameplay, under Advanced) sets the pause between enemy moves.")

# The half this device plays with first: a phone's keyboard shortcuts and a mouse-only PC's touch options wait under
# ADVANCED (a PC with the touch layout on uses both).
func _controls(v):
	if ui.TouchInput.is_phone():
		_touch(v)
		if _advanced(v, "Keyboard shortcuts, for a phone or tablet with a keyboard.", 1 if settings().get("keys", {}) else 0):
			_keyboard(v)
		return
	_keyboard(v)
	if UITheme.touch or _advanced(v, "Touch screen options: layout, long-press, vibration and taps on your hand.", SettingsModel.changed_of(settings(), SettingsModel.TOUCH_KEYS)):
		_touch(v)

func _keyboard(v):
	_section(v, "KEYBOARD")
	_hint(v, "Keyboard shortcuts in battle. Click a key to change it, then press the new key (Escape keeps the old one). A key already in use swaps with this one.")
	var grid = GridContainer.new()
	grid.columns = 4 if not _upright() else 2
	grid.add_theme_constant_override("h_separation", 12 if _upright() else 36)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	var all = KeyBindings.bindings(settings())
	for a in KeyBindings.ACTIONS:
		var name = ui._add_label(grid, a[1], 13)
		name.custom_minimum_size.x = 300
		name.autowrap_mode = TextServer.AUTOWRAP_OFF
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _upright():
			name.custom_minimum_size.x = 0
			name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var b = Button.new()
		b.text = "Press a key..." if ui.key_capture == a[0] else KeyBindings.label(all[a[0]])
		b.custom_minimum_size = Vector2(140, 30)
		b.pressed.connect(menus.capture_key.bind(a[0]))
		UITheme.chip(b, ui.key_capture == a[0])
		grid.add_child(b)
	var reset = ui._add_button(v, "Reset keys", menus.reset_keys)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _touch(v):
	_section(v, "TOUCH")
	var device = ui.TouchInput.is_touch()
	_choices(v, "Touch layout", "touch_layout", SettingsModel.CHOICES["touch_layout"])
	_hint(v, "Bigger buttons, tabs and chips, drag-to-scroll lists and long-press for card details. Automatic turns it on for touch screens (%s)." %
		("this device has one" if device else "none found on this device"))
	_choices(v, "Long-press time", "long_press", SettingsModel.CHOICES["long_press"])
	_hint(v, "How long to hold a finger on a card or button to see its details instead of playing it.")
	_toggle(v, "vibrate", "Vibrate", "A short buzz when a long-press opens card details, and in battle: a block, a heavy hit, a level-up and a win each feel different (phones only).")
	_choices(v, "Tapping a card in your hand", "hand_tap", SettingsModel.CHOICES["hand_tap"])
	_hint(v, "With the touch layout: Show the full card opens it big with every keyword explained and a Play button (drag a card onto the table to play it at once). Play the card plays or picks it straight away, as a mouse click does.")

# In-game updates (src/update/updater.gd): the start-up check and the same box as the main menu's update panel.
func _updates(v):
	_section(v, "UPDATES")
	_toggle(v, "update_check", "Check for updates", "When the game starts and when you open the main menu (at most every ten minutes), ask GitHub whether a newer Realmsworn is out. Nothing is downloaded until you choose Update now, and the game works the same without a connection.")
	menus.update_box(v, true)
