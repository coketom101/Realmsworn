extends ColorRect
# Living cards: a light layer drawn over a card by a small shader, so it costs the processor nothing per frame
# (no redraws of the card itself). Champions and rarer cards get more of it:
#   shimmer  a band of light that sweeps across the picture every few seconds (foil; rainbow on epic/legendary)
#   glow     the frame breathes with the card's own colour
#   motes    sparks drift up through the picture
#   pointer  in the full card view the shine follows the mouse or finger instead of sweeping (a tilting foil card)
# Settings "card_motion": "all" (every card shimmers a little), "special" (champions and rare cards, the default)
# or "off". Reduce motion keeps the glow but stops everything that moves.
# All of it is code-drawn: no pictures, no AI art.

const TINTS = {"champion": Color("#ffd36a"), "legendary": Color("#ffc95a"), "epic": Color("#c88cff"),
	"rare": Color("#7cc0ff"), "common": Color("#dfe8ff")}

const GILDED_TINT = Color("#ffd264")
static var level = "special"   # settings "card_motion" (main.apply_settings)
static var still = false       # Reduce motion: glow only, nothing moves

const SHADER_CODE = """
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 card_size = vec2(150.0, 210.0);
uniform float radius = 10.0;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float shimmer = 0.5;
uniform float holo = 0.0;
uniform float glow = 0.0;
uniform float motes = 0.0;
uniform float art_bottom = 0.7;
uniform float seed = 0.0;
uniform float period = 6.0;
uniform float still = 0.0;
uniform vec2 pointer = vec2(-1.0, -1.0);

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 rainbow(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 px = UV * card_size;
	float d = box(px - card_size * 0.5, card_size * 0.5 - 1.0, radius);
	float inside = clamp(-d, 0.0, 1.0);
	float t = (TIME + seed * 13.0) * (1.0 - still);
	vec3 col = vec3(0.0);
	// The frame breathes.
	float pulse = 0.7 + 0.3 * sin(t * 1.7);
	float rim = exp(-max(-d, 0.0) / (3.0 + 3.0 * pulse)) * inside;
	col += tint.rgb * rim * glow * pulse * 0.9;
	// Light only crosses the picture, never the rules text.
	float art = inside * (1.0 - smoothstep(art_bottom - 0.05, art_bottom + 0.01, UV.y));
	float diag = (px.x + px.y * 0.45) / (card_size.x + card_size.y * 0.45);
	float phase = fract(t / period) * 2.4 - 0.7;
	if (pointer.x >= 0.0) {
		phase = mix(-0.1, 1.1, pointer.x * 0.7 + pointer.y * 0.3);
	}
	float band = exp(-pow((diag - phase) / 0.11, 2.0)) + 0.45 * exp(-pow((diag - phase + 0.2) / 0.04, 2.0));
	vec3 foil = mix(tint.rgb, rainbow(diag * 1.7 + phase * 0.6 + UV.y * 0.4), holo);
	col += foil * band * shimmer * art * 0.7 * (1.0 - still);
	// Sparks rising through the picture.
	if (motes > 0.0) {
		float cell = max(card_size.x / 11.0, 9.0);
		vec2 g = px / cell + vec2(0.0, t * 0.55);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float h = hash(id + seed);
		if (h > 0.7) {
			vec2 c = vec2(hash(id + 1.37), hash(id + 2.71)) * 0.6 + 0.2;
			c.x += 0.12 * sin(t * 1.3 + h * 30.0);
			float dd = length(f - c);
			float twinkle = 0.55 + 0.45 * sin(t * 3.1 + h * 47.0);
			float fade = smoothstep(0.02, 0.25, UV.y) * art;
			float core = smoothstep(0.09, 0.0, dd);
			float halo = smoothstep(0.3, 0.0, dd) * 0.35;
			col += mix(tint.rgb, vec3(1.0), 0.5) * (core * 1.4 + halo) * twinkle * motes * fade * (1.0 - still);
		}
	}
	COLOR = vec4(col, 1.0);
}
"""

static var _shader = null

static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader

# How much a card shines: {} for none, else {tint, shimmer, holo, glow, motes}. `hero` is the full card view,
# where every card shines and champions most of all.
static func style_for(info: Dictionary, hero = false, motion = "") -> Dictionary:
	var lvl = level if motion == "" else motion
	if lvl == "off" or info.is_empty() or info.get("back", false) or info.get("art_only", false) or info.get("tile", false):
		return {}
	if bool(info.get("gilded", false)):
		# a Gilded copy (src/adventure/gilded.gd): a strong gold foil band and a glowing rim, whatever its rarity
		var g = {"shimmer": 0.95, "holo": 0.0, "glow": 0.75, "motes": 0.5, "tint": GILDED_TINT}
		if hero:
			g["motes"] = 0.7
		return g
	var tier = "champion" if str(info.get("kind", "")) == "champion" else str(info.get("rarity", "common"))
	if not TINTS.has(tier):
		tier = "common"
	var s = {}
	match tier:
		"champion":
			s = {"shimmer": 0.75, "holo": 0.25, "glow": 0.8, "motes": 0.65}
		"legendary":
			s = {"shimmer": 0.8, "holo": 0.6, "glow": 0.5, "motes": 0.45}
		"epic":
			s = {"shimmer": 0.65, "holo": 0.45, "glow": 0.35, "motes": 0.0}
		"rare":
			s = {"shimmer": 0.45, "holo": 0.0, "glow": 0.0, "motes": 0.0}
		_:
			if not hero and lvl != "all":
				return {}
			s = {"shimmer": 0.28, "holo": 0.0, "glow": 0.0, "motes": 0.0}
	if hero:
		s["shimmer"] = max(0.55, s["shimmer"])
		s["glow"] = max(0.3, s["glow"])
		s["motes"] = max(0.3, s["motes"])
	s["tint"] = TINTS[tier]
	return s

# A per-card number 0-1 so cards on one screen do not all sweep at the same moment.
static func seed_of(info: Dictionary) -> float:
	return float(abs(hash(str(info.get("id", info.get("name", ""))))) % 1000) / 1000.0

func apply(s: Dictionary, seed_value: float):
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	var m = ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("tint", s["tint"])
	m.set_shader_parameter("shimmer", s["shimmer"])
	m.set_shader_parameter("holo", s["holo"])
	m.set_shader_parameter("glow", s["glow"])
	m.set_shader_parameter("motes", s["motes"])
	m.set_shader_parameter("seed", seed_value)
	m.set_shader_parameter("period", 4.5 + seed_value * 2.5)
	m.set_shader_parameter("still", 1.0 if still else 0.0)
	material = m
	set_meta("style", s)

# Keeps the layer on the card: its size, corner radius and where the picture ends (the name banner).
func fit(card_size: Vector2, radius: float, art_bottom: float):
	position = Vector2.ZERO
	size = card_size
	if material != null:
		material.set_shader_parameter("card_size", card_size)
		material.set_shader_parameter("radius", radius)
		material.set_shader_parameter("art_bottom", clamp(art_bottom, 0.2, 1.0))

# The full card view moves the foil with the pointer (0-1 across the card), or back to sweeping with (-1, -1).
func follow(at: Vector2):
	if material != null:
		material.set_shader_parameter("pointer", at)
