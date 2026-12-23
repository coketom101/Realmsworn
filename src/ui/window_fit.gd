extends RefCounted
# The window and the screen's shape: screen edge margins (camera holes, rounded corners), the PC window mode and size,
# the layout that fills a window of any shape, the phone canvas (phone pages, phone board, upright), Android screen
# turning, the redraw after a turn and F11 / Alt+Enter. Split out of src/ui/main.gd (refactor, 2026-12-18); main
# loads it on first use and forwards its calls here. `ui` is the running main.gd (its vars stay there: edge_margins,
# layout_size, _window_size_applied, _edge_timer, _orientation_applied); main's constants are read as Main.<NAME>.
const Main = preload("res://src/ui/main.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

var ui

func _init(host):
	ui = host
# Keeps every screen clear of camera holes and rounded corners (SettingsModel.edge_margins). Runs when settings
# change, when the window resizes and, on phones, every second (turning the phone round moves the camera hole
# to the other side without changing the window size).
func apply_edges():
	if ui.screen_root == null or not is_instance_valid(ui.screen_root):
		return
	if ui.is_inside_tree() and not ui.get_viewport().size_changed.is_connected(ui.apply_edges):
		ui.get_viewport().size_changed.connect(ui.apply_edges)
	if ui.is_inside_tree() and OS.has_feature("mobile") and ui._edge_timer == null:
		ui._edge_timer = Timer.new()
		ui._edge_timer.wait_time = 1.0
		ui._edge_timer.timeout.connect(ui.apply_edges)
		ui.add_child(ui._edge_timer)
		ui._edge_timer.start()
	var settings = ui.profile.get("settings", {}) if typeof(ui.profile) == TYPE_DICTIONARY else {}
	var safe = Rect2i()
	var win = Vector2i.ZERO
	var scale = 1.0
	if ui.is_inside_tree() and OS.has_feature("mobile"):
		safe = DisplayServer.get_display_safe_area()
		win = DisplayServer.window_get_size()
		if win.x > 0:
			scale = ui.get_viewport().get_visible_rect().size.x / float(win.x)
	var m = SettingsModel.edge_margins(settings, safe, win, scale, UITheme.touch)
	var keys = ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	var same = m == ui.edge_margins
	for i in range(4):   # the edge margins, and the room of the navigation bar (src/ui/shell.gd)
		same = same and ui.screen_root.get_theme_constant(keys[i]) == m[i] + ui.shell_inset[i]
	if same:
		return
	if m != ui.edge_margins and ui.shell != null:
		ui.shell.built_for = ""   # (it keeps clear of a notch: laid out again by the next sync)
	ui.edge_margins = m
	for i in range(4):
		ui.screen_root.add_theme_constant_override(keys[i], m[i] + ui.shell_inset[i])

# The window mode to use: the saved choice, else full screen for the real game on a PC (Godot's own --windowed
# switch asks for a window) and a window for tools.
func window_mode(settings) -> String:
	if settings.has("window_mode") or (ui.owns_window() and not ui._asked_for_window()):
		return SettingsModel.value(settings, "window_mode")
	return "windowed"

# Window mode, window size, vsync and frame cap. Desktop only: phones and headless runs keep their own.
func _apply_window(settings):
	if DisplayServer.get_name() == "headless" or Engine.is_editor_hint() or OS.has_feature("mobile"):
		return
	var modes = {"windowed": DisplayServer.WINDOW_MODE_WINDOWED, "borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
		"fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN}
	var want = modes.get(ui.window_mode(settings), DisplayServer.WINDOW_MODE_WINDOWED)
	var now = DisplayServer.window_get_mode()
	if want == DisplayServer.WINDOW_MODE_WINDOWED:
		if now in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:
			DisplayServer.window_set_mode(want)
		# Only once the player picks a size, and then only when it changes (or the window leaves full screen),
		# so a window resized by hand stays put and tools that size the window themselves are left alone.
		# The real game opens its window at 1920x1080 (Thomas, 2026-12-06) until a size is picked; tools keep theirs.
		var key = str(SettingsModel.value(settings, "window_size")) if settings.has("window_size") or ui.owns_window() else ""
		var size = SettingsModel.parse_size(key)
		var changed = key != ui._window_size_applied or now != DisplayServer.WINDOW_MODE_WINDOWED
		ui._window_size_applied = key
		if changed and size != Vector2i.ZERO and now != DisplayServer.WINDOW_MODE_MAXIMIZED:
			var screen = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			size = SettingsModel.window_fit(size, screen.size)
			if DisplayServer.window_get_size() != size:
				DisplayServer.window_set_size(size)
				DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)
	elif now != want:
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if SettingsModel.value(settings, "vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = SettingsModel.fps_limit(settings, TouchInput.is_phone())
	if ui.owns_window():
		var win = ui.get_window()
		# Deferred, never inside the signal: size_changed fires in the middle of Godot's own window update
		# (Window._update_viewport_size), and changing the content scale there let the rest of that update put the
		# picture back where the old scale had it (squeezed between side bars), while clicks used the new scale. On a
		# full-screen 1920x1080 PC everything was drawn 10% narrower and 96 px in, so clicks missed (0.40).
		if not win.size_changed.is_connected(ui.fit_window_shape):
			win.size_changed.connect(ui.fit_window_shape, CONNECT_DEFERRED)
		ui.fit_window_shape()

func fit_window_shape(window_size = null):
	var win = ui.get_window() if ui.is_inside_tree() else null
	if window_size == null:
		if win == null:
			return
		window_size = win.size
	if UITheme.phone:
		ui.fit_canvas()   # (sets CardWidget.art_scale for the phone canvas)
		return
	var fit = SettingsModel.desktop_fit(window_size)
	# screen pixels per layout pixel, so card pictures are picked for the size they are drawn on the screen
	var base_size = SettingsModel.LAYOUT_SIZE if fit[1] else fit[0]
	CardWidget.art_scale = max(1.0, min(float(window_size.x) / base_size.x, float(window_size.y) / base_size.y))
	if win != null and ui.owns_window():
		var aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if fit[1] else Window.CONTENT_SCALE_ASPECT_KEEP
		if win.content_scale_aspect != aspect:
			win.content_scale_aspect = aspect
		var base = SettingsModel.LAYOUT_SIZE if fit[1] else fit[0]
		if win.content_scale_size != base:
			win.content_scale_size = base
	if fit[0] == ui.layout_size:
		return
	ui.layout_size = fit[0]
	if ui.screen == "combat" and ui.game != null:
		ui._refresh.call_deferred()

func fit_canvas():
	var pages = UITheme.phone and not Main.PC_CANVAS.has(ui.screen)
	if pages != UITheme.phone_pages:   # into or out of a battle: its letters and buttons keep the PC sizes for now
		UITheme.phone_pages = pages
		TouchInput.min_button_h = SettingsModel.PHONE_BUTTON_H if pages else TouchInput.MIN_BUTTON_H
		ui.theme = UITheme.build()
	# the phone board: a battle on the phone canvas (not the sandbox, whose tools drawer is a dense PC tool)
	var battle = ui.phone_board_wanted()
	if battle != UITheme.phone_battle:
		UITheme.phone_battle = battle
		ui.theme = UITheme.build()
	var tall = SettingsModel.PHONE_HEIGHT if pages or battle else SettingsModel.LAYOUT_SIZE.y
	if UITheme.phone and not pages and not battle and ui.screen != "combat":
		tall = SettingsModel.PHONE_TOOL_HEIGHT   # studio, sandbox, packs: the PC layout, a little bigger
	var changed = TouchInput.base_height != tall
	TouchInput.base_height = tall
	if not ui.is_inside_tree() or not (UITheme.phone or changed):
		return
	var win = ui.get_window()
	var shape = Vector2i(win.size)
	if OS.has_feature("mobile"):
		shape = DisplayServer.screen_get_size()
		var turn = SettingsModel.screen_orientation(ui.profile.get("settings", {}) if ui.profile != null else {}, UITheme.phone)
		if turn == "turn":
			shape = Vector2i(win.size)   # the window follows the phone (sensor): its shape says which way up it is
		elif (shape.x < shape.y) != (turn == "upright"):
			shape = Vector2i(shape.y, shape.x)   # sideways (landscape) or upright (portrait), as Settings > Display asks
	elif not UITheme.phone:
		ui._set_upright(false)
		if ui.owns_window():
			ui.fit_window_shape()
		elif win.content_scale_size != Vector2i.ZERO:
			win.content_scale_size = TouchInput.layout_size(shape)
		return
	var want = TouchInput.layout_size(shape)
	if ui.upright_widen > want.x and TouchInput.upright_canvas(shape) and ui.screen != "combat":
		want = Vector2i(ui.upright_widen, int(round(ui.upright_widen * float(shape.y) / max(1, shape.x))))
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.content_scale_size != want:
		win.content_scale_size = want
	ui.layout_size = want
	CardWidget.art_scale = phone_art_scale(shape, want)
	ui._set_upright(UITheme.phone and TouchInput.upright_canvas(shape))

# Screen pixels per canvas pixel on a phone, for picking card pictures (CardWidget.art_tier). Until 3.0.1 phones kept
# 1, so a card drawn 370 px wide on the glass took the 224 px copy and looked soft (Thomas, 2026-12-23: "why is the art
# quality bad"). A picture may be stretched by PHONE_ART_STRETCH before the next bigger copy is taken: nobody sees 15% on
# a phone, and cards at 360 px would otherwise hold 528 px copies (2.2 times the memory). Capped: on a 1440p phone the
# art pack has no sharper picture to give.
const PHONE_ART_STRETCH = 1.15
const PHONE_ART_SCALE_MAX = 2.0
static func phone_art_scale(screen, canvas) -> float:
	return clamp(min(float(screen.x) / max(1, canvas.x), float(screen.y) / max(1, canvas.y)) / PHONE_ART_STRETCH, 1.0, PHONE_ART_SCALE_MAX)

# The upright phone layout (Settings > Display "Screen", UITheme.upright): pages and the battle are drawn on a canvas
# 600 wide and as tall as the screen allows. Turning the screen while a page shows draws that page again for its new
# shape (a new screen is drawn anyway).
func _set_upright(on):
	if on == UITheme.upright:
		return
	UITheme.upright = on
	if not ui._screen_changing and ui.is_inside_tree():
		ui._redraw_turned.call_deferred()

func _apply_orientation(settings, phone_now):
	var turn = SettingsModel.screen_orientation(settings, phone_now)
	if phone_now and Main.SIDEWAYS_TOOLS.has(ui.screen):
		turn = "sideways"
	if turn == ui._orientation_applied or not OS.has_feature("mobile"):
		return
	ui._orientation_applied = turn
	var to = {"sideways": DisplayServer.SCREEN_SENSOR_LANDSCAPE, "upright": DisplayServer.SCREEN_SENSOR_PORTRAIT,
		"turn": DisplayServer.SCREEN_SENSOR}.get(turn, DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	DisplayServer.screen_set_orientation(to)
	if ui.is_inside_tree():
		ui.fit_canvas.call_deferred()

# The screen turned (or the window changed shape) under a page: draw what shows again for the new shape.
func _redraw_turned():
	if ui.profile == null or ui.screen_root == null:
		return
	match ui.screen:
		"combat":
			if ui.game != null:
				ui._refresh()
		"adventure":
			if ui.run != null:
				ui.show_run()
		"settings":
			ui.menus.show_settings()
			if ui.menus.settings_screen != null:
				ui.menus.settings_screen.set_tab("display")
		"menu":
			ui.menus.show_menu()
		"champion":
			ui.menus.show_champions(ui.menus.selected_champion)
		"world_map":
			ui.menus.world_map().show()
		"adventure_setup":
			ui.menus.adventure_setup().show()
		"constellation":
			ui.menus.show_constellation(ui.menus.selected_champion)
		"quests":
			ui.menus.show_quests()
		"modes":
			ui.menus.show_modes()
		"tutorials":
			ui.menus.show_tutorials()
		_:
			pass   # other pages fit their new shape the next time they are drawn

func toggle_fullscreen():
	if OS.has_feature("mobile") or ui.profile == null:
		return
	var settings = ui.profile.get("settings", {})
	ui.profile["settings"] = settings
	settings["window_mode"] = "borderless" if ui.window_mode(settings) == "windowed" else "windowed"
	SettingsModel.sync_legacy(settings)
	ui.save_profile()
	ui._apply_window(settings)
	if ui.screen == "settings" and ui.menus != null:
		ui.menus.show_settings()
