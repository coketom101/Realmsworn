extends RefCounted
# Every legendary card arrives in its own way (Thomas, 2026-12-22): it falls out of the sky, steps out of a gate, turns
# up like a coin, is struck into being by three bolts... sixteen ways (WAYS), told in its own region's element and with
# its name in big letters under it. Two legendaries of one region never share a way, so no two of them arrive alike,
# and a new one gets the next free way by itself: nothing to write or paint for it.
#   choose(cards)             card id -> {"way", "turn"} for every legendary (pure; way_of keeps it per content)
#   mark(events, way, battle) puts it on the "play" events of a move: the first time that card is played in a battle,
#                             later copies arrive as they always did (card_entrance.gd)
#   steps(events, out, full)  the plan's "signature" step; whatever the card does waits for it (pure)
#   pose(way, k, d)           where the card is on its way in, k 0..1 (pure); at 1 it stands in the middle
#   layers(way, th, d)        the painted pieces around it (pure)
# It takes the place of the showcase (yours) or shortens the reveal (the enemy's), so it costs about half a second.
const Drama = preload("res://src/ui/drama/drama.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const WAYS = ["fall", "rise", "gate", "coin", "gust", "bolts", "gather", "eclipse", "orbit", "door", "descend", "swing", "stamp", "beat", "tumble", "crystal"]
const LAND = 0.52          # seconds until it stands in the middle
const STAY = 0.56          # and stands there, to be read
const LEAVE = 0.12
const LEAD = LAND + STAY
const HAND_OVER = 0.16     # an enemy's goes on from the middle as its reveal does: this long
const SMALL = ["mana", "combo", "chain", "token", "gem", "ult_ready"]   # paying for it doesn't wait

static var _ways = {}
static var _ways_key = null
static var _seen = {}
static var _battle = ""

# ---------- which way (pure) ----------
static func legendary(card) -> bool:
	return str(card.get("rarity", "")) == "legendary" and not bool(card.get("champion", false))

static func choose(cards) -> Dictionary:
	var lands = {}
	for id in cards:
		if legendary(cards[id]):
			var r = str(cards[id].get("region", ""))
			if not lands.has(r):
				lands[r] = []
			lands[r].append(str(id))
	var out = {}
	var names = lands.keys()
	names.sort()
	for i in range(names.size()):
		lands[names[i]].sort()
		for j in range(lands[names[i]].size()):
			var n = i * 5 + j
			out[lands[names[i]][j]] = {"way": WAYS[n % WAYS.size()], "turn": 1 if (j / WAYS.size() + i) % 2 == 0 else -1}
	return out

# {} for a card that is not legendary. id: without the items it wears.
static func way_of(db, id) -> Dictionary:
	if not legendary(db.cards.get(id, {})):
		return {}
	if _ways_key != db.content_key or not _ways.has(id):
		_ways_key = db.content_key
		_ways = choose(db.cards)
	return _ways.get(id, {})

# way: Callable(card id) -> way_of's answer. Events are the engine's own and stay as they are.
static func mark(events, way: Callable, battle) -> Array:
	if not Drama.on():
		return events
	if _battle != str(battle):
		_battle = str(battle)
		_seen = {}
	var out = []
	for e in events:
		if e.get("t") == "play" and not _seen.has(str(e.get("card", ""))):
			var w = way.call(str(e.get("card", "")))
			if not w.is_empty():
				_seen[str(e["card"])] = true
				e = e.duplicate()
				e["legend"] = w
		out.append(e)
	return out

# ---------- the plan (pure) ----------
# After card_entrance.gd steps(). reveal_time: Callable(weight) -> how long an enemy's card is held up.
static func steps(events, out, full, reveal_time: Callable) -> Array:
	if not full or not Drama.on():
		return out
	for e in events:
		if e.get("t") != "play" or not e.has("legend"):
			continue
		var s = {"anim": "signature", "at": 0.0, "card": str(e["card"]), "side": int(e.get("p", 0)), "way": e["legend"]["way"], "turn": int(e["legend"]["turn"]), "uid": -1}
		var more = LEAD
		var shown = null
		for st in out:
			if st["anim"] == "showcase" and str(st["card"]) == s["card"]:
				shown = st
				s["at"] = float(st["at"])
				s["uid"] = st["uid"]
				more -= Entrance.show_time(st["weight"])
			elif st["anim"] == "reveal" and str(st["card"]) == s["card"]:
				s["at"] = float(st["at"])
				more -= reveal_time.call(int(st.get("weight", 0))) - HAND_OVER
				st["lead"] = HAND_OVER
				break
		if shown != null:
			out = out.filter(func(st): return not is_same(st, shown))
		for st in out:
			if float(st["at"]) >= float(s["at"]) - 0.001 and not SMALL.has(st["anim"]):
				st["at"] = float(st["at"]) + (LEAD if st["anim"] == "reveal" and st.has("lead") else more)
		return [s] + out
	return out

# When what comes after this card's signature may start (0 without one): the stack and new landmarks wait for it.
static func ends(plan, card) -> float:
	for s in plan:
		if s.get("anim", "") == "signature" and str(s["card"]) == str(card):
			return float(s["at"]) + LEAD
	return 0.0

static func duration() -> float:
	return LEAD + LEAVE

# ---------- its way in (pure) ----------
static func _p(off := Vector2.ZERO, size := Vector2.ONE, rot := 0.0, light := 1.0, seen := 1.0) -> Dictionary:
	return {"off": off, "scale": size, "rot": rot, "light": light, "alpha": clampf(seen, 0.0, 1.0)}

static func _out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)

