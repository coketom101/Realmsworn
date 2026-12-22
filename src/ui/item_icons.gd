extends Control
# Card items as pictures (Thomas, 2026-12-07: "apply the images on the card itself instead of written text", the way
# Path of Champions shows items). Each item is a round picture in a ring of its rarity's colour; a card wears them in
# a column down its left edge under the cost orb (CardWidget._draw_item_column), board tiles in their icon strip, and
# list rows (deck rows, deck view) as a small row of pips: this Control. The names and texts stay in the hover
# panel, the long-press panel and the full card view (main._item_box), never on the card face.
# An item with no picture yet (a new pack, a studio item) is drawn as a rarity gem in the same ring.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const RARITY = {"common": Color("#9fd8c8"), "rare": Color("#6fb0ff"), "epic": Color("#c88cff"), "legendary": Color("#ffd36a")}
const Fusion = preload("res://src/engine/fusion.gd")
const DARK = Color(0.02, 0.03, 0.10)

# The items a card wears, one entry per kind of item with how many copies of it the card holds, in the order they
# were added: [{"id", "name", "rarity", "count"}]. `list` holds item ids or {id, name, rarity} marks (main._item_marks).
static func group(list, items_db = {}) -> Array:
	var out = []
	var at = {}
	for it in list:
		var mark = it if typeof(it) == TYPE_DICTIONARY else {"id": str(it)}
		var id = str(mark.get("id", mark.get("name", "")))
		if at.has(id):
			out[at[id]]["count"] += 1
			continue
		var data = items_db.get(id, {}) if typeof(items_db) == TYPE_DICTIONARY else {}
		at[id] = out.size()
		out.append({"id": id, "name": str(mark.get("name", data.get("name", id))),
			"rarity": str(mark.get("rarity", data.get("rarity", "common"))), "count": 1})
	return out

static func rarity_colour(rarity) -> Color:
	return RARITY.get(str(rarity), RARITY["common"])

# How a column of n icons fits a room `room` px tall: the radius to draw them at (shrinking from r down to r_min
# first) and how many to show; when even the smallest do not all fit, the last place shows "+k" instead.
# {"r", "shown", "more", "step"} (pure, tested).
static func column_plan(n: int, room: float, r: float, r_min: float, gap: float) -> Dictionary:
	if n <= 0:
		return {"r": r, "shown": 0, "more": 0, "step": 2.0 * r + gap}
	var fit_r = (room - (n - 1) * gap) / (2.0 * n)
	var use_r = clamp(fit_r, r_min, r)
	var step = 2.0 * use_r + gap
	var places = max(1, int(floor((room + gap) / step)))
	if places >= n:
		return {"r": use_r, "shown": n, "more": 0, "step": step}
	return {"r": use_r, "shown": places - 1, "more": n - (places - 1), "step": step}

# The item's picture (a small copy), or null when it has none.
# With `canvas` (the control drawing it) a picture not decoded yet comes from a worker thread and the canvas is
# redrawn when it arrives, instead of the frame waiting for it.
static func picture(id, canvas: CanvasItem = null) -> Variant:
	var part = Fusion.part_of(id)   # a card fused into another shows that card's own picture
	var path = ArtFolder.find("items", str(id)) if part == "" else ArtFolder.find("cards", part.get_slice("@", 0))
	if path == "":
		return null
	var CardWidget = load("res://src/ui/card_widget.gd")
	if canvas != null:
		return CardWidget.texture_for(canvas, path, 64)
	return CardWidget.card_texture(path, 64, false)

# A hexagon's corners (pointy top) around c, r from the centre to a corner.
static func hexagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(6):
		var a = -PI / 2.0 + i * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

