extends RefCounted
# A champion's ratings on screen (src/content/champion_ratings.gd): the tier letter in its shield (TierBadge, also on
# the roster's portraits through draw_tier), the row of three on the champion's showroom (strip) and the panel that says
# what each number was measured from (panel, in the Gameplan section).
const Ratings = preload("res://src/content/champion_ratings.gd")
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const TIER_COLOURS = {"S": Color("#ffb648"), "A": Color("#c98bff"), "B": Color("#6fb2ff"), "C": Color("#7fd08a"), "D": Color("#a9b0c2")}
const PLAY_COLOURS = {"beginner": Color("#7fd08a"), "intermediate": Color("#e2b85a"), "expert": Color("#e07a6a")}

static func rating(host, id) -> Dictionary:
	return Ratings.of(host.db(), id, host.prog().active_constellation(id))

static func play_colour(host, id) -> Color:
	return PLAY_COLOURS[ChampionFilters.difficulty(host.db(), id)]

# [kind, caption, score text, share of the bar filled, letter ("" = the difficulty's bars), colour, word beside the number]
static func rows(host, id) -> Array:
	var r = rating(host, id)
	if r.is_empty():
		return []
	var level = ChampionFilters.label_of(ChampionFilters.difficulty(host.db(), id))
	return [["power", "Power", "%.1f" % r["power"], r["power"] / 10.0, r["tier"], TIER_COLOURS[r["tier"]], "%s tier" % r["tier"]],
		["stars", "Stars", "%.1f" % r["stars"], r["stars"] / 10.0, r["stars_tier"], TIER_COLOURS[r["stars_tier"]], "%s tier" % r["stars_tier"]],
		["play", "Difficulty", "%d / 10" % r["play"], r["play"] / 10.0, "", play_colour(host, id), level]]

# The three ratings in a row; a press opens what they were measured from. Nothing for a champion without a rating.
static func strip(host, parent, id, open: Callable) -> Variant:
	var list = rows(host, id)
	if list.is_empty():
		return null
	var ui = host.ui
	var box = PanelContainer.new()
	box.name = "ChampionRatings"
	box.add_theme_stylebox_override("panel", _tight(UITheme.glass(false, 10)))
	parent.add_child(box)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for e in list:
		var cell = HBoxContainer.new()
		cell.name = "Rating_" + e[0]
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 7)
		row.add_child(cell)
		cell.add_child(_sign(e, 30.0))
		var v = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_theme_constant_override("separation", -3)
		cell.add_child(v)
		var cap = ui._add_label(v, e[1], 11)
		UITheme.heading(cap, 11, UITheme.CAPTION, 0, 600)
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF
		var num = ui._add_label(v, e[2], 16)
		UITheme.heading(num, 16, e[5], 0, 600)
		num.autowrap_mode = TextServer.AUTOWRAP_OFF
	var b = ui._add_button(box, "", open)
	b.name = "ChampionRatingsOpen"
	b.set_meta("no_lift", true)
	b.tooltip_text = "Power: %s, %s of 10\nStars: %s, %s of 10\nDifficulty: %s, %s\nPress to see what the ratings were measured from" % [
		list[0][6], list[0][2], list[1][6], list[1][2], list[2][6], list[2][2]]
	for st in ["normal", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UITheme.box(Color(UITheme.GOLD, 0.06), Color(UITheme.GOLD, 0.55), 1, 10))
	return box

# The ratings with a bar, a number, a word and the measurement behind each: side by side, under each other upright.
static func panel(host, parent, id) -> Variant:
	var list = rows(host, id)
	if list.is_empty():
		return null
	var ui = host.ui
	var r = rating(host, id)
	var grid = GridContainer.new()
	grid.name = "RatingsPanel"
	grid.columns = 1 if UITheme.upright else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	for e in list:
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
		grid.add_child(p)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		p.add_child(row)
		row.add_child(_sign(e, 44.0))
		var v = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)
		var head = ui._add_label(v, "%s: %s" % [{"power": "Overall power", "stars": "Star powers", "play": "Difficulty"}[e[0]], e[6]], 15)
		UITheme.heading(head, 15, e[5], 0, 600)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		v.add_child(line)
		var bar = Bar.new()
		bar.share = e[3]
		bar.colour = e[5]
		line.add_child(bar)
		var num = ui._add_label(line, e[2] if e[0] == "play" else e[2] + " / 10", 13, UITheme.TEXT)
		num.autowrap_mode = TextServer.AUTOWRAP_OFF
		var why = ui._add_label(v, Ratings.why(e[0], r), 13, UITheme.DIM)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return grid

