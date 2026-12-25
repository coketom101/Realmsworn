extends RefCounted
# The look of personal goals (src/adventure/personal_goals.gd): the choice on the first map page (offer), the note over
# the map and the rows in the run panel, the chip in a battle, and the moment a champion hands over its gift (gift_panel).
const Goals = preload("res://src/adventure/personal_goals.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const TINT = Color("#7fe0c4")         # goals
const FEAT = Color("#ffc86a")         # and the harder ones
const PANEL = "GoalPanel"

static var _cheered = -1              # the battle whose goal was just cheered for (main.battle_serial)

static func tone(id) -> Color:
	return FEAT if Goals.is_feat(id) else TINT

# ---------- when ----------
# The map page is open: the choice, or a gift just earned. Returns the panel (null: nothing to say).
static func over_map(ui) -> Variant:
	if ui.run == null or ui.profile == null:
		return null
	var s = ui.run.state
	if ui.personal_goals_on() and Goals.can_offer(ui.run):
		return offer(ui)
	return null

# After a won battle (main._on_battle_done): counts it, and tells the run's story when the goal is reached.
static func after_win(ui) -> void:
	var g = Goals.after_win(ui.run, ui.game)
	if g.is_empty():
		return
	var p = ui.db.ability_source(g["gift"])
	RunStory.note(ui.run.state, "goal", {"name": g["text"], "who": Goals.champion_name(ui.db, ui.run.state.get("champion_id", "")),
		"gift": str(p["name"]) if p != null else "a gift"}, "power:" + str(g["gift"]))
	ui.run.state["goal_news"] = true

# The gift, once, over whatever page comes after the battle that earned it.
static func news(ui) -> Variant:
	if ui.run == null or not ui.run.state.get("goal_news", false) or ui.run.is_over():
		return null
	ui.run.state.erase("goal_news")
	ui.save_run()
	return gift_panel(ui)

# ---------- the panels ----------
static func _upright() -> bool:
	return UITheme.upright and UITheme.phone_pages

# An empty panel: the champion's picture beside a column for the words (above it on an upright phone).
static func _panel(ui) -> Array:
	var old = ui.screen_root.get_node_or_null(PANEL)
	if old != null:
		old.name = PANEL + "Old"
		old.queue_free()
	var shade = ColorRect.new()
	shade.name = PANEL
	shade.color = Color(0, 0, 0.02, 0.8)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)   # over the screen's edge margins too
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(0)
	sb.border_color = Color(UITheme.GOLD, 0.45)
	box.add_theme_stylebox_override("panel", sb)
	var up = _upright()
	var cols = VBoxContainer.new() if up else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 0)
	box.add_child(cols)
	var champ = ui.db.champions.get(ui.run.state.get("champion_id", ""), {})
	var pic = Face.new()
	pic.file = ui.db.art_file(str(champ.get("card", "")))
	pic.name = "GoalPortrait"
	pic.custom_minimum_size = Vector2(560, 210) if up else Vector2(270 if UITheme.phone_pages else 290, 440)
	cols.add_child(pic)
	var pad = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18 if UITheme.phone_pages else 24)
	cols.add_child(pad)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 520 if up else 580
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(v)
	return [shade, v]

static func _words(ui, parent, name, text, size, ink) -> Label:
	var l = ui._add_label(parent, text, size, ink)
	l.name = name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _close(shade):
	shade.visible = false
	shade.queue_free()

# The choice: two goals as big buttons, a tap picks one, then TAKE.
static func offer(ui) -> Control:
	var champ = str(ui.run.state["champion_id"])
	var goals = Goals.offers(ui.run)
	var parts = _panel(ui)
	var v = parts[1]
	var top = VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	v.add_child(top)
	_words(ui, top, "GoalWho", "%s asks" % Goals.champion_name(ui.db, champ), 14, UITheme.DIM)
	UITheme.heading(ui._add_label(top, "A GOAL FOR THIS ROAD", 22), 22, UITheme.GOLD, 2, 700).name = "GoalTitle"
	_words(ui, v, "GoalQuote", "\u201c%s\u201d" % Goals.entry(champ)["quote"], 15, UITheme.TEXT)
	var chosen = {"at": -1}
	var tiles = []
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	var go = UITheme.primary(ui._add_button(row, "TAKE THIS GOAL", func(): _taken(ui, parts[0], goals[chosen["at"]] if chosen["at"] >= 0 else {})))
	for i in range(goals.size()):
		var tile = _tile(ui, goals[i])
		tile.name = "Goal%d" % i
		tile.pressed.connect(func():
			chosen["at"] = i
			for t in tiles:
				t.chosen = t == tile
				t.queue_redraw()
			go.disabled = false
			ui.sfx("click"))
		tiles.append(tile)
		v.add_child(tile)
	if not UITheme.phone_pages or UITheme.upright:   # (a sideways phone has no line to spare)
		_words(ui, v, "GoalHint", "One goal a road. Missing it costs nothing.", 13, UITheme.DIM)
	v.add_child(row)
	var high = 52 if UITheme.phone_pages else 46
	var no = ui._add_button(row, "NOT THIS TIME", func(): _taken(ui, parts[0], {}))
	no.name = "GoalSkip"
	no.set_meta("back", true)
	no.custom_minimum_size = Vector2(170, high)
	row.move_child(no, 0)
	go.name = "GoalTake"
	go.disabled = true
	go.custom_minimum_size = Vector2(210, high)
	return parts[0]

