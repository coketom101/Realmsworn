extends RefCounted
# Stop backdrops (PoC look and feel, part 6, 2026-12-06): events, healers and traders paint their scene over the
# whole page behind the story and its choices (dimmed, slowly drifting closer with full effects), and the shop is
# a lantern-lit market stall around the wares. All drawn in code from pictures the game already ships (art/scenes);
# no new paintings (a painted shop scene can come later with the phone art pack).
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const DIM = 0.72         # how bright the scene shows behind the page (0.5 until UI pass 29, when the panel still repeated it)
const DRIFT = 0.06       # how much closer it drifts over DRIFT_TIME with full effects
const DRIFT_TIME = 24.0

# Lays the scene picture `file` over the whole of `root` (behind everything already in it, past the screen's edge
# margins `margins` [left, top, right, bottom]); `level` is the Effects setting. Returns the backdrop, or null
# without a picture.
static func add(root: Control, file: String, margins = [0, 0, 0, 0], level = "full") -> Variant:
	if file == "":
		return null
	var b = SceneBackdrop.new()
	b.name = "SceneBackdrop"
	b.art_file = file
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.bleed = [float(margins[0]), float(margins[1]), float(margins[2]), float(margins[3])]
	b.drift = level == "full"
	root.add_child(b)   # the screen root is a margin container: it gives the backdrop the page's rect
	root.move_child(b, 0)
	return b

class SceneBackdrop extends Control:
	var art_file = ""
	var drift = true
	var bleed = [0.0, 0.0, 0.0, 0.0]   # drawn this far past its rect (left, top, right, bottom): the screen's edges
	var zoom = 0.0:
		set(v):
			zoom = v
			queue_redraw()
	var _tex = null   # held here: the shared picture cache may drop it while the backdrop still draws it

	func _ready():
		if drift:
			var t = create_tween()
			t.tween_property(self, "zoom", 1.0, DRIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func picture() -> Variant:
		if _tex == null and art_file != "":
			_tex = CardWidget.card_texture(art_file, 2000, false)
		return _tex

	# The part of a picture of `tex_size` that covers a box of `box` size (cut to the box's shape, centred), made
	# `grow` times closer.
	static func cover(tex_size: Vector2, box: Vector2, grow = 0.0) -> Rect2:
		var aspect = box.x / max(1.0, box.y)
		var w = tex_size.x
		var h = w / aspect
		if h > tex_size.y:
			h = tex_size.y
			w = h * aspect
		w /= 1.0 + grow
		h /= 1.0 + grow
		return Rect2((tex_size - Vector2(w, h)) / 2.0, Vector2(w, h))

	func _draw():
		var r = Rect2(Vector2(-bleed[0], -bleed[1]), size + Vector2(bleed[0] + bleed[2], bleed[1] + bleed[3]))
		var tex = picture()
		if tex == null:
			return
		draw_texture_rect_region(tex, r, cover(tex.get_size(), r.size, zoom * DRIFT), Color(DIM, DIM, DIM * 1.04))
		# shade to the top (under the title bar) and the bottom, so the page's words stay readable
		_shade(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.2)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
		_shade(Rect2(Vector2(r.position.x, r.end.y - r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.45)), Color(0, 0, 0.02, 0), Color(0, 0, 0.02, 0.6))
		# a soft shade towards the right edge, where the story panel stands on wide pages
		if r.size.x > r.size.y:
			var w = r.size.x * 0.4
			_shade_side(Rect2(Vector2(r.end.x - w, r.position.y), Vector2(w, r.size.y)), Color(0, 0, 0.02, 0), Color(0, 0, 0.02, 0.5))

	# A rectangle shaded from `left` colour to `right` colour.
	func _shade_side(rect: Rect2, left: Color, right: Color):
		var pts = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		draw_polygon(pts, PackedColorArray([left, right, right, left]))

	# A rectangle shaded from `top` colour to `bottom` colour.
	func _shade(rect: Rect2, top: Color, bottom: Color):
		var pts = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))

