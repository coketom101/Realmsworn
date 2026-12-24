# Moments outside battle (animation audit, 2026-12-08, Thomas: "audit every animation moment and add what's
# missing or plain"): lighting a star, setting a relic, choosing or levelling a treasure, a prestige, buying in a
# shop, the champion token walking the map and a page arriving. Each one plays on an overlay that belongs to main
# (pages are freed and rebuilt by every redraw, so effects on the page would vanish with it) and reuses the
# painted battle effects (painted_fx.gd, assets/vfx/vfx.json) plus a little code motion.
# Nothing here changes the game: it only draws. Off when Effects is off; Reduce motion keeps only the light.
extends RefCounted

const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const Weight = preload("res://src/ui/drama/menu_weight.gd")

const LAYER_NAME = "MenuFxLayer"
const DUST_GAP = 0.11          # seconds between dust puffs while the token walks
const GOLD = Color(1.0, 0.82, 0.42)

static var played = []         # what played, for tests (names only); cleared by tests

static func _note(name):
	played.append(name)
	if played.size() > 40:
		played.pop_front()

static func on(ui) -> bool:
	return ui != null and is_instance_valid(ui) and ui.is_inside_tree() and ui.effects_level() != "off"

# The overlay over the page: a full-screen Control child of main that ignores the mouse, kept above the page.
static func layer(ui) -> Variant:
	if not on(ui):
		return null
	var l = ui.get_node_or_null(LAYER_NAME)
	if l == null:
		l = Control.new()
		l.name = LAYER_NAME
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.z_index = 40
		ui.add_child(l)
	ui.move_child(l, ui.get_child_count() - 1)
	return l

# Painted effects and Juice shapes outside battle always run at normal speed (the battle speed setting is for
# battles); the tweens take the speed when they are made, so it is put back straight after.
static func _paint(l, name, pos, at = 0.0, opts = {}):
	var s = Painted.speed
	Painted.speed = 1.0
	Painted.play(l, name, pos, at, opts)
	Painted.speed = s

static func _ring(l, pos, col, at, mul = 1.0):
	var s = Juice.speed
	Juice.speed = 1.0
	Juice.ring(l, pos, col, at, mul)
	Juice.speed = s

static func _callout(l, text, pos, at, col, size = 26, sub = ""):
	var s = Juice.speed
	Juice.speed = 1.0
	Juice.callout(l, text, pos, at, col, size, true, sub, 0.7)
	Juice.speed = s

# Where a control the page will rebuild is shown, once the rebuilt page has laid itself out: the first visible
# control with one of `names` (searched in the page), else `fallback` (a global point), else nothing ({}).
# No names: the screen middle.
static func _spot(ui, names: Array, fallback = null) -> Dictionary:
	var tree = ui.get_tree()
	for i in range(3):   # the redraw, a restored scroll position, then the layout under it
		await tree.process_frame
	if not is_instance_valid(ui) or not ui.is_inside_tree():
		return {}
	var root = ui.screen_root if is_instance_valid(ui.screen_root) else ui
	for n in names:
		var c = root.find_child(str(n), true, false)
		# (a control scrolled out of sight does not count: the light would play off the screen)
		if c is Control and c.is_visible_in_tree() and c.size != Vector2.ZERO and ui.get_viewport_rect().has_point(c.get_global_rect().get_center()):
			return {"pos": c.get_global_rect().get_center(), "node": c, "size": c.size}
	if fallback is Vector2:
		return {"pos": fallback, "node": null, "size": Vector2(120, 120)}
	if not names.is_empty():
		return {}   # what it is about is out of sight: no light in some unrelated place
	return {"pos": ui.get_viewport_rect().size / 2, "node": null, "size": Vector2(200, 200)}

