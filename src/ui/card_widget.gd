extends Button
# A drawn card in the game's own full-art style. The picture (or the painted procedural scene) fills the
# card; the name sits on a banner across the lower part with Power and Health set into its ends, and the
# rules text is laid over a dark veil below it. Each card type has its own frame:
#   units      steel frame, full art
#   champions  gold double frame, crest and corner flourishes, full art
#   spells     the picture sits in a pointed arch whose keystone and frame show the speed (colour and glyph)
#   landmarks  the picture sits behind a battlement skyline
#   equipment  the picture sits in a shield
# Compact cards keep the art, the name banner, keywords and big stats, without rules text.
# Board tiles (compact cards with info.tile: units and landmarks on the battle board) come in two shapes. In a back
# row a unit is a small card: its picture, its name, Power and Health on the edge that faces the centre line
# (info.stats_edge "top" or "bottom") and a few keyword icons on the other edge. In the battle lane it becomes the
# wide full-art card (info.full_art): the picture cropped wide around its subject (art_focus), the name and a short
# rules text, bigger stats, every keyword, status and item icon, and a champion's level. Both show each keyword's
# own look (keyword_fx.gd) on and around the picture.
# info: name, cost, power, health, kind, type, text, keywords, id, base_power, base_health, base_cost, damaged,
#       countdown, status, subtitle, speed, items, art, art_file, back (draw the card back instead), art_only,
#       tile, full_art, stats_edge, keyword_ids, fx_status, level (board tiles).
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardText = preload("res://src/ui/card_text.gd")

const FRAME_COLORS = {"unit": Color("#9aa6d8"), "champion": Color("#e2b85a"), "spell": Color("#5aa0ff"),
	"equipment": Color("#5fd0a8"), "landmark": Color("#e08a4a")}
# Spell frames by speed. Each speed also has its own keystone glyph, so colour is never the only cue.
const SPEED_COLORS = {"burst": Color("#ffb54a"), "fast": Color("#b88cff"), "slow": Color("#5c9bff"), "focus": Color("#3fd6c4")}
# Sky palettes for the art: [top, horizon, glow]
const Motifs = preload("res://src/ui/art_motifs.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
const FrameAccents = preload("res://src/ui/frame_accents.gd")
const CardFrame = preload("res://src/ui/card_frame.gd")   # the frame of each region and the trim of each rarity
const GildedLook = preload("res://src/ui/gilded_look.gd")   # Gilded copies (src/adventure/gilded.gd)
const KeywordFx = preload("res://src/ui/keyword_fx.gd")
const CardShine = preload("res://src/ui/card_shine.gd")
const Motion = preload("res://src/ui/astral_motion.gd")
const CardWeight = preload("res://src/ui/card_weight.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")
const KeywordRow = preload("res://src/ui/keyword_row.gd")
const FusedLook = preload("res://src/ui/fused_look.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const HAND_HOVER_SCALE = 1.45   # astralab's hand card grows to about 1.45x as it lifts (0.24 s)
const HAND_HOVER_TIME = 0.24
const SKIES = {"unit": [Color("#141a3e"), Color("#5b4a8a"), Color("#d8b8ff")],
	"champion": [Color("#2a1a12"), Color("#b8742c"), Color("#ffe2a0")],
	"spell": [Color("#06143a"), Color("#2d6fb8"), Color("#b8e4ff")],
	"equipment": [Color("#06201e"), Color("#2f8a74"), Color("#c0ffe8")],
	"landmark": [Color("#24100a"), Color("#a8502a"), Color("#ffc890")]}
const MARK_COLORS = {"playable": Color(0.40, 0.95, 0.55), "selected": Color("#e2b85a"), "target": Color(0.40, 0.82, 1.0),
	"committed": Color(1.0, 0.55, 0.18)}
const VEIL = Color(0.02, 0.03, 0.09)

# The card back you wear (Cosmetics card_back look: body, glow, frame colours, sigil, lattice); main.apply_cosmetics
# sets it. Empty = the classic Starlit Sigil.
static var back_style = {}
static var lane_text = false    # the wide lane card also shows a short rules text (settings "lane_text")
static var keyword_names = []   # every loaded keyword's name, for highlighting rules text (main.reload_content)

var info = {}
var back_override = null   # a card back look for this card only (Cosmetics screen swatches)
var mark = "none"
var compact = false    # board units: no rules text, bigger stats
var tile = false       # a board tile: picture, stats and keyword looks only (see the top of this file)
var wide = false       # a board tile in the battle lane: the wide full-art card (info.full_art)
var fx_styles = []     # the keyword looks this tile shows (KeywordFx.styles_for)
var fx_time = 0.0      # seconds the keyword looks have been moving
var _fx_seed = 0
var _fx_wait = 0.0
var dim = false
var text_label
var name_label         # hidden: holds the shown name for code that reads it (the name is drawn in _draw)
var panel_top = 0.0    # where the name banner's centre sits; the art shows above it
var _name_size = 12
var _name_lines = []   # the name split over two lines when one line would be too small to read
var _art_cache = null  # [size, kind, polys...] recomputed when size changes
var _shown_key = ""    # the picture this card last drew ("tier|path") and its texture: the card keeps it even
var _shown_tex = null  # after the shared cache lets it go, so it never re-asks for a picture it already shows
var stat_pop = 0.0:    # 0..1 swell of the health badge as a hit lands (battle_fx.gd)
	set(v):
		stat_pop = v
		queue_redraw()
var buff_pop = Vector2.ZERO:   # 0..1 swell and green glow of the Power (x) and Health (y) badges as a buff lands
	set(v):
		buff_pop = v
		queue_redraw()
var buff_tint = Color(0.5, 1.0, 0.55)   # the glow's colour: the region of what gave the buff (battle_juice)
var lift_home = null   # hand cards: where the card rests; hovering raises it, straight and in front
var lift_by = 16.0      # hand cards: how far hovering raises it
var small_lift = false  # the opening hand: a small lift and a slight grow instead of the hand's 1.45x
var lift_rot = 0.0
var held = false       # being dragged: hover does not move it
var _lift_tween = null
var shine = null       # the light layer of a champion or rarer card (card_shine.gd), made once the card is on screen
var hero = false       # the big card of the full card view: shines whatever its rarity (card_zoom.gd)
var art_pan = Vector2.ZERO   # -1..1: the picture slides inside its frame (the full card view's parallax)
var art_zoom = 1.0           # the picture is drawn this much bigger than its frame (room for art_pan)

# ---------- 3D feel of a lifted hand card (tilt toward the pointer, picture parallax, foil, shadow) ----------
const TILT_LEAN = 3.0       # degrees the card leans as the pointer moves to its edge
const TILT_SQUEEZE = 0.05   # how much narrower it looks as it turns (a card turning about its upright axis)
const TILT_ZOOM = 1.1       # the picture is drawn this much bigger so it can slide inside the frame
const TILT_SHADOW = 0.55    # how high the lifted card's shadow says it is (0 on the table, 1 high up)
var _tilting = false
var _tilt_back = false      # easing back to flat after the pointer left
var _tilt_at = Vector2(0.5, 0.5)    # the pointer on the card, 0..1
var _tilt_now = Vector2(0.5, 0.5)   # where the tilt has got to (it follows the pointer smoothly)
var _tilt_shadow = null

const TILT_MIN_W = 110.0   # cards narrower than this (deck rows, small lists) keep the plain hover

func _tilt_begin():
	if UITheme.reduced_motion or info.get("back", false):
		return
	_tilting = true
	_tilt_back = false
	art_zoom = TILT_ZOOM
	if _tilt_shadow == null or not is_instance_valid(_tilt_shadow):
		_tilt_shadow = CardWeight.Shadow.new()
		_tilt_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tilt_shadow.show_behind_parent = true
		add_child(_tilt_shadow)
	_tilt_shadow.size = size
	# a dear hand card is held up lower over the table than a cheap one: its shadow falls closer and darker
	_tilt_shadow.height = TILT_SHADOW * (float(CardWeight.hold(CardWeight.tier_of_info(info))["shadow"]) if lift_home != null else 1.0)
	set_process(true)

func _tilt_end():
	if not _tilting:
		return
	_tilting = false
	_tilt_back = true
	_tilt_at = Vector2(0.5, 0.5)
	if _tilt_shadow != null and is_instance_valid(_tilt_shadow):
		_tilt_shadow.queue_free()
	_tilt_shadow = null
	if shine != null and is_instance_valid(shine):
		shine.follow(Vector2(-1, -1))

func _tilt_input(event):
	if _tilting and event is InputEventMouseMotion and size.x > 0 and size.y > 0:
		_tilt_at = (event.position / size).clamp(Vector2.ZERO, Vector2.ONE)

# One frame of the tilt: it eases towards the pointer, or back to flat once the pointer has left.
func _tilt_step(delta):
	var k = min(1.0, delta * 14.0)
	_tilt_now = _tilt_now.lerp(_tilt_at, k)
	var d = (_tilt_now - Vector2(0.5, 0.5)) * 2.0   # -1..1 from the card's centre
	art_pan = -d
	if shine != null and is_instance_valid(shine) and _tilting:
		shine.follow(_tilt_now)
	if _tilt_shadow != null and is_instance_valid(_tilt_shadow):
		_tilt_shadow.size = size
		_tilt_shadow.lean = -d.x
	var lifting = _lift_tween != null and _lift_tween.is_valid() and _lift_tween.is_running()
	if _tilting and not lifting and not held and lift_home != null:
		# the side under the pointer dips away from you: the card leans and looks a little narrower
		rotation_degrees = d.x * TILT_LEAN
		scale = Vector2(hover_scale() * (1.0 - abs(d.x) * TILT_SQUEEZE), hover_scale()) if _tilting else scale
	queue_redraw()
	if _tilt_back and d.length() < 0.02:
		_tilt_back = false
		art_pan = Vector2.ZERO
		art_zoom = 1.0
		_tilt_now = Vector2(0.5, 0.5)
		set_process(_wants_process())
		queue_redraw()

func stop_lift():
	if _lift_tween != null and _lift_tween.is_valid():
		_lift_tween.kill()
	_lift_tween = null

func setup(card_info, card_mark = "none", is_compact = false):
	info = card_info
	mark = card_mark
	compact = is_compact
	tile = compact and info.get("tile", false)
	wide = tile and info.get("full_art", false)
	text = ""
	flat = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the frame pictures shrink a lot on small cards
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, _EMPTY_BOX)   # medallion cards have open corners: no theme box may show there
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	if info.get("back", false) or info.get("art_only", false):
		resized.connect(queue_redraw)
		return self
	name_label = Label.new()
	name_label.visible = false
	name_label.text = str(info.get("name", ""))
	add_child(name_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.scroll_active = false
	text_label.fit_content = false
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.clip_contents = true
	text_label.add_theme_color_override("default_color", Color(0.93, 0.92, 0.96))
	text_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	text_label.add_theme_constant_override("outline_size", 3)
	text_label.add_theme_constant_override("line_separation", -1)
	add_child(text_label)
	text_label.text = body_bbcode()
	resized.connect(_layout)
	if not is_inside_tree():
		# Text can only be measured once the card is in the tree.
		ready.connect(_layout, CONNECT_ONE_SHOT)
	mouse_entered.connect(func(): _hover(true))
	mouse_exited.connect(func(): _hover(false))
	gui_input.connect(_tilt_input)
	_layout()
	_update_fx()
	return self

# The keyword looks follow the card's keywords and statuses; moving looks redraw the tile about 30 times a second.
func _update_fx():
	fx_styles = KeywordFx.styles_for(info.get("keyword_ids", []), info.get("fx_status", [])) if tile else []
	_fx_seed = hash(str(info.get("uid", info.get("id", ""))))
	set_process(_wants_process())

# Godot turns processing on when the card enters the tree (because of _process below), which made every card
# (backs, hand cards, still tiles) redraw 30 times a second for nothing: only moving keyword looks need it.
func _ready():
	set_process(_wants_process())
	update_shine()

# Adds, changes or removes the light layer to suit the card's info and the "card_motion" setting.
func update_shine():
	var style = CardShine.style_for(info, hero)
	if style.is_empty():
		if shine != null and is_instance_valid(shine):
			shine.queue_free()
		shine = null
		return
	if shine == null or not is_instance_valid(shine):
		shine = CardShine.new()
		add_child(shine)
	shine.apply(style, CardShine.seed_of(info))
	_fit_shine()

func _fit_shine():
	if shine != null and is_instance_valid(shine):
		if windowed() and not tile and not info.get("back", false):
			# medallion cards: the light plays on the body only (the top corners beside the medallion are open)
			var bt = medallion()[0].y + medallion()[1] * 0.42
			shine.fit(Vector2(size.x, size.y - bt), 9.0 * k(), 0.2)
			shine.position = Vector2(0, bt)
			return
		shine.fit(size, 10.0 * k(), (panel_top - _banner_h() * 0.5) / max(1.0, size.y))

func _process(delta):
	if _item_roll:
		_roll_t += delta
	if _tilting or _tilt_back:
		_tilt_step(delta)
		if not _wants_process():
			return
	fx_time += delta
	_fx_wait -= delta
	if _fx_wait <= 0.0:
		_fx_wait = 1.0 / 30.0
		queue_redraw()

# Shows another face of the card (a champion's level-up flip): name, text, art and stats from `face`.
func show_face(face):
	info = face
	if name_label != null:
		name_label.text = str(info.get("name", ""))
	if text_label != null:
		text_label.text = body_bbcode()
		_layout()
	_update_fx()
	if shine != null or hero:
		update_shine()
	queue_redraw()

# The keyword line, status lines and rules text as BBCode (tests read it).
func body_bbcode() -> String:
	var pal = palette()
	var p = CardText.PALETTES[pal]
	var lines = []
	if tile and not info.get("keywords", []).is_empty():   # full cards show keywords on pills (_draw_pills)
		var kws = []
		for k in info["keywords"]:
			kws.append(_esc(k))
		lines.append("[color=%s][b]%s[/b][/color]" % [p["keyword"], "  ◆  ".join(PackedStringArray(kws))])
	for s in info.get("status", []):
		lines.append("[color=%s]%s[/color]" % [p["loss"], _esc(s)])
	if not compact and info.get("text", "") != "":
		var names = keyword_names if not keyword_names.is_empty() else info.get("keywords", [])
		lines.append(CardText.rich(str(info["text"]), names, pal))
	# (items are pictures on the card, never words: _draw_item_column, the icon strip, and the hover panel)
	return "[center]" + "\n".join(PackedStringArray(lines)) + "[/center]"

static func palette():
	if UITheme.colour_mode in ["blue_yellow", "high_contrast"]:
		return UITheme.colour_mode
	return "colour_safe" if UITheme.colour_safe else "standard"

static func _esc(t):
	return str(t).replace("[", "[lb]")

# Scale of everything drawn on the card, relative to a 150-pixel-wide card.
func k() -> float:
	if tile:
		return tile_scale()
	return clamp(size.x / 150.0, 0.55, 2.0)

func _kind():
	return info.get("kind", "unit")

func _type():
	return str(info.get("type", "unit"))

func speed() -> String:
	if info.has("speed"):
		return str(info["speed"]).to_lower()
	var sub = str(info.get("subtitle", "")).to_lower()
	for s in SPEED_COLORS:
		if sub.begins_with(s):
			return s
	return "slow"

func frame_color() -> Color:
	if GildedLook.is_on(info):
		return GildedLook.FRAME
	if _type() == "spell":
		return SPEED_COLORS.get(speed(), FRAME_COLORS["spell"])
	return FRAME_COLORS.get(_kind(), FRAME_COLORS["unit"])

func _banner_h():
	return 20.0 * k()

func _layout():
	if text_label == null:
		return
	var w = size.x
	var h = size.y
	var s = k()
	var scale_t = UITheme.text_scale
	var bh = _banner_h()
	var margin = 9.0 * s
	text_label.position = Vector2(margin, 0)
	text_label.visible = not tile
	if tile:
		panel_top = tile_frame().get_center().y
		pivot_offset = size / 2
		queue_redraw()
		return
	_layout_astral(w, h, s, scale_t)
	pivot_offset = size / 2
	_art_cache = null
	_fit_shine()
	queue_redraw()

func _set_font(fs):
	text_label.add_theme_font_size_override("normal_font_size", fs)
	text_label.add_theme_font_size_override("bold_font_size", fs)

# The largest name size (down to a floor) that fits `room` on one line. A longer name goes over two lines (split at
# the space nearest the middle) in big capitals, as astralab's cards do; one long word shrinks until it fits.
func _fit_name(room) -> int:
	var font = _name_font()
	var name = str(info.get("name", "")).to_upper()
	var fs = int(round((13.5 if not compact else 12.5) * k() * min(UITheme.text_scale, 1.15)))
	var floor_fs = int(round(12.0 * k()))
	_name_lines = []
	while fs > floor_fs and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	if font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
		return fs
	if not " " in name:
		while fs > 5 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		return fs
	var plain = str(info.get("name", ""))
	var best = -1
	for i in range(plain.length()):
		if plain[i] == " " and (best == -1 or abs(i - plain.length() / 2) < abs(best - plain.length() / 2)):
			best = i
	_name_lines = [plain.substr(0, best).strip_edges(), plain.substr(best + 1).strip_edges()]
	fs = int(round((13.5 if not compact else 12.5) * k() * min(UITheme.text_scale, 1.15)))
	while fs > 5 and max(font.get_string_size(_name_lines[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x,
			font.get_string_size(_name_lines[1].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) > room:
		fs -= 1
	return fs

func _name_font():
	var font = UITheme.display(700, -1)
	return font if font != null else get_theme_default_font()

# How big a lifted hand card grows: astralab's 1.45 for the hand, a small lift for the opening hand.
func hover_scale() -> float:
	return 1.08 if small_lift else HAND_HOVER_SCALE

# Seconds a hand card takes to rise on hover: by its weight (the opening hand keeps astralab's 0.24 s).
func hand_hover_time() -> float:
	if small_lift:
		return HAND_HOVER_TIME
	return float(CardWeight.hold(CardWeight.tier_of_info(info))["hover"])

var raised = false   # (a hand card) lifted by the pointer or a finger, so nothing covers it

func _hover(on):
	if held:
		return
	if mark == "offer":
		queue_redraw()
	var motion = not UITheme.reduced_motion
	var peek = get_node_or_null("HandPeek")   # a hand card's name ribbon (hand_peek.gd): the lifted card shows whole
	if info.has("hand_room") and float(info["hand_room"]) < size.x:
		raised = on   # the lifted card shows whole: its keyword row takes the whole width
	if in_hand():
		_words_under_icons()
		queue_redraw()
	if peek != null:
		peek.visible = not on and not peek.get_meta("hand_up", false)   # the risen hand shows whole cards: no ribbons
	if lift_home != null:
		# a hand card rises from its bottom edge so the pointer stays on it, straightens and comes to the front
		pivot_offset = Vector2(size.x / 2, size.y)
		stop_lift()
		z_index = 20 if on else 0
		if not motion:
			position = lift_home + (Vector2(0, -lift_by) if on else Vector2.ZERO)
			rotation_degrees = 0.0 if on else lift_rot
			scale = Vector2.ONE * (hover_scale() if on else 1.0)
			return
		# a lifted hand card feels like a real card held up: it leans towards the pointer, its picture slides inside
		# the frame, the foil follows the pointer and a soft shadow falls on the table below it
		if on and not small_lift:
			_tilt_begin()
		elif not on:
			_tilt_end()
		# astralab's hand hover: 0.24 s on a quick-out curve, the card lifting and growing as one; a cheap card pops
		# up a little quicker and a dear one rises a little slower (CardWeight.HOLD "hover")
		var ht = hand_hover_time()
		var lt = create_tween().set_parallel(true)
		_lift_tween = lt
		Motion.prop(lt, self, "scale", scale, Vector2.ONE * (hover_scale() if on else 1.0), ht, Motion.HOVER)
		Motion.prop(lt, self, "position", position, lift_home + (Vector2(0, -lift_by) if on else Vector2.ZERO), ht, Motion.HOVER)
		Motion.prop(lt, self, "rotation_degrees", rotation_degrees, 0.0 if on else lift_rot, ht, Motion.HOVER)
		return
	z_index = 5 if on else 0
	if not motion:
		scale = Vector2(1.07, 1.07) if on else Vector2.ONE
		return
	# big cards anywhere (rewards, the library, choices) grow from their middle and get the hand card's 3D feel:
	# picture parallax, foil following the pointer and a soft shadow (they do not lean: nothing holds them up)
	if not compact and not tile and size.x >= TILT_MIN_W:
		pivot_offset = size / 2
		if on:
			_tilt_begin()
		else:
			_tilt_end()
	var t = create_tween()
	t.tween_property(self, "scale", Vector2(1.07, 1.07) if on else Vector2.ONE, 0.09)

func _draw():
	var rect = Rect2(Vector2.ZERO, size)
	var s = k()
	var radius = 10.0 * s
	if tile and not info.get("back", false):
		_draw_tile()
		return
	# an offered card (a shop's, a reward's) has no halo of its own: a page of green rings said nothing; the one under
	# the pointer and the chosen one glow gold
	var ring = "selected" if mark == "offer" and is_hovered() else mark
	if MARK_COLORS.has(ring):
		var glow = UITheme.mark_color(ring)
		for i in range(4):
			# a halo of rings outside the card (the medallion cards' top corners are open, so no fill under them)
			draw_style_box(_rounded(Color(0, 0, 0, 0), Color(glow, 0.16 + 0.12 * i), 2, radius + 4 - i * 2), rect.grow(8 - i * 2))
	if info.get("back", false):
		_draw_back(rect)
		return
	if info.get("art_only", false):
		_draw_art(rect)
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color(UITheme.GOLD, 0.5), 1, 10), rect)
		return
	_draw_astral(rect)

# ---------- board tiles ----------
func stats_top() -> bool:
	return str(info.get("stats_edge", "bottom")) == "top"

# Scale of everything drawn on a tile: a small card follows its width, the wide lane card its height (it keeps
# its height and only gets narrower when many units fight at once).
func tile_scale() -> float:
	if wide:
		return clamp(min(size.y / 124.0, size.x / 104.0), 0.55, 2.0)
	return clamp(size.x / 112.0, 0.55, 2.0)

# Radius of a tile's stat badges; the framed picture leaves room for them above and below.
func tile_badge_r() -> float:
	if wide:
		return clamp(min(size.y * 0.115, size.x * 0.14), 8.0, 18.0)
	return clamp(size.x * 0.12, 8.0, 16.0)

# The framed picture of a board tile: the whole width, inset at top and bottom by most of a badge. The wide card
# gives the picture more of its height: the icons on its far edge need less room than the badges.
func tile_frame() -> Rect2:
	var r = tile_badge_r()
	if wide:
		var stats = r * 0.8
		var icons = r * 0.62 if not has_badge_corner() else BADGE_OUT
		return Rect2(0, stats if stats_top() else icons, size.x, max(8.0, size.y - stats - icons))
	var e = r * 0.9
	if has_badge_corner():   # (phones) only the badge stands on the far edge, in its corner: the picture gets that room
		var far = BADGE_OUT
		return Rect2(0, e if stats_top() else far, size.x, max(8.0, size.y - e - far))
	return Rect2(0, e, size.x, max(8.0, size.y - 2.0 * e))

# ---------- the phone board's keyword row and badge ----------
# On phones a tile wears its keywords as a row of icons on the edge away from its stats, and its statuses, items and
# changes as one badge in the corner there (effect_badge.gd puts info.badge on it: {} = nothing to say). A tap on either
# opens the list of it all.
const BADGE_OUT = 5.0     # how far it stands out over the picture's frame
const BADGE_REACH = 12.0  # a finger may land this far beside it

func has_badge_corner() -> bool:
	return tile and info.has("badge")

func badge_rect() -> Rect2:
	if not has_badge_corner() or info["badge"].get("marks", []).is_empty():
		return Rect2()
	var d = clamp(min(size.x * 0.21, size.y * 0.32), 25.0, 38.0)
	return Rect2(size.x - d + 3.0, size.y - d if stats_top() else 0.0, d, d)

# The keyword row of a phone tile: {"entries", "plan", "room" (the row sits in its middle)} or {} (no keywords).
const ROW_BIG = 17.0     # an icon's width, times the tile's scale ...
const ROW_SMALL = 14.0   # ... and the smallest it gets, in layout pixels, before the last place turns into "+n"
func keyword_row() -> Dictionary:
	var entries = info["badge"].get("icons", []) if has_badge_corner() else []
	if entries.is_empty():
		return {}
	var s = tile_scale()
	var left = 3.0 * s
	var right = size.x - left
	var b = badge_rect()
	if b.size.x > 0.0:
		right = b.position.x - (b.size.x * 0.32 if _badge_says_more() else 1.0)
	var p = KeywordRow.plan(entries.size(), right - left, clamp(ROW_BIG * s, 17.0, 28.0), ROW_SMALL, 2.0)
	return {"entries": entries, "plan": p, "room": Rect2(left, size.y - p["d"] - 2.0 if stats_top() else 2.0, right - left, p["d"])}

# Where the row's icons are (the part of the edge a tap opens the list on).
func keyword_row_rect() -> Rect2:
	var row = keyword_row()
	if row.is_empty() or row["plan"]["shown"] == 0:
		return Rect2()
	return Rect2(row["room"].get_center().x - row["plan"]["w"] / 2.0, row["room"].position.y, row["plan"]["w"], row["plan"]["d"])

# Whether a tap at a point of the screen is on the badge or on the keyword row.
func on_badge(at: Vector2) -> bool:
	var p = get_global_transform().affine_inverse() * at
	var r = badge_rect()
	if r.size.x > 0.0 and r.grow(BADGE_REACH).has_point(p):
		return true
	r = keyword_row_rect()
	# a finger may land a little beside the icons and off the card's edge, but not further into the picture: that is the unit
	return r.size.x > 0.0 and r.grow_individual(4.0, 2.0 if stats_top() else BADGE_REACH, 4.0, BADGE_REACH if stats_top() else 2.0).has_point(p)

func _has_point(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(p) or (has_badge_corner() and badge_rect().size.x > 0.0 and badge_rect().grow(BADGE_REACH).has_point(p))

func _draw_badge():
	var r = badge_rect()
	if r.size.x <= 0.0:
		return
	var b = info["badge"]
	var c = r.get_center()
	var rad = r.size.x / 2.0
	var rim = EFFECT_BAD if b["bad"] else UITheme.GOLD
	draw_circle(c, rad + 1.5, Color(0, 0, 0, 0.55))
	draw_circle(c, rad, Color(0.02, 0.03, 0.10, 0.96))
	var lead = b["marks"][0]
	draw_effect(self, lead, c, rad * 0.80)
	draw_arc(c, rad - 0.8, 0, TAU, 40, rim, 2.0, true)
	var fs = int(round(rad * 0.80))
	if _badge_says_more():   # on its inner side: how much more there is to read, or how many of a lone item
		var words = "+%d" % int(b["more"]) if int(b["more"]) > 0 else str(int(lead["count"]))
		_badge_count(words, c + Vector2(-rad * 0.95, rad * 0.42 * (-1.0 if stats_top() else 1.0)), fs, rim)

func _badge_says_more() -> bool:
	return int(info["badge"]["more"]) > 0 or int(info["badge"]["marks"][0]["count"]) > 1

func _badge_count(words: String, at: Vector2, fs: int, rim: Color):
	var f = UITheme.ui_font(700, 0)
	if f == null:
		f = get_theme_default_font()
	var w = max(f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 0.55, fs * 1.25)
	var box = Rect2(at - Vector2(w, fs * 1.25) / 2.0, Vector2(w, fs * 1.25))
	draw_style_box(_rounded(Color("#0a0f26"), rim, 1, int(box.size.y / 2.0)), box)
	_center_text(words, at, fs, Color.WHITE, false, f)

func _draw_tile():
	var frame_r = tile_frame()
	var s = tile_scale()
	var radius = clamp(min(size.x, size.y * 1.2) * 0.08, 5.0, 14.0)
	var frame = frame_color()
	var champ = _kind() == "champion"
	var t = fx_time if KeywordFx.level == "full" else 0.0
	KeywordFx.draw(self, frame_r, fx_styles, "under", t, _fx_seed)
	if MARK_COLORS.has(mark):
		var glow = UITheme.mark_color(mark)
		for i in range(4):
			# a ring only (border as wide as the grow): the card covers the inside, so filled boxes painted four
			# card-sized layers nobody sees (UI pass 9: whole hand cards on phones made that cost show)
			var g = 8 - i * 2
			draw_style_box(_rounded(Color(0, 0, 0, 0), Color(glow, 0.12 + 0.09 * i), g, radius + 4), frame_r.grow(g))
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color(0, 0, 0, 0.5), 6, radius + 2), Rect2(frame_r.position + Vector2(2, 4), frame_r.size))
	# the dark edge round the picture as a ring (the picture always fills its own rect)
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color("#0a0f26"), int(ceil(3.0 * s)) + 2, radius), frame_r)
	var art = frame_r.grow(-3.0 * s)
	_draw_tile_art(art)
	KeywordFx.draw(self, art, fx_styles, "over", t, _fx_seed)
	_tile_words(art, s)
	# Frame: the region's own with the rarity's trim (card_frame.gd). Until its picture is in: bright steel for units, a gold double rim for champions, the type colour for landmarks.
	var framed = _frame_pictures()
	if framed:
		var q = CardFrame.tile_scale(frame_r, 5.4 * s)
		# the trim lies under the region's band here: on so narrow a frame it would hide it, and its inner edge still shows
		CardFrame.draw(self, frame_refs[1], frame_r, q, "tile")
		CardFrame.draw(self, frame_refs[0], frame_r, q, "tile")
	else:
		var rim = Color("#c9d2ee") if _kind() == "unit" else frame
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color("#1a2040"), int(round(4.0 * s)), radius), frame_r)
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color(rim, 0.95), int(round((2.0 if not champ else 2.5) * s)), radius), frame_r)
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color(1, 1, 1, 0.16), 1, max(2, radius - 3)), frame_r.grow(-3.0 * s))
		if champ:
			draw_style_box(_rounded(Color(0, 0, 0, 0), Color(frame, 0.6), 1, max(2, radius - 4)), frame_r.grow(-4.5 * s))
		if wide:
			_lane_trim(frame_r, s, rim, champ)
	KeywordFx.draw(self, frame_r, fx_styles, "frame", t, _fx_seed)
	var top = stats_top()
	var stat_y = frame_r.position.y if top else frame_r.end.y
	var icon_y = frame_r.end.y if top else frame_r.position.y
	var r = tile_badge_r()
	if framed and not champ and int(info.get("countdown", -1)) < 0:
		# the rarity's gem in its mount, between Power and Health
		CardFrame.draw_mount(self, frame_refs[1], Vector2(frame_r.get_center().x, stat_y), 0.30 * s, top)
	if champ:
		# a champion's crest sits between its stats, with a gold pip under it for each level it has gained
		var crest = Vector2(frame_r.get_center().x, stat_y + 4.0 * s)
		_draw_crest(crest, frame)
		_draw_level_pips(crest + Vector2(0, (11.0 if top else -17.0) * s), s)
	if has_badge_corner():
		var row = keyword_row()
		if not row.is_empty():
			KeywordRow.draw(self, row["entries"], row["plan"], row["room"])
		_draw_badge()
	else:
		_draw_icon_strip(Vector2(frame_r.get_center().x, icon_y), s, tile_icon_room(s), size.x - 6.0 * s)
	# Power and Health sit on the corners of the edge that faces the centre line.
	if info.has("power"):
		var pc = Vector2(r + 1.0, stat_y)
		var buffed_p = int(info["power"]) > int(info.get("base_power", info["power"]))
		var pr = r * (1.0 + 0.4 * buff_pop.x)
		if buff_pop.x > 0.0:
			draw_circle(pc, pr * 1.5, Color(buff_tint, 0.4 * buff_pop.x))
		_power_badge(pc, pr)
		_center_text(str(info["power"]), pc, int(round(pr * 1.25)), UITheme.good() if buffed_p else Color.WHITE, true)
	if info.has("health"):
		var hc = Vector2(size.x - r - 1.0, stat_y)
		var hr = r * (1.0 + 0.45 * max(stat_pop, buff_pop.y))
		if buff_pop.y > 0.0:
			draw_circle(hc, hr * 1.5, Color(buff_tint, 0.4 * buff_pop.y))
		_health_badge(hc, hr)
		var col = Color.WHITE
		if info.get("damaged", false):
			col = UITheme.bad().lightened(0.3)
		elif int(info["health"]) > int(info.get("base_health", info["health"])):
			col = UITheme.good()
		_center_text(str(info["health"]), hc, int(round(r * 1.25 * (1.0 + 0.5 * max(stat_pop, buff_pop.y)))), col, true)
	if int(info.get("countdown", -1)) >= 0:
		var cc = Vector2(frame_r.get_center().x, stat_y)
		var cr = r * 0.95
		draw_circle(cc, cr + 1, Color(0, 0, 0, 0.5))
		draw_circle(cc, cr, Color("#2a1206"))
		draw_arc(cc, cr, 0, TAU, 32, UITheme.GOLD, 2, true)
		_center_text(str(info["countdown"]), cc, int(round(r * 1.1)), UITheme.GOLD_BRIGHT, true)
	KeywordFx.draw(self, frame_r, fx_styles, "top", t, _fx_seed)
	if GildedLook.is_on(info):
		GildedLook.draw_tile(self, frame_r, s, radius)
	if dim:
		draw_style_box(_rounded(Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), 0, radius), frame_r)

