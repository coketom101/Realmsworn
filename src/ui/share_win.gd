extends ColorRect
# SHARE THIS WIN (Thomas, 2026-12-25): the victory picture (victory_picture.gd) of a won run on a panel over the page,
# as tall or wide, with the ways to take it along: SHARE (Android's share sheet) and SAVE PICTURE (the phone's gallery,
# a PC's Pictures folder; picture_share.gd), and the run's code to copy. Opened from the end page and from a won run in
# Battles > Runs. The picture is painted once per shape in a viewport of its own, off the page, and shown from there.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const VictoryPicture = preload("res://src/ui/victory_picture.gd")
const PictureShare = preload("res://src/save/picture_share.gd")
const RunCodePanel = preload("res://src/ui/run_code_panel.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const NODE = "ShareWin"
const PATIENCE = 6.0   # seconds to wait for a picture file that never comes in: then it goes without

static var last_shape = ""   # the shape chosen last ("" = the layout's own: tall on phones)

var ui
var entry = {}
var shape = ""
var images = {}        # shape -> Image, painted so far
var saved = {}         # shape -> PictureShare.save's answer
var status = null
var preview = null
var parts = {}         # the buttons by name
var _view = null       # the viewport a picture is being painted in
var _waited = 0.0

# The end page: the run that has just been won.
static func open_run(main_ui, state: Dictionary) -> Control:
	return open(main_ui, RunStory.keep(RunRecap.history_entry(state, main_ui.db, int(Time.get_unix_time_from_system())), state, main_ui.db))

static func open(main_ui, run_entry: Dictionary) -> Control:
	var old = main_ui.screen_root.find_child(NODE, true, false)
	if old != null:
		old.name = NODE + "Old"
		old.queue_free()
	var p = new()
	p.ui = main_ui
	p.entry = run_entry
	p.shape = last_shape if last_shape != "" else ("tall" if UITheme.phone else "wide")
	p.name = NODE
	main_ui.screen_root.add_child(p)
	p._build()
	p.show_shape(p.shape)
	return p

func _build():
	color = Color(0.0, 0.0, 0.02, 0.86)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		set_offset(side, 60.0)
	gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var box = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(box)
	ConfirmPanel.dress(self, box)
	var phone = UITheme.phone_pages
	var up = phone and UITheme.upright
	var frame = ConfirmPanel.modal_box()
	frame.set_content_margin_all(18 if phone else 24)
	box.add_theme_stylebox_override("panel", frame)
	var cols = VBoxContainer.new() if up else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14 if up else 22)
	box.add_child(cols)
	preview = TextureRect.new()
	preview.name = "VictoryPreview"
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	preview.custom_minimum_size = room(ui, up)
	var mat = PanelContainer.new()   # a dark mount: both shapes keep the same room, so the buttons never move
	var dark = UITheme.box(Color(0.012, 0.016, 0.045), UITheme.HAIR, 1, 10)
	dark.set_content_margin_all(8)
	mat.add_theme_stylebox_override("panel", dark)
	mat.add_child(preview)
	cols.add_child(mat)
	var side = VBoxContainer.new()
	side.custom_minimum_size.x = 0.0 if up else SIDE_W
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 10)
	cols.add_child(side)
	var title = UITheme.heading(ui._add_label(side, "SHARE THIS WIN", 20), 20, UITheme.GOLD, 2, 700)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var shapes = HBoxContainer.new()
	shapes.alignment = BoxContainer.ALIGNMENT_CENTER
	shapes.add_theme_constant_override("separation", 10)
	side.add_child(shapes)
	for s in [["tall", "Tall"], ["wide", "Wide"]]:
		var b = ui._add_button(shapes, s[1], show_shape.bind(s[0]))
		b.name = "Shape_" + s[0]
		b.custom_minimum_size = Vector2(100, 56 if phone else 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parts[s[0]] = b
	var ways = side
	if up:   # a thumb's reach: two buttons a row
		ways = GridContainer.new()
		ways.columns = 2
		ways.add_theme_constant_override("h_separation", 10)
		ways.add_theme_constant_override("v_separation", 10)
		side.add_child(ways)
	if PictureShare.can_share():
		_way(ways, "share", "SHARE", share)
	_way(ways, "save", "SAVE PICTURE", save)
	if str(entry.get("code", "")) != "":
		_way(ways, "code", "COPY RUN CODE", func(): RunCodePanel.copy(ui, entry["code"], parts["code"]))
		parts["code"].tooltip_text = "Copy %s: a friend who pastes it plays this same run." % entry["code"]
	_way(ways, "close", "CLOSE", close)
	parts["close"].set_meta("back", true)
	UITheme.primary(parts["share"] if parts.has("share") else parts["save"])
	status = ui._add_label(side, "", 13, UITheme.DIM)
	status.name = "ShareStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size = Vector2(0, UITheme.fs(13) * (1.5 if up else 4.5))   # its lines have their place from the start: nothing jumps

const SIDE_W = 230.0

# The room the picture has on this page's canvas.
static func room(main_ui, up: bool) -> Vector2:
	var page = main_ui.get_viewport_rect().size if main_ui.is_inside_tree() else Vector2(1280, 800)
	if up:
		return Vector2(minf(page.x - 76.0, 532.0), minf(page.y - 436.0, 670.0))
	var h = minf(page.y - 90.0, 660.0)
	return Vector2(minf(page.x - SIDE_W - 150.0, h * 1.4), h)

func _way(parent, key: String, text: String, act: Callable):
	var b = ui._add_button(parent, text, act)
	b.name = "Share_" + key
	b.custom_minimum_size = Vector2(0, 56 if UITheme.phone_pages else 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts[key] = b

func close():
	visible = false
	queue_free()

# ---------- the picture ----------
func show_shape(s: String):
	shape = s
	last_shape = s
	for k in ["tall", "wide"]:
		UITheme.chip(parts[k], k == s)
	if images.has(s):
		_show_ready()
		return
	preview.texture = null
	_ready_to_go(false)
	say("Painting your picture...")
	_drop_view()
	_view = SubViewport.new()
	_view.size = Vector2i(VictoryPicture.SIZES[s])
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # until every picture is in
	add_child(_view)
	_view.add_child(VictoryPicture.new().setup(entry, ui.db, s))
	_waited = 0.0
	set_process(true)

func _process(delta):
	if _view == null:
		set_process(false)
		return
	_waited += delta
	if _view.get_child(0).finished() or _waited > PATIENCE:
		take(_view.get_texture().get_image())

# The painted picture is here: keep it, show it, let it be taken along.
func take(img: Image):
	_drop_view()
	images[shape] = img
	_show_ready()

func _show_ready():
	_drop_view()
	var small = images[shape].duplicate()
	small.generate_mipmaps()   # it is shown at about half its size
	preview.texture = ImageTexture.create_from_image(small)
	_ready_to_go(true)
	_tell_saved()

func _drop_view():
	if _view != null:
		_view.queue_free()
		_view = null

func _ready_to_go(on: bool):
	for k in ["share", "save"]:
		if parts.has(k):
			parts[k].disabled = not on

func say(text: String, bad := false):
	status.text = text
	status.add_theme_color_override("font_color", Color("#f29a8e") if bad else UITheme.DIM)

# ---------- taking it along ----------
func _file_name() -> String:
	return PictureShare.file_name(RunStory.first_name(str(entry.get("champion_name", ""))))

func save():
	if not images.has(shape):
		return
	var done = saved.get(shape, {})
	if not done.is_empty():   # it is saved: the button now shows where (a PC)
		if done["path"] != "":
			OS.shell_show_in_file_manager(done["path"])
		return
	if PictureShare.needs_picker():
		_pick_place()
		return
	_saved(PictureShare.save(images[shape], _file_name()))

func _saved(r: Dictionary):
	if r["ok"]:
		saved[shape] = r
		_flash()
		ui.sfx("rise")
	else:
		say(r["text"], true)
		return
	_tell_saved()

func _tell_saved():
	var r = saved.get(shape, {})
	parts["save"].text = "SAVE PICTURE" if r.is_empty() else ("SHOW IN FOLDER" if r["path"] != "" else "SAVED")
	say(str(r.get("text", "")))

# Phones before Android 10: the system's own window asks where it should go.
func _pick_place():
	var d = FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.filters = PackedStringArray(["*.jpg ; Pictures"])
	d.current_file = _file_name()
	d.use_native_dialog = true
	var bytes = images[shape].save_jpg_to_buffer(PictureShare.QUALITY)
	d.file_selected.connect(func(path):
		d.queue_free()
		_saved({"ok": true, "path": "", "text": "Picture saved."} if PictureShare.write(path, bytes) else {"ok": false, "path": "", "text": "Your phone would not take the picture there."}))
	d.canceled.connect(func(): d.queue_free())
	add_child(d)
	d.popup_centered()

func share():
	if not images.has(shape):
		return
	var why = PictureShare.share(images[shape], _file_name(), VictoryPicture.caption(entry, ui.db))
	say(why, true)

# A camera's flash over the picture as it is saved.
func _flash():
	if UITheme.reduced_motion or not is_inside_tree():
		return
	var f = ColorRect.new()
	f.color = Color(1, 1, 1, 0.85)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.add_child(f)
	var t = f.create_tween()
	t.tween_property(f, "color:a", 0.0, 0.4).set_ease(Tween.EASE_OUT)
	t.tween_callback(f.queue_free)
