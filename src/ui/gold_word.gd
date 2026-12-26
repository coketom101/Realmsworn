extends Control
# One big word in metal (VICTORY, DEFEAT, LEVEL UP): the letters run from a light tone at their top to a deep one at
# their foot with a bright seam across the middle, over a soft dark edge, and a gleam can pass over them once.
const UITheme = preload("res://src/ui/ui_theme.gd")
const SHADER = """
shader_type canvas_item;
uniform vec3 light = vec3(1.0);
uniform vec3 deep = vec3(0.8, 0.6, 0.2);
uniform vec2 room = vec2(100.0, 100.0);   // the word's box
uniform float gleam = -1.0;               // where the gleam is across it, 0 to 1 (outside: none)
varying vec2 at;
void vertex() { at = VERTEX / room; }
void fragment() {
	float g = texture(TEXTURE, UV).a;
	float y = clamp((at.y - 0.2) / 0.62, 0.0, 1.0);
	vec3 c = mix(light, deep, smoothstep(0.05, 0.95, y));
	c = mix(c, light, 0.55 * exp(-pow((y - 0.5) * 16.0, 2.0)));
	float d = at.x + (at.y - 0.5) * 0.08 - gleam;
	c += vec3(1.0, 0.95, 0.8) * 0.75 * exp(-d * d * 900.0);
	COLOR = vec4(c, g * COLOR.a);
}
"""
var text = ""
var points = 80
var font = null
var centred = false
var _face = null

# `room`: the width there is; a longer word gets smaller letters.
func setup(word, room: float, size_points: float, light: Color, deep: Color, middle = false):
	text = str(word)
	centred = middle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = UITheme.display(900, 4)
	if font == null:
		font = ThemeDB.fallback_font
	points = int(size_points)
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if w > room:
		points = int(points * room / w)
	custom_minimum_size = Vector2(room, points * 1.12)
	_face = Face.new()
	_face.word = self
	var m = ShaderMaterial.new()
	var sh = Shader.new()
	sh.code = SHADER
	m.shader = sh
	m.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	m.set_shader_parameter("deep", Vector3(deep.r, deep.g, deep.b))
	m.set_shader_parameter("room", Vector2(room, points * 1.12))
	_face.material = m
	add_child(_face)
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return self

func shine(k: float):
	_face.material.set_shader_parameter("gleam", lerpf(-0.15, 1.15, k) if k < 1.0 else -1.0)

func at() -> Vector2:
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	return Vector2((size.x - w) / 2.0 if centred else -points * 0.03, points * 0.9)

func _draw():
	draw_string_outline(font, at() + Vector2(0, points * 0.045), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 14, Color(0, 0, 0, 0.45))
	draw_string_outline(font, at(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 5, Color(0.10, 0.05, 0.02, 0.95))

class Face extends Control:
	var word = null
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_string(word.font, word.at(), word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, word.points, Color.WHITE)
