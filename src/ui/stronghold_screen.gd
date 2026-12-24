extends RefCounted
# Your stronghold's page (rules: src/progression/stronghold.gd), the first section of the Expeditions hub. The painting of
# the keep fills the page: three paintings of the same keep (ruin, rebuilt, grand) lie on each other, and each room shows
# the one of its own level, so what you build is what you see. A plaque on each room opens it: its five levels, what they
# do, and BUILD. Under the painting two champions who are at home are up to something.
# Building plays on the painting: the room changes from its old picture to the new one in a wave of warm light.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const StoryPanel = preload("res://src/ui/story_panel.gd")
const TripsScreen = preload("res://src/ui/expeditions_screen.gd")
const Trips = preload("res://src/progression/expeditions.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")

const STONE = Color("#c9d0e0")
const WARM = Color("#ffcf7a")
const PANEL_W = 392.0
const GAP = 14.0

var ui
var menus
var room = ""
var back_to = null
var just_built = false   # this page is the one after BUILD: the new level tells its story
var fresh = {}   # {room, from}: the room just built, for the painting's next picture

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func open(back = null):
	back_to = back
	fresh = {}
	var first = not Stronghold.open_state(ui.profile)["seen"]
	var can = Stronghold.ready(ui.profile)
	room = can[0] if not can.is_empty() else room if room != "" else Stronghold.rooms()[0]
	show()
	if first:
		ui.profile["stronghold"]["seen"] = true
		ui.saves.save(ui.PROFILE, ui.profile)
		var i = Stronghold.data()["intro"]
		_tell(i["title"], i["text"], i["button"], "ruin")

func show(which = ""):
	if which != "":
		room = which
	ui.screen = "stronghold"
	var page = menus.hub_page("Stronghold", "expeditions", "stronghold", "", back_to if back_to != null else menus.go_play)
	page.add_theme_constant_override("separation", 10)
	var keep = Keep.new()
	keep.name = "Keep"
	keep.levels = _levels()
	keep.chosen = room
	keep.fresh = fresh
	keep.moving = ui.effects_level() != "off" and not UITheme.reduced_motion
	just_built = fresh.get("room", "") == room
	fresh = {}
	if menus.upright_pages():
		var scroll = ScrollContainer.new()
		scroll.name = "KeepScroll"
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(scroll)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		scroll.add_child(col)
		keep.custom_minimum_size = Vector2(0, menus.page_w() / Keep.SHAPE)
		col.add_child(keep)
		_hearth(col)
		_room_words(_panel(col, "RoomPanel", 14))
		_build_button(page)
	else:
		var row = HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", int(GAP))
		page.add_child(row)
		var left = VBoxContainer.new()
		left.name = "KeepColumn"
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 10)
		row.add_child(left)
		keep.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.add_child(keep)
		_hearth(left)
		var box = _panel(row, "RoomPanel", 0)
		var frame = box.get_parent()
		frame.size_flags_horizontal = Control.SIZE_SHRINK_END
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size.x = PANEL_W
		frame.clip_contents = true
		var pic = TripsScreen.TripPicture.new()
		pic.art_file = ArtFolder.find("stronghold", room)
		if UITheme.phone_pages:   # a low screen scrolls through the levels: which room they belong to stays in view
			pic.name = "RoomName"
			pic.title = Stronghold.room(room)["name"]
			pic.custom_minimum_size = Vector2(0, 74)
			box.add_child(pic)
		var scroll = ScrollContainer.new()
		scroll.name = "RoomScroll"
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		var v = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 10)
		scroll.add_child(v)
		if not UITheme.phone_pages:
			pic.custom_minimum_size = Vector2(0, 150)
			v.add_child(pic)
		var pad = _pad(v, 14, 0)
		_room_words(pad, scroll)
		_build_button(_pad(box, 12, 12))
	for id in Stronghold.rooms():
		var p = Plaque.new()
		p.setup(Stronghold.room(id), Stronghold.level(ui.profile, id), id == room, Stronghold.why_not(ui.profile, id) == "")
		p.name = "Room_" + id
		p.pressed.connect(_choose.bind(id))
		keep.add_child(p)
		keep.plaques[id] = p
	var purse = Purse.new()
	purse.name = "StoneCount"
	purse.fill(Stronghold.stone(ui.profile), _earn_text())
	keep.add_child(purse)
	ui.render_count += 1

func _choose(id):
	ui.sfx("click")
	show(id)

