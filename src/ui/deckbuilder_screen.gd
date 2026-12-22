extends RefCounted
# Deckbuilder (the Decks tab of the Cards screen): your own decks as tiles, a New deck button, copying any
# deck to start from, deck codes to share, and an editor with the card pool on the left and the deck on the
# right (counts, mana curve, card list). Decks are saved to your own pack ("custom"), so they show up in
# Play local, Simulation and the studio straight away. The rules live in src/content/deck_rules.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const DeckRules = preload("res://src/content/deck_rules.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const StudioModel = preload("res://src/studio/studio_model.gd")
const Validator = preload("res://src/content/validator.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const FilterBar = preload("res://src/ui/filter_bar.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")

const POOL_MAX = 150
const POOL_CARD = Vector2(118, 165)
const KIND_CHIPS = [["champion", "Champions"], ["unit", "Units"], ["spell", "Spells"], ["landmark", "Landmarks"], ["equipment", "Equipment"]]

var ui
var editing = ""            # deck id being edited ("" = the deck list); a new deck has no id until saved
var is_new = false
var rules = null            # DeckRules for the deck being edited
var filters = {"text": "", "costs": [], "kinds": [], "regions": [], "rarities": [], "keywords": []}
var bar = null              # the pool's filter bar (src/ui/filter_bar.gd)
var _pool_box = null        # the pool's cards, refilled as you type
var note = ""
var code = ""               # last exported deck code (shown so it can be copied)
var import_text = ""
var confirm_delete = ""
var pool_ids = []           # what the pool showed last (tests read it)
var _own_model = null
var _deck_holder = null
var _badges = {}            # card id -> Label on its pool card

func _init(main_ui):
	ui = main_ui
	bar = FilterBar.new(ui, filters, refresh, refresh_pool)
	bar.name_prefix = "Pool"

# The studio's model when the studio is open (so both edit the same pack), else our own.
func model():
	if ui.studio != null:
		return ui.studio.model
	if _own_model == null:
		_own_model = StudioModel.new(ui.db, ui.packs_root)
	return _own_model

func my_deck_ids():
	var ids = model().pack["decks"].keys()
	ids.sort_custom(func(a, b): return str(model().pack["decks"][a].get("name", a)).to_lower() < str(model().pack["decks"][b].get("name", b)).to_lower())
	return ids

func show(page):
	if editing != "" or is_new:
		_editor(page)
	else:
		_list(page)

# ---------- deck list ----------
# astralab's Deckbuilder: one DECKS panel holding a grid of picture tiles, NEW DECK first; copying another
# deck and pasting a code sit on the panel's top line.
func _list(page):
	var panel = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.panel_box())
	page.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var upright = ui.get("menus") != null and ui.menus.upright_pages()
	var row = HBoxContainer.new() if not upright else HFlowContainer.new()   # (600 wide: the tools wrap under DECKS)
	row.add_theme_constant_override("separation", 10)
	if upright:
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 8)
	v.add_child(row)
	var ids = my_deck_ids()
	var head = ui._add_label(row, "DECKS", 19)
	UITheme.heading(head, 19, UITheme.GOLD, 4, 700)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var count = ui._add_label(row, str(ids.size()), 15, UITheme.DIM)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var pick = OptionButton.new()
	pick.custom_minimum_size = Vector2(240, 36)
	pick.fit_to_longest_item = false
	var sources = copy_sources()
	pick.add_item("Copy a deck...")
	for i in range(sources.size()):
		pick.add_item(str(ui.db.decks[sources[i]].get("name", sources[i])))
	pick.item_selected.connect(func(i): if i > 0: copy_deck(sources[i - 1]))
	row.add_child(pick)
	var code_in = LineEdit.new()
	code_in.placeholder_text = "Paste a deck code"
	code_in.text = import_text
	code_in.custom_minimum_size = Vector2(240, 36)
	code_in.text_changed.connect(func(t): import_text = t)
	code_in.text_submitted.connect(func(t): import_text = t; import_deck())
	row.add_child(code_in)
	ui._add_button(row, "Import", import_deck).custom_minimum_size = Vector2(96, 36)
	if note != "":
		ui._add_label(v, note, 14, UITheme.GOLD)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)
	var grid = HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	tile = _tile_size()
	_new_tile(grid)
	for id in ids:
		_tile(grid, id)
	if ids.is_empty():
		ui._add_label(col, "You have no decks of your own yet. Start a new one, copy any deck, or paste a deck code.", 14, UITheme.DIM)
	_start_from(col, sources)

