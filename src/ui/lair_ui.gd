extends RefCounted
# Playing as the bosses, the pages outside a battle (src/adventure/lairs.gd, lair_run.gd):
#  - the Bosses section beside the champions: ten paintings, the ones you have beaten open (show_list);
#  - a boss's own page: its signature power, its second phase, its three star sets, the siege to stand against and
#    BEGIN (show_boss);
#  - the lair between two fights: who comes next and why, the spoils of the last one, three changes to the lair (show_run);
#  - the end of the run (show_run as well).
# A sideways window has words on one side and the painting on the other; an upright phone has the painting on top.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Lairs = preload("res://src/adventure/lairs.gd")
const LairRun = preload("res://src/adventure/lair_run.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const Stage = preload("res://src/ui/champion_stage.gd")
const GoldWord = preload("res://src/ui/gold_word.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const Plate = preload("res://src/ui/plate.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const PowerIcon = preload("res://src/ui/adventure_feel.gd").PowerIcon

const DREAD = Color("#d9a2ff")
const BLOOD = Color("#e0605a")
const LIGHT = Color("#fff6d8")
const DEEP = Color("#d99a35")
const KINDS = {"trap": ["TRAP", Color("#ff9a62")], "guard": ["GUARD", Color("#8fc8ff")], "power": ["POWER", Color("#d9a2ff")]}
const GAP = 14

var ui
var menus
var shown = ""        # the boss whose page is open
var turned = false    # its page shows the true form
var siege = 0         # the siege chosen on its page (0: the highest that is open)

func _init(main_ui):
	ui = main_ui
	menus = ui.menus

func moves() -> bool:
	return ui.is_inside_tree() and ui.effects_level() != "off" and not UITheme.reduced_motion

func upright() -> bool:
	return UITheme.upright and UITheme.phone_pages

func power(id) -> Dictionary:
	Lairs.install(ui.db)
	return ui.db.powers[id]

func art(card) -> String:
	Lairs.install(ui.db)
	return ui.db.art_file(card)

func colour(b) -> Color:
	return RegionIcon.colour(str(b["region"]))

# ---------- small parts ----------
func _label(parent, text, points = 15, tone = UITheme.TEXT, room = 0.0) -> Label:
	var l = ui._add_label(parent, text, points, tone)
	if room > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = room
	return l

func _over(parent, text, tone) -> Label:
	var l = _label(parent, text, 14, tone)
	UITheme.heading(l, 14, tone, 3, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _box(parent, lit = false) -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.glass(lit))
	parent.add_child(p)
	return p

func _col(parent, gap = 6) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)
	return v

func _row(parent, gap = 10) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h

func _fill(parent):
	var g = Control.new()
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)

# A list that scrolls when a small window can't hold it.
func _scroll(parent, called) -> VBoxContainer:
	var s = ScrollContainer.new()
	s.name = called
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(s)
	return _col(s, 10)

# A power with its picture: `tag` over its name, its text under it.
func _power(parent, id, tag, tone, room, side = 60.0) -> PanelContainer:
	var p = power(id)
	var box = _box(parent)
	box.set_meta("ref_source", p)
	var row = _row(box, 12)
	row.add_child(PowerIcon.new().setup(ArtFolder.find("powers", id), tone, side))
	var v = _col(row, 1)
	_over(v, tag, tone)
	UITheme.heading(_label(v, str(p["name"]), 19, Color.WHITE, room - side - 48.0), 19, Color.WHITE, 0, 800)
	_label(v, str(p["text"]), 15, UITheme.TEXT, room - side - 48.0)
	return box

# The painting behind a page, out to the window's own edges. `clear`: [left, right] kept free for words.
func _stage(page, file, tone, clear) -> Control:
	var back = Control.new()   # (the page's parent is a container: the painting needs one it can reach out of)
	back.name = "LairPicture"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.get_parent().add_child(back)
	page.get_parent().move_child(back, page.get_index())
	var stage = Stage.new()
	stage.colour = tone
	stage.moves = moves()
	stage.upright = upright()
	stage.whole = ui.screen == "adventure"
	var left = ui.edge_margins[0] + ui.shell_inset[0]
	var right = ui.edge_margins[2] + ui.shell_inset[2]
	if not stage.upright:
		stage.stand = [left + clear[0], right + clear[1]]
	back.add_child(stage)
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = -left
	stage.offset_right = right
	stage.offset_top = -ui.edge_margins[1] if ui.screen == "adventure" else (66.0 if UITheme.phone_pages else 58.0)
	if stage.whole and UITheme.phone_pages and not stage.upright and not ui.run.is_over():
		stage.drop = 84.0   # a low screen: the painting starts under the bar, or the bar cuts the face
	stage.offset_bottom = ui.edge_margins[3] + ui.shell_inset[3]
	stage.show_picture(file)
	return stage

