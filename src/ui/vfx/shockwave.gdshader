// A ring of bent air spreading from a big blow (Nexus hits, level-ups, the finishing blow): it pushes the picture
// behind it outwards along a ring and adds a faint light on the ring. Drawn on a square ColorRect centred on the blow.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float radius = 0.0;     // 0..0.5 of the rect, tweened
uniform float width = 0.08;
uniform float strength = 0.03;  // how far the ring pushes (in screen UV)
uniform float fade = 1.0;
uniform vec4 light : source_color = vec4(1.0, 0.85, 0.6, 1.0);

void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d);
	float band = 1.0 - smoothstep(0.0, width, abs(r - radius));
	band *= 1.0 - smoothstep(0.42, 0.5, r);
	vec2 push = normalize(d + 1e-5) * band * strength * fade;
	vec3 c = textureLod(screen, SCREEN_UV - push, 0.0).rgb;
	c += light.rgb * band * band * 0.25 * fade;
	COLOR = vec4(c, step(0.0005, band));
}
