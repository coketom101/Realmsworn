extends RefCounted
# Simulation: two bots play many seeded games and the screen shows who wins and how. "Matchup" plays one deck
# against another; "All decks" plays Side 1's deck against every deck in turn. Results show win rates, game
# length and Nexus damage; Cards shows how often each card was played and how often its side won when it was.
# The games run a few milliseconds per frame (BatchSim.step), so the screen stays responsive.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const BatchSim = preload("res://src/sim/batch_sim.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")
const BANNER_H = 84.0
const BANNER_H_PHONE = 60.0

const LEVELS = [["easy", "Easy"], ["normal", "Normal"], ["hard", "Hard"]]
const FRAME_MS = 12

var ui
var view = "matchup"          # "matchup" or "all"
var results_tab = "results"   # "results" or "cards"
var card_side = 0
var sides = [{"deck": "", "level": "normal", "style": "midrange"}, {"deck": "", "level": "normal", "style": "midrange"}]
var games = 20
var first_seed = 1
var nexus = 20
var sim = null                # the last (or running) BatchSim
var running = false
var _progress = null
var _timer = null

const PHONE_RESULTS_H = 380

func _init(main_ui):
	ui = main_ui

# Decks a bot can use: every deck with a champion (falls back to every deck with cards).
func deck_ids():
	var out = []
	var any = []
	for id in ui.db.decks:
		var deck = ui.db.decks[id]
		if deck.get("cards", {}).is_empty() or deck.get("format", "") == "enemy":   # foes' weaker deck copies
			continue
		any.append(id)
		for c in deck["cards"]:
			if ui.db.cards.has(c) and ui.db.cards[c].get("champion", false):
				out.append(id)
				break
	if out.is_empty():
		out = any
	out.sort_custom(func(a, b): return _deck_name(a) < _deck_name(b))
	return out

func _deck_name(id):
	return str(ui.db.decks.get(id, {}).get("name", id))

func _fill_defaults():
	var ids = deck_ids()
	for s in range(2):
		if not ui.db.decks.has(sides[s]["deck"]) and not ids.is_empty():
			sides[s]["deck"] = ids[min(s, ids.size() - 1)]

# astralab's Simulation page: one centred column; a set-up panel (MATCHUP / ALL DECKS, Side 1 VS Side 2 with
# bot, style and deck, then games, first seed and RUN) and the results under it.
func show(page):
	_fill_defaults()
	var centre = HBoxContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	if UITheme.phone_pages:
		# Phone layout: the set-up and the results scroll as one page (they need about 780 px of a 600 px page).
		var ps = ScrollContainer.new()
		ps.name = "SimScroll"
		ps.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(ps)
		centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ps.add_child(centre)
	else:
		page.add_child(centre)
	var col = VBoxContainer.new()
	col.custom_minimum_size = Vector2(clamp(ui.menus.page_w() * 0.62, min(ui.menus.page_w(), 760.0), 1180.0), 0)
	if ui.menus.upright_pages():
		col.custom_minimum_size.x = max(300.0, ui.menus.page_w() - 24.0)   # (inside SimScroll, beside its bar: page_w ran 12 px over)
	col.add_theme_constant_override("separation", 12)
	centre.add_child(col)
	var top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", UITheme.panel_box())
	col.add_child(top)
	var tv = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	top.add_child(tv)
	var vrow = HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 4)
	tv.add_child(vrow)
	for t in [["matchup", "Matchup"], ["all", "All decks"]]:
		UITheme.tab(ui._add_button(vrow, t[1], set_view.bind(t[0])), view == t[0]).custom_minimum_size = Vector2(0, 32)
	# upright (600 wide, UI pass 17): the two sides one over the other and the numbers wrap; side by side the page
	# was 783 wide, drawn at three quarters size
	var upright = ui.menus.upright_pages()
	var sides_row = HBoxContainer.new() if not upright else VBoxContainer.new()
	sides_row.add_theme_constant_override("separation", 18 if not upright else 8)
	tv.add_child(sides_row)
	_side_panel(sides_row, 0)
	var vs = ui._add_label(sides_row, "VS", 22, UITheme.GOLD)
	UITheme.heading(vs, 22, UITheme.GOLD, 2, 700)
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if upright:
		vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side_panel(sides_row, 1)
	var row = HBoxContainer.new() if not upright else HFlowContainer.new()
	row.add_theme_constant_override("separation", 14)
	if upright:
		row.add_theme_constant_override("h_separation", 12)
		row.add_theme_constant_override("v_separation", 8)
	tv.add_child(row)
	_number(row, "GAMES", games, 1, 1000, func(v): games = int(v))
	_number(row, "FIRST SEED", first_seed, 1, 2147483647, func(v): first_seed = int(v))
	_number(row, "NEXUS", nexus, 1, 99, func(v): nexus = int(v))
	if not upright:
		var spacer = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	_progress = ui._add_label(row, progress_text(), 13, UITheme.DIM)
	_progress.size_flags_vertical = Control.SIZE_SHRINK_END
	var go = ui._add_button(row, "Stop" if running else "Run", stop if running else run)
	UITheme.primary(go)
	go.custom_minimum_size = Vector2(130, 44)
	go.size_flags_vertical = Control.SIZE_SHRINK_END
	ui._add_label(tv, "Seats swap every other game; each side keeps its bot and deck.", 12, UITheme.FAINT)
	var body = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if UITheme.phone_pages:
		body.custom_minimum_size.y = PHONE_RESULTS_H
	col.add_child(body)
	_results_panel(body)
	if running and ui.is_inside_tree():
		_timer = Timer.new()
		_timer.wait_time = 0.016
		_timer.timeout.connect(_on_timer)
		page.add_child(_timer)
		_timer.start()

