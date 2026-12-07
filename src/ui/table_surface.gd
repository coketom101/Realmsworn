extends PanelContainer
# One band of the battle table (a back row or an attack lane), drawn as part of a painted table rather than as a
# framed box: the band fades out towards its ends and carries a soft glowing edge on the side that faces the
# centre line, tinted for its owner. No placeholder words: an empty row is simply empty table.

var tint = Color("#7387f2")    # the owner's colour (board look: "mine" / "foe")
var fill = Color("#080d24")    # the band's base colour (board look: "back_bg" / "lane_bg")
var back = true                # back row (bench) or attack lane
var edge_down = false          # the centre line is below this band (the enemy's bands)

const FOE_RIM = Color("#3f9fd6")
const OWN_RIM = Color("#dcae52")
const UITheme = preload("res://src/ui/ui_theme.gd")

func setup(tint_value, fill_value, is_back, centre_below):
	tint = tint_value
	fill = fill_value
	back = is_back
	edge_down = centre_below
	var s = StyleBoxEmpty.new()
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	add_theme_stylebox_override("panel", s)
	return self

# Realmsworn 2.0 (astralab's table): each back row is a framed glass panel, a rounded box with a thin rim in
# the owner's colour over a dark see-through fill; the attack lanes stay open sky between them.
func _draw():
	var w = size.x
	var h = size.y
	if w <= 2 or h <= 2 or not back:
		return
	var box = StyleBoxFlat.new()
	box.bg_color = Color(fill.lerp(Color("#0a1434"), 0.5), 0.62)
	# astralab rims the enemy's row in sky blue and yours in gold (the board look's colour shows through a little)
	var rim = tint.lerp(FOE_RIM if edge_down else OWN_RIM, 0.25 if UITheme.sweetheart else 0.92)   # Girlfriend mode: the pink shows
	box.border_color = Color(rim, 0.85)
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(rim, 0.16)   # a faint glow of the rim colour
	box.shadow_size = 10
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	# a brighter line on the edge that faces the centre line
	var ey = h - 1.5 if edge_down else 1.5
	draw_line(Vector2(10, ey), Vector2(w - 10, ey), Color(rim.lightened(0.25), 0.6), 1.5, true)
