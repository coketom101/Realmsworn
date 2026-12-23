extends RefCounted
# Monster bounties on the screen (rules: src/progression/bounties.gd; the board's own page: src/ui/bounty_board.gd):
# the pictures the board and the runs share, the panel that shows a clue you just found, the panel that asks for
# another tool when yours did nothing, and the monster standing behind its half of the battle table.
const Bounties = preload("res://src/progression/bounties.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")

const GREEN = Color("#a9e27c")       # tracks and clues
const RED = Color("#ff8a6a")
const DARK_LIGHT = 0.16              # how much of a monster nobody has a clue about can be seen

static func art(id) -> String:
	return ArtFolder.find("bounties", str(id))

# How clearly a monster shows on its poster: a shape in the dark at first, the whole painting with every clue.
static func light(profile, id) -> float:
	if Bounties.times_slain(profile, id) > 0:
		return 1.0
	return lerpf(DARK_LIGHT, 1.0, float(Bounties.clues(profile, id)) / max(1, Bounties.clue_total()))

# A painting cut to its box around the monster's head, with a dark foot for words over it.
class Portrait extends Control:
	var file = ""
	var shine = 1.0
	var foot = 0.5       # how much of its height the dark foot takes
	var rim = Color(1, 1, 1, 0.12)
	func setup(path, bright = 1.0):
		file = str(path)
		shine = bright
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#070a18"))
		var tex = CardWidget.texture_for(self, file, max(size.x, size.y * 1.5)) if file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var k = max(r.size.x / ts.x, r.size.y / ts.y)
			var src = r.size / k
			draw_texture_rect_region(tex, r, Rect2(Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * 0.2), src), Color(shine, shine, shine * 1.08))
		if foot > 0.0:
			var top = size.y * (1.0 - foot)
			var dark = Color(0.02, 0.025, 0.07)
			draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
				PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.95), Color(dark, 0.95)]))
		draw_rect(r, rim, false, 1.0)

# One hunting tool: its picture, dark with a red cross once you know it does nothing, in gold when it is the one.
class ToolTile extends Button:
	var file = ""
	var out = false        # ruled out
	var sure = false       # the only one left
	var chosen = false
	func setup(ui, t: Dictionary, side: float):
		name = "Tool_" + str(t["id"])
		file = str(ui.db.art_file(t["card"]))
		flat = true
		text = ""
		set_meta("compact", true)
		custom_minimum_size = Vector2(side, side)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		return self
	func _draw():
		var r = Rect2(Vector2.ZERO, size).grow(-2)
		draw_rect(r, Color("#0a0f26"))
		var tex = CardWidget.texture_for(self, file, size.x) if file != "" else null
		if tex != null:
			draw_texture_rect(tex, r, false, Color(0.28, 0.28, 0.34) if out else (Color.WHITE if chosen or is_hovered() or sure else Color(0.82, 0.82, 0.86)))
		if out:
			var g = size.x * 0.26
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(size / 2.0 - d * g, size / 2.0 + d * g, Color(0, 0, 0, 0.7), 7.0, true)
				draw_line(size / 2.0 - d * g, size / 2.0 + d * g, RED, 3.5, true)
		var rim = UITheme.GOLD_BRIGHT if chosen else (GREEN if sure else Color(1, 1, 1, 0.45 if is_hovered() and not disabled else 0.16))
		draw_rect(r, rim, false, 3.0 if chosen else (2.0 if sure else 1.0))

# Inner classes can't call this script's own static functions, so what they share is in a class.
class Kit:
	# A paw print of radius r (map badges, pips).
	static func paw(on: CanvasItem, c: Vector2, r: float, col: Color):
		on.draw_circle(c + Vector2(0, r * 0.3), r * 0.46, col, true, -1.0, true)
		for x in [-0.66, -0.24, 0.24, 0.66]:
			on.draw_circle(c + Vector2(x * r, -r * (0.42 if absf(x) > 0.5 else 0.72) + r * 0.12), r * 0.21, col, true, -1.0, true)