func _number(parent, title, value, lo, hi, on_change):
	var col = VBoxContainer.new()
	parent.add_child(col)
	UITheme.caption(ui._add_label(col, title, 12))
	var sb = SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.value = value
	sb.custom_minimum_size = Vector2(120, 36)
	sb.value_changed.connect(on_change)
	col.add_child(sb)

func _field(parent, title) -> VBoxContainer:
	var f = VBoxContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_theme_constant_override("separation", 3)
	parent.add_child(f)
	UITheme.caption(ui._add_label(f, title, 11))
	return f

func _side_panel(parent, s):
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	_side_banner(v, s)
	var pair = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	v.add_child(pair)
	var lv = OptionButton.new()
	lv.custom_minimum_size = Vector2(0, 36)
	for i in range(LEVELS.size()):
		lv.add_item(LEVELS[i][1])
		if sides[s]["level"] == LEVELS[i][0]:
			lv.select(i)
	lv.item_selected.connect(func(i): set_level(s, LEVELS[i][0]))
	_field(pair, "BOT").add_child(lv)
	var style = OptionButton.new()
	style.custom_minimum_size = Vector2(0, 36)
	for i in range(Vocab.PERSONALITIES.size()):
		style.add_item(Vocab.PERSONALITIES[i].capitalize())
		if Vocab.PERSONALITIES[i] == sides[s]["style"]:
			style.select(i)
	style.item_selected.connect(func(i): sides[s]["style"] = Vocab.PERSONALITIES[i])
	_field(pair, "STYLE").add_child(style)
	var deck_field = _field(v, "DECK")
	if s == 1 and view == "all":
		ui._add_label(deck_field, "Plays every deck in turn (%d decks)." % deck_ids().size(), 13, UITheme.DIM).custom_minimum_size = Vector2(0, 36)
		return
	var pick = OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 36)
	pick.fit_to_longest_item = false
	var ids = deck_ids()
	for i in range(ids.size()):
		pick.add_item(_deck_name(ids[i]))
		if ids[i] == sides[s]["deck"]:
			pick.select(i)
	pick.item_selected.connect(func(i): sides[s]["deck"] = ids[i]; refresh())   # (the banner shows the new deck)
	deck_field.add_child(pick)

# The side's deck as a picture strip (its champion's art) with "SIDE n" and the deck's name on it (UI pass 53: the
# set-up was a column of drop-downs).
func _side_banner(v, s):
	var art = Control.new()
	art.name = "SimSide%d" % s
	art.custom_minimum_size = Vector2(0, BANNER_H_PHONE if UITheme.phone_pages else BANNER_H)
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art)
	var every = s == 1 and view == "all"
	var deck_id = str(sides[s]["deck"]) if not every else ""
	if deck_id == "" and not every and not deck_ids().is_empty():
		deck_id = deck_ids()[0]
	var champ = ""
	for cid in ui.db.deck_list(deck_id) if ui.db.decks.has(deck_id) else []:
		if ui.db.cards.has(cid) and ui.db.cards[cid].get("champion", false):
			champ = cid
			break
	var strip = DeckBanner.new().setup([ui.db.art_file(champ)] if champ != "" else [])
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.add_child(strip)
	var rim = Panel.new()
	rim.set_anchors_preset(Control.PRESET_FULL_RECT)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tone = UITheme.GOLD if s == 0 else Color(0.62, 0.78, 1.0)
	var sb = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(tone, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.corner_detail = 1
	rim.add_theme_stylebox_override("panel", sb)
	art.add_child(rim)
	var t = ui._add_label(art, "SIDE %d" % (s + 1), 15)
	UITheme.heading(t, 15, tone, 3, 800)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	t.add_theme_constant_override("outline_size", 4)
	t.position = Vector2(10, 6)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name = ui._add_label(art, "EVERY DECK" if every else _deck_name(deck_id), 14)
	UITheme.heading(name, 14, Color("#f4ecd8"), 1, 700)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	name.add_theme_constant_override("outline_size", 4)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.anchor_right = 1
	name.anchor_top = 1
	name.anchor_bottom = 1
	name.offset_left = 10
	name.offset_right = -8
	name.offset_top = -28
	name.offset_bottom = -6
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _results_panel(body):
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.panel_box())
	body.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var tabs = HBoxContainer.new()
	v.add_child(tabs)
	for t in [["results", "Results"], ["cards", "Cards"]]:
		UITheme.tab(ui._add_button(tabs, t[1], set_results_tab.bind(t[0])), results_tab == t[0]).custom_minimum_size = Vector2(0, 34)
	if sim == null or sim.games_done() == 0:
		ui._add_label(v, "The first results appear when a game finishes." if running else "Pick two bots and decks, then Run. Results appear here as the games finish.", 14, UITheme.DIM)
		return
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	if ui.menus.upright_pages():
		# upright: the results sit in the page's own scroll (a box that scrolled by itself under the finger kept
		# the page from scrolling, UI pass 17)
		v.add_child(list)
	else:
		var scroll = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		scroll.add_child(list)
	if results_tab == "cards":
		_card_table(list)
	elif sim.matchups.size() == 1:
		_matchup_summary(list, 0)
	else:
		_all_decks_table(list)