# Every deck you can copy as picture tiles under your own (UI pass 5, 2026-12-11: with a few decks the page was
# mostly empty, and the copy list hid behind a drop-down of names). A tap copies it into a new deck of yours.
func _start_from(col, sources):
	if sources.is_empty():
		return
	var head = ui._add_label(col, "START FROM A DECK", 14)
	UITheme.caption(head)
	var small = (tile * 0.72).floor() if not (ui.get("menus") != null and ui.menus.upright_pages()) else tile   # (upright: two across)
	var builds = []
	var names = {}
	for id in sources:   # (enemy copies of starter decks and repeated names stay in the drop-down only)
		var d = ui.db.decks[id]
		var nm = str(d.get("name", id)).to_lower().replace(" (starter)", "").strip_edges()
		if str(d.get("format", "")) == "enemy" or nm.contains("(enemy)") or names.has(nm):
			continue
		names[nm] = true
		builds.append(_source_tile.bind(id, small))
	LazyList.grid(col, small, builds, Vector2(10, 10), false)

func _source_tile(parent, id, size):
	var d = ui.db.decks[id]
	var b = Button.new()
	b.name = "CopyDeck_" + str(id).replace(":", "_")
	b.custom_minimum_size = size
	b.clip_contents = true
	b.tooltip_text = str(d.get("name", id)) + "\nCopy it into a new deck of yours."
	b.pressed.connect(copy_deck.bind(id))
	_tile_style(b, Color(0.80, 0.82, 0.92, 0.25), Color(0, 0, 0, 0.4))
	parent.add_child(b)
	var arts = []
	var regions = []
	for c in d.get("cards", {}):
		if ui.db.cards.get(c, {}).get("champion", false) and arts.size() < 2:
			arts.append(ui.db.art_file(c))
			var reg = region_of(c)
			if reg != "" and not regions.has(reg):
				regions.append(reg)
	var art = DeckBanner.new().setup(arts, regions)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.offset_left = 1
	art.offset_top = 1
	art.offset_right = -1
	art.offset_bottom = -1
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var t = ui._add_label(b, str(d.get("name", id)).replace(" (starter)", "").replace(" (Starter)", ""), 13)
	UITheme.heading(t, 13, Color("#f4ecd8"), 1, 700)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t.add_theme_constant_override("outline_size", 4)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.anchor_right = 1
	t.anchor_top = 1
	t.anchor_bottom = 1
	t.offset_left = 10
	t.offset_right = -8
	t.offset_top = -28
	t.offset_bottom = -6

const TILE = Vector2(236, 148)   # the smallest a deck tile gets
var tile = TILE   # this page's tile size: four to a row on a wide page (UI review 2026-12-11: small tiles, empty page)

func _tile_size() -> Vector2:
	var room = (ui.menus.page_w() if ui.get("menus") != null else ui._content_w()) - 40.0
	var per = 4 if room >= 4 * TILE.x + 36 else 3
	var w = clamp(floor((room - 12.0 * (per - 1)) / per), TILE.x, 340.0)
	return Vector2(w, round(w * TILE.y / TILE.x))

func _tile_style(b, rim, glow):
	var style = UITheme.glow_box(Color(0.03, 0.05, 0.14, 0.95), rim, glow, 1, 6, 5)
	style.content_margin_left = 0
	style.content_margin_right = 0
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, style)
	var hot = style.duplicate()
	hot.border_color = UITheme.GOLD_BRIGHT
	hot.shadow_color = Color(UITheme.GOLD, 0.25)
	hot.shadow_size = 10
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("hover_pressed", hot)