func _word(parent, text, room, points, tones = [LIGHT, DEEP], middle = false) -> Control:
	var w = GoldWord.new().setup(str(text).to_upper(), room, points, tones[0], tones[1], middle)
	parent.add_child(w)
	return w

# ---------- the Bosses section ----------
func show_list():
	ui.screen = "bosses"
	ui.feature_look("play_as_bosses")
	var content = menus.hub_page("Champions", "champions", "bosses")
	var open = Lairs.unlocked_ids(ui.profile).size()
	var top = _row(content, 14)
	_label(top, "Defend a lair of your own against six heroes. A boss joins you when you beat it on the road.", 15, UITheme.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(top, "%d of %d" % [open, Lairs.all().size()], 15, UITheme.GOLD_BRIGHT)
	var list = _scroll(content, "BossScroll")
	var cols = 2 if upright() else 5
	var grid = GridContainer.new()
	grid.name = "BossGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	list.add_child(grid)
	var wide = floor((menus.page_w() - 14.0 - GAP * (cols - 1)) / cols)
	var rows = ceili(Lairs.all().size() / float(cols))
	var tall = clampf((ui.size.y - 170.0 - GAP * (rows - 1)) / rows, wide * 0.95, wide * 1.3) if not upright() else wide * 1.18
	for b in Lairs.all():
		var t = Tile.new()
		t.setup(self, b, Vector2(wide, tall))
		grid.add_child(t)
		t.pressed.connect(_open.bind(str(b["id"])))
	ui.render_count += 1

func _open(id):
	turned = false
	siege = 0
	show_boss(id)

# A boss as a painting: its name, what you have done with it, or how to win it.
class Tile extends Button:
	var file = ""
	var name_of = ""
	var line = ""
	var tone = Color.WHITE
	var closed = false
	var fresh = false
	var lift = 0.0
	func setup(page, b, side: Vector2):
		var profile = page.ui.profile
		name = "Boss_" + str(b["id"])
		custom_minimum_size = side
		file = page.art(b["card"])
		name_of = str(b["name"])
		tone = page.colour(b)
		closed = not Lairs.unlocked(profile, b["id"])
		var r = Lairs.record(profile, b["id"])
		if closed:
			line = Lairs.how_to_unlock(page.ui.db, b["id"])
		elif int(r["won"]) > 0:
			line = "Siege %s held" % Lairs.RANKS[clampi(int(r["rank"]) - 2, 0, 4)] if int(r["rank"]) > 1 else "Lair held"
		else:
			fresh = int(r["runs"]) == 0
			line = "Ready to play" if fresh else "Best: %d of %d heroes" % [int(r["best"]), Lairs.FIGHTS]
		tooltip_text = "%s\n%s" % [name_of, line]
		flat = true
		clip_contents = true
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw():
		var shape = Plate.ring(size, ArtTile.CUT, 0.0)
		draw_colored_polygon(shape, Color("#0a0f26"))
		var tex = CardWidget.texture_for(self, file, size.x)
		var hot = is_hovered()
		if tex != null:
			var ts = Vector2(tex.get_size())
			var k = max(size.x / ts.x, size.y / ts.y) * (1.04 if hot else 1.0)
			var light = Color(0.26, 0.27, 0.36) if closed else (Color(1.12, 1.12, 1.12) if hot else Color.WHITE)
			ArtTile.paint(self, shape, tex, (ts - size / k) * Vector2(0.5, 0.18), k, light)
		ArtTile.shade(self, size, size.y * 0.58, Color(ArtTile.DARK, 0.95), ArtTile.CUT)
		var rim = Color(tone, 0.55) if not closed else Color(1, 1, 1, 0.12)
		ArtTile.metal(self, Plate.ring(size, ArtTile.CUT, 1.0), hot, rim, Color(tone.lightened(0.45), 0.95) if not closed else rim)
		var f = UITheme.display(800, 0)
		f = f if f != null else ThemeDB.fallback_font
		var g = UITheme.ui_font(500, 0)
		g = g if g != null else ThemeDB.fallback_font
		var fs = UITheme.fs(21)
		while fs > 12 and f.get_string_size(name_of, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 20.0:
			fs -= 1
		var gs = UITheme.fs(14)
		var rows = g.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20.0, gs).y
		draw_string(f, Vector2(10, size.y - 16.0 - rows), name_of, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20.0, fs, Color("#b9bdd2") if closed else LIGHT)
		draw_multiline_string(g, Vector2(10, size.y - 10.0 - rows + g.get_ascent(gs)), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20.0, gs, -1,
			UITheme.DIM if closed else (UITheme.GOLD_BRIGHT if fresh else UITheme.TEXT))

# ---------- one boss ----------
func show_boss(id):
	Lairs.install(ui.db)
	shown = id
	ui.screen = "boss"
	var b = Lairs.boss(id)
	var open = Lairs.unlocked(ui.profile, id)
	var rec = Lairs.record(ui.profile, id)
	if siege <= 0 or siege > int(rec["rank"]):
		siege = int(rec["rank"])
	var page = menus._header("Bosses", true, show_list)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var words_w = 340.0 if UITheme.phone_pages else clampf(ui._content_w() * 0.28, 350.0, 460.0)
	var stars_w = 420.0 if UITheme.phone_pages else clampf(ui._content_w() * 0.36, 430.0, 600.0)
	_stage(page, art(b["true_card" if turned else "card"]), colour(b), [words_w + GAP, stars_w + GAP])
	if upright():
		var over = Control.new()
		over.custom_minimum_size.y = 250
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(over)
		var list = _scroll(page, "BossWords")
		_identity(list, b, ui._content_w() - 20.0)
		_sets(list, b, rec, open, ui._content_w() - 20.0)
		_go(page, b, rec, open)
	else:
		var cols = _row(page, GAP)
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var left = _col(cols, 8)
		left.size_flags_horizontal = Control.SIZE_FILL
		left.custom_minimum_size.x = words_w
		_identity(_scroll(left, "BossWords"), b, words_w - 14.0)
		_fill(cols)
		var right = _col(cols, 8)
		right.size_flags_horizontal = Control.SIZE_FILL
		right.custom_minimum_size.x = stars_w
		_sets(_scroll(right, "BossStars"), b, rec, open, stars_w - 14.0)
		_go(right, b, rec, open)
	ui.render_count += 1

func _identity(parent, b, room):
	_over(parent, str(b["region"]).to_upper(), colour(b).lightened(0.35))
	_word(parent, b["name"], room - 12.0, 44 if not UITheme.phone_pages else 36)
	_label(parent, str(b["about"]), 16, UITheme.TEXT, room)
	_power(parent, b["signature"], "SIGNATURE POWER", UITheme.GOLD_BRIGHT, room)
	_power(parent, b["phase"], "BELOW HALF HEALTH", BLOOD.lightened(0.2), room)
	_schemes(parent, b, room)
	var see = ui._add_button(parent, "SEE THE TRUE FORM" if not turned else "SEE THE FIRST FORM", func():
		turned = not turned
		show_boss(shown))
	see.name = "BossForm"
	see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

# The four big moves it can announce in a battle (src/ui/scheme_ui.gd shows them with their numbers there).
func _schemes(parent, b, room):
	var box = _box(parent)
	box.name = "BossSchemes"
	var v = _col(box, 6)
	_over(v, "SCHEMES", DREAD)
	for x in b["schemes"]:
		var row = _row(v, 10)
		row.add_child(PowerIcon.new().setup(ArtFolder.find("powers", str(x["art"])), DREAD, 40.0))
		var w = _col(row, -2)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.heading(_label(w, str(x["name"]), 16, Color.WHITE, room - 96.0), 16, Color.WHITE, 0, 700)
		_label(w, EnemyPlans.KINDS[x["move"]], 14, UITheme.TEXT, room - 96.0)

func _sets(parent, b, rec, open, room):
	var set = int(rec["set"])
	var tabs = _row(parent, 8)
	for i in range(Lairs.SETS):
		var s = b["sets"][i]
		var t = ui._add_button(tabs, "", func():
			Lairs.pick_set(ui.profile, b["id"], i + 1)
			ui.saves.save(ui.PROFILE, ui.profile)
			show_boss(b["id"]))
		t.name = "BossSet_%d" % (i + 1)
		UITheme.choice_box(t, i + 1 == set)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size = Vector2(0, 74)
		t.tooltip_text = "%s\n%s" % [s["name"], s["text"]]
		var v = _col(t, 2)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var l = _label(v, str(s["name"]), 15, LIGHT if i + 1 == set else UITheme.TEXT, 60.0)
		UITheme.heading(l, 15, LIGHT if i + 1 == set else UITheme.TEXT, 0, 700)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a heading keeps to one line by itself)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pips = Pips.new().setup(int(rec["stars"][i]), Lairs.STARS)
		v.add_child(pips)
		for c in [l, pips]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(parent, str(b["sets"][set - 1]["text"]), 16, UITheme.TEXT, room)
	var next = Lairs.next_star(ui.profile, b["id"], set)
	for i in range(Lairs.STARS):
		_star(parent, b, set, i + 1, int(rec["stars"][set - 1]), next, open, int(rec["dread"]), room)

