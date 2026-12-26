extends RefCounted
# A small "are you sure?" panel over the current screen, never an OS dialog: a dimmed screen, a heading, one line
# of text and two buttons. The safe button (KEEP PLAYING, STAY...) is the screen's back button, so the Android back
# gesture and a tap on the dimmed screen close it again; the other one runs `on_yes`. Used for abandoning a run
# (main.ask_abandon_run) from the home screen, the adventure map and the battle menu.
const UITheme = preload("res://src/ui/ui_theme.gd")

# The dark behind a panel covers the whole window (the navigation bar and the edge margins too), wherever the panel's
# own shade was laid out, and the panel itself swells in instead of appearing at once (modern UI, 2026-12-22).
class Cover extends Control:
	var dark = Color(0.004, 0.006, 0.03, 0.74)
	func _init():
		name = "Cover"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		set_notify_transform(true)
	func _notification(what):
		if what == NOTIFICATION_TRANSFORM_CHANGED:   # it opened with a page that is still sliding in
			queue_redraw()
	func _draw():
		var full = get_viewport_rect().size if is_inside_tree() else Vector2(1280, 800)
		draw_rect(Rect2(-global_position, full).grow(max(full.x, 400.0) * 0.2), dark)   # (a page that is still sliding in too)

const RISE = 0.18
static func dress(shade: ColorRect, box: Control):
	shade.set_meta("modal", true)   # (feature_cards.gd waits while one is open)
	var cover = Cover.new()
	cover.dark = Color(cover.dark, max(shade.color.a, 0.5))
	shade.color = Color(0, 0, 0, 0)
	shade.add_child(cover)
	shade.move_child(cover, 0)
	box.add_theme_stylebox_override("panel", modal_box())
	if not shade.is_inside_tree() or UITheme.reduced_motion:
		return
	shade.modulate.a = 0.0
	box.scale = Vector2(0.94, 0.94)
	var grow = func(): box.pivot_offset = box.size / 2.0
	box.resized.connect(grow)
	var t = shade.create_tween().set_parallel(true)
	t.tween_property(shade, "modulate:a", 1.0, RISE).set_trans(Tween.TRANS_SINE)
	t.tween_property(box, "scale", Vector2.ONE, RISE * 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func modal_box() -> StyleBoxFlat:
	var s = UITheme.box(Color("#121935"), UITheme.HAIR_BRIGHT, 1, 16)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.corner_detail = 1   # cut corners, as every plate
	s.shadow_size = 40
	s.shadow_offset = Vector2(0, 12)
	s.set_content_margin_all(26)
	return s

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
	centre.add_child(box)
	dress(shade, box)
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