# A control swells and settles with a flash of light (its pivot is its middle).
static func pop(c, mul = 1.12, flash = Color(1.5, 1.35, 1.0)):
	if not is_instance_valid(c) or not (c is Control) or UITheme.reduced_motion:   # (validity first: asking a freed control what it is breaks)
		return
	c.pivot_offset = c.size / 2
	var t = c.create_tween()
	t.set_parallel(true)
	t.tween_property(c, "scale", Vector2(mul, mul), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate", flash, 0.08)
	t.chain().set_parallel(true)
	t.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate", Color.WHITE, 0.35)

# ---------- the moments ----------

# A star (or bonus star) lit on the star map or the setup page's star list.
static func star_unlocked(ui, node_id, fallback = null):
	if not on(ui):
		return
	_note("star")
	Weight.ring(ui, Weight.star_of(str(node_id)))
	var s = await _spot(ui, ["Star_" + str(node_id)], fallback)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	var mul = clamp(float(s["size"].x) / 110.0, 0.5, 1.1)
	_paint(l, "star_unlock", s["pos"], 0.0, {"seed": hash(str(node_id)) % 97, "scale": mul})
	_ring(l, s["pos"], GOLD, 0.05, mul)
	pop(s["node"], 1.18)

# The moment a star bursts on the star map (star_chart.gd ignite): the painted star, and the power's name across the
# sky; the last of the six lights the whole map.
static func star_burst(ui, at: Vector2, node, star: int, last: bool, colour: Color, sky: Rect2):
	var l = layer(ui)
	if l == null:
		return
	_note("star")
	Weight.ring(ui, star)
	_paint(l, "star_unlock", at, 0.0, {"seed": hash(str(node.get("id", ""))) % 97, "scale": 1.0 if star > 0 else 0.7})
	var words = str(node.get("name", "")).split(": ", true, 1)
	var mid = Vector2(sky.get_center().x, sky.position.y + sky.size.y * 0.6)
	if last:
		_paint(l, "prestige", sky.get_center(), 0.1, {"seed": 7, "scale": 1.2, "tint": [colour.r, colour.g, colour.b]})
		_ring(l, sky.get_center(), colour, 0.15, 2.4)
	_callout(l, words[-1].to_upper(), mid, 0.12, GOLD, 40 if last else (32 if star > 0 else 26),
		"ALL SIX STARS" if last else (words[0].to_upper() if words.size() > 1 else "BONUS STAR"))

# A relic set into a slot (slot -1: the signature slot).
static func relic_set(ui, slot, fallback = null):
	if not on(ui):
		return
	_note("relic")
	var s = await _spot(ui, ["SignatureSlot" if int(slot) < 0 else "RelicSlot%d" % int(slot)], fallback)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	if s["node"] != null and s["size"].x > s["size"].y * 1.5:   # a wide slot: the light goes on the relic's picture at its left
		var r = s["node"].get_global_rect()
		s["pos"] = Vector2(r.position.x + min(r.size.y, 120.0) * 0.5, r.get_center().y)
	var light = func(): _paint(l, "relic_set", s["pos"], 0.0, {"seed": int(slot) + 5, "scale": clamp(float(s["size"].y) / 150.0, 0.6, 1.3)})
	if s["node"] != null and Weight.Drama.on():
		Weight.settle(ui, s["node"], func():   # it drops in and locks (src/ui/drama/menu_weight.gd)
			if is_instance_valid(l):
				light.call()
				_ring(l, s["pos"], GOLD, 0.0, clamp(float(s["size"].y) / 130.0, 0.6, 1.3)))
		return
	light.call()
	pop(s["node"], 1.06)

# A treasure picked for the next adventure, or raised a level (level > 0).
static func treasure(ui, names: Array, level = 0, fallback = null):
	if not on(ui):
		return
	_note("treasure_up" if level > 0 else "treasure")
	var s = await _spot(ui, names, fallback)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	if s["node"] != null and s["size"].x > s["size"].y * 2.0:
		# a wide row (picture, then words): the light goes on its picture at the left
		var r = s["node"].get_global_rect()
		s["pos"] = Vector2(r.position.x + min(r.size.y, 120.0) * 0.5, r.get_center().y)
	if level > 0:
		_paint(l, "treasure_up", s["pos"], 0.0, {"seed": level})
		_callout(l, "LEVEL %d" % level, s["pos"] + Vector2(0, -90), 0.25, GOLD, 24)
	else:
		_paint(l, "relic_set", s["pos"], 0.0, {"seed": 31, "tint": [1.0, 0.85, 0.45]})
	pop(s["node"], 1.08)

# A relic a player designed comes off the anvil (forge_screen.gd): sparks on its picture and its name over it.
static func forged(ui, words: String, colour: Color, fallback = null):
	if not on(ui):
		return
	_note("forged")
	var s = await _spot(ui, ["ForgePicture"], fallback)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	_paint(l, "relic_set", s["pos"], 0.0, {"seed": hash(words) % 97, "scale": 1.3})
	_paint(l, "star_unlock", s["pos"], 0.18, {"seed": 7, "scale": 1.2})
	_ring(l, s["pos"], colour, 0.2, 1.6)
	_callout(l, "FORGED", s["pos"] + Vector2(0, -s["size"].y * 0.5 - 14), 0.25, GOLD, 26)
	pop(s["node"], 1.12)

# A champion reaches a new prestige tier: the whole page lights in the tier's colour.
static func prestige(ui, tier_name: String, colour: Color, names = ["PrestigeButton"]):
	if not on(ui):
		return
	_note("prestige")
	var s = await _spot(ui, [], null)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	var mid = ui.get_viewport_rect().size / 2
	_paint(l, "prestige", mid, 0.0, {"seed": 7, "scale": 1.3, "tint": [colour.r, colour.g, colour.b]})
	_ring(l, mid, colour, 0.1, 2.4)
	_callout(l, tier_name.to_upper(), mid + Vector2(0, -20), 0.35, colour, 40, "PRESTIGE")
	var b = await _spot(ui, names, null)
	if not b.is_empty() and b["node"] != null:
		pop(b["node"], 1.1, Color(colour.r * 1.6, colour.g * 1.6, colour.b * 1.6))

# A shop buy: coins burst where the ware stood and a card flies off towards the deck button.
static func bought(ui, from: Rect2, label = ""):
	if not on(ui):
		return
	_note("buy")
	var s = await _spot(ui, ["RunPanelToggle", "DeckButton"], null)
	var l = layer(ui)
	if s.is_empty() or l == null:
		return
	var at = from.get_center()
	_paint(l, "treasure_up", at, 0.0, {"seed": 3, "scale": 0.55})
	_ring(l, at, GOLD, 0.0, 1.2)
	if label != "":
		_callout(l, label, at + Vector2(0, -from.size.y * 0.5 - 20), 0.05, GOLD, 20)
	if UITheme.reduced_motion or s["node"] == null:
		return
	# a glowing mote carries the bought thing to the deck
	var mote = Mote.new()
	mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mote.size = Vector2(26, 26)
	l.add_child(mote)
	mote.global_position = at - mote.size / 2
	var to = s["pos"] - mote.size / 2
	var t = mote.create_tween()
	var start = mote.position
	var end = to - l.get_global_rect().position
	t.tween_method(func(f):
		mote.position = start.lerp(end, f) - Vector2(0, sin(f * PI) * 120.0), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): _ring(l, s["pos"], GOLD, 0.0, 0.6))
	t.tween_callback(mote.queue_free)
	t.tween_callback(func(): pop(s["node"], 1.12))

