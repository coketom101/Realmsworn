// Shared body of the painted effect shaders (painted_add/painted_mix for the 2D board, painted_add_3d/painted_mix_3d
// for a 3D board). One painted element (a picture on black, or a sprite sheet of frames) is brought to life here:
// frame crossfades, a noise warp that makes it flicker like fire or smoke, an erode that eats it away from its thin
// parts with a glowing edge (dissolve), a tint and a glow boost. All motion comes from uniforms that the game tweens
// (never TIME), so the animation speed setting, hit-stop and slow motion apply to it like to everything else.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 frames = vec2(1.0, 1.0);      // columns, rows of the sheet
uniform float frame = 0.0;                 // which frame; between two whole numbers the two are crossfaded
uniform float frame_count = 1.0;
uniform float erode = 0.0;                 // 0 whole .. 1 gone
uniform float edge = 0.1;                  // width of the burning rim the erode leaves
uniform vec4 edge_colour : source_color = vec4(1.0, 0.62, 0.25, 1.0);
uniform float warp = 0.0;                  // how far the noise pushes the picture about (in UV)
uniform float flow = 0.0;                  // the noise's scroll (tweened 0..1 over the effect's life)
uniform vec2 flow_dir = vec2(0.0, -1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 1.0;                  // brightness boost (add) / colour strength (mix)
uniform float fade = 1.0;                  // overall opacity
uniform float mode = 0.0;                  // mix shader only: 0 paint (keeps colours), 1 smoke (tint colour, picture as mask)
uniform float seed = 0.0;
uniform float radial = 0.0;                // 1 = soft round falloff towards the quad's edge (hides square edges)

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}
float _vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), u.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), u.x), u.y);
}
float _fbm(vec2 p) {
	return 0.55 * _vn(p) + 0.3 * _vn(p * 2.03 + 3.1) + 0.15 * _vn(p * 4.1 + 7.7);
}
vec4 _cell(vec2 uv, float f) {
	float n = max(frame_count, 1.0);
	float k = mod(f, n);
	vec2 cr = vec2(mod(k, frames.x), floor(k / frames.x));
	return texture(tex, (cr + clamp(uv, 0.002, 0.998)) / frames);
}
// The painted element at this UV: rgb light and a coverage value.
vec4 painted(vec2 uv) {
	vec2 n = vec2(_fbm(uv * 3.5 + flow_dir * flow * 2.0), _fbm(uv * 3.5 + vec2(5.2, 1.3) + flow_dir * flow * 2.0));
	vec2 wuv = uv + (n - 0.5) * warp;
	float f0 = floor(frame);
	vec4 c = mix(_cell(wuv, f0), _cell(wuv, f0 + 1.0), clamp(frame - f0, 0.0, 1.0) * step(1.5, frame_count));
	float luma = max(c.r, max(c.g, c.b));
	float cover = luma * c.a;
	// erode: the noise plus the picture's own brightness decide what goes first (dim wisps before the hot core)
	float e = _fbm(uv * 6.0 + seed) * 0.6 + luma * 0.4;
	float keep = smoothstep(erode - 0.02, erode + 0.02, e);
	float rim = (1.0 - smoothstep(erode, erode + edge, e)) * step(0.001, erode) * keep;
	float soft = 1.0;
	if (radial > 0.5) {
		soft = 1.0 - smoothstep(0.38, 0.5, length(uv - 0.5));
	}
	return vec4(c.rgb, cover * keep * soft) + vec4(edge_colour.rgb * rim * 2.0, rim * cover * soft);
}