# off: px from the middle, scale, rot in degrees, light: 0 a black shape, 1 as painted, alpha.
static func pose(way: String, k: float, d: float) -> Dictionary:
	k = clampf(k, 0.0, 1.0)
	if k >= 1.0:
		return _p()
	var q = _out(k)
	var fade = k * 6.0
	match way:
		"fall":      # out of the sky, and the table gives under it
			var f = clampf(k / 0.72, 0.0, 1.0)
			var give = sin(PI * clampf((k - 0.72) / 0.28, 0.0, 1.0))
			return _p(Vector2(-90.0 * d * (1.0 - f * f), -620.0 * (1.0 - f * f)), Vector2(1.0 + 0.1 * give, 1.0 - 0.12 * give), 14.0 * d * (1.0 - f), 1.0, fade)
		"rise":      # up out of the ground, dark until it stands
			return _p(Vector2(sin(k * 40.0) * 4.0 * (1.0 - k), 250.0 * (1.0 - q)), Vector2(1.0, 0.55 + 0.45 * q), 0.0, k * k, k * 3.0)
		"gate":      # small and far away in the gate, then it steps through
			var f = clampf((k - 0.3) / 0.7, 0.0, 1.0)
			return _p(Vector2.ZERO, Vector2.ONE * (0.12 + 0.88 * _back(f)), -50.0 * d * (1.0 - _out(f)), 0.3 + 0.7 * f, f * 5.0)
		"coin":      # turning on the spot, slower and slower
			var a = (1.0 - q) * TAU * 1.5
			return _p(Vector2(0, -70.0 * sin(PI * k)), Vector2(maxf(0.04, absf(cos(a))), 1.0) * (0.7 + 0.3 * q), 0.0, 0.55 + 0.45 * absf(cos(a)), fade)
		"gust":      # blown in from the side
			return _p(Vector2(-760.0 * d * (1.0 - q), -36.0 * sin(PI * k)), Vector2(1.0 + 0.35 * (1.0 - q), 1.0 - 0.12 * (1.0 - q)), -16.0 * d * (1.0 - q), 1.0, fade)
		"bolts":     # there after the third bolt; the first two only show its shape
			var beat = 0.0 if k < 0.3 else (0.28 if k < 0.62 else 1.0)
			var shake = Vector2(sin(k * 190.0), cos(k * 150.0)) * 7.0 * (1.0 - k) if beat > 0.0 else Vector2.ZERO
			return _p(shake, Vector2.ONE * (1.0 + 0.12 * (1.0 - k)), 0.0, 0.0 if beat < 1.0 else clampf((k - 0.62) / 0.3, 0.0, 1.0), beat)
		"gather":    # its pieces fly in, and it is whole
			var f = clampf((k - 0.55) / 0.45, 0.0, 1.0)
			return _p(Vector2.ZERO, Vector2.ONE * (0.72 + 0.28 * _back(f)), 0.0, 1.0 + 0.6 * (1.0 - f), f * 2.2)
		"eclipse":   # a black shape before its own light, then the light reaches its face
			return _p(Vector2.ZERO, Vector2.ONE * (0.86 + 0.14 * q), 0.0, smoothstep(0.55, 1.0, k), k * 3.0)
		"orbit":     # round the middle, closer and closer
			var a = (1.0 - q) * TAU * 1.1 * d + PI * 0.5
			return _p(Vector2(cos(a) * 330.0, sin(a) * 150.0) * (1.0 - q), Vector2.ONE * (0.45 + 0.55 * q), 0.0, 1.0, fade)
		"door":      # a line of light that opens
			var f = clampf((k - 0.25) / 0.75, 0.0, 1.0)
			return _p(Vector2.ZERO, Vector2(maxf(0.02, _out(f)), 1.0), 0.0, 0.2 + 0.8 * f + 0.5 * sin(PI * f), 1.0 if k > 0.22 else 0.0)
		"descend":   # comes down slowly in a beam of light
			return _p(Vector2(12.0 * d * sin(k * 7.0) * (1.0 - k), -230.0 * (1.0 - smoothstep(0.0, 1.0, k))), Vector2.ONE, 3.0 * d * sin(k * 7.0) * (1.0 - k), 1.0 + 0.5 * (1.0 - k), k * 2.5)
		"swing":     # hung from above, swinging out
			var a = 62.0 * d * cos(k * PI * 2.5) * pow(1.0 - k, 1.2)
			var r = deg_to_rad(a)
			return _p(Vector2(-sin(r), cos(r) - 1.0) * 420.0, Vector2.ONE, a, 1.0, fade)
		"stamp":     # the size of the table, then it slams down small
			var f = k * k * k
			return _p(Vector2.ZERO, Vector2.ONE * (3.4 - 2.4 * f), 8.0 * d * (1.0 - f), 1.0, k * 1.6)
		"beat":      # three heartbeats, each larger and clearer
			var b = minf(floorf(k * 3.0), 2.0)
			var f = k * 3.0 - b
			return _p(Vector2.ZERO, Vector2.ONE * (0.5 + 0.25 * b + (0.16 if b < 2.0 else 0.2) * sin(PI * f)), 0.0, 0.35 + 0.325 * b, 0.4 + 0.3 * b)
		"tumble":    # thrown in, turning over and over, and stuck
			var f = clampf(k / 0.75, 0.0, 1.0)
			var stuck = sin((k - 0.75) * 50.0) * (1.0 - k) * 26.0 if k > 0.75 else 0.0
			return _p(Vector2(640.0 * d, -300.0) * (1.0 - f), Vector2.ONE * (0.6 + 0.4 * f), (1.0 - f) * -540.0 * d + stuck, 1.0, fade)
		_:           # crystal: shut inside, dim, until it breaks
			var f = clampf((k - 0.7) / 0.3, 0.0, 1.0)
			return _p(Vector2(sin(k * 120.0) * 5.0 * k * (1.0 - f), 0), Vector2.ONE * (0.8 + 0.2 * _back(f)), 0.0, 0.3 + 0.7 * f, k * 2.0)

