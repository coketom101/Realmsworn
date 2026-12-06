extends SceneTree
# Dev tool: checks that the PC game is drawn exactly where its clicks land, for each window shape it may get (full
# screen 1920x1080 first, as on Thomas's PC). Needs a real X screen and ImageMagick's `import`:
#   xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --audio-driver Dummy -s tools/fullscreen_click_check.gd -- [out dir]
# For each shape it resizes the window the way the OS does when the game goes full screen, then compares what the
# X screen shows (captured with `import`) with the game's own picture placed where input says it is
# (Window.get_final_transform, which turns clicks into game positions). Before the 0.41 fix, changing the content
# scale inside size_changed left the picture squeezed between side bars (10% narrower, 96 px in at 1920x1080) while
# clicks used the full window. Then it clicks a button where it is drawn and checks the button took it, and last
# compares a battle and the card library (card art) at 1920x1080. With an out dir it saves what the screen showed.
# Prints one "ok"/"FAIL" line per check and "fullscreen click check: N failures".
const SettingsModel = preload("res://src/ui/settings_model.gd")
# Starts from a 1280x800 window (the old default), as the game does before the OS hands it the full screen.
const SHAPES = [Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(1024, 768), Vector2i(2560, 1080), Vector2i(1280, 800), Vector2i(1920, 1080)]
const MAX_DIFF = 0.02   # mean colour difference (0..1) allowed between the screen and the game's picture

var ui
var out = ""
var failures = 0
var frame = 0
var steps = []
var at = 0
var wait = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://fullscreen_click_profiles"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fullscreen_click_profiles/default.json"))
	root.add_child(ui)
	current_scene = ui   # the real game (main.owns_window), so it fits itself to each window shape
	steps.append(_start)
	for i in range(SHAPES.size()):
		steps.append(_resize.bind(SHAPES[i]))
		steps.append(_compare.bind(SHAPES[i], "%d_menu" % i))
		steps.append(_click.bind(SHAPES[i]))
		steps.append(_click_done.bind(SHAPES[i]))
	# then card art on a battle and in the card library, at the last shape (1920x1080 full screen)
	for scenario in ["combat", "cards"]:
		steps.append(_scene.bind(scenario))
		steps.append(_compare.bind(SHAPES[-1], scenario))

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _process(_delta):
	frame += 1
	if frame < 5 or frame < wait:
		return false
	if at >= steps.size():
		print("fullscreen click check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
		return true
	steps[at].call()
	at += 1
	wait = frame + 20
	return false

func _start():
	# (a bare Xvfb has no window manager: full screen never resizes the window, so do what the OS would do)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	root.size = SettingsModel.LAYOUT_SIZE
	DisplayServer.window_set_position(Vector2i.ZERO)

func _resize(shape):
	ui.show_menu()
	root.size = shape

func _scene(scenario):
	ui.screenshot_setup(scenario)

func _compare(shape, label):
	var path = ProjectSettings.globalize_path("user://fullscreen_click_screen.png")
	var code = OS.execute("import", ["-window", "root", path])
	if code != 0:
		check(false, "capture the X screen with ImageMagick import (exit %d)" % code)
		return
	var screen = Image.load_from_file(path)
	var game = root.get_texture().get_image()
	var origin = Vector2i(root.get_final_transform().origin)   # where input puts the game's top left corner
	var area = Rect2i(DisplayServer.window_get_position() + origin, game.get_size())
	check(Rect2i(Vector2i.ZERO, screen.get_size()).encloses(area), "%s: the window fits on the X screen (%s)" % [shape, area])
	var shown = screen.get_region(area)
	shown.convert(game.get_format())
	var diff = _difference(shown, game)
	check(diff <= MAX_DIFF, "%s: the screen shows the game where clicks land (difference %.3f)" % [shape, diff])
	if out != "":
		screen.get_region(Rect2i(DisplayServer.window_get_position(), shape)).save_png("%s/%s_%dx%d.png" % [out, label, shape.x, shape.y])

# Mean colour difference of two pictures of the same size, on a coarse grid (moving stars and shine are noise).
func _difference(a: Image, b: Image) -> float:
	var w = 160
	var h = int(round(160.0 * a.get_height() / a.get_width()))
	a.resize(w, h, Image.INTERPOLATE_BILINEAR)
	b.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var total = 0.0
	for y in range(h):
		for x in range(w):
			var p = a.get_pixel(x, y)
			var q = b.get_pixel(x, y)
			total += (abs(p.r - q.r) + abs(p.g - q.g) + abs(p.b - q.b)) / 3.0
	return total / (w * h)

var _target = null

# Clicks the right-most home tile (furthest from the middle, so an offset shows most) at its drawn centre.
func _click(shape):
	_target = null
	for name in ["HomeTileQuests", "HomeTileChampions", "Menu_settings"]:
		var c = ui.screen_root.find_child(name, true, false)
		if c != null and c.is_visible_in_tree() and (_target == null or c.get_global_rect().end.x > _target.get_global_rect().end.x):
			_target = c
	if _target == null:
		check(false, "%s: a home button to click" % shape)
		return
	_target.set_meta("fc_pressed", false)
	if _target is BaseButton and not _target.pressed.is_connected(_on_pressed):
		_target.pressed.connect(_on_pressed.bind(_target))
	# the drawn centre in window pixels, through the same transform the screen comparison checked
	var at_px = root.get_final_transform() * _target.get_global_rect().get_center()
	for down in [true, false]:
		var m = InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = at_px
		m.global_position = at_px
		m.pressed = down
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(m)

func _on_pressed(c):
	c.set_meta("fc_pressed", true)

func _click_done(shape):
	if _target == null or not is_instance_valid(_target):
		check(ui.screen != "menu", "%s: clicking the button where it is drawn opened its screen (%s)" % [shape, ui.screen])
	else:
		check(_target.get_meta("fc_pressed", false) or ui.screen != "menu", "%s: clicking %s where it is drawn pressed it" % [shape, _target.name])
