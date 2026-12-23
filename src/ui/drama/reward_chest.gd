extends Control
# A treasure you crack open yourself (Thomas, 2026-12-22): before the rewards of a treasure stop, a boss or a Weekly
# Cache show, the chest stands on the darkened page. Hold it and it strains, shakes and leaks light until the lid
# breaks; let go and it settles again. A quick tap (or Enter, or the back button) opens it by itself, so nothing
# ever waits on a held finger. The page under it is already built: opening only calls `then`.
#   due(offer kind, stop type)       which rewards come in a chest (pure)
#   charge_after(charge, held, dt)   how far it is (pure)
#   show_over(ui, page, words, then) puts one on a page
# main.chest_on() decides whether there are any (the setting, and only the real game: tools and tests press rewards).
signal cracked   # the lid has broken (gold_pour.gd waits for it)
const UITheme = preload("res://src/ui/ui_theme.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const CLOSED = "res://assets/vfx/drama/chest_closed.webp"
const OPEN = "res://assets/vfx/drama/chest_open.webp"
const HOLD = 0.85         # seconds of holding until the lid breaks (light: 0.5)
const UNWIND = 2.2        # it settles this much faster than it was charged
const TAP = 0.22          # a press shorter than this opens it by itself
const SHOWN = 0.75        # seconds the open chest stays before the rewards take over
const TICKS = [0.3, 0.6, 0.85]   # the lock gives a little at these points

var ui
var then = Callable()
var charge = 0.0
var held = false
var by_itself = false
var opened = false
var _pressed_ms = 0
var _next_tick = 0
var _chest
var _glow
var _words
var _time = 0.0
var _size = 300.0

static func due(kind: String, stop_type: String) -> bool:
	return kind in ["card", "power", "item", "relic", "loot", "upgrade"] and stop_type in ["treasure", "boss"]

static func charge_after(c: float, is_held: bool, dt: float, hold := HOLD) -> float:
	return clampf(c + (dt / hold if is_held else -dt * UNWIND / hold), 0.0, 1.0)

static func show_over(main_ui, words: String, when_open: Callable) -> Control:
	var c = load("res://src/ui/drama/reward_chest.gd").new()
	c.name = "RewardChest"
	c.ui = main_ui
	c.then = when_open
	c._build(words)
	return c

func _build(words: String):
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	z_index = 40
	ui.screen_root.add_child(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dark = ColorRect.new()
	dark.color = Color(0.01, 0.012, 0.035, 0.93)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	dark.position = Vector2(-600, -400)      # past the page's margins, to the window's own edges
	dark.size = Vector2(4000, 4000)
	_size = clampf(min(size.x, size.y) * 0.52, 220.0, 420.0) if size.y > 0 else 300.0
	_glow = Sprite2D.new()
	_glow.texture = Painted.texture("treasure_burst")
	_glow.material = CanvasItemMaterial.new()
	_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.modulate = Color(1.0, 0.8, 0.4, 0.0)
	add_child(_glow)
	_chest = Sprite2D.new()
	_chest.texture = load(CLOSED)
	add_child(_chest)
	_words = Label.new()
	_words.text = words
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.heading(_words, 24, UITheme.GOLD_BRIGHT, 4, 700)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_words)
	var how = Label.new()
	how.name = "How"
	how.text = "Hold to crack it open"
	how.mouse_filter = Control.MOUSE_FILTER_IGNORE
	how.add_theme_font_size_override("font_size", UITheme.fs(15))
	how.add_theme_color_override("font_color", UITheme.DIM)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(how)
	resized.connect(_place)
	_place()
	modulate.a = 0.0
	var t = create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.18)
	_chest.scale *= 0.8
	t.parallel().tween_property(_chest, "scale", Vector2.ONE * _scale(), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grab_focus.call_deferred()
	ui.sfx("land_2")
	Haptics.thump(7.0)

func _scale() -> float:
	return _size / _chest.texture.get_width()

func _place():
	var mid = size / 2 + Vector2(0, -10)
	_chest.position = mid
	_glow.position = mid
	if _glow.texture != null:
		_glow.scale = Vector2.ONE * _size * 2.1 / _glow.texture.get_width()
	_words.size = Vector2(size.x, 34)
	_words.position = Vector2(0, max(8.0, mid.y - _size * 0.5 - 62.0))
	var how = get_node("How")
	how.size = Vector2(size.x, 24)
	how.position = Vector2(0, min(size.y - 30.0, mid.y + _size * 0.5 + 14.0))

func _gui_input(e):
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch or e.is_action("ui_accept"):
		if e.is_echo():
			return
		accept_event()
		_press(e.is_pressed())

func _press(down: bool):
	if opened:
		return
	if down:
		held = true
		_pressed_ms = Time.get_ticks_msec()
	elif held:
		held = false
		if Time.get_ticks_msec() - _pressed_ms < TAP * 1000.0:
			by_itself = true

func _process(dt):
	if opened:
		return
	_time += dt
	charge = charge_after(charge, held or by_itself, dt, HOLD if Drama.full() else 0.5)
	var k = charge * charge
	_chest.position = size / 2 + Vector2(sin(_time * 71.0) * 9.0 * k, -10.0 + cos(_time * 83.0) * 5.0 * k)
	_chest.rotation = sin(_time * 59.0) * 0.045 * k
	_chest.modulate = Color(1.0 + 0.9 * k, 1.0 + 0.7 * k, 1.0 + 0.3 * k)
	_glow.modulate.a = 0.12 + 0.05 * sin(_time * 2.4) + 0.75 * k
	_glow.rotation = _time * 0.25
	if _next_tick < TICKS.size() and charge >= TICKS[_next_tick]:
		_next_tick += 1
		ui.sfx("heft_%d" % _next_tick)
		Haptics.thump(3.0 + 2.0 * _next_tick)
	elif charge <= 0.0:
		_next_tick = 0
	if charge >= 1.0:
		open()

func open():
	if opened:
		return
	opened = true
	cracked.emit()
	ui.sfx("chest")
	ui.sfx("reward")
	Haptics.pattern("chest", self)
	get_node("How").hide()
	_chest.texture = load(OPEN)
	_chest.rotation = 0.0
	_chest.position = size / 2 + Vector2(0, -10)
	_chest.modulate = Color(2.2, 2.0, 1.5) if Painted.flashes else Color(1.2, 1.15, 1.0)
	_chest.scale = Vector2.ONE * _scale() * 1.22
	var t = create_tween().set_parallel(true)
	t.tween_property(_chest, "scale", Vector2.ONE * _scale(), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_chest, "modulate", Color.WHITE, 0.45)
	t.tween_property(_glow, "modulate:a", 0.95, 0.1)
	t.tween_property(_glow, "scale", _glow.scale * 1.35, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var up = get_global_rect().position + _chest.position - Vector2(0, _size * 0.12)
	Painted.put(self, up - Vector2(0, _size * 0.2), {"el": "chest_sheet", "size": _size * 1.9, "s0": 0.9, "s1": 1.1, "life": 0.9, "in": 0.03, "glow": 1.3})
	Painted.put(self, up, {"el": "victory_rays", "tint": [1.0, 0.85, 0.5], "size": _size * 2.6, "s0": 0.4, "s1": 1.1, "spin": 30.0, "life": 1.0, "in": 0.08, "erode": [0.0, 1.0], "glow": 0.9})
	Painted.put(self, up, {"el": "spark", "tint": [1.0, 0.82, 0.4], "particles": Drama.pieces(46), "size": 16.0, "speed": [180.0, 620.0], "gravity": [0.0, 900.0], "angle": 48.0, "life": 1.2})
	t.chain().tween_interval(max(0.05, (SHOWN if Drama.full() else 0.45) - 0.45))
	t.chain().tween_callback(_finish)

# The rewards take over while the chest fades.
func _finish():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if then.is_valid():
		then.call()
	var t = create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.28)
	t.tween_callback(queue_free)