# Draws one item icon centred at c with radius r on `canvas`: a hexagon (Thomas, 2026-12-07: "a unique shape like a
# hexagon") with a shadow, a rim in the rarity's colour, the picture cut to the hexagon (or a rarity gem when there
# is none) and, for more than one copy, an "x2" tag at its lower right. alpha fades the whole icon (a scrolling
# column fades icons at its ends).
static func draw_icon(canvas: CanvasItem, c: Vector2, r: float, entry: Dictionary, font: Font = null, alpha: float = 1.0):
	if alpha <= 0.01:
		return
	var col = rarity_colour(entry.get("rarity", "common"))
	var fade = Color(1, 1, 1, alpha)
	canvas.draw_colored_polygon(hexagon(c + Vector2(0, r * 0.12), r * 1.08), Color(0, 0, 0, 0.55 * alpha))
	canvas.draw_colored_polygon(hexagon(c, r), col.darkened(0.35) * fade)
	canvas.draw_colored_polygon(hexagon(c, r * 0.86), Color(DARK, alpha))
	var tex = picture(entry.get("id", ""), canvas)
	var inner = r * 0.8
	if tex != null:
		var pts = hexagon(c, inner)
		var uvs = PackedVector2Array()
		for p in pts:
			uvs.append(Vector2(0.5, 0.5) + (p - c) / inner * 0.44)   # in from the edge: item pictures have a dark soft border
		if Fusion.is_item(entry.get("id", "")):   # a card's tall picture: its upper middle, in shape
			for i in range(uvs.size()):
				uvs[i].y = 0.32 + (uvs[i].y - 0.5) * tex.get_width() / max(1.0, tex.get_height())
		canvas.draw_colored_polygon(pts, Color(1.3, 1.3, 1.3, alpha), uvs, tex)   # brighter: the pictures are dark at this size
	else:
		var g = inner * 0.62
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g * 0.8, 0), c + Vector2(0, g), c + Vector2(-g * 0.8, 0)]), col * fade)
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g * 0.8, 0), c + Vector2(-g * 0.8, 0)]), Color(1, 1, 1, 0.28 * alpha))
	var rim = hexagon(c, r * 0.93)
	rim.append(rim[0])
	canvas.draw_polyline(rim, col * fade, max(1.0, r * 0.16), true)
	var line = hexagon(c, r * 0.8)
	line.append(line[0])
	canvas.draw_polyline(line, Color(0, 0, 0, 0.6 * alpha), max(0.8, r * 0.06), true)
	if int(entry.get("count", 1)) > 1 and alpha > 0.5:
		draw_tag(canvas, c + Vector2(r * 0.78, r * 0.7), r * 0.72, "x%d" % int(entry["count"]), font)