static func _taken(ui, shade, goal):
	Goals.take(ui.run, goal)
	ui.save_run()
	_close(shade)
	if not goal.is_empty():
		ui.sfx("star")
	ui.show_run()   # the note over the map

# What kind of goal it is, the goal, and what it earns.
static func _tile(ui, goal) -> Tile:
	var t = Tile.new()
	t.ink = tone(goal["id"])
	t.set_meta("ref_source", goal["gift"])
	var pad = MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	t.add_child(pad)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(v)
	_words(ui, v, "GoalKind", "FEAT: ALL IN ONE BATTLE, FOR A STRONGER GIFT" if Goals.is_feat(goal["id"]) else "STEADY: EVERY BATTLE YOU WIN ADDS UP", 12, t.ink)
	_words(ui, v, "GoalText", str(goal["text"]), 19, Color.WHITE)
	gift_row(ui, v, goal["gift"], 48.0, 15).mouse_filter = Control.MOUSE_FILTER_IGNORE   # (the whole tile takes the tap)
	var fit = func(): t.custom_minimum_size.y = pad.get_combined_minimum_size().y
	pad.minimum_size_changed.connect(fit)
	fit.call()
	return t

# "Here. You earned it.": the gift with its rules.
static func gift_panel(ui) -> Control:
	var g = ui.run.state["goal"]
	var parts = _panel(ui)
	var v = parts[1]
	UITheme.heading(ui._add_label(v, "GOAL REACHED", 26), 26, tone(g["id"]), 3, 700).name = "GoalTitle"
	_words(ui, v, "GoalDone", str(g["text"]) + ".", 16, UITheme.TEXT)
	_words(ui, v, "GoalGives", "%s gives you" % Goals.champion_name(ui.db, ui.run.state["champion_id"]), 14, UITheme.DIM)
	gift_row(ui, v, g["gift"], 84.0, 20)
	_words(ui, v, "GoalHint", "It works in every battle for the rest of this road.", 13, UITheme.DIM)
	var ok = UITheme.primary(ui._add_button(v, "THANK YOU", func(): _close(parts[0])))
	ok.name = "GoalOk"
	ok.set_meta("back", true)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.custom_minimum_size = Vector2(200, 52 if UITheme.phone_pages else 46)
	ui.sfx("star")
	return parts[0]

# A gift's picture, name and rules.
static func gift_row(ui, parent, id, side: float, size: int) -> HBoxContainer:
	var p = ui.db.ability_source(id)
	var row = HBoxContainer.new()
	row.name = "GiftRow"
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	if p == null:
		return row
	row.set_meta("ref_source", id)
	row.add_child(Seal.new().setup(ArtFolder.find("powers", id), side))
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_words(ui, col, "GiftName", str(p["name"]), size, UITheme.GOLD_BRIGHT)
	_words(ui, col, "GiftText", str(p["text"]), 14, UITheme.TEXT)
	return row

# ---------- on the road ----------
# "7/18": how far it is; the round for a feat against the clock.
static func count(state, game = null) -> String:
	var at = Goals.standing(state, game)
	if state["goal"]["id"] == "feat_swift":
		return "ROUND %d/%d" % [at["have"], at["n"]] if game != null else "BY ROUND %d" % at["n"]
	return "%d/%d" % [min(at["have"], at["n"]), at["n"]]

static func told(ui, state) -> String:
	var g = state["goal"]
	var p = ui.db.ability_source(g["gift"])
	var gift = "%s: %s" % [p["name"], p["text"]] if p != null else ""
	if g["done"]:
		return "Personal goal reached: %s.\nYour gift, %s" % [g["text"], gift]
	return "Personal goal: %s. %s\nReward, %s" % [g["text"], Goals.rule_of(g["id"]), gift]

