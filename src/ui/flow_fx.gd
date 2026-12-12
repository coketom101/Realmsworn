extends RefCounted
# The battle's in-between moments (animation audit, 2026-12-08, Thomas: "audit every animation moment and add
# what's missing or plain"). BattleFx already shows blows, deaths, spells, draws, level-ups and keyword work; these
# are the quieter moments that used to happen with no motion at all:
#   tick / tick_done  a landmark's countdown turning one notch (the dial on its tile), and running out
#   equip / forge     equipment dropping onto a unit and locking on; a Forge blow on its gear
#   transform         a unit becoming another card without levelling (swirl and a quick turn of the card)
#   draw_foe          the enemy's cards sliding from its deck into its hand (backs only: its hand stays hidden)
#   token_pass        the attack token crossing the table to the side that attacks this round
#   mulligan          the cards you swapped flying back into your deck before the new ones come in
#   gem               a new mana gem lighting up
#   extra(before, after, events, full, out, timing)  pure data: adds the steps above (tested)
#   play_step(layer, step, widgets, orbs, more, make_card)  draws one step (only inside the scene tree)
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const STEPS = ["tick", "tick_done", "equip", "forge", "transform", "draw_foe", "token_pass", "mulligan", "gem"]
const DURATION = {"tick": 0.7, "tick_done": 1.1, "equip": 0.9, "forge": 0.9, "transform": 0.9, "draw_foe": 0.7,
	"token_pass": 0.9, "mulligan": 0.8, "gem": 0.6}
const TICK_GAP = 0.15        # one landmark's tick after another's
const MAX_FOE_DRAWS = 4      # card backs shown flying to the enemy's hand in one move
const TOKEN_FLIGHT = 0.45
const MULLIGAN_AWAY = 0.35   # swapped cards leave before the new ones fly in
const EQUIP_DROP = 0.32

static var speed = 1.0       # BattleFx.speed
static var flashes = true    # BattleFx.flashes

static func extra(before, after, events, full, out, timing):
	var land = max(float(timing.get("after_cast", 0.0)), float(timing.get("struck", 0.0)))
	# countdowns: each landmark's latest notch in this move (a dial run out says so once)
	var ticks = {}
	var order = []
	for e in events:
		if e.get("t") != "countdown":
			continue
		var uid = e.get("uid", -1)
		if not ticks.has(uid):
			order.append(uid)
		ticks[uid] = e
	var k = 0
	for uid in order:
		var e = ticks[uid]
		var done = int(e.get("left", 1)) <= 0
		out.append({"anim": "tick_done" if done else "tick", "at": float(timing.get("after_cast", 0.0)) + 0.05 + k * TICK_GAP,
			"uid": uid, "side": int(e.get("p", 0)), "card": str(e.get("card", "")), "left": int(e.get("left", 0)), "big": full})
		k += 1
	# equipment and Forge: a unit whose gear is new, or whose gear grew
	var units_b = before.get("units", {})
	for uid in after.get("units", {}):
		var now = after["units"][uid]
		if not units_b.has(uid) or str(now.get("equip", "")) == "":
			continue
		var was = units_b[uid]
		if str(was.get("equip", "")) != str(now["equip"]):
			out.append({"anim": "equip", "at": land + 0.05, "uid": uid, "card": str(now["equip"]), "side": int(now.get("side", 0)), "fly": full})
		elif int(now.get("forge", 0)) > int(was.get("forge", 0)):
			out.append({"anim": "forge", "at": land + 0.05, "uid": uid, "amount": int(now.get("forge", 0)) - int(was.get("forge", 0)), "big": full})
	# a unit turned into another card (BattleFx tags it TRANSFORMED): a swirl and a quick turn of the card
	var shaped = []
	for st in out:
		if st.get("anim") == "tag" and str(st.get("text", "")) == "TRANSFORMED":
			shaped.append({"anim": "transform", "at": max(0.0, float(st["at"]) - 0.1), "uid": st["uid"], "big": full})
	out.append_array(shaped)
	var mulligan = str(before.get("battle_phase", "")) == "mulligan" and str(after.get("battle_phase", "")) != "mulligan"
	if mulligan:
		out.append({"anim": "mulligan", "at": 0.0, "fly": full})
		for st in out:
			if st.get("anim") == "draw":
				st["at"] = float(st["at"]) + MULLIGAN_AWAY
	# the enemy draws: card backs slide from its deck into its hand
	var hb = before.get("hand_n", [0, 0])
	var ha = after.get("hand_n", [0, 0])
	if hb.size() > 1 and ha.size() > 1 and int(ha[1]) > int(hb[1]) and not mulligan:
		out.append({"anim": "draw_foe", "at": 0.1, "n": min(int(ha[1]) - int(hb[1]), MAX_FOE_DRAWS), "fly": full})
	# a new round: the attack token crosses the table to the side that holds it now
	var new_round = int(after.get("round", 0)) > int(before.get("round", 0)) and int(after.get("round", 0)) > 1
	if new_round and full:
		var tok = after.get("token", [false, false])
		if tok.size() > 1 and bool(tok[0]) != bool(tok[1]):
			var to = 0 if tok[0] else 1
			out.append({"anim": "token_pass", "at": 0.1, "from": 1 - to, "to": to})
			for st in out:
				if st.get("anim") == "token":
					st["at"] = 0.1 + TOKEN_FLIGHT
	# a new mana gem: it lights up with a spark
	var mb = before.get("mana", [])
	var ma = after.get("mana", [])
	if mb.size() > 1 and ma.size() > 1:
		for p in range(2):
			if typeof(mb[p]) == TYPE_ARRAY and typeof(ma[p]) == TYPE_ARRAY and mb[p].size() > 1 and ma[p].size() > 1 and int(ma[p][1]) > int(mb[p][1]):
				out.append({"anim": "gem", "at": 0.45 if new_round else land, "side": p, "n": int(ma[p][1]) - int(mb[p][1]), "gems": int(ma[p][1])})

