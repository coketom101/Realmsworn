extends RefCounted
# Parts of the Quests page (2026-12-22, UI overhaul): the progress ring on every quest, and the Legend reward track,
# the next levels side by side with what each one pays.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")

const STOP_W = 104.0   # the least room a level needs on the track
const MOST_STOPS = 9

# How many levels the track shows in `room` pixels (pure).
static func stops_in(room: float) -> int:
	return clampi(int(room / STOP_W), 2, MOST_STOPS)

# A ring that fills as a quest moves on, its count inside; a tick when it is claimed.
class Ring extends Control:
	var frac = 0.0
	var words = ""
	var state = "open"   # open, ready, claimed
	var thick = 4.0
	func setup(done, target, st, side = 50.0, text = ""):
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
		var r = min(size.x, size.y) / 2.0 - thick / 2.0
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.10), thick, true)
		if state == "claimed":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.38, 0), c + Vector2(-r * 0.08, r * 0.30), c + Vector2(r * 0.42, -r * 0.30)]), UITheme.READY, 3.0, true)
			draw_arc(c, r, 0, TAU, 48, Color(UITheme.READY, 0.55), thick, true)
			return
		if frac > 0.0:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * frac, 48, UITheme.GOLD, thick, true)
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = int(r * 0.72)
		var w = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > r * 1.62:   # "60/100" closes up to stay inside the ring
			fs = int(fs * r * 1.62 / w)
			w = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c + Vector2(-w / 2.0, fs * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT if state == "ready" else UITheme.TEXT)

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
		draw_rect(Rect2(0, y - 3, last, 6), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(0, y - 3, (spot(0).x - DISC) * frac, 6), UITheme.GOLD)
		for i in range(stops.size()):
			var c = spot(i)
			var next = i == 0
			draw_circle(c, DISC, Color("#141b3a"))
			draw_arc(c, DISC, 0, TAU, 40, UITheme.GOLD if next else UITheme.HAIR_BRIGHT, 2.0, true)
			_words(f, c + Vector2(0, DISC + 18), str(stops[i]["level"]), 15, UITheme.GOLD_BRIGHT if next else UITheme.DIM)
			_words(thin, c + Vector2(0, DISC + 35), str(stops[i]["amount"]), 13, UITheme.TEXT if next else UITheme.FAINT)
	func _words(f, at, t, fs, col):
		var room = size.x / max(1, stops.size()) - 6.0
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > room:
			fs = int(fs * room / w)
			w = room
		draw_string(f, at - Vector2(w / 2.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