func _levels() -> Dictionary:
	var out = {}
	for id in Stronghold.rooms():
		out[id] = Stronghold.level(ui.profile, id)
	return out

func _earn_text() -> String:
	var pay = Stronghold.data()["stone"]
	return "Stone builds your keep. A won adventure brings %d, a lost one %d, a Nightmare %d more, a place freed from the Dark %d. Expeditions bring some home too." % [
		pay["won"], pay["lost"], pay["nightmare"], pay["freed"]]

# ---------- the room ----------
func _room_words(v, scroll = null):
	var r = Stronghold.room(room)
	var at = Stronghold.level(ui.profile, room)
	if scroll == null or not UITheme.phone_pages:   # (else it is on the picture above the list)
		var h = _word(v, r["name"], 24)
		UITheme.heading(h, 24, UITheme.GOLD_BRIGHT, 2, 700)
		h.name = "RoomName"
	_text(v, r["line"], 14, UITheme.DIM)
	for i in range(r["levels"].size()):
		var row = _level_row(v, r["levels"][i], i + 1, at)
		if i == at and scroll != null:   # low screens: open with the level you could build in sight
			_see(scroll, row)
	if at < Stronghold.MAX_LEVEL:
		_text(v, _earn_text(), 13, UITheme.DIM)

# One level: the newest shows its little story, the next one stands out, the rest wait. On a phone what you have built
# takes one line each, its story a tap away, so the level to build and its price are what you see; the story is told
# in the list only right after building.
func _level_row(v, l, n, at) -> Control:
	var built = n <= at
	var next = n == at + 1
	var p = PanelContainer.new()
	p.name = "Level_%d" % n
	var c = WARM if built or next else UITheme.DIM
	var sb = UITheme.box(Color(c, 0.12 if next else 0.05 if built else 0.02), Color(c, 0.65 if next else 0.22 if built else 0.12), 1, 10)
	sb.set_content_margin_all(9)
	p.add_theme_stylebox_override("panel", sb)
	v.add_child(p)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var mark = _word(row, "✓" if built else str(n), 17, WARM if built or next else UITheme.DIM)
	mark.custom_minimum_size.x = 20
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	var short = UITheme.phone_pages and built and not (n == at and just_built)
	if short:
		sb.set_content_margin_all(6)
		sb.content_margin_left = 9
	else:
		_text(col, l["name"], 13, WARM if built or next else UITheme.DIM)
	_text(col, l["text"], 14 if short else 15, UITheme.TEXT if built or next else Color(UITheme.TEXT, 0.62))
	if short:
		p.tooltip_text = "%s. %s" % [l["name"], l["story"]]
		p.set_meta("tap_tip", true)
	elif n == at:
		_text(col, l["story"], 13, UITheme.DIM).name = "LevelStory"
	elif built:
		p.tooltip_text = l["story"]
	return p

func _see(scroll, row):
	if not ui.is_inside_tree():
		return
	for i in range(3):   # the texts wrap first
		await ui.get_tree().process_frame
	if is_instance_valid(scroll) and is_instance_valid(row):
		scroll.ensure_control_visible(row)

func _build_button(parent):
	var at = Stronghold.level(ui.profile, room)
	var why = Stronghold.why_not(ui.profile, room)
	var b = UITheme.primary(ui._add_button(parent, "", build))
	b.name = "BuildRoom"
	b.custom_minimum_size = Vector2(0, 54 if UITheme.touch else 48)
	b.disabled = why != ""
	b.text = "FINISHED" if at >= Stronghold.MAX_LEVEL else "BUILD LEVEL %d: %d STONE" % [at + 1, Stronghold.cost(ui.profile, room)] if why == "" else why.trim_suffix(".").to_upper()
	b.tooltip_text = why

func build():
	var from = Stronghold.level(ui.profile, room)
	var l = Stronghold.build(ui.profile, room)
	if l.is_empty():
		ui.sfx("refuse")
		return
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.sfx("land_3")
	ui.sfx("rise")
	fresh = {"room": room, "from": from}
	show()
	MenuFx.treasure(ui, ["Room_" + room], from + 1)
	if ui.toasts != null:   # what it gave you, wherever the list stands
		ui.toasts.say("%s, level %d: %s" % [Stronghold.room(room)["name"], from + 1, l["text"]])
	if Stronghold.levels(ui.profile) == Stronghold.MAX_LEVEL * Stronghold.rooms().size():
		_tell("THE KEEP STANDS", Stronghold.data()["grand"], "GOOD", "grand")

