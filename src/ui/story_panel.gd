extends RefCounted
# A story told over a page (2026-12-22): a wide picture, the words under it and a row of buttons, on a dimmed screen. Used
# by the Encroaching Dark (dark_ui.gd) and by expeditions that come home (expeditions_screen.gd).
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")

# The width of a story on this screen.
static func width(ui) -> float:
	return 548.0 if UITheme.upright and UITheme.phone_pages else min(920.0 if UITheme.phone_pages else 760.0, ui._content_w() - 40.0)

# Opens an empty story. `picture` is a Control that fills the top; `high` its height as part of its width (0: the usual).
# Returns {shade, body (the column for the words), row (the buttons), close}.
static func open(ui, node_name, color, picture, high = 0.0) -> Dictionary:
	var old = ui.screen_root.find_child(node_name, true, false)
	if old != null:
		old.name = node_name + "Old"
		old.queue_free()
	var shade = ColorRect.new()
	shade.name = node_name
	shade.color = Color(0, 0, 0.02, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(0)
	sb.content_margin_bottom = 20
	sb.border_color = Color(color, 0.6)
	box.add_theme_stylebox_override("panel", sb)
	var up = UITheme.upright and UITheme.phone_pages
	var w = width(ui)
	var col = VBoxContainer.new()
	col.custom_minimum_size.x = w
	col.add_theme_constant_override("separation", 12)
	box.add_child(col)
	picture.custom_minimum_size = Vector2(w, w * (high if high > 0.0 else 0.40 if not UITheme.phone_pages else 0.24 if not up else 0.62))
	col.add_child(picture)
	var words = MarginContainer.new()
	for side in ["left", "right"]:
		words.add_theme_constant_override("margin_" + side, 26)
	col.add_child(words)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	words.add_child(v)
	var foot = MarginContainer.new()
	for side in ["left", "right"]:
		foot.add_theme_constant_override("margin_" + side, 26)
	col.add_child(foot)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	foot.add_child(row)
	return {"shade": shade, "body": v, "row": row, "close": func():
		shade.visible = false
		shade.queue_free()}

# A centred line of the story.
static func line(ui, body, text, size, color) -> Label:
	var l = ui._add_label(body, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
