extends RefCounted
# In-game content studio: list, search and filter content; edit it with forms and a visual
# TRIGGER -> CONDITIONS -> EFFECTS -> RESTRICTIONS rule builder; preview, validate, undo/redo,
# duplicate, save, playtest, import and export. All changes go through StudioModel.
const LazyList = preload("res://src/ui/lazy_list.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const RelicRanksScript = preload("res://src/progression/relic_ranks.gd")
const ProgressionScript = preload("res://src/progression/progression.gd")
const VaultScript = preload("res://src/progression/vault.gd")
const RunExtrasScript = preload("res://src/adventure/run_extras.gd")
const StudioModel = preload("res://src/studio/studio_model.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const Describe = preload("res://src/content/describe.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardView = preload("res://src/ui/card_view.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const KIND_LABELS = {"cards": "Cards", "items": "Items", "powers": "Powers", "relics": "Relics", "decks": "Decks", "encounters": "Battles", "champions": "Champions",
	"constellations": "Stars", "adventures": "Maps", "economy": "Rewards", "quests": "Quests", "curses": "Curses", "duos": "Duos", "keywords": "Keywords"}
const GraphCanvas = preload("res://src/ui/graph_canvas.gd")
const AdventureStructure = preload("res://src/adventure/adventure_structure.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const StudioChampion = preload("res://src/ui/studio_champion.gd")
const RuleFit = preload("res://src/studio/rule_fit.gd")
const KeywordFx = preload("res://src/ui/keyword_fx.gd")
const StudioOverview = preload("res://src/ui/studio_overview.gd")
const Medal = preload("res://src/ui/stop_medal.gd")
const STAR_GLYPHS = {"star": "star", "bonus": "bonus", "regional": "power", "custom": "relic"}
const MAP_GLYPHS = {"encounter": "battle", "elite": "elite", "boss": "boss", "shop": "shop", "healer": "healer", "card": "card",
	"power": "power", "relic": "relic", "gold": "gold", "event": "event", "item": "item", "champion": "champion",
	"upgrade": "upgrade", "removal": "removal", "treasure": "treasure", "trader": "shop"}
const CURRENCY_LABELS = {"fragments": "Fragments", "wild_fragments": "Wild fragments", "star_crystals": "Star crystals",
	"nova_crystals": "Nova crystals", "gemstones": "Gemstones", "stardust": "Stardust", "pet_treats": "Pet Treats"}
const MAX_UI_DEPTH = 3

var ui
var model
var kind = "cards"
var selected = ""
var working = {}
var search_text = ""
var cost_filter = -1
var filter = ""
var note = ""
var io_path = "user://exports/my_content.json"
var pack_name = "My Content Pack"
var graph_node = ""     # selected star or stop in the graph editors
var link_mode = false
var canvas = null       # the graph editor on screen (tests drive it)
var champ = null        # the champion workshop page (src/ui/studio_champion.gd)
var return_to = []      # [kind, id] to go back to after opening a champion's part in its own editor
var id_moves = {}       # id -> id for renames that moved an entry (both ways), so undo/redo keep it selected
var overview = null     # the CONTENT tab (src/ui/studio_overview.gd), kind "overview"
var fit_hint = {}       # after a trigger change: {"key": the ability as JSON, "notes": [...]} (RuleFit)

func _init(main_ui):
	ui = main_ui
	model = StudioModel.new(ui.db, ui.packs_root)
	champ = StudioChampion.new(self)

func db():
	return ui.db

# Lets generated rules text name your unsaved cards, items and keywords instead of showing their ids.
func _share_names():
	var names = {}
	for k in ["cards", "items", "keywords"]:
		names[k] = {}
		for id in model.pack.get(k, {}):
			names[k][id] = str(model.pack[k][id].get("name", id))
	Describe.extra_names = names

# ---------- screen ----------
func show():
	ui.screen = "studio"
	_names_cache = {}
	_resync()   # a reload (playtest, save) can take away the entry that was open, e.g. a bundled pack card
	_share_names()
	ui._clear_screen()
	var page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	ui.screen_root.add_child(page)
	_toolbar(page)
	var tabs = HFlowContainer.new()   # wraps instead of pushing the page wider than the window
	tabs.add_theme_constant_override("h_separation", 2)
	page.add_child(tabs)
	_tab(tabs, "Content", "overview")
	for k in StudioModel.KINDS:
		_tab(tabs, KIND_LABELS[k], k)
	if kind == "overview":   # astralab's workshop home: panels of everything, a detail panel on the right
		var rule = ColorRect.new()
		rule.color = Color(UITheme.GOLD, 0.25)
		rule.custom_minimum_size.y = 1
		page.add_child(rule)
		if note != "":
			ui._add_label(page, note, 13, UITheme.GOLD)
		if overview == null:
			overview = StudioOverview.new(self)
		overview.build(page)
		ui.render_count += 1
		return
	# Export/import sit on their own row so the tabs never push the page wider than the window.
	var io = HFlowContainer.new()   # wraps on narrow windows instead of widening the page
	io.alignment = FlowContainer.ALIGNMENT_END
	io.add_theme_constant_override("h_separation", 6)
	io.add_theme_constant_override("v_separation", 4)
	page.add_child(io)
	UITheme.caption(ui._add_label(io, "PACK FILE", 11))
	var path = LineEdit.new()
	path.text = io_path
	path.custom_minimum_size.x = 260
	path.tooltip_text = "File used by Export and Import"
	path.text_changed.connect(func(t): io_path = t)
	io.add_child(path)
	_bar(io, "Export", on_export).tooltip_text = "Write your whole pack to the file on the left"
	_bar(io, "Import", on_import).tooltip_text = "Add entries from a pack file (they are validated first)"
	UITheme.caption(ui._add_label(io, "PACK NAME", 11))
	var pname = LineEdit.new()
	pname.text = pack_name
	pname.custom_minimum_size.x = 160
	pname.tooltip_text = "The name your content pack gets on the Packs screen"
	pname.text_changed.connect(func(t): pack_name = t)
	pname.text_submitted.connect(func(t): pack_name = t)
	io.add_child(pname)
	var as_pack = _bar(io, "Export as pack", on_export_pack)
	as_pack.custom_minimum_size.x = 140
	as_pack.tooltip_text = "Write everything you made as a content pack of its own (with its pictures) that the Packs screen installs"
	var line = ColorRect.new()
	line.color = Color(UITheme.GOLD, 0.25)
	line.custom_minimum_size.y = 1
	page.add_child(line)
	if note != "":
		ui._add_label(page, note, 13, UITheme.GOLD)
	var cols = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	page.add_child(cols)
	_list_panel(cols)
	_editor_panel(cols)
	_preview_panel(cols)
	ui.render_count += 1

# A studio tab: astralab's underlined tab with closer spacing, so all fifteen fit one row on a 16:9 screen.
const TAB_PAD = 9
func _tab(tabs, text, k):
	var b = UITheme.tab(_btn(tabs, text, select_kind.bind(k)), k == kind)
	b.name = "Tab_" + k
	b.custom_minimum_size = Vector2(0, 38)
	for state in ["normal", "pressed", "disabled", "focus", "hover", "hover_pressed"]:
		var sb = b.get_theme_stylebox(state).duplicate()
		sb.content_margin_left = TAB_PAD
		sb.content_margin_right = TAB_PAD
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_font_size_override("font_size", UITheme.fs(14))
	return b

func _bar(parent, text, callback):
	var b = _btn(parent, text, callback)
	var f = UITheme.ui_font(600, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(84, 32)
	return b

func _toolbar(page):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	UITheme.back(_btn(row, "Back", on_back)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not return_to.is_empty() and model.get_entry(return_to[0], return_to[1]) != null:
		var back_name = str(model.get_entry(return_to[0], return_to[1]).get("name", return_to[1]))
		_bar(row, "Back to " + back_name, go_back).custom_minimum_size.x = 160
	var title = ui._add_label(row, "STUDIO", 30)
	UITheme.heading(title, 34, UITheme.GOLD, 6, 700)
	var status = ui._add_label(row, "UNSAVED CHANGES" if model.dirty else "SAVED", 11)
	UITheme.heading(status, 11, UITheme.GOLD_BRIGHT if model.dirty else UITheme.FAINT, 3, 700)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar(row, "Undo", on_undo).disabled = model.undo_stack.is_empty()
	_bar(row, "Redo", on_redo).disabled = model.redo_stack.is_empty()
	UITheme.primary(_bar(row, "Save pack", on_save)).custom_minimum_size.x = 110
	_bar(row, "Playtest", on_playtest).disabled = not _can_playtest()

func _list_panel(cols):
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = 260 if not UITheme.touch else 330   # (a phone's bigger chips on one row each: more of the list shows)
	cols.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var search = LineEdit.new()
	search.placeholder_text = "Search"
	search.text = search_text
	search.text_submitted.connect(func(t): search_text = t; show())
	v.add_child(search)
	if kind == "cards":
		UITheme.caption(ui._add_label(v, "COST", 12))
		var costs = HFlowContainer.new()
		costs.add_theme_constant_override("h_separation", 4)
		costs.add_theme_constant_override("v_separation", 4)
		v.add_child(costs)
		for c in range(8):
			var b = _btn(costs, str(c) if c < 7 else "7+", func(): cost_filter = -1 if cost_filter == c else c; show())
			UITheme.chip(b, cost_filter == c)
			b.custom_minimum_size.x = 26
	if kind in ["cards", "powers", "relics"]:
		UITheme.caption(ui._add_label(v, "TYPE" if kind == "cards" else "RARITY", 12))
		var types = HFlowContainer.new()
		types.add_theme_constant_override("h_separation", 4)
		types.add_theme_constant_override("v_separation", 4)
		v.add_child(types)
		for t in (Vocab.CARD_TYPES if kind == "cards" else Vocab.RARITIES):
			UITheme.chip(_btn(types, t.capitalize(), func(): filter = "" if filter == t else t; show()), filter == t)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var add = AddTile.new()
	add.pressed.connect(on_new)
	add.tooltip_text = "Make a new entry from a template"
	row.add_child(add)
	var side = VBoxContainer.new() if not UITheme.touch else HBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	if UITheme.touch:
		add.custom_minimum_size = Vector2(56, 44)
	var dup = _bar(side, "Duplicate", on_duplicate)
	dup.disabled = selected == ""
	dup.tooltip_text = "Copy the selected entry into your pack (works for base content too)"
	var del = _bar(side, "Delete", on_delete)
	del.disabled = not model.is_custom(kind, selected)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	var rows = []
	for id in model.search(kind, search_text, filter):
		var e = model.get_entry(kind, id)
		if kind == "cards" and cost_filter >= 0 and (int(e.get("cost", 0)) != cost_filter if cost_filter < 7 else int(e.get("cost", 0)) < 7):
			continue
		rows.append(_entry_row.bind(id, e))
	# Rows build as they scroll into view (LazyList.grid, one column of full-width rows): the card list alone has
	# thousands of entries.
	LazyList.grid(list, Vector2(0, 28), rows, Vector2(0, 2), true)

# One entry of the list on the left.
func _entry_row(slot, id, e):
	var custom = model.is_custom(kind, id)
	var b = _btn(slot, "%s%s" % [e.get("name", id), "" if custom else "   base"], select_entry.bind(id))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size = Vector2(0, 28)
	b.clip_text = true
	# a name longer than the row ends in "..." and the whole name shows when the pointer or a held finger rests on it
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = b.text
	if _row_boxes.is_empty():
		_row_boxes = [UITheme.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4), UITheme.box(Color(UITheme.GOLD, 0.12), UITheme.GOLD, 1, 4),
			UITheme.box(Color("#14205a"), Color(0, 0, 0, 0), 0, 4)]
	b.add_theme_stylebox_override("normal", _row_boxes[1] if id == selected else _row_boxes[0])
	b.add_theme_stylebox_override("hover", _row_boxes[2])
	b.add_theme_color_override("font_color", Color("#f3d48a") if custom else Color("#c8cde6"))

var _row_boxes = []   # the list rows' shared style boxes: plain, selected, hover

# Dashed "+" tile for creating a new entry.
class AddTile extends Button:
	func _init():
		custom_minimum_size = Vector2(70, 70)
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw():
		var col = Color("#e2b85a") if is_hovered() else Color(0.72, 0.58, 0.30, 0.8)
		var r = Rect2(Vector2(2, 2), size - Vector2(4, 4))
		for edge in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end],
				[r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			draw_dashed_line(edge[0], edge[1], col, 1.2, 4.0)
		var c = size / 2
		draw_arc(c, 13, 0, TAU, 32, col, 1.5, true)
		draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), col, 1.8)
		draw_line(c + Vector2(0, -6), c + Vector2(0, 6), col, 1.8)

func _editor_panel(cols):
	var scroll = ScrollContainer.new()
	scroll.name = "EditorScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Sideways too when a row is wider than the room (a long field on a narrow window): with sideways scrolling
	# off, the widest row decided the whole screen's width and pushed its right-hand side off the window.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if selected == "":
		scroll.free()
		_nothing_open(cols)
		return
	var panel = PanelContainer.new()   # the form on a plate of its own, as the list and the preview beside it
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(panel)
	panel.add_child(scroll)
	var form = VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 6)
	scroll.add_child(form)
	if kind == "champions":
		if model.is_custom(kind, selected):
			champ.form(form)
		else:
			champ.base_form(form)
		return
	if not model.is_custom(kind, selected):
		ui._add_label(form, "This is base content (read-only). Press Duplicate to make an editable copy in your pack.", 14, UITheme.GOLD)
		ui._add_label(form, JSON.stringify(model.get_entry(kind, selected), "  "), 12, UITheme.DIM)
		return
	match kind:
		"cards":
			_card_form(form)
		"items":
			_item_form(form)
		"powers", "relics":
			_power_form(form)
		"decks":
			_deck_form(form)
		"encounters":
			_encounter_form(form)
		"champions":
			_champion_form(form)
		"constellations":
			_constellation_form(form)
		"adventures":
			_adventure_form(form)
		"economy":
			_economy_form(form)
		"quests":
			_quest_form(form)
		"curses":
			_curse_form(form)
		"duos":
			_duo_form(form)
		"keywords":
			_keyword_form(form)

