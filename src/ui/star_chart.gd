extends Control
# The constellation screen's sky (2026-12-07, Thomas: "star powers fit a constellation around the champion art
# work"): the champion's picture in an oval in the middle, the main stars on an orbit around it from lower left over
# the top to lower right (1 star to 6 stars), and each bonus star just outside the orbit between its star and the
# next one. Drawn in code in the game's own gold-on-night style; the star buttons are NodeButtons added as children.
# layout() is pure data (tests call it with any size); the control lays its buttons out again when it is resized.
const UITheme = preload("res://src/ui/ui_theme.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")

const MIN_SIZE = Vector2(640, 500)
const PHONE_MIN_SIZE = Vector2(520, 360)   # the phone layout: its page is 600 px tall
static func min_size() -> Vector2:
	return PHONE_MIN_SIZE if UITheme.phone_pages else MIN_SIZE
const ARC = 130.0          # degrees from the top to the first and last main star (the orbit opens at the bottom)
const OUTER = 1.34         # bonus stars sit this much further out than the main stars
const STAR_R = 32.0
const BONUS_R = 24.0
const NAME_GAP = 6.0      # between the name under the picture and the stars at its sides
const NAME_MIN_FS = 13

var art_file = ""
var champ_name = ""
var lit_stars = 0
var star_max = 6
var nodes = []        # the constellation's node dicts
var states = {}       # node id -> "done", "open" or "locked"
var buttons = {}      # node id -> NodeButton
var points = {}       # node id -> centre (local), from the last layout
var plan = {}
var _tex = null       # held here: the shared picture cache may drop it while this chart still draws it
var _dust = []        # [position share, radius, alpha]: a few fixed faint stars in the sky
var tiers = {}        # node id -> prestige tier its power plays at (rings round the stars); empty = no prestige
var champ_tier = 0    # the champion's prestige tier (portrait ring, pips, tier name under the stars)

func setup(node_list, node_states, picture, name_text, lit, most = 6) -> Control:
	nodes = node_list
	states = node_states
	art_file = str(picture)
	champ_name = str(name_text)
	lit_stars = int(lit)
	star_max = int(most)
	name = "StarChart"
	custom_minimum_size = min_size()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(champ_name)
	for i in range(70):
		_dust.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.6, 1.6), rng.randf_range(0.15, 0.5)])
	resized.connect(_place)
	return self

# Prestige look (2026-12-07): each star gets the ring of the tier its power plays at, the portrait and pips the
# champion's tier. lit_stars then counts the stars lit at this tier; the others shine in the tier below.
func set_prestige(node_tiers: Dictionary, tier: int) -> Control:
	tiers = node_tiers
	champ_tier = int(tier)
	queue_redraw()
	return self

# Where a star's orb is drawn now (phones may pull a button in from its plan point).
func orb_point(id) -> Vector2:
	var b = buttons.get(id)
	if b != null and is_instance_valid(b):
		return b.position + b.center()
	return points.get(id, Vector2.ZERO)

func add_star(id, b):
	buttons[id] = b
	add_child(b)

func area() -> Vector2:
	return Vector2(max(size.x, min_size().x), max(size.y, min_size().y))

func _place():
	plan = layout(nodes, area())
	points = plan["points"]
	for id in buttons:
		if not points.has(id):
			continue
		var b = buttons[id]
		b.caption_above = plan["above"].get(id, false)
		b.position = points[id] - b.center()
		if UITheme.phone_pages:
			# Phone layout: the chart is short, so a bonus star outside the orbit is kept inside it.
			var room = area() - b.get_combined_minimum_size().max(b.size)
			b.position = b.position.clamp(Vector2.ZERO, room.max(Vector2.ZERO))
	queue_redraw()