# A short story over the page, with a painting of the keep.
func _tell(title, text, button, look):
	var pic = TripsScreen.TripPicture.new()
	pic.art_file = ArtFolder.find("stronghold", look)
	pic.title = title
	var panel = StoryPanel.open(ui, "KeepStory", WARM, pic)
	StoryPanel.line(ui, panel["body"], text, 17, Color("#e8e4f4")).name = "KeepStoryText"
	var go = UITheme.primary(ui._add_button(panel["row"], button, panel["close"]))
	go.name = "KeepStoryClose"
	go.set_meta("back", true)
	go.custom_minimum_size = Vector2(210, 52 if UITheme.touch else 46)

# ---------- by the fire ----------
func _hearth(parent):
	var home = Trips.at_home(ui.progression, ui.profile, menus.expeditions().busy())
	home.sort()
	var h = Stronghold.hearth(ui.profile, home, ui.local_now(), func(c): return Trips.call_name(ui.db, c))
	var box = _panel(parent, "Hearth", 10)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	if h.is_empty():
		_text(row, "The fire is lit, and the keep is quiet.", 14)
		return
	var faces = Faces.new()
	faces.files = h["who"].map(func(c): return ui.db.art_file(ui.db.champions[c]["card"]))
	faces.custom_minimum_size = Vector2(88, 48)
	faces.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(faces)
	var l = _text(row, h["text"], 14)
	l.name = "HearthLine"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# ---------- small parts ----------
func _panel(parent, node_name, pad) -> VBoxContainer:
	return menus.expeditions()._panel(parent, node_name, pad)

func _text(parent, text, size = 14, color = UITheme.TEXT) -> Label:
	return menus.expeditions()._text(parent, text, size, color)

func _word(parent, text, size = 13, color = UITheme.TEXT) -> Label:
	return menus.expeditions()._word(parent, text, size, color)

func _pad(parent, sides, bottom) -> VBoxContainer:
	var m = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, sides)
	m.add_theme_constant_override("margin_bottom", bottom)
	parent.add_child(m)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	return v

# The painting: the keep's ground picture, then each room's own picture faded in over its part of it.
class Keep extends Control:
	const SHAPE = 1.5      # width / height of the paintings
	const FEATHER = 0.045  # how wide a room's part fades into the rest (of the painting's width)
	const RISE = 1.5       # seconds a new picture takes
	var levels = {}
	var chosen = ""
	var fresh = {}
	var moving = true
	var plaques = {}
	var t = 1.0            # how far the fresh room's change is

	func _init():
		clip_contents = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(place)

	func _ready():
		if not fresh.is_empty() and moving:
			t = 0.0
			create_tween().tween_method(func(f):
				t = f
				queue_redraw(), 0.0, 1.0, RISE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Where the whole painting lies: it covers this control, held near its top, where the rooms are.
	func area() -> Rect2:
		var w = max(size.x, size.y * SHAPE)
		var h = w / SHAPE
		return Rect2(Vector2((size.x - w) * 0.5, (size.y - h) * 0.22), Vector2(w, h))

	func place():
		var a = area()
		for id in plaques:
			var r = Stronghold.room(id)
			var p = plaques[id]
			var s = p.get_combined_minimum_size()
			p.size = s
			var at = a.position + Vector2(r["x"], r["y"]) * a.size - s / 2.0
			p.position = Vector2(clampf(at.x, 6.0, max(6.0, size.x - s.x - 6.0)), clampf(at.y, 6.0, max(6.0, size.y - s.y - 6.0)))
		queue_redraw()

	func _picture(which) -> Variant:
		return CardWidget.texture_for(self, ArtFolder.find("stronghold", which), size.x)

	func _draw():
		var a = area()
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0f26"))
		var n = 0
		for id in levels:
			n += int(levels[id])
		var ground = Stronghold.look(n / 3)
		var tex = _picture(ground)
		if tex != null:
			draw_texture_rect(tex, a, false)
		for id in levels:
			var now = Stronghold.look(levels[id])
			var box = Stronghold.room(id)["box"]
			if fresh.get("room", "") == id and t < 1.0:
				_part(_picture(Stronghold.look(fresh["from"])), a, box, 1.0)
				_part(_picture(now), a, box, t)
				_part(null, a, box, sin(t * PI) * 0.34)
			elif now != ground:
				_part(_picture(now), a, box, 1.0)
		# the painting sinks into the page at its foot
		var dark = Color("#080b1c")
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.8), Vector2(size.x, size.y * 0.8), size, Vector2(0, size.y)]),
			PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.75), Color(dark, 0.75)]))

	# A room's part of a painting with soft edges (none where it touches the painting's own edge); no texture = warm light.
	func _part(tex, a, box, alpha):
		if alpha <= 0.0:
			return
		var xs = [box[0], box[0] + (FEATHER if box[0] > 0.0 else 0.0), box[2] - (FEATHER if box[2] < 1.0 else 0.0), box[2]]
		var ys = [box[1], box[1] + (FEATHER if box[1] > 0.0 else 0.0), box[3] - FEATHER * 1.5, box[3]]
		var tint = WARM if tex == null else Color.WHITE
		for i in range(3):
			for j in range(3):
				var uv = PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])])
				if uv[2].x - uv[0].x <= 0.0 or uv[2].y - uv[0].y <= 0.0:
					continue
				var pts = PackedVector2Array()
				var cols = PackedColorArray()
				for k in range(4):
					var x = i + (1 if k in [1, 2] else 0)
					var y = j + (1 if k in [2, 3] else 0)
					var edge = (x == 0 and box[0] > 0.0) or (x == 3 and box[2] < 1.0) or (y == 0 and box[1] > 0.0) or y == 3
					pts.append(a.position + uv[k] * a.size)
					cols.append(Color(tint, 0.0 if edge else alpha))
				draw_polygon(pts, cols, uv if tex != null else PackedVector2Array(), tex)

