extends Control
# Posy, Girlfriend mode's cheerleader (src/progression/girlfriend_mode.gd): a small portrait drawn in code (an
# original character: silver pigtails, a heart clip and two pom-poms; painted frames from art/pets/posy.webp when
# present, see pet_sprites.gd) under your name plate in battle. She cheers your
# kills, Nexus hits and level-ups, pops beaten enemies into hearts, and when you sit on your move for a while (or tap
# her) she suggests one, worked out by the AI as if it played your side. Lives on main (not the page), so the battle
# redrawing after every move does not reset her; poll() reads the battle and does everything, so tests drive it
# without the scene tree.

const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const PetSprites = preload("res://src/ui/pet_sprites.gd")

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
	if ui == null:   # on her own (tools/posy_frames.gd): the tool drives her clock
		return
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
	if (_place_t <= 0.0 or not settled()) and is_inside_tree():
		_place_t = 0.25
		_place()
	if is_inside_tree() and not settled():
		visible = false   # out of sight until its spot for this battle is taken (it never jumps in front of you)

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
	act(MOODS.get(kind, "cheer"))

func _show(text, kind = ""):
	said = text
	said_kind = kind
	said_at = t
	bubble_label.text = text
	bubble.visible = text != ""
	bubble.reset_size()

func cheer():
	act("cheer")

# Her animations: cheer (hop, pom-poms up, wink, hearts), dance (a twirl when you win), shield (a heart ring
# pulses out), sad (droops, a tear; when you are hurt or lose) and think (head tilt, one pom-pom waving, a "!").
const MOODS = {"win": "dance", "shield": "shield", "lose": "sad", "hurt": "sad", "idle": "think"}
const MOOD_FOR = {"cheer": 1.4, "dance": 2.0, "shield": 1.6, "sad": 2.6, "think": 2.8}
var mood = ""
var mood_t = -10.0
func act(m):
	mood = m
	mood_t = t
	if m in ["cheer", "dance", "shield"]:
		cheer_t = t

