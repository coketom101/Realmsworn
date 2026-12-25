extends Button
# A round, drawn map node used by the adventure map and the constellation: an orb with a glyph,
# a caption underneath, and a state (open = can be chosen, done, locked, current).
const UITheme = preload("res://src/ui/ui_theme.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")

var glyph = "battle"   # battle, elite, boss, shop, healer, card, power, relic, gold, event, star, bonus, fog
var state = "locked":   # only an open stop pulses, so only it runs _process (phone speed pass)
	set(v):
		state = v
		set_process(v == "open")
var caption = ""
var sub = ""
var radius = 24.0
var pulse = 0.0
var mark = ""   # a third line, such as the enemy effect of a battle stop; draws a small rune on the orb too
const MARK_COLOR = Color(0.82, 0.6, 1.0)
var picture = null   # a Texture2D drawn inside the orb instead of the glyph (star powers with a picture)
var picture_2 = null   # a second face that shares the orb: two final bosses to choose from (src/adventure/boss_choice.gd)
var trial = ""   # "offered" or "taken": a battle trial badge on the upper left (AdventureRun.trial_for)
const PORTENT_COLOUR = Color("#7fd6ff")
var ground = []   # the badge of a living battlefield, in the same place: what its lanes do ("fire", "ice", "flood")
var portent = false   # a blue badge on the lower right: this battle has a portent, a rule both sides play under
var mission = null   # a Color: a flag in it on the lower right: this battle has a mission (src/adventure/missions.gd), never a portent
# An adventure stop (clean-up 2026-12-23): up to five badges and three lines of words crowded round one orb. A stop you
# can enter, or are pointing at, shows them all; one further on keeps its name and the one badge that matters most,
# and a finished one only its name. (Its details list the rest on hover, a hold or a press.)
var map_stop = false
var tier = ""   # "rare" or "epic": a stop tier star on the lower left of the orb (src/adventure/wayfarers.gd)
const TIER_COLORS = {"rare": Color(0.45, 0.70, 1.0), "epic": Color(0.80, 0.50, 1.0)}
# What kind of stop it is at a glance (UI overhaul part 3): the ring and the sign of a stop you can't enter yet carry
# its kind's colour. Open stops stay gold.
const KIND_COLORS = {"battle": Color("#d98a86"), "elite": Color("#f0985a"), "boss": Color("#f0645c"), "shop": Color("#e6c36a"),
	"healer": Color("#74d69c"), "event": Color("#c39bf0"), "relic": Color("#6fd0d8"), "item": Color("#6fd0d8"), "gold": Color("#e6c36a")}
var golden = false   # a golden foe waits here (src/adventure/gilded.gd): gold rings and glints round the orb
const GOLDEN = Color("#ffd264")
var grudge = false   # a grudge foe waits here (src/adventure/grudges.gd): a red double ring and three claw marks
const GRUDGE_COLOR = Color("#ff7a6a")
var echo = false   # an Echo of a deck you won with (src/adventure/echoes.gd): its orb repeats itself, fainter each time
const ECHO_COLOR = Color("#74e6f0")
var monster = false   # a wild monster joins this battle (src/ui/monster_ui.gd)
var giant = false   # a giant boss (src/adventure/giants.gd): a ring of eight stones round the orb
const GIANT_COLOR = Color("#ff9a5a")
var tracks = false   # fresh tracks of the monster you are after (src/progression/bounties.gd): a green paw at its left
var claimed = false   # the road rival took this stop (src/adventure/road_rival.gd): a blue pennant on the orb
const CLAIMED_COLOR = Color("#4f7dff")
var caption_shift = 0.0     # how far the words move sideways from under the orb (another orb stands in their way)
var caption_above = false   # the caption goes over the orb (stars in the upper half of the constellation)
var asleep = Color(0.6, 0.6, 0.68)   # the light on the picture while locked (the constellation's stars are darker)
var selected = false        # a white ring: the star whose details are showing

func setup(glyph_name, node_state, caption_text, sub_text = "", r = 24.0):
	glyph = glyph_name
	state = node_state
	caption = caption_text
	sub = sub_text
	radius = r
	text = ""
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(max(r * 2 + 70, 120), r * 2 + 44)
	size = custom_minimum_size
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	return self

