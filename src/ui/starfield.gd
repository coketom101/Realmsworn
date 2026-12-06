extends ColorRect
# Background: a deep-space gradient with a slowly turning spiral nebula and twinkling stars, drawn by a
# small canvas shader (no image assets). `set_mood` changes how bright the nebula is for each screen.
const SHADER = """
shader_type canvas_item;
uniform float intensity = 0.8;
uniform vec2 center = vec2(0.66, 0.42);
uniform float aspect = 1.6;
uniform vec3 tint_a = vec3(0.52, 0.26, 0.86);
uniform vec3 tint_b = vec3(0.18, 0.62, 0.78);
uniform vec3 tint_c = vec3(0.92, 0.48, 0.76);
uniform float thin = 0.0;   // 1: the home screen's galaxy: thin bright arms with stars strung along them
uniform float page = 0.0;   // 1: the plain astral page behind menus (navy, a blue glow top left, violet bottom right)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
float stars(vec2 uv, float scale, float t) {
	vec2 g = uv * scale;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(cell);
	if (h < 0.86) return 0.0;
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5;
	float d = length(f - off * 0.7);
	float tw = 0.6 + 0.4 * sin(t * (1.0 + h * 3.0) + h * 40.0);
	return smoothstep(0.06, 0.0, d) * tw * (h - 0.86) * 7.0;
}
vec3 page_col(vec2 uv, float t) {
		vec2 q = uv * vec2(aspect, 1.0);
		vec3 col = mix(vec3(0.063, 0.078, 0.215), vec3(0.024, 0.031, 0.125), smoothstep(0.0, 1.0, uv.y));
		col += vec3(0.040, 0.052, 0.120) * exp(-length((uv - vec2(0.0, 0.05)) * vec2(aspect * 0.55, 1.1)) * 2.2);
		col += vec3(0.080, 0.030, 0.105) * exp(-length((uv - vec2(1.0, 1.0)) * vec2(aspect * 0.5, 1.2)) * 2.4);
		float n = fbm(q * 1.6 + t * 0.003);
		col += vec3(0.020, 0.024, 0.060) * smoothstep(0.45, 0.85, n);
		float s = stars(q, 70.0, t) * 0.55 + stars(q + 5.1, 150.0, t * 1.2) * 0.35;
		return col + vec3(0.75, 0.80, 1.0) * s;
}
// The home galaxy: thin streaks wound round a dark heart, each its own colour (teal, blue, pale gold),
// stars strung along them.
vec3 galaxy_col(vec2 uv, float t) {
	vec2 p = (uv - center) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = a + log(r + 0.05) * 1.7 - t * 0.010;
	vec3 col = mix(vec3(0.008, 0.012, 0.035), vec3(0.016, 0.020, 0.060), uv.y);
	float glow = 0.0;
	vec3 tints[3] = vec3[3](tint_a, tint_b, tint_c);
	for (int k = 0; k < 4; k++) {
		float off = float(k) * 1.57 + float(k % 2) * 0.6;
		float f = fract((w * 2.0 + off) / 6.2832);
		float width = 26.0 + float(k) * 8.0;
		float line = exp(-pow((f - 0.5) * width, 2.0));
		float wisp = 0.12 + 1.35 * fbm(p * 7.0 + vec2(float(k) * 2.3, t * 0.005)) * (0.6 + 0.5 * noise(p * 22.0 + float(k)));
		float fade = exp(-r * 0.75) * smoothstep(0.06, 0.38, r) * mix(0.5, 1.0, smoothstep(0.12, 0.42, uv.x));
		float b = line * wisp * fade;
		col += tints[k % 3] * b * (k < 3 ? 1.05 : 0.55);
		glow += b;
	}
	vec2 q = uv * vec2(aspect, 1.0);
	float s = stars(q, 60.0, t) * 0.7 + stars(q + 3.3, 140.0, t * 1.3) * 0.45;
	s += (stars(q + 9.7, 260.0, t * 1.6) + stars(q + 1.9, 420.0, t * 2.0)) * clamp(glow * 1.5, 0.0, 1.0) * 3.0;
	col += vec3(0.88, 0.90, 1.0) * s;
	float vig = smoothstep(1.3, 0.3, length((uv - 0.5) * vec2(1.1, 1.0)));
	return col * mix(0.6, 1.0, vig);
}
void fragment() {
	if (thin > 0.5) { COLOR = vec4(galaxy_col(UV, TIME), 1.0); } else if (page > 0.5) { COLOR = vec4(page_col(UV, TIME), 1.0); } else {
	vec2 uv = UV;
	vec2 p = (uv - center) * vec2(aspect, 1.0);
	float t = TIME;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = a + log(r + 0.04) * 2.6 - t * 0.012;
	float arms = pow(0.5 + 0.5 * sin(swirl * 2.0), 2.2);
	float n = fbm(p * 2.4 + vec2(cos(swirl), sin(swirl)) * 0.6 + t * 0.004);
	float n2 = fbm(p * 5.0 - t * 0.006);
	float cloud = arms * smoothstep(0.25, 0.85, n) * exp(-r * 1.25);
	float dust = smoothstep(0.45, 0.9, n2) * exp(-r * 2.2) * 0.5;
	vec3 base = mix(vec3(0.010, 0.016, 0.055), vec3(0.022, 0.024, 0.080), uv.y);
	vec3 neb = mix(tint_a, tint_b, smoothstep(0.35, 0.75, n2));
	neb = mix(neb, tint_c, smoothstep(0.6, 0.9, n) * 0.6);
	vec3 col = base + neb * cloud * intensity * 0.95 + tint_a * dust * intensity * 0.35;
	col += vec3(0.9, 0.85, 1.0) * exp(-r * 9.0) * 0.18 * intensity;
	float s = stars(uv * vec2(aspect, 1.0), 60.0, t) + stars(uv * vec2(aspect, 1.0) + 3.3, 140.0, t * 1.3) * 0.6;
	col += vec3(0.85, 0.88, 1.0) * s;
	float vig = smoothstep(1.25, 0.35, length((uv - 0.5) * vec2(1.1, 1.0)));
	COLOR = vec4(col * mix(0.55, 1.0, vig), 1.0);
	}
}
"""