# A room's name on the painting with its five levels; gold when it is the open one, lit when it can be built on.
class Plaque extends Button:
	var title = ""
	var at = 0
	var open_now = false
	var can = false

	func setup(r, level, is_open, ready_now):
		title = str(r["name"]).trim_prefix("The ").to_upper()
		at = level
		open_now = is_open
		can = ready_now
		flat = true
		focus_mode = Control.FOCUS_NONE
		set_meta("compact", true)
		tooltip_text = "%s: level %d of 5%s" % [r["name"], level, ". There is enough stone to build." if ready_now else ""]
		var f = _font()
		custom_minimum_size = Vector2(max(96.0, f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs()).x + 28.0), 64.0 if UITheme.touch else 44.0)
		for s in [mouse_entered, mouse_exited]:
			s.connect(queue_redraw)

	func _fs() -> int:
		return UITheme.fs(13)

	func _font() -> Font:
		var f = UITheme.ui_font(700, 1)
		return f if f != null else ThemeDB.fallback_font

	func _draw():
		var rim = UITheme.GOLD_BRIGHT if open_now or is_hovered() else Color(WARM, 0.8) if can else Color(0.75, 0.8, 0.95, 0.4)
		var sb = UITheme.box(Color(0.05, 0.06, 0.13, 0.9), rim, 2 if open_now else 1, 10)
		if can:
			sb.shadow_color = Color(WARM, 0.35)
			sb.shadow_size = 9
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var fs = _fs()
		draw_string(_font(), Vector2(0, size.y * 0.5 - 1.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, UITheme.GOLD_BRIGHT if open_now else Color("#e8ebf6"))
		var step = 14.0
		for i in range(5):
			var c = Vector2(size.x * 0.5 + (i - 2) * step, size.y * 0.74)
			var d = PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)])
			if i < at:
				draw_colored_polygon(d, WARM)
			else:
				d.append(d[0])
				draw_polyline(d, Color(WARM if can and i == at else Color.WHITE, 0.9 if can and i == at else 0.35), 1.2, true)

# The stone you hold, in the painting's corner.
class Purse extends PanelContainer:
	func fill(n, tip):
		position = Vector2(12, 12)
		var sb = UITheme.box(Color(0.05, 0.06, 0.13, 0.88), Color(STONE, 0.4), 1, 12)
		sb.set_content_margin_all(6)
		sb.content_margin_left = 12
		sb.content_margin_right = 14
		add_theme_stylebox_override("panel", sb)
		tooltip_text = tip
		set_meta("tap_tip", true)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		row.add_child(StatIcon.make("stone", 20))
		var l = Label.new()
		l.name = "StoneText"
		l.text = "%d STONE" % n
		UITheme.heading(l, 15, STONE, 1, 700)
		row.add_child(l)

# Two round faces, one a little over the other.
class Faces extends Control:
	var files = []
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		TripsScreen.Kit.faces(self, files, Vector2(0, 0), 24.0, UITheme.GOLD)
