// Painted matter (smoke, shadow, leaves, shards): laid over the board with the picture's brightness as its cover.
// mode 0 keeps the painted colours, mode 1 paints the tint colour (dark smoke, shadow). See painted.gdshaderinc.
shader_type canvas_item;
render_mode blend_mix, unshaded;
#include "res://src/ui/vfx/painted.gdshaderinc"

void fragment() {
	vec4 p = painted(UV);
	float a = clamp(smoothstep(0.03, 0.45, p.a) * fade * tint.a, 0.0, 1.0);
	vec3 col = mix(p.rgb / max(max(p.r, max(p.g, p.b)), 0.08) * tint.rgb * glow, tint.rgb, mode);
	COLOR = vec4(col, a);
}
