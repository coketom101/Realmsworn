extends Control
# Living battlefields on the table (src/engine/battlefield.gd; 2026-12-22): the lanes' ground, burning, frozen or
# flooded, painted under the cards from the middle of the table outwards, and what each lane does.
# Two of these are built with a battle that has a field: "BattlefieldGround" right over the table's glass
# (battle_table.gd) with the paintings, and "BattlefieldMarks" over the lanes with the words: an open lane names its
# ground and what it does, a lane with a fight in it shows a small round mark between the two cards. Neither takes
# input: hovering, tapping and dropping are the lane columns' (battle_board.gd).
# Cheap on purpose: three textured meshes and a small wavering shader over the lanes, never the whole screen; still
# pictures with Reduce motion or lighter effects.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const GROUND_SHADER = preload("res://src/ui/ground.gdshader")

const COLOURS = {"": Color("#9aa7c8"), "fire": Color("#ff9448"), "ice": Color("#a8e4ff"), "flood": Color("#4fb4ff")}
const LOOK = {"fire": {"warp": 0.0035, "pace": 0.9, "glow": 0.4}, "flood": {"warp": 0.007, "pace": 0.8, "glow": 0.6}}
# What a lane does as its ground comes alive (painted elements, src/ui/vfx/painted_fx.gd), and the sound of it.
const ARRIVE = {
	"fire": {"el": "fire_pillar", "tint": [1.0, 0.72, 0.4], "size": 210.0, "s0": 0.7, "s1": 1.1, "life": 0.7, "glow": 1.1},
	"ice": {"el": "frost_burst", "tint": [0.75, 0.92, 1.0], "size": 230.0, "s0": 0.35, "s1": 1.15, "life": 0.7, "glow": 1.0},
	"flood": {"el": "water_crown", "tint": [0.55, 0.82, 1.0], "size": 220.0, "s0": 0.4, "s1": 1.15, "life": 0.75, "glow": 1.0}}
const SOUNDS = {"fire": "kw_whoosh", "ice": "kw_frost", "flood": "kw_drain", "": "cloth"}
const CHANGE_AT = 0.55       # after a new round's banner has come up
const CHANGE_GAP = 0.14      # one lane after another
const BURN_AFTER = 0.22      # the fire bites once the blows are over
const PAINT = 0.8      # how solid the painting is in the middle of its lane
const FADE = 0.12      # the share of a lane over which it fades into the table at its sides

var game = null
var parts = {}         # main.table_parts
var marks = false      # the words layer, not the paintings
var fights = [0, 0, 0] # pairs standing in each lane
var card_w = [0.0, 0.0, 0.0]   # how wide the cards in each lane are
var folded = false     # a phone's thin lanes (main.lanes_folded)
var patches = []

func setup(for_game, table_parts: Dictionary, as_marks: bool, pairs: Array, moving: bool, is_folded = false):
	game = for_game
	parts = table_parts
	marks = as_marks
	folded = is_folded
	name = "BattlefieldMarks" if marks else "BattlefieldGround"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for p in pairs:
		fights[clampi(int(p.get("lane", 0)), 0, 2)] += 1
	if not marks:
		var lanes = game.field["lanes"]
		for lane in range(Battlefield.LANES):
			var patch = Patch.new()
			patch.name = "Lane%d" % lane
			patch.dress(lanes, lane, moving)
			add_child(patch)
			patches.append(patch)
	for key in ["foe_lane", "my_lane"]:
		if is_instance_valid(parts.get(key)):
			parts[key].item_rect_changed.connect(_again)
	return self

func _again():
	queue_redraw()
	for p in patches:
		p.queue_redraw()

func _part(key) -> Rect2:
	var c = parts.get(key)
	if not is_instance_valid(c) or not c.is_inside_tree() or not is_inside_tree() or c.size.x <= 0:
		return Rect2()
	return Rect2(get_global_transform().affine_inverse() * c.get_global_rect().position, c.size)

