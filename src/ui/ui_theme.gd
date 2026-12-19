extends RefCounted
# Shared look: deep navy panels, thin blue borders, a gold accent and an engraved serif display face
# (Cinzel, SIL Open Font License, assets/fonts). Colours and helpers live here so screens stay consistent.
const GOLD = Color("#e2b85a")
const GOLD_BRIGHT = Color("#f3d48a")
const GOLD_DIM = Color("#9a7a3a")
const GOLD_DEEP = Color("#6e5222")
const CAPTION = Color("#c09c52")   # small spaced caps above groups (GOLD_DIM was too faint for words)
const TEXT = Color("#ece6d6")
const DIM = Color("#aab2cf")   # lifted 2026-12-11 (UI review): small captions on navy were too faint
const FAINT = Color("#8f98c0")   # lifted 2026-12-11 (UI pass 4): hints and counts read at a glance
const LINE = Color("#1f2b5e")
const LINE_BRIGHT = Color("#3a4a8c")
# astralab-style page parts (measured from its screens, 2026-12-06): panel rims, button boxes, fields
const RIM = Color(0.80, 0.82, 0.92, 0.30)       # a panel's pale rim
const BOX_FILL = Color("#0c112a")               # a quiet button or unpicked choice box
const BOX_RIM = Color("#37406b")
const CHOSEN_FILL = Color("#1f1f34")            # a picked choice box (warm dark under a gold rim)
const CTA_FILL = Color("#171f48")               # START / PLAY: navy under a gold rim
const FIELD_FILL = Color("#070a1e")
const FIELD_RIM = Color("#2c3563")
const READY = Color("#5fd39a")                  # the green "Ready" dot
const GOOD = Color(0.45, 0.95, 0.60)
const BAD = Color(1.0, 0.45, 0.45)
const FONT_PATH = "res://assets/fonts/Cinzel.ttf"
const SYMBOLS_PATH = "res://assets/fonts/DejaVuSans.ttf"

static var _fonts = {}
# Accessibility (settings, applied by main.apply_settings):
static var text_scale = 1.0      # card text size: 1.0, 1.15 or 1.3
static var ui_scale = 1.0        # menu and panel text size (labels, buttons): 0.9 to 1.25
static var colour_mode = "standard"   # standard, red_green, blue_yellow or high_contrast (settings_model.gd)
static var sweetheart = false   # Girlfriend mode: playable cards glow pink (standard palette only)
static var colour_safe = false   # any palette other than standard: gains, losses and glows avoid red/green pairs
static var reduced_motion = false  # no hover tweens, screen fades or shakes

const GOOD_SAFE = Color("#6cc4ff")
const BAD_SAFE = Color("#ffb347")
const MARKS = {"playable": Color(0.40, 0.95, 0.55), "selected": Color("#e2b85a"), "target": Color(0.40, 0.82, 1.0),
	"committed": Color(1.0, 0.55, 0.18)}
# Colour-safe marks keep playable, target and committed apart by brightness and hue, without red/green.
const MARKS_SAFE = {"playable": Color("#4fb0ff"), "selected": Color("#ffe08a"), "target": Color("#f0f0ff"),
	"committed": Color("#ff9a2e")}
# Blue-yellow safe (tritan): red and cyan stay apart where blue/yellow and blue/green do not.
const PALETTES = {
	"red_green": {"good": GOOD_SAFE, "bad": BAD_SAFE, "marks": MARKS_SAFE},
	"blue_yellow": {"good": Color("#3fe0e0"), "bad": Color("#ff5a7a"),
		"marks": {"playable": Color("#3fe0e0"), "selected": Color("#ff9ad0"), "target": Color("#ffffff"), "committed": Color("#ff4060")}},
	"high_contrast": {"good": Color("#7dff9a"), "bad": Color("#ff6060"),
		"marks": {"playable": Color("#00ff66"), "selected": Color("#ffff00"), "target": Color("#00e5ff"), "committed": Color("#ff3d00")}},
}

static func set_colour_mode(mode):
	colour_mode = mode if PALETTES.has(mode) else "standard"
	colour_safe = colour_mode != "standard"

static func good() -> Color:
	if PALETTES.has(colour_mode):
		return PALETTES[colour_mode]["good"]
	return GOOD_SAFE if colour_safe else Color(0.55, 1.0, 0.62)

