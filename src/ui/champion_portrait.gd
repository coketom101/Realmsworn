extends Button
# A champion as a tall portrait for the adventure champion choice (PoC look and feel, part 5, 2026-12-06): the
# picture cut around the face, the name on a dark band, the level in a badge and six star pips, the way card
# roguelikes show their roster. Drawn in code, our own frame. Hover or long-press for the gameplan tooltip; the
# full card opens with the card view (meta zoom_card).
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")
const PrestigeBadge = preload("res://src/ui/prestige_badge.gd")
const WinSeal = preload("res://src/ui/win_seal.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")
const FavHeart = preload("res://src/ui/fav_heart.gd")
const SIZE = Vector2(132, 184)
const STAR_MAX = 6

var champ_name = ""
var art_file = ""
var level = 1
var stars = 0
var locked = false
var region_colour = UITheme.GOLD
var region = ""   # the champion's region: its crest sits top right and its colour edges the frame
var prestige_tier = 0   # after a prestige: pips in the tier's colours, a tier frame and the region-crest badge
var win_best = {}   # the hardest adventure won (WinMarks.champion_best): a seal with its difficulty, bottom right
var win_text = ""   # added under the tooltip
var is_new = false   # unlocked since you last opened its page (Progression.new_champions): a NEW ribbon, top left
var rating = ""   # the letter of its overall power (champion_ratings.gd), under the star pips on the left
var favourite = false   # one of your favourites (favourites.gd): a heart under the crest
var bare = false   # the picture and frame only, for a place that shows the name, level and stars beside it
var _tex = null   # held here: the shared picture cache may drop it while this portrait still draws it

func setup(name_text, picture, level_value, star_count, is_locked, colour = UITheme.GOLD) -> Button:
	champ_name = str(name_text)
	art_file = str(picture)
	level = int(level_value)
	stars = clamp(int(star_count), 0, STAR_MAX)
	locked = is_locked
	region_colour = colour
	text = ""
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = SIZE
	size = SIZE
	clip_contents = true
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	return self

# Shows the champion's region (crest top right, frame in the region's colour).
func with_region(region_name) -> Button:
	region = str(region_name)
	if region != "":
		region_colour = RegionIcon.colour(region)
	return self

# Prestige (2026-12-07): lit = main stars lit again at this tier; the badge is the region crest in the tier colour.
func set_prestige(tier: int, lit: int, region_name: String) -> Button:
	prestige_tier = int(tier)
	if prestige_tier <= 0:
		return self
	stars = clamp(int(lit), 0, STAR_MAX)
	var b = PrestigeBadge.make(prestige_tier, region_name, 30.0)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.position = Vector2(SIZE.x - 3 - 32, SIZE.y - 3 - 30 - 32)
	add_child(b)
	queue_redraw()
	return self

# Where the favourites' heart sits on a portrait of this size: under the region's crest.
static func heart_at(box: Vector2) -> Vector2:
	return Vector2(box.x - 16, 60)

# The part of a picture that holds a face: a square from the upper middle (pictures are portrait-shaped cards).
static func face_rect(tex_size: Vector2, box: Vector2) -> Rect2:
	var aspect = box.x / max(1.0, box.y)
	var w = tex_size.x * 0.86
	var h = w / aspect
	if h > tex_size.y * 0.92:
		h = tex_size.y * 0.92
		w = h * aspect
	return Rect2(Vector2((tex_size.x - w) / 2.0, tex_size.y * 0.04), Vector2(w, h))

