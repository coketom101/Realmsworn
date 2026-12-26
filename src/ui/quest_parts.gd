extends RefCounted
# Parts of the Quests page (2026-12-22, UI overhaul): the progress ring on every quest, and the Legend reward track,
# the next levels side by side with what each one pays.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const Medal = preload("res://src/ui/stop_medal.gd")
const STEEL = Color("#5a688f")   # the band of a medal nothing is done on yet
const DEEP = Color("#101840")

const STOP_W = 104.0   # the least room a level needs on the track
const MOST_STOPS = 9

# How many levels the track shows in `room` pixels (pure).
static func stops_in(room: float) -> int:
	return clampi(int(room / STOP_W), 2, MOST_STOPS)

# A cast medal whose band turns to gold as a quest moves on, its count on the face; a tick when it is claimed.
class Ring extends Control:
	var frac = 0.0
	var words = ""
	var state = "open"   # open, ready, claimed
	func setup(done, target, st, side = 56.0, text = ""):
		name = "QuestRing"
		frac = clampf(float(done) / max(1, target), 0.0, 1.0)
		state = st
		words = text if text != "" else "%d/%d" % [min(done, target), target]
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 2.0
		var band = max(4.5, r * 0.16)
		if state == "claimed":
			Medal.draw(self, c, r, band, UITheme.READY.darkened(0.25), Color("#0d2a24"))
			var tick = PackedVector2Array([c + Vector2(-r * 0.36, 0.02 * r), c + Vector2(-r * 0.09, r * 0.28), c + Vector2(r * 0.38, -r * 0.27)])
			draw_polyline(tick, UITheme.READY, max(3.0, r * 0.13), true)
			return
		var full = state == "ready" or frac >= 1.0
		Medal.draw(self, c, r, band, UITheme.GOLD if full else STEEL, Color("#4a3610") if full else DEEP)
		if frac > 0.0 and not full:
			draw_arc(c, r - band / 2.0, -PI / 2, -PI / 2 + TAU * frac, 40, UITheme.GOLD, band - 0.5, true)
			draw_arc(c, r - band * 0.3, -PI / 2, -PI / 2 + TAU * frac, 40, UITheme.GOLD_BRIGHT, 1.2, true)
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = int(r * 0.74)
		var room = (r - band) * 1.66
		var w = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > room:   # "60/100" closes up to stay on the face
			fs = int(fs * room / w)
			w = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c + Vector2(-w / 2.0, fs * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT if full else UITheme.TEXT)

# The next Legend levels as stops on one line. `stops`: [{level, icon, amount, text}]; the line up to the first stop
# fills with the XP of the level you are on.
class Track extends Control:
	const DISC = 21.0
	var stops = []
	var frac = 0.0
	func setup(list, f):
		name = "LegendTrack"
		stops = list
		frac = clampf(f, 0.0, 1.0)
		custom_minimum_size = Vector2(STOP_W * 2, 92)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in range(stops.size()):
			var icon = StatIcon.make(stops[i]["icon"], 22)
			icon.mouse_filter = Control.MOUSE_FILTER_PASS
			icon.tooltip_text = "Legend %d: %s" % [stops[i]["level"], stops[i]["text"]]
			add_child(icon)
		resized.connect(_place)
		_place()
		return self
	func spot(i) -> Vector2:
		var step = size.x / max(1, stops.size())
		return Vector2(step * (i + 1) - step * 0.5 + step * 0.18, 30.0)
	func _place():
		for i in range(get_child_count()):
			get_child(i).position = spot(i) - Vector2(11, 11)
			get_child(i).size = Vector2(22, 22)
	func _draw():
		var f = UITheme.ui_font(600, 1)
		var thin = UITheme.ui_font(500, 0)
		if f == null:
			f = ThemeDB.fallback_font
			thin = f
		if stops.is_empty():
			return
		var y = spot(0).y
		var last = spot(stops.size() - 1).x
		var gone = (spot(0).x - DISC) * frac
		draw_rect(Rect2(0, y - 4, last, 8), Color(0, 0, 0, 0.45))   # a groove...
		draw_rect(Rect2(0, y + 3, last, 1), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(0, y - 3, gone, 6), UITheme.GOLD.darkened(0.25))   # ...and the gold that has run into it
		draw_rect(Rect2(0, y - 3, gone, 3), UITheme.GOLD_BRIGHT)
		for i in range(stops.size()):
			var c = spot(i)
			var next = i == 0
			Medal.draw(self, c, DISC, 3.5, UITheme.GOLD if next else STEEL, Color("#1c2658") if next else DEEP)
			_words(f, c + Vector2(0, DISC + 18), str(stops[i]["level"]), 15, UITheme.GOLD_BRIGHT if next else UITheme.DIM)
			_words(thin, c + Vector2(0, DISC + 35), str(stops[i]["amount"]), 13, UITheme.TEXT if next else UITheme.FAINT)
	func _words(f, at, t, fs, col):
		var room = size.x / max(1, stops.size()) - 6.0
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > room:
			fs = int(fs * room / w)
			w = room
		draw_string(f, at - Vector2(w / 2.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