func _new_tile(grid):
	var b = Button.new()
	b.name = "NewDeck"
	b.custom_minimum_size = tile
	b.tooltip_text = "Start an empty deck"
	b.pressed.connect(new_deck)
	_tile_style(b, Color(0.80, 0.82, 0.92, 0.35), Color(0, 0, 0, 0.4))
	grid.add_child(b)
	var plus = PlusRing.new()
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.anchor_left = 0.5
	plus.anchor_right = 0.5
	plus.anchor_top = 0.40
	plus.anchor_bottom = 0.40
	plus.offset_left = -18
	plus.offset_right = 18
	plus.offset_top = -18
	plus.offset_bottom = 18
	b.add_child(plus)
	var l = ui._add_label(b, "NEW DECK", 14, UITheme.GOLD)
	UITheme.heading(l, 14, UITheme.GOLD, 4, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_right = 1
	l.anchor_top = 0.72
	l.anchor_bottom = 0.72
	l.offset_top = -12
	l.offset_bottom = 12
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

# A champion card's region lives on its champion entry.
func region_of(card_id) -> String:
	for cid in ui.db.champions:
		if str(ui.db.champions[cid].get("card", "")) == card_id:
			return str(ui.db.champions[cid].get("region", ""))
	return str(ui.db.cards.get(card_id, {}).get("region", ""))

class PlusRing extends Control:
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 1
		draw_arc(c, r, 0, TAU, 40, Color("#d7b66a"), 1.4, true)
		draw_line(c - Vector2(r * 0.45, 0), c + Vector2(r * 0.45, 0), Color("#d7b66a"), 1.6, true)
		draw_line(c - Vector2(0, r * 0.45), c + Vector2(0, r * 0.45), Color("#d7b66a"), 1.6, true)

# Decks you can copy: every loaded deck with cards that isn't already yours, decks with champions first.
func copy_sources():
	var out = []
	for id in ui.db.decks:
		if str(id).begins_with(StudioModel.PACK_ID + ":") or ui.db.decks[id].get("cards", {}).is_empty():
			continue
		out.append(id)
	var champ = func(id):
		for c in ui.db.decks[id]["cards"]:
			if ui.db.cards.get(c, {}).get("champion", false):
				return 0
		return 1
	out.sort_custom(func(a, b): return [champ.call(a), str(ui.db.decks[a].get("name", a))] < [champ.call(b), str(ui.db.decks[b].get("name", b))])
	return out

func _tile(grid, id):
	var d = model().pack["decks"][id]
	var r = DeckRules.new(ui.db, d)
	var b = Button.new()
	b.custom_minimum_size = tile
	b.clip_contents = true
	b.tooltip_text = str(d.get("name", id)) + "\nOpen to edit."
	b.pressed.connect(edit_deck.bind(id))
	var ok = r.size() == DeckRules.DECK_SIZE
	_tile_style(b, Color(0.80, 0.82, 0.92, 0.40), Color(0, 0, 0, 0.45))
	grid.add_child(b)
	var arts = []
	var regions = []
	for row in r.rows():
		var c = ui.db.cards.get(row["id"], {})
		if c.get("champion", false) and arts.size() < 2:
			arts.append(ui.db.art_file(row["id"]))
			var reg = region_of(row["id"])
			if reg != "" and not regions.has(reg):
				regions.append(reg)
	var art = DeckBanner.new().setup(arts, regions)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.offset_left = 1
	art.offset_top = 1
	art.offset_right = -1
	art.offset_bottom = -1
	b.add_child(art)
	var t = ui._add_label(b, str(d.get("name", id)).replace(" (starter)", "").replace(" (Starter)", ""), 15)
	UITheme.heading(t, 15, Color("#f4ecd8"), 1, 700)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t.add_theme_constant_override("outline_size", 4)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.anchor_right = 1
	t.anchor_top = 1
	t.anchor_bottom = 1
	t.offset_left = 12
	t.offset_right = -10
	t.offset_top = -48
	t.offset_bottom = -26
	var facts = ui._add_label(b, "%d cards  -  %d champion%s" % [r.size(), r.champion_count(), "" if r.champion_count() == 1 else "s"], 12,
		UITheme.READY if ok else Color("#d8dcea"))
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.autowrap_mode = TextServer.AUTOWRAP_OFF
	facts.anchor_right = 1
	facts.anchor_top = 1
	facts.anchor_bottom = 1
	facts.offset_left = 12
	facts.offset_top = -26
	facts.offset_bottom = -8
	# copy and delete: small marks in the top left corner (the tile itself opens the deck)
	var tools = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	tools.position = Vector2(6, 6)
	b.add_child(tools)
	for m in [["Copy", duplicate_deck.bind(id)], ["Sure?" if confirm_delete == id else "Delete", delete_deck.bind(id)]]:
		var tb = ui._add_button(tools, m[0], m[1])
		tb.add_theme_font_override("font", ThemeDB.fallback_font)
		tb.add_theme_font_size_override("font_size", 11)
		tb.custom_minimum_size = Vector2(0, 24)
		tb.add_theme_stylebox_override("normal", UITheme.box(Color(0.02, 0.03, 0.10, 0.82), Color(0.80, 0.82, 0.92, 0.30), 1, 3))
		if m[0] == "Sure?":
			tb.add_theme_color_override("font_color", UITheme.BAD)

# ---------- editor ----------
func _editor(page):
	# upright (600 wide, UI pass 17): the card pool over the deck; side by side they made the page 674 wide
	var upright = ui.menus.upright_pages()
	var body = HBoxContainer.new() if not upright else VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14 if not upright else 10)
	page.add_child(body)
	_pool(body)
	_deck_holder = PanelContainer.new()
	_deck_holder.custom_minimum_size = Vector2(380 if ui.menus.page_w() >= 970 else 340, 0) if not upright else Vector2(0, 0)   # (narrower on a 1280 window, beside the navigation bar)
	if upright:
		_deck_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_deck_holder.add_theme_stylebox_override("panel", UITheme.panel_box())
	body.add_child(_deck_holder)
	_deck_panel()