# Another size for the orb (the constellation's stars grow with the window).
func set_radius(r):
	if is_equal_approx(r, radius):
		return
	radius = r
	custom_minimum_size = Vector2(max(r * 2 + 70, 120), r * 2 + 44)
	size = custom_minimum_size
	queue_redraw()

func center():
	if caption_above:
		return Vector2(size.x / 2, size.y - radius - 6)
	return Vector2(size.x / 2, radius + 6)

# Which of its badges and words it shows now: {"tracks", "twist", "mark", "tier", "sub": bool}.
func shows(hot: bool) -> Dictionary:
	if not map_stop or hot or state in ["open", "current"]:
		return {"tracks": tracks, "twist": true, "mark": mark != "", "tier": tier != "", "sub": sub != ""}
	if state == "done":
		return {"tracks": false, "twist": false, "mark": false, "tier": false, "sub": false}
	var twist = portent or monster or mission != null or not ground.is_empty()
	return {"tracks": tracks, "twist": twist and not tracks, "mark": mark != "" and not tracks and not twist,
		"tier": tier != "" and not tracks and not twist and mark == "", "sub": sub != "" and picture != null}

func _ready():
	set_process(state == "open")

func _process(delta):
	if state == "open":
		pulse = fmod(pulse + delta, 2.0)
		queue_redraw()