# How many icons a tile's strip may hold: a small card three (then +n), the wide lane card every one that fits.
func tile_icon_room(s: float) -> int:
	if not wide:
		return 6 if size.x >= 140.0 else (3 if size.x >= 84.0 else 2)   # (the PC table's tiles have room for more)
	return max(3, int((size.x - 14.0 * s) / (ICON_SIZE_MIN * s + 2.5 * s)))

# The wide lane card's own trim: a bracket in each corner of the picture and a short rule in the middle of each
# side, in the rim's colour; a champion gets the gold flourishes of its full card instead.
func _lane_trim(frame_r: Rect2, s: float, rim: Color, champ: bool):
	var inner = frame_r.grow(-6.5 * s)
	if inner.size.x < 60.0 or inner.size.y < 40.0:
		return
	if champ:
		_flourishes(frame_r.grow(-3.5 * s), UITheme.GOLD_BRIGHT)
	else:
		var arm = 9.0 * s
		var col = Color(rim, 0.55)
		for corner in [[inner.position, Vector2(1, 1)], [Vector2(inner.end.x, inner.position.y), Vector2(-1, 1)],
				[Vector2(inner.position.x, inner.end.y), Vector2(1, -1)], [inner.end, Vector2(-1, -1)]]:
			var p = corner[0]
			var d = corner[1]
			draw_polyline(PackedVector2Array([p + Vector2(0, d.y * arm), p, p + Vector2(d.x * arm, 0)]), col, 1.2, true)
	var mid = frame_r.get_center().y
	for x in [frame_r.position.x + 1.0, frame_r.end.x - 1.0]:
		var g = 3.2 * s
		var c = Vector2(x, mid)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g * 1.6), c + Vector2(g, 0), c + Vector2(0, g * 1.6), c + Vector2(-g, 0)]), Color("#1a2040"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g * 1.1), c + Vector2(g * 0.6, 0), c + Vector2(0, g * 1.1), c + Vector2(-g * 0.6, 0)]), Color(rim, 0.95))

# A champion that has levelled up shows one gold pip per level gained (info.level 2 or 3).
func _draw_level_pips(at: Vector2, s: float):
	var n = clamp(int(info.get("level", 1)) - 1, 0, 4)
	if n <= 0:
		return
	var g = (3.6 if wide else 3.0) * s
	var step = g * 2.6
	for i in range(n):
		var c = at + Vector2((i - (n - 1) / 2.0) * step, 0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g - 1.2), c + Vector2(g + 1.2, 0), c + Vector2(0, g + 1.2), c + Vector2(-g - 1.2, 0)]), Color(0.12, 0.07, 0.01, 0.95))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0)]), UITheme.GOLD_BRIGHT)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c]), Color(1, 1, 1, 0.35))

# The words over a veil at the bottom of the picture: the name on one line and, on the wide lane card, the rules
# text in up to two lines (cut with "…"; the full card shows on hover). They keep clear of the badges or icons on
# that edge. A small card in a back row shows the name only.
var _words_cache = {}

func tile_text_lines() -> int:
	return 2 if wide and lane_text and size.x >= 150.0 else 0

