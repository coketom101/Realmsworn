extends RefCounted
# What a Team Ultimate (src/engine/team_ult.gd) looks like: the partner's small ring that hangs on your Ultimate, the
# words that explain a pair, the strip that shows a pair's move where you pick a champion, and the cut-in where the two
# champions come together. Drawn in code over their own paintings.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const FaceCircle = preload("res://src/ui/face_circle.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")

const FULL = Color("#ffd76a")
const FILL = Color("#6fb4ff")
const FOE = Color("#ff6a5a")
const MATE_PART = 0.46     # a partner's ring against the Ultimate it hangs on
const MATE_LEAST = 30.0
const MOST = 2             # rings on one Ultimate: the nearest to ready (a third covers its words)

# The partners worth a ring, nearest to ready first: those standing before those still to come.
static func shown(game, side: int) -> Array:
	var t = game.players[side].get("team", {})
	if t.is_empty() or game.players[side]["ult"]["used"]:
		return []
	var rank = func(kind):
		var a = t["partners"][kind]
		return (2.0 if TeamUlt.on_board(game, side, kind) != null else 0.0) + float(a["points"]) / float(a["need"])
	var kinds = t["partners"].keys()
	kinds.sort_custom(func(a, b): return [rank.call(b), a] < [rank.call(a), b])
	return kinds.slice(0, MOST)

# What the hover panel and the card say about a partner.
static func words(game, side: int, kind: String) -> String:
	var a = game.players[side]["team"]["partners"][kind]
	return "%s with %s: %s\n%s\n%s" % ["Team Ultimate" if side == 0 else "Enemy Team Ultimate", a["name"], a["move"]["name"], a["move"]["text"], state(game, side, kind)]

static func state(game, side: int, kind: String) -> String:
	var a = game.players[side]["team"]["partners"][kind]
	var stands = TeamUlt.on_board(game, side, kind) != null
	var full = int(a["points"]) >= int(a["need"])
	if TeamUlt.ready(game, side).has(kind):
		return "Ready! It takes the place of the Ultimate."
	if not full:
		return "%s is %d%% charged. %s%s to charge." % [a["name"], int(100.0 * int(a["points"]) / int(a["need"])), "" if stands else "Get %s on the board, then: " % a["name"], str(a["how"])]
	if not stands:
		return "%s is charged but has to be on the board." % a["name"]
	if TeamUlt.on_board(game, side, game.players[side]["team"]["lead"]) == null:
		return "%s is charged. Your lead champion has to be on the board too." % a["name"]
	return "%s is charged. Now fill your Ultimate." % a["name"]

# A partner's ring: its face, how far it is charged, dim while it is not on the board.
class Mate extends Button:
	var art_file = ""
	var frac = 0.0
	var here = false
	var ready_now = false
	var mine = true
	var clock = 0.0
	func setup(a: Dictionary, path: String, stands: bool, can: bool, is_mine: bool, d: float):
		name = "Partner"
		set_meta("compact", true)
		art_file = path
		here = stands
		ready_now = can
		mine = is_mine
		frac = clampf(float(a["points"]) / float(a["need"]), 0.0, 1.0)
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(d, d)
		size = Vector2(d, d)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can else Control.CURSOR_ARROW
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		set_process(can and not UITheme.reduced_motion)
		return self
	func _process(delta):
		clock += delta
		queue_redraw()
	func _draw():
		var c = size / 2.0
		var r = size.x / 2.0 - 3.0
		var tone = FULL if mine else FOE
		if ready_now:
			draw_circle(c, r + 5.0 + 2.0 * sin(clock * 3.2), Color(tone, 0.28))
		draw_circle(c, r + 2.0, Color(0.012, 0.018, 0.06, 1.0))
		FaceCircle.draw(self, art_file, c, r - 2.0, Color.WHITE if ready_now else (Color(0.72, 0.76, 0.9) if here else Color(0.34, 0.37, 0.47)))
		var w = max(3.0, size.x * 0.08)
		draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.14), w, true)
		if frac > 0.0:
			var fill = tone if frac >= 1.0 else (FILL if mine else FOE.darkened(0.1))
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * frac, 40, fill if here else Color(fill, 0.55), w, true)
		if is_hovered():
			draw_arc(c, r + w, 0, TAU, 40, Color(1, 1, 1, 0.4), 1.5, true)

