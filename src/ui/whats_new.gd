extends RefCounted
# The What's new tour (2026-12-25, Thomas): after an update the home screen opens a panel with one picture of the real game
# per page, a sentence or two and TRY IT, which goes straight to the thing. Pages and rules: src/update/tours.gd.
#  - It opens once per update, on the home screen, for a player who had an older version (main._start_updater).
#  - TRY IT leaves the tour; the home screen then has a small notice to go on with the pages left.
#  - Closing it ends it. Settings > Guide keeps the tours of the last versions.
#  - Players who turned the feature cards off ("No more tips") get only the notice.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const FeatureCards = preload("res://src/ui/feature_cards.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const NextGoals = preload("res://src/ui/next_goals.gd")
const Picker = preload("res://src/ui/adventure_picker.gd")
const Tours = preload("res://src/update/tours.gd")

const NODE = "WhatsNew"
const TURN = 0.16   # a page fades in
# Room for the longest words a page may have (tools/whats_new.py TITLE_LONG, TEXT_LONG), so the buttons
# never move from page to page. Check with the screenshot scenario whats_new_long.
const SIDE = 0.62   # the words' width as a share of the picture's
const WORDS_PC = 450.0
const WORDS_PHONE = 550.0
const WORDS_UPRIGHT = 494.0
# Where TRY IT can lead ("word" or "word:argument"); a page names one in "go". A new word goes here and in _go.
const GO = ["star_sets", "ratings", "champions", "champion", "bosses", "world_map", "surprise", "modes", "quests", "expeditions", "guide", "team_moves", "settings"]

var ui
var pages = []
var at = 0
var heading = ""
var reading = false      # opened from the Guide: nothing to remember
var shade = null
var _parts = {}

func _init(main_ui):
	ui = main_ui

# ---------- when ----------
# Only the real game (it alone has an updater), or a test or tool that sets main.whats_new_live.
func live() -> bool:
	return ui.updater != null if ui.whats_new_live == null else bool(ui.whats_new_live)

# The home screen was drawn (it redraws while a download or an update check goes on, and takes the panel with it).
func on_home(page):
	var t = Tours.pending() if live() else {}
	if t.is_empty():
		return
	var list = Tours.pages_since(str(t.get("from", "")), ui.VERSION)
	var from = int(t.get("page", 0))
	if from >= list.size():
		Tours.keep({})
		return
	if bool(t.get("later", false)) or not bool(ui.SettingsModel.value(ui.profile.get("settings", {}), "feature_cards")):
		_notice(page, list, from)
		return
	if ui.updater != null and ui.updater.notice.begins_with("Updated"):
		ui.updater.notice = ""   # the tour says so itself
	open(list, from, title_of(list))

static func title_of(list) -> String:
	return "WHAT'S NEW IN %s" % str(list[0]["version"]) if not list.is_empty() else "WHAT'S NEW"

# "WHAT'S NEW IN 3.2 / 3 more pages" in the home screen's corner, where one notice shows at a time.
func _notice(page, list, from):
	if page.get_node_or_null("CornerOffers") != null:
		return
	var panel = PanelContainer.new()
	panel.name = "WhatsNewNotice"
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(14))
	ui.menus._corner(page).add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	UITheme.heading(ui._add_label(v, title_of(list), 14), 14, UITheme.GOLD, 3, 700)
	var left = list.size() - from
	ui._add_label(v, "%d page%s to look at. Next: %s." % [left, "" if left == 1 else "s", list[from]["title"]], 14)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var go = UITheme.pick(ui._add_button(row, "Go on" if from > 0 else "Show me", func():
		panel.queue_free()
		open(list, from, title_of(list))))
	go.name = "WhatsNewGoOn"
	var done = ui._add_button(row, "No thanks", func():
		Tours.keep({})
		ui.show_menu())
	done.name = "WhatsNewDismiss"

# ---------- the panel ----------
# From the Guide: a version's pages from the first, and nothing to remember.
func read(version):
	open(Tours.tour(version)["pages"], 0, title_of(Tours.tour(version)["pages"]), true)

func open(list, page := 0, words := "", from_guide := false) -> Variant:
	if list.is_empty():
		return null
	var again = is_instance_valid(shade) and shade.visible and pages == list   # the home screen redrew under it
	pages = list
	at = clampi(page, 0, list.size() - 1)
	heading = words
	reading = from_guide
	_build(again)
	if not again:
		ui.sfx("rise")
	return shade

