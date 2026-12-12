extends Control
# The full card view: any card on any screen opens big, with every keyword explained. Right-click a card (mouse) or
# hold a finger on it and let go (touch); main.open_card_zoom(info) opens it, card_at(root, pos) finds the card.
# A champion shows every form side by side (base card, each level-up form, the final forms) with how each one is
# reached; pick a form to read its keywords and text. Cards a card creates or summons are listed below it and open
# in the same view (Back returns to the card before).
# The chosen card is the "hero": it shines whatever its rarity (card_shine.gd) and its picture drifts, or follows the
# pointer, inside its frame (CardWidget.art_pan). Reduce motion keeps it still.
const CardWidget = preload("res://src/ui/card_widget.gd")
const CardShine = preload("res://src/ui/card_shine.gd")
const CardView = preload("res://src/ui/card_view.gd")
const CardText = preload("res://src/ui/card_text.gd")
const CardForms = preload("res://src/content/card_forms.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")
const CardRefs = preload("res://src/ui/card_refs.gd")

const BASE = Vector2(1280, 800)
const SINGLE_CARD = Vector2(420, 588)
const FORM_MAX_W = 270.0
const RELATED_CARD = Vector2(104, 146)
const MAX_RELATED = 6
const ART_ZOOM = 1.1

signal closed

var ui = null
var db = null
var stack = []        # the cards opened in this view, last one shown (Back pops)
var forms = []        # CardForms.chain of the shown card
var selected = 0      # index into forms
var live = {}         # the shown card's info as the screen drew it (battle stats, gained keywords)
var form_cards = []   # a CardWidget per form
var hero_card = null
var details = null    # VBoxContainer of the selected form's details
var _t = 0.0
var _pan = Vector2.ZERO
var action = {}       # {"text", "call"}: a button beside Close for the first card (PLAY for a card in your hand)

# Whether a card's info can open in this view (a real card, not a card back).
static func zoomable(card_db, info) -> bool:
	if typeof(info) != TYPE_DICTIONARY or info.get("back", false) or card_db == null:
		return false
	var id = str(info.get("id", ""))
	return id != "" and card_db.cards.has(CardForms.plain_id(card_db, id))

# The topmost visible card under `pos` (screen coordinates), whatever its mouse filter. Cards scrolled out of a
# list (outside a clipping parent) don't count.
static func card_at(root, pos: Vector2, card_db = null) -> Variant:
	return _card_at(root, pos, card_db)

static func _card_at(n, pos, card_db) -> Variant:
	if n is CanvasItem and not n.visible:
		return null
	if n is Window:
		return null   # popups are their own windows
	if n is Control and n.clip_contents and not n.get_global_rect().has_point(pos):
		return null
	var kids = n.get_children()
	for i in range(kids.size() - 1, -1, -1):
		var hit = _card_at(kids[i], pos, card_db)
		if hit != null:
			return hit
	if n is CardWidget and n.get_global_rect().has_point(pos) and not n.info.get("back", false):
		if card_db == null or zoomable(card_db, n.info):
			return n
	# Lists that name cards (deck rows, removal chips) carry the card id as meta "zoom_card".
	if n is Control and n.has_meta("zoom_card") and n.get_global_rect().has_point(pos):
		if card_db == null or zoomable(card_db, {"id": str(n.get_meta("zoom_card"))}):
			return n
	return null

# The info to open for what card_at found: a card's own info, or the printed card a list row names.
static func info_of(main_ui, c) -> Dictionary:
	if c is CardWidget:
		return c.info
	return main_ui._card_info(str(c.get_meta("zoom_card")))

func open(main_ui, info: Dictionary, act = {}):
	ui = main_ui
	action = act if typeof(act) == TYPE_DICTIONARY else {}
	db = ui.db
	name = "CardZoom"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	stack = [info.duplicate(true)]
	_show_top()
	if is_inside_tree() and not UITheme.reduced_motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.14)
	return self

# Opens another card in this view (a related card); Back comes back here.
func show_card(info: Dictionary):
	stack.append(info.duplicate(true))
	_show_top()

# Back: the card before, else closes the view.
func back():
	if stack.size() > 1:
		stack.pop_back()
		_show_top()
	else:
		close()

func close():
	closed.emit()
	var layer = get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()

func view_size() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else BASE