# The note over the adventure map (map_notes.gd), while there is something left to do.
static func add_note(host, row) -> Variant:
	var s = host.run().state
	if not Goals.running(s):
		return null
	return load("res://src/ui/map_notes.gd").note(host, row, "GoalNote", "GOAL " + count(s), told(host.ui, s), tone(s["goal"]["id"]),
		StatIcon.make("star", 18.0, tone(s["goal"]["id"])))

# The run panel's section.
static func section(host, side, s) -> void:
	if not Goals.active(s):
		return
	var g = s["goal"]
	side.add_child(UITheme.SectionTitle.new("Personal goal", "reached" if g["done"] else count(s)))
	var l = _words(host.ui, side, "GoalLine", told(host.ui, s), 12, UITheme.GOLD if g["done"] else UITheme.TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.set_meta("ref_source", g["gift"])

# The battle bar's chip: this battle's count, gold once it is enough.
static func battle_chip(ui, rest) -> Variant:
	if ui.run == null or ui.game == null or ui.game.sandbox or ui.encounter_id != "" or not Goals.running(ui.run.state):
		return null
	var s = ui.run.state
	if ui.game.aim == null:
		return null
	var stop = ui.run.current_node()
	var type = str(stop.get("type", "")) if stop != null else ""
	if s["goal"]["id"] == "feat_swift" and not ["elite", "boss"].has(type):
		return null
	var at = Goals.standing(s, ui.game, type)
	var chip = Button.new()
	chip.name = "GoalChip"
	chip.focus_mode = Control.FOCUS_NONE
	chip.text = "GOAL " + count(s, ui.game)
	UITheme.chip(chip, false)
	var ink = UITheme.GOLD_BRIGHT if at["met"] else tone(s["goal"]["id"])
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		chip.add_theme_color_override(c, ink)
	var tip = told(ui, s) + ("\nWin this battle and it is yours." if at["met"] else "")
	chip.tooltip_text = tip
	chip.set_meta("tap_tip", true)
	chip.mouse_entered.connect(ui._on_inspect.bind(tip))
	chip.pressed.connect(ui._on_inspect.bind(tip))
	rest.add_child(chip)
	if at["met"] and s["goal"]["id"] != "feat_swift" and _cheered != ui.battle_serial and not ui.watching:   # once a battle, as it happens
		_cheered = ui.battle_serial
		if ui.toasts != null:
			ui.toasts.say("Goal done: %s. Win this battle to earn your gift." % s["goal"]["text"])
			ui.sfx("star")
	return chip

# ---------- pieces ----------
# A gift's round seal: the champion's emblem in a gold ring.
class Seal extends Control:
	var file = ""
	func setup(path, side: float):
		file = str(path)
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) * 0.5 - 3.0
		var tex = CardWidget.texture_for(self, file, r * 2.0) if file != "" else null
		draw_circle(c, r, Color("#0a0f26"))
		if tex != null:
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			for i in range(40):
				var d = Vector2.from_angle(TAU * i / 40.0)
				pts.append(c + d * r)
				uvs.append(Vector2(0.5, 0.5) + d * 0.46)
			draw_colored_polygon(pts, Color.WHITE, uvs, tex)
		draw_arc(c, r + 1.0, 0, TAU, 48, UITheme.GOLD, 2.0, true)

# The champion's picture filling its side of the panel, cut around the face, darker towards the foot.
class Face extends Control:
	var file = ""
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, file, max(size.x, size.y * 1.5)) if file != "" else null
		if tex == null:
			return
		var ts = Vector2(tex.get_size())
		var part = size / max(size.x / ts.x, size.y / ts.y)
		var at = Vector2((ts.x - part.x) * 0.5, (ts.y - part.y) * (max(0.0, CardWidget.art_focus(file, tex, size.x / size.y) - 0.06) if size.x > size.y else 0.2))
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(at, part))
		var top = size.y * 0.65
		var dark = Color(0.02, 0.025, 0.07)
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
			PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.9), Color(dark, 0.9)]))

# One goal on offer: a big button; _tile puts the words on it.
class Tile extends Button:
	var chosen = false
	var ink = TINT
	func _init():
		flat = true
		focus_mode = Control.FOCUS_ALL
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw():
		var on = chosen or is_hovered()
		var fill = Color(Color(0.05, 0.065, 0.15).lerp(ink, 0.16 if chosen else 0.07 if on else 0.02), 0.96)
		draw_style_box(UITheme.box(fill, Color(ink, 1.0 if chosen else 0.6 if on else 0.28), 2 if chosen else 1, 10), Rect2(Vector2.ZERO, size))
