extends RefCounted
# The Field Guide (Settings hub, 2026-12-23): every newer feature with its picture and one line, the ones still to come
# with what opens them, the picture tours of the last versions (whats_new.gd), and "Open everything now" for a new player who doesn't want to wait. A press on a feature
# reads its explanation card again (src/ui/feature_cards.gd). Data and rules: src/progression/intro_features.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const FeatureCards = preload("res://src/ui/feature_cards.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const Tours = preload("res://src/update/tours.gd")

const GROUPS = [["battle", "IN BATTLE"], ["road", "ON THE ROAD"], ["home", "BETWEEN ADVENTURES"]]
const TOURS = 3          # the versions whose tours are kept to read again
const ENTRY_W = 400.0
const GAP = 10.0

var ui
var menus

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func wins() -> int:
	return ui.progression.intro_wins()

func open_ids() -> Array:
	return IntroFeatures.ids().filter(func(id): return IntroFeatures.is_open(ui.profile, wins(), id))

func show():
	ui.screen = "field_guide"
	var page = menus.hub_page("Settings", "settings", "field_guide")
	var all = IntroFeatures.all()
	var open = open_ids()
	var top = HBoxContainer.new()
	top.name = "FieldGuideTop"
	top.add_theme_constant_override("separation", 14)
	page.add_child(top)
	var says = "Every feature of your adventures, with what it does. Press one to read its card."
	if open.size() < all.size():
		says = "New features open one after another over your first adventures. %d of %d are open. Two defeats count as one win." % [open.size(), all.size()]
	var l = ui._add_label(top, says, 14, UITheme.DIM)
	l.name = "FieldGuideText"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if open.size() < all.size():
		var b = ui._add_button(top, "Open everything now", ask_open_all)
		b.name = "OpenEverything"
		b.custom_minimum_size = Vector2(210, 52 if UITheme.touch else 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var scroll = ScrollContainer.new()
	scroll.name = "FieldGuideScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	var cols = 1 if menus.upright_pages() else clampi(int((menus.page_w() - 16.0 + GAP) / (ENTRY_W + GAP)), 1, 4)
	var tours = Tours.versions(ui.VERSION).slice(0, TOURS)
	if not tours.is_empty():
		var news = _grid(col, "news", "WHAT'S NEW", cols)
		for v in tours:
			_tour(news, v)
	for g in GROUPS:
		var grid = _grid(col, g[0], g[1], cols)
		for f in all:
			if f["group"] == g[0]:
				_entry(grid, f, open.has(f["id"]))
	ui.render_count += 1

func _grid(col, id, words, cols) -> GridContainer:
	UITheme.caption(ui._add_label(col, words, 12))
	var grid = GridContainer.new()
	grid.name = "Guide_" + id
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	return grid

# The picture tour of a version (src/ui/whats_new.gd), to read again.
func _tour(grid, v):
	var t = Tours.tour(v)
	var e = Entry.new()
	e.name = "Tour_" + str(v).replace(".", "_")
	var p = t["pages"][0]
	e.shot = Tours.shot(p, UITheme.phone_pages)
	e.art_file = RunStory.picture(ui.db, str(p.get("pic", "")))
	e.title = "Version %s%s" % [v, ": " + t["title"] if t["title"] != "" else ""]
	e.tint = UITheme.GOLD
	e.line = "%s." % ", ".join(t["pages"].map(func(x): return str(x["title"]).trim_suffix("?")))
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.pressed.connect(func():
		ui.sfx("click")
		ui.whats_new().read(v))
	grid.add_child(e)

func _entry(grid, f, is_open):
	var e = Entry.new()
	e.name = "Feature_" + str(f["id"])
	e.art_file = ui.feature_cards().picture(f)
	e.title = str(f["name"])
	e.tint = Color(str(f["tint"]))
	e.line = str(f["text"]).substr(0, 1).to_upper() + str(f["text"]).substr(1) + "."
	e.locked = not is_open
	if not is_open:
		e.line = IntroFeatures.opens_text(ui.profile, wins(), str(f["id"]))
	elif not IntroFeatures.switched_on(ui.profile, str(f["id"])):
		e.line = "Turned off in Settings. " + e.line
	e.disabled = not is_open
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.pressed.connect(func():
		ui.sfx("click")
		ui.feature_cards().open(str(f["id"]), true))
	grid.add_child(e)

func ask_open_all():
	ConfirmPanel.open(ui, "OpenEverythingConfirm", "OPEN EVERYTHING NOW?", "Every feature joins your next adventure at once. Each still gets its card the first time you see it.", "OPEN EVERYTHING", "KEEP IT STEP BY STEP", open_all)

func open_all():
	IntroFeatures.open_all(ui.profile)
	ui.save_profile()
	ui.sfx("rise")
	show()

# One feature: its picture, name and line. Its own drawing on a flat button, so the whole panel can be pressed.
class Entry extends Button:
	var art_file = ""
	var shot = "":     # a picture of the real game instead (a tour's)
		set(v):
			shot = v
			_shot = load(v) if v != "" else null
	var _shot = null   # kept, or it is gone before it is drawn
	var title = ""
	var line = ""
	var tint = Color.WHITE
	var locked = false
	func _init():
		text = ""
		clip_contents = true
		custom_minimum_size = Vector2(0, 104 if UITheme.phone_pages else 88)
	func _ready():
		accessibility_name = title
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		if locked:
			var lock = StatIcon.make("lock", 24)
			lock.position = Vector2(_art() / 2.0 - 12.0, custom_minimum_size.y / 2.0 - 12.0)
			lock.size = Vector2(24, 24)
			add_child(lock)
	func _art() -> float:
		return custom_minimum_size.y * 1.35
	func _draw():
		var w = _art()
		var tex = _shot if shot != "" else CardWidget.texture_for(self, art_file, w)
		var box = Rect2(1, 1, w, size.y - 2)
		FeatureCards.Kit.cover(self, tex, art_file, box, Color(0.30, 0.31, 0.40) if locked else Color.WHITE)
		draw_rect(Rect2(w, 1, 2, size.y - 2), Color(tint, 0.25 if locked else 0.8))
		var x = w + 14.0
		var room_w = size.x - x - 12.0
		var fs = UITheme.fs(16)
		var small = UITheme.fs(13)
		var bold = UITheme.ui_font(700, 1)
		var plain = UITheme.ui_font(500, 0)
		while fs > 11 and bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room_w:
			fs -= 1
		while small > 10 and plain.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, room_w, small).y > size.y - fs - 26.0:
			small -= 1
		var high = plain.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, room_w, small).y
		var y = (size.y - fs - 6.0 - high) / 2.0
		draw_string(bold, Vector2(x, y + fs * 0.86), title, HORIZONTAL_ALIGNMENT_LEFT, room_w, fs, UITheme.DIM if locked else tint.lightened(0.3))
		draw_multiline_string(plain, Vector2(x, y + fs + 6.0 + plain.get_ascent(small)), line, HORIZONTAL_ALIGNMENT_LEFT, room_w, small, -1, UITheme.FAINT if locked else UITheme.TEXT)
