extends RefCounted
# The studio's CONTENT tab (Realmsworn 2.0, batch 6): everything the game holds at a glance, laid out
# like astralab's workshop home (panels with a spaced caption, a rule and a count; tiles of icons; a
# detail panel on the right that fills in when something is picked). Layout only: drawn in our own style.
# data() is pure (tested); build() makes the page inside the studio screen.

const Medal = preload("res://src/ui/stop_medal.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const StudioModel = preload("res://src/studio/studio_model.gd")

const TILE = 52          # region and keyword icon tiles
const KEYWORD_CELL = Vector2(76, 84)   # a keyword: its icon with its name under it
const TILE_GAP = 8
const TOP_H = 236        # the first row of panels
const DETAIL_W = 300
const PACK_LABELS = {"base": "Realmsworn", "custom": "Your pack"}

var studio            # the studio screen (src/ui/studio_screen.gd)
var picked = {}       # {"kind": "keyword"|"region"|"pack"|"subtype"|"word", "id": ...}
var detail = null     # the detail panel's content box (rebuilt on a pick)
var tiles = []        # every tile on the page (redrawn when the pick changes)
var _data = {}
var _data_db = null

func _init(studio_screen):
	studio = studio_screen

# ---------- data (pure) ----------
static func pack_of(id) -> String:
	var s = str(id)
	return s.get_slice(":", 0) if ":" in s else "base"

static func initials(name: String) -> String:
	var words = []
	for w in name.replace("-", " ").split(" ", false):
		if w.to_lower() in ["the", "of", "and"]:
			continue
		words.append(w)
	if words.is_empty():
		return "?"
	if words.size() == 1:
		return words[0].substr(0, 2).to_upper() if words[0].length() > 2 else words[0].to_upper()
	return (words[0].substr(0, 1) + words[1].substr(0, 1)).to_upper()

static func word_label(op: String) -> String:
	return op.replace("_", " ").capitalize()

# Every op name inside a JSON value (abilities, effects, nested lists), counted.
static func _count_ops(v, out: Dictionary):
	if typeof(v) == TYPE_DICTIONARY:
		if v.has("op") and typeof(v["op"]) == TYPE_STRING:
			out[v["op"]] = int(out.get(v["op"], 0)) + 1
		for k in v:
			if typeof(v[k]) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_count_ops(v[k], out)
	elif typeof(v) == TYPE_ARRAY:
		for x in v:
			if typeof(x) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_count_ops(x, out)

# What the tab shows: regions, packs, subtypes, keywords, effect words and your pack's counts.
# pack_names: pack id -> display name (the pack manifests); your_pack: the studio pack's tables.
static func data(db, pack_names = {}, your_pack = {}) -> Dictionary:
	var regions = {}
	var packs = {}
	var sub_use = {}
	var kw_use = {}
	var ops = {}
	for id in db.champions:
		var r = str(db.champions[id].get("region", ""))
		if r != "":
			if not regions.has(r):
				regions[r] = {"id": r, "name": r, "champions": 0, "cards": 0}
			regions[r]["champions"] += 1
	for id in db.cards:
		var c = db.cards[id]
		var r = str(c.get("region", ""))
		if r != "" and regions.has(r):
			regions[r]["cards"] += 1
		for kw in c.get("keywords", []):
			kw_use[str(kw)] = int(kw_use.get(str(kw), 0)) + 1
		for s in c.get("subtypes", []):
			sub_use[str(s)] = int(sub_use.get(str(s), 0)) + 1
		_count_ops(c.get("abilities", []), ops)
	for table in [db.powers, db.relics, db.items]:
		for id in table:
			_count_ops(table[id].get("abilities", table[id].get("effects", [])), ops)
	for table_name in ["cards", "champions", "relics", "powers", "items", "keywords", "adventures"]:
		var table = db.get(table_name)
		for id in table:
			var p = pack_of(id)
			if not packs.has(p):
				packs[p] = {"id": p, "name": str(pack_names.get(p, PACK_LABELS.get(p, p.capitalize()))), "counts": {}, "total": 0}
			packs[p]["counts"][table_name] = int(packs[p]["counts"].get(table_name, 0)) + 1
			packs[p]["total"] += 1
	var out = {"regions": [], "packs": [], "subtypes": [], "keywords": [], "words": [], "yours": {}, "your_total": 0}
	var names = regions.keys()
	names.sort()
	for r in names:
		out["regions"].append(regions[r])
	var pids = packs.keys()
	pids.sort_custom(func(a, b): return [a != "base", a] < [b != "base", b])
	for p in pids:
		packs[p]["initials"] = initials(packs[p]["name"])
		out["packs"].append(packs[p])
	var subs = db.subtypes.keys()
	subs.sort()
	for s in subs:
		var e = db.subtypes[s]
		var nm = str(e.get("name", s.capitalize()))
		out["subtypes"].append({"id": s, "name": nm, "text": str(e.get("text", "")), "units": int(sub_use.get(s, 0)),
			"initials": nm.substr(0, 3).to_upper()})
	var kws = db.keywords.keys()
	kws.sort_custom(func(a, b): return [str(db.keywords[a].get("name", a)).to_lower(), a] < [str(db.keywords[b].get("name", b)).to_lower(), b])
	for k in kws:
		var e = db.keywords[k]
		var p = pack_of(k)
		out["keywords"].append({"id": k, "name": str(e.get("name", k)), "text": str(e.get("text", "")), "pack": p,
			"pack_name": str(pack_names.get(p, PACK_LABELS.get(p, p.capitalize()))), "cards": int(kw_use.get(k, 0))})
	var words = Vocab.OPS.keys()
	words.sort_custom(func(a, b): return [-int(ops.get(a, 0)), a] < [-int(ops.get(b, 0)), b])
	for op in words:
		out["words"].append({"id": op, "name": word_label(op), "text": str(Vocab.OPS[op].get("text", "")), "uses": int(ops.get(op, 0))})
	for k in StudioModel.KINDS:
		var n = your_pack.get(k, {}).size()
		out["yours"][k] = n
		out["your_total"] += n
	return out

static func plain_template(text: String) -> String:
	var re = RegEx.new()
	re.compile("\\{([a-z_]+)\\}")
	var out = text
	for m in re.search_all(text):
		out = out.replace(m.get_string(0), "<" + m.get_string(1).replace("_", " ") + ">")
	return out

func _pack_names() -> Dictionary:
	var names = {}
	if studio.ui.packs != null:
		for s in studio.ui.packs.pack_ids():
			var info = studio.ui.packs.manifest(s)
			if typeof(info) == TYPE_DICTIONARY and str(info.get("name", "")) != "":
				names[s] = str(info["name"])
	return names

func current() -> Dictionary:
	if _data.is_empty() or _data_db != studio.db():
		_data = data(studio.db(), _pack_names(), studio.model.pack)
		_data_db = studio.db()
	else:   # your pack changes without a reload
		_data["yours"] = {}
		_data["your_total"] = 0
		for k in StudioModel.KINDS:
			_data["yours"][k] = studio.model.pack.get(k, {}).size()
			_data["your_total"] += _data["yours"][k]
	return _data

# ---------- page ----------
func build(page):
	var d = current()
	tiles = []
	var cols = HBoxContainer.new()
	cols.name = "StudioOverview"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	page.add_child(cols)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	cols.add_child(left)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.custom_minimum_size.y = TOP_H
	left.add_child(top)
	var g = _tile_panel(top, "Regions", d["regions"].size(), "OverRegions")
	for r in d["regions"]:
		_tile(g, "hex", "region", r["id"], "", r["name"] + "\n%d champions, %d cards" % [r["champions"], r["cards"]])
	g = _tile_panel(top, "Packs", d["packs"].size(), "OverPacks")
	# packs and subtypes by their full names (UI review 2026-12-11: "RE", "OE", "ACO", "ALI" told a reader nothing)
	for p in d["packs"]:
		_tile(g, "pill", "pack", p["id"], p["name"], p["name"])
	g = _tile_panel(top, "Subtypes", d["subtypes"].size(), "OverSubtypes")
	for s in d["subtypes"]:
		_tile(g, "pill", "subtype", s["id"], s["name"], s["name"])
	_yours_panel(top, d)
	var bottom = HBoxContainer.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.add_theme_constant_override("separation", 14)
	left.add_child(bottom)
	g = _tile_panel(bottom, "Keywords", d["keywords"].size(), "OverKeywords", 1.0)
	var add = studio.get_script().AddTile.new()
	add.name = "OverNewKeyword"
	add.custom_minimum_size = Vector2(TILE, TILE)
	add.tooltip_text = "Make a new keyword"
	add.pressed.connect(new_keyword)
	g.add_child(add)
	for k in d["keywords"]:
		var tip = k["name"] + ("\n" + k["text"] if k["text"] != "" else "") + "\nFrom " + k["pack_name"]
		var kt = _tile(g, "square", "keyword", k["id"], "", tip)
		kt.caption = str(k["name"])   # its name under the icon: a wall of 300 icons can't be read by tooltips alone
		kt.custom_minimum_size = Vector2(KEYWORD_CELL.x, KEYWORD_CELL.y)
	var words = _panel(bottom, "Effect words", d["words"].size(), "OverWords", 1.15)
	var flow = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	words.add_child(flow)
	for w in d["words"]:
		var b = Button.new()
		b.text = w["name"]
		b.name = "Word_" + w["id"]
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = plain_template(w["text"])
		b.set_meta("sfx", "select")
		UITheme.chip(b, picked == {"kind": "word", "id": w["id"]})
		b.pressed.connect(pick.bind("word", w["id"]))
		flow.add_child(b)
	var right = PanelContainer.new()
	right.name = "OverDetail"
	right.custom_minimum_size.x = DETAIL_W
	right.add_theme_stylebox_override("panel", UITheme.panel_box())
	cols.add_child(right)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	right.add_child(detail)
	_fill_detail()

# A panel with a caption, a thin rule and a count (astralab's panel header), holding a scroll box.
func _panel(parent, title, count, node_name, stretch = 1.0):
	var panel = PanelContainer.new()
	panel.name = node_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = stretch
	panel.add_theme_stylebox_override("panel", UITheme.panel_box())
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	UITheme.caption(studio.ui._add_label(head, title.to_upper(), 13), UITheme.GOLD)
	var rule = Rule.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.custom_minimum_size = Vector2(16, 18)
	head.add_child(rule)
	var n = studio.ui._add_label(head, str(count), 13)
	UITheme.heading(n, 13, UITheme.GOLD, 1, 700)
	var scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var inner = VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	return inner

func _tile_panel(parent, title, count, node_name, stretch = 1.0):
	var inner = _panel(parent, title, count, node_name, stretch)
	var flow = HFlowContainer.new()
	flow.name = "Tiles"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", TILE_GAP)
	flow.add_theme_constant_override("v_separation", TILE_GAP)
	inner.add_child(flow)
	return flow

func _tile(parent, shape, what, id, text, tip):
	var t = Tile.new()
	t.shape = shape
	t.what = what
	t.id = str(id)
	t.label = text
	t.owner_page = self
	t.name = "%s_%s" % [what.capitalize(), str(id).replace(":", "_").replace(" ", "_")]
	t.tooltip_text = tip
	t.set_meta("sfx", "select")
	if shape == "pill":
		t.custom_minimum_size = Vector2(Tile.pill_width(text), 30)
	if what == "keyword":
		t.icon_path = ArtFolder.keyword_icon(id)
	t.pressed.connect(pick.bind(what, str(id)))
	parent.add_child(t)
	tiles.append(t)
	return t

# Your pack: how many entries of each kind you made; each opens its tab.
func _yours_panel(parent, d):
	var inner = _panel(parent, "Your pack", d["your_total"], "OverYours")
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	inner.add_child(grid)
	for k in StudioModel.KINDS:
		var b = Button.new()
		b.name = "Yours_" + k
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%s  %d" % [studio.get_script().KIND_LABELS[k], d["yours"][k]]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Open the %s tab" % studio.get_script().KIND_LABELS[k]
		UITheme.chip(b, d["yours"][k] > 0)
		b.pressed.connect(studio.select_kind.bind(k))
		grid.add_child(b)

func pick(what, id):
	picked = {"kind": what, "id": str(id)}
	for t in tiles:
		if is_instance_valid(t):
			t.queue_redraw()
	_fill_detail()

func new_keyword():
	studio.select_kind("keywords")
	studio.on_new()

func open_keyword(id):
	studio.select_kind("keywords")
	if studio.model.get_entry("keywords", id) != null:
		studio.select_entry(id)

func _fill_detail():
	if detail == null or not is_instance_valid(detail):
		return
	for c in detail.get_children():
		detail.remove_child(c)
		c.queue_free()
	var d = current()
	var entry = _find(d, picked)
	if entry.is_empty():
		var pic = Medal.Sign.new()
		pic.kind = "upgrade"
		pic.custom_minimum_size = Vector2(84, 84)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		detail.add_child(pic)
		var hint = studio.ui._add_label(detail, "Pick an item, or + to make one", 14, Color("#aab2d4"))
		hint.name = "OverHint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		return
	var kind_names = {"keyword": "KEYWORD", "region": "REGION", "pack": "PACK", "subtype": "SUBTYPE", "word": "EFFECT WORD"}
	UITheme.caption(studio.ui._add_label(detail, kind_names[picked["kind"]], 12))
	if picked["kind"] != "word":
		var big = Tile.new()
		big.shape = {"keyword": "square", "region": "hex", "pack": "circle", "subtype": "trap"}[picked["kind"]]
		big.what = picked["kind"]
		big.id = picked["id"]
		big.label = str(entry.get("initials", ""))
		big.big = true
		big.custom_minimum_size = Vector2(84, 84)
		big.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if picked["kind"] == "keyword":
			big.icon_path = ArtFolder.keyword_icon(picked["id"])
		detail.add_child(big)
	var title = studio.ui._add_label(detail, str(entry["name"]), 22)
	title.name = "OverTitle"
	UITheme.heading(title, 22, UITheme.GOLD_BRIGHT, 2, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lines = []
	match picked["kind"]:
		"keyword":
			lines = [entry["text"], "From " + entry["pack_name"], "On %d cards" % entry["cards"]]
		"region":
			lines = ["%d champions" % entry["champions"], "%d cards" % entry["cards"]]
		"pack":
			for k in ["cards", "champions", "relics", "powers", "items", "keywords", "adventures"]:
				if int(entry["counts"].get(k, 0)) > 0:
					lines.append("%d %s" % [entry["counts"][k], k])
		"subtype":
			lines = [entry["text"], "%d units" % entry["units"]]
		"word":
			lines = [plain_template(entry["text"]), "Used %d times in abilities" % entry["uses"]]
	for i in range(lines.size()):
		if str(lines[i]) == "":
			continue
		var l = studio.ui._add_label(detail, str(lines[i]), 14 if i == 0 else 13, UITheme.TEXT if i == 0 else Color("#aab2d4"))
		l.name = "OverLine%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if picked["kind"] == "keyword":
		var b = studio._bar(detail, "Open in editor", open_keyword.bind(picked["id"]))
		b.name = "OverOpen"
		b.tooltip_text = "Open it in the Keywords tab (Duplicate there copies a game keyword into your pack)"

static func _find(d, p) -> Dictionary:
	if p.is_empty():
		return {}
	var lists = {"keyword": "keywords", "region": "regions", "pack": "packs", "subtype": "subtypes", "word": "words"}
	for e in d.get(lists.get(p["kind"], ""), []):
		if str(e["id"]) == str(p["id"]):
			return e
	return {}

# The thin line between a panel's caption and its count.
class Rule extends Control:
	func _draw():
		var y = size.y / 2.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(UITheme.GOLD, 0.3), 1.0)

# One tile: a hexagon (region badge), circle (pack), trapezoid (subtype) or rounded square (keyword icon).
class Tile extends Button:
	var shape = "square"
	var what = ""
	var id = ""
	var label = ""
	var caption = ""   # a name drawn under a square tile's icon (keywords)
	var icon_path = ""
	var big = false
	var owner_page = null
	var _tex = null
	func _init():
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(52, 52)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func is_picked() -> bool:
		return owner_page != null and owner_page.picked == {"kind": what, "id": id}
	func _draw():
		var on = is_picked() or (not big and is_hovered())
		var rim = UITheme.GOLD if on else Color(0.80, 0.82, 0.92, 0.45)
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 2.0
		match shape:
			"pill":
				var sb = StyleBoxFlat.new()
				sb.bg_color = Color("#0f1538") if not on else Color("#232a5c")
				sb.border_color = rim
				sb.set_border_width_all(1)
				sb.set_corner_radius_all(int(size.y / 2))
				sb.anti_aliasing = true
				draw_style_box(sb, Rect2(Vector2(1, 1), size - Vector2(2, 2)))
				var f = UITheme.ui_font(600, 0)
				if f == null:
					f = ThemeDB.fallback_font
				var sz = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_FONT)
				draw_string(f, Vector2((size.x - sz.x) / 2.0, size.y / 2.0 + PILL_FONT * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_FONT,
					Color("#f6ecd0") if on else Color("#d8dcea"))
			"hex":
				CardWidget.region_badge(self, c, r * 0.92, id)
				if on:
					var pts = PackedVector2Array()
					for i in range(7):
						var a = PI / 6.0 + i * PI / 3.0
						pts.append(c + Vector2(cos(a), sin(a)) * (r + 1.0))
					draw_polyline(pts, rim, 2.0, true)
			"circle":
				draw_circle(c, r, Color("#0d1233"))
				draw_arc(c, r, 0, TAU, 48, rim, 2.0 if on else 1.4, true)
				_text(c, label, int(r * 0.62))
			"trap":
				var w = r * 1.8
				var h = r * 1.15
				var top_inset = w * 0.12
				var pts = PackedVector2Array([c + Vector2(-w / 2, -h / 2), c + Vector2(w / 2, -h / 2),
					c + Vector2(w / 2 - top_inset, h / 2), c + Vector2(-w / 2 + top_inset, h / 2)])
				draw_colored_polygon(pts, Color("#1a2350") if not on else Color("#2a2f5a"))
				pts.append(pts[0])
				draw_polyline(pts, rim, 1.4, true)
				_text(c, label, int(r * (0.42 if label.length() > 2 else 0.5)))
			_:
				var box = Rect2(Vector2(2, 2), size - Vector2(4, 4))
				if caption != "":   # the icon in a square at the top, the name under it
					var side = min(size.x, size.y - 22.0)
					box = Rect2(Vector2((size.x - side) / 2.0 + 2, 2), Vector2(side - 4, side - 4))
					_caption(caption, size.y - 6.0)
				if what == "keyword" and icon_path != "":   # its sign on a medal, as the Codex shows it
					if _tex == null:
						_tex = CardWidget.texture(icon_path)
					_sign(box.get_center(), min(box.size.x, box.size.y) / 2.0, UITheme.GOLD_BRIGHT if on else UITheme.GOLD)
					return
				var sb = StyleBoxFlat.new()
				sb.bg_color = Color("#0f1538") if not on else Color("#1c2250")
				sb.border_color = rim
				sb.set_border_width_all(2 if on else 1)
				sb.set_corner_radius_all(6)
				sb.corner_detail = 1
				sb.anti_aliasing = true
				draw_style_box(sb, box)
				if _tex == null and icon_path != "":
					_tex = CardWidget.texture(icon_path)
				if _tex != null:
					var inset = box.size.x * 0.16
					draw_texture_rect(_tex, Rect2(box.position + Vector2(inset, inset), box.size - Vector2(inset, inset) * 2), false)
				else:
					_text(c, label if label != "" else "?", int(r * 0.6))
	const PILL_FONT = 12
	static func pill_width(t: String) -> float:
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		return ceil(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_FONT).x) + 24.0
	# A keyword's name under its icon: shrunk to fit the cell, else cut with "…".
	func _sign(c, r, rim):
		var band = max(2.5, r * 0.10)
		Medal.draw(self, c, r, band, rim, Color("#0b1230"))
		if _tex == null:
			return
		var pts = PackedVector2Array(Medal.round_pts(Vector2.ZERO, 1.0, 32))
		var uvs = PackedVector2Array()
		for i in range(pts.size()):
			uvs.append(Vector2(0.5, 0.5) + pts[i] * 0.44)
			pts[i] = c + pts[i] * (r - band - 1.0)
		draw_colored_polygon(pts, Color.WHITE, uvs, _tex)
	func _caption(t: String, base_y: float):
		var f = ThemeDB.fallback_font
		var fs = 11
		while fs > 9 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 2:
			fs -= 1
		var shown = t
		while shown.length() > 1 and f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 2:
			shown = shown.substr(0, shown.length() - 2).strip_edges() + "…"
		var w = f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) / 2.0, base_y), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color("#f6ecd0") if is_picked() else Color("#c4cae0"))
	func _text(c, t, fsize):
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var sz = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		draw_string(f, c + Vector2(-sz.x / 2.0, fsize * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#f6ecd0"))