# Where everything goes in a chart of this size: {"points": {id: centre}, "above": {id: caption above the orb},
# "portrait": Rect2, "plate": Rect2 (the name under the picture), "centre", "radii": Vector2 (the main orbit)}.
static func layout(node_list, room: Vector2) -> Dictionary:
	var main = []
	var others = []
	for i in range(node_list.size()):
		var n = node_list[i]
		if str(n.get("kind", "")) == "star":
			main.append([int(n.get("star", 99)), i, n])
		else:
			others.append(n)
	main.sort()
	var c = Vector2(room.x / 2.0, room.y * 0.52)
	var radii = Vector2(min(room.x * 0.31, room.y * 0.62), room.y * 0.335)
	var m = main.size()
	var arc = deg_to_rad(ARC)
	if m > 8:   # a big custom constellation closes the ring
		arc = PI * (m - 1) / m
	var step = (2.0 * arc / (m - 1)) if m > 1 else 0.0
	var angle = {}
	var points = {}
	for i in range(m):
		var t = -arc + i * step if m > 1 else 0.0
		angle[main[i][2]["id"]] = t
		points[main[i][2]["id"]] = c + Vector2(sin(t) * radii.x, -cos(t) * radii.y)
	# bonus stars: outside the orbit, half a step on from the star they need (a second one half a step back)
	var used = {}
	var loose = []
	var half = (step if m > 1 else deg_to_rad(40.0)) / 2.0
	for n in others:
		var parent = ""
		for r in n.get("requires", []):
			if angle.has(r):
				parent = r
				break
		if parent == "":
			loose.append(n)
			continue
		var k = int(used.get(parent, 0))
		used[parent] = k + 1
		var t = angle[parent] + (half if k % 2 == 0 else -half)
		var out = OUTER + 0.24 * int(k / 2)
		angle[n["id"]] = t
		points[n["id"]] = c + Vector2(sin(t) * radii.x * out, -cos(t) * radii.y * out)
	# anything else (bonus stars that need another bonus star, or nothing): along the bottom, under the name
	for i in range(loose.size()):
		var x = c.x + (i - (loose.size() - 1) / 2.0) * 130.0
		points[loose[i]["id"]] = Vector2(x, c.y + radii.y * 1.18)
	var above = {}
	for id in points:
		above[id] = points[id].y < c.y - radii.y * 0.3
	var pw = clamp(radii.x * 0.6, 120.0, 230.0)
	var ph = clamp(radii.y * 1.36, 160.0, 330.0)
	var portrait = Rect2(Vector2(c.x - pw / 2.0, c.y - radii.y * 0.78), Vector2(pw, ph))
	var plate = Rect2(Vector2(c.x - pw * 0.85, portrait.end.y + 6), Vector2(pw * 1.7, 40))
	# the room the name has between the first and the last main star, which sit beside the plate (UX round 1: an
	# upright phone's narrow chart drew 1 STAR and 6 STARS over the champion's name)
	var name_room = room.x
	if m > 1:
		var a = points[main[0][2]["id"]].x
		var b = points[main[m - 1][2]["id"]].x
		name_room = abs(b - a) - 2.0 * (STAR_R + NAME_GAP)
	return {"points": points, "above": above, "portrait": portrait, "plate": plate, "centre": c, "radii": radii, "name_room": name_room}

func _picture():
	if _tex == null and art_file != "":
		_tex = CardWidget.texture_for(self, art_file, 704)
	return _tex

func _lit(id):
	return states.get(id, "locked") == "done"

func _draw():
	if plan.is_empty():
		_place()
	var c = plan["centre"]
	var radii = plan["radii"]
	var room = area()
	for d in _dust:
		draw_circle(Vector2(d[0].x * room.x, d[0].y * room.y), d[1], Color(0.85, 0.9, 1.0, d[2]))
	# a soft light behind the champion, and the two orbits
	for i in range(14):
		var r = radii.y * (1.25 - i * 0.07)
		draw_circle(c, r, Color(0.35, 0.45, 0.95, 0.018 + i * 0.002))
	_ellipse(c, radii, Color(UITheme.GOLD, 0.16), 1.2)
	_ellipse(c, radii * OUTER, Color(0.55, 0.65, 1.0, 0.08), 1.0)
	# the lines between stars: gold where both ends are unlocked, a gold dash to the next one you can take
	for n in nodes:
		for req in n.get("requires", []):
			if not points.has(req) or not points.has(n["id"]):
				continue
			var a = points[req]
			var b = points[n["id"]]
			if _lit(req) and _lit(n["id"]):
				draw_line(a, b, Color(UITheme.GOLD, 0.22), 9.0, true)
				draw_line(a, b, UITheme.GOLD_BRIGHT, 2.6, true)
			elif _lit(req):
				draw_dashed_line(a, b, Color(UITheme.GOLD_BRIGHT, 0.75), 2.0, 8.0, true, true)
			else:
				draw_dashed_line(a, b, Color(0.5, 0.58, 0.9, 0.5), 1.4, 6.0, true, true)
	for n in nodes:   # prestige rings, under the orbs (the buttons draw over the chart)
		var t = int(tiers.get(n["id"], 0))
		if t > 0 and points.has(n["id"]):
			var r = STAR_R if str(n.get("kind", "")) == "star" else BONUS_R
			PrestigeLook.draw_ring(self, orb_point(n["id"]), r + 5.0, t)
	_draw_portrait(plan["portrait"])
	_draw_plate(plan["plate"])