# The champion token walks the road: dust kicks up behind it and a ring of light settles where it stops.
# `token` is the token Control, `time` the walk's length.
# how: {steps, tint (of the dust), step: called with each footfall's number} (src/ui/drama/journey.gd).
static func walk(ui, token, time: float, how = {}):
	if not on(ui) or not is_instance_valid(token):
		return
	_note("walk")
	var l = layer(ui)
	if l == null:
		return
	var steps = int(how.get("steps", max(2, floor(time / DUST_GAP))))
	var t = token.create_tween()
	for i in range(steps):
		t.tween_interval(time / steps)
		var k = i
		t.tween_callback(func():
			if is_instance_valid(token) and is_instance_valid(l):
				var r = token.get_global_rect()
				var look = {"seed": k, "scale": clamp(r.size.x / 40.0, 0.8, 1.8)}
				if how.has("tint"):
					look["tint"] = how["tint"]
					look["scale"] *= 0.7
				_paint(l, "travel_dust", Vector2(r.get_center().x, r.end.y - 4), 0.0, look)
				if how.has("step"):
					how["step"].call(k))
	# the arrival lights just before the token lands (the stop opens straight after the walk)
	var arrive = token.create_tween()
	arrive.tween_interval(max(0.0, time - (0.03 if how.has("steps") else 0.12)))
	arrive.tween_callback(func():
		if is_instance_valid(token) and is_instance_valid(l):
			var r = token.get_global_rect()
			_paint(l, "travel_arrive", Vector2(r.get_center().x, r.end.y + 8), 0.0, {"seed": 1, "scale": clamp(r.size.x / 50.0, 0.9, 1.8)})
			_ring(l, Vector2(r.get_center().x, r.end.y + 8), GOLD, 0.0, 0.8))