# A screen taller than wide (a phone held upright, 600 wide): the title over the buttons and the card over its
# details, as one column (side by side ran PLAY off the right edge).
func tall() -> bool:
	var v = view_size()
	return v.y > v.x * 1.2

func _show_top():
	for c in get_children():
		remove_child(c)
		c.queue_free()
	form_cards = []
	hero_card = null
	var info = stack[-1]
	live = _clean(info)
	var id = CardForms.plain_id(db, str(info.get("id", "")))
	forms = CardForms.chain(db, id)
	selected = 0
	for i in range(forms.size()):
		if forms[i]["id"] == id:
			selected = i
	_build()

# The screen's info without its board-tile layout (the view draws a full card).
func _clean(info) -> Dictionary:
	var out = info.duplicate(true)
	for k in ["tile", "full_art", "stats_edge", "fx_status", "art_only"]:
		out.erase(k)
	var data = db.cards.get(CardForms.plain_id(db, str(out.get("id", ""))), {})
	if not out.has("rarity") and data.has("rarity"):
		out["rarity"] = data["rarity"]
	return out

# The info a form is drawn with: the card as the screen showed it for that form, the printed card for the others.
func form_info(i) -> Dictionary:
	var id = str(forms[i]["id"])
	if CardForms.plain_id(db, str(live.get("id", ""))) == id:
		return live
	var out = ui._card_info(id)
	return out

# Full screen: anchored on screen, sized by hand outside the scene tree (tests).
func _fill(c, view):
	if is_inside_tree():
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		c.size = view

func _build():
	var view = view_size()
	var shade = ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.0, 0.01, 0.04, 0.94)   # (0.86 let bright card art behind show through the words, UI pass 16)
	_fill(shade, view)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(_on_shade_input)
	add_child(shade)
	var margin = MarginContainer.new()
	_fill(margin, view)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(e, 28 if not tall() else 16)
	for e in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(e, 16)
	add_child(margin)
	var col = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	# Title bar: the card's name and the way out.
	var bar = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	var title = Label.new()
	title.name = "ZoomTitle"
	title.text = str(db.cards[forms[0]["id"]].get("name", "")) if not forms.is_empty() else str(live.get("name", ""))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.heading(title, 24, UITheme.GOLD_BRIGHT, 3, 700)
	if tall():   # the name on its own line, the buttons under it at the right
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(title)
		col.move_child(title, 0)
		var push = Control.new()
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		push.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(push)
		bar.add_theme_constant_override("separation", 12)
	else:
		bar.add_child(title)
	if forms.size() > 1:
		var sub = Label.new()
		sub.text = "%d FORMS" % forms.size()
		sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.caption(sub)
		bar.add_child(sub)
	var close_b = Button.new()
	UITheme.back(close_b)
	close_b.name = "ZoomClose"
	close_b.text = "<  BACK" if stack.size() > 1 else "CLOSE"
	close_b.pressed.connect(back)
	bar.add_child(close_b)
	if stack.size() == 1 and action.has("call") and action["call"] is Callable and action["call"].is_valid():
		# a card in your hand: play it from here (the view closes first, so targets can be picked on the table)
		var go = Button.new()
		UITheme.primary(go)
		go.name = "ZoomAction"
		go.text = str(action.get("text", "PLAY"))
		go.custom_minimum_size.x = 170
		var call = action["call"]
		go.pressed.connect(func():
			close()
			call.call())
		bar.add_child(go)
	if forms.size() > 1:
		_build_forms(col, view)
	else:
		_build_single(col)