# A small dark tag with gold text (an item's "x2", a column's "+3").
static func draw_tag(canvas: CanvasItem, c: Vector2, r: float, text: String, font: Font = null):
	if font == null:
		font = UITheme.ui_font(600, 0)
	if font == null:
		font = ThemeDB.fallback_font
	var fs = max(8, int(round(r * 0.95)))
	var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var h = fs * 1.15
	var box = Rect2(c - Vector2(tw / 2.0 + h * 0.3, h / 2.0), Vector2(tw + h * 0.6, h))
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(DARK, 0.97)
	sb.border_color = Color(UITheme.GOLD_BRIGHT, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(h / 2.0))
	sb.anti_aliasing = true
	canvas.draw_style_box(sb, box)
	canvas.draw_string(font, Vector2(box.position.x + h * 0.3, c.y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT)

# Draws a column of item icons from `top` (the first icon's top edge) down at x, inside `room` px. Returns the plan.
static func draw_column(canvas: CanvasItem, x: float, top: float, room: float, entries: Array, r: float, r_min: float, gap: float, font: Font = null) -> Dictionary:
	var plan = column_plan(entries.size(), room, r, r_min, gap)
	var rr = plan["r"]
	for i in range(plan["shown"]):
		draw_icon(canvas, Vector2(x, top + rr + i * plan["step"]), rr, entries[i], font)
	if plan["more"] > 0:
		# the last place: "+k" in a gold ring (the hover panel and the full card view list them all)
		var c = Vector2(x, top + rr + plan["shown"] * plan["step"])
		canvas.draw_colored_polygon(hexagon(c + Vector2(0, rr * 0.12), rr * 1.08), Color(0, 0, 0, 0.55))
		canvas.draw_colored_polygon(hexagon(c, rr), Color(DARK, 0.97))
		var rim = hexagon(c, rr * 0.93)
		rim.append(rim[0])
		canvas.draw_polyline(rim, Color(UITheme.GOLD, 0.9), max(1.0, rr * 0.14), true)
		if font == null:
			font = UITheme.ui_font(600, 0)
		if font == null:
			font = ThemeDB.fallback_font
		var text = "+%d" % plan["more"]
		var fs = max(8, int(round(rr * 1.05)))
		var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		canvas.draw_string_outline(font, Vector2(c.x - tw / 2.0, c.y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.9))
		canvas.draw_string(font, Vector2(c.x - tw / 2.0, c.y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT)
	return plan

# ---------- a column that scrolls by itself ----------
# When a card wears more items than its column holds (Thomas, 2026-12-07: "the items are too much, it should auto
# scroll down and up"), the column shows them all at the smallest size and glides down to the last and back up,
# resting a moment at each end; icons fade out as they pass the column's ends. Off with Reduce motion or when
# effects are off: then the last place says "+n" (draw_column).
const ROLL_SPEED = 0.9    # icon heights a second
const ROLL_HOLD = 1.4     # seconds resting at each end

# How far down the column has scrolled at time t, for a list max_off px taller than its room (pure, tested).
static func roll_offset(t: float, max_off: float, step: float) -> float:
	if max_off <= 0.0:
		return 0.0
	var move = max(0.4, max_off / max(1.0, step * ROLL_SPEED))
	var period = 2.0 * (move + ROLL_HOLD)
	var p = fposmod(t, period)
	var f = 0.0
	if p < ROLL_HOLD:
		f = 0.0
	elif p < ROLL_HOLD + move:
		f = (p - ROLL_HOLD) / move
	elif p < 2.0 * ROLL_HOLD + move:
		f = 1.0
	else:
		f = 1.0 - (p - 2.0 * ROLL_HOLD - move) / move
	f = f * f * (3.0 - 2.0 * f)   # ease in and out
	return f * max_off

# How much taller than `room` the whole list is at radius r: 0 when it fits.
static func overflow(n: int, room: float, r: float, gap: float) -> float:
	return max(0.0, n * (2.0 * r + gap) - gap - room)

# Draws the whole list scrolled by `offset`, fading the icons that pass the column's ends.
static func draw_rolling_column(canvas: CanvasItem, x: float, top: float, room: float, entries: Array, r: float, gap: float, offset: float, font: Font = null):
	var step = 2.0 * r + gap
	for i in range(entries.size()):
		var cy = top + r + i * step - offset
		# fully shown inside the room, fading out over half an icon past either end
		var inside = min(cy - (top + r), (top + room - r) - cy)
		var alpha = clamp(1.0 + inside / r, 0.0, 1.0)
		draw_icon(canvas, Vector2(x, cy), r, entries[i], font, alpha)
	# small arrows show there is more above or below
	var more_up = offset > 0.5
	var more_down = offset < overflow(entries.size(), room, r, gap) - 0.5
	var a = r * 0.45
	if more_up:
		var t = Vector2(x, top - a * 0.6)
		canvas.draw_colored_polygon(PackedVector2Array([t + Vector2(-a, a * 0.6), t + Vector2(a, a * 0.6), t + Vector2(0, -a * 0.4)]), Color(UITheme.GOLD_BRIGHT, 0.9))
	if more_down:
		var b = Vector2(x, top + room + a * 0.6)
		canvas.draw_colored_polygon(PackedVector2Array([b + Vector2(-a, -a * 0.6), b + Vector2(a, -a * 0.6), b + Vector2(0, a * 0.4)]), Color(UITheme.GOLD_BRIGHT, 0.9))

# ---------- a row of pips for list rows ----------
# ItemIcons.row(items, db_items, size) makes a Control that shows the items as a row of small icons (the deck rows
# of the run panel and the battle deck view). Its tooltip names them.
var entries = []
var pip = 18.0

static func row(list, items_db, pip_size: float = 18.0) -> Control:
	var me = load("res://src/ui/item_icons.gd").new()
	me.name = "ItemPips"
	me.entries = group(list, items_db)
	me.pip = pip_size
	me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	me.custom_minimum_size = Vector2(me.entries.size() * (pip_size + 3.0) + 1.0, pip_size + 2.0)
	var names = []
	for e in me.entries:
		names.append(str(e["name"]) + ("" if int(e["count"]) < 2 else " x%d" % int(e["count"])))
	me.tooltip_text = ", ".join(PackedStringArray(names))
	return me

func _draw():
	var r = pip / 2.0
	for i in range(entries.size()):
		draw_icon(self, Vector2(1.0 + r + i * (pip + 3.0), size.y / 2.0), r, entries[i])
