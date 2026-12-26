extends RefCounted
# The reward helper on screen (2026-12-25, Thomas: "each card you're offered says in one line why it suits your deck,
# or why it doesn't"): one line with a coloured mark under every choice of a reward, shop or draft page. What it says is
# worked out by src/adventure/reward_reasons.gd; this file only shows it. `host` is the AdventureScreens.
# The line takes the place of the SYNERGY and BOND UP ribbons and of the draft's empty note. Setting "reward_helper"
# (Gameplay > Advanced, on unless switched off); off, those ribbons are back. The guided adventure has its own guide.
# On a reward page the line must stand inside its choice's own place of the row "RewardRow": RewardReveal hides what
# stands beside a card that is still face down (companions), so the line never gives a hidden card away.
const Reasons = preload("res://src/adventure/reward_reasons.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

# tone: [the mark's and rim's colour, the letters' colour]
const TONES = {"good": [Color("#6fdc8c"), Color("#e4f7e4")], "fair": [Color("#d9b566"), Color("#e6dfd0")], "poor": [Color("#d9705f"), Color("#d9c3bf")]}
const HEADS = {"good": "This suits your deck", "fair": "This could work", "poor": "This doesn't suit your deck yet"}

var host

func _init(screens):
	host = screens

func on() -> bool:
	var run = host.run()
	if run == null or run.state.has("guided"):
		return false
	return bool(SettingsModel.value(host.ui.profile.get("settings", {}) if host.ui.profile != null else {}, "reward_helper"))

# The reason for one choice, {} when there is none. `extra`, `gild`: the items an offered card arrives with.
func reason(kind, option, extra := "", gild := "") -> Dictionary:
	if not on():
		return {}
	var opts = {"bonds": host.bonds_live() and not host.db().deck_bonds.is_empty()}
	if str(kind) == "card":
		opts["copies"] = host.run().card_copies(option)
		opts["arrives"] = host.arrival(option, extra, gild)
	elif str(kind) == "upgrade":   # with two versions to choose from, only what holds for both
		opts["card_only"] = host.AdventureRunScript.upgrade_versions(option).size() > 1
	return Reasons.of(host.run(), kind, option, opts)

# The reasons as words for a hover panel or a tap: what it comes to, then every reason found.
static func words(r: Dictionary) -> String:
	if r.is_empty():
		return ""
	return "%s:\n%s" % [HEADS[r["tone"]], "\n".join(PackedStringArray(r["more"].map(func(t): return "\u2022 " + t)))]

# `detail` (a choice's hover text) with the reasons on top.
static func with_words(r: Dictionary, detail: String) -> String:
	return detail if r.is_empty() else "%s\n\n%s" % [words(r), detail]

# Adds the line under a choice, `width` wide; null when there is nothing to say. `lines`: how many lines the words may
# take; every choice of a row passes the same number, so the row stays level. `bare`: no plate (it stands on one).
func add(parent, r: Dictionary, width: float, lines := 1, letters := 0, bare := false) -> Variant:
	if r.is_empty():
		return null
	var l = Line.new().setup(r, width, lines, letters if letters > 0 else usual_letters(), bare)
	parent.add_child(l)
	return l

static func usual_letters() -> int:
	return 12 if UITheme.phone_pages else 14

# How many lines (1 or 2) the longest of a row's reasons takes at `width`: the same for every choice of the row.
static func lines_for(reasons: Array, width: float, letters := 0) -> int:
	return 2 if reasons.any(func(r): return not r.is_empty() and Line.lines_at(r["text"], width, UITheme.fs(letters if letters > 0 else usual_letters())) > 1) else 1

# The height a line takes, for pages that work out their cards' size before the row is built.
static func height(lines: int, letters := 0) -> float:
	return Line.height_of(lines, UITheme.fs(letters if letters > 0 else usual_letters()))

# Draws itself, so its size is known before the page is laid out (a wrapping label's is not). The mark differs in shape
# as well as in colour: a tick, a dot, a cross.
class Line extends Control:
	const PAD = Vector2(9, 4)
	const MARK = 0.95        # the mark's room, in letter heights
	const LEAST = 9          # letters never get smaller
	var text = ""
	var tone = "fair"
	var letters = 14
	var lines = 1
	var bare = false
	var _rows = []

	static func font():
		return UITheme.ui_font(600, 0)

	static func height_of(count: int, size: int) -> float:
		return ceil(font().get_height(size) * count + PAD.y * 2.0)

	static func room_at(width: float, size: int) -> float:
		return width - PAD.x * 2.0 - size * MARK - 5.0

	# The words broken into rows no wider than `room`; a word that is wider by itself keeps a row of its own.
	static func rows_of(words: String, room: float, size: int) -> Array:
		var out = [""]
		for w in words.split(" ", false):
			var longer = w if out[-1] == "" else out[-1] + " " + w
			if out[-1] != "" and font().get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
				out.append(w)
			else:
				out[-1] = longer
		return out

	static func lines_at(words: String, width: float, size: int) -> int:
		return rows_of(words, room_at(width, size), size).size()

	# Smaller letters until the words fit their lines.
	static func fit(words: String, width: float, count: int, size: int) -> int:
		while size > LEAST:
			var rows = rows_of(words, room_at(width, size), size)
			if rows.size() <= count and rows.all(func(t): return font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room_at(width, size)):
				break
			size -= 1
		return size

	func setup(reason: Dictionary, width: float, count: int, size: int, no_plate: bool):
		name = "RewardReason"
		text = reason["text"]
		tone = reason["tone"]
		lines = count
		bare = no_plate
		var full = UITheme.fs(size)
		letters = fit(text, width, count, full)
		_rows = rows_of(text, room_at(width, letters), letters)
		custom_minimum_size = Vector2(width, height_of(count, full))
		self.size = custom_minimum_size
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if bare else Control.SIZE_SHRINK_CENTER
		tooltip_text = load("res://src/ui/reward_helper.gd").words(reason)
		set_meta("tap_tip", true)
		mouse_filter = Control.MOUSE_FILTER_PASS
		return self

	func _draw():
		var hue: Color = TONES[tone][0]
		if not bare:
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.03, 0.04, 0.09, 0.8)
			sb.border_color = Color(hue, 0.5)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(6)
			sb.corner_detail = 1
			sb.anti_aliasing = true
			draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var f = font()
		var step = f.get_height(letters)
		var widest = 0.0
		for t in _rows:
			widest = max(widest, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x)
		var mark = letters * MARK
		var left = PAD.x if bare else max(PAD.x, (size.x - widest - mark - 5.0) / 2.0)
		if bare:
			left = 0.0
		var top = (size.y - step * _rows.size()) / 2.0
		_mark(Vector2(left + mark * 0.5, size.y / 2.0), mark * 0.5, hue)
		for i in range(_rows.size()):
			var x = left + mark + 5.0
			if not bare:   # the words are centred beside the mark
				x += (widest - f.get_string_size(_rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x) / 2.0
			draw_string(f, Vector2(x, top + step * i + f.get_ascent(letters)), _rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, TONES[tone][1])

	func _mark(c: Vector2, r: float, hue: Color):
		var w = max(1.6, r * 0.34)
		match tone:
			"good":
				draw_polyline(PackedVector2Array([c + Vector2(-0.85, 0.05) * r, c + Vector2(-0.2, 0.7) * r, c + Vector2(0.9, -0.7) * r]), hue, w, true)
			"poor":
				draw_line(c + Vector2(-0.65, -0.65) * r, c + Vector2(0.65, 0.65) * r, hue, w, true)
				draw_line(c + Vector2(0.65, -0.65) * r, c + Vector2(-0.65, 0.65) * r, hue, w, true)
			_:
				draw_circle(c, r * 0.42, hue)