# One lane of the table, both sides of the centre line.
func lane_rect(lane: int) -> Rect2:
	var a = _part("foe_lane")
	var b = _part("my_lane")
	if a.size.x <= 0 or b.size.x <= 0:
		return Rect2()
	var w = a.size.x / Battlefield.LANES
	return Rect2(a.position.x + w * lane, a.position.y, w, b.end.y - a.position.y)

func global_lane(lane: int) -> Rect2:
	var r = lane_rect(lane)
	return Rect2(get_global_transform() * r.position, r.size)

# What a lane says when you point at it.
static func detail(g, lane: int) -> String:
	var kind = g.field["lanes"][lane]
	var next = Battlefield.next_ground(g)[lane]
	return "%s lane: %s\n%s\nNext round: %s." % [Battlefield.PLACES[lane].capitalize(), Battlefield.NAMES[kind], Battlefield.TEXTS[kind], Battlefield.NAMES[next].to_lower()] \
		+ ("\nA fight here this round breaks the ice and floods it instead." if kind == "ice" and next != "flood" else "")

func _draw():
	if game == null or game.field.is_empty():
		return
	if not marks:
		for lane in [1, 2]:   # where the lanes part
			var r = lane_rect(lane)
			if r.size.x > 0:
				var c = Color(1.0, 0.9, 0.7, 0.3)
				draw_polyline_colors(PackedVector2Array([r.position + Vector2(0, 4), Vector2(r.position.x, r.get_center().y), Vector2(r.position.x, r.end.y - 4)]),
					PackedColorArray([Color(c, 0.0), c, Color(c, 0.0)]), 1.5)
		return
	var next = Battlefield.next_ground(game)
	for lane in range(Battlefield.LANES):
		var r = lane_rect(lane)
		if r.size.x <= 0:
			continue
		if fights[lane] > 0:
			# one fight: on its card's edge beside the middle (a champion's crown stands there); two: between them,
			# clear of the round's label at the left end of a narrow table
			var x = r.get_center().x + (card_w[lane] * 0.24 if fights[lane] == 1 else (7.0 if lane == 0 and r.size.x < 230.0 else 0.0))
			_badge(Vector2(x, r.get_center().y), game.field["lanes"][lane])
		else:
			_plate(r, game.field["lanes"][lane], next[lane])

# Between the two cards of a fight: what they fight on.
func _badge(at: Vector2, kind: String):
	if kind == "":
		return
	var r = 11.0 if UITheme.upright else 12.5
	draw_circle(at, r + 1.5, Color(0.01, 0.015, 0.04, 0.95), true, -1, true)
	draw_arc(at, r, 0, TAU, 28, COLOURS[kind], 1.8, true)
	Art.draw_icon(self, kind, at, r * 0.62)

# An open lane, on the enemy's half: its ground and what that does, then what comes next round.
func _plate(r: Rect2, kind: String, next: String):
	var lines = []
	var big = UITheme.fs(15)
	var small = UITheme.fs(12)
	if kind != "":
		lines.append([Battlefield.NAMES[kind].to_upper(), big, COLOURS[kind].lightened(0.25), kind])
		lines.append([Battlefield.SHORT[kind], small, Color("#fff3dc"), ""])
	if next != kind and (not folded or kind == ""):
		lines.append(["Next round: %s" % Battlefield.NAMES[next].to_lower(), small, COLOURS[next].lightened(0.2), next])
	if lines.is_empty():
		return
	var room = r.size.x - 16.0
	var h = 12.0
	var widest = 0.0
	for l in lines:
		var f = UITheme.ui_font(700 if l[1] == big else 600, 2 if l[1] == big else 0)
		var icon = l[1] * 1.35 if l[3] != "" else 0.0
		var w = f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x
		while w + icon > room - 16.0 and l[1] > 9:
			l[1] -= 1
			w = f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x
		l.append_array([f, w, icon])
		widest = max(widest, w + icon)
		h += l[1] + 5.0
	var half = r.size.y / 2.0
	var box = Rect2(r.get_center().x - widest / 2.0 - 12.0, r.position.y + (-4.0 if folded else max(0.0, (half - h) / 2.0)), widest + 24.0, h)
	draw_style_box(UITheme.box(Color(0.012, 0.018, 0.045, 0.74), Color(COLOURS[kind if kind != "" else next], 0.45), 1, 10), box)
	var y = box.position.y + 6.0
	for l in lines:
		var x = r.get_center().x - (l[5] + l[6]) / 2.0
		if l[6] > 0.0:
			Art.draw_icon(self, l[3], Vector2(x + l[1] * 0.5, y + l[1] * 0.55), l[1] * 0.5)
		draw_string(l[4], Vector2(x + l[6], y + l[1] * 0.92), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1], l[2])
		y += l[1] + 5.0

