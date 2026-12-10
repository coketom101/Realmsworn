// A Spot/Rug painting (painted on black) laid straight onto the battle table: the black turns see-through and the
// edges fade out round, so the puddle or rug looks like it lies on the floor instead of sitting in a box.
shader_type canvas_item;

uniform float fade_from = 0.36;   // radius (UV) where the round edge fade starts
uniform float saturation = 1.0;   // below 1 greys the colours toward the table
uniform float bright = 1.0;       // below 1 darkens it into the table
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = max(t.r, max(t.g, t.b));
	float a = smoothstep(0.03, 0.24, l);
	float edge = 1.0 - smoothstep(fade_from, 0.5, length(UV - vec2(0.5)));
	vec3 rgb = min(t.rgb / max(a, 0.2), vec3(1.0));
	float grey = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(grey), rgb, saturation) * bright;
	COLOR = vec4(rgb * tint.rgb, a * edge * tint.a);
}
