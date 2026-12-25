extends RefCounted
# Choosing one of a champion's star sets (2026-12-24, src/progression/star_sets.gd): the button that names the set in play
# (on the champion page and the star map) and the panel it opens. On top the sets stand side by side as cards: how each
# plays in one plain line, its power, and a mark on the one that is best to start with (src/content/star_set_guide.gd).
# Below, all of the pressed one: the cards it puts into the starting deck and takes out, and its six stars and bonus
# stars in full words. Nothing changes until PLAY THIS SET is pressed, and nothing can change while an adventure is under
# way.
#   button(host, parent, champ_id, after)   the button; `after` runs when another set was chosen
#   suggest(host, b, champ_id, after)       lets that button point a new champion to its best set
#   open(host, champ_id, after, const_id)   the panel, on the set in play unless another is named
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const Guide = preload("res://src/content/star_set_guide.gd")
const Ratings = preload("res://src/content/champion_ratings.gd")
const CardView = preload("res://src/ui/card_view.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")

const NODE = "StarSetPanel"
const START = "Best to start with"
const START_STARS = 3   # with fewer lit, the champion page's button says which set to start with
const LOCKED = "Finish or abandon your adventure to change the star set."

# "Set 2: Winter's Toll"; variants that are no set (the studio's) go by their name alone.
static func title(db, const_id) -> String:
	var n = StarSets.number(db, const_id)
	var name = str(db.constellations.get(const_id, {}).get("name", ""))
	return "Set %d: %s" % [n, name] if n > 0 else name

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

# The champion page's button while the champion is new and another set suits a newcomer better: "Start with set 2", and
# the panel opens on that one. Returns whether it has something to say.
static func suggest(host, b, champ_id, after) -> bool:
	var con = host.prog().active_constellation(champ_id)
	if Guide.start(champ_id).is_empty() or Guide.is_start(host.db(), champ_id, con) or host.prog().stars(champ_id) >= START_STARS or locked(host):
		return false
	var better = host.prog().constellations_for(champ_id).filter(func(id): return Guide.is_start(host.db(), champ_id, id))
	if better.is_empty():
		return false
	b.text = "Start with set %d" % StarSets.number(host.db(), better[0])
	b.tooltip_text = "You play %s. %s" % [title(host.db(), con), Guide.why(champ_id)]
	UITheme.pick(b)
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c["callable"])
	b.pressed.connect(func(): open(host, champ_id, after, better[0]))
	return true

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
		_set_card(host, tabs, champ_id, id, id == const_id, id == playing, fill.bind(host, col, champ_id, after, id, close))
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
	_stars(host, right, champ_id, const_id)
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

# One set as a card: its number, its power, its name, how it plays, and the mark of the one to start with.
static func _set_card(host, tabs, champ_id, id, chosen, playing, press):
	var ui = host.ui
	var db = host.db()
	var number = StarSets.number(db, id)
	var card = PanelContainer.new()
	card.name = "StarSetCard_%d" % (tabs.get_child_count() + 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 100
	var look = UITheme.glass(chosen, 10)
	look.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", look)
	tabs.add_child(card)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var said = ("✓ " if playing else "") + ("Set %d" % number if number > 0 else "Variant")
	var called = ui._add_label(top, said, 14)
	UITheme.heading(called, 14, UITheme.GOLD_BRIGHT if chosen else UITheme.CAPTION, 0, 600)
	called.autowrap_mode = TextServer.AUTOWRAP_OFF
	var start = Guide.is_start(db, champ_id, id)
	if start:
		var mark = ui._add_label(top, START, 13)
		mark.name = "StarSetStart"
		UITheme.heading(mark, 13, UITheme.INK, 0, 600)
		mark.autowrap_mode = TextServer.AUTOWRAP_OFF
		var fill_box = UITheme.box(UITheme.GOLD, UITheme.GOLD, 0, 6)
		fill_box.content_margin_left = 7
		fill_box.content_margin_right = 7
		fill_box.content_margin_top = 0
		fill_box.content_margin_bottom = 0
		mark.add_theme_stylebox_override("normal", fill_box)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var tip = title(db, id)
	var r = Ratings.of(db, champ_id, id)
	if not r.is_empty():
		if _upright() or host.prog().constellations_for(champ_id).size() < 4:   # (four cards side by side have no room for the word)
			var word = ui._add_label(top, "Power", 12)
			UITheme.heading(word, 12, UITheme.CAPTION, 0, 600)
			word.autowrap_mode = TextServer.AUTOWRAP_OFF
			word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		RatingParts.score(host, top, r["tier"], r["power"], "")
		tip += "\nPower %s, %.1f of 10. %s" % [r["tier"], r["power"], Ratings.why("power", r)]
	if start:
		tip += "\n%s. %s" % [START, Guide.why(champ_id)]
	var name = _words(ui, v, str(db.constellations[id]["name"]), 16, UITheme.GOLD_BRIGHT if chosen else UITheme.TEXT)
	UITheme.heading(name, 16, UITheme.GOLD_BRIGHT if chosen else UITheme.TEXT, 0, 600)
	var line = Guide.line(db, id)
	if line != "":
		_words(ui, v, line, 14, UITheme.TEXT if chosen else UITheme.DIM).name = "StarSetLine"
	for part in card.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b = ui._add_button(card, "", press)
	b.name = "StarSetTab_%d" % tabs.get_child_count()
	b.set_meta("no_lift", true)
	b.tooltip_text = tip
	for st in ["normal", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UITheme.box(Color(UITheme.GOLD, 0.06), Color(UITheme.GOLD, 0.55), 1, 10))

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

# Why this set is the one to start with, and what the set does to the starting deck.
static func _plan(host, parent, champ_id, const_id):
	var ui = host.ui
	var db = host.db()
	if Guide.is_start(db, champ_id, const_id):
		UITheme.caption(ui._add_label(parent, START, 13))
		_words(ui, parent, Guide.why(champ_id), 14, UITheme.TEXT).name = "StarSetWhy"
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
static func _stars(host, parent, champ_id, const_id):
	var nodes = host.db().constellations[const_id]["nodes"].duplicate()
	var main_ones = nodes.filter(func(n): return n.get("kind", "") == "star")
	main_ones.sort_custom(func(a, b): return int(a.get("star", 0)) < int(b.get("star", 0)))
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	parent.add_child(head)
	var words = host.ui._add_label(head, "Star powers", 13)
	UITheme.caption(words)
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	var r = Ratings.of(host.db(), champ_id, const_id)
	if not r.is_empty():
		RatingParts.score(host, head, r["stars_tier"], r["stars"], Ratings.why("stars", r))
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