# The change of a lane's ground (BattleFx step "ground"): the new painting comes up while the old one sinks away.
func change(lane: int, was: String, at: float, tween_of: Callable):
	if lane >= patches.size():
		return
	var now = patches[lane]
	if was != "":
		var lanes = ["", "", ""]
		lanes[lane] = was
		var old = Patch.new()
		old.dress(lanes, lane, false)
		add_child(old)
		var t = tween_of.call(old)
		t.tween_interval(at)
		t.tween_property(old, "modulate:a", 0.0, 0.5)
		t.tween_callback(old.queue_free)
	now.modulate.a = 0.0
	var up = tween_of.call(now)
	up.tween_interval(at)
	up.tween_property(now, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)


# ---------- the stop preview ----------
# What waits on a stop with living ground: its name, how it moves, its first rounds as little lanes, and what each
# ground does.
static func section(id: String) -> VBoxContainer:
	var b = Battlefield.find(id)
	var v = VBoxContainer.new()
	v.name = "GroundSection"
	v.add_theme_constant_override("separation", 5)
	var cap = Label.new()
	cap.name = "GroundCaption"
	cap.text = "LIVING BATTLEFIELD: " + str(b["name"]).to_upper()
	UITheme.caption(cap)
	cap.add_theme_color_override("font_color", COLOURS["fire"].lightened(0.2))
	v.add_child(cap)
	_words(v, str(b["text"]))
	v.add_child(Forecast.new().setup(id))
	for kind in Battlefield.kinds(id):
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(Icon.new().setup(kind))
		_words(row, "%s: %s" % [Battlefield.NAMES[kind], Battlefield.TEXTS[kind]])
	return v

static func _words(box, text: String):
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", UITheme.fs(14))
	l.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(l)

class Icon:
	extends Control
	var kind = ""

	func setup(of_kind: String) -> Control:
		kind = of_kind
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _draw():
		Art.draw_icon(self, kind, Vector2(11, 12), 9.0)

