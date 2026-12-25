extends Control
# The part of a resting hand card that shows above the screen's edge says what the card is: its name on a ribbon
# under the cost gem and, for units, its Power and Health in the top right corner. The hand sits low (most of each
# card is below the edge), so without it a card could only be told apart by its picture (Thomas, 0.40 phone
# playtest: "I can not read any of my cards from a glance"). Hidden while the card is lifted (hovered), when the
# whole card shows. Main._fill_hand adds one to each hand card outside the opening hand.
const UITheme = preload("res://src/ui/ui_theme.gd")
const KeywordRow = preload("res://src/ui/keyword_row.gd")
const ICON = 21.0      # a keyword's icon under the ribbon

const TOP = 0.165      # top of the name ribbon, as a share of the card's height (just under the cost gem)
const RIBBON_H = 0.14  # ribbon height, share of the card's height
const NAME_SIZE = 14   # name font size at the hand's card size (shrinks to fit, never below MIN_SIZE)
const MIN_SIZE = 10
# Ribbon colours of the card kinds that are not units (the same as their card frames, card_widget.gd)
const KIND_COLOURS = {"burst": Color("#ffb54a"), "fast": Color("#b88cff"), "slow": Color("#5c9bff"), "focus": Color("#3fd6c4"),
	"equipment": Color("#5fd0a8"), "landmark": Color("#e08a4a")}

var info = {}
var room = 0.0   # width of the card not covered by the next card in the hand (the whole card for the last one)
var spine = false   # the name runs up the uncovered strip instead (a crowded upright hand that shows whole cards)
const SPINE_BELOW = 0.85   # a hand step under this share of the card width gets spines (the name is centred: a card
                           # mostly under the next shows only its first letters)
const SPINE_W = 22.0
const SPINE_TOP = 0.30    # the spine runs from here (under the cost gem and the picture's top) ...
const SPINE_END = 0.94    # ... to here, as shares of the card's height

func setup(card_info: Dictionary, card_size: Vector2, open_w = -1.0, as_spine = false):
	name = "HandPeek"
	info = card_info
	spine = as_spine
	room = card_size.x if open_w <= 0.0 else min(card_size.x, float(open_w))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = card_size
	set_notify_transform(true)
	return self

# The hand glides up on your move: what the ribbon and the card draw depends on how much of the card is on the screen,
# so both are drawn again when that changes on the way (a lone keyword stayed away from a card drawn too early).
var _on_screen = []

func _notification(what):
	if what != NOTIFICATION_TRANSFORM_CHANGED or spine or not visible or not is_inside_tree():
		return
	var card = get_parent()
	if card == null or not card.has_method("row_is_cut"):
		return
	var now = [own_name_shows(), card.row_is_cut()]
	if now != _on_screen:
		_on_screen = now
		queue_redraw()
		card.queue_redraw()

# The name as drawn and its font size: shrunk to fit the ribbon, else cut with "…".
static func fit_name(font: Font, text: String, width: float) -> Array:
	var fs = NAME_SIZE
	while fs > MIN_SIZE and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	var shown = text
	while shown.length() > 1 and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		shown = shown.substr(0, shown.length() - 2).strip_edges() + "…"
	return [shown, fs]

func ribbon_rect() -> Rect2:
	return Rect2(3, size.y * TOP, room - 6, size.y * RIBBON_H)

# True when the card's own name plate is already on the screen (a tall PC window shows more of a resting hand): the
# ribbon would print the name a second time (UI review 2026-12-11).
func own_name_shows() -> bool:
	var card = get_parent()
	if card == null or not card is Control or not is_inside_tree():
		return false
	var astral = card.get("astral")
	if not astral is Dictionary or not astral.has("name_y"):
		return false
	var bottom = card.get_global_transform() * Vector2(card.size.x / 2.0, float(astral["name_y"]) + card.size.y * 0.04)
	return bottom.y < get_viewport_rect().size.y - 2.0

func spine_rect() -> Rect2:
	return Rect2(room - 4.0 - SPINE_W, size.y * SPINE_TOP, SPINE_W, size.y * (SPINE_END - SPINE_TOP))