# The shop's market stall: a striped awning with a scalloped edge over the wares, two hanging lanterns that glow
# (and flicker gently with full effects) and a wooden counter top under them. Sits behind the wares in the shop's
# counter panel.
class ShopStall extends Control:
	const AWNING = 22.0
	var flicker = true
	var t = 0.0

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(flicker)

	func _process(delta):
		t += delta
		queue_redraw()

	func _draw():
		var w = size.x
		# warm light falling on the wares
		for i in range(8):
			var a = 0.035 - i * 0.004
			draw_rect(Rect2(w * (0.08 + i * 0.01), 0, w * (0.84 - i * 0.02), size.y * (0.55 + i * 0.05)), Color(1.0, 0.72, 0.35, max(a, 0.0)))
		# the awning over the top edge
		var top = -AWNING - 12.0   # just under the counter panel's top edge (it leaves room for the awning)
		var stripes = max(6, int(w / 46.0))
		var sw = w / stripes
		for i in range(stripes):
			var col = Color("#5a1a1e") if i % 2 == 0 else Color("#2a1418")
			draw_rect(Rect2(i * sw, top, sw + 1, AWNING), col)
			# the scalloped edge
			var pts = PackedVector2Array()
			var cx = i * sw + sw / 2.0
			for k in range(13):
				var ang = PI * k / 12.0
				pts.append(Vector2(cx - cos(ang) * sw / 2.0, top + AWNING + sin(ang) * 7.0))
			draw_colored_polygon(pts, col)
		draw_line(Vector2(0, top), Vector2(w, top), UITheme.GOLD_DIM, 2.0)
		draw_line(Vector2(0, top + AWNING), Vector2(w, top + AWNING), Color(UITheme.GOLD, 0.5), 1.0)
		# lanterns hanging from hooks on the stall's two posts, at the sides below the "For sale" title
		for side in [0, 1]:
			var x = -2.0 if side == 0 else w + 2.0
			var post = Rect2(Vector2(x - 4, top + AWNING), Vector2(8, size.y - top - AWNING + 4))
			draw_rect(post, Color("#2e1d10"))
			draw_rect(Rect2(post.position, Vector2(2, post.size.y)), Color("#5a3a1e"))
			var hx = x + (14.0 if side == 0 else -14.0)
			var glow = 0.85 + (0.15 * sin(t * 5.3 + side * 2.0) * sin(t * 2.1) if flicker else 0.0)
			var c = Vector2(hx, 92)
			draw_line(Vector2(x, 66), Vector2(hx, 66), Color("#3a2a14"), 3.0)
			draw_line(Vector2(hx, 66), c - Vector2(0, 12), Color(UITheme.GOLD_DIM, 0.9), 1.5)
			for i in range(6):
				draw_circle(c, 46 - i * 7, Color(1.0, 0.7, 0.3, 0.035 * glow * (i + 1)))
			draw_rect(Rect2(c - Vector2(7, 11), Vector2(14, 22)), Color(1.0, 0.78, 0.4, glow))
			draw_rect(Rect2(c - Vector2(7, 11), Vector2(14, 22)), Color("#3a2a14"), false, 2.0)
			draw_rect(Rect2(c - Vector2(9, 14), Vector2(18, 4)), Color("#3a2a14"))
			draw_rect(Rect2(c + Vector2(-9, 10), Vector2(18, 4)), Color("#3a2a14"))
		# the counter top along the bottom edge
		var y = size.y + 4
		draw_rect(Rect2(-6, y, w + 12, 12), Color("#3b2514"))
		draw_rect(Rect2(-6, y, w + 12, 3), Color("#6a4423"))
		draw_line(Vector2(-6, y + 12), Vector2(w + 6, y + 12), Color(UITheme.GOLD_DIM, 0.6), 1.0)

# The shop's card removal tray (Thomas, 2026-12-06: "can the remove a card display the cards as well make it unique"):
# each card of the deck sits in an ember-lit tray, and the one under the pointer glows like a coal with a REMOVE
# banner and its price, so it reads as "this one goes" before you tap it. A child of the card widget.
const REMOVE_CARD = Vector2(100, 140)

static func removal_tray_style() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.03, 0.03, 0.86)
	s.border_color = Color(0.85, 0.35, 0.18, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0.6, 0.15, 0.05, 0.25)
	s.shadow_size = 10
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	s.anti_aliasing = true
	return s

class RemoveMark extends Control:
	var price = 0
	var card = null

	func setup(widget: Control, cost: int) -> Control:
		name = "RemoveMark"
		card = widget
		price = cost
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		widget.mouse_entered.connect(queue_redraw)
		widget.mouse_exited.connect(queue_redraw)
		return self

	func _draw():
		if card == null or not card.is_hovered() or (card is BaseButton and card.disabled):
			return
		var r = Rect2(Vector2.ZERO, size)
		# an ember glow round the card and a dark red veil over its picture
		for i in range(4):
			draw_rect(r.grow(2 + i * 2), Color(1.0, 0.45, 0.15, 0.22 - i * 0.05), false, 2.0)
		draw_rect(r, Color(0.35, 0.02, 0.0, 0.28))
		# the banner across the lower middle: REMOVE and its price
		var font = UITheme.display(800, 2)
		if font == null:
			font = get_theme_default_font()
		var band = Rect2(Vector2(0, size.y * 0.42), Vector2(size.x, 34))
		draw_rect(band, Color(0.12, 0.02, 0.01, 0.9))
		draw_line(band.position, Vector2(band.end.x, band.position.y), Color(1.0, 0.55, 0.2, 0.9), 1.5)
		draw_line(Vector2(band.position.x, band.end.y), band.end, Color(1.0, 0.55, 0.2, 0.9), 1.5)
		var t = "REMOVE"
		var fs = 13
		var ts = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, Vector2((size.x - ts.x) / 2, band.position.y + 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffb070"))
		var p = "%d GOLD" % price
		var ps = font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(font, Vector2((size.x - ps.x) / 2, band.position.y + 29), p, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.GOLD_BRIGHT)
