extends RefCounted
# Every champion ends a battle with a final blow of its own. The blow that empties the Nexus calls it: the champion's
# emblem (its own painting, PaintedFx.champion_element) goes at the Nexus in that champion's way (its motion in
# assets/champion_fx.json: a seal slammed down, a comet out of the sky, a ring that closes...) and its region's
# element bursts out as it lands (card_entrance.gd theme). 297 champions, no two alike, and nothing to paint: a new
# champion has one as soon as `python tools/champion_fx.py` gave it a look.
#   mark(before, after, events, out)      whose blow it is, added to the plan's "finisher" step (pure)
#   layers(root, region, from, to)        the painted layers, places relative to the Nexus (pure, tested)
#   play(layer, ...)                      draws it; the Nexus breaks LAND seconds after it starts
# The champion is the one that struck the last blow, else one that side has on the table, else the one it plays.
const Drama = preload("res://src/ui/drama/drama.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Mark = preload("res://src/ui/champion_mark.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const LAND = Drama.BLOW_LANDS   # seconds from the start of the blow until it lands and the Nexus breaks
const EMBLEM = 300.0  # the emblem as it lands, in layout px

# ---------- the plan (pure) ----------
static func mark(before, after, events, out, full) -> Array:
	if not full or not Drama.on():
		return out
	var mission = events.any(func(e): return str(e.get("t", "")) == "mission" and str(e["how"]) == "won")
	for s in out:
		if s["anim"] != "finisher":
			continue
		if mission:         # the Nexus still stands: MISSION COMPLETE is the moment (mission_ui.gd), with the plain golden end
			s["quiet"] = true
			continue
		var side = 1 - int(s["loser"])
		var uid = -1
		var root = ""
		for e in events:   # the last champion to strike or burn the Nexus
			if e.get("t") in ["strike", "zap"] and int(e.get("nexus", -1)) == int(s["loser"]):
				var u = before.get("units", {}).get(e.get("src", -1), after.get("units", {}).get(e.get("src", -1), {}))
				if u.has("root"):
					uid = e["src"]
					root = str(u["root"])
		if root == "":
			for id in after.get("units", {}):
				var u = after["units"][id]
				if int(u["side"]) == side and u.has("root"):
					uid = id
					root = str(u["root"])
					break
		s["champ"] = root   # "": the champion that side plays (more.leads)
		s["uid"] = uid
		s["own"] = true
		for o in out:       # the feats and the result wait for it
			if o["anim"] in ["flawless", "swift"]:
				o["at"] = float(o["at"]) + LAND
	return out

# ---------- the looks (pure) ----------
static func _l(el, tint: Array, size, life, more = {}) -> Dictionary:
	var l = {"el": el, "tint": tint, "size": size, "life": life, "in": 0.12, "erode": [0.0, 1.0], "glow": 1.25, "radial": 1}
	l.merge(more, true)
	return l

# [] for a champion without a look. from: where the champion stands, to: the Nexus (both global); offsets from `to`.
static func layers(root, region, from: Vector2, to: Vector2, el = "") -> Array:
	var look = Mark.look(root)
	if look.is_empty():
		return []
	if el == "":
		el = Painted.champion_element(root)
	var own = [1.0, 1.0, 1.0]
	if el == "":
		el = str(Entrance.theme(region)["sig"])   # a champion without a painting throws its region's sign
	var th = Entrance.theme(region)
	var col = Mark.colour(root)
	var c = Drama.tint(col, 0.75)
	var rc = Drama.tint(th["col"], 0.5)
	var d = float(look.get("dir", 1))
	var n = int(look.get("n", 4))
	var way = from - to           # from the Nexus back to the champion
	var up = -1.0 if way.y < 0 else 1.0
	var out = []
	var fly = {"ease_in": true, "hold": true, "erode": [0.0, 0.0]}
	match str(look.get("motion", "")):
		"stamp":     # a seal the size of the table hangs over the Nexus, then slams down on it
			out.append(_l(el, own, EMBLEM, LAND + 0.04, {"s0": 2.7, "s1": 0.95, "in": 0.3, "glow": 1.5, "slam": true}.merged(fly)))
			out.append(_l(el, own, EMBLEM, 0.7, {"s0": 1.0, "s1": 1.06, "delay": LAND, "in": 0.02, "glow": 1.8}))
			out.append(_l(str(th["ring"]), c, EMBLEM * 2.2, LAND + 0.1, {"s0": 1.3, "s1": 0.5, "flat": 0.62, "spin": 60.0 * d}))
		"rise":      # it breaks out of the ground under the Nexus
			out.append(_l(str(th["ring"]), c, EMBLEM * 1.6, LAND + 0.3, {"s0": 0.2, "s1": 1.0, "flat": 0.5, "spin": 50.0 * d}))
			for i in range(3):
				out.append(_l("streak_v", c, EMBLEM * (0.7 + 0.2 * i), 0.4, {"offset": [(i - 1) * 60.0, 90.0], "drift": [0, -170], "delay": 0.12 * i, "s0": 0.8, "s1": 1.4}))
			out.append(_l(el, own, EMBLEM, 0.95, {"offset": [0.0, 210.0], "drift": [0, -250], "s0": 0.7, "s1": 1.15, "delay": LAND - 0.42, "glow": 1.5}))
		"orbit":     # emblems circle the Nexus faster and faster and close on it
			for ring in range(2):
				for i in range(3 + ring):
					out.append(_l(el, own, EMBLEM * 0.4, LAND + 0.12, {"orbit": 215.0 - 85.0 * ring, "turn0": 360.0 / (3 + ring) * i, "turn": (330.0 + 150.0 * ring) * d, "flat": 0.7, "s0": 0.7, "s1": 1.0, "hold": true, "ease_in": true}))
			out.append(_l(el, own, EMBLEM, 0.6, {"s0": 0.5, "s1": 1.15, "delay": LAND - 0.03, "in": 0.05, "glow": 1.6}))
		"wings":     # it flies at the Nexus on wings of light
			out.append(_l("light_wings", c, EMBLEM * 1.7, LAND + 0.05, {"offset": [way.x, way.y], "drift": [-way.x, -way.y], "s0": 0.6, "s1": 1.15, "in": 0.2}.merged(fly)))
			out.append(_l(el, own, EMBLEM * 0.8, LAND + 0.05, {"offset": [way.x, way.y], "drift": [-way.x, -way.y], "s0": 0.8, "s1": 1.2, "in": 0.2, "glow": 1.5}.merged(fly)))
			out.append(_l("light_wings", c, EMBLEM * 2.2, 0.7, {"s0": 0.6, "s1": 1.2, "delay": LAND, "in": 0.05}))
		"rain":      # a storm of them falls on the enemy's side, the last and largest on the Nexus
			for i in range(n * 2):
				var x = (float((i * 5) % (n * 2)) + 0.5) / (n * 2) - 0.5
				out.append(_l(el, own, EMBLEM * (0.3 + 0.05 * (i % 3)), 0.32, {"offset": [x * 560.0 - 90.0 * d, -330.0], "drift": [90.0 * d, 330.0 + 40.0 * (i % 3)], "delay": 0.045 * i}.merged(fly)))
			out.append(_l(el, own, EMBLEM * 1.05, 0.36, {"offset": [-150.0 * d, -420.0], "drift": [150.0 * d, 420.0], "delay": LAND - 0.34, "s0": 1.3, "s1": 1.0, "glow": 1.5}.merged(fly)))
		"brand":     # it burns itself into the Nexus, slowly, then flares
			out.append(_l(el, own, EMBLEM * 1.25, LAND + 0.55, {"s0": 1.08, "s1": 1.0, "in": 0.75, "glow": 2.0, "warp": 0.06, "hold": true}))
			out.append(_l("kw_smoke_ring", c, EMBLEM * 1.6, LAND + 0.4, {"s0": 0.7, "s1": 1.35, "glow": 0.9}))
			out.append(_l("phase_cracks", rc, EMBLEM * 1.9, 0.8, {"s0": 0.8, "s1": 1.05, "delay": LAND - 0.05, "in": 0.05}))
		"pulse":     # three beats, each harder, the third breaks it
			for i in range(3):
				out.append(_l(el, own, EMBLEM * (0.65 + 0.3 * i), 0.4, {"s0": 0.7, "s1": 1.18, "delay": (LAND - 0.02) / 2.0 * i, "in": 0.12, "glow": 1.3 + 0.2 * i}))
				out.append(_l("ring", c, EMBLEM * (1.0 + 0.7 * i), 0.42, {"s0": 0.4, "s1": 1.3, "delay": (LAND - 0.02) / 2.0 * i}))
		"shards":    # pieces of it from every side come together on the Nexus
			for i in range(6 + n % 3):
				var a = TAU * i / (6 + n % 3) + 0.4 * d
				var off = Vector2(cos(a) * 470.0, sin(a) * 330.0)
				out.append(_l(el, own, EMBLEM * 0.42, 0.42, {"offset": [off.x, off.y], "drift": [-off.x, -off.y], "delay": LAND - 0.42 - 0.03 * (i % 3), "spin": 160.0 * d}.merged(fly)))
			out.append(_l(el, own, EMBLEM * 1.15, 0.65, {"s0": 0.7, "s1": 1.12, "delay": LAND - 0.02, "in": 0.05, "glow": 1.7}))
		"sweep":     # it sweeps the whole table and carries the Nexus with it
			out.append(_l("wind_gust", c, EMBLEM * 2.6, LAND + 0.25, {"offset": [-430.0 * d, 0.0], "drift": [640.0 * d, 0], "in": 0.2, "rot": 0.0 if d > 0 else 180.0}))
			for i in range(3):   # with its own afterimages behind it
				out.append(_l(el, [1.0 - 0.25 * i, 1.0 - 0.25 * i, 1.0 - 0.25 * i], EMBLEM * (1.1 - 0.12 * i), LAND + 0.22, {"offset": [-640.0 * d, 24.0 * i], "drift": [800.0 * d, 0], "delay": 0.05 * i, "spin": 110.0 * d, "ease_in": true, "glow": 1.4}))
		"bloom":     # it opens behind the Nexus like a flower, petal ring after petal ring
			for i in range(3):
				out.append(_l(el, own, EMBLEM * (1.9 - 0.5 * i), LAND + 0.55 - 0.1 * i, {"s0": 0.12, "s1": 1.1, "delay": 0.1 * i, "in": 0.3, "spin": 55.0 * d * (1 if i % 2 == 0 else -1), "glow": 1.15 + 0.2 * i}))
		"comet":     # it falls out of the sky
			var a = Vector2(-620.0 * d, -470.0)
			out.append(_l("comet_streak", c, EMBLEM * 1.7, LAND + 0.02, {"offset": [a.x - 60.0 * d, a.y - 45.0], "drift": [-a.x, -a.y], "rot": rad_to_deg((-a).angle()), "in": 0.1, "s0": 0.8, "s1": 1.2}.merged(fly)))
			out.append(_l(el, own, EMBLEM * 0.75, LAND + 0.02, {"offset": [a.x, a.y], "drift": [-a.x, -a.y], "in": 0.1, "s0": 0.8, "s1": 1.25, "glow": 1.6}.merged(fly)))
			out.append(_l(el, own, EMBLEM * 1.2, 0.6, {"s0": 0.8, "s1": 1.15, "delay": LAND, "in": 0.04, "glow": 1.5}))
		_:           # crown: it settles over the Nexus and light comes down through it
			out.append(_l(el, own, EMBLEM * 0.85, LAND + 0.55, {"offset": [0.0, -260.0], "drift": [0, 130], "s0": 1.4, "s1": 1.0, "in": 0.2, "glow": 1.5}))
			out.append(_l("light_pillar", c, EMBLEM * 1.8, 0.75, {"offset": [0.0, -110.0], "s0": 0.7, "s1": 1.1, "delay": LAND - 0.12, "in": 0.08, "glow": 1.5}))
			out.append(_l(str(th["ring"]), c, EMBLEM * 1.5, LAND + 0.3, {"s0": 0.4, "s1": 1.0, "flat": 0.6, "spin": -60.0 * d}))
	# its region's element breaks out as it lands
	out.append(_l(str(th["sheet"]), rc, EMBLEM * 1.75, 0.85, {"s0": 0.7, "s1": 1.25, "delay": LAND, "in": 0.04, "glow": 1.4}))
	if Drama.full():
		out.append(_l(str(th["rise"]), rc, EMBLEM * 1.35, 0.9, {"offset": [0.0, -50.0 if up > 0 else 50.0], "drift": [0, -40], "s0": 0.6, "s1": 1.15, "delay": LAND + 0.04}))
		out.append(_l(str(look.get("aura", "victory_rays")), c, EMBLEM * 2.4, 0.95, {"s0": 0.5, "s1": 1.15, "spin": 40.0 * d, "delay": LAND, "glow": 0.9}))
	var bit = str(look.get("bit", "spark"))
	out.append({"el": bit, "tint": c, "particles": Drama.pieces(34), "size": 18.0 if bit in ["spark", "soft", "shard", "smoke", "streak_v"] else 36.0,
		"speed": [180.0, 560.0], "gravity": [0.0, 240.0], "angle": 180.0, "life": 1.0, "delay": LAND})
	return out

# The paintings it needs (battle_screen loads them ahead once the blow is near).
static func elements(root, region) -> Array:
	var out = []
	for l in layers(root, region, Vector2(0, 300), Vector2.ZERO):
		if Painted.painted(l["el"]) and not out.has(l["el"]):
			out.append(l["el"])
	return out

# ---------- drawing ----------
static func _root_of(s, more) -> String:
	var root = str(s.get("champ", ""))
	return root if root != "" else str(more.get("leads", ["", ""])[1 - int(s["loser"])])

static func _region_of(root, more) -> String:
	return str(more["region_of"].call(root)) if more.has("region_of") and root != "" else ""

# As the Nexus breaks, the winner's emblem fills the table in its own light (your wins only; the plain golden pillar
# otherwise). False: nothing to show.
static func triumph(layer, s, center: Vector2, at, more) -> bool:
	var root = _root_of(s, more)
	var look = Mark.look(root)
	var el = Painted.champion_element(root)
	if look.is_empty() or el == "" or Painted.quality == "off":
		return false
	var th = Entrance.theme(_region_of(root, more))
	var c = Drama.tint(Mark.colour(root), 0.7)
	var d = float(look.get("dir", 1))
	var all = [
		_l(str(look.get("aura", "victory_rays")), c, 880.0, 1.7, {"s0": 0.35, "s1": 1.1, "spin": 34.0 * d, "in": 0.12, "glow": 0.95}),
		_l("victory_rays", c, 940.0, 1.7, {"s0": 0.5, "s1": 1.05, "spin": -20.0 * d, "in": 0.15, "glow": 0.8}),
		_l(el, [1.0, 1.0, 1.0], 560.0, 1.75, {"s0": 0.62, "s1": 1.08, "delay": 0.05, "in": 0.1, "glow": 1.45}),
		_l(str(th["sheet"]), Drama.tint(th["col"], 0.45), 640.0, 0.95, {"s0": 0.6, "s1": 1.3, "delay": 0.02, "in": 0.05, "glow": 1.3}),
		{"el": str(look.get("bit", "spark")), "tint": c, "particles": Drama.pieces(46), "size": 34.0, "speed": [160.0, 620.0], "gravity": [0.0, 130.0], "angle": 180.0, "life": 1.5}]
	for l in all if Drama.full() else [all[0], all[2], all[4]]:
		Painted.put(layer, center, l, at)
	return true

# The plan's step: finds the champion's place on the screen and lets it strike the Nexus `orb`. Returns how long
# after the step the Nexus breaks (0 when there is no blow to show).
static func start(layer, s, orb, widgets, more) -> float:
	var side = 1 - int(s["loser"])
	var root = _root_of(s, more)
	var to = orb.get_global_rect().get_center()
	var from = to + Vector2(0, 420.0 if side == 0 else -420.0)
	var hero = more.get("heroes", [null, null])[side]
	for w in [widgets.get(s.get("uid", -1)), hero]:
		if is_instance_valid(w) and w.is_inside_tree():
			from = w.get_global_rect().get_center()
			break
	return LAND if play(layer, root, _region_of(root, more), from, to, float(s["at"])) else 0.0

# False when there is none to show (the plain finish plays).
static func play(layer, root, region, from: Vector2, to: Vector2, at) -> bool:
	if Painted.quality == "off" or not Drama.on() or layer == null or not layer.is_inside_tree():
		return false
	var all = layers(root, region, from, to)
	for l in all:
		Painted.put(layer, to, l, at)
	return not all.is_empty()
