extends RefCounted
# Light 3D battle board (prototype, 2026-12-08, Thomas: "show me some concepts and looks"). Settings > Display
# "Battle board" (board_style) picks one; "flat" is the 2D board as it always was and stays the default.
#   lit     concept B: the flat board under a hanging lamp. A warm pool of light, the far side and edges fall
#           into shade, every card throws a soft shadow away from the lamp (longer the further it is from it), and
#           the table floats over the sky with a little parallax (pointer on PC, the phone's tilt on phones).
#   tilted  concept A: the table seen through a perspective camera. The whole battle table (both rows, both
#           lanes, every animation on it) is drawn flat as before, then shown tilted away from you by one shader
#           pass over a copy of the screen (the same picture a 3D camera looking at a flat table would see). Taps
#           and clicks are mapped back through the same camera, so the board plays as before. The hand, the
#           side columns and every panel stay flat, like a hand held in front of the table.
#   tilted_lit  both.
#   table_3d    both, with real 3D cards (concept C, src/ui/board3d.gd): the hand always (upright, over the tilt),
#               and board units while an animation lifts them (landings, lunges, level-up flips); a unit you play
#               turns from upright to the table's angle as it flies.
# Concept C (3D cards in motion) is a separate look prototype: tools/board3d_demo.gd.
# Nothing here changes a rule or a layout: every unit, row and lane keeps its place in the flat layout.