const ONE_OF = {"cards": "card", "items": "item", "powers": "power", "relics": "relic", "decks": "deck", "encounters": "battle", "champions": "champion",
	"constellations": "star map", "adventures": "adventure", "economy": "reward profile", "quests": "quest", "curses": "curse", "duos": "duo", "keywords": "keyword"}

# Nothing is open yet: what to do, and the one button that starts something new.
func _nothing_open(cols):
	var panel = PanelContainer.new()
	panel.name = "NothingOpen"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(panel)
	var centre = CenterContainer.new()
	panel.add_child(centre)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	centre.add_child(v)
	var pic = Medal.Sign.new()
	pic.kind = SIGNS.get(kind, "star")
	pic.custom_minimum_size = Vector2(104, 104)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var one = str(ONE_OF.get(kind, "entry"))
	var words = [["MAKE YOUR OWN " + one.to_upper(), 24, UITheme.GOLD_BRIGHT], ["Start from an empty one, or pick one of the game's own on the left and press Duplicate: the copy is yours to change.", 14, UITheme.DIM]]
	for w in words:
		var l = ui._add_label(v, w[0], w[1], w[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 420
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if w[1] == 24:
			UITheme.heading(l, 24, UITheme.GOLD_BRIGHT, 2, 700).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b = UITheme.pick(ui._add_button(v, "New " + one, on_new))
	b.name = "NewEntry"
	b.custom_minimum_size = Vector2(220, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

const SIGNS = {"cards": "card", "items": "item", "powers": "power", "relics": "relic", "decks": "card", "encounters": "battle", "champions": "champion",
	"adventures": "boss", "economy": "gold", "curses": "removal", "duos": "champion", "keywords": "upgrade"}

func _preview_panel(cols):
	if selected == "":
		return
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = 260
	cols.add_child(panel)
	# The preview scrolls inside itself: a champion's card, forms, description and problem list together can be
	# taller than a phone screen, and a column that asks for more pushes the whole page off the bottom (0.50 sweep).
	var scroll = ScrollContainer.new()
	scroll.name = "PreviewScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)
	UITheme.caption(ui._add_label(v, "PREVIEW", 12))
	if kind == "champions":
		champ.preview(v)
		return
	var e = model.get_entry(kind, selected)
	if e == null:
		return   # gone since it was picked (deleted, or a pack entry no longer loaded after a reload)
	if kind == "cards" or kind in ["powers", "relics", "items"]:
		var holder = CenterContainer.new()
		v.add_child(holder)
		var info = _preview_info(e)
		var w = load("res://src/ui/card_widget.gd").new()
		w.custom_minimum_size = Vector2(170, 236)
		w.size = w.custom_minimum_size
		w.setup(info, "none", false)
		holder.add_child(w)
	var generated = Describe.entry_text(db(), e)
	if generated != "":
		ui._add_label(v, "Rules (generated):\n" + generated, 12)
	if kind == "constellations":
		var totals = {}
		for n in e.get("nodes", []):
			for k in n.get("cost", {}):
				totals[k] = int(totals.get(k, 0)) + int(n["cost"][k])
		var parts = []
		for k in totals:
			parts.append("%d %s" % [totals[k], CURRENCY_LABELS.get(k, k).to_lower()])
		ui._add_label(v, "%d nodes\nFull cost: %s" % [e.get("nodes", []).size(), ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "free"], 13)
		var champ = db().champions.get(e.get("champion", ""), model.pack["champions"].get(e.get("champion", ""), {}))
		ui._add_label(v, "Champion: " + str(champ.get("name", e.get("champion", "?"))), 13, UITheme.DIM)
	if kind == "adventures":
		var counts = {}
		for n in e.get("nodes", []):
			counts[n.get("type", "?")] = int(counts.get(n.get("type", "?"), 0)) + 1
		var parts = []
		for t in counts:
			parts.append("%d %s" % [counts[t], t])
		ui._add_label(v, "%d stops: %s\nDifficulty %d" % [e.get("nodes", []).size(), ", ".join(PackedStringArray(parts)), int(e.get("difficulty", 1))], 13)
	if kind == "decks":
		var total = 0
		for id in e.get("cards", {}):
			total += int(e["cards"][id])
		ui._add_label(v, "%d cards" % total, 14)
	var errors = model.validate_entry(kind, e) if model.is_custom(kind, selected) else []
	if errors.is_empty():
		ui._add_label(v, "No problems found.", 13, Color(0.5, 1.0, 0.6))
	else:
		ui._add_label(v, "PROBLEMS", 12, Color(1.0, 0.5, 0.5))
		for err in errors:
			ui._add_label(v, "- " + err.split(": ", true, 1)[-1], 12, Color(1.0, 0.65, 0.65))

func _preview_info(e):
	var info = {"id": e.get("id", ""), "name": e.get("name", ""), "kind": "spell", "type": e.get("type", "power"),
		"text": e.get("text", "") if e.get("text", "") != "" else Describe.entry_text(db(), e)}
	if kind == "cards":
		info["cost"] = e.get("cost", 0)
		info["kind"] = "champion" if e.get("champion", false) else e.get("type", "unit")
		if e.has("art"):
			info["art"] = e["art"]
		var pic = champ.kit.picture_of(e.get("id", ""))
		if pic != "":
			info["art_file"] = pic
		var names = []
		for kw in e.get("keywords", []):
			names.append(str(keyword_entry(kw).get("name", kw)))
		info["keywords"] = names
		if e.get("type", "") in ["unit", "equipment"]:
			info["power"] = e.get("power", 0)
			info["health"] = e.get("health", 0)
		if e.has("countdown"):
			info["countdown"] = e["countdown"]
		if e.get("type", "") == "spell":
			info["subtitle"] = str(e.get("speed", "")).capitalize() + " spell"
		elif e.has("subtypes"):
			info["subtitle"] = CardView.subtype_line(e)
	else:
		info["subtitle"] = str(e.get("rarity", "common")).capitalize() + {"relics": " relic", "items": " item"}.get(kind, " power")
		if kind in ArtFolder.KINDS:
			info["art_file"] = champ.kit.entry_picture(kind, e.get("id", "")) if kind in champ.kit.ENTRY_PICTURE_WIDTH else ArtFolder.find(kind, e.get("id", ""))
	return info

# ---------- actions ----------
func select_kind(k):
	kind = k
	return_to = []
	selected = ""
	graph_node = ""
	link_mode = false
	filter = ""
	cost_filter = -1
	note = ""
	show()

func select_entry(id):
	selected = id
	graph_node = ""
	fit_hint = {}
	working = model.get_entry(kind, id).duplicate(true)
	note = ""
	show()

func on_new():
	if kind == "overview":
		return
	graph_node = ""
	if kind == "champions":
		champ.tab = "overview"   # a new champion starts on its first tab, whatever tab was open before
	selected = champ.kit.create() if kind == "champions" else model.create(kind)
	working = model.get_entry(kind, selected).duplicate(true)
	note = "Created %s." % selected
	show()

func on_duplicate():
	if selected == "" or kind == "overview":
		return
	if kind == "champions":
		var from = selected
		selected = champ.kit.duplicate(selected)
		note = "Copied the whole champion (%d parts) into your pack." % champ.kit.part_count(selected) if selected != "" else "Nothing to copy."
		if selected == "":
			selected = from
	else:
		selected = model.duplicate_entry(kind, selected)
		note = "Copied into your pack as %s." % selected
	working = model.get_entry(kind, selected).duplicate(true)
	show()

func on_delete():
	if kind == "overview":
		return
	if kind == "champions" and model.is_custom(kind, selected):
		var n = champ.kit.delete(selected)
		note = "Deleted %s and %d of its parts (Undo brings them back)." % [selected, n - 1]
		selected = ""
		show()
		return
	if model.delete(kind, selected):
		note = "Deleted %s." % selected
		selected = ""
	show()

func on_undo():
	model.undo()
	_resync()
	show()

func on_redo():
	model.redo()
	_resync()
	show()

func _resync():
	# Undo or redo of a rename that moved the id: follow the entry to its other id.
	if selected != "" and model.get_entry(kind, selected) == null and id_moves.has(selected) and model.get_entry(kind, id_moves[selected]) != null:
		selected = id_moves[selected]
	if selected != "" and model.get_entry(kind, selected) == null:
		selected = ""
	if selected != "":
		working = model.get_entry(kind, selected).duplicate(true)

func on_save():
	var errors = model.validate_all()
	model.save_pack()
	var problems = ui.reload_content()
	_resync()
	note = "Saved. " + ("All content loaded." if problems.is_empty() and errors.is_empty() else
		"%d problem(s): entries with problems are left out of the game until fixed." % max(errors.size(), problems.size()))
	show()

func on_back():
	ui.show_menu()

# Opens one of a champion's parts (a form card, a constellation) in its own editor, with a way back.
func open_part(part_kind, id):
	var back = [kind, selected]
	select_kind(part_kind)
	return_to = back
	if model.get_entry(part_kind, id) != null:
		select_entry(id)

func go_back():
	var back = return_to
	select_kind(back[0])
	if model.get_entry(back[0], back[1]) != null:
		select_entry(back[1])

func _can_playtest():
	if kind == "champions":
		return selected != "" and model.is_custom(kind, selected) and champ.kit.check(selected)["errors"].is_empty()
	var entry = model.get_entry(kind, selected) if selected != "" else null
	return entry != null and kind in ["encounters", "cards", "adventures"] and model.validate_entry(kind, entry).is_empty()

# Encounters start as they are; a card gets a quick test battle with 6 copies in a basic deck.
func on_playtest():
	if not _can_playtest():
		return
	if kind == "champions":
		champ.playtest()
		return
	model.save_pack()
	ui.reload_content()
	if kind == "encounters":
		if ui.db.encounters.has(selected):
			ui.start_game(selected)
		return
	if kind == "adventures":
		playtest_adventure(selected, graph_node)
		return
	var cards = []
	for i in range(6):
		cards.append(selected)
	for filler in ["base:recruit", "base:shieldbearer", "base:troll", "base:spark", "base:scribe", "base:leech", "base:brute", "base:bolt"]:
		for i in range(3):
			cards.append(filler)
	ui.start_config({"name": "Playtest: " + ui.db.cards[selected]["name"], "player": {"cards": cards, "nexus": 20, "powers": []},
		"enemy": {"deck": "base:deck_kael", "nexus": 20, "powers": [], "personality": "midrange"}})

func on_export():
	DirAccess.make_dir_recursive_absolute(io_path.get_base_dir())
	note = "Exported to %s." % io_path if model.export_to(io_path) else "Could not write %s." % io_path
	show()

# Everything in your pack as an installable content pack, written beside the pack file (<pack id>.json).
func on_export_pack():
	var id = StudioModel.pack_id_for(pack_name)
	var path = "%s/%s.json" % [io_path.get_base_dir(), id if id != "" else "pack"]
	var r = model.export_as_pack(path, pack_name)
	note = ("Exported the pack %s to %s. Install it on the Packs screen (main menu, Packs)." % [pack_name, path]) if r["ok"] else r["error"]
	if r["ok"]:
		io_path = path
	show()

func on_import():
	var r = model.import_from(io_path)
	note = "Imported %d, skipped %d existing, %d problem(s)." % [r["added"], r["skipped"], r["errors"].size()]
	if not r["errors"].is_empty():
		note += " First: " + str(r["errors"][0])
	show()

# Writes the edited copy back through the model (one undo step per change) and redraws.
func commit():
	var old = selected
	if kind == "cards":
		_fix_card_shape(working)
	# A new entry's id follows its name while it is still the one made from the old name ("New Unit" -> custom:new_unit).
	if kind != "champions" and model.is_custom(kind, old) and working.get("id", old) == old:
		var before = model.get_entry(kind, old)
		if before != null and str(before.get("name", "")) != str(working.get("name", "")) and model.is_auto_id(old, str(before.get("name", ""))):
			working["id"] = model.free_id(str(working.get("name", "")))
	if kind == "champions" and model.is_custom(kind, old):
		if not champ.commit(old):
			return
		selected = working.get("id", old)
		working = model.get_entry(kind, selected).duplicate(true)   # a rename may have moved its parts' ids
		_note_move(old, selected)
		show()
		return
	elif not model.update(kind, old, working):
		return
	selected = working.get("id", old)
	_note_move(old, selected)
	show()

func _note_move(old, now):
	if old != now and old != "":
		id_moves[old] = now
		id_moves[now] = old

# ---------- generic fields ----------
func _btn(parent, text, callback):
	var b = ui._add_button(parent, text, callback)
	b.custom_minimum_size = Vector2(0, 32)
	return b

func _row(form, label):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	form.add_child(row)
	var l = ui._add_label(row, label, 13, UITheme.DIM)
	l.custom_minimum_size.x = 150
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return row

func _text(form, label, d, key, multiline = false):
	var row = _row(form, label)
	if multiline:
		# Card and rules texts: several lines (a new line shows as a line break on the card).
		var box = TextEdit.new()
		box.text = str(d.get(key, ""))
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		box.scroll_fit_content_height = true
		box.custom_minimum_size.y = 64
		box.focus_exited.connect(func():
			if str(d.get(key, "")) != box.text:
				d[key] = box.text
				commit())
		row.add_child(box)
		return box
	var edit = LineEdit.new()
	edit.text = str(d.get(key, ""))
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var apply = func(t):
		if str(d.get(key, "")) != t:
			d[key] = t
			commit()
	edit.text_submitted.connect(apply)
	edit.focus_exited.connect(func(): apply.call(edit.text))
	row.add_child(edit)
	return edit

func _int(form, label, d, key, lo = 0, hi = 99):
	var row = _row(form, label)
	var spin = SpinBox.new()
	spin.min_value = lo
	spin.max_value = hi
	spin.value = int(d.get(key, lo))
	spin.value_changed.connect(func(v): d[key] = int(v); commit())
	row.add_child(spin)
	return spin

func _enum(form, label, options, d, key, none_label = ""):
	var row = _row(form, label)
	return _option(row, options, d.get(key, ""), func(v):
		if v == "":
			d.erase(key)
		else:
			d[key] = v
		commit(), none_label)

# Pickers of ids show names: "Name  (id)", your own entries first, then by name. Lists of plain words are left as they are.
const NAMED_KINDS = ["cards", "items", "powers", "relics", "decks", "champions", "constellations", "encounters", "adventures", "keywords"]
var _names_cache = {}
func name_of_id(id) -> String:
	if typeof(id) != TYPE_STRING or not id.contains(":"):
		return ""
	if _names_cache.has(id):
		return _names_cache[id]
	var out = ""
	for k in NAMED_KINDS:
		var e = model.pack.get(k, {}).get(id, null)
		if e == null:
			var table = db().get(k)
			if typeof(table) == TYPE_DICTIONARY:
				e = table.get(id, null)
		if e != null:
			out = str(e.get("name", ""))
			break
	_names_cache[id] = out
	return out

func _named_order(options):
	var named = {}
	for o in options:
		var n = name_of_id(o)
		if n != "":
			named[o] = n
	if named.is_empty():
		return [options, named]
	var sorted = options.duplicate()
	sorted.sort_custom(func(a, b):
		var ka = [0 if str(a) == "" else (1 if str(a).begins_with(StudioModel.PACK_ID + ":") else 2), str(named.get(a, a)).to_lower(), str(a)]
		var kb = [0 if str(b) == "" else (1 if str(b).begins_with(StudioModel.PACK_ID + ":") else 2), str(named.get(b, b)).to_lower(), str(b)]
		return ka < kb)
	return [sorted, named]

func _option(parent, options, current, on_pick, none_label = ""):
	var order = _named_order(options)
	options = order[0]
	var named = order[1]
	var pick = OptionButton.new()
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	pick.add_theme_font_size_override("font_size", 14)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.custom_minimum_size.x = 140
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(options.size()):
		var label = str(options[i])
		if label == "" and none_label != "":
			label = none_label
		elif named.has(options[i]):
			label = "%s  (%s)" % [named[options[i]], options[i]]
		pick.add_item(label)
		pick.set_item_metadata(i, options[i])
	var at = options.find(current)
	pick.select(at if at >= 0 else 0)
	pick.item_selected.connect(func(i): on_pick.call(pick.get_item_metadata(i)))
	parent.add_child(pick)
	_add_search(parent, pick, on_pick)
	return pick

# ---------- search in long drop-downs ----------
# A drop-down with more than SEARCH_AT choices gets a "Find" button: a box where typing part of a name (or id)
# narrows the list; Enter or a click picks. search_popup is the open box (tests drive it).
const SEARCH_AT = 20
const SEARCH_SHOWN = 200
var search_popup = null

func _add_search(parent, pick, on_pick):
	if pick.item_count <= SEARCH_AT:
		return
	var find = _btn(parent, "Find", func(): open_search(pick, on_pick))
	find.tooltip_text = "Search this list of %d by name" % pick.item_count

# Indexes of the labels that hold every word of the query (case ignored), in list order.
static func search_matches(labels, query) -> Array:
	var words = str(query).to_lower().split(" ", false)
	var out = []
	for i in range(labels.size()):
		var l = str(labels[i]).to_lower()
		var ok = true
		for w in words:
			if not l.contains(w):
				ok = false
				break
		if ok:
			out.append(i)
	return out

func open_search(pick, on_pick):
	close_search()
	var labels = []
	for i in range(pick.item_count):
		labels.append(pick.get_item_text(i))
	var popup = PopupPanel.new()
	popup.name = "SearchPopup"
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(420, 360)
	popup.add_child(v)
	var box = LineEdit.new()
	box.name = "SearchBox"
	box.placeholder_text = "type part of a name, then Enter"
	v.add_child(box)
	var list = ItemList.new()
	list.name = "SearchList"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	var count = Label.new()
	count.add_theme_font_size_override("font_size", 12)
	v.add_child(count)
	var fill = func(q):
		list.clear()
		var hits = search_matches(labels, q)
		for i in hits.slice(0, SEARCH_SHOWN):
			list.add_item(labels[i])
			list.set_item_metadata(list.item_count - 1, i)
		count.text = "%d of %d" % [hits.size(), labels.size()] + (" (first %d shown)" % SEARCH_SHOWN if hits.size() > SEARCH_SHOWN else "")
	var choose = func(row):
		if row < 0 or row >= list.item_count:
			return
		var i = int(list.get_item_metadata(row))
		close_search()
		pick.select(i)
		on_pick.call(pick.get_item_metadata(i))
	fill.call("")
	box.text_changed.connect(func(t): fill.call(t))
	box.text_submitted.connect(func(_t): choose.call(0))
	list.item_activated.connect(func(row): choose.call(row))
	list.item_clicked.connect(func(row, _at, _button): choose.call(row))
	popup.popup_hide.connect(func():
		if search_popup == popup:
			search_popup = null
		popup.queue_free())
	pick.add_child(popup)
	search_popup = popup
	if pick.is_inside_tree():
		popup.popup(Rect2i(Vector2i(pick.get_screen_position()) + Vector2i(0, int(pick.size.y)), Vector2i(420, 360)))
		box.grab_focus.call_deferred()
	return popup

func close_search():
	if search_popup != null and is_instance_valid(search_popup):
		var p = search_popup
		search_popup = null
		if p.visible:
			p.hide()
		else:
			p.queue_free()

func _bool(form, label, d, key):
	var row = _row(form, label)
	var box = CheckBox.new()
	box.button_pressed = d.get(key, false)
	box.toggled.connect(func(on):
		if on:
			d[key] = true
		else:
			d.erase(key)
		commit())
	row.add_child(box)

func _card_ids(unit_only = false, board_only = false):
	var kinds = ["unit"] if unit_only else (["unit", "landmark"] if board_only else [])
	var out = []
	for id in db().content_card_ids():
		# Only cards the studio model knows (the game's content can hold bundled pack cards the model does not see).
		if (kinds.is_empty() or kinds.has(db().cards[id]["type"])) and model.get_entry("cards", id) != null:
			out.append(id)
	for id in model.pack["cards"]:
		if not out.has(id) and (kinds.is_empty() or kinds.has(model.pack["cards"][id].get("type", ""))):
			out.append(id)
	out.sort()
	return out

# Every keyword (base, packs and your own), sorted by name.
func keyword_ids():
	var ids = _ids_of("keywords")
	ids.sort_custom(func(a, b): return [str(keyword_entry(a).get("name", a)).to_lower(), a] < [str(keyword_entry(b).get("name", b)).to_lower(), b])
	return ids

# Unit subtypes (content/base/subtypes.json and pack subtypes), sorted.
func subtype_ids():
	var subs = db().subtypes.keys()
	subs.sort()
	return subs

# What a "hand" setting can pick: Vocab.HAND_CARDS, then "the <subtype> cards in your hand" for every subtype.
func hand_picks():
	var out = Vocab.HAND_CARDS.duplicate()
	for sub in subtype_ids():
		out["hand_subtype:" + sub] = Describe.hand(db(), "hand_subtype:" + sub)
	return out

func keyword_entry(kw):
	var e = model.pack.get("keywords", {}).get(kw, null)
	if e == null:
		e = db().keywords.get(kw, {})
	return e

func _ids_of(table_kind):
	var out = db().get(table_kind).keys()
	for id in model.pack.get(table_kind, {}):
		if not out.has(id):
			out.append(id)
	out.sort()
	return out

func _section(form, title):
	var l = ui._add_label(form, title, 15, UITheme.GOLD)
	UITheme.heading(l, 14, UITheme.GOLD, 3, 700)
	l.custom_minimum_size.y = 30
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l

const CARD_TARGET_LABELS = {"any_unit": "Any unit", "ally_unit": "An ally", "enemy_unit": "An enemy unit", "any_landmark": "Any landmark",
	"ally_landmark": "Your landmark", "enemy_landmark": "An enemy landmark", "ally_countdown": "Your landmark or unit with a countdown",
	"any_equipped_unit": "Any unit with equipment", "ally_equipped_unit": "An ally with equipment", "enemy_equipped_unit": "An enemy with equipment"}
# Up to three picks: the first is "target"; with a second or third the card also lists them all in "targets"
# (effects then aim at chosen, chosen2, chosen3 or all_chosen).
func _spell_targets(form, d):
	var picks = d.get("targets", [])
	if typeof(picks) != TYPE_ARRAY or picks.is_empty():
		picks = [d.get("target", "")]
	var labels = ["Spell target", "Second target", "Third target"]
	for slot in range(3):
		if slot > 0 and (picks.size() < slot or str(picks[slot - 1]) == ""):
			break
		var row = _row(form, labels[slot])
		var at = slot
		_labeled_option(row, [""] + Vocab.CARD_TARGETS, CARD_TARGET_LABELS, picks[slot] if slot < picks.size() else "", func(v):
			var next = picks.slice(0, at)
			if v != "":
				next.append(v)
				next.append_array(picks.slice(at + 1).filter(func(x): return x != ""))
			_set_spell_targets(d, next)
			commit(), "(no target)" if slot == 0 else "(none)")

static func _set_spell_targets(d, picks):
	d.erase("targets")
	d.erase("target")
	if picks.is_empty():
		return
	d["target"] = picks[0]
	if picks.size() > 1:
		d["targets"] = picks.slice(0, 3)

func _champion_card_ids():
	var out = []
	for id in _card_ids(true):
		if db().cards.get(id, model.pack["cards"].get(id, {})).get("champion", false):
			out.append(id)
	return out

# ---------- kind forms ----------
func _card_form(form):
	var d = working
	_section(form, "CARD")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_enum(form, "Type", Vocab.CARD_TYPES, d, "type")
	_fix_card_shape(d)
	_int(form, "Mana cost", d, "cost", 0, 100)
	if d["type"] in ["unit", "equipment"]:
		_int(form, "Power", d, "power", 0, 99)
		_int(form, "Health", d, "health", 0 if d["type"] == "equipment" else 1, 99)
	if d["type"] == "spell":
		_enum(form, "Speed", Vocab.SPEEDS, d, "speed")
		_spell_targets(form, d)
		_enum(form, "Champion spell of", [""] + _champion_card_ids(), d, "champion_spell_of", "(not a champion spell)")
	if d["type"] == "landmark":
		_int(form, "Countdown (0 = none)", d, "countdown", 0, 20)
		if int(d.get("countdown", 0)) == 0:
			d.erase("countdown")
	if d["type"] == "unit":
		_bool(form, "Champion", d, "champion")
	_bool(form, "Token (not in decks)", d, "token")
	_enum(form, "Rarity", [""] + Vocab.RARITIES, d, "rarity", "(not set)")
	_text(form, "Region", d, "region").placeholder_text = "empty: the region of its champion"
	_subtypes(form, d)
	_card_picture(form, d)
	_art(form, d)
	_text(form, "Card text", d, "text", true)
	_text(form, "Flavour text", d, "flavor").placeholder_text = "optional, shown in the card details"
	var gen = _btn(form, "Use generated rules text", func(): d["text"] = Describe.entry_text(db(), d); commit())
	gen.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if d["type"] in ["unit", "equipment"]:
		_keywords(form, d)
	if d["type"] == "unit" and d.get("champion", false):
		_level_up(form, d)
	if d["type"] == "spell":
		_section(form, "SPELL EFFECTS")
		_effects_editor(form, d, "effects", 0)
	else:
		_abilities_editor(form, d)

# Keeps only the fields that make sense for the chosen card type.
func _fix_card_shape(d):
	var t = d["type"]
	if t in ["unit", "equipment"]:
		d["power"] = int(d.get("power", 1))
		d["health"] = int(d.get("health", 1 if t == "unit" else 0))
	else:
		d.erase("power")
		d.erase("health")
		if t == "landmark":
			d.erase("keywords")
	if t == "spell":
		d["speed"] = d.get("speed", "fast")
		if not d.has("effects"):
			d["effects"] = [{"op": "draw", "amount": 1}]
		d.erase("abilities")
	else:
		for key in ["speed", "effects", "target", "targets", "champion_spell_of"]:
			d.erase(key)
	if t != "landmark":
		d.erase("countdown")
	if t != "unit":
		d.erase("champion")
		d.erase("level_up")
		d.erase("level_paths")

# A picture for any card of your pack: borrowed from the game's art, or a file on this computer (copied into the pack).
var card_picture_path = ""
func _card_picture(form, d):
	var pic = StudioModel.image_of(model.pack["cards"].get(selected, {}))
	var row = _row(form, "Picture")
	var pic_label = ui._add_label(row, pic if pic != "" else "(none: the emblem and hue below paint the card)", 13)
	pic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long file name wraps instead of widening the form
	pic_label.custom_minimum_size.x = 120
	_btn(row, "Close the art gallery" if champ.gallery_open else "Choose from game art", func(): champ.gallery_open = not champ.gallery_open; show())
	if pic != "":
		_btn(row, "Use the emblem instead", func():
			champ.kit.clear_card_picture([selected])
			_resync()
			note = "Picture removed."
			show())
	if champ.gallery_open:
		champ._gallery(form, use_card_picture)
	var frow = _row(form, "Picture file")
	var path = LineEdit.new()
	path.text = card_picture_path
	path.placeholder_text = "a .png, .jpg or .webp on this computer"
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.text_changed.connect(func(t): card_picture_path = t)
	path.text_submitted.connect(func(t): card_picture_path = t; use_card_picture(t))
	frow.add_child(path)
	_btn(frow, "Use", func(): use_card_picture(card_picture_path))

# A picture for a relic, power, card item or keyword of your pack (ChampionKit.set_entry_picture).
var entry_picture_path = ""
func _entry_picture(form):
	var label = "Icon" if kind == "keywords" else "Picture"
	var pic = StudioModel.image_of(model.pack[kind].get(selected, {}))
	var row = _row(form, label)
	var shown = champ.kit.entry_picture(kind, selected)
	if shown != "":
		var tex = load("res://src/ui/card_widget.gd").texture(shown)
		if tex != null:
			var icon = TextureRect.new()
			icon.texture = tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(40, 40)
			row.add_child(icon)
	var none = "(none: a plain diamond)" if kind == "keywords" else "(none: the painted emblem)"
	var what = ui._add_label(row, pic.get_file() if pic != "" else (none if shown == "" else "(from the art folder)"), 13)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.clip_text = true
	what.custom_minimum_size.x = 40
	_btn(row, "Close the gallery" if champ.gallery_open else ("Keyword icons" if kind == "keywords" else "Game art"), func(): champ.gallery_open = not champ.gallery_open; show())
	if pic != "":
		_btn(row, "Remove", func():
			champ.kit.clear_entry_picture(kind, selected)
			_resync()
			note = label + " removed."
			show())
	if champ.gallery_open:
		champ._gallery(form, use_entry_picture, champ.kit.PICTURE_POOLS[kind])
	var frow = _row(form, label + " file")
	var path = LineEdit.new()
	path.text = entry_picture_path
	path.placeholder_text = "a .png, .jpg or .webp on this computer"
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.text_changed.connect(func(t): entry_picture_path = t)
	path.text_submitted.connect(func(t): entry_picture_path = t; use_entry_picture(t))
	frow.add_child(path)
	_btn(frow, "Use", func(): use_entry_picture(entry_picture_path))

func use_entry_picture(path):
	var err = champ.kit.set_entry_picture(kind, selected, path)
	load("res://src/ui/card_widget.gd")._textures.erase(champ.kit.entry_picture(kind, selected))
	_resync()
	note = ("Icon set." if kind == "keywords" else "Picture set.") if err == "" else err
	if err == "":
		champ.gallery_open = false
	show()
	return err

func use_card_picture(path):
	var err = champ.kit.set_card_picture([selected], path)
	load("res://src/ui/card_widget.gd")._textures.erase(champ.kit.picture_of(selected))
	_resync()
	note = "Picture set." if err == "" else err
	if err == "":
		champ.gallery_open = false
	show()
	return err

# Card art: an emblem and a hue for the painted scene (no image files needed).
func _art(form, d):
	var look = d.get("art", {}).duplicate()
	var row = _row(form, "Art emblem")
	var pick = OptionButton.new()
	pick.add_item("(card type sigil)")
	for m in Vocab.ART_MOTIFS:
		pick.add_item(m.capitalize())
	pick.selected = Vocab.ART_MOTIFS.find(look.get("motif", "")) + 1
	pick.item_selected.connect(func(i):
		if i == 0:
			look.erase("motif")
		else:
			look["motif"] = Vocab.ART_MOTIFS[i - 1]
		_set_art(d, look))
	row.add_child(pick)
	var hue_row = _row(form, "Art hue")
	var hue = SpinBox.new()
	hue.min_value = -1
	hue.max_value = 359
	hue.value = int(look.get("hue", -1))
	hue.value_changed.connect(func(v):
		if int(v) < 0:
			look.erase("hue")
		else:
			look["hue"] = int(v)
		_set_art(d, look))
	hue_row.add_child(hue)

func _set_art(d, look):
	if look.is_empty():
		d.erase("art")
	else:
		d["art"] = look.duplicate()
	commit()

# Subtypes are typed as words separated by commas ("soldier, construct").
func _subtypes(form, d):
	var row = _row(form, "Subtypes")
	var edit = LineEdit.new()
	edit.text = ", ".join(d.get("subtypes", []))
	edit.placeholder_text = "e.g. soldier, construct"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var apply = func(t):
		var list = []
		for part in t.split(","):
			var w = part.strip_edges().to_lower().replace(" ", "_")
			if w != "" and not list.has(w):
				list.append(w)
		if list == d.get("subtypes", []):
			return
		if list.is_empty():
			d.erase("subtypes")
		else:
			d["subtypes"] = list
		commit()
	edit.text_submitted.connect(apply)
	edit.focus_exited.connect(func(): apply.call(edit.text))
	row.add_child(edit)
	return edit

func _keywords(form, d):
	_section(form, "KEYWORDS")
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	form.add_child(flow)
	for kw in keyword_ids():
		var k = keyword_entry(kw)
		var box = Button.new()
		box.toggle_mode = true
		box.text = str(k.get("name", kw))
		box.tooltip_text = str(k.get("text", ""))
		box.button_pressed = d.get("keywords", []).has(kw)
		UITheme.chip(box, box.button_pressed)
		box.toggled.connect(func(on):
			var list = d.get("keywords", [])
			if on and not list.has(kw):
				list.append(kw)
			elif not on:
				list.erase(kw)
			d["keywords"] = list
			commit())
		flow.add_child(box)

func _level_up(form, d):
	_section(form, "LEVEL UP")
	# Three shapes: no level-up, one form (level_up), or branching paths (level_paths).
	var modes = ["none", "one", "paths"]
	var labels = {"none": "Does not level up", "one": "Levels up into one form", "paths": "Branching paths (several forms)"}
	var mode = "paths" if d.has("level_paths") else ("one" if d.has("level_up") else "none")
	var row = _row(form, "Level up")
	_labeled_option(row, modes, labels, mode, func(m):
		if m == mode:
			return
		var into = _first_form(d)
		d.erase("level_up")
		d.erase("level_paths")
		if m == "one":
			d["level_up"] = {"counter": "self_kills", "at_least": 2, "into": into}
		elif m == "paths":
			d["level_paths"] = [{"id": "path_a", "name": "Path A", "counter": "self_kills", "at_least": 2, "into": into},
				{"id": "path_b", "name": "Path B", "counter": "blocks", "at_least": 3, "into": into}]
		commit())
	if mode == "one":
		var lu = d["level_up"]
		_enum(form, "Counts", Vocab.LEVEL_COUNTERS, lu, "counter")
		_int(form, "At least", lu, "at_least", 1, 99)
		_enum(form, "Becomes", _card_ids(true), lu, "into")
	elif mode == "paths":
		ui._add_label(form, "The first path whose counter is reached wins. Paths that finish together (or share a counter and number) let the player choose. A path can need a power (for example a star power) or conditions to be open.", 12, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var paths = d["level_paths"]
		for i in range(paths.size()):
			var path = paths[i]
			var head = _row(form, "Path %d" % (i + 1))
			ui._add_label(head, CardView.path_name(path), 13, UITheme.GOLD)
			if paths.size() > 1:
				_btn(head, "Remove", func(): paths.remove_at(i); commit())
			_btn(head, "Duplicate", func():
				var copy = path.duplicate(true)
				copy["id"] = str(path.get("id", "path")) + "_copy"
				paths.insert(i + 1, copy)
				commit())
			_text(form, "  Id", path, "id")
			_text(form, "  Name", path, "name")
			_enum(form, "  Counts", Vocab.LEVEL_COUNTERS, path, "counter")
			_int(form, "  At least", path, "at_least", 1, 99)
			_enum(form, "  Becomes", _card_ids(true), path, "into")
			_enum(form, "  Needs power", [""] + _ids_of("powers") + _ids_of("relics"), path, "requires_power", "(always open)")
			_conditions_editor(form, path, "conditions", 1)
		if paths.size() < 6:
			_btn(form, "+ Add path", func():
				paths.append({"id": "path_%d" % (paths.size() + 1), "name": "Path %d" % (paths.size() + 1), "counter": "self_kills", "at_least": 2, "into": _first_form(d)})
				commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

# A sensible "becomes" for a new level-up rule: the form it already had, else the first unit card.
func _first_form(d):
	var forms = CardDB.level_forms(d)
	if not forms.is_empty() and forms[0] != "":
		return forms[0]
	var ids = _card_ids(true)
	return ids[0] if not ids.is_empty() else ""

# Your own keywords: a name, rules text and the abilities every unit with the keyword has ("me" is that unit).
func _keyword_form(form):
	var d = working
	_section(form, "KEYWORD")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Rules text", d, "text", true)
	_btn(form, "Use generated rules text", func(): d["text"] = Describe.entry_text(db(), d); commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if model.is_custom(kind, selected):
		_entry_picture(form)
	_bool(form, "Stacks (shows a count)", d, "stacking")
	_bool(form, "Harmful (Cleanse removes it)", d, "harmful")
	_int_signed(form, "AI likes it (per stack)", d, "ai_value")
	if d.get("stacking", false):
		var per = d.get("stat_per_stack", {})
		d["stat_per_stack"] = per
		_int_signed(form, "Power per stack", per, "power")
		_int_signed(form, "Health per stack", per, "health")
		if per.is_empty():
			d.erase("stat_per_stack")
	else:
		d.erase("stat_per_stack")
	_enum(form, "Board look", [""] + KeywordFx.ORDER, d, "board_fx", "(none)")
	ui._add_label(form, "Every unit with this keyword has the abilities below; \"me\" is that unit. Give the keyword to cards on the Cards tab.", 12, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_abilities_editor(form, d)

func _power_form(form):
	var d = working
	_section(form, "RELIC" if kind == "relics" else "POWER")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_enum(form, "Rarity", Vocab.RARITIES, d, "rarity")
	_text(form, "Text", d, "text", true)
	_btn(form, "Use generated rules text", func(): d["text"] = Describe.entry_text(db(), d); commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if model.is_custom(kind, selected):
		_entry_picture(form)
	if kind == "relics":
		_enum(form, "Only for champion", [""] + _ids_of("champions"), d, "champion", "(any champion)")
	_abilities_editor(form, d)

# Card items: what they go on, what they change and what they add.
func _item_form(form):
	var d = working
	_section(form, "CARD ITEM")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_enum(form, "Rarity", Vocab.RARITIES, d, "rarity")
	_text(form, "Text", d, "text", true)
	_btn(form, "Use generated rules text", func(): d["text"] = Describe.entry_text(db(), d); commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if model.is_custom(kind, selected):
		_entry_picture(form)
	_section(form, "GOES ON")
	var slots = d.get("applies_to", [])
	d["applies_to"] = slots
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	form.add_child(flow)
	for slot in Vocab.ITEM_SLOTS:
		var b = Button.new()
		b.toggle_mode = true
		b.text = {"unit": "Followers", "champion": "Champions", "spell": "Spells", "equipment": "Equipment", "landmark": "Landmarks"}[slot]
		b.button_pressed = slots.has(slot)
		UITheme.chip(b, b.button_pressed)
		b.toggled.connect(func(on):
			if on and not slots.has(slot):
				slots.append(slot)
			elif not on and slots.size() > 1:
				slots.erase(slot)
			commit())
		flow.add_child(b)
	_enum(form, "Only for champion", [""] + _ids_of("champions"), d, "champion", "(any)")
	_section(form, "CHANGES")
	_int_signed(form, "Power", d, "power")
	_int_signed(form, "Health", d, "health")
	_int_signed(form, "Mana cost", d, "cost")
	if slots == ["landmark"]:
		_int_signed(form, "Countdown", d, "countdown")
	else:
		d.erase("countdown")
	if slots.has("spell"):
		for key in ["keywords", "abilities"]:
			d.erase(key)
	else:
		_keywords(form, d)
		if d.get("keywords", []).is_empty():
			d.erase("keywords")
	if slots == ["spell"]:
		_bool(form, "Spell happens twice", d, "cast_again")
		_section(form, "EXTRA SPELL EFFECTS")
		if d.get("effects", []).is_empty():
			d.erase("effects")
			_btn(form, "Add an extra effect", func(): d["effects"] = [{"op": "draw", "amount": 1}]; commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		else:
			_effects_editor(form, d, "effects", 0)
	else:
		d.erase("effects")
		d.erase("cast_again")
		if not slots.has("spell"):
			_abilities_editor(form, d)

# A -9..9 number that is left out of the data when it is 0.
func _int_signed(form, label, d, key):
	var row = _row(form, label)
	var spin = SpinBox.new()
	spin.min_value = -9
	spin.max_value = 9
	spin.value = int(d.get(key, 0))
	spin.value_changed.connect(func(v):
		if int(v) == 0:
			d.erase(key)
		else:
			d[key] = int(v)
		commit())
	row.add_child(spin)
	return spin

func _deck_form(form):
	var d = working
	_section(form, "DECK")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_enum(form, "Champion card", [""] + _card_ids(true), d, "champion", "(none)")
	_section(form, "CARDS")
	var cards = d.get("cards", {})
	var ids = cards.keys()
	ids.sort()
	for id in ids:
		var row = HBoxContainer.new()
		form.add_child(row)
		var name = ui._add_label(row, db().cards[id]["name"] if db().cards.has(id) else id, 13)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var spin = SpinBox.new()
		spin.min_value = 1
		spin.max_value = 6
		spin.value = int(cards[id])
		spin.value_changed.connect(func(v): cards[id] = int(v); commit())
		row.add_child(spin)
		_btn(row, "Remove", func(): cards.erase(id); commit())
	var add = _row(form, "Add card")
	_option(add, [""] + _card_ids(), "", func(id):
		if id != "":
			cards[id] = int(cards.get(id, 0)) + 1
			d["cards"] = cards
			commit(), "(choose a card)")

func _encounter_form(form):
	var d = working
	_section(form, "BATTLE")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Description", d, "description")
	for side in ["player", "enemy"]:
		var s = d[side]
		_section(form, "YOU" if side == "player" else "ENEMY")
		_enum(form, "Deck", _ids_of("decks"), s, "deck")
		_int(form, "Nexus health", s, "nexus", 1, 200)
		if side == "enemy":
			_enum(form, "AI style", Vocab.PERSONALITIES, s, "personality")
			_enum(form, "AI level", [""] + Vocab.AI_LEVELS, s, "ai_level", "(player's setting)")
			if s.get("ai_level", "") == "":
				s.erase("ai_level")
		_id_list(form, "Powers and relics", s, "powers", _ids_of("powers") + _ids_of("relics"))
		_int(form, "Mana gems at round 1 (0 = normal)", s, "gems", 0, 10)
		if int(s.get("gems", 0)) == 0:
			s.erase("gems")
		_int(form, "Starting spell mana", s, "spell_mana", 0, 3)
		if int(s.get("spell_mana", 0)) == 0:
			s.erase("spell_mana")
		_id_list(form, "Starting hand", s, "hand", _card_ids(), true)
		_id_list(form, "Starting board", s, "board", _board_ids(), true)
		for key in ["hand", "board"]:
			if s.get(key, []).is_empty():
				s.erase(key)

func _champion_form(form):
	var d = working
	_section(form, "CHAMPION")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Region", d, "region")
	_text(form, "Description", d, "description")
	_enum(form, "Champion card", _card_ids(true), d, "card")
	_enum(form, "Starting deck", _ids_of("decks"), d, "starter_deck")
	_enum(form, "Signature relic", [""] + _ids_of("relics"), d, "signature_relic", "(none)")
	_id_list(form, "Support cards", d, "support_cards", _card_ids(), true)
	if d.get("support_cards", []).is_empty():
		d.erase("support_cards")
	var unlock = d.get("unlock", {})
	d["unlock"] = unlock
	_int(form, "Adventure wins to unlock", unlock, "adventures_won", 0, 99)
	if int(unlock.get("adventures_won", 0)) == 0:
		unlock.erase("adventures_won")

func _board_ids():
	var out = []
	for id in _card_ids():
		var c = model.get_entry("cards", id)
		if c != null and c.get("type", "") in ["unit", "landmark"]:
			out.append(id)
	return out

# A list of ids with an "add" picker. `repeats` allows the same id more than once (starting hands).
func _id_list(form, label, d, key, options, repeats = false, name_kind = ""):
	var list = d.get(key, [])
	d[key] = list
	var row = _row(form, label)
	var names = []
	for id in list:
		var c = model.get_entry(name_kind if name_kind != "" else "cards", id)
		var src = c if c != null else db().ability_source(id)
		names.append(src["name"] if src != null else id)
	ui._add_label(row, ", ".join(PackedStringArray(names)) if not names.is_empty() else "(none)", 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not list.is_empty():
		_btn(row, "Clear", func(): list.clear(); commit())
	var add = _row(form, "")
	_option(add, [""] + options, "", func(id):
		if id != "" and (repeats or not list.has(id)):
			list.append(id)
			d[key] = list
			commit(), "(add one)")

# The rule builder lives in src/ui/studio_rule_builder.gd (loaded on first use); these forward to it.
const STUDIO_RULE_BUILDER = "res://src/ui/studio_rule_builder.gd"
var _rules = null
func _rules_part():
	if _rules == null:
		_rules = load(STUDIO_RULE_BUILDER).new(self)
	return _rules

func _abilities_editor(form, d):
	return _rules_part()._abilities_editor(form, d)

func change_trigger(d, a, t):
	return _rules_part().change_trigger(d, a, t)

func _labeled_option(parent, ids, labels, current, on_pick, none_label = ""):
	return _rules_part()._labeled_option(parent, ids, labels, current, on_pick, none_label)

func _effects_editor(form, owner, key, depth):
	return _rules_part()._effects_editor(form, owner, key, depth)

func _conditions_editor(form, owner, key, depth, title = "Only if", drop_when_empty = true):
	return _rules_part()._conditions_editor(form, owner, key, depth, title, drop_when_empty)

static func value_parts(v) -> Array:
	return load("res://src/ui/studio_rule_builder.gd").value_parts(v)

static func value_join(base, times, plus):
	return load("res://src/ui/studio_rule_builder.gd").value_join(base, times, plus)

func _value_editor(row, d, name, required):
	return _rules_part()._value_editor(row, d, name, required)


# A value: a number, or a number that scales: the count of something (allies, cards in hand...) or a counter
# (your own, raised by Add to counter effects), times a multiplier, plus a bonus. Anything else (min, max...)
# stays editable as an expression typed in the box ("Advanced").
const COUNT_LABELS = {"allies": "your allies", "enemies": "enemy units", "hand": "cards in your hand", "deck": "cards in your deck",
	"enemy_deck": "cards in the enemy deck", "landmarks": "your landmarks", "equipped_allies": "your equipped allies",
	"dead_allies": "allies that died this battle", "spell_mana": "your spell mana", "mana": "your mana", "gems": "your mana gems",
	"levelups": "level-ups this battle", "fine_items": "fine items on your allies", "din": "the Din", "masks": "your Masks", "season": "the season",
	"attackers": "your attacking units", "enemy_hand": "cards in the enemy's hand"}
const VALUE_MODES = {"number": "Number", "count": "Count of...", "subtype": "Subtype count...", "counter": "Counter...", "advanced": "Advanced"}
# Where a subtype count looks (Effects.subtype_count: {"subtype_count": id, "in": place}; "board" is the default).
const SUBTYPE_PLACES = {"board": "among your allies", "enemies": "among enemy units", "hand": "in your hand", "deck": "in your deck",
	"dead": "among allies that died"}

# The graph editors live in src/ui/studio_map_editor.gd (loaded on first use); these forward to it.
const STUDIO_MAP_EDITOR = "res://src/ui/studio_map_editor.gd"
var _maps = null
func _maps_part():
	if _maps == null:
		_maps = load(STUDIO_MAP_EDITOR).new(self)
	return _maps

func _node(d, id) -> Variant:
	return _maps_part()._node(d, id)

func toggle_link(a, b):
	return _maps_part().toggle_link(a, b)

func add_graph_node(x, y):
	return _maps_part().add_graph_node(x, y)

func delete_graph_node(id):
	return _maps_part().delete_graph_node(id)

func rename_graph_node(old_id, new_id):
	return _maps_part().rename_graph_node(old_id, new_id)

func _int_opt(form, label, d, key, lo, hi):
	return _maps_part()._int_opt(form, label, d, key, lo, hi)

func _constellation_form(form):
	return _maps_part()._constellation_form(form)

func star_run_effects(form, eff):
	return _maps_part().star_run_effects(form, eff)

func _names(table_kind, ids):
	return _maps_part()._names(table_kind, ids)

func _adventure_form(form):
	return _maps_part()._adventure_form(form)

func node_effect_ids():
	return _maps_part().node_effect_ids()

# ---------- quests, challenges and achievements ----------
func _quest_form(form):
	var d = working
	_section(form, "QUEST")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Text", d, "text")
	_enum(form, "Kind", Vocab.QUEST_PERIODS, d, "period")
	_enum(form, "Counts", Vocab.GOAL_STATS, d, "stat")
	_int(form, "Target", d, "target", 1, 100000)
	_enum(form, "Only with champion", [""] + _ids_of("champions"), d, "champion", "(any)")
	_enum(form, "Only in adventure", [""] + _ids_of("adventures"), d, "adventure", "(any)")
	_enum(form, "Only with region", [""] + _quest_regions(), d, "region", "(any)")
	_enum(form, "Only in mode", [""] + _sorted_keys(db().modes), d, "mode", "(any)")
	for key in ["champion", "adventure", "region", "mode"]:
		if d.get(key, "") == "":
			d.erase(key)
	_section(form, "SCHEDULE AND TEMPLATES")
	ui._add_label(form, "Names and text can use {champion}, {region}, {adventure} and {mode}.", 12, UITheme.FAINT)
	if d.get("period", "") == "achievement":
		_bool(form, "One for every champion", d, "each_champion")
	else:
		_enum(form, "Pick each period", [""] + Vocab.QUEST_PICKS, d, "pick", "(nothing)")
		_int_opt(form, "Weight (how often it comes up)", d, "weight", 1, 100)
	if d.get("period", "") == "daily":
		var row = _row(form, "Only on")
		var days = d.get("weekdays", [])
		for day in Vocab.WEEKDAYS:
			var box = CheckBox.new()
			box.text = day.capitalize()
			box.button_pressed = days.has(day)
			box.toggled.connect(func(on):
				var now = d.get("weekdays", []).duplicate()
				if on and not now.has(day):
					now.append(day)
				elif not on:
					now.erase(day)
				if now.is_empty():
					d.erase("weekdays")
				else:
					d["weekdays"] = Vocab.WEEKDAYS.filter(func(x): return now.has(x))
				commit())
			row.add_child(box)
	_section(form, "REWARD")
	var rw = d.get("reward", {})
	d["reward"] = rw
	_int_opt(form, "Legend XP", rw, "legend_xp", 0, 100000)
	_bundle_editor(form, d, "reward", true)

# ---------- curses and duos (src/adventure/run_extras.gd) ----------
func _signed(form, label, d, key, lo, hi):
	var spin = _int_opt(form, label, d, key, lo, hi)
	return spin

func _sub(d, key):
	if typeof(d.get(key)) != TYPE_DICTIONARY:
		d[key] = {}
	return d[key]

func _drop_empty(d, keys):
	for k in keys:
		if typeof(d.get(k)) == TYPE_DICTIONARY and d[k].is_empty():
			d.erase(k)

func _curse_form(form):
	var d = working
	_section(form, "CURSE")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Text", d, "text")
	_int(form, "Heat (1-5)", d, "heat", 1, 5)
	_text(form, "Group (can't combine)", d, "group")
	if str(d.get("group", "")) == "":
		d.erase("group")
	_int_opt(form, "Unlock: adventures won", _sub(d, "unlock"), "adventures_won", 0, 999)
	ui._add_label(form, "Each point of heat adds to the run's rewards (Rewards tab, curses block). Players pick curses before a run.", 12, UITheme.FAINT)
	_section(form, "EVERY BATTLE")
	var mut = _sub(d, "mutators")
	_id_list(form, "Enemy powers", mut, "enemy_powers", _ids_of("powers"), false, "powers")
	_id_list(form, "Your powers", mut, "player_powers", _ids_of("powers"), false, "powers")
	if mut.get("enemy_powers", []).is_empty():
		mut.erase("enemy_powers")
	if mut.get("player_powers", []).is_empty():
		mut.erase("player_powers")
	_signed(form, "Enemy Nexus", mut, "enemy_nexus", -20, 50)
	_enum(form, "Enemy AI level", [""] + Vocab.AI_LEVELS, mut, "ai_level", "(unchanged)")
	_section(form, "RUN START")
	var st = _sub(d, "start")
	for k in Vocab.CURSE_START:
		_signed(form, k.capitalize(), st, k, -99, 99)
	_section(form, "ON THE ROAD")
	var rn = _sub(d, "run")
	_signed(form, "Shop and trader prices %", rn, "price_percent", -100, 500)
	_signed(form, "Healing %", rn, "heal_percent", -100, 500)
	_signed(form, "Reward options", rn, "reward_options", -3, 3)
	_drop_empty(d, ["unlock", "start", "run"])

const DUO_RULES = ["pair", "same region", "same playstyle", "two playstyles", "any pair"]

func _duo_form(form):
	var d = working
	_section(form, "DUO BONUS")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_text(form, "Text", d, "text")
	_int_opt(form, "Priority (best match wins)", d, "priority", 0, 1000)
	var rule = "pair" if d.has("champions") else "any pair"
	var m = d.get("match", {})
	if typeof(m) == TYPE_DICTIONARY:
		if m.get("same", "") == "region":
			rule = "same region"
		elif m.get("same", "") == "playstyle":
			rule = "same playstyle"
		elif m.has("styles"):
			rule = "two playstyles"
	var row = _row(form, "Who gets it")
	_option(row, DUO_RULES, rule, func(v):
		d.erase("champions")
		d.erase("match")
		match v:
			"pair":
				var ids = _ids_of("champions")
				d["champions"] = [ids[0], ids[1] if ids.size() > 1 else ids[0]]
			"same region":
				d["match"] = {"same": "region"}
			"same playstyle":
				d["match"] = {"same": "playstyle"}
			"two playstyles":
				d["match"] = {"styles": ["aggro", "control"]}
			_:
				d["match"] = {"any": true}
		commit())
	if d.has("champions") and typeof(d["champions"]) == TYPE_ARRAY and d["champions"].size() == 2:
		for i in range(2):
			var r = _row(form, "Champion %d" % (i + 1))
			_option(r, _ids_of("champions"), d["champions"][i], func(v):
				d["champions"][i] = v
				commit())
	elif typeof(m) == TYPE_DICTIONARY and m.has("styles"):
		var styles = ["aggro", "midrange", "control", "combo", "tempo", "ramp"]
		for i in range(2):
			var r = _row(form, "Playstyle %d" % (i + 1))
			_option(r, styles, m["styles"][i], func(v):
				m["styles"][i] = v
				commit())
	_section(form, "BONUS")
	_id_list(form, "Powers", d, "powers", _ids_of("powers"), false, "powers")
	if d.get("powers", []).is_empty():
		d.erase("powers")
	var st = _sub(d, "start")
	for k in Vocab.CURSE_START:
		_signed(form, k.capitalize(), st, k, -50, 200)
	_drop_empty(d, ["start"])

func _quest_regions():
	var out = []
	for c in db().champions:
		var r = str(db().champions[c].get("region", ""))
		if r != "" and not out.has(r):
			out.append(r)
	out.sort()
	return out

func _sorted_keys(d):
	var out = d.keys()
	out.sort()
	return out

# ---------- reward profiles (economy) ----------
# What adventures pay out after they end: currencies per battle won, per outcome, per adventure, and relics on a win.
# The player picks the active profile in Settings.
func _economy_form(form):
	var d = working
	_section(form, "REWARD PROFILE")
	_text(form, "Id", d, "id")
	_text(form, "Name", d, "name")
	_int(form, "Multiplier (x)", d, "multiplier", 1, 100)
	var row = _row(form, "Wild fragments can pay")
	var box = CheckBox.new()
	box.button_pressed = d.get("wild_fragment_substitute", true)
	box.tooltip_text = "Wild fragments can be spent in place of champion fragments on constellation stars."
	box.toggled.connect(func(on): d["wild_fragment_substitute"] = on; commit())
	row.add_child(box)
	var srow = _row(form, "Items go on every copy")
	var scope = CheckBox.new()
	scope.button_pressed = d.get("item_scope", "all_copies") == "all_copies"
	scope.tooltip_text = "On: an item found in an adventure goes on every copy of that card in your deck. Off: on one copy."
	scope.toggled.connect(func(on): d["item_scope"] = "all_copies" if on else "card"; commit())
	srow.add_child(scope)
	_section(form, "FIRST VICTORY (ONCE PER CHAMPION AND ADVENTURE)")
	var fw = d.get("first_win", {})
	d["first_win"] = fw
	ui._add_label(form, "Every first victory", 13, UITheme.GOLD)
	_bundle_editor(form, fw, "rewards", false)
	ui._add_label(form, "Plus, times the adventure's difficulty", 13, UITheme.GOLD)
	_bundle_editor(form, fw, "per_difficulty", false)
	_section(form, "EVERY BATTLE WON")
	_bundle_editor(form, d, "per_battle_win", false)
	var fl = d.get("flawless", {})
	d["flawless"] = fl
	_int(form, "Flawless win: adventure gold", fl, "gold", 0, 1000).tooltip_text = "Paid in an adventure for each battle won without your Nexus taking damage."
	var rrow = _row(form, "Revive at full health")
	var rbox = CheckBox.new()
	rbox.name = "ReviveFull"
	rbox.button_pressed = d.get("revive_full_health", false) == true
	rbox.tooltip_text = "On: a revive token restarts the lost battle at full Nexus health."
	rbox.toggled.connect(func(on):
		if on:
			d["revive_full_health"] = true
		else:
			d.erase("revive_full_health")
		commit())
	rrow.add_child(rbox)
	_comeback_form(form, d)
	_curse_pay_form(form, d)
	_section(form, "ANY ADVENTURE (DEFAULT)")
	var dflt = d.get("default_rewards", {})
	d["default_rewards"] = dflt
	ui._add_label(form, "Win", 13, UITheme.GOLD)
	_bundle_editor(form, dflt, "win", true)
	ui._add_label(form, "Loss", 13, UITheme.GOLD)
	_bundle_editor(form, dflt, "loss", false)
	var per = d.get("adventure_rewards", {})
	d["adventure_rewards"] = per
	for adv in per.keys():
		var head = HBoxContainer.new()
		form.add_child(head)
		var name = model.get_entry("adventures", adv)
		var title = ui._add_label(head, (name["name"] if name != null else adv).to_upper(), 14)
		UITheme.heading(title, 14, UITheme.GOLD, 2, 800)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn(head, "Remove", func(): per.erase(adv); commit())
		var t = per[adv]
		ui._add_label(form, "Win", 13, UITheme.GOLD)
		_bundle_editor(form, t, "win", true)
		ui._add_label(form, "Loss", 13, UITheme.GOLD)
		_bundle_editor(form, t, "loss", false)
	var add = _row(form, "Rewards for one adventure")
	var choices = _ids_of("adventures").filter(func(a): return not per.has(a))
	_option(add, [""] + choices, "", func(a):
		if a != "":
			per[a] = {"win": dflt.get("win", {}).duplicate(true), "loss": dflt.get("loss", {}).duplicate(true)}
			commit(), "(add an adventure)")
	_economy_extras(form, d)

# Comeback boon: a run lost early gives the champion's next run a free power choice (Progression.take_comeback).
const COMEBACK_DEFAULT = {"max_wins": 0, "count": 3, "rarity": "common", "rerolls": 1}
func _comeback_form(form, d):
	_section(form, "COMEBACK BOON")
	var row = _row(form, "After an early loss")
	var box = CheckBox.new()
	box.name = "ComebackOn"
	box.button_pressed = typeof(d.get("comeback")) == TYPE_DICTIONARY and not d["comeback"].is_empty()
	box.tooltip_text = "On: losing a run with few battles won gives that champion's next run a free power choice."
	box.toggled.connect(func(on):
		if on:
			d["comeback"] = COMEBACK_DEFAULT.duplicate()
		else:
			d.erase("comeback")
		commit())
	row.add_child(box)
	if not box.button_pressed:
		return
	var cb = d["comeback"]
	_int(form, "Most battles won", cb, "max_wins", 0, 10).tooltip_text = "Runs lost with at most this many battles won earn the boon."
	_int(form, "Powers to choose from", cb, "count", 1, 10)
	var rar = _row(form, "Power rarity")
	_option(rar, ECO_RARITIES, str(cb.get("rarity", "common")), func(v): cb["rarity"] = v; commit())
	_int(form, "Extra rerolls", cb, "rerolls", 0, 10)

# Curses (run mutators with heat) and duos: what heat pays, and the partner champion's share of XP.
const CURSE_PAY_LABELS = [["reward_percent_per_heat", "Extra rewards per heat (%)"], ["max_reward_percent", "Most extra rewards (%)"],
	["gold_per_win_per_heat", "Gold per battle won per heat"], ["partner_xp_percent", "Duo partner's XP share (%)"]]
func _curse_pay_form(form, d):
	_section(form, "CURSES AND DUOS")
	var have = d.get("curses", {}) if typeof(d.get("curses")) == TYPE_DICTIONARY else {}
	for pair in CURSE_PAY_LABELS:
		var key = pair[0]
		var row = _row(form, pair[1])
		var spin = SpinBox.new()
		spin.name = "CursePay_" + key
		spin.max_value = 1000
		spin.value = int(have.get(key, RunExtrasScript.DEFAULT_PAY.get(key, 50)))
		spin.value_changed.connect(func(v):
			var own = d.get("curses", {}).duplicate() if typeof(d.get("curses")) == TYPE_DICTIONARY else {}
			own[key] = int(v)
			d["curses"] = own
			commit())
		row.add_child(spin)

# Relic upgrades, duplicate conversion and the Weekly Cache (src/progression/relic_ranks.gd, progression.gd, vault.gd).
# A profile without these blocks uses the defaults, shown here; any edit writes the block into the profile.
const ECO_RARITIES = ["common", "rare", "epic", "legendary"]
func _economy_extras(form, d):
	if typeof(d.get("relic_upgrades")) != TYPE_DICTIONARY:
		d["relic_upgrades"] = RelicRanksScript.DEFAULT_RULES.duplicate(true)
	var ru = d["relic_upgrades"]
	_section(form, "RELIC UPGRADES")
	ui._add_label(form, "Each level multiplies the relic's damage, heal, stat and stack numbers (at least +1). Relics with no numbers give the start bonus instead. At the Ascended level every effect happens twice.", 12, UITheme.DIM)
	_int(form, "Highest level", ru, "max_rank", 1, 10)
	_int(form, "Ascended at level (0 = never)", ru, "ascend_rank", 0, 10)
	_int(form, "Duplicates give free levels up to", ru, "free_levels_to", 0, 10)
	var costs = ru.get("costs", {})
	ru["costs"] = costs
	for rarity in ECO_RARITIES:
		var list = costs.get(rarity, [])
		costs[rarity] = list
		for i in range(max(0, int(ru.get("max_rank", 3)) - 1)):
			while list.size() <= i:
				list.append(list[-1].duplicate() if not list.is_empty() else {"gemstones": 50})
			ui._add_label(form, "%s relic, level %d" % [rarity.capitalize(), i + 2], 13, UITheme.GOLD)
			_bundle_editor(form, {"b": list[i]}, "b", false)
	_relic_rank_numbers(form, ru)
	if typeof(d.get("duplicates")) != TYPE_DICTIONARY:
		d["duplicates"] = ProgressionScript.DEFAULT_DUPLICATES.duplicate(true)
	var du = d["duplicates"]
	_section(form, "DUPLICATE RELICS")
	ui._add_label(form, "A relic found again turns into these. Fragments of a champion whose stars are all bought become wild fragments.", 12, UITheme.DIM)
	var table = du.get("relic", {})
	du["relic"] = table
	for rarity in ECO_RARITIES:
		ui._add_label(form, rarity.capitalize(), 13, UITheme.GOLD)
		_bundle_editor(form, table, rarity, false)
	var mx = du.get("max_level_xp", {})
	du["max_level_xp"] = mx
	_int(form, "Max-level XP per wild fragment", mx, "per", 0, 100000)
	_int(form, "Wild fragments paid", mx, "wild_fragments", 0, 100)
	if typeof(d.get("vault")) != TYPE_DICTIONARY:
		d["vault"] = VaultScript.DEFAULTS.duplicate(true)
	var va = d["vault"]
	_section(form, "WEEKLY CACHE")
	_text(form, "Cache name", va, "name")
	var pts = va.get("points", {})
	va["points"] = pts
	for stat in ["battles_won", "elites_won", "bosses_won", "adventures_won", "nightmares_won", "modes_won"]:
		_int(form, "Embers per " + stat.replace("_", " ").trim_suffix(" won") + " won", pts, stat, 0, 999)
	var tiers = va.get("tiers", [])
	va["tiers"] = tiers
	for i in range(tiers.size()):
		var t = tiers[i]
		var head = HBoxContainer.new()
		form.add_child(head)
		var title = ui._add_label(head, "TIER %d" % (i + 1), 14)
		UITheme.heading(title, 14, UITheme.GOLD, 2, 800)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn(head, "Remove", func(): tiers.remove_at(i); commit())
		_int(form, "Embers needed", t, "points", 0, 100000)
		_bundle_editor(form, t, "rewards", false)
		var row = _row(form, "Relic choice (1 of 3)")
		var on = CheckBox.new()
		on.button_pressed = typeof(t.get("relic_choice")) == TYPE_DICTIONARY
		on.toggled.connect(func(v):
			if v:
				t["relic_choice"] = {"count": 3, "min_rarity": "rare"}
			else:
				t.erase("relic_choice")
			commit())
		row.add_child(on)
		if on.button_pressed:
			_option(row, ECO_RARITIES, t["relic_choice"].get("min_rarity", "rare"), func(v): t["relic_choice"]["min_rarity"] = v; commit())
	_btn(form, "Add a tier", func():
		var last = int(tiers[-1]["points"]) if not tiers.is_empty() else 0
		tiers.append({"points": last + 50, "rewards": {"gemstones": 50}})
		commit())

# Per rank: how much a relic's numbers grow ("scale", rank 1 is always x1) and the start bonus a relic without numbers
# gets instead ("fallback": extra max Nexus and gold).
func _relic_rank_numbers(form, ru):
	var top = int(ru.get("max_rank", 3))
	var scale = ru.get("scale", []) if typeof(ru.get("scale")) == TYPE_ARRAY else []
	var fallback = ru.get("fallback", []) if typeof(ru.get("fallback")) == TYPE_ARRAY else []
	while scale.size() < top:
		scale.append(1.0 if scale.is_empty() else float(scale[-1]) + 0.5)
	while fallback.size() < top:
		fallback.append({})
	ru["scale"] = scale
	ru["fallback"] = fallback
	for i in range(1, top):
		ui._add_label(form, "Level %d" % (i + 1), 13, UITheme.GOLD)
		var row = _row(form, "Numbers x")
		var spin = SpinBox.new()
		spin.name = "RankScale%d" % (i + 1)
		spin.min_value = 1.0
		spin.max_value = 10.0
		spin.step = 0.1
		spin.value = float(scale[i])
		spin.value_changed.connect(func(v): scale[i] = snappedf(v, 0.1); commit())
		row.add_child(spin)
		var fb = fallback[i] if typeof(fallback[i]) == TYPE_DICTIONARY else {}
		fallback[i] = fb
		_int_opt(form, "Else: max Nexus", fb, "max_nexus", 0, 50)
		_int_opt(form, "Else: gold", fb, "gold", 0, 500)

func _bundle_editor(form, owner, key, relics_ok):
	var b = owner.get(key, {})
	owner[key] = b
	# Three currencies per line keeps a whole profile on one or two screens.
	var grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	form.add_child(grid)
	for c in Vocab.CURRENCIES:
		var l = ui._add_label(grid, CURRENCY_LABELS.get(c, c), 13, UITheme.DIM)
		l.custom_minimum_size.x = 110
		var spin = SpinBox.new()
		spin.max_value = 99999
		spin.value = int(b.get(c, 0))
		spin.custom_minimum_size.x = 96
		spin.value_changed.connect(func(v):
			if int(v) == 0:
				b.erase(c)
			else:
				b[c] = int(v)
			commit())
		grid.add_child(spin)
	if relics_ok:
		_id_list(form, "Relics", b, "relics", _ids_of("relics"), false, "relics")
		if b.get("relics", []).is_empty():
			b.erase("relics")

# Saves, then plays the adventure in the sandbox profile (so normal progress is untouched), starting at `stop`
# when one is selected: the run is placed just before that stop so it is the next choice on the map.
func playtest_adventure(id, stop = ""):
	model.save_pack()
	ui.reload_content()
	if not ui.db.adventures.has(id):
		note = "Fix the problems first: this adventure is not loaded."
		show()
		return false
	var adv = ui.db.adventures[id]
	var who = ui.db.adventure_champions(adv)[0]
	if ui.PROFILE != "sandbox":
		ui.use_profile("sandbox")
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(id, who, int(Time.get_unix_time_from_system()) & 0x7fffffff)
	if ui.run == null:
		return false
	if stop != "" and not adv["start"]["nodes"].has(stop):
		for n in adv["nodes"]:
			if n.get("next", []).has(stop):
				ui.run.state["position"] = n["id"]
				ui.run.state["completed"].append(n["id"])
				break
		ui.save_run()
		ui.show_run()
	return true