func mood_amount(m) -> float:
	if mood != m:
		return 0.0
	var k = clamp(1.0 - (t - mood_t) / float(MOOD_FOR.get(m, 1.4)), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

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
	act("think")

func _gui_input(event):
	var tap = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if tap or (event is InputEventScreenTouch and event.pressed):
		accept_event()
		give_hint()

# In a free spot of the bottom-left corner (free_spot.gd; your pet takes the bottom right; 2026-12-08, under the name plate she
# covered the deck pile on phones). Her painted figure stands up out of her disc, so the spot is taller than the disc.
const FreeSpot = preload("res://src/ui/free_spot.gd")
const SPOT_SIDES = [104.0, 88.0, 72.0, 60.0, 52.0]   # as big as the free corner allows (Thomas, 2026-12-08)
var _spot_key = []
var _settled_in = -1     # the battle whose spot is taken (battle_serial)
var spot = null   # her disc's place (global Rect2), null = on her hero's painting
func _place():
	var root = ui.screen_root if is_instance_valid(ui.screen_root) else null
	if root == null or not root.is_inside_tree():
		return
	if ui.game == null or ui.game.phase == "mulligan":
		return   # the opening hand: it waits off the table, so the cards moving away never move it
	var view = get_viewport_rect().size
	# Once per battle, like the pet (battle_pet.gd _place; 2.6 playtest: she kept moving with every move). She waits
	# for your pet to take its spot first, so it never pushes her along.
	var pet = ui.battle_pet if ui.get("battle_pet") != null and ui.battle_pet.active() else null
	if pet != null and not pet.settled():
		return
	var key = [ui.battle_serial, view, UITheme.phone]
	if key != _spot_key:
		var solid = FreeSpot.solids(root, view, [self]) + FreeSpot.reserved(ui)
		if pet != null:
			solid.append(pet.get_global_rect())
		spot = pick_spot(solid, view)
		if FreeSpot.laid_out(ui):
			_spot_key = key
			_settled_in = ui.battle_serial
	if spot != null:
		scale = Vector2.ONE * (spot.size.x / SIDE)
		global_position = spot.position
		return
	var plate = root.find_child("SidePlate%d" % ui.ME, true, false)
	if plate == null or not plate.is_inside_tree():
		return
	var r = plate.get_global_rect()
	scale = Vector2.ONE * (SPOT_SIDES[-1] / SIDE)
	global_position = Vector2(r.end.x - SPOT_SIDES[-1] - 4.0, r.end.y + SPOT_SIDES[-1] * 0.4)

# Her disc's rectangle among `solid` ones: room for the disc plus her head above it (PAINTED_SCALE).
# Upright, your hero fills that corner: she stands wherever the left two thirds of the page have room, else over the
# far end of the hero's painting (_place), never on the Nexus gem.
static func pick_spot(solid: Array, view: Vector2) -> Variant:
	var places = [FreeSpot.bottom_left(view)]
	if view.y > view.x:
		places.append(Rect2(4.0, view.y * 0.08, view.x * 0.66, view.y * 0.92 - 4.0))
	for place in places:
		for s in SPOT_SIDES:
			var tall = s * 1.3
			var r = FreeSpot.find(solid, place, tall)
			if r != null:
				return Rect2(r.position.x + (tall - s) / 2.0, r.end.y - s, s, s)
	return null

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
# How much she is cheering now: 1 right after a cheer, easing to 0 over CHEER_FOR seconds.
const CHEER_FOR = 1.4
func cheer_amount() -> float:
	if mood != "" and not mood in ["cheer", "dance", "shield"]:
		return 0.0
	var k = clamp(1.0 - (t - cheer_t) / CHEER_FOR, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

func _draw():
	var still = UITheme.reduced_motion
	var k = cheer_amount()
	var cheering = k > 0.05
	var sad = mood_amount("sad")
	var think = mood_amount("think")
	var pink = GirlfriendMode.PINK
	# a little hop while she cheers, a slow sway the rest of the time
	var hop = 0.0 if still else -abs(sin(t * 9.0)) * 7.0 * k
	var breathe = 0.0 if still else sin(t * 2.0) * 1.2
	var c = Vector2(SIDE / 2, SIDE / 2 + hop + breathe + 4.0 * sad)
	var r = SIDE / 2 - 3
	var tilt = 0.0 if still else sin(t * 1.3) * 0.05 + sin(t * 9.0) * 0.07 * k
	tilt += 0.16 * think - 0.06 * sad
	if mood == "dance" and not still:   # a twirl when you win
		var f = clamp((t - mood_t) / 0.8, 0.0, 1.0)
		tilt += TAU * f * f * (3.0 - 2.0 * f)
	if mood == "shield" and not still:   # the Heart Shield: rings of pink pulse out from her
		for j in range(2):
			var f = clamp((t - mood_t) * 1.2 - j * 0.3, 0.0, 1.0)
			if f > 0.0 and f < 1.0:
				draw_arc(c, r + 6 + f * 30.0, 0, TAU, 40, Color(pink, 1.0 - f), 3.0 * (1.0 - f) + 1.0, true)
	if PetSprites.has(SHEET):
		_draw_painted(c, r, tilt, k, sad, think, still)
	else:
		_draw_code(c, r, tilt, k, sad, think, still, cheering, pink)
	# thinking: a little gold "!" bobs over her head
	if think > 0.05:
		var ex = c + Vector2(r * 0.55, -r - 12 + (0.0 if still else sin(t * 6.0) * 2.0))
		var gold = Color(UITheme.GOLD_BRIGHT, think)
		draw_line(ex + Vector2(0, -7), ex + Vector2(0, 2), gold, 3.0, true)
		draw_circle(ex + Vector2(0, 6), 1.8, gold)
	# little hearts float up over her while she cheers
	if cheering and not still:
		for j in range(3):
			var f = fmod((t - cheer_t) * 0.9 + j * 0.33, 1.0)
			var hp = c + Vector2((j - 1) * r * 0.7 + sin(t * 3.0 + j) * 4.0, -r - 4 - f * 26.0)
			HudWidgets.draw_heart(self, hp, 4.0 + 2.0 * (1.0 - f), Color(pink.lightened(0.2), (1.0 - f) * k))

# Drawn in code: the fallback when her painted sheet is missing (or painted pets are off).
func _draw_code(c, r, tilt, k, sad, think, still, cheering, pink):
	# pom-poms: at her shoulders, thrown up above her head while she cheers
	var shake = 0.0 if still else sin(t * 22.0) * 4.0 * k
	for side in [-1, 1]:
		var low = c + Vector2(side * (r + 2), r * 0.55 + 4.0 * sad)
		var high = c + Vector2(side * (r + 8), -r * 0.75)
		var up = k if side == -1 else max(k, think)   # thinking, she raises one pom-pom and waves it
		var pc = low.lerp(high, up) + Vector2(shake * side, -abs(shake) * 0.5)
		if side == 1 and think > 0.05 and not still:
			pc += Vector2(sin(t * 8.0) * 5.0 * think, 0)
		var spin = t * (4.0 * k + 0.4) * side
		for j in range(12):
			var ang = TAU * j / 12.0 + spin
			draw_circle(pc + Vector2(cos(ang), sin(ang)) * 6.5, 5.0, Color("#ffd86b") if j % 2 == 0 else pink)
		draw_circle(pc, 4.0, Color("#fff2b0"))
	draw_set_transform(c, tilt, Vector2.ONE)
	var o = Vector2.ZERO   # her centre, drawn in her own tilted frame
	# the frame: a soft pink disc with a white rim
	draw_circle(o, r + 3, Color("#ffe6f2"))
	draw_circle(o, r, Color("#3a1430"))
	draw_circle(o + Vector2(0, -r * 0.2), r * 0.85, Color("#5a2048"))
	var hair = Color("#dfe2ee")   # silver (Thomas, 2026-12-08)
	var hair_dark = Color("#9ea3bd")
	var skin = Color("#ffe3d0")
	var face = o + Vector2(0, r * 0.12)
	var fr = r * 0.52
	# pigtails swing a little behind the beat
	var swing = 0.0 if still else sin(t * 2.6 - 0.6) * 2.0 + sin(t * 9.0 - 0.8) * 3.0 * k
	for side in [-1, 1]:
		var tail = face + Vector2(side * fr * 1.3, -fr * 0.4 + swing * side * 0.4)
		draw_circle(tail + Vector2(side * 1.5, 2), fr * 0.5, hair_dark)
		draw_circle(tail + Vector2(side * swing * 0.5, 0), fr * 0.42, hair)
	draw_circle(face + Vector2(0, -fr * 0.18), fr * 1.12, hair_dark)
	draw_circle(face, fr, skin)
	# bangs: three scallops over the forehead
	for j in range(3):
		draw_circle(face + Vector2((j - 1) * fr * 0.62, -fr * 0.78), fr * 0.46, hair)
	draw_rect(Rect2(face + Vector2(-fr * 0.95, -fr * 1.2), Vector2(fr * 1.9, fr * 0.45)), hair)
	# eyes: open with a sparkle, a blink now and then, and while cheering one happy arc and a wink
	var blink = not still and fmod(t, 3.7) < 0.12
	var ink = Color("#3a2440")
	for side in [-1, 1]:
		var e = face + Vector2(side * fr * 0.38, fr * 0.05)
		if sad > 0.05:   # closed, sad little arcs
			draw_arc(e + Vector2(0, -fr * 0.06), fr * 0.16, PI * 0.15, PI * 0.85, 10, ink, 2.0, true)
		elif cheering:
			if side == 1 and k > 0.5:   # the wink
				draw_line(e + Vector2(-fr * 0.16, fr * 0.02), e + Vector2(fr * 0.16, -fr * 0.04), ink, 2.2, true)
			else:
				draw_arc(e + Vector2(0, fr * 0.08), fr * 0.17, PI * 1.1, PI * 1.9, 10, ink, 2.2, true)
		elif blink:
			draw_line(e + Vector2(-fr * 0.15, 0), e + Vector2(fr * 0.15, 0), ink, 2.0, true)
		else:
			var look = Vector2(sin(t * 0.7) * fr * 0.04, 0) if not still else Vector2.ZERO
			draw_set_transform(c + (e + look).rotated(tilt), tilt, Vector2(1.0, 1.3))
			draw_circle(Vector2.ZERO, fr * 0.15, ink)
			draw_circle(Vector2(fr * 0.05, -fr * 0.06), fr * 0.05, Color.WHITE)
			draw_set_transform(c, tilt, Vector2.ONE)
		var blush = 0.45 + 0.3 * k
		draw_circle(e + Vector2(side * fr * 0.12, fr * 0.32), fr * 0.13, Color(1.0, 0.45, 0.6, blush))
	# mouth: open and happy while cheering, chatting while a line is up, else a smile
	var m = face + Vector2(0, fr * 0.48)
	var talking = not still and said != "" and t - said_at < 1.6 and sin(t * 16.0) > -0.2
	if sad > 0.05:
		draw_arc(m + Vector2(0, fr * 0.12), fr * 0.15, PI * 1.2, PI * 1.8, 10, Color("#a03058"), 2.0, true)
		if not still:   # a tear rolls down
			var f = fmod((t - mood_t) * 0.8, 1.0)
			var tp = face + Vector2(-fr * 0.42, fr * 0.2 + f * fr * 0.6)
			draw_circle(tp, fr * 0.08, Color(0.6, 0.85, 1.0, (1.0 - f) * sad))
	elif cheering or talking:
		var open = fr * (0.14 if cheering else 0.09 + 0.04 * sin(t * 16.0))
		draw_circle(m, open, Color("#c2385f"))
		draw_rect(Rect2(m - Vector2(fr * 0.18, fr * 0.2), Vector2(fr * 0.36, fr * 0.2)), skin)
	else:
		draw_arc(m - Vector2(0, fr * 0.1), fr * 0.17, PI * 0.15, PI * 0.85, 10, Color("#a03058"), 2.0, true)
	# her heart clip, which gives a little beat
	var beat = 1.0 + (0.0 if still else 0.12 * max(0.0, sin(t * 6.0)) * (0.3 + k))
	HudWidgets.draw_heart(self, face + Vector2(fr * 0.85, -fr * 0.95), 6.5 * beat, Color("#ff3d7f"))
	draw_arc(o, r + 2, 0, TAU, 40, Color(pink, 0.9), 2.0, true)
	draw_set_transform(Vector2.ZERO)

# Her painted frames: she stands in her portrait disc and pops out over its top edge.
const SHEET = "posy"
const PAINTED_SCALE = 1.45   # her frame's side, in portrait sides
func painted_frame(k := cheer_amount(), sad := mood_amount("sad"), think := mood_amount("think")) -> String:
	var still = UITheme.reduced_motion
	if sad > 0.05:
		return "sad"
	if mood in ["dance", "shield"] and t - mood_t < float(MOOD_FOR.get(mood, 1.4)):
		return "trick" if t - mood_t < 1.0 or still else "trick_end"
	if k > 0.05:
		return "happy_jump" if not still and abs(sin(t * 9.0)) > 0.5 else "happy"
	if think > 0.05:
		return "trick_end"
	return "idle_blink" if not still and fmod(t, 3.7) < 0.12 else "idle"

func _draw_painted(c, r, tilt, k, sad, think, still):
	var pink = GirlfriendMode.PINK
	draw_set_transform(c, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, r + 3, Color("#ffe6f2"))
	draw_circle(Vector2.ZERO, r, Color("#1c1430"))
	draw_circle(Vector2(0, -r * 0.2), r * 0.85, Color("#2e2050"))
	draw_arc(Vector2.ZERO, r + 2, 0, TAU, 40, Color(pink, 0.9), 2.0, true)
	draw_set_transform(c, tilt, Vector2.ONE)
	PetSprites.draw_frame(self, SHEET, painted_frame(k, sad, think), Vector2(0, r * 0.92), SIDE * PAINTED_SCALE)
	draw_set_transform(Vector2.ZERO)

# Its spot for this battle is taken (the opening hand is kept and the page laid out): until then it stays hidden.
func settled() -> bool:
	return ui != null and ui.game != null and ui.game.phase != "mulligan" and _settled_in == ui.battle_serial
