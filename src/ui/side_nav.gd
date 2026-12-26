extends RefCounted
# PoC-style section list down the left of a hub page (2026-12-08, Thomas: "this is the design i am after for both pc
# and phone"; his complaint was "tabs in tabs in tabs"). One column of section rows; the open section shows its own
# parts as indented rows under it, so a hub never needs a second strip of tabs. Used by Collection (cards, looks,
# pets, treasures, codex, weekly cache), Quests, Battles and Settings through MenuScreens.hub_page; the champion page
# draws its own list in the same style (MenuScreens._champion_nav).
#
# entries: [{id, title, call: Callable, tip?, name?, kids?: [{id, title, call, tip?, name?}]}]
# Rows are named Section_<id> and SectionKid_<id> unless the entry names itself ("name"). Row text is the title as
# written (tools find buttons by their words); the font is the display face, so it reads as engraved caps.
const UITheme = preload("res://src/ui/ui_theme.gd")

const NAV_W = 210
const BAR_TAB_PAD = 15.0   # room on each side of a tab's words in the title bar
const PHONE_NAV_W = 184

# Builds the list in `parent` and returns {"nav": the panel, "list": the rows' column, "foot": a column under the
# rows for a page's own buttons (Restore defaults...)}.
static func build(ui, parent, entries, active, active_kid = "") -> Dictionary:
	if UITheme.upright and UITheme.phone_pages:
		return _strip(ui, parent, entries, active, active_kid)
	var panel = PanelContainer.new()
	panel.name = "SideNav"
	panel.custom_minimum_size.x = PHONE_NAV_W if UITheme.phone_pages else NAV_W
	var sb = StyleBoxFlat.new()
	sb.bg_color = UITheme.SURFACE
	sb.set_corner_radius_all(12)
	sb.corner_detail = 1
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var scroll = ScrollContainer.new()
	scroll.name = "SideNavScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list = VBoxContainer.new()
	list.name = "SideNavList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	for e in entries:
		var on = str(e["id"]) == str(active)
		var b = row(ui, list, str(e["title"]), on, e["call"], false)
		b.name = str(e.get("name", "Section_" + str(e["id"])))
		if int(e.get("badge", 0)) > 0:
			b.add_child(Badge.new().setup(int(e["badge"])))
			for st in ["normal", "hover"]:
				b.get_theme_stylebox(st).content_margin_right = Badge.ROOM
		if e.has("tip"):
			b.tooltip_text = str(e["tip"])
		if on:
			for k in e.get("kids", []):
				var kb = row(ui, list, str(k["title"]), str(k["id"]) == str(active_kid), k["call"], true)
				kb.name = str(k.get("name", "SectionKid_" + str(k["id"])))
				if k.has("tip"):
					kb.tooltip_text = str(k["tip"])
	var foot = VBoxContainer.new()
	foot.name = "SideNavFoot"
	foot.add_theme_constant_override("separation", 6)
	col.add_child(foot)
	return {"nav": panel, "list": list, "foot": foot}

