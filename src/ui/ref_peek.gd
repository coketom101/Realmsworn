extends Node
# Card and keyword previews for whatever the pointer is on (Thomas, 2026-12-07: "with powers is there a way to see the
# card if it says create a x card in hand", then "same for any of the powers that have keywords on them"). Like the
# associated cards a card game shows beside a card: hover a power, star power, relic, Mark, item, treasure or enemy
# power (or a card that makes other cards) and the cards it creates, summons or transforms into stand beside it, full
# art and text, with a box for each keyword it grants or names. With a mouse the panel lets the pointer through (it
# may stand over the next reward, which must still be hoverable) and goes when the pointer leaves the control; a
# right-click on one of its cards opens it in the full card view, as on any card. On a touch screen a long-press shows
# it (TouchInput.ref_peek) and it stays until the next touch outside it, so its cards can be tapped open.
# What a control shows: meta "ref_source" (an id of a power, relic, item, Mark or card, or the entry itself), else a
# CardWidget's own id (a card shows the cards it makes; a power drawn as a card shows its cards and keywords). In a
# battle the hover panel shows a card's related cards itself (main._show_inspect), so board and hand cards are left
# to it. CardRefs (card_refs.gd) finds what to show from the effect data.
const CardRefs = preload("res://src/ui/card_refs.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const CardForms = preload("res://src/content/card_forms.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardDB = preload("res://src/engine/card_db.gd")

const CARD_BIG = Vector2(190, 266)      # one or two referenced cards, PC: big enough to read their text
const CARD = Vector2(150, 210)          # three
const CARD_SMALL = Vector2(118, 165)    # four or more
const CARD_PHONE = Vector2(150, 210)    # the phone layout's 600 px canvas (one or two; smaller for more)
const GAP = 12.0
# Metas that name what a control shows: "ref_source" (set for this panel), "power_id" (enemy power rows),
# "zoom_card" (rows that name a card: deck rows, treasure tiles; their cards' own related cards).
const SOURCE_METAS = ["ref_source", "power_id", "zoom_card"]
const LAYER = 105                       # above the run viewer (90) and screens, under the full card view (100 + its own)

var ui = null
var layer = null
var panel = null      # the shown panel (PanelContainer), or null
var anchor = null     # the control it belongs to
var pinned = false    # shown by a long-press: stays until the next touch outside it
var last_hover = null
var last_refs = {}    # what the panel shows now (tests read it)
var _touching = false # the last pointer input was a finger (hover tracking pauses)

func _init(main_ui = null):
	ui = main_ui
	name = "RefPeek"

func db():
	return ui.db if ui != null else null

# ---------- what a control shows ----------
# [control that owns it, what] for `c` or its nearest ancestor that shows something; [] when nothing does.
# `touch`: a long-press (cards are left to the full card view, which a finger opens by letting go).
func source_of(c, touch = false) -> Array:
	var n = c
	while n != null and n is Node:
		if n == panel or (ui != null and n == ui.get("card_zoom")):
			return []   # the panel itself, or the full card view
		if n is Control:
			for key in SOURCE_METAS:
				if n.has_meta(key):
					if key == "zoom_card" and touch:
						return []   # a finger letting go opens that card in the full card view, which lists them
					return [n, n.get_meta(key)]
			if n is CardWidget and not n.info.get("back", false):
				var id = str(n.info.get("id", ""))
				if id == "":
					return []
				if db().cards.has(CardForms.plain_id(db(), id)):
					if touch or (ui != null and ui.get("screen") == "combat"):
						return []   # a battle's hover panel and the full card view show a card's own related cards
					return [n, {"card_info": n.info}]
				return [n, id]   # a power or relic drawn as a card (rewards, shop wares, the Weekly Cache)
		n = n.get_parent()
	return []

# What to show for `what`: a card lists the cards it makes (not its own forms); anything else adds keywords.
func refs_for(what) -> Dictionary:
	var d = db()
	if d == null:
		return {}
	var info = {}
	if typeof(what) == TYPE_DICTIONARY and what.has("card_info"):
		info = what["card_info"]
	elif typeof(what) != TYPE_DICTIONARY and d.cards.has(CardForms.plain_id(d, str(what))):
		var raw = str(what)
		info = {"id": raw, "items": Array(CardDB.items_on(raw))}
	if not info.is_empty():
		if ui != null and ui.has_method("related_cards"):
			return {"cards": ui.related_cards(info), "keywords": []}
		var id = CardForms.plain_id(d, str(info.get("id", "")))
		return {"cards": CardRefs.cards(d, id, CardForms.chain(d, id).map(func(f): return f["id"])), "keywords": []}
	return CardRefs.of(d, what)

# ---------- showing ----------
# Shows the panel for `control` (what = its source). Returns the panel, or null when there is nothing to show.
func show_for(control, what, pin = false) -> Variant:
	var refs = refs_for(what)
	if not CardRefs.any(refs):
		hide_peek()
		return null
	if panel != null and is_instance_valid(panel) and is_same(anchor, control) and last_refs == refs:
		pinned = pin or pinned
		return panel
	hide_peek()
	anchor = control
	pinned = pin
	last_refs = refs
	panel = build(refs, pin)
	_layer().add_child(panel)
	_place.call_deferred()
	if not is_inside_tree():
		_place()
	return panel

# A long-press at the control `c` (TouchInput.ref_peek). Returns true when a panel opened.
func long_press(c) -> bool:
	var src = source_of(c, true)
	if src.is_empty():
		return false
	return show_for(src[0], src[1], true) != null

func hide_peek():
	if panel != null and is_instance_valid(panel):
		var p = panel.get_parent()
		if p != null:
			p.remove_child(panel)
		panel.queue_free()
	panel = null
	anchor = null
	pinned = false
	last_refs = {}

func shown() -> bool:
	return panel != null and is_instance_valid(panel)

func _layer():
	if layer == null or not is_instance_valid(layer):
		layer = CanvasLayer.new()
		layer.name = "RefPeekLayer"
		layer.layer = LAYER
		add_child(layer)
	return layer

# The panel: the cards in a row (each opens in the full card view), then a box per keyword.
func build(refs, pin = false) -> PanelContainer:
	var p = PanelContainer.new()
	p.name = "RefPeek"
	p.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.97), UITheme.GOLD_DIM, Color(0, 0, 0, 0.6), 1, 10, 10))
	p.mouse_filter = Control.MOUSE_FILTER_STOP if pin else Control.MOUSE_FILTER_IGNORE
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var ids = refs.get("cards", [])
	if not ids.is_empty():
		var cap = Label.new()
		cap.text = "RELATED CARDS" if ids.size() > 1 else "RELATED CARD"   # as the full card view calls them
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.caption(cap)
		v.add_child(cap)
		var row = HBoxContainer.new()
		row.name = "RefCards"
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(row)
		var size = card_size(ids.size())
		for id in ids:
			var info = ui._card_info(id) if ui != null and ui.has_method("_card_info") else {"id": id, "name": db().cards[id].get("name", id)}
			var w = CardWidget.new()
			w.name = "RefCard_" + str(id).validate_node_name()
			w.custom_minimum_size = size
			w.size = size
			w.setup(info, "none", false)
			w.tooltip_text = ""
			w.pressed.connect(_open.bind(info))
			if not pin:
				w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(w)
	var kws = refs.get("keywords", [])
	if not kws.is_empty() and ui != null and ui.has_method("_keyword_box"):
		var flow = HFlowContainer.new()
		flow.name = "RefKeywords"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# two boxes side by side when there are cards above them to set the width, else one column
		flow.custom_minimum_size.x = _keyword_width(ids.size())
		v.add_child(flow)
		for kw in kws:
			var box = ui._keyword_box(kw)
			box.name = "RefKeyword_" + str(kw.get("id", kw.get("name", ""))).validate_node_name()
			flow.add_child(box)
	return p

