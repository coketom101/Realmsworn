shader_type canvas_item;
// Living ground under the battle lanes (battlefield_view.gd): the painting wavers and its bright parts breathe, so
// lava glows and water moves. One texture read a pixel, over the living lanes only. Ice has no material: it is still.
uniform float warp = 0.004;     // how far the painting wavers
uniform float pace = 1.0;
uniform float glow = 0.25;      // how much its bright parts breathe
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float t = TIME * pace;
	vec2 uv = UV + warp * vec2(sin(UV.y * 21.0 + t * 1.3) + 0.5 * sin(UV.x * 13.0 - t * 0.7), cos(UV.x * 17.0 - t * 1.1));
	vec3 c = texture(TEXTURE, uv).rgb;
	float bright = smoothstep(0.35, 0.85, max(c.r, max(c.g, c.b)));
	c *= 1.0 + glow * bright * sin(t * 1.7 + UV.x * 9.0 + UV.y * 5.0);
	COLOR = vec4(c, 1.0) * tint;
}
