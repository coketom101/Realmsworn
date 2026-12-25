extends RefCounted
# Choosing one of a champion's star sets (2026-12-24, src/progression/star_sets.gd): the button that names the set in play
# (on the champion page and the star map) and the panel it opens. The panel shows one set at a time, all of it: how it
# plays, how the sets are rated, the cards it puts into the starting deck and takes out, and its six stars and bonus stars in full words, so sets
# can be compared before one is chosen. Nothing changes until PLAY THIS SET is pressed, and nothing can change while an
# adventure is under way.
#   button(host, parent, champ_id, after)   the button; `after` runs when another set was chosen
#   open(host, champ_id, after, const_id)   the panel, on the set in play unless another is named
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const Synergies = preload("res://src/content/synergies.gd")
const CardView = preload("res://src/ui/card_view.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")

const NODE = "StarSetPanel"
const LOCKED = "Finish or abandon your adventure to change the star set."

# "Set 2: Winter's Toll"; variants that are no set (the studio's) go by their name alone.
static func title(db, const_id) -> String:
	var n = StarSets.number(db, const_id)
	var name = str(db.constellations.get(const_id, {}).get("name", ""))
	return "Set %d: %s" % [n, name] if n > 0 else name

# One line about how a set plays: its own words, or for a champion's first set the plan it is built on.
static func blurb(db, const_id) -> String:
	var c = db.constellations.get(const_id, {})
	if str(c.get("text", "")) != "":
		return str(c["text"])
	var plan = Synergies.of_champion(db, str(c.get("champion", "")))
	var entry = db.synergies.get(plan[0], {}) if not plan.is_empty() else {}
	return "The champion's own stars. %s: %s" % [entry["name"], str(entry.get("description", ""))] if entry.has("name") else "The champion's own stars."

static func locked(host) -> bool:
	return host.ui.saves.load_run(host.ui.PROFILE) != null

static func button(host, parent, champ_id, after) -> Variant:
	var ids = host.prog().constellations_for(champ_id)
	if ids.size() < 2:
		return null
	var con = host.prog().active_constellation(champ_id)
	var b = host.ui._add_button(parent, title(host.db(), con), func(): open(host, champ_id, after))
	b.name = "StarSetButton"
	b.set_meta("chip", true)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = "Star sets: %d to choose from, each with its own stars, bonus stars and starting deck" % ids.size()
	b.custom_minimum_size.y = 44 if UITheme.phone_pages else 40
	return b

static func open(host, champ_id, after, const_id = "") -> Control:
	var ui = host.ui
	var old = ui.screen_root.find_child(NODE, true, false)
	if old != null:
		old.name = NODE + "Old"
		old.visible = false
		old.queue_free()
	var shade = ColorRect.new()
	shade.name = NODE
	shade.color = Color(0, 0, 0.02, 0.8)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	var close = func():
		if is_instance_valid(shade):
			shade.visible = false
			shade.queue_free()
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close.call())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.name = "StarSetBox"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(16 if UITheme.phone_pages else 22)
	box.add_theme_stylebox_override("panel", sb)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = panel_size(ui)
	box.add_child(col)
	fill(host, col, champ_id, after, const_id if const_id != "" else host.prog().active_constellation(champ_id), close)
	return shade

static func _upright() -> bool:
	return UITheme.upright and UITheme.phone_pages

static func panel_size(ui) -> Vector2:
	if _upright():
		return Vector2(536, min(1080.0, ui.size.y - 150.0))
	var margin = 60.0 if UITheme.phone_pages else 110.0
	return Vector2(min(1120.0, ui._content_w() - 60.0), min(760.0, ui.size.y - margin))

static func fill(host, col, champ_id, after, const_id, close):
	var ui = host.ui
	var db = host.db()
	for k in col.get_children():
		col.remove_child(k)
		k.queue_free()
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var head = ui._add_label(top, "%s: star sets" % str(db.champions[champ_id]["name"]).get_slice(",", 0), 20)
	UITheme.heading(head, 20, UITheme.GOLD_BRIGHT, 1, 700)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.clip_text = true
	var shut = ui._add_button(top, "Close", close)
	shut.name = "StarSetClose"
	shut.set_meta("back", true)
	var tabs = HBoxContainer.new() if not _upright() else VBoxContainer.new()
	tabs.name = "StarSetTabs"
	tabs.add_theme_constant_override("separation", 6)
	col.add_child(tabs)
	var playing = host.prog().active_constellation(champ_id)
	for id in host.prog().constellations_for(champ_id):
		var b = ui._add_button(tabs, ("✓ " if id == playing else "") + title(db, id), fill.bind(host, col, champ_id, after, id, close))
		b.name = "StarSetTab_%d" % tabs.get_child_count()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.tab(b, id == const_id)
	var scroll = ScrollContainer.new()
	scroll.name = "StarSetScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body = HBoxContainer.new() if not _upright() else VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	scroll.add_child(body)
	var left = _side(body)
	_plan(host, left, champ_id, const_id)
	var right = _side(body)
	right.size_flags_stretch_ratio = 1.55
	_stars(host, right, const_id)
	var go = ui._add_button(col, "PLAY THIS SET", func():
		host.prog().set_active_constellation(champ_id, const_id)
		host.star_selected.erase(champ_id)
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("star")
		close.call()
		after.call())
	go.name = "StarSetPlay"
	go.custom_minimum_size = Vector2(280, 48)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if const_id == playing:
		go.text = "YOU PLAY THIS SET"
		go.disabled = true
	elif locked(host):
		go.disabled = true
		go.tooltip_text = LOCKED
		var why = ui._add_label(col, LOCKED, 14, UITheme.DIM)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.move_child(why, go.get_index())
	else:
		UITheme.primary(go)
		go.set_meta("primary", 1)

