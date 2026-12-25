extends Control
# Everything in your run, with pictures (2026-12-06, Thomas: "on the map screen we need detail information on all
# cards and powers in the deck and images of all cards and items as well as champion"). Opens from VIEW ALL in the
# run panel (the DECK & POWERS drawer on the map). Four tabs: your champion(s), the deck as real cards, powers and
# relics with their pictures and full text, and the items riding on deck cards. Any card opens in the full card view
# (main.open_card_zoom), which sits above this one.
# sections() is pure data (tested); the rest only draws it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RelicSets = preload("res://src/content/relic_sets.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const CardForms = preload("res://src/content/card_forms.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const FilterBar = preload("res://src/ui/filter_bar.gd")
const EntryFilter = preload("res://src/content/entry_filter.gd")

const TABS = ["champion", "deck", "powers", "items"]
const DECK_CARD = Vector2(150, 210)
const DECK_CARD_TOUCH = Vector2(132, 185)
const CHAMP_CARD = Vector2(250, 350)
const SUPPORT_CARD = Vector2(150, 210)
const TILE_W = 400.0
const ICON = 72.0
const RARITY_COLOURS = {"rare": Color("#8fc0ff"), "epic": Color("#d0a0ff"), "legendary": Color("#f3d27a")}

signal closed

var ui = null
var tab = "deck"
var body = null       # ScrollContainer holding the open tab
var tab_buttons = {}
var data = {}
var bars = {}         # tab -> its FilterBar (search, keyword icons, cost/type/rarity chips): deck, powers, items
var bar_holder = null # where the open tab's filter bar sits, above `body`
var shown = []        # what the open tab lists after its filters (tests read it)

# The run as viewer sections: {champions: [card ids], deck: [{id, copies}], powers: [{id, name, text, rarity, kind,
# copies, art}], items: [{item, name, text, rarity, art, card, copies}]}.
# `with_team`: Team Ultimates are on.
static func sections(db, state, with_team := false) -> Dictionary:
	var champs = []
	if db.cards.has(str(state.get("champion", ""))):
		champs.append(str(state["champion"]))
	var second = str(state.get("second_champion", ""))
	for cid in ([second] if second != "" else []) + Array(state.get("supports", [])):
		var card = str(db.champions.get(cid, {}).get("card", ""))
		if card != "" and db.cards.has(card) and not champs.has(card):
			champs.append(card)
	var counts = {}
	for id in state.get("deck", []):
		if db.cards.has(id):
			counts[id] = counts.get(id, 0) + 1
	var ids = counts.keys()
	ids.sort_custom(func(a, b): return [int(db.cards[a]["cost"]), str(db.cards[a]["name"]), a] < [int(db.cards[b]["cost"]), str(db.cards[b]["name"]), b])
	var deck = []
	var items = []
	for id in ids:
		deck.append({"id": id, "copies": counts[id]})
		for iid in db.cards[id].get("items", []):
			var it = db.items.get(iid, {})
			items.append({"item": iid, "name": str(it.get("name", iid)), "text": str(it.get("text", "")), "rarity": str(it.get("rarity", "common")),
				"art": ArtFolder.find("items", iid), "card": id, "copies": counts[id]})
	var powers = []
	var seen = {}
	var owned = Array(state.get("powers", [])) + Array(state.get("relics", []))
	for id in owned:
		if seen.has(id):
			continue
		seen[id] = true
		var p = db.ability_source(id)
		if p == null:
			continue
		var relic = db.relics.has(id)
		powers.append({"id": id, "name": str(p.get("name", id)), "text": str(p.get("text", "")), "rarity": str(p.get("rarity", "common")),
			"kind": "relic" if relic else "power", "copies": owned.count(id),
			"art": ArtFolder.find("relics" if relic else "powers", RelicSets.RelicRanks.base_of(id) if relic else id)})
	for up in state.get("ult_ups", []):   # what your Ultimate gained after mid-bosses (src/engine/heroics.gd)
		var g = Heroics.upgrade(str(up))
		if not g.is_empty():
			powers.append({"id": str(up), "name": g["name"], "text": g["text"], "rarity": "epic", "kind": "ultimate upgrade", "copies": 1,
				"art": ArtFolder.find("powers", str(g.get("art", "")))})
	if with_team:   # what your champion does together with each of the others (src/engine/team_ult.gd)
		var lead = db.champions.get(str(state.get("champion_id", "")), {})
		var team = TeamUlt.config(db, lead, state.get("deck", []), state.get("ult_ups", [])) if not lead.is_empty() else {}
		for kind in team.get("partners", {}):
			var a = team["partners"][kind]
			powers.append({"id": "team:" + str(kind), "name": "%s (with %s)" % [a["move"]["name"], a["name"]], "text": a["move"]["text"], "rarity": "legendary",
				"kind": "team ultimate", "copies": 1, "art": db.art_file(a["card"])})
	for pw in RelicSets.bonus_powers(db, state.get("relics", [])):
		var sp = db.powers.get(pw, {})
		powers.append({"id": pw, "name": str(sp.get("name", pw)), "text": str(sp.get("text", "")), "rarity": "legendary", "kind": "set bonus",
			"copies": 1, "art": ArtFolder.find("powers", pw)})
	# Deck Bonds the deck has turned on (src/content/deck_bonds.gd).
	if not state.has("guided"):
		for pw in DeckBonds.bonus_powers(db, state.get("deck", [])):
			var bp = db.ability_source(pw)
			if bp == null:
				continue
			powers.append({"id": pw, "name": str(bp.get("name", pw)), "text": str(bp.get("text", "")), "rarity": str(bp.get("rarity", "common")),
				"kind": "deck bond", "copies": 1, "art": ""})
	var champ_id = str(state.get("champion_id", ""))
	if not db.champions.has(champ_id) and not champs.is_empty():
		champ_id = ""
		for cid in db.champions:
			if str(db.champions[cid].get("card", "")) == champs[0]:
				champ_id = cid
				break
	return {"champions": champs, "champion_id": champ_id, "deck": deck, "powers": powers, "items": items}