func _star(parent, b, set, n, lit, next, open, dread, room):
	var p = power(b["sets"][set - 1]["stars"][n - 1])
	var on = n <= lit
	var box = _box(parent, on)
	box.name = "BossStar_%d" % n
	box.set_meta("ref_source", p)
	var row = _row(box, 10)
	row.add_child(StatIcon.make("star", 24, UITheme.GOLD_BRIGHT if on else Color("#5d6488")))
	var v = _col(row, 0)
	var buy = open and n == next and not ui.profile.get("sandbox", false)
	var w = room - 74.0 - (118.0 if buy else 0.0)
	UITheme.heading(_label(v, str(p["name"]), 16, Color.WHITE if on else UITheme.TEXT, w), 16, Color.WHITE if on else UITheme.TEXT, 0, 700)
	_label(v, str(p["text"]), 14, UITheme.TEXT if on else UITheme.DIM, w)
	if buy:
		var cost = Lairs.star_cost(n)
		var go = ui._add_button(row, "%d DREAD" % cost, func():
			if Lairs.light(ui.profile, b["id"], set):
				ui.saves.save(ui.PROFILE, ui.profile)
				ui.sfx("star")
			show_boss(b["id"]))
		go.name = "LightStar"
		go.disabled = dread < cost
		go.tooltip_text = "Light this star. You have %d Dread with this boss." % dread
		go.custom_minimum_size = Vector2(108, 44)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.pick(go)

