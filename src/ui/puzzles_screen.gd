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
	# Picture tiles, as many across as the page holds (UI pass 5, 2026-12-11: one narrow row per puzzle left most of
	# the page empty): the champion's picture, the puzzle's name, its difficulty and a solved mark; a tap plays it.
	var cell = TILE_PHONE if UITheme.phone_pages else TILE
	# each row runs to the page's edge (18 px for the scroll bar)
	var room = ui.menus.page_w() - 18.0
	var across = max(1, int(floor((room + 12.0) / (cell.x + 12.0))))
	cell.x = max(cell.x, floor((room - 12.0 * (across - 1)) / across))
	var builds = []
	for pz in shown:
		builds.append(_cell.bind(pz, cell))
	LazyList.grid(list, cell, builds, Vector2(12, 12), false)

func _chip(row, text, on, call):
	var b = ui._add_button(row, text, call)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", UITheme.fs(12))
	UITheme.chip(b, on)
	b.custom_minimum_size = Vector2(0, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

const TILE = Vector2(196, 288)
const TILE_PHONE = Vector2(184, 314)
func _cell(parent, pz, cell):
	var solved = Puzzles.is_solved(ui.profile, pz["id"])
	var tile = Button.new()
	tile.name = "PuzzlePlay_" + pz["id"]
	tile.custom_minimum_size = cell
	tile.clip_contents = true
	tile.pressed.connect(ui.start_puzzle.bind(pz["id"]))
	tile.set_meta("sfx", "confirm")
	var edge = UITheme.GOOD if solved else UITheme.LINE_BRIGHT
	var normal = UITheme.box(Color(0.03, 0.05, 0.14, 0.95), Color(edge, 0.7), 2, 10)
	var hover = UITheme.box(Color(0.05, 0.07, 0.18, 0.95), UITheme.GOLD, 2, 10)
	for st in ["normal", "focus", "disabled"]:
		tile.add_theme_stylebox_override(st, normal)
	for st in ["hover", "pressed", "hover_pressed"]:
		tile.add_theme_stylebox_override(st, hover)
	parent.add_child(tile)
	var champ = ui.db.champions.get(pz["champion"], {})
	var card_id = str(champ.get("card", ""))
	var art_h = cell.y - (104.0 if not UITheme.phone_pages else 140.0)
	if ui.db.cards.has(card_id):
		var art = ui.CardWidget.new()
		var info = ui._card_info(card_id)
		info["art_only"] = true
		art.setup(info)
		art.position = Vector2(2, 2)
		art.size = Vector2(cell.x - 4, art_h)
		art.custom_minimum_size = art.size
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
	var col = VBoxContainer.new()
	col.position = Vector2(10, art_h + 6)
	col.size = Vector2(cell.x - 20, cell.y - art_h - 8)
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(col)
	var name = str(pz.get("name", ""))
	var parts = name.split(": ", true, 1)
	var who = ui._add_label(col, parts[0] if parts.size() > 1 else str(champ.get("name", "")), 11, UITheme.CAPTION)
	who.autowrap_mode = TextServer.AUTOWRAP_OFF
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var title = ui._add_label(col, parts[1] if parts.size() > 1 else name, 15)
	UITheme.heading(title, 15, UITheme.TEXT, 1, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.custom_minimum_size.y = 38
	var d = int(pz.get("difficulty", 1))
	var stars = "★".repeat(d) + "☆".repeat(3 - d)
	var e = Puzzles.entry(ui.profile, pz["id"]) if ui.profile.get("puzzles", {}).has(pz["id"]) else {}
	var state = "Solved" if solved else ("%d tries" % int(e.get("tries", 0)) if int(e.get("tries", 0)) > 0 else "Nexus %d" % int(pz["enemy"].get("nexus", 0)))
	var f = ui._add_label(col, "%s  %s" % [stars, state], 12, UITheme.GOOD if solved else UITheme.GOLD)
	f.autowrap_mode = TextServer.AUTOWRAP_OFF
	f.tooltip_text = Puzzles.DIFFICULTY_NAMES.get(d, "")
	var sym = UITheme.symbols()
	if sym != null:
		f.add_theme_font_override("font", sym)
	for l in [who, title, f]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if solved:   # a green tick in the picture's corner
		var tick = ui._add_label(tile, "✓", 22, UITheme.GOOD)
		if sym != null:
			tick.add_theme_font_override("font", sym)
		tick.position = Vector2(cell.x - 34, 6)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE

func refresh():
	ui.menus.show_battles()
