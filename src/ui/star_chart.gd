extends Control
# The constellation screen's sky (2026-12-07, Thomas: "star powers fit a constellation around the champion art
# work"): the champion in the middle, the main stars on an orbit around it from lower left over the top to lower right
# (1 star to 6 stars), and each bonus star just outside the orbit between its star and the next one. Drawn in code in
# the game's own gold-on-night style; the star buttons are NodeButtons added as children.
# layout() is pure data (tests call it with any size); the control lays its buttons out again when it is resized.
# Remade 2026-12-22 (Thomas: "star powers light up and burst when you unlock them"): the champion's whole painting
# stands in the sky, asleep in night blue and waking with every star; lit stars shine, light runs along the lines
# between them (Flow), all six set a halo turning behind the champion (Halo), and ignite() plays a star's unlocking:
# light runs to it from the stars it hangs on, then it bursts (Spark).
const UITheme = preload("res://src/ui/ui_theme.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")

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
const GROW_MAX = 1.35      # how much bigger the stars get on a big window
const FIGURE_ASPECT = 0.778   # a champion painting's width for its height
const NIGHT = Color(0.3, 0.37, 0.66)   # the light on a champion with no star lit
const IGNITE = 0.62        # seconds from the press to the burst

var art_file = ""
var champ_name = ""
var lit_stars = 0
var star_max = 6
var nodes = []        # the constellation's node dicts
var states = {}       # node id -> "done", "open" or "locked"
var buttons = {}      # node id -> NodeButton
var points = {}       # node id -> centre (local), from the last layout
var plan = {}
var _dust = []        # [position share, radius, alpha]: a few fixed faint stars in the sky
var tiers = {}        # node id -> prestige tier its power plays at (rings round the stars); empty = no prestige
var champ_tier = 0    # the champion's prestige tier (the orbit, the pips and the tier's name under them)
var tone = UITheme.GOLD   # the champion's colour: its halo, the light behind it and a part of every burst
var live = false      # the moving parts are on (effects on, no reduced motion)
var figure = null     # the champion's painting
var halo = null       # the rays behind a champion with every star lit
var flow = null       # the light along the lines
var burning = ""      # the star being lit now: drawn unlit until it bursts
var _later = {}       # node id -> the state its button takes at the burst
var wake = 0.0:       # 0: the painting is asleep, 1: every star is lit
	set(v):
		wake = v
		if figure != null:
			figure.modulate = NIGHT.lerp(Color.WHITE, clampf(v, 0.0, 1.0))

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
	halo = Halo.new()
	figure = Figure.new()
	figure.art_file = art_file
	flow = Flow.new()
	flow.chart = self
	for c in [halo, flow]:
		c.material = _light()
	for c in [halo, figure]:   # behind what the chart draws itself
		c.show_behind_parent = true
		add_child(c)
	add_child(flow)
	wake = _wake_for(lit_stars)
	resized.connect(_place)
	return self

# The champion's colour, and whether the sky moves.
func set_mood(colour: Color, moving: bool) -> Control:
	tone = colour
	live = moving
	halo.tone = colour
	halo.visible = lit_stars >= star_max or champ_tier > 0
	for c in [halo, flow]:
		c.set_process(moving)
	return self

func _wake_for(lit) -> float:
	var share = clampf(float(lit) / maxi(star_max, 1), 0.0, 1.0)
	return 0.12 + 0.88 * share if champ_tier == 0 else 0.7 + 0.3 * share

