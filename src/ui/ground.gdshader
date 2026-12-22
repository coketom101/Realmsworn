shader_type canvas_item;
// Living ground under the battle lanes (battlefield_view.gd): the painting wavers and its bright parts breathe, so
// lava glows and water moves. The waves are worked out at the corners of the patch's mesh, not for every pixel, so a
// pixel costs one texture read and one multiplication. Ice has no material: it is still.
uniform float warp = 0.004;     // how far the painting wavers
uniform float pace = 1.0;
uniform float glow = 0.25;      // how much its bright parts breathe
varying float breath;

void vertex() {
	float t = TIME * pace;
	breath = glow * sin(t * 1.7 + UV.x * 9.0 + UV.y * 5.0);
	UV += warp * vec2(sin(UV.y * 21.0 + t * 1.3) + 0.5 * sin(UV.x * 13.0 - t * 0.7), cos(UV.x * 17.0 - t * 1.1));
}

void fragment() {
	COLOR.rgb *= 1.0 + breath * COLOR.r;
}