func _pool(body):
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.menus.upright_pages():
		left.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.size_flags_stretch_ratio = 1.3
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	bar.filters = filters
	var kinds = KIND_CHIPS.map(func(k): return k[0])
	var others = _lib_filters()
	others["keywords"] = []
	bar.build(left, {"costs": true, "kinds": kinds, "rarities": ["common", "rare", "epic", "legendary"], "regions": pool_regions(),
		"keywords": func(): return lib().keyword_counts(lib().filtered(others).filter(func(id): return rules.in_pool(id))),
		"placeholder": "Search cards", "quick": ["costs"]})
	_pool_box = VBoxContainer.new()
	_pool_box.name = "PoolCards"
	_pool_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pool_box.add_theme_constant_override("separation", 6)
	left.add_child(_pool_box)
	_fill_pool(_pool_box)

# Typing in the search box: only the pool's cards are drawn again (the box keeps its focus).
func refresh_pool():
	if _pool_box == null or not is_instance_valid(_pool_box):
		refresh()
		return
	for c in _pool_box.get_children():
		_pool_box.remove_child(c)
		c.queue_free()
	_fill_pool(_pool_box)

func _fill_pool(left):
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var flow = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	scroll.add_child(flow)
	_badges = {}
	var ids = pool_filtered()
	pool_ids = ids.slice(0, POOL_MAX)
	for id in pool_ids:
		var w = ui.CardWidget.new()
		w.custom_minimum_size = POOL_CARD
		w.size = POOL_CARD
		w.setup(ui._card_info(id))
		w.tooltip_text = str(ui.db.cards[id]["name"]) + "\nClick to add to the deck."
		w.pressed.connect(add_card.bind(id))
		flow.add_child(w)
		var badge = Label.new()
		badge.add_theme_font_size_override("font_size", 13)
		badge.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		badge.add_theme_constant_override("outline_size", 6)
		badge.position = Vector2(POOL_CARD.x - 34, 4)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(badge)
		_badges[id] = badge
		_set_badge(id)
	if ids.is_empty():
		ui._add_label(flow, "No cards match. Try fewer words or take a filter off.", 13, UITheme.DIM)
	if ids.size() > POOL_MAX:
		ui._add_label(left, "Showing %d of %d cards. Search or filter to find the rest." % [POOL_MAX, ids.size()], 12, UITheme.DIM)

func _chip(parent, text, on, callback):
	var b = ui._add_button(parent, text, callback)
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 12)
	UITheme.chip(b, on)
	b.custom_minimum_size = Vector2(0, 26)
	return b