static func bad() -> Color:
	if PALETTES.has(colour_mode):
		return PALETTES[colour_mode]["bad"]
	return BAD_SAFE if colour_safe else Color(1.0, 0.42, 0.42)

static func mark_color(name) -> Color:
	if sweetheart and name == "playable" and colour_mode == "standard":
		return Color("#ff8fc8")   # GirlfriendMode.PINK
	if PALETTES.has(colour_mode):
		return PALETTES[colour_mode]["marks"].get(name, Color.WHITE)
	return (MARKS_SAFE if colour_safe else MARKS).get(name, Color.WHITE)

# A menu font size after the interface text size setting.
static func fs(size) -> int:
	if phone_pages:
		# phones: everything 12% bigger, and small print (hints, captions, chips) lifted towards PHONE_MIN_TEXT,
		# about 10 sp on a 6.5 inch phone, so nothing is left at the 6-7 sp the PC sizes come out at there
		return int(round(max(size * PHONE_TEXT, min(size * 1.35, PHONE_MIN_TEXT)) * ui_scale))
	if phone_battle and size < PHONE_BATTLE_MIN_TEXT:
		# a battle on the phone layout keeps the PC table, but its small print is lifted (deck counts, hints)
		return int(round(min(size * 1.3, PHONE_BATTLE_MIN_TEXT) * ui_scale))
	return int(round(size * ui_scale))
static var phone = false   # the phone layout (SettingsModel.phone_on): pages on a smaller canvas, bigger letters and buttons
static var phone_pages = false   # ...and the screen now is a page (not a battle or a making tool, which keep the PC canvas)
static var phone_battle = false   # a battle shown with the phone layout on (PC table, bigger small print and controls)
static var upright = false   # the phone layout on a screen taller than wide (main.fit_canvas): pages and the battle are 600 wide
const PHONE_BATTLE_MIN_TEXT = 12.0
const PHONE_TEXT = 1.12    # SettingsModel.PHONE_TEXT (a test keeps them equal)
const PHONE_MIN_TEXT = 15.0
static var touch = false   # set by main on touch screens (TouchInput.is_touch()): taller chips, tabs and Back
                           # buttons; TouchInput.adapt gives every other button at least TouchInput.MIN_BUTTON_H

