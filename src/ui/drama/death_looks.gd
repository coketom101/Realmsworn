extends RefCounted
# A unit dies of what killed it (it used to fall the same way whatever did it):
#   ash     burned: it chars from red to black where it stands, then crumbles and its embers rise
#   ice     frozen: it turns to ice, holds a moment, then breaks into pieces of its own picture
#   shadow  cursed or drained: it darkens and is pulled down into a pool of shadow
#   rot     poisoned: it goes green, sags and melts away
#   shock   struck by lightning or a machine: it flickers white and is burned out
#   light   by holy, star or arcane power: it whitens, rises and comes apart in motes
#   stone   by earth or sand, or crushed by a far stronger blow: it cracks and breaks into pieces
# Anything else (a plain blow) falls as before: BattleFx._fall, _thrown, CardWeight.collapse.
#   mark(before, events, out)   which way each unit dies, as far as the plan can tell (pure)
#   look(step, region)          the look, once the source's region is known (pure)
#   play(layer, ghost, ...)     draws it
const Drama = preload("res://src/ui/drama/drama.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

# The look for each element family (the region's spell sheet, card_entrance.gd FAMILY); families not here leave none.
const BY_FAMILY = {"spell_fire_sheet": "ash", "spell_frost_sheet": "ice", "spell_blood_sheet": "shadow", "spell_void_sheet": "shadow",
	"spell_bone_sheet": "shadow", "spell_poison_sheet": "rot", "spell_nature_sheet": "rot", "spell_tech_sheet": "shock",
	"spell_holy_sheet": "light", "spell_star_sheet": "light", "spell_arcane_sheet": "light", "spell_time_sheet": "light",
	"spell_earth_sheet": "stone", "spell_sand_sheet": "stone", "spell_water_sheet": "", "spell_wind_sheet": ""}
const TIME = {"ash": 0.95, "ice": 1.0, "shadow": 0.85, "rot": 0.95, "shock": 0.75, "light": 0.95, "stone": 0.95}
const SOUND = {"ash": "kw_soul", "ice": "kw_glass", "shadow": "kw_drain", "rot": "kw_drain", "shock": "kw_stun", "light": "kw_heal", "stone": "kw_boom"}
const BREAK = {"ice": 0.26, "stone": 0.16}   # seconds it stands before it breaks into pieces

# ---------- the plan (pure) ----------

# by: "frozen" (it was Frostbitten), "curse" (drained, cursed, or simply killed), "zap" (burned by an ability or a
# spell: the source's region says how), "fade" (an Ephemeral unit's time is up), "blow" (struck in a fight).
static func mark(before, events, out, full) -> Array:
	if not full or not Drama.on():
		return out
	var by = {}
	for e in events:
		if e.get("t") == "zap" and e.has("dst"):
			by[e["dst"]] = ["curse" if str(e.get("kind", "hurt")) in ["curse", "debuff"] else "zap", e.get("src", -1), int(e.get("p", 0))]
		elif e.get("t") == "strike" and e.has("dst"):
			by[e["dst"]] = ["blow", e.get("src", -1), 0]
	var cast = false
	var cast_side = 0
	for e in events:
		if e.get("t") == "cast":
			cast = true
			cast_side = int(e.get("p", 0))
	for s in out:
		if s["anim"] != "death" or s.has("how") or not s.get("fall", false):
			continue
		var u = before.get("units", {}).get(s["uid"], {})
		var k = by.get(s["uid"], [])
		if u.get("status", []).has("frostbite"):
			s["by"] = "frozen"
		elif not k.is_empty():
			s["by"] = k[0]
			s["src"] = k[1]
			s["from_side"] = k[2]
		elif cast:
			s["by"] = "zap"      # a spell that kills without a bolt: its own element
			s["src"] = -1
			s["from_side"] = cast_side
		else:
			s["by"] = "fade" if u.get("kw", []).has("ephemeral") else "curse"
		if s["by"] != "blow":
			for o in out:   # the survivors close up once it is mostly gone
				if o["anim"] == "settle":
					o["at"] = max(float(o["at"]), float(s["at"]) + 0.6)
	return out

# region: whose element it was ("" when nobody can say).
static func look(s, region) -> String:
	match str(s.get("by", "")):
		"frozen":
			return "ice"
		"curse", "fade":
			return "shadow"
		"zap":
			var sig = Painted.region_signature(region)
			return str(BY_FAMILY.get(str(sig.get("spell", "")), "")) if not sig.is_empty() else "ash"
		"blow":
			return "stone" if s.get("thrown", false) and int(s.get("uid", 0)) % 2 == 0 else ""   # (the other half is flung off the table)
	return ""

# When it gives way, for its sound.
static func crack_at(name) -> float:
	return float(BREAK.get(name, 0.1))

# ---------- drawing ----------

static func _put(layer, at_pos: Vector2, spec: Dictionary, at):
	Painted.put(layer, at_pos, spec, at)

# ghost: the dying card (not yet in the tree), standing at `rect` (global). False: no such look, play the plain fall.
static func play(layer, ghost, rect: Rect2, name: String, side: int, at: float, uid := 0) -> bool:
	if not TIME.has(name) or not Drama.on() or Painted.quality == "off":
		return false
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ghost)
	ghost.global_position = rect.position
	ghost.size = rect.size
	ghost.pivot_offset = Vector2(rect.size.x / 2, rect.size.y)
	var c = rect.get_center()
	var foot = Vector2(c.x, rect.end.y - rect.size.y * 0.12)
	var w = rect.size.x
	var seed_ = 3.0 + uid % 40
	var t = Drama.tween(ghost)
	t.tween_interval(at)
	match name:
		"ash":
			Painted.dissolve(ghost, at + 0.24, 0.6, Color(1.0, 0.42, 0.08))
			t.tween_property(ghost, "modulate", Color(1.9, 0.75, 0.35), 0.08)
			t.tween_property(ghost, "modulate", Color(0.16, 0.11, 0.1), 0.24)
			t.set_parallel(true)
			t.chain().tween_property(ghost, "scale", Vector2(1.04, 0.62), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(ghost, "modulate:a", 0.0, 0.2).set_delay(0.34)
			_put(layer, c - Vector2(0, rect.size.y * 0.15), {"el": "death_burn_sheet", "size": w * 1.55, "s0": 0.85, "s1": 1.1, "life": 0.85, "in": 0.08, "glow": 1.3, "seed": seed_}, at + 0.02)
			_put(layer, foot, {"el": "card_ash_sheet", "size": w * 1.35, "s0": 0.95, "s1": 1.1, "life": 0.8, "in": 0.15, "glow": 0.9, "drift": [0, -26]}, at + 0.3)
			_put(layer, c, {"el": "spark", "tint": [1.0, 0.55, 0.2], "particles": Drama.pieces(20), "size": 12.0, "speed": [25.0, 120.0], "gravity": [0.0, -190.0], "angle": 70.0, "life": 1.0}, at + 0.22)
		"ice":
			var ice = Color(0.75, 1.15, 1.7)
			t.tween_property(ghost, "modulate", ice, 0.1)
			t.tween_interval(BREAK["ice"] - 0.1)
			t.tween_callback(func(): break_up(layer, ghost, rect, ice, uid, side, 1.0))
			t.tween_callback(ghost.queue_free)
			_put(layer, c, {"el": "frost_burst", "size": w * 1.5, "s0": 0.5, "s1": 1.0, "life": 0.55, "in": 0.3, "erode": [0.0, 1.0], "glow": 1.1, "radial": 1}, at)
			_put(layer, c, {"el": "shatter_ice", "size": w * 1.9, "s0": 0.6, "s1": 1.35, "life": 0.5, "in": 0.05, "erode": [0.0, 1.0], "glow": 1.25, "radial": 1, "rot": seed_ * 9.0}, at + BREAK["ice"])
			_put(layer, foot, {"el": "sig_frost", "size": w * 1.5, "s0": 0.8, "s1": 1.05, "flat": 0.5, "life": 1.1, "in": 0.1, "erode": [0.0, 1.0], "glow": 0.7}, at + BREAK["ice"])
			return true   # (break_up frees it)
		"stone":
			t.tween_property(ghost, "modulate", Color(1.7, 1.5, 1.3), 0.05)
			t.tween_property(ghost, "modulate", Color(0.8, 0.74, 0.68), 0.11)
			t.tween_callback(func(): break_up(layer, ghost, rect, Color(0.95, 0.88, 0.8), uid, side, 1.5))
			t.tween_callback(ghost.queue_free)
			_put(layer, c, {"el": "crack_burst", "tint": [1.0, 0.85, 0.65], "size": w * 1.7, "s0": 0.6, "s1": 1.1, "life": 0.45, "in": 0.05, "erode": [0.0, 1.0], "glow": 1.3, "radial": 1, "rot": seed_ * 11.0}, at + BREAK["stone"] - 0.06)
			_put(layer, foot, {"el": "smoke_puff", "blend": "smoke", "tint": [0.62, 0.56, 0.5], "size": w * 1.5, "s0": 0.5, "s1": 1.3, "life": 0.8, "in": 0.1, "erode": [0.0, 1.0]}, at + BREAK["stone"])
			return true
		"shadow":
			t.tween_property(ghost, "modulate", Color(0.5, 0.3, 0.75), 0.14)
			t.set_parallel(true)
			t.chain().tween_property(ghost, "modulate", Color(0.03, 0.0, 0.07), 0.3)
			t.tween_property(ghost, "scale", Vector2(0.62, 0.03), 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			t.tween_property(ghost, "position:y", ghost.position.y + rect.size.y * 0.06, 0.5)
			t.tween_property(ghost, "modulate:a", 0.0, 0.1).set_delay(0.44)
			_put(layer, foot, {"el": "dark_corona", "tint": [0.8, 0.6, 1.0], "size": w * 1.75, "s0": 0.35, "s1": 1.0, "flat": 0.42, "spin": 110.0, "life": 0.85, "in": 0.2, "erode": [0.0, 1.0], "glow": 1.25}, at + 0.04)
			_put(layer, c, {"el": "death_shadow_sheet", "size": w * 1.4, "s0": 0.9, "s1": 1.1, "life": 0.8, "in": 0.12, "glow": 1.15, "seed": seed_}, at + 0.12)
			_put(layer, foot, {"el": "kw_shadow_wisps", "tint": [0.8, 0.65, 1.0], "size": w * 1.1, "s0": 0.7, "s1": 1.15, "life": 0.75, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.1, "drift": [0, -46]}, at + 0.38)
		"rot":
			t.tween_property(ghost, "modulate", Color(0.7, 1.35, 0.45), 0.16)
			t.set_parallel(true)
			t.chain().tween_property(ghost, "scale", Vector2(1.22, 0.06), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(ghost, "modulate", Color(0.2, 0.42, 0.12), 0.45)
			t.tween_property(ghost, "modulate:a", 0.0, 0.14).set_delay(0.5)
			_put(layer, c, {"el": "poison_cloud", "size": w * 1.5, "s0": 0.5, "s1": 1.15, "life": 0.95, "in": 0.2, "erode": [0.0, 1.0], "glow": 1.05, "spin": 25.0}, at + 0.06)
			_put(layer, foot, {"el": "kw_bubbles", "tint": [0.7, 1.0, 0.45], "size": w * 0.95, "s0": 0.6, "s1": 1.1, "life": 0.8, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.2, "drift": [0, -34]}, at + 0.3)
		"shock":
			for i in range(4):
				t.tween_property(ghost, "modulate", Color(2.4, 2.4, 2.8) if i % 2 == 0 and Painted.flashes else Color(0.35, 0.4, 0.6), 0.04)
			t.set_parallel(true)
			t.chain().tween_property(ghost, "modulate", Color(0.1, 0.1, 0.16), 0.1)
			t.tween_property(ghost, "scale", Vector2(0.9, 0.5), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(ghost, "modulate:a", 0.0, 0.16).set_delay(0.24)
			_put(layer, c, {"el": "lightning_sheet", "size": w * 1.55, "s0": 0.9, "s1": 1.1, "life": 0.5, "in": 0.05, "glow": 1.3, "seed": seed_}, at)
			_put(layer, c, {"el": "kw_arcs", "tint": [0.7, 0.9, 1.0], "size": w * 1.3, "s0": 0.8, "s1": 1.2, "life": 0.45, "in": 0.08, "erode": [0.0, 1.0], "glow": 1.4, "spin": 60.0}, at + 0.12)
			_put(layer, foot, {"el": "smoke_puff", "blend": "smoke", "tint": [0.4, 0.42, 0.5], "size": w * 1.1, "s0": 0.5, "s1": 1.2, "life": 0.7, "in": 0.15, "erode": [0.0, 1.0], "drift": [0, -40]}, at + 0.26)
		"light":
			t.tween_property(ghost, "modulate", Color(2.0, 1.9, 1.6) if Painted.flashes else Color(1.35, 1.3, 1.15), 0.18)
			t.set_parallel(true)
			t.chain().tween_property(ghost, "position:y", ghost.position.y - rect.size.y * 0.42, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(ghost, "scale", Vector2(0.72, 1.12), 0.62)
			t.tween_property(ghost, "modulate:a", 0.0, 0.5).set_delay(0.1)
			_put(layer, c, {"el": "death_soul_sheet", "size": w * 1.4, "s0": 0.9, "s1": 1.1, "life": 0.85, "in": 0.12, "glow": 1.2, "drift": [0, -40], "seed": seed_}, at + 0.08)
			_put(layer, foot, {"el": "light_pillar", "tint": [1.0, 0.95, 0.8], "size": w * 1.05, "s0": 0.7, "s1": 1.1, "life": 0.7, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.1, "drift": [0, -26]}, at + 0.05)
			_put(layer, c, {"el": "kw_light_motes", "tint": [1.0, 0.95, 0.8], "particles": Drama.pieces(14), "size": 26.0, "speed": [20.0, 100.0], "gravity": [0.0, -160.0], "angle": 80.0, "life": 1.0}, at + 0.22)
	t.chain().tween_callback(ghost.queue_free)
	return true

static func break_up(layer, ghost, rect: Rect2, colour: Color, uid, side, force):
	if not is_instance_valid(layer) or not is_instance_valid(ghost):
		return
	var p = Pieces.new()
	p.texture = ghost.get("_shown_tex")
	if p.texture != null:
		var frame = ghost.tile_frame() if ghost.get("tile") else Rect2(Vector2.ZERO, rect.size)
		p.frame = frame
		p.source = ghost._cover_src(p.texture, frame, CardWidget.art_focus(str(ghost.info.get("art_file", "")), p.texture, frame.size.x / max(1.0, frame.size.y)))
	else:
		p.frame = Rect2(Vector2.ZERO, rect.size)
	p.colour = colour
	p.force = force
	p.up = -1.0 if side == 0 else 1.0
	p.split(int(uid) * 7919 + 13, 5 if Drama.full() else 3, 4 if Drama.full() else 2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = rect.size
	layer.add_child(p)
	p.global_position = rect.position
	var t = Drama.tween(p)
	t.tween_property(p, "k", 1.0, 0.72)
	t.tween_callback(p.queue_free)

# The dead unit's own picture in pieces: a jittered grid cut into triangles, thrown out from the middle, turning and
# falling, each with a bright broken edge. One draw call a piece, no viewport, no shader.
class Pieces extends Control:
	var texture = null
	var source = Rect2()     # the part of the picture the card showed
	var frame = Rect2()      # where on the card it showed it
	var colour = Color.WHITE
	var force = 1.0
	var up = -1.0
	var parts = []
	var k = 0.0:
		set(v):
			k = v
			queue_redraw()

	func split(seed_value: int, cols: int, rows: int):
		var rng = RandomNumberGenerator.new()
		rng.seed = seed_value
		var pts = []
		for y in range(rows + 1):
			for x in range(cols + 1):
				var p = Vector2(float(x) / cols, float(y) / rows)
				if x > 0 and x < cols:
					p.x += rng.randf_range(-0.36, 0.36) / cols
				if y > 0 and y < rows:
					p.y += rng.randf_range(-0.36, 0.36) / rows
				pts.append(p)
		for y in range(rows):
			for x in range(cols):
				var i = y * (cols + 1) + x
				var q = [pts[i], pts[i + 1], pts[i + cols + 2], pts[i + cols + 1]]
				var tris = [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if rng.randf() < 0.5 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
				for tri in tris:
					var mid = (tri[0] + tri[1] + tri[2]) / 3.0
					var way = (mid - Vector2(0.5, 0.5)) * Vector2(1.0, 0.8)
					way = way.normalized() * rng.randf_range(0.5, 1.0) if way.length() > 0.01 else Vector2(0, -1)
					parts.append({"uv": tri, "mid": mid, "v": way * rng.randf_range(90.0, 210.0), "spin": rng.randf_range(-5.0, 5.0), "late": rng.randf_range(0.0, 0.12)})

	func _draw():
		var tex_size = Vector2(texture.get_size()) if texture != null else Vector2.ONE
		for p in parts:
			var t = clamp((k - p["late"]) / (1.0 - p["late"]), 0.0, 1.0)
			var out = 1.0 - pow(1.0 - t, 2.2)
			var fall = 210.0 * t * t
			var at = frame.position + p["mid"] * frame.size + p["v"] * force * out + Vector2(0, fall)
			var fade = 1.0 - smoothstep(0.55, 1.0, t)
			var turn = p["spin"] * t
			var grow = 1.0 - 0.35 * t
			var poly = PackedVector2Array()
			var uvs = PackedVector2Array()
			for v in p["uv"]:
				poly.append(at + ((v - p["mid"]) * frame.size * grow).rotated(turn))
				uvs.append((source.position + v * source.size) / tex_size)
			var col = Color(colour.r, colour.g, colour.b, fade)
			if texture != null:
				draw_colored_polygon(poly, col, uvs, texture)
			else:
				draw_colored_polygon(poly, Color(col.r * 0.4, col.g * 0.4, col.b * 0.45, fade))
			poly.append(poly[0])
			draw_polyline(poly, Color(colour.lightened(0.6), 0.75 * fade), 1.4, true)
