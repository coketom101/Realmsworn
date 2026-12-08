extends Node
# Concept C of the light 3D board (prototype, 2026-12-08): real 3D cards over the 2D table. A transparent 3D view
# lies over the whole screen. Its camera looks straight down at the table, one unit = one layout pixel at the
# table's height, so a card resting on the table lands exactly where the 2D layout put it, and a card that rises
# grows towards you in true perspective. A lamp (DirectionalLight3D) lights the cards (sheen on tilting faces);
# their shadows are each card's outline cast along the lamp's direction onto the table (one mesh, one draw call:
# shadow maps cost far more on phones, and shadow_to_opacity drew nothing in the Compatibility renderer). Card faces are the game's own CardWidgets drawn once into textures: no 3D models, no new art.
# Battles use it for Settings > Display "Battle board": Tilted 3D table (mirror() below); tools/board3d_demo.gd is the
# scripted concept clip.

const CardWidget = preload("res://src/ui/card_widget.gd")
const HandPeek = preload("res://src/ui/hand_peek.gd")
const CardWeight = preload("res://src/ui/card_weight.gd")

const FOV = 38.0
const THICK = 3.0   # card thickness in layout pixels

var view: SubViewport = null
var screen: TextureRect = null
var cam: Camera3D = null
var lamp: DirectionalLight3D = null
var layout_size = Vector2(1280, 800)
var cam_home = Vector3.ZERO
var view_res = 1.0     # the 3D view's resolution against the window's (phones: less, see BoardDepth.dress)
var face_scale = 2.0   # card faces are drawn this many times their layout size
var faces = []   # the SubViewports that drew card faces (kept until the overlay goes)

# host: the Control to cover (main); px_size: the window's size in real pixels (the 3D view renders at it)
# z: where the view is drawn among the host's layers (70: over everything; 13: under the battle's animations and
# the table's tilt, for the 3D mirror)
func setup(host: Control, px_size: Vector2i, msaa = true, z = 70):
	layout_size = host.size
	view = SubViewport.new()
	view.size = Vector2i((Vector2(px_size) * view_res).round())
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
	screen.z_index = z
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
	shadows.z_index = z - 1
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

# The window or layout changed size: the camera keeps one unit = one layout pixel.
func _fit(lsize: Vector2, px: Vector2i):
	layout_size = lsize
	view.size = Vector2i((Vector2(px) * view_res).round())
	var d = layout_size.y / (2.0 * tan(deg_to_rad(FOV) / 2.0))
	cam_home = Vector3(layout_size.x / 2.0, -layout_size.y / 2.0, d)
	cam.position = cam_home
	cam.far = d * 3.0
	cam_d = d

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
	sv.disable_3d = true   # a face is 2D only: no 3D buffers for it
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
	sv.set_meta("born", Engine.get_process_frames())
	sv.set_meta("card", w)
	# a picture that arrives after the face was baked redraws its card, and that draws the face once more
	w.draw.connect(func():
		if is_instance_valid(sv) and sv.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			sv.render_target_update_mode = SubViewport.UPDATE_ONCE)
	return sv.get_texture()

# Baked: a face stops redrawing a few frames after its picture has arrived (a card face costs nothing per frame
# after that). Faces that move by themselves (_is_live) are redrawn by _keep_live instead.
func _bake_faces():
	var now = Engine.get_process_frames()
	for sv in faces:
		if not is_instance_valid(sv) or sv.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			continue
		if not sv.has_meta("art_at"):
			if _has_art(sv.get_meta("card", null)):
				sv.set_meta("art_at", now)
		elif now - int(sv.get_meta("art_at")) >= 3:
			sv.render_target_update_mode = SubViewport.UPDATE_ONCE if sv.has_meta("live") else SubViewport.UPDATE_DISABLED

static func _has_art(cw) -> bool:
	if cw == null or not is_instance_valid(cw):
		return true
	return str(cw.info.get("art_file", "")) == "" or cw._shown_tex != null

# A new face has been drawn at least once (until then its 3D card would show blank, so the 2D card stays).
static func face_ready(sv) -> bool:
	if sv.has_meta("art_at"):
		return Engine.get_process_frames() - int(sv.get_meta("art_at")) >= 2
	# a picture that takes long: show the card without it rather than not at all
	return Engine.get_process_frames() - int(sv.get_meta("born", 0)) >= 30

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