# The display face at a weight (400-900) and letter spacing in pixels. Null if the font file is missing.
static func display(weight = 700, spacing = 1) -> Variant:
	var key = "%d_%d" % [weight, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var base = _base_font()
	if base == null:
		return null
	var v = FontVariation.new()
	v.base_font = base
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	v.spacing_glyph = spacing
	_fonts[key] = v
	return v

# The display face keeps a picture sheet of its letters for every weight, letter spacing and size it has drawn (each
# FontVariation spacing is its own cache in Godot, and every size starts a new sheet of at least 256x256). Over the
# menus, lists and a battle that came to ~410 sheets and ~80 MB in memory, plus the same again on the graphics side
# (2026-12-09, Thomas: "the amount of ram usage is too high"). A new screen trims them once past the limit: the
# letters the new screen shows are drawn again on its first frame (a few milliseconds), and the rest are let go.
# (A signed-distance font would keep one sheet per weight, but it drew small text heavier and lost word spaces.)
const FONT_SIZE_CACHE_LIMIT = 120
static func trim_font_cache(limit = FONT_SIZE_CACHE_LIMIT) -> bool:
	var f = _fonts.get("base")
	if not f is FontFile:
		return false
	var n = 0
	for c in range(f.get_cache_count()):
		n += f.get_size_cache_list(c).size()
	if n <= limit:
		return false
	for c in range(f.get_cache_count()):
		f.clear_size_cache(c)
	return true

static func _base_font() -> Variant:
	if _fonts.has("base"):
		return _fonts["base"]
	var f = _font_file(FONT_PATH)
	if f != null:
		_with_symbols(f)
	_fonts["base"] = f
	return f

static func _font_file(path) -> Variant:
	if ResourceLoader.exists(path):
		return load(path)
	if FileAccess.file_exists(path):
		var f = FontFile.new()
		f.data = FileAccess.get_file_as_bytes(path)
		return f
	return null

# The symbols font (DejaVu Sans, free licence, assets/fonts): the fallback for characters the display font and
# the engine's text font lack, such as the diamond between a card's keywords, stars and the crossed swords.
# Without it every text holding one made the engine search the device's own fonts each time the text was
# measured (about a millisecond a time on a PC), and the symbol's look depended on the device.
static func symbols() -> Variant:
	if not _fonts.has("symbols"):
		_fonts["symbols"] = _font_file(SYMBOLS_PATH)
	return _fonts["symbols"]

static func _with_symbols(font):
	var sym = symbols()
	if font == null or sym == null or font == sym:
		return
	var list = font.fallbacks
	if not list.has(sym):
		list.append(sym)
		font.fallbacks = list

static func box(bg, border, width = 1, radius = 8):
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.anti_aliasing = true
	return s

static func glow_box(bg, border, glow, width = 1, radius = 8, glow_size = 8):
	var s = box(bg, border, width, radius)
	s.shadow_color = glow
	s.shadow_size = glow_size
	return s

static func panel_box(radius = 8):
	var s = box(Color(0.055, 0.075, 0.18, 0.88), RIM, 1, radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 14
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s

static func build():
	var t = Theme.new()
	_with_symbols(ThemeDB.fallback_font)   # texts in the engine's own font find symbols here too
	var btn_font = display(600, 1)
	t.set_color("font_color", "Label", TEXT)
	for cls in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, GOLD_BRIGHT)
		t.set_color("font_pressed_color", cls, GOLD)
		t.set_color("font_focus_color", cls, TEXT)
		t.set_color("font_hover_pressed_color", cls, GOLD_BRIGHT)
		t.set_color("font_disabled_color", cls, Color("#4f5878"))
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
	if btn_font != null:
		t.set_font("font", "Button", btn_font)
		t.set_font("font", "OptionButton", btn_font)
	t.set_font_size("font_size", "Button", fs(15))
	t.set_font_size("font_size", "OptionButton", fs(14))
	t.set_default_font_size(fs(16))
	t.set_stylebox("normal", "Button", box(BOX_FILL, BOX_RIM, 1, 5))
	t.set_stylebox("hover", "Button", glow_box(Color("#121a40"), GOLD, Color(GOLD, 0.22), 1, 5, 6))
	t.set_stylebox("pressed", "Button", box(CHOSEN_FILL, GOLD, 1, 5))
	t.set_stylebox("hover_pressed", "Button", box(CHOSEN_FILL, GOLD_BRIGHT, 1, 5))
	t.set_stylebox("disabled", "Button", box(Color(0.03, 0.05, 0.14, 0.7), Color("#1a2246"), 1, 5))
	t.set_stylebox("panel", "PanelContainer", panel_box())
	# Drop-downs (astralab's select): a pale rim on a navy fill, room on the left, a gold chevron on the right.
	t.set_stylebox("normal", "OptionButton", select_box(Color(0.85, 0.87, 0.95, 0.72)))
	t.set_stylebox("hover", "OptionButton", select_box(GOLD, Color("#18204e")))
	t.set_stylebox("pressed", "OptionButton", select_box(GOLD, Color("#18204e")))
	t.set_stylebox("hover_pressed", "OptionButton", select_box(GOLD_BRIGHT, Color("#18204e")))
	t.set_stylebox("disabled", "OptionButton", select_box(Color("#1a2246"), Color(0.03, 0.05, 0.14, 0.7)))
	t.set_icon("arrow", "OptionButton", chevron_icon(GOLD))
	t.set_constant("arrow_margin", "OptionButton", 12)
	# Number fields: the same chevrons, up and down (Godot 4.3+ SpinBox icons).
	for st in ["", "_hover", "_pressed", "_disabled"]:
		var col = Color(GOLD, 0.35) if st == "_disabled" else (GOLD_BRIGHT if st != "" else GOLD)
		t.set_icon("up" + st, "SpinBox", chevron_icon(col, true))
		t.set_icon("down" + st, "SpinBox", chevron_icon(col))
	t.set_color("font_disabled_color", "OptionButton", Color("#4f5878"))
	var popup = box(Color("#0a1230"), LINE_BRIGHT, 1, 6)
	popup.shadow_color = Color(0, 0, 0, 0.5)
	popup.shadow_size = 10
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", box(Color("#18265e"), Color(0, 0, 0, 0), 0, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", GOLD_BRIGHT)
	for cls in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", cls, box(FIELD_FILL, FIELD_RIM, 1, 4))
		t.set_stylebox("focus", cls, box(FIELD_FILL, GOLD, 1, 4))
		t.set_stylebox("read_only", cls, box(FIELD_FILL, LINE, 1, 4))
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_placeholder_color", cls, FAINT)
		t.set_color("caret_color", cls, GOLD)
		t.set_color("selection_color", cls, Color(GOLD, 0.3))
	t.set_stylebox("panel", "TooltipPanel", box(Color("#0a1230"), GOLD_DIM, 1, 6))
	t.set_color("font_color", "TooltipLabel", TEXT)
	# Scroll bars: astralab's slim rails (about 8 px; 12 on touch screens, where fingers drag the list itself).
	for cls in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", cls, rail_box(Color(0, 0, 0, 0.18), cls == "VScrollBar"))
		t.set_stylebox("grabber", cls, rail_box(Color("#3a4a8c"), cls == "VScrollBar"))
		t.set_stylebox("grabber_highlight", cls, rail_box(GOLD_DIM, cls == "VScrollBar"))
		t.set_stylebox("grabber_pressed", cls, rail_box(GOLD, cls == "VScrollBar"))
	t.set_stylebox("background", "ProgressBar", box(Color("#060c24"), LINE, 1, 4))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, GOLD, 0, 4))
	t.set_color("font_color", "ProgressBar", TEXT)
	# Check boxes: a clear box when off, a gold box with a dark tick when on (the default icons are hard to see on navy).
	var off = check_icon(false, true)
	var on = check_icon(true, true)
	for cls in ["CheckBox"]:
		t.set_icon("unchecked", cls, off)
		t.set_icon("checked", cls, on)
		t.set_icon("unchecked_disabled", cls, check_icon(false, false))
		t.set_icon("checked_disabled", cls, check_icon(true, false))
		t.set_stylebox("normal", cls, StyleBoxEmpty.new())
		t.set_stylebox("hover", cls, StyleBoxEmpty.new())
		t.set_stylebox("pressed", cls, StyleBoxEmpty.new())
		t.set_stylebox("hover_pressed", cls, StyleBoxEmpty.new())
	# Switches (CheckButton): astralab's gold pill with a pale knob; a dark pill with a dim knob when off.
	t.set_icon("checked", "CheckButton", switch_icon(true, true))
	t.set_icon("unchecked", "CheckButton", switch_icon(false, true))
	t.set_icon("checked_disabled", "CheckButton", switch_icon(true, false))
	t.set_icon("unchecked_disabled", "CheckButton", switch_icon(false, false))
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	return t