func close():
	if is_instance_valid(shade):
		shade.visible = false
		shade.queue_free()
	shade = null

func finish():
	close()
	if not reading:
		Tours.keep({})
		if ui.toasts != null:
			ui.toasts.say("Read it again any time in Settings > Guide.")

func _upright() -> bool:
	return UITheme.upright and UITheme.phone_pages

# The picture's size: 3:2, as big as the screen lets it be beside (or, upright, above) the words.
func picture_size() -> Vector2:
	if _upright():
		return Vector2(536, 357)
	var room = Vector2(ui._content_w() - 40.0, ui.size.y - (170.0 if UITheme.phone_pages else 250.0))
	var w = min(room.x / (1.0 + SIDE), room.y * 1.5, 900.0)
	return Vector2(w, w / 1.5).floor()

func _build(again):
	for c in ui.screen_root.get_children():
		if c.name == NODE:
			c.name = NODE + "Old"
			c.visible = false
			c.queue_free()
	shade = ColorRect.new()
	shade.name = NODE
	shade.color = Color(0, 0, 0.02, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.name = "WhatsNewBox"
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	if again:
		shade.modulate.a = 1.0
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(0)
	box.add_theme_stylebox_override("panel", sb)
	var up = _upright()
	var pic = picture_size()
	var pager = Picker.Pager.new()   # a swipe or the wheel turns the page
	pager.name = "WhatsNewPager"
	pager.on_swipe = turn
	box.add_child(pager)
	var both = BoxContainer.new()
	both.vertical = up
	both.add_theme_constant_override("separation", 0)
	both.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pager.add_child(both)
	var picture = Picture.new()
	picture.name = "WhatsNewPicture"
	picture.custom_minimum_size = pic
	both.add_child(picture)
	var side_w = pic.x if up else clampf(pic.x * SIDE, 340.0, 460.0)
	pager.custom_minimum_size = Vector2(pic.x, pic.y + WORDS_UPRIGHT) if up else Vector2(pic.x + side_w, max(pic.y, WORDS_PHONE if UITheme.phone_pages else WORDS_PC))
	var pad = MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 20 if UITheme.phone_pages else 24)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.add_child(pad)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pad.add_child(col)
	var top = HBoxContainer.new()
	col.add_child(top)
	var over = ui._add_label(top, heading, 13)
	over.name = "WhatsNewHeading"
	UITheme.heading(over, 13, UITheme.GOLD, 3, 700)
	over.autowrap_mode = TextServer.AUTOWRAP_OFF
	over.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	over.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var shut = ui._add_button(top, "Close", finish)
	shut.name = "WhatsNewClose"
	shut.set_meta("back", true)
	shut.custom_minimum_size.x = 96
	var title = ui._add_label(col, "", 24)
	title.name = "WhatsNewTitle"
	var text = ui._add_label(col, "", 16, UITheme.TEXT)
	text.name = "WhatsNewText"
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for l in [title, text]:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tall = 52 if UITheme.touch else 44
	var go = UITheme.pick(ui._add_button(col, "TRY IT", _try))
	go.name = "WhatsNewTry"
	go.custom_minimum_size.y = tall
	var dots = Picker.Dots.new()
	dots.name = "WhatsNewDots"
	dots.count = pages.size()
	dots.custom_minimum_size.y = 18
	col.add_child(dots)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var back = ui._add_button(row, "BACK", turn.bind(-1))
	back.name = "WhatsNewBack"
	var next = UITheme.primary(ui._add_button(row, "NEXT", _next))
	next.name = "WhatsNewNext"
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.custom_minimum_size = Vector2(96, tall)
	next.custom_minimum_size.y = tall
	_parts = {"picture": picture, "title": title, "text": text, "go": go, "dots": dots, "back": back, "next": next, "words": col}
	_fill()

