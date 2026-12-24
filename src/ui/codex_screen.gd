extends RefCounted
# The Codex screen: a tab per kind (cards, champions, keywords, relics, powers, bosses, regions), a search box and
# filters on the left with the matching entries, and the chosen entry on the right: its picture, rules text, lore,
# where to find it and related entries to jump to. The data and rules live in src/content/codex.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Codex = preload("res://src/content/codex.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const FilterBar = preload("res://src/ui/filter_bar.gd")

const MAX_ROWS = 150
const RARITY_NAMES = {"common": "Common", "rare": "Rare", "epic": "Epic", "legendary": "Legendary", "champion": "Champion",
	"beginner": "Beginner", "intermediate": "Intermediate", "expert": "Expert"}

var ui
var codex = null
var kind = "cards"
var filters = {"text": "", "sets": [], "regions": [], "rarities": [], "keywords": []}
var bar = null          # search, FILTERS drawer (set, rarity, region crests, keyword icons): src/ui/filter_bar.gd
var selected = {}       # kind -> entry id shown on the right
var shown = []          # entry ids the list shows, in order (tests read it)
var history = []        # [kind, id] pairs opened through "See also", for Back
var _list = null
var _detail = null
var _count = null
var _db_seen = null     # the database the codex was built for (rebuilt when content reloads)

func _init(main_ui):
	ui = main_ui
	bar = FilterBar.new(ui, filters, show, _refill)
	bar.name_prefix = "Codex"

func _refill():
	if _list != null and is_instance_valid(_list):
		_fill_list()
		_fill_detail()

# Building the Codex's reverse index takes about a second on a PC (more on a phone), so the home menu starts it on
# a worker thread a few seconds after it opens (prewarm); the first visit then only picks it up.
var _warm_task = -1
var _warm_db = null
var _warm_codex = null

func prewarm():
	if _warm_task != -1 or (codex != null and _db_seen == ui.db) or ui.db == null:
		return
	var d = ui.db
	_warm_db = d
	var still = d.snapshot()   # (a battle may start meanwhile and make cards: 2026-12-24 that ended the game)
	_warm_task = WorkerThreadPool.add_task(func(): _warm_codex = Codex.new(still), false, "codex index")
	_collect_warm_later()

# Every WorkerThreadPool task must be waited on once: a task left unwaited crashed the game as it closed (2.5 checks:
# the pool freed its callable after the scripts were gone). So the finished build is picked up here, and
# main._exit_tree calls finish_warm() in case the game closes while it is still running.
func _collect_warm_later():
	if _warm_task == -1 or not ui.is_inside_tree():
		return
	if WorkerThreadPool.is_task_completed(_warm_task):
		_take_warm()
		return
	ui.get_tree().create_timer(0.5).timeout.connect(_collect_warm_later)

func finish_warm():
	_take_warm()

func _take_warm():
	if _warm_task == -1:
		return
	WorkerThreadPool.wait_for_task_completion(_warm_task)
	_warm_task = -1
	if _warm_db == ui.db and _warm_codex != null:
		codex = _warm_codex
		codex.use_db(ui.db)
		_db_seen = ui.db
		_add_pack_names()
	_warm_codex = null
	_warm_db = null

func _add_pack_names():
	if ui.packs != null:
		for s in ui.packs.pack_ids():
			var info = ui.packs.manifest(s)
			if typeof(info) == TYPE_DICTIONARY and str(info.get("name", "")) != "":
				codex.pack_names[s] = str(info["name"])

func model():
	_take_warm()
	if codex == null or _db_seen != ui.db:
		codex = Codex.new(ui.db)
		_db_seen = ui.db
		if ui.packs != null:
			for s in ui.packs.pack_ids():
				var info = ui.packs.manifest(s)
				if typeof(info) == TYPE_DICTIONARY and str(info.get("name", "")) != "":
					codex.pack_names[s] = str(info["name"])
	return codex

func show():
	ui.screen = "codex"
	model()
	ui.menus.codex_screen = self
	var page = ui.menus.hub_page("Collection", "collection", "codex", kind)
	# Upright phones (600 wide): the list sits above the chosen entry, each taking part of the height, instead of
	# squeezing the entry into a 200 px column beside it (UI pass 6, 2026-12-11).
	var upright = ui.menus.upright_pages()
	var body = HBoxContainer.new() if not upright else VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14 if not upright else 10)
	page.add_child(body)
	_left(body)
	var panel = PanelContainer.new()
	panel.name = "CodexDetail"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if upright:
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.size_flags_stretch_ratio = 1.3
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	body.add_child(panel)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 8)
	scroll.add_child(_detail)
	_fill_list()
	_fill_detail()
	ui.render_count += 1