# Where the i-th ring of `n` sits on an Ultimate of diameter `d`: down its left shoulder, inside the column.
static func spot(i: int, d: float, m: float) -> Vector2:
	var a = PI + 0.62 - 0.86 * i
	return Vector2.ONE * d / 2.0 + Vector2(cos(a), sin(a)) * (d * 0.5 + m * 0.16) - Vector2.ONE * m / 2.0

# Everything is charged and both stand, but it isn't your move.
static func waits(team: Dictionary, part: float, used: bool, can: bool) -> bool:
	return bool(team["ready"]) and part >= 1.0 and not used and not can

# ---------- picking a champion ----------
# "TEAM ULTIMATE  Twin Warpath" and what it does, for the places where a second champion is chosen. {} without one.
static func pair(db, lead: Dictionary, partner: Dictionary, held := []) -> Dictionary:
	if lead.is_empty() or partner.is_empty() or db.champion_kind(str(lead.get("card", ""))) == db.champion_kind(str(partner.get("card", ""))):
		return {}
	return TeamUlt.move_for(db, lead, partner, held)

# The same as a line of a champion's tooltip where you pick a partner ("" while Team Ultimates are off).
static func pair_tip(ui, lead_id: String, partner_id: String) -> String:
	if not ui.team_on():
		return ""
	var move = pair(ui.db, ui.db.champions.get(lead_id, {}), ui.db.champions.get(partner_id, {}))
	return "" if move.is_empty() else "\nTeam Ultimate - %s: %s" % [move["name"], move["text"]]