# ---------- the 3D mirror (Settings > Display "Battle board": Tilted 3D table) ----------
# The 2D battle stays the one truth: its layout, tweens, hover lifts, drags and landings all run as before and keep
# taking every tap. The 3D layer draws what they show: every hand card always, and a board unit while a 2D animation
# lifts it (a landing from your hand, a lunge, a level-up flip). Each 3D card sits where its 2D card is drawn, at a
# height read from what the 2D card is doing (resting, hovered, dragged, scaled up by an animation), with its
# position and size corrected for the camera so it covers exactly the 2D card's place on screen. The height gives
# the lamp's sheen, the tilt towards the pointer and the shadow; the 2D cards it stands for are not drawn
# (HIDE_LAYER is left out of the window's canvas_cull_mask) but still take input.
# The view is drawn under the tilt pass, so the table's camera tilts the 3D cards with the board.
const HIDE_LAYER = 1 << 19
const HAND_REST_H = 45.0
const HAND_LIFT_H = 150.0
const DRAG_H = 230.0
const FACE_CACHE = 64

var host = null
var mirrored = {}   # widget instance id -> card node
var pool = []       # spare card nodes
var face_cache = {} # key -> [SubViewport, last used frame]
var hidden_units = {}   # widget instance id -> widget (board units hidden while their 3D twin flies)
var cam_d = 1000.0
var last_face = null   # the SubViewport face_of last handed out

func mirror(h):
	host = h
	cam_d = cam_home.z
	if not RenderingServer.frame_pre_draw.is_connected(_sync):
		RenderingServer.frame_pre_draw.connect(_sync)
	set_hidden_layer(true)

func set_hidden_layer(on):
	if host == null or not host.is_inside_tree():
		return
	var vp = host.get_viewport()
	vp.canvas_cull_mask = (vp.canvas_cull_mask & ~HIDE_LAYER) if on else (vp.canvas_cull_mask | HIDE_LAYER)

func _exit_tree():
	if RenderingServer.frame_pre_draw.is_connected(_sync):
		RenderingServer.frame_pre_draw.disconnect(_sync)
	set_hidden_layer(false)
	for id in hidden_units:
		var w = hidden_units[id]
		if is_instance_valid(w):
			hide_2d(w, false)

# Hides a 2D card that its 3D twin stands for. Only the card itself goes: its face (what face_of draws) and its
# shadows (the 3D card casts its own). Everything an animation puts on the card (a damage number, buff chevrons,
# ice, stun stars, a challenge glow, a mulligan mark) stays, drawn over the 3D card: it covers the same place on
# screen. Such a layer on a board unit is lifted above the 3D view (OVERLAY_Z) while the unit flies, and put back after.
const OVERLAY_Z = 14   # over the 3D view (13), under the battle's animations (15) and the tilt pass (50)
static func hide_2d(w: CanvasItem, on = true):
	w.visibility_layer = HIDE_LAYER if on else 1
	for c in w.get_children():
		if not (c is CanvasItem):
			continue
		if _face_part(w, c):
			_hide_all(c, on)
		elif on:
			if not c.has_meta("b3_z") and _abs_z(w) < OVERLAY_Z:
				c.set_meta("b3_z", [c.z_index, c.z_as_relative])
				c.z_as_relative = false
				c.z_index = OVERLAY_Z
		elif c.has_meta("b3_z"):
			var z = c.get_meta("b3_z")
			c.z_index = z[0]
			c.z_as_relative = z[1]
			c.remove_meta("b3_z")

static func _hide_all(n: CanvasItem, on):
	n.visibility_layer = HIDE_LAYER if on else 1
	for c in n.get_children():
		if c is CanvasItem:
			_hide_all(c, on)

# Parts of a card that its 3D face already shows (or that the 3D card replaces, like its shadow).
static func _face_part(w, c) -> bool:
	if c == w.get("name_label") or c == w.get("text_label") or c == w.get("shine") or c == w.get("_tilt_shadow"):
		return true
	if str(c.name) in ["HandPeek", "LampShadow"]:
		return true
	return c is CardWeight.Shadow

