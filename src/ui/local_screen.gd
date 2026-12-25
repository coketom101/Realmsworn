extends RefCounted
# Play local: any two decks against each other, vs the AI (with a difficulty and style) or hotseat
# (you play both sides on one screen). Decks are picked from searchable tiles, or left as a random deck.
const Heroics = preload("res://src/engine/heroics.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")

const LEVELS = [["easy", "Easy"], ["normal", "Normal"], ["hard", "Hard"]]
const RANDOM = ""   # a side with no deck picked gets a random one when the battle starts

var ui
var mode = "bot"               # "bot" or "hotseat"
var level = "normal"
var style = "midrange"
var decks = [RANDOM, RANDOM]
var search = ["", ""]
var show_all = false
var random_seed = true
var seed_value = 1

func _init(main_ui):
	ui = main_ui

func show(page):
	# astralab's Play local: a centred column (MODE / FORMAT panel, two player panels, START panel)
	var centre = HBoxContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(centre)
	var col = VBoxContainer.new()
	col.name = "LocalColumn"
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size.x = column_w()
	centre.add_child(col)
	var upright = ui.menus.upright_pages()
	page = col
	# Phone layout (600 px tall pages): no MODE/STYLE captions, the toggles in a second row of the top panel and
	# Start in the first, smaller deck banners, so the two deck lists keep room on a phone.
	var phone = UITheme.phone_pages
	if phone:
		col.add_theme_constant_override("separation", 8)
	var top = PanelContainer.new()
	page.add_child(top)
	# upright (600 wide, UI pass 17): the choices wrap onto two lines and the two players' lists stand one over
	# the other; side by side they made the page 914 wide, drawn at two thirds size
	var row = HBoxContainer.new() if not upright else HFlowContainer.new()
	row.add_theme_constant_override("separation", 14)
	if upright:
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 8)
	var row2 = row
	if phone:
		var rows = VBoxContainer.new()
		rows.add_theme_constant_override("separation", 6)
		top.add_child(rows)
		rows.add_child(row)
		row2 = HBoxContainer.new()
		row2.name = "LocalToggles"
		row2.add_theme_constant_override("separation", 14)
		rows.add_child(row2)
	else:
		top.add_child(row)
	var mode_col = VBoxContainer.new()
	row.add_child(mode_col)
	if not phone:
		_small_caps(ui._add_label(mode_col, "MODE", 11))
	var modes = HBoxContainer.new()
	modes.add_theme_constant_override("separation", 10)
	mode_col.add_child(modes)
	# "VS BOT [level]" and "HOTSEAT": two big choice boxes; the bot's level sits inside the first
	var bot_box = PanelContainer.new()
	bot_box.name = "ModeBot"
	var bot_style = UITheme.box(UITheme.CHOSEN_FILL if mode == "bot" else UITheme.BOX_FILL, Color("#f0d58a") if mode == "bot" else UITheme.BOX_RIM, 1, 3)
	bot_style.content_margin_left = 6
	bot_style.content_margin_right = 12
	bot_style.content_margin_top = 4
	bot_style.content_margin_bottom = 4
	if mode == "bot":
		bot_style.shadow_color = Color(UITheme.GOLD, 0.18)
		bot_style.shadow_size = 8
	bot_box.add_theme_stylebox_override("panel", bot_style)
	modes.add_child(bot_box)
	var bot_row = HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	bot_box.add_child(bot_row)
	var vb = ui._add_button(bot_row, "Vs bot", set_mode.bind("bot"))
	UITheme.choice_box(vb, mode == "bot")
	var flat = StyleBoxEmpty.new()
	flat.content_margin_left = 10
	flat.content_margin_right = 4
	for st in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
		vb.add_theme_stylebox_override(st, flat)
	var lv = OptionButton.new()
	lv.name = "BotLevel"
	var f = UITheme.ui_font(600, 2)
	if f != null:
		lv.add_theme_font_override("font", f)
	lv.add_theme_font_size_override("font_size", UITheme.fs(13))
	for i in range(LEVELS.size()):
		lv.add_item(LEVELS[i][1])
		if LEVELS[i][0] == level:
			lv.select(i)
	lv.item_selected.connect(func(i): mode = "bot"; set_level(LEVELS[i][0]))
	lv.custom_minimum_size = Vector2(130, 34)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bot_row.add_child(lv)
	var hs = ui._add_button(modes, "Hotseat", set_mode.bind("hotseat"))
	hs.name = "ModeHotseat"
	UITheme.choice_box(hs, mode == "hotseat")
	if mode == "bot":
		var style_col = VBoxContainer.new()
		row.add_child(style_col)
		if not phone:
			_small_caps(ui._add_label(style_col, "STYLE", 11))
		else:
			style_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pick = OptionButton.new()
		if f != null:
			pick.add_theme_font_override("font", f)
		pick.add_theme_font_size_override("font_size", UITheme.fs(14))
		for i in range(Vocab.PERSONALITIES.size()):
			pick.add_item(Vocab.PERSONALITIES[i].capitalize())
			if Vocab.PERSONALITIES[i] == style:
				pick.select(i)
		pick.item_selected.connect(func(i): style = Vocab.PERSONALITIES[i])
		pick.custom_minimum_size = Vector2(210, 40)
		style_col.add_child(pick)
	else:
		var note = ui._add_label(row, "You play both sides. The screen turns to whoever has to act.", 13, UITheme.DIM)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.size_flags_vertical = Control.SIZE_SHRINK_END
	if not upright:
		var spacer = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var all = CheckButton.new()
	all.text = "Show all decks"
	all.button_pressed = show_all
	all.add_theme_font_override("font", ThemeDB.fallback_font)
	all.toggled.connect(func(on): show_all = on; ui.menus.show_battles())
	all.size_flags_vertical = Control.SIZE_SHRINK_END
	row2.add_child(all)
	var sides = HBoxContainer.new() if not upright else VBoxContainer.new()
	sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sides.add_theme_constant_override("separation", 12 if phone else 20)
	var brow = row2
	if phone:
		page.add_child(sides)
	else:
		page.add_child(sides)
		var bottom = PanelContainer.new()
		page.add_child(bottom)
		brow = HBoxContainer.new()
		brow.add_theme_constant_override("separation", 12)
		bottom.add_child(brow)
	for side in range(2):
		if decks[side] != RANDOM and not ui.db.decks.has(decks[side]):
			decks[side] = RANDOM   # the picked deck's pack was turned off or the content reloaded without it
		_side_panel(sides, side)
	var rs = CheckButton.new()
	rs.text = "Random seed"
	rs.button_pressed = random_seed
	rs.add_theme_font_override("font", ThemeDB.fallback_font)
	rs.toggled.connect(func(on): random_seed = on; ui.menus.show_battles())
	brow.add_child(rs)
	if not random_seed:
		var sb = SpinBox.new()
		sb.min_value = 1
		sb.max_value = 2147483647
		sb.value = seed_value
		sb.value_changed.connect(func(v): seed_value = int(v))
		brow.add_child(sb)
	var go_row = brow
	if phone:
		go_row = row
	else:
		var gap = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brow.add_child(gap)
	var go = ui._add_button(go_row, "Start", start)
	go.name = "StartLocal"
	UITheme.primary(go)
	go.add_theme_font_size_override("font_size", UITheme.fs(20))
	go.custom_minimum_size = Vector2(156, 54)