# Prestige look (2026-12-07): each star gets the ring of the tier its power plays at, the portrait and pips the
# champion's tier. lit_stars then counts the stars lit at this tier; the others shine in the tier below.
func set_prestige(node_tiers: Dictionary, tier: int) -> Control:
	tiers = node_tiers
	champ_tier = int(tier)
	wake = _wake_for(lit_stars)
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
	figure.position = plan["figure"].position
	figure.size = plan["figure"].size
	halo.position = figure.position + figure.size * Vector2(0.5, 0.36)
	halo.reach = plan["radii"].y * 1.5
	flow.size = area()
	for id in buttons:
		if not points.has(id):
			continue
		var b = buttons[id]
		b.set_radius((STAR_R if b.glyph == "star" else BONUS_R) * plan["grow"])
		b.caption_above = plan["above"].get(id, false)
		b.position = points[id] - b.center()
		# a bonus star outside the orbit is kept inside a short chart (phones, and 800 px windows)
		var room = area() - b.get_combined_minimum_size().max(b.size)
		b.position = b.position.clamp(Vector2.ZERO, room.max(Vector2.ZERO))
	for id in buttons:
		if points.has(id):
			buttons[id].caption_shift = _clear_of(id)
	queue_redraw()
	flow.trace()
	for c in [halo, figure, flow]:
		c.queue_redraw()

# How far a star's words under its orb must move aside so that no other orb covers them (on a short chart the Legend star
# stood on "The Drowned Court", 2026-12-23).
func _clear_of(id) -> float:
	var b = buttons[id]
	if b.caption_above:
		return 0.0
	var at = orb_point(id)
	var half = b.words_width() / 2.0
	var top = at.y + b.radius + 6.0
	for other in buttons:
		if other == id or not points.has(other):
			continue
		var o = orb_point(other)
		var reach = buttons[other].radius + 4.0
		if o.y + reach < top or o.y - reach > top + (28.0 if b.sub != "" else 14.0) or abs(o.x - at.x) >= half + reach:
			continue
		var side = 1.0 if o.x < at.x else -1.0
		return side * min(half + reach - abs(o.x - at.x), half)
	return 0.0

# How much bigger than STAR_R and BONUS_R the stars are in a chart of this size.
static func grow_for(room: Vector2) -> float:
	return clampf(min(room.x / 1100.0, room.y / 680.0), 1.0, GROW_MAX)

# Where everything goes in a chart of this size: {"points": {id: centre}, "above": {id: caption above the orb},
# "portrait": Rect2 (what no star may cover), "figure": Rect2 (the whole painting, its edges melt into the sky),
# "plate": Rect2 (the name over its foot), "centre", "radii": Vector2 (the main orbit), "grow": the stars' size}.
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
	var fh = min(radii.y * 2.3, (radii.x * 1.5) / FIGURE_ASPECT)
	var figure_at = Rect2(Vector2(c.x - fh * FIGURE_ASPECT / 2.0, c.y - radii.y * 0.92), Vector2(fh * FIGURE_ASPECT, fh))
	var grow = grow_for(room)
	var plate = Rect2(Vector2(c.x - pw * 0.85, max(portrait.end.y + 6, c.y + radii.y * 0.7)), Vector2(pw * 1.7, 40))
	# the room the name has between the first and the last main star, which sit beside the plate (UX round 1: an
	# upright phone's narrow chart drew 1 STAR and 6 STARS over the champion's name)
	var name_room = room.x
	if m > 1:
		var a = points[main[0][2]["id"]].x
		var b = points[main[m - 1][2]["id"]].x
		name_room = abs(b - a) - 2.0 * (STAR_R * grow + NAME_GAP)
	return {"points": points, "above": above, "portrait": portrait, "figure": figure_at, "grow": grow, "plate": plate, "centre": c, "radii": radii, "name_room": name_room}

func _lit(id):
	return states.get(id, "locked") == "done" and id != burning