# ---------- the list ----------
func _left(body):
	var panel = PanelContainer.new()
	panel.name = "CodexList"
	panel.custom_minimum_size.x = 470 if UITheme.phone_pages else 430
	if body is VBoxContainer:   # (upright: the whole width, part of the height)
		panel.custom_minimum_size.x = 0
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	body.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	# the search box, a FILTERS drawer (set, rarity, region crests and keyword icons) and the filters that are on
	var f = codex.facets(kind)
	bar.filters = filters
	bar.build(v, {"sets": f["sets"].map(func(s): return [s, codex.pack_name(s)]), "rarities": f["rarities"], "regions": f["regions"],
		"keywords": func(): return codex.keyword_counts(kind, filters), "placeholder": "Search names, rules and lore"})
	_count = ui._add_label(v, "", 12, UITheme.DIM)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v): RowArt.redraw_all(_list))   # rows draw their picture once on screen
	_list = VBoxContainer.new()
	_list.name = "CodexRows"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

func _fill_list():
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var found = codex.filtered(kind, filters)
	shown = []
	_count.text = "%d of %d" % [found.size(), codex.count(kind)]
	if found.is_empty():
		ui._add_label(_list, "Nothing matches. Try fewer words or clear a filter.", 14, UITheme.DIM)
		return
	if not selected.has(kind) or not found.any(func(e): return e["id"] == selected[kind]):
		selected[kind] = found[0]["id"]
	for e in found.slice(0, MAX_ROWS):
		shown.append(e["id"])
		var b = Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s" % [e["name"], e["caption"]]
		b.clip_text = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", ThemeDB.fallback_font)
		b.add_theme_font_size_override("font_size", UITheme.fs(13))
		_row_style(b, e["id"] == selected[kind])
		var reg = e["name"] if kind == "regions" else str(e.get("region", ""))
		if RegionIcon.has_icon(reg):
			b.icon = RegionIcon.texture(reg)
			RegionIcon.size_icons(b, 26 if kind == "regions" else 20)
		b.pressed.connect(open.bind(kind, e["id"]))
		b.set_meta("entry", e["id"])
		_list.add_child(b)
		var art = row_art_file(e["id"])
		if art != "":   # the entry's picture fades in at the right of its row (UI pass 58: 150 rows of plain words)
			var back = RowArt.new()
			back.name = "CodexRowArt"
			back.art_file = art
			back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(back)
	if found.size() > MAX_ROWS:
		ui._add_label(_list, "Showing the first %d. Search or filter to see the rest." % MAX_ROWS, 12, UITheme.DIM)

# The picture behind an entry's list row ("" for keywords and regions, which show their icon).
func row_art_file(id) -> String:
	match kind:
		"cards":
			return str(ui.db.art_file(id))
		"champions":
			return str(ui.db.art_file(str(ui.db.champions.get(id, {}).get("card", ""))))
		"bosses":
			var card = codex.boss_art_card(id)
			return str(ui.db.art_file(card)) if card != "" else ""
		"relics", "powers":
			return ArtFolder.find(kind, id)
	return ""

func _row_style(b, on):
	var s = UITheme.box(Color(UITheme.GOLD, 0.14) if on else Color(0.03, 0.05, 0.14, 0.55), UITheme.GOLD if on else Color(0.2, 0.25, 0.45, 0.5), 1, 6)
	s.content_margin_left = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	var h = s.duplicate()
	h.border_color = UITheme.GOLD
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, s)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if on else Color("#d4d9ef"))