# Small tracked caps over a group ("MODE", "STYLE"), dim grey as astralab's.
func _small_caps(l):
	UITheme.heading(l, 11, UITheme.DIM, 2, 600)
	return l

func _side_panel(parent, side):
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent is VBoxContainer:
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL   # upright: the two lists share the page's height
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if UITheme.phone_pages else 12)
	panel.add_child(v)
	var head = HBoxContainer.new()
	v.add_child(head)
	var t = ui._add_label(head, "PLAYER %d" % (side + 1) if side == 0 or mode == "hotseat" else "BOT", 20)
	UITheme.heading(t, 19, UITheme.GOLD, 4, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var find = LineEdit.new()
	if UITheme.phone_pages:
		head.add_theme_constant_override("separation", 10)
		# Phone layout: the search box shares the PLAYER / BOT line.
		t.size_flags_horizontal = Control.SIZE_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(find)
	var ready = ReadyDot.new()
	ready.custom_minimum_size = Vector2(12, 12)
	ready.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(ready)
	ui._add_label(head, "Ready", 13, UITheme.READY).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# the chosen deck as a wide banner (astralab), the tiles to change it below
	var chosen = decks[side]
	var banner = _deck_tile(v, side, chosen, true)
	banner.name = "Chosen%d" % side
	find.placeholder_text = "Search"
	find.right_icon = _search_icon()
	find.text = search[side]
	find.clear_button_enabled = true
	find.text_submitted.connect(func(txt): search[side] = txt; ui.menus.show_battles())
	find.text_changed.connect(func(txt): if txt == "": search[side] = ""; ui.menus.show_battles())
	if not UITheme.phone_pages:
		v.add_child(find)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The list shrinks first when the page has a message line or a short screen. One tile row is its least: at 150
	# a two-line message made the page 11 px taller than an 800 px screen (2.0 release sweep).
	scroll.custom_minimum_size.y = PHONE_LIST_MIN_H if UITheme.phone_pages else LIST_MIN_H
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	_deck_tile(grid, side, RANDOM)
	for id in deck_ids(search[side]):
		# Built when it scrolls into view: there are hundreds of decks (LazyList).
		LazyList.slot(grid, Vector2(tile_w(), TILE_H), func(slot): _deck_tile(slot, side, id), true)

const TILE_H = 100

# Deck tile width: two tiles a side fit in each player panel beside the Battles section list (230 on wide screens).
func column_w() -> float:
	if ui.menus.upright_pages():
		return max(300.0, ui.menus.page_w() - 8.0)
	return clamp(ui.menus.page_w() - 20.0, 600.0, 1240.0)

func tile_w() -> float:
	var col = column_w()
	if ui.menus.upright_pages():   # one player's list across the page, two tiles a row
		return clamp(floor((col - 32.0 - 10.0 - 12.0) / 2.0), 150.0, 270.0)
	return clamp(floor(((col - 14.0) / 2.0 - 32.0 - 10.0 - 12.0) / 2.0), 170.0, 230.0)
const LIST_MIN_H = 100
const BANNER_H = 124
const PHONE_BANNER_H = 66
const PHONE_LIST_MIN_H = 84

class ReadyDot extends Control:
	func _draw():
		var c = size / 2.0
		draw_circle(c, 6.0, Color(0.37, 0.83, 0.60, 0.25))
		draw_circle(c, 3.6, Color("#5fd39a"))

static var _search_tex = null
static func _search_icon() -> Texture2D:
	if _search_tex != null:
		return _search_tex
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col = Color("#8f97b8")
	for y in range(32):
		for x in range(32):
			var d = Vector2(x - 13, y - 13).length()
			if abs(d - 8.5) < 1.6:
				img.set_pixel(x, y, col)
	for i in range(9):
		for w in range(-1, 2):
			img.set_pixel(clamp(20 + i + w, 0, 31), clamp(20 + i, 0, 31), col)
	img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	_search_tex = ImageTexture.create_from_image(img)
	return _search_tex

# A deck tile (astralab): its champions' art split by a gold diagonal, region badges top right, the name in
# serif caps and "20 cards  • Standard" under it. Gold rim when picked. `big` is the chosen-deck banner.
func _deck_tile(grid, side, id, big = false):
	var b = Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	if not big:
		b.pressed.connect(pick_deck.bind(side, id))
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var on = decks[side] == id and not big
	var rim = Color("#f0d58a") if (on or big) else Color(0.80, 0.82, 0.92, 0.40)
	var fill = Color(0.12, 0.11, 0.15, 0.96) if id == RANDOM else Color(0.03, 0.05, 0.14, 0.95)
	var style = UITheme.glow_box(fill, rim, Color(UITheme.GOLD, 0.30) if (on or big) else Color(0, 0, 0, 0.45), 1, 6, 10 if (on or big) else 5)
	style.content_margin_left = 0
	style.content_margin_right = 0
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, style)
	var hot = style.duplicate()
	hot.border_color = UITheme.GOLD_BRIGHT
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("hover_pressed", hot)
	b.custom_minimum_size = Vector2(tile_w(), (PHONE_BANNER_H if UITheme.phone_pages else BANNER_H) if big else TILE_H)
	grid.add_child(b)
	if id == RANDOM and big and UITheme.phone_pages:   # the slim phone banner: one line, so the "?" is not cut off
		_centre_label(b, "?  RANDOM DECK", 18, UITheme.GOLD, 0.5).add_theme_constant_override("outline_size", 0)
		return b
	if id == RANDOM:
		var q = _centre_label(b, "?", 30, UITheme.GOLD, 0.30)
		var rl = _centre_label(b, "RANDOM DECK", 15, UITheme.GOLD, 0.62)
		rl.add_theme_constant_override("outline_size", 0)
		q.add_theme_constant_override("outline_size", 0)
		return b
	var deck = ui.db.decks[id]
	var champs = champions_in(id).slice(0, 2)
	var arts = []
	var regions = []
	for c in champs:
		arts.append(ui.db.art_file(c))
		var reg = region_of(c)
		if reg != "" and not regions.has(reg):
			regions.append(reg)
	var strip = DeckBanner.new().setup(arts, regions)
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	strip.offset_left = 1
	strip.offset_top = 1
	strip.offset_right = -1
	strip.offset_bottom = -1
	b.add_child(strip)
	var name = ui._add_label(b, display_name(deck, id), 15, UITheme.TEXT)
	UITheme.heading(name, 16 if big else 14, Color("#f4ecd8"), 1, 700)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	name.add_theme_constant_override("outline_size", 4)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.anchor_left = 0
	name.anchor_right = 1
	name.anchor_top = 1
	name.anchor_bottom = 1
	name.offset_left = 14
	name.offset_right = -10
	name.offset_top = -50
	name.offset_bottom = -28
	b.tooltip_text = str(deck.get("name", id))
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n = 0
	for c in deck.get("cards", {}):
		n += int(deck["cards"][c])
	var facts = HBoxContainer.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_theme_constant_override("separation", 6)
	facts.anchor_top = 1
	facts.anchor_bottom = 1
	facts.offset_left = 14
	facts.offset_top = -26
	facts.offset_bottom = -8
	b.add_child(facts)
	var count = ui._add_label(facts, "%d cards" % n, 12, Color("#d8dcea"))
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot = ReadyDot.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_child(dot)
	var fmt = ui._add_label(facts, _format_name(deck), 12, UITheme.READY)
	fmt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