const RAIL = 4        # half a scroll bar's width (PC)
const RAIL_TOUCH = 6
static func rail_box(fill: Color, vertical: bool) -> StyleBoxFlat:
	var s = box(fill, Color(0, 0, 0, 0), 0, 4)
	var half = RAIL_TOUCH if touch else RAIL
	if vertical:
		s.content_margin_left = half
		s.content_margin_right = half
		s.content_margin_top = 0
		s.content_margin_bottom = 0
	else:
		s.content_margin_top = half
		s.content_margin_bottom = half
		s.content_margin_left = 0
		s.content_margin_right = 0
	return s

# A drop-down's box: SELECT_FILL inside a 1 px rim, with room for the text and the chevron.
const SELECT_FILL = Color("#121a44")
static func select_box(rim: Color, fill: Color = SELECT_FILL) -> StyleBoxFlat:
	var s = box(fill, rim, 1, 4)
	s.content_margin_left = 14
	s.content_margin_right = 10
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

# A 12 x 8 chevron pointing down (drawn at 4x, then shrunk for soft edges): the drop-down arrow.
# Icons drawn pixel by pixel in script are made once per look (every drop-down and switch asked for its own:
# 3 ms each, dozens per screen).
static var _icons = {}

static func chevron_icon(color: Color, up = false) -> ImageTexture:
	var key = "chev|%s|%s" % [color.to_html(), up]
	if not _icons.has(key):
		_icons[key] = _chevron_icon(color, up)
	return _icons[key]