func _fill():
	var p = pages[at]
	var tint = Color(str(p.get("tint", "#f2c14e")))
	_parts["picture"].show_page(Tours.shot(p, UITheme.phone_pages), RunStory.picture(ui.db, str(p.get("pic", ""))), tint)
	_parts["title"].text = str(p["title"])
	UITheme.heading(_parts["title"], 24, tint.lightened(0.25), 1, 700)
	_parts["title"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a heading keeps to one line)
	var says = str(p["text"])
	var shut = _opens(p)
	if shut != "":
		says += "\n\n" + shut
	_parts["text"].text = says
	_parts["go"].text = str(p.get("try", "TRY IT"))
	_parts["go"].visible = p.has("go") and shut == ""
	_parts["dots"].at = at
	_parts["dots"].queue_redraw()
	_parts["back"].disabled = at == 0
	_parts["next"].text = "NEXT" if at < pages.size() - 1 else "DONE"

# "Opens after 2 more adventures won." for a feature a new player doesn't have yet ("" = it can be tried).
func _opens(p) -> String:
	var id = str(p.get("feature", ""))
	if id == "" or ui.feature_open(id):
		return ""
	return IntroFeatures.opens_text(ui.profile, ui.progression.intro_wins(), id)

func turn(by):
	var to = clampi(at + int(by), 0, pages.size() - 1)
	if to == at or not is_instance_valid(shade):
		return
	at = to
	if not reading:
		Tours.keep(Tours.pending().merged({"page": at}, true))
	ui.sfx("page")
	_fill()
	if shade.is_inside_tree() and not UITheme.reduced_motion:
		for c in [_parts["picture"], _parts["title"], _parts["text"]]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, "modulate:a", 1.0, TURN).set_trans(Tween.TRANS_SINE)

func _next():
	if at < pages.size() - 1:
		turn(1)
	else:
		finish()

func _try():
	var where = str(pages[at].get("go", ""))
	close()
	if not reading:   # the pages left wait on the home screen
		Tours.keep({} if at >= pages.size() - 1 else Tours.pending().merged({"page": at + 1, "later": true}, true))
	_go(where.get_slice(":", 0), where.substr(where.get_slice(":", 0).length() + 1))

# The champion to show things on: the one you played last, else the first you have.
func champion() -> String:
	var id = NextGoals.champion_of(ui, ui.saves.load_run(ui.PROFILE))
	if ui.db.champions.has(id):
		return id
	for c in ui.db.champions:
		if ui.progression.is_unlocked(c):
			return c
	return ui.db.champions.keys()[0]

func _go(word, arg) -> void:
	var m = ui.menus
	match word:
		"star_sets":
			var champ = champion()
			m.show_constellation(champ)
			load("res://src/ui/star_set_picker.gd").open(m, champ, m.show_constellation.bind(champ))
		"ratings":
			m.champion_sort = "power"
			m.show_roster()
		"champions": m.show_champions()
		"champion":
			if arg != "":
				m.champion_tab = arg
			m.show_champions(champion())
		"bosses": ui.lair_ui().show_list()
		"world_map": m.show_champion_first()
		"surprise":
			if m.Surprise.ready(ui.db, ui.progression):
				m.show_menu()
				ui.open_surprise()
			else:
				m.show_champions()   # nothing to pick from yet: the favourites' hearts are here
		"modes": m.show_modes()
		"quests": m.show_quests()
		"expeditions": m.show_expeditions()
		"team_moves": m.show_team_moves()
		"guide":
			m.show_field_guide()
			if arg != "":
				ui.feature_cards().open(arg, true)
		"settings":
			m.show_settings()
			if arg != "":
				m.settings_screen.set_tab(arg)

# A picture of the real game, or a painting for a page without one.
class Picture extends Control:
	const EDGE = 14.0        # it hangs in a frame, so its buttons don't look like ones to press
	var tex = null           # the shot
	var art_file = ""
	var tint = Color.WHITE
	func _init():
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func show_page(shot, art, colour):
		tex = load(shot) if shot != "" else null
		art_file = art
		tint = colour
		queue_redraw()
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#080c1e"))
		var room = size - Vector2(EDGE, EDGE) * 2.0
		var fit = Vector2(min(room.x, room.y * 1.5), min(room.y, room.x / 1.5))
		var box = Rect2((size - fit) / 2.0, fit)
		if tex != null:
			var ts = Vector2(tex.get_size())
			var part = box.size / max(box.size.x / ts.x, box.size.y / ts.y)
			draw_texture_rect_region(tex, box, Rect2((ts - part) / 2.0, part))
		elif art_file != "":
			FeatureCards.Kit.cover(self, CardWidget.texture_for(self, art_file, size.x), art_file, box, Color.WHITE)
		draw_rect(box, Color(tint, 0.55), false, 2.0)
