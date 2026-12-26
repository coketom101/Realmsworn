extends RefCounted
# The card library: every loaded card with filters for cost, region, type, rarity, set, keyword and
# collectible, grouping by type, region or cost, and a choice of card size. Clicking a card opens its details.
# The Deckbuilder tab (src/ui/deckbuilder_screen.gd) makes and edits your own decks.
# The rules live in src/content/card_library.gd.
const LazyList = preload("res://src/ui/lazy_list.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardView = preload("res://src/ui/card_view.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const DeckbuilderScreen = preload("res://src/ui/deckbuilder_screen.gd")
const CardForms = preload("res://src/content/card_forms.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const FilterBar = preload("res://src/ui/filter_bar.gd")

const SIZES = [160, 200, 240, 300]
const GROUPS = [["kind", "Frame"], ["region", "Region"], ["cost", "Cost"], ["none", "None"]]
const RARITY_NAMES = {"common": "Common", "rare": "Rare", "epic": "Epic", "legendary": "Legendary", "champion": "Champion"}
const MAX_SHOWN = 400   # most cards built at once; on screen cards build as they scroll into view (LazyList), so every card is listed

var ui
var lib = null
var filters = CardLibrary.blank()
var bar = null           # the filter bar (src/ui/filter_bar.gd): search, chips, keyword icons
var group_by = "kind"
var card_w = 200
var board_frames = false   # astralab's "Board frames": each card's board tile under it
var opened = ""          # card shown in the details panel
var shown_ids = []       # what the last render showed, in order (tests read it)
var _search = null
var tab = "library"      # "library" or "decks" (the deckbuilder)
var decks = null

var lib_cards = -1
var _right = null        # the results column, refilled as you type

func _init(main_ui):
	ui = main_ui
	bar = FilterBar.new(ui, filters, show, refresh_results)
	bar.name_prefix = "Cards"

func show():
	ui.screen = "cards"
	# one library per content database: typing in the search box rebuilds the screen, not the card order
	if lib == null or not is_same(lib.db, ui.db) or lib_cards != ui.db.cards.size():
		lib = CardLibrary.shared(ui.db)
		lib_cards = ui.db.cards.size()
	bar.filters = filters
	var page = ui.menus.hub_page("Collection", "collection", "cards", tab)
	if tab == "decks":
		if decks == null:
			decks = DeckbuilderScreen.new(ui)
		decks.show(page)
		ui.render_count += 1
		return
	# upright (600 wide): the filters in a short box over the cards, and a tapped card opens big (card_zoom.gd)
	var upright = UITheme.upright and UITheme.phone_pages
	var body = HBoxContainer.new() if not upright else VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14 if not upright else 8)
	page.add_child(body)
	if UITheme.phone_pages:
		# phone layout: the search and a FILTERS drawer sit above the cards, so the cards keep the width
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL   # upright the body is a VBox: without this the results got 0 px and showed no cards
		col.add_theme_constant_override("separation", 6)
		body.add_child(col)
		bar.build(col, filter_choices())
		_results(col)
	else:
		_filter_panel(body)
		_results(body)
	if opened != "" and ui.db.cards.has(opened) and not upright:
		_details_panel(body)
	ui.render_count += 1

# ---------- filters ----------
# What each filter offers, from the loaded content; keywords from the cards the other filters leave, most common first.
func filter_choices() -> Dictionary:
	var others = filters.duplicate(true)
	others["keywords"] = []
	others["keyword"] = ""
	return {"costs": true, "kinds": CardLibrary.KINDS, "rarities": CardLibrary.RARITY_ORDER, "regions": lib.region_names(),
		"sets": lib.set_ids().map(func(s): return [s, _set_name(s)]), "collectible": true,
		"keywords": func(): return lib.keyword_counts_for(others), "placeholder": "Search names, text and keywords"}

func _filter_panel(body):
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(290, 0) if not (UITheme.upright and UITheme.phone_pages) else Vector2(0, 170)
	body.add_child(panel)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)
	bar.build(v, filter_choices(), true)
	_search = bar.search_box

