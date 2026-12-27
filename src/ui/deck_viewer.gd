extends RefCounted
# The deck and discard view in battle (2026-12-06 gap check: "players expect to see what is left in their deck";
# 2026-12-10, Thomas: a draw pile and discard pile viewer). Three tabs:
#   draw     the cards left in your deck, grouped and sorted by cost, never in draw order
#   discard  your discard pile: spells cast, fallen units, discards, tossed and milled cards, countered and faded
#            cards (Combat players[p]["grave"] + ["dead"]), then everything you played this battle
#   enemy    the enemy's discard pile and plays; its deck and hand show only how many cards they hold (hidden)
# Open it from either deck pile, the discard count under your pile or the cards icon on the battle bar.
# sections() is pure data and tested; panel() only draws it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")

const PANEL_W = 340.0
const THUMB = Vector2(38, 38)
const TABS = ["draw", "discard", "enemy"]

# The discard pile's groups, in the order they are listed: [key, title, the grave "how" values it holds].
const GRAVE_GROUPS = [
	["cast", "SPELLS CAST", ["cast"]],
	["fallen", "FALLEN UNITS", []],
	["discarded", "DISCARDED", ["discard"]],
	["tossed", "TOSSED AND MILLED", ["toss", "mill", "bury"]],
	["countered", "COUNTERED AND FADED", ["countered", "faded"]],
]

# An adventure battle's own deck (Combat.never_dry).
const NEVER_DRY = " Your deck never runs out: when it is empty, %d cards from your starting deck come back."

# [{"key", "title", "note", "cards": [[id, count], ...], "tab"}] for the player `me` (0 or 1) of `game` (a Combat).
# tab "" gives every tab's sections; a tab name only that tab's.
static func sections(game, me: int, tab: String = "") -> Array:
	var foe = 1 - me
	var mine = game.players[me]
	var theirs = game.players[foe]
	var out = []
	if tab == "" or tab == "draw":
		out.append({"tab": "draw", "key": "deck", "title": "YOUR DRAW PILE  -  %d LEFT" % mine["deck"].size(),
			"note": "Sorted by cost; the order you draw them in stays hidden." + (NEVER_DRY % int(mine["top_up"]) if mine.has("top_up") else ""), "cards": grouped(game, mine["deck"])})
	if tab == "" or tab == "discard":
		out.append_array(_grave_sections(game, mine, "", ""))
		out.append({"tab": "discard", "key": "played", "title": "YOU PLAYED", "note": "", "cards": _plays(game, mine)})
	if tab == "" or tab == "enemy":
		out.append({"tab": "enemy", "key": "enemy_deck", "title": "ENEMY DRAW PILE  -  %d LEFT" % theirs["deck"].size(),
			"note": "Enemy deck: %d cards left, hand: %d. What is in them stays hidden." % [theirs["deck"].size(), theirs["hand"].size()], "cards": [], "count_only": true})
		out.append_array(_grave_sections(game, theirs, "enemy_", "ENEMY "))
		out.append({"tab": "enemy", "key": "enemy_played", "title": "ENEMY PLAYED", "note": "", "cards": _plays(game, theirs)})
	return out

static func _grave_sections(game, pl, prefix, title_prefix) -> Array:
	var tab = "enemy" if prefix != "" else "discard"
	var grave = pl.get("grave", [])
	var out = []
	for g in GRAVE_GROUPS:
		var ids = []
		if g[0] == "fallen":
			ids = pl["dead"]
		else:
			for e in grave:
				if typeof(e) == TYPE_DICTIONARY and g[2].has(str(e.get("how", ""))):
					ids.append(str(e.get("card", "")))
		out.append({"tab": tab, "key": prefix + g[0], "title": title_prefix + g[1], "note": "", "cards": grouped(game, ids), "grave": true})
	return out

# How many cards a tab holds (its label): the draw pile, your discard pile, the enemy's discard pile.
static func tab_count(game, me: int, tab: String) -> int:
	match tab:
		"draw":
			return game.players[me]["deck"].size()
		"discard":
			return discard_size(game.players[me])
		"enemy":
			return discard_size(game.players[1 - me])
	return 0

static func discard_size(pl) -> int:
	return pl.get("grave", []).size() + pl["dead"].size()

static func tab_title(tab: String) -> String:
	return {"draw": "DRAW", "discard": "DISCARD", "enemy": "ENEMY"}.get(tab, tab.to_upper())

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

# The panel (named "DeckView"): the tabs, then a heading per section and one row per card with its picture and count.
static func panel(host, game, me: int, tab: String = "draw") -> PanelContainer:
	if not TABS.has(tab):
		tab = "draw"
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
	var h = host._add_label(top, "DECK & DISCARD", 14)
	UITheme.heading(h, 14, UITheme.GOLD, 3, 700)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close = host._add_button(top, "CLOSE", host.toggle_deck_view)
	close.name = "DeckViewClose"
	UITheme.back(close)
	var tabs = HBoxContainer.new()
	tabs.name = "DeckViewTabs"
	tabs.add_theme_constant_override("separation", 4)
	v.add_child(tabs)
	for t in TABS:
		var b = Button.new()
		b.name = "DeckViewTab_" + t
		b.text = "%s %d" % [tab_title(t), tab_count(game, me, t)]
		b.focus_mode = Control.FOCUS_NONE
		UITheme.chip(b, t == tab)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(host.set_deck_view_tab.bind(t))
		tabs.add_child(b)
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
	var list = sections(game, me, tab)
	var grave_empty = list.all(func(s): return not s.get("grave", false) or s["cards"].is_empty())
	for s in list:
		if s.get("grave", false) and s["cards"].is_empty():
			continue   # the discard pile lists only the groups that hold something
		var head = host._add_label(rows, s["title"], 11)
		UITheme.caption(head, UITheme.GOLD_DIM)
		if str(s["note"]) != "":
			var note = host._add_label(rows, s["note"], 11, UITheme.DIM)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if s.get("count_only", false):
			if grave_empty:
				var none = host._add_label(rows, "Nothing in the enemy's discard pile yet.", 12, UITheme.FAINT)
				none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			continue
		if s["cards"].is_empty():
			host._add_label(rows, "None yet.", 12, UITheme.FAINT)
		for pair in s["cards"]:
			rows.add_child(_row(host, game, pair[0], pair[1]))
	if tab == "discard" and grave_empty:
		var none = host._add_label(rows, "Your discard pile is empty: spells you cast, units you lose and cards you discard go here.", 12, UITheme.FAINT)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.move_child(none, 0)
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