# ---------- the chosen entry ----------
func _fill_detail():
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var id = selected.get(kind, "")
	var e = codex.entry(kind, id)
	if e.is_empty():
		ui._add_label(_detail, "Choose an entry on the left.", 15, UITheme.DIM)
		return
	var d = codex.detail(kind, id)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	_detail.add_child(top)
	_picture(top, e)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	top.add_child(col)
	if not history.is_empty():
		var back = ui._add_button(col, "<  " + str(codex.entry(history[-1][0], history[-1][1]).get("name", "Back")), go_back)
		back.flat = true
		back.name = "CodexBack"
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.add_theme_color_override("font_color", UITheme.DIM)
	UITheme.caption(ui._add_label(col, "%s  -  %s" % [Codex.KIND_NAMES[kind].to_upper(), codex.pack_name(e["set"]).to_upper()], 12))
	var t = ui._add_label(col, e["name"].to_upper(), 24)
	UITheme.heading(t, 24, UITheme.GOLD, 3, 700)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var facts = [e["caption"]]
	if e["region"] != "" and kind != "regions" and not e["caption"].contains(e["region"]):
		facts.append(e["region"])
	ui._add_label(col, "  -  ".join(PackedStringArray(facts)), 13, UITheme.DIM)
	var rules = _rules_text(e)
	if rules != "":
		var r = ui._add_label(col, rules, 15)
		r.name = "CodexRules"
		if kind not in ["regions", "keywords"]:
			r.set_meta("ref_source", id)   # hover or hold the rules: the cards and keywords it names (ref_peek.gd)
			r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if str(d.get("lore", "")) != "":
		_section("Lore")
		var l = ui._add_label(_detail, str(d["lore"]), 15, Color("#d8cfae"))
		l.name = "CodexLore"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", _italic())
	if not d.get("where", []).is_empty():
		_section("Where to find it" if kind not in ["regions", "keywords"] else "Where it turns up")
		var w = ui._add_label(_detail, "\n".join(PackedStringArray(d["where"].map(func(x): return "-  " + str(x)))), 14)
		w.name = "CodexWhere"
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not d.get("related", []).is_empty():
		_section("See also")
		var flow = HFlowContainer.new()
		flow.name = "CodexRelated"
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		_detail.add_child(flow)
		var cards = HFlowContainer.new()   # related cards, champions and bosses as their cards (UI pass 32: a row of name chips)
		cards.name = "CodexRelatedCards"
		cards.add_theme_constant_override("h_separation", 10)
		cards.add_theme_constant_override("v_separation", 10)
		for r in d["related"]:
			if codex.entry(r[0], r[1]).is_empty():
				continue
			var info = _related_card(r[0], r[1])
			if not info.is_empty() and cards.get_child_count() < RELATED_CARDS_MAX:
				var size = RELATED_CARD_PHONE if UITheme.phone_pages else (RELATED_CARD * (1.25 if ui._content_w() >= 1500.0 else 1.0)).round()
				var w = ui._card_widget(cards, info, "", size, false, follow.bind(r[0], r[1]), str(r[2]))
				w.name = "CodexRelatedCard"
				w.set_meta("zoom_card", str(info.get("id", "")))
				w.tooltip_text = "%s: %s" % [Codex.KIND_NAMES.get(r[0], ""), str(r[2])]
				continue
			var b = ui._add_button(flow, str(r[2]), follow.bind(r[0], r[1]))
			UITheme.chip(b, false)
			b.tooltip_text = Codex.KIND_NAMES.get(r[0], "")
		if cards.get_child_count() > 0:
			_detail.add_child(cards)
			_detail.move_child(cards, flow.get_index())   # the cards first, the chips of keywords and regions under them
		else:
			cards.free()
		if flow.get_child_count() == 0:
			flow.queue_free()

const RELATED_CARD = Vector2(120, 168)
const RELATED_CARD_PHONE = Vector2(96, 134)
const RELATED_CARDS_MAX = 8

# The card to draw for a "See also" entry of `k` (cards, champions, bosses), or {} for kinds shown as chips.
func _related_card(k, id) -> Dictionary:
	var card = ""
	match k:
		"cards":
			card = str(id)
		"champions":
			card = str(ui.db.champions.get(id, {}).get("card", ""))
		"bosses":
			card = codex.boss_art_card(id)
	if card == "" or not ui.db.cards.has(card):
		return {}
	return ui._card_info(card)

func _section(title):
	var gap = Control.new()
	gap.custom_minimum_size.y = 4
	_detail.add_child(gap)
	_detail.add_child(UITheme.SectionTitle.new(title))

func _italic():
	var f = SystemFont.new()
	f.font_italic = true
	return f

func _rules_text(e) -> String:
	match kind:
		"cards":
			return codex.card_rules(e["id"])
		"champions":
			var ch = ui.db.champions[e["id"]]
			var c = ui.db.cards.get(ch.get("card", ""), {})
			return str(c.get("text", ""))
		"regions":
			return ""
	return e["text"]

