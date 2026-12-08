// A dying card burns away: on a CanvasGroup holding the card, noise eats it from the edges in, with a glowing rim.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float erode = 0.0;      // 0 whole .. 1 gone
uniform float edge = 0.09;
uniform vec4 edge_colour : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float seed = 0.0;
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);   // the card's rect in screen UV (x, y, w, h), so the noise sticks to it

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}
float _vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), u.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 c = textureLod(screen, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;   // a CanvasGroup's picture is premultiplied
	}
	vec2 local = (SCREEN_UV - box.xy) / max(box.zw, vec2(0.0001));
	float n = 0.6 * _vn(local * 7.0) + 0.4 * _vn(local * 15.0 + 3.0);
	// the edges go first, then the noise eats inwards
	float centre = 1.0 - length(local - 0.5) * 1.1;
	float e = n * 0.7 + centre * 0.3;
	float keep = smoothstep(erode - 0.015, erode + 0.015, e);
	// the glow is a thin band along the burning line: what is already gone stays gone
	float rim = (1.0 - smoothstep(erode, erode + edge, e)) * smoothstep(erode - edge * 0.6, erode, e) * step(0.001, erode);
	c.rgb = mix(c.rgb, edge_colour.rgb * 2.2, clamp(rim, 0.0, 1.0));
	c.a *= max(keep, rim * 0.9);
	COLOR *= c;
}