func _draw():
	var c = center()
	var r = radius
	var hot = is_hovered()
	var show = shows(hot)
	var gold = UITheme.GOLD
	var wave = 0.5 + 0.5 * sin(pulse * PI)
	var ring = Color("#3a4677")
	var fill = Color("#0a1233")
	var ink = Color("#8d97c8")
	if KIND_COLORS.has(glyph):
		ring = Color(KIND_COLORS[glyph], 0.6)
		ink = Color(KIND_COLORS[glyph], 0.9)
	match state:
		"open":
			for i in range(6):
				draw_circle(c, r + 12 - i * 2, Color(gold, (0.03 + i * 0.015) * (0.6 + 0.4 * wave)))
			ring = UITheme.GOLD_BRIGHT
			fill = Color("#141e4e")
			ink = UITheme.GOLD_BRIGHT
		"done":
			ring = gold
			fill = Color("#2e220a")
			ink = gold
		"current":
			for i in range(5):
				draw_circle(c, r + 10 - i * 2, Color(0.5, 0.7, 1.0, 0.05 + i * 0.02))
			ring = Color("#8fb4ff")
			fill = Color("#122458")
			ink = Color.WHITE
	if hot and state != "locked":
		ring = ring.lightened(0.3)
	draw_circle(c + Vector2(0, 2), r + 1, Color(0, 0, 0, 0.5))
	draw_circle(c, r, fill)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.5, Color(1, 1, 1, 0.05))
	if picture != null:
		_picture_disc(c, r - 2.0)
	draw_arc(c, r, 0, TAU, 48, ring, 2.0 if state != "locked" else 1.6, true)
	if glyph == "boss":
		draw_arc(c, r + 4, 0, TAU, 48, Color(ring, 0.6), 1.0, true)
	if giant:
		var col_g = Color(GIANT_COLOR, 0.95 if state != "locked" else 0.7)
		for k in range(8):
			var mid = TAU * (k + 0.5) / 8.0
			draw_arc(c, r + 6, mid - 0.29, mid + 0.29, 8, Color(0, 0, 0, 0.6), 6.5, true)
			draw_arc(c, r + 6, mid - 0.27, mid + 0.27, 8, col_g, 4.0, true)
	if golden:
		for i in range(4):
			draw_circle(c, r + 10 - i * 2, Color(GOLDEN, 0.05 + i * 0.03))
		draw_arc(c, r, 0, TAU, 48, GOLDEN, 2.6, true)
		draw_arc(c, r + 4, 0, TAU, 48, Color(GOLDEN, 0.7), 1.2, true)
		for k in range(3):
			var ang = -PI * 0.5 + TAU * k / 3.0 + pulse * PI * 0.25
			var p = c + Vector2(cos(ang), sin(ang)) * (r + 4)
			var g = 4.5
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -g), p + Vector2(g * 0.3, -g * 0.3), p + Vector2(g, 0),
				p + Vector2(g * 0.3, g * 0.3), p + Vector2(0, g), p + Vector2(-g * 0.3, g * 0.3), p + Vector2(-g, 0),
				p + Vector2(-g * 0.3, -g * 0.3)]), Color(1.0, 0.96, 0.8, 0.95))
	if selected:
		draw_arc(c, r + 5, 0, TAU, 48, Color(1, 1, 1, 0.9), 2.0, true)
	if grudge:
		var a = 0.95 if state != "locked" else 0.6
		draw_arc(c, r + 3, 0, TAU, 48, Color(GRUDGE_COLOR, a), 2.0, true)
		draw_arc(c, r + 7, 0, TAU, 48, Color(GRUDGE_COLOR, a * 0.5), 1.0, true)
		var cat = c + Vector2(0, (r + 4) * (1.0 if caption_above else -1.0))   # the free side: the corners hold other badges
		draw_circle(cat, 8.0, Color("#2a0a08"))
		for k in range(3):
			var x = (k - 1) * 3.6
			draw_line(cat + Vector2(x - 2.0, -5.0), cat + Vector2(x + 2.0, 5.0), Color(GRUDGE_COLOR, a), 1.6, true)
	if echo:
		var a = 0.95 if state != "locked" else 0.6
		for k in range(3):   # the same half ring three times on either side
			for side in [0.0, PI]:
				draw_arc(c, r + 4.0 + k * 5.0, side - 0.75 + k * 0.1, side + 0.75 - k * 0.1, 20, Color(ECHO_COLOR, a * (1.0 - k * 0.3)), 2.2 - k * 0.5, true)
	if picture == null:
		_glyph(c, r * 0.5, ink)
	if show["tracks"]:
		var paw = c - Vector2(r + 3.0, 0)
		draw_circle(paw, 11.0, Color("#0c1a0c"), true, -1.0, true)
		draw_arc(paw, 11.0, 0, TAU, 24, Color(BountyUI.GREEN, 0.9), 1.5, true)
		BountyUI.paw(self, paw, 7.5, BountyUI.GREEN)
	if claimed:
		var foot = c + Vector2(r * 0.25, -r * 0.35)
		var top = foot - Vector2(0, r * 0.95)
		draw_line(foot, top, Color("#dfe6ff"), 2.0, true)
		draw_colored_polygon(PackedVector2Array([top, top + Vector2(r * 0.85, r * 0.26), top + Vector2(0, r * 0.52)]), CLAIMED_COLOR)
	if show["tier"] and TIER_COLORS.has(tier):   # a four-pointed star (its gem looked like the enemy effect's rune)
		var gat = c + Vector2(-r * 0.72, r * 0.62)
		var g = 8.0 if tier == "epic" else 7.0
		var star = PackedVector2Array()
		for k in range(8):
			star.append(gat + Vector2.from_angle(-PI * 0.5 + TAU * k / 8.0) * (g if k % 2 == 0 else g * 0.42))
		draw_circle(gat, g + 1.5, Color(0.03, 0.04, 0.1, 0.85), true, -1.0, true)
		draw_colored_polygon(star, Color(TIER_COLORS[tier].lightened(0.2), 0.95 if state != "locked" else 0.75))
	if trial != "":
		var tat = c + Vector2(-r * 0.72, -r * 0.72)
		var td = 7.0
		var badge = PackedVector2Array([tat + Vector2(0, -td), tat + Vector2(td, 0), tat + Vector2(0, td), tat + Vector2(-td, 0)])
		draw_colored_polygon(badge, Color("#ffb85a") if trial == "taken" else Color("#3a2410"))
		badge.append(badge[0])
		draw_polyline(badge, Color("#ffb85a"), 1.5, true)
		_text_center(get_theme_default_font(), "!", tat + Vector2(0, 4), 10, Color("#1a0e04") if trial == "taken" else Color("#ffb85a"), false)
	if portent and show["twist"]:
		var pat = c + Vector2(r * 0.72, r * 0.62)   # lower right (upper right is the stop effect rune)
		var pd = 7.0
		var pb = PackedVector2Array([pat + Vector2(0, -pd), pat + Vector2(pd, 0), pat + Vector2(0, pd), pat + Vector2(-pd, 0)])
		draw_colored_polygon(pb, Color("#0e2230"))
		pb.append(pb[0])
		draw_polyline(pb, PORTENT_COLOUR, 1.5, true)
		draw_circle(pat, 2.4, PORTENT_COLOUR)
	elif not ground.is_empty() and show["twist"]:   # three upright lanes, in the colours of what they do
		var gat = c + Vector2(r * 0.72, r * 0.62)
		draw_circle(gat, 9.0, Color("#0d1020"))
		draw_arc(gat, 9.0, 0, TAU, 20, Color(BattlefieldView.COLOURS[ground[0]], 0.9), 1.5, true)
		for i in range(3):
			draw_rect(Rect2(gat + Vector2(-5.5 + i * 4.0, -4.5), Vector2(3.0, 9.0)), BattlefieldView.COLOURS[ground[i % ground.size()]])
	elif monster and show["twist"]:   # a wild monster joins this fight: three green slashes
		var mat = c + Vector2(r * 0.72, r * 0.62)
		draw_circle(mat, 9.0, Color("#0b1a10"))
		draw_arc(mat, 9.0, 0, TAU, 20, Color(MonsterUI.COLOUR, 0.9), 1.5, true)
		MonsterUI.Kit.claw(self, mat, 6.5, MonsterUI.COLOUR)
	if mission != null and show["twist"]:
		var mat = c + Vector2(r * 0.76, r * 0.62)
		draw_circle(mat, 9.5, Color("#10122a"))
		draw_arc(mat, 9.5, 0, TAU, 28, mission, 1.5, true)
		draw_line(mat + Vector2(-3.5, 6), mat + Vector2(-3.5, -6), Color(0.95, 0.93, 0.86), 1.5, true)
		draw_colored_polygon(PackedVector2Array([mat + Vector2(-3, -6), mat + Vector2(6, -3), mat + Vector2(-3, 1)]), mission)
	var font = UITheme.ui_font(600, 1)
	if font == null:
		font = get_theme_default_font()
	var fs = 11
	var col = UITheme.TEXT if state != "locked" else UITheme.DIM
	if state == "open":
		col = UITheme.GOLD_BRIGHT
	var cap_y = c.y + r + (20 if giant else 16)
	var sub_y = c.y + r + (34 if giant else 30)
	if caption_above:
		cap_y = c.y - r - (22 if sub != "" else 9)
		sub_y = c.y - r - 9
	_text_center(font, caption.to_upper(), Vector2(c.x + caption_shift, cap_y), fs, col)
	if show["sub"]:
		_text_center(get_theme_default_font(), sub, Vector2(c.x + caption_shift, sub_y), 11, Color(UITheme.DIM, 0.9 if state != "locked" else 0.75))
	if show["mark"]:
		var at = c + Vector2(r * 0.72, -r * 0.72)
		var d = 6.0
		var rune = PackedVector2Array([at + Vector2(0, -d), at + Vector2(d, 0), at + Vector2(0, d), at + Vector2(-d, 0)])
		draw_colored_polygon(rune, Color("#2a1440"))
		rune.append(rune[0])
		draw_polyline(rune, MARK_COLOR, 1.5, true)
		if map_stop and state == "locked" and not hot:
			return   # the rune says there is one; its name waits until you point at it
		_text_center(get_theme_default_font(), mark, Vector2(c.x, c.y + r + (43 if sub != "" else 30) + (4 if giant else 0)), 10,
			Color(MARK_COLOR, 0.95 if state != "locked" else 0.65))