# The entries of the powers or items tab that pass these filters (rules in src/content/entry_filter.gd).
static func filter_entries(db, list, f) -> Array:
	return EntryFilter.filter(db, list, f)

static func entry_keyword_counts(db, list) -> Array:
	return EntryFilter.keyword_counts(db, list)

static func tab_title(name, d) -> String:
	match name:
		"champion":
			return "CHAMPION" if d["champions"].size() <= 1 else "CHAMPIONS"
		"deck":
			var n = 0
			for row in d["deck"]:
				n += int(row["copies"])
			return "DECK (%d)" % n
		"powers":
			return "POWERS & RELICS (%d)" % d["powers"].size()
	return "ITEMS (%d)" % d["items"].size()

func open(main_ui, first_tab = "deck"):
	ui = main_ui
	name = "RunViewer"
	data = sections(ui.db, ui.run.state, ui.team_on())
	tab = first_tab if TABS.has(first_tab) else "deck"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# opaque: at 0.97 the map, its chip and zoom buttons ghosted through (UI review 2026-12-11); a deep blue that
	# falls to near black (UI pass 26: the flat black read as an empty screen behind the cards)
	var veil = TextureRect.new()
	veil.name = "RunViewerVeil"
	var g = Gradient.new()
	g.set_color(0, Color(0.055, 0.07, 0.15, 1.0))
	g.set_color(1, Color(0.012, 0.016, 0.04, 1.0))
	var gt = GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 64
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	veil.texture = gt
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16 if UITheme.touch else 24)
	add_child(margin)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var title = ui._add_label(top, "YOUR RUN", 22)
	UITheme.heading(title, 22, UITheme.GOLD, 4, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_b = ui._add_button(top, "CLOSE", close)
	close_b.name = "RunViewerClose"
	UITheme.back(close_b)
	var tabs = HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 6)
	col.add_child(tabs)
	for t in TABS:
		var b = ui._add_button(tabs, tab_title(t, data), show_tab.bind(t))
		b.name = "RunTab_" + t
		tab_buttons[t] = b
	bar_holder = VBoxContainer.new()
	bar_holder.name = "RunViewerFilters"
	col.add_child(bar_holder)
	body = ScrollContainer.new()
	body.name = "RunViewerScroll"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(body)
	show_tab(tab)

