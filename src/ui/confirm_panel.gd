extends RefCounted
# A small "are you sure?" panel over the current screen, never an OS dialog: a dimmed screen, a heading, one line
# of text and two buttons. The safe button (KEEP PLAYING, STAY...) is the screen's back button, so the Android back
# gesture and a tap on the dimmed screen close it again; the other one runs `on_yes`. Used for abandoning a run
# (main.ask_abandon_run) from the home screen, the adventure map and the battle menu.
const UITheme = preload("res://src/ui/ui_theme.gd")

# ui: main (for its label and button helpers); name: the panel's node name (one open at a time per name).
static func open(ui, panel_name, title, text, yes_text, no_text, on_yes) -> Control:
	var old = ui.screen_root.find_child(panel_name, true, false)
	if old != null and old.visible:
		return old
	for c in ui.screen_root.get_children():
		if c.name == panel_name:
			c.name = panel_name + "Old"   # a closed one waits to be freed: the new one keeps the name
	var shade = ColorRect.new()
	shade.name = panel_name
	shade.color = Color(0.0, 0.0, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)   # over the screen's edge margins too
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60   # over the battle menu (40) and the run drawer
	ui.screen_root.add_child(shade)
	var close = func():
		if is_instance_valid(shade):
			shade.visible = false
			shade.queue_free()
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close.call())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.04, 0.12, 0.98), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 12, 22))
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var h = ui._add_label(v, title, 20)
	UITheme.heading(h, 20, UITheme.GOLD, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t = ui._add_label(v, text, 14, UITheme.DIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 380
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var no = ui._add_button(row, no_text, close)
	no.name = panel_name + "No"
	no.set_meta("back", true)
	no.custom_minimum_size = Vector2(170, 48 if UITheme.touch else 44)
	var yes = ui._add_button(row, yes_text, func():
		close.call()
		on_yes.call())
	yes.name = panel_name + "Yes"
	UITheme.primary(yes)
	yes.custom_minimum_size = Vector2(170, 48 if UITheme.touch else 44)
	ui._click()
	return shade
