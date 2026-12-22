extends RefCounted
# Every champion strengthens allies in its own way (Thomas, 2026-12-22: buffs "need overhaul, unique ones for each
# champion"). A buff shows the emblem of the champion it comes from: the champion that gives it, the champion whose
# card gives it, or else the one that side plays (more.leads). The emblem is the champion's own painting
# (PaintedFx.champion_element); assets/champion_fx.json (tools/champion_fx.py) gives each its motion, colour, aura and
# pieces, no two alike. A buff that reaches three or more units starts as one great emblem over the row that breaks
# up into a light for each of them.
#   root_for(step, widgets, more)  whose emblem a buff step wears ("" = none: the plain gold buff plays)
#   layers(root, w)                the look as painted layers for a card w px wide (pure, tested)
#   play(layer, rect, root, at)    draws it over a unit
# The new numbers land over it (Juice.STAT_Z), never under it.
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const DATA_PATH = "res://assets/champion_fx.json"
const MOTIONS = ["stamp", "rise", "orbit", "wings", "rain", "brand", "pulse", "shards", "sweep", "bloom", "comet", "crown"]
const BUFF_OPS = ["buff", "grant_keyword", "add_stacks", "set_stats"]   # healing keeps its own green bloom
const MANY = 3            # this many units at once get the great emblem first
const GREAT_TIME = 0.42   # how long it stands before its lights leave
static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var f = FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data

# A champion's look; a studio champion without one gets a steady look made from its id (it has no emblem painted).
static func look(root) -> Dictionary:
	return data().get(str(root), {})

static func colour(root) -> Color:
	var c = look(root).get("col", [1.0, 0.85, 0.4])
	return Color(float(c[0]), float(c[1]), float(c[2]))

static func root_for(s, widgets, more) -> String:
	if not more.has("root_of"):
		return ""
	var ids = []
	var sw = widgets.get(s.get("src", s.get("from_uid", -1)))
	if is_instance_valid(sw) and "info" in sw:
		ids.append(sw.info.get("id", ""))
	ids.append(s.get("card", s.get("from_card", "")))
	var w = widgets.get(s.get("uid", -1))
	for id in ids:
		if str(id) != "":
			var root = str(more["root_of"].call(id))
			if not look(root).is_empty():
				return root
	var side = int(s.get("side", 0))
	var leads = more.get("leads", ["", ""])
	var lead = str(leads[side]) if side < leads.size() else ""
	return lead if w == null or not look(lead).is_empty() else ""

# ---------- the looks (pure) ----------

static func _l(el, col: Color, k, size, more = {}) -> Dictionary:
	var l = {"el": el, "tint": [lerp(1.0, col.r, k), lerp(1.0, col.g, k), lerp(1.0, col.b, k)], "size": size, "life": 0.7, "in": 0.15,
		"erode": [0.0, 1.0], "glow": 1.15, "radial": 1}
	l.merge(more, true)
	return l