func _small(b):
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 12)

func _set_name(s):
	if s == "base":
		return "Base game"
	if s == "custom":
		return "My cards"
	if ui.packs != null and ui.packs.pack_ids().has(s):
		var info = ui.packs.manifest(s)
		if typeof(info) == TYPE_DICTIONARY and str(info.get("name", "")) != "":
			return str(info["name"])
	return s.replace("_", " ").capitalize()

# ---------- results ----------
func _results(body):
	var right = VBoxContainer.new()
	right.name = "CardResults"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	_right = right
	_fill_results(right)

# Typing in the search box: only the cards are drawn again (the box keeps its focus and the phone keyboard).
func refresh_results():
	if _right == null or not is_instance_valid(_right):
		show()
		return
	for c in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	_fill_results(_right)
	ui.render_count += 1

# How wide the cards are drawn. On a phone the chosen size is the least they get: as many as fit in a row grow until
# they fill it (upright, two cards of 200 left a third of the page empty).
const LIST_BAR = 14.0   # the scroll bar's room
const CARD_GAP = 14.0   # (LazyList.grid's own)
static func filled_w(least: float, room: float) -> float:
	var n = max(1.0, floor((room + CARD_GAP) / (least + CARD_GAP)))
	return max(least, floor((room + CARD_GAP) / n - CARD_GAP))

func shown_w() -> float:
	if not UITheme.phone_pages or opened != "" or not ui.is_inside_tree():
		return card_w
	return filled_w(card_w, ui.menus.page_w() - LIST_BAR)

const GROUP_NAME_MAX = 230.0
func _fill_results(right):
	# the bar wraps (phones: with the details panel open it was wider than the page; UI pass 21: a 1280x800 PC
	# window too, 128 px, 511 with the details open)
	var bar = HFlowContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 4)
	right.add_child(bar)
	var ids = lib.filtered(filters)
	var count = ui._add_label(bar, "%d card%s" % [ids.size(), "" if ids.size() == 1 else "s"], 14, UITheme.DIM)
	count.custom_minimum_size.x = 90
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	UITheme.caption(ui._add_label(bar, "GROUP BY", 12))
	for g in GROUPS:
		var b = ui._add_button(bar, g[1], set_group.bind(g[0]))
		_small(b)
		UITheme.chip(b, group_by == g[0])
	var gap = Control.new()
	gap.custom_minimum_size.x = 12
	bar.add_child(gap)
	UITheme.caption(ui._add_label(bar, "SIZE", 12))
	for w in SIZES:
		var b = ui._add_button(bar, str(w), set_size.bind(w))
		_small(b)
		UITheme.chip(b, card_w == w)
	var gap2 = Control.new()
	gap2.custom_minimum_size.x = 12
	bar.add_child(gap2)
	var bf = CheckButton.new()
	bf.name = "BoardFrames"
	bf.text = "Board frames"
	bf.button_pressed = board_frames
	bf.add_theme_font_override("font", ThemeDB.fallback_font)
	bf.add_theme_font_size_override("font_size", 14)
	bf.toggled.connect(set_board_frames)
	bar.add_child(bf)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	shown_ids = []
	if ids.is_empty():
		ui._add_label(list, "No cards match these filters.", 15, UITheme.DIM)
		return
	var wide = shown_w()
	var card_size = Vector2(wide, round(wide * 1.4))
	var slot_size = card_size + Vector2(0, round(wide * 0.62) if board_frames else 0)
	var limit = 1000000 if list.is_inside_tree() else MAX_SHOWN
	for grp in lib.grouped(ids, group_by):
		if shown_ids.size() >= limit:
			break
		var head = HBoxContainer.new()
		list.add_child(head)
		if group_by == "region" and RegionIcon.has_icon(grp[0]):
			head.add_child(RegionIcon.make(grp[0], 40, true))
		var t = ui._add_label(head, str(grp[0]).to_upper(), 20)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.heading(t, 20, UITheme.GOLD, 3, 700)
		var natural = t.get_minimum_size().x
		if opened != "" and natural > GROUP_NAME_MAX:   # with the details open, a long pack name ends in "..." (UI pass 21: 1280x800)
			t.clip_text = true
			t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t.custom_minimum_size.x = GROUP_NAME_MAX
			t.tooltip_text = str(grp[0])
			t.mouse_filter = Control.MOUSE_FILTER_PASS
		var cnt = ui._add_label(head, "  %d" % grp[1].size(), 15, UITheme.DIM)
		cnt.size_flags_vertical = Control.SIZE_SHRINK_END
		# one LazyList grid per group: no node for a card until it comes near the screen
		var builds = []
		for id in grp[1]:
			if shown_ids.size() >= limit:
				break
			shown_ids.append(id)
			builds.append(_card.bind(id, card_size))
		if list.is_inside_tree():
			LazyList.grid(list, slot_size, builds)
		else:
			var flow = HFlowContainer.new()
			list.add_child(flow)
			LazyList.grid(flow, slot_size, builds)
	if ids.size() > limit:
		ui._add_label(list, "Showing the first %d. Narrow the filters to see the rest." % MAX_SHOWN, 13, UITheme.DIM)

