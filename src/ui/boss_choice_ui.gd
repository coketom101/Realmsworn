extends RefCounted
# The choice of final boss on screen (rules: src/adventure/boss_choice.gd). Tapping the last stop of the map opens one
# page with both bosses side by side (one over the other on an upright phone): painting, name, what they play, their
# powers, the prize only they pay, DETAILS (the usual stop preview) and, once you stand before them, FACE. Until then
# it can be looked at from anywhere on the road. The page is the map's stop preview (AdventureScreens.stop_preview),
# so everything that closes one closes it too. Tests tests/suites/boss_choice.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")

const TINT = Color("#ff9a7a")
const PRIZE = Color("#ffd98a")
const PAGE = Vector2(1180, 720)      # the biggest it gets, in a window
const MARGIN = 10.0

# ---------- words ----------
static func first_name(n) -> String:
	return str(n.get("name", "")).get_slice(",", 0).strip_edges()

static func home_text(run, i: int) -> String:
	return "THE MASTER OF THIS ROAD" if i == 0 else "FROM " + str(BossChoice.of(run)["other"].get("from", "another road")).to_upper()

static func prize_line(run, n) -> String:
	var p = BossChoice.prize(run, n)
	return "" if p.is_empty() else "%s: %s" % [p["name"], p["text"]]

# What the stop says when you point at it on the map.
static func hover_text(run) -> String:
	var lines = ["Final boss: you choose one of two when you get here. Tap to compare them."]
	for i in 2:
		var n = BossChoice.stop_with(run, i)
		lines.append("%s. %s" % [first_name(n), prize_line(run, n)])
	return "\n".join(PackedStringArray(lines))

# The boss's painting: its champion, else the picture of the road it ends.
static func art(host, i: int) -> String:
	var run = host.run()
	var file = AdventureFeel.enemy_art(host.db(), BossChoice.stop_with(run, i))
	return file if file != "" else ArtFolder.find("adventures", str(run.state["adventure"] if i == 0 else BossChoice.of(run)["other"].get("road", "")))

# ---------- the map stop ----------
# Both faces share the orb until you chose.
static func dress(host, button):
	var faces = []
	for i in 2:
		var file = art(host, i)
		faces.append(host.ui.CardWidget.card_texture(file, 128, false) if file != "" else null)
	if faces[0] != null and faces[1] != null:
		button.picture = faces[0]
		button.picture_2 = faces[1]
	button.sub = "Choose one of two"