static func _back(k: float) -> float:   # a little past the end and back
	return 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)

# ---------- the pieces around it (pure) ----------
static func _l(el, tint: Array, size, life, more = {}) -> Dictionary:
	var l = {"el": el, "tint": tint, "size": size, "life": life, "in": 0.12, "erode": [0.0, 1.0], "glow": 1.2, "radial": 1}
	l.merge(more, true)
	return l

# th: the region's element (Entrance.theme). Offsets from the middle, delays from the start of the step.
static func layers(way: String, th: Dictionary, d: float) -> Array:
	var c = Drama.tint(th["col"], 0.7)
	var sig = str(th["sig"])
	var own = Drama.tint(th["col"], 0.3)
	var fly = {"ease_in": true, "hold": true, "erode": [0.0, 0.0]}
	var out = []
	match way:
		"fall":
			out.append(_l("comet_streak", c, 460.0, LAND * 0.74, {"offset": [-120.0 * d, -640.0], "drift": [120.0 * d, 640.0], "rot": 79.0 if d > 0 else 101.0, "s0": 0.8, "s1": 1.1}.merged(fly)))
			out.append(_l("crack_burst", c, 520.0, 1.0, {"offset": [0.0, 120.0], "flat": 0.45, "delay": LAND * 0.72, "in": 0.04, "s0": 0.8, "s1": 1.08}))
		"rise":
			out.append(_l("crack_burst", c, 470.0, LAND + 0.5, {"offset": [0.0, 130.0], "flat": 0.42, "s0": 0.4, "s1": 1.05, "in": 0.2}))
			for i in range(3):
				out.append(_l(str(th["rise"]), c, 250.0 + 50.0 * i, 0.6, {"offset": [(i - 1) * 105.0, 60.0], "drift": [0, -70], "delay": 0.1 + 0.1 * i}))
		"gate":
			out.append(_l("portal_ring", c, 480.0, LAND + 0.55, {"s0": 0.1, "s1": 1.0, "spin": 170.0 * d, "in": 0.2, "glow": 1.4}))
			out.append(_l("arcane_vortex", c, 330.0, LAND + 0.1, {"s0": 0.3, "s1": 1.1, "spin": -260.0 * d, "in": 0.25}))
		"coin":
			for i in range(4):
				out.append(_l("lens_flare", c, 210.0, 0.26, {"offset": [(-1 if i % 2 == 0 else 1) * 60.0, -60.0 + 34.0 * i], "delay": 0.05 + 0.12 * i, "in": 0.3}))
			out.append(_l("victory_rays", c, 560.0, LAND + 0.6, {"s0": 0.5, "s1": 1.0, "spin": 90.0 * d, "glow": 0.8}))
		"gust":
			for i in range(3):
				out.append(_l("wind_gust", c, 520.0 - 60.0 * i, LAND, {"offset": [-620.0 * d, -90.0 + 90.0 * i], "drift": [760.0 * d, 0], "rot": 0.0 if d > 0 else 180.0, "delay": 0.05 * i}))
			out.append(_l(sig, own, 330.0, LAND + 0.3, {"offset": [-500.0 * d, 0.0], "drift": [620.0 * d, 0], "spin": 160.0 * d}))
		"bolts":
			for i in range(3):
				out.append(_l("lightning_bolt", c, 460.0 + 60.0 * i, 0.26, {"offset": [[-110.0, 120.0, 0.0][i] * d, -130.0], "delay": [0.0, 0.32, 0.6][i] * LAND, "in": 0.05, "glow": 1.6}))
				out.append(_l(str(th["sheet"]), own, 210.0 + 90.0 * i, 0.45, {"offset": [[-60.0, 70.0, 0.0][i] * d, 40.0], "delay": [0.05, 0.37, 0.62][i] * LAND, "in": 0.05}))
		"gather":
			for i in range(8):
				var a = TAU * i / 8.0 + 0.3 * d
				var o = Vector2(cos(a) * 480.0, sin(a) * 320.0)
				out.append(_l(sig if i % 2 == 0 else str(th["bit"]), own, 150.0 if i % 2 == 0 else 90.0, LAND * 0.75, {"offset": [o.x, o.y], "drift": [-o.x, -o.y], "spin": 200.0 * d, "delay": 0.02 * i, "s0": 1.1, "s1": 0.6}.merged(fly)))
			out.append(_l("lens_flare", c, 520.0, 0.4, {"delay": LAND * 0.55, "in": 0.15, "glow": 1.6}))
		"eclipse":
			out.append(_l("dark_corona", c, 620.0, LAND + 0.5, {"s0": 0.6, "s1": 1.05, "spin": 30.0 * d, "in": 0.25, "glow": 1.5}))
			out.append(_l("victory_rays", c, 760.0, LAND + 0.6, {"s0": 0.4, "s1": 1.1, "spin": -40.0 * d, "delay": LAND * 0.4, "glow": 0.9}))
		"orbit":
			for i in range(4):
				out.append(_l(sig, own, 120.0, LAND + 0.45, {"orbit": 235.0, "turn0": 90.0 * i, "turn": 400.0 * d, "flat": 0.6, "s0": 0.6, "s1": 1.0}))
			out.append(_l(str(th["ring"]), c, 540.0, LAND + 0.4, {"flat": 0.55, "s0": 1.2, "s1": 0.7, "spin": 120.0 * d}))
		"door":
			out.append(_l("light_pillar", c, 520.0, LAND + 0.2, {"s0": 0.8, "s1": 1.05, "in": 0.1, "glow": 1.7}))
			for i in [-1, 1]:
				out.append(_l(str(th["rise"]), c, 300.0, LAND, {"offset": [40.0 * i, 0.0], "drift": [190.0 * i, 0], "delay": LAND * 0.25}))
		"descend":
			out.append(_l("light_pillar", c, 620.0, LAND + 0.6, {"offset": [0.0, -90.0], "s0": 0.9, "s1": 1.05, "in": 0.2, "glow": 1.4}))
			out.append(_l("light_wings", c, 560.0, LAND + 0.35, {"offset": [0.0, -200.0], "drift": [0, 190], "s0": 0.7, "s1": 1.1, "in": 0.2}))
		"swing":
			out.append(_l("slash_arc", c, 640.0, 0.32, {"offset": [0.0, 30.0], "rot": 0.0 if d > 0 else 180.0, "delay": 0.05, "in": 0.1, "glow": 1.4}))
			out.append(_l("slash_arc", c, 520.0, 0.32, {"offset": [0.0, 30.0], "rot": 180.0 if d > 0 else 0.0, "delay": LAND * 0.5, "in": 0.1}))
			out.append(_l(sig, own, 420.0, LAND + 0.5, {"s0": 0.6, "s1": 1.05, "spin": 60.0 * d, "delay": 0.1}))
		"stamp":
			out.append(_l(str(th["mark"]), c, 620.0, LAND + 0.1, {"s0": 1.7, "s1": 0.7, "in": 0.4, "spin": 70.0 * d}))
			out.append(_l("impact_burst", c, 560.0, 0.4, {"delay": LAND - 0.02, "in": 0.04, "glow": 1.6}))
			out.append(_l("kw_smoke_ring", c, 640.0, 0.7, {"delay": LAND, "in": 0.05, "s0": 0.5, "s1": 1.3, "flat": 0.6}))
		"beat":
			for i in range(3):
				out.append(_l("ring", c, 260.0 + 170.0 * i, 0.4, {"delay": LAND / 3.0 * i + 0.05, "s0": 0.5, "s1": 1.3, "in": 0.1}))
				out.append(_l(sig, own, 260.0 + 90.0 * i, 0.36, {"delay": LAND / 3.0 * i, "s0": 0.8, "s1": 1.15, "in": 0.15}))
		"tumble":
			out.append(_l("thrust_streak", c, 440.0, LAND * 0.75, {"offset": [640.0 * d, -300.0], "drift": [-640.0 * d, 300.0], "rot": 155.0 if d > 0 else 25.0}.merged(fly)))
			out.append(_l("shatter_stone", c, 380.0, 0.6, {"delay": LAND * 0.74, "in": 0.04, "s0": 0.6, "s1": 1.2}))
		_:
			out.append(_l("ice_spikes", c, 430.0, LAND * 0.78, {"s0": 0.5, "s1": 1.0, "in": 0.3, "hold": true, "glow": 1.4}))
			out.append(_l("shatter_ice", c, 560.0, 0.55, {"delay": LAND * 0.7, "in": 0.03, "s0": 0.6, "s1": 1.35, "glow": 1.4}))
	# it stands: its element breaks out behind it
	out.append(_l(str(th["sheet"]), own, 540.0, 0.75, {"delay": LAND * 0.94, "in": 0.05, "s0": 0.7, "s1": 1.2, "glow": 1.3}))
	if Drama.full():
		out.append(_l(sig, own, 640.0, STAY + 0.35, {"delay": LAND * 0.9, "in": 0.2, "s0": 0.8, "s1": 1.08, "spin": 14.0 * d, "glow": 0.9}))
		out.append({"el": th["bit"], "tint": c, "particles": 26, "size": 15.0 if th["bit"] in ["spark", "soft", "shard", "smoke"] else 34.0,
			"speed": [120.0, 420.0], "gravity": [0.0, -60.0 if th["up"] else 300.0], "angle": 180.0, "life": 0.9, "delay": LAND})
	return out

