extends RefCounted
# The champion showroom (2026-12-22, Thomas: "your champion fills the screen, with their stars, relics and story around
# them"): the first section of the champion page. The champion's painting stands across the whole window in the light of
# its region; its name, words, level and the next chapter of its story are on the left, its six stars on an arc round
# it on the right, and its relics, treasure and Marks on a shelf at its feet. Every piece is a way into its own section.
# Upright phones: the arc stands at the right edge and the words go under the painting.
# MenuScreens loads it on first use (menus.showroom()); `host` is the MenuScreens, `ui` the running main.gd.
const Host = preload("res://src/ui/menu_screens.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const StarSetPicker = preload("res://src/ui/star_set_picker.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")
const ChampionLines = preload("res://src/content/champion_lines.gd")
const MarkMedallion = preload("res://src/ui/mark_medallion.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")

const GAP = 18.0
const MAX_FORMS = 6
const UPRIGHT_TOP = 124.0
const SOCKET = 66.0
const SOCKET_PHONE = 56.0

var ui
var host:
	get: return ui.menus
var form = 0               # the level form on show (0: the champion as it starts)
var _shown = ""            # the champion whose arrival played last: a redraw of the same page doesn't play it again
var stage = null           # the painting behind the page
var _name = null
var _epithet = null
var _quote = null
var _chips = []            # the form chips of the page on show

func _init(screens):
	ui = screens.ui

func db():
	return host.db()

func prog():
	return host.prog()

func moves() -> bool:
	return ui.is_inside_tree() and ui.effects_level() != "off" and not UITheme.reduced_motion

# The words' column and the stars' arc, by the room there is.
func words_w() -> float:
	return 330.0 if UITheme.phone_pages else clampf(ui._content_w() * 0.25, 310.0, 430.0)

func arc_w() -> float:
	if host.upright_pages():
		return 214.0
	return 270.0 if UITheme.phone_pages else clampf(ui._content_w() * 0.2, 270.0, 340.0)

# Builds the showroom into `page` (under the title bar and its tabs) for a champion.
func build(page, id):
	if id != _shown:
		form = 0
	var fresh = id != _shown and moves()
	_shown = id
	form = clampi(form, 0, max(0, forms(id).size() - 1))
	_stage(page, id, fresh)
	if host.upright_pages():
		_upright(page, id, fresh)
	else:
		var cols = HBoxContainer.new()
		cols.name = "ChampionPage"
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cols.add_theme_constant_override("separation", int(GAP))
		page.add_child(cols)
		var words = _column(cols, "ChampionSide")
		words.custom_minimum_size.x = words_w()
		_gap(words)
		_identity(words, id)
		_story(words, id)
		host.champion_go(words, id)
		_fit_words.call_deferred(words)
		var mid = _column(cols, "ShowroomMiddle")
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_figure(mid, id)
		_forms_row(mid, id)
		_shelf(mid, id)
		_arc(cols, id, fresh)
	_show_form(id, false)

func _upright(page, id, fresh):
	var top = HBoxContainer.new()
	top.name = "ChampionPage"
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(top)
	var mid = _column(top, "ShowroomMiddle")
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_figure(mid, id)
	_forms_row(mid, id)
	_arc(top, id, fresh)
	var words = _column(page, "ChampionSide")
	_identity(words, id)
	_shelf(words, id)
	_story(words, id)
	host.champion_go(words, id)

func _column(parent, called) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.name = called
	v.add_theme_constant_override("separation", 6)
	parent.add_child(v)
	return v

func _gap(parent):
	var g = Control.new()
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)

# ---------- the painting ----------

func _stage(page, id, fresh):
	var back = Control.new()   # (the page's parent is a container: the painting needs a parent it can reach out of)
	back.name = "ChampionPicture"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.get_parent().add_child(back)
	page.get_parent().move_child(back, page.get_index())
	stage = Stage.new()
	stage.colour = Host.RegionIcon.colour(str(db().champions[id].get("region", "")))
	stage.moves = moves()
	stage.upright = host.upright_pages()
	var left = ui.edge_margins[0] + ui.shell_inset[0]
	var right = ui.edge_margins[2] + ui.shell_inset[2]
	if not stage.upright:   # the champion stands in the middle of the room the words and the arc leave
		stage.stand = [left + words_w() + GAP, right + arc_w() + GAP]
	back.add_child(stage)
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = -left
	stage.offset_right = right
	stage.offset_top = UPRIGHT_TOP if stage.upright else (66.0 if UITheme.phone_pages else 58.0)   # from under the title bar (and the upright strip)
	stage.offset_bottom = ui.edge_margins[3] + ui.shell_inset[3]
	stage.show_picture(db().art_file(str(forms(id)[form][0]) if not forms(id).is_empty() else str(db().champions[id]["card"])))
	if fresh:
		stage.arrive()