static func _chevron_icon(color: Color, up = false) -> ImageTexture:
	var k = 4
	var w = 12
	var h = 8
	var img = Image.create(w * k, h * k, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var a = Vector2(1.5, 2.0) * k
	var m = Vector2(6.0, 6.2) * k
	var b = Vector2(10.5, 2.0) * k
	var half = 0.95 * k
	for y in range(h * k):
		for x in range(w * k):
			var p = Vector2(x + 0.5, y + 0.5)
			if min(_seg_dist(p, a, m), _seg_dist(p, m, b)) <= half:
				img.set_pixel(x, y, color)
	if up:
		img.flip_y()
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab = b - a
	var t = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

# A 36 x 20 switch drawn in code: a rounded track and a round knob (right and gold when on).
static func switch_icon(on, enabled = true) -> ImageTexture:
	var key = "switch|%s|%s" % [bool(on), bool(enabled)]
	if not _icons.has(key):
		_icons[key] = _switch_icon(on, enabled)
	return _icons[key]

static func _switch_icon(on, enabled = true) -> ImageTexture:
	var w = 36
	var h = 20
	var img = Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)   # drawn at 2x, then halved: soft edges
	img.fill(Color(0, 0, 0, 0))
	var track = GOLD if on else Color("#1a2148")
	var rim = GOLD_BRIGHT if on else Color("#46507e")
	var knob = Color("#fbf3dc") if on else Color("#9aa3c4")
	if not enabled:
		track = Color(track, 0.4)
		rim = Color(rim, 0.4)
		knob = Color(knob, 0.5)
	var r = h   # track radius at 2x
	for y in range(h * 2):
		for x in range(w * 2):
			var cx = clamp(x, r, w * 2 - r)
			var d = Vector2(x - cx, y - r).length()
			if d <= r - 0.5:
				img.set_pixel(x, y, rim if d > r - 3 else track)
	var kc = Vector2(w * 2 - r, r) if on else Vector2(r, r)
	for y in range(h * 2):
		for x in range(w * 2):
			if Vector2(x, y).distance_to(kc) <= r - 6:
				img.set_pixel(x, y, knob)
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)

# ---------- styling helpers ----------
# Engraved serif heading.
# The title bar across the top of a screen: a dark strip with a gold hairline along its bottom.
static func title_bar() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.043, 0.063, 0.18, 0.92)
	s.border_color = Color(GOLD, 0.45)
	s.border_width_bottom = 1
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

# A glass panel: dark, see-through, with a thin pale rim (gold and warmer when chosen).
static func glass(chosen = false, radius = 10) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(CHOSEN_FILL, 0.92) if chosen else Color(0.055, 0.075, 0.18, 0.88)
	s.border_color = Color(GOLD, 0.9) if chosen else RIM
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.anti_aliasing = true
	return s

# A section title: small gold caps with an optional count, and a fine line running on to the right.
class SectionTitle extends HBoxContainer:
	func _init(text = "", count = ""):
		add_theme_constant_override("separation", 10)
		var l = Label.new()
		l.text = str(text).to_upper()
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color("#e2b85a"))
		var f = preload("res://src/ui/ui_theme.gd").display(700, 3)
		if f != null:
			l.add_theme_font_override("font", f)
		add_child(l)
		if str(count) != "":
			var c = Label.new()
			c.text = str(count)
			c.add_theme_font_size_override("font_size", 12)
			c.add_theme_color_override("font_color", Color("#8f97b8"))
			add_child(c)
		var line = ColorRect.new()
		line.color = Color(0.89, 0.72, 0.35, 0.28)
		line.custom_minimum_size = Vector2(0, 1)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(line)

static func heading(label, font_size = 28, color = GOLD, spacing = 3, weight = 700):
	var f = display(weight, spacing)
	if f != null:
		label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", fs(font_size))
	label.add_theme_color_override("font_color", color)
	if label is Label:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label

# The upright phone layout (600 wide): a heading that would widen the page takes a second line instead.
static func upright_wrap(label):
	if upright and phone_pages and label is Label:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = max(label.custom_minimum_size.x, 1.0)
	return label

# Small spaced caps label used above groups ("MODE", "COST", "FACTION").
static func caption(label, color = CAPTION):
	return heading(label, 13, color, 2, 700)