# ---------- the page ----------
static func open(host, sound := true):
	host.close_stop_preview()
	var ui = host.ui
	var run = host.run()
	var at = BossChoice.of(run)["at"]
	var here = run.available_nodes().has(at)
	var duel = here and RoadRival.bars(run, run.node(at))   # the rival first, then you choose
	var veil = ColorRect.new()
	veil.name = "BossChoice"
	veil.set_meta("modal", true)
	veil.color = Color.TRANSPARENT
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dark = ColorRect.new()   # reaches past the page's margins to the window's own edges
	dark.color = Color(0.0, 0.0, 0.03, 0.86 if UITheme.phone_pages else 0.76)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.offset_left = -ui.edge_margins[0]
	dark.offset_top = -ui.edge_margins[1]
	dark.offset_right = ui.edge_margins[2]
	dark.offset_bottom = ui.edge_margins[3]
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(dark)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 30
	veil.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			host.close_stop_preview())
	var page = VBoxContainer.new()
	page.name = "BossChoicePage"
	page.add_theme_constant_override("separation", 8 if UITheme.phone_pages else 12)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(page)
	var tall = UITheme.upright and UITheme.phone_pages
	var top = HBoxContainer.new()   # sideways the way back stands beside the title, upright it lies under the thumb
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(top)
	var head = Label.new()
	head.name = "BossChoiceTitle"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.text = "CHOOSE YOUR FINAL BOSS" if here and not duel else "TWO BOSSES WAIT AT THE END"
	UITheme.heading(head, 22 if UITheme.phone_pages else 28, UITheme.GOLD_BRIGHT, 3, 800)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var under = AdventureFeel.tinted_line(page, "BossChoiceNote", _note(run, here, duel), UITheme.TEXT, 14)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pair = BoxContainer.new()
	pair.name = "BossPair"
	pair.vertical = tall
	pair.add_theme_constant_override("separation", 12 if UITheme.phone_pages else 20)
	pair.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(pair)
	for i in 2:
		pair.add_child(_boss(host, i, here and not duel, tall))
	var foot = HBoxContainer.new()
	foot.visible = tall or duel
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(foot)
	var close = UITheme.back(ui._add_button(foot if tall else top, "CLOSE", host.close_stop_preview))
	close.name = "StopClose"
	top.add_child(head)
	if not tall:   # as wide as the way back, so the title stays in the middle
		var even = Control.new()
		even.custom_minimum_size.x = close.get_combined_minimum_size().x
		top.add_child(even)
	if duel:
		var go = UITheme.primary(ui._add_button(foot, RoadRival.go_text(run, run.node(at), ""), host.go_from_preview.bind(at)))
		go.name = "StopGo"
	host.stop_preview = veil
	ui.screen_root.add_child(veil)
	var fit = func():
		var room = veil.size - Vector2(MARGIN, MARGIN) * 2.0
		page.size = Vector2(minf(room.x, PAGE.x), minf(room.y, PAGE.y if not tall else room.y))
		page.position = ((veil.size - page.size) / 2.0).floor()
	veil.resized.connect(fit)
	page.minimum_size_changed.connect(fit, CONNECT_DEFERRED)   # lines that wrap ask for a tall page until they know their width
	fit.call()
	AdventureFeel.ease_in(ui, veil, page, "pop")
	if sound:
		ui.sfx("click")

static func _note(run, here: bool, duel: bool) -> String:
	if duel:
		return RoadRival.stop_text(run, run.node(BossChoice.of(run)["at"])).replace("then the boss", "then you choose your boss")
	return ("You fight one of them" if here else "You choose when you get there") + ". Both pay what the end of this road always pays, and each has a prize of its own."

static func _boss(host, i: int, can_go: bool, tall: bool) -> Control:
	var ui = host.ui
	var run = host.run()
	var n = BossChoice.stop_with(run, i)
	var phone = UITheme.phone_pages
	var card = PanelContainer.new()
	card.name = "Boss%d" % i
	var sb = UITheme.glass(false, 10)
	sb.bg_color = Color(0.03, 0.04, 0.10, 0.97)
	sb.border_color = Color(UITheme.GOLD if i == 0 else TINT, 0.5)
	card.add_theme_stylebox_override("panel", sb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var banner = Painting.new()
	banner.name = "BossArt"
	banner.art_file = art(host, i)
	banner.custom_minimum_size = Vector2(0, (196 if tall else 132) if phone else 284)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(banner)
	var names = VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.alignment = BoxContainer.ALIGNMENT_END
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(names)
	names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	names.offset_left = 10
	names.offset_right = -10
	var home = Label.new()
	home.name = "BossHome"
	home.text = home_text(run, i)
	UITheme.heading(home, 12, UITheme.GOLD if i == 0 else TINT, 3, 700)
	home.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(home)
	var title = Label.new()
	title.name = "BossName"
	title.text = str(n["name"])
	UITheme.heading(title, 19 if phone else 24, UITheme.GOLD_BRIGHT, 2, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(title)
	# what they do: this part scrolls when the page is small, the prize and the buttons always show
	var scroll = ScrollContainer.new()
	scroll.name = "BossScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var inside = VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override("separation", 8)
	scroll.add_child(inside)
	if typeof(n.get("grudge")) == TYPE_DICTIONARY:   # it ended an earlier run of yours
		AdventureFeel.tinted_line(inside, "BossGrudge", AdventureFeel.Grudges.brief(host.db(), n["grudge"]), AdventureFeel.Grudges.COLOR, 14)
	var brief = AdventureFeel.enemy_brief(run, host.db(), n)
	for p in brief["powers"]:
		if not p["kind"] in ["effect", "trial", "portent", "night"]:   # (what belongs to the stop is the same for both)
			inside.add_child(AdventureFeel.power_row(p))
	AdventureFeel.tinted_line(inside, "BossDeck", AdventureFeel.deck_line(brief), UITheme.DIM, 13)
	box.add_child(_prize(run, n))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var more = ui._add_button(row, "DETAILS", func(): _details(host, i, can_go))
	more.name = "BossDetails%d" % i
	more.custom_minimum_size.y = 56 if phone else 46
	if can_go:
		var go = UITheme.pick(ui._add_button(row, "FACE " + _short(first_name(n)), func(): face(host, i)))
		go.name = "BossFace%d" % i
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.custom_minimum_size.y = 56 if phone else 46
		go.clip_text = true
	else:
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card

# A wide cut of the painting around its subject, melting into the card at its foot.
class Painting extends Control:
	const Card = preload("res://src/ui/card_widget.gd")
	const FOOT = Color(0.03, 0.04, 0.10)
	var art_file = ""
	var _tex = null   # held here: the picture cache may drop it while this still draws it

	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0f26"))
		_tex = Card.texture_for(self, art_file, size.x) if art_file != "" else null
		if _tex != null:
			var ts = _tex.get_size()
			var cut = size / maxf(size.x / ts.x, size.y / ts.y)
			var from = (ts - cut) * Vector2(0.5, Card.art_focus(art_file, _tex, size.x / maxf(1.0, size.y)))
			draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, size), Rect2(from, cut))
		var y = size.y * 0.45
		var clear = Color(FOOT, 0.0)
		var full = Color(FOOT, 0.96)
		draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), size, Vector2(0, size.y)]), PackedColorArray([clear, clear, full, full]))

