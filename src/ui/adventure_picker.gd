extends RefCounted
# "Choose your adventure" (Thomas, 2026-12-06 phone playtest: he missed the paged picture view of every adventure
# and wanted the Journeys shown the same way, after he has finished setting up his champion). Reached from the setup
# page (src/ui/adventure_setup.gd) with CHOOSE ADVENTURE. Pages, swiped or turned with the arrows:
#   page 1 - the champion's Journey: its four legs as tall picture tiles, each with its region's painting for that leg
#            (src/content/region_art.gd: four per region, shared by the region's champions);
#   then   - every adventure the champion can take as picture tiles (easiest first), Nightmares on pages of their own.
# Tapping a tile chooses it (gold rim, the page's backdrop turns to its picture); EMBARK sits in the footer, outside the
# pages, so it is always on screen. The page maths (tiles per page, the pages) are plain functions, tested headless.
const UITheme = preload("res://src/ui/ui_theme.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const WinMarks = preload("res://src/progression/win_marks.gd")

const GAP = 14.0
const ARROW_W = 56.0
const TILE_MIN = Vector2(340, 200)     # an adventure tile is never smaller than this
const COLS_MAX = 4
const ROWS_MAX = 3
# Height the page's other parts take: title bar, chips row, dots, footer and the gaps between them.
const PAGE_REST = 70.0 + 46.0 + 22.0 + 76.0 + 12.0 * 4

var setup      # AdventureSetup
var menus
var ui
var page = 0          # the page showing
var pages = []        # the last plan (tests read it)
var pager = null      # the page area (tests read it)

func _init(adventure_setup):
	setup = adventure_setup
	menus = setup.menus
	ui = setup.ui

func db():
	return ui.db

func prog():
	return ui.progression

# ---------- the plan (no UI) ----------
# The adventures this champion may take, easiest first, Nightmares last: [normal ids, nightmare ids].
func adventure_ids(champ) -> Array:
	var normal = []
	var nightmare = []
	for aid in menus.adventure_order():
		var adv = db().adventures[aid]
		if adv.get("generated", false) or not db().adventure_champions(adv).has(champ):
			continue
		(nightmare if adv.get("nightmare", false) else normal).append(aid)
	return [normal, nightmare]

# Columns and rows of adventure tiles that fit `room` (the page area without the arrows).
static func grid_for(room: Vector2) -> Vector2i:
	var cols = clampi(int(floor((room.x + GAP) / (TILE_MIN.x + GAP))), 1, COLS_MAX)
	var rows = clampi(int(floor((room.y + GAP) / (TILE_MIN.y + GAP))), 1, ROWS_MAX)
	return Vector2i(cols, rows)

# The pages: {kind: "journey"} first when the champion has legs, then {kind: "adventures", ids, nightmare}.
static func plan_pages(has_journey: bool, normal: Array, nightmare: Array, per_page: int) -> Array:
	var out = []
	if has_journey:
		out.append({"kind": "journey"})
	per_page = max(1, per_page)
	for group in [[normal, false], [nightmare, true]]:
		var ids = group[0]
		for i in range(0, ids.size(), per_page):
			out.append({"kind": "adventures", "ids": ids.slice(i, i + per_page), "nightmare": group[1]})
	return out

# The first page of a kind ("journey", "adventures", "nightmares"), or -1.
static func first_page(list: Array, which: String) -> int:
	for i in range(list.size()):
		var p = list[i]
		if which == "journey" and p["kind"] == "journey":
			return i
		if p["kind"] == "adventures" and p["nightmare"] == (which == "nightmares") and which != "journey":
			return i
	return -1

# The page area's size on this screen.
func room() -> Vector2:
	var m = ui.edge_margins
	var h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 600 else 720.0
	var w = ui._content_w() - (ARROW_W + 10.0) * 2.0
	h -= m[1] + m[3] + PAGE_REST + (26.0 if ui.message != "" else 0.0)
	return Vector2(max(w, TILE_MIN.x), max(h, TILE_MIN.y))

func build_plan(champ) -> Array:
	var g = grid_for(room())
	var ids = adventure_ids(champ)
	var legs = Journeys.new(db(), prog()).legs(champ)
	return plan_pages(not legs.is_empty(), ids[0], ids[1], g.x * g.y)

# The page that holds what the setup has chosen (the Journey for a leg), else the first.
func page_of_choice(list) -> int:
	if int(setup.plan.get("journey", -1)) >= 0:
		return max(0, first_page(list, "journey"))
	var aid = str(setup.plan.get("adventure", ""))
	for i in range(list.size()):
		if list[i]["kind"] == "adventures" and list[i]["ids"].has(aid):
			return i
	return 0

# The picture for a Journey leg: its region's painting for that leg, else the leg's adventure picture.
func leg_picture(champ, leg) -> String:
	var region = str(db().champions.get(champ, {}).get("region", ""))
	var pic = RegionArt.find(region, int(leg["index"]) + 1)
	if pic == "" and str(leg.get("adventure", "")) != "":
		pic = ArtFolder.find("adventures", leg["adventure"])
	return pic

# What the backdrop shows: the chosen leg's or adventure's picture ("" = the usual one).
func backdrop_picture() -> String:
	var champ = setup.champion()
	var leg = int(setup.plan.get("journey", -1))
	if leg >= 0:
		var l = Journeys.new(db(), prog()).leg(champ, leg)
		if not l.is_empty():
			return leg_picture(champ, l)
	var aid = str(setup.plan.get("adventure", ""))
	return ArtFolder.find("adventures", aid) if aid != "" else ""

# ---------- the page ----------
func open():
	pages = build_plan(setup.champion())
	page = page_of_choice(pages)
	show()

func show():
	var champ = setup.champion()
	if not db().champions.has(champ):
		menus.show_adventures()
		return
	ui.screen = "choose_adventure"
	if pages.is_empty():
		pages = build_plan(champ)
	page = clampi(page, 0, max(0, pages.size() - 1))
	var name = str(db().champions[champ]["name"])
	var top = menus._header(name + "  -  Choose your adventure", true, back)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chips_row(top)
	var row = HBoxContainer.new()
	row.name = "PickerRow"
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(row)
	var prev = _arrow(row, "<", turn.bind(-1))
	prev.name = "PickerPrev"
	prev.disabled = page <= 0
	var area = Pager.new()
	area.name = "PickerPage"
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.on_swipe = turn
	row.add_child(area)
	pager = area
	var next = _arrow(row, ">", turn.bind(1))
	next.name = "PickerNext"
	next.disabled = page >= pages.size() - 1
	if not pages.is_empty():
		var p = pages[page]
		if p["kind"] == "journey":
			_journey_page(area, champ)
		else:
			_adventure_page(area, champ, p["ids"])
	_dots(top)
	setup._footer(top)
	ui.backdrop_picture = backdrop_picture()
	ui.update_backdrop()
	ui.render_count += 1

func back():
	ui.backdrop_picture = ""
	setup.show()

func turn(by):
	var to = clampi(page + int(by), 0, max(0, pages.size() - 1))
	if to == page:
		return
	page = to
	ui._click()
	show()

func jump(which):
	var at = first_page(pages, which)
	if at >= 0 and at != page:
		page = at
		show()

func _arrow(parent, text, callback):
	var b = ui._add_button(parent, text, callback)
	b.custom_minimum_size = Vector2(ARROW_W, 120)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f = UITheme.display(700, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 26)
	return b

func _chips_row(top):
	var bar = HBoxContainer.new()
	bar.name = "PickerChips"
	bar.add_theme_constant_override("separation", 6)
	top.add_child(bar)
	var at = pages[page]["kind"] if not pages.is_empty() else ""
	var night = at == "adventures" and pages[page]["nightmare"]
	for c in [["journey", "Journey"], ["adventures", "Adventures"], ["nightmares", "Nightmares"]]:
		if first_page(pages, c[0]) < 0:
			continue
		var on = (c[0] == "journey" and at == "journey") or (c[0] == "adventures" and at == "adventures" and not night) or (c[0] == "nightmares" and night)
		var b = UITheme.tab(ui._add_button(bar, c[1], jump.bind(c[0])), on)
		b.name = "PickerJump_" + c[0]
		b.custom_minimum_size = Vector2(150, 36)
		if UITheme.upright and UITheme.phone_pages:   # 600 wide: the three share the row
			b.custom_minimum_size.x = 0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UITheme.upright and UITheme.phone_pages:
		return   # (no room for the swipe hint; the dots and arrows say it)
	var fill = Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(fill)
	var hint = ui._add_label(bar, "Swipe or use the arrows to turn the page", 12, UITheme.FAINT)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF

func _dots(top):
	var d = Dots.new()
	d.name = "PickerDots"
	d.count = pages.size()
	d.at = page
	d.custom_minimum_size = Vector2(0, 22)
	top.add_child(d)

# The Journey: a line about it, then its legs side by side, each a tall picture tile.
func _journey_page(area, champ):
	var j = Journeys.new(db(), prog())
	var t = j.template_for(champ)
	var legs = j.legs(champ)
	var box = VBoxContainer.new()
	box.name = "JourneyPage"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	area.add_child(box)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var title = ui._add_label(head, str(t.get("name", "Journey")).to_upper(), 18)
	UITheme.heading(title, 18, UITheme.GOLD, 3, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	if UITheme.upright and UITheme.phone_pages:
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var done = legs.filter(func(l): return l["done"]).size()
	var count = ui._add_label(head, "%d of %d legs done" % [done, legs.size()], 13, UITheme.GOLD_DIM)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	var line = ui._add_label(box, "Each leg is an adventure told in %s's own story; the first clear pays its reward." % db().champions[champ]["name"], 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.max_lines_visible = 1
	var upright = UITheme.upright and UITheme.phone_pages
	var row = HBoxContainer.new()
	if upright:   # 600 wide: the legs two by two
		row = GridContainer.new()
		row.columns = 2
		row.add_theme_constant_override("h_separation", int(GAP))
		row.add_theme_constant_override("v_separation", int(GAP))
	row.name = "JourneyLegs"
	row.add_theme_constant_override("separation", int(GAP))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	var chosen = int(setup.plan.get("journey", -1))
	for leg in legs:
		var adv = db().adventures.get(leg["adventure"], {})
		var tile = ArtTile.new()
		tile.name = "ChooseLeg%d" % leg["index"]
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(150, 200) if not upright else Vector2(100, 160)
		var diff = int(adv.get("difficulty", 1))
		tile.stars = diff
		tile.star_total = max(3, diff)
		tile.selected = int(leg["index"]) == chosen
		if leg["done"]:
			tile.tag = "DONE"
		elif tile.selected:
			tile.tag = "CHOSEN"
		else:
			tile.tag = "LEG %d" % (int(leg["index"]) + 1)
		tile.locked_reason = leg["why"] if not leg["done"] else ""
		tile.crest = str(db().champions.get(champ, {}).get("region", ""))
		var story = leg["outro"] if leg["done"] else leg["intro"]
		var reward = "First clear: " + menus._journey_reward_text(leg["reward"])
		tile.setup(str(leg["name"]).to_upper(), [story, str(adv.get("name", "?")), reward], leg_picture(champ, leg))
		tile.tooltip_text = "%s\n%s\n%s" % [story, adv.get("name", "?"), reward] if leg["why"] == "" else "Locked: " + leg["why"]
		if leg["done"] or leg["why"] != "":
			tile.disabled = true
		else:
			tile.pressed.connect(choose_leg.bind(int(leg["index"])))
		row.add_child(tile)

# A page of adventures as picture tiles, in a grid that fills the page.
func _adventure_page(area, champ, ids):
	var g = grid_for(room())
	var grid = GridContainer.new()
	grid.name = "AdventureGrid"
	grid.columns = g.x
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	area.add_child(grid)
	var chosen = str(setup.plan.get("adventure", "")) if int(setup.plan.get("journey", -1)) < 0 else ""
	for aid in ids:
		var adv = db().adventures[aid]
		var why = prog().why_adventure_locked(aid)
		var diff = int(adv.get("difficulty", 1))
		var done = int(ui.profile["adventures"]["completed"].get(aid, 0))
		var tile = ArtTile.new()
		tile.name = "ChooseAdv_" + aid.replace(":", "_")
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(160, 120)
		tile.stars = diff
		tile.star_total = max(3, diff)
		tile.locked_reason = why
		tile.selected = aid == chosen
		if tile.selected:
			tile.tag = "CHOSEN"
		elif adv.get("nightmare", false):
			tile.tag = "NIGHTMARE"
			tile.tag_color = Color(1.0, 0.45, 0.5)
			tile.title_color = Color(1.0, 0.62, 0.62)
		elif adv.has("region"):
			tile.tag = str(adv["region"])
		if RegionIcon.has_icon(adv.get("region", "")):
			tile.crest = str(adv["region"])
		var record = "Completed %d time%s" % [done, "" if done == 1 else "s"] if done > 0 else "Not completed yet"
		tile.seal = WinMarks.seal(ui.profile, champ, aid)   # win marks: this champion's seal on it
		var champs_won = WinMarks.champions_won(ui.profile, aid)
		if champs_won > 0:
			record += "  -  won with %d champion%s" % [champs_won, "" if champs_won == 1 else "s"]
		var leg = setup.leg_for_adventure(champ, aid)
		if leg >= 0:
			record += "  -  counts as Journey leg %d" % (leg + 1)
		tile.setup(str(adv["name"]).to_upper(), [adv.get("description", ""), record], ArtFolder.find("adventures", aid))
		var records = RunRecords.summary(ui.db, ui.profile, aid)   # fastest clear, fewest rounds, feats
		tile.tooltip_text = (adv.get("description", "") + ("\n" + records if records != "" else "")) if why == "" else "Locked: " + why
		if why == "":
			tile.pressed.connect(choose_adventure.bind(aid))
		else:
			tile.disabled = true
		grid.add_child(tile)

func choose_leg(index):
	setup.choose_leg(index, false)
	show()

func choose_adventure(aid):
	setup.choose_adventure(aid, false)
	show()

# The page area: turns the page on a sideways swipe (finger or mouse) or a wheel turn, before the tiles see it, so a
# swipe that starts on a tile never chooses it.
class Pager extends Control:
	const SWIPE_MIN = 60.0   # a drag at least this far sideways turns the page
	var on_swipe = Callable()
	var _from = Vector2.ZERO
	var _down = false

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_PASS

	func owns_drag(_pos) -> bool:
		return true   # sideways drags here turn pages (TouchInput leaves them alone)

	func _input(event):
		if not is_visible_in_tree() or not on_swipe.is_valid():
			return
		if event is InputEventMouseButton:
			var inside = get_global_rect().has_point(_local(event.position))
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed and inside:
					_down = true
					_from = event.position
				elif not event.pressed and _down:
					_down = false
					var d = event.position - _from
					if absf(d.x) >= SWIPE_MIN and absf(d.x) > absf(d.y) * 1.3:
						get_viewport().set_input_as_handled()
						on_swipe.call(-1 if d.x > 0 else 1)
			elif event.pressed and inside and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
				get_viewport().set_input_as_handled()
				on_swipe.call(1)
			elif event.pressed and inside and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
				get_viewport().set_input_as_handled()
				on_swipe.call(-1)

	# Window position -> this control's canvas position (the game may be stretched on phones).
	func _local(pos) -> Vector2:
		return get_viewport().get_canvas_transform().affine_inverse() * pos

# Page dots: one per page, the current one gold.
class Dots extends Control:
	var count = 0
	var at = 0
	func _draw():
		if count <= 1:
			return
		var step = 18.0
		var x0 = size.x * 0.5 - step * (count - 1) * 0.5
		for i in range(count):
			var c = Vector2(x0 + step * i, size.y * 0.5)
			if i == at:
				draw_circle(c, 5.0, Color("#e2b85a"))
			else:
				draw_circle(c, 4.0, Color(0.75, 0.8, 0.95, 0.35))
