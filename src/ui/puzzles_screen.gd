extends RefCounted
# Battles > Puzzles: one "win this round" puzzle per champion (src/content/puzzles.gd). Filters for solved and
# difficulty, a champion search, and PLAY on every puzzle. The battle itself is a normal battle with the puzzle's
# config (main.start_puzzle); its top bar has the goal chip with hints (main._puzzle_chip).
const UITheme = preload("res://src/ui/ui_theme.gd")
const Puzzles = preload("res://src/content/puzzles.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")

const SHOWS = [["", "All"], ["open", "Unsolved"], ["solved", "Solved"]]

var ui
var show_kind = ""
var difficulty = 0
var search = ""
var shown = []   # the puzzles the last render listed (tests read it)

func _init(main_ui):
	ui = main_ui

func filtered(list) -> Array:
	var q = search.strip_edges().to_lower()
	return list.filter(func(pz):
		var solved = Puzzles.is_solved(ui.profile, pz["id"])
		if show_kind == "open" and solved or show_kind == "solved" and not solved:
			return false
		if difficulty > 0 and int(pz.get("difficulty", 1)) != difficulty:
			return false
		if q != "":
			var champ = ui.db.champions.get(pz["champion"], {})
			var words = (str(champ.get("name", "")) + " " + str(pz.get("name", "")) + " " + str(champ.get("region", ""))).to_lower()
			if not words.contains(q):
				return false
		return true)

func show(page):
	var all = Puzzles.available(ui.db)
	var bar = PanelContainer.new()
	page.add_child(bar)
	var row = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	bar.add_child(row)
	var find = LineEdit.new()
	find.name = "PuzzleSearch"
	find.placeholder_text = "Find a champion"
	find.text = search
	find.custom_minimum_size = Vector2(200, 34)
	find.text_submitted.connect(func(t): search = t; refresh())
	row.add_child(find)
	for s in SHOWS:
		_chip(row, s[1], show_kind == s[0], func(): show_kind = s[0]; refresh())
	_chip(row, "Any difficulty", difficulty == 0, func(): difficulty = 0; refresh())
	for d in [1, 2, 3]:
		_chip(row, Puzzles.DIFFICULTY_NAMES[d], difficulty == d, func(): difficulty = d; refresh())
	var done = Puzzles.solved_count(ui.profile, all)
	var sum = ui._add_label(row, "Solved %d of %d" % [done, all.size()], 13, UITheme.GOLD if done > 0 else UITheme.DIM)
	sum.name = "PuzzleSummary"
	sum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var how = ui._add_label(page, "Win before this round ends: bring the enemy Nexus to 0 with the cards you are given. The enemy only blocks. Stuck? Press the puzzle chip in the battle for a hint.", 13, UITheme.DIM)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll = ScrollContainer.new()
	scroll.name = "PuzzleScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	shown = filtered(all)
	if all.is_empty():
		ui._add_label(list, "No puzzles: the packs of their champions are turned off.", 15, UITheme.DIM)
		return
	if shown.is_empty():
		ui._add_label(list, "No puzzles match these filters.", 15, UITheme.DIM)
		return
	var w = ui.menus.page_w() - 24.0
	var cell_w = w if UITheme.phone_pages else max(300.0, floor((w - 14.0) / 2.0))
	var cell = Vector2(cell_w, 104 if not UITheme.phone_pages else 120)
	var builds = []
	for pz in shown:
		builds.append(_cell.bind(pz, cell))
	LazyList.grid(list, cell, builds, Vector2(14, 12), false)

func _chip(row, text, on, call):
	var b = ui._add_button(row, text, call)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", UITheme.fs(12))
	UITheme.chip(b, on)
	b.custom_minimum_size = Vector2(0, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _cell(parent, pz, cell):
	var solved = Puzzles.is_solved(ui.profile, pz["id"])
	var panel = PanelContainer.new()
	panel.name = "PuzzleCell_" + pz["id"]
	panel.custom_minimum_size = cell
	var edge = UITheme.GOOD if solved else UITheme.LINE_BRIGHT
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.05, 0.14, 0.95), Color(edge, 0.55), 1, 8))
	parent.add_child(panel)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var champ = ui.db.champions.get(pz["champion"], {})
	var card_id = str(champ.get("card", ""))
	var box = Control.new()
	box.custom_minimum_size = Vector2(76, 76)
	box.clip_contents = true
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(box)
	if ui.db.cards.has(card_id):
		var art = ui.CardWidget.new()
		var info = ui._card_info(card_id)
		info["art_only"] = true
		art.setup(info)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(art)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var title = ui._add_label(col, str(pz.get("name", "")), 15)
	UITheme.heading(title, 15, UITheme.TEXT, 1, 700)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var d = int(pz.get("difficulty", 1))
	var stars = "★".repeat(d) + "☆".repeat(3 - d)
	var facts = "%s  %s  -  Enemy Nexus %d" % [stars, Puzzles.DIFFICULTY_NAMES.get(d, ""), int(pz["enemy"].get("nexus", 0))]
	var f = ui._add_label(col, facts, 12, UITheme.GOLD_DIM)
	var sym = UITheme.symbols()
	if sym != null:
		f.add_theme_font_override("font", sym)
	var e = Puzzles.entry(ui.profile, pz["id"]) if ui.profile.get("puzzles", {}).has(pz["id"]) else {}
	var state = "Solved" if solved else ("%d tries" % int(e.get("tries", 0)) if int(e.get("tries", 0)) > 0 else "New")
	ui._add_label(col, "%s  -  %s" % [str(champ.get("region", "")), state], 12, UITheme.GOOD if solved else UITheme.DIM)
	var play = ui._add_button(row, "RETRY" if solved else "PLAY", ui.start_puzzle.bind(pz["id"]))
	play.name = "PuzzlePlay_" + pz["id"]
	UITheme.primary(play)
	play.custom_minimum_size = Vector2(92, 40)
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func refresh():
	ui.menus.show_battles()
