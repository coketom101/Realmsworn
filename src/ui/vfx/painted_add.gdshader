// Painted light (fire, sparks, glows, slashes): added onto the board. See painted.gdshaderinc.
shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://src/ui/vfx/painted.gdshaderinc"

void fragment() {
	vec4 p = painted(UV);
	COLOR = vec4(p.rgb * tint.rgb * glow * p.a * fade * tint.a, 1.0);
}
