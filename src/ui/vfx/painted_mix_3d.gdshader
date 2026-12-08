// The 3D board's copy of painted_mix. See painted.gdshaderinc.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://src/ui/vfx/painted.gdshaderinc"
uniform bool billboard = true;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec4 p = painted(UV);
	float a = clamp(smoothstep(0.03, 0.45, p.a) * fade * tint.a, 0.0, 1.0);
	ALBEDO = mix(p.rgb / max(max(p.r, max(p.g, p.b)), 0.08) * tint.rgb * glow, tint.rgb, mode);
	ALPHA = a;
}