func _set_badge(id):
	if _badges.has(id) and is_instance_valid(_badges[id]):
		var n = rules.copies(id)
		_badges[id].text = "" if n == 0 else "x%d" % n

# The card library this pool filters (one per database, shared with the Cards screen).
func lib():
	return CardLibrary.shared(ui.db)

func _lib_filters() -> Dictionary:
	return {"text": filters["text"], "costs": filters["costs"], "kinds": filters["kinds"], "regions": filters.get("regions", []),
		"rarities": filters.get("rarities", []), "keywords": filters.get("keywords", []), "collectible": "collectible"}

func pool_filtered():
	return lib().filtered(_lib_filters()).filter(func(id): return rules.in_pool(id))

# The regions of the cards this deck may hold, in name order (the region chips).
func pool_regions() -> Array:
	var lib = lib()
	var seen = {}
	for id in lib.filtered({"collectible": "collectible"}):
		if rules.in_pool(id):
			seen[lib.region_of(id)] = true
	var out = seen.keys().filter(func(r): return RegionIcon.has_icon(r))
	out.sort()
	return out

func _deck_panel():
	for c in _deck_holder.get_children():
		c.queue_free()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_deck_holder.add_child(v)
	var name_edit = LineEdit.new()
	name_edit.text = str(rules.deck.get("name", ""))
	name_edit.placeholder_text = "Deck name"
	name_edit.max_length = 60
	name_edit.add_theme_font_override("font", UITheme.ui_font(600, 1))
	name_edit.add_theme_font_size_override("font_size", UITheme.fs(16))
	name_edit.text_changed.connect(func(t): rules.deck["name"] = t)
	v.add_child(name_edit)
	var n = rules.size()
	var counts = HBoxContainer.new()
	v.add_child(counts)
	var head = ui._add_label(counts, "CARDS", 15)
	UITheme.heading(head, 15, UITheme.GOLD, 3, 700)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counts.add_child(gap)
	ui._add_label(counts, "%d / %d" % [n, DeckRules.DECK_SIZE], 15, UITheme.READY if n == DeckRules.DECK_SIZE else UITheme.TEXT)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	if rules.rows().is_empty():
		ui._add_label(list, "Click cards on the left to add them.", 13, UITheme.DIM)
	for r in rules.rows():
		_deck_row(list, r)
	v.add_child(_stats_box())
	if note != "":
		ui._add_label(v, note, 13, UITheme.GOLD)
	if code != "":
		var code_box = LineEdit.new()
		code_box.text = code
		code_box.editable = false
		code_box.select_all_on_focus = true
		v.add_child(code_box)
	var buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	v.add_child(buttons)
	var save_b = ui._add_button(buttons, "Save", save)
	UITheme.primary(save_b)
	save_b.custom_minimum_size = Vector2(110, 40)
	save_b.disabled = not rules.can_save()
	for x in [["Deck code", export_deck], ["Done", close_editor]]:
		var xb = ui._add_button(buttons, x[0], x[1])
		xb.custom_minimum_size = Vector2(0, 40)
		xb.size_flags_horizontal = Control.SIZE_EXPAND_FILL

const ROW_H = 34