func _tile_words(art: Rect2, s: float):
	var top = stats_top()
	var edge = 0.0
	var beside = 0.0   # what the badge in the corner takes of the words' line
	if has_badge_corner():
		var b = badge_rect()
		var row = keyword_row_rect() if top else Rect2()
		if row.size.x > 0.0:
			edge = art.end.y - (min(row.position.y, b.position.y + b.size.y * 0.2) if b.size.x > 0.0 else row.position.y) + 1.0   # the name stands over the row
		elif top and b.size.x > 0.0:
			beside = art.end.x - b.position.x + b.size.x * (0.38 if _badge_says_more() else 0.12)
			var small = max(7, int(round((11.5 if wide else 10.0) * s * min(UITheme.text_scale, 1.15) * 0.78)))
			if size.x < 120.0 or _name_font().get_string_size(str(info.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > art.size.x - beside - (11.0 if wide else 9.0) * s:
				beside = 0.0   # no room beside it: the words stand over it
				edge = art.end.y - b.position.y + 1.0
	elif top and not icon_entries().is_empty():
		edge = ((ICON_SIZE_WIDE * 0.5 + 0.5) if wide else 10.5) * s
	if not top and (info.has("power") or int(info.get("countdown", -1)) >= 0):
		edge = tile_badge_r() * 1.1 - 2.0 * s   # above the badges, so the words get the full width
		if wide and _kind() == "champion" and int(info.get("level", 1)) > 1:
			edge += 5.0 * s   # and above the level pips over the crest
	var side = (9.0 if wide else 5.0) * s
	if has_badge_corner() and not wide:   # these tiles are taller, so their frame is thicker: the name keeps off its band and corners
		side = 8.0 * s
		edge = max(edge, 4.0 * s)
	var width = art.size.x - 2.0 * side - max(0.0, beside - side)
	if width < 30:
		return
	var lines = tile_text_lines()
	var name_fs = int(round((11.5 if wide else 10.0) * s * min(UITheme.text_scale, 1.15)))
	var text_fs = int(round(9.0 * s * UITheme.text_scale))
	var body_font = get_theme_default_font()
	# a long name first gets a little smaller, and is only cut ("…") below that
	var name_floor = max(7, int(round(name_fs * 0.78)))
	var whole = str(info.get("name", ""))
	while name_fs > name_floor and _name_font().get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, name_fs).x > width:
		name_fs -= 1
	var key = "%s|%s|%d|%d|%d|%d" % [info.get("name", ""), info.get("text", ""), int(width), name_fs, text_fs, lines]
	if not _words_cache.has(key):
		_words_cache = {key: [_fit_text(_name_font(), str(info.get("name", "")), width, name_fs, 1),
			_fit_text(body_font, str(info.get("text", "")), width, text_fs, lines) if lines > 0 else ""]}
	var words = _words_cache[key]
	var text_h = 0.0
	if words[1] != "":
		text_h = body_font.get_multiline_string_size(words[1], HORIZONTAL_ALIGNMENT_CENTER, width, text_fs).y
	var name_h = _name_font().get_height(name_fs)
	var bottom = art.end.y - edge - 1.0 * s
	var top_y = bottom - text_h - name_h - (2.0 * s if text_h > 0.0 else 0.0)
	# a veil rising from the bottom so the words read over any picture
	# (lighter on the wide card, where the picture is the point and the words carry their own outline)
	var veil_top = max(art.position.y, top_y - (20.0 if wide else 12.0) * s)
	var mid = veil_top + (top_y - veil_top) * (1.0 if wide else 0.9)
	var x0 = art.position.x
	var x1 = art.end.x
	var clear = Color(VEIL, 0.0)
	var dark = Color(VEIL, 0.66 if wide else 0.84)
	draw_polygon(PackedVector2Array([Vector2(x0, veil_top), Vector2(x1, veil_top), Vector2(x1, mid), Vector2(x0, mid)]),
		PackedColorArray([clear, clear, dark, dark]))
	draw_rect(Rect2(x0, mid, art.size.x, art.end.y - mid), dark)
	var name_font = _name_font()
	var asc = name_font.get_ascent(name_fs)
	var name_col = Color(1.0, 0.9, 0.62) if _kind() == "champion" else Color(0.99, 0.96, 0.88)
	draw_string_outline(name_font, Vector2(art.position.x + side, top_y + asc), words[0], HORIZONTAL_ALIGNMENT_CENTER, width, name_fs, 3, Color(0, 0, 0, 0.9))
	draw_string(name_font, Vector2(art.position.x + side, top_y + asc), words[0], HORIZONTAL_ALIGNMENT_CENTER, width, name_fs, name_col)
	if words[1] != "":
		var ty = top_y + name_h + 1.0 * s + body_font.get_ascent(text_fs)
		draw_multiline_string_outline(body_font, Vector2(art.position.x + side, ty), words[1], HORIZONTAL_ALIGNMENT_CENTER, width, text_fs, 2, 2, Color(0, 0, 0, 0.9))
		draw_multiline_string(body_font, Vector2(art.position.x + side, ty), words[1], HORIZONTAL_ALIGNMENT_CENTER, width, text_fs, 2, Color(0.9, 0.9, 0.95))

# The text cut to fit max_lines lines of `width` at font size fs, ending in "…" when cut.
static func _fit_text(font: Font, text: String, width: float, fs: int, max_lines: int) -> String:
	text = text.strip_edges()
	if text == "" or font == null:
		return text
	var limit = font.get_height(fs) * max_lines + 1.0
	if max_lines == 1:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width:
			return text
	elif font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fs).y <= limit:
		return text
	var words = text.split(" ")
	while words.size() > 1:
		words.remove_at(words.size() - 1)
		var cut = " ".join(words).rstrip(",.;:") + "…"
		if max_lines == 1:
			if font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width:
				return cut
		elif font.get_multiline_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, width, fs).y <= limit:
			return cut
	var word = words[0] if words.size() > 0 else ""
	if max_lines == 1:
		while word.length() > 1 and font.get_string_size(word + "\u2026", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
			word = word.substr(0, word.length() - 1)
		if word != words[0]:
			return word.rstrip(",.;:-") + "\u2026"
	return word

# The picture, cropped to the tile around the part of it that holds the most to see (art_focus): the face and
# upper body of most card art.
func _draw_tile_art(art):
	pending_art = false
	var path = str(info.get("art_file", ""))
	var picture = _picture()
	if picture != null:
		var other = _fused_picture()
		if other != null:   # a fused card: both faces side by side
			var shape = FusedLook.LEFT * art.size.x / max(1.0, art.size.y)
			FusedLook.split(self, art, picture, other, art_focus(path, picture, shape), art_focus(str(info["fused_file"]), other, shape), tile_scale())
		else:
			_draw_cover(picture, art, art_focus(path, picture, art.size.x / max(1.0, art.size.y)))
		for i in range(5):
			var f = float(i) / 5.0
			draw_rect(Rect2(art.position.x, art.end.y - 10 + 10 * f, art.size.x, 10.0 / 5.0 + 1), Color(0.02, 0.03, 0.09, f * 0.5))
		return
	_draw_art(art)

# ---------- picture focus ----------
# Card pictures are portrait; a tile shows a landscape cut of one. Where to cut is worked out from the picture
# itself, once per picture: a tiny copy is scored row by row for how much there is to see (detail, colour that
# differs from the picture's edges, weighted to the middle), and the cut is the band with the most in it, with a
# pull towards the top, where heads usually are. Works the same for pack pictures and your own art.
const FOCUS_W = 32            # pictures are judged on a copy this wide
const FOCUS_DEFAULT = 0.1     # no picture to judge: heads sit high in most card art
const FOCUS_PULL = 0.8        # how strongly the cut is pulled towards FOCUS_DEFAULT
const FOCUS_KEEP = 700        # tiny copies and row scores kept at most
static var _focus_thumbs = {}   # path -> tiny Image, kept from decoding until its rows are needed
static var _focus_rows = {}     # path -> PackedFloat32Array, one score per row of the tiny copy
static var _focus = {}          # "path|rows in the cut" -> focus

# A copy of the picture FOCUS_W wide, RGB, or null. Only fast image calls: this runs while pictures are decoded.
static func focus_thumb(img) -> Variant:
	if img == null or img.is_empty():
		return null
	var t = img.duplicate()
	if t.is_compressed() and t.decompress() != OK:
		return null
	if t.has_mipmaps():
		t.clear_mipmaps()
	while t.get_width() >= FOCUS_W * 4 and t.get_height() >= 8:
		t.shrink_x2()
	t.resize(FOCUS_W, max(4, int(round(float(FOCUS_W) * t.get_height() / t.get_width()))), Image.INTERPOLATE_BILINEAR)
	t.convert(Image.FORMAT_RGB8)
	return t

static func _note_art(path, img):
	if _focus_rows.has(path) or _focus_thumbs.has(path):
		return
	var t = focus_thumb(img)
	if t == null:
		return
	if _focus_thumbs.size() >= FOCUS_KEEP:
		_focus_thumbs.erase(_focus_thumbs.keys()[0])
	_focus_thumbs[path] = t

# One score per row of a focus_thumb: how much there is to see in that row.
static func focus_rows(t) -> PackedFloat32Array:
	var w = t.get_width()
	var h = t.get_height()
	var d = t.get_data()
	var bg = [0.0, 0.0, 0.0]
	for y in range(h):
		for x in [0, 1, w - 2, w - 1]:
			var i = (y * w + x) * 3
			bg[0] += d[i]
			bg[1] += d[i + 1]
			bg[2] += d[i + 2]
	for c in range(3):
		bg[c] /= float(h * 4)
	var weight = PackedFloat32Array()
	for x in range(w):
		var u = ((x + 0.5) / w * 2.0 - 1.0) / 0.55
		weight.append(exp(-u * u))
	var above = PackedFloat32Array()
	above.resize(w)
	var rows = PackedFloat32Array()
	rows.resize(h)
	for y in range(h):
		var sum = 0.0
		var left = 0.0
		var i = y * w * 3
		for x in range(w):
			var r = d[i]
			var g = d[i + 1]
			var b = d[i + 2]
			i += 3
			var grey = (r + g + b) / 3.0
			var detail = (abs(grey - left) if x > 0 else 0.0) + (abs(grey - above[x]) if y > 0 else 0.0)
			above[x] = grey
			left = grey
			var away = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
			sum += (detail * 2.0 + away * 0.6 + (max(r, max(g, b)) - min(r, min(g, b))) * 0.3) * weight[x]
		rows[y] = sum / 255.0
	return rows

# Where a cut showing `share` (0-1) of the picture's height sits best: 0 = at the top, 1 = at the bottom.
static func focus_from_rows(rows: PackedFloat32Array, share: float) -> float:
	var h = rows.size()
	var win = int(round(h * share))
	if h < 2 or win < 1:
		return FOCUS_DEFAULT
	if win >= h:
		return 0.5
	var total = 0.0
	for y in range(win):
		total += rows[y]
	var best = 0
	var best_score = -1.0
	for y in range(h - win + 1):
		if y > 0:
			total += rows[y + win - 1] - rows[y - 1]
		var f = y / float(h - win)
		var score = total * (1.0 - FOCUS_PULL * abs(f - FOCUS_DEFAULT))
		if score > best_score:
			best_score = score
			best = y
	return best / float(h - win)

# The focus (for _draw_cover) of the picture at `path` shown in an area `aspect` times as wide as it is high.
static func art_focus(path, tex, aspect: float) -> float:
	if tex == null or path == "" or aspect <= 0.0:
		return FOCUS_DEFAULT
	var ts = tex.get_size()
	var share = (ts.x / aspect) / max(1.0, ts.y)
	if share >= 1.0:
		return 0.5   # the area is taller than the picture: nothing to choose
	var key = "%s|%d" % [path, int(round(share * 100.0))]
	if _focus.has(key):
		return _focus[key]
	if not _focus_rows.has(path):
		var t = _focus_thumbs.get(path)
		if t == null:
			t = focus_thumb(tex.get_image())   # a picture that was used as imported: judge it now, once
		_focus_thumbs.erase(path)
		if _focus_rows.size() >= FOCUS_KEEP:
			_focus_rows.erase(_focus_rows.keys()[0])
		_focus_rows[path] = focus_rows(t) if t != null else PackedFloat32Array()
	var f = focus_from_rows(_focus_rows[path], share)
	if _focus.size() >= FOCUS_KEEP * 2:
		_focus.clear()
	_focus[key] = f
	return f

# ---------- icon strip ----------
# The card's keywords, statuses, items and stat changes as icons, each with a count when it stacks: a stacking
# keyword's stacks (Sunder 3), how many copies of one item the card holds (x2), and the size of a buff or debuff
# (+2|+1). Statuses (info.fx_status on board tiles: frostbite, stun, silence) come after the keywords.
# [{"kind": "keyword"|"status"|"item"|"buff", "id", "name", "count", "rarity", "text"}] in that order (tested).
const ICON_SIZE = 15.0        # an icon on a small tile or a full card, times the card's scale
const ICON_SIZE_WIDE = 17.0   # on the wide lane card
const ICON_SIZE_MIN = 11.5    # the smallest the lane card makes them to fit every icon in
const EFFECT_BAD = Color("#ff6a5a")   # the badge of a unit something bad is on
const STATUS_NAMES = {"frostbite": "Frostbitten", "stun": "Stunned", "silence": "Silenced"}

func icon_entries() -> Array:
	return entries_of(info)

static func entries_of(info: Dictionary) -> Array:
	var out = []
	var ids = info.get("keyword_ids", [])
	var names = info.get("keywords", [])
	for i in range(ids.size()):
		var label = str(names[i]) if i < names.size() else str(ids[i])
		var parts = label.split(" ")
		var count = int(parts[-1]) if parts.size() > 1 and parts[-1].is_valid_int() else 1
		out.append({"kind": "keyword", "id": str(ids[i]), "name": label, "count": count})
	for st in info.get("fx_status", []):
		if STATUS_NAMES.has(str(st)):
			out.append({"kind": "status", "id": str(st), "name": STATUS_NAMES[str(st)], "count": 1})
	var items = {}
	var order = []
	for it in info.get("items", []):
		if _is_fusion(it):
			continue
		var key = str(it.get("id", it.get("name", "")))
		if not items.has(key):
			items[key] = {"kind": "item", "id": key, "name": str(it.get("name", key)), "count": 0, "rarity": it.get("rarity", "common")}
			order.append(key)
		items[key]["count"] += 1
	for key in order:
		out.append(items[key])
	if info.has("power") and info.has("base_power") and info.has("health") and info.has("base_health"):
		var dp = int(info["power"]) - int(info["base_power"])
		# damage is not a debuff: health is compared with what it would be undamaged (info.damage on board tiles)
		var dh = int(info["health"]) + int(info.get("damage", 0)) - int(info["base_health"])
		if dp != 0 or dh != 0:
			out.append({"kind": "buff", "id": "buff", "name": "buff", "count": 1, "up": dp >= 0 and dh >= 0, "down": dp <= 0 and dh <= 0,
				"text": "%s%d|%s%d" % ["+" if dp >= 0 else "", dp, "+" if dh >= 0 else "", dh]})
	return out

# How many of `n` icons the strip shows when it may hold max_icons and be max_w wide (0 = any width) beside a
# buff chip buff_w wide; the rest become "+n".
func icons_shown(n: int, max_icons: int, max_w: float, buff_w: float, icon: float, gap: float, s: float) -> int:
	var shown = min(n, max_icons)
	if max_w > 0.0:
		while shown > 1 and shown * icon + (shown - 1) * gap + 8.0 * s + (12.0 * s if n > shown else 0.0) + buff_w > max_w:
			shown -= 1
	return shown

# Draws the strip centred at `at`: a dark capsule holding up to max_icons icons (then +n), at most max_w wide.
func _draw_icon_strip(at: Vector2, s: float, max_icons: int, max_w: float = 0.0, list = null):
	var entries = icon_entries() if list == null else list.duplicate()
	if entries.is_empty():
		return
	var buff = null
	if entries[-1]["kind"] == "buff":
		buff = entries.pop_back()
	var icon = (ICON_SIZE_WIDE if wide else ICON_SIZE) * s
	var gap = 2.5 * s
	var fs = int(round(9.0 * s))
	var buff_w = 0.0
	if buff != null:
		buff_w = UITheme.display(700, 0).get_string_size(buff["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0 * s if UITheme.display(700, 0) != null else 30.0 * s
	if tile and max_icons > 3 and max_w > 0.0 and entries.size() > 1:
		# the lane card and the PC table's tiles show every icon that fits: with many of them they get smaller (down to ICON_SIZE_MIN) before any is left out
		var fit = (max_w - buff_w - 8.0 * s - (entries.size() - 1) * gap) / entries.size()
		icon = clamp(fit, min(icon, ICON_SIZE_MIN * s), icon)
	var shown = icons_shown(entries.size(), max_icons, max_w, buff_w, icon, gap, s)
	var more = entries.size() - shown
	var w = shown * icon + max(0, shown - 1) * gap + 8.0 * s + (12.0 * s if more > 0 else 0.0) + buff_w
	if shown == 0:
		w = buff_w + 4.0 * s
	var h = icon + 6.0 * s
	var box = Rect2(at - Vector2(w / 2, h / 2), Vector2(w, h))
	draw_style_box(_rounded(Color(0.02, 0.03, 0.10, 0.92), Color(UITheme.GOLD, 0.55), 1, int(h / 2)), box)
	for i in range(shown):
		var e = entries[i]
		var c = Vector2(box.position.x + 4.0 * s + icon / 2 + i * (icon + gap), at.y)
		if e["kind"] == "status":
			draw_status(self, e["id"], c, icon * 0.5)
			continue
		if e["kind"] == "item":
			# items are their round picture in a ring of their rarity's colour, as on the card (item_icons.gd)
			ItemIcons.draw_icon(self, c, icon * 0.52, {"id": e["id"], "rarity": e.get("rarity", "common"), "count": 1})
		else:
			var tex = texture(ArtFolder.keyword_icon(e["id"]))
			if tex != null:
				draw_texture_rect(tex, Rect2(c - Vector2(icon, icon) / 2, Vector2(icon, icon)), false)
			else:
				var g = icon * 0.4
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0)]), Color(UITheme.GOLD, 0.9))
		if int(e["count"]) > 1:
			var label = str(e["count"]) if e["kind"] == "keyword" else "x%d" % int(e["count"])
			var nc = c + Vector2(icon * 0.45, icon * 0.36)
			var nr = (6.0 if label.length() <= 1 else 8.0) * s
			draw_style_box(_rounded(Color(0.02, 0.03, 0.10, 0.97), Color(UITheme.GOLD_BRIGHT, 0.9), 1, int(nr)), Rect2(nc - Vector2(nr, 6.0 * s), Vector2(nr * 2, 12.0 * s)))
			_center_text(label, nc, int(round(10.0 * s)), UITheme.GOLD_BRIGHT, true)
	var x = box.position.x + 4.0 * s + shown * (icon + gap)
	if more > 0:
		_center_text("+%d" % more, Vector2(x + 4.0 * s, at.y), int(round(10.0 * s)), UITheme.GOLD_BRIGHT, true)
		x += 12.0 * s
	if buff != null:
		# green and pointing up for a buff, red and pointing down for a debuff, gold with no arrow when mixed
		var col = UITheme.good() if buff["up"] else (UITheme.bad().lightened(0.2) if buff["down"] else UITheme.GOLD_BRIGHT)
		var ac = Vector2(x + 4.0 * s, at.y)
		if buff["up"] or buff["down"]:
			var d = 3.5 * s * (1 if buff["up"] else -1)
			draw_colored_polygon(PackedVector2Array([ac + Vector2(-3.5 * s, d), ac + Vector2(0, -d), ac + Vector2(3.5 * s, d)]), col)
		_center_text(buff["text"], Vector2(x + 5.0 * s + buff_w / 2, at.y), fs, col, true)