func _draw():
	if plan.is_empty():
		_place()
	var c = plan["centre"]
	var radii = plan["radii"]
	var room = area()
	var grow = plan["grow"]
	for d in _dust:
		draw_circle(Vector2(d[0].x * room.x, d[0].y * room.y), d[1], Color(0.85, 0.9, 1.0, d[2]))
	# the two orbits; after a prestige the inner one shines in the tier's colour
	if champ_tier > 0:
		_ellipse(c, radii, Color(PrestigeLook.glow(champ_tier), 0.14), 8.0)
		_ellipse(c, radii, Color(PrestigeLook.colour(champ_tier), 0.75), 2.0 if champ_tier < 3 else 2.6)
	else:
		_ellipse(c, radii, Color(UITheme.GOLD, 0.2), 1.2)
	_ellipse(c, radii * OUTER, Color(0.55, 0.65, 1.0, 0.1), 1.0)
	# the lines between stars: gold where both ends are unlocked, a gold dash to the next one you can take
	for n in nodes:
		for req in n.get("requires", []):
			if not points.has(req) or not points.has(n["id"]):
				continue
			var a = orb_point(req)
			var b = orb_point(n["id"])
			if _lit(req) and _lit(n["id"]):
				draw_line(a, b, Color(tone, 0.12), 20.0, true)
				draw_line(a, b, Color(UITheme.GOLD, 0.28), 10.0, true)
				draw_line(a, b, UITheme.GOLD_BRIGHT, 3.0, true)
			elif _lit(req):
				draw_dashed_line(a, b, Color(UITheme.GOLD_BRIGHT, 0.8), 2.0, 8.0, true, true)
			else:
				draw_dashed_line(a, b, Color(0.5, 0.58, 0.9, 0.5), 1.4, 6.0, true, true)
	for n in nodes:   # under the orbs (the buttons draw over the chart): the light of a lit star, its prestige ring
		if not points.has(n["id"]):
			continue
		var r = (STAR_R if str(n.get("kind", "")) == "star" else BONUS_R) * grow
		var at = orb_point(n["id"])
		if _lit(n["id"]):
			_shine(at, r)
		var t = int(tiers.get(n["id"], 0))
		if t > 0:
			PrestigeLook.draw_ring(self, at, r + 5.0, t)
	_draw_plate(plan["plate"])

# The light round a lit star: a glow and long thin rays, four long and four short.
func _shine(at, r):
	for i in range(6):
		draw_circle(at, r + 22 - i * 4, Color(UITheme.GOLD, 0.03 + i * 0.012))
	for i in range(8):
		var d = Vector2.from_angle(TAU * i / 8.0)
		var far = r * (1.95 if i % 2 == 0 else 1.45)
		var side = d.orthogonal() * r * 0.13
		draw_polygon(PackedVector2Array([at + d * r * 0.9 + side, at + d * far, at + d * r * 0.9 - side]),
			PackedColorArray([Color(1.0, 0.9, 0.62, 0.7), Color(1.0, 0.9, 0.62, 0.0), Color(1.0, 0.9, 0.62, 0.7)]))

func _ellipse(c, radii, col, width):
	var pts = PackedVector2Array()
	for i in range(73):
		var t = TAU * i / 72.0
		pts.append(c + Vector2(cos(t) * radii.x, sin(t) * radii.y))
	draw_polyline(pts, col, width, true)

func _draw_plate(rect: Rect2):
	var font = UITheme.ui_font(600, 2)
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
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.85))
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
			draw_circle(pc, pip * 1.5, Color(UITheme.GOLD, 0.12))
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

# ---------- a star lights up ----------