# The paintings it needs, for loading them ahead.
static func elements(way: String, region) -> Array:
	var out = []
	for l in layers(way, Entrance.theme(region), 1.0):
		if Painted.painted(l["el"]) and not out.has(l["el"]):
			out.append(l["el"])
	return out

# ---------- drawing ----------
# `card`: a big copy of it. Draws the whole of it and returns the rect it leaves from (global).
static func play(layer, card, region, s, center: Vector2, title: String, sfx: Callable) -> Rect2:
	var spot = center - Vector2(0, 34)
	var rest = Rect2(spot - card.size / 2, card.size)
	if layer == null or not is_instance_valid(layer) or not layer.is_inside_tree():
		card.queue_free()
		return rest
	var at = float(s["at"])
	var d = float(s["turn"])
	var way = str(s["way"])
	var th = Entrance.theme(region)
	var dark = ColorRect.new()   # the table dims behind it
	dark.color = Color(0.0, 0.0, 0.02, 1.0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.modulate.a = 0.0   # (its size is set by hand below, so it keeps the plain top left anchors)
	layer.add_child(dark)
	dark.global_position = Vector2.ZERO
	dark.size = layer.get_viewport_rect().size
	var dt = Drama.tween(dark)
	dt.tween_interval(max(0.001, at))
	dt.tween_property(dark, "modulate:a", 0.5, 0.18)
	dt.tween_interval(LEAD - 0.3)
	dt.tween_property(dark, "modulate:a", 0.0, 0.26)
	dt.tween_callback(dark.queue_free)
	for l in layers(way, th, d):
		Painted.put(layer, spot, l, at)
	if Drama.full():
		Painted.shock(layer, spot, at + LAND, 760.0, 0.03, 0.6)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 9
	layer.add_child(card)
	card.pivot_offset = card.size / 2
	card.modulate.a = 0.0
	var home = spot - layer.global_position - card.size / 2
	var t = Drama.tween(card)
	t.tween_interval(max(0.001, at))
	t.tween_method(func(k):
		var p = pose(way, k, d)
		card.position = home + p["off"]
		card.scale = p["scale"]
		card.rotation_degrees = p["rot"]
		card.modulate = Color(p["light"], p["light"], p["light"], p["alpha"]), 0.0, 1.0, LAND)
	t.tween_property(card, "scale", Vector2.ONE * 1.05, STAY).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(card, "modulate:a", 0.0, LEAVE)
	t.tween_callback(card.queue_free)
	_title(layer, title, rest, th["col"], at + LAND * 0.8, int(s["side"]))
	if sfx.is_valid():
		var q = Drama.tween(layer)
		q.tween_interval(max(0.001, at + LAND))
		q.tween_callback(func(): sfx.call("land_3"))
	return rest

# Its name under it in big letters that draw apart, between two lines that run out from it.
static func _title(layer, text: String, rest: Rect2, col: Color, at: float, side: int):
	var n = Title.new()
	n.text = text.to_upper()
	n.sub = "LEGENDARY" if side == 0 else "THE ENEMY'S LEGEND"
	n.col = col.lerp(Color.WHITE, 0.55)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.z_index = 10
	n.size = Vector2(760, 74)
	layer.add_child(n)
	n.global_position = Vector2(rest.get_center().x - n.size.x / 2, rest.end.y + 8)
	n.modulate.a = 0.0
	var t = Drama.tween(n)
	t.tween_interval(at)
	t.tween_property(n, "modulate:a", 1.0, 0.1)
	t.parallel().tween_property(n, "open", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(max(0.05, LEAD - LAND * 0.8 - 0.45))
	t.tween_property(n, "modulate:a", 0.0, 0.16)
	t.tween_callback(n.queue_free)

class Title extends Control:
	var text = ""
	var sub = ""
	var col = Color.WHITE
	var open = 0.0:
		set(v):
			open = v
			queue_redraw()

	func _draw():
		var font = UITheme.display(700)
		var fs = 34
		while fs > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 60.0:
			fs -= 2
		var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var k = 0.86 + 0.14 * open   # the letters draw apart (by scale: no new letter sheets)
		draw_set_transform(Vector2(size.x / 2, 34), 0.0, Vector2(k, 1.0))
		draw_string_outline(font, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		draw_set_transform(Vector2.ZERO)
		var small = UITheme.ui_font(700, 3)
		var sw = small.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var y = 56.0
		draw_string_outline(small, Vector2(size.x / 2 - sw / 2, y + 5), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.8))
		draw_string(small, Vector2(size.x / 2 - sw / 2, y + 5), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.85, 0.5))
		for side in [-1.0, 1.0]:
			var a = Vector2(size.x / 2 + side * (sw / 2 + 14), y)
			var b = a + Vector2(side * 190.0 * open, 0)
			draw_polygon(PackedVector2Array([a + Vector2(0, -1.5), b, a + Vector2(0, 1.5)]), PackedColorArray([col, Color(col, 0.0), col]))