# A status as an icon, drawn here (statuses are not keywords and have no picture): a snowflake for Frostbite,
# a star in a ring for Stun, a struck-out speech mark for Silence. r is the icon's radius.
static func draw_status(canvas: CanvasItem, id: String, c: Vector2, r: float):
	var lw = max(1.2, r * 0.2)
	match id:
		"frostbite":
			canvas.draw_circle(c, r, Color("#123a5c"))
			canvas.draw_arc(c, r, 0, TAU, 24, Color("#9fe0ff"), 1.0, true)
			for i in range(3):
				var d = Vector2.from_angle(PI / 2 + i * PI / 3) * r * 0.72
				canvas.draw_line(c - d, c + d, Color("#e6f8ff"), lw, true)
				for e in [-1.0, 1.0]:
					var tip = c + d * e * 0.62
					var side = d.orthogonal().normalized() * r * 0.22
					canvas.draw_line(tip, tip + d.normalized() * e * r * 0.2 + side, Color("#e6f8ff"), lw * 0.7, true)
					canvas.draw_line(tip, tip + d.normalized() * e * r * 0.2 - side, Color("#e6f8ff"), lw * 0.7, true)
		"stun":
			canvas.draw_circle(c, r, Color("#4a3606"))
			canvas.draw_arc(c, r, 0, TAU, 24, Color("#ffd86a"), 1.0, true)
			var star = PackedVector2Array()
			for i in range(10):
				star.append(c + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * r * (0.72 if i % 2 == 0 else 0.3))
			canvas.draw_colored_polygon(star, Color("#fff0b0"))
		"silence":
			canvas.draw_circle(c, r, Color("#2c2f3d"))
			canvas.draw_arc(c, r, 0, TAU, 24, Color("#c3c8d8"), 1.0, true)
			canvas.draw_style_box(_rounded(Color("#dfe3ee"), Color(0, 0, 0, 0), 0, int(r * 0.25)), Rect2(c + Vector2(-r * 0.55, -r * 0.42), Vector2(r * 1.1, r * 0.7)))
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, r * 0.2), c + Vector2(-r * 0.38, r * 0.62), c + Vector2(0.0, r * 0.2)]), Color("#dfe3ee"))
			canvas.draw_line(c + Vector2(-r * 0.62, r * 0.62), c + Vector2(r * 0.62, -r * 0.62), Color("#ff5a5a"), lw * 1.1, true)

# An icon entry's picture on any canvas, centred at c.
static func draw_effect(canvas: CanvasItem, e: Dictionary, c: Vector2, r: float):
	match str(e["kind"]):
		"status":
			draw_status(canvas, str(e["id"]), c, r)
		"item":
			ItemIcons.draw_icon(canvas, c, r * 1.04, {"id": e["id"], "rarity": e.get("rarity", "common"), "count": 1})
		"buff":
			var up = 1.0 if e["up"] else -1.0
			var col = UITheme.good() if e["up"] else (EFFECT_BAD if e["down"] else UITheme.GOLD_BRIGHT)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.6, 0.45 * up) * r, c + Vector2(0, -0.6 * up) * r, c + Vector2(0.6, 0.45 * up) * r]), col)
		_:
			var tex = texture(ArtFolder.keyword_icon(str(e["id"])))
			if tex != null:
				var round_off = PackedVector2Array()   # the pictures are round on black squares: only the round part
				var uv = PackedVector2Array()
				for i in range(28):
					var way = Vector2.from_angle(TAU * i / 28.0)
					round_off.append(c + way * r)
					uv.append(Vector2(0.5, 0.5) + way * 0.5)
				canvas.draw_colored_polygon(round_off, Color.WHITE, uv, tex)
			else:
				var g = r * 0.8
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0)]), Color(UITheme.GOLD, 0.9))

# The name banner: a ribbon with pointed ends across the card at height y.
func _banner(y, frame, champ):
	var s = k()
	var bh = _banner_h()
	var l = 4.0 * s
	var r = size.x - 4.0 * s
	var e = bh * 0.5
	var pts = PackedVector2Array([Vector2(l, y), Vector2(l + e, y - bh / 2), Vector2(r - e, y - bh / 2), Vector2(r, y),
		Vector2(r - e, y + bh / 2), Vector2(l + e, y + bh / 2)])
	var fill = Color(0.03, 0.04, 0.11, 0.96) if not champ else Color(0.10, 0.07, 0.03, 0.96)
	draw_colored_polygon(pts, fill)
	# A lighter band along the top edge gives the ribbon some depth.
	draw_colored_polygon(PackedVector2Array([Vector2(l + e, y - bh / 2), Vector2(r - e, y - bh / 2), Vector2(r - e * 0.6, y - bh * 0.2), Vector2(l + e * 0.6, y - bh * 0.2)]), Color(frame, 0.10))
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(frame, 0.85), max(1.0, 1.2 * s), true)
	if champ:
		for x in [l + e * 1.6, r - e * 1.6]:
			draw_circle(Vector2(x, y - bh / 2), 1.6 * s, frame)
			draw_circle(Vector2(x, y + bh / 2), 1.6 * s, frame)

# Power: a cut diamond in amber.
func _power_badge(c, r):
	var pts = PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r * 1.05, 0), c + Vector2(0, r * 1.1), c + Vector2(-r * 1.05, 0)])
	var shadow = PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(0, 1.5))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	draw_colored_polygon(pts, Color("#5a3006"))
	var inner = PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.82)
	draw_colored_polygon(inner, Color("#d88a1e"))
	draw_colored_polygon(PackedVector2Array([inner[0], inner[1], c, inner[3]]), Color(1, 1, 1, 0.12))
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(1, 0.9, 0.7, 0.6), 1.2, true)

# Health: a flat-topped hexagon in crimson.
func _health_badge(c, r):
	var pts = PackedVector2Array()
	for i in range(6):
		var a = TAU * i / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * 1.05)
	var shadow = PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(0, 1.5))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	draw_colored_polygon(pts, Color("#4a0a12"))
	var inner = PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.82)
	draw_colored_polygon(inner, Color("#c42a3a").lerp(Color("#ff6a5a"), stat_pop))
	draw_colored_polygon(PackedVector2Array([inner[3], inner[4], inner[5], inner[0], c]), Color(1, 1, 1, 0.10))
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(1, 0.9, 0.7, 0.6), 1.2, true)

# The spell keystone at the top of the arch: the speed's glyph in its colour.
# A spell's speed emblem at the top of its frame: a keystone filled with the speed's colour and its glyph in dark,
# big enough to tell a spell from a unit at a glance (Thomas, 0.40), also on the top edge that shows in the hand.
func _keystone(c, col):
	var s = k()
	var r = 11.0 * s
	c = c + Vector2(0, 2.0 * s)
	var pts = PackedVector2Array([c + Vector2(-r, -r * 0.6), c + Vector2(r, -r * 0.6), c + Vector2(r * 0.7, r), c + Vector2(-r * 0.7, r)])
	draw_colored_polygon(pts, col)
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color("#0a0f26"), 1.6, true)
	draw_polyline(outline, Color(col.lightened(0.5), 0.9), 0.8, true)
	col = Color("#0a0f26")
	var g = c + Vector2(0, r * 0.15)
	var gr = r * 0.55
	match speed():
		"burst":   # a four-point flash
			var star = PackedVector2Array()
			for i in range(8):
				var rad = gr if i % 2 == 0 else gr * 0.35
				var a = -PI / 2 + TAU * i / 8.0
				star.append(g + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(star, col)
		"fast":    # two chevrons
			for dx in [-gr * 0.45, gr * 0.35]:
				draw_polyline(PackedVector2Array([g + Vector2(dx - gr * 0.3, -gr * 0.7), g + Vector2(dx + gr * 0.35, 0), g + Vector2(dx - gr * 0.3, gr * 0.7)]), col, 2.2 * s, true)
		"focus":   # a ring with a dot
			draw_arc(g, gr * 0.8, 0, TAU, 20, col, 2.0 * s, true)
			draw_circle(g, gr * 0.3, col)
		_:         # slow: an hourglass
			draw_colored_polygon(PackedVector2Array([g + Vector2(-gr * 0.7, -gr * 0.8), g + Vector2(gr * 0.7, -gr * 0.8), g]), col)
			draw_colored_polygon(PackedVector2Array([g, g + Vector2(gr * 0.7, gr * 0.8), g + Vector2(-gr * 0.7, gr * 0.8)]), Color(col, 0.7))

# Faint lines across a spell, landmark or equipment body, in the frame colour.
func _body_pattern(area: Rect2, col):
	if area.size.y < 4:
		return
	var s = k()
	var y = area.position.y + 6.0 * s
	while y < area.end.y - 2:
		draw_line(Vector2(area.position.x + 10.0 * s, y), Vector2(area.end.x - 10.0 * s, y), Color(col, 0.05), 1.0)
		y += 7.0 * s

# Gold curls in a champion's corners.
func _flourishes(r: Rect2, col):
	var s = k()
	var len = 14.0 * s
	for corner in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var p = corner[0]
		var d = corner[1]
		draw_line(p + Vector2(d.x * 3 * s, d.y * len), p + Vector2(d.x * 3 * s, d.y * 3 * s), Color(col, 0.8), 1.3, true)
		draw_line(p + Vector2(d.x * 3 * s, d.y * 3 * s), p + Vector2(d.x * len, d.y * 3 * s), Color(col, 0.8), 1.3, true)
		draw_arc(p + Vector2(d.x * 8 * s, d.y * 8 * s), 3.0 * s, 0, TAU, 12, Color(col, 0.7), 1.0, true)

# Each windowed type gets its own window over the art: spells a pointed arch, landmarks a battlement
# skyline, equipment a shield. The parts of the card outside the window are filled with the card body.
func art_shape(art: Rect2) -> PackedVector2Array:
	var k_type = _type()
	var s = k()
	var cx = art.position.x + art.size.x / 2.0
	var pts = PackedVector2Array()
	var l = art.position.x + 6.0 * s
	var rr = art.end.x - 6.0 * s
	var b = art.end.y
	if k_type == "spell":
		# A pointed (two-centred) arch: each side is an arc centred on the opposite spring point.
		var span = rr - l
		var spring = art.position.y + span * 0.62
		pts.append(Vector2(cx, b))
		pts.append(Vector2(l, b))
		pts.append(Vector2(l, spring))
		var steps = 14
		var a0 = PI
		var a1 = PI + acos(0.5)   # where the left arc (centred on the right spring) meets the apex
		for i in range(1, steps + 1):
			var a = lerp(a0, a1, float(i) / steps)
			pts.append(Vector2(rr, spring) + Vector2(cos(a), sin(a)) * span)
		var apex = pts[pts.size() - 1]
		apex.x = cx
		pts[pts.size() - 1] = apex
		for i in range(1, steps + 1):
			var a = lerp(-acos(0.5), 0.0, float(i) / steps)
			pts.append(Vector2(l, spring) + Vector2(cos(a), sin(a)) * span)
		pts.append(Vector2(rr, b))
		# Clamp the apex inside the art.
		for i in range(pts.size()):
			pts[i].y = max(pts[i].y, art.position.y + 4.0 * s)
	elif k_type == "landmark":
		# A skyline of towers: low walls with two raised towers and a central spire.
		var top = art.position.y + 10.0 * s
		var wall = art.position.y + 30.0 * s
		var span = rr - l
		var xs = [0.0, 0.18, 0.18, 0.30, 0.30, 0.44, 0.50, 0.56, 0.70, 0.70, 0.82, 0.82, 1.0]
		var ys = [wall, wall, top + 8.0 * s, top + 8.0 * s, wall, wall, top - 4.0 * s, wall, wall, top + 8.0 * s, top + 8.0 * s, wall, wall]
		pts.append(Vector2(cx, b))
		pts.append(Vector2(l, b))
		for i in range(xs.size()):
			pts.append(Vector2(l + span * xs[i], ys[i]))
		pts.append(Vector2(rr, b))
	elif k_type == "equipment":
		var t = art.position.y + 6.0 * s
		var h = b - t
		pts.append(Vector2(cx, b))
		pts.append(Vector2(l, b - h * 0.12))
		pts.append(Vector2(l, t + h * 0.12))
		pts.append(Vector2(cx - (rr - l) * 0.18, t + h * 0.04))
		pts.append(Vector2(cx, t))
		pts.append(Vector2(cx + (rr - l) * 0.18, t + h * 0.04))
		pts.append(Vector2(rr, t + h * 0.12))
		pts.append(Vector2(rr, b - h * 0.12))
	return pts

func _draw_crest(at, color):
	var s = k()
	var pts = PackedVector2Array([at + Vector2(-14, 0) * s, at + Vector2(-10, -8) * s, at + Vector2(-5, -2) * s, at + Vector2(0, -11) * s,
		at + Vector2(5, -2) * s, at + Vector2(10, -8) * s, at + Vector2(14, 0) * s])
	var fill = pts.duplicate()
	fill.append(at + Vector2(14, 3) * s)
	fill.append(at + Vector2(-14, 3) * s)
	draw_colored_polygon(fill, Color("#3a2608"))
	pts.append(at + Vector2(14, 3) * s)
	pts.append(at + Vector2(-14, 3) * s)
	pts.append(pts[0])
	draw_polyline(pts, color, 1.5, true)

# The card back: deep blue with a gold frame, a fine lattice and a star sigil, with ornaments at the top and
# bottom edges too, so a card that only peeks into view (the enemy's hand at the top of the table) still reads
# as a designed back. Drawn to scale from the 44 px deck pile to big previews.
func _draw_back(rect):
	var st = back_override if back_override != null else back_style
	var s = max(rect.size.x / 112.0, 0.4)
	var gold = Color(str(st.get("frame", "#c9a24a")))
	var edge_col = Color(str(st.get("body", "#0a1238")))
	var glow_col = Color(str(st.get("glow", "#1c2f88")))
	draw_style_box(_rounded(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 10), Rect2(3, 5, size.x, size.y))
	draw_style_box(_rounded(edge_col.lerp(glow_col, 0.3), gold.darkened(0.1), max(1, int(round(2 * s))), int(round(10 * s)) + 2), rect)
	var inner = rect.grow(-max(3.0, 6.0 * s))
	# Body: darker at the edges, a soft glow in the middle.
	for i in range(10):
		var t = float(i) / 10.0
		var mid = 1.0 - abs(t - 0.5) * 2.0
		draw_rect(Rect2(inner.position.x, inner.position.y + inner.size.y * t, inner.size.x, inner.size.y / 10.0 + 1),
			edge_col.lerp(glow_col, mid * 0.8))
	var c = inner.get_center()
	draw_circle(c, min(inner.size.x, inner.size.y) * 0.42, Color(glow_col.lightened(0.4), 0.10))
	_draw_back_lattice(str(st.get("lattice", "diagonal")), inner, s, gold)
	var lw = max(1.0, 1.4 * s)
	# Inner frame line and corner brackets.
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color(gold, 0.45), 1, int(round(6 * s))), inner)
	var k = 10.0 * s
	for corner in [inner.position, Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y), inner.end]:
		var dx = 1.0 if corner.x < c.x else -1.0
		var dy = 1.0 if corner.y < c.y else -1.0
		var p = corner + Vector2(dx, dy) * 3.0 * s
		draw_polyline(PackedVector2Array([p + Vector2(0, dy * k), p, p + Vector2(dx * k, 0)]), gold, lw, true)
		draw_circle(p + Vector2(dx, dy) * 4.0 * s, 1.2 * s + 0.4, Color(gold, 0.8))
	# Top and bottom ornaments: a rule with a diamond in the middle.
	for edge in [inner.position.y + 13.0 * s, inner.end.y - 13.0 * s]:
		var half = inner.size.x * 0.30
		draw_line(Vector2(c.x - half, edge), Vector2(c.x - 6.0 * s, edge), Color(gold, 0.6), lw, true)
		draw_line(Vector2(c.x + 6.0 * s, edge), Vector2(c.x + half, edge), Color(gold, 0.6), lw, true)
		var d = 4.5 * s + 1.0
		var diamond = PackedVector2Array([Vector2(c.x, edge - d), Vector2(c.x + d, edge), Vector2(c.x, edge + d), Vector2(c.x - d, edge)])
		draw_colored_polygon(diamond, gold)
	# The sigil inside two rings.
	var r = min(inner.size.x, inner.size.y) * 0.24
	draw_circle(c, r * 1.05, edge_col)
	draw_arc(c, r * 1.05, 0, TAU, 48, gold, max(1.0, 2.0 * s), true)
	draw_arc(c, r * 0.82, 0, TAU, 48, Color(gold, 0.55), lw * 0.8, true)
	draw_back_sigil(self, str(st.get("sigil", "star")), c, r, gold, edge_col, lw)
	for i in range(8):
		var ang = TAU * i / 8.0 + PI / 8
		draw_line(c + Vector2(cos(ang), sin(ang)) * r * 1.12, c + Vector2(cos(ang), sin(ang)) * r * 1.38, Color(gold, 0.7), lw * 0.8, true)

# The faint pattern over a card back: diagonal (a lattice), grid, rings, dots or none.
func _draw_back_lattice(kind, inner, s, gold):
	var faint = Color(gold, 0.08)
	var step = max(6.0, 12.0 * s)
	match kind:
		"grid":
			var x = inner.position.x + step / 2
			while x < inner.end.x:
				draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), faint, 1.0)
				x += step
			var y = inner.position.y + step / 2
			while y < inner.end.y:
				draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), faint, 1.0)
				y += step
		"rings":
			var c = inner.get_center()
			var rr = step
			while rr < inner.size.length() / 2:
				_arc_in(c, rr, inner, faint)
				rr += step
		"dots":
			var y = inner.position.y + step / 2
			var row = 0
			while y < inner.end.y:
				var x = inner.position.x + step / 2 + (step / 2 if row % 2 == 1 else 0.0)
				while x < inner.end.x:
					draw_circle(Vector2(x, y), max(0.8, 1.1 * s), Color(gold, 0.14))
					x += step
				y += step
				row += 1
		"none":
			pass
		_:
			var off = -inner.size.y
			while off < inner.size.x:
				var a = inner.position + Vector2(off, 0)
				var b = a + Vector2(inner.size.y, inner.size.y)
				var a2 = inner.position + Vector2(off + inner.size.y, 0)
				var b2 = a2 + Vector2(-inner.size.y, inner.size.y)
				for seg in [[a, b], [a2, b2]]:
					var part = clip_segment(seg[0], seg[1], inner)
					if not part.is_empty():
						draw_line(part[0], part[1], Color(gold, 0.07), 1.0)
				off += step

# A circle drawn only where it is inside `r` (short arcs, so rings stay inside the card).
func _arc_in(c, radius, r, col):
	var n = 48
	var prev = null
	for i in range(n + 1):
		var p = c + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * radius
		if prev != null and r.has_point(p) and r.has_point(prev):
			draw_line(prev, p, col, 1.0)
		prev = p