static func _side(parent) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	parent.add_child(v)
	return v

static func _words(ui, parent, text, size, color) -> Label:
	var l = ui._add_label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 60
	return l

# How the set plays and what it does to the starting deck.
static func _plan(host, parent, champ_id, const_id):
	var ui = host.ui
	var db = host.db()
	UITheme.caption(ui._add_label(parent, "How it plays", 13))
	_words(ui, parent, blurb(db, const_id), 16, UITheme.TEXT).name = "StarSetBlurb"
	RatingParts.sets(host, parent, champ_id, const_id)
	var into = StarSets.moved(db, const_id, "in")
	if into.is_empty():
		if StarSets.number(db, const_id) == 1:
			_words(ui, parent, "It plays the champion's starting deck as it is.", 14, UITheme.DIM)
		return
	UITheme.caption(ui._add_label(parent, "Joins the starting deck", 13))
	_cards(host, parent, "StarSetIn", into, Vector2(112, 158) if not UITheme.phone_pages else Vector2(104, 146))
	UITheme.caption(ui._add_label(parent, "Leaves the starting deck", 13))
	_cards(host, parent, "StarSetOut", StarSets.moved(db, const_id, "out"), Vector2(78, 110))

static func _cards(host, parent, called, list, card_size):
	var ui = host.ui
	var flow = HFlowContainer.new()
	flow.name = called
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)
	for pair in list:
		var info = ui._card_info(pair[0])
		var cell = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		flow.add_child(cell)
		var w = ui._card_widget(cell, info, "none", card_size, true, func(): ui.open_card_zoom(info), "")
		w.set_meta("zoom_card", pair[0])
		w.tooltip_text = CardView.card_info(host.db(), pair[0])
		var n = ui._add_label(cell, "%d cop%s" % [pair[1], "y" if pair[1] == 1 else "ies"], 13, UITheme.DIM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Every star of the set in full words, the six main ones first.
static func _stars(host, parent, const_id):
	var nodes = host.db().constellations[const_id]["nodes"].duplicate()
	var main_ones = nodes.filter(func(n): return n.get("kind", "") == "star")
	main_ones.sort_custom(func(a, b): return int(a.get("star", 0)) < int(b.get("star", 0)))
	UITheme.caption(host.ui._add_label(parent, "Star powers", 13))
	for n in main_ones:
		_star(host, parent, const_id, n)
	var bonus = nodes.filter(func(n): return n.get("kind", "") != "star")
	if bonus.is_empty():
		return
	UITheme.caption(host.ui._add_label(parent, "Bonus stars", 13))
	for n in bonus:
		_star(host, parent, const_id, n)

static func _star(host, parent, const_id, n):
	var ui = host.ui
	var lit = host.prog().node_unlocked(const_id, n["id"])
	var row = HBoxContainer.new()
	row.name = "SetStar_" + str(n["id"])
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.set_meta("ref_source", n)
	parent.add_child(row)
	var pic = TextureRect.new()
	pic.texture = host.star_picture(n)
	pic.custom_minimum_size = Vector2(52, 52)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if lit else Color(0.5, 0.52, 0.66)
	row.add_child(pic)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var name = _words(ui, v, str(n["name"]) + ("" if lit else "  (not lit yet)"), 15, UITheme.GOLD_BRIGHT if lit else UITheme.TEXT)
	UITheme.heading(name, 15, UITheme.GOLD_BRIGHT if lit else UITheme.TEXT, 0, 600)
	var said = host._stars_part()._star_text(const_id, n, false, true).trim_prefix(str(n["name"])).strip_edges()
	_words(ui, v, said.replace("\n\n", "\n"), 14, UITheme.DIM if not lit else UITheme.TEXT)