static func _abs_z(n) -> int:
	var z = 0
	while n != null and n is CanvasItem:
		z += n.z_index
		if not n.z_as_relative:
			break
		n = n.get_parent()
	return z

# The face of a 2D card as a texture, drawn once per look (kept for the last FACE_CACHE looks).
func face_of(w) -> Texture2D:
	# a resting hand card's name ribbon (HandPeek) is part of its face; a lifted card shows whole without it
	var peek = w.get_node_or_null("HandPeek")
	var room = peek.room if peek != null and peek.is_visible_in_tree() else -1.0
	var key = "%s|%s|%s|%s|%s" % [str(w.info).hash(), w.size, w.mark, w.dim, room]
	var f = Engine.get_process_frames()
	if face_cache.has(key):
		face_cache[key][1] = f
		last_face = face_cache[key][0]
		return last_face.get_texture()
	var tex = face(w.info, w.size, face_scale, w.compact if "compact" in w else false)
	var sv = faces[-1]
	if "mark" in w:
		var cw = sv.get_child(0).get_child(0)
		cw.mark = w.mark
		cw.dim = w.dim
		cw.queue_redraw()
		if room > 0.0:
			cw.add_child(HandPeek.new().setup(w.info, w.size, room))
	face_cache[key] = [sv, f]
	last_face = sv
	if _is_live(sv.get_child(0).get_child(0)):
		sv.set_meta("live", true)
	if face_cache.size() > FACE_CACHE:
		var oldest = ""
		for k in face_cache:
			if oldest == "" or face_cache[k][1] < face_cache[oldest][1]:
				oldest = k
		var gone = face_cache[oldest][0]
		face_cache.erase(oldest)
		faces.erase(gone)
		gone.queue_free()
	return tex

# A face that moves by itself (a tile's keyword looks, a living card's light) keeps redrawing while a 3D card wears
# it: every other frame, so a hand full of champions does not cost a full face redraw each frame.
static func _is_live(cw) -> bool:
	if "fx_styles" in cw and not cw.fx_styles.is_empty() and CardWidget.KeywordFx.level == "full":
		return true
	return "shine" in cw and cw.shine != null and is_instance_valid(cw.shine)

func _keep_live(tex: Texture2D):
	for k in face_cache:
		var sv = face_cache[k][0]
		if sv.get_texture() == tex:
			if sv.has_meta("live") and Engine.get_process_frames() % 2 == 0:
				sv.render_target_update_mode = SubViewport.UPDATE_ONCE
			return

func _card_for(w) -> Node3D:
	var id = w.get_instance_id()
	if mirrored.has(id):
		return mirrored[id]
	var n = null
	if not pool.is_empty():
		n = pool.pop_back()
	else:
		n = card(null, Vector2(100, 100), null)
	mirrored[id] = n
	n.visible = true
	return n

func _set_face(n: Node3D, tex: Texture2D, size: Vector2, alpha: float, tint = Color.WHITE):
	var body: MeshInstance3D = n.get_child(0)
	(body.mesh as BoxMesh).size = Vector3(size.x - 4.0, size.y - 4.0, THICK)
	var fm: MeshInstance3D = n.get_child(1)
	(fm.mesh as QuadMesh).size = size
	var m: StandardMaterial3D = fm.material_override
	m.albedo_texture = tex
	# a 2D flash (self_modulate above 1, a buff lighting a hand card) brightens the 3D face through its emission
	m.albedo_color = Color(min(tint.r, 1.0), min(tint.g, 1.0), min(tint.b, 1.0), alpha)
	var extra = Color(max(tint.r - 1.0, 0.0), max(tint.g - 1.0, 0.0), max(tint.b - 1.0, 0.0)) * 0.5
	m.emission_enabled = extra.r + extra.g + extra.b > 0.01
	if m.emission_enabled:
		m.emission = extra
		m.emission_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if alpha > 0.99 else BaseMaterial3D.TRANSPARENCY_ALPHA
	body.visible = alpha > 0.99
	n.set_meta("size", size)

# How much a 2D card shows, from its own modulate up to (not including) the page: the page fades while a redraw
# swaps screens, and the hand must not blink then.
static func _tint_of(w) -> Color:
	var c = Color.WHITE
	var n = w
	while n != null and n is CanvasItem and not (n.get_parent() != null and n.get_parent().get("screen_root") == n):
		var m = n.modulate * (n.self_modulate if n == w else Color.WHITE)
		c = Color(c.r * m.r, c.g * m.g, c.b * m.b)
		n = n.get_parent()
	return c

