extends Control
# A painted background over the starfield (see src/content/backgrounds.gd for how a picture is chosen).
# The picture covers the window, is darkened and tinted towards the game's night-blue so text stays readable,
# and cross-fades when it changes. show_picture("") fades it out and leaves the starfield.
const ArtFolder = preload("res://src/content/art_folder.gd")

const SHADER = """
shader_type canvas_item;
uniform float dim = 0.5;
uniform float fade = 1.0;
uniform vec3 tint = vec3(0.05, 0.07, 0.16);
uniform float night = 0.0;                                // 1: the painting by moonlight (day_night.gd)
uniform vec4 turn = vec4(0.0);                         // the fight's light: its colour, and how much of it
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(c.rgb, vec3(lum), 0.25);                // a little less saturated, so paintings sit together
	col = mix(col, lum * turn.rgb * 1.7, turn.a);
	col = mix(col, tint, 0.18) * (1.0 - dim);
	vec3 moonlit = vec3(dot(col, vec3(0.3, 0.45, 0.25))) * vec3(0.5, 0.66, 1.25) + vec3(0.0, 0.006, 0.03);
	col = mix(col, moonlit, night * 0.85);
	col = mix(col, dot(col, vec3(0.299, 0.587, 0.114)) * turn.rgb * 1.7, turn.a * night); // the fight's light reaches the night too
	float vig = smoothstep(1.05, 0.3, length((UV - 0.5) * vec2(1.15, 1.0)));
	COLOR = vec4(col * mix(0.45, 1.0, vig), c.a * fade);
}
"""
# How dark each screen is (0 = as painted, 1 = black): menus show more of the picture than battles.
const DIM = {"menu": 0.32, "screen": 0.58, "map": 0.5, "battle": 0.48, "giant": 0.3, "page": 0.7, "reward": 0.36}
const FADE_TIME = 0.6
const NIGHT_TIME = 1.6   # how long dusk and dawn take

var current_path = ""
var mood = "screen"
var animate = true      # main turns this off when effects are off or outside the scene tree
var layers = []         # [front, back] TextureRects
var behind = null       # the starfield under it: hidden while an opaque picture covers the whole screen (speed)

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		var t = TextureRect.new()
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var sh = Shader.new()
		sh.code = SHADER
		var m = ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("fade", 0.0)
		t.material = m
		t.visible = false
		add_child(t)
		layers.append(t)

func set_mood(m):
	if not DIM.has(m):
		return
	mood = m
	if not m in ["battle", "giant"]:
		set_turn(Color.WHITE, 0.0)
	for t in layers:
		t.material.set_shader_parameter("dim", DIM[m])

# Night on the road (src/adventure/day_night.gd): the painting turns moonlit, or back.
var night = false
var _night_tween = null
func set_night(on: bool):
	if on == night:
		return
	night = on
	if _night_tween != null:
		_night_tween.kill()
	var from = float(layers[0].material.get_shader_parameter("night")) if layers[0].material.get_shader_parameter("night") != null else 0.0
	if animate and is_inside_tree():
		_night_tween = create_tween()
		_night_tween.tween_method(_light, from, 1.0 if on else 0.0, NIGHT_TIME)
	else:
		_light(1.0 if on else 0.0)

func _light(v: float):
	for t in layers:
		t.material.set_shader_parameter("night", v)

# The light of the fight on the painting (drama/mood_light.gd). k: 0 as it is painted .. 1.
const TURN = 0.45
func set_turn(c: Color, k: float):
	for t in layers:
		t.material.set_shader_parameter("turn", Vector4(c.r, c.g, c.b, TURN * k))

static func _texture(path, max_width = 0) -> Variant:
	var img = ArtFolder.load_image(path)
	if img == null:
		return null
	if max_width > 0 and img.get_width() > max_width:   # a dimmed painting mostly under the battle table: half size is plenty
		img.resize(max_width, int(round(img.get_height() * float(max_width) / img.get_width())), Image.INTERPOLATE_BILINEAR)
	var tex = ImageTexture.create_from_image(img)
	tex.set_meta("opaque", img.detect_alpha() == Image.ALPHA_NONE)
	return tex

# Shows the picture at `path` ("" for none). Returns true when the picture changed.
# max_width > 0 shrinks a wider picture to that width first (the battle's painting: less video memory).
func show_picture(path, max_width = 0) -> bool:
	path = str(path)
	if path == current_path:
		refresh_cover()
		return false
	var tex = null
	if path != "":
		tex = _texture(path, max_width)
		if tex == null:
			path = ""
	if path == current_path:
		return false
	current_path = path
	_uncover()
	var old = layers[0]
	var fresh = layers[1]
	layers = [fresh, old]
	move_child(fresh, get_child_count() - 1)
	fresh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # frame() moves it for a giant boss
	fresh.texture = tex
	fresh.visible = tex != null
	fresh.material.set_shader_parameter("dim", DIM.get(mood, 0.5))
	var tween_ok = animate and is_inside_tree()
	if tween_ok:
		var tw = create_tween().set_parallel(true)
		if tex != null:
			fresh.material.set_shader_parameter("fade", 0.0)
			tw.tween_method(func(v): fresh.material.set_shader_parameter("fade", v), 0.0, 1.0, FADE_TIME)
			tw.chain().tween_callback(func(): if layers[0] == fresh: _cover(fresh))
		if old.visible:
			var from = float(old.material.get_shader_parameter("fade"))
			tw.tween_method(func(v): old.material.set_shader_parameter("fade", v), from, 0.0, FADE_TIME)
			tw.chain().tween_callback(func():
				if layers[1] == old:
					old.visible = false
					old.texture = null)   # the faded-out picture no longer holds video memory
	else:
		fresh.material.set_shader_parameter("fade", 1.0)
		old.material.set_shader_parameter("fade", 0.0)
		old.visible = false
		old.texture = null
		if tex != null:
			_cover(fresh)
	return true

# A picture of this shape (width over height) shown from its top edge, `down` pixels further down, instead of its
# middle (a giant boss and the part you aim at, src/ui/giant_ui.gd). The next picture stands as usual again.
func frame(aspect: float, down: float):
	var h = max(size.y, size.x / aspect)
	layers[0].offset_top = -down
	layers[0].offset_bottom = h - size.y - down

# An opaque picture fully faded in covers every pixel of the starfield behind it, which then needs no drawing.
func _cover(layer):
	if behind != null and layer.visible and layer.texture != null and layer.texture.get_meta("opaque", false):
		behind.visible = false

# Shows or hides the starfield for the picture on top now (fully faded in and opaque: hidden).
func refresh_cover():
	if behind == null:
		return
	var front = layers[0]
	var faded_in = float(front.material.get_shader_parameter("fade")) >= 0.999
	behind.visible = not (front.visible and front.texture != null and faded_in and front.texture.get_meta("opaque", false))

func _uncover():
	if behind != null:
		behind.visible = true