# The champion's forms worth a picture of their own: [[card id, level], ...].
func forms(id) -> Array:
	return Host.ChampionGuide.forms(db(), id).slice(0, MAX_FORMS)

# A press on the champion opens its card with its levels and the items it starts with.
func _figure(parent, id):
	var info = ui._card_info(host._champion_card_with_items(id))
	var b = ui._add_button(parent, "", func(): ui.open_card_zoom(info))
	b.name = "ChampionCard"
	b.set_meta("zoom_card", db().champions[id]["card"])
	b.set_meta("no_lift", true)
	b.tooltip_text = "See the card, its levels and its items"
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 60
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())

# One chip per form: the painting, the name and the words change to it in place.
func _forms_row(parent, id):
	var list = forms(id)
	_chips = []
	if list.size() < 2:
		return
	var row = HBoxContainer.new()
	row.name = "ShowroomForms"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var plate = PanelContainer.new()   # (pale paintings swallowed the closed ones)
	plate.name = "ShowroomFormsPlate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st = UITheme.box(Color(0.02, 0.03, 0.09, 0.62), Color(0, 0, 0, 0), 0, 26)
	st.set_content_margin_all(4)
	st.content_margin_left = 14
	plate.add_theme_stylebox_override("panel", st)
	parent.add_child(plate)
	plate.add_child(row)
	var cap = _on_art(UITheme.caption(ui._add_label(row, "LEVEL", 11)))
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	for i in range(list.size()):
		var b = ui._add_button(row, "I".repeat(i + 1) if i < 3 else ["IV", "V", "VI"][i - 3], func(): pick_form(id, i))
		b.name = "ShowroomForm%d" % i
		b.tooltip_text = str(db().cards[list[i][0]].get("name", ""))
		b.custom_minimum_size = Vector2(56, 44) if UITheme.phone_pages else Vector2(46, 32)
		b.set_meta("chip", true)
		UITheme.chip(b, i == form)
		_chips.append(b)

# Small words that stand on the painting itself: a dark edge round the letters.
func _on_art(label):
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.05, 0.85))
	return label

func pick_form(id, i):
	if i == form or i < 0 or i >= forms(id).size():
		return
	form = i
	ui.sfx("select")
	_show_form(id, true)

func _show_form(id, swap):
	var list = forms(id)
	if list.is_empty():
		return
	var cid = str(list[form][0])
	var first = str(db().champions[id]["card"])
	if is_instance_valid(_name):
		var parts = name_parts(str(db().champions[id]["name"]) if form == 0 else str(db().cards[cid].get("name", "")))
		_name.text = parts[0].to_upper()
		_epithet.text = parts[1].to_upper()
		_epithet.visible = parts[1] != ""
		var big = 32 if UITheme.phone_pages else (46 if ui.size.y >= 900 else 38)
		UITheme.heading(_name, name_size(_name.text, big, words_w() if not UITheme.upright else 500.0), UITheme.GOLD_BRIGHT, 2, 800)
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_instance_valid(_quote):
		var said = ChampionLines.line(db(), first, "play" if form == 0 else "level", form == list.size() - 1 and form > 1)
		_quote.text = "\"%s\"" % said if said != "" else str(db().champions[id].get("description", ""))
	if not swap:
		return
	for i in range(_chips.size()):
		if is_instance_valid(_chips[i]):
			UITheme.chip(_chips[i], i == form)
	if is_instance_valid(stage):
		stage.show_picture(db().art_file(cid), true)

# ---------- the words ----------

# "Veyra, the Red Vow": the name, and what they are called ("the Red Vow", "of the Long Winter"; "" for most).
static func name_parts(full: String) -> Array:
	var at = -1
	for mark in [", ", " of the ", " the "]:
		var i = full.find(mark)
		if i > 0 and (at < 0 or i < at):
			at = i
	return [full, ""] if at < 0 else [full.left(at), full.substr(at).trim_prefix(",").strip_edges()]

# The biggest letters, up to `most`, at which the longest word of a name fits (one broke in two: BROODMOTH-ER).
static func name_size(words: String, most: int, room: float) -> int:
	var font = UITheme.display(800, 2)
	if font == null:
		return most
	var fs = most
	for w in words.split(" ", false):
		while fs > 18 and font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.fs(fs)).x > room - 4.0:
			fs -= 1
	return fs

# A short window with a long name or line: the words give way until the buttons under them are on the screen.
func _fit_words(col, step = 0):
	if step > 3 or not is_instance_valid(col) or not col.is_inside_tree():
		return
	if col.get_combined_minimum_size().y <= ui.size.y - col.global_position.y - ui.edge_margins[3] - ui.shell_inset[3] + 0.5:
		return
	var words = col.find_child("ShowroomStoryWords", true, false)
	match step:
		0: _one_line(_quote)
		1: _quote.hide()
		2:
			if words != null:
				_one_line(words)
		3:   # (a name of two lines: the story's title still opens it)
			if words != null:
				words.hide()
	_fit_words.call_deferred(col, step + 1)   # (after the column has measured itself again)

