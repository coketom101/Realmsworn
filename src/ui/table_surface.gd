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

# PoC layout (2026-12-08): the framed table under the battle (src/ui/battle_table.gd) draws the shelves and the
# field; this band only holds its row and keeps the owner's colour for the shelf's rim.
func _draw():
	pass