# The clue pips: a filled paw for each one found.
class Pips extends Control:
	var have = 0
	var most = 4
	var col = GREEN
	func setup(n: int, of: int, side = 18.0):
		have = n
		most = of
		name = "CluePips"
		custom_minimum_size = Vector2((side + 5) * of, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		for i in range(most):
			Kit.paw(self, Vector2((size.y + 5) * i + size.y / 2.0, size.y / 2.0), size.y * 0.5, col if i < have else Color(1, 1, 1, 0.18))

static func paw(on: CanvasItem, c: Vector2, r: float, col: Color):
	Kit.paw(on, c, r, col)

# ---------- panels over the map ----------
# What waits to be told once the map is up: a clue just found, else a new tool to choose. Nothing = null.
static func over_map(ui) -> Variant:
	if ui.profile == null or ui.run == null or ui.run.state.has("guided"):
		return null
	if ui.run.state.has("tracks"):
		var n = Bounties.news(ui.profile, str(ui.run.state["tracks"]["monster"]))
		if not n.is_empty():
			return clue_panel(ui, n["monster"], n["clue"])
	if bool(ui.run.state.get("bounty_hunt", {}).get("pick", false)):
		return tool_panel(ui)
	return null

# The empty panel both use: the monster's painting beside the words (above them on an upright phone).
static func _panel(ui, name: String, id: String, bright: float) -> Array:
	for c in ui.screen_root.get_children():
		if c.name == name:
			c.name = name + "Old"
	var shade = ColorRect.new()
	shade.name = name
	shade.color = Color(0, 0, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)   # over the screen's edge margins too
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 50
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.name = name + "Box"
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var upright = UITheme.upright and UITheme.phone_pages
	var cols = VBoxContainer.new() if upright else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14 if upright else 22)
	box.add_child(cols)
	var pic = Portrait.new().setup(art(id), bright)
	pic.foot = 0.0
	pic.custom_minimum_size = Vector2(480, 190) if upright else Vector2(280, 360)
	cols.add_child(pic)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 480
	cols.add_child(v)
	return [shade, v]

static func _words(ui, v, name, text, size, tone) -> Label:
	var l = ui._add_label(v, text, size, tone)
	l.name = name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func clue_panel(ui, id: String, c: Dictionary) -> Control:
	var parts = _panel(ui, "CluePanel", id, light(ui.profile, id))
	var v = parts[1]
	var m = Bounties.monster(id)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	UITheme.heading(ui._add_label(row, "FRESH TRACKS", 15), 15, GREEN, 3, 700)
	row.add_child(Pips.new().setup(int(c["n"]), Bounties.clue_total()))
	UITheme.heading(ui._add_label(v, str(m["name"]).to_upper(), 28), 28, UITheme.GOLD, 3, 700)
	for i in range(c["lines"].size()):
		_words(ui, v, "ClueLine%d" % i, "\u201c%s\u201d" % c["lines"][i], 16, UITheme.TEXT)
	var gone = c["rules_out"].map(func(t): return Bounties.tool_name(t))
	_words(ui, v, "ClueRulesOut", "Ruled out: %s." % ", ".join(PackedStringArray(gone)), 14, RED)
	tools_row(ui, v, id, 62.0)
	if c["found"] != "":
		_words(ui, v, "ClueFound", "It fears the %s." % Bounties.tool_name(c["found"]), 17, UITheme.GOLD_BRIGHT)
	var p = ui.db.powers.get(c["power"], {})
	if not p.is_empty():
		_words(ui, v, "CluePower", "You also learn a power of it, %s: %s" % [p["name"], bare(p["text"])], 14, UITheme.DIM)
	if int(c["n"]) == int(Bounties.numbers()["hunt_at"]):
		_words(ui, v, "ClueReady", "You know enough to hunt it: see Quests > Bounties. Each clue more makes the hunt surer, each clue less makes it pay more.", 14, GREEN)
	var ok = UITheme.primary(ui._add_button(v, "GOOD TO KNOW", func():
		Bounties.saw_news(ui.profile, id)
		ui.saves.save(ui.PROFILE, ui.profile)
		parts[0].visible = false
		parts[0].queue_free()
		over_map(ui)))
	ok.name = "ClueOk"
	ok.set_meta("back", true)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.custom_minimum_size = Vector2(200, 50)
	ui.sfx("kw_roar")
	return parts[0]