# Plays the unlocking of a star that is already lit in `states`: it waits unlit while light runs to it (from the lit
# stars it hangs on, or out of the champion), bursts after IGNITE seconds, wakes the champion a little more and sends a
# shiver of light through the other lit stars. Stars it opens open at the burst too. `on_burst` is called then.
func ignite(node_id, on_burst = Callable()):
	if not buttons.has(node_id) or not live or not is_inside_tree():
		if on_burst.is_valid():
			on_burst.call()
		return
	var from = _hold(node_id)
	var star = buttons[node_id].glyph == "star"
	var spark = Spark.new()
	spark.name = "Spark"
	spark.chart = self
	spark.material = _light()
	spark.node_id = node_id
	spark.from = from
	spark.big = star
	spark.last = star and lit_stars + 1 >= star_max
	add_child(spark)
	var t = spark.create_tween()
	t.tween_property(spark, "charge", 1.0, IGNITE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_burst.bind(node_id, star, on_burst))
	t.tween_property(spark, "burst", 1.0, 1.15 if spark.last else 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(spark.queue_free)

# The star goes back to how it was before it was bought, and so do the stars it opens. Returns the lit stars it hangs on.
func _hold(node_id) -> Array:
	burning = node_id
	_later = {node_id: buttons[node_id].state}
	buttons[node_id].state = "open"
	var from = []
	for n in nodes:
		var needs = n.get("requires", [])
		if n["id"] == node_id:
			from = needs.filter(func(req): return points.has(req) and _lit(req))
		elif needs.has(node_id) and buttons.has(n["id"]) and buttons[n["id"]].state == "open":
			_later[n["id"]] = "open"
			buttons[n["id"]].state = "locked"
	if buttons[node_id].glyph == "star":
		lit_stars -= 1
		wake = _wake_for(lit_stars)
		halo.visible = lit_stars >= star_max or champ_tier > 0
	queue_redraw()
	flow.trace()
	return from

# ...and lit again, for good.
func _release():
	if buttons[burning].glyph == "star":
		lit_stars += 1
	burning = ""
	for id in _later:
		buttons[id].state = _later[id]
		buttons[id].queue_redraw()
	_later = {}
	queue_redraw()
	flow.trace()

func _burst(node_id, star, on_burst):
	_release()
	if star:
		create_tween().tween_property(self, "wake", _wake_for(lit_stars), 0.9).set_trans(Tween.TRANS_SINE)
		if lit_stars >= star_max and not halo.visible:
			halo.visible = true
			halo.modulate.a = 0.0
			halo.create_tween().tween_property(halo, "modulate:a", 1.0, 1.4)
	_pop(buttons[node_id], 1.4 if star else 1.25, 0.0)
	# the other lit stars answer, the nearest first
	for id in buttons:
		if id != node_id and _lit(id):
			_pop(buttons[id], 1.1, 0.1 + orb_point(id).distance_to(orb_point(node_id)) / 1600.0)
	if on_burst.is_valid():
		on_burst.call()

func _pop(b, mul, at):
	b.pivot_offset = b.center()
	var t = b.create_tween()
	t.tween_interval(at)
	t.tween_property(b, "scale", Vector2(mul, mul), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(b, "modulate", Color(1.7, 1.55, 1.15), 0.09)
	t.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(b, "modulate", Color.WHITE, 0.45)

# ---------- drawn parts ----------

# Drawn as light: it adds to what is under it.
static func _light() -> CanvasItemMaterial:
	var m = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

# A round light, full in its middle and gone at its rim.
class Light:
	static func glow(on, at: Vector2, r: float, col: Color):
		if r < 1.0:
			return
		var pts = PackedVector2Array([at])
		var cols = PackedColorArray([col])
		var tris = PackedInt32Array()
		for ring in [[0.4, 0.42], [1.0, 0.0]]:   # (it falls off fast near the middle, then slowly)
			for i in range(32):
				pts.append(at + Vector2.from_angle(TAU * i / 32.0) * r * ring[0])
				cols.append(Color(col, col.a * ring[1]))
		for i in range(32):
			var j = (i + 1) % 32
			tris.append_array([0, 1 + i, 1 + j, 1 + i, 33 + i, 33 + j, 1 + i, 33 + j, 1 + j])
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), tris, pts, cols)