func _go(parent, b, rec, open):
	var row = _row(parent, 10)
	row.name = "BossGo"
	if not open:
		row.add_child(StatIcon.make("lock", 26))
		_label(row, Lairs.how_to_unlock(ui.db, b["id"]), 16, UITheme.TEXT, 200.0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	var side = _col(row, 2)
	_label(side, "Siege %s:  %s" % [Lairs.RANKS[siege - 1], "the heroes come as they are" if siege == 1 else "stronger heroes, with more stars"], 14, UITheme.DIM, 160.0)
	var chips = _row(side, 6)
	for i in range(Lairs.RANKS.size()):
		var c = ui._add_button(chips, Lairs.RANKS[i], func():
			siege = i + 1
			show_boss(b["id"]))
		c.name = "Siege_%d" % (i + 1)
		c.custom_minimum_size = Vector2(46, 38)
		c.set_meta("chip", true)
		UITheme.chip(c, i + 1 == siege)
		c.disabled = i + 1 > int(rec["rank"])
		c.tooltip_text = "Siege %s" % Lairs.RANKS[i] if not c.disabled else "Hold the lair in Siege %s to open this one." % Lairs.RANKS[i - 1]
	var d = _col(row, 0)
	d.size_flags_horizontal = Control.SIZE_SHRINK_END
	d.alignment = BoxContainer.ALIGNMENT_CENTER
	_label(d, str(int(rec["dread"])), 24, DREAD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(d, "Dread", 13, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_OFF
	d.tooltip_text = "Dread lights this boss's stars. Every hero you beat with it brings 1, holding the lair brings 4 more."
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	var go = UITheme.primary(ui._add_button(row, "BEGIN", func(): ui.start_lair(b["id"], int(rec["set"]), siege)))
	go.name = "LairBegin"
	go.custom_minimum_size = Vector2(150, 58)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# Six small lights: how many stars of a set are lit.
class Pips extends Control:
	var lit = 0
	var all = 6
	func setup(n, of):
		lit = n
		all = of
		custom_minimum_size = Vector2(of * 13.0, 12)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return self
	func _draw():
		for i in range(all):
			var c = Vector2(6.5 + i * 13.0, size.y / 2.0)
			var r = 5.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), UITheme.GOLD_BRIGHT if i < lit else Color(0.36, 0.39, 0.55, 0.7))

# ---------- in the lair ----------
func show_run():
	var s = ui.run.state
	if s["status"] in ["won", "lost"]:
		show_end()
		return
	ui._clear_screen()
	ui.set_mood("map")
	var page = VBoxContainer.new()
	page.name = "LairPage"
	page.add_theme_constant_override("separation", 10)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui.screen_root.add_child(page)
	var lair = s["lair"]
	var b = LairRun.boss_of(s)
	_lair_bar(page, s, lair, b)
	match str(lair["step"]):
		"spoils":
			_spoils(page, s, lair, b)
		"upgrade":
			_upgrades(page, lair, b)
		_:
			_next_hero(page, s, lair)
	ui.render_count += 1

# The lair's own bar: you, your health, the six who come, and the way out.
func _lair_bar(page, s, lair, b):
	var box = PanelContainer.new()
	box.name = "LairBar"
	box.add_theme_stylebox_override("panel", UITheme.title_bar())
	page.add_child(box)
	var row = _row(box, 14 if not upright() else 8)
	var me = Seat.new()
	me.setup(ui, {"card": b["card"], "name": str(b["name"])}, 0, false, 58.0 if not upright() else 46.0)
	me.tooltip_text = str(b["name"])
	row.add_child(me)
	var v = _col(row, 0)
	v.size_flags_horizontal = Control.SIZE_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	if not upright():
		var t = _label(v, str(b["name"]).to_upper(), 18, UITheme.GOLD_BRIGHT)
		UITheme.heading(t, 18, UITheme.GOLD_BRIGHT, 1, 700)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
	var h = _row(v, 6)
	h.name = "LairHealth"
	h.add_child(StatIcon.make("heart", 20))
	_label(h, "%d / %d" % [int(s["nexus"]), int(s["max_nexus"])], 17, Color.WHITE)
	if int(lair["rank"]) > 1:
		# upright there is no room beside the health: under it
		_label(h if not upright() else v, ("   " if not upright() else "") + "Siege %s" % Lairs.RANKS[int(lair["rank"]) - 1], 15, UITheme.DIM)
	var seats = _row(row, 6 if not upright() else 3)
	seats.name = "LairSeats"
	seats.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(LairRun.FIGHTS):
		var seat = Seat.new()
		var h_i = lair["heroes"][i] if i < lair["heroes"].size() else (lair["hero"] if i == lair["heroes"].size() and lair["step"] == "ready" else {})
		seat.setup(ui, h_i, i, i < lair["heroes"].size(), 52.0 if not upright() else 30.0)
		seats.add_child(seat)
	_fill(row)
	var changes = _row(row if not upright() else page, 6)   # what you have built so far
	changes.name = "LairChanges"
	for id in lair["upgrades"]:
		var u = Lairs.upgrade(id)
		var icon = PowerIcon.new().setup(ArtFolder.find("powers", str(u["art"])), KINDS[u["kind"]][1], 44.0)
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.tooltip_text = "%s\n%s" % [u["name"], u["text"]]
		icon.set_meta("tap_tip", true)
		changes.add_child(icon)
	var home = ui._add_button(row, "LEAVE", ui.show_menu)
	home.name = "LairHome"
	home.tooltip_text = "Leave for now: the lair waits exactly like this."
	home.set_meta("back", true)
	var out = ui._add_button(row, "GIVE UP" if not upright() else "END", _ask_out)
	out.name = "LairGiveUp"
	for x in [home, out]:
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size.x = 60 if upright() else 110

func _ask_out():
	ConfirmPanel.open(ui, "LairOut", "GIVE UP THE LAIR?", "The run ends here. You keep the Dread for every hero you have beaten.", "GIVE IT UP", "STAY", func():
		ui.run.state["status"] = "lost"
		ui.save_run()
		ui.show_run())

# One of the six: a face once beaten (violet when they serve you), the next one in gold, a number for the others.
class Seat extends Control:
	var file = ""
	var n = 0
	var beaten = false
	var mine = false
	func setup(ui, h: Dictionary, i: int, done: bool, side: float):
		n = i + 1
		beaten = done
		mine = done and h.get("taken", false)
		file = ui.db.art_file(h["card"]) if not h.is_empty() else ""
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		set_meta("tap_tip", true)
		tooltip_text = "Hero %d of 6" % n if h.is_empty() else "%s\n%s" % [h["name"], ("Corrupted: they fight for you" if mine else "Beaten") if done else "Next through the door"]
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 2.0
		var tone = DREAD if mine else (Color("#6f7694") if beaten or file == "" else UITheme.GOLD_BRIGHT)
		draw_circle(c, r, Color("#0b1028"))
		var tex = CardWidget.texture_for(self, file, 224) if file != "" else null
		if tex != null:
			var ts = Vector2(tex.get_size())
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			var d = min(ts.x, ts.y) * 0.62
			var at = Vector2(ts.x * 0.5, ts.y * 0.30)
			for i in range(36):
				var v = Vector2.RIGHT.rotated(TAU * i / 36.0)
				pts.append(c + v * r)
				uvs.append((at + v * d / 2.0) / ts)
			var light = Color(0.72, 0.5, 0.95) if mine else (Color(0.42, 0.44, 0.55) if beaten else Color.WHITE)
			draw_colored_polygon(pts, light, uvs, tex)
		else:
			var f = UITheme.ui_font(600, 0)
			f = f if f != null else ThemeDB.fallback_font
			draw_string(f, c + Vector2(-r, 6), str(n), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 17, Color("#7c84a8"))
		draw_arc(c, r, 0, TAU, 40, tone, 2.5, true)
		if beaten and not mine:
			for k in [Vector2(-1, -1), Vector2(1, -1)]:
				draw_line(c + k * r * 0.45, c - k * r * 0.45, Color(BLOOD, 0.9), 3.0, true)

func _inset() -> float:
	return 0.0 if upright() else clampf(ui._content_w() * 0.03, 12.0, 60.0)

func _words_w() -> float:
	return ui._content_w() - 16.0 if upright() else clampf(ui._content_w() * 0.46, 480.0, 720.0)

# The column of words beside the painting (under it, upright).
func _side(page, file, tone) -> VBoxContainer:
	var w = _words_w()
	_stage(page, file, tone, [w + _inset() + 20.0, 0.0])
	var parent = page
	if upright():
		var over = Control.new()
		over.custom_minimum_size.y = 330
		over.size_flags_vertical = Control.SIZE_EXPAND_FILL   # a tall phone: the painting gets most of what is left over
		over.size_flags_stretch_ratio = 2.2
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(over)
	else:   # a little way in from the window's edge
		parent = MarginContainer.new()
		parent.size_flags_vertical = Control.SIZE_EXPAND_FILL
		parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_theme_constant_override("margin_left", int(_inset()))
		page.add_child(parent)
	var v = _col(parent, 10)
	v.name = "LairWords"
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.custom_minimum_size.x = w
	if upright():
		_fill(page)
	else:
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	return v

func _next_hero(page, s, lair):
	var h = lair["hero"]
	var w = _words_w()
	var tone = RegionIcon.colour(str(ui.db.champions[h["champion"]].get("region", "")))
	var v = _side(page, ui.db.art_file(_face(h)), tone)
	var last = int(h["fight"]) == LairRun.FIGHTS - 1
	var foot = v
	if UITheme.phone_pages and not upright():   # what they bring scrolls on a low screen, the way in never leaves it
		v = _scroll(v, "LairHeroWords")
		v.custom_minimum_size.x = w
		v.alignment = BoxContainer.ALIGNMENT_END
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_over(v, "THE LAST HERO" if last else "HERO %d OF %d" % [int(h["fight"]) + 1, LairRun.FIGHTS], BLOOD.lightened(0.25) if last else tone.lightened(0.35))
	_word(v, str(h["name"]).get_slice(",", 0), w, 62 if not UITheme.phone_pages else 46)
	_label(v, str(h["why"]), 18, UITheme.TEXT, w)
	var facts = HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 8)
	facts.add_theme_constant_override("v_separation", 8)
	v.add_child(facts)
	_chip(facts, "heart", "%d Nexus" % int(h["nexus"]))
	_chip(facts, "star", "%d of 6 stars" % int(h["stars"]) if int(h["stars"]) > 0 else "No stars yet")
	_chip(facts, "sword", "%d%% strength" % LairRun.strength(lair))
	if str(h["power"]) != "":
		_power(v, h["power"], "WHAT THEY LEARNED", UITheme.GOLD_BRIGHT, w - 20.0)
	if str(h["last"]) != "":
		_power(v, h["last"], "THEIR SECOND PHASE", BLOOD.lightened(0.2), w - 20.0)
	var row = _row(foot, 12)
	var go = UITheme.primary(ui._add_button(row, "FACE THEM", func():
		if LairRun.face(ui.run):
			ui.save_run()
			ui.show_run()))
	go.name = "LairFace"
	go.custom_minimum_size = Vector2(230, 60)
	var look = ui._add_button(row, "THEIR CARD", func(): ui.open_card_zoom(ui._card_info(h["card"])))
	look.name = "LairCard"
	look.custom_minimum_size = Vector2(150, 60)