const BattleFx = preload("res://src/ui/battle_fx.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const STYLES = ["flat", "lit", "tilted", "tilted_lit", "table_3d"]
const Board3D = preload("res://src/ui/board3d.gd")
static var style = "flat"      # settings "board_style" (main.apply_settings)

static func tilted() -> bool:
	return style == "tilted" or style == "tilted_lit" or style == "table_3d"

static func lit() -> bool:
	return style == "lit" or style == "tilted_lit" or style == "table_3d"

# Thomas's pick (2026-12-08: "i like the tilited and like way c is"): the tilted, lit table with real 3D cards
# (src/ui/board3d.gd mirror): the hand always, board units while an animation lifts them.
static func cards_3d() -> bool:
	return style == "table_3d"

# ---------- the camera: a homography from the flat table to the tilted one ----------
# How far the far edge of the table pulls in on each side, and how far it drops, as parts of the table's size.
# 0.11 / 0.03 is a camera about 30 degrees above the table's plane, astralab's table is flat, LoR's about 25-35.
const TILT_INSET = 0.075   # far edge in
const TILT_SPREAD = 0.035  # near edge out: its corners pass just under the side columns (the rows keep units clear of them)
const TILT_DROP = 0.02

# The 3x3 matrix (rows, 9 floats) taking the unit square (0,0) (1,0) (1,1) (0,1) to the quad q0..q3 (Heckbert).
static func square_to_quad(q: Array) -> Array:
	var x0 = q[0].x; var y0 = q[0].y
	var x1 = q[1].x; var y1 = q[1].y
	var x2 = q[2].x; var y2 = q[2].y
	var x3 = q[3].x; var y3 = q[3].y
	var dx3 = x0 - x1 + x2 - x3
	var dy3 = y0 - y1 + y2 - y3
	if is_zero_approx(dx3) and is_zero_approx(dy3):
		return [x1 - x0, x2 - x1, x0, y1 - y0, y2 - y1, y0, 0.0, 0.0, 1.0]
	var dx1 = x1 - x2; var dx2 = x3 - x2
	var dy1 = y1 - y2; var dy2 = y3 - y2
	var den = dx1 * dy2 - dx2 * dy1
	var g = (dx3 * dy2 - dx2 * dy3) / den
	var h = (dx1 * dy3 - dx3 * dy1) / den
	return [x1 - x0 + g * x1, x3 - x0 + h * x3, x0,
		y1 - y0 + g * y1, y3 - y0 + h * y3, y0,
		g, h, 1.0]

static func invert3(m: Array) -> Array:
	var a = m[0]; var b = m[1]; var c = m[2]
	var d = m[3]; var e = m[4]; var f = m[5]
	var g = m[6]; var h = m[7]; var i = m[8]
	var A = e * i - f * h; var B = -(d * i - f * g); var C = d * h - e * g
	var det = a * A + b * B + c * C
	if is_zero_approx(det):
		return [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	var k = 1.0 / det
	return [A * k, -(b * i - c * h) * k, (b * f - c * e) * k,
		B * k, (a * i - c * g) * k, -(a * f - c * d) * k,
		C * k, -(a * h - b * g) * k, (a * e - b * d) * k]

static func apply3(m: Array, p: Vector2) -> Vector2:
	var w = m[6] * p.x + m[7] * p.y + m[8]
	return Vector2((m[0] * p.x + m[1] * p.y + m[2]) / w, (m[3] * p.x + m[4] * p.y + m[5]) / w)

# Flat table (0..1 in the table's box) -> where it shows on screen (0..1 in the same box).
static func camera(inset = TILT_INSET, drop = TILT_DROP, spread = TILT_SPREAD) -> Array:
	return square_to_quad([Vector2(inset, drop), Vector2(1.0 - inset, drop), Vector2(1.0 + spread, 1), Vector2(-spread, 1)])

# Screen (0..1 in the table's box) -> the flat table under it. Outside 0..1 means the dark beyond the table.
static func uncamera(inset = TILT_INSET, drop = TILT_DROP, spread = TILT_SPREAD) -> Array:
	return invert3(camera(inset, drop, spread))

# A Basis for the shader's mat3 (GLSL matrices are column-major: Basis columns are its x, y and z).
static func to_basis(m: Array) -> Basis:
	return Basis(Vector3(m[0], m[3], m[6]), Vector3(m[1], m[4], m[7]), Vector3(m[2], m[5], m[8]))

# ---------- dressing the battle screen (main._refresh calls this after every redraw) ----------
static func dress(host):
	var tilt = _find(host, "BoardTilt")
	var copy = _find(host, "BoardTiltCopy")
	if not tilted() or host.screen != "combat" or not is_instance_valid(host.hand_holder):
		if tilt != null:
			tilt.queue_free()
			tilt.name = "BoardTiltOld"
		if copy != null:
			copy.queue_free()
			copy.name = "BoardTiltCopyOld"
		_lift_front(host, false)
	else:
		if tilt == null:
			tilt = Tilt.new()
			tilt.name = "BoardTilt"
			tilt.host = host
			host.add_child(tilt)
		# a fresh copy of the screen just before the tilt reads it: Godot copies the screen once per frame for
		# screen-reading shaders, so an effect drawn under the table that reads it too (the painted effects' ring of
		# bent air) would otherwise leave the tilt with a copy taken before the effects
		if copy == null:
			copy = BackBufferCopy.new()
			copy.name = "BoardTiltCopy"
			copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
			copy.z_index = Tilt.Z
			host.add_child(copy)
		host.move_child(copy, -1)
		host.move_child(tilt, -1)
		_lift_front(host, true)
		tilt.lamp_on = lit()
		# panels, the hand and the choice cards stay flat in front of the tilted table
		for c in host.screen_root.get_children():
			if c is Control and c.mouse_filter == Control.MOUSE_FILTER_IGNORE and c.get_child_count() > 0 and c != host.aim:
				c.z_index = max(c.z_index, Tilt.FRONT_Z)
		host.hand_holder.z_index = Tilt.FRONT_Z
	var lamp = _find(host, "BoardLamp")
	if not lit() or tilted() or host.screen != "combat" or not is_instance_valid(host.hand_holder):
		if lamp != null:
			lamp.queue_free()
			lamp.name = "BoardLampOld"
	else:
		if lamp == null:
			lamp = Lamp.new()
			lamp.name = "BoardLamp"
			lamp.host = host
			host.add_child(lamp)
		host.move_child(lamp, -1)
	var b3 = _find(host, "Board3D")
	if not cards_3d() or host.screen != "combat" or not host.is_inside_tree():
		if b3 != null:
			b3.free_all()
			b3.name = "Board3DOld"
	elif b3 == null:
		b3 = Board3D.new()
		b3.name = "Board3D"
		if UITheme.touch:
			# phones: the 3D view at 70% of the screen's pixels and smaller card faces (their screens are dense
			# enough that the cards stay sharp, and it saves fill and video memory)
			b3.view_res = PHONE_VIEW_RES
			b3.face_scale = PHONE_FACE_SCALE
		host.add_child(b3)
		b3.setup(host, host.get_viewport().size, not UITheme.touch, 13)
		b3.mirror(host)
	if lit() and host.screen == "combat":
		for uid in host.unit_widgets:
			_add_shadow(host.unit_widgets[uid], 0.0)
		for w in host.hand_widgets:
			_add_shadow(w, 0.6)

# Layers that sit over the battle (the VS intro, the gear menu, the result veil, the cheerleader, the pet) stay
# flat in front of the tilted table: anything from z 40 up to the tilt is moved in front of it while the table is
# tilted (and back after). The aim layer stays under it: its arrows point at the tilted cards.
static func _lift_front(host, on):
	var all = host.get_children()
	if is_instance_valid(host.screen_root):
		all.append_array(host.screen_root.get_children())
	for c in all:
		if not (c is CanvasItem) or c == host.aim or str(c.name).begins_with("BoardTilt") or str(c.name).begins_with("Board3D"):
			continue
		if on and c.z_index >= 40 and c.z_index < Tilt.FRONT_Z and not c.has_meta("tilt_z"):
			c.set_meta("tilt_z", c.z_index)
			c.z_index = Tilt.FRONT_Z
		elif not on and c.has_meta("tilt_z"):
			c.z_index = c.get_meta("tilt_z")
			c.remove_meta("tilt_z")

const PHONE_VIEW_RES = 0.7
const PHONE_FACE_SCALE = 1.5

static func _find(host, n) -> Variant:
	for c in host.get_children():
		if c.name == n:
			return c
	return null

static func _add_shadow(w, height):
	if not is_instance_valid(w) or w.has_node("LampShadow"):
		return
	var s = LampShadow.new()
	s.name = "LampShadow"
	s.height = height
	s.show_behind_parent = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.add_child(s)

# Where the lamp hangs, in the host's coordinates: over the middle of the table, a little towards you.
static var lamp_at = Vector2(640, 380)

# The table's box on screen: from the top of the table column to the top of your hand.
static func table_rect(host) -> Rect2:
	var h = host.hand_holder
	if not is_instance_valid(h) or not h.is_inside_tree():
		return Rect2()
	var table = h.get_parent()
	var r = table.get_global_rect()
	r.size.y = h.get_global_rect().position.y - r.position.y
	return r

# ---------- input through the camera ----------
# A pointer on the tilted table is moved to the flat table spot under it, so every button, drag and drop on the
# board works as before. Called first thing in main._input; true when the event was replaced (or swallowed).
static func remap_input(host, event) -> bool:
	if not tilted() or host.screen != "combat" or event.has_meta("board_depth"):
		return false
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	var tilt = _find(host, "BoardTilt")
	if tilt == null or tilt.region.size.x <= 0.0 or not host.is_inside_tree():
		return false
	var p = event.position
	if not tilt.region.has_point(p):
		return false
	var flat = flat_point(tilt.region, p)
	var copy = event.duplicate()
	copy.set_meta("board_depth", true)
	if flat == null:
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			host.get_viewport().set_input_as_handled()   # a tap on the dark beyond the table does nothing
			return true
		flat = Vector2(-4000, -4000)   # hovering the dark: nothing under the pointer
	copy.position = flat
	if copy is InputEventMouse:
		copy.global_position = flat
	host.get_viewport().set_input_as_handled()
	host.get_viewport().push_input(copy, true)
	return true

# The flat-table point under screen point p (null on the dark beyond the table).
static func flat_point(region: Rect2, p: Vector2) -> Variant:
	var uv = (p - region.position) / region.size
	var src = apply3(uncamera(), uv)
	if src.x < 0.0 or src.x > 1.0 or src.y < 0.0 or src.y > 1.0:
		return null
	return region.position + src * region.size

# Where a flat-table point shows on screen (for things drawn flat that must sit over the tilted board).
static func screen_point(region: Rect2, p: Vector2) -> Vector2:
	var uv = (p - region.position) / region.size
	return region.position + apply3(camera(), uv) * region.size

# Where a flat-table point shows once the tilt pass has drawn it: through the camera on the table, eased back to
# the plain screen near its sides, its far edge and through the band below it, as the pass does (BAND, Tilt.BELOW).
# The upright 3D hand (Board3D) puts cards it draws over the tilt here, so they meet the tilted table where it shows.
const BAND = 0.05
static func shown_point(region: Rect2, p: Vector2) -> Vector2:
	if region.size.x <= 0.0 or region.size.y <= 0.0:
		return p
	var uv = (p - region.position) / region.size
	var ws = 1.0 - smoothstep(0.0, BAND, min(uv.x, 1.0 - uv.x))
	var wt = 1.0 - smoothstep(0.0, BAND * 0.5, uv.y)
	var wb = smoothstep(1.0, 1.0 + Tilt.BELOW, uv.y)
	var w = clamp(max(max(ws, wt), wb), 0.0, 1.0)
	return (region.position + apply3(camera(), uv) * region.size).lerp(p, w)

# ---------- concept A: the tilt pass ----------
class Tilt extends ColorRect:
	var BD = load("res://src/ui/board_depth.gd")
	const FRONT_Z = 60   # drawn after the tilt (the old screen of a redraw sits at 30, the tilt at 50)
	const Z = 50
	const BELOW = 0.12   # the pass reaches this far below the table (its box heights): the band where it eases out
	var host = null
	var region = Rect2()
	var lamp_on = false:
		set(v):
			lamp_on = v
			if material != null:
				material.set_shader_parameter("lamp", 1.0 if v else 0.0)

	const SHADER = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec4 rect_uv = vec4(0.0, 0.0, 1.0, 1.0);   // the table's box in SCREEN_UV: origin, size
uniform mat3 uncam;                                // screen (0..1 in the box) -> flat table (0..1)
uniform float lamp = 0.0;
uniform vec2 box_px = vec2(800.0, 500.0);
uniform vec2 band = vec2(0.05, 0.12);              // x: the sides' and far edge's blend (box widths), y: below (BAND, BELOW)
uniform vec4 fog_colour : source_color = vec4(0.015, 0.025, 0.07, 1.0);
uniform vec4 lamp_colour : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform vec4 rim_colour : source_color = vec4(0.95, 0.78, 0.42, 1.0);

void fragment() {
	// this pixel in the table's box (0..1; the pass also covers a band below the table, where y > 1)
	vec2 uv = (SCREEN_UV - rect_uv.xy) / rect_uv.zw;
	vec3 s = uncam * vec3(uv, 1.0);
	vec2 src = s.xy / s.z;
	vec2 m = min(src, 1.0 - src);
	float inside = step(0.0, min(m.x, m.y));
	// towards the box's sides and far edge, and through the band below it, where the pixel is read from slides
	// back to the plain screen: a card or a burst crossing the table's edge goes on without a jump
	float ws = 1.0 - smoothstep(0.0, band.x, min(uv.x, 1.0 - uv.x));
	float wt = 1.0 - smoothstep(0.0, band.x * 0.5, uv.y);
	float wb = smoothstep(1.0, 1.0 + band.y, uv.y);
	float w = clamp(max(max(ws, wt), wb), 0.0, 1.0);
	vec2 at = mix(rect_uv.xy + src * rect_uv.zw, SCREEN_UV, w);
	vec3 c = texture(screen_tex, at).rgb;
	float far = 1.0 - clamp(src.y, 0.0, 1.0);            // 0 at your edge, 1 at the far edge
	// the far side recedes into the night, a little darker and bluer
	vec3 col = mix(c, c * 0.62 + fog_colour.rgb * 0.5, far * far * 0.75 * inside);
	if (lamp > 0.5) {
		float d = length((src - vec2(0.5, 0.62)) * vec2(1.0, 1.5));
		float pool = 1.0 - smoothstep(0.08, 0.75, d);
		col = col * mix(0.72, 1.0, pool) + c * lamp_colour.rgb * pool * 0.22 * inside;
	}
	// a thin lit rim along the table's edges, and a soft shadow just outside them
	float edge = min(m.x * box_px.x, m.y * box_px.y);
	col += rim_colour.rgb * inside * (1.0 - smoothstep(0.0, 2.5, edge)) * 0.45 * (1.0 - w);
	// beyond the table: the night (it hides the flat table's edges), with the table's own soft shadow along its
	// edge; it thins out where the plain screen takes over
	float out_d = -min(m.x, m.y);
	vec3 beyond = mix(vec3(0.012, 0.018, 0.05), c * 0.3, smoothstep(0.0, 0.08, out_d));
	beyond *= smoothstep(0.0, 0.025, out_d) * 0.6 + 0.4;
	beyond = mix(beyond, c, w);
	COLOR = vec4(mix(beyond, col, inside), 1.0);
}
"""

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = Z
		var sh = Shader.new()
		sh.code = SHADER
		material = ShaderMaterial.new()
		material.shader = sh
		material.set_shader_parameter("uncam", BD.to_basis(BD.uncamera()))

	func _process(_delta):
		if host == null or not is_instance_valid(host) or host.screen != "combat":
			visible = false
			return
		var r = BD.table_rect(host)
		if r.size.x <= 0.0:
			visible = false
			return
		visible = true
		BD._lift_front(host, true)   # layers opened since the last redraw (the gear menu, the VS intro)
		region = r
		var parent_origin = host.get_global_rect().position
		position = r.position - parent_origin
		size = r.size + Vector2(0.0, r.size.y * BELOW)
		var vs = get_viewport().get_visible_rect().size
		material.set_shader_parameter("rect_uv", Vector4(r.position.x / vs.x, r.position.y / vs.y, r.size.x / vs.x, r.size.y / vs.y))
		material.set_shader_parameter("box_px", r.size)

# ---------- concept B: the lamp ----------
# Two cheap passes over the table (no copy of the screen): one darkens away from the lamp, one adds its warm light.
class Lamp extends Control:
	var BD = load("res://src/ui/board_depth.gd")
	var host = null
	var shade = null
	var glow = null
	var _t = 0.0
	var _tilt_seen = Vector2.ZERO

	const SHADE = """
shader_type canvas_item;
render_mode blend_mul, unshaded;
uniform vec2 lamp_uv = vec2(0.5, 0.6);
void fragment() {
	float d = length((UV - lamp_uv) * vec2(1.0, 1.35));
	float l = mix(0.5, 1.0, 1.0 - smoothstep(0.1, 0.8, d));
	l *= mix(0.72, 1.0, smoothstep(0.0, 0.4, UV.y));   // the far edge in shade
	COLOR = vec4(vec3(l), 1.0);
}
"""
	const GLOW = """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform vec2 lamp_uv = vec2(0.5, 0.6);
uniform vec4 colour : source_color = vec4(1.0, 0.82, 0.55, 1.0);
uniform float flicker = 1.0;
void fragment() {
	float d = length((UV - lamp_uv) * vec2(1.0, 1.6));
	float p = 1.0 - smoothstep(0.0, 0.55, d);
	COLOR = vec4(colour.rgb * p * p * 0.17 * flicker, 1.0);
}
"""

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 14   # over the table and its cards, under the animations (15) and panels
		shade = _layer(SHADE)
		glow = _layer(GLOW)

	func _layer(code) -> ColorRect:
		var r = ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		var sh = Shader.new()
		sh.code = code
		r.material = ShaderMaterial.new()
		r.material.shader = sh
		add_child(r)
		return r

	func _process(delta):
		if host == null or not is_instance_valid(host) or host.screen != "combat":
			visible = false
			return
		var r = BD.table_rect(host)
		if r.size.x <= 0.0:
			visible = false
			return
		visible = true
		position = r.position - host.get_global_rect().position
		size = r.size
		BD.lamp_at = r.position + r.size * Vector2(0.5, 0.6)
		_t += delta
		glow.material.set_shader_parameter("flicker", 1.0 + 0.04 * sin(_t * 2.3) + 0.02 * sin(_t * 7.1))
		_parallax(host, delta)

	# The table floats a few pixels over the sky: it leans with the pointer (or the phone's tilt), the sky
	# leans the other way. Moved with BattleFx.shift_page, so it adds up with the slide-in and the shake.
	func _parallax(h, delta):
		if h.effects_level() == "off":
			return
		var want = Vector2.ZERO
		var acc = Input.get_accelerometer()
		if acc != Vector3.ZERO:
			want = Vector2(clamp(acc.x / 4.0, -1.0, 1.0), clamp(-acc.y / 9.8 + 0.6, -1.0, 1.0))
		else:
			var vs = get_viewport().get_visible_rect().size
			want = (get_viewport().get_mouse_position() / vs - Vector2(0.5, 0.5)) * 2.0
			want = want.clamp(Vector2(-1, -1), Vector2(1, 1))
		_tilt_seen = _tilt_seen.lerp(want, clamp(delta * 4.0, 0.0, 1.0))
		BattleFx.shift_page(h.screen_root, "parallax", (_tilt_seen * Vector2(-4.0, -2.5)).round())
		if h.background != null and h.background is Control:
			h.background.pivot_offset = h.background.size / 2.0
			h.background.scale = Vector2(1.04, 1.04)
			BattleFx.shift_page(h.background, "parallax", (_tilt_seen * Vector2(10.0, 6.0)).round())

# A soft shadow behind a card, thrown away from the lamp: longer and paler the further the card is from it, and
# for raised cards (your hand).
class LampShadow extends Control:
	var BD = load("res://src/ui/board_depth.gd")
	var height = 0.0
	var _box = null
	var _seen = Vector2.INF

	func _ready():
		set_process(true)

	func _process(_delta):
		var c = get_global_rect().get_center()
		if c.distance_squared_to(_seen) > 4.0:
			_seen = c
			queue_redraw()

	func _draw():
		var c = get_global_rect().get_center()
		var away = (c - BD.lamp_at) / 380.0
		var off = Vector2(away.x * 22.0, 8.0 + max(-0.3, away.y) * 16.0) * (1.0 + height * 1.8)
		var spread = 5.0 + 8.0 * away.length() + 10.0 * height
		var alpha = 0.85 - 0.25 * min(1.0, away.length()) - 0.25 * height
		if _box == null:
			_box = StyleBoxFlat.new()
		var base = Rect2(Vector2.ZERO, size).grow(-2)
		for i in range(5):
			var g = spread * (1.0 - i / 5.0)
			var r = base.grow(g)
			r.position += off
			_box.bg_color = Color(0, 0, 0.02, alpha / 5.0)
			_box.set_corner_radius_all(int(8 + g))
			draw_style_box(_box, r)