# Another section of the same page: a leaf turns over the part that changes (menu_weight.gd). `order`: the sections as
# listed, so going back to an earlier one turns the leaf the other way. `room`: where on the screen the part is, when the
# caller knows it (else the leaf waits two frames for the new part to lay itself out).
static func page_turns(ui, content, order: Array, was: String, now: String, room := Rect2()):
	if not on(ui) or not is_instance_valid(content) or not Weight.Drama.on():
		return
	_note("leaf")
	if room.size == Vector2.ZERO:
		var tree = ui.get_tree()   # (kept: the page may be gone after the first frame)
		for i in range(2):
			await tree.process_frame
		if not is_instance_valid(ui) or not ui.is_inside_tree() or not is_instance_valid(content) or not content.is_inside_tree():
			return
		room = content.get_global_rect()
	Weight.turn(ui, layer(ui), room.intersection(ui.get_viewport_rect()), order.find(now) < order.find(was))

# A new page arrives: a soft band of light sweeps across it as it slides in (with the page's own fade).
static func page_arrives(ui, slide_time: float):
	if not on(ui) or UITheme.reduced_motion:
		return
	var l = layer(ui)
	if l == null:
		return
	_note("page")
	var old = l.get_node_or_null("PageSweep")
	if old != null:
		old.queue_free()
	var sweep = Sweep.new()
	sweep.name = "PageSweep"
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(sweep)
	var t = sweep.create_tween()
	t.tween_property(sweep, "f", 1.0, max(0.2, slide_time * 1.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(sweep.queue_free)

# A small glowing coin of light (the bought ware on its way to the deck).
class Mote extends Control:
	func _draw():
		var c = size / 2
		for i in range(5):
			var r = size.x * (0.5 - i * 0.08)
			draw_circle(c, r, Color(1.0, 0.85, 0.45, 0.12 + i * 0.12))
		draw_circle(c, size.x * 0.12, Color(1, 1, 0.9, 0.95))

# The light band that crosses a page as it arrives: a tall soft diagonal strip, right to left, fading out.
class Sweep extends Control:
	var f = 0.0:
		set(v):
			f = v
			queue_redraw()
	func _draw():
		var w = size.x
		var x = lerp(w + 200.0, -300.0, f)
		var a = 0.10 * sin(f * PI)
		if a <= 0.001 or size.y < 2.0 or w < 2.0:
			return
		for i in range(6):
			var band = 40.0 + i * 30.0
			var pts = PackedVector2Array([Vector2(x - band, 0), Vector2(x + band, 0), Vector2(x + band - 160, size.y), Vector2(x - band - 160, size.y)])
			draw_colored_polygon(pts, Color(1.0, 0.92, 0.75, a / 4.0))