# (a label that wraps keeps the height it measured before until its text is laid out again)
func _one_line(l: Label):
	l.max_lines_visible = 1
	var said = l.text
	l.text = ""
	l.text = said

func _identity(parent, id):
	var c = db().champions[id]
	var phone = UITheme.phone_pages
	var narrow = not UITheme.upright and words_w() < 400.0   # (three words of it ran past the column)
	var bits = [Host.CardLibrary.clean_region(str(c.get("region", ""))), Host.ChampionFilters.label_of(Host.ChampionFilters.playstyle(db(), id)),
		Host.ChampionFilters.label_of(Host.ChampionFilters.difficulty(db(), id))].slice(0, 2 if narrow else 3).filter(func(x): return str(x) != "")
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	parent.add_child(top)
	if str(c.get("region", "")) != "":
		top.add_child(Host.RegionIcon.make(str(c["region"]), 24))
	var line = UITheme.caption(ui._add_label(top, "  ·  ".join(PackedStringArray(bits)).to_upper(), 13))
	line.name = "ShowroomKind"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var name_row = top
	if UITheme.upright:   # the heart stands beside the name, which is as tall as it: a row it made taller pushed the page off the screen
		name_row = HBoxContainer.new()
		parent.add_child(name_row)
	_name = ui._add_label(name_row if UITheme.upright else parent, str(c["name"]).to_upper(), 36)
	_name.name = "ChampionName"
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.add_theme_constant_override("line_spacing", -8)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.favourite_heart(name_row, id)
	_epithet = ui._add_label(parent, "", 17)
	_epithet.name = "ChampionEpithet"
	UITheme.heading(_epithet, 17, UITheme.TEXT, 3, 600)
	_epithet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote = ui._add_label(parent, "", 15, UITheme.TEXT)
	_quote.name = "ShowroomQuote"
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.max_lines_visible = 3
	_quote.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	host.champion_stars_row(parent, id)
	host._level_line(parent, id)
	RatingParts.strip(host, parent, id, host._on_champion_tab.bind(id, "gameplan"))
	if phone:   # the level beside the stars instead of on a line of its own
		var lv = parent.get_node("ChampionLevel")
		var srow = parent.get_child(_quote.get_index() + 1)
		parent.remove_child(lv)
		srow.add_child(lv)
		var rank = parent.get_node_or_null("ChampionMastery")
		if rank != null:   # (at level 50: the rank they are earning now)
			lv.text = rank.text
			parent.remove_child(rank)
			rank.queue_free()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

