extends RefCounted
# The map Hunter on screen (2026-12-22; rules in src/adventure/map_hunter.gd): its token on the road behind you, the
# chip that says how far behind it is, and the mark on the run bar's road. All drawn in code. The token and the chip
# open the Hunter's own stop preview (MapHunter.ID), where TURN AND FIGHT is once it is close enough.
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const Movers = preload("res://src/ui/map_movers.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const RED = Color("#e2483d")
const RED_SOFT = Color("#ff9a86")

static var last = {}   # {"run": key, "at": stop id} where the token stood on the last map ("" = before the first stop)

# The stop of your trail the Hunter stands at, `lead` stops behind the last one you finished ("" = it has not reached
# the road's first stop yet).
static func trail_stop(state, lead: int, ahead := "") -> String:
	var trail = state.get("completed", []).duplicate()
	if ahead != "":
		trail.append(ahead)
	var i = trail.size() - 1 - lead
	return str(trail[i]) if i >= 0 else ""

# The token's place (top left corner) for a stop of the trail; before the first stop it waits beside the road's start.
static func spot(at: String, state, centers, size: Vector2, node_size: Vector2, dir) -> Vector2:
	if centers.has(at):
		return AdventureFeel.token_spot(centers[at], size, node_size, dir)
	var first = str(state["completed"][0]) if not state.get("completed", []).is_empty() else ""
	if not centers.has(first):
		var edge = null   # a fresh run: the start is the stop at the road's low end
		for id in centers:
			if edge == null or (centers[id].y > centers[edge].y if dir == "up" else centers[id].x < centers[edge].x):
				edge = id
		if edge == null:
			return Vector2.ZERO
		first = edge
	return Vector2(max(2.0, centers[first].x - size.x - 26.0), centers[first].y - size.y * 0.5)

# Puts the token on the map's view; it walks there from where the last map showed it. Null without a Hunter.
static func add_token(host, view, centers, dir, node_size) -> Variant:
	var s = host.run().state
	if not MapHunter.active(s):
		return null
	var ui = host.ui
	var token = Token.new().setup(MapHunter.can_fight(s))
	token.moving = not UITheme.reduced_motion and ui.effects_level() != "off"
	token.tooltip_text = "The Hunter\n" + MapHunter.rules_text(s)
	token.pressed.connect(host.open_stop_preview.bind(MapHunter.ID))
	var at = trail_stop(s, MapHunter.lead(s))
	var to = spot(at, s, centers, token.size, node_size, dir)
	token.position = to
	token.axis = 1 if dir == "up" else 0
	if view.on_land:   # on the living map it is a walker with its hound, not a badge
		token.embody()
	view.add_child(token)
	var key = "%s|%s|%s" % [s.get("adventure", ""), s.get("seed", 0), s.get("floor", 1)]
	if token.moving and last.get("run", "") == key and str(last["at"]) != at:
		walk(token, spot(str(last["at"]), s, centers, token.size, node_size, dir), to, 0.35)
	last = {"run": key, "at": at}
	return token

static func walk(token, from: Vector2, to: Vector2, wait := 0.0, time := 0.0):
	if time <= 0.0:
		time = AdventureFeel.walk_time(from, to)
	if time <= 0.0 or not token.is_inside_tree():
		return
	if token.get("figure") != null:
		Movers.stride(token, token.figure, from, to, token.axis, wait, time * (1.8 if wait > 0.0 else 1.0))
		return
	token.position = from
	var t = token.create_tween()
	if wait > 0.0:
		t.tween_interval(wait)
	t.tween_method(func(f): token.position = AdventureFeel.walk_point(from, to, f), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# You walk to stop `id`: the Hunter walks with you, onto the stop itself when it will catch you there.
static func follow(host, token, id: String, centers, dir, node_size, time: float):
	var s = host.run().state
	if token == null or not is_instance_valid(token) or not MapHunter.active(s):
		return
	var n = host.run().node(id)
	var gap = MapHunter.lead(s) - (1 if MapHunter.is_rest(n) else 0)
	var at = trail_stop(s, gap, id)
	walk(token, token.position, spot(at, s, centers, token.size, node_size, dir), 0.0, time)
	if gap > 0:
		last["at"] = at

# "HUNTER 4 STOPS BEHIND": opens its preview. Null without a Hunter.
static func add_chip(host, row) -> Variant:
	var s = host.run().state
	if not MapHunter.active(s):
		return null
	return chip(host, row, "HunterChip", MapHunter.chip_text(s), MapHunter.ID, MapHunter.rules_text(s), RED, RED_SOFT, MapHunter.can_fight(s))

# A coloured chip that opens an off-map stop's preview (the Hunter's here, the rival's in rival_ui.gd), or does
# `on_press` (night_ui.gd); `strong`: lit up.
static func chip(host, row, name: String, words: String, id: String, tip: String, tone: Color, soft: Color, strong: bool, on_press = null) -> Button:
	var b = host.ui._add_button(row, words, on_press if on_press != null else host.open_stop_preview.bind(id))
	b.name = name
	UITheme.chip(b, false)
	b.icon = null
	for st in ["normal", "pressed", "hover", "hover_pressed"]:
		var sb = b.get_theme_stylebox(st).duplicate()
		# the tone on dark ink, nearly solid: the map goes on behind these chips
		sb.bg_color = Color(Color(0.04, 0.05, 0.11).lerp(tone, (0.42 if strong else 0.2) + (0.12 if st.begins_with("hover") else 0.0)), 0.94)
		sb.border_color = Color(tone, 0.9 if strong else 0.45)
		sb.set_border_width_all(1)
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE if strong else soft)
	b.tooltip_text = tip
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

# Its place on the run bar's road: the map column (node x) of the stop it stands at, -1 when it is not on the road.
static func road_column(run) -> int:
	if not MapHunter.active(run.state) or (str(run.state.get("node", "")) == MapHunter.ID and run.state.get("status", "") != "combat"):
		return -1   # (its reward is being chosen: it is beaten)
	var n = run.node(trail_stop(run.state, MapHunter.lead(run.state)))
	return int(n.get("x", 0)) if n != null else -1

# The Hunter: two eyes in a thorned crimson ring. Gold glints round it once you can turn on it.
class Token extends Button:
	const THORNS = 8
	var near = false
	var moving = true
	var beat = 0.0
	var axis = 0
	var figure = null   # Movers.Figure on the living map

	func setup(close):
		name = "HunterToken"
		near = close
		flat = true
		size = Vector2(60, 76)
		custom_minimum_size = size
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		return self

	func embody():
		figure = Movers.Figure.new().setup("hunter", RED, 58.0, Vector2(size.x / 2.0, size.y - 6.0), 16.0)
		figure.moving = moving
		add_child(figure)

	func _process(delta):
		if moving:
			beat = fmod(beat + delta * (3.4 if near else 1.7), TAU)
			queue_redraw()

	func _draw():
		var pulse = 0.5 + 0.5 * sin(beat)
		if figure != null:
			if near or is_hovered():   # the ring on the ground says that you can turn on it
				draw_set_transform(figure.home, 0.0, Vector2(1.0, 0.34))
				draw_arc(Vector2.ZERO, 27.0, 0, TAU, 40, Color(UITheme.GOLD_BRIGHT if near else RED_SOFT, 0.45 + 0.5 * pulse), 3.0, true)
				draw_set_transform(Vector2.ZERO)
			return
		var lift = sin(beat * 0.5) * 2.0
		var c = Vector2(size.x / 2.0, 29 + lift)
		var r = 20.0
		draw_circle(Vector2(size.x / 2.0, 72), 9 - lift * 0.5, Color(0, 0, 0, 0.4))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, r - 1), c + Vector2(8, r - 1), Vector2(size.x / 2.0, 65 + lift * 0.5)]), RED)
		for i in range(4):
			draw_circle(c, r + 9 - i * 2.0, Color(RED, 0.05 + 0.07 * pulse * (1.0 if near else 0.5)))
		for i in range(THORNS):
			var a = TAU * i / THORNS + PI / THORNS
			var d = Vector2(cos(a), sin(a))
			var side = Vector2(-d.y, d.x) * 3.4
			draw_colored_polygon(PackedVector2Array([c + d * (r + 1) + side, c + d * (r + 8.0), c + d * (r + 1) - side]), RED)
		draw_circle(c, r + 2, Color(0.07, 0.01, 0.03, 0.96))
		for x in [-6.5, 6.5]:   # no face: two eyes in the dark
			draw_circle(c + Vector2(x, -2), 4.6 + pulse, Color(RED, 0.35))
			draw_circle(c + Vector2(x, -2), 2.6 + pulse * 0.8, RED_SOFT)
		draw_arc(c, r + 1.0, 0, TAU, 40, RED_SOFT if is_hovered() else RED, 2.5, true)
		if near:
			for i in range(4):
				var a = beat * 0.25 + TAU * i / 4.0
				draw_arc(c, r + 11.0, a, a + 0.7, 8, Color(UITheme.GOLD_BRIGHT, 0.35 + 0.5 * pulse), 2.0, true)