# The card back sigil: star, sun, moon, rune, leaf, wave, crown or eye. Static so the Cosmetics screen can draw
# the same sigils on its own swatches (canvas: any CanvasItem inside its _draw).
static func draw_back_sigil(canvas, kind, c, r, gold, dark, lw):
	match kind:
		"sun":
			for i in range(12):
				var ang = TAU * i / 12.0
				var tip = c + Vector2(cos(ang), sin(ang)) * r * 0.78
				var side = Vector2(-sin(ang), cos(ang)) * r * 0.09
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(ang), sin(ang)) * r * 0.36 + side, tip, c + Vector2(cos(ang), sin(ang)) * r * 0.36 - side]), Color(gold, 0.9))
			canvas.draw_circle(c, r * 0.36, Color(gold, 0.95))
			canvas.draw_circle(c, r * 0.22, Color("#fff0c8"))
		"moon":
			canvas.draw_circle(c, r * 0.62, Color(gold, 0.95))
			canvas.draw_circle(c + Vector2(r * 0.26, -r * 0.14), r * 0.52, dark)
			for spot in [Vector2(0.55, 0.45), Vector2(0.4, -0.55), Vector2(-0.1, 0.7)]:
				canvas.draw_circle(c + spot * r, r * 0.05 + 0.5, Color(gold, 0.8))
		"rune":
			for i in range(6):
				var ang = TAU * i / 6.0 - PI / 2
				var dir = Vector2(cos(ang), sin(ang))
				var tip = c + dir * r * 0.7
				canvas.draw_line(c, tip, gold, lw * 1.4, true)
				var mid = c + dir * r * 0.45
				var side = Vector2(-dir.y, dir.x) * r * 0.16
				canvas.draw_line(mid, mid + dir * r * 0.14 + side, gold, lw, true)
				canvas.draw_line(mid, mid + dir * r * 0.14 - side, gold, lw, true)
			canvas.draw_circle(c, r * 0.12, Color("#ffffff"))
		"leaf":
			var pts = PackedVector2Array()
			for i in range(25):
				var t = float(i) / 24.0
				var y = lerp(-0.72, 0.62, t)
				var w = sin(t * PI) * 0.36
				pts.append(c + Vector2(w, y) * r)
			for i in range(24, -1, -1):
				var t = float(i) / 24.0
				var y = lerp(-0.72, 0.62, t)
				var w = sin(t * PI) * 0.36
				pts.append(c + Vector2(-w, y) * r)
			canvas.draw_colored_polygon(pts, Color(gold, 0.9))
			canvas.draw_line(c + Vector2(0, -0.6) * r, c + Vector2(0, 0.8) * r, dark, lw, true)
			for k in range(3):
				var y = -0.3 + k * 0.28
				canvas.draw_line(c + Vector2(0, y) * r, c + Vector2(0.24, y - 0.16) * r, dark, lw * 0.7, true)
				canvas.draw_line(c + Vector2(0, y) * r, c + Vector2(-0.24, y - 0.16) * r, dark, lw * 0.7, true)
		"wave":
			for k in range(3):
				var y = (k - 1) * 0.3
				var pts = PackedVector2Array()
				for i in range(21):
					var x = lerp(-0.7, 0.7, float(i) / 20.0)
					pts.append(c + Vector2(x, y + sin(x * 6.0 + k) * 0.1) * r)
				canvas.draw_polyline(pts, Color(gold, 0.95 - k * 0.15), lw * 1.6, true)
		"crown":
			var base_y = 0.35
			var pts = PackedVector2Array([c + Vector2(-0.6, base_y) * r, c + Vector2(-0.62, -0.35) * r, c + Vector2(-0.3, 0.0) * r,
				c + Vector2(0, -0.6) * r, c + Vector2(0.3, 0.0) * r, c + Vector2(0.62, -0.35) * r, c + Vector2(0.6, base_y) * r])
			canvas.draw_colored_polygon(pts, Color(gold, 0.95))
			canvas.draw_rect(Rect2(c + Vector2(-0.6, base_y + 0.06) * r, Vector2(1.2, 0.16) * r), Color(gold, 0.95))
			for x in [-0.62, 0.0, 0.62]:
				canvas.draw_circle(c + Vector2(x, -0.42 if x == 0.0 else -0.38) * r + Vector2(0, -r * 0.12), r * 0.08 + 0.4, Color("#fff0c8"))
		"eye":
			var pts = PackedVector2Array()
			for i in range(21):
				var x = lerp(-0.75, 0.75, float(i) / 20.0)
				pts.append(c + Vector2(x, -sqrt(max(0.0, 0.5625 - x * x)) * 0.55) * r)
			for i in range(20, -1, -1):
				var x = lerp(-0.75, 0.75, float(i) / 20.0)
				pts.append(c + Vector2(x, sqrt(max(0.0, 0.5625 - x * x)) * 0.55) * r)
			canvas.draw_colored_polygon(pts, Color(gold, 0.9))
			canvas.draw_circle(c, r * 0.3, dark)
			canvas.draw_circle(c, r * 0.14, Color(gold, 0.95))
			canvas.draw_circle(c + Vector2(-r * 0.08, -r * 0.08), r * 0.05 + 0.4, Color("#ffffff"))
		_:
			var star = PackedVector2Array()
			for i in range(16):
				var ang = -PI / 2 + TAU * i / 16.0
				var rr = r * (0.72 if i % 4 == 0 else (0.46 if i % 2 == 0 else 0.22))
				star.append(c + Vector2(cos(ang), sin(ang)) * rr)
			canvas.draw_colored_polygon(star, Color(gold, 0.9))
			canvas.draw_circle(c, r * 0.12, Color("#fff3c4"))

# The part of the segment p -> q inside `r` as [start, end], or [] when it misses `r` (Liang-Barsky clipping:
# worked out, not stepped along the line; the card back's lattice called a 33-step search ~900 times a redraw).
static func clip_segment(p: Vector2, q: Vector2, r: Rect2) -> Array:
	var d = q - p
	var t0 = 0.0
	var t1 = 1.0
	for e in [[-d.x, p.x - r.position.x], [d.x, r.end.x - p.x], [-d.y, p.y - r.position.y], [d.y, r.end.y - p.y]]:
		var pk = float(e[0])
		var qk = float(e[1])
		if is_zero_approx(pk):
			if qk < 0.0:
				return []
			continue
		var t = qk / pk
		if pk < 0.0:
			t0 = max(t0, t)
		else:
			t1 = min(t1, t)
		if t0 > t1:
			return []
	return [p + d * t0, p + d * t1]

# ---------- procedural art ----------
# A small painted scene per card, seeded by its id: sky, a glowing moon, stars, layered ridges and a
# type sigil. Shapes are cached and only rebuilt when the card is resized.
# Pack card images, loaded once per file. Imported textures are used when the project has them; otherwise
# the file is read directly (user packs, or a project without an import cache).
static var _textures = {}

static func texture(path) -> Variant:
	if path == "":
		return null
	if _textures.has(path):
		return _textures[path]
	var tex = null
	if ArtFolder.is_imported(path):
		tex = load(path)
	if tex == null:
		var img = ArtFolder.load_image(path)
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_textures[path] = tex
	return tex

# Draws an image so it covers `area` (cropped to keep its shape; `focus` 0-1 picks how high the crop sits).
func _draw_cover(tex, area, focus = 0.3):
	# (with art_zoom, the full card view's parallax slides the picture a little inside its frame)
	draw_texture_rect_region(tex, area, _cover_src(tex, area, focus))

# Card pictures (704 px wide files) are kept in three sizes: a thumbnail for roster-sized cards, a small copy for
# hand, board and grid cards, and the file's own size for big previews. Every cache drops the least recently used
# picture past its limit.
# On screen, thumbnails and small copies are decoded on worker threads (the card shows a dark wash, then the
# picture), and each shrunk copy is saved under user://art_thumbs, so later visits read a small file instead of
# decoding the full picture again. Without threads (art_budget_usec 0 for screenshots, async_art false, or an
# imported picture not yet in the thumbnail cache) at most art_budget_usec per frame is spent decoding on the main
# thread and the rest load over the next frames, so opening a screen full of cards does not stall on a phone.
# The tier is picked by the card's size in screen pixels (width x art_scale), so a 1440p or 4K screen gets bigger
# copies than a 1280x800 window and no picture is stretched up (2026-12-08, Thomas: "on pc the quality of the images
# are not good"). Shrunk copies use Lanczos: Godot's cubic resize reads only 4x4 pixels, so a 704 px picture shrunk
# to 224 came out grainy and jagged (26 dB against a proper shrink; Lanczos 56 dB).
const THUMB_ART_WIDTH = 224
const THUMB_CARD_UP_TO = 112   # a card this wide (layout px) is a thumbnail at the 800 px layout (art_scale 1)
const SMALL_ART_WIDTH = 352
const SMALL_CARD_UP_TO = 170
const LARGE_ART_WIDTH = 528   # big cards on 1440p/4K screens: a 704 px picture drawn under ~530 px is shrunk first
const THUMB_DIR = "user://art_thumbs"
const THUMB_VERSION = 2   # bump to drop every saved thumbnail (2: Lanczos instead of the grainy cubic shrink)
static var art_scale = 1.0   # screen pixels per layout pixel (main.fit_window_shape on PC, fit_canvas on phones)
static var art_cache_limit = {"thumb": 420, "small": 300, "large": 80, "full": 40}
# Phones keep fewer decoded pictures (phone speed pass 2026-12-08): the old limits could hold about 550 MB of
# pictures, and a phone's graphics share its memory. Pictures dropped here come back from user://art_thumbs.
const PC_ART_CACHE = {"thumb": 420, "small": 300, "large": 80, "full": 40}
const PHONE_ART_CACHE = {"thumb": 300, "small": 120, "large": 40, "full": 8}
# On top of the counts, every tier together stays under a memory budget (2026-12-09, Thomas: "the amount of ram usage
# is too high"): the counts above let the cache reach ~520 MB of decoded pictures on PC and a walk through the lists
# and one battle held 112 MB. Pictures on screen keep their own reference (_shown_tex, the _held_art meta), so the
# budget only decides how many off-screen pictures wait for a revisit; those come back from user://art_thumbs on a
# worker thread. Decoded pictures cost width x height x 4 bytes on the graphics side, which phones and PCs with
# integrated graphics take from the same memory.
const PC_ART_CACHE_MB = 64.0
const PHONE_ART_CACHE_MB = 40.0   # 32 until 3.0.1, whose phone pictures are about twice as wide
static var art_cache_mb = PC_ART_CACHE_MB
static var _art_bytes = 0
static var art_budget_usec = 6000   # 0 = no limit (screenshots)
static var async_art = true         # decode on worker threads when on screen (tests turn it off)
static var thumb_cache = true       # save shrunk copies under THUMB_DIR
static var _art = {}
static var _budget_frame = -1
static var _budget_used = 0
static var art_loads = 0   # pictures decoded so far (tests)

static func art_tier(width):
	var px = float(width) * max(art_scale, 1.0)
	if px <= THUMB_ART_WIDTH:
		return "thumb"
	if px <= SMALL_ART_WIDTH:
		return "small"
	return "large" if px <= LARGE_ART_WIDTH else "full"

static func tier_width(tier) -> int:
	return {"thumb": THUMB_ART_WIDTH, "small": SMALL_ART_WIDTH, "large": LARGE_ART_WIDTH}.get(tier, 0)

# The picture at `path` for a card drawn `width` px wide, or null. With budget, a picture that is not ready yet
# returns null and pending_art is set: it is decoded on a worker thread (the card is redrawn when it arrives) or,
# without threads, in a later frame.
static var pending_art = false
static func card_texture(path, width, budget = false) -> Variant:
	if path == "":
		return null
	var tier = art_tier(width)
	var key = tier + "|" + path
	if _art.has(key):
		var hit = _art[key]
		_art.erase(key)
		_art[key] = hit
		return hit
	# On screen every size decodes on a worker thread where it can. Without threads, big previews (one picture
	# the player is looking at) load at once and the frame budget is for screens full of small cards.
	if budget and art_budget_usec > 0 and async_art and _can_thread(path, tier):
		_request(path, tier, key)
		pending_art = true
		return null
	if budget and art_budget_usec > 0 and tier != "full":
		var frame = Engine.get_process_frames()
		if frame != _budget_frame:
			_budget_frame = frame
			_budget_used = 0
		if _budget_used >= art_budget_usec:
			pending_art = true
			return null
	var start = Time.get_ticks_usec()
	var tex = null
	var img = _thumb_read(path, tier)
	if img == null:
		if ArtFolder.is_imported(path):
			var res = load(path)
			if res is Texture2D:
				tex = res
				# An imported picture is used as it is unless it can be shrunk for small cards.
				if tier != "full" and res.get_width() > tier_width(tier):
					img = res.get_image()
					if img != null and img.is_compressed():
						img = null
		if img == null and tex == null:
			img = ArtFolder.load_image(path)
		if img != null and tier != "full":
			img = _shrunk_copy(path, tier, img)
	if img != null:
		tex = ImageTexture.create_from_image(img)
		_note_art(path, img)   # a tiny copy, for the landscape cut board tiles show (art_focus)
	art_loads += 1
	_budget_used += Time.get_ticks_usec() - start
	_store(key, tex)
	return tex

static func _store(key, tex):
	if _art.has(key):
		_art_bytes -= _bytes_of(_art[key])
		_art.erase(key)   # back in as the newest: left in its old place it stopped the clearing below short
	_art[key] = tex
	_art_bytes += _bytes_of(tex)
	var tier = key.get_slice("|", 0)
	var same_tier = _art.keys().filter(func(k): return k.begins_with(tier + "|"))
	for i in range(same_tier.size() - int(art_cache_limit.get(tier, 300))):
		_drop(same_tier[i])
	# the memory budget: the least recently used pictures go first, whatever their tier (never the one just stored)
	var budget = int(art_cache_mb * 1048576.0)
	if _art_bytes > budget:
		for k in _art.keys():
			if _art_bytes <= budget or k == key:
				break
			_drop(k)

static func _drop(key):
	if _art.has(key):
		_art_bytes -= _bytes_of(_art[key])
		_art.erase(key)

static func _bytes_of(tex) -> int:
	return tex.get_width() * tex.get_height() * 4 if tex is Texture2D else 0

# Decoded pictures held by the cache, in MB (tools/memory_walk.gd, tests).
static func art_cache_used_mb() -> float:
	return _art_bytes / 1048576.0

static func _shrink(img: Image, tier) -> Image:
	var w = tier_width(tier)
	if w > 0 and img.get_width() > w:
		img.resize(w, max(1, int(round(float(w) * img.get_height() / img.get_width()))), Image.INTERPOLATE_LANCZOS)
	return img

# `img` at the tier's width, saved for next time. A plain file that is no wider than that (most of the phone art
# pack) is as quick to read as its copy would be: saving one would only fill the phone and squeeze it a second time.
static func _shrunk_copy(path, tier, img: Image) -> Image:
	var smaller = img.get_width() > tier_width(tier)
	img = _shrink(img, tier)
	if smaller or ArtFolder.is_imported(path):
		_thumb_write(path, tier, img)
	return img

static func clear_art_cache():
	_art.clear()
	_art_bytes = 0
	_focus_thumbs.clear()
	_focus_rows.clear()
	_focus.clear()

# ---------- saved thumbnails (user://art_thumbs) ----------
# Named after the picture's path, size and change time, so a changed picture gets a new thumbnail. Imported pictures
# (phones) have no file to stamp, so they carry the game version: a new build that replaces pictures (the themed art
# of 2026-12-05 did) makes new thumbnails instead of showing the old ones. Phones add the installed art pack's id
# (src/content/art_pack.gd), so a new art download does the same.
static var _stamps = {}
static func _thumb_path(path, tier) -> String:
	if not _stamps.has(path):
		var stamp = "imported_" + str(ProjectSettings.get_setting("application/config/version", "")) + ArtPack.stamp()
		if FileAccess.file_exists(path):
			stamp = "%d_%d" % [FileAccess.get_modified_time(path), FileAccess.get_size(path)]
		_stamps[path] = stamp
	return THUMB_DIR.path_join("%s_%s.img" % [tier, ("%d|%s|%s" % [THUMB_VERSION, path, _stamps[path]]).md5_text()])

static func _thumb_read(path, tier) -> Variant:
	if not thumb_cache or tier == "full":
		return null
	var bytes = FileAccess.get_file_as_bytes(_thumb_path(path, tier))
	if bytes.size() < 8:
		return null
	var img = Image.new()
	# A thumbnail is a JPEG, or a WebP when the picture has see-through parts.
	var err = img.load_jpg_from_buffer(bytes) if bytes[0] == 0xFF else img.load_webp_from_buffer(bytes)
	return img if err == OK and not img.is_empty() else null

static func _thumb_write(path, tier, img: Image):
	if not thumb_cache or tier == "full" or img == null or img.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(THUMB_DIR)
	var bytes = img.save_jpg_to_buffer(0.9) if img.detect_alpha() == Image.ALPHA_NONE else img.save_webp_to_buffer(true, 0.9)
	var f = FileAccess.open(_thumb_path(path, tier), FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)
		f.close()

# The saved thumbnails are capped on disk (2026-12-10, specs check: the folder had no limit and every update that
# changes picture stamps (a new version on phones, a new art pack) starts a fresh set beside the old one). At start-up
# the real game trims the folder on a worker thread: when it holds more than the budget, the oldest files go until
# it is under THUMB_TRIM_TO of it. A trimmed thumbnail is made again from the picture the next time it shows.
const PC_THUMB_MB = 400.0
const PHONE_THUMB_MB = 200.0
const THUMB_TRIM_TO = 0.8
# Returns [files removed, MB left]. dir and budget are parameters for tests.
static func trim_thumbs(budget_mb: float, dir = THUMB_DIR) -> Array:
	var files = []
	var total = 0
	for name in DirAccess.get_files_at(dir):
		if not name.ends_with(".img"):
			continue
		var p = dir.path_join(name)
		var size = FileAccess.get_size(p)
		files.append([FileAccess.get_modified_time(p), name, size])
		total += size
	var budget = int(budget_mb * 1048576.0)
	var removed = 0
	if total > budget:
		files.sort()   # oldest first (names break ties, so the order is the same every time)
		var goal = int(budget * THUMB_TRIM_TO)
		for f in files:
			if total <= goal:
				break
			if DirAccess.remove_absolute(dir.path_join(f[1])) == OK:
				total -= f[2]
				removed += 1
	return [removed, total / 1048576.0]

static func _thumb_exists(path, tier) -> bool:
	return thumb_cache and FileAccess.file_exists(_thumb_path(path, tier))

# ---------- decoding on worker threads ----------
static var _jobs = {}     # key -> WorkerThreadPool task id
static var _results = {}  # key -> Image (or null), written by the workers
static var _lock = Mutex.new()
static var _waiting = {}  # key -> [WeakRef to cards that drew without it]
static var _polling = false