# A hub's sections as tabs (2026-12-22, UI overhaul: beside the navigation bar a second column of rows took a fifth of
# every page). They stand in the title bar `top` after the title when `room` holds them all, else in a row of their
# own under it (`page`); the open section's parts are pills over its content (`parent`). Same names and words as the
# column. "foot" is the end of the tab row, for a page's own button.
static func bar(ui, top, page, parent, entries, active, active_kid, room: float) -> Dictionary:
	var inline = tabs_width(entries, active) <= room
	var line = HBoxContainer.new()
	line.name = "HubTabs"
	line.add_theme_constant_override("separation", 0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(top if inline else page).add_child(line)
	var list = HBoxContainer.new() if inline or not UITheme.phone_pages else HFlowContainer.new()
	list.name = "SideNavList"
	for k in ["separation", "h_separation", "v_separation"]:
		list.add_theme_constant_override(k, 2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(list)
	var kids = []
	for e in entries:
		var on = str(e["id"]) == str(active)
		var b = ui._add_button(list, str(e["title"]), e["call"])
		b.name = str(e.get("name", "Section_" + str(e["id"])))
		b.tooltip_text = str(e.get("tip", ""))
		bar_tab(b, on)
		if int(e.get("badge", 0)) > 0:
			b.add_child(Badge.new().setup(int(e["badge"])))
			for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
				b.get_theme_stylebox(st).content_margin_right = Badge.ROOM
		if on:
			kids = e.get("kids", [])
	even_rows(list, ui._content_w() - 8.0)
	if not kids.is_empty() and parent != null:
		var pills = HFlowContainer.new()
		pills.name = "SideNavKids"
		pills.add_theme_constant_override("h_separation", 6)
		pills.add_theme_constant_override("v_separation", 6)
		parent.add_child(pills)
		for k in kids:
			var kb = ui._add_button(pills, str(k["title"]), k["call"])
			kb.name = str(k.get("name", "SectionKid_" + str(k["id"])))
			kb.tooltip_text = str(k.get("tip", ""))
			kb.set_meta("chip", true)
			UITheme.chip(kb, str(k["id"]) == str(active_kid))
	var foot = HBoxContainer.new()
	foot.name = "SideNavFoot"
	foot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(foot)
	return {"nav": line, "list": list, "foot": foot}

static func _bar_font(on) -> Font:
	return UITheme.ui_font(600 if on else 500, 1)

# How wide the tabs are together (their words, the room round them and the badges).
static func tabs_width(entries, active) -> float:
	var w = 0.0
	for e in entries:
		var f = _bar_font(str(e["id"]) == str(active))
		if f == null:
			f = ThemeDB.fallback_font
		w += ceil(f.get_string_size(str(e["title"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.fs(15)).x) + BAR_TAB_PAD * 2.0 + 2.0
		if int(e.get("badge", 0)) > 0:
			w += Badge.ROOM - BAR_TAB_PAD
	return w

# One tab: its words in caps, the open one bright over a gold line, the others quiet until the pointer is on them.
static func bar_tab(b, on):
	b.text = b.text.to_upper()
	b.set_meta("chip", true)
	b.set_meta("sfx", "tab")
	b.set_meta("no_lift", true)
	b.custom_minimum_size = Vector2(0, 46 if UITheme.phone_pages else 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f = _bar_font(on)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", UITheme.fs(15))
	for c in ["font_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE if on else UITheme.DIM)
	for c in ["font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	for st in ["normal", "pressed", "focus", "disabled", "hover", "hover_pressed"]:
		var s = StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.06) if st.begins_with("hover") and not on else Color(0, 0, 0, 0)
		s.border_color = UITheme.GOLD
		s.border_width_bottom = 3 if on else 0
		s.corner_radius_top_left = 6
		s.corner_radius_top_right = 6
		s.content_margin_left = BAR_TAB_PAD
		s.content_margin_right = BAR_TAB_PAD
		b.add_theme_stylebox_override(st, s)

# The upright phone layout (600 wide): the same rows in a strip across the top of the page that scrolls sideways
# (a finger drag), the open section's parts in a second strip under it, and the foot (a page's own buttons) after
# them. Same names and words as the column, so tools and tests find the rows either way.
static func _strip(ui, parent, entries, active, active_kid) -> Dictionary:
	var panel = PanelContainer.new()
	panel.name = "SideNav"
	var sb = StyleBoxFlat.new()
	sb.bg_color = UITheme.SURFACE
	sb.set_corner_radius_all(12)
	sb.corner_detail = 1
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var kids = []
	var list = _strip_row(col, "SideNavScroll", "SideNavList")
	for e in entries:
		var on = str(e["id"]) == str(active)
		var b = row(ui, list, str(e["title"]) + ("  (%d %s)" % [int(e["badge"]), e.get("badge_word", "new")] if int(e.get("badge", 0)) > 0 else ""), on, e["call"], false)
		b.name = str(e.get("name", "Section_" + str(e["id"])))
		strip_tab(b, on)
		if e.has("tip"):
			b.tooltip_text = str(e["tip"])
		if on:
			kids = e.get("kids", [])
	even_rows(list, ui._content_w() - 8.0)
	if not kids.is_empty():
		var kid_list = _strip_row(col, "SideNavKidScroll", "SideNavKids")
		for k in kids:
			var kb = row(ui, kid_list, str(k["title"]), str(k["id"]) == str(active_kid), k["call"], true)
			kb.name = str(k.get("name", "SectionKid_" + str(k["id"])))
			strip_tab(kb, str(k["id"]) == str(active_kid), true)
			if k.has("tip"):
				kb.tooltip_text = str(k["tip"])
	var foot = HFlowContainer.new()
	foot.name = "SideNavFoot"
	foot.add_theme_constant_override("h_separation", 6)
	foot.add_theme_constant_override("v_separation", 6)
	col.add_child(foot)
	return {"nav": panel, "list": list, "foot": foot}

# The rows wrap onto a second line instead of running off the right edge (UI review 2026-12-11: "ACCESSIBILIT",
# "CONT" and "RUN C" were cut at the edge, with nothing to say more rows hid there).
static func _strip_row(col, scroll_name, list_name) -> Container:
	var scroll = ScrollContainer.new()
	scroll.name = scroll_name
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list = HFlowContainer.new()
	list.name = list_name
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 2)
	list.add_theme_constant_override("v_separation", 2)
	scroll.add_child(list)
	return list

# A strip that needs a second line shares its tabs evenly (clean-up 2026-12-23: "Weekly Cache" stood alone under seven
# others). A tab asks for just enough width that no line takes more than its share.
static func even_rows(list, room: float):
	var tabs = list.get_children()
	var total = -2.0
	for b in tabs:
		total += b.get_combined_minimum_size().x + 2.0
	if total <= room or tabs.is_empty():
		return
	var lines = ceil(total / room)
	var share = ceil(tabs.size() / lines)
	for b in tabs:
		b.custom_minimum_size.x = max(b.custom_minimum_size.x, floor(room / (share + 1.0)) + 1.0)

# UI pass 69: a row of an upright strip is a tab: its words centred, letters closed up a step (a fifth tab of the
# adventure options fitted the first line), the open one marked by a gold line under it instead of the column's
# bar on its left, and the tabs of each line share its width, so a wrapped strip reads as an even bar of tabs
# rather than words from the left with a ragged end.
static func strip_tab(b, on, kid = false):
	strip_button(b)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f = UITheme.ui_font(600 if on else 400, 1)
	if f != null:
		b.add_theme_font_override("font", f)
	for name in ["normal", "pressed", "focus", "disabled", "hover", "hover_pressed"]:
		var st = b.get_theme_stylebox(name)
		if st is StyleBoxFlat:
			st = st.duplicate()
			st.border_width_left = 0
			st.border_width_bottom = 2 if on else (1 if name.begins_with("hover") else 0)
			st.content_margin_left = 8
			st.content_margin_right = 8
			b.add_theme_stylebox_override(name, st)

# Less air beside the words, for a strip with many tabs (the champion page's eight on an upright phone).
static func slim(b):
	b.custom_minimum_size.x = 0
	for name in ["normal", "pressed", "focus", "disabled", "hover", "hover_pressed"]:
		var st = b.get_theme_stylebox(name)
		if st is StyleBoxFlat:
			st.content_margin_left = 3
			st.content_margin_right = 3

# A strip's buttons are as wide as their words (a row in a sideways strip never trims them).
static func strip_button(b):
	b.clip_text = false
	b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING

# One row: a flat, left-aligned button in the display face; the open one is gold with a gold bar on its left.
static func row(ui, parent, text, on, callback, kid = false) -> Button:
	var b = ui._add_button(parent, text, callback)
	b.set_meta("chip", true)    # phones: slim rows (a list of 56 px buttons ran off a phone's screen)
	b.set_meta("sfx", "tab")
	b.flat = false
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, (36 if kid else 44) if UITheme.phone_pages else (32 if kid else 40))
	if parent is HFlowContainer:
		strip_button(b)   # a row in an upright strip or its foot is as wide as its words ("Champion page" showed "CH")
	# a long name (ACCESSIBILITY on phones) closes up its letters rather than end in "..." (UI pass 10)
	var tight = str(text).length() >= (12 if UITheme.phone_pages else 15)   # (PC: COSMETICS (8 NEW))
	var f = UITheme.ui_font(600 if on else 400, 0 if tight else 1)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", UITheme.fs((14 if kid else 15) if tight else (15 if kid else 17)))
	var colour = UITheme.GOLD_BRIGHT if on else (UITheme.DIM if kid else UITheme.TEXT)
	for c in ["font_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, colour)
	b.add_theme_color_override("font_hover_color", UITheme.GOLD_BRIGHT)
	b.add_theme_color_override("font_hover_pressed_color", UITheme.GOLD_BRIGHT)
	var st = StyleBoxFlat.new()
	st.bg_color = Color(UITheme.CHOSEN_FILL, 0.9) if on else Color(0, 0, 0, 0)
	st.border_color = UITheme.GOLD if on else Color(0, 0, 0, 0)
	st.border_width_left = 3
	st.set_corner_radius_all(8)
	st.corner_detail = 1
	st.content_margin_left = 26 if kid else 12
	st.content_margin_right = 6
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	var hover = st.duplicate()
	hover.bg_color = Color(UITheme.CHOSEN_FILL.lightened(0.05), 0.95) if on else Color(UITheme.GOLD, 0.07)
	hover.border_color = UITheme.GOLD if on else Color(UITheme.GOLD, 0.45)
	for s in ["normal", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	return b

# A count of new things on a list row (UI pass 24: "COSMETICS (11 NEW)" ran into "..." on a phone): a small gold
# disc with the number at the row's right end; the strips of an upright phone keep the words in the title instead.
class Badge extends Control:
	const ROOM = 34.0   # the row's right margin while it carries one
	var count = 0
	func setup(n: int) -> Control:
		name = "NewBadge"
		count = n
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		anchor_left = 1.0
		anchor_right = 1.0
		anchor_top = 0.5
		anchor_bottom = 0.5
		offset_left = -30.0
		offset_right = -6.0
		offset_top = -11.0
		offset_bottom = 11.0
		tooltip_text = "%d new" % n
		return self
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		var sb = StyleBoxFlat.new()
		sb.bg_color = UITheme.GOLD
		sb.set_corner_radius_all(int(size.y / 2.0))
		draw_style_box(sb, r)
		var f = UITheme.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = 12
		var t = str(count) if count < 100 else "99+"
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) / 2.0, size.y / 2.0 + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1a1206"))