# A champion card's region (champion entries hold it; general cards print their own).
var _regions = {}
func region_of(card_id) -> String:
	if _regions.is_empty() or not is_same(_regions.get("_db"), ui.db):
		_regions = {"_db": ui.db}
		for cid in ui.db.champions:
			var ch = ui.db.champions[cid]
			_regions[str(ch.get("card", ""))] = str(ch.get("region", ""))
	return str(_regions.get(card_id, ui.db.cards.get(card_id, {}).get("region", "")))

# The deck's name without "(starter)" (that shows as its format beside the card count instead).
static func display_name(deck, id = "") -> String:
	var n = str(deck.get("name", id))
	for tag in [" (starter)", " (Starter)", " (STARTER)"]:
		n = n.replace(tag, "")
	return n

# A deck's format as astralab shows it beside the card count ("Starter", "Standard", "Custom").
func _format_name(deck) -> String:
	var f = str(deck.get("format", ""))
	if f == "" or f == "standard":
		return "Starter" if str(deck.get("name", "")).to_lower().contains("starter") else "Standard"
	return f.capitalize()

func _centre_label(parent, text, size, colour, at):
	var l = ui._add_label(parent, text, size, colour)
	UITheme.heading(l, size, colour, 4, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0
	l.anchor_right = 1
	l.anchor_top = at
	l.anchor_bottom = at
	l.offset_top = -size * 0.75
	l.offset_bottom = size * 0.75
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Decks to offer: by default only decks with a champion in them; "Show all decks" adds every deck.
func deck_ids(text = ""):
	var out = []
	var want = str(text).strip_edges().to_lower()
	for id in ui.db.decks:
		var deck = ui.db.decks[id]
		if deck.get("cards", {}).is_empty():
			continue
		if not show_all and (champions_in(id).is_empty() or deck.get("format", "") == "enemy"):
			continue
		if want != "" and not str(deck.get("name", id)).to_lower().contains(want):
			continue
		out.append(id)
	out.sort_custom(func(a, b): return str(ui.db.decks[a].get("name", a)) < str(ui.db.decks[b].get("name", b)))
	return out

func champions_in(id):
	var out = []
	for c in ui.db.decks.get(id, {}).get("cards", {}):
		if ui.db.cards.has(c) and ui.db.cards[c].get("champion", false) and not out.has(c):
			out.append(c)
	return out

# ---------- actions ----------
func set_mode(m):
	mode = m
	ui.menus.show_battles()

func set_level(l):
	level = l
	ui.menus.show_battles()

func pick_deck(side, id):
	decks[side] = id
	ui.menus.show_battles()

# The battle config: the chosen (or random) decks, the bot's level and style, hotseat or not.
func build_config(seed_used):
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_used
	var pool = deck_ids()
	if pool.is_empty():
		show_all = true
		pool = deck_ids()
	var chosen = []
	for side in range(2):
		chosen.append(decks[side] if decks[side] != RANDOM and ui.db.decks.has(decks[side]) else pool[rng.randi_range(0, pool.size() - 1)])
	var names = [ui.db.decks[chosen[0]].get("name", chosen[0]), ui.db.decks[chosen[1]].get("name", chosen[1])]
	var cfg = {"name": "%s vs %s" % names, "player": {"deck": chosen[0]},
		"enemy": {"deck": chosen[1], "personality": style, "ai_level": level}, "hotseat": mode == "hotseat", "source": "local"}
	if ui.heroics_on():   # Ultimates and chains for both sides (src/engine/heroics.gd)
		for side in ["player", "enemy"]:
			cfg[side]["ultimate"] = Heroics.ultimate_of_deck(ui.db, cfg[side])
			cfg[side]["chains"] = Heroics.chains()
			if ui.team_on():   # and Team Ultimates for decks with two champions (src/engine/team_ult.gd)
				var lead = Heroics.champion_of(ui.db, Heroics.lead_card(ui.db, cfg[side]), cfg[side]["deck"])
				cfg[side]["team"] = TeamUlt.config(ui.db, lead, ui.db.deck_list(cfg[side]["deck"]))
	return cfg

func start():
	var s = seed_value if not random_seed else (int(Time.get_unix_time_from_system() * 1000.0) & 0x7fffffff)
	var cfg = build_config(s)
	ui.intro = {"names": ["Player 1", "Player 2" if mode == "hotseat" else "Bot (%s)" % level.capitalize()],
		"decks": [cfg["player"]["deck"], cfg["enemy"]["deck"]]}
	ui.start_config(cfg, s)