static func card_size(n) -> Vector2:
	if UITheme.phone_pages:
		return CARD_PHONE if n <= 2 else (CARD_PHONE * 0.8).round()
	return CARD_BIG if n <= 2 else (CARD if n == 3 else CARD_SMALL)

func _keyword_width(n_cards) -> float:
	var cards_w = n_cards * card_size(n_cards).x + max(0, n_cards - 1) * 8.0
	return max(272.0, cards_w)

func _open(info):
	if ui == null or not ui.has_method("open_card_zoom"):
		return
	var keep = info.duplicate(true)
	hide_peek()
	ui.open_card_zoom(keep)

# Beside its control: to the right when it fits, else the left, else below or above; always inside the window.
func _place():
	if not shown():
		return
	var view = ui.get_viewport_rect().size if ui != null and ui.is_inside_tree() else Vector2(1280, 800)
	var size = panel.get_combined_minimum_size()
	panel.size = size
	var r = anchor.get_global_rect() if anchor != null and is_instance_valid(anchor) and anchor is Control else Rect2(view / 2.0, Vector2.ZERO)
	panel.position = place(r, size, view)

# Where a panel of `size` goes beside `r` in a window of `view` (pure; tests call it).
static func place(r: Rect2, size: Vector2, view: Vector2) -> Vector2:
	var y = clamp(r.position.y + r.size.y / 2.0 - size.y / 2.0, 8.0, max(8.0, view.y - size.y - 8.0))
	if r.end.x + GAP + size.x <= view.x - 8.0:
		return Vector2(r.end.x + GAP, y)
	if r.position.x - GAP - size.x >= 8.0:
		return Vector2(r.position.x - GAP - size.x, y)
	var x = clamp(r.position.x + r.size.x / 2.0 - size.x / 2.0, 8.0, max(8.0, view.x - size.x - 8.0))
	if r.end.y + GAP + size.y <= view.y - 8.0:
		return Vector2(x, r.end.y + GAP)
	if r.position.y - GAP - size.y >= 8.0:
		return Vector2(x, r.position.y - GAP - size.y)
	return Vector2(x, y)

# ---------- following the pointer ----------
func _ready():
	set_process(true)

func _input(event):
	if event is InputEventScreenTouch:
		_touching = true
		if event.pressed and shown() and not panel.get_global_rect().has_point(event.position):
			hide_peek()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_touching = false
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		_touching = false

func _process(_delta):
	if not is_inside_tree() or ui == null:
		return
	if shown():
		if anchor == null or not is_instance_valid(anchor) or not anchor.is_visible_in_tree() or ui.get("card_zoom") != null:
			hide_peek()
			return
	if _touching or pinned:
		return
	var h = get_viewport().gui_get_hovered_control()
	if is_same(h, last_hover):
		return
	last_hover = h
	var src = source_of(h) if h != null else []
	if src.is_empty():
		hide_peek()
		return
	show_for(src[0], src[1])