# Every star set of a champion side by side: its power and star rating, the set `const_id` lit. Nothing when fewer than
# two of them were measured.
static func sets(host, parent, champ_id, const_id) -> Variant:
	var rated = []
	for id in host.prog().constellations_for(champ_id):
		var r = Ratings.of(host.db(), champ_id, id)
		if not r.is_empty():
			rated.append([id, r])
	if rated.size() < 2:
		return null
	var ui = host.ui
	var grid = GridContainer.new()
	grid.name = "StarSetRatings"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)
	for word in ["", "Power", "Stars"]:
		_cell(ui, grid, word, 12, UITheme.CAPTION)
	for e in rated:
		var here = e[0] == const_id
		var r = e[1]
		var called = _cell(ui, grid, "Set " + Ratings.set_key(host.db(), e[0]), 15, UITheme.GOLD_BRIGHT if here else UITheme.DIM)
		called.name = "SetRating_" + Ratings.set_key(host.db(), e[0])
		for part in [[r["tier"], r["power"], "power"], [r["stars_tier"], r["stars"], "stars"]]:
			var cell = HBoxContainer.new()
			cell.add_theme_constant_override("separation", 8)
			cell.modulate.a = 1.0 if here else 0.72
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			cell.tooltip_text = Ratings.why(part[2], r)
			cell.set_meta("tap_tip", true)
			grid.add_child(cell)
			cell.add_child(_sign(["", "", "", 0.0, part[0]], 26.0))
			_cell(ui, cell, "%.1f" % part[1], 15, TIER_COLOURS[part[0]])
	return grid

static func _cell(ui, parent, text, size, colour) -> Label:
	var l = ui._add_label(parent, text, size)
	UITheme.heading(l, size, colour, 0, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

static func _tight(sb: StyleBox) -> StyleBox:
	sb.content_margin_left = 8
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

static func _sign(e, side: float) -> Control:
	var c = TierBadge.new() if e[4] != "" else Steps.new()
	if e[4] != "":
		c.letter = e[4]
	else:
		c.share = e[3]
		c.colour = e[5]
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(side, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

# A tier letter in a small shield, `r` its half width.
static func draw_tier(on: CanvasItem, c: Vector2, r: float, letter: String):
	TierBadge.stamp(on, c, r, letter)

class TierBadge extends Control:
	var letter = "S"
	func _draw():
		stamp(self, size / 2.0, min(size.x, size.y) * 0.44, letter)
	static func stamp(on: CanvasItem, c: Vector2, r: float, letter: String):
		var tone = TIER_COLOURS.get(letter, UITheme.DIM)
		var pts = PackedVector2Array([c + Vector2(-r, -r * 0.9), c + Vector2(r, -r * 0.9), c + Vector2(r, r * 0.35), c + Vector2(0, r * 1.05), c + Vector2(-r, r * 0.35)])
		on.draw_colored_polygon(pts, Color("#070a1a"))
		on.draw_colored_polygon(pts, Color(tone, 0.22))
		pts.append(pts[0])
		on.draw_polyline(pts, tone, max(1.5, r * 0.12), true)
		var font = UITheme.ui_font(600, 0)
		if font == null:
			return
		var fs = int(round(r * 1.25))
		var w = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		on.draw_string(font, c + Vector2(-w / 2.0, fs * 0.33 - r * 0.06), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tone.lightened(0.25))

# Difficulty as five rising bars.
class Steps extends Control:
	var share = 0.5
	var colour = Color.WHITE
	func _draw():
		var w = size.x / 5.0
		var lit = clampi(ceili(share * 5.0), 1, 5)
		for i in range(5):
			var h = size.y * (0.32 + 0.14 * i)
			draw_rect(Rect2(i * w + 1.0, size.y * 0.94 - h, w - 2.0, h), colour if i < lit else Color(1, 1, 1, 0.14))

class Bar extends Control:
	var share = 0.5
	var colour = Color.WHITE
	func _init():
		custom_minimum_size = Vector2(60, 8)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * share, size.y)), colour)