# Plain files decode anywhere. An imported picture (the Android build) has to be read back from the GPU on the
# main thread the first time; after that its saved thumbnail decodes on a thread.
static func _can_thread(path, tier) -> bool:
	if OS.get_processor_count() < 2 or Engine.get_main_loop() == null:
		return false
	if tier == "full":
		return not ArtFolder.is_imported(path)   # an imported full-size picture is just loaded, no decoding
	return _thumb_exists(path, tier) or not ArtFolder.is_imported(path)

static func _request(path, tier, key):
	if _jobs.has(key):
		return
	_thumb_path(path, tier)   # fill _stamps here: the workers only read it
	_jobs[key] = WorkerThreadPool.add_task(_decode_job.bind(path, tier, key), false, "card art")
	if not _polling:
		_polling = true
		Engine.get_main_loop().process_frame.connect(_poll)

static func _decode_job(path, tier, key):
	var img = _thumb_read(path, tier)
	if img == null:
		img = ArtFolder.load_image(path)
		if img != null and tier != "full":
			img = _shrunk_copy(path, tier, img)
	_lock.lock()
	_results[key] = img
	_lock.unlock()

static func _poll():
	for key in _jobs.keys():
		var id = _jobs[key]
		if not WorkerThreadPool.is_task_completed(id):
			continue
		WorkerThreadPool.wait_for_task_completion(id)
		_jobs.erase(key)
		_lock.lock()
		var img = _results.get(key)
		_results.erase(key)
		_lock.unlock()
		art_loads += 1
		_store(key, ImageTexture.create_from_image(img) if img != null else null)
		if img != null and key.get_slice("|", 0) != "full":
			_note_art(key.substr(key.find("|") + 1), img)   # a tiny copy, for the landscape cut board tiles show
		var tex = _art.get(key)
		for ref in _waiting.get(key, []):
			var w = ref.get_ref()
			if w != null and is_instance_valid(w):
				# Handed over directly: other pictures arriving in this frame may push it out of the cache.
				w._shown_key = key
				w._shown_tex = tex
				w.queue_redraw()
		_waiting.erase(key)
		for ref in _redraws.get(key, []):
			var n = ref.get_ref()
			if n != null and is_instance_valid(n):
				_hold(n, key, tex)
				n.queue_redraw()
		_redraws.erase(key)
	if _jobs.is_empty() and _polling:
		_polling = false
		if Engine.get_main_loop().process_frame.is_connected(_poll):
			Engine.get_main_loop().process_frame.disconnect(_poll)

# A picture for any control that draws one itself (picture tiles, banners, the star chart, Mark medallions, item
# icons): card_texture on screen, so it decodes on a worker thread instead of holding up the frame, and `node` is
# redrawn when it arrives (null until then; the node draws its no-picture look meanwhile). The node keeps its own
# reference to the pictures it was given, so the shared cache dropping one never makes it decode again.
static var _redraws = {}   # key -> [WeakRef to controls waiting for that picture]
static func texture_for(node: CanvasItem, path, width) -> Variant:
	if str(path) == "":
		return null
	var key = art_tier(width) + "|" + str(path)
	pending_art = false
	var tex = card_texture(str(path), width, node.is_inside_tree())
	if tex != null:
		_hold(node, key, tex)
		return tex
	var held = node.get_meta(&"_held_art", {})
	if held.has(key):
		pending_art = false
		return held[key]
	if pending_art and node.is_inside_tree():
		if _jobs.has(key):
			var list = _redraws.get(key, [])
			for ref in list:
				if ref.get_ref() == node:
					return null
			list.append(weakref(node))
			_redraws[key] = list
		elif not node.get_tree().process_frame.is_connected(node.queue_redraw):
			node.get_tree().process_frame.connect(node.queue_redraw, CONNECT_ONE_SHOT)
	return null

static func _hold(node, key, tex):
	var held = node.get_meta(&"_held_art", {})
	if held.get(key) != tex:
		held[key] = tex
		node.set_meta(&"_held_art", held)

# Waits for every picture being decoded and hands them to their cards (tests, screenshots).
static func finish_art():
	CardFrame.finish()
	while not _jobs.is_empty():
		var busy = false
		for key in _jobs:
			if not WorkerThreadPool.is_task_completed(_jobs[key]):
				busy = true
		if busy:
			OS.delay_usec(500)
		else:
			_poll()

# The width this card's picture is picked for. The wide lane card uses the small copy (it is a cut of the picture
# at most ~250 px wide), so a unit stepping into the lane never waits for, or holds, a full-size picture.
func art_width() -> float:
	return min(size.x, float(SMALL_CARD_UP_TO)) if wide else size.x

# This card's picture at its size (see card_texture), or the one it already shows while that is reloaded.
func _picture(on_screen = null) -> Variant:
	var path = str(info.get("art_file", ""))
	pending_art = false
	var tex = card_texture(path, art_width(), is_inside_tree() if on_screen == null else on_screen)
	var key = art_tier(art_width()) + "|" + path
	if tex == null and pending_art and _shown_key == key and _shown_tex != null:
		pending_art = false
		return _shown_tex
	if tex != null:
		_shown_key = key
		_shown_tex = tex
	return tex

# Asks for a redraw when the picture this card is waiting for arrives (or polls the frame budget without threads).
func _wait_for_art(path):
	if not is_inside_tree():
		return
	var key = art_tier(art_width()) + "|" + path
	if _jobs.has(key):
		var list = _waiting.get(key, [])
		for ref in list:
			if ref.get_ref() == self:
				return
		list.append(weakref(self))
		_waiting[key] = list
	elif not get_tree().process_frame.is_connected(queue_redraw):
		# Try again next frame (never deferred within this one: that would loop while the frame's budget is spent).
		get_tree().process_frame.connect(queue_redraw, CONNECT_ONE_SHOT)

func _draw_art(art):
	pending_art = false
	var picture = _picture()
	if pending_art:
		_wait_for_art(str(info.get("art_file", "")))
	if picture == null and pending_art:
		# Still loading: a dark wash now, the picture on a later frame.
		draw_rect(art, Color(0.07, 0.08, 0.13))
		return
	if picture != null:
		var other = _fused_picture()
		if other != null:
			FusedLook.split(self, art, picture, other, 0.2, 0.2, k(), art_pan, max(1.0, art_zoom))
		else:
			_draw_cover(picture, art, 0.2)
		for i in range(6):
			var t = float(i) / 6.0
			draw_rect(Rect2(art.position.x, art.end.y - 14 + 14 * t, art.size.x, 14.0 / 6.0 + 1), Color(0.02, 0.03, 0.09, t * 0.8))
		return
	var kind = _kind()
	var sky = SKIES.get(kind, SKIES["unit"])
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(str(info.get("id", info.get("name", ""))).get_slice("@", 0))
	var hue_shift = 0.0 if kind == "champion" else rng.randf_range(-0.04, 0.04)
	var look = info.get("art", {})
	if typeof(look) != TYPE_DICTIONARY:
		look = {}
	if look.has("hue"):
		# A chosen hue (0-359) recolours the whole scene, keeping the type's light and dark balance.
		hue_shift = float(int(look["hue"]) % 360) / 360.0 - sky[1].h
	var top = _shift(sky[0], hue_shift)
	var horizon = _shift(sky[1], hue_shift)
	var glow = _shift(sky[2], hue_shift) if look.has("hue") else sky[2]
	var bands = 14
	for i in range(bands):
		var t = float(i) / bands
		draw_rect(Rect2(art.position.x, art.position.y + art.size.y * t, art.size.x, art.size.y / bands + 1), top.lerp(horizon, pow(t, 1.4)))
	# Stars
	for i in range(int(art.size.x * art.size.y / 900.0)):
		var p = art.position + Vector2(rng.randf() * art.size.x, rng.randf() * art.size.y * 0.55)
		draw_circle(p, rng.randf_range(0.4, 1.1), Color(1, 1, 1, rng.randf_range(0.25, 0.8)))
	# Moon or sun with halo
	var side = rng.randf_range(0.14, 0.30)
	if rng.randf() < 0.5:
		side = 1.0 - side
	var moon = art.position + Vector2(art.size.x * side, art.size.y * rng.randf_range(0.16, 0.32))
	var mr = art.size.x * rng.randf_range(0.08, 0.14)
	for k in range(5):
		_clipped_circle(moon, mr * (2.6 - k * 0.35), Color(glow, 0.05 + k * 0.02), art)
	draw_circle(moon, mr, Color(glow, 0.85))
	draw_circle(moon + Vector2(mr * 0.35, -mr * 0.2), mr * 0.85, Color(glow.lerp(horizon, 0.35), 0.5))
	# Ridges, back to front
	var ridge_cols = [horizon.darkened(0.30).lerp(top, 0.15), horizon.darkened(0.58).lerp(top, 0.35), top.darkened(0.55)]
	for layer in range(3):
		var base_y = art.position.y + art.size.y * (0.56 + layer * 0.14)
		var amp = art.size.y * (0.22 - layer * 0.05)
		var col = ridge_cols[layer]
		var pts = PackedVector2Array()
		pts.append(Vector2(art.position.x, art.end.y))
		var steps = 16 - layer * 4
		var y = base_y - rng.randf() * amp * 0.5
		for s in range(steps + 1):
			var x = art.position.x + art.size.x * s / steps
			y = clamp(y + rng.randf_range(-amp, amp) * 0.75, base_y - amp, base_y + amp * 0.35)
			pts.append(Vector2(x, min(y, art.end.y)))
		pts.append(Vector2(art.end.x, art.end.y))
		draw_colored_polygon(pts, col)
		var rim = PackedVector2Array()
		for q in range(1, pts.size() - 1):
			rim.append(pts[q])
		draw_polyline(rim, Color(glow, 0.12 + 0.05 * (2 - layer)), 1.0, true)
	# Sigil
	var center = art.position + Vector2(art.size.x * 0.5, art.size.y * 0.52)
	var sr = min(art.size.x, art.size.y) * 0.24
	draw_circle(center, sr * 1.15, Color(glow, 0.08))
	if Motifs.has(str(look.get("motif", ""))):
		Motifs.draw(self, str(look["motif"]), center, sr, Color(glow, 0.9))
	else:
		_draw_sigil(kind, center, sr, Color(glow, 0.85))
	# Bottom fade into the name plate
	for i in range(6):
		var t = float(i) / 6.0
		draw_rect(Rect2(art.position.x, art.end.y - 14 + 14 * t, art.size.x, 14.0 / 6.0 + 1), Color(0.02, 0.03, 0.09, t * 0.8))

# A filled circle cut to the art rectangle, so halos never spill over the frame.
func _clipped_circle(c: Vector2, r: float, col: Color, area: Rect2):
	var circle = PackedVector2Array()
	for i in range(32):
		var a = TAU * i / 32.0
		circle.append(c + Vector2(cos(a), sin(a)) * r)
	var box = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	for poly in Geometry2D.intersect_polygons(circle, box):
		if poly.size() >= 3:
			draw_colored_polygon(poly, col)

func _shift(c, dh):
	return Color.from_hsv(fposmod(c.h + dh, 1.0), c.s, c.v)

func _draw_sigil(kind, c, r, col):
	var lw = 1.6
	match kind:
		"unit":   # shield
			var pts = PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.75), c + Vector2(r * 0.7, -r * 0.75), c + Vector2(r * 0.7, 0),
				c + Vector2(0, r * 0.9), c + Vector2(-r * 0.7, 0), c + Vector2(-r * 0.7, -r * 0.75)])
			draw_colored_polygon(pts, Color(0, 0, 0, 0.25))
			draw_polyline(pts, col, lw, true)
			draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), Color(col, 0.6), lw * 0.8, true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.2), c + Vector2(r * 0.5, -r * 0.2), Color(col, 0.6), lw * 0.8, true)
		"champion":   # crown over a star
			var pts = PackedVector2Array([c + Vector2(-r * 0.8, r * 0.3), c + Vector2(-r * 0.8, -r * 0.45), c + Vector2(-r * 0.4, -r * 0.05),
				c + Vector2(0, -r * 0.7), c + Vector2(r * 0.4, -r * 0.05), c + Vector2(r * 0.8, -r * 0.45), c + Vector2(r * 0.8, r * 0.3)])
			pts.append(pts[0])
			draw_colored_polygon(pts, Color(0, 0, 0, 0.25))
			draw_polyline(pts, col, lw, true)
			for x in [-0.8, 0.0, 0.8]:
				draw_circle(c + Vector2(r * x, -r * (0.45 if x != 0.0 else 0.7) - 3), 2.2, col)
			draw_line(c + Vector2(-r * 0.8, r * 0.55), c + Vector2(r * 0.8, r * 0.55), col, lw, true)
		"spell":   # rune circle
			draw_arc(c, r, 0, TAU, 40, col, lw, true)
			draw_arc(c, r * 0.72, 0, TAU, 40, Color(col, 0.6), 1.0, true)
			var tri = PackedVector2Array()
			for k in range(4):
				var ang = -PI / 2 + TAU * k / 3.0
				tri.append(c + Vector2(cos(ang), sin(ang)) * r * 0.72)
			draw_polyline(tri, col, lw, true)
			for k in range(8):
				var ang = TAU * k / 8.0
				draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.86, c + Vector2(cos(ang), sin(ang)) * r * 1.0, col, 1.0, true)
		"equipment":   # sword
			draw_line(c + Vector2(0, -r), c + Vector2(0, r * 0.45), col, lw * 1.8, true)
			draw_line(c + Vector2(-r * 0.45, r * 0.45), c + Vector2(r * 0.45, r * 0.45), col, lw * 1.4, true)
			draw_line(c + Vector2(0, r * 0.45), c + Vector2(0, r * 0.9), col, lw * 1.6, true)
			draw_circle(c + Vector2(0, r * 0.95), 2.5, col)
		"landmark":   # tower
			var pts = PackedVector2Array([c + Vector2(-r * 0.45, r * 0.8), c + Vector2(-r * 0.35, -r * 0.4), c + Vector2(-r * 0.5, -r * 0.4),
				c + Vector2(-r * 0.5, -r * 0.75), c + Vector2(r * 0.5, -r * 0.75), c + Vector2(r * 0.5, -r * 0.4), c + Vector2(r * 0.35, -r * 0.4),
				c + Vector2(r * 0.45, r * 0.8)])
			pts.append(pts[0])
			draw_colored_polygon(pts, Color(0, 0, 0, 0.25))
			draw_polyline(pts, col, lw, true)
			draw_rect(Rect2(c + Vector2(-r * 0.1, r * 0.35), Vector2(r * 0.2, r * 0.45)), Color(col, 0.7))
		_:   # star (powers, relics)
			var pts = PackedVector2Array()
			for i in range(11):
				var rad = r if i % 2 == 0 else r * 0.42
				var ang = -PI / 2 + TAU * i / 10.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Color(col, 0.18))
			draw_polyline(pts, col, lw, true)

func _center_text(s, at, font_size, color, display = false, use_font = null):
	var font = use_font if use_font != null else (UITheme.display(800, 0) if display else null)
	if font == null:
		font = get_theme_default_font()
	var dims = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos = at + Vector2(-dims.x / 2, font.get_ascent(font_size) - dims.y / 2)
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.85))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

# Style boxes are shared (a card draws a dozen per frame): never change one that this returns.
static var _boxes = {}
static func _rounded(bg, border, width, radius):
	var key = [bg, border, width, int(round(radius * 4))]
	var hit = _boxes.get(key)
	if hit != null:
		return hit
	if _boxes.size() > 4000:
		_boxes.clear()
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	s.draw_center = bg.a > 0.0   # a ring with a see-through middle paints no middle (same look, less fill)
	_boxes[key] = s
	return s

# ---------- the astral frame (Realmsworn 2.0) ----------
# Every full card follows astralab.win's card layout (Thomas, 2026-12-06: "one to one"), drawn in our own motifs:
# units and champions are full art in a metal rim (steel, gold for champions) with the cost orb over the top left
# corner, the subtype on a tab hanging from the top edge, the region badge top right, the name in big capitals over
# the lower picture, the keyword on a pill under it, the rules text below and Power/Health plates in the bottom
# corners; spells, equipment and landmarks show their picture in a round medallion over a steel body, a strip
# under the orb holds the type's sign, and a dark panel in the type's colour holds name, type pill and text.
# Since 2026-12-22 the rim is the region's own frame with the rarity's trim over it (card_frame.gd); the plain rim and
# the gem on the bottom edge described here stand in while its picture loads. Only the layout follows astralab; every shape is our own.
const ORB_AT = Vector2(0.115, 0.11)   # the cost orb's centre, times the card's width
const ORB_R = 0.125
const PLATE_W = 0.27                  # Power and Health plates, times the width
const PLATE_H = 0.17
const MEDALLION_R = 0.36              # the round picture of spells, equipment and landmarks, times the width
const PANEL_TOP = 0.575               # their text panel, times the height (it grows upwards for long text)
const PANEL_BOTTOM = 0.935
const STEEL = Color("#8b95ab")
const STEEL_DARK = Color("#353d52")
const METALS = {"unit": Color("#c3cad8"), "champion": Color("#e8bf5e")}
const RARITY_GEMS = {"common": Color("#8fe0b4"), "rare": Color("#6fb0ff"), "epic": Color("#c88cff"), "legendary": Color("#ffd36a"), "champion": Color("#ffd36a")}
static var _EMPTY_BOX = StyleBoxEmpty.new()
var astral = {}   # where the frame's parts sit, worked out by _layout_astral

func windowed() -> bool:
	return _type() in ["spell", "equipment", "landmark"] and _kind() != "champion"

# The medallion's centre and radius.
func medallion() -> Array:
	var r = MEDALLION_R * size.x
	return [Vector2(size.x * 0.54, size.y * 0.04 + r), r]

func orb() -> Array:
	return [ORB_AT * size.x, ORB_R * size.x]

# Where the Power and Health badges sit (local), and their radius: battle effects point at them (battle_juice
# stat_burst). Board tiles and lane cards keep them on the edge facing the centre line, cards on the plates.
func stat_spots() -> Dictionary:
	if tile:
		var r = tile_badge_r()
		var fr = tile_frame()
		var y = fr.position.y if stats_top() else fr.end.y
		return {"power": Vector2(r + 1.0, y), "health": Vector2(size.x - r - 1.0, y), "r": r}
	var pp = stat_plate(true)
	var hp = stat_plate(false)
	return {"power": pp.get_center(), "health": hp.get_center(), "r": pp.size.y * 0.5}

# Power (left) and Health plates: they hang a little over the card's bottom corners.
func stat_plate(left: bool) -> Rect2:
	var pw = PLATE_W * size.x
	var ph = PLATE_H * size.x
	if windowed():
		pw *= 0.82
		ph *= 0.8
		var top = medallion()[0].y + medallion()[1] * 0.42 - ph * 0.5
		return Rect2(-0.012 * size.x if left else size.x - pw + 0.012 * size.x, top, pw, ph)
	return Rect2(-0.012 * size.x if left else size.x - pw + 0.012 * size.x, size.y - ph + 0.012 * size.x, pw, ph)

