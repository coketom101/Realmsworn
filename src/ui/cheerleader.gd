extends Control
# Posy, Girlfriend mode's cheerleader (src/progression/girlfriend_mode.gd): a small portrait drawn in code (an
# original character: pink pigtails, a heart clip and two pom-poms) under your name plate in battle. She cheers your
# kills, Nexus hits and level-ups, pops beaten enemies into hearts, and when you sit on your move for a while (or tap
# her) she suggests one, worked out by the AI as if it played your side. Lives on main (not the page), so the battle
# redrawing after every move does not reset her; poll() reads the battle and does everything, so tests drive it
# without the scene tree.

const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const SIDE = 72.0          # the portrait's size
const IDLE_HINT = 14.0     # seconds on your move before she offers a hint by herself
const SAY_FOR = 3.2        # seconds a line stays up
const BUBBLE_W = 230.0

var ui                     # main.gd
var t = 0.0                # her clock (blinks, bounces)
var cheer_t = -10.0        # when she last cheered (bounce and happy eyes)
var said = ""              # what she is saying now ("" = quiet)
var said_kind = ""
var said_at = -10.0
var hint_action = null     # the move she last suggested
var hints_taken = 0        # suggestions you followed this battle (achievement "Good Listener")
var _game = null
var _fx_seen = 0
var _moves = 0
var _idle = 0.0
var _hinted = false
var _over_said = false
var _foe_rects = {}        # enemy uid -> last seen rect (hearts pop where a beaten unit stood)
var _count = {}            # kind -> how many lines of that kind so far (lines take turns)
var _place_t = 0.0
var _rng = RandomNumberGenerator.new()   # only for where hearts drift (looks, never the battle)
var bubble: PanelContainer
var bubble_label: Label