# One card of the results (built when it scrolls into view, see LazyList).
func _card(slot, id, card_size):
	var w = ui.CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	w.setup(ui._card_info(id))
	w.tooltip_text = ui.db.cards[id]["name"]
	w.pressed.connect(open.bind(id))
	if opened == id:
		w.mark = "selected"
	var tiled = board_frames and ui.db.cards[id].get("type", "") in ["unit", "landmark"]
	if tiled:
		# a list slot stretches every child to its own size, so the card and its tile sit in a plain holder
		var holder = Control.new()
		holder.custom_minimum_size = card_size + Vector2(0, round(card_size.x * 0.62))
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.add_child(holder)
		slot = holder
	slot.add_child(w)
	if tiled:
		# the card as it sits on the board: a small tile under it (astralab's Board frames)
		var tile = ui.CardWidget.new()
		var info = ui._tile_info(ui._card_info(id).duplicate(true), 0)
		tile.setup(info, "none", true)
		var tw = round(card_size.x * 0.56)
		tile.custom_minimum_size = Vector2(tw, round(tw * 1.04))
		tile.size = tile.custom_minimum_size
		tile.position = Vector2((card_size.x - tw) / 2.0, card_size.y + 6)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tile)

# ---------- details ----------
# astralab's card panel: on the right of the results, the card big with its other forms beside it, then its
# keywords as chips and its facts. RESET-free: the x closes it.
func _details_panel(body):
	var panel = PanelContainer.new()
	panel.name = "CardDetails"
	# (a 1280x800 window: at 0.36 a long group name beside the card column made the page 39 px too wide, UI pass 21)
	panel.custom_minimum_size = Vector2(min(560.0, ui.menus.page_w() * (0.36 if ui.menus.page_w() >= 1100.0 else 0.31)), 0)
	body.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var c = ui.db.cards[opened]
	var head = HBoxContainer.new()
	col.add_child(head)
	var t = ui._add_label(head, str(c["name"]).to_upper(), 20)
	UITheme.heading(t, 20, UITheme.GOLD, 3, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var x = ui._add_button(head, "x", close)
	x.name = "CloseDetails"
	x.custom_minimum_size = Vector2(30, 28)
	x.add_theme_font_override("font", ThemeDB.fallback_font)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var inner = VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	scroll.add_child(inner)
	var cards_row = HBoxContainer.new()
	cards_row.add_theme_constant_override("separation", 14)
	inner.add_child(cards_row)
	var big_w = min(260.0, panel.custom_minimum_size.x * 0.52)
	var big = ui.CardWidget.new()
	big.custom_minimum_size = Vector2(big_w, round(big_w * 1.4))
	big.size = big.custom_minimum_size
	big.setup(ui._card_info(opened))
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards_row.add_child(big)
	# the other forms (level-ups) and, for units, the board tile
	var side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	cards_row.add_child(side)
	var small_w = round(big_w * 0.42)
	for f in CardForms.chain(ui.db, opened):
		if f["id"] == opened or not ui.db.cards.has(f["id"]):
			continue
		var w = ui.CardWidget.new()
		w.custom_minimum_size = Vector2(small_w, round(small_w * 1.4))
		w.size = w.custom_minimum_size
		w.setup(ui._card_info(f["id"]))
		w.tooltip_text = "%s\n%s" % [ui.db.cards[f["id"]]["name"], CardForms.label(f)]
		w.pressed.connect(open.bind(f["id"]))
		side.add_child(w)
		if side.get_child_count() >= 3:
			break
	UITheme.caption(ui._add_label(inner, "KEYWORDS", 13))
	var kflow = HFlowContainer.new()
	kflow.add_theme_constant_override("h_separation", 6)
	kflow.add_theme_constant_override("v_separation", 6)
	inner.add_child(kflow)
	var kws = c.get("keywords", [])
	if kws.is_empty():
		ui._add_label(kflow, "None", 13, UITheme.FAINT)
	for k in kws:
		var kb = ui._add_button(kflow, str(ui.db.keywords.get(k, {}).get("name", k)), set_keyword.bind(k))
		_small(kb)
		UITheme.chip(kb, filters["keywords"].has(k))
		kb.tooltip_text = str(ui.db.keywords.get(k, {}).get("text", ""))
	UITheme.caption(ui._add_label(inner, "STATS", 13))
	var facts = [{"champion": "Champion", "unit": "Unit", "spell": "Spell", "landmark": "Landmark", "equipment": "Equipment"}.get(lib.kind_of(opened), "")]
	if lib.rarity_of(opened) != "champion":
		facts.append(RARITY_NAMES.get(lib.rarity_of(opened), ""))
	if c.get("token", false):
		facts.append("Token")
	facts.append_array([lib.region_of(opened), _set_name(lib.set_of(opened))])
	ui._add_label(inner, "  \u2022  ".join(PackedStringArray(facts.filter(func(f): return str(f) != ""))), 13, UITheme.DIM)
	var text = ui._add_label(inner, CardView.card_info(ui.db, opened), 14)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# ---------- actions ----------
func set_tab(t):
	tab = t
	show()

func toggle(key, value):
	if filters[key].has(value):
		filters[key].erase(value)
	else:
		filters[key].append(value)
	show()

func set_text(t):
	filters["text"] = t
	show()

# The keyword chips in a card's details: tap to filter by that keyword (tap again to take it off).
func set_keyword(kw):
	filters["keyword"] = ""
	if kw == "" or filters["keywords"].has(kw):
		filters["keywords"].erase(kw)
	else:
		filters["keywords"].append(kw)
	show()

func set_group(g):
	group_by = g
	show()

func set_board_frames(on):
	board_frames = on
	show()

func set_size(w):
	card_w = w
	show()

func clear_filters():
	filters = CardLibrary.blank()
	show()

# tools/filter_shot.gd: type a search and pick a keyword as a player would, and open the drawer.
func filter_shot(text, kw, open_drawer):
	filters["text"] = text
	if kw != "":
		filters["keywords"] = [kw]
	bar.open = open_drawer
	show()

func open(id):
	if UITheme.upright and UITheme.phone_pages and ui.db.cards.has(id):
		ui.open_card_zoom(ui._card_info(id))   # upright: no room for the details panel beside the cards
		return
	opened = id
	show()

func close():
	opened = ""
	show()