static func duration_of(anim) -> float:
	return float(DURATION.get(anim, 0.5))

# ---------- play side ----------
static func _tw(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

static func _centre(n) -> Vector2:
	return n.get_global_rect().get_center()

static func _local(layer, global_pos) -> Vector2:
	return global_pos - layer.get_global_rect().position if layer is Control else global_pos

static func play_step(layer, s, widgets, orbs, more, make_card = Callable()):
	var at = float(s["at"])
	match s["anim"]:
		"tick", "tick_done":
			var w = more.get("lands", {}).get(s["uid"])
			var rect = w.get_global_rect() if is_instance_valid(w) else more.get("land_rects", {}).get(s["uid"], Rect2())
			if rect.size == Vector2.ZERO:
				return
			var done = s["anim"] == "tick_done"
			var col = Color(1.0, 0.86, 0.5)
			if is_instance_valid(w):
				_pulse(w, at, 1.08 if not done else 1.16, Color(1.5, 1.3, 0.85))
			Juice.ring(layer, rect.get_center(), col, at, 0.9 if not done else 1.5)
			_dial(layer, rect, int(s.get("left", 0)), at, done)
			Painted.play(layer, "countdown_done" if done else "countdown_tick", rect.get_center(), at, {"seed": int(s["uid"]), "scale": clamp(rect.size.x / 150.0, 0.6, 1.3)})
			if done:
				Juice.callout(layer, "COUNTDOWN!", rect.get_center() + Vector2(0, -rect.size.y * 0.7 if int(s.get("side", 0)) == 0 else rect.size.y * 0.7), at + 0.1, col, 24, true, "", 0.4)
		"equip":
			var w = widgets.get(s["uid"])
			if not is_instance_valid(w):
				return
			var r = w.get_global_rect()
			var hit = at + (EQUIP_DROP if s.get("fly", true) else 0.0)
			if s.get("fly", true) and make_card.is_valid():
				var c = make_card.call(s["card"], Vector2(84, 118))
				if c != null:
					_drop_gear(layer, c, r, at, int(s.get("side", 0)))
			Painted.play(layer, "equip_lock", r.get_center(), hit, {"seed": int(s["uid"]), "scale": clamp(r.size.x / 180.0, 0.6, 1.3)})
			_pulse(w, hit, 1.07, Color(1.3, 1.4, 1.7))
			Juice.tag(layer, w, "EQUIPPED", null, Color(0.7, 0.85, 1.0), hit + 0.05, true)
		"forge":
			var w = widgets.get(s["uid"])
			if not is_instance_valid(w):
				return
			var r = w.get_global_rect()
			Painted.play(layer, "forge", r.get_center(), at, {"seed": int(s["uid"]) * 3, "scale": clamp(r.size.x / 180.0, 0.6, 1.3)})
			_slam(w, at)
			Juice.tag(layer, w, "FORGED +%d" % int(s.get("amount", 1)), null, Color(1.0, 0.65, 0.3), at + 0.08, true)
		"transform":
			var w = widgets.get(s["uid"])
			if not is_instance_valid(w):
				return
			Painted.play(layer, "transform", _centre(w), at, {"seed": int(s["uid"]) * 5, "scale": clamp(w.size.x / 180.0, 0.6, 1.3)})
			_turn(w, at + 0.2)
		"draw_foe":
			var decks = more.get("deck", [])
			var from = decks[1] if decks.size() > 1 and decks[1] is Rect2 else Rect2()
			var to = more.get("foe_hand", Rect2())
			if from.size == Vector2.ZERO or to.size == Vector2.ZERO:
				return
			for i in range(int(s.get("n", 1))):
				_back_fly(layer, from, to, at + i * 0.12, i, int(s.get("n", 1)))
			var piles = more.get("deck_nodes", [])
			if piles.size() > 1 and is_instance_valid(piles[1]):
				_kick(piles[1], at)
		"token_pass":
			var toks = more.get("token", [null, null])
			var a = toks[int(s["from"])] if int(s["from"]) < toks.size() else null
			var b = toks[int(s["to"])] if int(s["to"]) < toks.size() else null
			if not is_instance_valid(a) or not is_instance_valid(b):
				return
			_coin(layer, _centre(a), _centre(b), at, int(s["to"]))
			Painted.play(layer, "token_land", _centre(b), at + TOKEN_FLIGHT, {"seed": 11 + int(s["to"]), "scale": 0.8})
		"mulligan":
			_keep_into_hand(layer, more.get("mulligan_keep", []), more.get("hand", []), make_card, at)
			var gone = more.get("mulligan_out", [])
			var decks = more.get("deck", [])
			var pile = decks[0] if decks.size() > 0 and decks[0] is Rect2 else Rect2()
			if gone.is_empty() or pile.size == Vector2.ZERO or not make_card.is_valid():
				return
			var k = 0
			var view = layer.get_viewport_rect() if layer.is_inside_tree() else Rect2()
			for g in gone:
				var from = g["rect"]
				if from.size == Vector2.ZERO or (view.size != Vector2.ZERO and not view.encloses(from.grow(-from.size.x * 0.4))):
					# a card that was never laid out: it leaves from the middle of the hand instead
					from = Rect2(Vector2(view.size.x * 0.5 - 60 + k * 50, view.size.y - 180), Vector2(120, 170))
				var c = make_card.call(str(g.get("card", "")), from.size)
				if c != null:
					_back_to_deck(layer, c, from, pile, at + k * 0.06)
				k += 1
			var piles = more.get("deck_nodes", [])
			if piles.size() > 0 and is_instance_valid(piles[0]):
				_kick(piles[0], at + MULLIGAN_AWAY - 0.05)
			Juice.callout(layer, "SHUFFLED BACK", pile.get_center() + Vector2(-60, -100), at + 0.1, Color(0.75, 0.8, 1.0), 20, false, "", 0.3)
		"gem":
			var mw = more.get("mana", [null, null])[int(s["side"])] if int(s["side"]) < more.get("mana", [null, null]).size() else null
			if not is_instance_valid(mw):
				return
			var r = mw.get_global_rect()
			# the newest gem sits at the right end of the gem row
			var spot = Vector2(r.position.x + r.size.x * 0.82, r.get_center().y)
			Juice.ring(layer, spot, Color(0.55, 0.8, 1.0), at, 0.45)
			Painted.play(layer, "mana_refill", spot, at, {"scale": 0.55, "seed": int(s.get("gems", 1))})
			_pulse(mw, at, 1.1, Color(1.2, 1.4, 1.8))

# A quick swell and glow of a widget (a tile ticking, gear locking on).
static func _pulse(w, at, grow, glow):
	if not is_instance_valid(w):
		return
	var base = w.modulate
	w.pivot_offset = w.size / 2
	var t = _tw(w)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(w, "scale", Vector2(grow, grow), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if flashes:
		t.tween_property(w, "modulate", glow, 0.09)
	t.chain().tween_property(w, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if flashes:
		t.parallel().tween_property(w, "modulate", base, 0.3)

# A Forge blow: the card is struck down a little and springs back.
static func _slam(w, at):
	var home = w.position
	var base = w.modulate
	var t = _tw(w)
	t.tween_interval(at)
	t.tween_property(w, "position", home + Vector2(0, 6), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if flashes:
		t.parallel().tween_property(w, "modulate", Color(1.8, 1.2, 0.7), 0.05)
	t.tween_property(w, "position", home, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if flashes:
		t.parallel().tween_property(w, "modulate", base, 0.3)

# A transformed card turns edge-on and back, so the new face reads as a change.
static func _turn(w, at):
	w.pivot_offset = w.size / 2
	var t = _tw(w)
	t.tween_interval(at)
	t.tween_property(w, "scale:x", 0.06, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(w, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# The dial number of a countdown: the new number drops onto the tile's corner and settles.
static func _dial(layer, rect, left, at, done):
	var l = Label.new()
	l.text = "!" if done else str(left)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 34 if done else 28)
	l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(60, 44)
	l.position = _local(layer, rect.get_center()) - l.size / 2 + Vector2(0, -16)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(1.8, 1.8)
	l.modulate.a = 0.0
	layer.add_child(l)
	var t = _tw(l)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(l, "modulate:a", 1.0, 0.06)
	t.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(0.35)
	t.chain().tween_property(l, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(l.queue_free)

# Equipment: its card hangs over the unit, then drops onto it, shrinking into it as it locks on.
static func _drop_gear(layer, card, r, at, side):
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	card.pivot_offset = card.size / 2
	var over = r.get_center() + Vector2(0, -r.size.y * 0.55 if side == 0 else r.size.y * 0.55)
	card.position = _local(layer, over) - card.size / 2
	card.modulate.a = 0.0
	card.scale = Vector2(0.9, 0.9)
	card.rotation_degrees = -8.0
	var t = _tw(card)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(card, "modulate:a", 1.0, 0.08)
	t.tween_property(card, "rotation_degrees", 0.0, EQUIP_DROP).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(card, "position", _local(layer, r.get_center()) - card.size / 2, EQUIP_DROP * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(card, "scale", Vector2(0.35, 0.35), EQUIP_DROP * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_property(card, "modulate:a", 0.0, 0.08)
	t.chain().tween_callback(card.queue_free)

# An enemy card back sliding from its deck into its hand at the top of the table.
static func _back_fly(layer, from, to, at, i, n):
	var c = load("res://src/ui/card_widget.gd").new()
	c.custom_minimum_size = Vector2(58, 82)
	c.size = c.custom_minimum_size
	c.setup({"back": true})
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	c.pivot_offset = c.size / 2
	c.position = _local(layer, from.get_center()) - c.size / 2
	c.rotation_degrees = 8.0
	c.modulate.a = 0.0
	var end = _local(layer, to.get_center() + Vector2((i - (n - 1) / 2.0) * 34.0, 0)) - c.size / 2
	var t = _tw(c)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(c, "modulate:a", 1.0, 0.06)
	t.tween_property(c, "position", end, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(c, "rotation_degrees", -4.0, 0.4)
	t.chain().tween_property(c, "modulate:a", 0.0, 0.12)
	t.chain().tween_callback(c.queue_free)

# A swapped opening card flying back into the deck, shrinking and turning as it goes.
static func _back_to_deck(layer, card, rect, pile, at):
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	card.pivot_offset = card.size / 2
	card.position = _local(layer, rect.position)
	var t = _tw(card)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(card, "position", _local(layer, pile.get_center()) - card.size / 2, MULLIGAN_AWAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(card, "scale", Vector2(0.3, 0.3), MULLIGAN_AWAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(card, "rotation_degrees", -18.0, MULLIGAN_AWAY)
	t.tween_property(card, "modulate:a", 0.0, 0.12).set_delay(MULLIGAN_AWAY - 0.1)
	t.chain().tween_callback(card.queue_free)

# The opening cards you kept glide from the opening hand down to their places in your hand, a little apart; each
# hand card shows again as its ghost arrives (2026-12-12, game feel: the opening hand vanished and the cards were
# simply there).
const KEEP_GLIDE = 0.34
const KEEP_STAGGER = 0.04

static func _keep_into_hand(layer, kept, hand, make_card, at):
	if not make_card.is_valid() or not layer.is_inside_tree():
		return
	var k = 0
	for g in kept:
		var i = int(g.get("index", -1))
		var from = g.get("rect", Rect2())
		if i < 0 or i >= hand.size() or not is_instance_valid(hand[i]) or from.size == Vector2.ZERO:
			continue
		var w = hand[i]
		var to = w.get_global_rect()
		if to.size == Vector2.ZERO:
			continue
		var c = make_card.call(str(g.get("card", "")), to.size)
		if c == null:
			continue
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(c)
		c.pivot_offset = Vector2.ZERO
		var grow = from.size.x / max(1.0, to.size.x)
		c.scale = Vector2(grow, grow)
		c.position = _local(layer, from.position)
		w.modulate.a = 0.0
		var when = at + k * KEEP_STAGGER
		var t = _tw(c)
		t.tween_interval(when)
		t.set_parallel(true)
		t.tween_property(c, "position", _local(layer, to.position), KEEP_GLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(c, "scale", Vector2.ONE, KEEP_GLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.chain().tween_callback(func():
			if is_instance_valid(w):
				w.modulate.a = 1.0
			c.queue_free())
		k += 1

# A deck pile jolting as a card leaves or joins it.
static func _kick(pile, at):
	var home = pile.position
	var t = _tw(pile)
	t.tween_interval(at)
	t.tween_property(pile, "position", home + Vector2(0, -5), 0.06)
	t.tween_property(pile, "position", home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# The attack token as a winged gold coin arcing over the table, with a few sparks behind it.
static func _coin(layer, from, to, at, side):
	var c = TokenCoin.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(34, 34)
	c.position = _local(layer, from) - c.size / 2
	c.modulate.a = 0.0
	layer.add_child(c)
	var a = _local(layer, from)
	var b = _local(layer, to)
	var lift = -90.0 if side == 0 else 90.0
	var t = _tw(c)
	t.tween_interval(at)
	t.tween_property(c, "modulate:a", 1.0, 0.06)
	t.tween_method(func(f):
		var mid = (a + b) / 2.0 + Vector2(lift * 0.6, 0) + Vector2(0, -abs(lift))
		var p = a.lerp(mid, f).lerp(mid.lerp(b, f), f)
		c.position = p - c.size / 2
		c.spin = f * TAU * 1.5, 0.0, 1.0, TOKEN_FLIGHT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(c, "modulate:a", 0.0, 0.12)
	t.tween_callback(c.queue_free)
	Juice.ring(layer, from, Color(1.0, 0.85, 0.45), at, 0.5)

class TokenCoin extends Control:
	var spin = 0.0:
		set(v):
			spin = v
			queue_redraw()
	func _draw():
		var c = size / 2
		var r = min(size.x, size.y) / 2 - 2
		draw_circle(c, r * 1.7, Color(1.0, 0.8, 0.35, 0.18))
		# the coin turning: its width follows the spin
		var squash = max(0.15, abs(cos(spin)))
		var pts = PackedVector2Array()
		for i in range(24):
			var ang = TAU * i / 24.0
			pts.append(c + Vector2(cos(ang) * r * squash, sin(ang) * r))
		draw_colored_polygon(pts, Color("#e2b85a"))
		var inner = PackedVector2Array()
		for i in range(24):
			var ang = TAU * i / 24.0
			inner.append(c + Vector2(cos(ang) * r * 0.68 * squash, sin(ang) * r * 0.68))
		draw_colored_polygon(inner, Color("#f7dc8c"))
		# a small blade across its face (the attack token's sword)
		draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.5), Color("#7a5214"), 2.0 * squash + 0.5, true)
		draw_line(c + Vector2(-r * 0.28 * squash, -r * 0.1), c + Vector2(r * 0.28 * squash, -r * 0.1), Color("#7a5214"), 2.0, true)