func _draw():
	var r = Rect2(Vector2.ZERO, size)
	var hot = is_hovered() and not locked
	var inner = r.grow(-3)
	draw_rect(r, Color("#05070f"))
	var tex = _picture()
	var art_box = Rect2(inner.position, Vector2(inner.size.x, inner.size.y - (0 if bare else 30)))
	if tex != null:
		var src = face_rect(tex.get_size(), art_box.size)
		draw_texture_rect_region(tex, art_box, src, Color(0.42, 0.42, 0.48) if locked else (Color(1.12, 1.1, 1.05) if hot else Color.WHITE))
	else:
		draw_rect(art_box, Color(region_colour.darkened(0.7), 1.0))
	if bare:
		_frame(r, hot)
		return
	# shade towards the name band
	for i in range(10):
		var y = art_box.end.y - 50 + i * 5
		draw_rect(Rect2(art_box.position.x, y, art_box.size.x, 5), Color(0.01, 0.01, 0.04, 0.08 * i))
	# name band
	var band = Rect2(inner.position.x, inner.end.y - 30, inner.size.x, 30)
	draw_rect(band, Color("#070a1a"))
	draw_line(band.position, Vector2(band.end.x, band.position.y), Color(region_colour, 0.8), 1.5)
	var font = UITheme.ui_font(600, 1)
	if font == null:
		font = get_theme_default_font()
	var fs = 13
	var nm = champ_name.to_upper()
	while fs > 9 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > band.size.x - 8:
		fs -= 1
	var tw = min(font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, band.size.x - 8)
	draw_string(font, Vector2(band.get_center().x - tw / 2, band.position.y + 15 + fs * 0.35), nm, HORIZONTAL_ALIGNMENT_LEFT,
		band.size.x - 8, fs, UITheme.FAINT if locked else UITheme.GOLD_BRIGHT)
	# star pips along the top
	var pip_y = inner.position.y + 10
	var step = 13.0
	var x0 = inner.get_center().x - step * (STAR_MAX - 1) / 2.0
	draw_rect(Rect2(x0 - 10, pip_y - 8, step * (STAR_MAX - 1) + 20, 16), Color(0, 0, 0, 0.45))
	for i in range(STAR_MAX):
		var c = Vector2(x0 + i * step, pip_y)
		if prestige_tier > 0:
			var pc = PrestigeLook.colour(prestige_tier if i < stars else prestige_tier - 1)
			_star(c, 5.2, pc if i < stars else pc.darkened(0.4))
		else:
			_star(c, 5.2, UITheme.GOLD_BRIGHT if i < stars else Color(1, 1, 1, 0.18))
	# the region's crest, under the star pips on the right
	if region != "":
		RegionIcon.draw_crest(self, Vector2(inner.end.x - 13, inner.position.y + 32), 10.5, region)
	if favourite:
		FavHeart.draw_heart(self, heart_at(size), 8.0)
	if rating != "":
		RatingParts.draw_tier(self, Vector2(inner.position.x + 14, inner.position.y + (52 if is_new and not locked else 32)), 10.0, rating)
	# level badge, or a lock
	var bc = Vector2(inner.position.x + 17, inner.end.y - 46)
	draw_circle(bc, 15, Color("#070a1a"))
	draw_arc(bc, 15, 0, TAU, 28, UITheme.FAINT if locked else UITheme.GOLD, 2.0, true)
	if locked:
		draw_rect(Rect2(bc + Vector2(-6, -1), Vector2(12, 9)), UITheme.FAINT)
		draw_arc(bc + Vector2(0, -2), 4.5, PI, TAU, 12, UITheme.FAINT, 2.0, true)
	else:
		var lv = str(level)
		var lf = UITheme.ui_font(600, 0)
		if lf == null:
			lf = font
		var lw = lf.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(lf, bc + Vector2(-lw / 2, 5), lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# win seal: the hardest adventure this champion has beaten
	if not win_best.is_empty() and not locked:
		WinSeal.draw(self, Vector2(inner.end.x - 17, inner.end.y - 46), 14.0, int(win_best.get("tier", 1)),
			str(win_best.get("difficulty", "")), bool(win_best.get("nightmare", false)))
	_frame(r, hot)
	if is_new and not locked:
		_new_ribbon(inner)

# NEW in a gold ribbon over the top left corner (UI pass 59: a champion the unlock ladder just opened).
func _new_ribbon(inner):
	var font = UITheme.ui_font(600, 1)
	if font == null:
		font = get_theme_default_font()
	var fs = 11
	var tw = font.get_string_size("NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box = Rect2(inner.position + Vector2(0, 20), Vector2(tw + 16, 17))
	draw_rect(box, UITheme.GOLD_BRIGHT)
	draw_colored_polygon(PackedVector2Array([Vector2(box.end.x, box.position.y), Vector2(box.end.x + 7, box.position.y),
		Vector2(box.end.x, box.end.y)]), UITheme.GOLD_BRIGHT)
	draw_string(font, Vector2(box.position.x + 8, box.position.y + 13), "NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1a1004"))

func _frame(r, hot):
	if prestige_tier > 0 and not hot:   # the tier's colour round the frame, with its glow
		draw_rect(r.grow(-3), Color(PrestigeLook.glow(prestige_tier), 0.55), false, 3.0)
		draw_rect(r.grow(-1), PrestigeLook.colour(prestige_tier), false, 2.2)
	else:
		draw_rect(r.grow(-1), Color(UITheme.GOLD_BRIGHT, 0.95) if hot else Color(region_colour, 0.35 if locked else 0.75), false, 2.0 if hot else 1.5)
	if hot:
		draw_rect(r.grow(-4), Color(UITheme.GOLD, 0.35), false, 1.0)

# The "small" copy (enough for a portrait), decoded on a worker thread while on screen; redraws once it is ready.
func _picture() -> Variant:
	if _tex != null or art_file == "":
		return _tex
	CardWidget.pending_art = false
	_tex = CardWidget.card_texture(art_file, CardWidget.SMALL_CARD_UP_TO, is_inside_tree())
	if _tex == null and CardWidget.pending_art:
		set_process(true)
	return _tex

func _ready():
	set_process(false)

func _process(_delta):
	CardWidget.pending_art = false
	_tex = CardWidget.card_texture(art_file, CardWidget.SMALL_CARD_UP_TO, true)
	if _tex != null or not CardWidget.pending_art:
		set_process(false)
		queue_redraw()

func _star(c, rad, col):
	var pts = PackedVector2Array()
	for k in range(10):
		var a = -PI / 2 + k * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (rad if k % 2 == 0 else rad * 0.45))
	draw_colored_polygon(pts, col)

# The tooltip with the win mark's line under it.
func _get_tooltip(_at_position: Vector2) -> String:
	return tooltip_text if win_text == "" or tooltip_text == "" else tooltip_text + "\n" + win_text