const MOODS = {"menu": [1.5, Vector2(0.60, 0.52)], "screen": [0.6, Vector2(0.82, 0.22)], "battle": [0.4, Vector2(0.42, 0.5)],
	"page": [0.0, Vector2(0.5, 0.5)], "home": [1.55, Vector2(0.66, 0.50)],
	"nebula": [1.05, Vector2(0.50, 0.42)]}   # battles: astralab's blue-teal nebula sky
# The home galaxy's colours (teal, blue, pale gold) and the default nebula's.
const HOME_TINTS = [Vector3(0.14, 0.60, 0.62), Vector3(0.20, 0.36, 0.98), Vector3(0.95, 0.82, 0.58)]
const NEBULA_TINTS = [Vector3(0.14, 0.30, 0.78), Vector3(0.10, 0.52, 0.62), Vector3(0.42, 0.30, 0.82)]
const TINTS = [Vector3(0.52, 0.26, 0.86), Vector3(0.18, 0.62, 0.78), Vector3(0.92, 0.48, 0.76)]   # page: astralab-style plain navy behind library, battles, studio and settings

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.BLACK
	var sh = Shader.new()
	sh.code = SHADER
	var m = ShaderMaterial.new()
	m.shader = sh
	material = m
	resized.connect(_on_resized)
	_on_resized()

func _on_resized():
	if material != null and size.y > 0:
		material.set_shader_parameter("aspect", size.x / size.y)

func set_mood(mood):
	if material == null or not MOODS.has(mood):
		return
	material.set_shader_parameter("intensity", MOODS[mood][0])
	material.set_shader_parameter("center", MOODS[mood][1])
	material.set_shader_parameter("page", 1.0 if mood == "page" else 0.0)
	material.set_shader_parameter("thin", 1.0 if mood == "home" else 0.0)
	var tints = HOME_TINTS if mood == "home" else (NEBULA_TINTS if mood == "nebula" else TINTS)
	for i in range(3):
		material.set_shader_parameter(["tint_a", "tint_b", "tint_c"][i], tints[i])
