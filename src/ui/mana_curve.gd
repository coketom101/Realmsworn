extends Control
# A deck's mana curve (UI pass 33): one bar per cost (0 to 7+) with its count above and the cost in a mana-blue gem
# below, units gold and spells and others blue in each bar. Drawn in code; shown under the champion page's starting
# deck, where two rows of cards left the lower half of a big page bare.
const UITheme = preload("res://src/ui/ui_theme.gd")

const TOP = 7            # the last bucket holds every cost from TOP up ("7+")
const UNIT = Color("#e2b85a")
const OTHER = Color("#5f8fe0")
const GEM = Color("#3a6fd0")

var units = []           # cards per cost bucket that are units or champions
var others = []          # spells, equipment and landmarks per bucket

# `cards`: [[cost, is_unit], ...], one entry a copy.
func setup(cards: Array) -> Control:
	units = []
	others = []
	for i in range(TOP + 1):
		units.append(0)
		others.append(0)
	for c in cards:
		var b = clampi(int(c[0]), 0, TOP)
		if c[1]:
			units[b] += 1
		else:
			others[b] += 1
	custom_minimum_size.y = 130 if UITheme.phone_pages else 200
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	return self

# Counts per bucket (tests read it).
func totals() -> Array:
	var t = []
	for i in range(units.size()):
		t.append(units[i] + others[i])
	return t

func _draw():
	var t = totals()
	if t.is_empty():
		return
	var most = max(1, t.max())
	var n = t.size()
	var slot = size.x / n
	var bar_w = min(64.0, slot * 0.5)
	var font = UITheme.display(700, 0)
	if font == null:
		font = ThemeDB.fallback_font
	var base_y = size.y - 30.0
	var tall = base_y - 22.0
	draw_line(Vector2(0, base_y + 1), Vector2(size.x, base_y + 1), Color(UITheme.GOLD, 0.25), 1.0)
	for i in range(n):
		var cx = slot * (i + 0.5)
		var hu = tall * units[i] / most
		var ho = tall * others[i] / most
		if ho > 0:
			draw_rect(Rect2(cx - bar_w / 2, base_y - ho, bar_w, ho), Color(OTHER, 0.85))
		if hu > 0:
			draw_rect(Rect2(cx - bar_w / 2, base_y - ho - hu, bar_w, hu), Color(UNIT, 0.9))
		if t[i] > 0:
			var s = str(t[i])
			var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(font, Vector2(cx - w / 2, base_y - ho - hu - 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.TEXT)
		# the cost in a small mana gem
		var g = Vector2(cx, base_y + 15)
		var pts = PackedVector2Array([g + Vector2(0, -11), g + Vector2(10, -5), g + Vector2(10, 5), g + Vector2(0, 11), g + Vector2(-10, 5), g + Vector2(-10, -5)])
		draw_colored_polygon(pts, GEM)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.75, 0.85, 1.0, 0.7), 1.0)
		var label = str(i) + ("+" if i == TOP else "")
		var lw = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(g.x - lw / 2, g.y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