# The next chapter of the champion's Journey (the last one's ending once all are done); a press opens the whole story.
func _story(parent, id):
	var legs = Host.Journeys.new(db(), prog()).legs(id)
	if legs.is_empty():
		return
	var at = legs.size() - 1
	for i in range(legs.size()):
		if not legs[i]["done"]:
			at = i
			break
	var leg = legs[at]
	var panel = PanelContainer.new()
	panel.name = "ShowroomStory"
	panel.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	var top = HBoxContainer.new()
	v.add_child(top)
	var cap = UITheme.caption(ui._add_label(top, "THE STORY SO FAR" if leg["done"] else "CHAPTER %d" % (at + 1), 12))
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(Chapters.new().setup(legs.map(func(l): return l["done"]), at))
	var title = ui._add_label(v, str(leg["name"]).to_upper(), 16)
	UITheme.heading(title, 16, UITheme.GOLD_BRIGHT, 1, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var words = ui._add_label(v, leg["outro"] if leg["done"] else leg["intro"], 14, UITheme.TEXT)
	words.name = "ShowroomStoryWords"
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = 2 if UITheme.phone_pages else 3
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_cover(panel, "ShowroomStoryOpen", "Read this champion's story and play its next chapter", host._on_champion_tab.bind(id, "journey"))

# A see-through button over a panel: the whole panel is one press.
func _cover(panel, called, tip, action) -> Button:
	var b = ui._add_button(panel, "", action)
	b.name = called
	b.tooltip_text = tip
	b.set_meta("no_lift", true)
	for st in ["normal", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UITheme.box(Color(UITheme.GOLD, 0.06), Color(UITheme.GOLD, 0.55), 1, 10))
	return b

# ---------- the shelf at the champion's feet ----------

func _shelf(parent, id):
	var wrap = HFlowContainer.new()
	wrap.name = "ShowroomShelf"
	wrap.alignment = FlowContainer.ALIGNMENT_CENTER
	wrap.add_theme_constant_override("h_separation", 22)
	wrap.add_theme_constant_override("v_separation", 6)
	parent.add_child(wrap)
	var relics = _shelf_group(wrap, "RELICS")
	var sig = prog().signature_relic(id)
	if sig != "":
		var on = prog().signature_on(id)
		var words = str(db().ability_source(prog().ranked_relic(sig))["text"])
		_relic_socket(relics, id, "Signature", sig, "" if on else (prog().why_no_signature(id) if not prog().signature_owned(id) else "Switched off"), words)
	var slots = prog().loadout(id)
	for i in range(3):
		if i >= slots.size():
			_socket(relics, "Relic%d" % i, "Relic slot %d opens at a higher champion level" % (i + 1), id, "relics", "lock")
		elif slots[i] == "" or not db().relics.has(slots[i]):
			_socket(relics, "Relic%d" % i, "Empty relic slot: choose a relic", id, "relics", "plus")
		else:
			_relic_socket(relics, id, "Relic%d" % i, slots[i], "", str(db().ability_source(prog().ranked_relic(slots[i]))["text"]))
	var treasure = prog().chosen_treasure(id)
	if treasure != "" and db().cards.has(treasure):
		var b = _socket(relics, "Treasure", "Treasure: %s\n%s" % [db().cards[treasure]["name"], db().cards[treasure].get("text", "")], id, "relics", "", UITheme.GOLD)
		b.set_meta("zoom_card", treasure)
		_socket_picture(b, db().art_file(treasure), 1.0)
	var m = Host.Marks.new(db(), prog())
	var marks = null
	for slot in Host.Marks.SLOTS:
		var own = m.own_mark(id, slot)
		var bound = m.bound(id, slot)
		if own == "" and bound == "":
			continue
		if marks == null:
			marks = _shelf_group(wrap, "MARKS")
		var mid = bound if bound != "" else own
		var mk = db().marks[mid]
		var state = "Bound" if bound != "" else ("Owned, not bound" if m.owned(mid) else "Not bought yet")
		var b = _socket(marks, "Mark%d" % slot, "%s (%d-star Mark): %s\n%s" % [mk["name"], slot, state, db().powers[mk["power"]].get("text", "")], id, "marks")
		b.set_meta("ref_source", mid)
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_child(_centred(MarkMedallion.new().setup(db().art_file(db().champions[id]["card"]), bound != "", _socket_px() - 4)))

func _shelf_group(parent, words) -> Container:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	parent.add_child(v)
	var cap = _on_art(UITheme.caption(ui._add_label(v, words, 11)))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	v.add_child(row)
	return row

func _socket_px() -> float:
	return SOCKET_PHONE if UITheme.phone_pages else SOCKET

# One place on the shelf: `sign` draws a plus or a lock in an empty one, `rim` is the rarity of what lies in it.
func _socket(parent, called, tip, id, tab, sign_kind = "", rim = Color(UITheme.GOLD, 0.35)) -> Button:
	var px = _socket_px()
	var b = ui._add_button(parent, "", host._on_champion_tab.bind(id, tab))
	b.name = "Socket" + called
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(px, px)
	b.add_theme_stylebox_override("normal", UITheme.box(Color(0.02, 0.03, 0.09, 0.82), rim, 2, 12))
	for st in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UITheme.glow_box(Color(0.06, 0.08, 0.18, 0.9), UITheme.GOLD_BRIGHT, Color(UITheme.GOLD, 0.35), 2, 12))
	if sign_kind == "lock":
		b.add_child(_centred(StatIcon.make("lock", 22, UITheme.FAINT)))
	elif sign_kind == "plus":
		b.add_child(_centred(Plus.new()))
	return b

func _relic_socket(parent, id, called, rid, off, words):
	var r = db().ability_source(prog().ranked_relic(rid))
	var rim = Host.RARITY_COLORS.get(r.get("rarity", "common"), UITheme.TEXT)
	var b = _socket(parent, called, "%s%s\n%s" % [r["name"], " (%s)" % off if off != "" else "", words], id, "relics", "", Color(rim, 0.35 if off != "" else 0.95))
	b.set_meta("ref_source", prog().ranked_relic(rid))
	var hold = _centred(null)
	# (before it enters the page: phones grow anything pressable to a finger's size, and the picture covered the rim)
	host._relic_icon(hold, rid, int(_socket_px()) - 10, off != "").set_meta("compact", true)
	b.add_child(hold)

func _socket_picture(b, path, a):
	var w = CardWidget.new()
	w.custom_minimum_size = Vector2.ONE * (_socket_px() - 10)
	w.setup({"art_only": true, "id": "", "kind": "spell", "art_file": path})
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.modulate.a = a
	w.set_meta("compact", true)
	b.add_child(_centred(w))

func _centred(child) -> CenterContainer:
	var c = CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if child != null:
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(child)
	return c