# A hero is painted as they come: with all their stars in their last form.
func _face(h) -> String:
	var forms = ui.db.level_forms(ui.db.cards.get(h["card"], {})).filter(func(id): return ui.db.cards.has(id))
	return forms[0] if int(h["stars"]) >= Lairs.STARS and not forms.is_empty() else h["card"]

func _chip(parent, icon, text):
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.04, 0.11, 0.82), Color(1, 1, 1, 0.16), 1, 8))
	parent.add_child(p)
	var m = MarginContainer.new()
	for k in [["left", 10], ["right", 12], ["top", 5], ["bottom", 5]]:
		m.add_theme_constant_override("margin_" + k[0], k[1])
	p.add_child(m)
	var r = _row(m, 7)
	r.add_child(StatIcon.make(icon, 20))
	_label(r, text, 16, Color.WHITE)

# ---------- the spoils ----------
func _spoils(page, s, lair, b):
	var h = lair["heroes"].back()
	var w = _words_w()
	var v = _side(page, ui.db.art_file(_face(h)), DREAD)
	_over(v, "BEATEN IN %d ROUNDS" % int(h["rounds"]) if int(h.get("rounds", 0)) > 0 else "BEATEN", DREAD)
	_word(v, "%s falls" % str(h["name"]).get_slice(",", 0), w, 54 if not UITheme.phone_pages else 42)
	var rest = int(h.get("rest", 0))
	_label(v, ("%d of your health came back after the fight. " % rest if rest > 0 else "") + "What becomes of them?", 17, UITheme.TEXT, w)
	var row = _row(v, GAP)
	var card = LairRun.corrupted_card(ui.db, h)
	ui.db.materialize(card)
	var info = ui.db.cards[card]
	_choice(row, "LairCorrupt", "CORRUPT THEM", "%s fights for you: %d|%d for %d mana, %d copies in your deck, and one comes to your hand early in every fight." % [
		str(h["name"]).get_slice(",", 0), int(info.get("power", 0)), int(info.get("health", 0)), int(info["cost"]), LairRun.COPIES],
		func(): _take_spoils("corrupt"), ui.db.art_file(_face(h)), DREAD, card)
	var back = LairRun.feast_heals(s)
	_choice(row, "LairFeast", "HOLD A FEAST", "Your Nexus heals %d. The hero goes home, and tells everybody." % back if back > 0 else "Your Nexus is whole already.",
		func(): _take_spoils("feast"), ArtFolder.find("powers", str(b["emblem"])), BLOOD, "")