func _deck_row(list, r):
	var c = ui.db.cards.get(r["id"], {})
	var champ = c.get("champion", false)
	var row = Button.new()
	row.custom_minimum_size = Vector2(0, ROW_H)
	row.clip_contents = true
	row.tooltip_text = str(c.get("name", r["id"])) + "\nClick to take one out."
	row.pressed.connect(remove_card.bind(r["id"]))
	row.set_meta("zoom_card", r["id"])
	var rim = Color(UITheme.GOLD, 0.75) if champ else Color(0.80, 0.82, 0.92, 0.22)
	var style = UITheme.box(Color(0.03, 0.05, 0.14, 0.95), rim, 1, 4)
	for st in ["normal", "pressed", "focus"]:
		row.add_theme_stylebox_override(st, style)
	var hot = style.duplicate()
	hot.border_color = UITheme.GOLD_BRIGHT
	row.add_theme_stylebox_override("hover", hot)
	row.add_theme_stylebox_override("hover_pressed", hot)
	list.add_child(row)
	var art = DeckBanner.new()
	art.strip = true
	art.setup([ui.db.art_file(r["id"])])
	art.anchor_left = 0.30
	art.anchor_right = 1
	art.anchor_bottom = 1
	art.offset_top = 1
	art.offset_bottom = -1
	art.offset_right = -1
	row.add_child(art)
	var h = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.offset_right = -4
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	var gem = CostGem.new()
	gem.cost = int(c.get("cost", 0))
	gem.custom_minimum_size = Vector2(26, 0)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gem)
	var nm = ui._add_label(h, str(c.get("name", r["id"])), 14, UITheme.GOLD_BRIGHT if champ else Color("#eef0f8"))
	UITheme.heading(nm, 14, UITheme.GOLD_BRIGHT if champ else Color("#eef0f8"), 1, 600)
	nm.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	nm.add_theme_constant_override("outline_size", 4)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plus = ui._add_button(h, "+", add_card.bind(r["id"]))
	plus.custom_minimum_size = Vector2(24, 24)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.add_theme_font_override("font", ThemeDB.fallback_font)
	plus.tooltip_text = "Add one more"
	var num = ui._add_label(h, "x%d" % r["n"], 13, UITheme.GOLD_BRIGHT)
	num.custom_minimum_size = Vector2(28, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.add_theme_stylebox_override("normal", UITheme.box(Color(0.02, 0.03, 0.10, 0.85), Color(UITheme.GOLD, 0.45), 1, 3))
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE

# The cost in a small blue gem at the start of a deck row.
class CostGem extends Control:
	var cost = 0
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 2
		draw_circle(c, r, Color("#1b3f8f"))
		draw_arc(c, r, 0, TAU, 32, Color("#9cc4ff"), 1.4, true)
		var f = preload("res://src/ui/ui_theme.gd").display(700, 0)
		var t = str(cost)
		var fs = 14
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - w / 2.0, c.y + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

# Counts of each card type (champions, units, spells, landmarks, equipment), then the cost curve.
func type_counts() -> Array:
	var out = [0, 0, 0, 0, 0]
	for r in rules.rows():
		var c = ui.db.cards.get(r["id"], {})
		var i = 0 if c.get("champion", false) else ["unit", "spell", "landmark", "equipment"].find(str(c.get("type", "unit"))) + 1
		if i >= 1 or c.get("champion", false):
			out[max(i, 0)] += int(r["n"])
	return out

func _stats_box():
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.03, 0.10, 0.9), Color(0.80, 0.82, 0.92, 0.25), 1, 6))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	v.add_child(row)
	var counts = type_counts()
	var names = ["CHAMPIONS", "UNITS", "SPELLS", "LANDMARKS", "EQUIPMENT"]
	if UITheme.phone_pages or ui.menus.page_w() < 970:
		names = ["CHAMPS", "UNITS", "SPELLS", "LANDS", "GEAR"]
	for i in range(names.size()):
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var num = ui._add_label(col, str(counts[i]), 20, Color("#eef0f8"))
		UITheme.heading(num, 20, Color("#eef0f8"), 0, 700)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var cap = ui._add_label(col, names[i], 9, UITheme.DIM)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_constant_override("outline_size", 0)
	if not UITheme.phone_pages:
		# Phone layout: the cost curve is left out so the deck list keeps room on a 600 px page.
		v.add_child(curve_chart(rules.curve()))
	return box

# Eight bars for costs 0 to 7+, scaled to the tallest (astralab's blue curve).
func curve_chart(counts):
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(0, 70)
	var top = 1
	for n in counts:
		top = max(top, n)
	for i in range(counts.size()):
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		box.add_child(col)
		var num = ui._add_label(col, str(counts[i]) if counts[i] > 0 else "", 10, UITheme.DIM)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var space = Control.new()
		space.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(space)
		var bar = ColorRect.new()
		bar.color = Color("#3f7fe0") if counts[i] > 0 else Color(0.80, 0.82, 0.92, 0.15)
		bar.custom_minimum_size = Vector2(0, max(2.0, 38.0 * counts[i] / top))
		col.add_child(bar)
		var lab = ui._add_label(col, "7+" if i == 7 else str(i), 10, UITheme.FAINT)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return box