func _draw():
	var font = UITheme.ui_font(600, 0)
	if font == null:
		font = get_theme_default_font()
	if spine:
		_draw_spine(font)
		return
	if own_name_shows():
		return
	var r = ribbon_rect()
	var kind = kind_of(info)
	var tint = KIND_COLOURS.get(kind, Color())
	if kind == "unit":
		draw_rect(r, Color(0.02, 0.03, 0.08, 0.86))
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Color(UITheme.GOLD, 0.7), 1.5)
		draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Color(UITheme.GOLD, 0.35), 1.0)
	else:
		# spells, equipment and landmarks: a ribbon in their own colour and a tag under it saying what they are
		# (Thomas, 0.40: spells were hard to tell from units in the hand)
		draw_rect(r, Color(tint.darkened(0.62), 0.94))
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), Color(tint, 0.16))
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), tint, 2.0)
		draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Color(tint, 0.8), 1.5)
		_draw_tag(font, tag_of(info), tint, Vector2(r.get_center().x, r.end.y + 1))
	_draw_keywords(r)
	var fitted = fit_name(font, str(info.get("name", "")), r.size.x - 8)
	var fs = int(fitted[1])
	var tw = font.get_string_size(fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base = r.position.y + r.size.y / 2 + font.get_ascent(fs) * 0.36
	var at = Vector2(r.position.x + (r.size.x - tw) / 2, base)
	draw_string_outline(font, at, fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
	draw_string(font, at, fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.99, 0.96, 0.88))
	# Power | Health for units (bonuses for equipment), beside the cost gem (the right corner may be under the next card)
	if info.has("power") and info.has("health") and kind in ["unit", "equipment"]:
		var sf = 15
		var p = str(info["power"])
		var h = str(info["health"])
		if kind == "equipment":
			p = "+" + p
			h = "+" + h
		var pw = font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, sf).x
		var hw = font.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, sf).x
		var gap = 9.0
		var pill_w = pw + hw + gap + 14
		var pill = Rect2(max(size.y * 0.19, room - 6 - pill_w), 5, pill_w, 22)
		draw_style_box(_pill(), pill)
		var y = pill.position.y + pill.size.y / 2 + font.get_ascent(sf) * 0.36
		var x = pill.position.x + 7
		var pcol = Color("#ffc46b") if int(info["power"]) <= int(info.get("base_power", info["power"])) else UITheme.good()
		var hcol = Color("#ff8a80")
		if info.get("damaged", false):
			hcol = UITheme.bad().lightened(0.3)
		elif int(info["health"]) > int(info.get("base_health", info["health"])):
			hcol = UITheme.good()
		draw_string(font, Vector2(x, y), p, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, pcol)
		draw_line(Vector2(x + pw + gap / 2, pill.position.y + 5), Vector2(x + pw + gap / 2, pill.end.y - 5), Color(1, 1, 1, 0.35), 1.0)
		draw_string(font, Vector2(x + pw + gap, y), h, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, hcol)

# The keywords as icons under the ribbon (and its tag), while the card's own row is still below the screen's edge.
func _draw_keywords(ribbon: Rect2):
	var card = get_parent()
	if card == null or not card.has_method("row_is_cut") or not card.row_is_cut():
		return
	var own = card.hand_row()
	var p = KeywordRow.plan(own["entries"].size(), ribbon.size.x - 4.0, ICON, ICON - 5.0, 3.0)
	var top = ribbon.end.y + (20.0 if tag_of(info) != "" else 4.0)
	if (card.get_global_transform() * Vector2(0, top + p["d"])).y > get_viewport_rect().size.y + 2.0:
		return   # no room for them either (the sideways phone's hand during a fight)
	KeywordRow.draw(self, own["entries"], p, Rect2(ribbon.position.x + 2.0, top, ribbon.size.x - 4.0, p["d"]))

# The spine: a dark band down the right of the strip that shows, in the card kind's colour, with the name reading
# upwards (shrunk to fit the band's length, else cut with "…").
func _draw_spine(font: Font):
	var r = spine_rect()
	if r.size.x <= 4.0 or r.size.y <= 20.0:
		return
	var kind = kind_of(info)
	var tint = UITheme.GOLD if kind == "unit" else KIND_COLOURS.get(kind, UITheme.GOLD)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.86) if kind == "unit" else Color(tint.darkened(0.66), 0.92)
	sb.border_color = Color(tint, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	draw_style_box(sb, r)
	var fitted = fit_name(font, str(info.get("name", "")).to_upper(), r.size.y - 12.0)
	var fs = int(fitted[1])
	var tw = font.get_string_size(fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# turn the canvas a quarter left about the band's centre and write along it
	var c = r.get_center()
	draw_set_transform(c, -PI / 2.0, Vector2.ONE)
	var at = Vector2(-tw / 2.0, font.get_ascent(fs) * 0.36)
	draw_string_outline(font, at, fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
	draw_string(font, at, fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.99, 0.96, 0.88))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# What the card is, for the ribbon: "unit" (units and champions), "burst"/"fast"/"slow"/"focus" (spells),
# "equipment" or "landmark".
static func kind_of(card_info: Dictionary) -> String:
	var t = str(card_info.get("type", "unit"))
	if card_info.get("kind", "") == "champion" or t == "unit":
		return "unit"
	if t == "spell":
		# the screens' card info names the speed in its subtitle ("Burst spell"), card data in "speed"
		var sp = str(card_info.get("speed", "")).to_lower()
		if not KIND_COLOURS.has(sp):
			sp = str(card_info.get("subtitle", "")).to_lower().get_slice(" ", 0)
		return sp if KIND_COLOURS.has(sp) else "slow"
	return t if KIND_COLOURS.has(t) else "unit"

# The tag under a non-unit's ribbon: "BURST SPELL", "EQUIPMENT", "LANDMARK"; "" for units.
static func tag_of(card_info: Dictionary) -> String:
	var kind = kind_of(card_info)
	if kind == "unit":
		return ""
	if kind in ["equipment", "landmark"]:
		return kind.to_upper()
	return kind.to_upper() + " SPELL"

func _draw_tag(font: Font, text: String, tint: Color, top_mid: Vector2):
	if text == "":
		return
	var fs = 11
	var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w = min(tw + 16, room - 10)
	var rect = Rect2(top_mid.x - w / 2, top_mid.y, w, 17)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(tint, 0.92)
	sb.set_corner_radius_all(4)
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	draw_style_box(sb, rect)
	draw_string(font, Vector2(rect.get_center().x - min(tw, w - 6) / 2, rect.position.y + 8.5 + font.get_ascent(fs) * 0.36), text,
		HORIZONTAL_ALIGNMENT_LEFT, w - 6, fs, Color(0.03, 0.03, 0.08))

func _pill() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.88)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(11)
	return sb
