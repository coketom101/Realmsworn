extends RefCounted
# Treasures on screen (Thomas, 2026-12-07; rules in src/progression/treasure_levels.gd and Progression "Treasure
# Vault"): the champion's treasure slot on the relic tab (champion page and adventure setup), its picture picker with
# region/set and playstyle filters, and the Treasure Vault screen (Collection > TREASURES) where treasures level up.
const UITheme = preload("res://src/ui/ui_theme.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const CardDB = preload("res://src/engine/card_db.gd")

var ui
var menus
var picking = ""          # champion whose treasure picker is open ("" = closed)
var picker_panel = null   # the open picker (scrolled into view when it opens)
var region_filter = ""    # "" = every region and set
var style_filter = ""     # "" = every playstyle
var vault_owned_only = false
const VAULT_TILE_W = 196.0     # the Vault's treasure tiles (widened to fill each row)
const VAULT_GAP = 12.0
const VAULT_SCROLL_BAR = 20.0
const VAULT_CARD_MAX = 176.0
const VAULT_TILE_EXTRA = 112.0   # pips, region line and button under the card (the card shows the name)
const VAULT_TILE_EXTRA_PHONE = 142.0

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func db():
	return ui.db

func prog():
	return ui.progression

# ---------- data ----------
# Every treasure (loot card) loaded, sorted by region then name. Built once per loaded content (the game has
# thousands of cards, and 2.4 rebuilt this list inside sort comparisons, which froze the Treasure Vault).
var _all = []
var _order = {}          # treasure id -> its place in _all
var _cache_key = ""
var rebuilds = 0         # how often the list was built (tests check screens reuse it)

func all_treasures() -> Array:
	# Content reloads make a new CardDB, so the db's identity is the key (derived cards added later are not treasures).
	var key = str(db().get_instance_id())
	if key == _cache_key:
		return _all
	rebuilds += 1
	var keyed = []
	for id in db().cards:
		var c = db().cards[id]
		if not c.get("loot", false):
			continue
		var sid = str(id)
		if sid.contains(CardDB.ITEM_SEP) or sid.contains(CardDB.MOD_SEP) or sid.contains(TreasureLevels.SEP) or sid.begins_with(CardDB.KNOT_PREFIX):
			continue
		keyed.append([region_of(id), str(c.get("name", "")), id])
	keyed.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	_all = keyed.map(func(k): return k[2])
	_order = {}
	for i in _all.size():
		_order[_all[i]] = i
	_cache_key = key
	return _all

# Place in the region/name order, for sorting shown lists.
func order_of(id) -> int:
	all_treasures()
	return int(_order.get(id, 1 << 30))

func region_of(id) -> String:
	return CardLibrary.clean_region(str(db().cards.get(id, {}).get("region", "")))

func style_of(id) -> String:
	return str(db().cards.get(id, {}).get("treasure_style", ""))

func style_name(st) -> String:
	return TreasureLevels.STYLES.get(st, {}).get("name", "Any style") if st != "" else "Any style"

# Playstyles that fit the champion (its synergy buckets).
func fits(champ, id) -> bool:
	var buckets = db().champions.get(champ, {}).get("synergies", [])
	for b in TreasureLevels.STYLES.get(style_of(id), {}).get("buckets", []):
		if buckets.has(b):
			return true
	return false

# The treasures shown under the current filters (`owned_only` for the picker).
func filtered(owned_only) -> Array:
	return all_treasures().filter(func(id):
		if owned_only and not prog().owns_treasure(id):
			return false
		if region_filter != "" and region_of(id) != region_filter:
			return false
		if style_filter != "" and style_of(id) != style_filter:
			return false
		return true)

func regions() -> Array:
	var out = []
	for id in all_treasures():
		var r = region_of(id)
		if not out.has(r):
			out.append(r)
	out.sort()
	return out

# ---------- the slot on the relic tab ----------
func slot_section(body, champ):
	var panel = PanelContainer.new()
	panel.name = "TreasureSlot"
	panel.add_theme_stylebox_override("panel", UITheme.glass(picking == champ, 8))
	body.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	UITheme.caption(ui._add_label(v, "TREASURE", 12))
	var tip = ui._add_label(v, "Carry one treasure into each adventure. It is in your deck in every battle, you draw it by Round 3 at the latest, and it can't be removed.", 12, UITheme.DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var chosen = prog().chosen_treasure(champ)
	if chosen != "":
		_face(v, chosen, champ)
	elif prog().treasury().is_empty():
		ui._add_label(v, "No treasures yet. Beat a boss and pick one of its treasures to keep for good.", 13, UITheme.FAINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		ui._add_label(v, "No treasure chosen.", 13, UITheme.FAINT)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	if not prog().treasury().is_empty():
		var b = ui._add_button(row, "Close" if picking == champ else ("Change" if chosen != "" else "Choose treasure"), toggle_picker.bind(champ))
		b.name = "ChooseTreasure"
		if chosen == "" and picking != champ:
			UITheme.pick(b)
	if chosen != "":
		var rm = ui._add_button(row, "Remove", choose.bind(champ, ""))
		rm.name = "RemoveTreasure"
		_upgrade_button(row, chosen, champ)
	if picking == champ:
		picker(body, champ)

# A treasure's card face with its level and text beside it.
func _face(parent, id, champ):
	var row = HBoxContainer.new()
	row.name = "TreasureFace"
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var shown = prog().levelled_treasure(id)
	var w = ui.CardWidget.new()
	w.custom_minimum_size = Vector2(120, 168)
	w.setup(ui._card_info(shown))
	w.set_meta("zoom_card", shown)
	w.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(w)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var n = ui._add_label(col, str(db().cards[id]["name"]).to_upper(), 16)
	n.name = "TreasureName"
	UITheme.heading(n, 16, UITheme.GOLD_BRIGHT, 1, 700)
	var lv = prog().treasure_level(id)
	var sub = "Level %d of %d  -  %s  -  %s" % [lv, prog().max_treasure_level(), region_of(id) if region_of(id) != "" else "Any region", style_name(style_of(id))]
	ui._add_label(col, sub, 12, UITheme.GOLD if lv >= 5 else UITheme.DIM).name = "TreasureLevel"
	if champ != "" and fits(champ, id):
		ui._add_label(col, "FITS YOUR CHAMPION", 10, UITheme.GOLD)
	var t = ui._add_label(col, str(db().cards[shown].get("text", "")), 13, UITheme.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _upgrade_button(row, id, champ) -> Variant:
	var lv = prog().treasure_level(id)
	if lv >= prog().max_treasure_level():
		ui._add_label(row, "Max level", 12, UITheme.GOLD_DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return null
	var cost = prog().treasure_upgrade_cost(id)
	var why = prog().why_cannot_upgrade_treasure(id)
	var b = ui._add_button(row, "Level up to %d" % (lv + 1), upgrade.bind(id, champ))
	b.name = "UpgradeTreasure_" + str(id).replace(":", "_")
	b.disabled = why != ""
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var next = TreasureLevels.level_id(id, lv + 1)
	var next_text = str(db().cards[next].get("text", "")) if db().materialize(next) else ""
	b.tooltip_text = "Costs %s.%s%s" % [_cost_text(cost), ("\nNext: " + next_text) if next_text != "" else "", ("\n" + why) if why != "" else ""]
	return b

func _cost_text(cost) -> String:
	var bits = []
	for k in cost:
		bits.append("%d %s" % [int(cost[k]), menus.CURRENCY_NAMES.get(k, k).to_lower()])
	return ", ".join(PackedStringArray(bits))

# ---------- the picker ----------
func picker(body, champ):
	var panel = PanelContainer.new()
	panel.name = "TreasurePicker"
	picker_panel = panel
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), UITheme.GOLD_DIM, Color(0, 0, 0, 0.5), 1, 10, 8))
	body.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var list = filtered(true)
	# Treasures that fit the champion come first.
	list.sort_custom(func(a, b):
		var fa = fits(champ, a)
		var fb = fits(champ, b)
		if fa != fb:
			return fa
		return order_of(a) < order_of(b))
	v.add_child(UITheme.SectionTitle.new("Choose a treasure", "%d owned" % prog().treasury().size()))
	_filters(v, func(): menus.refresh_champion(champ))
	if list.is_empty():
		ui._add_label(v, "No owned treasure matches these filters.", 13, UITheme.DIM)
		return
	var flow = HFlowContainer.new()
	flow.name = "TreasureChoices"
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	v.add_child(flow)
	var current = prog().chosen_treasure(champ)
	for id in list:
		LazyList.slot(flow, Vector2(132, 214), _tile.bind(id, champ, current))

func _tile(parent, id, champ, current):
	var shown = prog().levelled_treasure(id)
	var b = Button.new()
	b.name = "TreasureChoice_" + str(id).replace(":", "_")
	b.custom_minimum_size = Vector2(132, 214)
	b.tooltip_text = "%s\n%s" % [db().cards[shown]["name"], db().cards[shown].get("text", "")]
	b.set_meta("zoom_card", shown)
	parent.add_child(b)
	menus._style_tile(b, UITheme.GOLD if fits(champ, id) else UITheme.GOLD_DIM, id == current)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 5)
	b.add_child(v)
	var w = ui.CardWidget.new()
	w.custom_minimum_size = Vector2(120, 168)
	w.setup(ui._card_info(shown))
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(w)
	var lv = prog().treasure_level(id)
	var cap = ("LV %d" % lv) + ("  -  FITS" if fits(champ, id) else "") + ("  -  CHOSEN" if id == current else "")
	var l = ui._add_label(v, cap, 10, UITheme.GOLD if lv >= 5 or id == current else UITheme.DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(choose.bind(champ, id))

func _filters(parent, redraw: Callable) -> HFlowContainer:
	var row = HFlowContainer.new()
	row.name = "TreasureFilters"
	row.add_theme_constant_override("h_separation", 10)
	parent.add_child(row)
	var reg = OptionButton.new()
	reg.name = "TreasureRegionFilter"
	reg.add_item("Every region and set")
	var names = regions()
	for r in names:
		reg.add_item(r if r != "" else "No region")
	reg.selected = names.find(region_filter) + 1 if region_filter != "" else 0
	reg.item_selected.connect(func(i):
		region_filter = "" if i == 0 else names[i - 1]
		redraw.call())
	row.add_child(reg)
	var sty = OptionButton.new()
	sty.name = "TreasureStyleFilter"
	sty.add_item("Every playstyle")
	for st in TreasureLevels.STYLE_ORDER:
		sty.add_item(TreasureLevels.STYLES[st]["name"])
	sty.selected = TreasureLevels.STYLE_ORDER.find(style_filter) + 1 if style_filter != "" else 0
	sty.item_selected.connect(func(i):
		style_filter = "" if i == 0 else TreasureLevels.STYLE_ORDER[i - 1]
		redraw.call())
	row.add_child(sty)
	return row

# ---------- actions ----------
func toggle_picker(champ):
	picking = "" if picking == champ else champ
	menus.refresh_champion(champ)
	if picking != "" and is_instance_valid(picker_panel):
		menus._scroll_to(menus.detail_scroll, picker_panel)

func choose(champ, id):
	if prog().choose_treasure(champ, id):
		ui.sfx("equip" if id != "" else "click")
		if id != "":
			MenuFx.treasure(ui, ["TreasureFace", "TreasureSlot"])
		picking = ""
		ui.message = ""
		ui.saves.save(ui.PROFILE, ui.profile)
	menus.refresh_champion(champ)

# Raises a treasure one level (champ "" = from the Vault screen).
func upgrade(id, champ = ""):
	var why = prog().why_cannot_upgrade_treasure(id)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	elif prog().upgrade_treasure(id):
		ui.sfx("fanfare")
		ui.message = "%s is now level %d." % [db().cards[id]["name"], prog().treasure_level(id)]
		MenuFx.treasure(ui, ["Treasure_" + str(id).replace(":", "_"), "TreasureFace", "UpgradeTreasure_" + str(id).replace(":", "_")], prog().treasure_level(id))
		ui.saves.save(ui.PROFILE, ui.profile)
	if champ != "":
		menus.refresh_champion(champ)
	else:
		show_vault()

# ---------- the Treasure Vault screen (Collection > TREASURES) ----------
func show_vault():
	ui.screen = "treasures"
	var page = menus.hub_page("Collection", "collection", "treasures")
	ui.message = ""
	var scroll = ScrollContainer.new()
	scroll.name = "TreasureScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	var owned = prog().treasury().size()
	var all = all_treasures().size()
	var head = PanelContainer.new()
	head.name = "TreasureHead"
	box.add_child(head)
	var rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	head.add_child(rows)
	var intro = ui._add_label(rows, "Legendary cards you win from bosses and keep for good. Carry one into each adventure (a champion's Relics tab) and level them up to 10.", 14, UITheme.DIM)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.tooltip_text = "Levels give stats and bigger numbers. A treasure costs less at levels 5 and 10, and at level 10 playing one puts a copy of it in your hand."
	intro.mouse_filter = Control.MOUSE_FILTER_PASS
	var line = _filters(rows, show_vault)
	line.add_theme_constant_override("v_separation", 8)
	var won = RowParts.gauge(owned, all, "%d / %d" % [owned, all], Vector2(170, 26))
	won.tooltip_text = "Treasures won"
	line.add_child(won)
	line.move_child(won, 0)
	var only = CheckButton.new()
	only.name = "TreasureOwnedOnly"
	only.text = "Owned only"
	only.button_pressed = vault_owned_only
	only.toggled.connect(func(on):
		vault_owned_only = on
		show_vault())
	line.add_child(only)
	var list = filtered(vault_owned_only)
	list.sort_custom(func(a, b):
		var oa = prog().owns_treasure(a)
		var ob = prog().owns_treasure(b)
		if oa != ob:
			return oa
		return order_of(a) < order_of(b))
	if list.is_empty():
		ui._add_label(box, "No treasure matches these filters.", 13, UITheme.FAINT)
		return
	# a grid of treasure tiles that fills each row (UI pass 52: was one thin row per treasure, the middle empty)
	var cell = vault_cell(menus.page_w() - VAULT_SCROLL_BAR, UITheme.phone_pages)
	var builds = []
	for id in list:
		builds.append(_vault_tile.bind(id, cell))
	LazyList.grid(box, cell, builds, Vector2(VAULT_GAP, VAULT_GAP))

# One tile's size for a list this wide: as many VAULT_TILE_W columns as fit, widened to fill the row.
static func vault_cell(room: float, phone := false) -> Vector2:
	var n = max(1, int(floor((room + VAULT_GAP) / (VAULT_TILE_W + VAULT_GAP))))
	var w = max(VAULT_TILE_W, floor((room - VAULT_GAP * (n - 1)) / n))
	var card_w = min(w - 24.0, VAULT_CARD_MAX)
	return Vector2(w, card_w * 1.4 + (VAULT_TILE_EXTRA_PHONE if phone else VAULT_TILE_EXTRA))

func _vault_tile(parent, id, cell: Vector2):
	var have = prog().owns_treasure(id)
	var shown = prog().levelled_treasure(id) if have else id
	var lv = prog().treasure_level(id) if have else 0
	var top = prog().max_treasure_level()
	var p = PanelContainer.new()
	p.name = "Treasure_" + str(id).replace(":", "_")
	p.set_meta("zoom_card", shown)
	p.tooltip_text = str(db().cards[shown].get("text", ""))
	p.custom_minimum_size = cell
	var sb = UITheme.glass(have and lv >= 5, 10)
	if not have:
		sb.bg_color = Color(0.03, 0.04, 0.10, 0.7)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	p.add_child(col)
	var card_w = min(cell.x - 24.0, VAULT_CARD_MAX)
	var w = ui.CardWidget.new()
	w.custom_minimum_size = Vector2(card_w, card_w * 1.4)
	w.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w.setup(ui._card_info(shown))
	w.set_meta("zoom_card", shown)
	if not have:
		w.modulate = Color(0.45, 0.45, 0.5, 0.8)
	col.add_child(w)
	var pips = LevelPips.new()
	pips.name = "TreasurePips"
	pips.level = lv
	pips.top = top
	pips.custom_minimum_size = Vector2(0, 12)
	pips.tooltip_text = ("Level %d of %d" % [lv, top]) if have else "Not won yet"
	col.add_child(pips)
	var where = "%s - %s" % [region_of(id) if region_of(id) != "" else "Any region", style_name(style_of(id))]
	var wl = ui._add_label(col, where, 11 if not UITheme.phone_pages else 10, UITheme.DIM)
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wl.autowrap_mode = TextServer.AUTOWRAP_OFF
	wl.clip_text = true
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	if have:
		var b = _upgrade_button(col, id, "")
		if b != null:
			b.size_flags_horizontal = Control.SIZE_FILL
	else:
		var nw = ui._add_label(col, "NOT WON YET", 11)
		UITheme.heading(nw, 11, UITheme.FAINT, 2, 700)
		nw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Ten small diamonds for a treasure's level, lit up to it (gold, bright from level 5).
class LevelPips extends Control:
	var level = 0
	var top = 10
	func _draw():
		var Theme_ = preload("res://src/ui/ui_theme.gd")
		var n = max(1, int(top))
		var step = min(16.0, size.x / n)
		var r = min(size.y / 2.0, step * 0.36)
		var x0 = (size.x - step * n) / 2.0 + step / 2.0
		var y = size.y / 2.0
		for i in range(n):
			var c = Vector2(x0 + i * step, y)
			var pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			if i < level:
				draw_colored_polygon(pts, Theme_.GOLD_BRIGHT if level >= 5 else Theme_.GOLD)
			else:
				pts.append(pts[0])
				draw_polyline(pts, Theme_.BOX_RIM, 1.2, true)