# How wide the words under (or over) the orb are, with their plate.
func words_width() -> float:
	var w = UITheme.ui_font(600, 1).get_string_size(caption.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	return max(w, get_theme_default_font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 10.0

# The picture cut to a disc (a polygon with UVs, so no shader or clipping node), dimmed while locked.
func _picture_disc(c, r):
	if picture_2 == null:
		_disc_part(c, r, picture, 0.0, TAU)
		return
	_disc_part(c, r, picture, PI * 0.6, PI)
	_disc_part(c, r, picture_2, -PI * 0.4, PI)
	var cut = Vector2.from_angle(PI * 0.6) * r
	draw_line(c + cut, c - cut, Color(UITheme.GOLD_BRIGHT, 0.9), 2.0, true)

func _disc_part(c, r, tex, from, sweep):
	var pts = PackedVector2Array()
	var uvs = PackedVector2Array()
	for i in range(41 if sweep < TAU else 40):
		var ang = from + sweep * i / 40.0
		var d = Vector2(cos(ang), sin(ang))
		pts.append(c + d * r)
		uvs.append(Vector2(0.5, 0.5) + d * 0.5)
	var tint = Color.WHITE if state == "done" else (Color(0.85, 0.85, 0.9) if state == "open" else asleep)
	var cols = PackedColorArray()
	cols.resize(pts.size())
	cols.fill(tint)
	draw_polygon(pts, cols, uvs, tex)

func _text_center(font, s, at, fs, col, plated = true):
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if plated:
		_plate(at, w, fs)
	draw_string_outline(font, at - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.8))
	draw_string(font, at - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _plate(at, w, fs):
	# a soft dark plate under the words, so the lines between stops/stars never run through them (UI pass 2026-12-11)
	var plate = StyleBoxFlat.new()
	plate.bg_color = Color(0.01, 0.015, 0.05, 0.62)
	plate.set_corner_radius_all(4)
	draw_style_box(plate, Rect2(at.x - w / 2 - 5, at.y - fs * 0.95, w + 10, fs * 1.3))

func _glyph(c, s, col):
	var lw = 2.0
	match glyph:
		"battle", "elite":
			draw_line(c + Vector2(-s, s), c + Vector2(s, -s), col, lw, true)
			draw_line(c + Vector2(s, s), c + Vector2(-s, -s), col, lw, true)
			draw_line(c + Vector2(-s * 0.9, s * 0.4), c + Vector2(-s * 0.4, s * 0.9), col, lw, true)
			draw_line(c + Vector2(s * 0.9, s * 0.4), c + Vector2(s * 0.4, s * 0.9), col, lw, true)
			if glyph == "elite":
				_crown(c + Vector2(0, -s * 1.45), s * 0.55, col)
		"boss":
			_crown(c + Vector2(0, s * 0.1), s * 1.1, col)
		"shop":
			draw_arc(c + Vector2(0, s * 0.25), s * 0.8, 0, TAU, 24, col, lw, true)
			draw_line(c + Vector2(-s * 0.35, -s * 0.55), c + Vector2(s * 0.35, -s * 0.55), col, lw, true)
			draw_line(c + Vector2(-s * 0.2, -s * 0.9), c + Vector2(0, -s * 0.55), col, lw, true)
			draw_line(c + Vector2(s * 0.2, -s * 0.9), c + Vector2(0, -s * 0.55), col, lw, true)
		"healer":
			draw_rect(Rect2(c + Vector2(-s * 0.25, -s * 0.85), Vector2(s * 0.5, s * 1.7)), col)
			draw_rect(Rect2(c + Vector2(-s * 0.85, -s * 0.25), Vector2(s * 1.7, s * 0.5)), col)
		"card":
			draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.85), Vector2(s * 1.2, s * 1.7)), col, false, lw)
			draw_line(c + Vector2(-s * 0.3, -s * 0.2), c + Vector2(s * 0.3, -s * 0.2), col, 1.2, true)
			draw_line(c + Vector2(-s * 0.3, s * 0.2), c + Vector2(s * 0.3, s * 0.2), col, 1.2, true)
		"power", "bonus":
			var k = 1.0 if glyph == "power" else 0.75
			var pts = PackedVector2Array()
			for i in range(9):
				var rad = s * k if i % 2 == 0 else s * 0.28 * k
				var ang = -PI / 2 + TAU * i / 8.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Color(col, 0.35))
			draw_polyline(pts, col, 1.5, true)
		"relic":
			var pts = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.75, -s * 0.2), c + Vector2(0, s),
				c + Vector2(-s * 0.75, -s * 0.2), c + Vector2(0, -s)])
			draw_colored_polygon(pts, Color(col, 0.3))
			draw_polyline(pts, col, lw, true)
			draw_line(c + Vector2(-s * 0.75, -s * 0.2), c + Vector2(s * 0.75, -s * 0.2), col, 1.2, true)
		"item":   # a gem
			var pts = PackedVector2Array([c + Vector2(-s * 0.55, -s * 0.45), c + Vector2(s * 0.55, -s * 0.45), c + Vector2(s * 0.85, -s * 0.05),
				c + Vector2(0, s * 0.85), c + Vector2(-s * 0.85, -s * 0.05), c + Vector2(-s * 0.55, -s * 0.45)])
			draw_colored_polygon(pts, Color(col, 0.3))
			draw_polyline(pts, col, lw, true)
			draw_line(c + Vector2(-s * 0.85, -s * 0.05), c + Vector2(s * 0.85, -s * 0.05), col, 1.2, true)
			draw_line(c + Vector2(-s * 0.2, -s * 0.05), c + Vector2(0, s * 0.85), Color(col, 0.7), 1.0, true)
			draw_line(c + Vector2(s * 0.2, -s * 0.05), c + Vector2(0, s * 0.85), Color(col, 0.7), 1.0, true)
		"champion":   # two allies, one behind the other
			draw_circle(c + Vector2(s * 0.35, -s * 0.45), s * 0.26, Color(col, 0.45))
			draw_arc(c + Vector2(s * 0.35, s * 0.55), s * 0.5, PI, TAU, 16, Color(col, 0.6), 1.4, true)
			draw_circle(c + Vector2(-s * 0.2, -s * 0.3), s * 0.32, Color(col, 0.35))
			draw_arc(c + Vector2(-s * 0.2, -s * 0.3), s * 0.32, 0, TAU, 20, col, lw, true)
			draw_arc(c + Vector2(-s * 0.2, s * 0.85), s * 0.65, PI, TAU, 18, col, lw, true)
			draw_line(c + Vector2(-s * 0.85, s * 0.85), c + Vector2(s * 0.45, s * 0.85), col, lw, true)
		"upgrade":   # an arrow rising from an anvil
			draw_rect(Rect2(c + Vector2(-s * 0.85, s * 0.35), Vector2(s * 1.7, s * 0.3)), Color(col, 0.5))
			draw_rect(Rect2(c + Vector2(-s * 0.35, s * 0.65), Vector2(s * 0.7, s * 0.3)), Color(col, 0.5))
			draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, -s * 0.9), col, lw, true)
			draw_line(c + Vector2(-s * 0.45, -s * 0.45), c + Vector2(0, -s * 0.9), col, lw, true)
			draw_line(c + Vector2(s * 0.45, -s * 0.45), c + Vector2(0, -s * 0.9), col, lw, true)
		"removal":   # a card struck through
			draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.8), Vector2(s * 1.1, s * 1.6)), col, false, lw)
			draw_line(c + Vector2(-s * 0.9, s * 0.9), c + Vector2(s * 0.9, -s * 0.9), col, lw + 0.5, true)
		"treasure":   # a chest
			draw_rect(Rect2(c + Vector2(-s * 0.9, -s * 0.15), Vector2(s * 1.8, s * 0.95)), Color(col, 0.3))
			draw_rect(Rect2(c + Vector2(-s * 0.9, -s * 0.15), Vector2(s * 1.8, s * 0.95)), col, false, lw)
			draw_arc(c + Vector2(0, -s * 0.15), s * 0.9, PI, TAU, 18, col, lw, true)
			draw_rect(Rect2(c + Vector2(-s * 0.15, -s * 0.05), Vector2(s * 0.3, s * 0.35)), col)
		"gold":
			draw_circle(c, s * 0.85, Color(col, 0.25))
			draw_arc(c, s * 0.85, 0, TAU, 24, col, lw, true)
			draw_arc(c, s * 0.5, 0, TAU, 24, col, 1.2, true)
		"event":
			var font = UITheme.ui_font(600, 0)
			if font == null:
				font = get_theme_default_font()
			var fs = int(s * 2.2)
			var w = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-w / 2, s * 0.75), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		"fog":   # map fog (src/adventure/map_fog.gd): a stop too far ahead to see, three faint dots
			for i in [-1, 0, 1]:
				draw_circle(c + Vector2(i * s * 0.62, 0), s * 0.17, Color(col, 0.7))
		"star":
			var pts = PackedVector2Array()
			for i in range(11):
				var rad = s * 1.05 if i % 2 == 0 else s * 0.45
				var ang = -PI / 2 + TAU * i / 10.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Color(col, 0.45 if state == "done" else 0.15))
			draw_polyline(pts, col, 1.6, true)
		_:
			draw_circle(c, s * 0.4, col)

func _crown(c, s, col):
	var pts = PackedVector2Array([c + Vector2(-s, s * 0.5), c + Vector2(-s, -s * 0.5), c + Vector2(-s * 0.5, 0), c + Vector2(0, -s * 0.8),
		c + Vector2(s * 0.5, 0), c + Vector2(s, -s * 0.5), c + Vector2(s, s * 0.5), c + Vector2(-s, s * 0.5)])
	draw_colored_polygon(pts, Color(col, 0.3))
	draw_polyline(pts, col, 1.8, true)