# ---------- the cut-in ----------
const SHOW = 2.1         # seconds it shows
const LEAD = 1.7         # and when what the pair does starts to land
const MEET = 0.16        # part of SHOW at which the two halves meet
const BLEED = 90.0
class CutIn extends Control:
	var arts = ["", ""]      # the lead's painting, the partner's
	var title = ""
	var words = ""
	var who = ""
	var mine = true
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		var into = clampf(t / MEET, 0.0, 1.0)
		into = into * into * (3.0 - 2.0 * into)
		var out = clampf((t - 0.88) / 0.12, 0.0, 1.0)
		var a = into * (1.0 - out)
		var tone = FULL if mine else FOE
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.62 * a))
		var h = min(size.y * 0.5, size.x * 0.62)
		var top = size.y * 0.44 - h / 2.0
		var lean = h * 0.16
		var mid = size.x / 2.0
		var gone = size.x * 0.62 * (1.0 - into + out)   # they come in from the two sides, and part again
		var push = 14.0 * clampf((t - MEET) / (1.0 - MEET), 0.0, 1.0)
		_half(0, Rect2(-gone, top, mid, h), lean, push)
		_half(1, Rect2(mid + gone, top, mid, h), lean, push)
		if into >= 1.0:
			var flash = clampf(1.0 - (t - MEET) / 0.12, 0.0, 1.0)
			var seam = [Vector2(mid + lean, top - 10), Vector2(mid - lean, top + h + 10)]
			draw_line(seam[0], seam[1], Color(tone, 0.28 * (1.0 - out)), 18.0 + 90.0 * flash, true)
			draw_line(seam[0], seam[1], Color(tone.lightened(0.5), 1.0 - out), 5.0 + 10.0 * flash, true)
			if flash > 0.0:
				draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.82, 0.55 * flash))
		if t > MEET:
			_says(clampf((t - MEET) / 0.06, 0.0, 1.0) * (1.0 - out), top + h, tone)

	# One champion's half: its painting up to the slanted seam, darker towards the foot, a line above and below.
	func _half(i: int, r: Rect2, lean: float, push: float):
		var tone = FULL if mine else FOE
		var inner = r.end.x if i == 0 else r.position.x   # the edge at the seam
		var outer = r.position.x if i == 0 else r.end.x
		var pts = PackedVector2Array([Vector2(outer, r.position.y), Vector2(inner + lean, r.position.y), Vector2(inner - lean, r.end.y), Vector2(outer, r.end.y)])
		draw_colored_polygon(pts, Color(0.02, 0.028, 0.08, 1.0))
		var tex = CardWidget.texture_for(self, arts[i], 700.0) if arts[i] != "" else null
		if tex != null:
			var ts = tex.get_size()
			var wide = r.size.x + lean
			var head = HeroPanel.face_top(arts[i], tex)
			var k = max(wide / ts.x, r.size.y / ts.y) * (1.0 + push * 0.004)
			var v0 = min(head, ts.y - r.size.y / k)
			var u0 = (ts.x - wide / k) / 2.0
			var left = r.position.x if i == 0 else r.position.x - lean
			var uvs = PackedVector2Array()
			for p in pts:
				uvs.append(Vector2(clampf((u0 + (p.x - left) / k) / ts.x, 0.0, 1.0), clampf((v0 + (p.y - r.position.y) / k) / ts.y, 0.0, 1.0)))
			var low = Color(0.30, 0.30, 0.38)
			draw_polygon(pts, PackedColorArray([Color.WHITE, Color.WHITE, low, low]), uvs, tex)
		draw_line(pts[0], pts[1], tone, 3.0, true)
		draw_line(pts[3], pts[2], tone, 3.0, true)

	# The move's name over the foot of the two paintings and what it does under them.
	func _says(a: float, foot: float, tone: Color):
		var f = UITheme.display(800, 1)
		var g = UITheme.ui_font(600, 1)
		if f == null:
			f = ThemeDB.fallback_font
		if g == null:
			g = ThemeDB.fallback_font
		var room = min(size.x - 2.0 * BLEED - 24.0, 900.0)
		var x = (size.x - room) / 2.0
		var fs = int(min(72.0, size.y * 0.085))
		while fs > 20 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 2
		draw_string(g, Vector2(x, foot - fs * 1.25), ("TEAM ULTIMATE" if mine else "ENEMY TEAM ULTIMATE") + "   " + who, HORIZONTAL_ALIGNMENT_CENTER, room, 17, Color(tone, a))
		draw_string_outline(f, Vector2(x, foot - fs * 0.25), title, HORIZONTAL_ALIGNMENT_CENTER, room, fs, 12, Color(0, 0, 0, 0.8 * a))
		draw_string(f, Vector2(x, foot - fs * 0.25), title, HORIZONTAL_ALIGNMENT_CENTER, room, fs, Color(1, 1, 1, a))
		draw_multiline_string(g, Vector2(x, foot + 30.0), words, HORIZONTAL_ALIGNMENT_CENTER, room, 18, 5, Color("#e2e8fa", a))

static func cut_in(layer: Control, step: Dictionary, faces: Array, at: float, speed_tween: Callable) -> Control:
	var c = CutIn.new()
	c.name = "TeamCutIn"
	c.arts = faces
	c.title = str(step["name"]).to_upper()
	c.words = str(step["text"])
	c.who = str(step.get("who", "")).to_upper()
	c.mine = bool(step.get("mine", true))
	layer.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # out over the page's margins, to the window's own edges
		c.set_offset(side, -BLEED)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		c.set_offset(side, BLEED)
	c.z_index = 30
	var tw = speed_tween.call(c)
	if at > 0.0:
		tw.tween_interval(at)
	tw.tween_property(c, "t", 1.0, SHOW)
	tw.tween_callback(c.queue_free)
	return c
