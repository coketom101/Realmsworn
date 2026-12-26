extends RefCounted
# Reward reveal: the offered rewards arrive face down and flip over one after another; rare and better ones
# finish with a burst of light in their rarity colour. Played once per offer (the reward screen is rebuilt on
# every change, so adventure_screens remembers which offer it has shown). With reduced effects the faces fade in
# one by one; with effects off nothing is animated.
# You feel a rare one coming (Thomas, 2026-12-25): the backs of rare and better choices glow, all of them blue at
# first. The plain ones turn first; then the glow swells and climbs, blue for a rare, on to violet for an epic, on to
# gold for a legendary (which trembles while the others go dark), a bell a note higher at each colour, and only then
# the card turns. Choices of one rarity swell together, so three legendaries wait no longer than one. A press or
# Enter during it hurries the rest along and picks nothing. All of this is part of Battle drama (off: the plain
# flips in their own order; light: shorter, fewer sparks).
# plan() is pure data (tested); hold() lays a card back over each face at once so nothing shows early; play() runs
# the plan (call it only inside the scene tree).
const CardWidget = preload("res://src/ui/card_widget.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const MenuWeight = preload("res://src/ui/drama/menu_weight.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const RARITY_COLORS = {"common": Color(0.85, 0.88, 0.95), "rare": Color(0.45, 0.70, 1.0), "epic": Color(0.80, 0.50, 1.0), "legendary": Color("#f3d48a")}
const RANKS = ["common", "rare", "epic", "legendary"]
const GLOWS = [Color.WHITE, Color(0.25, 0.55, 1.0), Color(0.72, 0.28, 1.0), Color(1.0, 0.72, 0.22)]   # the light of each rank, deeper than its colour (it is added to what is behind it)
const START = 0.18     # seconds before the first card turns
const STEP = 0.22      # between cards
const SWELL = [0.0, 0.4, 0.65, 1.0]   # how long the glow of each rank swells before its cards turn
const LIGHT = 0.7      # that much of it with drama on "light"
const FLIP = 0.15      # each half of the turn (back closing, face opening)
const HINT = 0.32      # how strong the first blue glimmer is (1: at its height)
const HURRY = 6.0      # how much faster the rest runs after a press

# One step per offered reward, in the offer's order: {"index", "at" (when it turns), "rarity", "flip", "burst"}. With
# battle drama the choices turn from the plainest to the rarest; "first": the first of its rarity to turn; rare and
# better ones have "swell": [from, seconds].
static func plan(rarities, level):
	if level == "off":
		return []
	var out = []
	for i in range(rarities.size()):
		var r = rarities[i] if RARITY_COLORS.has(rarities[i]) else "common"
		out.append({"index": i, "at": START + i * STEP, "rarity": r, "flip": level == "full", "burst": level == "full" and r != "common"})
	if level != "full" or not Drama.on():
		return out
	var from = START   # when the next rank's glow starts to swell: as the rank before it turns
	var free = START   # when the next card may turn
	for rank in range(RANKS.size()):
		var same = out.filter(func(s): return s["rarity"] == RANKS[rank])
		if same.is_empty():
			continue
		var swell = SWELL[rank] * (1.0 if Drama.full() else LIGHT)
		var first = max(free, from + swell)
		for j in range(same.size()):
			same[j]["at"] = first + j * STEP
			same[j]["first"] = j == 0
			if rank > 0:
				same[j]["swell"] = [first - swell, swell]
		from = first
		free = first + same.size() * STEP
	return out

# When the last card has turned.
static func turned(steps) -> float:
	var end = 0.0
	for s in steps:
		end = max(end, float(s["at"]) + FLIP * 2)
	return end

static func duration(steps):
	var end = 0.0
	for s in steps:
		end = max(end, float(s["at"]) + FLIP * 2 + (0.6 if s["burst"] else 0.0))
	return end

# What stands beside a choice's card and would give it away (an item's name and words, a unit's item line): everything
# else in its place of the row.
static func companions(w) -> Array:
	var out = []
	var c = w
	while c.get_parent() is Control and c.get_parent().name != "RewardRow":
		c = c.get_parent()
		if c.get_parent() == null:
			return []   # not in a row of rewards
	if not (c.get_parent() is Control) or c == w:
		return []
	c = w
	while c.get_parent().name != "RewardRow":
		for o in c.get_parent().get_children():
			if o != c and o is Control:
				out.append(o)
		c = c.get_parent()
	return out

# Puts each card face down at once (a card back laid over the face), or hides it for a fade, so nothing shows early.
static func hold(widgets, steps):
	var rays = {"epic": "arcane_starburst", "legendary": "treasure_burst"}
	Painted.prefetch(["soft", "spark"] + steps.filter(func(s): return s.has("swell") and rays.has(s["rarity"])).map(func(s): return rays[s["rarity"]]))
	for s in steps:
		var w = widgets[s["index"]] if s["index"] < widgets.size() else null
		if not is_instance_valid(w):
			continue
		for c in companions(w):
			c.modulate.a = 0.0
		if not s["flip"]:
			w.modulate.a = 0.0
			continue
		if w.has_method("set_face_down"):   # a power medallion draws its own back
			w.set_face_down(true)
			continue
		var back = CardWidget.new()
		back.name = "RevealBack"
		back.setup({"back": true})
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box = w.size if w.size.x > 0.0 else w.custom_minimum_size
		var over = Vector2.ONE * box.x * 0.02   # the frame's ornaments stand out a little past the card
		back.position = -over
		back.size = box + over * 2.0
		back.custom_minimum_size = back.size if not (w is Container) else Vector2.ZERO
		w.add_child(back)

# Turns the cards over: each one narrows to its edge showing the back, then opens again showing the face.
# `ui`: main.gd, for the sounds and the page a press on which hurries it all along (null: silent, no presses).
static func play(widgets, steps, ui = null):
	var show = Show.new()
	var best = 0
	for s in steps:
		best = max(best, RANKS.find(s["rarity"]))
	for s in steps:
		var w = widgets[s["index"]] if s["index"] < widgets.size() else null
		if not is_instance_valid(w):
			continue
		var at = float(s["at"])
		var t = show.tween(w)
		t.tween_interval(at)
		for c in companions(w):
			var ct = show.tween(c)
			ct.tween_interval(at + (FLIP if s["flip"] else 0.0))
			ct.tween_property(c, "modulate:a", 1.0, 0.25)
		if not s["flip"]:
			t.tween_property(w, "modulate:a", 1.0, 0.25)
			continue
		var back = w.get_node_or_null("RevealBack")
		_centre(w)
		if not w.resized.is_connected(_centre.bind(w)):   # (a support champion's panel gets its size a frame later)
			w.resized.connect(_centre.bind(w))
		if s.has("swell"):
			_swell(w, s, show, ui)
		if best >= 2 and Drama.on() and s["rarity"] != RANKS[best]:   # it goes dark while the best one swells
			_dim(w, steps, best, show)
		t.tween_property(w, "scale:x", 0.0, FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		if back != null:
			t.tween_callback(back.queue_free)
		elif w.has_method("set_face_down"):
			t.tween_callback(w.set_face_down.bind(false))
		if ui != null:
			t.tween_callback(ui.sfx.bind("draw"))
		t.tween_property(w, "scale:x", 1.0, FLIP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if s["burst"]:
			var stage = Node2D.new()   # (some choices are containers: they would lay a plain control out)
			w.add_child(stage)
			var b = Burst.new()
			b.color = RARITY_COLORS[s["rarity"]]
			b.big = s["rarity"] == "legendary"
			b.modulate.a = 0.0
			stage.add_child(b)
			t.tween_callback(func():
				b.position = w.size / 2
				b.radius = w.size.x * 0.62)
			if ui != null and s["rarity"] in ["epic", "legendary"]:
				t.tween_callback(ui.sfx.bind("reward"))
			if Painted.has_effect("reveal_" + str(s["rarity"])):
				# the first of its rarity gets the whole blast; those after it, and panels full of words, a smaller one
				var whole = s.get("first", true) and not (w is Container)
				t.tween_callback(func(): Painted.play(w, "reveal_" + str(s["rarity"]), w.get_global_rect().get_center(), 0.0, {"scale": clamp(w.size.x / 220.0, 0.6, 1.4 if whole else 0.85), "no_shock": not whole}))
			t.tween_property(b, "modulate:a", 1.0, 0.05)
			t.tween_property(b, "t", 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_callback(stage.queue_free)
	if ui != null and Drama.on() and ui.get("screen_root") != null and is_instance_valid(ui.screen_root):
		show.cover(ui.screen_root, turned(steps))
	return show

static func _centre(w):
	w.pivot_offset = w.size / 2

# The glow of a rare or better choice: a blue glimmer from the start, then it swells and climbs from colour to colour
# until the card turns.
static func _swell(w, s: Dictionary, show, ui):
	var rank = RANKS.find(s["rarity"])
	var from = float(s["swell"][0])
	var long = float(s["swell"][1])
	var turn = float(s["at"])
	var under = Glow.new()
	under.show_behind_parent = true
	var over = Glow.new()
	over.front = true
	var glows = [under, over]   # (an array: the front one goes before the last of the light does)
	for g in glows:
		g.of = w
		g.rank = 1
		g.color = GLOWS[1]
		w.add_child(g)
	var both = func(what, v):
		for g in glows:
			if is_instance_valid(g):
				g.set(what, v)
	var t = show.tween(w)
	t.tween_method(func(k): both.call("power", HINT * k), 0.0, 1.0, 0.16)
	t.tween_interval(max(0.001, from - 0.16))
	t.tween_method(func(sec):
		var k = min(1.0, sec / long)
		both.call("power", lerp(HINT, 1.0, k * k))
		if rank >= 2:
			w.rotation = sin(sec * 58.0) * (0.032 if rank == 3 else 0.012) * k * k, 0.0, turn - from, turn - from)
	t.tween_property(w, "rotation", 0.0, 0.03)
	t.tween_interval(max(0.001, FLIP - 0.03))
	t.tween_callback(over.queue_free)
	t.tween_method(func(k): both.call("power", k), 1.0, 0.0, 0.7)
	t.tween_callback(under.queue_free)
	# the colours, one after another
	for i in range(1, rank + 1):
		var c = show.tween(w)
		c.tween_interval(max(0.001, from + long * (i - 1) / rank))
		c.tween_callback(func():
			both.call("rank", i)
			if ui != null and s["first"]:   # (one bell for all that swell together)
				MenuWeight.ring(ui, i * 2 - 1)
			if i < 3:
				Haptics.thump(2.0 + 2.0 * i)
			if i > 1:
				Painted.put(w, w.get_global_rect().get_center(), {"el": "spark", "tint": [GLOWS[i].r, GLOWS[i].g, GLOWS[i].b], "particles": Drama.pieces(10 + 6 * i), "size": 15.0, "speed": [160.0, 420.0], "life": 0.7}))
		if i > 1:
			c.tween_method(func(k): both.call("color", GLOWS[i - 1].lerp(GLOWS[i], k)), 0.0, 1.0, 0.1)
			c.parallel().tween_property(w, "scale", Vector2(1.05, 1.05), 0.07).set_ease(Tween.EASE_OUT)
			c.tween_property(w, "scale", Vector2.ONE, 0.1)
	if rank == 3:
		var h = show.tween(w)
		h.tween_interval(max(0.001, turn - 0.7))   # its last, strongest beat comes as the card turns
		h.tween_callback(Haptics.pattern.bind("legendary", w))

static func _dim(w, steps, best: int, show):
	var top = steps.filter(func(s): return s["rarity"] == RANKS[best])[0]
	var t = show.tween(w)
	t.tween_interval(float(top["swell"][0]) + FLIP * 2)
	t.tween_property(w, "modulate", Color(0.45, 0.45, 0.55) if best == 3 else Color(0.7, 0.7, 0.78), 0.25)
	t.tween_interval(max(0.001, float(top["swell"][1]) - 0.25 - FLIP))
	t.tween_property(w, "modulate", Color.WHITE, 0.3)

# The running reveal: its tweens, and the cover over the page that takes a press (no choice can be picked, or looked
# at under its back, before it has turned).
class Show extends Control:
	var tweens = []
	var hurried = false

	func _init():
		name = "RevealCover"
		mouse_filter = Control.MOUSE_FILTER_STOP

	func tween(node) -> Tween:
		var t = node.create_tween()
		tweens.append(t)
		return t

	func cover(page, seconds: float):
		page.add_child(self)
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var t = tween(self)
		t.tween_interval(seconds)
		t.tween_callback(queue_free)

	func hurry():
		if hurried:
			return
		hurried = true
		for t in tweens:
			if t.is_valid():
				t.set_speed_scale(HURRY)

	func _gui_input(e):
		if e is InputEventMouseButton and e.pressed:
			hurry()
			accept_event()

	func _input(e):
		if e.is_action_pressed("ui_accept"):
			hurry()
			get_viewport().set_input_as_handled()

# The light round (behind) and on (front) a face-down choice. `power` 0..1.
class Glow extends Node2D:
	var of = null      # the choice it belongs to
	var front = false
	var rank = 1
	var color = Color.WHITE
	var power = 0.0:
		set(v):
			power = v
			queue_redraw()

	func _init():
		material = CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	func _draw():
		if not is_instance_valid(of) or power <= 0.0:
			return
		var box: Vector2 = of.size
		var mid = box / 2.0
		var disc = of._disc() if of.has_method("_disc") else []
		var wide = box.x
		if not disc.is_empty():
			mid = disc[0]
			wide = disc[1] * 2.0
		var soft = Painted.texture("soft")
		if front:
			_picture(soft, mid, Vector2.ONE * wide * (0.6 + 0.5 * power), Color(color, 0.75 * power))
			for i in range(3):
				_rim(box, disc, 1.5 + 2.5 * i, Color(color, power * (0.9 - 0.28 * i)))
			return
		if rank >= 2:   # rays from behind it, turning slowly
			var rays = Painted.texture("treasure_burst" if rank == 3 else "arcane_starburst")
			var side = (box.y if disc.is_empty() else wide) * (1.35 + 0.55 * power)
			draw_set_transform(mid, power * 0.9)
			_picture(rays, Vector2.ZERO, Vector2.ONE * side, Color(color.lerp(Color.WHITE, 0.3), power * power * (0.95 if rank == 3 else 0.7)))
			draw_set_transform(Vector2.ZERO)
		if not disc.is_empty():
			_picture(soft, mid, Vector2.ONE * wide * (1.5 + 0.5 * power), Color(color, 0.9 * power))
			return
		for i in range(2):
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(color, 0.0)
			sb.set_corner_radius_all(12)
			sb.corner_detail = 1
			sb.shadow_color = Color(color, power * (0.75 if i == 0 else 0.4))
			sb.shadow_size = int(wide * (0.05 + 0.06 * power) * (1 if i == 0 else 2.6))
			draw_style_box(sb, Rect2(Vector2.ZERO, box))

	func _picture(tex, at: Vector2, side: Vector2, c: Color):
		draw_texture_rect(tex, Rect2(at - side / 2.0, side), false, c)

	func _rim(box: Vector2, disc: Array, out: float, c: Color):
		if not disc.is_empty():
			draw_arc(disc[0], disc[1] + out, 0, TAU, 72, c, 3.0, true)
			return
		var sb = StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = c
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		sb.corner_detail = 1
		draw_style_box(sb, Rect2(Vector2.ZERO, box).grow(out))

# A ring of light that widens and fades, with short rays for the rarest rewards.
class Burst:
	extends Control
	var color = Color.WHITE
	var big = false
	var radius = 100.0
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		var a = 1.0 - t
		var r = radius * (0.7 + 0.6 * t)
		for i in range(3):
			draw_arc(Vector2.ZERO, r + i * 6, 0, TAU, 64, Color(color, a * (0.55 - i * 0.15)), 6.0 - i * 2, true)
		draw_circle(Vector2.ZERO, r * 0.9, Color(color, a * 0.10))
		if big:
			for k in range(12):
				var d = Vector2.RIGHT.rotated(TAU * k / 12.0 + t * 0.4)
				draw_line(d * r * 0.95, d * r * (1.25 + 0.25 * t), Color(color, a * 0.7), 3.0, true)
