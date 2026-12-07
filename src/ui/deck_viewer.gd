extends RefCounted
# The deck and graveyard view in battle (2026-12-06 gap check: "players expect to see what is left in their deck").
# Tap either deck pile to open it: the cards left in your deck (grouped and sorted by cost, never in draw order),
# what each side has played, and the units each side has lost. The enemy's deck shows only how many cards are left:
# its contents are hidden information. sections() is pure data and tested; panel() only draws it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")

const PANEL_W = 340.0
const THUMB = Vector2(38, 38)

# [{"key", "title", "note", "cards": [[id, count], ...]}] for the player `me` (0 or 1) of `game` (a Combat).
static func sections(game, me: int) -> Array:
	var foe = 1 - me
	var mine = game.players[me]
	var theirs = game.players[foe]
	var out = []
	out.append({"key": "deck", "title": "YOUR DECK  -  %d LEFT" % mine["deck"].size(), "note": "Sorted by cost; the order you draw them in stays hidden.",
		"cards": grouped(game, mine["deck"])})
	out.append({"key": "played", "title": "YOU PLAYED", "note": "", "cards": _plays(game, mine)})
	out.append({"key": "fallen", "title": "YOUR FALLEN UNITS", "note": "", "cards": grouped(game, mine["dead"])})
	out.append({"key": "enemy_played", "title": "ENEMY PLAYED", "note": "Enemy deck: %d cards left, hand: %d." % [theirs["deck"].size(), theirs["hand"].size()],
		"cards": _plays(game, theirs)})
	out.append({"key": "enemy_fallen", "title": "ENEMY FALLEN UNITS", "note": "", "cards": grouped(game, theirs["dead"])})
	return out

# Card ids with how many of each, cheapest first, then by name. Cards that are no longer in the content are left out.
static func grouped(game, ids: Array) -> Array:
	var counts = {}
	for id in ids:
		var key = str(id)
		if not game.db.cards.has(key) and not game.db.materialize(key):
			continue
		counts[key] = int(counts.get(key, 0)) + 1
	var out = []
	for key in counts:
		out.append([key, counts[key]])
	out.sort_custom(func(a, b): return _sort_key(game, a[0]) < _sort_key(game, b[0]))
	return out

static func _sort_key(game, id) -> String:
	var c = game.card(id)
	return "%03d %s %s" % [int(c.get("cost", 0)), str(c.get("name", id)), str(id)]

static func _plays(game, pl) -> Array:
	var ids = []
	var plays = pl.get("plays", {})
	for base in plays:
		for i in range(int(plays[base])):
			ids.append(base)
	return grouped(game, ids)

# The panel (named "DeckView"): a heading per section, one row per card with its picture and count.
static func panel(host, game, me: int) -> PanelContainer:
	var p = PanelContainer.new()
	p.name = "DeckView"
	p.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.02, 0.03, 0.09, 0.96), UITheme.GOLD, Color(UITheme.GOLD, 0.2), 1, 10, 10))
	p.z_index = 30
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var top = HBoxContainer.new()
	v.add_child(top)
	var h = host._add_label(top, "DECK & GRAVEYARD", 14)
	UITheme.heading(h, 14, UITheme.GOLD, 3, 700)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close = host._add_button(top, "CLOSE", host.toggle_deck_view)
	close.name = "DeckViewClose"
	UITheme.back(close)
	var scroll = ScrollContainer.new()
	scroll.name = "DeckViewScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var rows = VBoxContainer.new()
	rows.name = "DeckViewRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)
	for s in sections(game, me):
		var head = host._add_label(rows, s["title"], 11)
		UITheme.caption(head, UITheme.GOLD_DIM)
		if str(s["note"]) != "":
			var note = host._add_label(rows, s["note"], 11, UITheme.DIM)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if s["cards"].is_empty():
			host._add_label(rows, "None yet.", 12, UITheme.FAINT)
		for pair in s["cards"]:
			rows.add_child(_row(host, game, pair[0], pair[1]))
	return p

static func _row(host, game, id, count) -> Control:
	var bar = PanelContainer.new()
	bar.name = "DeckViewRow"
	var st = UITheme.box(Color(0.05, 0.06, 0.16, 0.85), Color(0, 0, 0, 0), 0, 6)
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", st)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var pic = TextureRect.new()
	pic.texture = CardWidget.card_texture(host.db.art_file(id), CardWidget.THUMB_CARD_UP_TO, false)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = THUMB
	pic.clip_contents = true
	row.add_child(pic)
	var c = game.card(id)
	var l = host._add_label(row, "%s%s" % ["%dx " % count if count > 1 else "", str(c.get("name", id))], 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 120
	if not c.get("items", []).is_empty():
		var pips = ItemIcons.row(c["items"], host.db.items, 16.0)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pips)
	var cost = host._add_label(row, str(int(c.get("cost", 0))), 13, UITheme.GOLD)
	cost.name = "DeckViewCost"
	bar.set_meta("zoom_card", id)
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			host.open_card_zoom(host._card_info(id)))
	return bar