func _init(main_ui = null):
	ui = main_ui
	name = "Cheerleader"
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = Vector2(SIDE, SIDE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "%s, your cheerleader. Tap her for a hint." % GirlfriendMode.NAME
	z_index = 40
	visible = false
	bubble = PanelContainer.new()
	bubble.name = "CheerBubble"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st = UITheme.box(Color(0.16, 0.04, 0.12, 0.92), Color(GirlfriendMode.PINK, 0.9), 2, 14)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	bubble.add_theme_stylebox_override("panel", st)
	bubble.position = Vector2(SIDE + 8, 6)
	bubble.visible = false
	add_child(bubble)
	bubble_label = Label.new()
	bubble_label.name = "CheerText"
	bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.custom_minimum_size.x = BUBBLE_W
	bubble_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	bubble_label.add_theme_color_override("font_color", Color("#ffe6f2"))
	bubble.add_child(bubble_label)

# Whether she is on the table now: Girlfriend mode in a battle against the AI that you are playing (not a replay).
func active() -> bool:
	return ui != null and ui.girlfriend_on() and ui.screen == "combat" and ui.game != null and ui.ai_enabled and not ui.watching

func _process(delta):
	poll(delta)
	if visible:
		queue_redraw()

func poll(delta = 0.0):
	t += delta
	visible = active()
	if not visible:
		_game = null
		return
	var game = ui.game
	if not is_same(game, _game):
		_new_battle(game)
	_read_fx(game)
	_read_board(game)
	if game.history.size() != _moves:
		_moved(game)
	if game.phase == "over":
		if not _over_said:
			_over_said = true
			say("win" if game.winner == ui.ME else "lose")
	elif _my_move(game):
		_idle += delta
		if _idle >= IDLE_HINT and not _hinted:
			_hinted = true
			give_hint()
	if said != "" and t - said_at > SAY_FOR:
		said = ""
		bubble.visible = false
	_place_t -= delta
	if _place_t <= 0.0 and is_inside_tree():
		_place_t = 0.25
		_place()

func _new_battle(game):
	_game = game
	_fx_seen = game.fx.size()
	_moves = game.history.size()
	_idle = 0.0
	_hinted = false
	_over_said = game.phase == "over"
	hint_action = null
	_foe_rects = {}
	if game.history.size() <= 1:   # a fresh battle (undo and Take back rebuild it: no second hello)
		hints_taken = 0
		say("start")

func _moved(game):
	if hint_action != null and game.history.size() > _moves and _same_move(game.history[_moves], hint_action):
		hints_taken += 1
		cheer()
	_moves = game.history.size()
	_idle = 0.0
	_hinted = false
	hint_action = null

static func _same_move(a, b) -> bool:
	if typeof(a) != TYPE_DICTIONARY or typeof(b) != TYPE_DICTIONARY or a.get("type") != b.get("type"):
		return false
	match str(a.get("type")):
		"play", "choose":
			return int(a.get("index", -1)) == int(b.get("index", -1))
		"attack":
			var x = a.get("attackers", []).duplicate()
			var y = b.get("attackers", []).duplicate()
			x.sort()
			y.sort()
			return x == y
	return true

# Your move: you hold priority (or must answer a choice) in a running battle and the enemy is not about to act.
func _my_move(game) -> bool:
	if game.phase == "mulligan" or game.phase == "over" or ui.ai_busy:
		return false
	if not game.choices.is_empty():
		return int(game.choices[0].get("player", -1)) == ui.ME
	return game.priority == ui.ME

# The board's new events: what she reacts to, strongest first.
func _read_fx(game):
	if game.fx.size() < _fx_seen:
		_fx_seen = 0
	var events = game.fx.slice(_fx_seen)
	_fx_seen = game.fx.size()
	var best = ""
	for e in events:
		var kind = ""
		match str(e.get("t", "")):
			"heart_shield":
				kind = "shield" if int(e.get("p", -1)) == ui.ME else ""
			"level_up":
				kind = "level_up" if int(e.get("p", -1)) == ui.ME else ""
			"strike":
				if e.has("nexus") and int(e.get("amount", 0)) > 0:
					kind = "strike" if int(e["nexus"]) != ui.ME else ("hurt" if int(e["amount"]) >= 3 else "")
		if kind != "" and (best == "" or _rank(kind) > _rank(best)):
			best = kind
	if best != "":
		say(best)

static func _rank(kind) -> int:
	return ["hurt", "strike", "kill", "level_up", "shield"].find(kind)

# Enemy units that left the board since the last look pop into hearts where they stood.
func _read_board(game):
	var foe = 1 - ui.ME
	var now = {}
	for u in game.players[foe]["board"]:
		now[u["uid"]] = true
		var w = ui.unit_widgets.get(u["uid"])
		if is_instance_valid(w) and w.is_inside_tree():
			_foe_rects[u["uid"]] = w.get_global_rect()
		elif not _foe_rects.has(u["uid"]):
			_foe_rects[u["uid"]] = Rect2()
	var gone = 0
	for uid in _foe_rects.keys():
		if not now.has(uid):
			if _foe_rects[uid].size != Vector2.ZERO:
				hearts(_foe_rects[uid].get_center())
			_foe_rects.erase(uid)
			gone += 1
	if gone > 0 and (said == "" or _rank(said_kind) < _rank("kill")):
		say("kill")

func say(kind):
	var text = GirlfriendMode.line(kind, _count.get(kind, 0))
	_count[kind] = int(_count.get(kind, 0)) + 1
	_show(text, kind)
	if kind != "lose" and kind != "hurt" and kind != "idle":
		cheer()

func _show(text, kind = ""):
	said = text
	said_kind = kind
	said_at = t
	bubble_label.text = text
	bubble.visible = text != ""
	bubble.reset_size()

func cheer():
	cheer_t = t

# Posy's suggestion for your move: what the AI would do on your side (public information only, as it plays).
func hint_text() -> String:
	var game = ui.game
	if game == null or game.phase == "over" or game.phase == "mulligan":
		return ""
	var action = AIPlayer.new("midrange", "normal").choose(game.clone(), ui.ME)
	var text = GirlfriendMode.describe_hint(ui.db, game, action, ui.ME)
	hint_action = action if text != "" else null
	return text

func give_hint():
	var text = hint_text()
	_show(text if text != "" else GirlfriendMode.line("idle", _count.get("idle", 0)), "hint")
	cheer()

func _gui_input(event):
	var tap = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if tap or (event is InputEventScreenTouch and event.pressed):
		accept_event()
		give_hint()

# Under your name plate (left column, phone and PC layouts alike).
func _place():
	var plate = ui.screen_root.find_child("SidePlate%d" % ui.ME, true, false) if is_instance_valid(ui.screen_root) else null
	if plate == null or not plate.is_inside_tree():
		return
	var r = plate.get_global_rect()
	global_position = Vector2(r.position.x, r.end.y + 10)

# A little shower of hearts rising from `at` (global position). Off with Battle effects off.
func hearts(at: Vector2):
	if not is_inside_tree() or ui.effects_level() == "off":
		return
	var n = 3 if ui.effects_level() == "reduced" or UITheme.reduced_motion else 6
	for i in range(n):
		var h = Heart.new()
		h.tint = GirlfriendMode.PINK.lerp(GirlfriendMode.PINK_DEEP, _rng.randf() * 0.6)
		h.size = Vector2(20, 20)
		h.z_index = 45
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_parent().add_child(h)
		h.global_position = at + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-10, 10)) - h.size / 2
		h.scale = Vector2.ONE * _rng.randf_range(0.6, 1.1)
		h.modulate.a = 0.0
		var tw = h.create_tween()
		tw.tween_interval(0.35 + i * 0.06)
		tw.tween_property(h, "modulate:a", 1.0, 0.12)
		tw.tween_property(h, "position:y", h.position.y - _rng.randf_range(50, 90), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(h, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
		tw.tween_callback(h.queue_free)

class Heart extends Control:
	var tint = Color.HOT_PINK
	func _draw():
		HudWidgets.draw_heart(self, size / 2, size.x / 2, tint)

# ---------- the portrait ----------
func _draw():
	var cheering = t - cheer_t < 1.2
	var bob = sin(t * 14.0) * 3.0 if cheering and not UITheme.reduced_motion else sin(t * 2.0) * 1.0
	var c = Vector2(SIDE / 2, SIDE / 2 + bob)
	var r = SIDE / 2 - 3
	var pink = GirlfriendMode.PINK
	# pom-poms behind her shoulders, shaking while she cheers
	var shake = sin(t * 20.0) * 4.0 if cheering and not UITheme.reduced_motion else 0.0
	for side in [-1, 1]:
		var pc = c + Vector2(side * (r + 2), r * 0.55 + side * shake)
		for k in range(10):
			var ang = TAU * k / 10.0 + t * (1.5 if cheering else 0.0)
			draw_circle(pc + Vector2(cos(ang), sin(ang)) * 6.0, 5.0, Color("#ffd86b") if k % 2 == 0 else pink)
	# the frame: a soft pink disc with a white rim
	draw_circle(c, r + 3, Color("#ffe6f2"))
	draw_circle(c, r, Color("#3a1430"))
	draw_circle(c + Vector2(0, -r * 0.2), r * 0.85, Color("#5a2048"))
	var hair = Color("#f27fb2")
	var hair_dark = Color("#c95790")
	var skin = Color("#ffe3d0")
	var face = c + Vector2(0, r * 0.12)
	var fr = r * 0.52
	# pigtails and the back of her hair
	for side in [-1, 1]:
		draw_circle(face + Vector2(side * fr * 1.25, -fr * 0.35), fr * 0.5, hair_dark)
		draw_circle(face + Vector2(side * fr * 1.35, -fr * 0.45), fr * 0.42, hair)
	draw_circle(face + Vector2(0, -fr * 0.18), fr * 1.12, hair_dark)
	draw_circle(face, fr, skin)
	# bangs: three scallops over the forehead
	for k in range(3):
		draw_circle(face + Vector2((k - 1) * fr * 0.62, -fr * 0.78), fr * 0.46, hair)
	draw_rect(Rect2(face + Vector2(-fr * 0.95, -fr * 1.2), Vector2(fr * 1.9, fr * 0.45)), hair)
	# eyes: open with a sparkle, closed for a blink, happy arcs while cheering
	var blink = fmod(t, 3.7) < 0.12
	for side in [-1, 1]:
		var e = face + Vector2(side * fr * 0.38, fr * 0.05)
		if cheering:
			draw_arc(e + Vector2(0, fr * 0.08), fr * 0.17, PI * 1.1, PI * 1.9, 10, Color("#3a2440"), 2.2, true)
		elif blink:
			draw_line(e + Vector2(-fr * 0.15, 0), e + Vector2(fr * 0.15, 0), Color("#3a2440"), 2.0, true)
		else:
			draw_set_transform(e, 0.0, Vector2(1.0, 1.3))
			draw_circle(Vector2.ZERO, fr * 0.15, Color("#3a2440"))
			draw_circle(Vector2(fr * 0.05, -fr * 0.06), fr * 0.05, Color.WHITE)
			draw_set_transform(Vector2.ZERO)
		draw_circle(e + Vector2(side * fr * 0.12, fr * 0.32), fr * 0.13, Color(1.0, 0.45, 0.6, 0.45))   # blush
	# mouth: a smile, open and happy while cheering
	var m = face + Vector2(0, fr * 0.48)
	if cheering:
		draw_circle(m, fr * 0.14, Color("#c2385f"))
		draw_rect(Rect2(m - Vector2(fr * 0.16, fr * 0.16), Vector2(fr * 0.32, fr * 0.14)), skin)
	else:
		draw_arc(m - Vector2(0, fr * 0.1), fr * 0.17, PI * 0.15, PI * 0.85, 10, Color("#a03058"), 2.0, true)
	# her heart clip
	HudWidgets.draw_heart(self, face + Vector2(fr * 0.85, -fr * 0.95), 6.5, Color("#ff3d7f"))
	draw_arc(c, r + 2, 0, TAU, 40, Color(pink, 0.9), 2.0, true)