# The champion's painting, clear at its edges so it stands in the sky without a frame (one mesh, drawn once).
class Figure extends Control:
	const COLS = 14
	const ROWS = 18
	var art_file = ""
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex == null:
			return
		var ts = tex.get_size()
		var src = HomeParts.Picture.cover(ts, size, 0.0)
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		for j in range(ROWS + 1):
			for i in range(COLS + 1):
				var p = Vector2(float(i) / COLS, float(j) / ROWS)
				pts.append(p * size)
				uvs.append((src.position + p * src.size) / ts)
				cols.append(Color(1, 1, 1, clear_at(p)))
		var tris = PackedInt32Array()
		for j in range(ROWS):
			for i in range(COLS):
				var a = j * (COLS + 1) + i
				tris.append_array([a, a + 1, a + COLS + 2, a, a + COLS + 2, a + COLS + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	# How solid the painting is at a share of its width and height: whole in the middle, gone at every edge.
	static func clear_at(p: Vector2) -> float:
		var side = smoothstep(0.5, 0.22, absf(p.x - 0.5))
		return side * smoothstep(0.0, 0.16, p.y) * smoothstep(1.0, 0.55, p.y)

# Rays of the champion's colour turning slowly behind it once every star is lit (drawn once, then only turned).
class Halo extends Control:
	const RAYS = 18
	var tone = Color.WHITE
	var reach = 300.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		set_process(false)
	func _process(delta):
		rotation = fmod(rotation + delta * 0.05, TAU)
	func _draw():
		for i in range(RAYS):
			var a = TAU * i / RAYS
			var far = reach * (1.0 if i % 2 == 0 else 0.72)
			var w = 0.085 if i % 2 == 0 else 0.05
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - w) * far, Vector2.from_angle(a + w) * far]),
				PackedColorArray([Color(tone.lightened(0.3), 0.42), Color(tone, 0.0), Color(tone, 0.0)]))

# Light running along the lit lines from star to star, and a glint on each lit star now and then.
class Flow extends Control:
	const SPEED = 95.0
	const APART = 120.0
	var chart
	var _lines = []    # [from, to]
	var _stars = []    # [where, radius, its own time]
	var _t = 0.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)
	func trace():
		_lines = []
		_stars = []
		for n in chart.nodes:
			var id = n["id"]
			if not chart.points.has(id) or not chart._lit(id):
				continue
			_stars.append([chart.orb_point(id), chart.buttons[id].radius if chart.buttons.has(id) else STAR_R, fmod(hash(str(id)) % 97 * 0.31, 5.0)])
			for req in n.get("requires", []):
				if chart.points.has(req) and chart._lit(req):
					_lines.append([chart.orb_point(req), chart.orb_point(id)])
	func _process(delta):
		_t += delta
		queue_redraw()
	func _draw():
		if not is_processing():
			return
		for l in _lines:
			var long = l[0].distance_to(l[1])
			var n = maxi(1, int(long / APART))
			for i in range(n):
				var f = fposmod(_t * SPEED / long + float(i) / n, 1.0)
				var a = sin(f * PI)
				var at = l[0].lerp(l[1], f)
				draw_circle(at, 6.0, Color(1.0, 0.82, 0.42, 0.22 * a))
				draw_circle(at, 2.4, Color(1.0, 0.95, 0.8, 0.95 * a))
		for s in _stars:
			var f = fmod(_t + s[2], 5.0)
			if f < 0.8:
				glint(self, s[0] + Vector2(-0.45, -0.55) * s[1], s[1] * 0.75, sin(f / 0.8 * PI))
	# A four-pointed glint.
	static func glint(on, at, r, a):
		for d in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			var side = d.orthogonal() * r * 0.09
			on.draw_polygon(PackedVector2Array([at + side, at + d * r, at - side]),
				PackedColorArray([Color(1, 0.97, 0.85, a), Color(1, 0.97, 0.85, 0), Color(1, 0.97, 0.85, a)]))