func _side_label(s):
	var m = sim.matchups[0]
	var side = m["a"] if s == 0 else m["b"]
	return "%s (%s)" % [_deck_name(side["deck"]), str(side["level"]).capitalize()]

func _matchup_summary(list, index):
	var st = sim.stats(index)
	var m = sim.matchups[index]
	var tiles = HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 12)
	list.add_child(tiles)
	_win_tile(tiles, _side_label(0), st["win_rate"][0], UITheme.GOLD)
	_win_tile(tiles, _side_label(1), st["win_rate"][1], Color(0.55, 0.75, 1.0))
	list.add_child(win_bar(st))
	var lines = [
		["Wins", "%d  -  %d   (draws %d)" % [st["wins"][0], st["wins"][1], st["draws"]]],
		["Win rate", "%d%%  -  %d%%" % [round(st["win_rate"][0] * 100), round(st["win_rate"][1] * 100)]],
		["Average rounds", "%.1f" % st["avg_rounds"]],
		["Nexus damage dealt", "%.1f  -  %.1f" % [st["avg_damage"][0], st["avg_damage"][1]]],
		["Cards played", "%.1f  -  %.1f" % [st["avg_played"][0], st["avg_played"][1]]],
		["Won by the first seat", "%d of %d" % [st["first_seat_wins"], st["games"]]],
		["Games", "%d of %d, seeds %d to %d" % [st["games"], m["games"], m["first_seed"], m["first_seed"] + st["games"] - 1]]]
	if st["stalls"] > 0:
		lines.append(["Stalled (counted as draws)", str(st["stalls"])])
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	list.add_child(grid)
	for l in lines:
		UITheme.caption(ui._add_label(grid, str(l[0]).to_upper(), 12))
		var val = ui._add_label(grid, l[1], 15)
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # ("30 of 30, seeds 1 to 30" ran an upright page 12 px wide)

func _win_tile(parent, title, rate, color):
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.03, 0.10, 0.9), Color(color, 0.6), 1, 8))
	parent.add_child(panel)
	var v = VBoxContainer.new()
	panel.add_child(v)
	var t = ui._add_label(v, title.to_upper(), 13)
	UITheme.heading(t, 13, color, 2, 700)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a long deck name kept two tiles 703 wide on an upright phone)
	var big = ui._add_label(v, "%d%%" % round(rate * 100), 40)
	UITheme.heading(big, 40, UITheme.TEXT, 1, 700)
	UITheme.caption(ui._add_label(v, "WINS", 11))

# Side 1's share of wins in gold, draws grey, Side 2's in blue.
func win_bar(st):
	var bar = HBoxContainer.new()
	bar.custom_minimum_size = Vector2(0, 18)
	bar.add_theme_constant_override("separation", 0)
	var parts = [[st["wins"][0], UITheme.GOLD], [st["draws"], Color(0.4, 0.4, 0.45)], [st["wins"][1], Color(0.45, 0.65, 1.0)]]
	for p in parts:
		if p[0] <= 0:
			continue
		var r = ColorRect.new()
		r.color = p[1]
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.size_flags_stretch_ratio = float(p[0])
		bar.add_child(r)
	return bar