# The painted layers of a champion's buff on a card `w` px wide and `h` px high: offsets are px from its middle.
static func layers(root, w: float, h: float) -> Array:
	var k = look(root)
	var el = Painted.champion_element(root)
	if k.is_empty() or el == "":
		return []
	var col = colour(root)
	var d = float(k.get("dir", 1))
	var n = int(k.get("n", 4))
	var big = max(w, h * 1.3)
	var out = [_l(str(k["aura"]), col, 0.7, big * 1.35, {"s0": 0.7, "s1": 1.12, "spin": 40.0 * d, "life": 0.75, "in": 0.2, "glow": 0.85})]
	match str(k["motion"]):
		"stamp":     # slams down onto the card like a seal
			out.append(_l(el, col, 0.0, big, {"s0": 2.3, "s1": 0.95, "life": 0.62, "in": 0.12, "glow": 1.35}))
			out.append(_l("ring", col, 0.8, big * 1.2, {"s0": 0.5, "s1": 1.5, "life": 0.4, "delay": 0.2, "flat": 0.6}))
		"rise":      # climbs out of the table through the card
			out.append(_l(el, col, 0.0, big * 0.85, {"s0": 0.6, "s1": 1.0, "offset": [0.0, h * 0.55], "drift": [0, -h * 0.95], "life": 0.8, "glow": 1.3}))
			out.append(_l("streak_v", col, 0.7, big * 0.5, {"s0": 0.8, "s1": 1.3, "offset": [0.0, h * 0.2], "drift": [0, -h * 0.7], "life": 0.6}))
		"orbit":     # small emblems circle the card
			for i in range(3):
				out.append(_l(el, col, 0.0, big * 0.42, {"orbit": big * 0.62, "turn0": 120.0 * i, "turn": 230.0 * d, "flat": 0.62, "life": 0.85, "s0": 0.7, "s1": 1.0}))
		"wings":     # stands over the card with wings of light spread behind it
			out.append(_l("light_wings", col, 0.65, big * 1.7, {"s0": 0.45, "s1": 1.08, "life": 0.75, "offset": [0.0, -h * 0.1]}))
			out.append(_l(el, col, 0.0, big * 0.75, {"s0": 0.8, "s1": 1.05, "life": 0.75, "glow": 1.3}))
		"rain":      # falls onto the card from above
			for i in range(n):
				var x = (float(i) + 0.5) / n - 0.5
				out.append(_l(el, col, 0.0, big * 0.4, {"offset": [x * w * 1.1, -h * 0.95], "drift": [0, h * (0.8 + 0.12 * (i % 3))], "ease_in": true, "life": 0.5,
					"delay": 0.06 * ((i * 2) % n), "s0": 1.1, "s1": 0.8}))
		"brand":     # burns itself into the card
			out.append(_l(el, col, 0.0, big * 0.9, {"s0": 1.12, "s1": 1.0, "life": 0.85, "in": 0.45, "glow": 1.7, "warp": 0.05}))
			out.append(_l("kw_smoke_ring", col, 0.6, big * 1.1, {"s0": 0.8, "s1": 1.3, "life": 0.7, "delay": 0.2, "glow": 0.8}))
		"pulse":     # beats three times, each beat wider
			for i in range(3):
				out.append(_l(el, col, 0.0, big * (0.7 + 0.22 * i), {"s0": 0.75, "s1": 1.12, "life": 0.36, "delay": 0.17 * i, "in": 0.25, "glow": 1.2}))
		"shards":    # comes together from four sides
			for i in range(4):
				var a = PI / 4.0 + i * PI / 2.0
				var off = Vector2(cos(a) * w * 0.85, sin(a) * h * 0.85)
				out.append(_l(el, col, 0.0, big * 0.36, {"offset": [off.x, off.y], "drift": [-off.x, -off.y], "ease_in": true, "life": 0.3, "hold": true, "erode": [0.0, 0.0]}))
			out.append(_l(el, col, 0.0, big * 0.95, {"s0": 0.7, "s1": 1.1, "life": 0.5, "delay": 0.26, "in": 0.08, "glow": 1.5}))
		"sweep":     # passes over the card from one side to the other
			out.append(_l(el, col, 0.0, big * 0.8, {"offset": [-w * 0.7 * d, 0.0], "drift": [w * 1.4 * d, 0], "spin": 50.0 * d, "life": 0.65, "glow": 1.3}))
			out.append(_l("wind_gust", col, 0.6, big * 1.4, {"offset": [-w * 0.3 * d, 0.0], "drift": [w * 0.6 * d, 0], "life": 0.6}))
		"bloom":     # opens like a flower behind the card
			out.append(_l(el, col, 0.0, big * 1.35, {"s0": 0.2, "s1": 1.05, "life": 0.8, "in": 0.25, "spin": 30.0 * d}))
			out.append(_l(el, col, 0.0, big * 0.6, {"s0": 0.2, "s1": 1.0, "life": 0.7, "delay": 0.12, "spin": -30.0 * d}))
		"comet":     # drops in from the sky at a slant and bursts
			out.append(_l(el, col, 0.0, big * 0.6, {"offset": [-w * 1.1 * d, -h * 1.5], "drift": [w * 1.1 * d, h * 1.5], "ease_in": true, "life": 0.28, "hold": true, "erode": [0.0, 0.0], "glow": 1.4}))
			out.append(_l("arcane_starburst", col, 0.75, big * 1.4, {"s0": 0.5, "s1": 1.15, "life": 0.5, "delay": 0.25, "in": 0.06}))
			out.append(_l(el, col, 0.0, big * 0.95, {"s0": 0.8, "s1": 1.1, "life": 0.5, "delay": 0.25, "in": 0.06}))
		_:           # crown: settles above the card and shines down on it
			out.append(_l(el, col, 0.0, big * 0.62, {"offset": [0.0, -h * 0.95], "drift": [0, h * 0.4], "s0": 1.3, "s1": 1.0, "life": 0.85, "glow": 1.35}))
			out.append(_l("light_pillar", col, 0.6, big * 0.9, {"s0": 0.8, "s1": 1.0, "offset": [0.0, -h * 0.1], "life": 0.7, "delay": 0.12}))
	var bit = str(k["bit"])
	out.append({"el": bit, "tint": [lerp(1.0, col.r, 0.8), lerp(1.0, col.g, 0.8), lerp(1.0, col.b, 0.8)], "particles": 6 + n, "size": 13.0 if bit in ["spark", "soft", "shard", "smoke", "streak_v"] else 26.0,
		"speed": [60.0, 170.0], "gravity": [0.0, -70.0], "angle": 160.0, "life": 0.75, "delay": 0.15})
	return out

# ---------- drawing ----------

# Draws `root`'s buff over a unit; false when it has none (the caller plays the plain one).
static func play(layer, rect: Rect2, root, at) -> bool:
	if Painted.quality == "off" or rect.size.x <= 0.0:
		return false
	var all = layers(root, rect.size.x, rect.size.y)
	for l in all:
		Painted.put(layer, rect.get_center(), l, at)
	return not all.is_empty()

# The great emblem of a buff that reaches many units: it stands over their row, then breaks up (its lights leave from
# there, buff_fx.gd). Returns where it stands.
static func great(layer, boxes: Array, root, at, side) -> Vector2:
	var all = boxes[0]
	for b in boxes:
		all = all.merge(b)
	var spot = all.get_center() + Vector2(0, all.size.y * (-1.15 if side == 0 else 1.15))
	var col = colour(root)
	Painted.put(layer, spot, _l("victory_rays", col, 0.7, 380.0, {"s0": 0.4, "s1": 1.1, "spin": 40.0, "life": GREAT_TIME + 0.45, "glow": 0.7}), at)
	Painted.put(layer, spot, _l(Painted.champion_element(root), col, 0.0, 250.0, {"s0": 0.45, "s1": 1.08, "life": GREAT_TIME + 0.4, "in": 0.2, "glow": 1.35}), at)
	Painted.put(layer, spot, {"el": "spark", "tint": [col.r, col.g, col.b], "particles": 16, "size": 15.0, "speed": [120.0, 340.0], "gravity": [0.0, 60.0], "angle": 180.0, "life": 0.7}, at + GREAT_TIME)
	Juice.ring(layer, spot, col, at + GREAT_TIME, 2.0)
	return spot
