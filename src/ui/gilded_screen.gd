extends RefCounted
# The Gilded Collection page (Collection > Gilded): every Gilded copy you kept, by region, a page of
# GildedBook.PAGE_SIZE at a time, the golden foes beaten and the card backs pages unlock. Rules:
# src/progression/gilded_book.gd (book) and src/adventure/gilded.gd (where Gilded cards and golden foes come from).
const UITheme = preload("res://src/ui/ui_theme.gd")
const GildedBook = preload("res://src/progression/gilded_book.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const CardView = preload("res://src/ui/card_view.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const GOLD = Color("#ffd264")
const SHAPE = 1.4         # a card's height for its width
const CARD_MAX = 190.0    # cards grow with the page up to this width
const GAP = 14   # (a Gilded card's gold corners reach a little past its edge)

var ui
var menus

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func show():
	ui.screen = "gilded"
	ui.feature_look("gilded")
	var page = menus.hub_page("Collection", "collection", "gilded")
	var scroll = ScrollContainer.new()
	scroll.name = "GildedScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var box = VBoxContainer.new()
	box.name = "GildedBook"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	var p = ui.profile
	# the whole story while the book is empty; later only what the pages pay (the rest is a hover or a long press away)
	var story = "Now and then a reward or shop card comes Gilded: a gold-foil copy with +1|+1 (spells and other cards cost 1 less). Every Gilded card you finish an adventure with is kept here under its region."
	var pays = "Each page of %d pays %d gemstones, and filled pages unlock gold card backs. Golden foes flee at the end of Round %d: beat one first for %d gemstones and %d Pet Treats." % [GildedBook.PAGE_SIZE, GildedBook.PAGE_GEMS, Gilded.FLEE_ROUND, Gilded.GOLDEN_GEMS, Gilded.GOLDEN_TREATS]
	var begun = GildedBook.count(p) > 0
	var intro = ui._add_label(box, "Each page of %d pays %d gemstones." % [GildedBook.PAGE_SIZE, GildedBook.PAGE_GEMS] if begun else story + " " + pays, 15, UITheme.DIM)
	intro.name = "GildedIntro"
	intro.tooltip_text = story + "\n\n" + pays if begun else ""
	intro.mouse_filter = Control.MOUSE_FILTER_PASS
	var plate = PanelContainer.new()
	plate.name = "GildedHead"
	box.add_child(plate)
	var row = HFlowContainer.new()
	row.name = "GildedSummary"
	row.add_theme_constant_override("h_separation", 28 if not UITheme.upright else 14)
	row.add_theme_constant_override("v_separation", 12)
	plate.add_child(row)
	for n in [[GildedBook.count(p), "GILDED CARD", ""], [GildedBook.pages_done(p), "PAGE", " FILLED"], [int(GildedBook.book(p).get("golden_won", 0)), "GOLDEN FOE", " BEATEN"]]:
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(col)
		UITheme.heading(ui._add_label(col, str(n[0]), 32), 32, GOLD, 0, 800)
		var what = "%s%s%s" % [n[1], "" if n[0] == 1 else "S", n[2]]
		UITheme.heading(ui._add_label(col, what, 12), 12, UITheme.CAPTION, 2, 700)
	_backs(row)
	var regions = GildedBook.by_region(p)
	if regions.is_empty():
		var none = ui._add_label(box, "No Gilded cards yet. Keep an eye on card rewards and shops in your adventures.", 15, UITheme.TEXT)
		none.name = "GildedEmpty"
	var names = regions.keys()
	names.sort()
	for r in names:
		_region(box, str(r), regions[r])
	ui.render_count += 1

# The card backs that filled pages unlock, with how far along each is; a press opens Cosmetics.
func _backs(row):
	var cos = ui.cosmetics()
	if cos == null:
		return
	for id in cos.in_slot("card_back"):
		if not cos.items[id].get("unlock", {}).has("gilded_pages"):
			continue
		var tile = Button.new()
		tile.name = "GildedBack_" + str(id)
		tile.custom_minimum_size = Vector2(208 if not UITheme.upright else floor((menus.page_w() - 32.0 - 20.0 - 28.0) / 3.0), 78)
		tile.tooltip_text = "%s\n%s" % [str(cos.items[id].get("text", "")), cos.unlock_text(id)]
		tile.pressed.connect(menus.show_cosmetics)
		row.add_child(tile)
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		var back = CardWidget.new()
		back.custom_minimum_size = Vector2(45, 63)
		back.back_override = cos.items[id].get("look", {})
		back.setup({"back": true})
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(back)
		var col = VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(col)
		UITheme.heading(ui._add_label(col, str(cos.items[id].get("name", id)), 15), 15, UITheme.TEXT, 0, 600)
		var way = cos.unlock_progress(id)
		if way.is_empty():
			UITheme.heading(ui._add_label(col, "UNLOCKED", 12), 12, UITheme.READY, 1, 700)
		else:
			back.modulate = Color(0.55, 0.55, 0.60)
			var g = RowParts.gauge(way[0], way[1], "%d / %d pages" % [way[0], way[1]], Vector2(0, 22), GOLD)
			g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(g)

# One region: rows of a page each (two rows a page on an upright phone), the open page's empty places drawn faintly.
func _region(box, region: String, ids: Array):
	var full = ids.size() / GildedBook.PAGE_SIZE
	var on_page = ids.size() % GildedBook.PAGE_SIZE
	var note = "%d page%s filled" % [full, "" if full == 1 else "s"] if on_page == 0 else "page %d: %d of %d" % [full + 1, on_page, GildedBook.PAGE_SIZE]
	box.add_child(UITheme.SectionTitle.new(region, note))
	var grid = GridContainer.new()
	grid.name = "GildedRegion_" + region.validate_node_name()
	grid.columns = GildedBook.PAGE_SIZE / 2 if UITheme.upright else GildedBook.PAGE_SIZE
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(grid)
	var w = floor(min(CARD_MAX, (menus.page_w() - 24.0 - GAP * (grid.columns - 1)) / grid.columns))
	var size = Vector2(w, round(w * SHAPE))
	for id in ids:
		var shown = _gilded_id(str(id))
		if shown == "":   # its pack is off: the place stays, so pages keep their shape
			grid.add_child(_empty_place(size))
			continue
		var card = ui._card_widget(grid, ui._card_info(shown), "none", size, false, func(): pass, CardView.card_info(ui.db, shown))
		card.name = "GildedCard_" + str(id).validate_node_name()
		card.set_meta("zoom_card", shown)
	for i in range(GildedBook.PAGE_SIZE - on_page if on_page > 0 else 0):
		grid.add_child(_empty_place(size))

func _empty_place(size: Vector2) -> Control:
	var slot = Control.new()
	slot.custom_minimum_size = size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.draw.connect(func(): RowParts.place(slot, slot.size, GOLD))
	return slot

# The card as a Gilded copy, to draw it in gold ("" when the card is gone from the content).
func _gilded_id(base_id: String) -> String:
	if not ui.db.cards.has(base_id):
		return ""
	var it = Gilded.item_for(ui.db, base_id)
	if it == "":
		return base_id
	var with = ui.db.with_item(base_id, it)
	return with if with != "" else base_id