# ---------- actions ----------
func refresh():
	ui.cards_ui.show()

func toggle(key, value):
	if not filters.has(key):
		filters[key] = []
	if filters[key].has(value):
		filters[key].erase(value)
	else:
		filters[key].append(value)
	refresh()

# tools/filter_shot.gd: type a search and pick a keyword as a player would, and open the drawer.
func filter_shot(text, kw, open_drawer):
	filters["text"] = text
	if kw != "":
		filters["keywords"] = [kw]
	bar.open = open_drawer
	refresh()

func _start_editing(id, deck, fresh):
	editing = id
	is_new = fresh
	rules = DeckRules.new(ui.db, deck)
	note = ""
	code = ""
	confirm_delete = ""
	refresh()

func new_deck():
	_start_editing("", {"name": "New Deck", "cards": {}}, true)

func copy_deck(id):
	var src = ui.db.decks.get(id, null)
	if src == null:
		return
	_start_editing("", {"name": str(src.get("name", "Deck")) + " (copy)", "cards": src.get("cards", {}).duplicate()}, true)

func edit_deck(id):
	var d = model().pack["decks"].get(id, null)
	if d == null:
		return
	_start_editing(id, d, false)

func duplicate_deck(id):
	var m = model()
	var new_id = m.duplicate_entry("decks", id)
	if new_id != "":
		m.save_pack()
		ui.reload_content()
		note = "Copied."
	refresh()

func delete_deck(id):
	if confirm_delete != id:
		confirm_delete = id
		refresh()
		return
	var m = model()
	m.delete("decks", id)
	m.save_pack()
	ui.reload_content()
	confirm_delete = ""
	note = "Deleted."
	refresh()

func add_card(id):
	var why = rules.why_not(id)
	if why != "":
		note = why
	else:
		rules.add(id)
		note = ""
		ui.sfx("card_add")
	_changed(id)

func remove_card(id):
	rules.remove(id)
	note = ""
	ui.sfx("card_remove")
	_changed(id)

# Only the deck side and the card's badge are redrawn, so the pool keeps its scroll position.
func _changed(id):
	code = ""
	if _deck_holder != null and is_instance_valid(_deck_holder):
		_set_badge(id)
		_deck_panel()

# Saves to your own pack and reloads the game's content so the deck can be played at once.
func save():
	if not rules.can_save():
		note = "A deck needs a name and %d to %d cards." % [DeckRules.MIN_CARDS, DeckRules.MAX_CARDS]
		_changed("")
		return false
	var m = model()
	var entry = rules.deck.duplicate(true)
	entry["name"] = str(entry["name"]).strip_edges()
	entry.erase("champion")
	var id = editing
	if is_new or not m.pack["decks"].has(id):
		id = m.create("decks", entry["name"])
	entry["id"] = id
	var errors = Validator.new(ui.db).validate("decks", entry, m.pack)
	if not errors.is_empty():
		if is_new:
			m.delete("decks", id)
		note = "Can't save: " + str(errors[0])
		_changed("")
		return false
	m.update("decks", id, entry)
	m.save_pack()
	ui.reload_content()
	editing = id
	is_new = false
	rules = DeckRules.new(ui.db, entry)
	var left = rules.notes()
	note = "Saved." + ("" if left.is_empty() else "  " + " ".join(PackedStringArray(left)))
	_changed("")
	return true

func export_deck():
	code = DeckRules.export_code(rules.deck)
	DisplayServer.clipboard_set(code)
	note = "Deck code copied to the clipboard."
	_deck_panel()

func import_deck():
	var r = DeckRules.new(ui.db).import_code(import_text)
	if r.has("error"):
		note = r["error"]
		refresh()
		return
	import_text = ""
	_start_editing("", r["deck"], true)
	if r["dropped"] > 0:
		note = "%d card%s in the code couldn't be added." % [r["dropped"], "" if r["dropped"] == 1 else "s"]
		_changed("")

func close_editor():
	editing = ""
	is_new = false
	rules = null
	note = ""
	code = ""
	refresh()