func name_room() -> float:
	return size.x * (0.80 if windowed() else 0.86)

func _pill_label() -> String:
	if info.has("pill"):   # a face that is not a card of its type (an option of "choose one")
		return str(info["pill"])
	match _type():
		"spell":
			return speed().to_upper()
		"equipment":
			return "EQUIPMENT"
		"landmark":
			return "LANDMARK"
	return ""

func _has_pills() -> bool:
	return windowed() or not pill_entries().is_empty() or (not in_hand() and not info.get("keywords", []).is_empty())

# ---------- a hand card's keyword row ----------
# A card in your hand (info.hand_room: how much of its width the next card leaves open) shows its keywords as a row of
# icons over its name instead of small in the pill row under it.
const HAND_ROW_BIG = 0.17    # an icon's width, times the card's
const HAND_ROW_SMALL = 0.13

func in_hand() -> bool:
	return info.has("hand_room") and not tile

func hand_keywords() -> Array:
	return icon_entries().filter(func(e): return e["kind"] == "keyword") if in_hand() else []

# {"entries", "plan", "room", "word", "column"} or {} (no keywords, or not laid out yet). A crowded upright hand leaves
# too narrow a strip open for a row: there the icons go down the card's left edge under the cost, before its items.
func hand_row() -> Dictionary:
	var entries = hand_keywords()
	if entries.is_empty() or not astral.has("block_top"):
		return {}
	var w = size.x
	var open_w = w if raised else min(w, float(info["hand_room"]))
	var left = 0.055 * w
	var room_w = open_w - left - (left if open_w >= w else 2.0)
	var p = KeywordRow.plan(entries.size(), room_w, HAND_ROW_BIG * w, HAND_ROW_SMALL * w, 0.02 * w)
	if open_w < 0.7 * w and p["shown"] < entries.size():
		var edge = left_edge()
		var top = edge["top"]
		if windowed() and info.has("power"):
			top = stat_plate(true).end.y + 0.025 * w
		var tall = _column_end() - top
		if not item_entries().is_empty():
			tall *= 0.6
		var down = KeywordRow.plan(entries.size(), tall, HAND_ROW_BIG * w, HAND_ROW_SMALL * w, 0.02 * w)
		if down["shown"] > p["shown"]:
			return {"entries": entries, "plan": down, "room": Rect2(edge["x"] - down["d"] / 2.0, top, down["d"], down["w"]), "word": "", "column": true}
	var bottom = astral["block_top"] - 0.012 * w
	if windowed() and astral.has("panel"):
		bottom = astral["panel"].position.y + 0.01 * w
	return {"entries": entries, "plan": p, "room": Rect2(left, bottom - p["d"], room_w, p["d"]), "word": str(entries[0]["name"]).to_upper() if entries.size() == 1 else "", "column": false}

# Whether the row is (partly) under the screen's edge, so the ribbon over the card shows the icons instead (hand_peek.gd).
func row_is_cut() -> bool:
	var peek = get_node_or_null("HandPeek")
	var row = hand_row()
	if peek == null or not peek.visible or peek.spine or row.is_empty() or not is_inside_tree():
		return false
	return (get_global_transform() * Vector2(0, row["room"].end.y)).y > get_viewport_rect().size.y

# The pill row's icons: a full card wears its items down its left edge instead (_draw_item_column), so they are
# left out here; board tiles have no column and keep them in their strip.
func pill_entries() -> Array:
	var out = icon_entries()
	if tile:
		return out
	return out.filter(func(e): return e["kind"] != "item" and not (in_hand() and e["kind"] == "keyword"))

const LONG_TEXT_TOP_WIN = 0.30   # the highest a medallion card's text panel may climb for long rules text
const LONG_TEXT_TOP = 0.26       # the same for full-art cards
func _layout_astral(w, h, s, scale_t):
	var win = windowed()
	var margin = (0.085 if win else 0.07) * w
	var tw = w - margin * 2
	_name_size = _fit_name(name_room())
	var name_h = _name_size * (1.0 if _name_lines.is_empty() else 2.0) * 1.06
	var pill_h = 15.0 * s if _has_pills() else 0.0
	var has_text = str(text_label.text).replace("[center]", "").replace("[/center]", "").strip_edges() != ""
	var fs = int(round(9.5 * s * scale_t))
	var min_fs = int(round(7.5 * s))
	var th = 0.0
	var bottom = h * PANEL_BOTTOM - 5.0 * s if win else h - (0.2 * w if info.has("power") else 0.08 * w)
	var top_default = h * PANEL_TOP
	var top_limit = h * (0.45 if win else 0.40)
	var need = 0.0
	while true:
		_set_font(fs)
		text_label.size = Vector2(tw, 400)
		th = text_label.get_content_height() if has_text else 0.0
		need = (5.0 * s if win else 0.0) + name_h + (3.0 * s + pill_h if pill_h > 0 else 0.0) + (3.0 * s + th if th > 0 else 0.0)
		if bottom - need >= top_limit or fs <= min_fs:
			break
		fs -= 1
	if bottom - need < top_limit:
		# Long rules text that does not fit even at the smallest letters: the text panel climbs higher over the
		# art rather than cut the last line off (phone check, 2026-12-07).
		top_limit = max(bottom - need, h * (LONG_TEXT_TOP_WIN if win else LONG_TEXT_TOP))
	var block_top = 0.0
	if win:
		var top = clamp(bottom - need, top_limit, top_default)
		astral["panel"] = Rect2(w * 0.045, top, w * 0.91, h * PANEL_BOTTOM - top)
		block_top = top + 5.0 * s
	else:
		block_top = max(top_limit, bottom - need)
	astral["block_top"] = block_top
	astral["name_y"] = block_top + name_h / 2.0
	astral["name_h"] = name_h
	astral["pill_y"] = block_top + name_h + 3.0 * s + pill_h / 2.0
	var text_top = block_top + name_h + (3.0 * s + pill_h if pill_h > 0 else 0.0) + 3.0 * s
	panel_top = astral["name_y"]
	text_label.visible = has_text
	text_label.position = Vector2(margin, text_top)
	text_label.size = Vector2(tw, max(8.0, min(bottom, h - 2.0) - text_top + 2.0))
	astral["has_text"] = has_text
	_words_under_icons()

# On a card mostly under the next one the column of keyword icons may run down over the cut-off name and rules text:
# those words step aside then (the name is on the spine), until the card is lifted. True while they do.
func _words_under_icons() -> bool:
	if not in_hand():
		return false
	var row = hand_row()
	var under = not row.is_empty() and row["column"] and row["room"].end.y > astral["block_top"]
	text_label.visible = astral.get("has_text", false) and not under
	return under

# The pictures of this card's frame and of its rarity's trim: [frame, trim], kept here for as long as the card shows
# them. False (and the plain rim is drawn) until both are in.
var frame_refs = [null, null]

func _frame_pictures() -> bool:
	var body = CardFrame.texture(CardFrame.name_of(info), self)
	var trim = CardFrame.texture("rarity_" + CardFrame.rarity_of(info), self)
	frame_refs = [body, trim] if body != null and trim != null else [null, null]
	return frame_refs[0] != null

func _draw_astral(rect: Rect2):
	if astral.is_empty():
		return
	var s = k()
	var w = size.x
	var h = size.y
	var radius = 9.0 * s
	var champ = _kind() == "champion"
	var frame = frame_color()
	if not windowed():   # (medallion cards shadow their own body: their top corners are open)
		# a ring, not a filled box: the card's own body hides the middle (UI pass 11: each overlapping hand card
		# painted its whole area twice more for a 5 px edge)
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color(0, 0, 0, 0.45), 8, radius + 2), Rect2(3, 5, w, h))
	_frame_pictures()
	if windowed():
		_draw_windowed_body(rect, frame, s, radius)
	else:
		_draw_full_art_body(rect, champ, s, radius)
	var framed = frame_refs[0] != null
	if not framed and str(info.get("frame_accent", "")) != "":   # faction borders (src/ui/frame_accents.gd)
		FrameAccents.draw(self, str(info["frame_accent"]), rect, s)
	if GildedLook.is_on(info):   # a Gilded copy's gold rim
		GildedLook.draw_card(self, rect, s, windowed(), medallion()[0].y + medallion()[1] * 0.42 if windowed() else 0.0, framed)
	# the name in big capitals, one line or two
	var name_col = Color("#fbf3df") if not champ else Color("#fff1c8")
	var name = str(info.get("name", "")).to_upper()
	var no_words = _words_under_icons()
	if no_words:
		pass
	elif _name_lines.is_empty():
		_center_text(name, Vector2(w / 2, astral["name_y"]), _name_size, name_col, true, _name_font())
	else:
		var gap = _name_size * 0.53
		_center_text(str(_name_lines[0]).to_upper(), Vector2(w / 2, astral["name_y"] - gap), _name_size, name_col, true, _name_font())
		_center_text(str(_name_lines[1]).to_upper(), Vector2(w / 2, astral["name_y"] + gap), _name_size, name_col, true, _name_font())
	if _has_pills() and not no_words:
		_draw_pills(Vector2(w / 2, astral["pill_y"]), s, (astral["panel"].size.x - 8.0 * s) if windowed() else w * 0.86, frame)
	# cost orb over the top left corner
	if info.has("cost"):
		var o = orb()
		_cost_orb(o[0], o[1])
		var cost_col = Color.WHITE
		if info.has("base_cost") and int(info["cost"]) != int(info["base_cost"]):
			cost_col = UITheme.good() if int(info["cost"]) < int(info["base_cost"]) else UITheme.bad()
		_center_text(str(info["cost"]), o[0], int(round(o[1] * 1.15)), cost_col, true)
	_draw_item_column()
	var row = hand_row()
	if not row.is_empty() and not row_is_cut():
		KeywordRow.draw(self, row["entries"], row["plan"], row["room"], row["word"], row["column"])
	# countdown dial, else the region badge, top right
	if int(info.get("countdown", -1)) >= 0:
		var cc = Vector2(w - 0.11 * w, 0.11 * w)
		var cr = 0.1 * w
		draw_circle(cc, cr + 1, Color(0, 0, 0, 0.5))
		draw_circle(cc, cr, Color("#2a1206"))
		draw_arc(cc, cr, 0, TAU, 32, UITheme.GOLD, 2, true)
		for q in range(12):
			var ang = TAU * q / 12.0
			draw_line(cc + Vector2(cos(ang), sin(ang)) * cr * 0.72, cc + Vector2(cos(ang), sin(ang)) * cr * 0.88, Color(UITheme.GOLD, 0.6), 1)
		_center_text(str(info["countdown"]), cc, int(round(cr * 1.05)), UITheme.GOLD_BRIGHT, true)
	elif str(info.get("region", "")) != "":
		var rc = Vector2(w - 0.112 * w, 0.112 * w) if not windowed() else Vector2(w - 0.09 * w, 0.13 * w)
		region_badge(self, rc, 0.082 * w, str(info["region"]))
	# Power and Health
	if info.has("power"):
		var plate = stat_plate(true)
		var buffed_p = int(info["power"]) > int(info.get("base_power", info["power"]))
		var label = ("+%d" % int(info["power"])) if windowed() and int(info["power"]) > 0 else str(info["power"])
		_stat_plate(plate, true, Color("#f4a63a"), Color("#b8620c"), label, UITheme.good() if buffed_p else Color.WHITE, 0.0)
	if info.has("health"):
		var plate = stat_plate(false)
		var col = Color.WHITE
		if info.get("damaged", false):
			col = UITheme.bad().lightened(0.3)
		elif int(info["health"]) > int(info.get("base_health", info["health"])):
			col = UITheme.good()
		var label = ("+%d" % int(info["health"])) if windowed() and int(info["health"]) > 0 else str(info["health"])
		_stat_plate(plate, false, Color("#e2464f").lerp(Color("#ff7a5a"), stat_pop), Color("#8c1424"), label, col, stat_pop)
	# rarity gem on the bottom edge (the frame's trim brings its own, in its mount)
	if not framed:
		var rarity = "champion" if champ else str(info.get("rarity", "common"))
		var gem_c = Vector2(w / 2, h - 0.02 * w)
		_diamond(gem_c, 0.06 * w, 0.042 * w, Color(0.02, 0.03, 0.08, 0.95))
		_diamond(gem_c, 0.045 * w, 0.03 * w, RARITY_GEMS.get(rarity, RARITY_GEMS["common"]))
		draw_colored_polygon(PackedVector2Array([gem_c + Vector2(-0.045 * w, 0), gem_c + Vector2(0, -0.03 * w), gem_c + Vector2(0.045 * w, 0)]), Color(1, 1, 1, 0.3))
	if dim:
		draw_style_box(_rounded(Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), 0, radius), rect)

# ---------- items on the card ----------
# A full card wears its items as round pictures down its left edge, under the cost orb (or under the type strip of
# spells, equipment and landmarks), the way Path of Champions shows them; the column ends above the name. Many items
# get smaller (to ITEM_R_MIN) before the last place turns into "+n". Names and texts are in the hover panel.
const ITEM_R = 0.092       # an icon's radius, times the card's width
const ITEM_R_MIN = 0.062
const ITEM_GAP = 0.018
const ITEM_R_MIN_HERO = 0.042   # the full card view's big card shows every item at once, smaller, before it scrolls

func item_r_min() -> float:
	return ITEM_R_MIN_HERO if hero else ITEM_R_MIN

func item_entries() -> Array:
	return ItemIcons.group(info.get("items", []).filter(func(it): return not _is_fusion(it)))

# The fusion itself is no icon on the card: its split picture shows it (hover panels list it with its words).
static func _is_fusion(it) -> bool:
	return str(it.get("id", "") if typeof(it) == TYPE_DICTIONARY else it).begins_with("fused:")

# Where the item column sits: {"x", "top", "room"} in the card's own pixels. A hand card's keyword icons go first.
func item_column() -> Dictionary:
	var edge = left_edge()
	var row = hand_row()
	if row.is_empty():
		return edge
	var end = edge["top"] + edge["room"]
	if row["column"]:
		if row["room"].position.y < end:
			edge["top"] = row["room"].end.y + 0.02 * size.x
			end = _column_end()
	elif row["room"].position.y > edge["top"]:
		end = min(end, row["room"].position.y - 0.01 * size.x)
	edge["room"] = max(0.0, end - edge["top"])
	return edge

# How far down icons may go on a card mostly under the next one (its name runs up the strip, its text can't be read).
func _column_end() -> float:
	return size.y * 0.93 if windowed() else size.y - 0.20 * size.x

# The free part of the card's left edge.
func left_edge() -> Dictionary:
	var w = size.x
	var top = (ORB_AT.y + ORB_R) * w + 0.03 * w
	if windowed():
		top += 0.13 * w
	var bottom = astral.get("block_top", size.y * 0.5) - 0.02 * w
	if windowed() and astral.has("panel"):
		bottom = astral["panel"].position.y - 0.02 * w
	if windowed() and info.has("power"):
		# equipment: its Power plate hangs on the left edge beside the picture, so the column takes the taller of
		# the gaps above and below it
		var plate = stat_plate(true)
		var above = plate.position.y - 0.02 * w - top
		var below = bottom - (plate.end.y + 0.025 * w)
		if below > above:
			return {"x": ORB_AT.x * w, "top": plate.end.y + 0.025 * w, "room": max(0.0, below)}
		bottom = plate.position.y - 0.02 * w
	return {"x": ORB_AT.x * w, "top": top, "room": max(0.0, bottom - top)}

var _item_roll = false     # the item column is scrolling by itself (too many items to show at once)
var _roll_t = 0.0

# Whether the column should scroll: more items than fit, and moving things are allowed (else it shows "+n").
func item_column_rolls() -> bool:
	var n = item_entries().size()
	if n < 2 or UITheme.reduced_motion or KeywordFx.level == "off":
		return false
	var col = item_column()
	return ItemIcons.column_plan(n, col["room"], ITEM_R * size.x, item_r_min() * size.x, ITEM_GAP * size.x)["more"] > 0

func _draw_item_column():
	var entries = item_entries()
	if entries.is_empty():
		return
	var col = item_column()
	var w = size.x
	if is_inside_tree() and item_column_rolls():
		var r = item_r_min() * w
		var gap = ITEM_GAP * w
		var pad = r * 0.55   # room for the more-above/more-below arrows inside the column
		var room = max(2.0 * r, col["room"] - 2.0 * pad)
		var off = ItemIcons.roll_offset(_roll_t, ItemIcons.overflow(entries.size(), room, r, gap), 2.0 * r + gap)
		ItemIcons.draw_rolling_column(self, col["x"], col["top"] + pad, room, entries, r, gap, off)
		if not _item_roll:
			_item_roll = true
			set_process(true)
		return
	_item_roll = false
	ItemIcons.draw_column(self, col["x"], col["top"], col["room"], entries, ITEM_R * w, item_r_min() * w, ITEM_GAP * w)

# Processing is on only while something on the card moves: keyword looks, the tilt, a scrolling item column.
func _wants_process() -> bool:
	return KeywordFx.animated(fx_styles) or _item_roll

func _diamond(c: Vector2, rx: float, ry: float, col: Color):
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -ry), c + Vector2(rx, 0), c + Vector2(0, ry), c + Vector2(-rx, 0)]), col)

# A rounded rectangle as a polygon (corner radius r), for shapes drawn with a top-to-bottom shade.
static func round_rect_points(r: Rect2, cr: float, steps: int = 4) -> PackedVector2Array:
	var pts = PackedVector2Array()
	cr = min(cr, min(r.size.x, r.size.y) * 0.5)
	var corners = [[Vector2(r.end.x - cr, r.position.y + cr), -PI / 2], [Vector2(r.end.x - cr, r.end.y - cr), 0.0],
		[Vector2(r.position.x + cr, r.end.y - cr), PI / 2], [Vector2(r.position.x + cr, r.position.y + cr), PI]]
	for c in corners:
		for i in range(steps + 1):
			var a = c[1] + (PI / 2) * float(i) / steps
			pts.append(c[0] + Vector2(cos(a), sin(a)) * cr)
	return pts

# Fills a polygon shaded from `top` at y0 to `bottom` at y1.
func _shaded(pts: PackedVector2Array, top: Color, bottom: Color, y0: float, y1: float):
	var cols = PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, clamp((p.y - y0) / max(1.0, y1 - y0), 0.0, 1.0)))
	draw_polygon(pts, cols)