# ---------- the six stars ----------

# The constellation's stars for the arc: [{id, node, star, title, state, tier}], lowest first, and how many bonus
# stars are lit of how many.
func star_rows(id) -> Dictionary:
	var con = prog().active_constellation(id)
	var out = {"stars": [], "bonus": 0, "bonus_lit": 0, "bonus_open": false}
	if con == "":
		return out
	for n in db().constellations[con]["nodes"]:
		var lit = prog().node_unlocked(con, n["id"])
		var open = not lit and prog().why_cannot_unlock(con, n["id"]) == ""
		if str(n.get("kind", "")) != "star":
			out["bonus"] += 1
			out["bonus_lit"] += 1 if lit else 0
			out["bonus_open"] = out["bonus_open"] or open
			continue
		out["stars"].append({"id": n["id"], "node": n, "star": int(n.get("star", 0)), "title": str(n["name"]).split(": ", true, 1)[-1],
			"state": "done" if lit else ("open" if open else "locked"), "tier": prog().node_tier(id, con, n["id"]) if prog().prestige_tier(id) > 0 else 0})
	out["stars"].sort_custom(func(a, b): return a["star"] < b["star"])
	return out

func _arc(parent, id, fresh):
	var rows = star_rows(id)
	var side = _column(parent, "ShowroomStarSide")
	side.custom_minimum_size.x = arc_w()
	var sets = StarSetPicker.button(host, side, id, host.show_champions.bind(id))
	if sets != null:
		StarSetPicker.suggest(host, sets, id, host.show_champions.bind(id))
	var arc = StarArc.new()
	arc.name = "ShowroomStars"
	arc.colour = UITheme.GOLD
	arc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(arc)
	var con = prog().active_constellation(id)
	for r in rows["stars"].slice(0, 8):
		var b = ArcStar.new()
		b.setup(r, host.star_picture(r["node"]), moves())
		b.name = "ShowroomStar_" + str(r["id"])
		b.set_meta("ref_source", r["node"])
		b.tooltip_text = host._star_text(con, r["node"])
		b.pressed.connect(open_star.bind(id, r["id"]))
		arc.add_star(b)
	arc.custom_minimum_size.y = arc.min_h()
	if fresh:
		arc.light_up()
	var words = "Constellation"
	if rows["bonus"] > 0:
		words = "%d of %d bonus stars" % [rows["bonus_lit"], rows["bonus"]]
	var all = ui._add_button(side, words, open_star.bind(id, ""))
	all.name = "ShowroomConstellation"
	all.tooltip_text = "Open the constellation: every star and bonus star"
	all.set_meta("chip", true)
	all.custom_minimum_size.y = 44 if UITheme.phone_pages else 40
	if rows["bonus_open"]:
		UITheme.pick(all)
		all.tooltip_text = "A bonus star is ready to light"

func open_star(id, node_id):
	if node_id != "":
		host.star_selected[id] = node_id
	host.show_constellation(id, host.show_champions.bind(id))

# ---------- drawn parts ----------

