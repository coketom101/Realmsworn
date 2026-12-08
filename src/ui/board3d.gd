extends Node
# Concept C of the light 3D board (prototype, 2026-12-08): real 3D cards over the 2D table. A transparent 3D view
# lies over the whole screen. Its camera looks straight down at the table, one unit = one layout pixel at the
# table's height, so a card resting on the table lands exactly where the 2D layout put it, and a card that rises
# grows towards you in true perspective. A lamp (DirectionalLight3D) lights the cards (sheen on tilting faces);
# their shadows are each card's outline cast along the lamp's direction onto the table (one mesh, one draw call:
# shadow maps cost far more on phones, and shadow_to_opacity drew nothing in the Compatibility renderer). Card faces are the game's own CardWidgets drawn once into textures: no 3D models, no new art.
# Used by tools/board3d_demo.gd; the game does not use it yet.

const CardWidget = preload("res://src/ui/card_widget.gd")

const FOV = 38.0
const THICK = 3.0   # card thickness in layout pixels

var view: SubViewport = null
var screen: TextureRect = null
var cam: Camera3D = null
var lamp: DirectionalLight3D = null
var layout_size = Vector2(1280, 800)
var cam_home = Vector3.ZERO
var faces = []   # the SubViewports that drew card faces (kept until the overlay goes)

# host: the Control to cover (main); px_size: the window's size in real pixels (the 3D view renders at it)
func setup(host: Control, px_size: Vector2i, msaa = true):
	layout_size = host.size
	view = SubViewport.new()
	view.size = px_size
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X if msaa else Viewport.MSAA_DISABLED   # phones: off (the faces are mipmapped)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	screen = TextureRect.new()
	screen.texture = view.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.z_index = 70
	host.add_child(screen)
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.82, 1.0)
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	view.add_child(env)
	cam = Camera3D.new()
	cam.fov = FOV
	var d = layout_size.y / (2.0 * tan(deg_to_rad(FOV) / 2.0))
	cam_home = Vector3(layout_size.x / 2.0, -layout_size.y / 2.0, d)
	cam.position = cam_home
	cam.far = d * 3.0
	cam.near = 10.0
	view.add_child(cam)
	lamp = DirectionalLight3D.new()
	lamp.light_energy = 0.55
	lamp.light_color = Color(1.0, 0.9, 0.75)
	view.add_child(lamp)
	lamp.look_at_from_position(Vector3.ZERO, LIGHT, Vector3.UP)
	# shadows: every card's outline cast along the lamp onto the table, drawn by a 2D layer just under the 3D view
	# (the table is the 2D board; a blended 3D shadow does not write alpha into a transparent view in the
	# Compatibility renderer, so it showed only over other cards)
	shadows = ShadowLayer.new()
	shadows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadows.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadows.z_index = 69
	host.add_child(shadows)
	return self

# the lamp hangs behind you and a little to the left: shadows fall away from you, up the table and to the right
const LIGHT = Vector3(0.38, 0.5, -1.0)
var shadows = null
var cards = []   # every card made, for the shadows

func _process(_delta):
	if shadows == null:
		return
	var l = LIGHT
	var polys = []
	for c in cards:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var size = c.get_meta("size")
		var h = max(0.0, c.global_position.z)
		var half = size / 2.0
		var pts = PackedVector2Array()
		for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var wp = c.global_transform * Vector3(k.x * half.x / c.scale.x * c.scale.x, k.y * half.y, 0.0)
			var z = max(0.0, wp.z)
			pts.append(Vector2(wp.x + l.x * z / -l.z, -(wp.y + l.y * z / -l.z)))
		polys.append([pts, 3.0 + h * 0.07, clamp(0.7 - h / 1100.0, 0.3, 0.7)])
	shadows.polys = polys
	shadows.queue_redraw()

class ShadowLayer extends Control:
	var polys = []
	func _draw():
		for p in polys:
			var pts: PackedVector2Array = p[0]
			var soft: float = p[1]
			var c = Vector2.ZERO
			for q in pts:
				c += q
			c /= pts.size()
			# a soft edge: the outline drawn a few times, growing, each pale
			for i in range(5):
				var g = soft * (1.0 - i / 4.0) - soft * 0.3
				var grown = PackedVector2Array()
				for q in pts:
					grown.append(q + (q - c).normalized() * g)
				draw_colored_polygon(grown, Color(0, 0, 0.02, p[2] / 4.0))

# A layout point at `height` above the table, in the 3D world.
static func at(p: Vector2, height = 0.0) -> Vector3:
	return Vector3(p.x, -p.y, height)

# Where a 3D point shows on screen, in layout pixels (for checks and tools).
func on_screen(v: Vector3) -> Vector2:
	var px = cam.unproject_position(v)
	return px * layout_size / Vector2(view.size)

# A card face drawn by the game's own CardWidget, `scale` times its layout size for sharpness.
func face(info: Dictionary, card_size: Vector2, scale = 2.0, compact = false) -> Texture2D:
	var sv = SubViewport.new()
	sv.size = Vector2i(card_size * scale)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var holder = Control.new()
	holder.scale = Vector2(scale, scale)
	sv.add_child(holder)
	var w = CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	w.setup(info, "", compact)
	holder.add_child(w)
	add_child(sv)
	faces.append(sv)
	# baked: once its picture has arrived the face stops redrawing (a card face costs nothing per frame after that)
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(sv):
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return sv.get_texture()

# A card: a thin dark-gold body with the face on top and a back below. Faces +Z (towards the camera) at rest.
func card(front: Texture2D, card_size: Vector2, back: Texture2D = null) -> Node3D:
	var n = Node3D.new()
	var body = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = Vector3(card_size.x - 4.0, card_size.y - 4.0, THICK)
	body.mesh = b
	var bm = StandardMaterial3D.new()
	bm.albedo_color = Color(0.22, 0.17, 0.09)
	bm.roughness = 0.5
	body.material_override = bm
	n.add_child(body)
	n.add_child(_face(front, card_size, THICK / 2.0 + 0.05, false))
	if back != null:
		n.add_child(_face(back, card_size, -THICK / 2.0 - 0.05, true))
	n.set_meta("size", card_size)
	view.add_child(n)
	cards.append(n)
	return n

func _face(tex, card_size, z, flip) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = card_size
	mi.mesh = q
	mi.position.z = z
	if flip:
		mi.rotation.y = PI
	var m = StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.roughness = 0.55
	m.metallic_specular = 0.3
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	return mi

# A painted effect (a 2D picture: a hit flash, a keyword burst, a spell splash) as a lit quad in the scene, at a
# layout point and a height, so painted effect layers sit in the same light and depth as the cards.
# additive: glows (light adds up); otherwise it is lit by the lamp like a card face.
func effect(tex: Texture2D, p: Vector2, size: Vector2, height = 40.0, additive = true) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m = StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at(p, height)
	view.add_child(mi)
	return mi

# A small camera kick (a hit landing): the camera, not the page, moves, so the 2D table stays put.
func kick(by: Vector2):
	cam.position = cam_home + Vector3(by.x, -by.y, 0.0)

func free_all():
	if is_instance_valid(screen):
		screen.queue_free()
	if is_instance_valid(shadows):
		shadows.queue_free()
	queue_free()
