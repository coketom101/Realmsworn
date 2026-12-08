extends RefCounted
# The win seal (2026-12-08, win marks): a small rosette drawn in code. On an adventure tile it shows that the chosen
# champion has beaten that adventure (the tier colour says how: gold for a plain win, then the prestige tier's
# colour); on a champion portrait it carries the difficulty of the hardest adventure that champion has won
# (crimson for a Nightmare). Rules live in src/progression/win_marks.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")

const NIGHTMARE = Color("#e0475a")

static func colour(tier: int, nightmare := false) -> Color:
	if nightmare:
		return NIGHTMARE
	return PrestigeLook.colour(max(0, tier - 1))

# A rosette of radius r at c; `text` (a number) or, when empty, a check mark in the middle.
static func draw(ci: CanvasItem, c: Vector2, r: float, tier: int, text := "", nightmare := false) -> void:
	var col = colour(tier, nightmare)
	var pts = PackedVector2Array()
	var bumps = 12
	for k in range(bumps * 2):
		var a = -PI / 2 + TAU * k / (bumps * 2.0)
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.86))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.55))
	var rim = PackedVector2Array()
	for p in pts:
		rim.append(c + (p - c) * 0.94)
	ci.draw_colored_polygon(rim, col.darkened(0.35))
	ci.draw_circle(c, r * 0.66, Color("#0a0f26"))
	ci.draw_arc(c, r * 0.66, 0, TAU, 32, col, max(1.2, r * 0.1), true)
	if tier >= 2 or nightmare:
		ci.draw_arc(c, r * 0.8, -PI * 0.85, -PI * 0.55, 8, Color(1, 1, 1, 0.55), 1.2, true)   # a glint
	if text == "":
		var s = r * 0.34
		ci.draw_polyline(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.25, s * 0.75), c + Vector2(s * 1.05, -s * 0.8)]), col.lightened(0.2), max(1.6, r * 0.16), true)
	else:
		var font = UITheme.display(800, 0)
		if font == null:
			font = ThemeDB.fallback_font
		var fs = int(round(r * 0.9))
		var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))
