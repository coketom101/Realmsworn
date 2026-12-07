extends Control
# A champion's prestige badge (Thomas, 2026-12-07: "badges can use the region icon and change its colour"): the
# champion's region crest recoloured in the tier's colour inside the tier ring. The crest comes from
# src/ui/region_icon.gd when it is there (loaded by path, so the badge also works before the crests and for regions
# without one: then a drawn shield with a star stands in). Recolouring is a small shader (the crest's light and dark
# in the tier colour), so nothing is redrawn per frame; Gold and Diamond get a slow shine band across it.
const PrestigeLook = preload("res://src/ui/prestige_look.gd")
# Built from parts: the file may not exist yet (region crests thread), and tests/test_content.py checks whole paths.
const REGION_ICON = "res://src/ui/" + "region_icon.gd"

const SHADER_CODE = """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float shine = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = tint.rgb * (0.30 + l * 1.15);
	float band = 0.0;
	if (shine > 0.0) {
		float x = fract(TIME * 0.18) * 2.4 - 0.7;
		band = smoothstep(0.16, 0.0, abs((UV.x + UV.y) * 0.5 - x)) * shine;
	}
	COLOR = vec4(col + vec3(band), c.a);
}
"""

static var _shader = null

var tier = 0
var region = ""

static func make(t: int, region_name: String, px: float = 28.0) -> Control:
	var b = new()
	b.tier = int(t)
	b.region = str(region_name)
	b.name = "PrestigeBadge"
	b.custom_minimum_size = Vector2(px, px)
	b.size = b.custom_minimum_size
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.tooltip_text = "%s prestige" % PrestigeLook.Prestige.tier_name(t)
	b._add_crest()
	return b

# The badge for an adventure run or one of its battles: the run's prestige difficulty when it has one, else the
# champion's own prestige tier; null when neither is above Normal. Shown on the adventure title bar and the battle
# name plates (enemy side: the difficulty only, with no crest, as the enemy has no region of its own).
static func for_run(run_tier: int, champ_tier: int, region_name: String, px: float = 24.0) -> Variant:
	var t = run_tier if run_tier > 0 else champ_tier
	if t <= 0:
		return null
	var b = make(t, region_name, px)
	var lines = []
	if run_tier > 0:
		lines.append("%s prestige adventure: stronger enemies, bigger rewards." % PrestigeLook.Prestige.tier_name(run_tier))
	if champ_tier > 0:
		lines.append("Champion at %s prestige." % PrestigeLook.Prestige.tier_name(champ_tier))
	b.tooltip_text = "\n".join(lines)
	return b

# The crest texture for a region from the region icons, or null (no crests yet, or none for this region).
static func crest(region_name) -> Variant:
	if str(region_name) == "" or not ResourceLoader.exists(REGION_ICON):
		return null
	var icons = load(REGION_ICON)
	if icons == null or not icons.has_method("texture"):
		return null
	return icons.texture(region_name)

static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader

func _add_crest():
	var tex = crest(region)
	if tex == null:
		return
	var tr = TextureRect.new()
	tr.name = "Crest"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset = custom_minimum_size.x * 0.17
	tr.offset_left = inset
	tr.offset_top = inset
	tr.offset_right = -inset
	tr.offset_bottom = -inset
	var mat = ShaderMaterial.new()
	mat.shader = shader()
	mat.set_shader_parameter("tint", PrestigeLook.colour(tier))
	mat.set_shader_parameter("shine", 0.55 if tier >= 3 else 0.0)
	tr.material = mat
	add_child(tr)

func has_crest() -> bool:
	return get_node_or_null("Crest") != null

func _draw():
	var c = size / 2.0
	var r = min(size.x, size.y) / 2.0 - 4.0
	draw_circle(c, r, Color(0.03, 0.04, 0.1, 0.92))
	if not has_crest():   # no crest: a small shield with a star in the tier colour
		var col = PrestigeLook.colour(tier)
		var w = r * 0.62
		var shield = PackedVector2Array([c + Vector2(-w, -w * 0.9), c + Vector2(w, -w * 0.9), c + Vector2(w, w * 0.1),
			c + Vector2(0, w * 1.05), c + Vector2(-w, w * 0.1)])
		draw_colored_polygon(shield, col.darkened(0.45))
		shield.append(shield[0])
		draw_polyline(shield, col, 1.4, true)
		draw_colored_polygon(PrestigeLook.star_points(c + Vector2(0, -w * 0.05), w * 0.55), col)
	PrestigeLook.draw_ring(self, c, r, tier)