# "THE RIME MATRON", or "THIS BOSS" when the button has no room for the name.
static func _short(who: String) -> String:
	return who.to_upper() if who.length() <= 20 else "THIS BOSS"

static func _prize(run, n) -> Control:
	var p = BossChoice.prize(run, n)
	var band = PanelContainer.new()
	band.name = "BossPrize"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(PRIZE, 0.10)
	sb.border_color = Color(PRIZE, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.corner_detail = 1
	sb.set_content_margin_all(8)
	band.add_theme_stylebox_override("panel", sb)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	band.add_child(row)
	var icon = StatIcon.make(p.get("icon", "gem"), 30, PRIZE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var name_label = Label.new()
	name_label.name = "PrizeName"
	name_label.text = "ONLY HERE: " + str(p.get("name", "")).to_upper()
	UITheme.heading(name_label, 14, PRIZE, 1, 700)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	AdventureFeel.tinted_line(col, "PrizeText", str(p.get("text", "")), UITheme.TEXT, 14)
	return band

# The usual preview of the stop with this boss on it; CLOSE comes back here, its go button picks this boss.
static func _details(host, i: int, can_go: bool):
	host.close_stop_preview()
	var n = BossChoice.stop_with(host.run(), i)
	var view = AdventureFeel.stop_preview(host, n, can_go)
	_reconnect(view.find_child("StopClose", true, false), func(): open(host))
	_reconnect(view.find_child("StopGo", true, false), func(): face(host, i))
	host.stop_preview = view
	host.ui.screen_root.add_child(view)
	AdventureFeel.ease_in(host.ui, view, view.find_child("StopPreviewPanel", false, false), "sheet" if UITheme.upright and UITheme.phone_pages else "slide")
	host.ui.sfx("click")

static func _reconnect(button, to: Callable):
	if button == null:
		return
	for c in button.pressed.get_connections():
		button.pressed.disconnect(c["callable"])
	button.pressed.connect(to)

# You take on boss `i`: it stands at the stop from now on, and you walk there.
static func face(host, i: int):
	var at = BossChoice.of(host.run())["at"]
	if BossChoice.pick(host.run(), i):
		host.ui.save_run()
	host.go_from_preview(at)