func _all_decks_table(list):
	var total = sim.stats()
	var head = ui._add_label(list, "%s  vs  every deck" % _side_label(0), 16)
	UITheme.heading(head, 16, UITheme.TEXT, 1, 700)
	ui._add_label(list, "Overall: %d%% wins over %d games, %.1f rounds on average" % [round(total["win_rate"][0] * 100), total["games"], total["avg_rounds"]], 14, UITheme.DIM)
	var grid = GridContainer.new()
	grid.columns = 5
	var upright = ui.menus.upright_pages()
	grid.add_theme_constant_override("h_separation", 18 if not upright else 10)
	grid.add_theme_constant_override("v_separation", 4)
	list.add_child(grid)
	for h in ["OPPONENT", "GAMES", "WIN %", "ROUNDS", "DAMAGE"]:
		UITheme.caption(ui._add_label(grid, h, 12))
	for row in matchup_rows():
		var nm = ui._add_label(grid, row["name"], 14)
		if upright:   # (long deck names made the table 662 wide on an upright phone, UI pass 17)
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nm.custom_minimum_size.x = 160
		ui._add_label(grid, str(row["games"]), 14, UITheme.DIM)
		ui._add_label(grid, "%d%%" % round(row["win_rate"] * 100), 14, UITheme.GOOD if row["win_rate"] >= 0.5 else UITheme.BAD)
		ui._add_label(grid, "%.1f" % row["avg_rounds"], 14, UITheme.DIM)
		ui._add_label(grid, "%.1f" % row["avg_damage"], 14, UITheme.DIM)

# One row per opponent that has finished games, worst matchup for Side 1 first.
func matchup_rows():
	var out = []
	for i in range(sim.matchups.size()):
		var st = sim.stats(i)
		if st["games"] == 0:
			continue
		out.append({"deck": sim.matchups[i]["b"]["deck"], "name": _deck_name(sim.matchups[i]["b"]["deck"]), "games": st["games"],
			"win_rate": st["win_rate"][0], "avg_rounds": st["avg_rounds"], "avg_damage": st["avg_damage"][0]})
	out.sort_custom(func(a, b): return a["win_rate"] < b["win_rate"] if a["win_rate"] != b["win_rate"] else a["name"] < b["name"])
	return out

func _card_table(list):
	var pick = HBoxContainer.new()
	pick.add_theme_constant_override("separation", 6)
	list.add_child(pick)
	for s in range(2):
		UITheme.chip(ui._add_button(pick, "Side %d" % (s + 1), set_card_side.bind(s)), card_side == s)
	ui._add_label(list, "Games where the card was played, and how often its side won those games.", 12, UITheme.FAINT)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 3)
	list.add_child(grid)
	for h in ["CARD", "PLAYED IN", "WON"]:
		UITheme.caption(ui._add_label(grid, h, 12))
	for c in sim.card_stats(card_side).slice(0, 60):
		ui._add_label(grid, str(ui.db.cards.get(c["id"], {}).get("name", c["id"])), 14)
		ui._add_label(grid, "%d game%s" % [c["games"], "" if c["games"] == 1 else "s"], 14, UITheme.DIM)
		ui._add_label(grid, "%d%%" % round(c["win_rate"] * 100), 14, UITheme.GOOD if c["win_rate"] >= 0.5 else UITheme.BAD)

func progress_text():
	if sim == null:
		return ""
	var done = sim.games_done()
	var total = sim.total_games()
	if running:
		return "Playing game %d of %d" % [min(done + 1, total), total]
	if done < total:
		return "Stopped after %d of %d games" % [done, total]
	return "%d games played" % total

# ---------- actions ----------
func refresh():
	ui.menus.show_battles()

func set_view(v):
	view = v
	refresh()

func set_level(s, l):
	sides[s]["level"] = l
	refresh()

func set_results_tab(t):
	results_tab = t
	refresh()

func set_card_side(s):
	card_side = s
	refresh()

# Builds the queue of matchups from the current settings.
func build():
	_fill_defaults()
	var out = BatchSim.new(ui.db)
	if view == "all":
		for id in deck_ids():
			var b = sides[1].duplicate()
			b["deck"] = id
			out.add_matchup(sides[0], b, games, first_seed, nexus)
	else:
		out.add_matchup(sides[0], sides[1], games, first_seed, nexus)
	return out

func run():
	sim = build()
	running = true
	results_tab = "results"
	if not ui.is_inside_tree():
		run_now()
		return
	refresh()

# Plays everything at once (tests, and anywhere outside the running game).
func run_now():
	sim.run_all()
	running = false
	refresh()

func stop():
	running = false
	refresh()

func _on_timer():
	if not running or sim == null:
		return
	var finished = sim.step(FRAME_MS)
	if finished:
		running = false
		refresh()
		return
	if _progress != null and is_instance_valid(_progress):
		_progress.text = progress_text()
	# Redraw the results now and then so they fill in as the games finish.
	if sim.games_done() > 0 and Time.get_ticks_msec() - _last_drawn > 1500:
		_last_drawn = Time.get_ticks_msec()
		refresh()

var _last_drawn = 0