# Underlined tab: gold text and a gold underline when active.
static func tab(b, active):
	b.set_meta("sfx", "tab")   # main._click plays the tab tick for it
	var on = StyleBoxFlat.new()
	on.bg_color = Color(0, 0, 0, 0)
	on.border_color = GOLD if active else Color(0, 0, 0, 0)
	on.border_width_bottom = 2
	on.content_margin_left = 14
	on.content_margin_right = 14
	on.content_margin_top = 12 if touch else 8
	on.content_margin_bottom = 12 if touch else 8
	var hover = on.duplicate()
	hover.border_color = GOLD_DIM if not active else GOLD
	for state in ["normal", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, on)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	b.add_theme_color_override("font_color", GOLD if active else Color("#aab2d4"))
	var f = display(700, 3)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", fs(15))
	return b

# Rounded filter chip ("pill").
static func chip(b, active):
	var s = box(Color(GOLD, 0.12) if active else Color(0, 0, 0, 0), GOLD if active else Color("#3a4677"), 1, 14)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	var h = s.duplicate()
	h.border_color = GOLD
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("pressed", s)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("hover_pressed", h)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", fs(13))
	b.add_theme_color_override("font_color", GOLD if active else Color("#c8cde6"))
	b.custom_minimum_size = Vector2(0, 40 if touch else 26)
	b.set_meta("chip", true)   # TouchInput.fit_tap: the phone layout gives chips a little less than a button
	return b

# Compact "< BACK" style button used at the top-left of every screen.
static func back(b):
	b.text = "<  BACK"
	b.set_meta("back", true)   # the Android back gesture presses it (TouchInput.go_back)
	var f = display(700, 3)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", fs(12))
	b.add_theme_color_override("font_color", Color("#aab2d4"))
	var n = box(Color("#0f122b"), Color("#383f60"), 1, 3)
	n.content_margin_left = 12
	n.content_margin_right = 14
	b.add_theme_stylebox_override("normal", n)
	var h = n.duplicate()
	h.border_color = GOLD
	b.add_theme_stylebox_override("hover", h)
	b.custom_minimum_size = Vector2(110, 48) if touch else Vector2(84, 32)
	return b


# Big call-to-action (gold border, warm glow).
# astralab's START / PLAY: tracked serif caps on navy inside a thin gold rim, a soft glow on hover.
static func primary(b):
	var n = glow_box(CTA_FILL, Color("#eaca7a"), Color(GOLD, 0.10), 1, 3, 6)
	n.content_margin_left = 18
	n.content_margin_right = 18
	b.add_theme_stylebox_override("normal", n)
	var h = glow_box(Color("#1f2a5e"), GOLD_BRIGHT, Color(GOLD, 0.35), 1, 3, 12)
	h.content_margin_left = 18
	h.content_margin_right = 18
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_color_override("font_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_hover_color", Color("#fff0c4"))
	var f = display(700, 4)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", fs(16))   # Cinzel draws lower case as small caps, as astralab's buttons read
	b.set_meta("primary", true)   # the page's main button: where the keyboard starts (KeyNav)
	return b

# A picked / unpicked choice box (astralab's "VS BOT" and "HOTSEAT" mode boxes): serif caps in a box.
static func choice_box(b, chosen):
	var n = box(CHOSEN_FILL if chosen else BOX_FILL, Color("#f0d58a") if chosen else BOX_RIM, 1, 3)
	n.content_margin_left = 18
	n.content_margin_right = 18
	n.content_margin_top = 12
	n.content_margin_bottom = 12
	if chosen:
		n.shadow_color = Color(GOLD, 0.18)
		n.shadow_size = 8
	var h = n.duplicate()
	h.border_color = GOLD_BRIGHT if chosen else GOLD
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("hover_pressed", h)
	var f = display(700, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", fs(16))
	b.add_theme_color_override("font_color", GOLD_BRIGHT if chosen else TEXT)
	return b

# A choice on a story page (event outcomes, trader services) as astralab's choice box: the title over a smaller
# line of what it does (detail), a quiet rim that turns gold on a warm fill under the pointer. The button keeps its
# whole text (tools and tests find choices by it) but draws its own two lines instead.
static func option_box(b, title, detail = "", detail_color = GOLD):
	choice_box(b, false)
	var h = b.get_theme_stylebox("hover").duplicate()
	h.bg_color = CHOSEN_FILL
	h.border_color = Color("#f0d58a")
	h.shadow_color = Color(GOLD, 0.2)
	h.shadow_size = 8
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("hover_pressed", h)
	var off = b.get_theme_stylebox("normal").duplicate()
	off.bg_color = Color(BOX_FILL, 0.6)
	off.border_color = Color(BOX_RIM, 0.5)
	b.add_theme_stylebox_override("disabled", off)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color(0, 0, 0, 0))
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if str(b.tooltip_text) == "":
		b.tooltip_text = b.text   # the words show in the labels below (trimmed when narrow); the whole line on hover
	b.custom_minimum_size.y = 58 if detail != "" else 44
	var m = MarginContainer.new()
	m.name = "OptionText"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 18)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(m)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var t = Label.new()
	t.name = "OptionTitle"
	t.text = title
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var f = display(700, 1)
	if f != null:
		t.add_theme_font_override("font", f)
	t.add_theme_font_size_override("font_size", fs(16))
	t.add_theme_color_override("font_color", TEXT if not b.disabled else FAINT)
	v.add_child(t)
	if detail != "":
		var d = Label.new()
		d.name = "OptionDetail"
		d.text = detail
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		d.add_theme_font_size_override("font_size", fs(13))
		d.add_theme_color_override("font_color", detail_color if not b.disabled else FAINT)
		v.add_child(d)
	b.mouse_entered.connect(func(): t.add_theme_color_override("font_color", GOLD_BRIGHT if not b.disabled else FAINT))
	b.mouse_exited.connect(func(): t.add_theme_color_override("font_color", TEXT if not b.disabled else FAINT))
	return b