func _draw_full_art_body(rect: Rect2, champ: bool, s: float, radius: float):
	var w = size.x
	var h = size.y
	var metal = METALS["champion" if champ else "unit"]
	# the dark edge round the picture as a ring (the picture always fills its own rect, _draw_art)
	var framed = frame_refs[0] != null
	if not framed:
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color("#0a0f26"), int(ceil(3.0 * s)) + 2, radius), rect)
	_draw_art(rect.grow(-3.0 * s))
	# a dark veil rises behind the name and text so they read over any picture
	var vt = astral["block_top"] - 26.0 * s
	var vm = astral["block_top"] + 6.0 * s
	var x0 = 3.0 * s
	var x1 = w - 3.0 * s
	draw_polygon(PackedVector2Array([Vector2(x0, vt), Vector2(x1, vt), Vector2(x1, vm), Vector2(x0, vm)]),
		PackedColorArray([Color(VEIL, 0.0), Color(VEIL, 0.0), Color(VEIL, 0.82), Color(VEIL, 0.82)]))
	draw_polygon(PackedVector2Array([Vector2(x0, vm), Vector2(x1, vm), Vector2(x1, h - 3.0 * s), Vector2(x0, h - 3.0 * s)]),
		PackedColorArray([Color(VEIL, 0.82), Color(VEIL, 0.82), Color(VEIL, 0.95), Color(VEIL, 0.95)]))
	if framed:
		CardFrame.draw(self, frame_refs[0], rect, w / 512.0)
		CardFrame.draw(self, frame_refs[1], rect, w / 512.0)
		_draw_tab(CardFrame.TRIM[CardFrame.rarity_of(info)], champ, s)
		return
	# (while the frame's picture loads) the metal rim: a bright outer line, the metal band and a dark inner line
	var bw = max(2.0, 3.4 * s)
	draw_style_box(_rounded(Color(0, 0, 0, 0), metal.darkened(0.35), int(round(bw)), radius), rect)
	draw_style_box(_rounded(Color(0, 0, 0, 0), metal, int(round(bw * 0.6)), radius), rect.grow(-bw * 0.2))
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color(1, 1, 1, 0.45), 1, radius), rect)
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color(0, 0, 0, 0.6), 1, max(2, radius - bw)), rect.grow(-bw))
	if champ:
		# champions: a second gold line inside and our star studs halfway down each side
		draw_style_box(_rounded(Color(0, 0, 0, 0), Color(metal, 0.55), 1, max(2, radius - bw - 2)), rect.grow(-bw - 2.5 * s))
		for x in [bw * 0.5, w - bw * 0.5]:
			_star(Vector2(x, h * 0.42), 4.2 * s, metal)
	_draw_tab(metal, champ, s)

# A four-point star stud (our champion and panel ornament).
func _star(c: Vector2, r: float, col: Color):
	var pts = PackedVector2Array()
	for i in range(8):
		var rad = r if i % 2 == 0 else r * 0.38
		var a = -PI / 2 + TAU * i / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, Color(0.02, 0.03, 0.08, 0.9))
	var inner = PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.72)
	draw_colored_polygon(inner, col)

# The subtype tab hanging from the top edge: a dark plate with a small point under its middle.
func _draw_tab(metal: Color, champ: bool, s: float):
	var text = str(info.get("subtitle", "")).to_upper()
	var w = size.x
	if text == "":
		if champ:
			_draw_crest(Vector2(w / 2, 7.0 * s), metal)
		return
	var font = _name_font()
	var fs = int(round(6.6 * s))
	var lines = [text]
	var most = w * 0.5
	var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > most - 10.0 * s and " · " in text:
		lines = Array(text.split(" · ", false, 1))
		lines[0] = lines[0] + " ·"
	tw = 0.0
	for line in lines:
		tw = max(tw, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	while tw > most - 10.0 * s and fs > int(round(4.6 * s)):
		fs -= 1
		tw = 0.0
		for line in lines:
			tw = max(tw, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var pw = clamp(tw + 14.0 * s, w * 0.26, most)
	var th = 3.0 * s + lines.size() * fs * 1.05 + 1.0 * s
	var cx = w / 2
	var l = cx - pw / 2
	var r = cx + pw / 2
	var pts = PackedVector2Array([Vector2(l, 0.5), Vector2(r, 0.5), Vector2(r - 3.0 * s, th), Vector2(cx + 5.0 * s, th),
		Vector2(cx, th + 3.5 * s), Vector2(cx - 5.0 * s, th), Vector2(l + 3.0 * s, th)])
	draw_colored_polygon(pts, Color(0.03, 0.04, 0.11, 0.96))
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(metal, 0.9), max(1.0, 1.1 * s), true)
	for i in range(lines.size()):
		_center_text(str(lines[i]), Vector2(cx, 2.0 * s + fs * 0.55 + i * fs * 1.05), fs, Color(metal.lightened(0.35), 0.95), true, font)

func _draw_windowed_body(rect: Rect2, frame: Color, s: float, radius: float):
	var w = size.x
	var h = size.y
	var m = medallion()
	var c = m[0]
	var r = m[1]
	var ring = 0.045 * w
	var bt = c.y + r * 0.42
	var steel_top = STEEL.lerp(frame, 0.10)
	var steel_bot = STEEL_DARK.lerp(frame, 0.12)
	var framed = frame_refs[0] != null
	if framed:   # the body is filled with the region's own material
		var fills = CardFrame.body(CardFrame.name_of(info))
		steel_top = fills[0].lerp(frame, 0.06)
		steel_bot = fills[1].lerp(frame, 0.06)
	# the strip under the cost orb and the body below the medallion
	var strip = Rect2(0.02 * w, ORB_AT.y * w, 0.17 * w, bt - ORB_AT.y * w + radius)
	_shaded(round_rect_points(strip, 4.0 * s), steel_top.lightened(0.08), steel_top, strip.position.y, strip.end.y)
	if framed:
		var edge = round_rect_points(strip, 4.0 * s)
		edge.append(edge[0])
		draw_polyline(edge, steel_bot, max(1.0, 1.6 * s), true)
	var body = Rect2(0, bt, w, h - bt)
	draw_style_box(_rounded(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, radius + 2), Rect2(body.position + Vector2(3, 5), body.size))
	_shaded(round_rect_points(body, radius), steel_top, steel_bot, bt, h)
	var body_line = round_rect_points(body, radius)
	body_line.append(body_line[0])
	draw_polyline(body_line, Color(0, 0, 0, 0.55), max(1.0, 1.2 * s), true)
	_body_pattern(Rect2(0, bt + 4.0 * s, w, h - bt - 8.0 * s), Color(1, 1, 1, 1))
	if framed:
		CardFrame.draw(self, frame_refs[0], body, w / 512.0, "body")
	# the medallion: a steel ring with the type's colour inside and four studs, the picture cut round
	draw_circle(c + Vector2(0, 2.0 * s), r + ring + 1.0, Color(0, 0, 0, 0.45))
	var ring_pts = PackedVector2Array()
	for i in range(48):
		ring_pts.append(c + Vector2.from_angle(TAU * i / 48.0) * (r + ring))
	if not framed:
		_shaded(ring_pts, steel_top.lightened(0.25), steel_bot, c.y - r - ring, c.y + r + ring)
	_draw_round_art(c, r)
	if framed:
		CardFrame.draw_ring(self, frame_refs[0], c, r + ring)
		CardFrame.draw_ring(self, frame_refs[1], c, r + ring)
	draw_arc(c, r, 0, TAU, 64, Color(frame, 0.95), max(1.2, 1.7 * s), true)
	if not framed:
		draw_arc(c, r + ring, 0, TAU, 64, Color(0, 0, 0, 0.5), max(1.0, 1.1 * s), true)
		draw_arc(c, r + ring - 1.0, PI * 1.05, PI * 1.6, 24, Color(1, 1, 1, 0.35), 1.0, true)
		for a in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
			_diamond(c + Vector2.from_angle(a) * (r + ring * 0.5), ring * 0.42, ring * 0.42, Color(frame.lightened(0.3), 0.95))
	if _type() == "spell":
		_keystone(Vector2(c.x, c.y - r - ring + 1.0 * s), frame)
	else:
		_star(Vector2(c.x, c.y - r - ring * 0.5), 6.0 * s, frame.lightened(0.3))
	# the type's sign on the strip
	_draw_sigil(_type(), Vector2(ORB_AT.x * w + 0.01 * w, (ORB_AT.y + ORB_R) * w + 0.1 * w), 0.06 * w, Color(frame.lightened(0.45), 0.95))
	# the text panel in the type's colour, with a gold edge and star studs on its top corners
	var pr: Rect2 = astral["panel"]
	var fill = frame.darkened(0.78).lerp(Color("#0a0f26"), 0.25)
	draw_style_box(_rounded(Color(fill, 0.98), Color(UITheme.GOLD, 0.8), max(1, int(round(1.1 * s))), int(round(4.0 * s))), pr)
	draw_style_box(_rounded(Color(0, 0, 0, 0), Color(frame, 0.4), 1, int(round(3.0 * s))), pr.grow(-2.5 * s))
	if framed:
		CardFrame.draw(self, frame_refs[1], body, w / 512.0, "body")
		return
	for x in [pr.position.x + 1.0 * s, pr.end.x - 1.0 * s]:
		_star(Vector2(x, pr.position.y + 1.0 * s), 4.0 * s, UITheme.GOLD)

# The picture cut to a circle (texture UVs, so nothing spills outside the ring); the painted sky when a card has no
# picture, a dark wash while it loads.
func _draw_round_art(c: Vector2, r: float):
	var circle = PackedVector2Array()
	for i in range(64):
		circle.append(c + Vector2.from_angle(TAU * i / 64.0) * r)
	pending_art = false
	var picture = _picture()
	if pending_art:
		_wait_for_art(str(info.get("art_file", "")))
	if picture == null:
		var sky = SKIES.get(_kind(), SKIES["unit"])
		_shaded(circle, sky[0], sky[1], c.y - r, c.y + r)
		if not pending_art:
			_draw_sigil(_kind(), c, r * 0.45, Color(sky[2], 0.85))
		return
	var area = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var src = _cover_src(picture, area, 0.2)
	var ts = picture.get_size()
	var uvs = PackedVector2Array()
	for p in circle:
		uvs.append((src.position + (p - area.position) / area.size * src.size) / ts)
	draw_colored_polygon(circle, Color.WHITE, uvs, picture)
	var other = _fused_picture()
	if other != null:
		FusedLook.split_round(self, c, r, other, k())

# The other half of a fused card's picture (src/ui/fused_look.gd), null when it has none or it is still loading.
func _fused_picture() -> Variant:
	var path = str(info.get("fused_file", ""))
	if path == "":
		return null
	var waiting = pending_art
	var tex = texture_for(self, path, art_width())
	pending_art = pending_art or waiting
	return tex

# The part of a picture that covers `area` (the same cut _draw_cover makes, parallax included).
func _cover_src(tex, area: Rect2, focus = 0.3) -> Rect2:
	var ts = tex.get_size()
	var scale_by = max(area.size.x / ts.x, area.size.y / ts.y) * max(1.0, art_zoom)
	var src_size = area.size / scale_by
	var src = Rect2(Vector2((ts.x - src_size.x) * 0.5, (ts.y - src_size.y) * focus), src_size)
	if art_zoom > 1.0:
		var room = Vector2(ts.x - src_size.x, ts.y - src_size.y)
		src.position.x = clamp(src.position.x + art_pan.x * room.x * 0.5, 0.0, room.x)
		src.position.y = clamp(src.position.y + art_pan.y * room.y * 0.5, 0.0, room.y)
	return src

# The cost orb: a deep blue sphere lit from the top left inside our eight-point gold ring.
func _cost_orb(c: Vector2, r: float):
	var star = PackedVector2Array()
	for i in range(16):
		var rad = r * (1.08 if i % 2 == 0 else 0.97)
		star.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 16.0) * rad)
	draw_circle(c + Vector2(0, 2.0), r * 1.06, Color(0, 0, 0, 0.5))
	draw_colored_polygon(star, UITheme.GOLD_DEEP)
	var outline = star.duplicate()
	outline.append(star[0])
	draw_polyline(outline, UITheme.GOLD, max(1.0, r * 0.07), true)
	draw_circle(c, r * 0.86, Color("#0b1a52"))
	for i in range(7):
		var t = float(i) / 7.0
		draw_circle(c + Vector2(-r, -r) * 0.16 * t, r * 0.84 * (1.0 - 0.1 * t), Color("#16358f").lerp(Color("#4f8ff0"), t))
	draw_arc(c, r * 0.86, PI * 0.15, PI * 0.85, 20, Color(0, 0, 0, 0.35), r * 0.1, true)
	draw_circle(c + Vector2(-r * 0.32, -r * 0.36), r * 0.2, Color(1, 1, 1, 0.28))
	draw_arc(c, r * 0.86, 0, TAU, 40, Color(1, 1, 1, 0.3), 1.0, true)

# A stat plate: a shaded plate whose inner end comes to a point (our shape), the number toward the outer side.
func _stat_plate(pr: Rect2, left: bool, top: Color, bottom: Color, label: String, col: Color, pop: float):
	if pop > 0.0:
		pr = pr.grow(pr.size.y * 0.25 * pop)
	var cr = pr.size.y * 0.22
	var tip = pr.size.y * 0.32
	var pts = PackedVector2Array()
	if left:
		pts = PackedVector2Array([Vector2(pr.position.x + cr, pr.position.y), Vector2(pr.end.x - tip, pr.position.y), Vector2(pr.end.x, pr.position.y + pr.size.y * 0.5),
			Vector2(pr.end.x - tip, pr.end.y), Vector2(pr.position.x + cr, pr.end.y), Vector2(pr.position.x, pr.end.y - cr), Vector2(pr.position.x, pr.position.y + cr)])
	else:
		pts = PackedVector2Array([Vector2(pr.position.x + tip, pr.position.y), Vector2(pr.end.x - cr, pr.position.y), Vector2(pr.end.x, pr.position.y + cr),
			Vector2(pr.end.x, pr.end.y - cr), Vector2(pr.end.x - cr, pr.end.y), Vector2(pr.position.x + tip, pr.end.y), Vector2(pr.position.x, pr.position.y + pr.size.y * 0.5)])
	var shadow = PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(0, 2.0))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.5))
	_shaded(pts, top, bottom, pr.position.y, pr.end.y)
	var outline = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(0.08, 0.03, 0.02, 0.85), max(1.0, pr.size.y * 0.06), true)
	draw_line(pts[0] + Vector2(0, 1.5), pts[1] + Vector2(0, 1.5), Color(1, 1, 1, 0.45), 1.0, true)
	var at = pr.get_center() + Vector2((-1 if left else 1) * pr.size.x * 0.06, 0)
	_center_text(label, at, int(round(pr.size.y * (0.78 if label.length() < 3 else 0.62))), col, true)

# The pill row under the name: a spell's speed, or the type of equipment and landmarks, on a pill with its sign;
# a unit with one keyword shows it on a pill with its icon; more keywords, statuses, items and stat changes show
# as the icon capsule (with counts).
func _draw_pills(at: Vector2, s: float, max_w: float, frame: Color):
	var entries = pill_entries()
	var lead = _pill_label()
	var lead_kw = ""
	if lead == "":
		if entries.size() == 1 and entries[0]["kind"] == "keyword":
			lead = str(entries[0]["name"]).to_upper()
			lead_kw = str(entries[0]["id"])
			entries = []
		elif entries.is_empty():
			var names = []
			for n in info.get("keywords", []):
				names.append(str(n).to_upper())
			lead = " · ".join(PackedStringArray(names))
	var font = _name_font()
	var fs = int(round(7.6 * s))
	var ph = 14.0 * s
	var icon = 10.0 * s
	var lead_w = 0.0
	if lead != "":
		while fs > int(round(5.5 * s)) and font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + icon + 14.0 * s > max_w * (0.6 if not entries.is_empty() else 1.0):
			fs -= 1
		lead_w = font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0 * s + (icon + 3.0 * s if lead_kw != "" or windowed() else 0.0)
	var strip_w = 0.0
	if not entries.is_empty():
		var n = min(entries.size(), 5)
		strip_w = n * (ICON_SIZE * s * 0.95 + 2.5 * s) + 8.0 * s
	var gap = 4.0 * s if lead_w > 0 and strip_w > 0 else 0.0
	var x = at.x - (lead_w + gap + strip_w) / 2.0
	if lead_w > 0:
		var box = Rect2(x, at.y - ph / 2, lead_w, ph)
		var edge = frame if windowed() else UITheme.GOLD
		draw_style_box(_rounded(Color(0.02, 0.03, 0.10, 0.93), Color(edge, 0.9), 1, int(round(2.5 * s))), box)
		var tx = x + 6.0 * s
		if lead_kw != "" or windowed():
			var ic = Vector2(tx + icon / 2, at.y)
			if lead_kw != "":
				var tex = texture(ArtFolder.keyword_icon(lead_kw))
				if tex != null:
					draw_texture_rect(tex, Rect2(ic - Vector2(icon, icon) / 2, Vector2(icon, icon)), false)
				else:
					_diamond(ic, icon * 0.4, icon * 0.4, UITheme.GOLD)
			elif _type() == "spell":
				_speed_glyph(ic, icon * 0.5, frame.lightened(0.3))
			else:
				_draw_sigil(_type(), ic, icon * 0.45, frame.lightened(0.4))
			tx += icon + 3.0 * s
		var tw = font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_center_text(lead, Vector2(tx + tw / 2, at.y), fs, Color("#f3dc9a") if not windowed() else frame.lightened(0.55), true, font)
		x += lead_w + gap
	if strip_w > 0:
		_draw_icon_strip(Vector2(x + strip_w / 2, at.y), s * 0.95, 5, max_w - lead_w - gap, entries)

# A spell speed's sign (the keystone's glyph), drawn in `col`.
func _speed_glyph(g: Vector2, gr: float, col: Color):
	var s = k()
	match speed():
		"burst":
			var star = PackedVector2Array()
			for i in range(8):
				star.append(g + Vector2.from_angle(-PI / 2 + TAU * i / 8.0) * (gr if i % 2 == 0 else gr * 0.35))
			draw_colored_polygon(star, col)
		"fast":
			for dx in [-gr * 0.45, gr * 0.35]:
				draw_polyline(PackedVector2Array([g + Vector2(dx - gr * 0.3, -gr * 0.7), g + Vector2(dx + gr * 0.35, 0), g + Vector2(dx - gr * 0.3, gr * 0.7)]), col, 1.8 * s, true)
		"focus":
			draw_arc(g, gr * 0.8, 0, TAU, 20, col, 1.6 * s, true)
			draw_circle(g, gr * 0.3, col)
		_:
			draw_colored_polygon(PackedVector2Array([g + Vector2(-gr * 0.7, -gr * 0.8), g + Vector2(gr * 0.7, -gr * 0.8), g]), col)
			draw_colored_polygon(PackedVector2Array([g, g + Vector2(gr * 0.7, gr * 0.8), g + Vector2(-gr * 0.7, gr * 0.8)]), Color(col, 0.7))

# A region's badge: its crest (src/ui/region_icon.gd; the old lettered hexagon for a region without one). Also on
# deck banners and the versus splash.
static func region_badge(canvas: CanvasItem, c: Vector2, r: float, region: String):
	RegionIcon.draw_crest(canvas, c, r, region)

static func region_colour(region: String) -> Color:
	return RegionIcon.colour(region)