static func _alpha_of(w) -> float:
	var a = 1.0
	var n = w
	while n != null and n is CanvasItem and not (n.get_parent() != null and n.get_parent().get("screen_root") == n):
		a *= n.modulate.a * (n.self_modulate.a if n == w else 1.0)
		n = n.get_parent()
	return a

func _sync():
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if host.size != layout_size and host.size.y > 0:
		_fit(host.size, host.get_viewport().size)
	_bake_faces()
	var seen = {}
	if host.screen == "combat":
		var drag_w = host.aim.drag_w if is_instance_valid(host.aim) and host.aim.dragging else null
		for w in host.hand_widgets:
			if is_instance_valid(w) and w.is_visible_in_tree() and w.size.x > 0:
				var h = HAND_REST_H
				if w == drag_w:
					h = DRAG_H
				elif w.lift_home != null and w.position.y < w.lift_home.y - 8.0:
					h = HAND_LIFT_H
				var over = Rect2(Vector2.ZERO, w.size).has_point(w.get_local_mouse_position())
				if _mirror(w, h, over and h == HAND_LIFT_H, seen):
					hide_2d(w)
				else:
					hide_2d(w, false)
		for uid in host.unit_widgets:
			var w = host.unit_widgets[uid]
			if not is_instance_valid(w) or not w.is_visible_in_tree():
				continue
			var lift = _lift_of(w)
			if lift > 0.0:
				if not _mirror(w, lift, false, seen):
					continue
				if not hidden_units.has(w.get_instance_id()):
					hidden_units[w.get_instance_id()] = w
				hide_2d(w)
	for id in hidden_units.keys():
		if not seen.has(id):
			var w = hidden_units[id]
			if is_instance_valid(w):
				hide_2d(w, false)
			hidden_units.erase(id)
	for id in mirrored.keys():
		if not seen.has(id):
			var n = mirrored[id]
			n.visible = false
			pool.append(n)
			mirrored.erase(id)

# How high a board unit is: 0 at rest in its slot; an animation that scales it up (a landing, a heavy blow) or
# moves it off its slot (a lunge) lifts it.
static func _lift_of(w) -> float:
	var s = w.scale.y
	var off = abs(w.position.y)   # a lunge goes up or down the table; a row sliding aside to make room stays put
	if s < 1.015 and off < 2.0 and abs(w.scale.x - w.scale.y) < 0.01:
		return 0.0
	return clamp((s - 1.0) * 420.0, 0.0, 260.0) + clamp(off * 0.35, 0.0, 70.0) + 6.0

# Returns false while the card's face is still being drawn for the first time (the 2D card stays meanwhile).
func _mirror(w, h, hovered, seen) -> bool:
	var tex = face_of(w)
	if not face_ready(last_face):
		return false
	var n = _card_for(w)
	seen[w.get_instance_id()] = true
	var a = _alpha_of(w)
	_set_face(n, tex, w.size, a, _tint_of(w))
	_keep_live(tex)
	var xf: Transform2D = w.get_global_transform()
	var sc = xf.get_scale()
	var c = xf * (w.size / 2.0)
	# the card covers its 2D place on screen: pulled towards the camera's centre and shrunk as much as its height
	# would push it out and grow it
	var k = (cam_d - h) / cam_d
	var mid = layout_size / 2.0
	var p = mid + (c - mid) * k
	var ry = 0.0
	if sc.y > 0.0 and abs(sc.x) < sc.y * 0.98:
		ry = acos(clamp(abs(sc.x) / sc.y, 0.0, 1.0))   # a 2D flip (level-up) turns in 3D
	var rx = 0.0
	if hovered:
		var mp = w.get_local_mouse_position() / w.size - Vector2(0.5, 0.5)
		rx = clamp(mp.y, -0.5, 0.5) * 0.45
		ry += clamp(mp.x, -0.5, 0.5) * -0.45
	n.position = at(p, h)
	n.rotation = Vector3(rx, ry, -xf.get_rotation())
	n.scale = Vector3(sc.y * k, sc.y * k, 1.0)
	return true