# The champion's painting over the whole window: a dark, soft copy of it fills the back, the painting itself stands in
# front melting into it at the sides and the foot, specks of the region's light rise past it. It leans a little with
# the mouse. Moving parts are quads that move (never redrawn) and one light layer of specks.
class Stage extends Control:
	const ASPECT = 0.778   # a card painting's width for its height
	const LEAN = 9.0
	const DRIFT = 5.0
	var colour = Color.WHITE
	var moves = false
	var upright = false
	var stand = [0.0, 0.0]   # what is kept clear at the left and the right edge
	var path = ""
	var back = Back.new()
	var figure = null
	var veil = Veil.new()
	var specks = null
	var _t = 0.0
	var _lean = Vector2.ZERO
	var _slide = 0.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		add_child(back)
		add_child(veil)
	func _ready():
		back.colour = colour
		veil.upright = upright
		veil.stand = stand
		if moves:
			specks = Specks.new()
			specks.colour = colour
			add_child(specks)
		resized.connect(fit)
		set_process(moves)
		fit()
	func show_picture(file, melt = false):
		if file == path:
			return
		path = file
		back.art_file = file
		back.queue_redraw()
		var old = figure
		figure = Figure.new()
		figure.art_file = file
		figure.upright = upright
		add_child(figure)
		move_child(figure, veil.get_index())
		fit()
		if old == null:
			return
		if not melt or not moves:
			old.queue_free()
			return
		figure.modulate.a = 0.0
		var t = figure.create_tween()
		t.tween_property(figure, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		t.tween_callback(old.queue_free)
	func arrive():
		_slide = 34.0
		modulate.a = 0.0
		var t = create_tween().set_parallel(true)
		t.tween_property(self, "modulate:a", 1.0, 0.3)
		t.tween_method(func(v): _slide = v, 34.0, 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Where the painting stands in a window of this size.
	static func place(room: Vector2, clear: Array, up: bool) -> Rect2:
		if up:
			var w = room.x * 1.04
			return Rect2(Vector2((room.x - w) / 2.0, 0), Vector2(w, w / ASPECT))
		var middle = max(room.x - clear[0] - clear[1], 100.0)
		var w = max(room.y * ASPECT * 1.04, middle * 1.3)
		return Rect2(Vector2(clear[0] + middle / 2.0 - w / 2.0, 0), Vector2(w, w / ASPECT))
	func fit():
		for c in [back, veil, specks]:
			if c != null:
				c.size = size
				c.queue_redraw()
		if figure != null:
			var r = place(size, stand, upright)
			figure.size = Vector2(r.size.x, min(r.size.y, size.y + LEAN + DRIFT) if not upright else r.size.y)
			figure.set_meta("at", r.position)
			figure.position = r.position
			figure.queue_redraw()
	func _process(delta):
		_t += delta
		_lean = _lean.lerp(HomeParts.pointer_lean(self) * -LEAN, 1.0 - exp(-4.0 * delta))
		if figure != null and figure.has_meta("at"):
			figure.position = figure.get_meta("at") + _lean * Vector2(1.0, 0.5) + Vector2(_slide, sin(_t * 0.5) * DRIFT - DRIFT)

class Back extends Control:
	var art_file = ""
	var colour = Color.WHITE
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#050814"))
		var tex = CardWidget.texture_for(self, art_file, 224) if art_file != "" else null   # the small copy: soft by itself
		if tex != null:
			var src = HomeParts.Picture.cover(tex.get_size(), size, 0.3)
			draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color(0.34, 0.35, 0.46))
		# the region's light from behind the champion
		var c = size * Vector2(0.5, 0.42)
		var pts = PackedVector2Array([c])
		var cols = PackedColorArray([Color(colour, 0.26)])
		var tris = PackedInt32Array()
		for k in range(25):
			pts.append(c + Vector2.from_angle(TAU * k / 24.0) * size.y * 0.8)
			cols.append(Color(colour, 0.0))
			if k < 24:
				tris.append_array([0, k + 1, k + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)

# The painting, solid in its middle and clear at its edges.
class Figure extends Control:
	var art_file = ""
	var upright = false
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex == null:
			return
		var ts = tex.get_size()
		var src = HomeParts.Picture.cover(ts, size, 0.0)
		var xs = [0.0, 0.1, 0.27, 0.73, 0.9, 1.0] if not upright else [0.0, 1.0]
		var xa = [0.0, 0.35, 1.0, 1.0, 0.35, 0.0] if not upright else [1.0, 1.0]
		var ys = [0.0, 0.7, 0.86, 1.0]
		var ya = [1.0, 1.0, 0.55, 0.0] if upright else [1.0, 1.0, 0.9, 0.6]
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		for j in range(ys.size()):
			for i in range(xs.size()):
				var p = Vector2(xs[i], ys[j])
				pts.append(p * size)
				uvs.append((src.position + p * src.size) / ts)
				cols.append(Color(1, 1, 1, xa[i] * ya[j]))
		var tris = PackedInt32Array()
		for j in range(ys.size() - 1):
			for i in range(xs.size() - 1):
				var a = j * xs.size() + i
				var b = a + xs.size()
				tris.append_array([a, a + 1, b + 1, a, b + 1, b])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

# The dark the words stand on: from the left, the right and the foot.
class Veil extends Control:
	const D = Color(0.012, 0.018, 0.06)
	var upright = false
	var stand = [0.0, 0.0]
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _shade(r: Rect2, tl, tr, br, bl):
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color(D, tl), Color(D, tr), Color(D, br), Color(D, bl)]))
	func _draw():
		if upright:
			_shade(Rect2(size.x * 0.45, 0, size.x * 0.55, size.y * 0.5), 0.0, 0.74, 0.74, 0.0)
			_shade(Rect2(0, size.y * 0.26, size.x, size.y * 0.24), 0.0, 0.0, 0.88, 0.88)
			_shade(Rect2(0, size.y * 0.5, size.x, size.y * 0.5), 0.88, 0.88, 0.97, 0.97)
			return
		_shade(Rect2(0, 0, stand[0] * 1.35, size.y), 0.72, 0.0, 0.0, 0.94)
		_shade(Rect2(size.x - stand[1] * 1.3, 0, stand[1] * 1.3, size.y), 0.0, 0.8, 0.86, 0.0)
		_shade(Rect2(0, size.y * 0.7, size.x, size.y * 0.3), 0.0, 0.0, 0.88, 0.88)