# "Bleed on the altar (lose 3 Nexus health, choose a power)" -> ["Bleed on the altar", "Lose 3 Nexus health, choose a power"]
static func split_option(text) -> Array:
	text = str(text).strip_edges()
	var i = text.find(" (")
	if i <= 0 or not text.ends_with(")"):
		return [text, ""]
	var rest = text.substr(i + 2, text.length() - i - 3).strip_edges()
	return [text.substr(0, i), rest.substr(0, 1).to_upper() + rest.substr(1)]

# A 22-pixel check box icon drawn in code: a rounded outline, filled gold with a tick when checked.
static func check_icon(checked, enabled = true) -> ImageTexture:
	var key = "check|%s|%s" % [bool(checked), bool(enabled)]
	if not _icons.has(key):
		_icons[key] = _check_icon(checked, enabled)
	return _icons[key]

static func _check_icon(checked, enabled = true) -> ImageTexture:
	var n = 22
	var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var border = (GOLD if checked else LINE_BRIGHT.lightened(0.25)) if enabled else Color("#2a3360")
	var fill = (GOLD if checked else Color("#060c24")) if enabled else Color("#0a1030")
	for y in range(n):
		for x in range(n):
			# Rounded square: skip the corner pixels outside a radius of 4.
			var cx = clamp(x, 4, n - 5)
			var cy = clamp(y, 4, n - 5)
			var d = Vector2(x - cx, y - cy).length()
			if d > 4.5:
				continue
			var edge = x < 2 or y < 2 or x > n - 3 or y > n - 3 or d > 3.0
			img.set_pixel(x, y, border if edge else fill)
	if checked:
		var tick = Color("#1a1206") if enabled else Color("#4f5878")
		var pts = [Vector2(5, 11), Vector2(9, 15), Vector2(17, 6)]
		for seg in [[pts[0], pts[1]], [pts[1], pts[2]]]:
			for i in range(41):
				var p = seg[0].lerp(seg[1], i / 40.0)
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						if abs(dx) + abs(dy) <= 1:
							img.set_pixel(clamp(int(round(p.x)) + dx, 0, n - 1), clamp(int(round(p.y)) + dy, 0, n - 1), tick)
	return ImageTexture.create_from_image(img)

# "1 star crystal", "2 star crystals": a counted word in the singular for one (UI pass 28: quest and end-of-run
# rewards said "1 Nova crystals"). Words that don't count (stardust, XP) and words not ending in "s" stay as they are.
# A whole number with thousands marks for the eye: 50024 -> "50,024" (UX round 2: big currency totals).
static func amount(n: int) -> String:
	var digits = str(abs(n))
	var out = ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out

static func counted(n: int, word: String) -> String:
	var w = word
	if n == 1 and w.ends_with("s") and not w.to_lower().ends_with("xp") and not w.ends_with("ss"):
		w = w.substr(0, w.length() - 1)
	return "%d %s" % [n, w]