# One card: big on the left, everything about it on the right.
func _build_single(col):
	var view = view_size()
	var row = HBoxContainer.new() if not tall() else VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36 if not tall() else 14)
	col.add_child(row)
	var card_size = SINGLE_CARD
	var room = view.y - 130 if not tall() else view.y * 0.5
	if card_size.y > room:
		card_size = card_size * (room / card_size.y)
	var holder = CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = card_size
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(holder)
	hero_card = _card(holder, form_info(0), card_size, true)
	form_cards = [hero_card]
	var scroll = _details_scroll()
	scroll.size_flags_horizontal = Control.SIZE_FILL
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(clamp(view.x - card_size.x - 140, 320, 620), card_size.y)
	if tall():   # under the card, as wide as the page, taking the rest of the height
		scroll.custom_minimum_size = Vector2(view.x - 32, 0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(scroll)
	_fill_details()

# A champion: every form side by side, the chosen one's details below.
func _build_forms(col, view):
	var n = forms.size()
	var w = min(FORM_MAX_W, (view.x - 56 - 18 * n) / n)
	var h = w * 1.4
	var room = view.y * 0.52
	if h > room:
		h = room
		w = h / 1.4
	var strip = HBoxContainer.new()
	strip.name = "ZoomForms"
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation", 18)
	col.add_child(strip)
	for i in range(n):
		var f = forms[i]
		var v = VBoxContainer.new()
		v.name = "Form%d" % i
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		strip.add_child(v)
		var head = Label.new()
		head.text = CardForms.label(f)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.custom_minimum_size.x = w
		head.clip_text = true
		UITheme.heading(head, 12, UITheme.GOLD if i == selected else UITheme.DIM, 2, 700)
		v.add_child(head)
		var holder = CenterContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(w, h)
		v.add_child(holder)
		var card = _card(holder, form_info(i), Vector2(w, h), i == selected)
		card.pressed.connect(select.bind(i))
		form_cards.append(card)
		if i == selected:
			hero_card = card
		var how = Label.new()
		how.text = ("▲ " + str(f["how"])) if str(f["how"]) != "" else "The card you play"
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		how.custom_minimum_size = Vector2(w, 0)
		how.add_theme_font_size_override("font_size", UITheme.fs(11))
		how.add_theme_color_override("font_color", UITheme.TEXT if i == selected else UITheme.DIM)
		how.max_lines_visible = 2
		v.add_child(how)
	col.add_child(_details_scroll())
	_fill_details()

func _card(parent, info, card_size, is_hero):
	var w = CardWidget.new()
	w.hero = is_hero
	w.custom_minimum_size = card_size
	w.size = card_size
	w.setup(info, "selected" if is_hero and forms.size() > 1 else "none", false)
	if is_hero:
		w.art_zoom = 1.0 if UITheme.reduced_motion else ART_ZOOM
	parent.add_child(w)
	if is_hero and not w.is_inside_tree():
		w.update_shine()
	return w

func _details_scroll():
	var scroll = ScrollContainer.new()
	scroll.name = "ZoomDetailsScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details = VBoxContainer.new()
	details.name = "ZoomDetails"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 8)
	scroll.add_child(details)
	return scroll

# Picks a champion form: it becomes the hero and its details show below.
func select(i):
	if i < 0 or i >= forms.size() or i == selected:
		return
	selected = i
	for c in get_children():
		remove_child(c)
		c.queue_free()
	form_cards = []
	hero_card = null
	_build()