# A few specks of the region's light, rising slowly.
class Specks extends Control:
	const N = 22
	var colour = Color.WHITE
	var _t = 0.0
	var _seeds = []
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng = RandomNumberGenerator.new()
		rng.seed = 11
		for i in range(N):
			_seeds.append([rng.randf(), rng.randf(), rng.randf_range(0.02, 0.06), rng.randf_range(1.2, 3.0), rng.randf() * TAU])
	func _process(delta):
		_t += delta
		queue_redraw()
	func _draw():
		for s in _seeds:
			var y = fposmod(s[1] - _t * s[2], 1.0)
			var at = Vector2((s[0] + sin(_t * 0.6 + s[4]) * 0.012) * size.x, y * size.y)
			var a = sin(y * PI) * (0.55 + 0.35 * sin(_t * 1.7 + s[4]))
			draw_circle(at, s[3] * 2.6, Color(colour, a * 0.16))
			draw_circle(at, s[3], Color(colour.lightened(0.45), a * 0.8))

# The chapters of the story: a filled diamond for each one done, a gold rim on the one to play.
class Chapters extends Control:
	var done = []
	var at = 0
	func setup(list, now) -> Control:
		done = list
		at = now
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(done.size() * 18.0, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return self
	func _draw():
		for i in range(done.size()):
			var c = Vector2(9 + i * 18.0, size.y / 2.0)
			var r = 5.5 if i == at else 4.5
			var pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)])
			if done[i]:
				draw_colored_polygon(pts.slice(0, 4), UITheme.GOLD)
			draw_polyline(pts, UITheme.GOLD_BRIGHT if i == at or done[i] else Color(UITheme.FAINT, 0.7), 1.4, true)

class Plus extends Control:
	func _init():
		custom_minimum_size = Vector2(24, 24)
	func _draw():
		var c = size / 2.0
		for d in [Vector2(9, 0), Vector2(0, 9)]:
			draw_line(c - d, c + d, Color(UITheme.GOLD_BRIGHT, 0.8), 2.0, true)

# The stars on an arc that bends round the champion: the first and the last nearest to it, joined by a line that is
# gold as far as they are lit.
class StarArc extends Control:
	var stars = []
	var colour = UITheme.GOLD
	var drawn = 1.0:   # how much of the gold line is drawn (it runs up the arc as the page opens)
		set(v):
			drawn = v
			queue_redraw()
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(place)
	func add_star(b):
		stars.append(b)
		add_child(b)
	func min_h() -> float:
		var h = 0.0
		for b in stars:
			h += b.custom_minimum_size.y
		return h
	# Where star i of n stands (its top left corner) in a room of this size, for buttons h tall.
	static func spot(i: int, n: int, room: Vector2, h: float) -> Vector2:
		var f = float(i) / (n - 1) if n > 1 else 0.5
		var bend = min(room.x * 0.2, 64.0)
		return Vector2(bend * (1.0 - pow(f * 2.0 - 1.0, 2.0)), f * max(room.y - h, 0.0))
	func place():
		for i in range(stars.size()):
			var b = stars[i]
			b.position = spot(i, stars.size(), size, b.custom_minimum_size.y)
			b.size = Vector2(size.x - b.position.x, b.custom_minimum_size.y)
		queue_redraw()
	func light_up():
		drawn = 0.0
		var lit = 0
		for b in stars:
			if b.state == "done":
				lit += 1
		create_tween().tween_property(self, "drawn", 1.0, 0.35 + 0.11 * lit).set_delay(0.15)
		for i in range(stars.size()):
			stars[i].light_up(0.2 + i * 0.11)
	func _draw():
		if stars.size() < 2:
			return
		var pts = PackedVector2Array()
		var steps = 8
		var h = stars[0].custom_minimum_size.y
		var n = stars.size()
		var lit = 0
		for i in range(n):
			if stars[i].state == "done":
				lit = i
		for k in range((n - 1) * steps + 1):
			var f = float(k) / ((n - 1) * steps)
			var bend = min(size.x * 0.2, 64.0)
			pts.append(Vector2(bend * (1.0 - pow(f * 2.0 - 1.0, 2.0)), f * max(size.y - h, 0.0)) + stars[0].orb())
		draw_polyline(pts, Color(0.62, 0.7, 1.0, 0.28), 1.5, true)
		var far = int(round(lit * steps * drawn))
		if far >= 1:
			draw_polyline(pts.slice(0, far + 1), Color(colour, 0.22), 9.0, true)
			draw_polyline(pts.slice(0, far + 1), UITheme.GOLD_BRIGHT, 2.4, true)