func close():
	if ui != null:
		ui.sfx("click")
	closed.emit()
	var layer = get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel") and (ui == null or ui.card_zoom == null):
		get_viewport().set_input_as_handled()
		close()

func show_tab(t):
	tab = t
	for k in tab_buttons:
		UITheme.tab(tab_buttons[k], k == t)
	for c in bar_holder.get_children():
		bar_holder.remove_child(c)
		c.queue_free()
	if t != "champion":
		_filter_bar(t)
	body.scroll_vertical = 0
	fill_tab()

# The open tab's list again (typing in its search box keeps the box and its focus).
func fill_tab():
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	match tab:
		"champion":
			_champion_tab()
		"deck":
			_deck_tab()
		"powers":
			_tiles_tab(data["powers"], "No powers or relics yet.")
		"items":
			_tiles_tab(data["items"], "No items on your cards yet. Item stops and some rewards put them on cards.")

func _filter_bar(t):
	if not bars.has(t):
		var f = CardLibrary.blank() if t == "deck" else {"text": "", "rarities": [], "kinds": [], "keywords": []}
		bars[t] = FilterBar.new(ui, f, func(): show_tab(tab), fill_tab)
		bars[t].name_prefix = "Run" + t.capitalize()
	var bar = bars[t]
	var choices = {}
	if t == "deck":
		var lib = CardLibrary.shared(ui.db)
		var ids = data["deck"].map(func(r): return r["id"])
		var regions = {}
		var kinds = []
		for id in ids:
			regions[lib.region_of(id)] = true
			if not kinds.has(lib.kind_of(id)):
				kinds.append(lib.kind_of(id))
		var rl = regions.keys()
		rl.sort()
		var others = bar.filters.duplicate(true)
		others["keywords"] = []
		choices = {"costs": true, "kinds": CardLibrary.KINDS.filter(func(k): return kinds.has(k)), "regions": rl,
			"rarities": ["common", "rare", "epic", "legendary"], "keywords": func(): return lib.keyword_counts(ids.filter(func(id): return lib.matches(id, others))),
			"placeholder": "Search your deck", "quick": ["costs"], "drawer_h": 200}
	else:
		var list = data[t]
		var rar = []
		var kinds = []
		for e in list:
			if not rar.has(str(e.get("rarity", "common"))):
				rar.append(str(e.get("rarity", "common")))
			var k = "item" if e.has("item") else str(e.get("kind", "power"))
			if not kinds.has(k):
				kinds.append(k)
		var order = ["common", "rare", "epic", "legendary"]
		rar.sort_custom(func(a, b): return order.find(a) < order.find(b))
		choices = {"rarities": rar, "kinds": kinds, "keywords": func(): return entry_keyword_counts(ui.db, list),
			"placeholder": "Search your powers and relics" if t == "powers" else "Search your items", "drawer_h": 200}
	bar.build(bar_holder, choices)

# The entries of a list tab after its filter bar.
func _visible(t, list) -> Array:
	if not bars.has(t):
		return list
	if t == "deck":
		var lib = CardLibrary.shared(ui.db)
		var f = bars[t].filters
		return list.filter(func(r): return lib.matches(r["id"], f))
	return filter_entries(ui.db, list, bars[t].filters)

# tools/filter_shot.gd: type a search and pick a keyword as a player would, and open the drawer.
func filter_shot(text, kw, open_drawer):
	if not bars.has(tab):
		return
	bars[tab].filters["text"] = text
	if kw != "":
		bars[tab].filters["keywords"] = [kw]
	bars[tab].open = open_drawer
	show_tab(tab)

func _flow() -> HFlowContainer:
	var f = HFlowContainer.new()
	f.name = "RunViewerFlow"
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.alignment = FlowContainer.ALIGNMENT_CENTER   # (UI pass 26: the cards hugged the left edge of a wide page)
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	body.add_child(f)
	return f

func _zoom(id):
	ui.open_card_zoom(ui._card_info(id))