# A star's unlocking, drawn over the chart: `charge` runs 0 to 1 while the light gathers, then `burst` 0 to 1.
class Spark extends Control:
	const MOTES = 26
	const SHARDS = 30
	var chart
	var node_id = ""
	var from = []
	var big = true
	var last = false
	var _seeds = []
	var charge = 0.0:
		set(v):
			charge = v
			queue_redraw()
	var burst = 0.0:
		set(v):
			burst = v
			queue_redraw()
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 3
	func _ready():
		size = chart.area()
		var rng = RandomNumberGenerator.new()
		rng.seed = hash(str(node_id))
		for i in range(maxi(MOTES, SHARDS)):
			_seeds.append([rng.randf() * TAU, rng.randf(), rng.randf()])
	func _draw():
		var at = chart.orb_point(node_id)
		var r = chart.buttons[node_id].radius
		if burst <= 0.0:
			_gather(at, r)
		else:
			_blaze(at, r)
	func _gather(at, r):
		# light runs along the lines to the star (out of the champion for a first star)
		var starts = from.map(func(id): return chart.orb_point(id))
		if starts.is_empty():
			starts = [chart.plan["figure"].get_center()]
		for p in starts:
			var head = p.lerp(at, charge)
			draw_line(p, head, Color(chart.tone, 0.3), 16.0, true)
			draw_line(p, head, Color(1.0, 0.86, 0.5, 0.9), 3.4, true)
			Light.glow(self, head, 30.0, Color(1.0, 0.9, 0.62, 0.95))
			draw_circle(head, 5.0, Color(1.0, 0.97, 0.88))
		# motes of light fall into it, faster and faster
		for i in range(MOTES):
			var s = _seeds[i]
			var f = clampf((charge - s[1] * 0.45) / 0.55, 0.0, 1.0)
			if f <= 0.0 or f >= 1.0:
				continue
			var far = r * (2.2 + s[2] * 2.6) * (1.0 - f)
			var p = at + Vector2.from_angle(s[0] + f * 1.4) * (r * 0.5 + far)
			draw_circle(p, 5.0, Color(chart.tone, 0.25 * f))
			draw_circle(p, 1.6 + s[2] * 1.4, Color(1.0, 0.93, 0.75, 0.4 + 0.6 * f))
		Light.glow(self, at, r * 1.7 * charge, Color(1.0, 0.88, 0.55, 0.8 * charge))
	func _blaze(at, r):
		var k = (1.9 if last else 1.35) if big else 0.95
		var out = 1.0 - burst
		# the flash
		Light.glow(self, at, r * 4.4 * k * (0.7 + 0.5 * burst), Color(1.0, 0.92, 0.7, out * out))
		Light.glow(self, at, r * 1.8 * k, Color(1.0, 0.97, 0.88, out))
		# long rays that open and thin out
		for i in range(12):
			var a = TAU * i / 12.0 + 0.13
			var d = Vector2.from_angle(a)
			var far = r * k * ((4.6 if i % 2 == 0 else 3.0) * (0.35 + 0.65 * burst))
			var side = d.orthogonal() * r * 0.22 * out
			draw_polygon(PackedVector2Array([at + side, at + d * far, at - side]),
				PackedColorArray([Color(1.0, 0.94, 0.75, 0.85 * out), Color(chart.tone, 0.0), Color(1.0, 0.94, 0.75, 0.85 * out)]))
		# two rings, gold and the champion's colour
		for ring in [[4.4, UITheme.GOLD_BRIGHT, 5.0], [3.0, chart.tone.lightened(0.25), 9.0]]:
			draw_arc(at, r * (0.9 + ring[0] * k * burst), 0, TAU, 64, Color(ring[1], 0.9 * out), ring[2] * out + 0.6, true)
		# shards fly out and fall a little
		for i in range(SHARDS if big else 18):
			var s = _seeds[i]
			var d = Vector2.from_angle(s[0])
			var p = at + d * r * (1.0 + (2.0 + 4.5 * s[1]) * k * burst) + Vector2(0, 46.0 * burst * burst)
			var tail = d * (6.0 + 16.0 * s[2]) * out
			draw_line(p - tail, p, Color(1.0, 0.86, 0.5, out), 1.5 + 2.2 * s[2] * out, true)
			draw_circle(p, 1.5 + 2.0 * s[2] * out, Color(1.0, 0.97, 0.85, out))
