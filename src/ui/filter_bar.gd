extends RefCounted
# The filter bar every card and entry list shares (2026-12-10, Thomas: "Can we have more filters such as keywords and
# search"): a search box that filters as you type, a FILTERS button that opens a drawer of chips (cost, type, rarity,
# region crests, set, and keywords as their icons, the most common ones in the list first), and a row of the filters
# that are on, each with its own x to take it off. Used by the card library, the deckbuilder's card pool, the run
# viewer (deck, powers, items) and the Codex.
# The owner keeps the filter dictionary (CardLibrary.blank() keys) and gives two callbacks: `changed` redraws the
# screen (a chip was tapped) and `results` refreshes only the list (typing), so the search box keeps its focus and the
# phone keyboard stays up. Which sections show comes from the `choices` the owner passes to build() each time.
# The rules (what matches) live in the owner's model: src/content/card_library.gd for cards.
const UITheme = preload("res://src/ui/ui_theme.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const KW_FIRST = 24          # keyword icons shown before "All keywords"
const TYPE_DELAY = 0.2       # seconds of no typing before the list follows the search box
const KIND_NAMES = {"champion": "Champions", "unit": "Units", "spell": "Spells", "landmark": "Landmarks", "equipment": "Equipment",
	"relic": "Relics", "power": "Powers", "set bonus": "Set bonuses", "deck bond": "Deck Bonds", "item": "Items"}
const SECTION_TITLES = {"costs": "COST", "kinds": "TYPE", "rarities": "RARITY", "regions": "REGION", "sets": "SET", "keywords": "KEYWORDS",
	"collectible": "COLLECTIBLE"}
const ORDER = ["costs", "kinds", "keywords", "regions", "rarities", "sets", "collectible"]
const DRAWER_ORDER = ["keywords", "costs", "kinds", "regions", "rarities", "sets", "collectible"]   # the drawer opens on keywords

var ui
var filters = {}
var changed = Callable()     # redraw the whole screen
var results = Callable()     # refresh only the list (typing); falls back to `changed`
var open = false             # the drawer is out ("top" layout)
var all_keywords = false     # every keyword, not only the first KW_FIRST
var search_box = null        # the LineEdit of the last build (tests type into it)
var drawer = null
var name_prefix = "Filter"
var _seq = 0
var _kw_names = {}           # keyword id -> name, from the last build

func _init(main_ui, filter_dict, on_change, on_results = Callable()):
	ui = main_ui
	filters = filter_dict
	changed = on_change
	results = on_results

# ---------- pure helpers (tested) ----------
# How many filters are on (the text is not counted: it shows in the box).
static func active_count(f) -> int:
	var n = 0
	for key in ["costs", "kinds", "rarities", "regions", "sets", "keywords"]:
		n += f.get(key, []).size()
	if str(f.get("keyword", "")) != "":
		n += 1
	if str(f.get("collectible", "all")) != "all":
		n += 1
	return n

# The filters that are on as [[key, value, label], ...] in section order, for the row of chips with an x.
static func active_chips(f, kw_names = {}) -> Array:
	var out = []
	for key in ORDER:
		match key:
			"collectible":
				if str(f.get("collectible", "all")) != "all":
					out.append(["collectible", "all", "Tokens" if f["collectible"] == "other" else "Collectible"])
			"keywords":
				if str(f.get("keyword", "")) != "":
					out.append(["keyword", f["keyword"], str(kw_names.get(f["keyword"], f["keyword"]))])
				for k in f.get("keywords", []):
					out.append(["keywords", k, str(kw_names.get(k, k))])
			_:
				for v in f.get(key, []):
					out.append([key, v, chip_label(key, v)])
	return out

static func chip_label(key, v) -> String:
	match key:
		"costs":
			return "Cost %s" % ("7+" if int(v) >= 7 else str(v))
		"kinds":
			return KIND_NAMES.get(str(v), str(v).capitalize())
		"rarities":
			return str(v).capitalize()
		"sets":
			return str(v).replace("_", " ").capitalize()
	return str(v)

# ---------- actions ----------
func toggle(key, value):
	if key == "keyword":
		filters["keyword"] = ""
	elif key == "collectible":
		filters["collectible"] = value
	else:
		if not filters.has(key):
			filters[key] = []
		if filters[key].has(value):
			filters[key].erase(value)
		else:
			filters[key].append(value)
	changed.call()

func clear():
	for key in ["costs", "kinds", "rarities", "regions", "sets", "keywords"]:
		if filters.has(key):
			filters[key] = []
	if filters.has("keyword"):
		filters["keyword"] = ""
	if filters.has("collectible"):
		filters["collectible"] = "all"
	filters["text"] = ""
	changed.call()

func toggle_open():
	open = not open
	changed.call()

func toggle_all_keywords():
	all_keywords = not all_keywords
	changed.call()

# Typing: the list follows once the typing stops for TYPE_DELAY (at once outside the scene tree, as in tests).
func type_text(t):
	filters["text"] = t
	_seq += 1
	var seq = _seq
	if search_box != null and is_instance_valid(search_box) and search_box.is_inside_tree():
		search_box.get_tree().create_timer(TYPE_DELAY).timeout.connect(func(): if seq == _seq: _follow_text())
	else:
		_follow_text()

func _follow_text():
	if results.is_valid():
		results.call()
	else:
		changed.call()

# ---------- drawing ----------
# choices: {costs: true, kinds: [ids], rarities: [ids], regions: [names], sets: [[id, name]], keywords: [[id, count]],
# collectible: true, placeholder: text, quick: [sections shown in the bar itself on PC], drawer_h: px}
# side = true: every section stays open under the search box (the library's PC column); else the "top" bar.
# choices.keywords may be a Callable returning that list: it is only called when the keyword chips are drawn (an
# open drawer, or the side layout), so a closed bar costs nothing to count.
func build(parent, choices, side = false) -> Control:
	_kw_names = {}
	if (side or open) and choices.get("keywords") is Callable:
		choices = choices.duplicate()
		choices["keywords"] = choices["keywords"].call()
	for k in filters.get("keywords", []) + ([filters["keyword"]] if str(filters.get("keyword", "")) != "" else []):
		_kw_names[k] = _kw_name(k)
	var col = VBoxContainer.new()
	col.name = name_prefix + "Bar"
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	var row = HFlowContainer.new() if side else HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	search_box = LineEdit.new()
	search_box.name = name_prefix + "Search"
	search_box.placeholder_text = str(choices.get("placeholder", "Search names, text and keywords"))
	search_box.tooltip_text = "Every word must appear in the name, rules text, keywords, region or type"
	search_box.text = str(filters.get("text", ""))
	search_box.clear_button_enabled = true
	search_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_box.custom_minimum_size = Vector2(180 if not UITheme.phone_pages else 150, 44 if UITheme.touch else 32)
	search_box.text_changed.connect(type_text)
	search_box.text_submitted.connect(func(t): filters["text"] = t; _seq += 1; _follow_text())
	row.add_child(search_box)
	if side:
		_active_row(col)
		for key in ORDER:
			if _has(choices, key):
				_section(col, key, choices)
		return col
	if not UITheme.phone_pages:
		for key in choices.get("quick", []):
			if _has(choices, key):
				_chips(row, key, choices, true)
	var n = active_count(filters)
	var fb = ui._add_button(row, ("FILTERS (%d)" % n) if n > 0 else "FILTERS", toggle_open)
	fb.name = name_prefix + "Toggle"
	fb.tooltip_text = "Keywords, cost, type, rarity and region"
	_small(fb)
	UITheme.chip(fb, open or n > 0)
	fb.custom_minimum_size.x = 0
	_active_row(col)
	if open:
		drawer = PanelContainer.new()
		drawer.name = name_prefix + "Drawer"
		drawer.add_theme_stylebox_override("panel", UITheme.glass())
		col.add_child(drawer)
		var scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var most = float(choices.get("drawer_h", 200 if UITheme.phone_pages else 280))
		scroll.custom_minimum_size.y = most
		drawer.add_child(scroll)
		var inner = VBoxContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("separation", 6)
		scroll.add_child(inner)
		for key in DRAWER_ORDER:
			if _has(choices, key) and (UITheme.phone_pages or not choices.get("quick", []).has(key)):
				_section(inner, key, choices)
		# no taller than its chips need (a short drawer for a few chips), at most `most`, scrolling past that
		inner.minimum_size_changed.connect(func(): if is_instance_valid(scroll): scroll.custom_minimum_size.y = min(most, inner.get_combined_minimum_size().y))
	else:
		drawer = null
	return col

# The filters that are on, each a chip with an x, then Clear all (nothing when no filter is on).
func _active_row(col):
	var on = active_chips(filters, _kw_names)
	if on.is_empty():
		return
	var flow = HFlowContainer.new()
	flow.name = name_prefix + "Active"
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	col.add_child(flow)
	for a in on:
		var b = ui._add_button(flow, a[2] + "  \u00d7", toggle.bind(a[0], a[1]))
		b.name = "%sOn_%s" % [name_prefix, str(a[1]).replace(":", "_")]
		b.tooltip_text = "Take this filter off"
		_small(b)
		UITheme.chip(b, true)
		b.custom_minimum_size.x = 0
		if a[0] in ["keywords", "keyword"]:
			_kw_icon(b, a[1])
		elif a[0] == "regions" and RegionIcon.has_icon(a[1]):
			b.icon = RegionIcon.texture(a[1])
			RegionIcon.size_icons(b, 18)
	_clear_button(flow)

func _has(choices, key) -> bool:
	if not choices.has(key):
		return false
	var v = choices[key]
	if v is Callable:
		return false
	if typeof(v) == TYPE_BOOL:
		return v
	return v.size() > 1 or (key == "keywords" and v.size() > 0) or not filters.get(key, []).is_empty()

func _section(parent, key, choices):
	UITheme.caption(ui._add_label(parent, SECTION_TITLES[key], 12))
	_chips(parent, key, choices, false)

func _chips(parent, key, choices, inline):
	var flow = parent
	if not inline:
		flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 4)
		parent.add_child(flow)
	match key:
		"costs":
			if inline:
				UITheme.caption(ui._add_label(flow, "COST", 12))
			for i in range(8):
				_chip(flow, "7+" if i == 7 else str(i), filters.get("costs", []).has(i), "costs", i).name = "%sCost_%d" % [name_prefix, i]
		"kinds", "rarities":
			for v in choices[key]:
				_chip(flow, chip_label(key, v), filters.get(key, []).has(v), key, v).name = "%s%s_%s" % [name_prefix, key.capitalize(), str(v).replace(" ", "_")]
		"sets":
			for s in choices["sets"]:
				_chip(flow, str(s[1]), filters.get("sets", []).has(s[0]), "sets", s[0])
		"regions":
			for r in choices["regions"]:
				var b = _chip(flow, "" if RegionIcon.has_icon(r) else str(r), filters.get("regions", []).has(r), "regions", r)
				b.name = "%sRegion_%s" % [name_prefix, RegionIcon.slug_of(r)]
				b.tooltip_text = str(r)
				if RegionIcon.has_icon(r):
					b.icon = RegionIcon.texture(r)
					RegionIcon.size_icons(b, 28 if UITheme.touch else 22)
					b.custom_minimum_size.x = 48 if UITheme.touch else 36
		"collectible":
			for opt in [["all", "All"], ["collectible", "Collectible"], ["other", "Tokens"]]:
				var b = ui._add_button(flow, opt[1], toggle.bind("collectible", opt[0]))
				_small(b)
				UITheme.chip(b, str(filters.get("collectible", "all")) == opt[0])
		"keywords":
			var list = choices["keywords"]
			var picked = filters.get("keywords", [])
			var shown = list if all_keywords else list.slice(0, KW_FIRST)
			var ids = shown.map(func(kc): return kc[0])
			for k in picked:   # a picked keyword always shows, even past the first few
				if not ids.has(k):
					shown = shown + [[k, 0]]
					ids.append(k)
			for kc in shown:
				var k = kc[0]
				var label = _kw_name(k) + (("  %d" % int(kc[1])) if int(kc[1]) > 0 and not UITheme.phone_pages else "")
				var b = _chip(flow, label, picked.has(k), "keywords", k)
				b.name = "%sKeyword_%s" % [name_prefix, str(k).replace(":", "_")]
				b.tooltip_text = "%s\n%s" % [_kw_name(k), str(ui.db.keywords.get(k, {}).get("text", ""))]
				_kw_icon(b, k)
			if list.size() > KW_FIRST:
				var more = ui._add_button(flow, "Fewer keywords" if all_keywords else "All keywords (%d)" % list.size(), toggle_all_keywords)
				more.name = name_prefix + "AllKeywords"
				_small(more)
				UITheme.chip(more, false)

func _chip(parent, text, on, key, value) -> Button:
	var b = ui._add_button(parent, text, toggle.bind(key, value))
	_small(b)
	UITheme.chip(b, on)
	b.custom_minimum_size.x = 0
	return b

func _clear_button(parent):
	var b = ui._add_button(parent, "Clear all", clear)
	b.name = name_prefix + "Clear"
	_small(b)
	UITheme.chip(b, false)
	b.custom_minimum_size.x = 0
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _kw_icon(b, k):
	var path = ArtFolder.keyword_icon(k)
	if path == "":
		return
	var tex = ui.CardWidget.texture(path)
	if tex != null:
		b.icon = tex
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 26 if UITheme.touch else 20)

func _kw_name(k) -> String:
	return str(ui.db.keywords.get(k, {}).get("name", k))

func _small(b):
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", UITheme.fs(12))
	b.custom_minimum_size = Vector2(0, 40 if UITheme.touch else 26)
