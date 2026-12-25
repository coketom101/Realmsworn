extends RefCounted
# Keyword icons on the card itself (2026-12-25, Thomas: "display keyword icons on cards when played and in hand"): a row
# of round pictures, each about as big as an item's (item_icons.gd), a red ring round a harmful one and a number on one
# that stacks. A unit on a phone board wears it on the edge away from its stats, beside the badge that keeps its
# statuses, items and changes (effect_badge.gd); a card in your hand over its name, in the part the next card leaves
# open, and under the name ribbon while the card lies mostly below the screen (hand_peek.gd). The PC table has its strip.
const UITheme = preload("res://src/ui/ui_theme.gd")
const BAD = Color("#ff6a5a")   # as on the badge

# How n icons fit a room `room` wide: as wide as `big`, down to `small` before the last place turns into "+k".
# {"d", "shown", "more", "step", "w"} (pure, tested).
static func plan(n: int, room: float, big: float, small: float, gap: float) -> Dictionary:
	if n <= 0 or room < small:
		return {"d": small, "shown": 0, "more": 0, "step": small + gap, "w": 0.0}
	var d = clamp((room - (n - 1) * gap) / n, small, big)
	var places = max(1, int(floor((room + gap) / (d + gap) + 0.001)))
	var shown = n if places >= n else max(1, places - 1)   # (a room for one: the one that matters most, the list has the rest)
	var more = n - shown if places > 1 else 0
	var spots = shown + (1 if more > 0 else 0)
	return {"d": d, "shown": shown, "more": more, "step": d + gap, "w": spots * d + (spots - 1) * gap}

# The row in the middle of `room` (its height is one icon's): entries are keyword entries (CardWidget.entries_of), with
# "bad" on harmful ones. `column`: one under the other from the room's top. `word`: a lone keyword's name, written beside its icon when there is room for it.
static func draw(canvas: CanvasItem, entries: Array, p: Dictionary, room: Rect2, word = "", column = false):
	if p["shown"] == 0:
		return
	var CardWidget = load("res://src/ui/card_widget.gd")
	var d = p["d"]
	var y = room.get_center().y
	var font = UITheme.ui_font(700, 0)
	if font == null:
		font = ThemeDB.fallback_font
	var fs = int(round(d * 0.50))
	var label_w = 0.0
	if word != "":
		label_w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + d * 0.5
		if p["w"] + label_w > room.size.x:
			label_w = 0.0
	var x = room.position.x + (room.size.x - p["w"] - label_w) / 2.0
	if label_w > 0.0:
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.03, 0.10, 0.90)
		sb.set_corner_radius_all(int(d * 0.34))
		canvas.draw_style_box(sb, Rect2(x + d * 0.5, y - d * 0.34, d * 0.5 + label_w, d * 0.68))
		_write(canvas, font, word, Vector2(x + d * 1.13, y), fs, UITheme.GOLD_BRIGHT, false)
	for i in range(p["shown"]):
		var e = entries[i]
		var c = _place(room, x, i, p, column)
		var bad = e.get("bad", false)
		canvas.draw_circle(c, d * 0.5 + 1.0, BAD if bad else Color(0, 0, 0, 0.6))   # (the pictures bring a gold ring of their own)
		canvas.draw_circle(c, d * 0.5 - (1.0 if bad else 0.0), Color(0.02, 0.03, 0.10))
		CardWidget.draw_effect(canvas, e, c, d * (0.44 if bad else 0.50))
		if int(e.get("count", 1)) > 1:
			var at = c + Vector2(d * 0.34, d * 0.30)
			canvas.draw_circle(at, d * 0.27, UITheme.GOLD_BRIGHT)
			canvas.draw_circle(at, d * 0.27 - 1.0, Color(0.02, 0.03, 0.10))
			_write(canvas, font, str(int(e["count"])), at, int(round(d * 0.42)), UITheme.GOLD_BRIGHT)
	if p["more"] > 0:
		var c = _place(room, x, p["shown"], p, column)
		canvas.draw_circle(c, d * 0.5, Color(0.02, 0.03, 0.10, 0.90))
		_write(canvas, font, "+%d" % p["more"], c, int(round(d * 0.58)), Color.WHITE)

static func _place(room: Rect2, x: float, i: int, p: Dictionary, column: bool) -> Vector2:
	var along = p["d"] / 2.0 + i * p["step"]
	return Vector2(room.get_center().x, room.position.y + along) if column else Vector2(x + along, room.get_center().y)

static func _write(canvas: CanvasItem, font: Font, text: String, at: Vector2, fs: int, col: Color, centred = true):
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if centred else 0.0
	var pos = Vector2(at.x - w / 2.0, at.y + font.get_ascent(fs) * 0.36)
	canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.9))
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