# The first rounds, each a small table of three lanes.
class Forecast:
	extends Control
	const ROUNDS = 5
	var rows = []

	func setup(id: String) -> Control:
		name = "GroundForecast"
		var field = Battlefield.config(id)
		field["cracked"] = [0, 0, 0]
		for n in range(1, ROUNDS + 1):
			rows.append(Battlefield.ground_at(field, n))
		custom_minimum_size = Vector2(ROUNDS * 46.0, 58.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _draw():
		var gap = 7.0
		var w = min(86.0, (size.x - gap * (ROUNDS - 1)) / ROUNDS)
		var f = UITheme.ui_font(600, 0)
		for n in range(rows.size()):
			var x = n * (w + gap)
			draw_string(f, Vector2(x, 12), "Round %d" % (n + 1) if w >= 56.0 else "R%d" % (n + 1), HORIZONTAL_ALIGNMENT_CENTER, w, 12, UITheme.DIM)
			for lane in range(3):
				var kind = rows[n][lane]
				var cell = Rect2(x + lane * w / 3.0 + 1.0, 18.0, w / 3.0 - 2.0, 36.0)
				var c = COLOURS[kind]
				draw_style_box(UITheme.box(Color(c, 0.3 if kind != "" else 0.07), Color(c, 0.75 if kind != "" else 0.25), 1, 4), cell)
				if kind != "":
					Art.draw_icon(self, kind, cell.get_center(), min(8.0, cell.size.x * 0.36))


# ---------- the battle's animation plan (BattleFx.plan / play) ----------
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var blows = 0.0
	for st in out:
		if st["anim"] in ["hit", "nexus_hit", "clash"]:
			blows = max(blows, float(st["at"]))
	var n = 0
	for e in events:
		match str(e.get("t", "")):
			"ground":
				more.append({"anim": "ground", "at": CHANGE_AT + CHANGE_GAP * n, "lane": int(e["lane"]), "kind": str(e["kind"]), "was": str(e["was"]), "full": full})
				n += 1
			"ground_burn":
				more.append({"anim": "ground_burn", "at": blows + BURN_AFTER, "uid": e["uid"], "full": full})
			"ground_crack":
				more.append({"anim": "ground_crack", "at": blows + 0.05, "lane": int(e["lane"]), "full": full})
	return out + more

static func play(layer: Control, s: Dictionary, view, spot, tween_of: Callable):
	var at = float(s["at"])
	match s["anim"]:
		"ground":
			if not is_instance_valid(view):
				return
			view.change(int(s["lane"]), str(s["was"]), at, tween_of)
			if s["full"] and ARRIVE.has(s["kind"]):
				var r = view.global_lane(int(s["lane"]))
				var look = ARRIVE[s["kind"]].duplicate()
				look["size"] = min(float(look["size"]), r.size.y * 0.95)
				Painted.put(layer, r.get_center(), look, at)
		"ground_burn":
			if spot != null:
				Painted.put(layer, spot, {"el": "flame_wisp", "tint": [1.0, 0.7, 0.38], "size": 120.0, "s0": 0.5, "s1": 1.1, "life": 0.55, "glow": 1.2}, at)
		"ground_crack":
			if is_instance_valid(view) and s["full"]:
				var r = view.global_lane(int(s["lane"]))
				Painted.put(layer, r.get_center(), {"el": "shatter_ice", "tint": [0.8, 0.95, 1.0], "size": min(230.0, r.size.y), "s0": 0.5, "s1": 1.15, "life": 0.6, "glow": 1.0}, at)

# The sound of a step, for Juice.sound_times.
static func sound_of(st) -> String:
	match st["anim"]:
		"ground":
			return SOUNDS[st["kind"]]
		"ground_burn":
			return "kw_whoosh"
		"ground_crack":
			return "kw_glass"
	return ""


# Drawing the inner classes share (they can't call the script's own static functions).
class Art:
	static func texture_of(kind: String) -> Texture2D:
		return load("res://assets/battlefields/%s.webp" % kind) if kind != "" else null

	# A flame, a snowflake or waves, r from the middle to the edge.
	static func draw_icon(on: CanvasItem, kind: String, at: Vector2, r: float, colour = null):
		var c = COLOURS.get(kind, COLOURS[""]) if colour == null else colour
		match kind:
			"fire":
				var outer = PackedVector2Array()
				for p in [[0.05, -1.05], [0.42, -0.45], [0.7, 0.1], [0.62, 0.62], [0.3, 0.95], [-0.3, 0.95], [-0.64, 0.6], [-0.66, 0.05], [-0.38, -0.3], [-0.2, 0.0]]:
					outer.append(at + Vector2(p[0], p[1]) * r)
				on.draw_colored_polygon(outer, c)
				var inner = PackedVector2Array()
				for p in [[0.05, -0.15], [0.34, 0.35], [0.2, 0.8], [-0.2, 0.8], [-0.32, 0.4]]:
					inner.append(at + Vector2(p[0], p[1]) * r)
				on.draw_colored_polygon(inner, Color("#ffe6a0"))
			"ice":
				for i in range(3):
					var d = Vector2.UP.rotated(i * PI / 3.0) * r
					on.draw_line(at - d, at + d, c, max(1.2, r * 0.2), true)
					for s in [-1.0, 1.0]:
						for turn in [-0.7, 0.7]:
							on.draw_line(at + d * s * 0.55, at + d * s * 0.55 + (d * s).rotated(turn) * 0.38, c, max(1.0, r * 0.15), true)
			"flood":
				for row in range(3):
					var pts = PackedVector2Array()
					for i in range(13):
						var t = i / 12.0
						pts.append(at + Vector2((t * 2.0 - 1.0) * r, (row - 1) * r * 0.62 + sin(t * TAU * 1.5 + row) * r * 0.2))
					on.draw_polyline(pts, c.lightened(0.25) if row == 0 else c, max(1.3, r * 0.22), true)
			_:
				on.draw_line(at - Vector2(r * 0.7, 0), at + Vector2(r * 0.7, 0), c, max(1.2, r * 0.2), true)


# One lane's painting: a mesh that fades out at the table's ends and towards a lane with other ground.
class Patch:
	extends Control
	var kind = ""
	var tex = null
	var join = [false, false]   # the lane to the left / right has the same ground: no fade between them
	var lane_no = 0

	func dress(lanes: Array, lane: int, moving: bool):
		kind = lanes[lane]
		lane_no = lane
		tex = Art.texture_of(kind)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		join = [lane > 0 and lanes[lane - 1] == kind, lane < lanes.size() - 1 and lanes[lane + 1] == kind]
		if moving and LOOK.has(kind):
			material = ShaderMaterial.new()
			material.shader = GROUND_SHADER
			for key in LOOK[kind]:
				material.set_shader_parameter(key, LOOK[kind][key])

	func _draw():
		if tex == null:
			return
		# where the lane is is asked here, when the whole page has its layout: placing this control when only the lane
		# had moved left the paintings below the table on an upright phone
		var r = get_parent().lane_rect(lane_no)
		if r.size.x <= 0:
			return
		# columns and rows of the mesh: close enough together for the shader's waves, with the fades between them
		var xs = [0.0, FADE, 0.24, 0.36, 0.5, 0.64, 0.76, 1.0 - FADE, 1.0]
		var ys = [0.0, 0.2, 0.35, 0.5, 0.65, 0.8, 1.0]
		# the picture is square: show a window of it in the lane's own shape, another one in each lane
		var tall = min(1.0, r.size.y / r.size.x)
		var wide = min(1.0, r.size.x / r.size.y)
		var from = Vector2((1.0 - wide) * lane_no / 2.0, (1.0 - tall) * [0.3, 1.0, 0.0][lane_no])
		var flip = lane_no == 1   # side by side the same picture mirrors, so lanes that join have no seam
		var pts = PackedVector2Array()
		var cols = PackedColorArray()
		var uvs = PackedVector2Array()
		var idx = PackedInt32Array()
		if join[0] or join[1]:
			from.y = (1.0 - tall) * 0.6
		for j in range(ys.size()):
			for i in range(xs.size()):
				var a = 0.12 if j == 0 or j == ys.size() - 1 else 1.0
				if (i == 0 and not join[0]) or (i == xs.size() - 1 and not join[1]):
					a = 0.0
				pts.append(r.position + Vector2(xs[i], ys[j]) * r.size)
				cols.append(Color(1, 1, 1, PAINT * a))
				uvs.append(from + Vector2((1.0 - xs[i] if flip else xs[i]) * wide, ys[j] * tall))
				if i < xs.size() - 1 and j < ys.size() - 1:
					var n = j * xs.size() + i
					var under = n + xs.size()
					idx.append_array([n, n + 1, under, n + 1, under + 1, under])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