func _picture(parent, e):
	var holder = Control.new()
	var size = Vector2(200, 280)
	var info = {}
	match kind:
		"cards":
			info = ui._card_info(e["id"])
		"champions":
			var card = str(ui.db.champions[e["id"]].get("card", ""))
			if ui.db.cards.has(card):
				info = ui._card_info(card)
		"bosses":
			var card = codex.boss_art_card(e["id"])
			if card != "":
				info = ui._card_info(card)
		"relics", "powers":
			size = Vector2(150, 150)
			info = {"art_only": true, "id": e["id"], "kind": "spell", "art_file": ArtFolder.find(kind, e["id"])}
		"keywords":
			var path = ArtFolder.keyword_icon(e["id"])
			if path != "":
				var tex = ui.CardWidget.texture(path)
				if tex != null:
					var r = TextureRect.new()
					r.texture = tex
					r.custom_minimum_size = Vector2(96, 96)
					r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					r.name = "CodexPicture"
					parent.add_child(r)
			return
		"regions":
			# the region's painted crest (its code-drawn crest where there is no painting)
			if RegionIcon.has_icon(e["name"]):
				var crest = RegionIcon.make(e["name"], 150, true)
				crest.name = "CodexPicture"
				parent.add_child(crest)
			return
	if not UITheme.phone_pages and ui._content_w() >= 1500.0:
		size = (size * 1.4).round()   # a wide PC page (UI pass 12): the picture was a small corner of an empty panel
	if info.is_empty():
		return
	holder.custom_minimum_size = size
	holder.name = "CodexPicture"
	parent.add_child(holder)
	var w = ui.CardWidget.new()
	w.custom_minimum_size = size
	w.size = size
	w.setup(info)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(w)

# ---------- actions ----------
func set_kind(k):
	kind = k
	filters = {"text": filters["text"], "sets": [], "regions": [], "rarities": [], "keywords": []}
	history = []
	show()

func set_text(t):
	filters["text"] = t
	_refill()

# tools/filter_shot.gd: type a search and pick a keyword as a player would, and open the drawer.
func filter_shot(text, kw, open_drawer):
	filters["text"] = text
	if kw != "":
		filters["keywords"] = [kw]
	bar.open = open_drawer
	show()

func toggle(key, value):
	if filters[key].has(value):
		filters[key].erase(value)
	else:
		filters[key].append(value)
	show()

func open(k, id):
	selected[k] = id
	if k != kind or _list == null or not is_instance_valid(_list):
		kind = k
		show()
		return
	if _list != null and is_instance_valid(_list):
		for b in _list.get_children():
			if b is Button:
				_row_style(b, b.get_meta("entry", "") == id)
		_fill_detail()

# "See also": jump to another entry (clearing filters that would hide it), remembering where you were.
func follow(k, id):
	history.append([kind, selected.get(kind, "")])
	if k != kind or not codex.filtered(k, filters).any(func(e): return e["id"] == id):
		kind = k
		filters = {"text": "", "sets": [], "regions": [], "rarities": [], "keywords": []}
	selected[k] = id
	show()

func go_back():
	if history.is_empty():
		return
	var last = history.pop_back()
	kind = last[0]
	selected[kind] = last[1]
	if not codex.filtered(kind, filters).any(func(e): return e["id"] == last[1]):
		filters = {"text": "", "sets": [], "regions": [], "rarities": [], "keywords": []}
	show()

# A list row's picture: the entry's art on the right part of the row, fading in from the words (vertex alphas, so it
# sits on any row colour). It asks for the picture only once its row is inside the list's scroll view, so 150 rows
# don't decode 150 pictures when the page opens.
class RowArt extends Control:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const SHARE = 0.46   # how much of the row's width it covers
	const ALPHA = 0.62
	var art_file = ""

	static func redraw_all(list):
		if list == null or not is_instance_valid(list):
			return
		for row in list.get_children():
			var a = row.get_node_or_null("CodexRowArt")
			if a != null:
				a.queue_redraw()

	func _on_screen() -> bool:
		var p = get_parent()
		while p != null and not (p is ScrollContainer):
			p = p.get_parent()
		return p == null or p.get_global_rect().intersects(get_global_rect())

	func _draw():
		if art_file == "" or size.x < 40 or not _on_screen():
			return
		var tex = CardWidget.texture_for(self, art_file, 224)
		if tex == null:
			return
		var w = size.x * SHARE
		var r = Rect2(Vector2(size.x - w - 2, 2), Vector2(w, size.y - 4))
		var ts = tex.get_size()
		var h = ts.x * r.size.y / max(1.0, r.size.x)   # a band across the picture, a little above its middle
		var v0 = clamp((ts.y - h) * 0.4 / ts.y, 0.0, 1.0)
		var v1 = clamp(v0 + h / ts.y, 0.0, 1.0)
		var pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var uvs = PackedVector2Array([Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1)])
		var clear = Color(1, 1, 1, 0.0)
		var lit = Color(1, 1, 1, ALPHA)
		draw_polygon(pts, PackedColorArray([clear, lit, lit, clear]), uvs, tex)