# All six tools, the wrong ones crossed out.
static func tools_row(ui, box, id, side: float, picked := "", on_pick = null) -> HFlowContainer:
	var row = HFlowContainer.new()
	row.name = "ToolsRow"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	box.add_child(row)
	var left = Bounties.tools_left(ui.profile, id)
	for t in Bounties.tools():
		var b = ToolTile.new().setup(ui, t, side)
		b.out = not left.has(t["id"])
		b.sure = left.size() == 1 and not b.out
		b.chosen = picked == t["id"]
		b.disabled = b.out or on_pick == null
		b.tooltip_text = "%s\n%s" % [t["name"], "You know this does nothing." if b.out else ("It fears this." if b.sure else str(t["effect"]))]
		if on_pick != null and not b.out:
			b.pressed.connect(on_pick.bind(str(t["id"])))
		row.add_child(b)
	return row

# The tool did nothing: another one from the pack for its lair.
static func tool_panel(ui) -> Control:
	var h = Bounties.hunt(ui.run)
	var m = Bounties.monster(h["monster"])
	var parts = _panel(ui, "ToolPanel", h["monster"], 1.0)
	var v = parts[1]
	UITheme.heading(ui._add_label(v, "CHOOSE ANOTHER TOOL", 22), 22, UITheme.GOLD, 3, 700)
	_words(ui, v, "ToolWhy", "The %s did nothing to %s. It fled to its lair, and you follow. What else is in your pack?" % [Bounties.tool_name(h["crossed"][-1]), m["name"]], 16, UITheme.TEXT)
	var left = Bounties.pack_tools(h)
	for id in left:
		var t = Bounties.tool(id)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var pick = func():
			if not Bounties.choose_tool(ui.run, id):
				return
			ui.save_run()
			ui.show_run()
		var tile = ToolTile.new().setup(ui, t, 58.0)
		tile.sure = left.size() == 1
		tile.pressed.connect(pick)
		row.add_child(tile)
		var words = VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(words)
		ui._add_label(words, str(t["name"]), 17, UITheme.GOLD_BRIGHT)
		_words(ui, words, "ToolText", str(t["effect"]), 14, UITheme.DIM)
		var b = UITheme.pick(ui._add_button(row, "TAKE", pick))
		b.name = "TakeTool_" + id
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(96, 44)
	return parts[0]

# A monster's power without the word that says whose it is.
static func bare(text) -> String:
	for w in ["Monster hide. ", "Monster. ", "Second phase. "]:
		text = str(text).trim_prefix(w)
	return text

# ---------- in battle ----------
# The monster of the battle on the table ({} for any other).
static func in_battle(ui) -> Dictionary:
	if ui.run == null or ui.run.state.get("status", "") != "combat" or ui.run.current_node() == null:
		return {}
	return Bounties.of_enemy(ui.run.current_node().get("enemy"))

# The monster behind its units, as a giant boss stands there, but in one piece.
# (Not a class of its own: inheriting from a class inside another script makes Godot keep the parsed source of that
# script and of everything it uses, 15 MB here.)
static func beast(main, id: String) -> Control:
	var b = GiantUI.Painting.new()
	b.setup(main, "", {"parts": [], "aim": -1})
	b.name = "BountyPainting"
	b.file = ArtFolder.find("bounties", id)
	b.fallen = 0.0
	return b
