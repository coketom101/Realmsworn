extends RefCounted
# Shareable run codes on screen (src/adventure/run_code.gd): the box where a code is typed or pasted (opened from
# the world map's RUN CODE button), with a preview of what it starts and START, plus the COPY buttons the run panel,
# the end page and the Runs history use. Works with a mouse and keyboard or a phone's keyboard and clipboard.
const UITheme = preload("res://src/ui/ui_theme.gd")
const RunCode = preload("res://src/adventure/run_code.gd")

# Copies a code to the clipboard and says so on the button that was pressed.
static func copy(ui, code, button = null):
	if str(code) == "":
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(str(code))
	ui.copied_code = str(code)   # tests and headless runs have no clipboard
	ui.sfx("click")
	if button != null and is_instance_valid(button):
		button.text = "COPIED"
		button.tooltip_text = "Copied %s. Send it to a friend: they choose RUN CODE on the Adventures map and paste it." % code

# A "RUN CODE  XXXX-...  COPY" row (the run panel and the Runs history).
static func code_row(ui, parent, code, row_name = "RunCodeRow") -> Control:
	var row = HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var cap = ui._add_label(row, "RUN CODE", 11)
	UITheme.heading(cap, 11, UITheme.DIM, 2, 700)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l = ui._add_label(row, str(code), 13, UITheme.GOLD_BRIGHT)
	l.name = "RunCodeText"
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = "Anyone with this code can start this same run: the same map, offers and battles if they make the same choices."
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	var b = ui._add_button(row, "COPY", func(): pass)
	b.name = "RunCodeCopy"
	b.custom_minimum_size = Vector2(78, 44 if UITheme.phone_pages else 32)
	b.pressed.connect(func(): copy(ui, code, b))
	b.tooltip_text = l.tooltip_text
	return row

# ---------- the entry box ----------
var ui
var shade = null
var input = null
var preview = null
var start_button = null

func _init(main_ui):
	ui = main_ui

func open(text = ""):
	close()
	shade = ColorRect.new()
	shade.name = "RunCodeEntry"
	shade.color = Color(0.0, 0.0, 0.02, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)   # over the screen's edge margins too
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 50
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# phones: keep the box in the top part so the on-screen keyboard does not cover it
	if UITheme.phone_pages:
		centre.anchor_bottom = 0.62
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.04, 0.12, 0.98), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 12, 18 if UITheme.phone_pages else 22))
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8 if UITheme.phone_pages else 12)
	v.custom_minimum_size.x = 560 if UITheme.phone_pages else 620
	box.add_child(v)
	var h = ui._add_label(v, "PLAY A SHARED RUN", 20)
	UITheme.heading(h, 20, UITheme.GOLD, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not UITheme.phone_pages:
		var t = ui._add_label(v, "Paste a friend's run code to play the same adventure: the same map, offers and battles when you make the same choices. Your own level, stars and relics come with you.", 13, UITheme.DIM)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	input = LineEdit.new()
	input.name = "RunCodeInput"
	input.placeholder_text = "XXXX-XXXX-XXXX-..."
	input.text = str(text)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size.y = 48 if UITheme.phone_pages else 40
	input.clear_button_enabled = true
	input.add_theme_font_size_override("font_size", 18)
	input.text_changed.connect(func(_t): refresh())
	input.text_submitted.connect(func(_t): start())
	row.add_child(input)
	var paste_b = ui._add_button(row, "PASTE", paste)
	paste_b.name = "RunCodePaste"
	paste_b.custom_minimum_size = Vector2(96, input.custom_minimum_size.y)
	preview = ui._add_label(v, "", 14, UITheme.TEXT)
	preview.name = "RunCodePreview"
	preview.custom_minimum_size.y = 96 if UITheme.phone_pages else 120
	var foot = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	v.add_child(foot)
	var cancel = ui._add_button(foot, "CANCEL", close)
	cancel.name = "RunCodeCancel"
	cancel.set_meta("back", true)
	cancel.custom_minimum_size = Vector2(140, 48 if UITheme.phone_pages else 44)
	start_button = UITheme.primary(ui._add_button(foot, "START RUN", start))
	start_button.name = "RunCodeStart"
	start_button.custom_minimum_size = Vector2(180, cancel.custom_minimum_size.y)
	refresh()
	if input.is_inside_tree() and not UITheme.phone_pages:
		input.grab_focus()
	ui._click()

func close():
	if shade != null and is_instance_valid(shade):
		shade.visible = false
		shade.queue_free()
	shade = null

func is_open() -> bool:
	return shade != null and is_instance_valid(shade) and shade.visible

func paste(text = null):
	var t = text
	if t == null:
		t = DisplayServer.clipboard_get() if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else ""
	input.text = RunCode.pretty(RunCode.normalize(t))
	refresh()

# Reads the typed code and shows what it starts, or why it can't start.
func refresh():
	if input == null or not is_instance_valid(input):
		return
	if input.text.strip_edges() == "":
		preview.text = "A run code is about 26 letters and digits, for example 4M2K-QX7A-..."
		preview.add_theme_color_override("font_color", UITheme.DIM)
		start_button.disabled = true
		return
	var c = ui.check_run_code(input.text)
	var info = c["info"]
	var lines = []
	if info.get("error", "") == "":
		lines = RunCode.lines(ui.db, info, ui.run_code_setup())
		for w in RunCode.warnings(ui.db, info, ui.run_code_setup()):
			lines.append("Note: " + w)
	if c["why"] != "":
		lines.append(c["why"])
	preview.text = "\n".join(PackedStringArray(lines))
	preview.add_theme_color_override("font_color", UITheme.TEXT if c["why"] == "" else Color("#e07a7a"))
	start_button.disabled = c["why"] != ""

func start() -> bool:
	if input == null or start_button.disabled:
		return false
	var text = input.text
	close()
	if not ui.start_from_code(text):
		open(text)   # shows the reason
		return false
	return true
