extends RefCounted
# The Team Ultimates page (Collection > Team Moves): every move two champions can make together, one for each pairing
# of playstyles. One you have unleashed shows who did it; the others show two of your own champions who could.
# Rules: src/engine/team_ult.gd, the book src/progression/team_book.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const TeamBook = preload("res://src/progression/team_book.gd")
const FaceCircle = preload("res://src/ui/face_circle.gd")
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const Favourites = preload("res://src/progression/favourites.gd")
const Medal = preload("res://src/ui/stop_medal.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const GOLD = Color("#ffd76a")
const GAP = 10
const TILE_LEAST = 330.0

var ui
var menus

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func show():
	ui.screen = "team_moves"
	ui.feature_look("team_moves")
	var page = menus.hub_page("Collection", "collection", "team_moves")
	var scroll = ScrollContainer.new()
	scroll.name = "TeamScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var box = VBoxContainer.new()
	box.name = "TeamBook"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	var moves = TeamBook.moves()
	var head = PanelContainer.new()
	box.add_child(head)
	var rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	head.add_child(rows)
	var got = TeamBook.found(ui.profile)
	var sum = RowParts.gauge(got, moves.size(), "%d of %d found" % [got, moves.size()], Vector2(190, 26))
	sum.name = "TeamSummary"
	sum.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(sum)
	var intro = ui._add_label(rows, "With two champions on the board, the second one charges beside your Ultimate. When both are full they strike together. Which move it is depends on how the two play; their regions add the rest.", 14, UITheme.DIM)
	intro.name = "TeamIntro"
	var room = menus.page_w() - 16.0
	var grid = GridContainer.new()
	grid.name = "TeamMoves"
	grid.columns = max(1, int((room + GAP) / (TILE_LEAST + GAP)))
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	box.add_child(grid)
	var w = floor((room - GAP * (grid.columns - 1)) / grid.columns)
	var mine = by_style(ui.db, ui.progression, ui.profile)
	for m in moves:
		_tile(grid, m, w, mine)
	ui.render_count += 1

# Your champions by playstyle, the ones you would reach for first: favourites, then the highest level.
static func by_style(db, prog, profile: Dictionary) -> Dictionary:
	var ids = db.champions.keys().filter(func(id): return prog.is_unlocked(id))
	ids.sort_custom(func(a, b): return [-prog.level(a), a] < [-prog.level(b), b])
	var out = {}
	for id in Favourites.first(profile, ids):
		var s = ChampionFilters.playstyle(db, id)
		out[s] = out.get(s, []) + [id]
	return out

# Two of them who could make this move ([] when you have nobody for one side). `n` spreads the names over the page.
static func could(mine: Dictionary, styles: Array, n: int) -> Array:
	var a = mine.get(styles[0], [])
	var b = mine.get(styles[1], [])
	if a.is_empty() or b.is_empty() or (styles[0] == styles[1] and a.size() < 2):
		return []
	var i = n % min(3, a.size())
	var j = n % min(3, b.size())
	if styles[0] == styles[1] and i == j:
		j = (i + 1) % a.size()
	return [a[i], b[j]]

func _tile(grid, m: Dictionary, w: float, mine: Dictionary):
	var e = TeamBook.entry(ui.profile, m["id"])
	var known = not e.is_empty()
	var tile = PanelContainer.new()
	tile.name = "TeamMove_" + str(m["id"])
	tile.custom_minimum_size.x = w
	tile.add_theme_stylebox_override("panel", UITheme.glass(known, 10))
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(tile)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)
	var arts = ["", ""]
	var line = ""
	if known:
		arts = [str(ui.db.art_file(e["lead"])) if ui.db.cards.has(e["lead"]) else "", str(ui.db.art_file(e["with"])) if ui.db.cards.has(e["with"]) else ""]
		line = "Used %s" % (["once", "twice"][int(e["n"]) - 1] if int(e["n"]) <= 2 else "%d times" % int(e["n"]))
		if ui.db.cards.has(e["lead"]) and ui.db.cards.has(e["with"]):
			line += ", last by %s and %s" % [_short(ui.db.cards[e["lead"]]["name"]), _short(ui.db.cards[e["with"]]["name"])]
	else:
		var two = could(mine, m["styles"], grid.get_child_count())
		if not two.is_empty():
			var c = two.map(func(id): return ui.db.champions[id])
			arts = c.map(func(x): return str(ui.db.art_file(x["card"])))
			line = "Try %s with %s" % [_short(c[0]["name"]), _short(c[1]["name"])]
	var faces = Pair.new().setup(arts, known, 58.0 if UITheme.phone_pages else 70.0)
	faces.name = "TeamFaces"
	row.add_child(faces)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var styles = m["styles"].map(func(s): return style_name(s).to_upper())
	var how = ui._add_label(col, " + ".join(PackedStringArray(styles)), 11)
	UITheme.heading(how, 11, UITheme.GOLD if known else UITheme.DIM, 1, 700)
	var title = ui._add_label(col, str(e["name"]) if known else str(m["name"]), 17)
	UITheme.heading(title, 17, UITheme.GOLD_BRIGHT if known else UITheme.TEXT, 1, 800)
	ui._add_label(col, str(m["text"]), 14, UITheme.TEXT if known else UITheme.DIM)
	if line != "":
		var gap = Control.new()   # who could is told at the foot, on one line along the row
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(gap)
		var l = ui._add_label(col, line, 12, GOLD if known else Color("#8fc0ff"))
		l.name = "TeamWho"

static func style_name(id: String) -> String:
	for c in ChampionFilters.CATEGORIES:
		if c[0] == id:
			return c[1]
	return id

static func _short(full) -> String:
	return str(full).get_slice(",", 0)

# The two faces side by side, one a little over the other; dim until the move is found.
class Pair extends Control:
	var arts = ["", ""]
	var known = false
	var d = 60.0
	func setup(files: Array, is_known: bool, across: float) -> Control:
		arts = files
		known = is_known
		d = across
		custom_minimum_size = Vector2(d * 1.68, d + 6.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var r = d / 2.0
		for i in [1, 0]:
			var c = Vector2(r + 1.0 + i * d * 0.64, size.y / 2.0)
			var band = max(3.0, r * 0.11)
			Medal.draw(self, c, r - 1.0, band, UITheme.GOLD if known else Color("#5a688f"), Color("#0b1230"))
			FaceCircle.draw(self, arts[i], c, r - band - 1.6, Color.WHITE if known else Color(0.50, 0.54, 0.66))