func _take_spoils(what):
	if LairRun.spoils(ui.run, what):
		ui.sfx("curse" if what == "corrupt" else "heal")
		ui.save_run()
		ui.show_run()

# A big choice: a painting with its name as the head of a plate, its words under it; the whole plate is the button.
func _choice(parent, called, title, text, act, file, tone, zoom = "", tag = "") -> Button:
	var b = Button.new()
	b.name = called
	b.pressed.connect(act)
	for st in ["normal", "hover", "pressed", "focus"]:
		var plate = UITheme.glass(st != "normal", 12)
		plate.top = ArtTile.PLATE
		plate.foot = ArtTile.PLATE
		b.add_theme_stylebox_override(st, plate)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if zoom != "":
		b.set_meta("zoom_card", zoom)
	parent.add_child(b)
	var m = MarginContainer.new()
	for k in ["left", "right", "top"]:
		m.add_theme_constant_override("margin_" + k, 1)
	m.add_theme_constant_override("margin_bottom", 14)
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v = _col(m, 6)
	var pic = ArtTile.new()
	pic.name = "ChoicePicture"
	pic.crown = true
	pic.face = zoom != ""
	pic.title_size = 22
	pic.title_color = tone.lightened(0.45)
	pic.tag = tag
	pic.tag_color = tone.lightened(0.3)
	pic.setup(title, [], file)
	pic.tooltip_text = ""
	pic.custom_minimum_size.y = 180 if not UITheme.phone_pages else (140 if not upright() else clampf(ui.size.y * 0.15, 140.0, 200.0))
	v.add_child(pic)
	var words = MarginContainer.new()
	for k in ["left", "right"]:
		words.add_theme_constant_override("margin_" + k, 14)
	v.add_child(words)
	_label(words, text, 16, UITheme.TEXT, 120.0)
	for c in [m, pic, words, words.get_child(0)]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (a Button does not grow with what stands in it)
	var grow = func(): b.custom_minimum_size.y = m.get_combined_minimum_size().y
	m.minimum_size_changed.connect(grow)
	grow.call()
	return b