# One star of the arc: its power's picture in an orb, its number and its power's name beside it.
class ArcStar extends Button:
	var star = 1
	var title = ""
	var state = "locked"
	var tier = 0
	var tex = null
	var r = 27.0
	var moving = false
	var flare = 0.0:   # the burst of light as it lights up, 1 to 0
		set(v):
			flare = v
			queue_redraw()
	var _pulse = 0.0
	func setup(row, picture, live):
		star = row["star"]
		title = row["title"]
		state = row["state"]
		tier = row["tier"]
		tex = picture
		moving = live
		flat = true
		var tall = not UITheme.phone_pages and DisplayServer.window_get_size().y >= 900
		r = 24.0 if UITheme.upright else (26.0 if UITheme.phone_pages else (33.0 if tall else 28.0))
		custom_minimum_size = Vector2(120, r * 2 + 10)
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func orb() -> Vector2:
		return Vector2(r + 8.0, custom_minimum_size.y / 2.0)
	func _ready():
		set_process(moving and state == "open")
	func _process(delta):
		_pulse = fmod(_pulse + delta, 2.0)
		queue_redraw()
	func light_up(at):
		modulate.a = 0.0
		var t = create_tween()
		t.tween_interval(at)
		t.tween_property(self, "modulate:a", 1.0, 0.12)
		if state == "done":
			t.parallel().tween_property(self, "flare", 0.0, 0.55).from(1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	func _draw():
		var c = orb()
		var lit = state == "done"
		var open = state == "open"
		var hot = is_hovered()
		var tone = PrestigeLook.colour(tier) if tier > 0 else UITheme.GOLD
		var wave = 0.5 + 0.5 * sin(_pulse * PI)
		if lit or open:
			for i in range(5):
				draw_circle(c, r + 9 - i * 2, Color(tone, 0.05 + i * 0.02 * (1.0 if lit else wave)))
		if flare > 0.0:
			for i in range(8):
				var d = Vector2.from_angle(TAU * i / 8.0 + 0.2)
				draw_line(c + d * r, c + d * (r + 34.0 * (1.0 - flare) + 8.0), Color(1.0, 0.93, 0.7, flare), 2.2, true)
			draw_circle(c, r * (1.1 + 0.5 * (1.0 - flare)), Color(1.0, 0.9, 0.6, 0.45 * flare))
		draw_circle(c, r, Color("#070b1e"))
		if tex != null:
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			for i in range(36):
				var d = Vector2.from_angle(TAU * i / 36.0)
				pts.append(c + d * (r - 2.0))
				uvs.append(Vector2(0.5, 0.5) + d * 0.5)
			draw_colored_polygon(pts, Color.WHITE if lit else (Color(0.8, 0.8, 0.88) if open else Color(0.42, 0.44, 0.55)), uvs, tex)
		else:
			draw_colored_polygon(PrestigeLook.star_points(c, r * 0.55), tone if lit else Color(UITheme.FAINT, 0.5))
		if flare > 0.0:
			draw_circle(c, r, Color(1.0, 0.97, 0.85, flare * 0.8))
		draw_arc(c, r, 0, TAU, 40, tone if lit else (UITheme.GOLD_BRIGHT if open else Color(UITheme.LINE_BRIGHT, 0.9)), 2.6 if lit or open else 1.6, true)
		if hot:
			draw_arc(c, r + 4, 0, TAU, 40, Color(1, 1, 1, 0.85), 1.6, true)
		var x = c.x + r + 12.0
		var room = size.x - x - 2.0
		var font = UITheme.ui_font(600, 1)
		var plain = get_theme_default_font()
		if font == null:
			font = plain
		var small = UITheme.fs(12)
		var big = UITheme.fs(15 if not UITheme.upright else 13)
		var head = "%d STAR%s" % [star, "" if star == 1 else "S"]
		if open:
			head = "READY TO LIGHT" if not UITheme.upright else "READY"
		var lift = 0.0 if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x <= room else big * 0.6
		_words(font, head, Vector2(x, c.y - 4 - lift), room, small, UITheme.GOLD_BRIGHT if open else (UITheme.CAPTION if lit else UITheme.FAINT))
		var lines = two_lines(font, title, room, big)
		for i in range(lines.size()):
			_words(font, lines[i], Vector2(x, c.y + big * (1.0 + 1.15 * i) - lift), room, big, UITheme.TEXT if lit or open else UITheme.DIM)
	func _words(font, s, at, room, fs, col):
		s = _cut(font, s, room, fs)
		draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.01, 0.015, 0.05, 0.85))
		draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# A long name breaks into two lines at the space nearest its middle.
	static func two_lines(font, s: String, room: float, fs: int) -> Array:
		if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room or not s.contains(" "):
			return [s]
		var best = -1
		for i in range(s.length()):
			if s[i] == " " and (best < 0 or absi(i * 2 - s.length()) < absi(best * 2 - s.length())):
				best = i
		return [s.left(best), s.substr(best + 1)]
	static func _cut(font, s, room, fs) -> String:
		if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
			return s
		while s.length() > 1 and font.get_string_size(s + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			s = s.left(-1)
		return s.strip_edges() + "..."