# What the selected form says, in order: type line, rules text, how it levels, keywords, notes, related cards.
func _fill_details():
	for c in details.get_children():
		c.queue_free()
	var id = str(forms[selected]["id"]) if not forms.is_empty() else CardForms.plain_id(db, str(live.get("id", "")))
	var data = db.cards.get(id, {})
	var info = form_info(selected) if not forms.is_empty() else live
	if forms.size() > 1:
		var name_l = _label(details, str(data.get("name", "")), 18, UITheme.GOLD_BRIGHT)
		name_l.name = "FormName"
		UITheme.heading(name_l, 18, UITheme.GOLD_BRIGHT, 2, 700)
	var line = _label(details, type_line(db, id), 14 if forms.size() <= 1 else 12, UITheme.DIM)
	line.name = "TypeLine"
	var big = forms.size() <= 1   # one card: more room for words
	var text = str(data.get("text", ""))
	if text != "":
		_label(details, text, 19 if big else 15, UITheme.TEXT).name = "RulesText"
	# The items the card wears (they ride on every form), right under its rules text so both read together: each
	# in a box with its picture, as in the hover panel.
	var item_list = ItemIcons.group(live.get("items", []), db.items)
	if not item_list.is_empty():
		var icap = _label(details, "ITEMS (%d)" % live.get("items", []).size(), 12, UITheme.GOLD_DIM)
		UITheme.caption(icap)
		var iflow = HFlowContainer.new()
		iflow.name = "ZoomItems"
		iflow.add_theme_constant_override("h_separation", 8)
		iflow.add_theme_constant_override("v_separation", 8)
		details.add_child(iflow)
		for e in item_list:
			iflow.add_child(ui._item_box(e))
	var status = info.get("status", [])
	if typeof(status) == TYPE_ARRAY and not status.is_empty():
		_label(details, "Now: " + ", ".join(PackedStringArray(status.map(func(s): return str(s)))), 13, UITheme.good())
	var into = CardDB.level_forms(data)
	for f in forms:
		if not into.has(f["id"]) or f["id"] == id:
			continue
		_label(details, "Levels up into %s: %s" % [db.cards[f["id"]].get("name", ""), f["how"]], 13, UITheme.GOLD)
	var kw_list = keyword_entries(db, id, info)
	if not kw_list.is_empty():
		var flow = HFlowContainer.new()
		flow.name = "ZoomKeywords"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		details.add_child(flow)
		for kw in kw_list:
			var box = ui._keyword_box(kw)
			box.name = "Keyword_" + str(kw.get("id", kw.get("name", ""))).validate_node_name()
			flow.add_child(box)
	for note in notes(db, id):
		if item_list.is_empty() or not str(note).begins_with("Item: "):
			_label(details, note, 15 if big else 13, UITheme.TEXT)
	var flavor = str(data.get("flavor", ""))
	if flavor != "":
		var f_l = _label(details, "“%s”" % flavor, 13, UITheme.DIM)
		f_l.name = "Flavor"
	var form_ids = forms.map(func(f): return f["id"])
	var rel = related(db, id, form_ids)
	# cards the items it wears make (an item that summons a Spiderling shows the Spiderling)
	for e in live.get("items", []):
		for rid in CardRefs.cards(db, str(e.get("id", "")) if typeof(e) == TYPE_DICTIONARY else str(e), form_ids + [id]):
			if not rel.has(rid) and rel.size() < MAX_RELATED:
				rel.append(rid)
	if not rel.is_empty():
		var cap = _label(details, "RELATED CARDS", 12, UITheme.GOLD_DIM)
		UITheme.caption(cap)
		var row = HFlowContainer.new()
		row.name = "ZoomRelated"
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		details.add_child(row)
		for rid in rel:
			var w = CardWidget.new()
			w.custom_minimum_size = RELATED_CARD
			w.size = RELATED_CARD
			var r_info = ui._card_info(rid)
			w.setup(r_info, "none", true)
			w.tooltip_text = str(r_info.get("name", ""))
			w.pressed.connect(show_card.bind(r_info))
			row.add_child(w)

func _label(parent, text, size, color):
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", UITheme.fs(size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

# "3 mana · Champion unit · Crimson Reach · Epic"
static func type_line(card_db, id) -> String:
	var data = card_db.cards.get(id, {})
	if data.is_empty():
		return ""
	var parts = ["%d mana" % int(data.get("cost", 0))]
	var t = str(data.get("type", "unit"))
	if data.get("champion", false):
		parts.append("Champion" if t == "unit" else "Champion " + t)
	elif t == "spell":
		parts.append("%s spell" % str(data.get("speed", "slow")).capitalize())
	else:
		parts.append(t.capitalize())
	if data.has("power") and t == "unit":
		parts.append("%d | %d" % [int(data["power"]), int(data.get("health", 0))])
	var sub = CardView.subtype_line(data)
	if sub != "":
		parts.append(sub)
	if str(data.get("region", "")) != "":
		parts.append(str(data["region"]).get_slice(":", str(data["region"]).get_slice_count(":") - 1).replace("_", " ").capitalize())
	if str(data.get("rarity", "")) != "" and not data.get("champion", false):
		parts.append(str(data["rarity"]).capitalize())
	return " · ".join(PackedStringArray(parts))

# Keyword explanations for a card: its printed keywords, keywords it gained on the board, then keywords and rules
# words named in its text. [{id?, name, text}]
static func keyword_entries(card_db, id, info = {}) -> Array:
	var out = []
	var seen = {}
	var data = card_db.cards.get(id, {})
	var ids = data.get("keywords", []).duplicate()
	for kw in info.get("keyword_ids", []):
		if not ids.has(kw):
			ids.append(kw)
	for kw in ids:
		if card_db.keywords.has(kw) and not seen.has(kw):
			seen[kw] = true
			var e = card_db.keywords[kw].duplicate()
			e["id"] = kw
			out.append(e)
	for e in CardText.glossary(str(data.get("text", "")), card_db.keywords):
		var key = str(e.get("keyword_id", e.get("name", "")))
		if seen.has(key):
			continue
		seen[key] = true
		var entry = e.duplicate()
		if e.has("keyword_id"):
			entry["id"] = e["keyword_id"]
		out.append(entry)
	return out