# ---------- a change to the lair ----------
func _upgrades(page, lair, b):
	_stage(page, art(b["card"]), colour(b), [0.0, 0.0])
	_fill(page)
	var w = min(ui._content_w() - 16.0, 1120.0)
	var v = _col(page, 14)
	v.name = "LairWords"
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.custom_minimum_size.x = w
	_word(v, "Change your lair", w, 50 if not UITheme.phone_pages else 40, [LIGHT, DEEP], true)
	_label(v, "One of these stays until the end of the run.", 17, UITheme.TEXT, w).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = _row(v, GAP) if not upright() else _col(v, 10)
	for id in lair["options"]:
		var u = Lairs.upgrade(id)
		var kind = KINDS[u["kind"]]
		var box = _choice(row, "LairTake_" + str(id), str(u["name"]), str(u["text"]), _take.bind(id), ArtFolder.find("powers", str(u["art"])), kind[1], "", kind[0])
		if u.has("power"):
			box.set_meta("ref_source", power(u["power"]))
	_fill(page)

func _take(id):
	if LairRun.take(ui.run, id):
		ui.sfx("item")
		ui.save_run()
		ui.show_run()

# ---------- the end ----------
func show_end():
	ui._clear_screen()
	ui.set_mood("screen")
	var s = ui.run.state
	var lair = s["lair"]
	var b = LairRun.boss_of(s)
	var won = s["status"] == "won"
	var got = s.get("result", {})
	var page = VBoxContainer.new()
	page.name = "LairEnd"
	page.add_theme_constant_override("separation", 12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui.screen_root.add_child(page)
	var w = _words_w()
	var v = _side(page, art(b["true_card" if won else "card"]), colour(b) if won else Color("#8f2f3a"))
	_over(v, str(b["name"]).to_upper() + ("" if int(lair["rank"]) == 1 else "  -  SIEGE " + Lairs.RANKS[int(lair["rank"]) - 1]), colour(b).lightened(0.35))
	_word(v, "The lair stands" if won else "The lair falls", w, 64 if not UITheme.phone_pages else 48, [LIGHT, DEEP] if won else [Color("#f4d9d2"), Color("#a2453f")])
	var beaten = int(lair["beaten"])
	var line = "All six heroes came, and none of them went home." if won else ("%s ended it. %d of 6 heroes fell before that." % [str(lair["hero"]["name"]).get_slice(",", 0), beaten])
	_label(v, line, 18, UITheme.TEXT, w)
	var seats = _row(v, 10)
	for i in range(LairRun.FIGHTS):
		var seat = Seat.new()
		seat.setup(ui, lair["heroes"][i] if i < lair["heroes"].size() else (lair["hero"] if i == beaten else {}), i, i < lair["heroes"].size(), 66.0 if not UITheme.phone_pages else 56.0)
		seats.add_child(seat)
	var facts = HFlowContainer.new()
	facts.name = "LairPay"
	facts.add_theme_constant_override("h_separation", 8)
	facts.add_theme_constant_override("v_separation", 8)
	v.add_child(facts)
	if int(got.get("dread", 0)) > 0:
		_chip(facts, "spark", "+%d Dread for its stars" % int(got["dread"]))
	for k in got.get("currencies", {}):
		if int(got["currencies"][k]) > 0:
			_chip(facts, "gem" if k == "gemstones" else "shard", "+%d %s" % [int(got["currencies"][k]), str(k).capitalize()])
	for say in _news(got, b):
		_label(v, say, 17, UITheme.GOLD_BRIGHT, w)
	var row = _row(v, 12)
	var again = UITheme.primary(ui._add_button(row, "BACK TO THE LAIR", func(): _leave(b["id"])))
	again.name = "LairDone"
	again.custom_minimum_size = Vector2(230, 58)
	var home = ui._add_button(row, "HOME", ui.end_run)
	home.name = "LairEndHome"
	home.custom_minimum_size = Vector2(130, 58)
	ui.render_count += 1

func _news(got, b) -> Array:
	var out = []
	if got.get("first", false):
		out.append("First win with %s." % b["name"])
	if int(got.get("rank_up", 0)) > 0:
		out.append("Siege %s is open: stronger heroes, more Dread." % Lairs.RANKS[int(got["rank_up"]) - 1])
	elif got.get("best", false) and not got.get("first", false):
		out.append("Your best run with %s so far." % b["name"])
	return out

func _leave(id):
	ui.end_run()
	siege = 0
	show_boss(id)