func _card(parent, id, card_size) -> Control:
	var w = ui._card_widget(parent, ui._card_info(id), "none", card_size, false, _zoom.bind(id), "")
	w.name = "RunCard"
	w.set_meta("zoom_card", id)
	return w

func _champion_tab():
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var s = ui.run.state
	if data["champions"].is_empty():
		ui._add_label(row, "No champion.", 14, UITheme.DIM)
		return
	var main_card = _card(row, data["champions"][0], CHAMP_CARD * (0.8 if UITheme.touch else 1.0))
	main_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var cid = str(data.get("champion_id", ""))
	var champ = ui.db.champions.get(cid, {})
	var nm = ui._add_label(info, str(champ.get("name", ui.db.cards[data["champions"][0]]["name"])).to_upper(), 20)
	UITheme.heading(nm, 20, UITheme.GOLD_BRIGHT, 3, 700)
	if cid != "" and ui.progression != null:
		ui._add_label(info, "Level %d  -  %d of 6 stars" % [ui.progression.level(cid), ui.progression.stars(cid)], 14, UITheme.GOLD)
	ui._add_label(info, "Nexus %d / %d   Gold %d   Rerolls %d   Revives %d" % [int(s.get("nexus", 0)), int(s.get("max_nexus", 0)),
		int(s.get("gold", 0)), int(s.get("rerolls", 0)), int(s.get("revives", 0))], 14)
	if str(champ.get("description", "")) != "":
		var d = ui._add_label(info, str(champ["description"]), 13, UITheme.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 260
	var hint = ui._add_label(info, ("Tap" if UITheme.touch else "Click") + " a card to see every form and keyword.", 12, UITheme.FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# How the champion grows: each level-up form with what it takes to get there.
	var forms = CardForms.by_level(CardForms.chain(ui.db, data["champions"][0]))
	if forms.size() > 1:
		info.add_child(UITheme.SectionTitle.new("Level-ups"))
		var fr = HFlowContainer.new()
		fr.name = "ChampionForms"
		fr.add_theme_constant_override("h_separation", 10)
		fr.add_theme_constant_override("v_separation", 8)
		info.add_child(fr)
		for i in range(1, forms.size()):
			var fcol = VBoxContainer.new()
			fcol.add_theme_constant_override("separation", 2)
			fr.add_child(fcol)
			UITheme.caption(ui._add_label(fcol, CardForms.label(forms[i]), 11), UITheme.GOLD)
			_card(fcol, forms[i]["id"], SUPPORT_CARD * (0.8 if UITheme.touch else 0.9))
			if str(forms[i]["how"]) != "":
				var how = ui._add_label(fcol, str(forms[i]["how"]), 11, UITheme.DIM)
				how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				how.custom_minimum_size.x = SUPPORT_CARD.x * 0.9
	if data["champions"].size() > 1:
		info.add_child(UITheme.SectionTitle.new("Travelling with you"))
		var others = HFlowContainer.new()
		others.add_theme_constant_override("h_separation", 10)
		info.add_child(others)
		for i in range(1, data["champions"].size()):
			_card(others, data["champions"][i], SUPPORT_CARD * (0.85 if UITheme.touch else 1.0))

func _deck_tab():
	var f = _flow()
	if data["deck"].is_empty():
		ui._add_label(f, "Your deck is empty.", 14, UITheme.DIM)
		return
	var rows = _visible("deck", data["deck"])
	var card_size = deck_card_size(rows.size())
	var cell = card_size + Vector2(0, 22)
	shown = rows.map(func(r): return r["id"])
	if rows.is_empty():
		ui._add_label(f, "No cards in your deck match. Try fewer words or take a filter off.", 14, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_OFF
	for row in rows:
		var id = row["id"]
		var copies = int(row["copies"])
		LazyList.slot(f, cell, func(parent): _deck_cell(parent, id, copies, card_size))

# The deck's cards as big as the page lets them be while they all fit it (UI pass 2026-12-11: a small deck was one
# strip of 150 px cards over an empty page); never smaller than DECK_CARD(_TOUCH), at most 1.5 times it. A deck
# too big for one page keeps the small size and scrolls.
func deck_card_size(count: int) -> Vector2:
	var least = DECK_CARD_TOUCH if UITheme.touch else DECK_CARD
	if count <= 0:
		return least
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 400 else 800.0
	var room = Vector2(ui._content_w() - 40.0, page_h - DECK_PAGE_REST)
	var best = least
	for step in range(0, 11):
		var w = round(least.x * (1.0 + 0.05 * step))
		var size = Vector2(w, round(w * least.y / least.x))
		var per_row = max(1, int(floor((room.x + 12.0) / (size.x + 12.0))))
		var need = ceili(count / float(per_row)) * (size.y + 22.0 + 12.0)
		if need <= room.y:
			best = size
	return best

const DECK_PAGE_REST = 190.0   # the viewer's title, tabs, search and filter row above the cards

func _deck_cell(parent, id, copies, card_size):
	var v = VBoxContainer.new()
	v.name = "DeckCell"
	v.add_theme_constant_override("separation", 2)
	parent.add_child(v)
	_card(v, id, card_size)
	var items = ui.db.cards[id].get("items", [])
	var note = "x%d" % copies
	if not items.is_empty():
		note += "  +%d item%s" % [items.size(), "" if items.size() == 1 else "s"]
	var l = ui._add_label(v, note, 14, UITheme.GOLD_BRIGHT if copies > 1 or not items.is_empty() else UITheme.DIM)
	UITheme.heading(l, 14, UITheme.GOLD_BRIGHT if copies > 1 or not items.is_empty() else UITheme.DIM, 1, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _tiles_tab(list, empty_text):
	var f = _flow()
	if list.is_empty():
		ui._add_label(f, empty_text, 14, UITheme.DIM)
		return
	var picked = _visible(tab, list)
	shown = picked.map(func(e): return str(e.get("item", e.get("id", ""))))
	if picked.is_empty():
		ui._add_label(f, "Nothing here matches. Try fewer words or take a filter off.", 14, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_OFF
	for entry in picked:
		_tile(f, entry)

# A power, relic or item: its picture, name in its rarity's colour, what it is and its whole text. Items also say
# which card carries them, and open that card (with the item on it) in the full card view.
func _tile(parent, e) -> PanelContainer:
	var p = PanelContainer.new()
	p.name = "RunTile"
	p.add_theme_stylebox_override("panel", UITheme.glass())
	p.custom_minimum_size.x = min(TILE_W, max(260.0, ui._content_w() - 60.0))
	# hover or hold it: the cards and keywords it names (ref_peek.gd)
	p.set_meta("ref_source", str(e.get("item", e.get("id", ""))))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(p)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var tex = CardWidget.texture(str(e.get("art", ""))) if str(e.get("art", "")) != "" else null
	if tex != null:
		var icon = TextureRect.new()
		icon.name = "TileIcon"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(icon)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var rarity = str(e.get("rarity", "common"))
	var nm = ui._add_label(v, str(e["name"]) + ("" if int(e.get("copies", 1)) < 2 or e.has("item") else "  x%d" % int(e["copies"])), 15)
	UITheme.heading(nm, 15, RARITY_COLOURS.get(rarity, UITheme.TEXT), 1, 700)
	var what = ("%s item" % rarity.capitalize()) if e.has("item") else ("%s %s" % [rarity.capitalize(), e.get("kind", "power")])
	UITheme.caption(ui._add_label(v, what, 11), UITheme.DIM)
	var t = ui._add_label(v, str(e.get("text", "")), 13)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 160
	if e.has("item"):
		var card = ui.db.cards.get(e["card"], {})
		var on = ui._add_button(v, "On %s%s" % [card.get("name", e["card"]), "" if int(e["copies"]) < 2 else " (x%d)" % int(e["copies"])], _zoom.bind(e["card"]))
		on.name = "ItemCard"
		on.flat = true
		on.alignment = HORIZONTAL_ALIGNMENT_LEFT
		on.add_theme_color_override("font_color", UITheme.GOLD)
		on.set_meta("zoom_card", e["card"])
	return p