# Rules reminders the card's type and effects need (spell speed, equipment, landmarks, countdowns, items).
static func notes(card_db, id) -> Array:
	var data = card_db.cards.get(id, {})
	var out = []
	match str(data.get("type", "")):
		"spell":
			out.append(CardView.SPEED_TEXT.get(str(data.get("speed", "slow")), ""))
			var champ = str(data.get("champion_spell_of", ""))
			if champ != "":
				var champ_name = card_db.cards[champ]["name"] if card_db.cards.has(champ) else champ
				out.append("Champion spell: when you play it, %s moves to the top of your deck, or is shuffled in if you have none in your deck, hand or board." % champ_name)
		"equipment":
			out.append("Equip to an ally. Returns to your hand if that ally dies. Can be played once per round.")
		"landmark":
			out.append("Takes a board slot. Cannot attack, block or be damaged.")
	if data.has("countdown"):
		out.append("Countdown %d: drops by 1 each Round Start. At 0 the effect happens and the landmark is destroyed." % int(data["countdown"]))
	out.append_array(CardView.item_lines(card_db, data))
	return out.filter(func(s): return str(s) != "")

# Cards this card creates, summons or names in its rules (not its own forms), at most MAX_RELATED.
static func related(card_db, id, skip = []) -> Array:
	var data = card_db.cards.get(id, {})
	if data.is_empty():
		return []
	var blob = JSON.stringify([data.get("effects", []), data.get("abilities", []), data.get("level_up", {}), data.get("champion_spell_of", "")])
	var re = RegEx.create_from_string("\"([a-z0-9_]+:[a-z0-9_]+)\"")
	var out = []
	for m in re.search_all(blob):
		var rid = m.get_string(1)
		if rid == id or skip.has(rid) or out.has(rid) or not card_db.cards.has(rid):
			continue
		out.append(rid)
		if out.size() >= MAX_RELATED:
			break
	return out

func _on_shade_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		close()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		back()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and is_inside_tree():
		# 2.6 playtest (Thomas, phone): a tap anywhere off the card closes the view, also on the details beside it
		# (on a phone they fill most of the screen). A drag (scrolling the details) or a tap on a button or a card
		# (forms, related cards) does not.
		var at = event.position   # viewport pixels (keeps_tap works in the same space)
		if event.pressed:
			_press_at = at
		elif _press_at != null and at.distance_to(_press_at) <= TAP_SLOP and not keeps_tap(at):
			_press_at = null
			get_viewport().set_input_as_handled()
			close()
		else:
			_press_at = null

const TAP_SLOP = 14.0
var _press_at = null

# Whether a tap at `pt` (viewport pixels) is for something in the view: a button, or a card (the big card, its
# forms, the cards it makes). Anything else is "off the card".
func keeps_tap(pt) -> bool:
	for c in find_children("*", "", true, false):
		if c is Control and c.is_visible_in_tree() and (c is BaseButton or c is CardWidget):
			if (c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)).has_point(pt):
				return true
	return false

# The hero card's picture drifts slowly, or follows the pointer while it is over the card; the shine follows too.
func _process(delta):
	_t += delta
	if hero_card == null or not is_instance_valid(hero_card) or UITheme.reduced_motion or CardShine.level == "off":
		return
	var target = Vector2(sin(_t * 0.45), sin(_t * 0.31)) * 0.45
	var follow = Vector2(-1, -1)
	var m = hero_card.get_local_mouse_position()
	if Rect2(Vector2.ZERO, hero_card.size).has_point(m) and not UITheme.touch:
		var f = m / hero_card.size
		target = (f - Vector2(0.5, 0.5)) * -1.6
		follow = f
	_pan = _pan.lerp(target, min(1.0, delta * 6.0))
	hero_card.art_pan = _pan
	hero_card.queue_redraw()
	if hero_card.shine != null and is_instance_valid(hero_card.shine):
		hero_card.shine.follow(follow)