func _ellipse(c, radii, col, width):
	var pts = PackedVector2Array()
	for i in range(73):
		var t = TAU * i / 72.0
		pts.append(c + Vector2(cos(t) * radii.x, sin(t) * radii.y))
	draw_polyline(pts, col, width, true)

func _oval(rect: Rect2, grow = 0.0) -> PackedVector2Array:
	var pts = PackedVector2Array()
	var c = rect.get_center()
	var r = rect.size / 2.0 + Vector2(grow, grow)
	for i in range(64):
		var t = TAU * i / 64.0
		pts.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
	return pts

func _draw_portrait(rect: Rect2):
	for i in range(8):
		draw_colored_polygon(_oval(rect, 18 - i * 2), Color(UITheme.GOLD, 0.02 + i * 0.008))
	var pts = _oval(rect)
	draw_colored_polygon(pts, Color("#05070f"))
	var tex = _picture()
	if tex != null:
		var src = ChampionPortrait.face_rect(tex.get_size(), rect.size)
		var uvs = PackedVector2Array()
		var ts = tex.get_size()
		for p in pts:
			var share = (p - rect.position) / rect.size
			uvs.append((src.position + share * src.size) / ts)
		var cols = PackedColorArray()
		cols.resize(pts.size())
		cols.fill(Color.WHITE)
		draw_polygon(pts, cols, uvs, tex)
		# darken the lower edge so the name plate reads
		var low = PackedVector2Array()
		var lc = PackedColorArray()
		for i in range(pts.size()):
			var p = pts[i]
			low.append(p)
			lc.append(Color(0.02, 0.03, 0.08, clamp((p.y - rect.get_center().y) / (rect.size.y / 2.0), 0.0, 1.0) * 0.65))
		draw_polygon(low, lc)
	var ring = pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, UITheme.GOLD, 2.4, true)
	var outer = _oval(rect, 6)
	outer.append(outer[0])
	draw_polyline(outer, Color(UITheme.GOLD, 0.35), 1.0, true)
	if champ_tier > 0:   # the champion's prestige: its tier colour round the portrait, glow first
		var col = PrestigeLook.colour(champ_tier)
		for i in range(4):
			var g = _oval(rect, 8 + i * 2)
			g.append(g[0])
			draw_polyline(g, Color(PrestigeLook.glow(champ_tier), 0.3 - i * 0.06), 3.0, true)
		draw_polyline(ring, col, 3.4 if champ_tier >= 3 else 2.8, true)
		if champ_tier >= 3:
			var o2 = _oval(rect, 5)
			o2.append(o2[0])
			draw_polyline(o2, Color(col, 0.8), 1.4, true)

func _draw_plate(rect: Rect2):
	var font = UITheme.display(700, 2)
	if font == null:
		font = get_theme_default_font()
	var title = champ_name.get_slice(",", 0).to_upper()
	var fs = 20
	var w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var room = float(plan.get("name_room", w))
	while w > room and fs > NAME_MIN_FS:   # smaller letters before the stars at its sides cover it
		fs -= 1
		w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at = Vector2(rect.get_center().x - w / 2.0, rect.position.y + 18)
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT)
	# star pips: lit for each main star unlocked
	var pip = 7.0
	var gap = 20.0
	var x0 = rect.get_center().x - (star_max - 1) * gap / 2.0
	for i in range(star_max):
		var pc = Vector2(x0 + i * gap, rect.position.y + 32)
		var star = PrestigeLook.star_points(pc, pip)
		if champ_tier > 0:   # after a prestige: this tier's colour for stars lit again, the tier below for the rest
			draw_colored_polygon(star, PrestigeLook.colour(champ_tier if i < lit_stars else champ_tier - 1).darkened(0.0 if i < lit_stars else 0.35))
			if i < lit_stars and champ_tier >= 2:
				draw_polyline(star, Color(1, 1, 1, 0.7), 1.0, true)
		elif i < lit_stars:
			draw_colored_polygon(star, UITheme.GOLD_BRIGHT)
		else:
			draw_colored_polygon(star, Color(0.1, 0.12, 0.25, 0.9))
			draw_polyline(star, Color(UITheme.GOLD, 0.5), 1.0, true)
	if champ_tier > 0:   # the tier's name under the pips
		var tname = PrestigeLook.label(champ_tier) + " PRESTIGE"
		var tfs = 12
		var tw = font.get_string_size(tname, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
		var tat = Vector2(rect.get_center().x - tw / 2.0, rect.position.y + 54)
		draw_string_outline(font, tat, tname, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, 3, Color(0, 0, 0, 0.85))
		draw_string(font, tat, tname, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, PrestigeLook.colour(champ_tier))
